-----------------------------------
-- What adventurers know about crafting: what to make, what it takes, and who needs what.
-----------------------------------
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/words')
-----------------------------------
local recipes = require('scripts/globals/adventurers/recipes')
local gear    = xi.adventurers.gear
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.crafting = xi.adventurers.crafting or {}

local crafting = xi.adventurers.crafting

crafting.names  = { 'Woodworking', 'Smithing', 'Goldsmithing', 'Clothcraft', 'Leathercraft', 'Bonecraft', 'Alchemy', 'Cooking' }
crafting.skills =
{
    xi.skill.WOODWORKING,
    xi.skill.SMITHING,
    xi.skill.GOLDSMITHING,
    xi.skill.CLOTHCRAFT,
    xi.skill.LEATHERCRAFT,
    xi.skill.BONECRAFT,
    xi.skill.ALCHEMY,
    xi.skill.COOKING,
}

-- Other words for each craft
crafting.words =
{
    { 'woodworking', 'carpentry', 'carpenter', 'woodworker' },
    { 'smithing', 'blacksmith', 'smith', 'blacksmithing' },
    { 'goldsmithing', 'goldsmith', 'jeweler' },
    { 'clothcraft', 'weaving', 'weaver', 'tailor', 'sewing' },
    { 'leathercraft', 'leatherworking', 'tanning', 'tanner' },
    { 'bonecraft', 'bonecrafting' },
    { 'alchemy', 'alchemist' },
    { 'cooking', 'cook', 'culinarian', 'chef' },
}

-- Which craft somebody mentions
crafting.find = function(text)
    for craft, names in ipairs(crafting.words) do
        if xi.adventurers.words.says(text, names) then
            return craft
        end
    end
end

-- The same rule as resolveRecipe in synthutils.cpp: up to 15 levels too hard can be tried
local tooHard = 14

-----------------------------------
-- Recipes
-----------------------------------

local byResult
local byCraft

local function isEnabled(recipe)
    return not recipe[8] or
        not xi.settings.main.RESTRICT_CONTENT or
        xi.settings.main.RESTRICT_CONTENT == 0 or
        xi.settings.main[string.format('ENABLE_%s', recipe[8])] ~= 0
end

local function load()
    byResult = {}
    byCraft  = { {}, {}, {}, {}, {}, {}, {}, {} }
    for _, entry in ipairs(recipes) do
        if isEnabled(entry) then
            local recipe = { item = entry[1], amount = entry[2], better = entry[3], craft = entry[4], skill = entry[5], crystal = entry[6], ingredients = entry[7], others = entry[9] or {}, needs = {} }
            for _, itemId in ipairs(recipe.ingredients) do
                recipe.needs[itemId] = (recipe.needs[itemId] or 0) + 1
            end

            table.insert(byCraft[recipe.craft], recipe)
            for _, itemId in ipairs(recipe.better ~= recipe.item and { recipe.item, recipe.better } or { recipe.item }) do
                byResult[itemId] = byResult[itemId] or {}
                table.insert(byResult[itemId], recipe)
            end
        end
    end
end

crafting.skillOf = function(someone, craft)
    return someone:getCharSkillLevel(crafting.skills[craft]) / 10
end

crafting.canMake = function(someone, recipe)
    if crafting.skillOf(someone, recipe.craft) + tooHard < recipe.skill then
        return false
    end

    for craft, skill in pairs(recipe.others) do
        if crafting.skillOf(someone, craft) + tooHard < skill then
            return false
        end
    end

    return true
end

-- What it still lacks: { { item, how many } }, the crystal included
crafting.lacking = function(someone, recipe, times)
    local list = {}
    if someone:getItemCount(recipe.crystal) < times then
        table.insert(list, { recipe.crystal, times - someone:getItemCount(recipe.crystal) })
    end

    for itemId, count in pairs(recipe.needs) do
        local missing = count * times - gear.spare(someone, itemId)
        if missing > 0 then
            table.insert(list, { itemId, missing })
        end
    end

    table.sort(list, function(a, b)
        return a[1] < b[1]
    end)

    return list
end

-- The easiest recipe for an item. With someone, only what they have the skill for.
crafting.recipeFor = function(itemId, someone)
    if not byResult then
        load()
    end

    local best
    for _, recipe in ipairs(byResult[itemId] or {}) do
        if
            recipe.item == itemId and
            (not someone or crafting.canMake(someone, recipe)) and
            (not best or recipe.skill < best.skill)
        then
            best = recipe
        end
    end

    return best
end

-- The easiest recipe that makes this when it comes out better than usual
crafting.luckyRecipeFor = function(itemId)
    if not byResult then
        load()
    end

    local best
    for _, recipe in ipairs(byResult[itemId] or {}) do
        if recipe.item ~= itemId and (not best or recipe.skill < best.skill) then
            best = recipe
        end
    end

    return best
end

-- "3 Copper Ore, Tin Ore"
crafting.listItems = function(list)
    local names = {}
    for _, entry in ipairs(list) do
        table.insert(names, entry[2] > 1 and string.format('%u %s', entry[2], gear.itemName(entry[1])) or gear.itemName(entry[1]))
    end

    return table.concat(names, ', ')
end

-----------------------------------
-- Levelling a craft
-----------------------------------

-- The cheapest shop price of everything in a recipe. Things nobody sells count as this much.
local notSold = 400

-- All that goes into one, as a list in words
crafting.describeNeeds = function(recipe)
    local counts = {}
    local list   = { { recipe.crystal, 1 } }
    for _, itemId in ipairs(recipe.ingredients) do
        if not counts[itemId] then
            counts[itemId] = { itemId, 0 }
            table.insert(list, counts[itemId])
        end

        counts[itemId][2] = counts[itemId][2] + 1
    end

    return crafting.listItems(list)
