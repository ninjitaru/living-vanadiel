-----------------------------------
-- Being somebody's company: small talk, what they went through together, how close they are, and friends who write first.
-- Everything they bring up really happened. See AdventurerBody.remember.
-----------------------------------
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.ai      = xi.adventurers.ai or {}
xi.adventurers.bonds   = xi.adventurers.bonds or {}
xi.adventurers.company = xi.adventurers.company or {}

-- ai is filled in by a file that needs this one first
local ai      = xi.adventurers.ai
local bonds   = xi.adventurers.bonds
local company = xi.adventurers.company
local gear    = xi.adventurers.gear
local talk    = xi.adventurers.talk
local travel  = xi.adventurers.travel
local words   = xi.adventurers.words

---@enum company.relation
company.relation =
{
    NONE    = 0,
    PARTNER = 1,
}

local relation    = company.relation
local companionAt = 15   -- Trust that makes a companion
local goodAt      = 60   -- A good friend
local closeAt     = 150  -- And a close one
local settleAfter = 30   -- Seconds after a player arrives before anyone writes
local goneAfter   = 600  -- Seconds apart before a friend writes at all
local longAway    = 8    -- Hours apart that are worth a welcome

-- Hours before the same friend writes again, by how close they are
local silence = { friend = 6, good = 3, close = 1, partner = 0.5 }

-----------------------------------
-- How close they are
-----------------------------------

-- 'stranger', 'acquaintance', 'companion', 'friend', 'good', 'close' or 'partner'
company.rank = function(bond)
    if bond.relation == relation.PARTNER then
        return 'partner'
    elseif bond.isFriend then
        return bond.trust >= closeAt and 'close' or bond.trust >= goodAt and 'good' or 'friend'
    elseif bond.trust >= companionAt then
        return 'companion'
    end

    return bond.met > 0 and 'acquaintance' or 'stranger'
end

local closeness =
{
    stranger     = 'We only just met. Let us see where the road takes us.',
    acquaintance = 'We have met. I would like to get to know you better.',
    companion    = 'You are good company on the road. Say "be my friend" and I will come whenever you call.',
    friend       = 'You are my friend. The more we do together, the better.',
    good         = 'You are a good friend. I am glad when I hear from you.',
    close        = 'You are one of my closest friends. I would go anywhere with you.',
    partner      = 'You are my partner. There is nobody I would rather travel with.',
}

-- The same in a sentence
company.closenessOf = function(bond)
    return closeness[company.rank(bond)]
end

-----------------------------------
-- What they remember
-----------------------------------

-- How they tell about something from the past. %s is the detail.
local stories =
{
    quest  = { 'when we finished "%s"', 'doing "%s" together' },
    story  = { 'when we got through "%s"', 'our part in "%s"' },
    battle = { 'when we beat %s', 'that fight in %s' },
    hunt   = { 'when we hunted for your %s', 'that %s we finally got' },
    helped = { 'when you helped me with "%s"', 'your help with "%s"' },
    gift   = { 'when you gave me %s' },
    gave   = { 'when I gave you my %s' },
    fell   = { 'when we both went down in %s', 'that bad day in %s' },
    place  = { 'our time in %s' },
}

local news =
{
    level = 'I made it to level %s.',
    found = 'I finally got my hands on %s!',
    made  = 'I made %s. It came out nicely.',
    craft = 'I am getting better at my craft: %s now.',
}

company.remember = function(adventurer, player, kind, detail)
    AdventurerBody.remember(adventurer:getID(), player and player:getID() or 0, kind, detail or '')
end

local function ago(seconds)
    local days = math.floor(seconds / 86400)
    if days == 0 then
        return seconds < 7200 and 'just now' or 'earlier today'
    elseif days == 1 then
        return 'yesterday'
    end

    return days < 14 and string.format('%u days ago', days) or string.format('%u weeks ago', days / 7)
end

