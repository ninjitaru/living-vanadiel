/*
===========================================================================

  Copyright (c) 2026 Living Vanadiel contributors

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see http://www.gnu.org/licenses/

===========================================================================
*/

#include "adventurers.h"

#include "ai/helpers/pathfind.h"
#include "common/database.h"
#include "common/ipp.h"
#include "common/logging.h"
#include "common/lua.h"
#include "common/settings.h"
#include "common/tracy.h"
#include "common/xirand.h"
#include "entities/char_entity.h"
#include "enums/packet_c2s.h"
#include "enums/party_kind.h"
#include "map_networking.h"
#include "map_session.h"
#include "map_session_container.h"
#include "packet_system.h"
#include "packets/c2s/0x00a_login.h"
#include "packets/c2s/0x074_group_solicit_res.h"
#include "utils/charutils.h"
#include "zone.h"

#include <algorithm>
#include <array>
#include <chrono>
#include <map>
#include <stdexcept>

namespace
{

// The client treats ids from here up as NPCs and monsters
constexpr uint32 kFirstEntityId = 0x01000000;

// Not NORMAL, so xi_connect refuses the account
constexpr uint8 kLockedAccountStatus = 0;

// Any fixed port. Real sessions never share the 0.0.0.0/8 address made from a character id
constexpr uint16 kSessionPort = 1;

constexpr float kRoamRadius       = 20.0f;
constexpr auto  kMinRest          = 4s;
constexpr auto  kMaxRest          = 15s;
constexpr auto  kInviteReplyDelay = 3s;
constexpr auto  kLoginRetryDelay  = 60s;
constexpr auto  kCostReportPeriod = 5min;

struct Adventurer
{
    uint32     charId{};
    uint32     accountId{};
    xi::ZoneId zoneId{};

