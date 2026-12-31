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

#pragma once

#include "common/cbasetypes.h"
#include "common/types/maybe.h"
#include "data/datasets/zones/settings/dataset.h"
#include "data/enums/zone.h"

#include <string>
#include <vector>

// What adventurers know about the world: where monsters live and how to walk there.
// It comes from the zone data files, each read the first time it is needed.
namespace adventurers::atlas
{

struct Leg
{
    xi::ZoneId             from{};
    xi::data::ZoneLineData exit{};
};

// Only outdoor areas and dungeons, never cities
auto isWild(xi::ZoneId zoneId) -> bool;

auto exitsOf(xi::ZoneId zoneId) -> const std::vector<xi::data::ZoneLineData>&;

// Whether chocobos and mounts are allowed
auto canRide(xi::ZoneId zoneId) -> bool;

// Whether enough ordinary monsters there suit someone of this level
auto isHuntingGround(xi::ZoneId zoneId, uint8 level) -> bool;

// The closest one on foot, which can be the zone itself
auto findHuntingGround(xi::ZoneId from, uint8 level) -> Maybe<xi::ZoneId>;

// The closest few, and the closest city
auto huntingGrounds(xi::ZoneId from, uint8 level, uint8 count) -> std::vector<xi::ZoneId>;
auto findCity(xi::ZoneId from) -> Maybe<xi::ZoneId>;

// Leaves an exit out of every route, because of a lock that the zone data does not know
void block(xi::ZoneId from, xi::ZoneId to);

// The closest wild zone with this monster, by its name in the zone data
auto findMonster(xi::ZoneId from, const std::string& name) -> Maybe<xi::ZoneId>;

// The exits to take, in order. Empty if it cannot be walked.
auto findRoute(xi::ZoneId from, xi::ZoneId to) -> std::vector<Leg>;

} // namespace adventurers::atlas
