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
    } ADVENTURER_TEST_CHAT;
]]

local partyChat = 4

describe('Adventurers listen and talk', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local gear   = xi.adventurers.gear
    local travel = xi.adventurers.travel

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
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273 })
    end

    -- Types it like a real client does
    local function chat(message, kind)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_TEST_CHAT')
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
    end)

    it('explain the way to a place', function()
        inWestRonfaure()
        chat('how do i get to Valkurm Dunes?')
        expectAnswer('walk through La Theine Plateau to Valkurm Dunes')
    end)

    it('answer in party chat too, in short lines', function()
        inWestRonfaure()
        team()
        chat('what is the way to Windurst?', partyChat)
        expectAnswer('Windurst')
        tickFor(10)
        for _, line in ipairs(heard) do
            assert(#line <= 110, string.format('Expected short lines, got "%s"', line))
        end
    end)

    it('explain a way to travel', function()
        inWestRonfaure()
        chat('how do airships work')
        expectAnswer('airship pass')
    end)

    it('stay quiet when it is not about them', function()
        inWestRonfaure()
        chat('nice weather today')
        tickFor(8)
        assert(#heard == 0, string.format('Expected no answer, got "%s"', heard[1] or ''))
    end)

    it('bring the player next to a zone that is far away', function()
        inWestRonfaure()
        team()
        chat('how do i get to Garlaige Citadel?', partyChat)
        expectAnswer('Say "yes"')
        chat('yes', partyChat)
        expectWithin(10, 'Expected to be moved', function()
            return player:getZoneID() == xi.zone.SAUROMUGUE_CHAMPAIGN
        end)

        -- Close to the way in, but not inside
        local closest = 1000
        for _, exit in ipairs(AdventurerAtlas.exits(xi.zone.SAUROMUGUE_CHAMPAIGN)) do
            if exit.to == xi.zone.GARLAIGE_CITADEL then
                closest = math.min(closest, player:checkDistance(exit.start[1], exit.start[2], exit.start[3]))
            end
        end

        assert(closest < 15, string.format('Expected to be next to the zone line, got %.1f yalms', closest))

        expectWithin(30, 'Expected it to come along', function()
            local entity = GetPlayerByID(adventurerId)
            return entity and entity:getZoneID() == xi.zone.SAUROMUGUE_CHAMPAIGN
        end)

        tickFor(3)
        assert(player:getPartySize() == 2, 'Expected the party to stay together')
        assert(#adventurer():getParty() == 2, 'Expected it to know its party')
    end)

    it('do not offer a shortcut to a zone nearby', function()
        inWestRonfaure()
        chat('how do i get to La Theine Plateau?')
        expectAnswer('La Theine Plateau')
        tickFor(6)
        assert(not hears('Say "yes"'), 'Expected no shortcut')
    end)

    it('do not move anyone who says no', function()
        inWestRonfaure()
        chat('how do i get to Garlaige Citadel?')
        expectAnswer('Say "yes"')
        chat('no thanks')
        tickFor(3)
        chat('yes')
        tickFor(5)
        assert(player:getZoneID() == xi.zone.WEST_RONFAURE, 'Expected to stay')
    end)

    it('give away gear that is better than what the player wears', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 10 })
        team()
        adventurer():addItem({ id = xi.item.SCALE_MAIL, silent = true })
        adventurer():addItem({ id = xi.item.BRONZE_HARNESS, silent = true })
        expectWithin(20, 'Expected it to wear the better one', function()
            return adventurer():getEquipID(xi.slot.BODY) == xi.item.SCALE_MAIL
        end)

        AdventurerBody.mindOf(adventurerId).nextTip = 0
        expectAnswer('Bronze Harness')
        chat('yes please', partyChat)

        expectWithin(20, 'Expected to get the harness', function()
            player.actions:tradeAccept()
            tickFor(1.2)
            player.actions:tradeMake()
            return player:hasItem(xi.item.BRONZE_HARNESS)
        end)

        assert(not adventurer():hasItem(xi.item.BRONZE_HARNESS), 'Expected it to be gone')
    end)

    it('tell where gear comes from and farm it together', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 15, job = xi.job.WHM })
        team()
        chat('where can i get an ascetics ring?', partyChat)
        expectAnswer('Rock Eater')
        expectAnswer('Say "yes"')
        chat('yes', partyChat)
        expectAnswer('We are after Rock Eater')
        expectAnswer('Ranperre')

        -- Go there: it follows and finds one
        player:gotoZone(xi.zone.KING_RANPERRES_TOMB)
        expectWithin(30, 'Expected it to come along', function()
            local entity = GetPlayerByID(adventurerId)
            return entity and entity:getZoneID() == xi.zone.KING_RANPERRES_TOMB
        end)

        expectAnswer('I see one')
        assert(AdventurerBody.mindOf(adventurerId).notes.plan, 'Expected it to remember the plan')

        -- Once the player has it, they are done. It may be in the middle of a fight.
        player:addItem({ id = gear.findItem('ascetics ring'), silent = true })
        expectWithin(120, 'Expected it to see the ring', function()
            return hears('There it is')
        end)

        assert(not AdventurerBody.mindOf(adventurerId).notes.plan, 'Expected the plan to be done')
    end)

    it('advise on gear when asked', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 10 })
        chat('what gear should i upgrade?')
        expectAnswer('For your level I would look for')
        expectAnswer(gear.itemName(gear.wishes(player)[1].item))
    end)

    it('know every zone by name', function()
        for _, name in ipairs({ 'Jeuno', 'Bastok', 'crawlers nest', 'whitegate' }) do
            assert(travel.findZone(string.format('how do i get to %s', name)), string.format('Expected to know %s', name))
        end
    end)
end)