    // Everything below is only used while logged in
    bool                       online{ false };
    position_t                 anchor{};
    std::unique_ptr<CPathFind> path;
    timer::time_point          nextWalk{};
    timer::time_point          retryLoginAt{ timer::time_point::min() };
    Maybe<timer::time_point>   answerInviteAt;
};

struct Cost
{
    std::chrono::steady_clock::duration total{};
    std::chrono::steady_clock::duration worst{};
    uint32                              ticks{ 0 };
    timer::time_point                   nextReport{ timer::time_point::min() };
};

MapNetworking*                          gNetworking = nullptr;
std::map<uint32, Adventurer>            gRoster;
std::map<xi::ZoneId, timer::time_point> gLastPlayerSeen;
Cost                                    gCost;

auto sessionAddress(const uint32 charId) -> IPP
{
    return IPP(charId, kSessionPort);
}

auto findSession(const Adventurer& adventurer) -> MapSession*
{
    return gNetworking->sessions().getSessionByIPP(sessionAddress(adventurer.charId));
}

template <typename T>
auto makePacket() -> std::unique_ptr<CBasicPacket>
{
    auto packet = std::make_unique<CBasicPacket>();
    packet->setType(static_cast<uint16>(T::packetId));
    packet->setSize(sizeof(T));
    return packet;
}

void send(MapSession* PSession, CBasicPacket& packet)
{
    gNetworking->packetSystem().dispatch(packet.getType(), PSession, PSession->PChar.get(), packet);
}

// Nobody collects these packets
void discardPackets(CCharEntity* PChar)
{
    // clearPacketList also resets the spawn lists
    while (!PChar->isPacketListEmpty())
    {
        std::ignore = PChar->popPacket();
    }
}

void closeSession(Adventurer& adventurer)
{
    adventurer.path.reset();
    adventurer.answerInviteAt.reset();
    adventurer.online = false;

    if (auto* PSession = findSession(adventurer))
    {
        gNetworking->sessions().destroySession(PSession);
    }

    db::preparedStmt("DELETE FROM accounts_sessions WHERE charid = ?", adventurer.charId);
}

void logIn(Adventurer& adventurer, CZone* PZone, const timer::time_point tick)
{
    TracyZoneScoped;

    adventurer.retryLoginAt = tick + kLoginRetryDelay;

    const auto            address = sessionAddress(adventurer.charId);
    std::array<uint8, 20> sessionKey{};

    if (!db::preparedStmt("REPLACE INTO accounts_sessions(accid, charid, session_key, client_addr, client_port) VALUES(?, ?, ?, ?, ?)",
                          adventurer.accountId,
                          adventurer.charId,
                          sessionKey,
                          address.getIP(),
                          address.getPort()))
    {
        ShowErrorFmt("Adventurer {} could not get a session", adventurer.charId);
        return;
    }

    auto* PSession            = gNetworking->sessions().createSession(address);
    PSession->charID          = adventurer.charId;
    PSession->accountID       = adventurer.accountId;
    PSession->PChar           = charutils::LoadChar(adventurer.charId);
    PSession->PChar->PSession = PSession;
    PSession->blowfish.status = BLOWFISH_PENDING_ZONE;

    auto* PChar            = PSession->PChar.get();
    PChar->loc.destination = PZone->GetID();

    const auto packet                            = makePacket<GP_CLI_COMMAND_LOGIN>();
    packet->as<GP_CLI_COMMAND_LOGIN>()->UniqueNo = adventurer.charId;
    send(PSession, *packet);

    if (PChar->loc.zone != PZone)
    {
        ShowErrorFmt("Adventurer {} could not enter {}", PChar->getName(), PZone->getName());
        closeSession(adventurer);
        return;
    }

    // No client will report that it finished loading
    PSession->hasSentGameOk = true;
    PSession->gameOkTime    = timer::now();

    adventurer.online   = true;
    adventurer.anchor   = PChar->loc.p;
    adventurer.path     = std::make_unique<CPathFind>(PChar);
    adventurer.nextWalk = tick + kMinRest;

    ShowInfoFmt("Adventurer {} arrived in {}", PChar->getName(), PZone->getName());
}

// The zone removes the character on its next tick, then finishLeaving closes the session
void requestLogOut(CCharEntity* PChar)
{
    if (PChar->status == xi::Status::Shutdown || PChar->status == xi::Status::Disappear)
    {
        return;
    }

    charutils::SaveCharPosition(PChar);
    PChar->status = xi::Status::Shutdown;
}

void finishLeaving(Adventurer& adventurer, const CCharEntity* PChar)
{
    const auto name = PChar->getName();

    // Died or was warped, so it carries on from wherever it was sent
    if (PChar->loc.destination != xi::ZoneId::Unknown)
    {
        adventurer.zoneId = PChar->loc.destination;
    }

    closeSession(adventurer);
    ShowInfoFmt("Adventurer {} left", name);
}

void answerInvite(Adventurer& adventurer, MapSession* PSession, const timer::time_point tick)
{
    if (PSession->PChar->InvitePending.entity.UniqueNo == 0)
    {
        adventurer.answerInviteAt.reset();
        return;
    }

    if (!adventurer.answerInviteAt)
    {
        adventurer.answerInviteAt = tick + kInviteReplyDelay;
        return;
    }

    if (tick < *adventurer.answerInviteAt)
    {
        return;
    }

    adventurer.answerInviteAt.reset();

    const auto packet                                   = makePacket<GP_CLI_COMMAND_GROUP_SOLICIT_RES>();
    packet->as<GP_CLI_COMMAND_GROUP_SOLICIT_RES>()->Res = static_cast<uint8>(GP_CLI_COMMAND_GROUP_SOLICIT_RES_RES::Accept);
    send(PSession, *packet);
}

void walk(Adventurer& adventurer, const CCharEntity* PChar, const timer::time_point tick)
{
    if (PChar->isDead() || PChar->isInEvent())
    {
        adventurer.path->Clear();
        return;
    }

    if (adventurer.path->IsFollowingPath())
    {
        adventurer.path->FollowPath(tick);

        if (!adventurer.path->IsFollowingPath())
        {
            adventurer.nextWalk = tick + std::chrono::seconds(xirand::GetRandomNumber<int64>(kMinRest.count(), kMaxRest.count()));
        }
        return;
    }

    if (tick >= adventurer.nextWalk && !adventurer.path->RoamAround(adventurer.anchor, kRoamRadius, 1, 3))
    {
        adventurer.nextWalk = tick + kMaxRest;
    }
}

void update(Adventurer& adventurer, const timer::time_point tick)
{
    auto* PSession = findSession(adventurer);
    if (PSession == nullptr || PSession->PChar == nullptr)
    {
        closeSession(adventurer);
        return;
    }

    auto* PChar = PSession->PChar.get();

    // removeCharFromZone has taken it out of the zone
    if (PSession->blowfish.status == BLOWFISH_PENDING_ZONE)
    {
        finishLeaving(adventurer, PChar);
        return;
    }

    PSession->tapLastUpdate();
    discardPackets(PChar);

    if (PChar->status == xi::Status::Normal)
    {
        answerInvite(adventurer, PSession, tick);
        walk(adventurer, PChar, tick);
    }
}

auto hasPlayers(CZone* PZone) -> bool
{
    bool found = false;
    PZone->ForEachChar(
        [&](const CCharEntity* PChar)
        {
            found = found || (PChar->status == xi::Status::Normal && !gRoster.contains(PChar->id));
        });

    return found;
}

void reportCost(const std::chrono::steady_clock::duration spent, const timer::time_point tick)
{
    gCost.total += spent;
    gCost.worst = std::max(gCost.worst, spent);
    ++gCost.ticks;

    if (gCost.nextReport == timer::time_point::min())
    {
        gCost.nextReport = tick + kCostReportPeriod;
    }

    if (tick < gCost.nextReport)
    {
        return;
    }

    const auto inMicroseconds = [](const auto duration)
    {
        return std::chrono::duration_cast<std::chrono::microseconds>(duration).count();
    };

    ShowInfoFmt("Adventurers used {} us per zone tick on average, {} us at worst", inMicroseconds(gCost.total) / gCost.ticks, inMicroseconds(gCost.worst));
    gCost = {};
}

auto isValidName(const std::string& name) -> bool
{
    return name.size() >= 3 && name.size() <= 15 &&
           std::ranges::all_of(name,
                               [](const char c)
                               {
                                   return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
                               });
}

auto nextId(const db::Query query) -> uint32
{
    const auto rset = db::preparedStmt(db::selected(query), kFirstEntityId);
    if (!rset || !rset->next())
    {
        throw std::runtime_error("could not pick an id");
    }

    const auto id = rset->get<uint32>("max_id") + 1;
    if (id >= kFirstEntityId)
    {
        throw std::runtime_error("no free ids left");
    }

    return id;
}

} // namespace

