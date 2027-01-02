-----------------------------------
-- What an adventurer remembers of a player, and what it did while they did not see each other.
-----------------------------------
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/growth')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.bonds   = xi.adventurers.bonds or {}
xi.adventurers.company = xi.adventurers.company or {}

-- company is filled in by a file that needs this one first
local bonds    = xi.adventurers.bonds
local company  = xi.adventurers.company
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local growth   = xi.adventurers.growth
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel

local newMeeting = 3600 -- Seconds apart before it counts as meeting again
local trustEvery = 300  -- Seconds together for one more point
local troveEvery = 168  -- Hours between two visits to the A.M.A.N. Trove, because the orbs are dear
local troveLuck  = 0.6  -- How often there is something good in it
local friendGap  = 3    -- Levels a friend gets ahead of its player at most while they are apart

-- It never changes, and everyone gets their turn
bonds.favouriteCraft = function(adventurer)
    return adventurer:getID() % 8 + 1
end

-----------------------------------
-- Remembering
-----------------------------------

local function load(adventurer, mind, player)
    if not mind.bond or mind.bond.player ~= player:getID() then
        mind.bond        = AdventurerBody.bond(adventurer:getID(), player:getID())
        mind.bond.player = player:getID()
    end

    return mind.bond
end

bonds.save = function(adventurer, mind)
    if mind.bond then
        AdventurerBody.saveBond(adventurer:getID(), mind.bond.player, mind.bond)
    end
end

bonds.with = load

bonds.add = function(mind, points)
    if mind.bond then
        mind.bond.trust = mind.bond.trust + points
    end
end

-- Called while they travel together
bonds.together = function(adventurer, mind, player)
    local bond = load(adventurer, mind, player)
    if mind.now >= (mind.nextTrust or 0) then
        if mind.nextTrust then
            bond.trust = bond.trust + 1
        end

        mind.nextTrust = mind.now + trustEvery
        if mind.notes.greeted then
            bond.lastSeen = GetSystemTime()
            bonds.save(adventurer, mind)
        end
    end
end

local function sinceThen(seconds)
    local hours = seconds / 3600
    if hours < 24 then
        return string.format('%u hour%s', math.max(1, hours), hours < 2 and '' or 's')
    end

    return string.format('%u day%s', hours / 24, hours < 48 and '' or 's')
end

-- Returns whether it had something to say about the last time
bonds.greet = function(adventurer, mind, player)
    local bond  = load(adventurer, mind, player)
    local apart = GetSystemTime() - bond.lastSeen
    local again = bond.lastSeen > 0 and apart >= newMeeting
    if bond.lastSeen == 0 or again then
        bond.met = bond.met + 1
    end

    if again then
        local level = adventurer:getJobLevel(adventurer:getMainJob())
        talk.speak(mind, string.format('%s! It has been %s. I am level %u now.', player:getName(), sinceThen(apart), level))
        local rank        = company.rank(bond)
        local story, when = company.story(adventurer:getID(), player:getID(), 1)
        local title       = company.unfinished(adventurer:getID(), player:getID())
        if rank == 'partner' then
            talk.speak(mind, 'I missed you, you know.')
        elseif bond.isFriend then
            talk.speak(mind, 'It is good to be back with a friend.')
        end

        if title then
            talk.speak(mind, string.format('We never finished "%s". Say "continue" and we pick up where we left off.', title))
        elseif story then
            talk.speak(mind, string.format('I still think of %s, %s.', story, when))
        end

        -- "Tell me, how did your exam go?"
        local hope = xi.adventurers.chatter.askHope(adventurer:getID(), player:getID())
        if hope then
            talk.speak(mind, hope)
        end
    end

    bond.lastSeen = GetSystemTime()
    bonds.save(adventurer, mind)
    return again
end

bonds.befriend = function(adventurer, mind, player)
    local bond    = load(adventurer, mind, player)
    bond.isFriend = true
    bond.lastSeen = GetSystemTime()
    bond.met      = math.max(bond.met, 1)
    bonds.save(adventurer, mind)
end

bonds.unfriend = function(adventurer, mind, player)
    load(adventurer, mind, player).isFriend = false
    bonds.save(adventurer, mind)
end

-----------------------------------
-- Life goes on
-----------------------------------

-- Friends wait for each other, so that they can still play together
local function levelFor(adventurer, mind)
    local level = mind.levelNow
    for _, player in pairs(adventurer:getZone():getPlayers()) do
        if
            not AdventurerBody.isAdventurer(player:getID()) and
            AdventurerBody.bond(adventurer:getID(), player:getID()).isFriend
        then
            level = math.min(level, player:getMainLvl() + friendGap)
        end
    end

    return level
end

