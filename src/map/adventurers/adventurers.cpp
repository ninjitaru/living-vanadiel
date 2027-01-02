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

#include "ability.h"
#include "ai/ai_container.h"
#include "ai/helpers/pathfind.h"
#include "ai/states/magic_state.h"
#include "blue_spell.h"
#include "common/database.h"
#include "common/earth_time.h"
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
#include "items.h"
#include "items/item_weapon.h"
#include "items/transactions/item_claim.h"
#include "items/transactions/player_trade.h"
#include "job_points.h"
#include "lua/lua_base_entity.h"
#include "map_networking.h"
#include "map_session.h"
#include "map_session_container.h"
#include "merit.h"
#include "packet_system.h"
#include "packets/c2s/0x00a_login.h"
#include "packets/c2s/0x01a_action.h"
#include "packets/c2s/0x032_trade_req.h"
#include "packets/c2s/0x033_trade_res.h"
#include "packets/c2s/0x034_trade_list.h"
#include "packets/c2s/0x036_item_transfer.h"
#include "packets/c2s/0x041_trophy_entry.h"
#include "packets/c2s/0x042_trophy_absence.h"
#include "packets/c2s/0x053_lockstyle.h"
#include "packets/c2s/0x05b_eventend.h"
#include "packets/c2s/0x05e_maprect.h"
#include "packets/c2s/0x06f_group_leave.h"
#include "packets/c2s/0x074_group_solicit_res.h"
#include "packets/c2s/0x083_shop_buy.h"
#include "packets/c2s/0x084_shop_sell_req.h"
#include "packets/c2s/0x085_shop_sell_set.h"
#include "packets/c2s/0x096_combine_ask.h"
#include "packets/c2s/0x0aa_guild_buy.h"
#include "packets/c2s/0x0e8_camp.h"
#include "packets/c2s/0x100_myroom_job.h"
#include "packets/s2c/0x017_chat_std.h"
#include "party.h"
#include "recast_container.h"
#include "spell.h"
#include "status_effect_container.h"
#include "trade_container.h"
#include "treasure_pool.h"
#include "utils/blueutils.h"
#include "utils/charutils.h"
#include "utils/itemutils.h"
#include "utils/zoneutils.h"
#include "zone.h"

#include <algorithm>
#include <array>
#include <chrono>
#include <deque>
#include <map>
#include <sstream>
#include <stdexcept>

namespace
{

// The client treats ids from here up as NPCs and monsters
constexpr uint32 kFirstEntityId = 0x01000000;

// Not NORMAL, so xi_connect refuses the account
constexpr uint8 kLockedAccountStatus = 0;

// Any fixed port. Real sessions never share the 0.0.0.0/8 address made from a character id
constexpr uint16 kSessionPort = 1;

constexpr float kRoamRadius        = 20.0f;
constexpr auto  kMinRest           = 4s;
constexpr auto  kMaxRest           = 15s;
constexpr auto  kInviteReplyDelay  = 3s;
constexpr auto  kLoginRetryDelay   = 60s;
constexpr auto  kCostReportPeriod  = 5min;
constexpr auto  kThinkInterval     = 1s;
constexpr auto  kPlayerInterval    = 5s;    // between looks at whether somebody wants to write to a player
constexpr auto  kLeftAfter         = 3s;    // A player who changes zone is out of the party for a moment
constexpr auto  kDefaultLegTime    = 5min;  // to cross a zone that nobody is watching
constexpr float kFallingBehind     = 10.0f; // Yalms behind the player it follows
constexpr float kCatchUp           = 1.2f;
constexpr auto  kKeepPartyTime     = 60s; // for a party member to turn up in the next zone
constexpr auto  kStuckTime         = 90s; // without getting anywhere before it takes the exit regardless
constexpr float kExitDistance      = 8.0f;
constexpr float kRepathDistance    = 2.0f;
constexpr float kMovedDistance     = 0.5f;
constexpr float kArrivedDistance   = 4.0f; // Less than talkRange in the scripts, or it would stop just out of reach
constexpr float kFightSpotDistance = 0.7f;
constexpr float kHearingDistance   = 20.0f;

// Life while nobody is watching. They play about three hours a day, like many people do.
constexpr auto   kMinStay          = 15min; // before going somewhere else
constexpr auto   kMaxStay          = 60min;
constexpr double kHoursPerLevel    = 4.0;
constexpr double kHoursMoreByLevel = 0.4; // for each level they have
constexpr uint8  kFriendGap        = 3;   // Levels a friend gets ahead of its player at most while they are apart

constexpr uint8 kFirstJob = static_cast<uint8>(xi::Job::WAR);
constexpr uint8 kLastJob  = static_cast<uint8>(xi::Job::RUN);

constexpr uint8 kHighestJobPoint = 20;

// One step of a journey: walk to a spot, then leave from there to the next zone
struct Leg
{
    xi::ZoneId from{};
    position_t start{};
    uint32     exitId{ 0 }; // 0 when it leaves by crystal, ship or anything else that is not on foot
    xi::ZoneId to{};
    position_t arrival{};
    uint32     seconds{ 0 };
    bool       rides{ false }; // on a chocobo
};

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

// What it remembers of a player
struct Bond
{
    bool   isFriend{ false };
    uint32 met{ 0 };   // times they met again after a while
    uint32 trust{ 0 }; // grows with everything they do together
    uint32 lastSeen{ 0 };
    uint8  relation{ 0 }; // what they agreed to be, see bonds.lua
    uint32 lastTalk{ 0 }; // when it last wrote to them by itself
};

struct Adventurer
{
    uint32      charId{};
    uint32      accountId{};
    std::string name;
    xi::ZoneId  zoneId{};
    xi::ZoneId  homeZone{}; // Unknown for those who live anywhere
    uint8       level{ 1 }; // when it was last online
    uint32      lastSeen{ 0 };

    std::map<uint32, Bond> bonds;

    // While nobody is around
    Maybe<timer::time_point> nextPlanAt;

    // A friend called. It joins the party as soon as it is there.
    uint32 calledBy{ 0 };

    adventurers::Personality personality;
    std::string              errand;
    uint32                   errandSince{ 0 };
    std::deque<Leg>          trip; // Empty when it is not travelling

    // Used while travelling with nobody around
    Maybe<timer::time_point> nextLegAt;

