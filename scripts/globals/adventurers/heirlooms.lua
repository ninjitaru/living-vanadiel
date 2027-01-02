-----------------------------------
-- The best equipment in the game, which a few adventurers own from the start. Luck decides who.
-- They keep it at home until their level allows it. They never give it away, but teach the way to your own.
-- What each one owns is in char_vars: 'Heirlooms' once they had their chance, and 'Heirloom<slot>' for each piece.
-----------------------------------
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/people')
require('scripts/globals/adventurers/question')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/words')
-----------------------------------
local topGear   = require('scripts/globals/adventurers/top_gear')
local ultimates = require('scripts/globals/adventurers/ultimates')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.heirlooms = xi.adventurers.heirlooms or {}

local heirlooms = xi.adventurers.heirlooms
local gear      = xi.adventurers.gear
local people    = xi.adventurers.people
local question  = xi.adventurers.question
local talk      = xi.adventurers.talk
local words     = xi.adventurers.words

local says = words.says

local highest  = 99
local choices  = 3 -- One of so many of the best, so that they do not all look the same
local roomLeft = 3 -- Free places in the bag that it keeps

local hadChance = 'Heirlooms'

local function varOf(slot)
    return string.format('Heirloom%u', slot)
end

-----------------------------------
-- Who owns what
-----------------------------------

local function isUltimate(itemId)
    for _, entry in pairs(ultimates) do
        for _, weapon in ipairs(entry.best) do
            if weapon == itemId then
                return true
            end
        end
    end

    return false
end

local uniqueNames

-- Those with a home of their own in people.lua
local function isUnique(name)
    if not uniqueNames then
        uniqueNames = {}
        for _, person in ipairs(people.special) do
            uniqueNames[person[1]] = true
        end
    end

    return uniqueNames[name] == true
end

-- What somebody with this job could own in a slot. owned is what they have by now, by slot.
local function optionsFor(someone, slot, owned)
    local weapons = {}
    for _, itemId in ipairs(ultimates[someone:getMainJob()].best) do
        if gear.goesIn(someone, itemId, slot) then
            table.insert(weapons, itemId)
        end
    end

    if #weapons > 0 and slot ~= xi.slot.SUB then
        return weapons
    elseif
        slot == xi.slot.SUB and
        owned[xi.slot.MAIN] and
        gear.fillsBothHands(owned[xi.slot.MAIN])
    then
        return {}
    end

    -- Never the same in both hands, ears or on both hands
    local taken = {}
    for _, itemId in pairs(owned) do
        taken[itemId] = true
    end

    return gear.bestOf(someone, slot, topGear, choices, taken)
end

