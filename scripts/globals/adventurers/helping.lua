-----------------------------------
-- Doing a quest together. They help a player with one, step by step, and ask for help with their own.
-- Only quests from quest_steps.lua, because those tell whom to see and what to hand over.
-----------------------------------
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/work')
-----------------------------------
local questSteps = require('scripts/globals/adventurers/quest_steps')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.helping = xi.adventurers.helping or {}

local bonds    = xi.adventurers.bonds
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local helping  = xi.adventurers.helping
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local work     = xi.adventurers.work

local atNpc       = 6    -- Yalms to stand next to an NPC
local waitFor     = 20   -- Yalms the player may fall behind
local remindEvery = 45   -- Seconds before it says again what to do
local firstPlea   = 300  -- Seconds together before it asks for help
local helpEvery   = 1800 -- Seconds before it asks for help again

-----------------------------------
-- Which quest
-----------------------------------

-- These are not people
local things = set{
    'Barricade', 'Cheval_River', 'Disused_Well', 'Hot_Springs', 'Monument', 'Old_Toolbox', 'Signpost3', 'Tahrongi_Cacti', 'Turbulent_Storm',
}

local function stepsOf(log, questId)
    return questSteps[log] and questSteps[log][questId]
end

-- Whether someone could do this quest from start to end: nil, or why not
helping.obstacle = function(player, way)
    local steps = stepsOf(way.log, way.quest)
    if not steps or not steps.together then
        return 'I know who to talk to, but not every step of it.'
    elseif player:hasCompletedQuest(way.log, way.quest) then
        return 'You did that one already.'
    end

    for _, quest in ipairs(steps.after or {}) do
        if not player:hasCompletedQuest(quest[1], quest[2]) then
            local first = gear.questTitle(quest[1], quest[2])
            return first and string.format('You have to finish "%s" first.', first) or 'You have to finish another quest first.'
        end
    end

    local area = questSteps.fame[way.log]
    if area and player:getFameLevel(area) < way.fame then
        return string.format('They do not know you well enough yet. You need fame level %u there.', way.fame)
    end
end

-- The quest that helps this player most for the least work: way, item. One they already started comes first.
helping.findFor = function(player)
    local zone = player:getZoneID()
    local best
    local bestItem
    local bestValue = 0
    for _, slot in ipairs(gear.slots) do
        for _, upgrade in ipairs(gear.upgradesFor(player, slot)) do
            for _, way in ipairs(upgrade.ways) do
                if way.kind == 'quest' and not helping.obstacle(player, way) then
                    local effort  = work.effortOf(player, { zone = zone }, way, upgrade.item)
                    local started = player:getQuestStatus(way.log, way.quest) == xi.questStatus.QUEST_ACCEPTED
                    local value   = effort and upgrade.gain / effort * (started and 100 or 1) or 0
                    if value > bestValue then
                        best      = way
                        bestItem  = upgrade.item
                        bestValue = value
                    end
                end
            end
        end
    end

    return best, bestItem
end

-----------------------------------
-- Helping a player
-----------------------------------

-- Adds the question to what it just told about a quest
helping.offer = function(mind, player, way, tell)
    if not helping.obstacle(player, way) then
        talk.speak(mind, 'Shall we do it together? Say "yes".', tell)
        talk.offer(mind, player, { kind = 'quest', way = way })
    end
end

helping.start = function(mind, player, way, tell)
    local problem = helping.obstacle(player, way)
    if problem then
        talk.speak(mind, problem, tell)
        return
    end

    mind.notes.plan  = nil
    mind.notes.quest = { way = way, stage = 1, player = player:getID() }
    talk.stayTogether(mind, player)
    talk.speak(mind, string.format('Let us do "%s"!', way.title), tell)
end

local function remind(mind, quest, text)
    if quest.said ~= text or mind.now >= (quest.sayAgain or 0) then
        quest.said     = text
        quest.sayAgain = mind.now + remindEvery
        talk.speak(mind, text)
    end
end

