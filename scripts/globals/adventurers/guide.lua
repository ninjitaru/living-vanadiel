-----------------------------------
-- The way through the quests and missions that matter: the story of a nation, Rise of the Zilart, Chains of Promathia, and
-- the quests for jobs, artifact gear, weapon skills and higher levels. story.lua finds the steps and this leads a player
-- through them, one at a time. After every change it looks again, so it does not matter in which order the player does things.
-----------------------------------
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/story')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.guide = xi.adventurers.guide or {}

local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local guide    = xi.adventurers.guide
local story    = xi.adventurers.story
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words

guide.jobNames =
{
    'Warrior', 'Monk', 'White Mage', 'Black Mage', 'Red Mage', 'Thief', 'Paladin', 'Dark Knight', 'Beastmaster', 'Bard', 'Ranger',
    'Samurai', 'Ninja', 'Dragoon', 'Summoner', 'Blue Mage', 'Corsair', 'Puppetmaster', 'Dancer', 'Scholar', 'Geomancer', 'Rune Fencer',
}

-----------------------------------
-- Which ones matter
-----------------------------------

local all -- { goal, title, number, job, support, set, limit }

local stories =
{
    [xi.mission.log_id.SANDORIA] = true,
    [xi.mission.log_id.BASTOK  ] = true,
    [xi.mission.log_id.WINDURST] = true,
    [xi.mission.log_id.ZILART  ] = true,
    [xi.mission.log_id.COP     ] = true,
}

-- Some of the best gear there is
local famous = { Apocalypse_Nigh = true, Divine_Might = true, Shadows_of_the_Departed = true, Storms_of_Fate = true }

-- What makes a quest matter: a job, a part of artifact gear, a weapon skill or a higher level
local function describe(container)
    local file  = string.match(container.filename, '([^/\\]+)$')
    local entry = { title = story.title(container) }
    if container.missionId then
        entry.goal   = { log = container.areaId, mission = container.missionId }
        entry.number = string.gsub(string.match(file, '^(%d+_%d+)') or string.match(file, '^(%d+)') or '', '_', '-')
        return stories[container.areaId] and entry or nil
    end

    local text  = story.text(container)
    local job   = string.match(text, 'unlockJob%(xi%.job%.(%u+)')
    local set   = string.match(file, '^(%u%u%u)_AF(%d)')
    local glove = string.match(text, 'requiredJobId%s*=%s*xi%.job%.(%u+)')
    entry.goal    = { log = container.areaId, quest = container.questId }
    entry.job     = job and xi.job[job]
    entry.support = string.find(text, 'unlockJob%(0%)') ~= nil
    entry.set     = set and xi.job[set] or glove and xi.job[glove]
    entry.part    = tonumber(string.match(file, '_AF(%d)')) or 4
    entry.limit   = tonumber(string.match(text, 'setLevelCap%((%d+)'))
    entry.only    = entry.limit and string.match(file, '^(%u%u%u)_LB') or nil
    entry.only    = entry.only and xi.job[entry.only]
    entry.skill   = string.find(text, 'addLearnedWeaponskill') ~= nil
    return (entry.job or entry.support or entry.set or entry.limit or entry.skill or famous[string.gsub(file, '%.lua$', '')]) and entry or nil
end

guide.all = function()
    if not all then
        all = {}
        story.find('')
        for _, container in pairs(story.containers) do
            table.insert(all, describe(container))
        end

        table.sort(all, function(a, b)
            if a.goal.log ~= b.goal.log then
                return a.goal.log < b.goal.log
            end

            return (a.goal.mission or a.goal.quest + 1000) < (b.goal.mission or b.goal.quest + 1000)
        end)
    end

    return all
end

local titles

-- The one somebody calls by its title, and how sure that is
guide.findTitle = function(text)
    if not titles then
        local names = {}
        for _, entry in ipairs(guide.all()) do
            table.insert(names, { entry.title, entry })
        end

        titles = words.index(names)
    end

    return words.find(text, titles)
