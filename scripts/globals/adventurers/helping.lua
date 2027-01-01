-----------------------------------
-- Doing a quest together. They help a player with one, step by step, and ask for help with their own.
-- The steps of quests for gear come from quest_steps.lua, and those of the story and other big quests from guide.lua.
-----------------------------------
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/company')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/guide')
require('scripts/globals/adventurers/story')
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
local company  = xi.adventurers.company
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local guide    = xi.adventurers.guide
local helping  = xi.adventurers.helping
local story    = xi.adventurers.story
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local work     = xi.adventurers.work

local atNpc       = 6    -- Yalms to stand next to an NPC
local waitFor     = 20   -- Yalms the player may fall behind
local remindEvery = 45   -- Seconds before it says again what to do
local firstPlea   = 300  -- Seconds together before it asks for help
local helpEvery   = 1800 -- Seconds before it asks for help again
local planEvery   = 120  -- Seconds before it thinks a big quest over, if nothing happens
local tipEvery    = 90   -- Seconds between ideas it brings up itself
local otherTips   = 2    -- How many of them are about gear before it talks of missions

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

local function isComplete(player, way)
    return gear.questStatus(player, way.log, way.quest) == xi.questStatus.QUEST_COMPLETED
end

-- What somebody in a quest wants from this player, or nil
local function tradeOf(player, step)
    local other = step.instead
    return other and player:getCharVar(other.var[1]) == other.var[2] and other.trade or step.trade
end

-- Whether someone could do this quest from start to end: nil, or why not
helping.obstacle = function(player, way)
    local steps = stepsOf(way.log, way.quest)
    if not steps or not steps.together then
        return 'I know who to talk to, but not every step of it.'
    elseif isComplete(player, way) then
        return steps.gives and string.format('You have %s already.', gear.oneOf(steps.gives)) or 'You did that one already.'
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
                    local started = gear.questStatus(player, way.log, way.quest) == xi.questStatus.QUEST_ACCEPTED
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
        local step = steps.together[index]
        for _, list in ipairs({ step.show or {}, tradeOf(player, step) or {} }) do
            for _, entry in ipairs(list) do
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
local function describeStep(player, steps, stage)
    local step  = steps.together[stage]
    local trade = tradeOf(player, step)
    local npc   = steps.visit[step.visit][2]
    local place = things[npc] and string.format('the %s', string.gsub(gear.pretty(npc), '%d', '')) or gear.pretty(npc)
    if string.match(npc, '^qm%d*$') then
        place = 'the ??? here'
    end

    if trade and trade[1][1] == 'gil' then
        return string.format('Trade %u gil to %s.', trade[1][2], place)
    elseif trade then
        return string.format('Trade %s to %s.', crafting.listItems(trade), place)
    end

    local last    = steps.together[stage - 1]
    local isAgain = last and last.visit == step.visit and not last.trade
    local isThing = things[npc] or string.match(npc, '^qm%d*$') or string.sub(npc, 1, 1) == '_'
    local text    = string.format('%s %s%s. If there is a question, say yes.', isThing and 'Take a look at' or 'Talk to', place, isAgain and ' again' or '')
    text          = step.tip and string.format('%s %s', text, step.tip) or text
    return step.later and string.format('Leave this area for a moment and come back. Then: %s', text) or text
end

helping.isStepDone = function(player, way, step)
    if step.ends then
        return isComplete(player, way)
    elseif step.starts then
        return gear.questStatus(player, way.log, way.quest) ~= xi.questStatus.QUEST_AVAILABLE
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

local function finish(adventurer, mind, player, way)
    mind.notes.quest = nil
    bonds.add(mind, 10)
    company.remember(adventurer, player, 'quest', way.title)
    talk.speak(mind, string.format('We did it! "%s" is done. Well played.', way.title))
end

-- The player says this step is done. They know better.
helping.skip = function(mind, tell)
    local quest = mind.notes.quest
    if quest.goal then
        quest.mark = nil
        quest.said = nil
        talk.speak(mind, 'Let me see what comes next.', tell)
        return
    end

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

-----------------------------------
-- The big ones
-----------------------------------