    // Set between two zones while it is still in a party
    Maybe<timer::time_point> keepPartyUntil;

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
    Maybe<position_t>          fightSpot;   // Where it stands in a fight, as long as it reaches the monster from there
    Companion                  companion;
    position_t                 travelPos{};
    timer::time_point          travelProgress{};
    sol::table                 mind;             // Kept by scripts/globals/adventurers.lua
    sol::table                 notes;            // The same, but it survives a change of zone
    uint32                     eventOption{ 0 }; // What it picks in the next conversation
    uint16                     tradeItem{ 0 };
    uint32                     tradeCount{ 1 };
    timer::time_point          standStillUntil{}; // While someone talks to it
    bool                       tradePlaced{ false };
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
bool                                    gPopulate = false;
std::map<uint32, timer::time_point>     gNextPlayerTick;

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

// The database takes a character without a session row out of its party
void deleteSessionRow(Adventurer& adventurer)
{
    adventurer.keepPartyUntil.reset();
    db::preparedStmt("DELETE FROM accounts_sessions WHERE charid = ?", adventurer.charId);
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

    if (!adventurer.keepPartyUntil)
    {
        deleteSessionRow(adventurer);
    }
}

auto newMind(const Adventurer& adventurer) -> sol::table
{
    const auto& personality = adventurer.personality;
    auto        mind        = lua.create_table_with("courage", personality.courage, "kindness", personality.kindness, "curiosity", personality.curiosity, "patience", personality.patience, "sociability", personality.sociability, "favouriteJob", personality.favouriteJob, "secondJob", personality.secondJob, "errand", adventurer.errand, "errandSince", adventurer.errandSince);
    mind["home"]            = adventurer.homeZone;
    mind["zone"]            = adventurer.zoneId;
    mind["levelNow"]        = adventurer.level;
    return mind;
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

auto writeTrip(const std::deque<Leg>& trip) -> std::string
{
    std::string text;
    for (const auto& leg : trip)
    {
        const auto rides = static_cast<uint8>(leg.rides);
        text += fmt::format("{} {:.2f} {:.2f} {:.2f} {} {} {:.2f} {:.2f} {:.2f} {} {} {} ",
                            static_cast<uint16>(leg.from),
                            leg.start.x,
                            leg.start.y,
                            leg.start.z,
                            leg.exitId,
                            static_cast<uint16>(leg.to),
                            leg.arrival.x,
                            leg.arrival.y,
                            leg.arrival.z,
                            leg.arrival.rotation,
                            leg.seconds,
                            rides);
    }

    return text;
}

auto readTrip(const std::string& text) -> std::deque<Leg>
{
    std::deque<Leg>    trip;
    std::istringstream stream(text);

    Leg    leg;
    uint16 from     = 0;
    uint16 to       = 0;
    uint16 rotation = 0;
    while (stream >> from >> leg.start.x >> leg.start.y >> leg.start.z >> leg.exitId >> to >> leg.arrival.x >> leg.arrival.y >> leg.arrival.z >> rotation >> leg.seconds >> leg.rides)
    {
        leg.from             = static_cast<xi::ZoneId>(from);
        leg.to               = static_cast<xi::ZoneId>(to);
        leg.arrival.rotation = static_cast<uint8>(rotation);
        trip.push_back(leg);
    }

    return trip;
}

// Saved, so that a journey goes on after a restart
void setTrip(Adventurer& adventurer, std::deque<Leg> trip)
{
    if (adventurer.trip.empty() && trip.empty())
    {
        return;
    }

    adventurer.trip = std::move(trip);
    db::preparedStmt("UPDATE adventurers SET trip = ? WHERE charid = ?", writeTrip(adventurer.trip), adventurer.charId);
}

// Drops the first leg if that brought it here, and the whole trip if it ended up somewhere else
void continueTrip(Adventurer& adventurer)
{
    if (adventurer.trip.empty() || adventurer.trip.front().from == adventurer.zoneId)
    {
        return;
    }

    auto rest = adventurer.trip;
    rest.pop_front();
    if (adventurer.trip.front().to != adventurer.zoneId)
    {
        rest.clear();
    }

    setTrip(adventurer, std::move(rest));
}

auto walkingTrip(const xi::ZoneId from, const xi::ZoneId to) -> std::deque<Leg>
{
    std::deque<Leg> trip;
    for (const auto& step : adventurers::atlas::findRoute(from, to))
    {
        trip.push_back(Leg{
            .from    = step.from,
            .start   = step.exit.Origin,
            .exitId  = step.exit.Id,
            .to      = step.exit.DestinationZone,
            .arrival = step.exit.Destination,
            .seconds = static_cast<uint32>(std::chrono::seconds(kDefaultLegTime).count()),
        });
    }

    return trip;
}

// Moves on one zone at a time while nobody is there to see it
void travelUnseen(Adventurer& adventurer, const timer::time_point tick)
{
    if (adventurer.trip.empty())
    {
        return;
    }

    if (!adventurer.nextLegAt)
    {
        adventurer.nextLegAt = tick + std::chrono::seconds(adventurer.trip.front().seconds);
        return;
    }

    while (!adventurer.trip.empty() && tick >= *adventurer.nextLegAt)
    {
        const auto leg = adventurer.trip.front();
        setZone(adventurer, leg.to, leg.arrival);
        continueTrip(adventurer);
        if (!adventurer.trip.empty())
        {
            *adventurer.nextLegAt += std::chrono::seconds(adventurer.trip.front().seconds);
        }
    }

    if (adventurer.trip.empty())
    {
        adventurer.nextLegAt.reset();
    }
}

auto countIn(const xi::ZoneId zoneId, const bool onlineOnly) -> uint32
{
    return static_cast<uint32>(std::ranges::count_if(gRoster,
                                                     [&](const auto& entry)
                                                     {
                                                         return entry.second.zoneId == zoneId && (entry.second.online || !onlineOnly);
                                                     }));
}

auto hasRoom(const xi::ZoneId zoneId, const bool onlineOnly) -> bool
{
    return countIn(zoneId, onlineOnly) < settings::get<uint32>("main.ADVENTURERS_PER_ZONE");
}

auto isJob(const uint8 job) -> bool
{
    return job >= kFirstJob && job <= kLastJob;
}

auto highestLevel() -> uint8
{
    return std::clamp<uint8>(settings::get<uint8>("main.MAX_LEVEL"), 1, 99);
}

// The level it reached by now, as if it had played on
auto levelNow(const Adventurer& adventurer) -> uint8
{
    auto hours = adventurer.lastSeen == 0 ? 0.0 : (earth_time::timestamp() - adventurer.lastSeen) / 3600.0;
    auto level = adventurer.level;
    while (level < highestLevel())
    {
        hours -= kHoursPerLevel + kHoursMoreByLevel * level;
        if (hours < 0)
        {
            break;
        }

        ++level;
    }

    return level;
}

// Picks somewhere else to be while nobody is watching. The special ones stay home until a player has met them.
void planUnseen(Adventurer& adventurer, const timer::time_point tick)
{
    const auto minutes = [](const auto low, const auto high)
    {
        return std::chrono::minutes(xirand::GetRandomNumber(std::chrono::minutes(low).count(), std::chrono::minutes(high).count()));
    };

    if (!adventurer.nextPlanAt)
    {
        adventurer.nextPlanAt = tick + minutes(0min, kMaxStay);
        return;
    }

    if (tick < *adventurer.nextPlanAt)
    {
        return;
    }

    adventurer.nextPlanAt = tick + minutes(kMinStay, kMaxStay);

    // No zone line leads out of there, see scripts/globals/adventurers/escha.lua
    if (adventurer.zoneId == xi::ZoneId::EschaRuaun)
    {
        setTrip(adventurer, { Leg{ .from = adventurer.zoneId, .start = {}, .to = xi::ZoneId::MisareauxCoast, .arrival = { -57.4f, -21.5f, 568.9f, 0, 160 }, .seconds = 60 } });
        return;
    }

    const bool special = adventurer.homeZone != xi::ZoneId::Unknown;
    if (special && adventurer.bonds.empty())
    {
        return;
    }

    const auto wanted = [&]() -> Maybe<xi::ZoneId>
    {
        const auto goesHome = xirand::GetRandomNumber(100) < (special ? 40 : 20);
        if (special && goesHome)
        {
            return adventurer.homeZone;
        }

        if (goesHome)
        {
            return adventurers::atlas::findCity(adventurer.zoneId);
        }

        const auto grounds = adventurers::atlas::huntingGrounds(adventurer.zoneId, levelNow(adventurer), 5);
        if (grounds.empty())
        {
            return std::nullopt;
        }

        return xirand::GetRandomElement(grounds);
    }();

    if (wanted && *wanted != adventurer.zoneId && hasRoom(*wanted, false))
    {
        setTrip(adventurer, walkingTrip(adventurer.zoneId, *wanted));
    }
}

void logIn(Adventurer& adventurer, CZone* PZone, const timer::time_point tick)
{
    TracyZoneScoped;

    adventurer.retryLoginAt = tick + kLoginRetryDelay;

    const auto            address = sessionAddress(adventurer.charId);
    std::array<uint8, 20> sessionKey{};

    if (!db::preparedStmt("INSERT INTO accounts_sessions(accid, charid, session_key, client_addr, client_port) VALUES(?, ?, ?, ?, ?) "
                          "ON DUPLICATE KEY UPDATE session_key = VALUES(session_key), client_addr = VALUES(client_addr), client_port = VALUES(client_port)",
                          adventurer.accountId,
                          adventurer.charId,
                          sessionKey,
                          address.getIP(),
                          address.getPort()))
    {
        ShowErrorFmt("Adventurer {} could not get a session", adventurer.charId);
        return;
    }

    adventurer.keepPartyUntil.reset();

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
    PChar->ReloadPartyInc();

    adventurer.online   = true;
    adventurer.anchor   = PChar->loc.p;
    adventurer.path     = std::make_unique<CPathFind>(PChar);
    adventurer.nextWalk = tick + kMinRest;
    adventurer.mind     = newMind(adventurer);
    if (!adventurer.notes.valid())
    {
        adventurer.notes = lua.create_table();
    }

    adventurer.mind["notes"]     = adventurer.notes;
    adventurer.mind["levelNow"]  = levelNow(adventurer);
    adventurer.mind["hoursAway"] = adventurer.lastSeen == 0 ? 0.0 : (earth_time::timestamp() - adventurer.lastSeen) / 3600.0;
    adventurer.nextPlanAt.reset();
    adventurer.tradeItem = 0;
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

void finishLeaving(Adventurer& adventurer, const CCharEntity* PChar, const timer::time_point tick)
{
    const auto name = PChar->getName();

    adventurer.level    = PChar->jobs.job[static_cast<uint8>(PChar->GetMJob())]; // not the one it has next to a player
    adventurer.lastSeen = earth_time::timestamp();
    db::preparedStmt("UPDATE adventurers SET last_seen = ? WHERE charid = ?", adventurer.lastSeen, adventurer.charId);

    // Died or was warped, so it carries on from wherever it was sent
    if (PChar->loc.destination != xi::ZoneId::Unknown && PChar->loc.destination != adventurer.zoneId)
    {
        setZone(adventurer, PChar->loc.destination, PChar->loc.p);
        if (PChar->PParty != nullptr)
        {
            adventurer.keepPartyUntil = tick + kKeepPartyTime;
        }
    }

    continueTrip(adventurer);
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
// How fast a real client moves. The server's own walking speed is that of a monster strolling about.
auto paceOf(const CCharEntity* PChar) -> float
{
    // A mount's speed is sent as half of what it is
    const float speed = PChar->isMounted() ? PChar->GetSpeed() * 2.0f : PChar->GetSpeed();
    return speed / 10.0f;
}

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

// Leaves for another zone without a zone line
void warp(CCharEntity* PChar, const xi::ZoneId zoneId, const position_t& pos)
{
    PChar->loc.p               = pos;
    PChar->loc.destination     = zoneId;
    PChar->loc.boundary        = 0;
    PChar->requestedZoneChange = true;
    PChar->status              = xi::Status::Disappear;
}

// Walks to where the next leg starts, then leaves
void travel(Adventurer& adventurer, CCharEntity* PChar, const timer::time_point tick)
{
    continueTrip(adventurer);
    if (adventurer.trip.empty())
    {
        return;
    }

    const auto& leg = adventurer.trip.front();
    if (distance(PChar->loc.p, adventurer.travelPos) > kMovedDistance * 10)
    {
        adventurer.travelPos      = PChar->loc.p;
        adventurer.travelProgress = tick;
    }

    const auto stuck = tick > adventurer.travelProgress + kStuckTime;
    if (distance(PChar->loc.p, leg.start) > kExitDistance && !stuck)
    {
        approach(adventurer, PChar, leg.start, kExitDistance * 0.5f, tick);
        return;
    }

    if (stuck)
    {
        ShowWarningFmt("Adventurer {} could not walk to its exit in {}", PChar->getName(), PChar->loc.zone->getName());
    }

    if (leg.exitId == 0 || stuck)
    {
        warp(PChar, leg.to, leg.arrival);
        return;
    }

    const auto packet                            = makePacket<GP_CLI_COMMAND_MAPRECT>();
    packet->as<GP_CLI_COMMAND_MAPRECT>()->RectID = leg.exitId;
    send(findSession(adventurer), *packet);
}

void move(Adventurer& adventurer, CCharEntity* PChar, const timer::time_point tick)
{
    if (PChar->isDead() || PChar->isInEvent() || PChar->animation == xi::Animation::Healing || PChar->PAI->IsCurrentState<CMagicState>())
    {
        adventurer.path->Clear();
        return;
    }

    PChar->UpdateSpeed(false);
    adventurer.path->SetPace(paceOf(PChar));

    if (PChar->PAI->IsEngaged())
    {
        if (const auto* PTarget = PChar->GetBattleTarget())
        {
            const auto reach = PChar->GetMeleeRange(PTarget) * 0.9f;
            if (adventurer.fightSpot && distance(*adventurer.fightSpot, PTarget->loc.p) < reach)
            {
                approach(adventurer, PChar, *adventurer.fightSpot, kFightSpotDistance, tick);
            }
            else
            {
                approach(adventurer, PChar, PTarget->loc.p, PChar->GetMeleeRange(PTarget) * 0.8f, tick);
            }

            face(PChar, PTarget->loc.p);
        }
        return;
    }

    if (adventurer.follow)
    {
        const auto* PLeader = PChar->loc.zone->GetCharByID(adventurer.follow->charId);
        if (PLeader != nullptr)
        {
            if (distance(PChar->loc.p, PLeader->loc.p) > kFallingBehind)
            {
                adventurer.path->SetPace(paceOf(PChar) * kCatchUp);
            }

            approach(adventurer, PChar, PLeader->loc.p, adventurer.follow->distance, tick);
        }
        return;
    }

    if (!adventurer.trip.empty())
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

// Whether a player who was in the party is right here but not in it any more. Elsewhere the party may still be loading.
auto hasLeft(const CCharEntity* PPlayer, const CCharEntity* PChar) -> bool
{
    return PPlayer != nullptr && PPlayer->loc.zone == PChar->loc.zone && PPlayer->status == xi::Status::Normal && PPlayer->PParty != PChar->PParty;
}

void leaveParty(uint32 charId);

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
    else if (hasLeft(zoneutils::GetChar(companion.charId), PChar) && tick - companion.lastSeen > kLeftAfter)
    {
        // They left the party, so there is nobody to wait for
        leaveParty(PChar->id);
        companion = {};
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
    mind["travels"]  = !adventurer.trip.empty();
    mind["rides"]    = !adventurer.trip.empty() && adventurer.trip.front().rides;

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

// Cutscenes can start by just entering a zone. There is nobody to watch them.
void skipEvent(MapSession* PSession)
{
    const auto* PChar  = PSession->PChar.get();
    const auto  packet = makePacket<GP_CLI_COMMAND_EVENTEND>();
    auto*       fields = packet->as<GP_CLI_COMMAND_EVENTEND>();
    fields->UniqueNo   = PChar->id;
    fields->ActIndex   = PChar->targid;
    fields->Mode       = static_cast<uint16>(GP_CLI_COMMAND_EVENTEND_MODE::End);
    fields->EventNum   = static_cast<uint16>(PChar->getZone());
    fields->EventPara  = PChar->currentEvent->eventId;
    fields->EndPara    = gRoster.at(PChar->id).eventOption;
    send(PSession, *packet);
}

void joinParty(CCharEntity* PChar, MapSession* PSession, CCharEntity* PPlayer)
{
    auto* PLeader = PPlayer;
    if (PPlayer->PParty != nullptr)
    {
        PLeader = dynamic_cast<CCharEntity*>(PPlayer->PParty->GetLeader());
    }

    if (PLeader == nullptr || PChar->PParty != nullptr)
    {
        return;
    }

    PChar->InvitePending = { .entity = EntityId(PLeader), .kind = PartyKind::Party };

    const auto packet                                   = makePacket<GP_CLI_COMMAND_GROUP_SOLICIT_RES>();
    packet->as<GP_CLI_COMMAND_GROUP_SOLICIT_RES>()->Res = static_cast<uint8>(GP_CLI_COMMAND_GROUP_SOLICIT_RES_RES::Accept);
    send(PSession, *packet);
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
        finishLeaving(adventurer, PChar, tick);
        return;
    }

    PSession->tapLastUpdate();
    discardPackets(PChar);

    if (PChar->isInEvent())
    {
        skipEvent(PSession);
        return;
    }

    if (PChar->status == xi::Status::Normal && adventurer.calledBy != 0)
    {
        auto* PPlayer       = zoneutils::GetChar(adventurer.calledBy);
        adventurer.calledBy = 0;
        if (PPlayer != nullptr)
        {
            joinParty(PChar, PSession, PPlayer);
        }
    }

    if (PChar->status == xi::Status::Normal)
    {
        answerInvite(adventurer, PSession, tick);
        think(adventurer, PChar, tick);

        // Nobody walks off while they answer an invite, and trading only works close together
        if (PChar->InvitePending.entity.UniqueNo == 0 && PChar->TradePending.entity.UniqueNo == 0 && tick >= adventurer.standStillUntil)
        {
            move(adventurer, PChar, tick);
        }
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

auto rollPersonality(const adventurers::CreateParams& params) -> adventurers::Personality
{
    adventurers::Personality personality{
        .courage     = params.courage.value_or(roll(0, 100)),
        .kindness    = params.kindness.value_or(roll(0, 100)),
        .curiosity   = params.curiosity.value_or(roll(0, 100)),
        .patience    = params.patience.value_or(roll(0, 100)),
        .sociability = params.sociability.value_or(roll(0, 100)),
    };
    personality.favouriteJob = params.favouriteJob.value_or(roll(kFirstJob, kLastJob));

    // Any of the other jobs
    const auto other      = roll(kFirstJob, kLastJob - 1);
    const auto differs    = static_cast<uint8>(other + static_cast<uint8>(other >= personality.favouriteJob));
    personality.secondJob = params.secondJob.value_or(differs);

    return personality;
}

// For a character that is not online. Returns whether it worked.
auto saveJobLevel(const uint32 charId, const uint8 job, const uint8 level) -> bool
{
    constexpr auto queries = std::to_array<db::Query>({
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, war = GREATEST(war, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, mnk = GREATEST(mnk, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, whm = GREATEST(whm, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, blm = GREATEST(blm, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, rdm = GREATEST(rdm, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, thf = GREATEST(thf, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, pld = GREATEST(pld, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, drk = GREATEST(drk, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, bst = GREATEST(bst, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, brd = GREATEST(brd, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, rng = GREATEST(rng, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, sam = GREATEST(sam, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, nin = GREATEST(nin, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, drg = GREATEST(drg, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, smn = GREATEST(smn, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, blu = GREATEST(blu, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, cor = GREATEST(cor, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, pup = GREATEST(pup, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, dnc = GREATEST(dnc, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, sch = GREATEST(sch, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, geo = GREATEST(geo, ?) WHERE charid = ?",
        "UPDATE char_jobs SET genkai = 99, unlocked = unlocked | ?, run = GREATEST(run, ?) WHERE charid = ?",
    });

    return db::preparedStmt(db::selected(queries[job - kFirstJob]), 1U << job, level, charId) != nullptr;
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

// It knows a job at this level from now on, if it was not better already
void learnJob(const uint32 charId, const uint8 job, const uint8 level)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || !isJob(job) || level > highestLevel())
    {
        return;
    }

    auto* PChar = PSession->PChar.get();
    PChar->jobs.unlocked |= 1 << job;
    PChar->jobs.job[job] = std::max(PChar->jobs.job[job], level);
    charutils::SaveCharJob(PChar, static_cast<xi::Job>(job));
}

// support is the job next to it, or 0 to keep that
void changeJob(const uint32 charId, const uint8 job, const uint8 support)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || !isJob(job) || (support != 0 && !isJob(support)) || PSession->PChar->PAI->IsEngaged())
    {
        return;
    }

    // Skips the usual check for a Mog House, which an adventurer cannot visit yet
    auto*      PChar        = PSession->PChar.get();
    const auto packet       = makePacket<GP_CLI_COMMAND_MYROOM_JOB>();
    auto*      fields       = packet->as<GP_CLI_COMMAND_MYROOM_JOB>();
    fields->MainJobIndex    = job == static_cast<uint8>(PChar->GetMJob()) ? 0 : job;
    fields->SupportJobIndex = support;
    fields->process(PSession, PChar);
}

// What it likes to be. It is as good at the new one as it was at the old one.
auto setFavourites(const uint32 charId, const uint8 favourite, const uint8 second) -> bool
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end() || !isJob(favourite) || !isJob(second) || favourite == second)
    {
        return false;
    }

    auto& adventurer = it->second;
    if (!adventurer.online)
    {
        saveJobLevel(charId, favourite, adventurer.level);
    }
    else if (auto* PSession = onlineSession(charId))
    {
        learnJob(charId, favourite, PSession->PChar->jobs.job[static_cast<uint8>(PSession->PChar->GetMJob())]);
        adventurer.mind["favouriteJob"] = favourite;
        adventurer.mind["secondJob"]    = second;
    }

    adventurer.personality.favouriteJob = favourite;
    adventurer.personality.secondJob    = second;
    db::preparedStmt("UPDATE adventurers SET favourite_job = ?, second_job = ? WHERE charid = ?", favourite, second, charId);
    return true;
}

// Who somebody is can only change before anyone could know it
auto recast(const uint32 charId, const std::string& name, const uint8 race, const uint8 face) -> bool
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end() || it->second.online || !isValidName(name) || race < 1 || race > 8 || face > 15)
    {
        return false;
    }

    auto& adventurer = it->second;
    if (adventurer.name != name)
    {
        const auto taken = db::preparedStmt("SELECT charid FROM chars WHERE charname = ?", name);
        if (!taken || taken->rowsCount() != 0)
        {
            return false;
        }
    }

    // What only fits the old body stays behind
    const auto isSaved = db::transaction(
        [&]
        {
            db::preparedStmt("UPDATE chars SET charname = ? WHERE charid = ?", name, charId);
            db::preparedStmt("UPDATE char_look SET race = ?, face = ? WHERE charid = ?", race, face, charId);
        });
    if (isSaved)
    {
        adventurer.name = name;
    }

    return isSaved;
}

// Everybody by id, name, nation and look, and whether a player knows them
auto everybody() -> sol::table
{
    auto found = lua.create_table();
    if (const auto rset = db::preparedStmt("SELECT adventurers.charid, chars.nation, race, face, EXISTS(SELECT 1 FROM adventurer_bonds WHERE adventurer_bonds.charid = adventurers.charid AND "
                                           "(met > 0 OR is_friend = 1)) AS known FROM adventurers JOIN char_look USING(charid) JOIN chars USING(charid) ORDER BY adventurers.charid"))
    {
        while (rset->next())
        {
            if (const auto it = gRoster.find(rset->get<uint32>("charid")); it != gRoster.end())
            {
                found.add(lua.create_table_with("id", it->first, "name", it->second.name, "nation", rset->get<uint8>("nation"), "race", rset->get<uint8>("race"), "face", rset->get<uint8>("face"), "isKnown", rset->get<uint32>("known") != 0));
            }
        }
    }

    return found;
}

// Shows other clothes than it wears, with the same request a player sends. items: what to show, by slot. What it does not own yet
// goes to its Mog Safe. Without any item it shows what it wears.
void dress(const uint32 charId, const sol::table& items)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    auto*      PChar  = PSession->PChar.get();
    const auto packet = makePacket<GP_CLI_COMMAND_LOCKSTYLE>();
    auto*      fields = packet->as<GP_CLI_COMMAND_LOCKSTYLE>();
    fields->Mode      = static_cast<uint8>(items.empty() ? GP_CLI_COMMAND_LOCKSTYLE_MODE::Disable : GP_CLI_COMMAND_LOCKSTYLE_MODE::Set);
    fields->Count     = items.empty() ? 0 : SLOT_FEET + 1;
    for (uint8 slot = SLOT_MAIN; slot < fields->Count; ++slot)
    {
        const auto itemId             = items.get_or(slot, uint16{ 0 });
        fields->Items[slot].EquipKind = slot;
        fields->Items[slot].ItemNo    = itemId;
        if (itemId == 0 || charutils::HasItem(PChar, itemId, IncludeRecycleBin::No))
        {
            continue;
        }

        auto PItem   = xi::items::spawn(itemId);
        auto storing = ItemClaimTransaction::start(PChar);
        if (!PItem || !storing || !storing->give(xi::Container::MogSafe, std::move(PItem), Silence(true)) || !storing->commit())
        {
            fields->Items[slot].ItemNo = 0;
        }
    }

    fields->process(PSession, PChar);
}

// Those who still have to choose what they like to be
auto undecided() -> sol::table
{
    auto found = lua.create_table();
    for (const auto& [charId, adventurer] : gRoster)
    {
        if (adventurer.personality.favouriteJob == 0)
        {
            found.add(lua.create_table_with("id", charId, "name", adventurer.name));
        }
    }

    return found;
}

// How many like each job best
auto favourites() -> sol::table
{
    auto count = lua.create_table();
    for (uint8 job = kFirstJob; job <= kLastJob; ++job)
    {
        count[job] = std::ranges::count_if(gRoster,
                                           [&](const auto& entry)
                                           {
                                               return entry.second.personality.favouriteJob == job;
                                           });
    }

    return count;
}

// Whether it knows an ability and can use it right now
auto canUse(const uint32 charId, const uint16 abilityId) -> bool
{
    auto*       PSession = onlineSession(charId);
    const auto* PAbility = ability::GetAbility(static_cast<xi::JobAbility>(abilityId));
    if (PSession == nullptr || PAbility == nullptr)
    {
        return false;
    }

    auto*      PChar  = PSession->PChar.get();
    const auto ofPet  = abilityId - std::to_underlying(xi::JobAbility::HealingRuby);
    const bool isPets = ofPet >= 0 && PAbility->isPetAbility();
    return (isPets ? charutils::hasPetAbility(PChar, ofPet) : charutils::hasAbility(PChar, abilityId)) != 0 &&
           !PChar->PRecastContainer->HasRecast(xi::RecastType::Ability, PAbility->getRecastId(), PAbility->getRecastTime()) &&
           !PChar->StatusEffectContainer->HasStatusEffect(xi::StatusEffect::Amnesia);
}

// The blue magic it has ready, which has to be chosen before a fight
void setBlueMagic(const uint32 charId, const sol::table& spells)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    auto* PChar = PSession->PChar.get();
    if (PChar->GetMJob() != xi::Job::BLU && PChar->GetSJob() != xi::Job::BLU)
    {
        return;
    }

    blueutils::UnequipAllBlueSpells(PChar);
    uint8 slot = 0;
    for (size_t i = 1; i <= spells.size() && slot < blueutils::GetTotalSlots(PChar); ++i)
    {
        auto* PSpell = dynamic_cast<CBlueSpell*>(spell::GetSpell(static_cast<xi::Spell>(spells.get<uint16>(i))));
        if (PSpell != nullptr && blueutils::HasEnoughSetPoints(PChar, PSpell, slot))
        {
            blueutils::SetBlueSpell(PChar, PSpell, slot, true);
            ++slot;
        }
    }

    charutils::BuildingCharTraitsTable(PChar);
    PChar->UpdateHealth();
}

// Spends merit points on the first upgrade of the list that is not complete yet, and so on while there are enough. Returns how
// many upgrades it got.
auto spendMerits(const uint32 charId, const sol::table& wanted) -> uint32
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return 0;
    }

    auto*  PChar  = PSession->PChar.get();
    auto&  merits = *PChar->PMeritPoints;
    uint32 raised = 0;
    for (size_t i = 1; i <= wanted.size(); ++i)
    {
        const auto merit = static_cast<xi::Merit>(wanted.get<uint16>(i));
        if (!merits.IsMeritExist(merit))
        {
            continue;
        }

        const auto* PMerit = merits.GetMerit(merit);
        for (auto before = PMerit->count; PMerit->count < PMerit->upgrade; before = PMerit->count)
        {
            const bool isAffordable = merits.GetMeritPoints() >= PMerit->next;
            merits.RaiseMerit(merit);
            if (PMerit->count == before)
            {
                // Either the whole group is full, or it saves for this one
                if (!isAffordable)
                {
                    i = wanted.size();
                }

                break;
            }

            ++raised;
        }
    }

    if (raised > 0)
    {
        charutils::SaveCharExp(PChar, PChar->GetMJob());
        merits.SaveMeritPoints(PChar->id);
        charutils::BuildingCharSkillsTable(PChar);
        charutils::CalculateStats(PChar);
        charutils::BuildingCharAbilityTable(PChar);
        charutils::BuildingCharTraitsTable(PChar);
        PChar->UpdateHealth();
    }

    return raised;
}

// The same with job points, which count for the job it has now
auto spendJobPoints(const uint32 charId, const sol::table& wanted) -> uint32
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return 0;
    }

    auto&  points = *PSession->PChar->PJobPoints;
    uint32 raised = 0;
    for (size_t i = 1; i <= wanted.size(); ++i)
    {
        const auto type = static_cast<xi::JobPoint>(wanted.get<uint16>(i));
        if (!points.IsJobPointExist(type))
        {
            continue;
        }

        const auto* PPoint = points.GetJobPointType(type);
        for (auto before = PPoint->value; PPoint->value < kHighestJobPoint; before = PPoint->value)
        {
            points.RaiseJobPoint(type);
            if (PPoint->value == before)
            {
                return raised;
            }

            ++raised;
        }
    }

    return raised;
}

// Whether EXP becomes limit points, which give merit points
void earnMerits(const uint32 charId, const bool on)
{
    auto* PSession = onlineSession(charId);
    if (PSession != nullptr && static_cast<bool>(PSession->PChar->MeritMode) != on)
    {
        PSession->PChar->MeritMode = on;
        db::preparedStmt("UPDATE char_exp SET mode = ? WHERE charid = ? LIMIT 1", on ? 1 : 0, charId);
    }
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
// With a name, only that kind will do. highest is the level it may have at most, or 0 for any.
auto findPrey(const uint32 charId, const float range, const uint8 easiest, const uint8 hardest, const uint32 skipId, const uint8 highest, const sol::optional<std::string>& name) -> sol::object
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
                PMob->m_OwnerID.UniqueNo == 0 && !PMob->PAI->IsEngaged() && !PMob->PAI->IsUntargetable() && PMob->id != skipId &&
                (highest == 0 || PMob->GetMLevel() <= highest) && (!name || PMob->getName() == *name))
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

// The monsters fighting it or someone in its party, nearest first
auto findAttackers(const uint32 charId, const float range) -> sol::table
{
    auto  found    = lua.create_table();
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return found;
    }

    const auto*                                PChar = PSession->PChar.get();
    std::vector<std::pair<float, CMobEntity*>> attackers;
    PChar->loc.zone->ForEachMob(
        [&](CMobEntity* PMob)
        {
            const auto* PVictim = PMob->GetBattleTarget();
            if (PVictim == nullptr || !PMob->isAlive() || (PVictim != PChar && (PChar->PParty == nullptr || PVictim->PParty != PChar->PParty)))
            {
                return;
            }

            const auto away = distance(PChar->loc.p, PMob->loc.p);
            if (away < range)
            {
                attackers.emplace_back(away, PMob);
            }
        });

    std::ranges::sort(attackers, {}, &std::pair<float, CMobEntity*>::first);
    for (const auto& [away, PMob] : attackers)
    {
        found.add(CLuaBaseEntity(PMob));
    }

    return found;
}

//
// Shops. The keeper has to be talked to first, which fills the shop.
//

auto buy(const uint32 charId, const uint16 itemId, const uint32 quantity) -> bool
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return false;
    }

    auto* PShop = PSession->PChar->Container;
    for (uint8 slot = 0; slot < PShop->getExSize(); ++slot)
    {
        if (PShop->getItemID(slot) == itemId)
        {
            const auto packet     = makePacket<GP_CLI_COMMAND_SHOP_BUY>();
            auto*      fields     = packet->as<GP_CLI_COMMAND_SHOP_BUY>();
            fields->ItemNum       = quantity;
            fields->ShopItemIndex = slot;
            send(PSession, *packet);
            return true;
        }
    }

    return false;
}

void buyFromGuild(const uint32 charId, const uint16 itemId, const uint8 quantity)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    const auto packet = makePacket<GP_CLI_COMMAND_GUILD_BUY>();
    auto*      fields = packet->as<GP_CLI_COMMAND_GUILD_BUY>();
    fields->ItemNo    = itemId;
    fields->ItemNum   = quantity;
    send(PSession, *packet);
}

void sell(const uint32 charId, const uint8 slot)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    const auto* PItem = PSession->PChar->getStorage(xi::Container::Inventory)->GetItem(slot);
    if (slot == 0 || PItem == nullptr || PItem->hasFlag(xi::ItemFlag::NoSale))
    {
        return;
    }

    const auto request                                         = makePacket<GP_CLI_COMMAND_SHOP_SELL_REQ>();
    request->as<GP_CLI_COMMAND_SHOP_SELL_REQ>()->ItemNum       = PItem->getQuantity();
    request->as<GP_CLI_COMMAND_SHOP_SELL_REQ>()->ItemNo        = PItem->getID();
    request->as<GP_CLI_COMMAND_SHOP_SELL_REQ>()->ItemIndex     = slot;
    const auto confirmation                                    = makePacket<GP_CLI_COMMAND_SHOP_SELL_SET>();
    confirmation->as<GP_CLI_COMMAND_SHOP_SELL_SET>()->SellFlag = 1;
    send(PSession, *request);
    send(PSession, *confirmation);
}

//
// Treasure. Every item it has neither cast a lot for nor passed on.
//

auto treasure(const uint32 charId) -> sol::table
{
    auto  items    = lua.create_table();
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || PSession->PChar->PTreasurePool == nullptr)
    {
        return items;
    }

    auto* PChar = PSession->PChar.get();
    for (uint8 slot = 0; slot < TREASUREPOOL_SIZE; ++slot)
    {
        const auto itemId = PChar->PTreasurePool->getItems()[slot].ID;
        if (itemId != 0 && !PChar->PTreasurePool->hasLottedItem(PChar, slot) && !PChar->PTreasurePool->hasPassedItem(PChar, slot))
        {
            items.add(lua.create_table_with("slot", slot, "item", itemId));
        }
    }

    return items;
}

void answerTreasure(const uint32 charId, const uint8 slot, const bool wants)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    if (wants)
    {
        const auto packet                                          = makePacket<GP_CLI_COMMAND_TROPHY_ENTRY>();
        packet->as<GP_CLI_COMMAND_TROPHY_ENTRY>()->TrophyItemIndex = slot;
        send(PSession, *packet);
        return;
    }

    const auto packet                                            = makePacket<GP_CLI_COMMAND_TROPHY_ABSENCE>();
    packet->as<GP_CLI_COMMAND_TROPHY_ABSENCE>()->TrophyItemIndex = slot;
    send(PSession, *packet);
}

//
// Handing something over, in the normal trade window
//

void offerTrade(const uint32 charId, CLuaBaseEntity* target, const uint16 itemId, const uint32 count)
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return;
    }

    auto& adventurer       = gRoster.at(charId);
    adventurer.tradeItem   = itemId;
    adventurer.tradeCount  = count;
    adventurer.tradePlaced = false;

    const auto packet                                = makePacket<GP_CLI_COMMAND_TRADE_REQ>();
    packet->as<GP_CLI_COMMAND_TRADE_REQ>()->UniqueNo = target->GetBaseEntity()->id;
    packet->as<GP_CLI_COMMAND_TRADE_REQ>()->ActIndex = target->GetBaseEntity()->targid;
    send(PSession, *packet);
}

void answerTrade(MapSession* PSession, const GP_CLI_COMMAND_TRADE_RES_KIND answer)
{
    const auto packet                            = makePacket<GP_CLI_COMMAND_TRADE_RES>();
    packet->as<GP_CLI_COMMAND_TRADE_RES>()->Kind = static_cast<uint32>(answer);
    send(PSession, *packet);
}

auto isWorn(const CCharEntity* PChar, const CItem* PItem) -> bool
{
    for (uint8 slot = SLOT_MAIN; slot <= SLOT_BACK; ++slot)
    {
        if (PChar->getEquip(static_cast<SLOTTYPE>(slot)) == PItem)
        {
            return true;
        }
    }

    return false;
}

// Call until it says "closed". The other one accepts with their own trade window.
auto continueTrade(const uint32 charId) -> std::string
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return "closed";
    }

    auto& adventurer = gRoster.at(charId);
    auto* PChar      = PSession->PChar.get();
    if (PChar->activePlayerTradeTransaction() == nullptr)
    {
        if (PChar->TradePending.entity.UniqueNo != 0 && !adventurer.tradePlaced)
        {
            return "waiting";
        }

        return "closed";
    }

    if (!adventurer.tradePlaced)
    {
        auto* PStorage = PChar->getStorage(xi::Container::Inventory);
        for (uint8 slot = 1; slot <= PStorage->GetSize(); ++slot)
        {
            const auto* PItem = PStorage->GetItem(slot);
            if (PItem != nullptr && PItem->getID() == adventurer.tradeItem && PItem->getQuantity() >= adventurer.tradeCount && !isWorn(PChar, PItem))
            {
                const auto packet      = makePacket<GP_CLI_COMMAND_TRADE_LIST>();
                auto*      fields      = packet->as<GP_CLI_COMMAND_TRADE_LIST>();
                fields->TradeIndex     = 1; // The first one is for gil
                fields->ItemNum        = adventurer.tradeCount;
                fields->ItemNo         = adventurer.tradeItem;
                fields->ItemIndex      = slot;
                adventurer.tradePlaced = true;
                send(PSession, *packet);
                return "open";
            }
        }

        answerTrade(PSession, GP_CLI_COMMAND_TRADE_RES_KIND::Cancell);
        return "closed";
    }

    answerTrade(PSession, GP_CLI_COMMAND_TRADE_RES_KIND::Make);
    return "open";
}

// Says yes to a trade that a player asked for, and takes whatever they put in. "none" when nobody asks.
auto acceptTrade(const uint32 charId) -> std::string
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return "none";
    }

    auto* PChar = PSession->PChar.get();
    if (PChar->TradePending.entity.UniqueNo == 0 || PChar->TradePending.initiator)
    {
        return "none";
    }

    const auto isOpen = PChar->activePlayerTradeTransaction() != nullptr;
    answerTrade(PSession, isOpen ? GP_CLI_COMMAND_TRADE_RES_KIND::Make : GP_CLI_COMMAND_TRADE_RES_KIND::Start);
    return "open";
}

void cancelTrade(const uint32 charId)
{
    auto* PSession = onlineSession(charId);
    if (PSession != nullptr && PSession->PChar->TradePending.entity.UniqueNo != 0)
    {
        answerTrade(PSession, GP_CLI_COMMAND_TRADE_RES_KIND::Cancell);
    }
}

// Legs as scripts/globals/adventurers/travel.lua makes them
void startTrip(const uint32 charId, const sol::table& legs)
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end())
    {
        return;
    }

