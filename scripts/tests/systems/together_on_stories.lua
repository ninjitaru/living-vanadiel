-----------------------------------
-- Do the plans of story.lua work? A test player does every step in the real world, then asks for the next one. The planner
-- only tries things on a pretend player, so this is the proof.
--
-- This runs after spawn_handler.lua, which needs North Gustaberg not to be loaded yet.
--
-- A few of each kind run by default. All of them take a few minutes, and print what works and what does not:
--   XI_RUN_BENCHMARKS=1  play everything that guide.lua knows
--   XI_STORIES_ONLY      a part of the title
--   XI_STORIES_PART      which part, from 0, of XI_STORIES_PARTS, to run several at once with a database each
--   XI_STORIES_LOG       the file for the results
-----------------------------------
require('scripts/globals/adventurers/guide')
-----------------------------------
local guide = xi.adventurers.guide
local story = xi.adventurers.story

local mostSteps = 60
local playsAll  = os.getenv('XI_RUN_BENCHMARKS') == '1'
local part      = tonumber(os.getenv('XI_STORIES_PART') or '') or 0
local parts     = tonumber(os.getenv('XI_STORIES_PARTS') or '') or 1
local only      = os.getenv('XI_STORIES_ONLY') or ''
local results   = os.getenv('XI_STORIES_LOG')

-- Missions of every story, a battlefield, one with two fights, jobs, artifact gear, a weapon skill and a level limit
local some = set{
    'Journey Abroad', 'The Shadow Lord', 'A Geological Survey', 'Lost for Words', 'Headstone Pilgrimage', 'Return to Delkfutts Tower', 'The Mothercrystals',
    'Ancient Vows', 'A Knights Test', 'Blade of Darkness', 'The Doorman', 'The Tenshodo Showdown', 'Borghertzs Warring Hands', 'Inheritance', 'In Defiant Challenge',
    'Shattering Stars', 'Apocalypse Nigh',
}

-- Quests that begin in the middle of a mission
local inside =
{
    ['Divine Might'] = function(player)
        player:addMission(xi.mission.log_id.ZILART, xi.mission.id.zilart.ARK_ANGELS)
        player:setMissionStatus(xi.mission.log_id.ZILART, 1)
    end,

    ['Storms of Fate'] = function(player)
        player:addMission(xi.mission.log_id.COP, xi.mission.id.cop.DAWN)
        xi.mission.setVar(player, xi.mission.log_id.COP, xi.mission.id.cop.DAWN, 'Status', 8)
    end,

    ['Shadows of the Departed'] = function(player)
        player:addMission(xi.mission.log_id.ZILART, xi.mission.id.zilart.AWAKENING)
        player:setMissionStatus(xi.mission.log_id.ZILART, 3)
        player:completeQuest(xi.questLog.JEUNO, xi.quest.id.jeuno.STORMS_OF_FATE)
    end,
}

