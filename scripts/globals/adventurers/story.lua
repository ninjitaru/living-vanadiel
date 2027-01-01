-----------------------------------
-- Knows what to do next in quests and missions. Nobody wrote that down: it reads the quest scripts themselves. Each of them
-- says what happens when somebody talks, trades, fights or walks in, so it plays them on a pretend copy of a player and
-- looks for a way to the end. The copy answers from the real player and keeps every change to itself.
-----------------------------------
require('scripts/globals/interaction/interaction_global')
require('scripts/globals/missions')
require('scripts/globals/npc_util')
require('scripts/globals/quests')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.story = xi.adventurers.story or {}

local story = xi.adventurers.story

local mostWide  = 300        -- Situations it looks at for the shortest way
local mostDeep  = 600        -- And for any way at all
local longest   = 0.15       -- Seconds
local mostKills = 30        -- Monsters of one kind
local later     = 2000000000 -- A time that is always in the future
local wonEvent  = 32001      -- The scene after a won battlefield

-- Counters that other scripts keep: how high they have to get, and how
local deeds =
{
    ChaosbringerKills = { 100, 'Strike down 100 monsters with the Chaosbringer' },
    maatsCap          = { 32767, 'Win against Maat with all of the first 15 jobs' },
}

-- Steps that other scripts take care of: what it takes, and the variable or key item that follows from it
local elsewhere =
{
    { file = 'The_Fanged_One', key = xi.keyItem.OLD_TIGERS_FANG, var = 'Prog', value = 1, zone = xi.zone.SAUROMUGUE_CHAMPAIGN, kind = 'deed',
        who = 'Touch the Tiger Bones, wait for the old tiger to die by itself without hitting it, and touch them again' },
    { file = '1_2_A_Geological_Survey', needs = xi.keyItem.BLUE_ACIDITY_TESTER, key = xi.keyItem.RED_ACIDITY_TESTER, loses = true, zone = xi.zone.DANGRUF_WADI, kind = 'walk', area = 1 },
    { file = '3_1_To_Each_His_Own_Right', status = { 3, 4 }, zone = xi.zone.CASTLE_OZTROJA, kind = 'talk', who = '_47b' },
    { file = '2_2_A_Testing_Time', status = { 2, 2 }, zone = xi.zone.TAHRONGI_CANYON, kind = 'deed',
        who = 'Beat 35 monsters here, any of them, within one day of Vana\'diel. But go back to Moreno-Toeno in the last hour of that day, not earlier and not later',
        play = function(copy, prefix)
            copy:setCharVar(prefix .. 'KillCount', 35)
            copy:setCharVar(prefix .. 'EndTime', VanadielTime() + 10)
        end },
    { file = '8_1_Garden_of_Antiquity', var = 'Status', from = 1, value = 1, zone = xi.zone.ALTAIEU, kind = 'deed',
        who = 'Touch the three crystals around here. Each of them calls three Ru\'aern. Beat them and touch it again, until all three are done',
        play = function(copy)
            copy:setMissionStatus(xi.mission.log_id.COP, 8, xi.mission.status.COP.CID)
            copy:setMissionStatus(xi.mission.log_id.COP, 3, xi.mission.status.COP.RUBIOUS)
        end },
    { file = '8_4_Dawn', var = 'Status', from = 8, value = 8, zone = xi.zone.NORG, kind = 'deed',
        who = 'This story ends together with the quest "Apocalypse Nigh". Ask me about that one', ends = true },
    { file = '17_Awakening', status = { 3, 3 }, zone = xi.zone.NORG, kind = 'deed',
        who = 'This story ends together with the quest "Apocalypse Nigh". Ask me about that one', ends = true },
    { file = 'An_Empty_Vessel', isNew = true, var = 'Option', from = 0, value = 1, zone = xi.zone.AHT_URHGAN_WHITEGATE, kind = 'deed',
        who = 'Waoud asks ten questions. Pick the 2nd answer for the first and the ninth, the 1st for the fifth, and the 3rd for all others' },
    { file = 'A_Little_Knowledge', var = 'Prog', from = 1, value = 1, zone = xi.zone.THE_ELDIEME_NECROPOLIS_S, kind = 'deed',
        who = 'Come back as a Black Mage, Red Mage, Summoner or Blue Mage. Use your strongest ability, like Manafont, and talk to Erlene while it lasts', ends = true },
    { file = 'Dances_with_Luopans', needs = xi.keyItem.LUOPAN, var = 'Prog', from = 0, value = 1, zone = xi.zone.CEIZAK_BATTLEGROUNDS, kind = 'deed',
        who = 'Find a spot where the luopan gives you an uncanny sensation, and rest there until something happens' },
    { file = '2_3_Distant_Beliefs', var = 'Status', from = 1, value = 2, zone = xi.zone.PHOMIUNA_AQUEDUCTS, kind = 'talk', who = 'Wooden_Ladder', at = { -161, -1, 60 } },
    { file = 'RDM_AF2_Enveloped_in_Darkness', key = xi.keyItem.CRAWLER_BLOOD, zone = xi.zone.CRAWLERS_NEST, kind = 'trade', who = 'Treasure_Chest', trade = { { 'chest', 1 } } },
    { file = 'COR_AF1_Equipped_for_All_Occasions', var = 'Stage', value = 1, zone = xi.zone.AHT_URHGAN_WHITEGATE, kind = 'talk', who = 'Ratihb' },
    { file = 'COR_AF3_Against_All_Odds', var = 'Prog', from = 1, value = 2, zone = xi.zone.ARRAPAGO_REEF, kind = 'deed',
        who = 'Board the Cutter in Arrapago Reef and win the fight on the Ashu Talif' },
    { file = 'SMN_I_Can_Hear_a_Rainbow', var = 'Prog', value = 1, kind = 'deed',
        who = 'Carry the Carbuncle\'s Ruby into the fields while the weather is different each time, until it has seen all seven colours' },
}

-- All lines of a file, or none if it is not there
---@param path string
---@return string[]
story.readLines = function(path)
    local list     = {}
    local ok, read = pcall(io.lines, path)
    if ok then
        for line in read do
            table.insert(list, line)
        end
    end

    return list
end

-----------------------------------
-- All quests and missions by their id, for example Mission[0][5]
-----------------------------------

local function index()
    if story.containers then
        return story.containers
    end

    story.containers = {}
    story.byLog      = {}
    -- This is a C++ list. ipairs can not walk it with the LuaJIT for Windows.
    local files = GetContainerFilenamesList()
    for i = 1, #files do
        local file      = files[i]
        local container = utils.prequire(file)
        if
            type(container) == 'table' and
            container.sections and
            (container.missionId or container.questId)
        then
            container.filename = container.filename or file
            story.containers[container.id] = container
            if container.missionId then
                story.byLog[container.areaId] = story.byLog[container.areaId] or {}
                table.insert(story.byLog[container.areaId], container)
            end
        end
    end

    return story.containers
end

story.all = index

story.find = function(id)
    return index()[id]
