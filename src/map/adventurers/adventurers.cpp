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

#include "atlas.h"

#include "ai/ai_container.h"
#include "ai/helpers/pathfind.h"
#include "ai/states/magic_state.h"
#include "common/database.h"
#include "common/ipp.h"
#include "common/logging.h"
#include "common/lua.h"
#include "common/settings.h"
#include "common/tracy.h"
#include "common/utils.h"
#include "common/xirand.h"
#include "entities/char_entity.h"
#include "entities/mob_entity.h"
#include "enums/chat_message_type.h"
#include "enums/packet_c2s.h"
#include "enums/party_kind.h"
#include "lua/lua_base_entity.h"
#include "map_networking.h"
#include "map_session.h"
#include "map_session_container.h"
#include "packet_system.h"
#include "packets/c2s/0x00a_login.h"
#include "packets/c2s/0x01a_action.h"
#include "packets/c2s/0x05e_maprect.h"
#include "packets/c2s/0x06f_group_leave.h"
#include "packets/c2s/0x074_group_solicit_res.h"
#include "packets/c2s/0x0e8_camp.h"
#include "packets/c2s/0x100_myroom_job.h"
#include "packets/s2c/0x017_chat_std.h"
#include "party.h"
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
constexpr auto  kThinkInterval    = 1s;
constexpr auto  kUnseenLegTime    = 5min; // to cross a zone that nobody is watching
constexpr auto  kStuckTime        = 90s;  // without getting anywhere before it takes the exit regardless
constexpr float kExitDistance     = 8.0f;
constexpr float kRepathDistance   = 2.0f;
constexpr float kMovedDistance    = 0.5f;
constexpr float kArrivedDistance  = 5.0f;

// The jobs a new character can pick
constexpr uint8 kFirstJob = 1;
constexpr uint8 kLastJob  = 6;

// The player it travels with
struct Companion
{
    uint32            charId{ 0 };
    position_t        pos{};
    timer::time_point lastSeen{};
    timer::time_point lastActive{};
};

struct Follow
{
    uint32 charId{ 0 };
    float  distance{ 0.0f };
};

struct Adventurer
{
    uint32     charId{};
    uint32     accountId{};
    xi::ZoneId zoneId{};

    adventurers::Personality personality;
    std::string              errand;
    uint32                   errandSince{ 0 };
    xi::ZoneId               goalZone{}; // Unknown when it is not travelling

    // Used while travelling with nobody around
    Maybe<timer::time_point> nextLegAt;

    // Everything below is only used while logged in
    bool                       online{ false };
    position_t                 anchor{};
    std::unique_ptr<CPathFind> path;
    timer::time_point          nextWalk{};
    timer::time_point          retryLoginAt{ timer::time_point::min() };
    Maybe<timer::time_point>   answerInviteAt;
    timer::time_point          nextThink{};
    position_t                 pathGoal{};
    Maybe<Follow>              follow;
    Maybe<position_t>          destination; // Roams around its anchor without this or follow
    Companion                  companion;
    position_t                 travelPos{};
    timer::time_point          travelProgress{};
    sol::table                 mind; // Kept by scripts/globals/adventurers.lua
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
    adventurer.follow.reset();
    adventurer.destination.reset();
    adventurer.companion = {};
    adventurer.mind      = sol::lua_nil;
    adventurer.online    = false;

    if (auto* PSession = findSession(adventurer))
    {
        gNetworking->sessions().destroySession(PSession);
    }

    db::preparedStmt("DELETE FROM accounts_sessions WHERE charid = ?", adventurer.charId);
}

auto newMind(const Adventurer& adventurer) -> sol::table
{
    const auto& personality = adventurer.personality;
    return lua.create_table_with("courage", personality.courage, "kindness", personality.kindness, "curiosity", personality.curiosity, "patience", personality.patience, "sociability", personality.sociability, "favouriteJob", personality.favouriteJob, "secondJob", personality.secondJob, "errand", adventurer.errand, "errandSince", adventurer.errandSince);
}

