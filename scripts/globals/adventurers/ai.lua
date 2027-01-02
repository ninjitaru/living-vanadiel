-----------------------------------
-- Who answers a player, the cheapest first:
--   1. Written lines, which also forgive spelling. See onHear in talk.lua.
--   2. Nobody, when it is only noise in the party.
--   3. An AI model, through tools/adventurer_ai.py. It decides what was meant. A question about the game goes back to the
--      written lines, because those know the facts. Only real chat is answered by the model itself.
-- The game never waits for it: without an answer in time, or without budget, they say something written.
-----------------------------------
require('scripts/globals/adventurers/company')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.ai = xi.adventurers.ai or {}

local ai      = xi.adventurers.ai
local company = xi.adventurers.company
local talk    = xi.adventurers.talk
local travel  = xi.adventurers.travel

local alive     = 30  -- Seconds since the program looked for questions
local patience  = 12  -- Seconds to wait for an answer
local lookEvery = 10  -- Seconds between looks at the budget
local between   = 3   -- Seconds between two questions of one player
local longest   = 200 -- Letters of a question

local notHeard = 'I did not get that. Ask me about gear, quests, crafting, skillchains or the way to a place.'

ai.waiting = ai.waiting or {}
ai.last    = ai.last or {}

-----------------------------------
-- The budget
-----------------------------------

-- nil when it can answer, or why not: 'off', 'away', 'day' or 'month'
ai.problem = function()
    local daily   = xi.settings.main.ADVENTURER_AI_DAILY_TOKENS or 0
    local monthly = xi.settings.main.ADVENTURER_AI_MONTHLY_TOKENS or 0
    if daily <= 0 or monthly <= 0 then
        return 'off'
    end

    local now = GetSystemTime()
    if not ai.usage or now - ai.lookedAt >= lookEvery then
        ai.usage    = AdventurerBody.aiUsage()
        ai.lookedAt = now
    end

    if now - ai.usage.seenAt > alive then
        return 'away'
    elseif ai.usage.today >= daily then
        return 'day'
    end

    return ai.usage.month >= monthly and 'month' or nil
end

ai.forget = function()
    ai.usage   = nil
    ai.waiting = {}
    ai.last    = {}
end

-----------------------------------
-- Asking
-----------------------------------

-- Letters that could break the line or the scene
local function clean(text)
    return (string.sub(string.gsub(text, '[^%w%s%.,!%?\'%-]', ''), 1, longest))
end

-- What the model gets to know. Short, because every word costs.
ai.scene = function(who, player, bond, text)
    local lines =
    {
        string.format('You: %s, level %u %s, in %s.', who.name, who.level, xi.jobName[who.job][2], travel.zoneName(who.zone)),
        string.format('Traits 0-100: outgoing %u, kind %u, brave %u.', who.sociability, who.kindness, who.courage),
        string.format('The player: %s, level %u, in %s. To you they are: %s.', player:getName(), player:getMainLvl(), travel.zoneName(player:getZoneID()), company.rank(bond)),
    }

    for index = 1, 2 do
        local story, when = company.story(who.id, player:getID(), index)
        if story then
            table.insert(lines, string.format('You remember %s, %s.', story, when))
        end
    end

    for _, memory in ipairs(AdventurerBody.memories(who.id, player:getID(), 15)) do
        if memory.kind == 'said' then
            table.insert(lines, string.format('You know about them: %s', memory.detail))
        end
    end

    local before = ai.last[who.id] and ai.last[who.id][player:getID()]
    if before and GetSystemTime() - before.at < 600 then
        table.insert(lines, string.format('Before that they said: %s', before.asked))
        table.insert(lines, string.format('And you said: %s', before.said))
    end

    table.insert(lines, string.format('Now they say: %s', clean(text)))
    return table.concat(lines, '\n')
end

local function reply(question, text)
    local player = GetPlayerByID(question.player)
    if not player then
        return
    end

    local mind = AdventurerBody.mindOf(question.who.id)
    if mind then
        talk.speak(mind, text, question.tell)
    elseif question.tell then
        company.write(question.who.name, player, text)
    end
