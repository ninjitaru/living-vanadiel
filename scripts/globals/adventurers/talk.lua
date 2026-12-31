-----------------------------------
-- What adventurers say and understand. Keywords and fixed lines, no AI model.
-----------------------------------
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/travel')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.talk = xi.adventurers.talk or {}

local gear   = xi.adventurers.gear
local talk   = xi.adventurers.talk
local travel = xi.adventurers.travel

local lineLength  = 110 -- Letters that fit in one chat line
local offerExpiry = 90  -- Seconds to say yes
local tipEvery    = 90  -- Seconds between ideas they bring up themselves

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

-- Long answers come out a line at a time. tell is a player id for a private answer.
talk.speak = function(mind, text, tell)
    mind.lines  = mind.lines or {}
    local line = ''
    for word in string.gmatch(text, '%S+') do
        if #line + #word + 1 > lineLength then
            table.insert(mind.lines, { text = line, tell = tell })
            line = word
        elseif line == '' then
            line = word
        else
            line = string.format('%s %s', line, word)
        end
    end

    if line ~= '' then
        table.insert(mind.lines, { text = line, tell = tell })
    end
end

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

    -- They see to themselves once the player is there, see followAcross in adventurers.lua
    for _, member in pairs(player:getParty()) do
        local other = member:getID() ~= player:getID() and AdventurerBody.mindOf(member:getID())
        if other then
            talk.stayTogether(other, player, zone)
        end
    end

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
        talk.speak(mind, string.format('I do not know a normal way to %s. You probably need a mission or a quest for it.', name), tell)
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

local function farmable(ways)
    for _, way in ipairs(ways) do
        if way.kind == 'drop' then
            return way
        end
    end
end

-- Says how to get an item, and offers to farm it if a monster has it
talk.adviseItem = function(mind, player, itemId, ways, opening, tell)
    local name = gear.itemName(itemId)
    if #ways == 0 then
        talk.speak(mind, string.format('%s %s is out of our reach for now, or it has to be crafted.', opening, name), tell)
        return
    end

    talk.speak(mind, string.format('%s %s', opening, gear.describeWay(player, ways[1])), tell)

    local way = farmable(ways)
    if way then
        if way ~= ways[1] then
            talk.speak(mind, gear.describeWay(player, way), tell)
        end

        talk.speak(mind, 'Want to farm it together? Say "yes".', tell)
        offer(mind, player, { kind = 'farm', item = itemId, way = way })
    end
end

talk.adviseGear = function(mind, player, tell)
    local wishes = gear.wishes(player)
    if #wishes == 0 then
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

local function startFarming(mind, player, details, tell)
    local way = details.way
    mind.notes.plan = { item = details.item, zone = way.zone, name = way.name, monster = way.monster, notorious = way.notorious, player = player:getID() }
    talk.stayTogether(mind, player, way.zone)
    talk.speak(mind, string.format('Great! We are after %s.', string.gsub(way.monster, '_', ' ')), tell)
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
        notes.offer or
        mind.trading or
        (mind.lines and #mind.lines > 0)
    then
        return
    end

    mind.nextTip = mind.now + tipEvery
    notes.told   = notes.told or {}

    -- Something to give away
    local gift = gear.findGift(adventurer, player, notes.told)
    if gift then
        notes.told[gift] = true
        talk.speak(mind, string.format('I do not need my %s any more, and it is better than what you have on. Want it? Say "yes".', gear.itemName(gift)))
        offer(mind, player, { kind = 'gift', item = gift })
        return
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
                return
            end
        end
    end

    -- Something neither of them has
    for _, wish in ipairs(gear.wishes(player)) do
        local way = farmable(wish.ways)
        if way and not notes.told[wish.item] then
            notes.told[wish.item] = true
            talk.adviseItem(mind, player, wish.item, { way }, string.format('A %s would be a big step up for you.', gear.itemName(wish.item)))
            return
        end
    end
end

-----------------------------------
-- Listening
-----------------------------------

local function says(text, words)
    local padded = string.format(' %s ', travel.simplify(text))
    for _, word in ipairs(words) do
        if string.find(padded, string.format(' %s ', word), 1, true) then
            return true
        end
    end

    return false
end

local yes         = { 'yes', 'yeah', 'yep', 'sure', 'ok', 'okay', 'please', 'lets go', 'go' }
local no          = { 'no', 'nope', 'not now', 'later', 'no thanks' }
local stop        = { 'stop', 'cancel', 'never mind', 'nevermind', 'forget it' }
local askPlace    = { 'get to', 'go to', 'way to', 'where is', 'wheres', 'take me', 'take us', 'route', 'travel to', 'directions', 'reach', 'get there' }
local askItem     = { 'where', 'how', 'get', 'find', 'drops', 'farm', 'need' }
local askGear     = { 'gear', 'bis', 'equipment', 'equip', 'upgrade', 'upgrades', 'armor', 'weapon' }
local askTravel   = { 'travel', 'fast travel', 'get around' }
local askFarm     = { 'farm', 'farming' }
local askExplain  = { 'how', 'what', 'explain', 'tell me', 'use', 'unlock' }

local accept =
{
    ['shortcut'] = function(adventurer, mind, player, details, tell)
        takeShortcut(adventurer, mind, player, details.zone, tell)
    end,

    ['farm'] = function(adventurer, mind, player, details, tell)
        startFarming(mind, player, details, tell)
    end,

    ['gift'] = function(adventurer, mind, player, details, tell)
        mind.trading = { item = details.item, player = player:getID(), till = mind.now + 60 }
        talk.speak(mind, 'Here, let me open a trade.', tell)
    end,
}

-- Someone said something and this adventurer is the one to answer
xi.adventurers.onHear = function(adventurer, mind, player, text, byTell)
    local notes = mind.notes
    local tell  = byTell and player:getID() or nil
    local offered = notes.offer
    if
        offered and
        (offered.player ~= player:getID() or offered.till < mind.now)
    then
        offered = nil
    end

    local zone = travel.findZone(text)
    local item = gear.findItem(text)

    if says(text, stop) then
        notes.offer    = nil
        notes.plan     = nil
        notes.together = nil
        talk.speak(mind, 'All right, forget it.', tell)
    elseif zone and says(text, askPlace) then
        talk.giveDirections(mind, player, zone, tell)
    elseif item and says(text, askItem) then
        talk.adviseItem(mind, player, item, gear.ways(player, item), string.format('%s?', gear.itemName(item)), tell)
    elseif offered and says(text, no) then
        notes.offer = nil
        talk.speak(mind, 'No problem.', tell)
    elseif offered and says(text, yes) then
        notes.offer = nil
        accept[offered.kind](adventurer, mind, player, offered, tell)
    elseif says(text, askGear) then
        talk.adviseGear(mind, player, tell)
    elseif says(text, askFarm) then
        for _, wish in ipairs(gear.wishes(player)) do
            local way = farmable(wish.ways)
            if way then
                talk.adviseItem(mind, player, wish.item, { way }, string.format('We could get you a %s.', gear.itemName(wish.item)), tell)
                return
            end
        end

        talk.speak(mind, 'I can not think of anything worth farming for you right now.', tell)
    elseif says(text, askExplain) and travel.explain(text) then
        talk.speak(mind, travel.explain(text), tell)
    elseif says(text, askTravel) then
        talk.speak(mind, 'You can walk, ride a chocobo, take a ferry or airship, or use home points, survival guides, outposts, teleport spells and waypoints. Ask me how any of them works, or how to get somewhere.', tell)
    end
end

return talk
