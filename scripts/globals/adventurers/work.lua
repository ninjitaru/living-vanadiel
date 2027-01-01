-----------------------------------
-- The errands of an adventurer that take several steps: getting things, quests, crafting and orders.
-- Every step here answers 'busy', 'done' or 'failed'.
-----------------------------------
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
-----------------------------------
local questSteps = require('scripts/globals/adventurers/quest_steps')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.work = xi.adventurers.work or {}

local bonds    = xi.adventurers.bonds
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local work     = xi.adventurers.work

local talkRange    = 5    -- Yalms to an NPC or someone to trade with
local craftPause   = 17   -- Seconds between two crafts, so that the first is over
local practiceSize = 4    -- How many of the same thing they make in a row
local crystalStock = 12   -- Crystals of each kind they keep
local orderMinutes = 15   -- To bring the ingredients for something they agreed to make

local standSeconds = 4    -- Longer than the time between two decisions

local isCrystal = set{
    xi.item.FIRE_CRYSTAL,
    xi.item.ICE_CRYSTAL,
    xi.item.WIND_CRYSTAL,
    xi.item.EARTH_CRYSTAL,
    xi.item.LIGHTNING_CRYSTAL,
    xi.item.WATER_CRYSTAL,
    xi.item.LIGHT_CRYSTAL,
    xi.item.DARK_CRYSTAL,
}

-- Goes after a monster by name. Set by adventurers.lua.
work.chase = nil

-----------------------------------
-- What to keep
-----------------------------------

-- How many of something it wants to hold on to
local function keeps(adventurer, mind, itemId)
    local notes = mind.notes
    local count = isCrystal[itemId] and crystalStock or 0
    local craft = notes.craft
    if craft and craft.recipe.needs[itemId] then
        count = count + craft.recipe.needs[itemId] * craft.times
    end

    local order = notes.order
    if order and (order.recipe.needs[itemId] or order.recipe.item == itemId) then
        count = count + 99
    end

    local wish = notes.wish
    if wish then
        if wish.item == itemId then
            count = count + 1
        end

        for index, wanted in ipairs(wish.way.trades or {}) do
            if wanted == itemId then
                count = count + (wish.way.counts[index] or 1)
            end
        end

        if wish.recipe and wish.recipe.needs[itemId] then
            count = count + wish.recipe.needs[itemId]
        end
    end

    return count
end

work.helpOthers = function(adventurer, mind)
    if mind.now < (mind.nextHelp or 0) then
        return
    end

    mind.nextHelp = mind.now + 20
    local item, count, notice = crafting.helpOthers(adventurer, mind.now, function(itemId)
        return keeps(adventurer, mind, itemId)
    end)

    if not item then
        return
    end

    local what = crafting.listItems({ { item, count } })
    if notice.player then
        local player = GetPlayerByName(notice.name)
        talk.speak(mind, string.format('Your %s is ready! I sent it to your delivery box.', what), player and player:getID())
    elseif mind.sociability >= 50 then
        talk.speak(mind, string.format('%s was looking for %s, so I passed mine on.', notice.name, what))
    end
end

-----------------------------------
-- Getting one thing
-----------------------------------

-- Walks up to the NPC. Returns it once it is close enough, or nil and whether there is one.
local function approach(adventurer, name)
    local npc = travel.findPerson(adventurer:getZone(), name)
    if not npc then
        return nil, false
    end

    if adventurer:checkDistance(npc) > talkRange then
        AdventurerBody.travel(adventurer:getID(), npc:getXPos(), npc:getYPos(), npc:getZPos())
        return nil, true
    end

    return npc, true
end

-- For those who take something else than gil
local function payWith(adventurer, currency, price, item)
    if
        adventurer:getCurrency(currency) < price or
        not adventurer:addItem({ id = item, silent = true })
    then
        return 'failed'
    end

    adventurer:delCurrency(currency, price)
    return 'busy'
end