end

story.quest = function(log, questId)
    return index()[Quest.getVarPrefix(log, questId)]
end

story.mission = function(log, missionId)
    return index()[Mission.getVarPrefix(log, missionId)]
end

-- 'scripts/missions/sandoria/2_3_0_Journey_Abroad' is called Journey Abroad
story.title = function(container)
    local name = string.match(container.filename, '([^/\\]+)$')
    name       = string.gsub(name, '%.lua$', '')
    name       = string.gsub(name, '^[%d_]+', '')
    name       = string.gsub(name, '^[A-Z]+_AF%d_', '')
    name       = string.gsub(name, '^[A-Z]+_LB_', '')
    name       = string.gsub(name, '^[A-Z][A-Z][A-Z]_', '')
    name       = string.gsub(name, '^LB%d+_', '')
    name       = string.gsub(name, '^[%d_]+', '')
    return (string.gsub(name, '_', ' '))
end

-----------------------------------
-- The pretend copy of a player
-----------------------------------

local parts = { 'vars', 'timed', 'locals', 'keys', 'items', 'quests', 'missions', 'current', 'status', 'ranks', 'flags', 'spells', 'jobs', 'skills' }

local function newState()
    local state = {}
    for _, part in ipairs(parts) do
        state[part] = {}
    end

    return state
end

local function copyState(state)
    local copy = {}
    for _, part in ipairs(parts) do
        copy[part] = {}
        for key, value in pairs(state[part]) do
            copy[part][key] = value
        end
    end

    return copy
end

-- What a real player has now, for the parts where going back to 0 is a change
local nowOf =
{
    vars   = 'getCharVar',
    locals = 'getLocalVar',
}

-- What makes two situations the same
local function signature(player, state)
    local words = {}
    for _, part in ipairs(parts) do
        for key, value in pairs(state[part]) do
            local counts = value ~= 0 or part == 'current'
            if not counts and nowOf[part] then
                counts = player[nowOf[part]](player, key) ~= 0
            end

            if key ~= 'battlefieldWin' and key ~= 'newPromy' and counts then
                table.insert(words, string.format('%s.%s=%s', part, key, tostring(value)))
            end
        end
    end

    table.sort(words)
    return table.concat(words, ' ')
end

local shadow    = {}
local mostMerits = 20 -- More than any story asks for
local zoneNotes = {} -- Notes of scripts that go away when somebody leaves the area

