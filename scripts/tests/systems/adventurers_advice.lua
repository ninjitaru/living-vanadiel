-----------------------------------
-- General questions to adventurers, by say, tell and party chat, and from strangers
-----------------------------------
local ffi = require('ffi')

ffi.cdef [[
    typedef struct
    {
        uint16_t id : 9;
        uint16_t size : 7;
        uint16_t sync;
        uint8_t Kind;
        uint8_t unknown00;
        char Str[128];
    } ADVENTURER_ADVICE_TEST_CHAT;

    typedef struct
    {
        uint16_t id : 9;
        uint16_t size : 7;
        uint16_t sync;
        uint8_t unknown04;
        uint8_t unknown05;
        char sName[15];
        char Mes[128];
    } ADVENTURER_ADVICE_TEST_TELL;
]]

describe('Adventurers give advice', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    -- One of those the world really has, because a stranger far away is known by the list of everybody
    local name = 'Aldwin'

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

    local function meet(params)
        adventurerId = CreateAdventurer(
            {
                name        = name,
                race        = xi.race.MITHRA,
                job         = xi.job.WAR,
                secondJob   = xi.job.WAR,
                courage     = 50,
                kindness    = 50,
                curiosity   = 0,
                patience    = 100,
                sociability = 50,
                zone        = params.away or params.zone,
                x           = 0,
                y           = 0,
                z           = 0,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')
        xi.adventurers.persona.forget()

        player = xi.test.world:spawnPlayer({ zone = params.zone, job = params.job, level = params.level })
        player:setNation(xi.nation.SANDORIA)
        player:setLevelCap(params.cap or 99)
        player:setPos(0, 0, 0, 0)
        tickFor(3)

        local them = GetPlayerByID(adventurerId)
        if them and not params.away then
            player:setPos(them:getXPos(), them:getYPos(), them:getZPos(), 0)
        end

        heard = {}
        local mind = AdventurerBody.mindOf(adventurerId)
        if mind then
            -- It stays and only speaks when it is asked
            mind.nextTip    = math.huge
            mind.nextErrand = math.huge
            mind.nextStep   = math.huge
        end

        for _, way in ipairs({ 'say', 'tell' }) do
            local original = AdventurerBody[way]
            stub(string.format('AdventurerBody.%s', way), function(id, first, second)
                table.insert(heard, second or first)
                original(id, first, second)
            end)
        end

        stub('xi.adventurers.company.write', function(from, _, text)
            table.insert(heard, string.format('%s>> %s', from, text))
        end)
    end

    local function say(message)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_ADVICE_TEST_CHAT')
        ffi.copy(packet.Str, message)
        player.packets:send(0x0B5, packet, ffi.sizeof(packet))
    end

    local function tell(message)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_ADVICE_TEST_TELL')
        packet.unknown04 = 3
        ffi.copy(packet.sName, name)
        ffi.copy(packet.Mes, message)
        player.packets:send(0x0B6, packet, ffi.sizeof(packet))
    end

    local function all()
        return table.concat(heard, ' ')
    end

    local function expectAnswer(question, text)
        assert(tickFor(20, function()
            return string.find(all(), text, 1, true) ~= nil
        end), string.format('"%s": expected "%s", got "%s"', question, text, all()))
    end

    -- Asks and waits for this answer, then starts afresh
    local function ask(how, question, text)
        how(question)
        expectAnswer(question, text)
        tickFor(8)
        heard = {}
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.adventurers.ai.forget()
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    it('to a stranger, out loud and by tell', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        for _, how in ipairs({ say, tell }) do
            how('hi')
            tickFor(6)
            assert(#heard > 0, 'Expected a greeting')
            heard = {}
            ask(how, 'hi, what are you doing?', 'I\'m a Warrior of level')
            ask(how, 'i am lost', 'This is Southern San d\'Oria')
            ask(how, 'what should I do now?', 'You\'re a Warrior of level 12')
            ask(how, 'what shoud i do', 'You\'re a Warrior of level 12')
        end
    end)

    it('but not when others chat', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        local other = xi.test.world:spawnPlayer({ zone = player:getZoneID(), job = xi.job.WAR, level = 10 })
        other:setPos(player:getXPos(), player:getYPos(), player:getZPos(), 0)
        for _, text in ipairs({ 'nice exp', 'lol', 'the weather is fine today' }) do
            say(text)
            tickFor(4)
            assert(#heard == 0, string.format('Expected no answer to "%s", got "%s"', text, all()))
        end
    end)

    it('about the best weapon now', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        for _, question in ipairs({ 'What are best weapon for my class ?', 'whats the best wepon for me', 'best weapon?' }) do
            ask(tell, question, 'The best weapon for a Warrior of level 12 is the')
        end

        ask(tell, 'best weapon at lvl 50', 'The best weapon for a Warrior of level 50 is the')
    end)

    it('never about a weapon that is too high for the level', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 1 })
        local gear = xi.adventurers.gear
        for _, job in ipairs({ xi.job.WAR, xi.job.WHM, xi.job.RNG, xi.job.COR, xi.job.GEO }) do
            for _, level in ipairs({ 1, 12, 40, 75, 99 }) do
                player:changeJob(job)
                player:setLevel(level)
                local list = gear.bestWeapons(player, level, 5)
                assert(#list > 0, string.format('Expected a weapon for job %u at level %u', job, level))
                for _, entry in ipairs(list) do
                    assert(gear.levelOf(entry.item) <= level and player:canEquipItem(entry.item), string.format('%s does not suit job %u at level %u', gear.itemName(entry.item), job, level))
                end
            end
        end
    end)

    it('about the best weapon at the highest level, from a low one', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        ask(tell, 'how about best weapon at max lvl ?', 'the Chango or the Laphria')
        ask(tell, 'best weapon for a samurai at level 99', 'a Samurai the Masamune')
        ask(tell, 'What are best weapon for my class ?', 'of level 12 is the')
        ask(tell, 'and at max level?', 'What you can build here is the Ragnarok, up to level 99. It begins with a Relic Blade')
    end)

    it('about ultimate weapons for every job', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 99 })
        local mind = { notes = {}, now = GetSystemTime() }
        for job = xi.job.WAR, xi.job.RUN do
            player:changeJob(job)
            player:setLevel(99)
            mind.lines = {}
            xi.adventurers.advice.ultimate(mind, player, job)
            local text = ''
            for _, line in ipairs(mind.lines) do
                text = string.format('%s %s', text, line.text)
            end

            assert(string.find(text, 'item level 119', 1, true), text)
            assert(string.find(text, 'at level 99 is the', 1, true) or string.find(text, 'get at level 99', 1, true), text)
        end
    end)

    it('about where to level', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        for _, question in ipairs({ 'where to lvl', 'where to get best xp?', 'where shoud i level', 'best place to grind' }) do
            ask(tell, question, 'At level 12 I\'d hunt in')
        end
    end)

    it('with places that suit the level and can be reached', function()
        meet({ zone = xi.zone.NORG, job = xi.job.WAR, level = 1 })
        for _, level in ipairs({ 1, 12, 25, 40, 60, 75, 90, 99 }) do
            player:setLevel(level)
            local grounds = xi.adventurers.advice.grounds(player)
            assert(#grounds > 0, string.format('Expected a place for level %u', level))
            for _, ground in ipairs(grounds) do
                assert(AdventurerAtlas.isHuntingGround(ground.zone, level >= 99 and 102 or level), string.format('%s does not suit level %u', xi.adventurers.travel.zoneName(ground.zone), level))
                assert(not ground.page or ground.page.highest <= math.max(level, 102 * math.floor(level / 99)) + 3, string.format('Page %u is too hard at level %u', ground.page and ground.page.index or 0, level))
            end
        end
    end)

    it('to raise the level limit before anything else', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 50, cap = 50 })
        ask(tell, 'where to get best xp?', 'In Defiant Challenge')
        ask(tell, 'what should i do now', 'You\'re at your level limit of 50')
    end)

    it('about merit points at the highest level', function()
        meet({ zone = xi.zone.LOWER_JEUNO, job = xi.job.WAR, level = 99 })
        ask(tell, 'where to lvl', 'From now on it\'s about merit points and job points.')
    end)

    it('about the quests and missions that matter', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 45, cap = 50 })
        tell('what are major story mission or quest ?')
        expectAnswer('major', 'Smash the Orcish Scouts')
        expectAnswer('major', 'A support job')
        expectAnswer('major', 'In Defiant Challenge')
        expectAnswer('major', 'The armor of a Warrior')
    end)

    it('from far away, also to a stranger', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, away = xi.zone.WINDURST_WOODS, job = xi.job.WAR, level = 12 })
        ask(tell, 'hi', 'Aldwin>> ')
        ask(tell, 'what are you doing?', 'Aldwin>> I\'m')
        ask(tell, 'where to lvl', 'Aldwin>> At level 12 I\'d hunt in')
        ask(tell, 'yes', 'we have to meet first')
        ask(tell, 'best weapon for me?', 'Aldwin>> The best weapon for a Warrior of level 12')
        ask(tell, 'how do i get to Valkurm Dunes?', 'Valkurm Dunes')
        ask(tell, 'come', 'we have to meet first')
    end)

    it('and go hunting together after a yes', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, job = xi.job.WAR, level = 12 })
        tell('where to lvl')
        expectAnswer('where', 'Shall we go there together?')
        tell('yes')
        expectAnswer('yes', 'Great, let\'s get stronger together!')
        assert(tickFor(20, function()
            return player:getPartySize() == 2
        end), 'Expected it to join')
    end)
end)