    const auto readPosition = [](const sol::table& place) -> position_t
    {
        return { place.get_or(1, 0.0f), place.get_or(2, 0.0f), place.get_or(3, 0.0f), 0, place.get_or<uint8>(4, 0) };
    };

    std::deque<Leg> trip;
    for (std::size_t index = 1; index <= legs.size(); ++index)
    {
        const sol::table leg = legs[index];
        trip.push_back(Leg{
            .from    = leg.get<xi::ZoneId>("from"),
            .start   = readPosition(leg["start"]),
            .exitId  = leg.get_or<uint32>("exit", 0),
            .to      = leg.get<xi::ZoneId>("to"),
            .arrival = readPosition(leg["arrival"]),
            .seconds = static_cast<uint32>(leg.get_or("seconds", 0.0)),
            .rides   = leg.get_or("rides", false),
        });
    }

    it->second.follow.reset();
    it->second.destination.reset();
    it->second.nextLegAt.reset();
    it->second.travelProgress = timer::now();
    setTrip(it->second, std::move(trip));
}

auto exitsOf(const xi::ZoneId zoneId) -> sol::table
{
    const auto place = [](const position_t& pos) -> sol::table
    {
        return lua.create_table_with(1, pos.x, 2, pos.y, 3, pos.z, 4, pos.rotation);
    };

    auto exits = lua.create_table();
    for (const auto& exit : adventurers::atlas::exitsOf(zoneId))
    {
        exits.add(lua.create_table_with("exit", exit.Id, "to", exit.DestinationZone, "start", place(exit.Origin), "arrival", place(exit.Destination)));
    }

    return exits;
}

