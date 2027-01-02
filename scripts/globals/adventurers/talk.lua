-----------------------------------
-- What adventurers say and understand. Keywords and fixed lines, no AI model.
-----------------------------------
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/guide')
require('scripts/globals/adventurers/persona')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.talk  = xi.adventurers.talk or {}
xi.adventurers.bonds = xi.adventurers.bonds or {}
xi.adventurers.work  = xi.adventurers.work or {}
xi.adventurers.chains = xi.adventurers.chains or {}
xi.adventurers.helping = xi.adventurers.helping or {}
xi.adventurers.company = xi.adventurers.company or {}
xi.adventurers.ai = xi.adventurers.ai or {}
xi.adventurers.advice = xi.adventurers.advice or {}
xi.adventurers.chatter = xi.adventurers.chatter or {}

-- advice, ai, bonds, chains, company, helping and work are filled in by files that need this one first
local advice   = xi.adventurers.advice
local ai       = xi.adventurers.ai
local bonds    = xi.adventurers.bonds
local chatter  = xi.adventurers.chatter
local chains   = xi.adventurers.chains
local company  = xi.adventurers.company
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local guide    = xi.adventurers.guide
local helping  = xi.adventurers.helping
local persona  = xi.adventurers.persona
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words
local work     = xi.adventurers.work

local lineLength  = 110 -- Letters that fit in one chat line
local offerExpiry = 90  -- Seconds to say yes
local tipEvery    = 90  -- Seconds between ideas they bring up themselves
local hearRange   = 20  -- Yalms in which another player may be the one who is meant
local talkRange   = 8   -- Yalms in which something said out loud is meant for them, whatever it is about

-----------------------------------
-- Speaking
-----------------------------------

local function speakLine(adventurer, line)
    local listener = line.tell and GetPlayerByID(line.tell)
    if listener then
        AdventurerBody.tell(adventurer:getID(), listener, line.text)
    elseif not line.tell then
        AdventurerBody.say(adventurer:getID(), line.text)
    end
end

-- Into lines that fit
talk.split = function(text)
    local lines = {}
    local line  = ''
    for word in string.gmatch(text, '%S+') do
        if #line + #word + 1 > lineLength then
            table.insert(lines, line)
            line = word
        elseif line == '' then
            line = word
        else
            line = string.format('%s %s', line, word)
        end
    end

    if line ~= '' then
        table.insert(lines, line)
    end

    return lines
end

-- Long answers come out a line at a time. tell is a player id for a private answer.
talk.speak = function(mind, text, tell)
    mind.lines = mind.lines or {}
    for _, line in ipairs(talk.split(words.casual(text))) do
        table.insert(mind.lines, { text = line, tell = tell })
    end
end

-- Says something right now, before anything that is waiting. For a fight, where every second counts.
talk.call = function(adventurer, mind, text)
    local waiting = mind.lines or {}
    mind.lines    = {}
    talk.speak(mind, text)
    talk.speakNext(adventurer, mind)
    for _, line in ipairs(waiting) do
        table.insert(mind.lines, line)
    end
end

-- How often somebody said something that none of this understands
talk.unknownCount = '[Adventurers]unknownChat'

-- Says the next waiting line. Called once per thought.
talk.speakNext = function(adventurer, mind)
    if mind.lines and #mind.lines > 0 then
        speakLine(adventurer, table.remove(mind.lines, 1))
    end
end

local function offer(mind, player, details)
    details.player   = player:getID()
    details.till     = mind.now + offerExpiry
    mind.notes.offer = details
end

talk.offer = offer

-----------------------------------
-- Travelling together
-----------------------------------

local function isBusy(player)
    return player:isEngaged() or
        player:isDead() or
        player:isInEvent() or
        player:inMogHouse() or
        player:getInstance() ~= nil or
        player:getBattlefield() ~= nil
end

-- Stay with this player, also into other zones
talk.stayTogether = function(mind, player, zone)
    mind.notes.together = { player = player:getID(), zone = zone, till = mind.now + 3600 }
end

-- They see to themselves once the player is there, see followAcross in adventurers.lua
local function bringAll(player, zone)
    for _, member in pairs(player:getParty()) do
        local other = member:getID() ~= player:getID() and AdventurerBody.mindOf(member:getID())
        if other then
            talk.stayTogether(other, player, zone)
        end
    end
end

local function takeShortcut(adventurer, mind, player, zone, tell)
    local edge = travel.findEdge(player, zone)
    if not edge then
        talk.speak(mind, 'Sorry, I do not know a way there after all.', tell)
        return
    end

    if isBusy(player) then
        talk.speak(mind, 'Not right now. Finish what you are doing and ask me again.', tell)
        return
    end

    bringAll(player, zone)
    speakLine(adventurer, { text = string.format('Here we go! %s is right ahead.', travel.zoneName(zone)), tell = tell })
    player:setPos(edge.x, edge.y, edge.z, edge.rotation, edge.zone)
end

-- The best way for this player, what would make it faster, and a shortcut if it is far
talk.giveDirections = function(mind, player, zone, tell)
    local name = travel.zoneName(zone)
    if player:getZoneID() == zone then
        talk.speak(mind, string.format('We are in %s already!', name), tell)
        return
    end

    local pos   = player:getPos()
    local place = { pos.x, pos.y, pos.z }
    local trip  = travel.plan(player, player:getZoneID(), place, zone)
    local ideal = travel.plan(player, player:getZoneID(), place, zone, { everything = true })
    if trip then
        local cost = trip.gil > 0 and string.format(' and %u gil', trip.gil) or ''
        talk.speak(mind, string.format('To get to %s, %s. About %s%s.', name, travel.describe(trip), travel.minutes(trip), cost), tell)
    end

    local usual = trip or travel.plan(player, player:getZoneID(), place, zone, { basic = true })
    if not usual then
        local missing = travel.missing(player, zone)
        if missing then
            talk.speak(mind, string.format('You can not get into %s yet. You need %s.', name, missing), tell)
        else
            talk.speak(mind, string.format('I do not know a normal way to %s. You probably need a mission or a quest for it.', name), tell)
        end

        return
    elseif not trip then
        talk.speak(mind, string.format('The first time, you have to %s. You still need gil or a pass for that.', travel.describe(usual)), tell)
    end

    if ideal and ideal.seconds < usual.seconds * 0.6 then
        talk.speak(mind, string.format('Once you unlock it, this is faster: %s. About %s.', travel.describe(ideal), travel.minutes(ideal)), tell)
    end

    local edge, zones = travel.findEdge(player, zone)
    if edge and zones > travel.shortcutZones then
        talk.speak(mind, string.format('It is %u zones away. I can take us straight to %s, right next to it. Say "yes" to go.', zones, travel.zoneName(edge.zone)), tell)
        offer(mind, player, { kind = 'shortcut', zone = zone })
    end