-- What they have to bring for the steps that are left: item, how many
local function missingItem(player, steps, stage)
    for index = stage, #steps.together do
        for _, entry in ipairs(steps.together[index].trade or {}) do
            if
                entry[1] ~= 'gil' and
                not (steps.given and steps.given[entry[1]]) and
                player:getItemCount(entry[1]) < entry[2]
            then
                return entry[1], entry[2]
            end
        end
    end
end

-- Helps to get an item. Returns whether it is busy leading the way.
local function gather(adventurer, mind, player, quest, itemId, count)
    local lacking = count - player:getItemCount(itemId)
    local name    = gear.itemName(itemId)
    if mind.notes.plan or mind.trading then
        return false
    end

    local spare = math.min(gear.spare(adventurer, itemId), lacking)
    if spare > 0 and gear.canTrade(itemId) and mind.now > (quest.nextGift or 0) then
        quest.nextGift = mind.now + 120
        mind.trading   = { item = itemId, count = spare, player = player:getID(), till = mind.now + 60 }
        talk.speak(mind, string.format('We need %s, and I have some. Here!', crafting.listItems({ { itemId, lacking } })))
        return true
    end

    -- Hunting is what they can do together
    local ways = gear.ways(player, itemId)
    for _, way in ipairs(ways) do
        if
            way.kind == 'drop' and
            not way.notorious and
            way.highest <= player:getMainLvl() + 3
        then
            talk.speak(mind, string.format('First we need %s.', crafting.listItems({ { itemId, lacking } })))
            talk.startFarming(mind, player, { item = itemId, way = way, count = count })
            return false
        end
    end

    remind(mind, quest, #ways > 0 and string.format('You need %s. %s', crafting.listItems({ { itemId, lacking } }), gear.describeWay(player, ways[1])) or string.format('You need %s, and I do not know where to get it.', name))
    return false
end

-- 'Talk to Glenne.' or 'Trade 3 Lizard Skin to Hanaa Punaa.'
local function describeStep(steps, stage)
    local step  = steps.together[stage]
    local npc   = steps.visit[step.visit][2]
    local place = things[npc] and string.format('the %s', string.gsub(gear.pretty(npc), '%d', '')) or gear.pretty(npc)
    if string.match(npc, '^qm%d*$') then
        place = 'the ??? here'
    end

    if step.trade and step.trade[1][1] == 'gil' then
        return string.format('Trade %u gil to %s.', step.trade[1][2], place)
    elseif step.trade then
        return string.format('Trade %s to %s.', crafting.listItems(step.trade), place)
    end

    local last    = steps.together[stage - 1]
    local isAgain = last and last.visit == step.visit and not last.trade
    local isThing = things[npc] or string.match(npc, '^qm%d*$') or string.sub(npc, 1, 1) == '_'
    local text    = string.format('%s %s%s. If there is a question, say yes.', isThing and 'Take a look at' or 'Talk to', place, isAgain and ' again' or '')
    return step.later and string.format('Leave this area for a moment and come back. Then: %s', text) or text
end

helping.isStepDone = function(player, way, step)
    if step.ends then
        return player:hasCompletedQuest(way.log, way.quest)
    elseif step.starts then
        return player:getQuestStatus(way.log, way.quest) ~= xi.questStatus.QUEST_AVAILABLE
    elseif step.key then
        return player:hasKeyItem(step.key)
    elseif step.item then
        return player:hasItem(step.item)
    end

    return player:getCharVar(step.var[1]) >= step.var[2]
end

-- The first step that is left. Things they got on the way may be gone again, so the last one that is done counts.
local function findStage(player, way, steps, stage)
    for index = #steps.together, stage, -1 do
        if helping.isStepDone(player, way, steps.together[index]) then
            return index + 1
        end
    end

    return stage
end

local function finish(mind, way)
    mind.notes.quest = nil
    bonds.add(mind, 10)
    talk.speak(mind, string.format('We did it! "%s" is done. Well played.', way.title))
end

-- The player says this step is done. They know better.
helping.skip = function(mind, tell)
    local quest = mind.notes.quest
    local steps = stepsOf(quest.way.log, quest.way.quest).together
    if quest.stage < #steps then
        quest.stage    = quest.stage + 1
        quest.said     = nil
        talk.speak(mind, 'On to the next step, then.', tell)
    else
        quest.said = nil
        talk.speak(mind, 'This is the last step, and the quest is not over yet.', tell)
    end
end

-- Leads a player through a quest. Returns whether it goes ahead by itself.
helping.lead = function(adventurer, mind, player)
    local quest = mind.notes.quest
    if not quest or quest.player ~= player:getID() or player:isInEvent() then
        return false
    end

    local way   = quest.way
    local steps = stepsOf(way.log, way.quest)
    if player:hasCompletedQuest(way.log, way.quest) then
        finish(mind, way)
        return false
    end

    -- Everything for it first, so they only have to go there once
    quest.stage         = math.min(findStage(player, way, steps, quest.stage), #steps.together)
    local itemId, count = missingItem(player, steps, quest.stage)
    if itemId then
        return gather(adventurer, mind, player, quest, itemId, count)
    end

    local stop = steps.visit[steps.together[quest.stage].visit]
    if player:getZoneID() ~= stop[1] then
        if quest.goal ~= stop[1] then
            quest.goal = stop[1]
            talk.stayTogether(mind, player, stop[1])
            talk.giveDirections(mind, player, stop[1])
        end

        return false
    end

    quest.goal = nil
    local npc  = adventurer:getZone():queryEntitiesByName(stop[2])[1]
    if not npc then
        return false
    end

    remind(mind, quest, describeStep(steps, quest.stage))

    -- Go there ahead of the player, but not out of sight
    local toNpc    = adventurer:checkDistance(npc)
    local toPlayer = adventurer:checkDistance(player)
    if toNpc > atNpc and toPlayer <= waitFor then
        AdventurerBody.travel(adventurer:getID(), npc:getXPos(), npc:getYPos(), npc:getZPos())
        return true
    end

    return toNpc <= atNpc and toPlayer <= waitFor * 2
end

-----------------------------------
-- Being helped
-----------------------------------

-- Something from a monster that one of its own quests needs: way, item, how many, the monster
local function findNeed(adventurer, mind)
    for _, slot in ipairs(gear.slots) do
        for _, upgrade in ipairs(gear.upgradesFor(adventurer, slot)) do
            for _, way in ipairs(upgrade.ways) do
                if
                    way.kind == 'quest' and
                    work.effortOf(adventurer, mind, way, upgrade.item)
                then
                    for number, itemId in ipairs(way.trades) do
                        local count = way.counts[number] or 1
                        local prey  = gear.spare(adventurer, itemId) < count and gear.easiestWay(adventurer, itemId)
                        if prey and prey.kind == 'drop' then
                            return way, itemId, count, prey
                        end
                    end
                end
            end
        end
    end
end

-- Asks the player for a hand now and then. Returns whether it did.
helping.askForHelp = function(adventurer, mind, player)
    local notes    = mind.notes
    notes.nextPlea = notes.nextPlea or mind.now + firstPlea
    if
        mind.now < notes.nextPlea or
        notes.plan or
        notes.quest or
        notes.offer or
        mind.trading or
        (mind.lines and #mind.lines > 0)
    then
        return false
    end

    notes.nextPlea = mind.now + helpEvery
    local way, itemId, count, prey = findNeed(adventurer, mind)
    if not way then
        return false
    end

    local lacking = { { itemId, count - gear.spare(adventurer, itemId) } }
    talk.speak(mind, string.format('There is a quest I want to do, "%s". I still need %s from %s in %s. Could you help me? Say "yes".', way.title, crafting.listItems(lacking), string.gsub(prey.monster, '_', ' '), travel.zoneName(prey.zone)))
    talk.offer(mind, player, { kind = 'help', item = itemId, count = count, way = prey, title = way.title })
    return true
end

-- The player agreed
helping.accept = function(mind, player, details, tell)
    talk.speak(mind, 'You would? Thank you!', tell)
    talk.startFarming(mind, player, details)
    mind.notes.plan.mine  = true
    mind.notes.plan.title = details.title
end

-- It has everything for its own quest
helping.thank = function(mind, plan)
    bonds.add(mind, 15)
    talk.speak(mind, string.format('That is all I need for "%s". I will not forget this!', plan.title))
end

return helping