describe('The way through the big stories', function()
    ---@type CClientEntityPair
    local player
    local later  = 0
    local byHand = false

    local playing -- What it is about
    local other   -- The scene that came instead of the right one

    local function goTo(zone)
        -- Scenes on arrival that belong to something else
        for _ = 1, 5 do
            if player:isInEvent() then
                player.events:expect({ finishOption = 0 })
                xi.test.world:tick()
            end

            if player:getZoneID() ~= zone then
                player:gotoZone(zone)
                xi.test.world:tick()
            end
        end
    end

    local function endScenes(step)
        for round = 1, 8 do
            if not player:isInEvent() then
                return
            end

            -- Some scenes are about going through a door
            if round == 1 and step.spot then
                player:setPos(step.spot, player:getYPos(), player:getZPos())
            end

            -- Somebody can have another story to tell first
            local isRight, text = true, nil
            if round == 1 and step.event then
                isRight, text = pcall(player.events.expect, player.events, { eventId = step.event, updates = step.update and { step.update } or nil, finishOption = step.option })
            else
                player.events:expect({ finishOption = 1 })
            end

            if not isRight then
                other = string.match(tostring(text), 'current event is (%d+)') or other
                if player:isInEvent() then
                    player.events:expect({ finishOption = 1 })
                end
            end

            xi.test.world:tick()
        end
    end

    local function kill(mob)
        if not mob:isSpawned() then
            mob:spawn()
            xi.test.world:tick()
        end

        player:claimAndKillMob(mob, { waitForDespawn = true })
    end

    -- Some share their name with one that is hidden
    local function find(step)
        if step.id_ and step.id_ > 0 then
            return step.id_
        end

        for _, thing in ipairs(step.at and player:getZone():queryEntitiesByName(step.who) or {}) do
            if thing:checkDistance(step.at[1], step.at[2], step.at[3]) < 8 then
                return thing:getID()
            end
        end

        local entity = xi.adventurers.travel.findPerson(player:getZone(), step.who)
        return entity and entity:getID() or step.who
    end

    local acts =
    {
        talk = function(step)
            goTo(step.zone)
            if step.looks then
                stub('CBaseEntity.seenKeyItem', function()
                    return true
                end)
            end

            local entity = player.entities:moveTo(find(step))
            if step.place then
                player:setPos(step.place, player:getYPos(), player:getZPos())
            end

            player.actions:trigger(entity)
            endScenes(step)

            -- That one has to be over first, which is a story of its own
            if other then
                for _, container in pairs(story.all()) do
                    local isHere = false
                    for _, section in ipairs(container.sections or {}) do
                        isHere = isHere or section[step.zone] ~= nil and section[step.zone][step.who] ~= nil
                    end

                    if
                        isHere and
                        container.questId and
                        container.varPrefix ~= playing.container.varPrefix
                    then
                        player:completeQuest(container.areaId, container.questId)
                    end
                end
            end

            for _, id in ipairs(step.fights or {}) do
                kill(player.entities:get(id))
            end
        end,

        trade = function(step)
            goTo(step.zone)
            local items = {}
            for _, entry in ipairs(step.trade or {}) do
                if type(entry[1]) == 'string' and entry[1] ~= 'gil' then
                    for _, key in ipairs(step.gains) do
                        player:addKeyItem(key)
                    end

                    return
                end

                table.insert(items, { itemId = entry[1] == 'gil' and xi.item.GIL or entry[1], quantity = entry[2] })
                if entry[1] == 'gil' then
                    player:setGil(1000000)
                elseif player:getItemCount(entry[1]) < entry[2] then
                    player:addItem(entry[1], entry[2])
                end
            end

            player.entities:moveTo(find(step))
            player.actions:tradeNpc(find(step), items)
            endScenes(step)
            for _, id in ipairs(step.fights or {}) do
                kill(player.entities:get(id))
            end
        end,

        kill = function(step)
            goTo(step.zone)
            local id = step.id_ and step.id_ > 0 and step.id_ or nil
            for _, entity in ipairs(id and {} or player:getZone():queryEntitiesByName(step.who)) do
                id = id or entity:isMob() and entity:getID() or nil
            end

            for _ = 1, step.count or 1 do
                kill(player.entities:get(id))
            end
        end,

        enter = function(step)
            local door = step.place and guide.findEntrance(step)
            assert(door or not step.place, 'Expected a way in')
            goTo(door and door.zone or step.from or (step.zone == xi.zone.LOWER_JEUNO and xi.zone.PORT_JEUNO or xi.zone.LOWER_JEUNO))
            endScenes(step)
            if door then
                player:setPos(step.place, 0, step.place, 0, step.zone)
            else
                player:gotoZone(step.zone)
            end

            xi.test.world:tick()
            endScenes(step)
        end,

        walk = function(step)
            goTo(step.zone)
            local spot = guide.findSpot(step.zone, step.area)
            assert(spot, 'No spot')
            player:setPos(spot[1], spot[2] or player:getYPos(), spot[3])
            xi.test.world:tick(xi.tick.TRIGGER_AREAS)
            xi.test.world:tick()
            endScenes(step)
        end,

        battlefield = function(step)
            goTo(step.zone)
            local items = {}
            for _, entry in ipairs(step.trade or {}) do
                player:addItem(entry[1], entry[2])
                table.insert(items, entry[1])
            end

            player.bcnm:enter(step.who, step.battlefield, #items > 0 and items or nil)
            -- Some have a second part after a scene
            pcall(player.bcnm.killMobs, player.bcnm)
            for _ = 1, 20 do
                local battlefield = player:getBattlefield()
                for _, mob in ipairs(battlefield and battlefield:getMobs(true, false) or {}) do
                    if mob:isSpawned() and mob:isAlive() then
                        player:claimAndKillMob(player.entities:get(mob:getID()))
                    end
                end

                later = later + 20
                xi.test.world:skipTime(3)
                if player:isInEvent() then
                    player.events:expect({ finishOption = 0 })
                elseif not player:getBattlefield() then
                    break
                end
            end
        end,

        zone = function()
            player:gotoZone(player:getZoneID() == xi.zone.LOWER_JEUNO and xi.zone.PORT_JEUNO or xi.zone.LOWER_JEUNO)
            xi.test.world:tick()
        end,

        -- What ends by itself does so by the clock of the computer, which goes on as usual
        wait = function()
            later = later + 90000
            xi.test.world:skipVanaDays(1)
            local timer = string.format('%sTimer', playing.container.varPrefix)
            if player:getCharVar(timer) == 1 then
                player:setCharVar(timer, 0)
            end
        end,

        -- Long or unusual things, which are not really done here
        deed = function(step)
            byHand = true
            if step.apply then
                step.apply(player)
            elseif step.var then
                player:setCharVar(step.var, step.count)
            end
        end,
    }
    acts.accept = acts.talk

    local function satisfy(needs)
        if needs.level or needs.job then
            player:changeJob(needs.job or player:getMainJob())
            player:setLevel(needs.level or 75)
        end

        for itemId, _ in pairs(needs.items or {}) do
            if not player:hasItem(itemId) then
                player:addItem(itemId)
            end
        end

        for _, quest in ipairs(needs.quests or {}) do
            player:completeQuest(quest.log, quest.quest)
        end

        for _, mission in pairs(needs.missions or {}) do
            if mission.log ~= 6 then
                local was = player:getCurrentMission(mission.log)
                player:addMission(mission.log, mission.mission)
                player:completeMission(mission.log, mission.mission)
                if was > 0 and was < 1000 then
                    player:addMission(mission.log, was)
                end
            end
        end

        if needs.cap then
            player:setLevelCap(needs.cap)
        end

        if needs.skill then
            for skill = 1, 48 do
                player:setSkillLevel(skill, 3000)
            end
        end

        if needs.points then
            player:setRankPoints(4000)
        end

        if needs.rank then
            player:setRank(needs.rank)
        end
    end

    -- The next steps. Before the first one the player gets what the story asks for.
    local function planFrom(goal, isFirst)
        local steps, far = story.plan(player, goal)
        local needs      = not steps and #far == 0 and isFirst and story.needs(player, goal)
        if needs then
            satisfy(needs)
            steps, far = story.plan(player, goal)
        end

        -- Some weapons are only for some jobs
        for job = 1, needs and needs.skill and 22 or 0 do
            if not steps and #far == 0 then
                needs.job = job
                satisfy(needs)
                steps, far = story.plan(player, goal)
            end
        end

        return steps or #far > 0 and far or nil
    end

    local function inWords(step)
        local item = step.trade and step.trade[1]
        return string.format('%s %s in %s (%s/%s)%s', step.kind, tostring(step.who or step.area or ''), tostring(step.zone), tostring(step.event), tostring(step.option),
            item and string.format(' trade %s x%s', tostring(item[1]), tostring(item[2])) or '')
    end

    -- What the story has written down about the player
    local function notes(goal)
        local values = {}
        for _, name in ipairs({ 'Status', 'Prog', 'Option', 'Timer', 'Wait', 'Stage' }) do
            table.insert(values, string.format('%s %d', name, player:getCharVar(string.format('%s%s', goal.container.varPrefix, name))))
        end

        return table.concat(values, ', ')
    end

    -- Returns whether it got to the end, and how
    local function playThrough(goal)
        playing = goal
        local last
        local trail = {}
        for count = 1, mostSteps do
            local steps = planFrom(goal, count == 1)
            if not steps then
                return false, string.format('no step %u at %s, after %s', count, notes(goal), table.concat(trail, ' > '))
            end

            local step = steps[1]
            last       = inWords(step)

            -- What is written down by hand in story.lua is not always possible here
            other         = nil
            if step.merits then
                player:setMerits(step.merits)
            end

            local isStuck = step.apply and trail[#trail] and string.sub(trail[#trail], 1, #last) == last
            local ok, err = pcall(isStuck and acts.deed or acts[step.kind], step)
            table.insert(trail, string.format('%s%s%s', last, other and string.format(' but was %s', other) or '', goal.mission and string.format(' m%d', player:getCurrentMission(goal.log)) or ''))
            if story.isDone(player, goal) or step.ends then
                return true, string.format('%u steps%s', count, byHand and ', one of them by hand' or '')
            elseif not ok then
                return false, string.format('step %u, %s: %s', count, last, string.sub(tostring(err), 1, 160))
            end
        end

        return false, string.format('goes round at %s, after %s', last, table.concat(trail, ' > ', 1, math.min(#trail, 12)))
    end

    -- Areas that were never visited are not there yet in a test
    local loaded = {}
    local function loadAreas(goal)
        local container = goal.quest and story.quest(goal.log, goal.quest) or story.mission(goal.log, goal.mission)
        for _, section in ipairs(container and container.sections or {}) do
            for zone, _ in pairs(section) do
                if type(zone) == 'number' and not loaded[zone] then
                    loaded[zone] = true
                    player:gotoZone(zone)
                    xi.test.world:tick()
                    for _ = 1, 5 do
                        if player:isInEvent() then
                            player.events:expect({ finishOption = 0 })
                            xi.test.world:tick()
                        end
                    end
                end
            end
        end
    end

    local function prepare(nation)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.LOWER_JEUNO, job = xi.job.WAR, level = 75 })
        player:setNation(nation)
        if nation < 3 then
            player:setRank(10)
        end

        player:setGil(1000000)
        if player:getCurrentMission(nation) ~= 65535 then
            player:delMission(nation, player:getCurrentMission(nation))
        end

        for job = 1, 22 do
            player:unlockJob(job)
        end

        for _, area in pairs(xi.fameArea) do
            player:setFame(area, 700)
        end
    end

    before_each(function()
        later      = 0
        local time = GetSystemTime
        stub('GetSystemTime', function()
            return time() + later
        end)

        -- Weapons that have been used enough
        stub('CItem.getWeaponskillPoints', function()
            return 9999
        end)
    end)

    local function play(entry)
        local goal = entry.goal
        byHand     = false
        prepare(goal.mission and goal.log < 3 and goal.log or 0)
        if goal.mission and goal.log < 3 then
            player:setRank(tonumber(string.sub(entry.number, 1, 1)))
            player:setRankPoints(4000)
            for id = 0, goal.mission - 1 do
                player:addMission(goal.log, id)
                player:completeMission(goal.log, id)
            end
        elseif
            goal.mission and
            (goal.mission > xi.mission.id.cop.THE_RITES_OF_LIFE or goal.log == 3)
        then
            player:addMission(goal.log, goal.mission)
        end

        if inside[entry.title] then
            inside[entry.title](player)
        end

        loadAreas(goal)
        local isOk, works, text = pcall(playThrough, goal)
        xi.test.world:tick()
        return isOk and works, isOk and text or works
    end

    if playsAll then
        it('is the right one', function()
            local lines = {}
            for number, entry in ipairs(guide.all()) do
                if number % parts == part and string.find(entry.title, only, 1, true) then
                    local works, text = play(entry)
                    table.insert(lines, string.format('%s %s %s %s: %s', works and 'DONE' or 'FAIL', entry.goal.log, entry.number or '-', entry.title, text))
                end
            end

            if results then
                io.output(results)
                io.write(table.concat(lines, '\n'), '\n')
                io.close()
            else
                print(table.concat(lines, '\n'))
            end
        end)

        return
    end

    it('is the right one', function()
        local seen = 0
        for _, entry in ipairs(guide.all()) do
            if some[entry.title] then
                local works, text = play(entry)
                assert(works, string.format('%s: %s', entry.title, text))
                seen = seen + 1
            end
        end

        assert(seen >= 17, string.format('Only %u of them are there', seen))
    end)
end)