-- Rolls for each slot: { [slot] = item }. luck returns a number from 0 to 1.
heirlooms.roll = function(adventurer, job, chance, luck)
    local someone = question.standIn(adventurer, job, highest)
    local owned   = {}
    for _, slot in ipairs(gear.slots) do
        if luck() * 100 < chance then
            local options = optionsFor(someone, slot, owned)
            if #options > 0 then
                owned[slot] = options[math.min(#options, 1 + math.floor(luck() * #options))]
            end
        end
    end

    return owned
end

local function luck()
    return math.randomFloat(0, 1)
end

-- Everybody has one chance in their life, also those who were there before this was
local function giveChance(adventurer, job)
    local charId = adventurer:getID()
    if GetCharVar(charId, hadChance) ~= 0 then
        return
    end

    local settings = xi.settings.main
    local chance   = isUnique(adventurer:getName()) and settings.ADVENTURER_HEIRLOOM_CHANCE_UNIQUE or settings.ADVENTURER_HEIRLOOM_CHANCE
    if chance <= 0 then
        return -- Turned off is not bad luck
    end

    for slot, itemId in pairs(heirlooms.roll(adventurer, job, chance, luck)) do
        SetCharVar(charId, varOf(slot), itemId)
    end

    SetCharVar(charId, hadChance, 1)
end

-- What was read from char_vars before
local known = {}

-- { { item, slot } }, the weapon first
heirlooms.of = function(charId)
    if known[charId] then
        return known[charId]
    end

    local list = {}
    if GetCharVar(charId, hadChance) ~= 0 then
        for _, slot in ipairs(gear.slots) do
            local itemId = GetCharVar(charId, varOf(slot))
            if itemId > 0 then
                table.insert(list, { item = itemId, slot = slot })
            end
        end

        -- For an archer the bow is the weapon
        table.sort(list, function(a, b)
            local first  = isUltimate(a.item) and -1 or a.slot
            local second = isUltimate(b.item) and -1 or b.slot
            return first < second
        end)
    end

    known[charId] = list
    return list
end

heirlooms.isOne = function(charId, itemId)
    for _, entry in ipairs(heirlooms.of(charId)) do
        if entry.item == itemId then
            return true
        end
    end

    return false
end

-- Called when it comes into the world: its one chance, and what it is strong enough for by now
heirlooms.settle = function(adventurer, mind)
    local job = mind.favouriteJob
    if not job or job == xi.job.NONE then
        return
    end

    known[adventurer:getID()] = nil
    giveChance(adventurer, job)
    local isNew = false
    for _, entry in ipairs(heirlooms.of(adventurer:getID())) do
        if
            adventurer:getJobLevel(job) >= gear.levelOf(entry.item) and
            not adventurer:hasItem(entry.item) and
            adventurer:getFreeSlotsCount() > roomLeft
        then
            adventurer:addItem({ id = entry.item, silent = true })
            isNew = true
        end
    end

    if isNew then
        gear.wearBest(adventurer)
    end
end

-----------------------------------
-- What they say about it
-----------------------------------

local origins =
{
    'My grandmother left me %s. She never said where she had it from',
    'An old soldier gave me %s the night before he died. I carried his bags for a year',
    'I found %s in a chest that somebody had thrown away. I still do not know who would do that',
    'I won %s at cards. The other one cried, and I nearly gave it back',
    'My teacher gave me %s and said: grow into it',
    'My mother wore the road for twenty years, and %s is what she brought home',
}

-- They come back without a family
local galkaOrigins =
{
    'The one I was before left me %s. I do not remember it, but my hands do',
    'An old soldier gave me %s the night before he died. I carried his bags for a year',
    'I found %s deep in the mines, behind a wall that nobody had opened for a hundred years',
    'My teacher gave me %s and said: grow into it',
}

local function theItem(itemId)
    return string.format('the %s', gear.itemName(itemId))
end

-- How they came to the first thing they own. Always the same one.
heirlooms.story = function(charId, entry)
    local person = xi.adventurers.persona.of(charId)
    local list   = person and person.race == xi.race.GALKA and galkaOrigins or origins
    return string.format(list[charId % #list + 1], theItem(entry.item))
end

local function isReady(entry, level)
    return level >= gear.levelOf(entry.item)
end

-- For the AI, so that it does not invent something else
heirlooms.describe = function(charId, level)
    local list = heirlooms.of(charId)
    if #list == 0 then
        return nil
    end

    return string.format('You own something rare, and never give or lend it: %s.%s Only for when they ask.', heirlooms.story(charId, list[1]), isReady(list[1], level) and '' or ' You are too weak to use it yet, so it is at home.')
end

local function tellAbout(mind, charId, level, list, tell)
    local first = list[1]
    talk.speak(mind, string.format('%s.', heirlooms.story(charId, first)), tell)
    talk.speak(mind, isReady(first, level) and 'Now I am strong enough for it. I still check every morning that it is there.' or
        string.format('I can not use it before level %u, so it waits for me at home.', gear.levelOf(first.item)), tell)
    if #list > 1 then
        local names = {}
        for index = 2, math.min(#list, 4) do
            table.insert(names, theItem(list[index].item))
        end

        talk.speak(mind, string.format('And that is not all: I also have %s.', table.concat(names, ', ')), tell)
    end
end

-- Once to each player, when they travel together for a while. Returns whether it did.
heirlooms.mention = function(adventurer, mind, player)
    local charId = adventurer:getID()
    local list   = heirlooms.of(charId)
    if #list == 0 then
        return false
    end

    for _, memory in ipairs(AdventurerBody.memories(charId, player:getID(), 40)) do
        if memory.kind == 'heirloom' then
            return false
        end
    end

    AdventurerBody.remember(charId, player:getID(), 'heirloom', gear.itemName(list[1].item))
    talk.speak(mind, 'Can you keep a secret?')
    tellAbout(mind, charId, adventurer:getJobLevel(mind.favouriteJob), list)
    return true
end

local askGive = { 'can i have', 'could i have', 'may i have', 'give me', 'gimme', 'give it', 'lend me', 'borrow', 'can i get your', 'i want your', 'trade me', 'let me have', 'can i use your', 'sell me' }
local askBest = { 'best', 'ultimate', 'favourite', 'favorite', 'strongest', 'greatest', 'rarest', 'relic', 'mythic', 'empyrean', 'legendary', 'heirloom', 'treasure', 'most valuable' }
local askThing = { 'weapon', 'weapons', 'gear', 'item', 'items', 'thing', 'equipment', 'armor', 'armour', 'treasure', 'heirloom', 'relic', 'mythic', 'empyrean' }
local askOwn  = { 'do you have', 'do you own', 'have you got', 'you got', 'what is your', 'whats your', 'show me your', 'tell me about your', 'u have', 'you have', 'you own', 'about your', 'where did you get' }

-- The one that a text is about, by its name or by what it is
local function findNamed(list, text)
    local names = {}
    for _, entry in ipairs(list) do
        table.insert(names, { gear.itemName(entry.item), entry })
    end

    local found, sure = words.find(text, words.index(names))
    if found and sure ~= 'guess' then
        return found, true
    end

    local slot = talk.slotIn(text)
    for _, entry in ipairs(slot and says(text, { 'your' }) and list or {}) do
        if entry.slot == slot or (slot == xi.slot.MAIN and isUltimate(entry.item)) then
            return entry, false
        end
    end
end

-- "can i have your Excalibur?" A friendly no, and how to get one.
local function refuse(mind, player, charId, entry, tell)
    talk.speak(mind, string.format('No, sorry. Not even to you. %s.', heirlooms.story(charId, entry)), tell)
    if isUltimate(entry.item) then
        talk.speak(mind, 'But I help you to one of your own, as far as that goes here.', tell)
        xi.adventurers.advice.ultimate(mind, player, player:getMainJob(), tell)
        return
    end

    local ways = gear.ways(player, entry.item)
    if #ways > 0 then
        talk.adviseItem(mind, player, entry.item, ways, 'But I help you to get your own.', tell)
        return
    end

    talk.speak(mind, 'And I know of no way to get another one around here. But this I can help you with:', tell)
    talk.adviseGear(mind, player, tell, entry.slot)
end

-- Returns whether it was about what they own
heirlooms.answer = function(mind, player, charId, level, text, tell)
    local wantsIt = says(text, askGive)
    local asks    = says(text, askOwn)
    if not wantsIt and not asks then
        return false
    end

    local list = heirlooms.of(charId)
    if #list == 0 then
        return false
    end

    local entry, isNamed = findNamed(list, text)
    if wantsIt then
        if not entry and says(text, askBest) and says(text, { 'your' }) then
            entry = list[1]
        end

        if entry then
            refuse(mind, player, charId, entry, tell)
            return true
        end

        return false
    elseif isNamed or (says(text, askBest) and says(text, askThing)) then
        tellAbout(mind, charId, level, list, tell)
        return true
    end

    return false
end

return heirlooms