local function goShopping(adventurer, mind, way, item, count)
    local id            = adventurer:getID()
    local keeper, there = approach(adventurer, way.npc)
    if not keeper then
        mind.shopTries = (mind.shopTries or 0) + 1
        return there and mind.shopTries < 60 and 'busy' or 'failed'
    end

    mind.shopTries = 0
    AdventurerBody.talk(id, keeper)
    if way.kind == 'shop' then
        for _, slot in ipairs(gear.findJunk(adventurer, function(itemId)
            return keeps(adventurer, mind, itemId) > 0
        end)) do
            AdventurerBody.sell(id, slot)
        end
    end

    if way.kind == 'sparks' then
        return payWith(adventurer, 'spark_of_eminence', way.sparks, item)
    elseif way.kind == 'domain' then
        return payWith(adventurer, 'domain_points', way.points, item)
    end

    -- No more than it can pay for
    count = math.min(count, GetReadOnlyItem(item):getStackSize(), math.max(1, math.floor(adventurer:getGil() / math.max(way.price, 1))))
    local before = adventurer:getItemCount(item)
    if way.kind == 'guild' then
        AdventurerBody.buyFromGuild(id, item, count)
    else
        AdventurerBody.buy(id, item, count)
    end

    return adventurer:getItemCount(item) > before and 'busy' or 'failed'
end

-- goal is { item, count, way }
local function fetch(adventurer, mind, goal)
    if gear.spare(adventurer, goal.item) >= goal.count then
        return 'done'
    end

    local way = goal.way or gear.easiestWay(adventurer, goal.item)
    if not way then
        return 'failed'
    end

    goal.way = way
    if mind.zone ~= way.zone then
        return travel.go(adventurer, way.zone) and 'busy' or 'failed'
    end

    if way.kind == 'drop' then
        if not work.chase(adventurer, mind, way.name) then
            -- They come back after a while
            AdventurerBody.roam(adventurer:getID(), true)
        end

        return 'busy'
    end

    return goShopping(adventurer, mind, way, goal.item, goal.count - gear.spare(adventurer, goal.item))
end

-- Gets the first thing on a list that it does not have yet. memory keeps the chosen way between steps.
local function fetchAll(adventurer, mind, list, memory)
    for _, entry in ipairs(list) do
        if gear.spare(adventurer, entry[1]) < entry[2] then
            if not memory.goal or memory.goal.item ~= entry[1] then
                memory.goal = { item = entry[1], count = entry[2] }
            end

            return fetch(adventurer, mind, memory.goal)
        end
    end

    return 'done'
end

-----------------------------------
-- Crafting
-----------------------------------

local function isCrafting(adventurer)
    return adventurer:getAnimation() == xi.animation.SYNTH
end

-- Makes something once everything for it is there
local function makeOne(adventurer, mind, recipe)
    AdventurerBody.standStill(adventurer:getID(), standSeconds)
    if isCrafting(adventurer) or mind.now < (mind.nextCraft or 0) then
        return 'busy'
    end

    adventurer:delStatusEffectSilent(xi.effect.MOUNTED)
    mind.nextCraft = mind.now + craftPause
    return AdventurerBody.craft(adventurer:getID(), recipe.crystal, recipe.ingredients) and 'busy' or 'failed'
end

local function needsFor(recipe, times)
    local list = {}
    for itemId, count in pairs(recipe.needs) do
        table.insert(list, { itemId, count * times })
    end

    table.sort(list, function(a, b)
        return a[1] < b[1]
    end)

    return list
end

-- Picks something to make: what somebody asked for, or else what teaches it the most. Returns whether there is any.
work.planPractice = function(adventurer, mind)
    local recipe, whom = crafting.findOrder(adventurer, mind.now)
    local craft        = bonds.favouriteCraft(adventurer)
    local times        = 1
    if recipe and not adventurer:hasItem(recipe.crystal) then
        recipe = nil
    end

    if not recipe then
        whom   = nil
        times  = practiceSize
        recipe = crafting.lesson(adventurer, craft, { hardest = 8, purse = adventurer:getGil() / practiceSize, hunts = 2, crystals = true })
    end

    if not recipe then
        return false
    end

    mind.notes.craft = { recipe = recipe, times = math.min(times, adventurer:getItemCount(recipe.crystal)), whom = whom, memory = {} }
    return true
