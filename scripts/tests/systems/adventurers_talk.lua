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

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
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

    it('stay quiet when another player may be meant', function()
        inWestRonfaure()
        local other = xi.test.world:spawnPlayer({ zone = player:getZoneID(), job = xi.job.WAR, level = 10 })
        other:setPos(player:getXPos(), player:getYPos(), player:getZPos(), 0)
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
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 10, job = xi.job.RDM })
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
        expectAnswer('We\'re after Rock Eater')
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
        expectAnswer('For your level I\'d look for')
        expectAnswer(gear.itemName(gear.wishes(player)[1].item))
    end)

    it('understand a question with spelling mistakes', function()
        inWestRonfaure()
        chat('how do i get to valkrum dunse?')
        expectAnswer('to Valkurm Dunes')
    end)

    it('ask again when they are not sure, and take yes for an answer', function()
        inWestRonfaure()
        chat('where can i find cats bagnaks')
        expectAnswer('Do you mean Baghnakhs')
        heard = {}
        chat('yea')
        expectAnswer('Baghnakhs?')
    end)

    it('advise on quests', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 20 })
        chat('do you know any qeust for me?')
        expectAnswer('quest')
        heard = {}
        chat('how do i do the seamstres quest?')
        expectAnswer('The Seamstress')
        expectAnswer('You get')
    end)

    it('advise on gear with spelling mistakes', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 10 })
        chat('what geer shoud i upgarde?')
        expectAnswer('For your level I\'d look for')
    end)

    it('teach a craft', function()
        inWestRonfaure()
        chat('can you teach me woodwrking?')
        expectAnswer('At Woodworking 0, make')
        expectAnswer('Say "yes"')
    end)

    it('say what is missing instead of sending someone to a locked door', function()
        inWestRonfaure()
        chat('how do i get to the sacrificial chamber?')
        expectAnswer('You can\'t get into Sacrificial Chamber yet. You need an Uggalepih Key')
        assert(not hears('Say "yes"'), 'Expected no shortcut to a place they can not enter')
    end)

    it('make something from what a player hands over', function()
        inWestRonfaure()
        adventurer():setSkillRank(xi.skill.WOODWORKING, 2)
        adventurer():setSkillLevel(xi.skill.WOODWORKING, 300)
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 0)
        adventurer():addItem({ id = xi.item.WIND_CRYSTAL, quantity = 3, silent = true })
        chat('can you make me an ash lumbr?')
        expectAnswer('I can make that')
        expectAnswer('Trade me these')

        player:addItem(xi.item.ASH_LOG)
        local pos = adventurer():getPos()
        player:setPos(pos.x, pos.y, pos.z, 0)
        player.actions:tradeRequest(adventurer())
        tickFor(3)
        player.actions:tradeOffer(1, player:getItemInvSlot(xi.item.ASH_LOG, 1), xi.item.ASH_LOG, 1)
        tickFor(1.2)
        player.actions:tradeMake()
        expectAnswer('That\'s everything')
        assert(not player:hasItem(xi.item.ASH_LOG), 'Expected it to have the log')

        expectWithin(120, 'Expected the lumber', function()
            player.actions:tradeAccept()
            tickFor(1.2)
            player.actions:tradeMake()
            return player:hasItem(xi.item.PIECE_OF_ASH_LUMBER)
        end)
    end)

    it('hand it over from the edge of its reach too', function()
        inWestRonfaure()
        adventurer():setSkillRank(xi.skill.WOODWORKING, 2)
        adventurer():setSkillLevel(xi.skill.WOODWORKING, 300)
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 0)
        adventurer():addItem({ id = xi.item.WIND_CRYSTAL, quantity = 3, silent = true })
        chat('can you make me an ash lumbr?')
        expectAnswer('I can make that')
        expectAnswer('Trade me these')

        player:addItem(xi.item.ASH_LOG)
        local pos = adventurer():getPos()
        player:setPos(pos.x, pos.y, pos.z, 0)
        player.actions:tradeRequest(adventurer())
        tickFor(3)
        player.actions:tradeOffer(1, player:getItemInvSlot(xi.item.ASH_LOG, 1), xi.item.ASH_LOG, 1)
        tickFor(1.2)
        player.actions:tradeMake()
        expectAnswer('That\'s everything')
        assert(not player:hasItem(xi.item.ASH_LOG), 'Expected it to have the log')

        player:setPos(pos.x + 5.1, pos.y, pos.z, 0)
        expectWithin(40, 'Expected the lumber', function()
            player.actions:tradeAccept()
            tickFor(1.2)
            player.actions:tradeMake()
            return player:hasItem(xi.item.PIECE_OF_ASH_LUMBER)
        end)
    end)

    it('become a friend who comes when called', function()
        inWestRonfaure()
        chat('do you want to be my freind?')
        expectAnswer('Friends it is')
        assert(AdventurerBody.bond(adventurerId, player:getID()).isFriend, 'Expected it to remember')

        -- Far away, and nobody is with it
        player:gotoZone(xi.zone.SOUTH_GUSTABERG)
        tickFor(3)
        local friends = AdventurerBody.friendsOf(player:getID())
        assert(#friends == 1 and friends[1].name == 'Testadventurer', 'Expected it on the friend list')
        xi.adventurers.onHearFar(adventurerId, player, 'come join me plz')
        expectWithin(20, 'Expected it to join from far away', function()
            return IsAdventurerOnline(adventurerId) and
                adventurer():getZoneID() == xi.zone.SOUTH_GUSTABERG and
                player:getPartySize() == 2
        end)
    end)

    it('do not come when a stranger calls from far away', function()
        inWestRonfaure()
        player:gotoZone(xi.zone.SOUTH_GUSTABERG)
        tickFor(3)
        xi.adventurers.onHearFar(adventurerId, player, 'come')
        tickFor(10)
        assert(player:getPartySize() <= 1, 'Expected nobody to come')
    end)

    it('know every zone by name', function()
        for _, name in ipairs({ 'Jeuno', 'Bastok', 'crawlers nest', 'whitegate' }) do
            assert(travel.findZone(string.format('how do i get to %s', name)), string.format('Expected to know %s', name))
        end
    end)
end)
