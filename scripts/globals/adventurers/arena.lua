-----------------------------------
-- Battlefields: what can be hurt right now, and what to do when nobody is fighting although it is not over.
-----------------------------------
require('scripts/globals/adventurers/talk')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.arena = xi.adventurers.arena or {}

local arena = xi.adventurers.arena
local talk  = xi.adventurers.talk

local quietFor = 15 -- Seconds without any monster before it asks the player to go on

-- What to beat first where that matters, lowest number first. All others are 5, and then the closest one counts.
local turns =
{
    ['Triarius_V-VIII'] = 1, -- The black mage of the three
    ['Princeps_V-XI'  ] = 2, -- The archer
    ['Centurio_V-III' ] = 3,
    ['Orbital'        ] = 9, -- Comes back at once
}

-- At these percents of their HP they do something that hits everybody, so that is when to be at full health
local marks =
{
    ['Exoplates'] = { 66, 33, 1 },
}

-- Magic does little to these, and is what the next one needs
local spares = { ['Exoplates'] = true }

local markAhead = 12  -- Percent before that to wait, because a skillchain takes a lot at once
local markReady = 80  -- Percent of HP that everyone should have
local markWait  = 40  -- Seconds at most

-- Without these the last battle of a long story scares one race after the other stiff
local lights =
{
    xi.keyItem.LIGHT_OF_VAHZL,
    xi.keyItem.LIGHT_OF_MEA,
    xi.keyItem.LIGHT_OF_HOLLA,
    xi.keyItem.LIGHT_OF_DEM,
    xi.keyItem.LIGHT_OF_ALTAIEU,
}

local function turnOf(mob)
    return turns[mob:getName()] or 5
end

-- Blows and weapon skills do nothing
arena.stopsWeapons = function(target)
    return target:hasStatusEffect(xi.effect.PHYSICAL_SHIELD)
end

arena.stopsMagic = function(target)
    return target:hasStatusEffect(xi.effect.MAGIC_SHIELD)
end

arena.savesMagic = function(target)
    return spares[target:getName()] == true
end

local function nameOf(thing)
    return (string.gsub(type(thing) == 'string' and thing or thing:getName(), '_', ' '))
end

-- Nothing works, so something else has to go first
local function isUntouchable(target)
    return arena.stopsWeapons(target) and arena.stopsMagic(target)
end

-- Who of the battlefield to fight now: the first whose turn it is, and of those the closest. name leaves out all others.
arena.pick = function(someone, name)
    local field = someone:getBattlefield()
    local best
    local bestAway
    for _, mob in ipairs(field and field:getMobs(true, true) or {}) do
        -- Nothing is further off than this
        local away = someone:checkDistance(mob) + turnOf(mob) * 1000
        if
            mob:isSpawned() and
            mob:isAlive() and
            not mob:getUntargetable() and
            not isUntouchable(mob) and
            (not name or string.find(mob:getName(), name)) and
            (not best or away < bestAway)
        then
            best     = mob
            bestAway = away
        end
    end

    return best
end

-- Another target if this one can not be hurt, or if nobody is left who would pick one. Otherwise what was given.
arena.choose = function(adventurer, mind, companion, target)
    if not adventurer:getBattlefield() then
        return target
    elseif target and (isUntouchable(target) or turnOf(target) > 5) then
        local other = arena.pick(adventurer)
        if other and turnOf(other) > 5 and not isUntouchable(target) then
            return target
        end

        if other and mind.wall ~= target:getID() then
            mind.wall = target:getID()
            local why = isUntouchable(target) and 'We can not hurt %s yet.' or 'It is no use to fight %s.'
            talk.speak(mind, string.format(why .. ' Take down %s first!', nameOf(target), nameOf(other)))
        end

        return other or target
    elseif not target and companion:isDead() then
        return arena.pick(adventurer)
    end

    return target
end

-- Whether to stop hitting it for a moment, so that the healers can get everyone ready. canHeal is whether there is any point.
arena.shouldWait = function(target, battle, now, canHeal)
    local ahead
    for _, mark in ipairs(marks[target:getName()] or {}) do
        if target:getHPP() > mark and target:getHPP() <= mark + markAhead then
            ahead = mark
        end
    end

    if not ahead or not canHeal then
        return false
    end

    battle.waits        = battle.waits or {}
    battle.waits[ahead] = battle.waits[ahead] or now
    if now - battle.waits[ahead] > markWait then
        return false
    end

    for _, member in ipairs(battle.list) do
        if member:getHPP() < markReady then
            return true
        end
    end

    return false
end

-- Whoever goes in with the player has been through the same story
arena.prepare = function(adventurer, companion)
    for _, light in ipairs(lights) do
        if companion:hasKeyItem(light) and not adventurer:hasKeyItem(light) then
            adventurer:addKeyItem(light)
        end
    end
end

-- Some battlefields only go on when the player touches what is the way out in all others
arena.lookAround = function(adventurer, mind)
    local field = adventurer:getBattlefield()
    if not field or arena.pick(adventurer) then
        mind.quietSince = nil
        return
    end

    mind.quietSince = mind.quietSince or mind.now
    if mind.now - mind.quietSince < quietFor or mind.saidQuiet == field:getID() then
        return
    end

    mind.saidQuiet = field:getID()
    for _, content in pairs(xi.battlefield.contentsByZone[adventurer:getZoneID()] or {}) do
        if content.battlefieldId == field:getID() and rawget(content, 'onExitTrigger') then
            talk.speak(mind, string.format('That was not all of them, I think. Take a break if you need one, then touch the %s to go on.', nameOf(content.exitNpc)))
            return
        end
    end
end

return arena