end

-----------------------------------
-- What somebody asks for
-----------------------------------

local askMission = { 'mission', 'missions', 'story mission', 'story quest', 'main story', 'main storyline', 'next story', 'the story next', 'continue the story', 'rank up', 'next rank' }
local askJob     = { 'unlock', 'become', 'be a', 'be an', 'job quest', 'play' }
local askSet     = { 'artifact', 'artifact armor', 'artifact gear', 'af', 'af1', 'af2', 'af3', 'relic' }
local askLimit   = { 'limit break', 'limit breaks', 'genkai', 'level cap', 'maat', 'level limit' }
local askZilart  = { 'zilart', 'rotz', 'rise of the zilart', 'zilart mission' }
local askCop     = { 'cop', 'promathia', 'chains of promathia', 'promathia mission' }

local function firstOpen(player, fits)
    for _, entry in ipairs(guide.all()) do
        if fits(entry) and not story.isDone(player, entry.goal) then
            return entry
        end
    end
end

-- The mission of a story a player is on, or the next one there
local function nextIn(player, log)
    local current = player:getCurrentMission(log)
    return firstOpen(player, function(entry)
        return entry.goal.log == log and
            entry.goal.mission ~= nil and
            not string.find(entry.title, '^Journey to') and
            not string.find(entry.title, '^The Emissary ') and
            not string.find(entry.title, '^The Three Kingdoms ') and
            (current > 1000 or current == entry.goal.mission or (log >= 3 and entry.goal.mission > current))
    end)
end

local function firstIn(log)
    for _, entry in ipairs(guide.all()) do
        if entry.goal.log == log and entry.goal.mission then
            return entry.goal.mission
        end
    end
end

-- Where a player should go on: what is already started, then the nation, then the other stories
guide.next = function(player)
    local nation = player:getNation()
    if player:getCurrentMission(nation) < 100 then
        return nextIn(player, nation)
    end

    for _, log in ipairs({ xi.mission.log_id.ZILART, xi.mission.log_id.COP }) do
        local current = player:getCurrentMission(log)
        local entry   = current < 1000 and nextIn(player, log)
        if entry and current > firstIn(log) then
            return entry
        end
    end

    return nextIn(player, nation) or nextIn(player, xi.mission.log_id.ZILART)
end

guide.findJob = function(text)
    for job, name in ipairs(guide.jobNames) do
        if words.says(text, { name }) then
            return job
        end
    end

    -- The short names too. Night is a word of its own, so it does not count as a mistake.
    for short, job in pairs(xi.job) do
        if
            job > 0 and
            words.says(text, { string.lower(short), job == xi.job.DRK and 'dark night' or nil })
        then
            return job
        end
    end
end

local function byNumber(player, text, log)
    local number = string.match(text, '(%d+%s*%-%s*%d+)')
    number       = number and string.gsub(number, '%s', '') or log == xi.mission.log_id.ZILART and string.match(text, '(%d+)')
    for _, entry in ipairs(number and guide.all() or {}) do
        if entry.goal.log == log and entry.number == number then
            return entry
        end
    end
end

local function findMission(player, text, log)
    local entry = byNumber(player, text, log or player:getNation())
    if entry then
        return entry, 'exact'
    end

    local named, sure = guide.findTitle(text)
    if named and sure ~= 'guess' then
        return named, sure
    end

    return log and nextIn(player, log) or guide.next(player), 'exact'
end

-- The next part of the artifact gear of a job
local function findSet(player, job)
    local best
    for _, entry in ipairs(guide.all()) do
        if
            entry.set == job and
            not story.isDone(player, entry.goal) and
            (not best or entry.part < best.part)
        then
            best = entry
        end
    end

    return best
end