-- What the scripts ask of the copy and what they do to it. Whatever is not here only reads from the real player.
local acts =
{
    getCharVar = function(self, name)
        local known = self.state.vars[name]
        if deeds[name] then
            self.deeds[name] = true
        end

        return known or self.real:getCharVar(name)
    end,

    setCharVar = function(self, name, value, expiry)
        self.state.vars[name]  = value or 0
        self.state.timed[name] = expiry and expiry > 0 and true or nil
    end,

    incrementCharVar = function(self, name, value)
        self:setCharVar(name, self:getCharVar(name) + value)
    end,

    setCharVarExpiration = function(self, name)
        self.state.timed[name] = true
    end,

    clearVarsWithPrefix = function(self, prefix)
        table.insert(self.cleared, prefix)
        for name, _ in pairs(self.state.vars) do
            if string.sub(name, 1, #prefix) == prefix then
                self.state.vars[name] = 0
            end
        end
    end,

    getLocalVar = function(self, name)
        if string.find(name, '[ot]Zone$') then
            zoneNotes[name] = true
        end

        return self.state.locals[name] or self.real:getLocalVar(name)
    end,

    setLocalVar = function(self, name, value)
        self.state.locals[name] = value
    end,

    hasKeyItem = function(self, keyItem)
        local known = self.state.keys[keyItem]
        if known ~= nil then
            return known
        end

        local has = self.real:hasKeyItem(keyItem)
        if not has then
            self.lacks.keys[keyItem] = true
        end

        return has
    end,

    addKeyItem = function(self, keyItem)
        self.state.keys[keyItem] = true
        table.insert(self.gains.keys, keyItem)
    end,

    delKeyItem = function(self, keyItem)
        if self:hasKeyItem(keyItem) then
            self.state.keys[keyItem] = false
        end
    end,

    getItemCount = function(self, item)
        return self.state.items[item] or self.real:getItemCount(item)
    end,

    hasItem = function(self, item)
        local has = self.state.items[item] and self.state.items[item] > 0 or self.real:hasItem(item)
        if not has then
            self.lacks.items[item] = true
        end

        return has or self.pretend.items == true
    end,

    findItem = function(self, item)
        return self:hasItem(item) and item or nil
    end,

    addItem = function(self, item)
        local id             = type(item) == 'table' and (item.id or item[1]) or item
        self.state.items[id] = self:getItemCount(id) + 1
        self.gains.items[id] = true
        return true
    end,

    getFreeSlotsCount = function()
        return 30
    end,

    getGil = function()
        return 10000000
    end,

    getRankPoints = function(self)
        return self.pretend.points or self.real:getRankPoints()
    end,

    getQuestStatus = function(self, log, quest)
        local key    = string.format('%d.%d', log, quest)
        local status = self.state.quests[key] or self.real:getQuestStatus(log, quest)
        local goal   = self.pretend.goal
        if
            status == xi.questStatus.QUEST_COMPLETED or
            (goal and goal.log == log and goal.quest == quest)
        then
            return status
        elseif self.pretend.quests and self.pretend.quests[key] then
            return xi.questStatus.QUEST_COMPLETED
        end

        self.lacks.quests[key] = { log = log, quest = quest }
        return status
    end,

    hasCompletedQuest = function(self, log, quest)
        return self:getQuestStatus(log, quest) == xi.questStatus.QUEST_COMPLETED
    end,

    addQuest = function(self, log, quest)
        self.state.quests[string.format('%d.%d', log, quest)] = xi.questStatus.QUEST_ACCEPTED
    end,

    delQuest = function(self, log, quest)
        self.state.quests[string.format('%d.%d', log, quest)] = xi.questStatus.QUEST_AVAILABLE
    end,

    completeQuest = function(self, log, quest)
        self.state.quests[string.format('%d.%d', log, quest)] = xi.questStatus.QUEST_COMPLETED
    end,

    getCurrentMission = function(self, log)
        return self.state.current[log] or self.real:getCurrentMission(log)
    end,

    getMissionStatus = function(self, log, shift)
        local value = self.state.status[string.format('%d.%d', log, shift or -1)]
        if value then
            return value
        elseif shift then
            return self.real:getMissionStatus(log, shift)
        end

        return self.real:getMissionStatus(log)
    end,

    setMissionStatus = function(self, log, value, shift)
        self.state.status[string.format('%d.%d', log, shift or -1)] = value
    end,

    hasCompletedMission = function(self, log, mission)
        local done = self.state.missions[string.format('%d.%d', log, mission)] or self.real:hasCompletedMission(log, mission)
        local goal = self.pretend.goal
        local key  = string.format('%d.%d', log, mission)
        if not done and (not goal or goal.log ~= log or goal.mission ~= mission) then
            self.lacks.missions[key] = { log = log, mission = mission }
            return self.pretend.missions == true
        end

        return done
    end,

    addMission = function(self, log, mission)
        self.state.current[log] = mission
    end,

    delMission = function(self, log)
        self.state.current[log] = log < 3 and xi.mission.id.nation.NONE or 0
        self:setMissionStatus(log, 0)
    end,

    completeMission = function(self, log, mission)
        self.state.missions[string.format('%d.%d', log, mission)] = true
        self.state.current[log] = log < 3 and xi.mission.id.nation.NONE or mission
    end,

    getRank = function(self, nation)
        return self.pretend.rank or self.state.ranks[nation or -1] or (nation and self.real:getRank(nation) or self.real:getRank(self.real:getNation()))
    end,

    needToZone = function(self, value)
        if value ~= nil then
            self.state.flags.needToZone = value
            return
        end

        local known = self.state.flags.needToZone
        if known ~= nil then
            return known
        end

        return self.real:needToZone()
    end,

    hasSpell = function(self, spell)
        return self.state.spells[spell] or self.real:hasSpell(spell)
    end,

    addSpell = function(self, spell)
        self.state.spells[spell] = true
    end,

    hasJob = function(self, job)
        return self.state.jobs[job] or self.real:hasJob(job)
    end,

    unlockJob = function(self, job)
        self.state.jobs[job] = true
    end,

    addLearnedWeaponskill = function(self, skill)
        self.state.skills[skill] = true
    end,

    getLevelCap = function(self)
        return self.state.flags.levelCap or self.pretend.cap or self.real:getLevelCap()
    end,

    setLevelCap = function(self, level)
        self.state.flags.levelCap = level
    end,

    getMainLvl = function(self)
        return self.pretend.level or self.real:getMainLvl()
    end,

    getMainJob = function(self)
        return self.pretend.job or self.real:getMainJob()
    end,

    getFameLevel = function(self, area)
        return self.pretend.fame or self.real:getFameLevel(area)
    end,

    getCharSkillLevel = function(self, skill)
        return self.pretend.skill or self.real:getCharSkillLevel(skill)
    end,

    -- These come with experience at level 75 and above
    getMeritCount = function(self)
        self.merits = true
        return math.max(self.real:getMeritCount(), mostMerits)
    end,

    -- The player has to open the list of key items for that
    seenKeyItem = function(self, keyItem)
        local has  = self:hasKeyItem(keyItem)
        self.looks = has and not (self.real:hasKeyItem(keyItem) and self.real:seenKeyItem(keyItem)) and keyItem or self.looks
        return has
    end,

    canEquipItem = function(self, item, checkLevel)
        return self.pretend.skill ~= nil or self.real:canEquipItem(item, checkLevel)
    end,

    getZoneID = function(self)
        return self.zone
    end,

    getXPos = function(self)
        return self.place or 0
    end,

    getYPos = function(self)
        return self.place or 0
    end,

    getZPos = function(self)
        return self.place or 0
    end,

    checkDistance = function()
        return 0
    end,

    startEvent = function(self, event)
        table.insert(self.events, event)
    end,

    getTrade = function(self)
        return self.trade
    end,

    tradeComplete = function(self)
        self.isTaken = true
    end,
}
acts.confirmTrade          = acts.tradeComplete
acts.getVar                = acts.getCharVar
acts.setVar                = acts.setCharVar
acts.startCutscene         = acts.startEvent
acts.startOptionalCutscene = acts.startEvent
acts.startEventString      = acts.startEvent

local reads = { '^get', '^has', '^is', '^can', '^check', '^find', '^seen' }

local function onlyReads(name)
    for _, pattern in ipairs(reads) do
        if string.match(name, pattern) then
            return true
        end
    end

    return false
end

shadow.__index = function(self, name)
    if acts[name] then
        return acts[name]
    elseif not onlyReads(name) then
        return function()
            return true
        end
    end

    return function(_, ...)
        return self.real[name](self.real, ...)
    end
end

-- Anything else a script may touch: NPCs, monsters, trades
local standIn
standIn = function(name, answers)
    return setmetatable({}, {
        __index = function(_, key)
            if answers and answers[key] then
                return answers[key]
            end

            return function()
                if key == 'getName' then
                    return name
                elseif key == 'getItem' then
                    return standIn('item', { getWeaponskillPoints = function()
                        story.isWorn = true
                        return 9999
                    end })
                elseif string.match(key, '^get') then
                    return 0
                elseif onlyReads(key) then
                    return false
                end

                return standIn(name, answers)
            end
        end,
    })
end

-- What they have or are is taken from the real player, except for what the goal pretends. See story.needs.
local pretended = {}
local lacked    = { keys = {}, items = {}, quests = {}, missions = {} }

local function newShadow(player, state, zone)
    return setmetatable({
        pretend = pretended,
        real    = player,
        state   = state,
        zone    = zone,
        cleared = {},
        deeds   = {},
        events  = {},
        gains   = { keys = {}, items = {} },
        wants   = false, -- What it asks to be traded
        asks    = 0,     -- How many trades it knows
        turn    = 1,     -- Which of them it gets
        spawns  = false, -- Monsters that it calls
        trade   = false,
        place   = false, -- Where it stands, if a script wants to know
        isKill  = false, -- A monster just died
        isTaken = false, -- The trade is used up
        rolls   = false, -- How often it threw dice
        looks   = false, -- The key item somebody has to look at
        merits  = false, -- Whether it asks for merit points
        isUnlucky = false,
        lacks   = lacked,
    }, shadow)
end

-----------------------------------
-- Playing a script. While one runs, the functions that reach into the world are replaced.
-----------------------------------

local now -- The copy that is being played right now

local function asList(items)
    return type(items) == 'table' and items or { items }
end

local function giveKeys(player, keys)
    for _, key in ipairs(asList(keys)) do
        player:addKeyItem(key)
    end

    return true
end

-- { { item, 3 }, item } and item all mean something to trade or to get
local function countItems(items)
    local list = {}
    for key, entry in pairs(asList(items)) do
        if type(entry) == 'table' then
            local item = entry.id or entry.itemId or entry[1]
            if type(item) == 'number' then
                table.insert(list, { item, entry.quantity or entry.qty or entry[2] or 1 })
            end
        elseif type(key) == 'number' then
            table.insert(list, { entry, 1 })
        elseif key == 'gil' then
            table.insert(list, { 'gil', entry })
        end
    end

    return list
end

local function giveItems(player, items)
    for _, entry in ipairs(countItems(items)) do
        if type(entry[1]) == 'number' then
            player.state.items[entry[1]] = player:getItemCount(entry[1]) + entry[2]
            player.gains.items[entry[1]] = true
        end
    end

    return true
end

-- Some take one of several trades. Every try says yes to another one of them.
local function asksFor(_, items)
    now.asks = now.asks + 1
    if now.asks ~= now.turn then
        return false
    end

    now.wants = countItems(items)
    return true
end

local function giveReward(player, reward)
    reward = reward or {}
    giveKeys(player, reward.keyItem or reward.ki or {})
    giveItems(player, reward.item or {})
    if reward.nextMission then
        player:addMission(unpack(reward.nextMission))
    end

    return true
end

local fakes =
{
    giveKeyItem  = giveKeys,
    giveItem     = giveItems,
    giveTempItem = giveItems,
    giveReward   = giveReward,
    tradeHas     = asksFor,
    tradeMatches = asksFor,
    tradeHasOnly = asksFor,

    tradeHasExactly = asksFor,

    tradeSetInList = function(_, list)
        return asksFor(nil, list[1])
    end,

    giveCurrency = function()
        return true
    end,

    popFromQM = function(_, _, mobs)
        now.spawns = asList(mobs)
        return true
    end,

    completeQuest = function(player, log, quest, reward)
        player:completeQuest(log, quest)
        return giveReward(player, reward)
    end,

    completeMission = function(player, log, mission, reward)
        player:completeMission(log, mission)
        if reward and reward.rank then
            player.state.ranks[log] = reward.rank
            player.state.ranks[-1]  = reward.rank
        end

        return giveReward(player, reward)
    end,
}

local function spawn(mob)
    now.spawns = now.spawns or {}
    table.insert(now.spawns, mob)
    return standIn('')
end

local function nothing()
    return 0
end

local readClock = false -- Whether a script looked at the time

local function clock(func)
    return function(...)
        readClock  = true
        local days = now.state.flags.days or 0
        return func(days, ...)
    end
end

-- Dice would make a plan different each time. So the first is high and the second low, and then the other way round.
local function roll(low, high)
    now.rolls   = (now.rolls or 0) + 1
    local isBig = (now.rolls % 2 == 1) ~= (now.isUnlucky == true)
    if not high then
        low, high = 1, low
    end

    return isBig and high or low
end

-- Calls a part of a script with the world held still. Returns its result, or nil when it failed.
local function play(copy, func, ...)
    local npcUtilWas = npcUtil
    local worldWas   = {}
    local world      =
    {
        GetMobByID        = function()
            return standIn('', {
                isDead = function()
                    return now.isKill
                end,
            })
        end,

        GetNPCByID        = function()
            return standIn('')
        end,

        SpawnMob          = spawn,
        DespawnMob        = nothing,
        SetServerVariable = nothing,
        printf            = nothing,
        print             = nothing,
        GetSystemTime     = clock(function(days)
            return worldWas.GetSystemTime() + days * 90000
        end),

        VanadielUniqueDay = clock(function(days)
            return worldWas.VanadielUniqueDay() + days
        end),

        VanadielHour      = clock(function(days)
            return days == 0 and worldWas.VanadielHour() or days % 2 == 1 and 0 or 12
        end),

        math              = setmetatable({ randomInt = roll }, { __index = math }),

        -- Some key items lie in a coffer
        xi                = setmetatable({
            treasure = {
                onTrade = function(player, _, _, _, keyItem)
                    now.wants = { { 'coffer', 1 } }
                    player:addKeyItem(keyItem)
                end,
            },
        }, { __index = xi }),

        npcUtil           = setmetatable(fakes, {
            __index = function()
                return nothing
            end,
        }),
    }

    now = copy
    for name, value in pairs(world) do
        worldWas[name] = _G[name]
        rawset(_G, name, value)
    end

    local ok, result = pcall(func, ...)
    if not ok and story.onError then
        story.onError(result)
    end

    for name, _ in pairs(world) do
        rawset(_G, name, worldWas[name])
    end

    npcUtil = npcUtilWas
    return ok and result or nil, ok
end

-- The answers a scene knows about, read from its own source
local answersOf = setmetatable({}, { __mode = 'k' })
local sources   = {}

local function sourceOf(func)
    local info = debug.getinfo(func, 'S')
    local file = string.gsub(info.source, '^@', '')
    if not sources[file] then
        sources[file] = story.readLines(file)
    end

    return table.concat(sources[file], '\n', math.min(info.linedefined, #sources[file] + 1), math.min(info.lastlinedefined, #sources[file]))
end

local function possibleAnswers(func)
    if not answersOf[func] then
        local list = { 0, 1 }
        for number in string.gmatch(sourceOf(func), 'option%s*[=~<>]=?%s*(%d+)') do
            if
                not utils.contains(tonumber(number), list) and
                tonumber(number) < 1000000
            then
                table.insert(list, tonumber(number))
            end
        end

        answersOf[func] = list
    end

    return answersOf[func]
end

-- Where somebody has to stand, if that matters
local function possiblePlaces(func)
    local list = { false }
    for number in string.gmatch(type(func) == 'function' and sourceOf(func) or '', 'get[XYZ]Pos%(%)%s*[<>=~]+%s*(%-?[%d%.]+)') do
        for add = -1, 1 do
            table.insert(list, tonumber(number) + add)
        end
    end

    return list
end

-- Where somebody has to come from, for a scene on arrival
local function possibleOrigins(func)
    local list = { 0 }
    for name in string.gmatch(sourceOf(func), 'prevZone%s*==%s*xi%.zone%.([%u%d_]+)') do
        table.insert(list, xi.zone[name])
    end

    return list
end

-----------------------------------
-- What can be done in a situation
-----------------------------------

-- The parts of a quest that count right now
local function activeSections(copy, container)
    local list      = {}
    local varCache  = interactionUtil.makeContainerVarCache(copy)
    local checkArgs = container.getCheckArgs and container:getCheckArgs(copy) or {}
    checkArgs[#checkArgs + 1] = varCache[container]
    checkArgs[#checkArgs + 1] = interactionUtil.makeTableCache(function(name)
        return copy:getCharVar(name)
    end)

    for _, section in ipairs(container.sections) do
        if not section.check or play(copy, section.check, copy, unpack(checkArgs)) then
            table.insert(list, section)
        end
    end

    return list
end

local function handlerOf(sections, zone, group, key)
    for _, section in ipairs(sections) do
        local found = section[zone] and section[zone][group] and section[zone][group][key]
        if found then
            return found
        end
    end
end

-- All the ways a scene can go: a choice in the middle, the answer at the end, and where it leaves them
local function possibleEnds(scene, middle, place)
    local ends   = {}
    local places = { place or false }
    for number, other in ipairs(possiblePlaces(scene)) do
        if number > 1 then
            table.insert(places, other)
        end
    end

    for _, spot in ipairs(places) do
        for _, choice in ipairs(type(middle) == 'function' and possibleAnswers(middle) or { false }) do
            for _, option in ipairs(type(scene) == 'function' and possibleAnswers(scene) or { 0 }) do
                table.insert(ends, { choice, option, spot })
            end
        end
    end

    return ends
end

-- The scene that a script starts with its answer, or by itself
local function eventOf(result, step, copy)
    if step.kind == 'enter' and type(result) == 'number' then
        return result
    elseif step.kind == 'enter' and type(result) == 'table' then
        return result[1]
    elseif type(result) == 'table' and result.type == Action.Type.Event then
        return result.id
    elseif type(result) == 'table' and result.type == Action.Type.KeyItem then
        copy:addKeyItem(result.id)
        return nil
    end

    return copy.events[1]
end

-- Runs one thing a player can do, and the scenes that follow from it. Adds what it leads to.
local function tryOnce(player, state, sections, zone, step, func, args, results, turn, place, isUnlucky)
    local before = signature(player, state)
    local copy   = newShadow(player, copyState(state), zone)
    local real   = step.id_ and step.id_ > 0 and GetNPCByID(step.id_) or nil
    local npc    = standIn(step.who or '', {
        getXPos = function()
            return real and real:getXPos() or 0
        end,

        getYPos = function()
            return real and real:getYPos() or 0
        end,

        getZPos = function()
            return real and real:getZPos() or 0
        end,

        getLocalVar = function()
            return state.flags[string.format('fought %s %d', step.who or '', zone)] and later or 0
        end,

        getZoneID = function()
            return zone
        end,

        getID = function()
            return step.id_ or 0
        end,
    })

    story.isWorn = false
    copy.turn      = turn
    copy.isUnlucky = isUnlucky
    copy.place  = place or false
    copy.isKill = step.kind == 'kill'
    copy.trade  = standIn('trade', {
        hasItemQty = function(_, item, count)
            copy.wants = copy.wants or {}
            for _, entry in ipairs(copy.wants) do
                if entry[1] == item then
                    return true
                end
            end

            table.insert(copy.wants, { item, count })
            return true
        end,

        getItemCount = function()
            local count = 0
            for _, entry in ipairs(copy.wants or {}) do
                count = count + entry[2]
            end

            return count
        end,

        getItemQty = function(_, item)
            -- How many is only in the comparison that follows
            local sign, number = string.match(sourceOf(func), 'getItemQty%b()%s*([>=]+)%s*(%d+)')
            local count        = math.max(1, (tonumber(number) or 0) + (sign == '>' and 1 or 0))
            copy.wants         = copy.wants or {}
            table.insert(copy.wants, { item, count })
            return count
        end,
    })

    local function with(kinds)
        local list = {}
        for number, kind in ipairs(kinds) do
            list[number] = kind == 'player' and copy or kind == 'npc' and npc or kind == 'trade' and copy.trade or kind
        end

        return unpack(list)
    end

    local result = type(func) == 'function' and play(copy, func, with(args)) or func
    for name, _ in pairs(copy.deeds) do
        local goal  = deeds[name]
        local after = copyState(state)
        if (after.vars[name] or player:getCharVar(name)) < goal[1] then
            after.vars[name] = goal[1]
            table.insert(results, { step = { kind = 'deed', who = goal[2], var = name, count = goal[1] }, state = after })
        end
    end

    local event = eventOf(result, step, copy)
    local function add(after, option, choice)
        -- A monster that it called has to be beaten before anything else happens here
        if after.spawns and step.who then
            after.state.flags[string.format('fought %s %d', step.who, zone)] = true
        end

        -- Some monsters tell in their own script what their death means
        for _, mobId in ipairs(after.spawns or {}) do
            local mob = GetMobByID(mobId)
            if mob then
                local script = utils.prequire(string.format('scripts/zones/%s/mobs/%s', mob:getZoneName(), mob:getName()))
                if type(script) == 'table' and script.onMobDeath then
                    after.isKill = true
                    play(after, script.onMobDeath, standIn(mob:getName()), after, { isKiller = true, noKiller = false })
                end
            end
        end

        if signature(player, after.state) ~= before then
            -- Some only want to see a thing and give it back
            for _, entry in ipairs(after.wants and not after.isTaken and not copy.isTaken and after.wants or {}) do
                if type(entry[1]) == 'number' then
                    after.state.items[entry[1]] = math.max(after:getItemCount(entry[1]), entry[2])
                end
            end

            local found  = {}
            for key, value in pairs(step) do
                found[key] = value
            end

            found.zone   = zone
            found.event  = event
            found.option = option
            found.isWorn = story.isWorn or nil
            found.update = choice or nil
            found.trade  = after.wants or nil
            found.looks  = copy.looks or nil
            found.merits = copy.merits and 1 + (tonumber(string.match(sourceOf(func), 'getMeritCount%(%) > (%d+)') or '') or 0) or nil
            found.place  = place or nil
            found.spot   = after.place or nil
            found.isLow  = type(result) == 'table' and result.type == Action.Type.Event and result.priority < Action.Priority.Progress or nil
            found.gains  = after.gains.keys
            found.items  = after.gains.items
            found.fights = after.spawns or nil
            table.insert(results, { step = found, state = after.state })
        end
    end

    local scene  = event and handlerOf(sections, zone, 'onEventFinish', event)
    local middle = event and handlerOf(sections, zone, 'onEventUpdate', event)
    if type(scene) ~= 'function' and type(middle) ~= 'function' then
        add(copy)
        return copy
    end

    -- Some things already happen in the middle of a scene
    for _, way in ipairs(possibleEnds(scene, middle, place)) do
        local choice, option, spot = unpack(way)

        local after  = newShadow(player, copyState(copy.state), zone)
        after.wants  = copy.wants
        after.spawns = copy.spawns
        after.trade  = copy.trade
        after.place  = spot
        for id, _ in pairs(copy.gains.items) do
            after.gains.items[id] = true
        end

        for _, key in ipairs(copy.gains.keys) do
            table.insert(after.gains.keys, key)
        end

        if choice then
            play(after, middle, after, event, choice, npc)
        end

        -- One scene can lead right into the next
        local current, answer = event, option
        for _ = 1, 6 do
            local ending = handlerOf(sections, zone, 'onEventFinish', current)
            if type(ending) ~= 'function' then
                break
            end

            after.events = {}
            play(after, ending, after, current, answer, npc)
            current, answer = after.events[1], 1
            if not current then
                break
            end
        end

        add(after, option, choice)
    end

    return copy
end

local function idsOf(func, zone, name)
    local list = {}
    if
        not string.find(sourceOf(func), 'npc%)') and not string.find(sourceOf(func), 'getID') and not string.find(sourceOf(func), 'npc:get')
    then
        return list
    end

    -- Those who can be seen come first, because scenes have their own hidden copy of some people
    local where  = GetZone(zone)
    local hidden = 0
    for number, entity in ipairs(where and where:queryEntitiesByName(name) or {}) do
        if number <= 10 and entity:getStatus() == xi.status.NORMAL then
            table.insert(list, 1 + #list - hidden, entity:getID())
        elseif number <= 10 and entity:getStatus() ~= xi.status.INVISIBLE then
            table.insert(list, entity:getID())
            hidden = hidden + 1
        end
    end

    return list
end

local function try(player, state, sections, zone, step, func, args, results)
    local first = tryOnce(player, state, sections, zone, step, func, args, results, 1)
    for turn = 2, math.min(first.asks, 6) do
        tryOnce(player, state, sections, zone, step, func, args, results, turn)
    end

    if first.rolls then
        tryOnce(player, state, sections, zone, step, func, args, results, 1, nil, true)
    end

    for number, place in ipairs(possiblePlaces(func)) do
        if number > 1 then
            tryOnce(player, state, sections, zone, step, func, args, results, 1, place)
        end
    end
end

-- One of these is often not enough, so it goes on until nothing changes any more
local function tryKills(player, state, sections, zone, name, func, results)
    local ids  = idsOf(func, zone, name)
    local last = state
    local all  = 0
    for _ = 1, mostKills do
        local found = {}
        for _, id in ipairs(#ids > 0 and ids or { 0 }) do
            tryOnce(player, #found > 0 and found[#found].state or last, sections, zone, { kind = 'kill', who = name, id_ = id }, func, { 'npc', 'player', { isKiller = true, noKiller = false } }, found, 1)
        end

        if #found == 0 then
            break
        end

        all               = all + 1
        last              = found[#found].state
        local step        = found[#found].step
        step.count        = all
        results[#results + (all == 1 and 1 or 0)] = { step = step, state = last }
    end
end

local special =
{
    onEventFinish      = true,
    onEventUpdate      = true,
    onZoneIn           = true,
    onZoneOut          = true,
    afterZoneIn        = true,
    onTriggerAreaEnter = true,
    onTriggerAreaLeave = true,
    onFishingCheck     = true,
}

local function tryBattlefields(player, state, sections, zone, handler, results)
    for _, content in ipairs(xi.battlefield.contentsByZone[zone] or {}) do
        local before                 = state.locals.battlefieldWin
        state.locals.newPromy        = 1
        state.locals.battlefieldWin = content.battlefieldId
        local door   = content.entryNpcs and content.entryNpcs[1]
        local copy   = newShadow(player, copyState(state), zone)
        local isOpen = door and play(copy, function()
            return content:checkRequirements(copy, standIn(door), true, #content.tradeItems > 0 and standIn('trade') or nil)
        end)

        local ticket = content.requiredItems and content.requiredItems[1] and countItems({ content.requiredItems[1] }) or false
        if isOpen then
            try(player, state, sections, zone, { kind = 'battlefield', battlefield = content.battlefieldId, who = door }, function(inside)
                inside.wants = ticket
                handler(inside, wonEvent, 0)
            end, { 'player' }, results)
        end

        state.locals.battlefieldWin = before
        state.locals.newPromy       = nil
    end
end

local function tryEntity(player, state, sections, zone, name, handlers, results)
    if type(handlers) == 'function' or handlers.type then
        handlers = { onTrigger = handlers }
    end

    -- Several things can share a name, and only one of them may be the right one
    for _, id in ipairs(type(handlers.onTrigger) == 'function' and idsOf(handlers.onTrigger, zone, name) or {}) do
        try(player, state, sections, zone, { kind = 'talk', who = name, id_ = id }, handlers.onTrigger, { 'player', 'npc' }, results)
    end

    if handlers.onTrigger then
        try(player, state, sections, zone, { kind = 'talk', who = name }, handlers.onTrigger, { 'player', 'npc' }, results)
    end

    if handlers.onTrade then
        try(player, state, sections, zone, { kind = 'trade', who = name }, handlers.onTrade, { 'player', 'npc', 'trade' }, results)
    end

    if handlers.onMobDeath then
        tryKills(player, state, sections, zone, name, handlers.onMobDeath, results)
    end
end

local guards =
{
    [xi.zone.SOUTHERN_SAN_DORIA] = 'Ambrotien',
    [xi.zone.NORTHERN_SAN_DORIA] = 'Grilau',
    [xi.zone.PORT_BASTOK       ] = 'Argus',
    [xi.zone.BASTOK_MINES      ] = 'Rashid',
    [xi.zone.BASTOK_MARKETS    ] = 'Cleades',
    [xi.zone.METALWORKS        ] = 'Malduc',
    [xi.zone.WINDURST_WOODS    ] = 'Rakoh_Buuma',
    [xi.zone.WINDURST_WATERS   ] = 'Mokyokyo',
    [xi.zone.WINDURST_WALLS    ] = 'Zokima-Rokima',
    [xi.zone.PORT_WINDURST     ] = 'Janshura-Rashura',
}

-- Gate guards hand out the missions of a nation from a list. Their part is not in the script of the mission, only what
-- follows from it.
-- Guards only hand out some of them: it takes the rank, the rank points and the missions before
local function isOffered(copy, goal)
    local current = copy:getCurrentMission(goal.log)
    if current ~= xi.mission.id.nation.NONE then
        copy.lacks.missions[string.format('%d.%d', goal.log, current)] = { log = goal.log, mission = current }
        return copy.pretend.missions == true
    end

    local mask = play(copy, xi.mission.getMissionMask, copy)
    return type(mask) == 'number' and not utils.mask.getBit(mask, goal.mission)
end

local function tryGuards(player, state, sections, goal, results)
    if not isOffered(newShadow(player, state, 0), goal) then
        return
    end

    for _, section in ipairs(sections) do
        for zone, entities in pairs(section) do
            for event, scene in pairs(guards[zone] and entities.onEventFinish or {}) do
                for _, option in ipairs(type(scene) == 'function' and possibleAnswers(scene) or {}) do
                    local after = newShadow(player, copyState(state), zone)
                    play(after, scene, after, event, option, standIn(''))
                    if after:getCurrentMission(goal.log) == goal.mission then
                        table.insert(results, { step = { kind = 'accept', who = guards[zone], zone = zone, event = event, option = option }, state = after.state })
                        break
                    end
                end
            end
        end
    end
end

-- One entry of a zone in a section: somebody to talk to, a scene on arrival, a spot to walk over, a battlefield
local function tryEntry(player, state, sections, zone, name, handlers, results)
    if name == 'onEventFinish' and handlers[wonEvent] then
        tryBattlefields(player, state, sections, zone, handlers[wonEvent], results)
    elseif name == 'onZoneIn' then
        local enter = type(handlers) == 'table' and (handlers[1] or handlers[0]) or handlers
        for _, origin in ipairs(possibleOrigins(enter)) do
            try(player, state, sections, zone, { kind = 'enter', from = origin > 0 and origin or nil }, enter, { 'player', origin }, results)
        end
    elseif name == 'afterZoneIn' then
        local enter = type(handlers) == 'table' and handlers[1] or handlers
        try(player, state, sections, zone, { kind = 'enter' }, enter, { 'player' }, results)
    elseif name == 'onTriggerAreaEnter' then
        for area, handler in pairs(handlers) do
            try(player, state, sections, zone, { kind = 'walk', area = area }, handler, { 'player', 'npc' }, results)
        end
    elseif not special[name] then
        tryEntity(player, state, sections, zone, name, handlers, results)
    end
end

-- Whether a step of elsewhere comes now
local function isNow(fact, copy, container, goal)
    if not string.find(container.filename, fact.file, 1, true) then
        return false
    elseif
        goal.quest and
        copy:getQuestStatus(goal.log, goal.quest) ~= (fact.isNew and xi.questStatus.QUEST_AVAILABLE or xi.questStatus.QUEST_ACCEPTED)
    then
        return false
    elseif fact.needs and not copy:hasKeyItem(fact.needs) then
        return false
    elseif fact.status and copy:getMissionStatus(goal.log) ~= fact.status[1] then
        return false
    end

    return not fact.from or copy:getCharVar(string.format('%s%s', container.varPrefix, fact.var)) == fact.from
end

local function tryElsewhere(player, state, fact, container, goal, results)
    local prefix = container.varPrefix
    local after  = newShadow(player, copyState(state), fact.zone or 0)

    -- Also for tests, which can not do everything
    local function apply(someone)
        if fact.key and not someone:hasKeyItem(fact.key) then
            someone:addKeyItem(fact.key)
        end

        if fact.loses then
            someone:delKeyItem(fact.needs)
        end

        if fact.var then
            someone:setCharVar(string.format('%s%s', prefix, fact.var), fact.value)
        end

        if fact.status then
            someone:setMissionStatus(goal.log, fact.status[2])
        end

        if fact.play then
            fact.play(someone, prefix)
        end
    end

    apply(after)
    if fact.ends and goal.mission then
        after:completeMission(goal.log, goal.mission)
    elseif fact.ends then
        after:completeQuest(goal.log, goal.quest)
    end

    if signature(player, after.state) ~= signature(player, state) then
        local step = { kind = fact.kind, who = fact.who, area = fact.area, zone = fact.zone, trade = fact.trade, at = fact.at, apply = apply, ends = fact.ends, gains = after.gains.keys }
        table.insert(results, { step = step, state = after.state })
    end
end

-- Everything that can be done now: { step, state after it }
local function options(player, state, containers, goal)
    local results = {}
    readClock     = false
    for _, container in ipairs(containers) do
        local copy     = newShadow(player, state, 0)
        local sections = activeSections(copy, container)
        for _, section in ipairs(sections) do
            for zone, entities in pairs(section) do
                for name, handlers in pairs(type(zone) == 'number' and entities or {}) do
                    tryEntry(player, state, sections, zone, name, handlers, results)
                end
            end
        end

        for _, fact in ipairs(elsewhere) do
            if isNow(fact, copy, container, goal) then
                tryElsewhere(player, state, fact, container, goal, results)
            end
        end

        if
            goal.mission and
            goal.log < 3 and
            #results == 0 and
            copy:getCurrentMission(goal.log) ~= goal.mission
        then
            tryGuards(player, state, sections, goal, results)
        end

        for _, found in ipairs(results) do
            found.step.id = found.step.id or container.id
        end
    end

    return results
end

-----------------------------------
-- Looking ahead
-----------------------------------

-- Time passes: leaves the area and comes back, or waits until tomorrow
local function wait(player, state)
    local after = copyState(state)
    local kind
    if newShadow(player, state, 0):needToZone() then
        after.flags.needToZone = false
        kind                   = 'zone'
    end

    local mustZone = pretended.goal and pretended.goal.container.varPrefix .. 'mustZone'
    if mustZone and newShadow(player, state, 0):getCharVar(mustZone) ~= 0 then
        after.vars[mustZone] = 0
        kind                 = 'zone'
    end

    for name, _ in pairs(zoneNotes) do
        if newShadow(player, state, 0):getLocalVar(name) ~= 0 then
            after.locals[name] = 0
            kind               = 'zone'
        end
    end

    -- Leaving is quick, so it comes before waiting
    if kind then
        return { step = { kind = kind }, state = after }
    end

    for name, _ in pairs(state.timed) do
        after.vars[name]  = 0
        after.timed[name] = nil
        kind              = 'wait'
    end

    -- A timer of 1 goes away by itself at midnight. All others are the day when it is over.
    local timer = pretended.goal and pretended.goal.container.varPrefix .. 'Timer'
    if timer and newShadow(player, state, 0):getCharVar(timer) == 1 then
        after.vars[timer] = 0
        kind              = 'wait'
    end

    if readClock and (state.flags.days or 0) < 4 then
        after.flags.days = (state.flags.days or 0) + 1
        kind             = 'wait'
    end

    return kind and { step = { kind = kind }, state = after }
end

local function isOver(player, state, goal)
    local copy = newShadow(player, state, 0)
    if goal.quest then
        return copy:hasCompletedQuest(goal.log, goal.quest)
    end

    -- A story that has not begun has a very high number
    local current = copy:getCurrentMission(goal.log)
    return copy:hasCompletedMission(goal.log, goal.mission) or (goal.log >= 3 and current < 1000 and current > goal.mission)
end

local function containersFor(player, state, goal)
    if goal.quest then
        return { goal.container }
    end

    local current = newShadow(player, state, 0):getCurrentMission(goal.log)
    return { story.mission(goal.log, current) or goal.container }
end

-- The steps from here to the end, or nil and how far it got. First it looks for the shortest way. Where many things can be done
-- in any order that takes too long, so then it follows one way as far as it goes.
local function search(player, goal, deep)
    local first = newState()
    local seen  = { [signature(player, first)] = true }
    local open  = { { state = first, depth = 0 } }
    local front = 1
    local count = 0
    local start = os.clock()
    local furthest
    while front <= #open and count < (deep and mostDeep or mostWide) and os.clock() - start < longest do
        local here
        if deep then
            here = table.remove(open)
        else
            here  = open[front]
            front = front + 1
        end

        count = count + 1
        if not furthest or here.depth > furthest.depth then
            furthest = here
        end

        local found = options(player, here.state, containersFor(player, here.state, goal), goal)
        local pause = wait(player, here.state)
        if pause then
            table.insert(found, deep and 1 or #found + 1, pause)
        end

        for _, entry in ipairs(found) do
            local mark = signature(player, entry.state)
            if not seen[mark] then
                seen[mark]   = true
                entry.parent = here
                entry.depth  = here.depth + 1
                if isOver(player, entry.state, goal) then
                    return entry
                end

                table.insert(open, entry)
            end
        end
    end

    return nil, furthest
end

local function trace(entry)
    local steps = {}
    while entry and entry.step do
        table.insert(steps, 1, entry.step)
        entry = entry.parent
    end

    return steps
end

-- What a step is, no matter when it is done
local function nameOf(step)
    return string.format('%s %s %s %s %s %s', step.kind, tostring(step.who), tostring(step.zone), tostring(step.area), tostring(step.event), tostring(step.option))
end

-- Goes through these steps and leaves out those that do not work any more. Returns the steps if that still leads to the end.
local function replay(player, goal, steps, first)
    local state = newState()
    local done  = {}
    for number = first, #steps do
        local found = options(player, state, containersFor(player, state, goal), goal)
        table.insert(found, wait(player, state))
        for _, entry in ipairs(found) do
            if
                nameOf(entry.step) == nameOf(steps[number]) and
                signature(player, entry.state) ~= signature(player, state)
            then
                state = entry.state
                table.insert(done, entry.step)
                break
            end
        end

        if isOver(player, state, goal) then
            return done
        end
    end
end

-- A way that was found in a hurry can begin with something that is no use, and then nobody would ever get anywhere
local function shorten(player, goal, steps)
    local start = os.clock()
    while #steps > 1 and os.clock() - start < longest do
        local shorter = replay(player, goal, steps, 2)
        if not shorter then
            break
        end

        steps = shorter
    end

    return steps
end

local levels = { 1, 10, 20, 30, 40, 50, 55, 60, 65, 70, 75, 76, 81, 86, 91, 96, 99 }

local function opens(player, goal, pretend)
    pretended    = pretend
    pretend.goal = goal
    for part, _ in pairs(lacked) do
        lacked[part] = {}
    end

    local state  = newState()
    local found  = options(player, state, containersFor(player, state, goal), goal)
    return #found > 0
end

-- Whether it starts once other quests are done. Adds those to pretend.quests.
local function opensWithQuests(player, goal, pretend)
    pretend.quests = {}
    for _ = 1, 4 do
        if opens(player, goal, pretend) then
            return true
        end

        local asked = lacked.quests
        for key, quest in pairs(asked) do
            pretend.quests[key] = quest
            if opens(player, goal, pretend) then
                return true
            end

            pretend.quests[key] = nil
        end

        -- It takes more than one of them
        local isNew = false
        for key, quest in pairs(asked) do
            isNew               = true
            pretend.quests[key] = quest
        end

        if not isNew then
            return false
        end
    end

    return false
end

-- What is missing before somebody can even start: { level, job, fame, quests }, or nil when nothing is or nobody knows
---@param player CBaseEntity
---@param goal { log: integer, quest: integer?, mission: integer? }
---@return table? What is missing
---@return table? What story.plan has to pretend to show the way all the same
story.needs = function(player, goal)
    goal.container = goal.quest and story.quest(goal.log, goal.quest) or story.mission(goal.log, goal.mission)
    if not goal.container or opens(player, goal, {}) then
        pretended = {}
        return nil
    end

    -- First with everything, then one thing less at a time
    local found, all
    for _, level in ipairs({ 75, 50, 55, 60, 65, 70, 80, 85, 90, 95, 99 }) do
        for job = 0, 22 do
            all   = { level = level, cap = level, fame = 9, skill = 3000, points = 9999, items = true, missions = true, job = job > 0 and job or nil }
            found = opensWithQuests(player, goal, all)
            if found then
                break
            end
        end

        if found then
            break
        end
    end

    for rank = 1, found and 0 or 10 do
        all   = { level = 75, cap = 75, fame = 9, points = 9999, items = true, missions = true, rank = rank }
        found = opensWithQuests(player, goal, all)
        if found then
            break
        end
    end

    if not found then
        pretended = {}
        return nil
    end

    for _, key in ipairs({ 'job', 'level', 'fame', 'skill', 'cap', 'rank', 'points', 'items', 'missions' }) do
        local before = all[key]
        all[key]     = nil
        if not opens(player, goal, all) then
            all[key] = before
        end
    end

    local function lowest(key, values)
        for _, value in ipairs(all[key] and values or {}) do
            all[key] = value
            if opens(player, goal, all) then
                return value
            end
        end
    end

    local needs = { job = all.job, skill = all.skill, rank = all.rank, points = all.points, cap = all.cap, level = lowest('level', levels), fame = lowest('fame', { 1, 2, 3, 4, 5, 6, 7, 8, 9 }), quests = {} }
    for _, quest in pairs(all.quests) do
        table.insert(needs.quests, quest)
    end

    -- What the last look still asked for
    opens(player, goal, all)
    needs.items    = all.items and lacked.items or {}
    needs.missions = all.missions and lacked.missions or {}

    pretended = {}
    return needs, all
end

---@param player CBaseEntity
---@param goal { log: integer, quest: integer?, mission: integer? }
---@return table? The steps from here to the end
---@return table How far it got when there is no way to the end
story.plan = function(player, goal, pretend)
    goal.container = goal.quest and story.quest(goal.log, goal.quest) or story.mission(goal.log, goal.mission)
    if not goal.container then
        return nil, {}
    end

    pretended            = pretend or {}
    pretended.goal       = goal
    local last, furthest = search(player, goal)
    if not last then
        local deeper
        last, deeper = search(player, goal, true)
        furthest     = deeper and deeper.depth > furthest.depth and deeper or furthest
    end

    local goes  = last or furthest
    local steps = trace(goes)
    if last then
        steps = shorten(player, goal, steps)
    end

    pretended = {}
    return last and steps or nil, steps, goes.state
end

-- Everything of a player that the steps of a plan change, as a text. When it is another one, something has happened.
---@param player CBaseEntity
---@param state table The third result of story.plan
story.mark = function(player, state)
    local words = { player:getMainJob(), player:getMainLvl() }
    for name, _ in pairs(state.vars) do
        table.insert(words, string.format('%s=%d', name, player:getCharVar(name)))
    end

    for name, _ in pairs(state.locals) do
        table.insert(words, string.format('l%s=%d', name, player:getLocalVar(name)))
    end

    for keyItem, _ in pairs(state.keys) do
        table.insert(words, string.format('k%d=%s', keyItem, tostring(player:hasKeyItem(keyItem))))
    end

    for quest, _ in pairs(state.quests) do
        local log, id = string.match(quest, '(%d+)%.(%d+)')
        table.insert(words, string.format('q%s=%d', quest, player:getQuestStatus(tonumber(log), tonumber(id))))
    end

    for log, _ in pairs(state.current) do
        table.insert(words, string.format('m%d=%d', log, player:getCurrentMission(log)))
    end

    for status, _ in pairs(state.status) do
        local log, shift = string.match(status, '(%d+)%.(%-?%d+)')
        shift            = tonumber(shift)
        table.insert(words, string.format('s%s=%d', status, shift < 0 and player:getMissionStatus(tonumber(log)) or player:getMissionStatus(tonumber(log), shift)))
    end

    table.sort(words, function(a, b)
        return tostring(a) < tostring(b)
    end)

    return table.concat(words, ' ')
end

story.isDone = function(player, goal)
    if goal.quest then
        return player:hasCompletedQuest(goal.log, goal.quest)
    end

    -- A story that has not begun has a very high number
    local current = player:getCurrentMission(goal.log)
    return player:hasCompletedMission(goal.log, goal.mission) or (goal.log >= 3 and current < 1000 and current > goal.mission)
end

-- The text of a script
story.text = function(container)
    local lines = story.readLines(container.filename)
    return table.concat(#lines > 0 and lines or story.readLines(string.format('%s.lua', container.filename)), '\n')
end

return story