namespace adventurers
{

void init(MapNetworking& networking)
{
    gNetworking = &networking;
    gRoster.clear();
    gLastPlayerSeen.clear();
    gCost = {};

    const auto rset = db::preparedStmt("SELECT a.charid, c.accid, c.pos_zone FROM adventurers AS a INNER JOIN chars AS c ON c.charid = a.charid");
    while (rset && rset->next())
    {
        const auto charId = rset->get<uint32>("charid");
        auto&      entry  = gRoster[charId];
        entry.charId      = charId;
        entry.accountId   = rset->get<uint32>("accid");
        entry.zoneId      = static_cast<xi::ZoneId>(rset->get<uint16>("pos_zone"));
    }

    lua.set_function("CreateAdventurer",
                     [](const sol::table& table) -> uint32
                     {
                         CreateParams params{
                             .name   = table.get_or<std::string>("name", ""),
                             .race   = table.get_or<uint8>("race", 1),
                             .face   = table.get_or<uint8>("face", 0),
                             .size   = table.get_or<uint8>("size", 0),
                             .job    = table.get_or<uint8>("job", 1),
                             .nation = table.get_or<uint8>("nation", 0),
                             .zoneId = static_cast<xi::ZoneId>(table.get_or<uint16>("zone", 0)),
                         };
                         params.pos.x        = table.get_or("x", 0.0f);
                         params.pos.y        = table.get_or("y", 0.0f);
                         params.pos.z        = table.get_or("z", 0.0f);
                         params.pos.rotation = table.get_or<uint8>("rotation", 0);
                         return create(params);
                     });
    lua.set_function("DeleteAdventurer", &adventurers::remove);
    lua.set_function("IsAdventurerOnline", &adventurers::isOnline);

    ShowInfoFmt("Loaded {} adventurers", gRoster.size());
}

void shutdown()
{
    for (auto& [charId, adventurer] : gRoster)
    {
        adventurer.path.reset();
        adventurer.online = false;
    }

    gRoster.clear();
    gNetworking = nullptr;
}

auto create(const CreateParams& params) -> uint32
{
    if (!isValidName(params.name) || params.race < 1 || params.race > 8 || params.face > 15 || params.size > 2 || params.job < 1 || params.job > 6 || params.nation > 2)
    {
        ShowWarningFmt("Adventurer '{}' has an invalid name, look, job or nation", params.name);
        return 0;
    }

    const auto taken = db::preparedStmt("SELECT charid FROM chars WHERE charname = ?", params.name);
    if (!taken || taken->rowsCount() != 0)
    {
        ShowWarningFmt("Adventurer '{}' was not created, the name is taken", params.name);
        return 0;
    }

    Adventurer adventurer{ .zoneId = params.zoneId };

    const auto created = db::transaction(
        [&]
        {
            const auto require = [](const auto& result)
            {
                if (!result)
                {
                    throw std::runtime_error("a query failed");
                }
            };

            adventurer.accountId = nextId("SELECT COALESCE(MAX(id), 1000) AS max_id FROM accounts WHERE id < ?");
            adventurer.charId    = nextId("SELECT COALESCE(MAX(charid), 0) AS max_id FROM chars WHERE charid < ?");

            // '!' is no password hash, so nothing typed can match it
            require(db::preparedStmt("INSERT INTO accounts(id, login, password, status) VALUES(?, ?, '!', ?)",
                                     adventurer.accountId,
                                     fmt::format("adv{}", adventurer.charId),
                                     kLockedAccountStatus));

            const auto& pos = params.pos;
            require(db::preparedStmt("INSERT INTO chars(charid, accid, charname, nation, pos_zone, pos_rot, pos_x, pos_y, pos_z, home_zone, home_rot, home_x, home_y, home_z) "
                                     "VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                                     adventurer.charId,
                                     adventurer.accountId,
                                     params.name,
                                     params.nation,
                                     params.zoneId,
                                     pos.rotation,
                                     pos.x,
                                     pos.y,
                                     pos.z,
                                     params.zoneId,
                                     pos.rotation,
                                     pos.x,
                                     pos.y,
                                     pos.z));
            require(db::preparedStmt("INSERT INTO char_look(charid, face, race, size) VALUES(?, ?, ?, ?)", adventurer.charId, params.face, params.race, params.size));
            require(db::preparedStmt("INSERT INTO char_stats(charid, mjob) VALUES(?, ?)", adventurer.charId, params.job));

            // Some of these rows already come from a trigger on `chars`
            constexpr auto emptyRows = std::to_array<db::Query>({
                "INSERT IGNORE INTO char_exp(charid) VALUES(?)",
                "INSERT IGNORE INTO char_flags(charid) VALUES(?)",
                "INSERT IGNORE INTO char_jobs(charid) VALUES(?)",
                "INSERT IGNORE INTO char_points(charid) VALUES(?)",
                "INSERT IGNORE INTO char_unlocks(charid) VALUES(?)",
                "INSERT IGNORE INTO char_profile(charid) VALUES(?)",
                "INSERT IGNORE INTO char_storage(charid) VALUES(?)",
                "INSERT IGNORE INTO char_inventory(charid) VALUES(?)",
                "INSERT INTO adventurers(charid) VALUES(?)",
            });

            for (const auto query : emptyRows)
            {
                require(db::preparedStmt(db::selected(query), adventurer.charId));
            }
        });

    if (!created)
    {
        ShowWarningFmt("Adventurer '{}' was not created", params.name);
        return 0;
    }

    const auto charId = adventurer.charId;
    gRoster.insert_or_assign(charId, std::move(adventurer));
    return charId;
}

auto remove(const uint32 charId) -> bool
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end())
    {
        return false;
    }

    if (auto* PSession = findSession(it->second); PSession != nullptr && PSession->PChar != nullptr && PSession->PChar->loc.zone != nullptr)
    {
        PSession->PChar->status = xi::Status::Shutdown;
        charutils::removeCharFromZone(PSession->PChar.get());
    }

    closeSession(it->second);

    // A trigger on `chars` clears the other character tables
    db::preparedStmt("DELETE FROM adventurers WHERE charid = ?", charId);
    db::preparedStmt("DELETE FROM chars WHERE charid = ?", charId);
    db::preparedStmt("DELETE FROM accounts WHERE id = ?", it->second.accountId);

    gRoster.erase(it);
    return true;
}