void setZone(Adventurer& adventurer, const xi::ZoneId zoneId, const position_t& pos)
{
    adventurer.zoneId       = zoneId;
    adventurer.retryLoginAt = timer::time_point::min();
    db::preparedStmt("UPDATE chars SET pos_zone = ?, pos_rot = ?, pos_x = ?, pos_y = ?, pos_z = ? WHERE charid = ?",
                     zoneId,
                     pos.rotation,
                     pos.x,
                     pos.y,
                     pos.z,
                     adventurer.charId);
}

void setGoal(Adventurer& adventurer, const xi::ZoneId zoneId)
{
    if (adventurer.goalZone == zoneId)
    {
        return;
    }

    adventurer.goalZone = zoneId;
    db::preparedStmt("UPDATE adventurers SET goal_zone = ? WHERE charid = ?", zoneId, adventurer.charId);
}

// Moves on one zone at a time while nobody is there to see it
void travelUnseen(Adventurer& adventurer, const timer::time_point tick)
{
    if (adventurer.goalZone == xi::ZoneId::Unknown)
    {
        return;
    }

    if (!adventurer.nextLegAt)
    {
        adventurer.nextLegAt = tick + kUnseenLegTime;
        return;
    }

    while (adventurer.goalZone != xi::ZoneId::Unknown && tick >= *adventurer.nextLegAt)
    {
        const auto route = adventurers::atlas::findRoute(adventurer.zoneId, adventurer.goalZone);
        if (route.empty())
        {
            setGoal(adventurer, xi::ZoneId::Unknown);
            return;
        }

        const auto& exit = route.front().exit;
        setZone(adventurer, exit.DestinationZone, exit.Destination);
        *adventurer.nextLegAt += kUnseenLegTime;

        if (adventurer.zoneId == adventurer.goalZone)
        {
            setGoal(adventurer, xi::ZoneId::Unknown);
        }
    }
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
    adventurer.mind     = newMind(adventurer);
    adventurer.nextLegAt.reset();
    adventurer.travelProgress = tick;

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

// Without waiting for the zone
void forceLogOut(Adventurer& adventurer)
{
    if (auto* PSession = findSession(adventurer); PSession != nullptr && PSession->PChar != nullptr && PSession->PChar->loc.zone != nullptr)
    {
        auto* PChar = PSession->PChar.get();
        requestLogOut(PChar);
        PChar->status = xi::Status::Shutdown;
        charutils::removeCharFromZone(PChar);
    }

    closeSession(adventurer);
}

void finishLeaving(Adventurer& adventurer, const CCharEntity* PChar)
{
    const auto name = PChar->getName();

    // Died or was warped, so it carries on from wherever it was sent
    if (PChar->loc.destination != xi::ZoneId::Unknown && PChar->loc.destination != adventurer.zoneId)
    {
        setZone(adventurer, PChar->loc.destination, PChar->loc.p);
    }

    if (adventurer.zoneId == adventurer.goalZone)
    {
        setGoal(adventurer, xi::ZoneId::Unknown);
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

// Keeps within reach of a moving target
void approach(Adventurer& adventurer, const CCharEntity* PChar, const position_t& goal, const float reach, const timer::time_point tick)
{
    if (distance(PChar->loc.p, goal) <= reach)
    {
        adventurer.path->Clear();
        return;
    }

    if (!adventurer.path->IsFollowingPath() || distance(adventurer.pathGoal, goal) > kRepathDistance)
    {
        adventurer.pathGoal = goal;
        std::ignore         = adventurer.path->PathInRange(goal, reach, PATHFLAG_RUN);
    }

    adventurer.path->FollowPath(tick);
}

void face(CCharEntity* PChar, const position_t& target)
{
    const auto angle = worldAngle(PChar->loc.p, target);
    if (PChar->loc.p.rotation != angle)
    {
        PChar->loc.p.rotation = angle;
        PChar->updatemask |= UPDATE_POS;
    }
}

// Walks to the next exit and through it
void travel(Adventurer& adventurer, CCharEntity* PChar, const timer::time_point tick)
{
    const auto route = adventurers::atlas::findRoute(adventurer.zoneId, adventurer.goalZone);
    if (route.empty())
    {
        setGoal(adventurer, xi::ZoneId::Unknown);
        return;
    }

    const auto& exit = route.front().exit;
    if (distance(PChar->loc.p, adventurer.travelPos) > kMovedDistance * 10)
    {
        adventurer.travelPos      = PChar->loc.p;
        adventurer.travelProgress = tick;
    }

    const auto stuck = tick > adventurer.travelProgress + kStuckTime;
    if (distance(PChar->loc.p, exit.Origin) > kExitDistance && !stuck)
    {
        approach(adventurer, PChar, exit.Origin, kExitDistance * 0.5f, tick);
        return;
    }

    if (stuck)
    {
        ShowWarningFmt("Adventurer {} could not walk to its exit in {}", PChar->getName(), PChar->loc.zone->getName());
        PChar->loc.p = exit.Origin;
    }

    const auto packet                            = makePacket<GP_CLI_COMMAND_MAPRECT>();
    packet->as<GP_CLI_COMMAND_MAPRECT>()->RectID = exit.Id;
    send(findSession(adventurer), *packet);
    adventurer.travelProgress = tick;
}

void move(Adventurer& adventurer, CCharEntity* PChar, const timer::time_point tick)
{
    if (PChar->isDead() || PChar->isInEvent() || PChar->animation == xi::Animation::Healing || PChar->PAI->IsCurrentState<CMagicState>())
    {
        adventurer.path->Clear();
        return;
    }

    if (PChar->PAI->IsEngaged())
    {
        if (const auto* PTarget = PChar->GetBattleTarget())
        {
            approach(adventurer, PChar, PTarget->loc.p, PChar->GetMeleeRange(PTarget) * 0.8f, tick);
            face(PChar, PTarget->loc.p);
        }
        return;
    }

    if (adventurer.follow)
    {
        const auto* PLeader = PChar->loc.zone->GetCharByID(adventurer.follow->charId);
        if (PLeader != nullptr)
        {
            approach(adventurer, PChar, PLeader->loc.p, adventurer.follow->distance, tick);
        }
        return;
    }

    if (adventurer.goalZone != xi::ZoneId::Unknown)
    {
        travel(adventurer, PChar, tick);
        return;
    }

    if (adventurer.destination)
    {
        approach(adventurer, PChar, *adventurer.destination, kArrivedDistance, tick);

        // There, or as close as it can get
        if (!adventurer.path->IsFollowingPath())
        {
            adventurer.destination.reset();
            adventurer.anchor = PChar->loc.p;
        }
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

auto isActive(const CCharEntity* PChar, const position_t& lastPos) -> bool
{
    return PChar->PAI->IsEngaged() || PChar->PAI->GetCurrentState() != nullptr || PChar->isInEvent() ||
           PChar->loc.p.rotation != lastPos.rotation || distance(PChar->loc.p, lastPos) > kMovedDistance;
}

// The party leader if that is a player here, else any player in the party who is here
auto findCompanion(CCharEntity* PChar) -> CCharEntity*
{
    CCharEntity* PFound = nullptr;
    PChar->ForParty(
        [&](CBattleEntity* PMember)
        {
            auto* PPlayer = dynamic_cast<CCharEntity*>(PMember);
            if (PPlayer == nullptr || PPlayer->loc.zone != PChar->loc.zone || PPlayer->status != xi::Status::Normal || gRoster.contains(PPlayer->id))
            {
                return;
            }

            if (PFound == nullptr || PChar->PParty->GetLeader() == PPlayer)
            {
                PFound = PPlayer;
            }
        });

    return PFound;
}

void think(Adventurer& adventurer, CCharEntity* PChar, const timer::time_point tick)
{
    if (tick < adventurer.nextThink)
    {
        return;
    }

    adventurer.nextThink = tick + kThinkInterval;

    auto& companion = adventurer.companion;
    if (PChar->PParty == nullptr)
    {
        companion = {};
    }

    auto* PCompanion = findCompanion(PChar);
    if (PCompanion != nullptr)
    {
        if (companion.charId != PCompanion->id || isActive(PCompanion, companion.pos))
        {
            companion.lastActive = tick;
        }

        companion.charId   = PCompanion->id;
        companion.pos      = PCompanion->loc.p;
        companion.lastSeen = tick;
    }

    const auto secondsSince = [&](const timer::time_point then) -> double
    {
        return std::chrono::duration<double>(tick - then).count();
    };

    auto& mind       = adventurer.mind;
    mind["now"]      = std::chrono::duration<double>(tick.time_since_epoch()).count();
    mind["idleFor"]  = 0.0;
    mind["awayFor"]  = 0.0;
    mind["inParty"]  = PChar->PParty != nullptr;
    mind["hasGroup"] = companion.charId != 0;
    mind["zone"]     = adventurer.zoneId;
    mind["travels"]  = adventurer.goalZone != xi::ZoneId::Unknown;

    if (companion.charId != 0)
    {
        mind["idleFor"] = secondsSince(companion.lastActive);
        mind["awayFor"] = secondsSince(companion.lastSeen);
    }

    const sol::object brain = lua["xi"]["adventurers"]["onThink"];
    if (!brain.is<sol::protected_function>())
    {
        return;
    }

    const auto result = [&]() -> sol::protected_function_result
    {
        if (PCompanion != nullptr)
        {
            return brain.as<sol::protected_function>()(CLuaBaseEntity(PChar), mind, CLuaBaseEntity(PCompanion));
        }

        return brain.as<sol::protected_function>()(CLuaBaseEntity(PChar), mind, sol::lua_nil);
    }();

    if (!result.valid())
    {
        const sol::error err = result;
        ShowErrorFmt("Adventurer {} could not think: {}", PChar->getName(), err.what());

        // Do not fill the log with the same mistake
        adventurer.nextThink = tick + 30s;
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
        think(adventurer, PChar, tick);
        move(adventurer, PChar, tick);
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

auto roll(const uint8 low, const uint8 high) -> uint8
{
    return static_cast<uint8>(xirand::GetRandomNumber<uint16>(low, static_cast<uint16>(high + 1)));
}

// Kind ones like to heal, brave ones to fight up close, curious ones to try something else
auto rollFavouriteJob(const adventurers::Personality& personality) -> uint8
{
    constexpr std::array<xi::Job, 2> kind    = { xi::Job::WHM, xi::Job::RDM };
    constexpr std::array<xi::Job, 2> brave   = { xi::Job::WAR, xi::Job::MNK };
    constexpr std::array<xi::Job, 2> curious = { xi::Job::BLM, xi::Job::THF };

    const auto& jobs = [&]() -> const std::array<xi::Job, 2>&
    {
        if (personality.kindness >= personality.courage && personality.kindness >= personality.curiosity)
        {
            return kind;
        }

        if (personality.courage >= personality.curiosity)
        {
            return brave;
        }

        return curious;
    }();

    return static_cast<uint8>(jobs[roll(0, 1)]);
}

auto rollPersonality(const adventurers::CreateParams& params) -> adventurers::Personality
{
    adventurers::Personality personality{
        .courage     = params.courage.value_or(roll(0, 100)),
        .kindness    = params.kindness.value_or(roll(0, 100)),
        .curiosity   = params.curiosity.value_or(roll(0, 100)),
        .patience    = params.patience.value_or(roll(0, 100)),
        .sociability = params.sociability.value_or(roll(0, 100)),
    };
    personality.favouriteJob = params.favouriteJob.value_or(rollFavouriteJob(personality));

    // Any of the other jobs
    const auto other      = roll(kFirstJob, kLastJob - 1);
    const auto differs    = static_cast<uint8>(other + static_cast<uint8>(other >= personality.favouriteJob));
    personality.secondJob = params.secondJob.value_or(differs);

    return personality;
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

//
// What the brain can ask for. These send what a client would, so the usual rules decide whether it works.
//

auto onlineSession(const uint32 charId) -> MapSession*
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end() || !it->second.online)
    {
        return nullptr;
    }

    auto* PSession = findSession(it->second);
    if (PSession == nullptr || PSession->PChar == nullptr || PSession->PChar->loc.zone == nullptr)
    {
        return nullptr;
    }

    return PSession;
}

void sendAction(const uint32 charId, const GP_CLI_COMMAND_ACTION_ACTIONID action, const CBaseEntity* PTarget, const uint32 param)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    const auto packet = makePacket<GP_CLI_COMMAND_ACTION>();
    auto*      fields = packet->as<GP_CLI_COMMAND_ACTION>();
    fields->ActionID  = action;

    if (PTarget != nullptr)
    {
        fields->UniqueNo = PTarget->id;
        fields->ActIndex = PTarget->targid;
    }

    // The first field of every action that has one: spell, weapon skill or menu choice
    fields->ActionBuf[0] = param;
    send(PSession, *packet);
}

void rest(const uint32 charId, const bool on)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    const auto mode = [&]() -> GP_CLI_COMMAND_CAMP_MODE
    {
        if (on)
        {
            return GP_CLI_COMMAND_CAMP_MODE::On;
        }

        return GP_CLI_COMMAND_CAMP_MODE::Off;
    }();

    const auto packet                       = makePacket<GP_CLI_COMMAND_CAMP>();
    packet->as<GP_CLI_COMMAND_CAMP>()->Mode = static_cast<uint32>(mode);
    send(PSession, *packet);
}

void leaveParty(const uint32 charId)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || PSession->PChar->PParty == nullptr)
    {
        return;
    }

    const auto packet                              = makePacket<GP_CLI_COMMAND_GROUP_LEAVE>();
    packet->as<GP_CLI_COMMAND_GROUP_LEAVE>()->Kind = PartyKind::Party;
    send(PSession, *packet);
}

void changeJob(const uint32 charId, const uint8 job)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || job < kFirstJob || job > kLastJob || PSession->PChar->PAI->IsEngaged())
    {
        return;
    }

    // Skips the usual check for a Mog House, which an adventurer cannot visit yet
    const auto packet                                     = makePacket<GP_CLI_COMMAND_MYROOM_JOB>();
    packet->as<GP_CLI_COMMAND_MYROOM_JOB>()->MainJobIndex = job;
    packet->as<GP_CLI_COMMAND_MYROOM_JOB>()->process(PSession, PSession->PChar.get());
}

