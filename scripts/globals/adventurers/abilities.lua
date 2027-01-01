-----------------------------------
-- Job abilities: when to use which.
-----------------------------------
require('scripts/globals/adventurers/roles')
require('scripts/globals/adventurers/supplies')
require('scripts/globals/adventurers/tactics')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.abilities = xi.adventurers.abilities or {}

local abilities = xi.adventurers.abilities
local roles     = xi.adventurers.roles
local supplies  = xi.adventurers.supplies
local tactics   = xi.adventurers.tactics

local longFight = 25  -- Seconds that make it worth it to get stronger first
local holdFor   = 4   -- Seconds that the others give the one in front before they attack
local settledAfter = 20 -- Seconds until the one in front has made it angry enough for anything

-----------------------------------
-- When to use them. state is { target, fight, isTank, isHunted, isHard, lasts, hpp, falls }
-----------------------------------

local function inFrontOf(someone, target)
    return someone:checkDistance(target) < 15
end

-- The one in front keeps the monster busy. Someone else only helps when it goes for those at the back.
local function shouldProvoke(adventurer, state)
    if not inFrontOf(adventurer, state.target) then
        return false
    elseif state.isTank then
        return true
    end

    local prey = state.target:getTarget()
    local tank = state.fight.tank
    return prey ~= nil and
        roles.isBack[prey:getMainJob()] == true and
        (not tank or not tank:isAlive() or tank:hasRecast(xi.recast.ABILITY, 5, 0))
end

local function isHurt(percent)
    return function(adventurer, state)
        return state.isHunted and state.hpp < percent
    end
end

local function makesStronger(adventurer, state)
    return not state.isTank and not state.isHunted and state.lasts > longFight and adventurer:checkDistance(state.target) < 8
end

local function partyIsHurt(adventurer, state)
    local hurt = 0
    for _, member in ipairs(state.fight.list) do
        if member:getHPP() < 30 and adventurer:checkDistance(member) < 20 then
            hurt = hurt + 1
        end
    end

    return hurt >= 2 or (hurt == 1 and adventurer:getMPP() < 15)
end

-- Once in two hours, for those that are worth it: when the one in front has its attention, and with enough left to do
local function goesAllOut(adventurer, state)
    return state.isHard and
        state.lasts > longFight and
        state.now - state.fight.since > settledAfter and
        not state.isHunted and
        adventurer:isEngaged() and
        adventurer:checkDistance(state.target) < 8
end

local function opensUp(adventurer, state)
    return state.isHard and state.lasts > longFight and not state.isHunted and adventurer:checkDistance(state.target) < 20
end

local function withPet(condition)
    return function(adventurer, state)
        return adventurer:getPet() ~= nil and condition(adventurer, state)
    end
end

