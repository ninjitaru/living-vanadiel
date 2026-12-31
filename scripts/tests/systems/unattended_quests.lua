-- This runs after spawn_handler.lua, which needs North Gustaberg not to be loaded yet. A quest here goes there.
describe('Adventurers and quests for gear', function()
    local function nothing()
    end

    local sources    = require('scripts/globals/adventurers/gear_sources')
    local questSteps = require('scripts/globals/adventurers/quest_steps')
    local gear       = xi.adventurers.gear
    local work       = xi.adventurers.work

    ---@type CClientEntityPair
    local player
    local adventurerId

    local function tickFor(seconds)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
            player.packets:clear()
        end
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        adventurerId = 0

        -- Only the quest, nothing of its own
        stub('xi.adventurers.onThink', nothing)
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    -- The way to an item with this quest
    local function findWay(log, questId)
        for itemId, _ in pairs(sources) do
            if AdventurerAtlas.equipment(itemId) then
                for _, quest in ipairs(sources[itemId].quests or {}) do
                    if quest[1] == log and quest[2] == questId then
                        return itemId, quest
                    end
                end
            end
        end
    end

    local function doQuest(log, questId, steps)
        local itemId, quest = findWay(log, questId)
        assert(quest, string.format('Expected quest %u %u to give gear', log, questId))

        player = xi.test.world:spawnPlayer({ zone = steps.visit[1][1] })
        local pos = player:getZone():queryEntitiesByName(steps.visit[1][2])[1]:getPos()
        adventurerId = CreateAdventurer({ name = 'Testadventurer', job = xi.job.WAR, level = 75, zone = steps.visit[1][1], x = pos.x, y = pos.y, z = pos.z })
        tickFor(3)

        local first = GetPlayerByID(adventurerId)
        assert(first, 'Expected it to be there')
        for _, area in ipairs({ xi.fameArea.SANDORIA, xi.fameArea.BASTOK, xi.fameArea.WINDURST, xi.fameArea.JEUNO }) do
            first:addFame(area, 700)
        end

        for _, other in ipairs(steps.after or {}) do
            first:completeQuest(other[1], other[2])
        end

        for index, item in ipairs(quest[8]) do
            first:addItem({ id = item, quantity = quest[9] and quest[9][index] or 1, silent = true })
        end

        -- It is there at once, and the player goes along
        stub('xi.adventurers.travel.go', function(traveller, zone)
            traveller:setPos(0, 0, 0, 0, zone)
            return true
        end)

        local wish = { item = itemId, way = { kind = 'quest', log = log, quest = questId, trades = quest[8], counts = quest[9] or {} } }
        for _ = 1, #steps.visit * 40 do
            local entity = IsAdventurerOnline(adventurerId) and GetPlayerByID(adventurerId) or nil
            if entity then
                local stop = wish.visit and steps.visit[(wish.visit.count - 1) % #steps.visit + 1] or steps.visit[1]
                local npc  = entity:getZone():queryEntitiesByName(stop[2])[1]
                if npc and entity:getZoneID() == stop[1] then
                    entity:setPos(npc:getXPos(), npc:getYPos(), npc:getZPos(), 0)
                end

                local mind   = AdventurerBody.mindOf(adventurerId)
                mind.zone    = entity:getZoneID()
                local result = work.getGear(entity, mind, wish)
                if result ~= 'busy' then
                    return result == 'done', result, quest[3]
                end
            else
                local zone = AdventurerBody.whereIs(adventurerId)
                if player:isInEvent() then
                    player.events:finish()
                end

                if zone ~= player:getZoneID() then
                    player:gotoZone(zone)
                end
            end

            tickFor(1)
        end

        return false, 'never finished', quest[3]
    end

    for log, quests in pairs(questSteps) do
        if type(log) == 'number' then
            for questId, steps in pairs(quests) do
                it(string.format('finish quest %u of log %u', questId, log), function()
                    local isDone, result, title = doQuest(log, questId, steps)
                    assert(isDone, string.format('%s: %s', title, result))
                end)
            end
        end
    end

    it('know when they can not do a quest yet', function()
        player       = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })
        adventurerId = CreateAdventurer({ name = 'Testadventurer', job = xi.job.WAR, level = 40, zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45 })
        tickFor(3)

        local entity       = GetPlayerByID(adventurerId)
        local mind         = AdventurerBody.mindOf(adventurerId)
        local item, quest  = findWay(xi.questLog.SANDORIA, xi.quest.id.sandoria.LIZARD_SKINS)
        local way          = { kind = 'quest', log = quest[1], quest = quest[2], zone = quest[5], fame = 1, trades = quest[8], counts = quest[9] or {} }
        mind.zone          = xi.zone.SOUTHERN_SAN_DORIA
        assert(entity and not work.effortOf(entity, mind, way, item), 'Expected it to need the quest before that')

        entity:completeQuest(xi.questLog.SANDORIA, xi.quest.id.sandoria.THE_SEAMSTRESS)
        assert(work.effortOf(entity, mind, way, item), string.format('Expected it to go for %s', gear.itemName(item)))
    end)
end)