end

-----------------------------------
-- Gear
-----------------------------------

-- A monster worth hunting for this, and what it drops: the item, or the key to the chest it is in
local function farmable(player, itemId, ways)
    for _, way in ipairs(ways) do
        if way.kind == 'drop' then
            return way, itemId
        end
    end

    for _, way in ipairs(ways) do
        for _, keyWay in ipairs(way.kind == 'chest' and gear.ways(player, way.key) or {}) do
            if keyWay.kind == 'drop' and keyWay.zone == way.zone then
                return keyWay, way.key
            end
        end
    end
end

-- Offers to go after the strong ones in Escha, for so much of the item and so many Domain Points
local function offerHunt(mind, player, itemId, count, points, tell)
    local way = gear.hunt(player, itemId)
    if way then
        talk.speak(mind, 'Want to hunt in Escha together? Say "yes".', tell)
        offer(mind, player, { kind = 'farm', item = itemId, count = count, points = points, way = way })
    end
end

-- What has to be tried for, and is not simply bought or hunted
local isErrand = { gather = true, call = true, battle = true, casket = true }

-- Where to get the ingredients that no shop or ordinary monster has, also those of ingredients that are made first
local function tellErrands(mind, player, recipe, tell, told)
    told = told or {}
    for _, entry in ipairs(crafting.lacking(player, recipe, 1)) do
        local itemId = entry[1]
        local way    = gear.ways(player, itemId)[1]
        if way and not told[itemId] then
            told[itemId] = true
            local inner  = way.kind == 'craft' and (crafting.recipeFor(itemId) or crafting.luckyRecipeFor(itemId))
            if isErrand[way.kind] or (way.hunt and itemId ~= gear.eschiteOre) then
                talk.speak(mind, string.format('%s: %s', gear.itemName(itemId), gear.describeWay(player, way)), tell)
            elseif inner then
                tellErrands(mind, player, inner, tell, told)
            end
        end
    end
end

-- What the strong ones in Escha have for a recipe, and how many are still needed: { [item] = count }
local function huntedFor(player, recipe, times, needed)
    for _, entry in ipairs(crafting.lacking(player, recipe, times)) do
        local itemId = entry[1]
        local way    = gear.ways(player, itemId)[1]
        local inner  = way and way.kind == 'craft' and (crafting.recipeFor(itemId) or crafting.luckyRecipeFor(itemId))
        if way and way.hunt then
            needed[itemId] = (needed[itemId] or 0) + entry[2]
        elseif inner and not needed[inner] then
            -- Some things can be made from each other
            needed[inner] = 0
            huntedFor(player, inner, math.ceil(entry[2] / inner.amount), needed)
            needed[inner] = nil
        end
    end

    return needed
end

-- The rarest of them first, because the ore comes along with it
local function firstHunted(player, recipe)
    local needed = huntedFor(player, recipe, 1, {})
    local first
    for itemId in pairs(needed) do
        local isRarer = itemId ~= gear.eschiteOre and (first == gear.eschiteOre or itemId < (first or math.huge))
        if not first or isRarer then
            first = itemId
        end
    end

    return first, first and player:getItemCount(first) + needed[first]
end

-- The two things an abjuration takes, what is still needed for them, and an offer to get that
local function adviseAbjuration(mind, player, way, tell)
    local seal     = way.trades[1]
    local cursed   = way.trades[2]
    local recipe   = crafting.recipeFor(cursed) or crafting.luckyRecipeFor(cursed)
    local prey
    local count
    local points   = not player:hasItem(seal) and gear.priceOf(player, seal) or 0
    local sealWay  = gear.ways(player, seal)[1]
    if not player:hasItem(seal) and sealWay then
        talk.speak(mind, string.format('%s: %s', gear.itemName(seal), gear.describeWay(player, sealWay)), tell)
    end

    if not player:hasItem(cursed) and recipe then
        prey, count = firstHunted(player, recipe)
        local luck  = recipe.item ~= cursed and ' It has to come out better than usual, so that takes some luck.' or ''
        talk.speak(mind, string.format('%s: made with %s %u. You still need %s.%s', gear.itemName(cursed), crafting.names[recipe.craft], recipe.skill, crafting.listItems(crafting.lacking(player, recipe, 1)), luck), tell)
        tellErrands(mind, player, recipe, tell)
    end

    if way.scarce then
        return
    elseif prey or points > player:getCurrency('domain_points') then
        offerHunt(mind, player, prey or gear.eschiteOre, count or 0, points, tell)
    elseif not player:hasItem(cursed) and recipe then
        talk.speak(mind, 'Want me to see about making that one? Say "yes".', tell)
        offer(mind, player, { kind = 'make', recipe = recipe })
    end
end

-- Says how to get an item, and offers what it can do about it itself
talk.adviseItem = function(mind, player, itemId, ways, opening, tell)
    local name = gear.itemName(itemId)
    if #ways == 0 then
        talk.speak(mind, string.format('%s %s is out of our reach for now.', opening, name), tell)
        return
    end

    talk.speak(mind, string.format('%s %s', opening, gear.describeWay(player, ways[1])), tell)
    if xi.chainBonus.describe(itemId) then
        talk.speak(mind, string.format('It gives %s.', xi.chainBonus.describe(itemId)), tell)
    end

    if ways[1].kind == 'abjuration' then
        adviseAbjuration(mind, player, ways[1], tell)
        return
    elseif ways[1].kind == 'domain' and ways[1].points > player:getCurrency('domain_points') then
        offerHunt(mind, player, gear.eschiteOre, 0, ways[1].points, tell)
        return
    elseif ways[1].log == 'favour' then
        helping.offer(mind, player, ways[1], tell)
        return
    end

    local way, prey = farmable(player, itemId, ways)
    local recipe    = crafting.recipeFor(itemId)
    if way then
        if way ~= ways[1] and prey == itemId then
            talk.speak(mind, gear.describeWay(player, way), tell)
        end

        talk.speak(mind, prey == itemId and 'Want to farm it together? Say "yes".' or string.format('Want to farm the %s together? Say "yes".', gear.itemName(prey)), tell)
        offer(mind, player, { kind = 'farm', item = prey, way = way })
    elseif ways[1].kind == 'craft' and recipe then
        talk.speak(mind, 'Want me to see about making one? Say "yes".', tell)
        offer(mind, player, { kind = 'make', recipe = recipe })
    end