void say(const uint32 charId, const std::string& message)
{
    if (auto* PSession = onlineSession(charId))
    {
        auto* PChar = PSession->PChar.get();
        PChar->loc.zone->PushPacket(PChar, CHAR_INRANGE, std::make_unique<GP_SERV_COMMAND_CHAT_STD>(PChar, MESSAGE_SAY, message));
    }
}

// The nearest unclaimed monster of a difficulty (EMobDifficulty) it wants. skipId is one it could not reach.
auto findPrey(const uint32 charId, const float range, const uint8 easiest, const uint8 hardest, const uint32 skipId) -> sol::object
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return sol::lua_nil;
    }

    const auto* PChar    = PSession->PChar.get();
    CMobEntity* PNearest = nullptr;
    float       nearest  = range;
    PChar->loc.zone->ForEachMob(
        [&](CMobEntity* PMob)
        {
            if (PMob->PAI->IsSpawned() && PMob->isAlive() && PMob->status == xi::Status::Update && PMob->allegiance == xi::Allegiance::Mob &&
                PMob->m_OwnerID.UniqueNo == 0 && !PMob->PAI->IsEngaged() && !PMob->PAI->IsUntargetable() && PMob->id != skipId)
            {
                const auto away       = distance(PChar->loc.p, PMob->loc.p);
                const auto difficulty = static_cast<uint8>(charutils::CheckMob(PChar->GetMLevel(), PMob));
                if (away < nearest && difficulty >= easiest && difficulty <= hardest)
                {
                    PNearest = PMob;
                    nearest  = away;
                }
            }
        });

    if (PNearest == nullptr)
    {
        return sol::lua_nil;
    }

    return sol::make_object(lua, CLuaBaseEntity(PNearest));
}

