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

-- Blows and weapon skills do nothing
arena.stopsWeapons = function(target)
    return target:hasStatusEffect(xi.effect.PHYSICAL_SHIELD)
end

arena.stopsMagic = function(target)
    return target:hasStatusEffect(xi.effect.MAGIC_SHIELD)
end

local function nameOf(thing)
    return (string.gsub(type(thing) == 'string' and thing or thing:getName(), '_', ' '))
end

-- Nothing works, so something else has to go first
local function isUntouchable(target)
    return arena.stopsWeapons(target) and arena.stopsMagic(target)
end

-- The closest monster of the battlefield that can be hurt
local function closest(adventurer)
    local field = adventurer:getBattlefield()
    local best
    local bestAway
    for _, mob in ipairs(field and field:getMobs(true, true) or {}) do
        local away = adventurer:checkDistance(mob)
        if
            mob:isSpawned() and
            mob:isAlive() and
            not mob:getUntargetable() and
            not isUntouchable(mob) and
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
    elseif target and isUntouchable(target) then
        local other = closest(adventurer)
        if other and mind.wall ~= target:getID() then
            mind.wall = target:getID()
            talk.speak(mind, string.format('We can not hurt %s yet. Take down %s first!', nameOf(target), nameOf(other)))
        end

        return other or target
    elseif not target and companion:isDead() then
        return closest(adventurer)
    end

    return target
end

-- Some battlefields only go on when the player touches what is the way out in all others
arena.lookAround = function(adventurer, mind)
    local field = adventurer:getBattlefield()
    if not field or closest(adventurer) then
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