// What the item scripts cannot see about a piece of equipment. Nil for anything else.
auto equipment(const uint16 itemId) -> sol::object
{
    const auto* PItem = xi::items::lookup<CItemEquipment>(itemId);
    if (PItem == nullptr || !PItem->isType(ITEM_EQUIPMENT))
    {
        return sol::lua_nil;
    }

    auto info = lua.create_table_with("level", PItem->getReqLvl(), "jobs", PItem->getJobs(), "slots", PItem->getEquipSlotId(), "shield", PItem->IsShield());
    if (PItem->isType(ITEM_WEAPON))
    {
        const auto* PWeapon = static_cast<const CItemWeapon*>(PItem);
        info["skill"]       = PWeapon->getSkillType();
        info["damage"]      = PWeapon->getDamage();
        info["delay"]       = PWeapon->getBaseDelay();
        info["twoHanded"]   = PWeapon->isTwoHanded();
    }

    return info;
}

//
// Crafting, and trading with NPCs
//

// The slot of a stack that has at least one more than was already taken from it
auto findStack(CCharEntity* PChar, const uint16 itemId, const uint32 quantity, std::map<uint8, uint32>& taken) -> uint8
{
    const auto* PStorage = PChar->getStorage(xi::Container::Inventory);
    for (uint8 slot = 1; slot <= PStorage->GetSize(); ++slot)
    {
        const auto* PItem = PStorage->GetItem(slot);
        if (PItem != nullptr && PItem->getID() == itemId && !PItem->isBusy() && !isWorn(PChar, PItem) && PItem->getQuantity() >= taken[slot] + quantity)
        {
            taken[slot] += quantity;
            return slot;
        }
    }

    return 0;
}