end

work.practise = function(adventurer, mind)
    local plan = mind.notes.craft
    if not plan then
        return 'done'
    end

    if isCrafting(adventurer) or mind.now < (mind.nextCraft or 0) then
        AdventurerBody.standStill(adventurer:getID(), standSeconds)
        return 'busy'
    end

    if plan.times <= 0 or not adventurer:hasItem(plan.recipe.crystal) then
        mind.notes.craft = nil
        crafting.learnRanks(adventurer)
        return 'done'
    end

    -- The full amount only for the shopping, not again after each craft
    local result = plan.ready and 'done' or fetchAll(adventurer, mind, needsFor(plan.recipe, plan.times), plan.memory)
    if result == 'done' then
        plan.ready = true
        result     = makeOne(adventurer, mind, plan.recipe)
        plan.times = plan.times - 1
    end

    if result == 'failed' then
        -- Maybe someone else has it
        local lacking = {}
        for _, entry in ipairs(crafting.lacking(adventurer, plan.recipe, 1)) do
            lacking[entry[1]] = entry[2]
        end

        if next(lacking) then
            crafting.ask(adventurer:getID(), adventurer:getName(), lacking, mind.now + 3600, false)
        end

        mind.notes.craft = nil
    end

    return result
end

-----------------------------------
-- Quests
-----------------------------------

local function tradesOf(way)
    local list = {}
    for index, itemId in ipairs(way.trades) do
        table.insert(list, { itemId, way.counts[index] or 1 })
    end

    return list
end

-- Hands over everything at once, and after that one kind at a time, in case they each want something else
local function giveNext(adventurer, npc, trades, visit)
    if visit.given == 0 then
        AdventurerBody.tradeNpc(adventurer:getID(), npc, trades)
    else
        AdventurerBody.tradeNpc(adventurer:getID(), npc, { trades[visit.given] })
    end

    visit.given = visit.given + 1
end