-- The steps that are left, or nil and what is missing. isWhole: it knows the way to the very end.
local function lookAhead(player, goal)
    local steps, far, state = story.plan(player, goal)
    if steps or #far > 0 then
        return steps or far, nil, state, steps ~= nil
    end

    local needs, pretend = story.needs(player, goal)
    if needs then
        steps, far = story.plan(player, goal, pretend)
        return nil, needs, nil, steps ~= nil
    end

    return nil, nil, nil, false
end

-- Tells about a mission or a big quest: what it takes and what comes first. Then it offers to do it together.
helping.tellStory = function(mind, player, entry, wantsHelp, tell)
    if story.isDone(player, entry.goal) then
        talk.speak(mind, string.format('You did "%s" already.', entry.title), tell)
        return
    end

    local steps, needs, _, isWhole = lookAhead(player, entry.goal)
    if not steps then
        local text, first = guide.describeNeeds(player, needs or {}, entry.goal)
        talk.speak(mind, string.format('"%s"? %s', entry.title, text), tell)
        if
            first and
            (gear.questTitle(first.goal.log, first.goal.quest) == nil or first.goal.mission)
        then
            talk.speak(mind, string.format('Shall we start with "%s"? Say "yes".', first.title), tell)
            talk.offer(mind, player, { kind = 'story', entry = first })
        end

        return
    end

    local way = { title = entry.title, goal = entry.goal }
    if wantsHelp then
        helping.startStory(mind, player, way, tell)
        return
    end

    local first = steps[1]
    local where = first.zone and string.format(' in %s', travel.zoneName(first.zone)) or ''
    talk.speak(mind, string.format('"%s"? %s, %u %s to go. It goes on%s.', entry.title, isWhole and 'I know the whole way' or 'I know how it goes on, but not all of it', #steps, #steps == 1 and 'step' or 'steps', where), tell)
    talk.speak(mind, 'Shall we do it together? Say "yes".', tell)
    talk.offer(mind, player, { kind = 'story', entry = entry })
end

helping.startStory = function(mind, player, way, tell)
    mind.notes.plan  = nil
    mind.notes.quest = { way = way, goal = way.goal, player = player:getID() }
    talk.stayTogether(mind, player)
    talk.speak(mind, string.format('Let us do "%s"!', way.title), tell)
end

-- Brings up the mission the player is on, or the next one. Once for each, and not before other things it has to say. Returns
-- whether it did.
helping.suggestStory = function(mind, player)
    local notes = mind.notes
    if
        mind.now < (mind.nextTip or 0) or
        (notes.tips or 0) < otherTips or
        notes.plan or
        notes.quest or
        notes.offer or
        mind.trading or
        (mind.lines and #mind.lines > 0)
    then
        return false
    end

    local entry = guide.next(player)
    notes.told  = notes.told or {}
    if not entry or notes.told[entry.title] then
        return false
    end

    notes.told[entry.title] = true
    local steps             = story.plan(player, entry.goal)
    if not steps then
        return false
    end

    mind.nextTip    = mind.now + tipEvery
    local isStarted = player:getCurrentMission(entry.goal.log) == entry.goal.mission
    talk.speak(mind, string.format(isStarted and 'How is it going with "%s"? I know what comes next.' or 'You could do "%s" next. I know how it goes.', entry.title))
    talk.speak(mind, 'Shall we do it together? Say "yes".')
    talk.offer(mind, player, { kind = 'story', entry = entry })
    return true
end

-- Whether it has to think again: something changed, or it is a while ago
local function isOld(mind, player, quest)
    return not quest.mark or mind.now >= quest.planAgain or quest.mark ~= story.mark(player, quest.state)
end

-- Goes to a place ahead of the player, but not out of sight. Returns whether it leads.
local function goAhead(adventurer, player, x, y, z)
    local toPlace  = adventurer:checkDistance(x, y or adventurer:getYPos(), z)
    local toPlayer = adventurer:checkDistance(player)
    if toPlace > atNpc and toPlayer <= waitFor then
        AdventurerBody.travel(adventurer:getID(), x, y or adventurer:getYPos(), z)
        return true
    end

    return toPlace <= atNpc and toPlayer <= waitFor * 2
end

-- The closest thing or monster of that name
local function closest(adventurer, step)
    local best
    local bestAway = math.huge
    for _, entity in ipairs(adventurer:getZone():queryEntitiesByName(step.who)) do
        local away   = step.at and entity:checkDistance(step.at[1], step.at[2], step.at[3]) or adventurer:checkDistance(entity)
        local isGood = step.id_ == nil or step.id_ == 0 or entity:getID() == step.id_

        -- Scenes have their own hidden copy of some people
        away = entity:getStatus() == xi.status.NORMAL and away or away + 10000
        if
            isGood and
            away < bestAway and
            (step.kind ~= 'kill' or entity:isMob() and entity:isAlive())
        then
            best     = entity
            bestAway = away
        end
    end

    return best
end

-- Where somebody has to be for this step, and the way in there if only one is right
local function aimOf(player, step)
    if step.kind ~= 'enter' then
        return step.zone
    end

    -- For a scene on arrival they have to come from the right side
    local door = step.place and guide.findEntrance(step) or nil
    local from = door and door.zone or step.from
    return from and player:getZoneID() ~= from and from or step.zone, door
end

local function leadStory(adventurer, mind, player, quest)
    if story.isDone(player, quest.goal) then
        finish(adventurer, mind, player, quest.way)
        return false
    elseif player:getBattlefield() or player:getInstance() then
        return false
    end

    if isOld(mind, player, quest) then
        local steps, needs, state = lookAhead(player, quest.goal)
        if not steps then
            mind.notes.quest = nil
            AdventurerBody.remember(adventurer:getID(), player:getID(), 'open', quest.way.title)
            talk.speak(mind, needs and guide.describeNeeds(player, needs, quest.goal) or 'I do not know how this goes on from here. You will have to look around.')
            return false
        end

        quest.steps     = steps
        quest.state     = state
        quest.mark      = story.mark(player, state)
        quest.planAgain = mind.now + planEvery
    end

    local itemId, count = guide.missingItem(player, quest.steps)
    if itemId then
        return gather(adventurer, mind, player, quest, itemId, count)
    end

    local step      = quest.steps[1]
    local here      = player:getZoneID()
    local aim, door = aimOf(player, step)
    if door and here == door.zone then
        remind(mind, quest, guide.describeStep(step))
        return goAhead(adventurer, player, door[1], door[2], door[3])
    elseif aim and here ~= aim then
        if quest.heading ~= aim then
            quest.heading = aim
            talk.stayTogether(mind, player, aim)
            talk.giveDirections(mind, player, aim)
        end

        return false
    end

    quest.heading = nil
    remind(mind, quest, guide.describeStep(step))
    if step.kind == 'walk' then
        local spot = guide.findSpot(step.zone, step.area)
        return spot ~= nil and goAhead(adventurer, player, spot[1], spot[2], spot[3])
    end

    local target = step.zone and step.who and step.kind ~= 'deed' and closest(adventurer, step)
    if not target then
        return false
    end

    local leads = goAhead(adventurer, player, target:getXPos(), target:getYPos(), target:getZPos())
    if leads and step.kind == 'kill' and adventurer:checkDistance(target) <= 15 then
        AdventurerBody.attack(adventurer:getID(), target)
    end

    return leads
end

-- Leads a player through a quest. Returns whether it goes ahead by itself.
helping.lead = function(adventurer, mind, player)
    local quest = mind.notes.quest
    if not quest or quest.player ~= player:getID() or player:isInEvent() then
        return false
    elseif quest.goal then
        return leadStory(adventurer, mind, player, quest)
    end

    local way   = quest.way
    local steps = stepsOf(way.log, way.quest)
    if isComplete(player, way) then
        finish(adventurer, mind, player, way)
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
        if quest.heading ~= stop[1] then
            quest.heading = stop[1]
            talk.stayTogether(mind, player, stop[1])
            talk.giveDirections(mind, player, stop[1])
        end

        return false
    end

    quest.heading = nil
    local npc     = travel.findPerson(adventurer:getZone(), stop[2])
    if not npc then
        return false
    end

    remind(mind, quest, describeStep(player, steps, quest.stage))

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
helping.thank = function(adventurer, mind, player, plan)
    bonds.add(mind, 15)
    company.remember(adventurer, player, 'helped', plan.title)
    talk.speak(mind, string.format('That is all I need for "%s". I will not forget this!', plan.title))
end

return helping