// Returns whether it started
auto craft(const uint32 charId, const uint16 crystal, const sol::table& ingredients) -> bool
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || ingredients.size() == 0 || ingredients.size() > 8)
    {
        return false;
    }

    auto*                   PChar  = PSession->PChar.get();
    const auto              packet = makePacket<GP_CLI_COMMAND_COMBINE_ASK>();
    auto*                   fields = packet->as<GP_CLI_COMMAND_COMBINE_ASK>();
    std::map<uint8, uint32> taken;

    fields->Crystal    = crystal;
    fields->CrystalIdx = findStack(PChar, crystal, 1, taken);
    fields->Items      = static_cast<uint8>(ingredients.size());
    if (fields->CrystalIdx == 0)
    {
        return false;
    }

    for (uint8 index = 0; index < fields->Items; ++index)
    {
        fields->ItemNo[index]  = ingredients.get<uint16>(index + 1);
        fields->TableNo[index] = findStack(PChar, fields->ItemNo[index], 1, taken);
        if (fields->TableNo[index] == 0)
        {
            return false;
        }
    }

    send(PSession, *packet);
    return PChar->isCrafting();
}

// items is a list of { item, how many }. Returns false if it does not have them.
auto tradeNpc(const uint32 charId, CLuaBaseEntity* target, const sol::table& items) -> bool
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr || items.size() > 8)
    {
        return false;
    }

    const auto              packet = makePacket<GP_CLI_COMMAND_ITEM_TRANSFER>();
    auto*                   fields = packet->as<GP_CLI_COMMAND_ITEM_TRANSFER>();
    std::map<uint8, uint32> taken;

    fields->UniqueNo = target->GetBaseEntity()->id;
    fields->ActIndex = target->GetBaseEntity()->targid;
    fields->ItemNum  = static_cast<uint8>(items.size());
    for (uint8 index = 0; index < fields->ItemNum; ++index)
    {
        const sol::table entry              = items[index + 1];
        fields->ItemNumTbl[index]           = entry.get<uint32>(2);
        fields->PropertyItemIndexTbl[index] = findStack(PSession->PChar.get(), entry.get<uint16>(1), fields->ItemNumTbl[index], taken);
        if (fields->PropertyItemIndexTbl[index] == 0)
        {
            return false;
        }
    }

    send(PSession, *packet);
    return true;
}

