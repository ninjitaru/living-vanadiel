-----------------------------------
-- The jobs that do not fight alone: summoner, beastmaster, dragoon and puppetmaster. The rules work like those in plays.lua.
-----------------------------------
require('scripts/globals/adventurers/spellbook')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.pets = xi.adventurers.pets or {}

local pets      = xi.adventurers.pets
local spellbook = xi.adventurers.spellbook

local ja     = xi.jobAbility
local spell  = xi.magic.spell
local effect = xi.effect

local longEnough = 15 -- Seconds a fight should still take for it to be worth calling someone
local pactRange  = 9  -- Yalms that an avatar's help for the party reaches

local firstTrick = ja.FOOT_KICK -- What beasts can do is numbered from here
local lastTrick  = ja.NIHILITY_SONG

-----------------------------------
-- When
-----------------------------------

local function lacksPet(adventurer, state)
    return not adventurer:hasPet() and state.lasts > longEnough and adventurer or nil
end

-- The monster, when its pet stands around
local function whenIdle(adventurer, state)
    local pet = adventurer:getPet()
    return pet and pet:isAlive() and not pet:isEngaged() and state.target or nil
end

local function petFights(adventurer)
    local pet = adventurer:getPet()
    return pet ~= nil and pet:isAlive() and pet:isEngaged()
end

local function isNextTo(adventurer, state)
    return adventurer:isEngaged() and adventurer:checkDistance(state.target) <= state.target:getMeleeRange(adventurer) + 0.5
end

-----------------------------------
-- Summoner
-----------------------------------

-- Garuda helps a party the most. Before that, Carbuncle is who everyone starts with.
local function avatarFor(adventurer)
    local level = adventurer:getMainJob() == xi.job.SMN and adventurer:getMainLvl() or adventurer:getSubLvl()
    return { level >= 20 and spell.GARUDA or spell.CARBUNCLE }
end

local function countNear(adventurer, state, condition)
    local pet   = adventurer:getPet()
    local count = 0
    for _, member in ipairs(pet and state.fight.list or {}) do
        if
            member:isAlive() and
            pet:checkDistance(member) < pactRange and
            condition(member)
        then
            count = count + 1
        end
    end

    return count
end

local function ward(abilityId, least, condition)
    return
    {
        ability = abilityId,
        claim   = string.format('pact %u', abilityId),
        every   = 10,
        on      = function(adventurer, state)
            return petFights(adventurer) and countNear(adventurer, state, condition) >= least and adventurer or nil
        end,
    }
end

local function rage(abilityId)
    return
    {
        ability = abilityId,
        every   = 10,
        on      = function(adventurer, state)
            return petFights(adventurer) and adventurer:getMPP() > 25 and state.target or nil
        end,
    }
end

-----------------------------------
-- Beastmaster
-----------------------------------

-- One of the things its beast can do
local function chooseTrick(adventurer)
    local known = {}
    for abilityId = firstTrick, lastTrick do
        if AdventurerBody.canUse(adventurer:getID(), abilityId) then
            table.insert(known, abilityId)
        end
    end

    return #known > 0 and utils.randomEntry(known) or nil
end

-----------------------------------
-- Puppetmaster
-----------------------------------

-- Too many at once make the puppet stand still for a while
local function canManeuver(adventurer)
    return petFights(adventurer) and not adventurer:hasStatusEffect(effect.OVERLOAD)
end

-- One of each kind, because three of the same are what makes it stop
local function maneuver(abilityId, kind)
    return
    {
        ability = abilityId,
        every   = 20,
        on      = function(adventurer)
            return canManeuver(adventurer) and not adventurer:hasStatusEffect(kind) and adventurer or nil
        end,
    }
end

-- The one everybody gets with the job
local function unlockPuppet(adventurer)
    if not adventurer:hasAttachment(xi.item.HARLEQUIN_FRAME) then
        adventurer:unlockAttachment(xi.item.HARLEQUIN_FRAME)
        adventurer:unlockAttachment(xi.item.HARLEQUIN_HEAD)
    end
end

-----------------------------------
-- The rules
-----------------------------------

pets.rules =
{
    [xi.job.SMN] =
    {
        { spells  = avatarFor, every = 15, on = function(adventurer, state)
            return adventurer:getMPP() > 20 and lacksPet(adventurer, state) or nil
        end },

        { ability = ja.ASSAULT, every = 5, on = whenIdle },

        ward(ja.WHISPERING_WIND, 2, function(member)
            return member:getHPP() < 65
        end),

        ward(ja.HASTEGA, 2, function(member)
            return not member:hasStatusEffect(effect.HASTE)
        end),

        ward(ja.AERIAL_ARMOR, 2, function(member)
            return not member:hasStatusEffect(effect.BLINK)
        end),

        rage(ja.PREDATOR_CLAWS),
        rage(ja.AERO_IV),
        rage(ja.AERO_II),
        rage(ja.CLAW),
        rage(ja.POISON_NAILS),
    },

    [xi.job.BST] =
    {
        -- The first keeps the jug
        { ability = ja.BESTIAL_LOYALTY, every = 10, on = lacksPet },
        { ability = ja.CALL_BEAST,      every = 10, on = lacksPet },
        { ability = ja.FIGHT,           every = 5,  on = whenIdle },
        { ability = chooseTrick,        every = 10, on = function(adventurer)
            return petFights(adventurer) and adventurer or nil
        end },
    },

    [xi.job.DRG] =
    {
        { ability = ja.CALL_WYVERN, every = 10, on = lacksPet },

        -- These make the monster forget about them
        { ability = ja.SUPER_JUMP,  on = function(adventurer, state)
            return state.isHunted and not state.isTank and isNextTo(adventurer, state) and state.hpp < 60 and state.target or nil
        end },

        { ability = ja.HIGH_JUMP,   on = function(adventurer, state)
            return not state.isTank and isNextTo(adventurer, state) and state.target or nil
        end },

        { ability = ja.SPIRIT_JUMP, on = function(adventurer, state)
            return isNextTo(adventurer, state) and state.target or nil
        end },

        { ability = ja.JUMP,        on = function(adventurer, state)
            return isNextTo(adventurer, state) and state.target or nil
        end },
    },

    [xi.job.PUP] =
    {
        { ability = ja.ACTIVATE,         every = 10, on = lacksPet },
        { ability = ja.DEUS_EX_AUTOMATA, every = 10, on = lacksPet },
        { ability = ja.DEPLOY,           every = 5,  on = whenIdle },
        maneuver(ja.FIRE_MANEUVER,  effect.FIRE_MANEUVER),
        maneuver(ja.LIGHT_MANEUVER, effect.LIGHT_MANEUVER),
        maneuver(ja.WIND_MANEUVER,  effect.WIND_MANEUVER),
    },
}

pets.learn = function(adventurer)
    spellbook.learn(adventurer, avatarFor(adventurer))
    if
        adventurer:getMainJob() == xi.job.PUP or
        adventurer:getSubJob() == xi.job.PUP
    then
        unlockPuppet(adventurer)
    end
end

return pets