end

-- Where nobody gets to at a low level: Aht Urhgan, Tavnazia, Adoulin, and the towns behind the jungle and the desert
local isFar = { [26] = true, [48] = true, [50] = true, [53] = true, [247] = true, [250] = true, [252] = true, [256] = true, [257] = true }

-- The first way to get something that they can use at their level
crafting.wayFor = function(someone, itemId)
    local ways = gear.ways(someone, itemId)
    for _, way in ipairs(ways) do
        if someone:getMainLvl() >= 50 or not isFar[way.zone] then
            return way
        end
    end

    return ways[1]
end

local function costOf(someone, recipe, near)
    local cost  = 0
    local hunts = 0
    for itemId, count in pairs(recipe.needs) do
        local cheapest
        local dropped
        for _, way in ipairs(gear.ways(someone, itemId)) do
            if
                way.price and
                (not near or not isFar[way.zone]) and
                (not cheapest or way.price < cheapest)
            then
                cheapest = way.price
            end

            dropped = dropped or (way.kind == 'drop' and not way.notorious)
        end

        if not cheapest and not dropped then
            return nil
        end

        hunts = hunts + (cheapest and 0 or count)
        cost  = cost + (cheapest or notSold) * count
    end

    return cost, hunts
end

-- What to make to get better at a craft: a bit harder than their skill, cheap and easy to get. success is whether they
-- must be able to do it reliably. crystals limits it to what they carry. near leaves out shops far away.
crafting.lesson = function(someone, craft, options)
    if not byCraft then
        load()
    end

    local skill = math.floor(crafting.skillOf(someone, craft))
    local best
    local bestValue = 0
    for _, recipe in ipairs(byCraft[craft]) do
        local gap = recipe.skill - skill
        if
            gap >= -4 and
            gap <= options.hardest and
            crafting.canMake(someone, recipe) and
            (not options.crystals or someone:hasItem(recipe.crystal))
        then
            local cost, hunts = costOf(someone, recipe, options.near)
            if cost and cost <= options.purse and hunts <= options.hunts then
                -- Harder ones teach more, up to a point
                local value = (gap > 0 and 2 + gap or 1) / (50 + cost)
                if value > bestValue then
                    best      = recipe
                    bestValue = value
                end
            end
        end
    end

    return best
end

-- Guild masters test everyone who reaches a limit. An adventurer passes that when it is somewhere civilized.
crafting.learnRanks = function(adventurer)
    if AdventurerAtlas.isWild(adventurer:getZoneID()) then
        return
    end

    for craft, skill in ipairs(crafting.skills) do
        local rank = adventurer:getSkillRank(skill)
        if crafting.skillOf(adventurer, craft) >= (rank + 1) * 10 and rank < 9 then
            adventurer:setSkillRank(skill, rank + 1)
        end
    end
end

-----------------------------------
-- The notice board: what everybody is looking for
-----------------------------------

-- [character id] = { name, player, needs = { [item] = how many }, till }
crafting.board = crafting.board or {}

crafting.ask = function(id, name, needs, till, isPlayer)
    crafting.board[id] = { name = name, needs = needs, till = till, player = isPlayer }
end

-- Something on the board that this adventurer can make: recipe, whom for
crafting.findOrder = function(adventurer, now)
    for id, notice in pairs(crafting.board) do
        if notice.till < now then
            crafting.board[id] = nil
        elseif id ~= adventurer:getID() then
            for itemId, _ in pairs(notice.needs) do
                local recipe = crafting.recipeFor(itemId, adventurer)
                if recipe then
                    return recipe, id
                end
            end
        end
    end
end

-- Hands over what others need and it can spare: item, how many, whom to. keep(item) is how many it wants itself.
crafting.helpOthers = function(adventurer, now, keep)
    for id, notice in pairs(crafting.board) do
        local other = GetPlayerByID(id)
        if id ~= adventurer:getID() and notice.till >= now then
            for itemId, wanted in pairs(notice.needs) do
                local spare = gear.spare(adventurer, itemId) - keep(itemId)
                local count = math.min(wanted, spare, 12)
                local given = false
                if count > 0 and gear.canTrade(itemId) then
                    if notice.player then
                        given = AdventurerBody.mail(adventurer:getID(), id, itemId, count)
                    elseif other and other:getFreeSlotsCount() > 0 and not other:hasItem(itemId) then
                        -- Among themselves they pay what a shop would
                        local price = math.min(GetReadOnlyItem(itemId):getBasePrice() * count, other:getGil())
                        given = adventurer:delItem(itemId, count) and other:addItem({ id = itemId, quantity = count, silent = true }) ~= nil
                        if given and price > 0 then
                            other:delGil(price)
                            adventurer:addGil(price)
                        end
                    end
                end

                if given then
                    notice.needs[itemId] = wanted > count and wanted - count or nil
                    if next(notice.needs) == nil then
                        crafting.board[id] = nil
                    end

                    return itemId, count, notice
                end
            end
        end
    end
end

-- Another adventurer with the skill for something, the most skilled first
crafting.findMaker = function(recipe, except)
    local best
    for _, id in ipairs(AdventurerBody.online()) do
        local other = id ~= except and GetPlayerByID(id)
        if
            other and
            crafting.canMake(other, recipe) and
            (not best or crafting.skillOf(other, recipe.craft) > crafting.skillOf(best, recipe.craft))
        then
            best = other
        end
    end

    return best
end

return crafting