// Sends part of a stack to someone's delivery box. Bonus stats and the maker's name stay on it.
auto mail(const uint32 charId, const uint32 receiverId, const uint16 itemId, const uint32 quantity) -> bool
{
    auto* PSession = onlineSession(charId);
    if (PSession == nullptr)
    {
        return false;
    }

    auto*                   PChar = PSession->PChar.get();
    std::map<uint8, uint32> taken;
    const auto              slot     = findStack(PChar, itemId, quantity, taken);
    const auto              receiver = db::preparedStmt("SELECT charname FROM chars WHERE charid = ?", receiverId);
    if (slot == 0 || !receiver || !receiver->next())
    {
        return false;
    }

    const auto* PItem = PChar->getStorage(xi::Container::Inventory)->GetItem(slot);
    if (PItem->hasFlag(xi::ItemFlag::Exclusive))
    {
        return false;
    }

    return db::transaction(
        [&]
        {
            const auto sent = db::preparedStmt("INSERT INTO delivery_box(charid, charname, box, itemid, itemsubid, quantity, extra, senderid, sender) VALUES(?, ?, 1, ?, ?, ?, ?, ?, ?)",
                                               receiverId,
                                               receiver->get<std::string>("charname"),
                                               itemId,
                                               PItem->getSubID(),
                                               quantity,
                                               PItem->m_extra,
                                               charId,
                                               PChar->getName());

            const auto taking = ItemClaimTransaction::start(PChar);
            if (!sent || !sent->rowsAffected() || !taking || !taking->take(xi::Container::Inventory, slot, quantity) || !taking->commit())
            {
                throw std::runtime_error("could not mail an item");
            }
        });
}

//
// Remembering players
//

auto bondWith(const uint32 charId, const uint32 playerId) -> sol::table
{
    const auto it    = gRoster.find(charId);
    const auto found = it != gRoster.end() && it->second.bonds.contains(playerId);
    const auto bond  = found ? it->second.bonds.at(playerId) : Bond{};
    return lua.create_table_with("isFriend", bond.isFriend, "met", bond.met, "trust", bond.trust, "lastSeen", bond.lastSeen, "relation", bond.relation, "lastTalk", bond.lastTalk);
}

void saveBond(const uint32 charId, const uint32 playerId, const sol::table& values)
{
    const auto it = gRoster.find(charId);
    if (it == gRoster.end())
    {
        return;
    }

    const Bond bond{
        .isFriend = values.get_or("isFriend", false),
        .met      = values.get_or<uint32>("met", 0),
        .trust    = values.get_or<uint32>("trust", 0),
        .lastSeen = values.get_or<uint32>("lastSeen", 0),
        .relation = values.get_or<uint8>("relation", 0),
        .lastTalk = values.get_or<uint32>("lastTalk", 0),
    };

    it->second.bonds[playerId] = bond;
    db::preparedStmt("REPLACE INTO adventurer_bonds(charid, playerid, is_friend, met, trust, last_seen, relation, last_talk) VALUES(?, ?, ?, ?, ?, ?, ?, ?)",
                     charId,
                     playerId,
                     static_cast<uint8>(bond.isFriend),
                     bond.met,
                     bond.trust,
                     bond.lastSeen,
                     bond.relation,
                     bond.lastTalk);
}

// Something worth telling later. playerId is 0 for what it did by itself.
void remember(const uint32 charId, const uint32 playerId, const std::string& kind, const std::string& detail)
{
    if (!gRoster.contains(charId))
    {
        return;
    }

    db::preparedStmt("INSERT INTO adventurer_memories(charid, playerid, kind, detail, happened) VALUES(?, ?, ?, ?, ?)",
                     charId,
                     playerId,
                     kind.substr(0, 16),
                     detail.substr(0, 200),
                     earth_time::timestamp());

    // Old things fade
    db::preparedStmt("DELETE FROM adventurer_memories WHERE charid = ? AND playerid = ? AND id NOT IN "
                     "(SELECT id FROM (SELECT id FROM adventurer_memories WHERE charid = ? AND playerid = ? ORDER BY id DESC LIMIT 40) AS recent)",
                     charId,
                     playerId,
                     charId,
                     playerId);
}

// The newest first: { kind, detail, at }
auto memories(const uint32 charId, const uint32 playerId, const uint32 count) -> sol::table
{
    auto       list = lua.create_table();
    const auto rset = db::preparedStmt("SELECT kind, detail, happened FROM adventurer_memories WHERE charid = ? AND playerid = ? ORDER BY id DESC LIMIT ?", charId, playerId, count);
    while (rset && rset->next())
    {
        list.add(lua.create_table_with("kind", rset->get<std::string>("kind"), "detail", rset->get<std::string>("detail"), "at", rset->get<uint32>("happened")));
    }

    return list;
}

//
// Chat that tools/adventurer_ai.py answers. The game never waits for it.
//

void askAi(const uint32 charId, const uint32 playerId, const std::string& kind, const std::string& scene)
{
    db::preparedStmt("INSERT INTO adventurer_chat(charid, playerid, kind, scene, asked) VALUES(?, ?, ?, ?, ?)", charId, playerId, kind, scene, earth_time::timestamp());
}

// Takes the answers that are ready: { charId, playerId, kind, answer }. The answer is empty when there is none.
auto takeAnswers() -> sol::table
{
    auto       list = lua.create_table();
    const auto rset = db::preparedStmt("SELECT id, charid, playerid, kind, answer FROM adventurer_chat WHERE answered <> 0 ORDER BY id LIMIT 10");
    while (rset && rset->next())
    {
        list.add(lua.create_table_with("charId", rset->get<uint32>("charid"), "playerId", rset->get<uint32>("playerid"), "kind", rset->get<std::string>("kind"), "answer", rset->get<std::string>("answer")));
        db::preparedStmt("DELETE FROM adventurer_chat WHERE id = ?", rset->get<uint32>("id"));
    }

    return list;
}

// Tokens used today and in the last 30 days, when the program was last there, and today by kind of chat
auto aiUsage() -> sol::table
{
    auto       usage = lua.create_table_with("today", 0, "month", 0, "seenAt", 0);
    const auto spent = db::preparedStmt("SELECT COALESCE(SUM(IF(day = UTC_DATE(), tokens_in + tokens_out, 0)), 0) AS today, COALESCE(SUM(tokens_in + tokens_out), 0) AS month "
                                        "FROM adventurer_ai_usage WHERE day > UTC_DATE() - INTERVAL 30 DAY");
    if (spent && spent->next())
    {
        usage["today"] = spent->get<uint32>("today");
        usage["month"] = spent->get<uint32>("month");
    }

    const auto seen = db::preparedStmt("SELECT seen FROM adventurer_ai_state WHERE id = 1");
    if (seen && seen->next())
    {
        usage["seenAt"] = seen->get<uint32>("seen");
    }

    auto       kinds = lua.create_table();
    const auto rows  = db::preparedStmt("SELECT kind, calls, tokens_in, tokens_out, stopped FROM adventurer_ai_usage WHERE day = UTC_DATE() ORDER BY kind");
    while (rows && rows->next())
    {
        kinds.add(lua.create_table_with("kind", rows->get<std::string>("kind"), "calls", rows->get<uint32>("calls"), "read", rows->get<uint32>("tokens_in"), "written", rows->get<uint32>("tokens_out"), "stopped", rows->get<uint32>("stopped")));
    }

    usage["kinds"] = kinds;
    return usage;
}

