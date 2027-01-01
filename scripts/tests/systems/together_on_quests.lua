-- This runs after spawn_handler.lua, which needs North Gustaberg not to be loaded yet. A quest here goes there.
---@diagnostic disable: undefined-field
local ffi = require('ffi')

ffi.cdef [[
    typedef struct {
        uint16_t id : 9;
        uint16_t size : 7;
        uint16_t sync;
        uint8_t  Kind;
        uint8_t  unknown00;
        char     Str[128];
    } ADVENTURER_HELPING_TEST_CHAT;
]]

describe('Adventurers and a player on a quest', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local questSteps = require('scripts/globals/adventurers/quest_steps')
    local gear       = xi.adventurers.gear
    local helping    = xi.adventurers.helping

    local function adventurer()
        local entity = GetPlayerByID(adventurerId)
        assert(entity ~= nil, 'Expected the adventurer to be in the world')
        return entity
    end

    -- Stops early once done returns true
    local function tickFor(seconds, done)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
            player.packets:clear()
            if done and done() then
                return true
            end
        end

        return false
    end

    local function expectWithin(seconds, message, done)
        assert(tickFor(seconds, done), message)
    end

    local function meet(params)
        adventurerId = CreateAdventurer(
            {
                name        = 'Testadventurer',
                race        = xi.race.MITHRA,
                job         = xi.job.WAR,
                secondJob   = xi.job.WAR,
                courage     = 50,
                kindness    = 50,
                curiosity   = 0,
                patience    = 100,
                sociability = 50,
                zone        = params.zone,
                x           = params.x,
                y           = params.y,
                z           = params.z,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')

        player = xi.test.world:spawnPlayer({ zone = params.zone, job = params.job or xi.job.WAR, level = params.level or 1 })
        player:setPos(params.x, params.y, params.z, 0)
        tickFor(3)
        adventurer():setLevel(params.level or 1)

        -- Everything it says is kept here
        heard = {}
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.nextTip = mind.now + 100000
        local say  = AdventurerBody.say
        local tell = AdventurerBody.tell
        stub('AdventurerBody.say', function(id, text)
            table.insert(heard, text)
            say(id, text)
        end)

        stub('AdventurerBody.tell', function(id, listener, text)
            table.insert(heard, text)
            tell(id, listener, text)
        end)
    end

    local function team()
        player.actions:inviteToParty(adventurer())
        expectWithin(8, 'Expected the adventurer to join', function()
            return player:getPartySize() == 2
        end)
    end

    local function inWestRonfaure()
        -- With a healer there is no reason to change jobs
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, job = xi.job.WHM, level = 10 })
    end

    -- Types it like a real client does
    local function chat(message, kind)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_HELPING_TEST_CHAT')
        packet.Kind = kind or 0
        ffi.copy(packet.Str, message)
        player.packets:send(0x0B5, packet, ffi.sizeof(packet))
    end

    local function hears(text)
        return string.find(table.concat(heard, ' '), text, 1, true) ~= nil
    end

    local function expectAnswer(text)
        assert(tickFor(12, function()
            return hears(text)
        end), string.format('Expected "%s", got "%s"', text, table.concat(heard, ' ')))
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 180)
        adventurerId = 0
    end)
    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)
    local function act(name, step, log, questId, steps)
        if step.trade then
            local items = {}
            for _, entry in ipairs(step.trade) do
                table.insert(items, { itemId = entry[1] == 'gil' and 65535 or entry[1], quantity = entry[2] })
            end

            player.actions:tradeNpc(name, items)
        else
            player.entities:gotoAndTrigger(name)
        end

        for _ = 1, 5 do
            tickFor(1)
            if player:isInEvent() then
                player.events:finish(nil, player:getQuestStatus(log, questId) == xi.questStatus.QUEST_AVAILABLE and steps.accept or steps.answer)
            end
        end
    end

    -- Follows the steps like a player who does just what they are told
    local function follow(log, questId, steps)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.WAR, level = 75 })
        for _, area in ipairs({ xi.fameArea.SANDORIA, xi.fameArea.BASTOK, xi.fameArea.WINDURST, xi.fameArea.JEUNO }) do
            player:addFame(area, 700)
        end

        for _, other in ipairs(steps.after or {}) do
            player:completeQuest(other[1], other[2])
        end

        player:addGil(1000)
        for _, step in ipairs(steps.together) do
            for _, entry in ipairs(step.trade or {}) do
                if entry[1] ~= 'gil' and not (steps.given and steps.given[entry[1]]) then
                    player:addItem({ id = entry[1], quantity = entry[2], silent = true })
                end
            end
        end

        local way = { log = log, quest = questId }
        for index, step in ipairs(steps.together) do
            local stop = steps.visit[step.visit]
            if step.later then
                player:gotoZone(xi.zone.WEST_RONFAURE)
            end

            if player:getZoneID() ~= stop[1] then
                player:gotoZone(stop[1])
            end

            tickFor(1)
            if player:isInEvent() then
                player.events:finish()
            end

            assert(not helping.isStepDone(player, way, step), string.format('Expected step %u not to be done yet', index))
            player.entities:moveTo(stop[2])

            -- Some have something else to say first
            for _ = 1, 3 do
                if not helping.isStepDone(player, way, step) then
                    act(stop[2], step, log, questId, steps)
                end
            end

            assert(helping.isStepDone(player, way, step), string.format('Expected step %u to be done', index))
        end

        assert(player:hasCompletedQuest(log, questId), 'Expected the quest to be complete')
    end

    for log, quests in pairs(questSteps) do
        if type(log) == 'number' then
            for questId, steps in pairs(quests) do
                it(string.format('know every step of quest %u of log %u', questId, log), function()
                    heard = {}
                    follow(log, questId, steps)
                end)
            end
        end
    end

    it('do a quest together from start to end', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45, level = 10 })
        team()
        chat('help me with the quest the seamstres', 4)
        expectAnswer('Let us do "The Seamstress"!')
        expectAnswer('First we need 3 Sheepskin')

        player:addItem(xi.item.SHEEPSKIN, 3)
        expectAnswer('Talk to Hanaa Punaa.')
        expectWithin(60, 'Expected it to lead the way', function()
            local npc = adventurer():getZone():queryEntitiesByName('Hanaa_Punaa')[1]
            player:setPos(adventurer():getXPos(), adventurer():getYPos(), adventurer():getZPos(), 0)
            return adventurer():checkDistance(npc) < 8
        end)

        player.entities:gotoAndTrigger('Hanaa_Punaa')
        tickFor(1)
        player.events:finish(nil, 0)
        expectAnswer('Trade 3 Sheepskin to Hanaa Punaa.')

        player.actions:tradeNpc('Hanaa_Punaa', { { itemId = xi.item.SHEEPSKIN, quantity = 3 } })
        tickFor(1)
        player.events:finish()
        expectAnswer('We did it! "The Seamstress" is done.')
        assert(not AdventurerBody.mindOf(adventurerId).notes.quest, 'Expected it to be over')
    end)

    it('give what they have for the quest of a player', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45, level = 10 })
        adventurer():addItem({ id = xi.item.SHEEPSKIN, quantity = 3, silent = true })
        team()
        chat('can we do the seamstress together', 4)
        expectAnswer('and I have some. Here!')
        assert(AdventurerBody.mindOf(adventurerId).trading.count == 3, 'Expected it to offer all three')
    end)

    it('tell why a quest has to wait', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45, level = 10 })
        team()
        chat('help me with the quest lizard skins', 4)
        expectAnswer('You have to finish "The Seamstress" first.')
    end)

    it('ask a player for help with their own quest, and thank them', function()
        -- With a healer there is no reason to change jobs
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, job = xi.job.WHM, level = 10 })
        team()
        tickFor(3)
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.notes.nextPlea = mind.now
        expectWithin(60, string.format('Expected it to ask, got %s', table.concat(heard, ' ')), function()
            return hears('Could you help me?')
        end)

        chat('yes', 4)
        expectAnswer('You would? Thank you!')
        local plan = mind.notes.plan
        assert(plan and plan.mine, 'Expected a plan for itself')

        adventurer():addItem({ id = plan.item, quantity = plan.count, silent = true })
        expectAnswer('I will not forget this!')
        assert(gear.spare(adventurer(), plan.item) >= plan.count, 'Expected it to keep that')
    end)
end)
