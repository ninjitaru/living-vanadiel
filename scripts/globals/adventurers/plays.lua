-----------------------------------
-- How each job plays, as lists of rules: on whom, when, and what. The first rule that fits wins. Trusts work in a similar way,
-- but these also look at what the rest of the party is doing.
-- A rule is { on, ability or spells or shoots, claim, near, reach, every }:
--   on       returns who to use it on, or nil when it makes no sense now
--   claim    what nobody else should do at the same time
--   near     it only reaches those close by, so first go to whoever still needs it
--   reach    how close that is, in yalms
--   every    seconds before the same rule is used again
-- Abilities need no level here, because the server tells whether someone has them and can use them.
-----------------------------------
require('scripts/globals/adventurers/pets')
require('scripts/globals/adventurers/roles')
require('scripts/globals/adventurers/spellbook')
require('scripts/globals/adventurers/supplies')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.plays = xi.adventurers.plays or {}

local plays     = xi.adventurers.plays
local pets      = xi.adventurers.pets
local roles     = xi.adventurers.roles
local spellbook = xi.adventurers.spellbook
local supplies  = xi.adventurers.supplies

local ja     = xi.jobAbility
local spell  = xi.magic.spell
local effect = xi.effect

local songRange = 9    -- Yalms that songs reach
local rollRange = 7    -- And rolls
local sleepRange = 19  -- Yalms that it reaches
local farthest  = 30   -- Nobody walks further than this for it
local longFight = 25   -- Seconds that make it worth it to get stronger first
local safeRoll  = 5    -- A roll up to this can not go bust on the next one
local goodRoll  = 8    -- And from here on it is not worth the danger

-----------------------------------
-- When. Each returns a function for a rule.
-----------------------------------

-- On itself, while it does not have the effect yet
local function without(wanted, condition)
    return function(adventurer, state)
        if
            not adventurer:hasStatusEffect(wanted) and
            (not condition or condition(adventurer, state))
        then
            return adventurer
        end
    end
end

local function onSelf(condition)
    return function(adventurer, state)
        return condition(adventurer, state) and adventurer or nil
    end
end

local function onTarget(condition)
    return function(adventurer, state)
        return condition(adventurer, state) and state.target or nil
    end
end

local function isNextTo(adventurer, state)
    return adventurer:checkDistance(state.target) <= state.target:getMeleeRange(adventurer) + 0.5
end

local function isLong(adventurer, state)
    return state.lasts > longFight
end

local function isFront(adventurer, state)
    return state.isTank
end

local function fightsFreely(adventurer, state)
    return state.lasts > longFight and not state.isTank and not state.isHunted and adventurer:isEngaged()
end

local function isHurt(percent)
    return function(adventurer, state)
        return (state.isTank or state.isHunted) and state.hpp < percent
    end
end