// The adventurers a player made friends with: { id, name, level, zone, online, sociability, kindness, courage, job }
auto friendsOf(const uint32 playerId) -> sol::table
{
    auto list = lua.create_table();
    for (const auto& [charId, adventurer] : gRoster)
    {
        if (const auto it = adventurer.bonds.find(playerId); it != adventurer.bonds.end() && it->second.isFriend)
        {
            const auto* PSession = onlineSession(charId);
            auto        level    = levelNow(adventurer);
            if (PSession != nullptr)
            {
                level = PSession->PChar->jobs.job[static_cast<uint8>(PSession->PChar->GetMJob())];
            }
            else if (const auto* PPlayer = zoneutils::GetChar(playerId))
            {
                // Friends do not run ahead, see levelFor in bonds.lua
                level = std::max(adventurer.level, std::min<uint8>(level, PPlayer->GetMLevel() + kFriendGap));
            }

            const auto& personality = adventurer.personality;
            list.add(lua.create_table_with("id", charId, "name", adventurer.name, "level", level, "zone", adventurer.zoneId, "online", adventurer.online, "sociability", personality.sociability, "kindness", personality.kindness, "courage", personality.courage, "job", personality.favouriteJob));
        }
    }

    return list;
}

// Brings a friend to a player and into the party, wherever it was. Returns why not, or an empty text.
auto call(const uint32 charId, CLuaBaseEntity* target) -> std::string
{
    const auto it      = gRoster.find(charId);
    auto*      PPlayer = dynamic_cast<CCharEntity*>(target->GetBaseEntity());
    if (it == gRoster.end() || PPlayer == nullptr || PPlayer->loc.zone == nullptr)
    {
        return "unknown";
    }

    if (PPlayer->PParty != nullptr && PPlayer->PParty->IsFull())
    {
        return "full";
    }

    auto& adventurer = it->second;
    auto* PSession   = onlineSession(charId);
    if (PSession != nullptr && PSession->PChar->PParty != nullptr)
    {
        if (PSession->PChar->PParty == PPlayer->PParty)
        {
            return "here";
        }

        if (findCompanion(PSession->PChar.get()) != nullptr)
        {
            return "busy";
        }

        const auto packet = makePacket<GP_CLI_COMMAND_GROUP_LEAVE>();
        send(PSession, *packet);
    }

    setTrip(adventurer, {});
    if (PSession != nullptr && PSession->PChar->loc.zone == PPlayer->loc.zone)
    {
        joinParty(PSession->PChar.get(), PSession, PPlayer);
        return "";
    }

    if (PSession != nullptr)
    {
        forceLogOut(adventurer);
    }

    setZone(adventurer, PPlayer->loc.zone->GetID(), PPlayer->loc.p);
    adventurer.calledBy = PPlayer->id;
    return "";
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
    body.set_function("ability", [](const uint32 charId, CLuaBaseEntity* target, const uint32 abilityId)
                      {
                          sendAction(charId, Action::JobAbility, target->GetBaseEntity(), abilityId);
                      });
    body.set_function("shoot", [](const uint32 charId, CLuaBaseEntity* target)
                      {
                          sendAction(charId, Action::Shoot, target->GetBaseEntity(), 0);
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

    // How far it would have to walk to get there, or -1. What looks close can be a long way around a ledge.
    body.set_function("walkLength", [](const uint32 charId, const float x, const float y, const float z) -> float
                      {
                          const auto* PSession = onlineSession(charId);
                          if (PSession == nullptr || PSession->PChar->loc.zone->navMesh() == nullptr)
                          {
                              return -1.0f;
                          }

                          auto       from  = PSession->PChar->loc.p;
                          const auto route = PSession->PChar->loc.zone->navMesh()->findPath(from, position_t{ x, y, z, 0, 0 }, 0.0f, AvoidLinks::No);
                          if (!route || route->isPartial)
                          {
                              return -1.0f;
                          }

                          auto length = 0.0f;
                          for (const auto& point : route->points)
                          {
                              length += distance(from, point.position);
                              from = point.position;
                          }

                          return length;
                      });

    // Where to stand while it fights
    body.set_function("fightFrom", [](const uint32 charId, const float x, const float y, const float z)
                      {
                          if (const auto it = gRoster.find(charId); it != gRoster.end())
                          {
                              it->second.fightSpot = position_t{ x, y, z, 0, 0 };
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
                              it->second.nextLegAt.reset();
                              setTrip(it->second, walkingTrip(it->second.zoneId, zoneId));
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

    map.set_function("exits", &exitsOf);
    map.set_function("huntingGrounds", [](const xi::ZoneId from, const uint8 level, const uint8 count) -> sol::table
                     {
                         auto list = lua.create_table();
                         for (const auto zoneId : adventurers::atlas::huntingGrounds(from, level, count))
                         {
                             list.add(static_cast<uint16>(zoneId));
                         }

                         return list;
                     });
    map.set_function("block", &adventurers::atlas::block);
    map.set_function("canRide", &adventurers::atlas::canRide);
    map.set_function("equipment", &equipment);

    body.set_function("talk", [](const uint32 charId, CLuaBaseEntity* target)
                      {
                          sendAction(charId, Action::Talk, target->GetBaseEntity(), 0);
                      });
    body.set_function("tell", [](const uint32 charId, CLuaBaseEntity* target, const std::string& message)
                      {
                          auto* PSession = onlineSession(charId);
                          auto* PTarget  = dynamic_cast<CCharEntity*>(target->GetBaseEntity());
                          if (PSession != nullptr && PTarget != nullptr)
                          {
                              PTarget->pushPacket<GP_SERV_COMMAND_CHAT_STD>(PSession->PChar.get(), MESSAGE_TELL, message);
                          }
                      });
    body.set_function("startTrip", &startTrip);
    body.set_function("buy", &buy);
    body.set_function("buyFromGuild", &buyFromGuild);
    body.set_function("craft", &craft);
    body.set_function("tradeNpc", &tradeNpc);
    body.set_function("acceptTrade", &acceptTrade);
    body.set_function("mail", &mail);
    body.set_function("bond", &bondWith);
    body.set_function("saveBond", &saveBond);
    body.set_function("friendsOf", &friendsOf);
    body.set_function("remember", &remember);
    body.set_function("memories", &memories);
    body.set_function("askAi", &askAi);
    body.set_function("takeAnswers", &takeAnswers);
    body.set_function("aiUsage", &aiUsage);
    body.set_function("call", &call);
    body.set_function("pick", [](const uint32 charId, const uint32 option)
                      {
                          if (const auto it = gRoster.find(charId); it != gRoster.end())
                          {
                              it->second.eventOption = option;
                          }
                      });
    body.set_function("online", []() -> sol::table
                      {
                          auto list = lua.create_table();
                          for (const auto& [charId, adventurer] : gRoster)
                          {
                              if (adventurer.online)
                              {
                                  list.add(charId);
                              }
                          }

                          return list;
                      });
    body.set_function("sell", &sell);
    body.set_function("treasure", &treasure);
    body.set_function("answerTreasure", &answerTreasure);
    body.set_function("offerTrade", &offerTrade);
    body.set_function("continueTrade", &continueTrade);
    body.set_function("cancelTrade", &cancelTrade);
    body.set_function("rest", &rest);
    body.set_function("leaveParty", &leaveParty);
    body.set_function("learnJob", &learnJob);
    body.set_function("changeJob", &changeJob);
    body.set_function("setFavourites", &setFavourites);
    body.set_function("recast", &recast);
    body.set_function("everybody", &everybody);
    body.set_function("dress", &dress);
    body.set_function("favourites", &favourites);
    body.set_function("undecided", &undecided);
    body.set_function("canUse", &canUse);
    body.set_function("setBlueMagic", &setBlueMagic);
    body.set_function("spendMerits", &spendMerits);
    body.set_function("spendJobPoints", &spendJobPoints);
    body.set_function("earnMerits", &earnMerits);
    body.set_function("say", &say);
    body.set_function("findPrey", &findPrey);
    body.set_function("findAttackers", &findAttackers);
    body.set_function("setErrand", &setErrand);
    body.set_function("mindOf", [](const uint32 charId) -> sol::object
                      {
                          if (onlineSession(charId) == nullptr)
                          {
                              return sol::lua_nil;
                          }

                          return gRoster.at(charId).mind;
                      });
    body.set_function("whereIs", [](const uint32 charId) -> xi::ZoneId
                      {
                          const auto it = gRoster.find(charId);
                          if (it == gRoster.end())
                          {
                              return xi::ZoneId::Unknown;
                          }

                          return it->second.zoneId;
                      });
    body.set_function("standStill", [](const uint32 charId, const uint32 seconds)
                      {
                          const auto it = gRoster.find(charId);
                          if (it != gRoster.end())
                          {
                              it->second.standStillUntil = timer::now() + std::chrono::seconds(seconds);
                          }
                      });
    body.set_function("isAdventurer", [](const uint32 charId) -> bool
                      {
                          return gRoster.contains(charId);
                      });
}

} // namespace

namespace adventurers
{

void init(MapNetworking& networking, const bool populate)
{
    gNetworking = &networking;
    gPopulate   = populate;
    gRoster.clear();
    gLastPlayerSeen.clear();
    gNextPlayerTick.clear();
    gCost = {};

    const auto rset = db::preparedStmt("SELECT a.*, c.accid, c.charname, c.pos_zone, s.mlvl FROM adventurers AS a INNER JOIN chars AS c ON c.charid = a.charid INNER JOIN char_stats AS s ON s.charid = a.charid");
    while (rset && rset->next())
    {
        const auto charId = rset->get<uint32>("charid");
        auto&      entry  = gRoster[charId];
        entry.charId      = charId;
        entry.accountId   = rset->get<uint32>("accid");
        entry.name        = rset->get<std::string>("charname");
        entry.zoneId      = static_cast<xi::ZoneId>(rset->get<uint16>("pos_zone"));
        entry.homeZone    = static_cast<xi::ZoneId>(rset->get<uint16>("home_zone"));
        entry.level       = std::max<uint8>(rset->get<uint8>("mlvl"), 1);
        entry.lastSeen    = rset->get<uint32>("last_seen");
        entry.errand      = rset->get<std::string>("errand");
        entry.errandSince = rset->get<uint32>("errand_since");
        entry.trip        = readTrip(rset->get<std::string>("trip"));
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

    const auto bonds = db::preparedStmt("SELECT * FROM adventurer_bonds");
    while (bonds && bonds->next())
    {
        if (const auto it = gRoster.find(bonds->get<uint32>("charid")); it != gRoster.end())
        {
            it->second.bonds[bonds->get<uint32>("playerid")] = Bond{
                .isFriend = bonds->get<uint8>("is_friend") != 0,
                .met      = bonds->get<uint32>("met"),
                .trust    = bonds->get<uint32>("trust"),
                .lastSeen = bonds->get<uint32>("last_seen"),
                .relation = bonds->get<uint8>("relation"),
                .lastTalk = bonds->get<uint32>("last_talk"),
            };
        }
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
                             .homeZone     = static_cast<xi::ZoneId>(table.get_or<uint16>("home", 0)),
                             .level        = table.get_or<uint8>("level", 1),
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
    lua.set_function("GetAdventurerId",
                     [](const std::string& name) -> sol::optional<uint32>
                     {
                         const auto it = std::ranges::find_if(gRoster,
                                                              [&](const auto& entry)
                                                              {
                                                                  return entry.second.name == name;
                                                              });
                         if (it == gRoster.end())
                         {
                             return sol::nullopt;
                         }

                         return it->first;
                     });

    registerBody();

    const sol::object start = lua["xi"]["adventurers"]["onStart"];
    if (start.is<sol::protected_function>())
    {
        const auto result = start.as<sol::protected_function>()();
        if (!result.valid())
        {
            const sol::error err = result;
            ShowErrorFmt("Adventurers could not start: {}", err.what());
        }
    }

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
    const auto isTrait     = [](const uint8 value)
    {
        return value <= 100;
    };

    if (!isValidName(params.name) || params.level < 1 || params.level > highestLevel() || race < 1 || race > 8 || face > 15 || size > 2 || nation > 2 ||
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

    Adventurer adventurer{
        .name        = params.name,
        .zoneId      = params.zoneId,
        .homeZone    = params.homeZone,
        .level       = params.level,
        .lastSeen    = earth_time::timestamp(),
        .personality = personality,
    };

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
            require(db::preparedStmt("INSERT INTO char_stats(charid, mjob, mlvl) VALUES(?, ?, ?)", adventurer.charId, personality.favouriteJob, params.level));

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

            require(saveJobLevel(adventurer.charId, personality.favouriteJob, params.level));

            require(db::preparedStmt("INSERT INTO adventurers(charid, courage, kindness, curiosity, patience, sociability, favourite_job, second_job, home_zone, last_seen) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                                     adventurer.charId,
                                     personality.courage,
                                     personality.kindness,
                                     personality.curiosity,
                                     personality.patience,
                                     personality.sociability,
                                     personality.favouriteJob,
                                     personality.secondJob,
                                     params.homeZone,
                                     adventurer.lastSeen));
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
    deleteSessionRow(it->second);

    // A trigger on `chars` clears the other character tables
    db::preparedStmt("DELETE FROM adventurer_bonds WHERE charid = ?", charId);
    db::preparedStmt("DELETE FROM adventurer_memories WHERE charid = ?", charId);
    db::preparedStmt("DELETE FROM adventurer_chat WHERE charid = ?", charId);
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

void onChat(CCharEntity* PChar, const std::string& message, const Hearing hearing, const std::string& recipient)
{
    if (gNetworking == nullptr || gRoster.empty() || PChar->loc.zone == nullptr)
    {
        return;
    }

    const auto lower = [](std::string text) -> std::string
    {
        std::ranges::transform(text,
                               text.begin(),
                               [](const unsigned char c)
                               {
                                   return static_cast<char>(std::tolower(c));
                               });
        return text;
    };

    // One answers: whoever is named, else someone in the party, else the nearest
    const auto  text      = lower(message);
    Adventurer* listener  = nullptr;
    uint32      bestScore = 0;
    for (auto& [charId, adventurer] : gRoster)
    {
        auto* PSession = onlineSession(charId);
        if (PSession == nullptr)
        {
            continue;
        }

        const auto* PListener = PSession->PChar.get();
        const auto  name      = lower(PListener->getName());
        const auto  inParty   = PChar->PParty != nullptr && PListener->PParty == PChar->PParty;
        const auto  here      = PListener->loc.zone == PChar->loc.zone;
        const auto  away      = distance(PListener->loc.p, PChar->loc.p);
        const auto  hears     = (hearing == Hearing::Say && here && away <= kHearingDistance) ||
                                (hearing == Hearing::Party && inParty) ||
                                (hearing == Hearing::Tell && name == lower(recipient));
        if (!hears)
        {
            continue;
        }

        uint32 score = 1;
        if (here)
        {
            score += 100 - std::min(static_cast<uint32>(away), 100U);
        }

        if (inParty)
        {
            score += 1000;
        }

        if (text.find(name) != std::string::npos)
        {
            score += 10000;
        }

        if (score > bestScore)
        {
            listener  = &adventurer;
            bestScore = score;
        }
    }

    // A friend far away hears a tell too
    if (listener == nullptr && hearing == Hearing::Tell)
    {
        for (const auto& [charId, adventurer] : gRoster)
        {
            const sol::object ears = lua["xi"]["adventurers"]["onHearFar"];
            if (lower(adventurer.name) == lower(recipient) && ears.is<sol::protected_function>())
            {
                const auto result = ears.as<sol::protected_function>()(charId, CLuaBaseEntity(PChar), text);
                if (!result.valid())
                {
                    const sol::error err = result;
                    ShowErrorFmt("Adventurer {} could not answer: {}", adventurer.name, err.what());
                }

                return;
            }
        }
    }

    const sol::object ears = lua["xi"]["adventurers"]["onHear"];
    if (listener == nullptr || !listener->mind.valid() || !ears.is<sol::protected_function>())
    {
        return;
    }

    auto*      PListener = onlineSession(listener->charId)->PChar.get();
    const auto result    = ears.as<sol::protected_function>()(CLuaBaseEntity(PListener), listener->mind, CLuaBaseEntity(PChar), text, hearing == Hearing::Tell);
    if (!result.valid())
    {
        const sol::error err = result;
        ShowErrorFmt("Adventurer {} could not answer: {}", PListener->getName(), err.what());
    }
}

// Somebody may want to write to a player, from wherever they are
void thinkOfPlayers(CZone* PZone, const timer::time_point tick)
{
    const sol::object brain = lua["xi"]["adventurers"]["onPlayerTick"];
    if (!brain.is<sol::protected_function>())
    {
        return;
    }

    std::vector<CCharEntity*> due;
    PZone->ForEachChar([&](CCharEntity* PChar)
                       {
                           if (!gRoster.contains(PChar->id) && PChar->status == xi::Status::Normal && tick >= gNextPlayerTick[PChar->id])
                           {
                               due.push_back(PChar);
                           }
                       });

    for (auto* PChar : due)
    {
        gNextPlayerTick[PChar->id] = tick + kPlayerInterval;
        const auto result          = brain.as<sol::protected_function>()(CLuaBaseEntity(PChar));
        if (!result.valid())
        {
            const sol::error err       = result;
            gNextPlayerTick[PChar->id] = tick + 30s;
            ShowErrorFmt("Adventurers could not think of {}: {}", PChar->getName(), err.what());
        }
    }
}

void onZoneTick(CZone* PZone, const timer::time_point tick)
{
    if (gNetworking == nullptr || (gRoster.empty() && !gPopulate))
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
        if (!adventurer.online && adventurer.keepPartyUntil && tick >= *adventurer.keepPartyUntil)
        {
            deleteSessionRow(adventurer);
        }

        if (!adventurer.online && adventurer.calledBy == 0 && !adventurer.keepPartyUntil && !(playersIn && adventurer.zoneId == zoneId))
        {
            travelUnseen(adventurer, tick);
            if (adventurer.trip.empty())
            {
                planUnseen(adventurer, tick);
            }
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
        else if (playersIn && !loggedIn && tick >= adventurer.retryLoginAt && (adventurer.calledBy != 0 || adventurer.keepPartyUntil || hasRoom(zoneId, true)))
        {
            worked   = true;
            loggedIn = true;
            logIn(adventurer, PZone, tick);
        }
    }

    if (playersIn)
    {
        thinkOfPlayers(PZone, tick);
    }

    // The world fills up one adventurer at a time
    if (gPopulate && playersIn && !loggedIn)
    {
        const sol::object populate = lua["xi"]["adventurers"]["populate"];
        gPopulate                  = false;
        if (populate.is<sol::protected_function>())
        {
            const auto wanted  = settings::get<uint32>("main.ADVENTURER_COUNT");
            const auto present = static_cast<uint32>(gRoster.size());
            const auto result  = populate.as<sol::protected_function>()(wanted > present);
            if (!result.valid())
            {
                const sol::error err = result;
                ShowErrorFmt("Adventurers could not be created: {}", err.what());
            }

            gPopulate = result.valid() && result.get<bool>();
        }
    }

    if (worked)
    {
        reportCost(std::chrono::steady_clock::now() - startedAt, tick);
    }
}

} // namespace adventurers