-- The quest that raises the level limit next. Some are only for one job.
local function findLimit(player)
    local best
    for _, entry in ipairs(guide.all()) do
        if
            entry.limit and
            entry.limit > player:getLevelCap() and
            entry.limit <= xi.settings.main.MAX_LEVEL and
            (not entry.only or entry.only == player:getMainJob()) and
            (not best or entry.limit < best.limit or (entry.limit == best.limit and entry.only))
        then
            best = entry
        end
    end

    return best
end

-- The quest that gives somebody a support job. There are two, and the one closer to where they are will do.
guide.findSupport = function(player)
    local best
    local nearest = math.huge
    local pos     = player:getPos()
    for _, entry in ipairs(guide.all()) do
        if entry.support and not story.isDone(player, entry.goal) then
            local container = story.quest(entry.goal.log, entry.goal.quest)
            local zone      = xi.zone[string.match(story.text(container), '%[xi%.zone%.([%u%d_]+)%]') or '']
            local trip      = zone and travel.plan(player, player:getZoneID(), { pos.x, pos.y, pos.z }, zone)
            local seconds   = trip and trip.seconds or 86400
            if seconds < nearest then
                best    = entry
                nearest = seconds
            end
        end
    end

    return best
end

-- Only the title, and nothing that could be about a place
local function findByTitle(text)
    local named, sure = guide.findTitle(text)
    if not named then
        return nil
    end

    local zone, sureZone = travel.findZone(text)
    if
        zone and
        sureZone == 'exact' and
        #travel.zoneName(zone) >= #named.title
    then
        return nil
    end

    local isOnlyName = sure ~= 'guess' and #text <= #named.title + 4
    return (sure == 'exact' or isOnlyName) and named or nil, sure
end

-- The quest or mission somebody asks for, by its title, its number or what it is good for, and how sure that is. Nil when
-- it is about something else.
guide.find = function(player, text)
    local log
    if words.says(text, askZilart) then
        log = xi.mission.log_id.ZILART
    elseif words.says(text, askCop) then
        log = xi.mission.log_id.COP
    end

    if log or words.says(text, askMission) then
        return findMission(player, text, log)
    end

    local job = guide.findJob(text)
    if job and words.says(text, askJob) then
        return firstOpen(player, function(entry)
            return entry.job == job
        end), 'exact'
    elseif words.says(text, askSet) then
        return findSet(player, job or player:getMainJob()), 'exact'
    elseif words.says(text, askLimit) then
        return findLimit(player), 'exact'
    end

    return findByTitle(text)
end

-----------------------------------
-- Telling about it
-----------------------------------

