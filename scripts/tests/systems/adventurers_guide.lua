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

describe('Adventurers and the big stories', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local ai      = xi.adventurers.ai
    local guide   = xi.adventurers.guide
    local story   = xi.adventurers.story

    local function adventurer()
        local entity = GetPlayerByID(adventurerId)
        assert(entity ~= nil, 'Expected the adventurer to be in the world')
        return entity
    end

    -- The world clock does not run along with skipped time, so that is done here
    local later = 0
    local function skip(seconds)
        later = later + seconds
        xi.test.world:skipTime(seconds)
    end

    -- Stops early once done returns true
    local function tickFor(seconds, done)
        for _ = 1, math.ceil(seconds / 0.4) do
            later = later + 0.4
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
        for _ = 1, 3 do
            tickFor(1)
            if player:isInEvent() then
                player.events:expect({ finishOption = 0 })
            end
        end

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
        expectWithin(20, string.format('Expected the adventurer to join: event %s, away %s, zone %s/%s', tostring(player:isInEvent()), tostring(player:checkDistance(adventurer())), tostring(adventurer():getZoneID()), tostring(player:getZoneID())), function()
            if player:isInEvent() then
                player.events:expect({ finishOption = 0 })
            end

            return player:getPartySize() == 2
        end)
    end

    -- Types it like a real client does
    local function chat(message, kind)
        skip(2)
        local packet = ffi.new('ADVENTURER_TEST_CHAT')
        packet.Kind = kind or 0
        ffi.copy(packet.Str, message)
        player.packets:send(0x0B5, packet, ffi.sizeof(packet))
    end

    local function hears(text)
        return string.find(table.concat(heard, ' '), text, 1, true) ~= nil
    end

    local function expectAnswer(text, seconds)
        assert(tickFor(seconds or 12, function()
            return hears(text)
        end), string.format('Expected "%s", got "%s"', text, table.concat(heard, ' ')))
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 180)
        adventurerId = 0
        later        = 0
        local time   = GetSystemTime
        stub('GetSystemTime', function()
            return time() + math.floor(later)
        end)

        ai.forget()
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    local function completeMissions(log, last)
        for id = 0, last do
            player:addMission(log, id)
            player:completeMission(log, id)
        end
    end

    local function inNorthernSandoria(level)
        meet({ zone = xi.zone.NORTHERN_SAN_DORIA, x = -230, y = 7, z = 50, level = level })
        player:setNation(xi.nation.SANDORIA)
    end

    it('understand which one somebody means', function()
        inNorthernSandoria(75)
        for text, title in pairs(
        {
            ['what is my next mission?']      = 'Smash the Orcish Scouts',
            ['how do i do mission 1-3']       = 'Save the Children',
            ['help me with misson 2-3']       = 'Journey Abroad',
            ['save the childern']             = 'Save the Children',
            ['how do i rank up']              = 'Smash the Orcish Scouts',
            ['how do i unlock paladin?']      = 'A Knights Test',
            ['i want to become a dark night'] = 'Blade of Darkness',
            ['how can i unlock sumoner']      = 'I Can Hear a Rainbow',
            ['how to unlock sam']             = 'Forge Your Destiny',
            ['where is my artifact gear']     = 'The Doorman',
            ['zilart mission']                = 'The New Frontier',
            ['promathia mission 1-3']         = 'The Mothercrystals',
        }) do
            local entry = guide.find(player, text)
            assert(entry and entry.title == title, string.format('"%s" should be "%s", but is "%s"', text, title, entry and entry.title or 'nothing'))
        end
    end)

    it('do not hear one in small talk', function()
        inNorthernSandoria(75)
        for _, text in ipairs({ 'hello there', 'how are you', 'nice weather today', 'want to party?', 'thank you', 'where is jeuno' }) do
            local entry = guide.find(player, text)
            assert(entry == nil, string.format('"%s" should not be about "%s"', text, entry and entry.title or ''))
        end
    end)

    it('say what is missing', function()
        inNorthernSandoria(10)
        chat('how do i unlock paladin?')
        expectAnswer('be level 30')
    end)

    it('say what comes first', function()
        inNorthernSandoria(75)
        chat('how do i do mission 2-3')
        expectAnswer('First you have to')
    end)

    it('tell when a story begins in the middle of another, or after the end of this world', function()
        player     = xi.test.world:spawnPlayer({ zone = xi.zone.LOWER_JEUNO, level = 75 })
        local text = guide.describeNeeds(player, {}, { log = xi.questLog.JEUNO, quest = xi.quest.id.jeuno.STORMS_OF_FATE })
        assert(string.find(text, 'in the middle of "Dawn"', 1, true), text)
        xi.test.world:setSetting('main.MAX_LEVEL', 75)
        text = guide.describeNeeds(player, {}, { log = xi.questLog.JEUNO, quest = xi.quest.id.jeuno.BEYOND_INFINITY })
        assert(string.find(text, 'above level 95', 1, true), text)
    end)

    it('know which of many ways in is the right one', function()
        local door = guide.findEntrance({ zone = xi.zone.PSOXJA, from = xi.zone.BEAUCEDINE_GLACIER, place = -300 })
        assert(door and door.zone == xi.zone.BEAUCEDINE_GLACIER, 'Expected a way from Beaucedine Glacier')
        assert(guide.findEntrance({ zone = xi.zone.PSOXJA, from = xi.zone.BEAUCEDINE_GLACIER, place = 12345 }) == nil, 'Expected no way to a place that is not there')
    end)

    it('see that something is over, and what has to be looked at', function()
        -- Halfway through, waiting for midnight. That ends by setting something back to nothing.
        player     = xi.test.world:spawnPlayer({ zone = xi.zone.LOWER_JEUNO, level = 75 })
        local dawn = { log = xi.mission.log_id.COP, mission = xi.mission.id.cop.DAWN }
        player:addMission(dawn.log, dawn.mission)
        for name, value in pairs({ Status = 4, Option = 31, Timer = 1 }) do
            xi.mission.setVar(player, dawn.log, dawn.mission, name, value)
        end

        local steps = story.plan(player, dawn)
        assert(steps and steps[1].kind == 'wait', 'Expected to wait first and go on then')

        local text = guide.describeStep({ kind = 'talk', who = 'Laila', zone = xi.zone.UPPER_JEUNO, event = 10133, looks = xi.keyItem.THE_ESSENCE_OF_DANCE })
        assert(string.find(text, 'list of key items', 1, true), text)
        text = guide.describeStep({ kind = 'trade', who = 'Nomad_Moogle', zone = xi.zone.RULUDE_GARDENS, trade = { { xi.item.KINDREDS_SEAL, 5 } }, merits = 3 })
        assert(string.find(text, '3 merit points', 1, true), text)
    end)

    it('lead somebody through a mission from the first word to the reward', function()
        inNorthernSandoria(10)
        player:setRank(1)
        team()
        chat('what is my next mission?', partyChat)
        expectAnswer('Shall we do it together?')
        chat('yes', partyChat)
        expectAnswer('Let us do "Smash the Orcish Scouts"!')

        -- It needs an item first
        expectAnswer('Orcish Axe')
        player:addItem(xi.item.ORCISH_AXE)

        -- Then it goes ahead to the guard
        local guard = xi.adventurers.travel.findPerson(player:getZone(), 'Grilau')
        player:setPos(guard:getXPos() + 12, guard:getYPos(), guard:getZPos(), 0)
        expectWithin(40, string.format('Expected it to lead the way to the guard, but it said "%s"', table.concat(heard, ' ')), function()
            return adventurer():checkDistance(guard) < 6
        end)

        local plan = story.plan(player, { log = 0, mission = 0 })
        while plan and #plan > 0 do
            if plan[1].kind == 'trade' then
                player.actions:tradeNpc('Grilau', { xi.item.ORCISH_AXE })
            else
                player.entities:gotoAndTrigger('Grilau')
            end

            player.events:expect({ finishOption = plan[1].option })
            tickFor(2)
            plan = not story.isDone(player, { log = 0, mission = 0 }) and story.plan(player, { log = 0, mission = 0 })
        end

        player.assert:hasCompletedMission(xi.mission.log_id.SANDORIA, xi.mission.id.sandoria.SMASH_THE_ORCISH_SCOUTS)
        expectAnswer('We did it! "Smash the Orcish Scouts" is done.')
    end)

    it('go on with it when they meet again', function()
        inNorthernSandoria(75)
        completeMissions(0, 1)
        player:setRank(1)
        AdventurerBody.remember(adventurerId, player:getID(), 'open', 'Save the Children')
        team()
        chat('let us continue where we left off', partyChat)
        expectAnswer('We were in the middle of "Save the Children".')
        expectAnswer('Let us do "Save the Children"!')
    end)

    it('fight in a battlefield, and come out again', function()
        meet({ zone = xi.zone.GHELSBA_OUTPOST, x = -162, y = -11, z = 78, level = 30 })
        player:setNation(xi.nation.SANDORIA)
        completeMissions(0, 1)
        player:addMission(0, xi.mission.id.sandoria.SAVE_THE_CHILDREN)
        player:setMissionStatus(0, 2)
        team()
        player.bcnm:enter('Hut_Door', xi.battlefield.id.SAVE_THE_CHILDREN)
        expectWithin(20, string.format('Expected it to come in too, but it said "%s"', table.concat(heard, ' ')), function()
            return adventurer():getBattlefield() ~= nil
        end)

        local mobs = player:getBattlefield():getMobs(true, true)
        assert(#mobs > 0, 'Expected monsters')
        player.entities:moveTo(mobs[1]:getID())
        player:setUnkillable(true)
        player:updateClaim(mobs[1])
        mobs[1]:updateEnmity(player)
        expectWithin(60, string.format('Expected it to fight, but it said "%s"', table.concat(heard, ' ')), function()
            return adventurer():isEngaged()
        end)

        player.bcnm:killMobs()
        player.bcnm:expectWin()
        expectWithin(20, 'Expected it to come out', function()
            return adventurer():getBattlefield() == nil
        end)
    end)

    it('bring up the mission by themselves, once', function()
        inNorthernSandoria(10)
        player:setRank(1)
        team()
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.notes.tips = 2
        mind.nextTip    = 0
        expectAnswer('Smash the Orcish Scouts')

        heard            = {}
        mind.notes.offer = nil
        mind.nextTip     = 0
        tickFor(6)
        assert(not hears('Smash the Orcish Scouts'), 'Expected it to bring that up only once')
    end)

    -- Only the fight matters here, not how far the player is in the story
    local function enterAnyway(door, battlefieldId)
        local content = xi.battlefield.contents[battlefieldId]
        content.checkRequirements = function()
            return true
        end

        player.bcnm:enter(door, battlefieldId)
        expectWithin(20, 'Expected it to come in too', function()
            return adventurer():getBattlefield() ~= nil
        end)

        content.checkRequirements = nil
    end

    it('leave alone what can not be hurt, and tell the player', function()
        meet({ zone = xi.zone.THE_CELESTIAL_NEXUS, x = -653, y = -2, z = -610, level = 75 })
        team()
        enterAnyway('_513', xi.battlefield.id.CELESTIAL_NEXUS)
        local boss = player:getBattlefield():getMobs(true, true)[1]
        player:setUnkillable(true)
        adventurer():setUnkillable(true)
        player.entities:moveTo(boss:getID())
        player.actions:engage(boss)
        expectAnswer('We can not hurt Ealdnarche yet. Take down Exoplates first!', 60)
        expectWithin(20, 'Expected it to go for the other one', function()
            return adventurer():isEngaged() and adventurer():getTarget():getName() == 'Exoplates'
        end)
    end)

    it('fight on when the player is down', function()
        xi.test.world:setSetting('main.REVIVE_DELAY', 3600)
        meet({ zone = xi.zone.GHELSBA_OUTPOST, x = -162, y = -11, z = 78, level = 75 })
        team()
        enterAnyway('Hut_Door', xi.battlefield.id.SAVE_THE_CHILDREN)
        player.entities:moveTo(player:getBattlefield():getMobs(true, true)[1]:getID())
        player:setHP(0)
        expectWithin(40, 'Expected it to carry on alone', function()
            return adventurer():isEngaged()
        end)
    end)

    it('are forgotten by the helpers of a battlefield when they log out', function()
        meet({ zone = xi.zone.EMPYREAL_PARADOX, x = 539, y = 0, z = -593, level = 75 })
        team()
        enterAnyway('TR_Entrance', xi.battlefield.id.DAWN)
        local prishe
        for _, ally in pairs(player:getBattlefield():getAllies()) do
            prishe = ally:getName() == 'Prishe' and ally or prishe
        end

        assert(prishe, 'Expected Prishe to be there')
        prishe:addEnmity(adventurer(), 100, 100)
        assert(#prishe:getEnmityList() == 1, 'Expected Prishe to know the adventurer')
        DeleteAdventurer(adventurerId)
        assert(#prishe:getEnmityList() == 0, 'Expected Prishe to forget somebody who is gone')
    end)
end)
