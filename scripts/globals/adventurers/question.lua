-----------------------------------
-- What a question about the game is really about: which job, which level, from which place, and whether it is a question at all.
-- "what about my thf at 25" is not about the Warrior of level 40 who asks it.
-----------------------------------
require('scripts/globals/adventurers/guide')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.question = xi.adventurers.question or {}

local question = xi.adventurers.question
local guide    = xi.adventurers.guide
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words

local says = words.says

local followUp = 180 -- Seconds in which "and at 50?" still is about the same thing
local highest  = 99

-- The short forms players type
local shortFor = { lvl = 'level', lv = 'level', lvls = 'level', lvling = 'leveling', levelling = 'leveling', lvlup = 'level up', levelup = 'level up', xp = 'exp', exps = 'exp', wep = 'weapon', weps = 'weapon', wepon = 'weapon' }

question.inFull = function(text)
    return (string.gsub(words.simplify(string.gsub(text, '(%a)(%d)', '%1 %2')), '%a+', shortFor))
end

-----------------------------------
-- Everyday life
-----------------------------------

-- Who talks about these tells something, even with the word weapon or quest in it
local life = set{}
for word in string.gmatch([[
real dad mom mum mother father sister brother wife husband girlfriend boyfriend gf bf boss kid kids son daughter daughters sons baby
neighbor neighbour neighbors neighbours aunt uncle grandpa grandma grandfather grandmother grandson granddaughter nephew niece cousin roommate landlord manager coworker
colleague dentist doctor barber plumber teacher nurse hospital school homework exam office meeting projector phone facebook internet wifi
irl airport flight train bus car garage kitchen tv laptop computer wedding haircut hair lego bank pasta pizza beer coffee rice fridge microwave
netflix youtube monday tuesday wednesday thursday friday saturday sunday university college gym diet knee supermarket taxes rent birthday months
tooth diaper bathroom toilet couch lawn vacuum laundry dishes toast piano upstairs parking
]], '%a+') do
    life[word] = true
end

local realQuestion = { 'how do i', 'how can i', 'how to', 'where do i', 'where can i', 'where is', 'where are', 'where to', 'what level', 'which level', 'best', 'how does' }

-- "My dad collects axes, our garage looks like a weapon shop" wants no advice. "My brother wants to be a ninja, he is war 30" does.
question.isLife = function(text)
    local full = question.inFull(text)
    local found = false
    for word in string.gmatch(full, '%a+') do
        found = found or life[word] == true
    end

    return found and not says(full, realQuestion) and not question.jobIn(full) and not (question.levelIn(full) and string.find(text, '?', 1, true))
end

-----------------------------------
-- Job and level
-----------------------------------

-- These are words of their own as well, so they need something next to them that makes them a job
local doubtful = { run = true, pup = true, sam = true, cor = true, geo = true, war = true }
local before   = set{ 'a', 'as', 'for', 'my', 'level', 'main', 'sub', 'play', 'is', 'am', 'im', 'on', 'another' }
local notWar   = set{ 'the', 'of', 'at', 'crystal', 'great', 'this', 'that', 'past', 'in' }

local shortJobs
local function jobOf(word)
    if not shortJobs then
        shortJobs = {}
        for short, job in pairs(xi.job) do
            if job > 0 and #short == 3 then
                shortJobs[string.lower(short)] = job
            end
        end

        for job, name in ipairs(guide.jobNames) do
            if not string.find(name, ' ', 1, true) then
                shortJobs[string.lower(name)] = job
                shortJobs[string.format('%ss', string.lower(name))] = job
            end
        end

        shortJobs['warriors'] = xi.job.WAR
        shortJobs['drks']     = xi.job.DRK
    end

    return shortJobs[word]
end

-- All the jobs in a text by their short or only name, in its order
question.jobsIn = function(text)
    local list  = {}
    local found = {}
    for word in string.gmatch(words.simplify(text), '%S+') do
        table.insert(list, word)
    end

    for index, word in ipairs(list) do
        local job  = jobOf(word)
        local last = list[index - 1] or ''
        local next = list[index + 1] or ''
        local fits = job and (not doubtful[word] or tonumber(next) or tonumber(last) or before[last] or next == 'at' or next == 'level')
        if fits or (word == 'war' and not notWar[last]) then
            if word ~= 'run' or last ~= 'for' or tonumber(next) then
                table.insert(found, job)
            end
        end
    end

    return found
end

-- The first job that somebody names, or nil
question.jobIn = function(text)
    local first = question.jobsIn(text)[1]
    if first then
        return first
    end

    for job, name in ipairs(guide.jobNames) do
        if #name > 8 and says(text, { name }) then
            return job
        end
    end
end

local units = set{
    'min', 'mins', 'minute', 'minutes', 'hour', 'hours', 'h', 'am', 'pm', 'gil', 'k', 'percent', 'year', 'years', 'day', 'days', 'people',
    'times', 'time', 'yalms', 'mobs', 'of', 'more', 'seconds', 'sec', 'th', 'st', 'nd', 'months', 'weeks', 'points', 'tp', 'mp', 'hp',
}