-- Something they did together, in words, or nil
company.story = function(charId, playerId, which)
    local told = {}
    for _, memory in ipairs(AdventurerBody.memories(charId, playerId, 20)) do
        if stories[memory.kind] then
            table.insert(told, memory)
        end
    end

    local memory = told[which or math.randomInt(1, math.max(1, #told))]
    if memory then
        local tellings = stories[memory.kind]
        return string.format(tellings[math.randomInt(1, #tellings)], memory.detail), ago(GetSystemTime() - memory.at)
    end
end

-- What they started and did not finish, by its title
company.unfinished = function(charId, playerId)
    for _, memory in ipairs(AdventurerBody.memories(charId, playerId, 10)) do
        if memory.kind == 'open' then
            return memory.detail
        elseif memory.kind == 'quest' or memory.kind == 'story' then
            return nil
        end
    end
end

-- What it did by itself after this moment, in words, or nil
company.news = function(charId, since)
    for _, memory in ipairs(AdventurerBody.memories(charId, 0, 5)) do
        if news[memory.kind] and memory.at > since then
            return string.format(news[memory.kind], memory.detail)
        end
    end
end

-----------------------------------
-- Small talk. Each has the words it listens for and answers in two voices: outgoing and quiet.
-----------------------------------

local smallTalk =
{
    {
        { 'thank you', 'thanks', 'thx', 'ty', 'appreciate' },
        { 'Any time! That is what friends are for.', 'You are welcome! That was fun.' },
        { 'Sure.', 'It was nothing.' },
        trust = 1,
    },
    {
        { 'good job', 'well done', 'nice work', 'great work', 'good work', 'well played', 'you are great', 'you are awesome', 'you rock', 'youre the best', 'amazing' },
        { 'You were not so bad yourself!', 'Ha, now you make me blush.' },
        { 'You did your part too.', 'Kind of you.' },
        trust = 1,
    },
    {
        { 'sorry', 'my bad', 'my fault', 'apologies' },
        { 'Forget it, it happens to everyone!', 'No harm done. On we go!' },
        { 'It is fine.', 'Happens.' },
    },
    {
        { 'missed you', 'miss you' },
        { 'I missed you too! Let us not wait so long next time.', 'Aw. Then come and get me more often!' },
        { 'I thought of you too.', 'It was quiet without you.' },
        trust = 1,
        near  = 'friend',
    },
    {
        { 'how are you', 'how have you been', 'hows it going', 'you okay', 'are you ok', 'whats up' },
        { 'Never better! What about you?', 'Good, now that you are here!' },
        { 'Well enough. And you?', 'I can not complain.' },
        news = true,
    },
    {
        { 'what have you been up to', 'what did you do', 'any news', 'whats new', 'anything new' },
        { 'This and that. The road never gets boring!' },
        { 'The usual.' },
        news = true,
    },
    {
        { 'joke', 'make me laugh', 'something funny' },
        { 'Why do Orcs never win at cards? They always show their hand. Usually with an axe in it.', 'I asked a Tonberry for directions once. Great service, but the fee was sharp.' },
        { 'A Galka walks into a bar. The bar apologises.', 'I know one about a Slime. It never sticks.' },
    },
    {
        { 'im tired', 'so tired', 'bored', 'im sad', 'bad day', 'feel bad' },
        { 'Then let us take it slow. Sit down with me for a while.', 'Hey, I am here. Want to hit something together?' },
        { 'Rest. I will keep watch.', 'It will pass. I am here.' },
        trust = 1,
    },
    {
        { 'hello', 'hi', 'hey', 'good morning', 'good evening', 'greetings' },
        { 'Hey! Good to see you.', 'Hello there! What are we up to?' },
        { 'Hello.', 'Good to see you.' },
    },
    {
        { 'bye', 'goodbye', 'good night', 'see you', 'see ya', 'gotta go', 'farewell', 'have to go' },
        { 'See you soon! Write me any time.', 'Take care out there!' },
        { 'Until next time.', 'Travel safely.' },
    },
}

local pickUp     = { 'remember', 'last time', 'where were we', 'left off', 'leave off', 'old times', 'did we do' }
local goOn       = { 'continue', 'carry on', 'where were we', 'left off', 'leave off', 'go on' }
local askRank    = { 'are we friends', 'what are we', 'how close', 'what am i to you', 'do you like me', 'do you trust me' }
local askPartner = { 'be my partner', 'my girlfriend', 'my boyfriend', 'go out with me', 'date me', 'marry me', 'i love you', 'love you', 'in love', 'be together' }
local askPart    = { 'break up', 'just friends', 'not my partner', 'its over' }

local order = { stranger = 1, acquaintance = 2, companion = 3, friend = 4, good = 5, close = 6, partner = 7 }

local function among(bond, rank)
    return order[company.rank(bond)] >= order[rank]
end

local function either(list)
    return list[math.randomInt(1, #list)]
end

local function save(charId, playerId, bond)
    AdventurerBody.saveBond(charId, playerId, bond)
end

-- Being more than friends. It takes a close friendship first, and both have to want it.
company.talkOfLove = function(who, playerId, bond)
    local rank = company.rank(bond)
    if rank == 'partner' then
        return either(who.sociability >= 50 and { 'I love you too. Now come here and let me look at you.', 'And I love you! Every day a bit more.' } or { 'And I you.', 'You know I feel the same.' })
    elseif rank ~= 'close' then
        return among(bond, 'friend') and 'You are dear to me. Let us travel together some more and see where it goes.' or 'You are sweet! But we hardly know each other. Let us travel together first.'
    end

    bond.relation = relation.PARTNER
    save(who.id, playerId, bond)
    AdventurerBody.remember(who.id, playerId, 'partner', '')
    return who.sociability >= 50 and 'I hoped you would say that. Yes! From now on it is you and me.' or 'Yes. I have felt that way for a while.'
end

company.partWays = function(who, playerId, bond)
    if bond.relation ~= relation.PARTNER then
        return among(bond, 'friend') and 'Friends, as always.' or closeness[company.rank(bond)]
    end

    bond.relation = relation.NONE
    save(who.id, playerId, bond)
    return 'I understand. It hurts a little, but I want to stay your friend.'
end

local function recall(who, playerId)
    local story, when = company.story(who.id, playerId)
    if not story then
        return 'Of course I remember you. We have not been through much together yet, so let us change that!'
    end

    return string.format('I often think of %s, %s. %s', story, when, who.sociability >= 50 and 'Good times!' or 'I will not forget it.')
end

-- An answer about the two of them, or nil when it is about something else
---@param who { id: integer, name: string, sociability: integer }
---@param bond table
---@return string?
company.feelings = function(who, playerId, bond, text)
    if words.says(text, askPart) then
        return company.partWays(who, playerId, bond)
    elseif words.says(text, askPartner) then
        return company.talkOfLove(who, playerId, bond)
    elseif words.says(text, askRank) then
        return closeness[company.rank(bond)]
    elseif words.says(text, pickUp) then
        return recall(who, playerId)
    end
end

-- When a kind word last counted, by adventurer and player
local lastKind = {}

-- An answer to small talk, or nil when it is about something else
---@param who { id: integer, name: string, sociability: integer }
---@param bond table
---@return string?
company.smallTalk = function(who, playerId, bond, text)
    for _, entry in ipairs(smallTalk) do
        if
            words.says(text, entry[1]) and
            (not entry.near or among(bond, entry.near))
        then
            local pair = string.format('%u %u', who.id, playerId)
            if entry.trust and GetSystemTime() - (lastKind[pair] or 0) > 600 then
                lastKind[pair] = GetSystemTime()
                bond.trust     = bond.trust + entry.trust
                save(who.id, playerId, bond)
            end

            local answer = either(who.sociability >= 50 and entry[2] or entry[3])
            local fresh  = entry.news and company.news(who.id, GetSystemTime() - 7 * 86400)
            return fresh and string.format('%s %s', answer, fresh) or answer
        end
    end
end

-- Whether they want to go on with what they did not finish: its title
company.resume = function(charId, playerId, text)
    return words.says(text, goOn) and company.unfinished(charId, playerId) or nil
end

-----------------------------------
-- Somebody writes first
-----------------------------------

local function name(player)
    return player:getName()
end

-- What a friend could write about, the best first. Each is a text, or nil.
local openers =
{
    -- They were away for long
    function(friend, player, bond, rank)
        local hours = (GetSystemTime() - math.max(bond.lastSeen, bond.lastTalk)) / 3600
        if bond.lastSeen == 0 or hours < longAway then
            return
        end

        if rank == 'partner' then
            return string.format('There you are, %s! I missed you. Say "come" and I will be right there.', name(player))
        end

        return string.format('%s, you are back! It has been a while. Want company? Just say "come".', name(player))
    end,

    -- Something is not finished yet
    function(friend, player)
        local title = company.unfinished(friend.id, player:getID())
        return title and string.format('We never finished "%s". I am free, so say "come" and we go on with it.', title)
    end,

    -- Good news
    function(friend, player, bond)
        local fresh = company.news(friend.id, math.max(bond.lastTalk, GetSystemTime() - 2 * 86400))
        return fresh and string.format('Guess what! %s', fresh)
    end,

    -- Something this player could use
    function(friend, player)
        local wish = gear.wishes(player)[1]
        local way  = wish and wish.ways[1]
        if way and way.kind == 'drop' then
            return string.format('I heard %s in %s carries %s. That would suit you! Say "come" and we go hunting.', string.gsub(way.monster, '_', ' '), travel.zoneName(way.zone), gear.oneOf(wish.item))
        end
    end,

    -- Old times
    function(friend, player)
        local story, when = company.story(friend.id, player:getID())
        return story and string.format('I was just thinking of %s, %s. We should do that again.', story, when)
    end,

    -- Or only because
    function(friend, player, bond, rank)
        if rank == 'partner' then
            return either({ 'I am thinking of you. Be careful out there, all right?', 'The stars are nice tonight. I wish you were here.', 'No reason to write. I only wanted to say hi to you.' })
        end

        return string.format(either({ 'How is the road treating you? I am in %s, if you need me.', 'Greetings from %s! I hope you are well.' }), travel.zoneName(friend.zone))
    end,
}

-- What each of them wrote about the last time, so that it is something else now
local lastOpener = {}

company.openerFor = function(friend, player, bond)
    local rank = company.rank(bond)
    local pair = string.format('%u %u', friend.id, player:getID())
    local most = order[rank] >= order.close and #openers or 4
    for index = 1, most do
        local text = index ~= lastOpener[pair] and openers[index](friend, player, bond, rank)
        if text then
            lastOpener[pair] = index
            return text, index
        end
    end
end

-- When this player can get the next message
local nextWord = {}

company.forget = function(playerId)
    nextWord[playerId] = nil
end

local function isFreeToRead(player)
    return not player:isEngaged() and
        not player:isDead() and
        not player:isInEvent() and
        not player:getBattlefield()
end

-- The friend who waited longest for what their friendship allows
local function whoWrites(player)
    local best
    local bestWait = 0
    for _, friend in ipairs(AdventurerBody.friendsOf(player:getID())) do
        local bond  = AdventurerBody.bond(friend.id, player:getID())
        local apart = GetSystemTime() - math.max(bond.lastSeen, bond.lastTalk)
        local wait  = apart / 3600 / silence[company.rank(bond)]
        if apart >= goneAfter and wait >= 1 and wait > bestWait then
            best     = { friend, bond }
            bestWait = wait
        end
    end

    if best then
        return unpack(best)
    end
end

-- A private line from somebody who may be far away
company.write = function(name_, player, text)
    for _, line in ipairs(talk.split(text)) do
        player:printToPlayer(line, xi.msg.channel.TELL, name_)
    end
end

-- The server calls this every few seconds for each player
---@param player CBaseEntity
xi.adventurers.onPlayerTick = function(player)
    ai.tick()
    local every = xi.settings.main.ADVENTURER_FIRST_WORDS or 0
    local id    = player:getID()
    local now   = GetSystemTime()
    if every == 0 then
        return
    elseif not nextWord[id] then
        nextWord[id] = now + settleAfter
        return
    elseif now < nextWord[id] or not isFreeToRead(player) then
        return
    end

    nextWord[id] = now + every * 60
    local friend, bond = whoWrites(player)
    local text         = friend and company.openerFor(friend, player, bond)
    if text then
        bond.lastTalk = now
        save(friend.id, id, bond)
        company.write(friend.name, player, text)
    end
end

bonds.rank = company.rank

return company