-- The support job goes along up to half the level
local function raiseSecondJob(adventurer, mind)
    local current = adventurer:getMainJob()
    local half    = math.floor(adventurer:getMainLvl() / 2)
    local second  = mind.secondJob
    if
        current ~= mind.favouriteJob or
        second == current or
        adventurer:getJobLevel(second) >= half
    then
        return
    end

    AdventurerBody.changeJob(adventurer:getID(), second, 0)
    if adventurer:getMainJob() == second then
        adventurer:setLevel(half)
        AdventurerBody.changeJob(adventurer:getID(), current, 0)
    end
end

-- Makes up for the time it was not in anyone's sight: levels, gil, crafting and gear, by the hour
bonds.catchUp = function(adventurer, mind)
    if not mind.notes.caughtUp then
        xi.adventurers.heirlooms.settle(adventurer, mind)
    end

    local hours = math.min(mind.hoursAway or 0, 24 * 30)
    local skill = crafting.skills[bonds.favouriteCraft(adventurer)]
    local known = adventurer:getCharSkillLevel(skill)
    local isNew = known == 0 and adventurer:getMainLvl() > 1
    if mind.notes.caughtUp or (hours < 0.25 and not isNew) then
        mind.notes.caughtUp = true
        return
    end

    -- It did not start at level 1, so it has a past to make up as well
    if isNew then
        hours = 48
        known = adventurer:getMainLvl() * 5
    end

    mind.notes.caughtUp = true
    local level = levelFor(adventurer, mind)
    if level > adventurer:getMainLvl() then
        adventurer:setLevel(level)
        company.remember(adventurer, nil, 'level', tostring(level))
    end

    raiseSecondJob(adventurer, mind)
    level = adventurer:getMainLvl()
    adventurer:addGil(math.floor(math.min(hours, 72) * level * 40))

    -- One craft level for every half day, up to its own level
    local goal  = math.min(level * 10, math.floor(known + hours * 10 / 12))
    if goal > adventurer:getCharSkillLevel(skill) then
        adventurer:setSkillRank(skill, math.min(9, math.floor(goal / 100)))
        adventurer:setSkillLevel(skill, goal)
        if not isNew then
            company.remember(adventurer, nil, 'craft', string.format('%s %u', crafting.names[bonds.favouriteCraft(adventurer)], goal / 10))
        end
    end

    growth.grow(adventurer, hours)
    adventurer:capAllSkills()
    travel.learn(adventurer)
    bonds.findGear(adventurer, isNew and #gear.slots or math.min(math.ceil(hours / 2), 8))
    bonds.tryTrove(adventurer, hours)
    bonds.tryHunts(adventurer)
end

-- One piece of the best armor whenever it has the Domain Points for an abjuration. The ore and the crafter come with the hunt.
bonds.tryHunts = function(adventurer)
    local item, price = gear.fromHunts(adventurer)
    if item and adventurer:getFreeSlotsCount() >= 5 then
        adventurer:delCurrency('domain_points', price)
        adventurer:addItem({ id = item, silent = true })
        gear.wearBest(adventurer)
        company.remember(adventurer, nil, 'found', gear.oneOf(item))
    end
end

-- The best there is at the highest level comes from the trove, now and then
bonds.tryTrove = function(adventurer, hours)
    local tries = math.floor(hours / troveEvery + math.randomFloat(0, 1))
    for _ = 1, math.min(tries, 4) do
        local isLucky = math.randomFloat(0, 1) < troveLuck and adventurer:getFreeSlotsCount() >= 5
        local item    = isLucky and gear.fromTrove(adventurer) or nil
        if item then
            adventurer:addItem({ id = item, silent = true })
            gear.wearBest(adventurer)
            company.remember(adventurer, nil, 'found', gear.oneOf(item))
        end
    end
end

-- What it would have bought or won by now, a few pieces at a time
bonds.findGear = function(adventurer, pieces)
    local found
    for _, slot in ipairs(gear.slots) do
        if pieces <= 0 or adventurer:getFreeSlotsCount() < 5 then
            break
        end

        for index, upgrade in ipairs(gear.upgradesFor(adventurer, slot)) do
            if index > 8 then
                break
            end

            local way = gear.easiestWay(adventurer, upgrade.item)
            if way and not adventurer:hasItem(upgrade.item) then
                if way.price then
                    adventurer:delGil(math.min(way.price, adventurer:getGil()))
                elseif way.sparks then
                    adventurer:delCurrency('spark_of_eminence', way.sparks)
                elseif way.points then
                    adventurer:delCurrency('domain_points', way.points)
                end

                adventurer:addItem({ id = upgrade.item, silent = true })
                adventurer:equipItem(upgrade.item, nil, slot)
                found  = upgrade.item
                pieces = pieces - 1
                break
            end
        end
    end

    if found then
        company.remember(adventurer, nil, 'found', gear.oneOf(found))
    end
end

return bonds