-- "level 50", "at 50", "thf 25" and "10 to 15" in a full text
question.levelIn = function(text)
    local last
    local list = {}
    for word in string.gmatch(text, '%S+') do
        table.insert(list, word)
    end

    for index, word in ipairs(list) do
        local level = tonumber(word)
        last        = list[index - 1] or ''
        local next  = list[index + 1] or ''
        local isFor = (level == 2 or level == 4) and last ~= 'level' and last ~= 'at' -- "which belt is good 4 mnk"
        if level and level >= 1 and level <= 119 and not units[next] and not isFor then
            local isLevel = last == 'level' or last == 'at' or last == 'around' or last == 'im' or last == 'am' or jobOf(last) ~= nil or jobOf(next) ~= nil or
                last == 'about' or last == 'until' or (next == 'to' and tonumber(list[index + 2])) or (last == 'for' and next == '') or last == 'lvl'
            if isLevel then
                return math.min(level, highest)
            end
        end
    end
end

-----------------------------------
-- Somebody they are not
-----------------------------------

-- Two weapons at once, from a trait of these jobs
local dualWield = { [xi.job.NIN] = 10, [xi.job.DNC] = 20, [xi.job.THF] = 83 }

-- Only one people can wear these
local peoples = { '^hume_', '^elvaan_', '^mithran_', '^tarutaru_', '^galkan_' }

-- The player as another job or at another level, with nothing on and with practice in every weapon. Everything else is as it is.
question.standIn = function(player, job, level, craftSkill)
    local atlas = AdventurerAtlas
    local other =
    {
        isStandIn         = true,
        getMainJob        = function()
            return job
        end,

        getMainLvl        = function()
            return level
        end,

        getEquipID        = function()
            return 0
        end,

        getCharSkillLevel = function(_, skill)
            if skill >= xi.skill.FISHING then
                return craftSkill and craftSkill * 10 or player:getCharSkillLevel(skill)
            end

            return player:getMaxSkillLevel(level, job, skill) * 10
        end,

        hasTrait          = function(_, trait)
            return trait == xi.trait.DUAL_WIELD and level >= (dualWield[job] or math.huge)
        end,

        canEquipItem      = function(_, itemId)
            local info = atlas.equipment(itemId)
            local item = GetReadOnlyItem(itemId)
            for _, pattern in ipairs(peoples) do
                if string.find(item:getName(), pattern) then
                    return false
                end
            end

            return info ~= nil and info.level <= level and bit.band(info.jobs, bit.lshift(1, job - 1)) ~= 0
        end,
    }

    return setmetatable(other,
        {
            __index = function(self, key)
                local value = player[key]
                if type(value) ~= 'function' then
                    return value
                end

                local function passOn(_, ...)
                    return value(player, ...)
                end

                rawset(self, key, passOn)
                return passOn
            end,
        })
end

-- Whom a question is about: { job, level, who }. who is the player, or a stand-in when it is about another job or level.
-- A short question after another one is still about the same.
question.about = function(mind, player, text)
    local full   = question.inFull(text)
    local job    = question.jobIn(full)
    local level  = question.levelIn(full)
    local known  = question.recent(mind)
    local isMine = says(full, { 'for me', 'my level', 'i wear', 'my job' })
    if known and known.level and not isMine and not (job and level) and question.goesOn(text) then
        job   = job or known.job
        level = level or known.level
    end

    if not level and job and job ~= player:getMainJob() and player:getJobLevel(job) > 1 then
        level = player:getJobLevel(job)
    end

    job   = job or player:getMainJob()
    level = level or player:getMainLvl()
    local isOther = job ~= player:getMainJob() or level ~= player:getMainLvl()
    return { job = job, level = level, who = isOther and question.standIn(player, job, level) or player, isOther = isOther }
end

-----------------------------------
-- Going on with the same thing
-----------------------------------

-- kind: 'weapon', 'gear', 'level' or 'place'
question.keep = function(mind, kind, details)
    details            = details or {}
    details.kind       = kind
    details.at         = GetSystemTime()
    mind.notes.subject = details
end

question.recent = function(mind)
    local subject = mind.notes and mind.notes.subject
    return subject and GetSystemTime() - subject.at < followUp and subject or nil
end

local goingOn = { 'and', 'what about', 'how about', 'or', 'also', 'ok and', 'then', 'same', 'same for', 'but' }

-- "and for the legs?", "what about at 50"
question.goesOn = function(text)
    local simple = words.simplify(text)
    local count  = select(2, string.gsub(simple, '%S+', ''))
    if count > 9 then
        return false
    end

    for _, start in ipairs(goingOn) do
        if string.sub(simple, 1, #start + 1) == string.format('%s ', start) then
            return true
        end
    end

    return count <= 4 and string.find(text, '?', 1, true) ~= nil
end

-----------------------------------
-- From where
-----------------------------------

-- The zone somebody wants to start from and how they call it, or nil
question.fromIn = function(text)
    local simple = string.format(' %s', words.simplify(text))
    local name   = string.match(simple, ' from (.-) to ') or string.match(simple, ' from (.+)$') or string.match(simple, ' in (%a+) to ') or string.match(simple, ' once i ?a?m in (%a+)') or
        string.match(simple, ' when i ?a?m in (%a+)')
    if not name or string.find(name, '^here') or string.find(name, '^there') then
        return nil
    end

    local zone, sure = travel.findZone(name)
    if sure ~= 'guess' and zone then
        return zone, name
    end
end

-- Whether a text has only a starting place and no goal: "and from bastok?"
question.isOnlyFrom = function(text)
    local simple = words.simplify(text)
    return string.find(simple, '^%a* ?%a* ?from ') ~= nil and not string.find(simple, ' to ', 1, true)
end

return question
