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
#include "common/types/maybe.h"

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

// Traits run from 0 to 100. Nothing changes these after creation.
struct Personality
{
    uint8 courage{};
    uint8 kindness{};
    uint8 curiosity{};
    uint8 patience{};
    uint8 sociability{};
    uint8 favouriteJob{};
    uint8 secondJob{};
};

// Whatever is left empty is rolled at random
struct CreateParams
{
    std::string  name;
    Maybe<uint8> race;
    Maybe<uint8> face;
    Maybe<uint8> size;
    Maybe<uint8> nation;
    Maybe<uint8> courage;
    Maybe<uint8> kindness;
    Maybe<uint8> curiosity;
    Maybe<uint8> patience;
    Maybe<uint8> sociability;
    Maybe<uint8> favouriteJob;
    Maybe<uint8> secondJob;
    xi::ZoneId   homeZone{}; // it stays there until a player has met it
    uint8        level{ 1 };
    xi::ZoneId   zoneId{};
    position_t   pos{};
};

// populate creates the adventurers of scripts/globals/adventurers/people.lua that are missing
void init(MapNetworking& networking, bool populate);

// Call before the session container goes away
void shutdown();

// Saves a new account and character. Returns its character id, or 0.
auto create(const CreateParams& params) -> uint32;

// Logs an adventurer out and deletes its account and character.
auto remove(uint32 charId) -> bool;

auto isAdventurer(uint32 charId) -> bool;
auto isOnline(uint32 charId) -> bool;

enum class Hearing : uint8
{
    Say,
    Party,
    Tell,
};

// A player said something. recipient is only used by a tell.
void onChat(CCharEntity* PChar, const std::string& message, Hearing hearing, const std::string& recipient = {});

// Lets the scripts decide whether somebody writes to the players in this zone
void thinkOfPlayers(CZone* PZone, timer::time_point tick);

// Runs at the end of every zone tick
void onZoneTick(CZone* PZone, timer::time_point tick);

} // namespace adventurers