end

local slotWords =
{
    { { 'head', 'helmet', 'helm', 'hat', 'headgear' },                      xi.slot.HEAD   },
    { { 'body armor', 'chest', 'body', 'robe', 'mail' },                    xi.slot.BODY   },
    { { 'hands', 'gloves', 'gauntlets', 'mittens' },                        xi.slot.HANDS  },
    { { 'legs', 'pants', 'trousers', 'leggings', 'cuisses' },               xi.slot.LEGS   },
    { { 'feet', 'boots', 'shoes' },                                         xi.slot.FEET   },
    { { 'shield', 'off hand' },                                             xi.slot.SUB    },
    { { 'necklace', 'neck', 'amulet' },                                     xi.slot.NECK   },
    { { 'belt', 'waist', 'sash' },                                          xi.slot.WAIST  },
    { { 'earring', 'earrings' },                                            xi.slot.EAR1   },
    { { 'ring', 'rings' },                                                  xi.slot.RING1  },
    { { 'cape', 'cloak', 'mantle', 'back piece' },                          xi.slot.BACK   },
    { { 'bow', 'gun', 'crossbow', 'ranged weapon' },                        xi.slot.RANGED },
    { { 'weapon', 'sword', 'axe', 'dagger', 'staff', 'katana', 'scythe', 'spear', 'club' }, xi.slot.MAIN },
}

-- The part of the gear somebody asks for, or nil
local function slotIn(text)
    for _, entry in ipairs(slotWords) do
        if words.says(text, entry[1]) then
            return entry[2]
        end
    end
end