auto isAdventurer(const uint32 charId) -> bool
{
    return gRoster.contains(charId);
}

auto isOnline(const uint32 charId) -> bool
{
    const auto it = gRoster.find(charId);
    return it != gRoster.end() && it->second.online;
}

void onZoneTick(CZone* PZone, const timer::time_point tick)
{
    if (gNetworking == nullptr || gRoster.empty())
    {
        return;
    }

    TracyZoneScoped;

    const auto startedAt = std::chrono::steady_clock::now();
    const auto zoneId    = PZone->GetID();
    const auto enabled   = settings::get<bool>("main.ENABLE_ADVENTURERS");
    const auto playersIn = enabled && hasPlayers(PZone);

    if (playersIn)
    {
        gLastPlayerSeen[zoneId] = tick;
    }

    const auto logoutDelay = std::chrono::seconds(settings::get<uint32>("main.ADVENTURER_LOGOUT_DELAY"));
    const auto stayOnline  = enabled && gLastPlayerSeen.contains(zoneId) && tick < gLastPlayerSeen[zoneId] + logoutDelay;

    bool worked   = false;
    bool loggedIn = false;
    for (auto& [charId, adventurer] : gRoster)
    {
        if (adventurer.zoneId != zoneId)
        {
            continue;
        }

        if (adventurer.online)
        {
            worked = true;
            update(adventurer, tick);

            if (adventurer.online && !stayOnline)
            {
                requestLogOut(findSession(adventurer)->PChar.get());
            }
        }
        // Loading a character takes several queries, so only one arrives per tick
        else if (playersIn && !loggedIn && tick >= adventurer.retryLoginAt)
        {
            worked   = true;
            loggedIn = true;
            logIn(adventurer, PZone, tick);
        }
    }

    if (worked)
    {
        reportCost(std::chrono::steady_clock::now() - startedAt, tick);
    }
}

} // namespace adventurers