// The nearest monster fighting it or someone in its party
auto findAttacker(const uint32 charId, const float range) -> sol::object
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return sol::lua_nil;
    }

    const auto* PChar    = PSession->PChar.get();
    CMobEntity* PNearest = nullptr;
    float       nearest  = range;
    PChar->loc.zone->ForEachMob(
        [&](CMobEntity* PMob)
        {
            const auto* PVictim = PMob->GetBattleTarget();
            if (PVictim == nullptr || !PMob->isAlive() || (PVictim != PChar && (PChar->PParty == nullptr || PVictim->PParty != PChar->PParty)))
            {
                return;
            }

            const auto away = distance(PChar->loc.p, PMob->loc.p);
            if (away < nearest)
            {
                PNearest = PMob;
                nearest  = away;
            }
        });

    if (PNearest == nullptr)
    {
        return sol::lua_nil;
    }

    return sol::make_object(lua, CLuaBaseEntity(PNearest));
}

void setErrand(const uint32 charId, const std::string& errand)
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end() || it->second.errand == errand)
    {
        return;
    }

    auto& adventurer       = it->second;
    adventurer.errand      = errand;
    adventurer.errandSince = earth_time::timestamp();
    db::preparedStmt("UPDATE adventurers SET errand = ?, errand_since = ? WHERE charid = ?", errand, adventurer.errandSince, charId);
}

