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
#include "common/mmo.h"
#include "common/timer.h"

#include "data/enums/zone.h"

#include <memory>
#include <string>
#include <vector>

class CCharEntity;
class CPathFind;
class CZone;
class MapNetworking;

// Adventurers are real characters with a session that no client is attached to.
// See docs/living-adventurers/design.md
namespace adventurers
{

struct CreateParams
{
    std::string name;
    uint8       race{ 1 };
    uint8       face{ 0 };
    uint8       size{ 0 };
    uint8       job{ 1 };
    uint8       nation{ 0 };
    xi::ZoneId  zoneId{};
    position_t  pos{};
};

void init(MapNetworking& networking);

// Call before the session container goes away
void shutdown();

// Saves a new account and character. Returns its character id, or 0.
auto create(const CreateParams& params) -> uint32;

// Logs an adventurer out and deletes its account and character.
auto remove(uint32 charId) -> bool;

auto isAdventurer(uint32 charId) -> bool;
auto isOnline(uint32 charId) -> bool;

// Runs at the end of every zone tick
void onZoneTick(CZone* PZone, timer::time_point tick);

} // namespace adventurers