end

-- Passes something on that nobody understood. Returns whether it will be answered.
---@param who { id: integer, name: string, level: integer, job: integer, zone: integer, sociability: integer, kindness: integer, courage: integer }
ai.ask = function(who, player, bond, text, tell)
    local id  = player:getID()
    local now = GetSystemTime()
    if ai.problem() or (ai.waiting[id] and now - ai.waiting[id].at < between) then
        return false
    end

    ai.waiting[id] = { who = who, player = id, tell = tell, at = now, text = clean(text) }
    AdventurerBody.askAi(who.id, id, tell and 'tell' or 'party', ai.scene(who, player, bond, text))
    return true
end

-- How a player would have to ask for it, so that the written lines understand. %s is the name of a place or a thing.
local questions =
{
    weapon   = 'best weapon',
    ultimate = 'best weapon at max level',
    level    = 'where to level',
    advice   = 'what should i do',
    place    = 'way to %s',
    item     = 'where to get %s',
    make     = 'make %s',
    quest    = 'quest %s',
    gear     = 'gear',
    craft    = 'craft %s',
    chain    = 'skillchain',
    farm     = 'farm',
    join     = 'join me',
    go_on    = 'continue',
    recall   = 'remember',
    yes      = 'yes',
    no       = 'no',
}

-- Puts it to the written lines again, this time in words they know
local function askInOtherWords(question, route, about)
    local player     = GetPlayerByID(question.player)
    local adventurer = GetPlayerByID(question.who.id)
    local mind       = AdventurerBody.mindOf(question.who.id)
    local text       = string.lower(string.format(questions[route], about))
    if player and adventurer and mind then
        xi.adventurers.onHear(adventurer, mind, player, text, question.tell ~= nil, true)
    elseif player and question.tell then
        xi.adventurers.onHearFar(question.who.id, player, text, true)
    end
end

-- Noise in the party that nobody has to answer
ai.isNoise = function(text)
    local count = 0
    for _ in string.gmatch(text, '%a%a+') do
        count = count + 1
    end

    return count < 2 and not string.find(text, '?', 1, true)
end

local function take(answer)
    local question = ai.waiting[answer.playerId]
    if not question or question.who.id ~= answer.charId then
        return
    end

    ai.waiting[answer.playerId] = nil
    local route, about, feeling, fact, text = string.match(answer.answer, '^([%a_]+)|([^|]*)|(%-?%d)|([^|]*)|(.*)$')
    if not route then
        ai.usage = nil -- Maybe the budget ran out, so look at it again
        reply(question, notHeard)
        return
    end

    feeling = tonumber(feeling)
    if route == 'chat' then
        ai.last[answer.charId]                  = ai.last[answer.charId] or {}
        ai.last[answer.charId][answer.playerId] = { at = GetSystemTime(), asked = question.text, said = text }
    end

    if fact ~= '' then
        AdventurerBody.remember(answer.charId, answer.playerId, 'said', fact)
    end

    if feeling ~= 0 then
        local bond = AdventurerBody.bond(answer.charId, answer.playerId)
        bond.trust = math.max(0, bond.trust + feeling)
        AdventurerBody.saveBond(answer.charId, answer.playerId, bond)
    end

    if questions[route] then
        askInOtherWords(question, route, about)
    elseif route == 'chat' then
        reply(question, text)
    end
end

-- Delivers what is ready and answers for the program when it takes too long
ai.tick = function()
    local now = GetSystemTime()
    if not next(ai.waiting) or ai.tickedAt == now then
        return
    end

    ai.tickedAt = now
    for _, answer in ipairs(AdventurerBody.takeAnswers()) do
        take(answer)
    end

    for id, question in pairs(ai.waiting) do
        if now - question.at > patience then
            ai.waiting[id] = nil
            reply(question, notHeard)
        end
    end
end

return ai