void registerBody()
{
    using Action = GP_CLI_COMMAND_ACTION_ACTIONID;

    auto body = lua.create_named_table("AdventurerBody");

    body.set_function("attack", [](const uint32 charId, CLuaBaseEntity* target)
                      {
                          sendAction(charId, Action::Attack, target->GetBaseEntity(), 0);
                      });
    body.set_function("disengage", [](const uint32 charId)
                      {
                          sendAction(charId, Action::AttackOff, nullptr, 0);
                      });
    body.set_function("cast", [](const uint32 charId, CLuaBaseEntity* target, const uint32 spellId)
                      {
                          sendAction(charId, Action::CastMagic, target->GetBaseEntity(), spellId);
                      });
    body.set_function("weaponSkill", [](const uint32 charId, CLuaBaseEntity* target, const uint32 skillId)
                      {
                          sendAction(charId, Action::Weaponskill, target->GetBaseEntity(), skillId);
                      });
    body.set_function("goHome", [](const uint32 charId)
                      {
                          sendAction(charId, Action::HomepointMenu, nullptr, 0);
                      });

    body.set_function("follow", [](const uint32 charId, const uint32 leaderId, const float distance)
                      {
                          if (const auto it = gRoster.find(charId); it != gRoster.end())
                          {
                              it->second.follow = Follow{ .charId = leaderId, .distance = distance };
                              it->second.destination.reset();
                          }
                      });

    body.set_function("travel", [](const uint32 charId, const float x, const float y, const float z)
                      {
                          if (const auto it = gRoster.find(charId); it != gRoster.end())
                          {
                              it->second.follow.reset();
                              it->second.destination = position_t{ x, y, z, 0, 0 };
                          }
                      });

    // Roams around the place where it stopped following
    body.set_function("roam", [](const uint32 charId, const bool moveOn)
                      {
                          const auto* PSession = onlineSession(charId);
                          if (PSession == nullptr)
                          {
                              return;
                          }

                          auto& adventurer = gRoster.at(charId);
                          if (adventurer.follow || moveOn)
                          {
                              adventurer.follow.reset();
                              adventurer.anchor = PSession->PChar->loc.p;
                          }
                      });

    // Walks there zone by zone. Zone 0 calls it off.
    body.set_function("travelToZone", [](const uint32 charId, const xi::ZoneId zoneId)
                      {
                          if (const auto it = gRoster.find(charId); it != gRoster.end())
                          {
                              it->second.follow.reset();
                              it->second.destination.reset();
                              it->second.travelProgress = timer::now();
                              setGoal(it->second, zoneId);
                          }
                      });

    // Zones come back as 0 when there is none to walk to
    auto map = lua.create_named_table("AdventurerAtlas");
    map.set_function("isWild", &adventurers::atlas::isWild);
    map.set_function("isHuntingGround", &adventurers::atlas::isHuntingGround);
    map.set_function("findHuntingGround", [](const xi::ZoneId from, const uint8 level) -> xi::ZoneId
                     {
                         return adventurers::atlas::findHuntingGround(from, level).value_or(xi::ZoneId::Unknown);
                     });
    map.set_function("findMonster", [](const xi::ZoneId from, const std::string& name) -> xi::ZoneId
                     {
                         return adventurers::atlas::findMonster(from, name).value_or(xi::ZoneId::Unknown);
                     });
    map.set_function("findRoute", [](const xi::ZoneId from, const xi::ZoneId to) -> sol::table
                     {
                         auto zones = lua.create_table();
                         for (const auto& leg : adventurers::atlas::findRoute(from, to))
                         {
                             zones.add(leg.exit.DestinationZone);
                         }

                         return zones;
                     });

    body.set_function("rest", &rest);
    body.set_function("leaveParty", &leaveParty);
    body.set_function("changeJob", &changeJob);
    body.set_function("say", &say);
    body.set_function("findPrey", &findPrey);
    body.set_function("findAttacker", &findAttacker);
    body.set_function("setErrand", &setErrand);
    body.set_function("isAdventurer", [](const uint32 charId) -> bool
                      {
                          return gRoster.contains(charId);
                      });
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

    const auto rset = db::preparedStmt("SELECT a.*, c.accid, c.pos_zone FROM adventurers AS a INNER JOIN chars AS c ON c.charid = a.charid");
    while (rset && rset->next())
    {
        const auto charId = rset->get<uint32>("charid");
        auto&      entry  = gRoster[charId];
        entry.charId      = charId;
        entry.accountId   = rset->get<uint32>("accid");
        entry.zoneId      = static_cast<xi::ZoneId>(rset->get<uint16>("pos_zone"));
        entry.errand      = rset->get<std::string>("errand");
        entry.errandSince = rset->get<uint32>("errand_since");
        entry.goalZone    = static_cast<xi::ZoneId>(rset->get<uint16>("goal_zone"));
        entry.personality = {
            .courage      = rset->get<uint8>("courage"),
            .kindness     = rset->get<uint8>("kindness"),
            .curiosity    = rset->get<uint8>("curiosity"),
            .patience     = rset->get<uint8>("patience"),
            .sociability  = rset->get<uint8>("sociability"),
            .favouriteJob = rset->get<uint8>("favourite_job"),
            .secondJob    = rset->get<uint8>("second_job"),
        };
    }

    lua.set_function("CreateAdventurer",
                     [](const sol::table& table) -> uint32
                     {
                         const auto optional = [&](const char* key) -> Maybe<uint8>
                         {
                             if (const sol::optional<uint8> value = table[key])
                             {
                                 return *value;
                             }

                             return std::nullopt;
                         };

                         CreateParams params{
                             .name         = table.get_or<std::string>("name", ""),
                             .race         = optional("race"),
                             .face         = optional("face"),
                             .size         = optional("size"),
                             .nation       = optional("nation"),
                             .courage      = optional("courage"),
                             .kindness     = optional("kindness"),
                             .curiosity    = optional("curiosity"),
                             .patience     = optional("patience"),
                             .sociability  = optional("sociability"),
                             .favouriteJob = optional("job"),
                             .secondJob    = optional("secondJob"),
                             .zoneId       = static_cast<xi::ZoneId>(table.get_or<uint16>("zone", 0)),
                         };
                         params.pos.x        = table.get_or("x", 0.0f);
                         params.pos.y        = table.get_or("y", 0.0f);
                         params.pos.z        = table.get_or("z", 0.0f);
                         params.pos.rotation = table.get_or<uint8>("rotation", 0);
                         return create(params);
                     });
    lua.set_function("DeleteAdventurer", &adventurers::remove);
    lua.set_function("GetAdventurerMind",
                     [](const uint32 charId) -> sol::object
                     {
                         const auto it = gRoster.find(charId);
                         if (it == gRoster.end())
                         {
                             return sol::lua_nil;
                         }

                         return newMind(it->second);
                     });
    lua.set_function("IsAdventurerOnline", &adventurers::isOnline);

    registerBody();

    ShowInfoFmt("Loaded {} adventurers", gRoster.size());
}

