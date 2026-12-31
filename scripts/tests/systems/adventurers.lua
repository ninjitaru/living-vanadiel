describe('Adventurers', function()
    ---@type CClientEntityPair
    local player
    local adventurerId

    local start = { x = -126, y = -62, z = 273 }

    local function adventurer()
        local entity = GetPlayerByID(adventurerId)
        assert(entity ~= nil, 'Expected the adventurer to be in the world')
        return entity
    end

    local function tickFor(seconds)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
            player.packets:clear()
        end
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 10)

        adventurerId = CreateAdventurer(
            {
                name = 'Testadventurer',
                race = xi.race.HUME_M,
                job  = xi.job.WAR,
                zone = xi.zone.WEST_RONFAURE,
                x    = start.x,
                y    = start.y,
                z    = start.z,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')

        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        player:setPos(start.x, start.y, start.z, 0)
        tickFor(1)
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    it('arrive when a player is in their zone', function()
        assert(IsAdventurerOnline(adventurerId), 'Expected the adventurer to be online')
        assert(adventurer():getZoneID() == xi.zone.WEST_RONFAURE, 'Expected the adventurer to be in the zone')
    end)

    it('stay away when switched off', function()
        DeleteAdventurer(adventurerId)
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', false)
        adventurerId = CreateAdventurer({ name = 'Testadventurer', zone = xi.zone.WEST_RONFAURE })
        tickFor(1)

        assert(not IsAdventurerOnline(adventurerId), 'Expected the adventurer to stay offline')
    end)

    it('walk about and stay near where they started', function()
        -- Nothing else to do for now
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.errand     = 'explore'
        mind.nextErrand = mind.now + 1000

        local farthest = 0
        for _ = 1, 60 do
            tickFor(1)
            farthest = math.max(farthest, adventurer():checkDistance(start.x, start.y, start.z))
        end

        assert(farthest > 1, string.format('Expected the adventurer to walk, got %.2f yalms', farthest))
        assert(farthest < 60, string.format('Expected the adventurer to stay near, got %.2f yalms', farthest))
    end)

    it('skip cutscenes and carry on', function()
        adventurer():startEvent(1)
        assert(adventurer():isInEvent(), 'Expected a cutscene')
        tickFor(3)
        assert(not adventurer():isInEvent(), 'Expected the cutscene to be over')

        local mind = AdventurerBody.mindOf(adventurerId)
        local now  = mind.now
        tickFor(3)
        assert(mind.now > now, 'Expected it to think again')
    end)

    it('are shown to nearby players', function()
        local seen = false
        for _ = 1, 150 do
            xi.test.world:tick()
            for _, packet in pairs(player.packets:getIncoming()) do
                if packet.type == 0x00D then
                    local id = packet.data[4] + packet.data[5] * 0x100 + packet.data[6] * 0x10000 + packet.data[7] * 0x1000000
                    seen     = seen or id == adventurerId
                end
            end

            player.packets:clear()
        end

        assert(seen, 'Expected the player to be sent the adventurer')
    end)

    it('accept a party invite after a pause', function()
        player.actions:inviteToParty(adventurer())
        tickFor(1)
        assert(player:getPartySize() == 1, 'Expected no answer yet')

        tickFor(4)
        assert(player:getPartySize() == 2, 'Expected the adventurer to join')
        assert(adventurer():getPartyLeader():getID() == player:getID(), 'Expected the player to lead')
    end)

    it('leave after the last player does, and come back', function()
        player:gotoZone(xi.zone.EAST_RONFAURE)
        tickFor(5)
        assert(IsAdventurerOnline(adventurerId), 'Expected the adventurer to stay for a while')

        tickFor(10)
        assert(not IsAdventurerOnline(adventurerId), 'Expected the adventurer to log out')
        assert(GetPlayerByID(adventurerId) == nil, 'Expected the adventurer to be gone')

        player:gotoZone(xi.zone.WEST_RONFAURE)
        xi.test.world:skipTime(60)
        tickFor(2)
        assert(IsAdventurerOnline(adventurerId), 'Expected the adventurer to return')
    end)

    it('report how much server time they use', function()
        tickFor(310)

        local reported = false
        for _, line in pairs(xi.test.world:getLogs()) do
            reported = reported or string.find(line, 'Adventurers used %d+ us per zone tick') ~= nil
        end

        assert(reported, 'Expected a report in the server log')
    end)

    it('can be added and deleted with GM commands', function()
        local add    = require('scripts/commands/addadventurer').onTrigger
        local delete = require('scripts/commands/deladventurer').onTrigger

        add(player, 'Commandtest')
        tickFor(1)
        local added = GetPlayerByName('Commandtest')
        assert(added ~= nil, 'Expected the new adventurer to arrive')
        assert(added:checkDistance(player) < 5, 'Expected the adventurer to start at the player')

        local addedId = added:getID()
        delete(player, player:getName())
        delete(player, 'Commandtest')
        tickFor(1)
        assert(GetPlayerByID(addedId) == nil, 'Expected the adventurer to be deleted')
        assert(GetPlayerByID(player:getID()) ~= nil, 'Expected the player to be left alone')
    end)

    it('refuse a bad or used name', function()
        assert(CreateAdventurer({ name = 'Bad Name', zone = xi.zone.WEST_RONFAURE }) == 0, 'Expected the name to be refused')
        assert(CreateAdventurer({ name = 'Testadventurer', zone = xi.zone.WEST_RONFAURE }) == 0, 'Expected the used name to be refused')
    end)
end)
