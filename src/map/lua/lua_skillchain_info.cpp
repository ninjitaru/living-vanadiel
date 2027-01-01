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

#include "lua_skillchain_info.h"

#include "data/enums/skillchain_type.h"
#include "data/enums/status_effect.h"
#include "entities/char_entity.h"
#include "lua_base_entity.h"
#include "luautils.h"
#include "status_effect.h"
#include "status_effect_container.h"
#include "utils/battleutils.h"
#include "utils/charutils.h"
#include "weapon_skill.h"

#include <chrono>
#include <list>

namespace
{

constexpr auto kTooEarly = 3s; // after the last weapon skill

auto propertiesOf(const CWeaponSkill* PSkill) -> std::list<xi::SkillchainType>
{
    return {
        static_cast<xi::SkillchainType>(PSkill->getPrimarySkillchain()),
        static_cast<xi::SkillchainType>(PSkill->getSecondarySkillchain()),
        static_cast<xi::SkillchainType>(PSkill->getTertiarySkillchain()),
    };
}

auto secondsOf(const timer::duration duration) -> double
{
    return std::chrono::duration<double>(duration).count();
}

// What the client lists for the weapons in hand: { { id, name, skill, chains, isAoE } }
auto weaponSkills(const CLuaBaseEntity* entity) -> sol::table
{
    auto  list  = lua.create_table();
    auto* PChar = dynamic_cast<CCharEntity*>(entity->GetBaseEntity());
    if (PChar == nullptr)
    {
        return list;
    }

    for (uint16 id = 1; id < MAX_WEAPONSKILL_ID; ++id)
    {
        auto* PSkill = battleutils::GetWeaponSkill(id);
        if (PSkill != nullptr && charutils::hasWeaponSkill(PChar, id) != 0)
        {
            list.add(lua.create_table_with("id", id, "name", PSkill->getName(), "skill", PSkill->getSkillLevel(), "type", PSkill->getType(), "chains", PSkill->getPrimarySkillchain() != 0, "isAoE", PSkill->isAoE()));
        }
    }

    return list;
}

// The open skillchain on a target, or nil: { type, level, count, readyIn, closesIn }. Level 0 is a single weapon skill so far.
auto window(const CLuaBaseEntity* target) -> sol::object
{
    const auto* PTarget = dynamic_cast<CBattleEntity*>(target->GetBaseEntity());
    if (PTarget == nullptr)
    {
        return sol::lua_nil;
    }

    const auto* PEffect = PTarget->StatusEffectContainer->GetStatusEffect(xi::StatusEffect::Skillchain, 0);
    if (PEffect == nullptr)
    {
        return sol::lua_nil;
    }

    const auto now      = timer::now();
    const auto closesIn = secondsOf(PEffect->GetStartTime() + PEffect->GetDuration() - now);
    if (closesIn <= 0.0)
    {
        return sol::lua_nil;
    }

    const auto level = PEffect->GetTier();
    uint16     type  = 0;
    if (level > 0)
    {
        type = PEffect->GetPower();
    }

    return lua.create_table_with("type", type, "level", level, "count", PEffect->GetSubPower(), "readyIn", std::max(0.0, secondsOf(PEffect->GetStartTime() + kTooEarly - now)), "closesIn", closesIn);
}

auto describe(const xi::SkillchainType type) -> std::tuple<uint8, uint8>
{
    return { static_cast<uint8>(type), battleutils::GetSkillchainTier(type) };
}

// What a weapon skill would make of the open skillchain, once it is not too early any more: type, level. 0 when it does not link.
auto linkWith(const CLuaBaseEntity* target, const uint16 skillId) -> std::tuple<uint8, uint8>
{
    const auto* PTarget = dynamic_cast<CBattleEntity*>(target->GetBaseEntity());
    const auto* PSkill  = battleutils::GetWeaponSkill(skillId);
    if (PTarget == nullptr || PSkill == nullptr)
    {
        return describe(xi::SkillchainType::None);
    }

    // Every effect is older than its waiting time by then
    return describe(battleutils::FormSkillchain(battleutils::GetResonance(PTarget, timer::now() + kTooEarly + 1s), propertiesOf(PSkill)));
}

// What two weapon skills make one after the other: type, level
auto combine(const uint16 openerId, const uint16 closerId) -> std::tuple<uint8, uint8>
{
    const auto* POpener = battleutils::GetWeaponSkill(openerId);
    const auto* PCloser = battleutils::GetWeaponSkill(closerId);
    if (POpener == nullptr || PCloser == nullptr)
    {
        return describe(xi::SkillchainType::None);
    }

    return describe(battleutils::FormSkillchain(propertiesOf(POpener), propertiesOf(PCloser)));
}

// What a weapon skill would make of a skillchain of this type: type, level
auto extend(const uint8 type, const uint16 skillId) -> std::tuple<uint8, uint8>
{
    const auto* PSkill = battleutils::GetWeaponSkill(skillId);
    if (PSkill == nullptr)
    {
        return describe(xi::SkillchainType::None);
    }

    return describe(battleutils::FormSkillchain({ static_cast<xi::SkillchainType>(type) }, propertiesOf(PSkill)));
}

} // namespace

void lua_skillchain_info::Register()
{
    auto info = lua.create_named_table("SkillchainInfo");
    info.set_function("weaponSkills", &weaponSkills);
    info.set_function("window", &window);
    info.set_function("link", &linkWith);
    info.set_function("combine", &combine);
    info.set_function("extend", &extend);
}