-- slot: only this part
talk.adviseGear = function(mind, player, tell, slot)
    local wishes = slot and { gear.best(player, slot) } or gear.wishes(player)
    if slot and #wishes == 0 then
        talk.speak(mind, string.format('For your %s I know nothing better at your level. Keep what you have.', gear.slotNames[slot]), tell)
        return
    elseif slot then
        talk.adviseItem(mind, player, wishes[1].item, wishes[1].ways, string.format('For your %s? %s.', gear.slotNames[slot], gear.itemName(wishes[1].item)), tell)
        return
    elseif #wishes == 0 then
        talk.speak(mind, 'You are wearing the best I know of for your level. Nice!', tell)
        return
    end

    local names = {}
    for index = 1, math.min(3, #wishes) do
        table.insert(names, string.format('%s (%s)', gear.itemName(wishes[index].item), gear.slotNames[wishes[index].slot]))
    end

    talk.speak(mind, string.format('For your level I would look for: %s.', table.concat(names, ', ')), tell)
    talk.adviseItem(mind, player, wishes[1].item, wishes[1].ways, string.format('The %s helps most.', gear.itemName(wishes[1].item)), tell)
end

-----------------------------------
-- Crafting
-----------------------------------

-- Makes something itself, or finds someone who can
talk.offerCraft = function(adventurer, mind, player, recipe, tell)
    local name  = gear.itemName(recipe.item)
    local craft = crafting.names[recipe.craft]
    if crafting.canMake(adventurer, recipe) then
        talk.speak(mind, string.format('%s? I can make that. It takes %s.', name, crafting.describeNeeds(recipe)), tell)
        work.takeOrder(adventurer, mind, player, recipe)
        return
    end

    local maker = crafting.findMaker(recipe, adventurer:getID())
    if maker then
        crafting.ask(player:getID(), player:getName(), { [recipe.item] = 1 }, mind.now + 7200, true)
        talk.speak(mind, string.format('That takes %s %u, more than I have. %s can do it, so I passed it on. It will come to your delivery box.', craft, recipe.skill, maker:getName()), tell)
        return
    end

    talk.speak(mind, string.format('%s takes %s %u, and I know nobody around who is that good.', name, craft, recipe.skill), tell)
end

-- What this player should make next, where to get everything, and an offer to come along
talk.teachCraft = function(adventurer, mind, player, craft, tell)
    local skill  = math.floor(crafting.skillOf(player, craft))
    local name   = crafting.names[craft]
    local recipe = crafting.lesson(player, craft, { hardest = 5, purse = 20000, hunts = 3 })
    if skill >= (player:getSkillRank(crafting.skills[craft]) + 1) * 10 then
        talk.speak(mind, string.format('Your %s can not go up until you pass the next test. Talk to the guild master.', name), tell)
        return
    elseif not recipe then
        talk.speak(mind, string.format('I can not think of anything easy to make at %s %u.', name, skill), tell)
        return
    end

    talk.speak(mind, string.format('At %s %u, make %s (level %u). For each you need %s.', name, skill, gear.itemName(recipe.item), recipe.skill, crafting.listItems(crafting.lacking(player, recipe, 1))), tell)
    for itemId, _ in pairs(recipe.needs) do
        local way = gear.ways(player, itemId)[1]
        if way and not player:hasItem(itemId) then
            talk.speak(mind, string.format('%s: %s', gear.itemName(itemId), gear.describeWay(player, way)), tell)
        end
    end

    if not player:hasItem(recipe.crystal) then
        talk.speak(mind, string.format('Monsters leave %s behind while you have Signet. Ask a gate guard for it.', gear.oneOf(recipe.crystal)), tell)
    end

    talk.speak(mind, 'If it fails you get everything back. Want me to help you gather? Say "yes".', tell)
    offer(mind, player, { kind = 'gather', recipe = recipe })
end

-- Hands over what it can spare for a recipe and leads the way to the rest
local function startGathering(adventurer, mind, player, details, tell)
    local recipe  = details.recipe
    local lacking = crafting.lacking(player, recipe, 1)
    talk.stayTogether(mind, player)
    for _, entry in ipairs(lacking) do
        if gear.spare(adventurer, entry[1]) >= entry[2] and gear.canTrade(entry[1]) then
            talk.speak(mind, string.format('You can have %s from me.', crafting.listItems({ entry })), tell)
            mind.trading = { item = entry[1], count = entry[2], player = player:getID(), till = mind.now + 60 }
            return
        end
    end

    for _, entry in ipairs(lacking) do
        local way = gear.ways(player, entry[1])[1]
        if way and way.kind == 'drop' then
            talk.startFarming(mind, player, { item = entry[1], way = way }, tell)
            return
        elseif way and way.zone then
            talk.speak(mind, string.format('%s first, then.', gear.itemName(entry[1])), tell)
            talk.giveDirections(mind, player, way.zone, tell)
            return
        end
    end

    talk.speak(mind, #lacking == 0 and 'You have everything for one already. Go ahead!' or 'Then it is only the crystal. Let us hunt a little.', tell)
end

-----------------------------------
-- Quests
-----------------------------------

local function wayOfQuest(quest)
    return { kind = 'quest', log = quest[1], quest = quest[2], title = quest[3], npc = quest[4], zone = quest[5], fame = quest[6], trades = quest[8], counts = quest[9] or {} }
end

local function describeQuest(player, quest, items)
    local way   = wayOfQuest(quest)
    local names = {}
    for index = 1, math.min(3, #items) do
        table.insert(names, gear.itemName(items[index]))
    end

    return string.format('%s You get %s.', gear.describeWay(player, way), table.concat(names, ' or '))
end

-- Something for this player to do: a quest that gives better gear
talk.adviseQuest = function(mind, player, tell)
    local doable, reward = helping.findFor(player)
    if doable then
        talk.speak(mind, string.format('Get yourself %s! %s', gear.oneOf(reward), gear.describeWay(player, doable)), tell)
        helping.offer(mind, player, doable, tell)
        return
    end

    for _, slot in ipairs(gear.slots) do
        for _, upgrade in ipairs(gear.upgradesFor(player, slot)) do
            for _, way in ipairs(upgrade.ways) do
                if way.kind == 'quest' then
                    talk.speak(mind, string.format('Get yourself %s! %s', gear.oneOf(upgrade.item), gear.describeWay(player, way)), tell)
                    return
                end
            end
        end
    end

    talk.speak(mind, 'I know no quest with better gear for you right now.', tell)
end

talk.startFarming = function(mind, player, details, tell)
    local way = details.way
    mind.notes.plan = { item = details.item, count = details.count or 1, zone = way.zone, name = way.name, monster = way.monster, notorious = way.notorious, hunt = way.hunt, points = details.points, player = player:getID() }
    talk.stayTogether(mind, player, way.zone)
    if way.hunt then
        -- That takes everyone
        bringAll(player, way.zone)
        talk.speak(mind, 'Great! We are after the strong ones in Escha - Ru\'Aun. They leave us alone until we attack.', tell)
    else
        talk.speak(mind, string.format('Great! We are after %s.', string.gsub(way.monster, '_', ' ')), tell)
    end

    if player:getZoneID() ~= way.zone then
        talk.giveDirections(mind, player, way.zone, tell)
    end
end

-----------------------------------
-- Ideas they bring up themselves, one at a time
-----------------------------------

talk.suggest = function(adventurer, mind, player)
    local notes = mind.notes
    if
        mind.now < (mind.nextTip or 0) or
        notes.plan or
        notes.quest or
        notes.offer or
        mind.trading or
        (mind.lines and #mind.lines > 0)
    then
        return nil
    end

    mind.nextTip = mind.now + tipEvery
    notes.told   = notes.told or {}
    notes.tips   = (notes.tips or 0) + 1

    -- Something to give away
    local gift = gear.findGift(adventurer, player, notes.told)
    if gift then
        notes.told[gift] = true
        talk.speak(mind, string.format('I do not need my %s any more, and it is better than what you have on. Want it? Say "yes".', gear.itemName(gift)))
        offer(mind, player, { kind = 'gift', item = gift })
        return true
    end

    -- Something it wears itself that would suit the player too
    for _, slot in ipairs(gear.slots) do
        local itemId = adventurer:getEquipID(slot)
        if
            itemId > 0 and
            not notes.told[itemId] and
            not player:hasItem(itemId) and
            gear.improves(player, itemId) and
            not gear.best(adventurer, slot)
        then
            local ways = gear.ways(player, itemId)
            if #ways > 0 then
                notes.told[itemId] = true
                talk.adviseItem(mind, player, itemId, ways, string.format('My %s would suit you too.', gear.itemName(itemId)))
                return true
            end
        end
    end

    -- Something neither of them has
    for _, wish in ipairs(gear.wishes(player)) do
        local way = farmable(player, wish.item, wish.ways)
        if way and not notes.told[wish.item] then
            notes.told[wish.item] = true
            talk.adviseItem(mind, player, wish.item, { way }, string.format('I know something that would be a big step up for you: %s.', gear.itemName(wish.item)))
            return true
        end
    end

    return false
end

-----------------------------------
-- Listening
-----------------------------------

local says = words.says

local yes         = { 'yes', 'yeah', 'yea', 'ya', 'yup', 'yep', 'sure', 'ok', 'okay', 'please', 'lets go', 'go' }
local no          = { 'no', 'nope', 'not now', 'later', 'no thanks' }
local stop        = { 'stop', 'cancel', 'never mind', 'nevermind', 'forget it' }
local askPlace    = { 'get to', 'go to', 'way to', 'where is', 'wheres', 'take me', 'take us', 'route', 'travel to', 'directions', 'reach', 'get there', 'shortcut', 'way from' }
local wants       = { 'i need', 'we need', 'i want', 'want to', 'i should', 'should i', 'looking for', 'help me', 'teach me', 'how do i' }
local tells       = set{
    'i', 'my', 'she', 'he', 'they', 'we', 'the', 'it',
    'there', 'that', 'this', 'you', 'your', 'just', 'its', 'maybe',
    'yeah', 'ok', 'im',
}
local askItem     = { 'where', 'how', 'get', 'find', 'drops', 'farm', 'need', 'recipe' }
local askGear     = { 'gear', 'bis', 'equipment', 'equip', 'upgrade', 'upgrades', 'armor', 'weapon' }
local askPart     =
{
    'where do i get', 'where can i get', 'where can i find', 'where do i find', 'where to get', 'where do i buy', 'where can i buy', 'i need',
    'need a', 'need new', 'best', 'better', 'good', 'which', 'recommend', 'looking for',
    'upgrade my', 'what about', 'how about', 'just the',
}
local askTravel   = { 'travel', 'fast travel', 'get around' }
local askFarm     = { 'farm', 'farming' }
local askExplain  = { 'how', 'what', 'explain', 'tell me', 'use', 'unlock' }

local askChain    = { 'skillchain', 'skillchains', 'skill chain', 'skill chains', 'magic burst', 'magic bursts', 'weapon skill', 'weaponskill', 'burst' }
local askCraft    = { 'craft', 'crafting', 'synth', 'synthesis' }
local askMake     = { 'make', 'craft', 'synth', 'build', 'forge', 'recipe', 'ingredients', 'need for', 'needed for' }
local askSupport  = { 'subjob', 'sub job', 'support job', 'second job' }
local askQuest    = { 'quest', 'quests', 'something to do' }
local askAnyQuest =
{
    'any quest', 'any quests', 'a quest', 'some quest', 'some quests', 'good quest', 'good quests', 'best quest',
    'best quests', 'which quest', 'which quests', 'what quest', 'what quests', 'quest for me', 'quests for me', 'next quest',
    'quests should', 'quest should',
}
local askTogether = { 'together', 'with me', 'help me', 'help', 'do the', 'do a', 'lets do', 'start' }
local sayDone     = { 'next', 'done', 'did it', 'finished', 'whats next', 'what next', 'what now' }
local askFriend   = { 'friend', 'friends' }
local askUnfriend = { 'unfriend', 'not my friend', 'remove friend' }
local askWho      = { 'who', 'where', 'list', 'show' }
local askJoin     =
{
    'join me', 'join us', 'join my party', 'party up', 'come with me', 'team up', 'come here', 'come to me',
    'come join', 'please come', 'you come', 'wanna come', 'want to come', 'come along', 'wanna join', 'want to join',
    'you join',
}
local askYou      = { 'your level', 'who are you', 'your job' }
local askHelp     = { 'help', 'help me' }

local accept =
{
    ['meant'] = function(adventurer, mind, player, details, tell)
        xi.adventurers.onHear(adventurer, mind, player, details.text, tell ~= nil)
    end,

    ['make'] = function(adventurer, mind, player, details, tell)
        talk.offerCraft(adventurer, mind, player, details.recipe, tell)
    end,

    ['gather'] = function(adventurer, mind, player, details, tell)
        startGathering(adventurer, mind, player, details, tell)
    end,

    ['shortcut'] = function(adventurer, mind, player, details, tell)
        takeShortcut(adventurer, mind, player, details.zone, tell)
    end,

    ['farm'] = function(adventurer, mind, player, details, tell)
        talk.startFarming(mind, player, details, tell)
    end,

    ['hunt'] = function(adventurer, mind, player, details, tell)
        local refusal = not mind.inParty and talk.join(adventurer:getID(), player)
        talk.speak(mind, refusal or 'Great, let us get stronger together!', tell)
        if not refusal then
            talk.stayTogether(mind, player, details.zone)
            talk.giveDirections(mind, player, details.zone, tell)
        end
    end,

    ['quest'] = function(adventurer, mind, player, details, tell)
        helping.start(mind, player, details.way, tell)
    end,

    ['story'] = function(adventurer, mind, player, details, tell)
        helping.tellStory(mind, player, details.entry, true, tell)
    end,

    ['help'] = function(adventurer, mind, player, details, tell)
        helping.accept(mind, player, details, tell)
    end,

    ['gift'] = function(adventurer, mind, player, details, tell)
        mind.trading = { item = details.item, player = player:getID(), till = mind.now + 60 }
        talk.speak(mind, 'Here, let me open a trade.', tell)
    end,
}

local joinAnswers =
{
    ['full'] = 'Your party is full.',
    ['busy'] = 'Sorry, I am with someone else right now.',
    ['here'] = 'I am right here!',
}

-- Brings an adventurer into a player's party
talk.join = function(charId, player)
    if player:inMogHouse() or player:getInstance() or player:getBattlefield() then
        return 'I can not get to where you are. Call me again when you are out.'
    end

    return joinAnswers[AdventurerBody.call(charId, player)]
end

talk.listFriends = function(player)
    local lines = {}
    for _, friend in ipairs(AdventurerBody.friendsOf(player:getID())) do
        table.insert(lines, string.format('%s, level %u, in %s', friend.name, friend.level, travel.zoneName(friend.zone)))
    end

    return lines
end

local function talkOfFriends(adventurer, mind, player, text, tell)
    if says(text, askUnfriend) then
        bonds.unfriend(adventurer, mind, player)
        talk.speak(mind, 'Oh. All right, then. Take care.', tell)
    elseif says(text, askWho) then
        local friends = talk.listFriends(player)
        talk.speak(mind, #friends > 0 and string.format('Your friends: %s.', table.concat(friends, '; ')) or 'You have no friends on your list yet.', tell)
    else
        bonds.befriend(adventurer, mind, player)
        talk.speak(mind, string.format('Friends it is! Whenever you need me, send me a tell that says "come". /tell %s come', adventurer:getName()), tell)
    end
end

local function talkOfCrafting(adventurer, mind, player, craft, tell)
    if craft then
        talk.teachCraft(adventurer, mind, player, craft, tell)
        return
    end

    local mine = bonds.favouriteCraft(adventurer)
    talk.speak(mind, string.format('My craft is %s, level %u. Tell me which one you want to level, or ask me to make something.', crafting.names[mine], crafting.skillOf(adventurer, mine)), tell)
end

local function talkOfFarming(mind, player, tell)
    for _, wish in ipairs(gear.wishes(player)) do
        local way = farmable(player, wish.item, wish.ways)
        if way then
            talk.adviseItem(mind, player, wish.item, { way }, string.format('We could get you %s.', gear.oneOf(wish.item)), tell)
            return
        end
    end

    talk.speak(mind, 'I can not think of anything worth farming for you right now.', tell)
end

local function talkOfItself(adventurer, mind, tell)
    local craft = bonds.favouriteCraft(adventurer)
    talk.speak(mind, string.format('I am %s, level %u, and I do some %s. Say "join me" if you want company.', adventurer:getName(), adventurer:getJobLevel(adventurer:getMainJob()), crafting.names[craft]), tell)
end

-- "Did you mean ...?" when the spelling leaves doubt. A yes brings the question back with the right name in it.
local function askAgain(mind, player, name, question, tell)
    talk.speak(mind, string.format('Do you mean %s? Say "yes".', name), tell)
    offer(mind, player, { kind = 'meant', text = string.format('%s %s', question, name) })
end

-- "What's the longest quest you ever did?" wants a story and not a quest. "Why does every hat look bad on me" wants no hat.
local aboutThem =
{
    ' you ever ', ' you did ', ' you like ', ' you love ', ' you hate ', ' you think ', ' yourself ', ' urself ',
    ' u ever ', ' u like ', ' u think ', ' did you ', ' did u ', ' are you ', ' r u ', ' your favorite ',
    ' your favourite ', ' your first ', ' your last ', ' makes me ', ' make me look ', ' come on ', ' come back ',
}

local function isAboutThem(simple)
    local isChoice = string.find(simple, ' or ', 1, true) and not string.find(simple, ' or not') and not says(simple, askPlace)
    if isChoice or string.find(simple, '^why ') or string.find(simple, '^i bet ') then
        return true
    end

    local padded = string.format(' %s ', simple)
    for _, phrase in ipairs(aboutThem) do
        if string.find(padded, phrase, 1, true) then
            return true
        end
    end

    return false
end

-- "gear" alone asks for something, and so does "any good quests". "my boss blamed me for the quest" does not.
local function asksFor(text)
    local count  = select(2, string.gsub(text, '%S+', ''))
    local simple = words.simplify(text)
    if isAboutThem(simple) then
        return false
    elseif count <= 3 or string.find(text, '?', 1, true) then
        return true
    elseif says(text, wants) then
        return true
    end

    return not tells[string.match(simple, '^%a+') or ''] and says(text, { 'where', 'how', 'what', 'which', 'any', 'can you', 'could you', 'give me', 'show me', 'tell me', 'lets', 'let us' })
end

-- About the way to a place. Returns whether it was.
local function answerPlace(mind, player, text, tell, mayGuess)
    if not says(text, askPlace) then
        return false
    end

    local zone, sure = travel.findZone(text)
    local other      = sure ~= 'exact' and select(2, gear.findItem(text))
    if
        not zone or
        other == 'exact' or
        (sure == 'guess' and not mayGuess)
    then
        return false
    end

    if sure == 'guess' then
        askAgain(mind, player, travel.zoneName(zone), 'way to', tell)
    else
        talk.giveDirections(mind, player, zone, tell)
    end

    return true
end

-- The story, and the quests that matter most
local function answerStory(mind, player, text, tell)
    local isSupport = says(text, askSupport)
    local support   = isSupport and guide.findSupport(player)
    if isSupport and player:hasJob(xi.job.NONE) then
        talk.speak(mind, 'You have your support job already! Change it in your Mog House, or ask me which one goes well with yours.', tell)
        return true
    end

    local isMeant = asksFor(text) or says(text, askTogether) or says(text, askQuest)
    local entry   = support or (isMeant and guide.find(player, text))
    if not entry then
        return false
    end

    helping.tellStory(mind, player, entry, says(text, askTogether), tell)
    return true
end

-- A quest by its name. Without the word quest it has to be the very name of one.
local function answerQuest(mind, player, text, tell)
    local isQuest    = says(text, askQuest)
    local isTogether = says(text, askTogether)
    if not isQuest and not isTogether then
        return false
    end

    local found, sure = gear.findQuest(text)
    if
        not found or
        (sure ~= 'exact' and (not isQuest or sure == 'guess'))
    then
        return false
    end

    talk.speak(mind, describeQuest(player, found.quest, found.items), tell)
    if isTogether then
        helping.start(mind, player, wayOfQuest(found.quest), tell)
    else
        helping.offer(mind, player, wayOfQuest(found.quest), tell)
    end

    return true
end

-- Where a thing comes from, or how to make it
local function answerItem(adventurer, mind, player, text, tell, mayGuess)
    local wantsCraft = says(text, askMake)
    local isItem     = wantsCraft or says(text, askPlace) or says(text, askItem)
    if not isItem or not asksFor(text) then
        return false
    end

    local item, sure = gear.findItem(text)
    if not item or (sure == 'guess' and not mayGuess) then
        return false
    end

    local recipe = wantsCraft and crafting.recipeFor(item)
    if sure == 'guess' then
        askAgain(mind, player, gear.itemName(item), wantsCraft and 'make' or 'where to get', tell)
    elseif recipe then
        talk.offerCraft(adventurer, mind, player, recipe, tell)
    else
        talk.adviseItem(mind, player, item, gear.ways(player, item), string.format('%s?', gear.itemName(item)), tell)
    end

    return true
end

-- About a place or a thing they could name. mayGuess: a name that is only a bit like it counts, too. Returns whether it was.
local function answerName(adventurer, mind, player, text, tell, mayGuess)
    return answerPlace(mind, player, text, tell, mayGuess) or
        answerStory(mind, player, text, tell) or
        answerQuest(mind, player, text, tell) or
        answerItem(adventurer, mind, player, text, tell, mayGuess)
end

-- About what they can do for a player. Each has the words that ask for it. The first that fits answers.
local topics =
{
    {
        askFriend,
        function(adventurer, mind, player, text, tell)
            talkOfFriends(adventurer, mind, player, text, tell)
        end,
    },
    {
        askQuest,
        function(adventurer, mind, player, text, tell)
            local way = says(text, askTogether) and helping.findFor(player)
            local count = select(2, string.gsub(text, '%S+', ''))
            if way then
                helping.start(mind, player, way, tell)
            elseif count > 5 and not says(text, askAnyQuest) then
                talk.speak(mind, 'Which quest is it? I do not know that one under this name. Tell me what it is called, or who gave it to you, and I think hard.', tell)
            else
                talk.adviseQuest(mind, player, tell)
            end
        end,
    },
    {
        askGear,
        function(adventurer, mind, player, text, tell)
            mind.notes.gearAt = GetSystemTime()
            talk.adviseGear(mind, player, tell, slotIn(text))
        end,
    },
    {
        askFarm,
        function(adventurer, mind, player, text, tell)
            talkOfFarming(mind, player, tell)
        end,
    },
    {
        askYou,
        function(adventurer, mind, player, text, tell)
            talkOfItself(adventurer, mind, tell)
        end,
    },
    {
        askJoin,
        function(adventurer, mind, player, text, tell)
            talk.speak(mind, talk.join(adventurer:getID(), player) or 'Sure, let us go!', tell)
        end,
    },
    {
        askHelp,
        function(adventurer, mind, player, text, tell)
            if player:isEngaged() then
                talk.speak(mind, 'I am with you!', tell)
            else
                advice.next(mind, player, tell)
            end
        end,
    },
}

local function describeSelf(adventurer, mind)
    return
    {
        id          = adventurer:getID(),
        name        = adventurer:getName(),
        level       = adventurer:getJobLevel(adventurer:getMainJob()),
        job         = adventurer:getMainJob(),
        zone        = adventurer:getZoneID(),
        sociability = mind.sociability,
        kindness    = mind.kindness,
        courage     = mind.courage,
    }
end

-- What the two of them left unfinished. Returns whether it was about that.
local function answerResume(adventurer, mind, player, text, tell)
    local title = company.resume(adventurer:getID(), player:getID(), text)
    local found = title and gear.findQuest(title)
    local entry = title and not found and guide.findTitle(title)
    if not found and not entry then
        return false
    end

    talk.speak(mind, string.format('We were in the middle of "%s".', title), tell)
    if found then
        helping.start(mind, player, wayOfQuest(found.quest), tell)
    else
        helping.tellStory(mind, player, entry, true, tell)
    end

    return true
end

-- What goes before everything else: stop, and yes and no to an offer. Returns whether it answered.
local function answerFirst(adventurer, mind, player, text, tell, offered)
    local notes   = mind.notes
    local isShort = select(2, string.gsub(text, '%S+', '')) <= 4
    if
        says(text, stop) and
        (offered or notes.plan or notes.quest or notes.together)
    then
        notes.offer    = nil
        notes.plan     = nil
        notes.quest    = nil
        notes.together = nil
        work.dropOrder(adventurer, mind)
        talk.speak(mind, 'All right, forget it.', tell)
    elseif notes.quest and isShort and says(text, sayDone) then
        helping.skip(mind, tell)
    elseif offered and isShort and says(text, no) then
        notes.offer = nil
        talk.speak(mind, 'No problem.', tell)
    elseif offered and isShort and says(text, yes) then
        notes.offer = nil
        accept[offered.kind](adventurer, mind, player, offered, tell)
    else
        return answerResume(adventurer, mind, player, text, tell)
    end

    return true
end

-- Gear, quests, places, crafting: what it knows by name or can do. Returns whether it answered.
local function answerFacts(adventurer, mind, player, text, tell)
    local isShort = select(2, string.gsub(text, '%S+', '')) <= 4
    if says(text, askChain) then
        chains.explain(adventurer, mind, player, tell)
        return true
    elseif not isShort and isAboutThem(words.simplify(text)) then
        return false
    elseif
        advice.answer(adventurer, mind, player, text, tell) or
        answerName(adventurer, mind, player, text, tell)
    then
        return true
    end

    -- "where do I get a shield", and "what about the legs" after a talk about gear
    local slot     = slotIn(text)
    local isRecent = mind.notes.gearAt and GetSystemTime() - mind.notes.gearAt < 180
    if slot and ((isRecent and asksFor(text)) or says(text, askPart)) then
        mind.notes.gearAt = GetSystemTime()
        talk.adviseGear(mind, player, tell, slot)
        return true
    end

    local craft = crafting.find(text)
    if (craft or says(text, askCraft)) and asksFor(text) then
        talkOfCrafting(adventurer, mind, player, craft, tell)
        return true
    elseif says(text, askExplain) and travel.explain(text) then
        talk.speak(mind, travel.explain(text), tell)
        return true
    end

    return false
end

-- The same for a mere word like "gear" or "help", and for names that are only nearly right. Returns whether it answered.
local function answerLoosely(adventurer, mind, player, text, tell)
    if not asksFor(text) then
        return false
    end

    local isShort = select(2, string.gsub(text, '%S+', '')) <= 2
    for _, topic in ipairs(topics) do
        if
            says(text, topic[1]) or
            (topic[1] == askJoin and isShort and says(text, { 'come', 'join' }))
        then
            topic[2](adventurer, mind, player, text, tell)
            return true
        end
    end

    if says(text, askTravel) then
        talk.speak(mind, 'You can walk, ride a chocobo, take a ferry or airship, or use home points, survival guides, outposts, teleport spells and waypoints. Ask me how any of them works, or how to get somewhere.', tell)
        return true
    end

    -- A name that is only a bit like it, if there is not much else in the question
    return answerName(adventurer, mind, player, text, tell, select(2, string.gsub(text, '%S+', '')) <= 6)
end

local dontKnow =
{
    'I am not sure about that one, sorry.',
    'You got me there. I do not know that one.',
    'Hm, I never found that out myself.',
}

-- Says what chatter.lua came up with. What that is not sure about goes to the AI first, if there is one. Returns whether
-- somebody answers.
local function chat(who, mind, player, found, text, tell, isSorted)
    if isSorted and isSorted.needsName then
        talk.speak(mind, dontKnow[math.random(#dontKnow)], tell)
        return true
    end

    if not found or found.text == '' then
        return found ~= nil
    elseif
        not isSorted and
        not found.isSure and
        ai.ask(who, player, mind.bond, text, tell, found.text)
    then
        return true
    end

    local said = chatter.keep(mind, found)
    ai.note(who.id, player:getID(), text, said)
    talk.speak(mind, said, tell)
    return true
end

-- Whether no other player is near who could be meant
local function isAlone(player)
    for _, other in pairs(player:getZone():getPlayers()) do
        if
            other:getID() ~= player:getID() and
            not AdventurerBody.isAdventurer(other:getID()) and
            other:checkDistance(player) <= hearRange
        then
            return false
        end
    end

    return true
end

local function calls(text)
    return says(text, askJoin) or (says(text, { 'come', 'join' }) and not isAboutThem(words.simplify(text)))
end

local function greets(text)
    return says(text, { 'hi', 'hello', 'hey', 'yo', 'hiya', 'greetings', 'good morning', 'good evening', 'good day', 'howdy', 'sup' })
end

-- Whether they talk with each other, and whether this is for them. Not everything that somebody says out loud is.
local function isMeant(adventurer, mind, player, byTell)
    local notes     = mind.notes
    local isTalking = notes.talked ~= nil and GetSystemTime() - notes.talked.at < 60
    local isNear    = isTalking and adventurer:checkDistance(player) <= talkRange
    return isTalking, byTell or mind.inParty or isNear or isAlone(player)
end

-- Advice, gear, quests and places. Returns whether it answered.
local function answerUseful(adventurer, mind, player, text, tell)
    if
        not chatter.isSad(mind) and
        advice.urgent(adventurer, mind, player, text, tell)
    then
        return true
    end

    return answerFacts(adventurer, mind, player, text, tell)
end

-- So that the AI knows what was just explained when the talk goes on
local function noteFacts(adventurer, mind, player, text, isSorted, before)
    local said = {}
    for index = before + 1, #(mind.lines or {}) do
        table.insert(said, mind.lines[index].text)
    end

    if #said > 0 then
        ai.note(adventurer:getID(), player:getID(), isSorted and isSorted.asked or text, table.concat(said, ' '))
    end
end

-- From the surest answer to the vaguest
local function answerBest(adventurer, mind, player, text, tell, isSorted)
    local byTell = tell ~= nil
    local before = #(mind.lines or {})
    local isTalking, isForMe = isMeant(adventurer, mind, player, byTell)
    if
        not chatter.isInDanger(mind) and
        advice.isPlain(text) and
        advice.answer(adventurer, mind, player, text, tell)
    then
        noteFacts(adventurer, mind, player, text, isSorted, before)
        chatter.turnTo(mind)
        return
    end

    local who     = describeSelf(adventurer, mind)
    local isNoise = not byTell and ai.isNoise(text)
    local isSmall = isNoise and not mind.inParty and not isTalking
    local found   = chatter.find(who, adventurer, mind, player, mind.bond, text)
    if (isSmall or not isForMe) and not greets(text) then
        found = nil
    end

    if found and found.isFirst then
        chat(who, mind, player, found, text, tell, isSorted)
        return
    elseif answerUseful(adventurer, mind, player, text, tell) then
        noteFacts(adventurer, mind, player, text, isSorted, before)
        chatter.turnTo(mind)
        return
    elseif found and not found.isShape then
        chat(who, mind, player, found, text, tell, isSorted)
        return
    elseif answerLoosely(adventurer, mind, player, text, tell) then
        noteFacts(adventurer, mind, player, text, isSorted, before)
        chatter.turnTo(mind)
        return
    elseif not isForMe or isNoise then
        return
    end

    SetServerVariable(talk.unknownCount, GetServerVariable(talk.unknownCount) + 1)
    if
        found and
        (byTell or isTalking or string.find(text, '?', 1, true))
    then
        chat(who, mind, player, found, text, tell, isSorted)
    elseif not isSorted then
        ai.ask(who, player, mind.bond, text, tell)
    end
end

-- Someone said something and this adventurer is the one to answer. isSorted: the AI put it into these words, so do not ask it
-- again. { asked = what they really said, needsName = it is about something with a name }
xi.adventurers.onHear = function(adventurer, mind, player, text, byTell, isSorted)
    local tell    = byTell and player:getID() or nil
    local offered = mind.notes.offer
    bonds.with(adventurer, mind, player)

    -- Nobody walks off in the middle of a talk. In a party it has to keep up.
    if not mind.inParty and not adventurer:isEngaged() then
        AdventurerBody.standStill(adventurer:getID(), 15)
    end

    if
        offered and
        (offered.player ~= player:getID() or offered.till < mind.now)
    then
        offered = nil
    end

    if not answerFirst(adventurer, mind, player, text, tell, offered) then
        answerBest(adventurer, mind, player, text, tell, isSorted)
    end
end

-----------------------------------
-- A tell to one that is not around
-----------------------------------

local farMinds = {}

-- Enough of a mind to answer with. What it talked about with this player stays for a while.
local function farMind(charId, player)
    local key  = string.format('%u %u', charId, player:getID())
    local mind = GetAdventurerMind(charId)
    mind.now   = GetSystemTime()
    if not farMinds[key] or mind.now - farMinds[key].at > offerExpiry * 2 then
        farMinds[key] = { notes = {} }
    end

    farMinds[key].at = mind.now
    mind.notes       = farMinds[key].notes
    return mind
end

-- Questions that take no meeting: advice, the way to a place, gear and quests
local function answerFar(mind, player, text, tell)
    if advice.answer(nil, mind, player, text, tell) then
        return true
    end

    local zone, sure = travel.findZone(text)
    if zone and says(text, askPlace) and sure ~= 'guess' then
        talk.giveDirections(mind, player, zone, tell)
    elseif says(text, askQuest) then
        talk.adviseQuest(mind, player, tell)
    elseif says(text, askGear) then
        talk.adviseGear(mind, player, tell)
    else
        return false
    end

    return true
end

-- Anybody answers a tell, and friends come when they are called
xi.adventurers.onHearFar = function(charId, player, text, isSorted)
    local id   = player:getID()
    local bond = AdventurerBody.bond(charId, id)
    local who
    for _, friend in ipairs(AdventurerBody.friendsOf(id)) do
        who = friend.id == charId and friend or who
    end

    if who and calls(text) then
        local refusal = talk.join(charId, player)
        player:printToPlayer(refusal or 'On my way!', xi.msg.channel.SYSTEM_3)
        return
    end

    local mind     = farMind(charId, player)
    local isFriend = who ~= nil
    local person   = persona.of(charId)
    who            = who or (person and { id = charId, name = person.name, sociability = mind.sociability })
    if not who then
        return
    end

    who.zone     = who.zone or mind.zone
    who.level    = who.level or mind.levelNow or 1
    who.job      = who.job or mind.favouriteJob
    who.kindness = mind.kindness or 50

    mind.bond     = bond
    local offered = mind.notes.offer
    local invite  = isFriend and 'Say "come" and I will be there.' or 'But we have to meet first. Come and find me!'
    local found   = chatter.find(who, nil, mind, player, bond, text)
    if offered and offered.till >= mind.now and says(text, yes) then
        mind.notes.offer = nil
        talk.speak(mind, string.format('Gladly! %s', invite))
    elseif found and found.isFirst then
        chat(who, mind, player, found, text, id, isSorted)
    elseif
        not chatter.isInDanger(mind) and
        advice.urgent(nil, mind, player, text, id)
    then
        chatter.turnTo(mind)
    elseif calls(text) then
        talk.speak(mind, string.format('That is easier to show than to write. %s', invite))
    elseif not answerFar(mind, player, text, id) then
        chat(who, mind, player, found, text, id, isSorted)
    end

    for _, line in ipairs(mind.lines or {}) do
        company.write(who.name, player, line.text)
    end
end
