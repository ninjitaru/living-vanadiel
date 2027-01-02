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

describe('Adventurers and their friends', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local ai      = xi.adventurers.ai
    local company = xi.adventurers.company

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
        skip(2)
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

    local model

    before_each(function()
        model = nil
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

    local function bond()
        return AdventurerBody.bond(adventurerId, player:getID())
    end

    -- As if they went through a lot already
    local function know(values)
        local known = bond()
        for key, value in pairs(values) do
            known[key] = value
        end

        AdventurerBody.saveBond(adventurerId, player:getID(), known)
        AdventurerBody.mindOf(adventurerId).bond = nil
    end

    local function hearLetters()
        stub('xi.adventurers.company.write', function(name, _, text)
            table.insert(heard, string.format('%s>> %s', name, text))
        end)
    end

    -- A pretend AI that is running and has its budget. Replaced only once per test: a stub of a stub is never taken back.
    local function pretendAi(answer, usage)
        local isNew = model == nil
        model       = { answer = answer, usage = usage, asked = {}, waiting = {} }
        if not isNew then
            return model.asked
        end

        stub('AdventurerBody.aiUsage', function()
            return model.usage or { today = 0, month = 0, seenAt = GetSystemTime(), kinds = {} }
        end)

        stub('AdventurerBody.askAi', function(charId, playerId, kind, scene)
            table.insert(model.asked, scene)
            if model.answer then
                table.insert(model.waiting, { charId = charId, playerId = playerId, kind = kind, answer = model.answer })
            end
        end)

        stub('AdventurerBody.takeAnswers', function()
            local ready   = model.waiting
            model.waiting = {}
            return ready
        end)

        return model.asked
    end

    describe('get closer', function()
        it('from strangers to close friends', function()
            local ranks =
            {
                { { isFriend = false, met = 0, trust = 0,   relation = 0 }, 'stranger'     },
                { { isFriend = false, met = 1, trust = 0,   relation = 0 }, 'acquaintance' },
                { { isFriend = false, met = 2, trust = 20,  relation = 0 }, 'companion'    },
                { { isFriend = true,  met = 2, trust = 0,   relation = 0 }, 'friend'       },
                { { isFriend = true,  met = 2, trust = 70,  relation = 0 }, 'good'         },
                { { isFriend = true,  met = 2, trust = 200, relation = 0 }, 'close'        },
                { { isFriend = true,  met = 2, trust = 200, relation = 1 }, 'partner'      },
            }

            for _, entry in ipairs(ranks) do
                assert(company.rank(entry[1]) == entry[2], string.format('Expected %s, got %s', entry[2], company.rank(entry[1])))
            end
        end)

        it('and say what they are to each other', function()
            inWestRonfaure()
            know({ isFriend = true, trust = 200, met = 5 })
            chat('are we friends?')
            expectAnswer('closest friends')
        end)

        it('and become partners only when they know each other well', function()
            inWestRonfaure()
            chat('i love you')
            expectAnswer('hardly know each other')
            assert(bond().relation == 0, 'Expected no partner')

            know({ isFriend = true, trust = 200, met = 5 })
            heard = {}
            chat('will you be my partner')
            tickFor(6, function()
                return #heard > 0
            end)

            assert(bond().relation == company.relation.PARTNER, 'Expected a partner')

            heard = {}
            chat('i want to break up')
            expectAnswer('stay your friend')
            assert(bond().relation == 0 and bond().isFriend, 'Expected them to stay friends')
        end)

        it('with a kind word, but not with the same one all day', function()
            inWestRonfaure()
            know({ trust = 10, met = 2 })
            for _ = 1, 3 do
                chat('thanks a lot')
                tickFor(3)
            end

            assert(#heard >= 1, 'Expected an answer')
            assert(bond().trust == 11, string.format('Expected one point, got %u', bond().trust - 10))
        end)
    end)

    describe('remember', function()
        it('what they did together', function()
            inWestRonfaure()
            AdventurerBody.remember(adventurerId, player:getID(), 'quest', 'Lizard Skins')
            chat('do you remember me?')
            expectAnswer('Lizard Skins')
        end)

        it('only the last 40 things', function()
            inWestRonfaure()
            for index = 1, 45 do
                AdventurerBody.remember(adventurerId, player:getID(), 'hunt', tostring(index))
            end

            local list = AdventurerBody.memories(adventurerId, player:getID(), 100)
            assert(#list == 40, string.format('Expected 40 memories, got %u', #list))
            assert(list[1].detail == '45' and list[40].detail == '6', 'Expected the newest ones')
        end)

        it('a quest they did not finish, and go on with it', function()
            inWestRonfaure()
            AdventurerBody.remember(adventurerId, player:getID(), 'open', 'Lizard Skins')
            chat('where were we')
            expectAnswer('We were in the middle of "Lizard Skins"')
        end)

        it('a present', function()
            inWestRonfaure()
            player:addItem(xi.item.ASH_LOG)
            team()
            tickFor(3)
            local pos = adventurer():getPos()
            player:setPos(pos.x, pos.y, pos.z, 0)
            player.actions:tradeRequest(adventurer())
            tickFor(3)
            player.actions:tradeOffer(1, player:getItemInvSlot(xi.item.ASH_LOG, 1), xi.item.ASH_LOG, 1)
            tickFor(1.2)
            player.actions:tradeMake()
            expectAnswer('for me? Thank you')
            assert(AdventurerBody.memories(adventurerId, player:getID(), 1)[1].kind == 'gift', 'Expected it to remember')
        end)

        it('each other after days apart', function()
            inWestRonfaure()
            know({ isFriend = true, trust = 70, met = 3, lastSeen = GetSystemTime() - 3 * 86400 })
            AdventurerBody.remember(adventurerId, player:getID(), 'quest', 'Lizard Skins')
            team()
            expectAnswer('It has been 3 days')
            expectAnswer('Lizard Skins')
        end)
    end)

    describe('write first', function()
        -- Lets the time pass that a message needs
        local function waitForLetter()
            company.forget(player:getID())
            xi.adventurers.onPlayerTick(player)
            skip(31)
            xi.adventurers.onPlayerTick(player)
        end

        it('when somebody was away for long', function()
            inWestRonfaure()
            hearLetters()
            know({ isFriend = true, trust = 70, met = 3, lastSeen = GetSystemTime() - 2 * 86400 })
            waitForLetter()
            assert(hears('Testadventurer>> ') and hears('you are back'), string.format('Expected a welcome, got "%s"', table.concat(heard, ' ')))
        end)

        it('with real news', function()
            inWestRonfaure()
            hearLetters()
            know({ isFriend = true, trust = 200, met = 3, lastSeen = GetSystemTime() - 5 * 3600 })
            AdventurerBody.remember(adventurerId, 0, 'found', 'a Bronze Sword')
            waitForLetter()
            assert(hears('a Bronze Sword'), string.format('Expected the news, got "%s"', table.concat(heard, ' ')))
        end)

        it('not all the time', function()
            inWestRonfaure()
            hearLetters()
            know({ isFriend = true, trust = 200, met = 3, lastSeen = GetSystemTime() - 2 * 86400 })
            waitForLetter()
            assert(#heard == 1, 'Expected a letter')
            for _ = 1, 10 do
                skip(60)
                xi.adventurers.onPlayerTick(player)
            end

            assert(#heard == 1, string.format('Expected one letter in ten minutes, got %u', #heard))
        end)

        it('never as a stranger, and never when it is switched off', function()
            inWestRonfaure()
            hearLetters()
            know({ isFriend = false, trust = 20, met = 3, lastSeen = GetSystemTime() - 2 * 86400 })
            waitForLetter()
            know({ isFriend = true, trust = 200 })
            xi.test.world:setSetting('main.ADVENTURER_FIRST_WORDS', 0)
            waitForLetter()
            assert(#heard == 0, 'Expected silence')
        end)

        it('and answer from far away', function()
            inWestRonfaure()
            hearLetters()
            know({ isFriend = true, trust = 200, met = 3 })
            player:gotoZone(xi.zone.SOUTH_GUSTABERG)
            tickFor(3)
            xi.adventurers.onHearFar(adventurerId, player, 'i missed you')
            assert(hears('Testadventurer>> '), 'Expected an answer')
        end)
    end)

    describe('ask the AI', function()
        it('only for what no written line covers', function()
            inWestRonfaure()
            local asked = pretendAi('chat|||1|likes fishing|The sea is calm today.')
            team()
            tickFor(6)
            chat('thanks', partyChat)
            tickFor(4)
            chat('how do i get to Valkurm Dunes?', partyChat)
            tickFor(6)
            chat('lol', partyChat)
            tickFor(4)
            assert(#asked == 0, string.format('Expected no question, got "%s"', asked[1] or ''))

            chat('my uncle sails to selbina every winter', partyChat)
            expectAnswer('The sea is calm today.')
            assert(#asked == 1, 'Expected one question')
            assert(AdventurerBody.memories(adventurerId, player:getID(), 1)[1].detail == 'likes fishing', 'Expected it to remember')
        end)

        it('and look up the facts themselves', function()
            inWestRonfaure()
            local asked = pretendAi('place|Valkurm Dunes||0||')
            team()
            chat('my uncle sits at that beach with the crabs, bring us', partyChat)
            expectAnswer('walk through La Theine Plateau to Valkurm Dunes')
            assert(#asked == 1, 'Expected one question')
        end)

        it('once at most when it does not help', function()
            inWestRonfaure()
            local asked = pretendAi('quest|Nothing Known By This||0||')
            team()
            chat('my uncle sails to selbina every winter', partyChat)
            tickFor(10)
            assert(#asked == 1, string.format('Expected one question, got %u', #asked))
        end)

        it('and know what was just explained', function()
            inWestRonfaure()
            local asked = pretendAi('chat|||0||Half an hour, with good boots.')
            team()
            tickFor(6)
            chat('how do i get to Valkurm Dunes?', partyChat)
            tickFor(6)
            chat('my uncle sails to selbina every winter', partyChat)
            expectAnswer('with good boots')
            assert(string.find(asked[1], 'You said: [^\n]*La Theine Plateau'), string.format('Expected the way in "%s"', asked[1]))
            assert(not string.find(asked[1], player:getName(), 1, true), 'Expected no name in the middle of a talk')
        end)

        it('and never leave a tell or a question without an answer', function()
            inWestRonfaure()
            pretendAi('nothing|||0||')
            local mind = AdventurerBody.mindOf(adventurerId)
            for _, entry in ipairs({ { 'my uncle sails to selbina every winter', true }, { 'does my uncle sail to selbina every winter?', false } }) do
                mind.lines = {}
                skip(5)
                xi.adventurers.onHear(adventurer(), mind, player, entry[1], entry[2])
                ai.tick()
                assert(#mind.lines > 0, string.format('Expected an answer to "%s"', entry[1]))
            end
        end)

        it('and make the best of what it sorts out', function()
            inWestRonfaure()
            local mind = AdventurerBody.mindOf(adventurerId)
            for _, entry in ipairs(
                {
                    { 'place|warp scroll||0||', 'zzz where is that thing', 'learn Warp at level 17' },
                    { 'explain|chocobo license|can I rent one|0||', 'zzz and can one rent it', 'Brutus' },
                    { 'weapon|axe|for war at level 18|0||', 'zzz and which of those', 'The best axe for a Warrior of level 18' },
                    { 'quest|stapler||0||', 'my boss wants me to find the stapler', '' },
                })
            do
                pretendAi(entry[1])
                mind.lines = {}
                skip(5)
                xi.adventurers.onHear(adventurer(), mind, player, entry[2], true)
                ai.tick()
                local said = mind.lines[1] and mind.lines[1].text or ''
                assert(said ~= '', string.format('Expected an answer to "%s"', entry[2]))
                assert(not string.find(said, 'reward for the quest', 1, true), said)
                assert(not entry[3] or string.find(said, entry[3], 1, true), string.format('Expected "%s", got "%s"', entry[3] or '', said))
            end
        end)

        it('and admit it when they do not know', function()
            inWestRonfaure()
            pretendAi('item|Nothing Known By This||0||')
            local mind = AdventurerBody.mindOf(adventurerId)
            mind.lines = {}
            xi.adventurers.onHear(adventurer(), mind, player, 'my uncle sails to selbina every winter', true)
            ai.tick()
            local said = mind.lines[1] and mind.lines[1].text or ''
            assert(string.find(said, 'not sure') or string.find(said, 'not know') or string.find(said, 'do[^ ]* know') or string.find(said, 'never found'), string.format('Got "%s"', said))
        end)

        it('and go on without it', function()
            inWestRonfaure()
            xi.test.world:setSetting('main.ADVENTURER_AI_DAILY_TOKENS', 50000)
            xi.test.world:setSetting('main.ADVENTURER_AI_MONTHLY_TOKENS', 1000000)
            team()
            tickFor(6)
            local now   = GetSystemTime()
            local cases =
            {
                away  = { today = 0,         month = 0,         seenAt = now - 100 },
                day   = { today = 50000,     month = 50000,     seenAt = now + 100 },
                month = { today = 0,         month = 1000000,   seenAt = now + 100 },
            }

            for problem, usage in pairs(cases) do
                local asked = pretendAi(nil, usage)
                ai.forget()
                assert(ai.problem() == problem, string.format('Expected %s, got %s', problem, tostring(ai.problem())))
                chat('my uncle sails to selbina every winter', partyChat)
                tickFor(3)
                assert(#asked == 0, 'Expected no question')
            end

            xi.test.world:setSetting('main.ADVENTURER_AI_DAILY_TOKENS', 0)
            assert(ai.problem() == 'off', 'Expected it to be off')
        end)

        it('without waiting forever', function()
            inWestRonfaure()
            pretendAi(nil)
            local mind = AdventurerBody.mindOf(adventurerId)
            xi.adventurers.onHear(adventurer(), mind, player, 'my uncle sails to selbina every winter', true)
            for _ = 1, 15 do
                skip(1)
                ai.tick()
            end

            tickFor(3)
            assert(#heard > 0, 'Expected a written line')
        end)
    end)
end)