local function list(things)
    if #things < 2 then
        return things[1]
    end

    return string.format('%s and %s', table.concat(things, ', ', 1, #things - 1), things[#things])
end

-- Why a story can not begin although nothing is missing: the world ends before it, or it begins in the middle of a mission
local function describeTime(player, goal)
    local container = goal and (goal.quest and story.quest(goal.log, goal.quest) or story.mission(goal.log, goal.mission))
    local text      = container and story.text(container) or ''
    local level     = tonumber(string.match(text, 'MAX_LEVEL > (%d+)') or '')
    if level and xi.settings.main.MAX_LEVEL <= level then
        return string.format('That one is for people above level %u. Nobody here gets that far.', level)
    end

    for log, name in string.gmatch(text, '[=>]= xi%.mission%.id%.([%l]+)%.([%u%d_]+)') do
        local logId   = xi.mission.log_id[string.upper(log)]
        local id      = xi.mission.id[log] and xi.mission.id[log][name]
        local mission = logId and id and story.mission(logId, id)
        if mission and player:getCurrentMission(logId) ~= id then
            return string.format('That one begins in the middle of "%s". So we have to get that far first.', story.title(mission)),
                { title = story.title(mission), goal = { log = logId, mission = id } }
        end
    end

    return 'You can not start that one yet, and I do not know why.'
end

-- "You have to be level 50 and a Paladin for that." Also a quest that has to come first.
guide.describeNeeds = function(player, needs, goal)
    local wants = {}
    local first
    if needs.level then
        table.insert(wants, string.format('be level %u', needs.level))
    end

    if needs.job then
        table.insert(wants, string.format('come as %s', guide.jobNames[needs.job]))
    end

    if needs.fame then
        table.insert(wants, string.format('be better known there, about fame level %u', needs.fame))
    end

    if needs.rank then
        table.insert(wants, string.format('have rank %u', needs.rank))
    elseif needs.points then
        table.insert(wants, 'earn more rank points. Trade crystals to a gate guard for those')
    end

    if needs.cap and needs.cap < player:getLevelCap() then
        return 'You are past that already.'
    elseif needs.cap and needs.cap > player:getLevelCap() then
        table.insert(wants, string.format('raise your level limit to %u', needs.cap))
    end

    if needs.skill then
        table.insert(wants, 'be better with that weapon')
    end

    for itemId, _ in pairs(needs.items or {}) do
        table.insert(wants, string.format('have %s', gear.oneOf(itemId)))
    end

    for _, quest in ipairs(needs.quests or {}) do
        local container = story.quest(quest.log, quest.quest)
        if container then
            first = first or { title = story.title(container), goal = { log = quest.log, quest = quest.quest } }
            table.insert(wants, string.format('finish "%s"', story.title(container)))
        end
    end

    for _, mission in pairs(needs.missions or {}) do
        local container = story.mission(mission.log, mission.mission)
        if container then
            first = first or { title = story.title(container), goal = { log = mission.log, mission = mission.mission } }
            table.insert(wants, string.format('finish "%s"', story.title(container)))
        end
    end

    if #wants == 0 then
        return describeTime(player, goal)
    end

    return string.format('First you have to %s.', list(wants)), first
end

local function isThing(who)
    return string.match(who, '^_') or string.match(who, '^qm') or string.match(who, '_Entrance') or string.match(who, '[Hh]eadstone')
end

local function nameOf(who)
    if string.match(who, '^qm') then
        return 'the ??? here'
    elseif string.match(who, '^_') then
        return 'the door'
    end

    return isThing(who) and string.format('the %s', gear.pretty(who)) or gear.pretty(who)
end

local function listTrade(trade)
    local things = {}
    for _, entry in ipairs(trade) do
        if entry[1] == 'gil' then
            table.insert(things, string.format('%u gil', entry[2]))
        elseif type(entry[1]) == 'string' then
            table.insert(things, string.format('a %s key', entry[1]))
        else
            table.insert(things, crafting.listItems({ entry }))
        end
    end

    return list(things)
end

local function describeTalk(step)
    local text = string.format('%s %s.', isThing(step.who) and 'Take a look at' or 'Talk to', nameOf(step.who))
    if step.looks then
        text = string.format('Open your list of key items and look at the newest one. Then %s%s', string.lower(string.sub(text, 1, 1)), string.sub(text, 2))
    end

    if step.fights then
        local mob = GetMobByID(step.fights[1])
        return string.format('%s But get ready first: %s will attack!', text, mob and gear.pretty(mob:getName()) or 'something')
    end

    text = step.event and string.format('%s If there is a question, say yes.', text) or text
    return step.isLow and string.format('%s Maybe another story comes first there. Then we do that one, and ask again.', text) or text
end

-- What to do in this step, in words
local function describeAction(step)
    local zone = step.zone and travel.zoneName(step.zone)
    if step.kind == 'talk' then
        return describeTalk(step)
    elseif step.kind == 'trade' then
        if step.isWorn then
            return string.format('Trade %s to %s. But only after you used it for many weapon skills, until its power is free.', listTrade(step.trade), nameOf(step.who))
        end

        return step.trade and string.format('Trade %s to %s.', listTrade(step.trade), nameOf(step.who)) or string.format('Trade it to %s.', nameOf(step.who))
    elseif step.kind == 'kill' then
        return step.count and step.count > 1 and string.format('Here we have to beat %s, more than once.', gear.pretty(step.who)) or string.format('Here we have to beat %s.', gear.pretty(step.who))
    elseif step.kind == 'enter' then
        if step.place then
            local door = guide.findEntrance(step)
            return string.format('Only one way into %s is right, and it starts in %s. I will show you.', zone, door and travel.zoneName(door.zone) or 'another area')
        end

        return step.from and string.format('You have to enter %s from %s.', zone, travel.zoneName(step.from)) or string.format('You have to walk into %s, so leave it and come back.', zone)
    elseif step.kind == 'walk' then
        return 'There is a spot here you have to walk over. Follow me.'
    elseif step.kind == 'battlefield' then
        local where = step.who and nameOf(step.who) or 'the entrance'
        return step.trade and string.format('The fight is behind %s. Trade it %s, and I come in with you.', where, listTrade(step.trade)) or
            string.format('The fight is behind %s. Sign us up, and I come in with you.', where)
    elseif step.kind == 'accept' then
        return string.format('Ask %s for the mission.', step.who and gear.pretty(step.who) or 'a gate guard')
    elseif step.kind == 'zone' then
        return 'Leave this area for a moment and come back.'
    elseif step.kind == 'wait' then
        return 'Now we have to wait a while. Let us do something else and come back tomorrow.'
    end

    return string.format('%s.', step.who)
end

-- Scenes that want more than a yes
local hints =
{
    [xi.zone.RULUDE_GARDENS] = { [10192] = 'This one is a game: push when ten seconds are over.' },
}

guide.describeStep = function(step)
    local text = describeAction(step)
    local hint = step.zone and hints[step.zone] and hints[step.zone][step.event]
    if hint then
        text = string.format('%s %s', text, hint)
    end

    if step.merits and step.merits > 1 then
        return string.format('You need %u merit points for this. From level 75 on, your experience can go there. %s', step.merits, text)
    end

    return text
end

-- Some areas have many ways in. This one leads to where somebody has to arrive: { zone, x, y, z }
guide.findEntrance = function(step)
    local origins = { step.from }
    for _, exit in ipairs(step.from and {} or AdventurerAtlas.exits(step.zone)) do
        table.insert(origins, exit.to)
    end

    for _, origin in ipairs(origins) do
        for _, exit in ipairs(AdventurerAtlas.exits(origin)) do
            local arrival = exit.arrival
            if
                origin ~= step.zone and
                exit.to == step.zone and
                math.min(math.abs(arrival[1] - step.place), math.abs(arrival[3] - step.place)) < 1
            then
                return { zone = origin, exit.start[1], exit.start[2], exit.start[3] }
            end
        end
    end
end

-- Where a spot is that starts something when somebody walks over it
guide.findSpot = function(zoneId, area)
    local zone   = GetZone(zoneId)
    local text   = zone and table.concat(story.readLines(string.format('scripts/zones/%s/Zone.lua', zone:getName())), ' ') or ''
    for shape, numbers in string.gmatch(text, 'zone:register(%a+)TriggerArea%(([^%)]+)%)') do
        local values = {}
        for number in string.gmatch(numbers, '%-?[%d%.]+') do
            table.insert(values, tonumber(number))
        end

        if values[1] == area then
            if shape == 'Cuboid' and values[7] then
                return { (values[2] + values[5]) / 2, (values[3] + values[6]) / 2, (values[4] + values[7]) / 2 }
            elseif shape == 'Spherical' and values[4] then
                return { values[2], values[3], values[4] }
            elseif values[3] then
                return { values[2], nil, values[3] }
            end
        end
    end
end

-- Everything for the steps that are left, except for what they get on the way: item, how many
guide.missingItem = function(player, steps)
    local got = {}
    for _, step in ipairs(steps) do
        for _, entry in ipairs(step.trade or {}) do
            if
                type(entry[1]) == 'number' and
                not got[entry[1]] and
                player:getItemCount(entry[1]) < entry[2]
            then
                return entry[1], entry[2]
            end
        end

        for itemId, _ in pairs(step.items or {}) do
            got[itemId] = true
        end
    end
end

return guide