-- Best first: { ability, recast id, { [job] = level }, when, effect, main job only }. Those with an effect wait until it ends.
local all =
{
    -- Only once in two hours, when it would end badly without
    { id = xi.jobAbility.BENEDICTION,    recast = 0,  jobs = { [xi.job.WHM] = 1  }, isMain = true, when = partyIsHurt },
    { id = xi.jobAbility.INVINCIBLE,     recast = 0,  jobs = { [xi.job.PLD] = 1  }, isMain = true, when = isHurt(35)  },
    { id = xi.jobAbility.PERFECT_DODGE,  recast = 0,  jobs = { [xi.job.THF] = 1  }, isMain = true, when = isHurt(50)  },
    { id = xi.jobAbility.ELEMENTAL_SFORZO, recast = 0, jobs = { [xi.job.RUN] = 1 }, isMain = true, when = isHurt(35)  },

    -- And these to win it sooner
    { id = xi.jobAbility.MIGHTY_STRIKES, recast = 0,  jobs = { [xi.job.WAR] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.HUNDRED_FISTS,  recast = 0,  jobs = { [xi.job.MNK] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.BLOOD_WEAPON,   recast = 0,  jobs = { [xi.job.DRK] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.MEIKYO_SHISUI,  recast = 0,  jobs = { [xi.job.SAM] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.AZURE_LORE,     recast = 0,  jobs = { [xi.job.BLU] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.TRANCE,         recast = 0,  jobs = { [xi.job.DNC] = 1  }, isMain = true, when = goesAllOut  },
    { id = xi.jobAbility.SPIRIT_SURGE,   recast = 0,  jobs = { [xi.job.DRG] = 1  }, isMain = true, when = withPet(goesAllOut) },
    { id = xi.jobAbility.FAMILIAR,       recast = 0,  jobs = { [xi.job.BST] = 1  }, isMain = true, when = withPet(goesAllOut) },
    { id = xi.jobAbility.OVERDRIVE,      recast = 0,  jobs = { [xi.job.PUP] = 1  }, isMain = true, when = withPet(goesAllOut) },
    { id = xi.jobAbility.SOUL_VOICE,     recast = 0,  jobs = { [xi.job.BRD] = 1  }, isMain = true, when = opensUp     },
    { id = xi.jobAbility.BOLSTER,        recast = 0,  jobs = { [xi.job.GEO] = 1  }, isMain = true, when = opensUp     },
    { id = xi.jobAbility.EAGLE_EYE_SHOT, recast = 0,  jobs = { [xi.job.RNG] = 1  }, isMain = true, isHostile = true,  when = function(adventurer, state)
        return opensUp(adventurer, state) and state.now - state.fight.since > settledAfter and supplies.canShoot(adventurer)
    end },

    -- Taking less
    { id = xi.jobAbility.SHIELD_BASH,    recast = 73, jobs = { [xi.job.PLD] = 15 }, isHostile = true,                 when = function(adventurer, state)
        -- It also stops a spell, so against a monster that casts it waits for one
        return state.isTank and
            adventurer:getShieldSize() > 0 and
            adventurer:checkDistance(state.target) < 3 and
            (not state.fight.casts or tactics.isBadCast(state.fight, state.target))
    end },

    { id = xi.jobAbility.SENTINEL,       recast = 75, jobs = { [xi.job.PLD] = 30 }, effect = xi.effect.SENTINEL,      when = isHurt(75) },
    { id = xi.jobAbility.CHAKRA,         recast = 15, jobs = { [xi.job.MNK] = 35 }, when = function(adventurer, state)
        return state.hpp < 55
    end },

    { id = xi.jobAbility.DODGE,          recast = 14, jobs = { [xi.job.MNK] = 15 }, effect = xi.effect.DODGE,         when = isHurt(90) },

    -- Keeping its attention
    { id = xi.jobAbility.PROVOKE,        recast = 5,  jobs = { [xi.job.WAR] = 5  }, isHostile = true,                 when = shouldProvoke },
    { id = xi.jobAbility.DEFENDER,       recast = 3,  jobs = { [xi.job.WAR] = 25 }, effect = xi.effect.DEFENDER,      when = function(adventurer, state)
        return state.isTank
    end },

    { id = xi.jobAbility.RAMPART,        recast = 77, jobs = { [xi.job.PLD] = 62 }, effect = xi.effect.RAMPART,       when = function(adventurer, state)
        return state.isTank
    end },

    -- Hitting harder
    { id = xi.jobAbility.BERSERK,        recast = 1,  jobs = { [xi.job.WAR] = 15 }, effect = xi.effect.BERSERK,       when = makesStronger },
    { id = xi.jobAbility.AGGRESSOR,      recast = 4,  jobs = { [xi.job.WAR] = 45 }, effect = xi.effect.AGGRESSOR,     when = makesStronger },
    { id = xi.jobAbility.FOCUS,          recast = 13, jobs = { [xi.job.MNK] = 25 }, effect = xi.effect.FOCUS,         when = makesStronger },
    { id = xi.jobAbility.WARCRY,         recast = 2,  jobs = { [xi.job.WAR] = 35 }, effect = xi.effect.WARCRY,        when = function(adventurer, state)
        return state.lasts > longFight and (state.isTank or not state.isHunted)
    end },

    -- Magic
    { id = xi.jobAbility.CONVERT,        recast = 49, jobs = { [xi.job.RDM] = 40 }, isMain = true,                    when = function(adventurer, state)
        return adventurer:getMPP() < 25 and state.hpp > 60 and not state.isHunted
    end },

    { id = xi.jobAbility.DIVINE_SEAL,    recast = 26, jobs = { [xi.job.WHM] = 15 }, isMain = true, effect = xi.effect.DIVINE_SEAL, when = function(adventurer, state)
        local tank = state.fight.tank
        return tank ~= nil and tank:isAlive() and tank:getHPP() < 50 and adventurer:getMP() >= 88
    end },

    { id = xi.jobAbility.MANAFONT,       recast = 0,  jobs = { [xi.job.BLM] = 1  }, isMain = true, when = function(adventurer, state)
        return state.isHard and adventurer:getMPP() < 15 and not state.isHunted and state.lasts > longFight
    end },
}

-- Whether it can start something new right now
abilities.isFree = function(adventurer)
    local doing = adventurer:getCurrentAction()
    return doing == xi.action.category.BASIC_ATTACK or doing == xi.action.category.ROAMING
end

-- What the fight looks like to one of them
abilities.stateOf = function(adventurer, target, fight, lasts, now)
    local prey = target:getTarget()
    return
    {
        target    = target,
        fight     = fight,
        lasts     = lasts,
        now       = now,
        hpp       = adventurer:getHPP(),
        isTank    = fight.tank ~= nil and fight.tank:getID() == adventurer:getID(),
        isHunted  = prey ~= nil and prey:getID() == adventurer:getID(),
        isHard    = target:isNM() or target:getMainLvl() >= adventurer:getMainLvl() + 3,
        isBadCast = tactics.isBadCast(fight, target),
    }
end

-- The first one that fits, if any. Returns whether it used one.
abilities.use = function(adventurer, state)
    for _, ability in ipairs(all) do
        local knows = ability.isMain and (ability.jobs[adventurer:getMainJob()] or 100) <= adventurer:getMainLvl() or
            (not ability.isMain and roles.knows(adventurer, ability.jobs))
        if
            knows and
            not adventurer:hasRecast(xi.recast.ABILITY, ability.recast, 0) and
            not (ability.effect and adventurer:hasStatusEffect(ability.effect)) and
            ability.when(adventurer, state)
        then
            adventurer:useJobAbility(ability.id, ability.isHostile and state.target or adventurer)
            return true
        end
    end

    return false
end

-- The others wait a moment until the monster looks at the one in front
abilities.shouldHold = function(adventurer, target, fight, now)
    local tank = fight.tank
    if
        not tank or
        not tank:isAlive() or
        tank:getID() == adventurer:getID() or
        now - fight.since > 20
    then
        return false
    end

    local prey = target:getTarget()
    return now - fight.since < holdFor or (prey ~= nil and prey:getID() == adventurer:getID())
end

return abilities