-- Who should have something that reaches everyone close by, but does not: the one in front first, then those who fight next
-- to it. Nil when everyone has it.
local function whoLacks(adventurer, state, wanted)
    local function lacks(member)
        return member:isAlive() and
            not member:hasStatusEffect(wanted) and
            adventurer:checkDistance(member) < farthest
    end

    local tank = state.fight.tank
    if tank and lacks(tank) then
        return tank
    end

    for _, member in ipairs(state.fight.list) do
        if (member:isEngaged() or #state.fight.list < 3) and lacks(member) then
            return member
        end
    end
end

-----------------------------------
-- Songs: two from each bard with an instrument, chosen for who is there
-----------------------------------

local songs =
{
    [effect.MARCH   ] = { spell.VICTORY_MARCH, spell.ADVANCING_MARCH },
    [effect.MINUET  ] = { spell.VALOR_MINUET_V, spell.VALOR_MINUET_IV, spell.VALOR_MINUET_III, spell.VALOR_MINUET_II, spell.VALOR_MINUET },
    [effect.MADRIGAL] = { spell.BLADE_MADRIGAL, spell.SWORD_MADRIGAL },
    [effect.BALLAD  ] = { spell.MAGES_BALLAD_III, spell.MAGES_BALLAD_II, spell.MAGES_BALLAD },
    [effect.PAEON   ] = { spell.ARMYS_PAEON_VI, spell.ARMYS_PAEON_V, spell.ARMYS_PAEON_IV, spell.ARMYS_PAEON_III, spell.ARMYS_PAEON_II, spell.ARMYS_PAEON },
}

local function countOf(state)
    local fighters = 0
    local casters  = 0
    for _, member in ipairs(state.fight.list) do
        if roles.isBack[member:getMainJob()] then
            casters = casters + 1
        else
            fighters = fighters + 1
        end
    end

    return fighters, casters
end

-- Best first. Those that the bard is too new for are left out, so there are always two if it knows two.
local function chooseSongs(adventurer, state)
    local fighters, casters = countOf(state)
    local wanted = { effect.MARCH, effect.MINUET, effect.MADRIGAL, effect.PAEON }
    if casters >= 2 then
        table.insert(wanted, fighters > casters and 2 or 1, effect.BALLAD)
    end

    local chosen = {}

    -- Without an instrument the second song would only replace the first
    local most = supplies.hasInstrument(adventurer) and 2 or 1
    for _, song in ipairs(wanted) do
        for _, spellId in ipairs(songs[song]) do
            if #chosen < most and spellbook.canCast(adventurer, spellId) then
                table.insert(chosen, song)
                break
            end
        end
    end

    return chosen
end

local function sing(index)
    return
    {
        near   = true,
        every  = 12,
        claim  = string.format('song %u', index),
        on     = function(adventurer, state)
            local song = isLong(adventurer, state) and chooseSongs(adventurer, state)[index]
            return song and whoLacks(adventurer, state, song) or nil
        end,

        spells = function(adventurer, state)
            return songs[chooseSongs(adventurer, state)[index]] or {}
        end,
    }
end

-----------------------------------
-- Rolls: one for attack and one for the kind of party it is
-----------------------------------

-- The numbers a roll should end on and should not, from how strong it is at each
local function luckOf(abilityId)
    local powers  = xi.job_utils.corsair.rollData[abilityId].powers
    local lucky   = 1
    local unlucky = 1
    for number = 2, 10 do
        lucky   = powers[number] > powers[lucky] and number or lucky
        unlucky = powers[number] < powers[unlucky] and number or unlucky
    end

    return lucky, unlucky
end

local function shouldDoubleUp(adventurer)
    local chance = adventurer:getStatusEffect(effect.DOUBLE_UP_CHANCE)
    if not chance then
        return false
    end

    local abilityId = chance:getSourceTypeParam()
    if not xi.job_utils.corsair.rollData[abilityId] then
        return false
    end

    local total          = adventurer:getLocalVar('corsairRollTotal')
    local lucky, unlucky = luckOf(abilityId)
    if total == lucky or total >= goodRoll + (unlucky == goodRoll and 1 or 0) then
        return false
    end

    return total <= safeRoll or total == unlucky
end

-- A roll can not be repeated while it lasts, so everyone who fights has to be in reach at once. Going to whoever is the
-- furthest away ends in the middle of them.
local function furthestWithout(adventurer, state, wanted)
    local found
    local away = 0
    for _, member in ipairs(state.fight.list) do
        local distance = adventurer:checkDistance(member)
        if
            member:isAlive() and
            (member:isEngaged() or #state.fight.list < 3) and
            not member:hasStatusEffect(wanted) and
            distance < farthest and
            distance >= away
        then
            found = member
            away  = distance
        end
    end

    return found
end

local function roll(abilityId, wanted, condition)
    return
    {
        reach   = rollRange,
        near    = true,
        claim   = string.format('roll %u', abilityId),
        ability = abilityId,
        on      = function(adventurer, state)
            if
                isLong(adventurer, state) and
                not adventurer:hasStatusEffect(wanted) and
                not adventurer:hasStatusEffect(effect.BUST) and
                (not condition or condition(adventurer, state))
            then
                return furthestWithout(adventurer, state, wanted) or adventurer
            end
        end,
    }
end

local function hasManyCasters(adventurer, state)
    local fighters, casters = countOf(state)
    return casters >= fighters
end

-----------------------------------
-- Runes: against the element that the monster uses
-----------------------------------

local runes =
{
    [xi.element.FIRE   ] = ja.UNDA,
    [xi.element.ICE    ] = ja.IGNIS,
    [xi.element.WIND   ] = ja.GELUS,
    [xi.element.EARTH  ] = ja.FLABRA,
    [xi.element.THUNDER] = ja.TELLUS,
    [xi.element.WATER  ] = ja.SULPOR,
    [xi.element.LIGHT  ] = ja.TENEBRAE,
    [xi.element.DARK   ] = ja.LUX,
}

local runeEffects = { effect.IGNIS, effect.GELUS, effect.FLABRA, effect.TELLUS, effect.SULPOR, effect.UNDA, effect.LUX, effect.TENEBRAE }

local function countRunes(adventurer)
    local count = 0
    for _, rune in ipairs(runeEffects) do
        count = count + adventurer:countEffect(rune)
    end

    return count
end

local function mostRunes(adventurer)
    local level = adventurer:getMainJob() == xi.job.RUN and adventurer:getMainLvl() or adventurer:getSubLvl()
    return level >= 65 and 3 or (level >= 35 and 2 or 1)
end

-----------------------------------
-- Dances: the TP pays for them, so healing comes before a weapon skill only when someone needs it
-----------------------------------

-- { ability, TP, HP that it gives back, about }, strongest first
local waltzes =
{
    { ja.CURING_WALTZ_V,   800, 900 },
    { ja.CURING_WALTZ_IV,  650, 650 },
    { ja.CURING_WALTZ_III, 500, 400 },
    { ja.CURING_WALTZ_II,  350, 200 },
    { ja.CURING_WALTZ,     200, 90  },
}

local function worstOff(adventurer, state)
    local worst
    for _, member in ipairs(state.fight.list) do
        if
            member:isAlive() and
            adventurer:checkDistance(member) < 18 and
            (not worst or member:getHPP() < worst:getHPP())
        then
            worst = member
        end
    end

    return worst
end

-- The smallest that is enough, or else the best it can pay for
local function chooseWaltz(adventurer, missing)
    local chosen
    for _, waltz in ipairs(waltzes) do
        if
            adventurer:getTP() >= waltz[2] and
            (not chosen or waltz[3] >= missing) and
            AdventurerBody.canUse(adventurer:getID(), waltz[1])
        then
            chosen = waltz[1]
        end
    end

    return chosen
end

local function hasHealer(state)
    for _, member in ipairs(state.fight.list) do
        if roles.isHealer[member:getMainJob()] then
            return true
        end
    end

    return false
end

local function needsSamba(adventurer, state)
    return adventurer:isEngaged() and isLong(adventurer, state)
end

-----------------------------------
-- Arts of a scholar
-----------------------------------

local function isOnlyHealer(adventurer, state)
    for _, member in ipairs(state.fight.list) do
        if
            member:getID() ~= adventurer:getID() and
            (member:getMainJob() == xi.job.WHM or member:getMainJob() == xi.job.RDM)
        then
            return false
        end
    end

    return true
end

local function isWhite(adventurer, state)
    return isOnlyHealer(adventurer, state)
end

local function isBlack(adventurer, state)
    return not isOnlyHealer(adventurer, state)
end

-----------------------------------
-- Geomancy: one sphere around itself for those at the back, and one on the monster for those who hit it
-----------------------------------

local function chooseIndi(adventurer, state)
    local _, casters = countOf(state)
    if casters >= 2 then
        return { spell.INDI_REFRESH, spell.INDI_REGEN, spell.INDI_POISON }
    end

    return { spell.INDI_FURY, spell.INDI_PRECISION, spell.INDI_REGEN, spell.INDI_POISON }
end

local geoSpells = { spell.GEO_FRAILTY, spell.GEO_TORPOR, spell.GEO_POISON }

-----------------------------------
-- Blue magic: chosen before the fight, because only some can be ready at once
-----------------------------------

local blueCures = { spell.PLENILUNE_EMBRACE, spell.MAGIC_FRUIT, spell.WILD_CARROT }
local blueStuns = { spell.HEAD_BUTT }
local blueHits  =
{
    spell.QUADRASTRIKE,
    spell.HEAVY_STRIKE,
    spell.VANITY_DIVE,
    spell.DISSEVERMENT,
    spell.HYSTERIC_BARRAGE,
    spell.FRENETIC_RIP,
    spell.DEATH_SCISSORS,
    spell.SICKLE_SLASH,
    spell.UPPERCUT,
    spell.SMITE_OF_RAGE,
    spell.SCREWDRIVER,
    spell.BLUDGEON,
    spell.BATTLE_DANCE,
    spell.POWER_ATTACK,
    spell.FOOT_KICK,
}

-- The best cure, a stun, what makes it faster, and then whatever hits hardest
local function readyBlueMagic(adventurer)
    local wanted = {}
    local function add(list, most)
        local count = 0
        for _, spellId in ipairs(list) do
            if count < most and spellbook.knows(adventurer, spellId) then
                table.insert(wanted, spellId)
                count = count + 1
            end
        end
    end

    add(blueCures, 1)
    add(blueStuns, 1)
    add({ spell.REFUELING }, 1)
    add(blueHits, 12)
    AdventurerBody.setBlueMagic(adventurer:getID(), wanted)
end

-----------------------------------
-- Other monsters that come for the party: whoever can puts them to sleep until it is their turn
-----------------------------------

local lullabies = { spell.FOE_LULLABY_II, spell.FOE_LULLABY }
local sleeps    = { spell.SLEEP_II, spell.SLEEP }
local sleepy    = { effect.SLEEP_I, effect.SLEEP_II, effect.LULLABY }

local function isAsleep(monster)
    for _, one in ipairs(sleepy) do
        if monster:hasStatusEffect(one) then
            return true
        end
    end

    return false
end

-- Nobody hits it, so it would stay asleep
local function isLeftAlone(monster, state)
    for _, member in ipairs(state.fight.list) do
        local target = member:isEngaged() and member:getTarget()
        if target and target:getID() == monster:getID() then
            return false
        end
    end

    return true
end

-- A monster that should be asleep and is not, or nil
plays.findLoose = function(adventurer, state)
    for _, monster in ipairs(AdventurerBody.findAttackers(adventurer:getID(), farthest)) do
        if
            monster:getID() ~= state.target:getID() and
            (state.fight.tries[string.format('sleep %u', monster:getID())] or 0) < 3 and
            not isAsleep(monster) and
            isLeftAlone(monster, state)
        then
            return monster
        end
    end
end

-- Looking around costs something, so only those who can do something about it look
local function putToSleep(list)
    return
    {
        claim  = 'sleep',
        every  = 4,
        reach  = sleepRange,
        spells = list,
        on     = function(adventurer, state)
            return spellbook.ready(adventurer, list, true) and plays.findLoose(adventurer, state) or nil
        end,

        used   = function(state, found)
            local key = string.format('sleep %u', found.target:getID())
            state.fight.tries[key] = (state.fight.tries[key] or 0) + 1
        end,
    }
end

-- Whether someone who rests should get up for it
plays.canCalm = function(adventurer, state)
    return (spellbook.ready(adventurer, lullabies, true) or spellbook.ready(adventurer, sleeps, true)) ~= nil and
        plays.findLoose(adventurer, state) ~= nil
end

-----------------------------------
-- Bows and guns
-----------------------------------

local function shooting(every)
    return
    {
        shoots = true,
        every  = every,
        on     = function(adventurer, state)
            local away = adventurer:checkDistance(state.target)
            return supplies.canShoot(adventurer) and away < 20 and adventurer:canSee(state.target) and state.target or nil
        end,
    }
end

-----------------------------------
-- The rules, most important first
-----------------------------------

-- Before anything else, for everyone who can
local common =
{
    putToSleep(lullabies),
    putToSleep(sleeps),
}

local shadows = { spell.UTSUSEMI_SAN, spell.UTSUSEMI_NI, spell.UTSUSEMI_ICHI }

local rules =
{
    [xi.job.THF] =
    {
        { ability = ja.SNEAK_ATTACK, on = without(effect.SNEAK_ATTACK, function(adventurer, state)
            return adventurer:isEngaged() and adventurer:getTP() >= 1000 and adventurer:isBehind(state.target)
        end) },

        { ability = ja.TRICK_ATTACK, on = without(effect.TRICK_ATTACK, function(adventurer, state)
            return adventurer:isEngaged() and adventurer:getTP() >= 1000 and state.fight.tank ~= nil and not state.isTank
        end) },
    },

    [xi.job.DRK] =
    {
        { ability = ja.LAST_RESORT, on = without(effect.LAST_RESORT, fightsFreely) },
        { ability = ja.SOULEATER,   on = without(effect.SOULEATER, function(adventurer, state)
            return fightsFreely(adventurer, state) and state.hpp > 75 and hasHealer(state)
        end) },

        { ability = ja.WEAPON_BASH, on = onTarget(function(adventurer, state)
            return state.isBadCast and adventurer:checkDistance(state.target) < 3
        end) },
    },

    [xi.job.SAM] =
    {
        { ability = ja.THIRD_EYE, on = without(effect.THIRD_EYE, function(adventurer, state)
            return state.isTank or state.isHunted
        end) },

        { ability = ja.SEIGAN,    on = without(effect.SEIGAN, isFront) },
        { ability = ja.HASSO,     on = without(effect.HASSO, function(adventurer, state)
            return not state.isTank and adventurer:isEngaged()
        end) },

        { ability = ja.MEDITATE,  on = onSelf(function(adventurer, state)
            return adventurer:isEngaged() and adventurer:getTP() < 1000 and state.lasts > 10
        end) },
    },

    [xi.job.NIN] =
    {
        { spells = shadows,   on = without(effect.COPY_IMAGE, function(adventurer, state)
            return state.isTank or state.isHunted
        end) },

        { ability = ja.YONIN, on = without(effect.YONIN, isFront) },
        { ability = ja.INNIN, on = without(effect.INNIN, fightsFreely) },
    },

    [xi.job.BRD] =
    {
        sing(1),
        sing(2),
    },

    [xi.job.RNG] =
    {
        { ability = ja.SHARPSHOT,     on = without(effect.SHARPSHOT, isLong) },
        { ability = ja.VELOCITY_SHOT, on = without(effect.VELOCITY_SHOT, isLong) },
        { ability = ja.BARRAGE,       on = without(effect.BARRAGE, function(adventurer, state)
            return isLong(adventurer, state) and not state.isHunted
        end) },

        shooting(6),
    },

    [xi.job.COR] =
    {
        { ability = ja.DOUBLE_UP, on = onSelf(shouldDoubleUp) },
        roll(ja.EVOKERS_ROLL, effect.EVOKERS_ROLL, hasManyCasters),
        roll(ja.CHAOS_ROLL,   effect.CHAOS_ROLL),
        roll(ja.SAMURAI_ROLL, effect.SAMURAI_ROLL, function(adventurer, state)
            return not hasManyCasters(adventurer, state)
        end),

        shooting(8),
    },

    [xi.job.GEO] =
    {
        { spells = chooseIndi, on = without(effect.COLURE_ACTIVE) },
        { ability = ja.FULL_CIRCLE, every = 10, on = onSelf(function(adventurer, state)
            local sphere = adventurer:getPet()
            return sphere ~= nil and sphere:checkDistance(state.target) > 7
        end) },

        { spells = geoSpells, every = 10, on = onTarget(function(adventurer, state)
            return isLong(adventurer, state) and not adventurer:hasPet()
        end) },
    },

    [xi.job.BLU] =
    {
        { spells = blueStuns, on = onTarget(function(adventurer, state)
            return state.isBadCast and isNextTo(adventurer, state)
        end) },

        { spells = blueCures, claim = 'blue cure', every = 6, on = function(adventurer, state)
            local worst = worstOff(adventurer, state)
            return worst and worst:getHPP() < (hasHealer(state) and 40 or 65) and worst or nil
        end },

        { spells = { spell.REFUELING }, on = without(effect.HASTE, isLong) },
        { spells = blueHits, every = 8, on = onTarget(function(adventurer, state)
            return not state.isHunted and adventurer:getMPP() > 35 and isNextTo(adventurer, state)
        end) },
    },

    [xi.job.DNC] =
    {
        {
            claim   = 'waltz',
            on      = function(adventurer, state)
                local worst = worstOff(adventurer, state)
                return worst and worst:getHPP() < (hasHealer(state) and 45 or 70) and worst or nil
            end,

            ability = function(adventurer, state, member)
                return chooseWaltz(adventurer, member:getMaxHP() - member:getHP())
            end,
        },

        { ability = ja.VIOLENT_FLOURISH, on = onTarget(function(adventurer, state)
            return state.isBadCast and adventurer:checkDistance(state.target) < 3
        end) },

        { ability = ja.HASTE_SAMBA,     claim = 'samba', on = without(effect.HASTE_SAMBA, function(adventurer, state)
            return needsSamba(adventurer, state) and hasHealer(state) and adventurer:getTP() >= 350
        end) },

        { ability = ja.DRAIN_SAMBA_III, claim = 'samba', on = without(effect.DRAIN_SAMBA, function(adventurer, state)
            return needsSamba(adventurer, state) and not hasHealer(state) and adventurer:getTP() >= 400
        end) },

        { ability = ja.DRAIN_SAMBA_II,  claim = 'samba', on = without(effect.DRAIN_SAMBA, function(adventurer, state)
            return needsSamba(adventurer, state) and not adventurer:hasStatusEffect(effect.HASTE_SAMBA) and adventurer:getTP() >= 250
        end) },

        { ability = ja.DRAIN_SAMBA,     claim = 'samba', on = without(effect.DRAIN_SAMBA, function(adventurer, state)
            return needsSamba(adventurer, state) and not adventurer:hasStatusEffect(effect.HASTE_SAMBA) and adventurer:getTP() >= 100
        end) },

        { ability = ja.BOX_STEP, every = 20, on = onTarget(function(adventurer, state)
            return isLong(adventurer, state) and adventurer:getTP() >= 100 and adventurer:checkDistance(state.target) < 3
        end) },
    },

    [xi.job.SCH] =
    {
        { ability = ja.LIGHT_ARTS,     on = without(effect.LIGHT_ARTS, function(adventurer, state)
            return isWhite(adventurer, state) and not adventurer:hasStatusEffect(effect.ADDENDUM_WHITE)
        end) },

        { ability = ja.ADDENDUM_WHITE, on = without(effect.ADDENDUM_WHITE, isWhite) },
        { ability = ja.DARK_ARTS,      on = without(effect.DARK_ARTS, function(adventurer, state)
            return isBlack(adventurer, state) and not adventurer:hasStatusEffect(effect.ADDENDUM_BLACK)
        end) },

        { ability = ja.ADDENDUM_BLACK, on = without(effect.ADDENDUM_BLACK, isBlack) },
        { ability = ja.SUBLIMATION,    on = onSelf(function(adventurer, state)
            if adventurer:hasStatusEffect(effect.SUBLIMATION_COMPLETE) then
                return adventurer:getMPP() < 60
            end

            return not adventurer:hasStatusEffect(effect.SUBLIMATION_ACTIVATED) and state.hpp > 80 and not state.isHunted
        end) },
    },

    [xi.job.RUN] =
    {
        {
            every   = 5,
            on      = onSelf(function(adventurer, state)
                return countRunes(adventurer) < mostRunes(adventurer)
            end),

            ability = function(adventurer, state)
                return runes[state.fight.element or VanadielDayElement()] or ja.IGNIS
            end,
        },

        { ability = ja.VALLATION,       on = without(effect.VALLATION, function(adventurer, state)
            return state.isBadCast and countRunes(adventurer) > 0 and not adventurer:hasStatusEffect(effect.VALIANCE)
        end) },

        { ability = ja.VALIANCE,        on = without(effect.VALIANCE, function(adventurer, state)
            return state.isBadCast and countRunes(adventurer) > 0 and not adventurer:hasStatusEffect(effect.VALLATION)
        end) },

        { ability = ja.VIVACIOUS_PULSE, on = onSelf(isHurt(50)) },
        { ability = ja.BATTUTA,         on = without(effect.BATTUTA, isHurt(75)) },
        { ability = ja.SWORDPLAY,       on = without(effect.SWORDPLAY, isFront) },
    },
}

-----------------------------------
-- Choosing
-----------------------------------

local function isFree(adventurer, state, claim)
    local taken = claim and state.fight.claims[claim]
    return not taken or taken.who == adventurer:getID() or taken.till <= state.now
end

local function valueOf(value, adventurer, state, who)
    if type(value) == 'function' then
        return value(adventurer, state, who)
    end

    return value
end

-- What a rule comes to right now: { ability or spell, target, near }, or nil
local function resolve(adventurer, state, rule)
    local who = isFree(adventurer, state, rule.claim) and rule.on(adventurer, state)
    if not who then
        return nil
    end

    -- What reaches everyone close by is used on oneself
    local found = { target = rule.near and adventurer or who, near = rule.near and who or nil }
    if rule.shoots then
        found.shoots = true
    elseif rule.ability then
        found.ability = valueOf(rule.ability, adventurer, state, who)
        if
            not found.ability or
            not AdventurerBody.canUse(adventurer:getID(), found.ability)
        then
            return nil
        end
    else
        found.spell = spellbook.ready(adventurer, valueOf(rule.spells, adventurer, state, who), true)
        if not found.spell then
            return nil
        end
    end

    return found
end

-- The first rule of its main job that fits, or else of its support job. mind.playedAt keeps when a rule was used last.
plays.choose = function(adventurer, mind, state)
    mind.playedAt = mind.playedAt or {}
    local mainJob = adventurer:getMainJob()
    local subJob  = adventurer:getSubJob()
    local lists   = { [0] = common, [mainJob] = rules[mainJob] or pets.rules[mainJob], [subJob] = subJob > 0 and (rules[subJob] or pets.rules[subJob]) or common }
    for _, job in ipairs({ 0, mainJob, subJob }) do
        for index, rule in ipairs(lists[job] or {}) do
            local key   = job * 100 + index
            local found = state.now >= (mind.playedAt[key] or 0) and resolve(adventurer, state, rule)
            if found then
                found.key   = key
                found.every = rule.every
                found.claim = rule.claim
                found.used  = rule.used
                found.near  = found.near or (rule.reach and found.target) or nil
                found.reach = rule.reach
                return found
            end
        end
    end
end

-- To be called once it really does what was chosen
plays.note = function(adventurer, mind, state, found)
    mind.playedAt[found.key] = state.now + (found.every or 2)
    if found.used then
        found.used(state, found)
    end

    if found.claim then
        state.fight.claims[found.claim] = { who = adventurer:getID(), till = state.now + 5 }
    end
end

-- Whether the one it is for is close enough for a song or a roll
plays.reaches = function(adventurer, found)
    return not found.near or adventurer:checkDistance(found.near) < (found.reach or songRange)
end

-- Every spell its level allows. Abilities come by themselves.
plays.learn = function(adventurer)
    for _, list in ipairs({ shadows, lullabies, sleeps, geoSpells, blueCures, blueStuns, blueHits }) do
        spellbook.learn(adventurer, list)
    end

    for _, list in pairs(songs) do
        spellbook.learn(adventurer, list)
    end

    spellbook.learn(adventurer, { spell.REFUELING, spell.INDI_REFRESH, spell.INDI_REGEN, spell.INDI_POISON, spell.INDI_FURY, spell.INDI_PRECISION })
    pets.learn(adventurer)
    if adventurer:getMainJob() == xi.job.BLU then
        readyBlueMagic(adventurer)
    end
end

return plays
