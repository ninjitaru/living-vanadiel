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

#include "safespot.h"

#include "ai/ai_container.h"
#include "common/utils.h"
#include "data/enums/detects.h"
#include "data/enums/mob_mod.h"
#include "entities/char_entity.h"
#include "entities/mob_entity.h"
#include "navmesh/navmesh.h"
#include "utils/mobutils.h"
#include "zone.h"

#include <algorithm>
#include <array>
#include <limits>
#include <vector>

namespace
{

constexpr float kElbowRoom = 15.0f; // Yalms further than a monster notices, because they walk around
constexpr uint8 kTries     = 16;    // places to look at in each circle

// Yalms to go at most, nearest first
constexpr std::array kCircles = { 20.0f, 40.0f, 70.0f, 110.0f, 160.0f, 220.0f };

struct Danger
{
    position_t pos{};
    float      reach{};
};

auto noticesFrom(CMobEntity* PMob) -> float
{
    const auto detects = static_cast<xi::Detects>(PMob->getMobMod(xi::MobMod::Detection));
    float      reach   = 0.0f;
    if ((detects & xi::Detects::Sight) != xi::Detects::None)
    {
        reach = PMob->getMobMod(xi::MobMod::SightRange);
    }

    if ((detects & xi::Detects::Hearing) != xi::Detects::None)
    {
        reach = std::max<float>(reach, PMob->getMobMod(xi::MobMod::SoundRange));
    }

    return reach + kElbowRoom;
}

// The ones that attack by themselves. Whoever is fighting already has something else to do.
auto findDangers(const CCharEntity* PChar) -> std::vector<Danger>
{
    std::vector<Danger> dangers;
    PChar->loc.zone->ForEachMob(
        [&](CMobEntity* PMob)
        {
            const bool attacks = (PMob->m_Aggro || PMob->getMobMod(xi::MobMod::AlwaysAggro) != 0) && PMob->getMobMod(xi::MobMod::NoAggro) == 0;
            if (attacks && PMob->PInstance == PChar->PInstance && PMob->allegiance == xi::Allegiance::Mob && PMob->PMaster == nullptr &&
                PMob->PAI->IsSpawned() && PMob->isAlive() && !PMob->PAI->IsEngaged() && mobutils::IsAggroLevel(PMob, PChar->GetMLevel()))
            {
                // After a fight they walk back to their own place
                dangers.push_back({ PMob->loc.p, noticesFrom(PMob) });
                dangers.push_back({ PMob->m_SpawnPoint, noticesFrom(PMob) });
            }
        });

    return dangers;
}

// Yalms left before the first one notices. Below 0 one does.
auto roomAt(const position_t& pos, const std::vector<Danger>& dangers) -> float
{
    float room = std::numeric_limits<float>::max();
    for (const auto& danger : dangers)
    {
        room = std::min(room, distance(pos, danger.pos) - danger.reach);
    }

    return room;
}

} // namespace

auto safespot::find(const CCharEntity* PChar) -> Maybe<position_t>
{
    TracyZoneScoped;

    const auto dangers = findDangers(PChar);
    if (roomAt(PChar->loc.p, dangers) >= 0.0f)
    {
        return PChar->loc.p;
    }

    auto* navMesh = PChar->loc.zone->navMesh();
    if (navMesh == nullptr || PChar->PBattlefield != nullptr)
    {
        return std::nullopt;
    }

    for (const auto circle : kCircles)
    {
        Maybe<position_t> best;
        float             most = 0.0f;
        for (uint8 attempt = 0; attempt < kTries; ++attempt)
        {
            const auto spot = navMesh->findRandomPosition(PChar->loc.p, circle);
            if (!spot)
            {
                return std::nullopt;
            }

            if (const auto room = roomAt(*spot, dangers); room > most)
            {
                best = spot;
                most = room;
            }
        }

        if (best)
        {
            best->rotation = PChar->loc.p.rotation;
            return best;
        }
    }

    return std::nullopt;
}
