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

#include "atlas.h"

#include "common/tracy.h"
#include "common/types/fn.h"
#include "data/datasets/zones/mobs/dataset.h"
#include "data/enums/mob_type.h"
#include "data/enums/zone_misc.h"
#include "data/enums/zone_type.h"
#include "data/loader.h"

#include <algorithm>
#include <map>
#include <queue>
#include <set>

namespace
{

using SettingsDataset = xi::data::datasets::zones::settings::Dataset;
using MobsDataset     = xi::data::datasets::zones::mobs::Dataset;

// Spawns from this far below to this far above a level are worth hunting
constexpr int32  kLevelsBelow = 3;
constexpr int32  kLevelsAbove = 1;
constexpr uint32 kEnoughPrey  = 15;

struct Spawns
{
    std::map<uint8, uint32> perLevel; // ordinary monsters, by lowest level
    std::set<std::string>   names;
};

std::map<xi::ZoneId, xi::data::ZoneSettings> gSettings;
std::map<xi::ZoneId, Spawns>                 gSpawns;
std::set<std::pair<xi::ZoneId, xi::ZoneId>>  gBlocked;

auto settingsOf(const xi::ZoneId zoneId) -> const xi::data::ZoneSettings&
{
    const auto it = gSettings.find(zoneId);
    if (it != gSettings.end())
    {
        return it->second;
    }

    return gSettings.emplace(zoneId, xi::data::loadZoneFile<SettingsDataset>(zoneId).value_or(xi::data::ZoneSettings{})).first->second;
}

auto spawnsOf(const xi::ZoneId zoneId) -> const Spawns&
{
    const auto it = gSpawns.find(zoneId);
    if (it != gSpawns.end())
    {
        return it->second;
    }

    TracyZoneScoped;

    Spawns     spawns;
    const auto mobs = xi::data::loadZoneFile<MobsDataset>(zoneId).value_or(xi::data::Mobs{});
    for (const auto& spawn : mobs.Spawns)
    {
        const auto mobTemplate = mobs.Templates.find(spawn.TemplateName);
        if (mobTemplate == mobs.Templates.end() || !(spawn.Placed || !spawn.Regions.empty()))
        {
            continue;
        }

        spawns.names.insert(mobTemplate->second.DisplayName);
        spawns.names.insert(spawn.TemplateName);

        if (mobTemplate->second.Type == xi::MobType::Normal && spawn.MinLevel > 0)
        {
            ++spawns.perLevel[spawn.MinLevel];
        }
    }

    return gSpawns.emplace(zoneId, std::move(spawns)).first->second;
}

struct Step
{
    xi::ZoneId             previous{};
    xi::data::ZoneLineData exit{};
};

// Walks outwards one zone at a time until wanted says yes. Fills in how each zone was reached.
auto search(const xi::ZoneId from, FnRef<bool(xi::ZoneId)> wanted, std::map<xi::ZoneId, Step>& reached) -> Maybe<xi::ZoneId>
{
    TracyZoneScoped;

    std::queue<xi::ZoneId> queue;
    queue.push(from);
    reached.emplace(from, Step{});

    while (!queue.empty())
    {
        const auto zoneId = queue.front();
        queue.pop();

        if (wanted(zoneId))
        {
            return zoneId;
        }

        for (const auto& exit : settingsOf(zoneId).ZoneLines)
        {
            if (gBlocked.contains({ zoneId, exit.DestinationZone }))
            {
                continue;
            }

            // Mog House doors lead back to the same zone, so those are skipped as already reached
            if (reached.emplace(exit.DestinationZone, Step{ .previous = zoneId, .exit = exit }).second)
            {
                queue.push(exit.DestinationZone);
            }
        }
    }

    return std::nullopt;
}

} // namespace

namespace adventurers::atlas
{

auto isWild(const xi::ZoneId zoneId) -> bool
{
    const auto type    = settingsOf(zoneId).Type;
    const auto hasType = [&](const xi::ZoneType wanted)
    {
        return (type & wanted) != xi::ZoneType::Unknown;
    };

    return (hasType(xi::ZoneType::Outdoors) || hasType(xi::ZoneType::Dungeon)) &&
           !hasType(xi::ZoneType::City) && !hasType(xi::ZoneType::Instanced) && !hasType(xi::ZoneType::Dynamis);
}

auto exitsOf(const xi::ZoneId zoneId) -> const std::vector<xi::data::ZoneLineData>&
{
    return settingsOf(zoneId).ZoneLines;
}

auto canRide(const xi::ZoneId zoneId) -> bool
{
    return (settingsOf(zoneId).Misc & xi::ZoneMisc::Mount) != xi::ZoneMisc::None;
}

auto isHuntingGround(const xi::ZoneId zoneId, const uint8 level) -> bool
{
    if (!isWild(zoneId))
    {
        return false;
    }

    uint32 suitable = 0;
    for (const auto& [spawnLevel, count] : spawnsOf(zoneId).perLevel)
    {
        if (spawnLevel >= level - kLevelsBelow && spawnLevel <= level + kLevelsAbove)
        {
            suitable += count;
        }
    }

    return suitable >= kEnoughPrey;
}

auto findHuntingGround(const xi::ZoneId from, const uint8 level) -> Maybe<xi::ZoneId>
{
    std::map<xi::ZoneId, Step> reached;
    return search(
        from,
        [&](const xi::ZoneId zoneId)
        {
            return isHuntingGround(zoneId, level);
        },
        reached);
}

auto huntingGrounds(const xi::ZoneId from, const uint8 level, const uint8 count) -> std::vector<xi::ZoneId>
{
    std::map<xi::ZoneId, Step> reached;
    std::vector<xi::ZoneId>    found;
    std::ignore = search(
        from,
        [&](const xi::ZoneId zoneId)
        {
            if (isHuntingGround(zoneId, level))
            {
                found.push_back(zoneId);
            }

            return found.size() >= count;
        },
        reached);
    return found;
}

auto findCity(const xi::ZoneId from) -> Maybe<xi::ZoneId>
{
    std::map<xi::ZoneId, Step> reached;
    return search(
        from,
        [&](const xi::ZoneId zoneId)
        {
            return zoneId != from && (settingsOf(zoneId).Type & xi::ZoneType::City) != xi::ZoneType::Unknown;
        },
        reached);
}

void block(const xi::ZoneId from, const xi::ZoneId to)
{
    gBlocked.emplace(from, to);
}

auto findMonster(const xi::ZoneId from, const std::string& name) -> Maybe<xi::ZoneId>
{
    std::map<xi::ZoneId, Step> reached;
    return search(
        from,
        [&](const xi::ZoneId zoneId)
        {
            return isWild(zoneId) && spawnsOf(zoneId).names.contains(name);
        },
        reached);
}

auto findRoute(const xi::ZoneId from, const xi::ZoneId to) -> std::vector<Leg>
{
    std::map<xi::ZoneId, Step> reached;
    std::vector<Leg>           route;

    const auto found = search(
        from,
        [&](const xi::ZoneId zoneId)
        {
            return zoneId == to;
        },
        reached);
    if (!found)
    {
        return route;
    }

    for (auto zoneId = to; zoneId != from; zoneId = reached.at(zoneId).previous)
    {
        const auto& step = reached.at(zoneId);
        route.emplace_back(Leg{ .from = step.previous, .exit = step.exit });
    }

    std::ranges::reverse(route);
    return route;
}

} // namespace adventurers::atlas