-- Gathers what the quest takes and visits everyone in it in turn, until it is finished. The quest's own script decides
-- what happens. Only quests from quest_steps.lua, which says whom to visit and what to answer.
local function doQuest(adventurer, mind, wish)
    local way    = wish.way
    local steps  = questSteps[way.log][way.quest]
    local trades = tradesOf(way)
    local status = gear.questStatus(adventurer, way.log, way.quest)
    if status == xi.questStatus.QUEST_COMPLETED then
        return adventurer:hasItem(wish.item) and 'done' or 'failed'
    end

    wish.memory  = wish.memory or {}
    wish.visit   = wish.visit or { count = 1, given = 0 }
    local visit  = wish.visit
    if visit.count == 1 then
        local result = fetchAll(adventurer, mind, trades, wish.memory)
        if result ~= 'done' then
            return result
        end
    elseif visit.count > #steps.visit * 4 then
        return 'failed'
    end

    local stop = steps.visit[(visit.count - 1) % #steps.visit + 1]
    if mind.zone ~= stop[1] then
        return travel.go(adventurer, stop[1]) and 'busy' or 'failed'
    end

    -- Some are only there at certain hours
    local npc, there = approach(adventurer, stop[2])
    if not npc and there then
        return 'busy'
    end

    local isGiving = status == xi.questStatus.QUEST_ACCEPTED and visit.talked and visit.given <= (#trades > 1 and #trades or 0) and #trades > 0
    if not npc or (visit.talked and not isGiving) then
        wish.visit = { count = visit.count + 1, given = 0 }
        return 'busy'
    end

    AdventurerBody.pick(adventurer:getID(), status == xi.questStatus.QUEST_AVAILABLE and steps.accept or steps.answer)
    if isGiving then
        giveNext(adventurer, npc, trades, visit)
    else
        visit.talked = true
        AdventurerBody.talk(adventurer:getID(), npc)
    end

    return 'busy'
end

-----------------------------------
-- Better gear
-----------------------------------

local function questEffort(adventurer, mind, way)
    local steps = questSteps[way.log] and questSteps[way.log][way.quest]
    local area  = questSteps.fame[way.log]
    if
        not steps or
        gear.questStatus(adventurer, way.log, way.quest) == xi.questStatus.QUEST_COMPLETED or
        (area and adventurer:getFameLevel(area) < way.fame)
    then
        return nil
    end

    for _, quest in ipairs(steps.after or {}) do
        if not adventurer:hasCompletedQuest(quest[1], quest[2]) then
            return nil
        end
    end

    local total = 10
    local from  = mind.zone
    for _, stop in ipairs(steps.visit) do
        if stop[1] ~= from then
            local route = AdventurerAtlas.findRoute(from, stop[1])
            if #route == 0 then
                return nil
            end

            total = total + #route * 3
            from  = stop[1]
        end
    end

    for index, wanted in ipairs(way.trades) do
        local _, effort = gear.easiestWay(adventurer, wanted)
        local count     = way.counts[index] or 1
        if gear.spare(adventurer, wanted) < count then
            if not effort then
                return nil
            end

            total = total + effort * math.sqrt(count)
        end
    end

    return total
end

local function craftEffort(adventurer, itemId)
    local recipe = crafting.recipeFor(itemId)
    if not recipe or not gear.canTrade(itemId) then
        return nil
    end

    local isAble = crafting.canMake(adventurer, recipe)
    if not isAble then
        return crafting.findMaker(recipe, adventurer:getID()) and 40 or nil
    end

    local total = 10
    for ingredient, count in pairs(recipe.needs) do
        local _, effort = gear.easiestWay(adventurer, ingredient)
        if gear.spare(adventurer, ingredient) < count then
            if not effort then
                return nil
            end

            total = total + effort
        end
    end

    return total
end

-- It has to make the cursed piece itself. Nobody gives their ore away.
local function abjurationEffort(adventurer, way)
    local total = 15
    if way.missing then
        return nil
    elseif gear.spare(adventurer, way.trades[1]) == 0 then
        local _, effort = gear.easiestWay(adventurer, way.trades[1])
        if not effort then
            return nil
        end

        total = total + effort
    end

    if gear.spare(adventurer, way.trades[2]) == 0 then
        local recipe = crafting.recipeFor(way.trades[2])
        local effort = recipe and crafting.canMake(adventurer, recipe) and craftEffort(adventurer, way.trades[2])
        if not effort then
            return nil
        end

        total = total + effort
    end

    return total
end

-- How much work a quest, a craft or an abjuration is, or nil if it cannot do that
work.effortOf = function(adventurer, mind, way, itemId)
    if way.kind == 'quest' then
        return questEffort(adventurer, mind, way)
    elseif way.kind == 'craft' then
        return craftEffort(adventurer, itemId)
    elseif way.kind == 'abjuration' then
        return abjurationEffort(adventurer, way)
    end
end

-- Makes the cursed piece, buys the abjuration, and takes both to the one who lifts the curse
local function liftCurse(adventurer, mind, wish)
    local way    = wish.way
    wish.memory  = wish.memory or {}
    wish.recipe  = wish.recipe or crafting.recipeFor(way.trades[2])
    local recipe = wish.recipe
    if
        recipe and
        recipe.better ~= way.trades[2] and
        gear.spare(adventurer, recipe.better) > 0
    then
        -- It came out better than planned, and so will the armor
        way.trades = { way.trades[1], recipe.better }
        wish.item  = gear.fromAbjuration(way.trades[1], recipe.better) or wish.item
    end

    if gear.spare(adventurer, way.trades[2]) == 0 then
        if not recipe or not adventurer:hasItem(recipe.crystal) then
            return 'failed'
        end

        local result = fetchAll(adventurer, mind, needsFor(recipe, 1), wish.memory)
        return result == 'done' and makeOne(adventurer, mind, recipe) or result
    end

    local result = fetchAll(adventurer, mind, { { way.trades[1], 1 } }, wish.memory)
    if result ~= 'done' then
        return result
    elseif mind.zone ~= way.zone then
        return travel.go(adventurer, way.zone) and 'busy' or 'failed'
    end

    local npc, there = approach(adventurer, way.npc)
    if npc then
        wish.asked = (wish.asked or 0) + 1
        AdventurerBody.pick(adventurer:getID(), 0)
        AdventurerBody.tradeNpc(adventurer:getID(), npc, { { way.trades[1], 1 }, { way.trades[2], 1 } })
    end

    return (npc or there) and (wish.asked or 0) < 5 and 'busy' or 'failed'
end

work.getGear = function(adventurer, mind, wish)
    local kind = wish.way.kind
    if kind == 'quest' then
        return doQuest(adventurer, mind, wish)
    elseif kind == 'abjuration' then
        return liftCurse(adventurer, mind, wish)
    elseif kind ~= 'craft' then
        return fetch(adventurer, mind, { item = wish.item, count = 1, way = wish.way })
    end

    wish.recipe  = wish.recipe or crafting.recipeFor(wish.item)
    wish.memory  = wish.memory or {}
    local recipe = wish.recipe
    if
        crafting.canMake(adventurer, recipe) and
        adventurer:hasItem(recipe.crystal)
    then
        local result = fetchAll(adventurer, mind, needsFor(recipe, 1), wish.memory)
        return result == 'done' and makeOne(adventurer, mind, recipe) or result
    end

    -- Someone with the skill makes it, and this one gets on with something else until then
    crafting.ask(adventurer:getID(), adventurer:getName(), { [wish.item] = 1 }, mind.now + 7200, false)
    return 'failed'
end

-----------------------------------
-- Trading with a player
-----------------------------------

local function bagOf(adventurer)
    local bag = {}
    for _, item in ipairs(adventurer:getItems()) do
        bag[item:getID()] = adventurer:getItemCount(item:getID())
    end

    return bag
end

-- Takes what a player hands over in the trade window. Returns whether it is busy with that.
work.receive = function(adventurer, mind)
    if mind.trading then
        return false
    end

    if AdventurerBody.acceptTrade(adventurer:getID()) == 'open' then
        mind.bag = mind.bag or bagOf(adventurer)
        return true
    end

    if not mind.bag then
        return false
    end

    local got = {}
    for itemId, count in pairs(bagOf(adventurer)) do
        if count > (mind.bag[itemId] or 0) and itemId ~= 65535 then
            table.insert(got, { itemId, count - (mind.bag[itemId] or 0) })
        end
    end

    mind.bag    = nil
    local order = mind.notes.order
    if #got == 0 then
        return false
    end

    if order then
        for _, entry in ipairs(got) do
            order.received[entry[1]] = (order.received[entry[1]] or 0) + entry[2]
        end

        order.asked = false
    else
        talk.speak(mind, string.format('%s, for me? Thank you!', crafting.listItems(got)))
        bonds.add(mind, 5)
        if mind.bond then
            AdventurerBody.remember(adventurer:getID(), mind.bond.player, 'gift', crafting.listItems(got))
        end
    end

    return true
end

-- Hands over a gift in the normal trade window. Returns whether it is busy with that.
work.handOver = function(adventurer, mind)
    local trading = mind.trading
    if not trading then
        return false
    end

    local id     = adventurer:getID()
    local player = GetPlayerByID(trading.player)
    local count  = trading.count or 1
    if gear.spare(adventurer, trading.item) < count then
        mind.trading = nil
        AdventurerBody.cancelTrade(id)
        talk.speak(mind, 'Enjoy it!')
        AdventurerBody.remember(id, trading.player, 'gave', gear.itemName(trading.item))
        return false
    end

    if
        mind.now > trading.till or
        not player or
        player:getZoneID() ~= adventurer:getZoneID()
    then
        mind.trading = nil
        AdventurerBody.cancelTrade(id)
        if
            trading.mail and
            AdventurerBody.mail(id, trading.player, trading.item, count)
        then
            talk.speak(mind, 'I sent it to your delivery box instead.', trading.player)
        else
            talk.speak(mind, 'Maybe later, then.')
        end

        return false
    end

    if adventurer:checkDistance(player) > talkRange then
        AdventurerBody.standStill(id, 0)
        AdventurerBody.travel(id, player:getXPos(), player:getYPos(), player:getZPos())
        return true
    end

    AdventurerBody.standStill(id, standSeconds)

    if not trading.asked then
        trading.asked = true
        AdventurerBody.offerTrade(id, player, trading.item, count)
    elseif
        AdventurerBody.continueTrade(id) == 'closed' and
        gear.spare(adventurer, trading.item) >= count
    then
        if trading.mail then
            trading.till = 0
        else
            mind.trading = nil
            talk.speak(mind, 'No? I will hold on to it, then.')
        end
    end

    return true
end

-----------------------------------
-- Making something for a player
-----------------------------------

work.takeOrder = function(adventurer, mind, player, recipe, times)
    -- Whatever it was up to can wait
    AdventurerBody.travelToZone(adventurer:getID(), 0)
    AdventurerBody.standStill(adventurer:getID(), 0)
    mind.notes.order =
    {
        recipe   = recipe,
        times    = times or 1,
        player   = player:getID(),
        till     = mind.now + orderMinutes * 60,
        received = {},
        before   =
        {
            [recipe.item  ] = gear.spare(adventurer, recipe.item),
            [recipe.better] = gear.spare(adventurer, recipe.better),
        },
    }
end

-- Gives back what it still holds of someone's ingredients
work.dropOrder = function(adventurer, mind)
    local order      = mind.notes.order
    mind.notes.order = nil
    for itemId, count in pairs(order and order.received or {}) do
        local left = math.min(count, gear.spare(adventurer, itemId))
        if left > 0 then
            AdventurerBody.mail(adventurer:getID(), order.player, itemId, left)
        end
    end
end

-- Returns whether it is busy with an order
work.fillOrder = function(adventurer, mind)
    if mind.trading then
        return work.handOver(adventurer, mind)
    end

    local order = mind.notes.order
    if not order or adventurer:isEngaged() then
        return false
    end

    local player = GetPlayerByID(order.player)
    if mind.now > order.till or not player then
        talk.speak(mind, 'I could not finish it. Your things are in your delivery box.', order.player)
        work.dropOrder(adventurer, mind)
        return false
    end

    AdventurerBody.standStill(adventurer:getID(), standSeconds)
    if isCrafting(adventurer) or mind.now < (mind.nextCraft or 0) then
        return true
    end

    -- The good version has another item id
    local recipe = order.recipe
    for _, itemId in ipairs({ recipe.better, recipe.item }) do
        local have = gear.spare(adventurer, itemId) - order.before[itemId]
        if order.started and have > 0 then
            mind.notes.order = nil
            mind.trading     = { item = itemId, count = math.min(have, GetReadOnlyItem(itemId):getStackSize()), player = order.player, till = mind.now + 60, mail = true }
            talk.speak(mind, string.format('Done! Here is your %s.', gear.itemName(itemId)))
            bonds.add(mind, 5)
            return true
        end
    end

    local lacking = crafting.lacking(adventurer, recipe, 1)
    if #lacking == 0 then
        order.started = true
        if not order.told then
            order.told = true
            talk.speak(mind, 'That is everything. Watch this!')
        end

        -- If it fails it needs another crystal, and asks for that
        order.asked = false
        makeOne(adventurer, mind, recipe)
    elseif not order.asked then
        order.asked = true
        talk.speak(mind, string.format('Trade me these and I will make it: %s.', crafting.listItems(lacking)))
    end

    return true
end

return work