void shutdown()
{
    // Their characters must leave the zones before the sessions that own them go
    for (auto& [charId, adventurer] : gRoster)
    {
        if (adventurer.online)
        {
            forceLogOut(adventurer);
        }
    }

    gRoster.clear();
    gNetworking = nullptr;
}

auto create(const CreateParams& params) -> uint32
{
    const auto race        = params.race.value_or(roll(1, 8));
    const auto face        = params.face.value_or(roll(0, 15));
    const auto size        = params.size.value_or(roll(0, 2));
    const auto nation      = params.nation.value_or(roll(0, 2));
    const auto personality = rollPersonality(params);
    const auto isJob       = [](const uint8 job)
    {
        return job >= kFirstJob && job <= kLastJob;
    };
    const auto isTrait = [](const uint8 value)
    {
        return value <= 100;
    };

    if (!isValidName(params.name) || race < 1 || race > 8 || face > 15 || size > 2 || nation > 2 ||
        !isJob(personality.favouriteJob) || !isJob(personality.secondJob) ||
        !isTrait(personality.courage) || !isTrait(personality.kindness) || !isTrait(personality.curiosity) ||
        !isTrait(personality.patience) || !isTrait(personality.sociability))
    {
        ShowWarningFmt("Adventurer '{}' has an invalid name, look, nation or personality", params.name);
        return 0;
    }

    const auto taken = db::preparedStmt("SELECT charid FROM chars WHERE charname = ?", params.name);
    if (!taken || taken->rowsCount() != 0)
    {
        ShowWarningFmt("Adventurer '{}' was not created, the name is taken", params.name);
        return 0;
    }

    Adventurer adventurer{ .zoneId = params.zoneId, .personality = personality };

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
                                     nation,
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
            require(db::preparedStmt("INSERT INTO char_look(charid, face, race, size) VALUES(?, ?, ?, ?)", adventurer.charId, face, race, size));
            require(db::preparedStmt("INSERT INTO char_stats(charid, mjob) VALUES(?, ?)", adventurer.charId, personality.favouriteJob));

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
            });

            for (const auto query : emptyRows)
            {
                require(db::preparedStmt(db::selected(query), adventurer.charId));
            }

            require(db::preparedStmt("INSERT INTO adventurers(charid, courage, kindness, curiosity, patience, sociability, favourite_job, second_job) VALUES(?, ?, ?, ?, ?, ?, ?, ?)",
                                     adventurer.charId,
                                     personality.courage,
                                     personality.kindness,
                                     personality.curiosity,
                                     personality.patience,
                                     personality.sociability,
                                     personality.favouriteJob,
                                     personality.secondJob));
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

    forceLogOut(it->second);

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
        if (!adventurer.online && !(playersIn && adventurer.zoneId == zoneId))
        {
            travelUnseen(adventurer, tick);
        }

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
