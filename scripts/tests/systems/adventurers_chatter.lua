---@diagnostic disable: undefined-field
local chatter = xi.adventurers.chatter
local people  = xi.adventurers.people
local persona = xi.adventurers.persona
local style   = xi.adventurers.style

local isWoman =
{
    [xi.race.HUME_F  ] = true,
    [xi.race.ELVAAN_F] = true,
    [xi.race.TARU_F  ] = true,
    [xi.race.MITHRA  ] = true,
}

describe('Adventurers chat like people', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local mind
    local extra

    local function adventurer()
        local entity = GetPlayerByID(adventurerId)
        assert(entity ~= nil, 'Expected the adventurer to be in the world')
        return entity
    end

    local function meet(race, params)
        params       = params or {}
        adventurerId = CreateAdventurer(
            {
                name        = 'Testadventurer',
                race        = race,
                job         = xi.job.WAR,
                secondJob   = xi.job.WHM,
                level       = params.level or 30,
                courage     = 50,
                kindness    = 50,
                curiosity   = 0,
                patience    = 100,
                sociability = params.sociability or 80,
                zone        = xi.zone.LOWER_JEUNO,
                x           = 0,
                y           = 0,
                z           = 0,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')
        persona.forget()

        player = xi.test.world:spawnPlayer({ zone = xi.zone.LOWER_JEUNO, job = xi.job.PLD, level = 30 })
        player:setPos(0, 0, 0, 0)
        for _ = 1, 10 do
            xi.test.world:tick()
            player.packets:clear()
        end

        mind             = AdventurerBody.mindOf(adventurerId)
        mind.nextTip     = math.huge
        mind.nextErrand  = math.huge
        mind.nextStep    = math.huge
    end

    -- What it answers to this
    local function answerTo(text)
        mind.lines = {}
        xi.adventurers.onHear(adventurer(), mind, player, text, true)
        local said = {}
        for _, line in ipairs(mind.lines) do
            table.insert(said, line.text)
        end

        return table.concat(said, ' ')
    end

    -- Which of its lines it is
    local function topicOf(text)
        answerTo(text)
        local talked = mind.notes.talked
        return talked and talked.kept.id
    end

    local function expectTopic(text, wanted)
        local topic = topicOf(text)
        assert(topic == wanted, string.format('"%s": expected %s, got %s', text, wanted, tostring(topic)))
    end

    local function says(answer, text)
        return string.find(answer, text, 1, true) ~= nil
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.adventurers.ai.forget()
        adventurerId = 0
        extra        = 0
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)
        if extra > 0 then
            DeleteAdventurer(extra)
        end

        persona.forget()
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    it('and three of four are women', function()
        local women, all, seen = 0, 0, {}
        local function count(name, race)
            assert(not seen[name], string.format('%s is there twice', name))
            seen[name] = true
            all        = all + 1
            women      = women + (isWoman[race] and 1 or 0)
        end

        for _, person in ipairs(people.special) do
            count(person[1], person[4])
        end

        for _, person in ipairs(people.names) do
            count(person[1], person[2])
        end

        assert(math.abs(women / all - 0.75) < 0.01, string.format('%u of %u are women', women, all))
    end)

    it('about every part of life', function()
        meet(xi.race.HUME_F)
        for text, topic in pairs(
            {
                ['tell me a joke']                     = 'telljoke',
                ['what do you wish for most']          = 'yourdream',
                ['do you have a boyfriend']            = 'single',
                ['my grandpa passed away last month']  = 'grief',
                ['send nudes']                         = 'crude',
                ['best food for a tank?']              = 'foodadvice',
                ['i got the job!!']                    = 'mywork',
                ['where are you from']                 = 'home',
                ['is it gonna rain']                   = 'willrain',
                ['just broke 3 synths in a row']       = 'breaks',
            }) do
            expectTopic(text, topic)
        end
    end)

    it('and go on with what was said before', function()
        meet(xi.race.HUME_F)
        local first = answerTo('do you have a boyfriend')
        local why   = answerTo('why')
        assert(#first > 0 and #why > 0 and why ~= first, string.format('Expected a reason, got "%s"', why))
        assert(mind.notes.talked.kept.id == 'single', 'Expected it to be about the same thing')
    end)

    it('and do not say the same thing again and again', function()
        meet(xi.race.HUME_F)
        assert(answerTo('pull my finger') ~= answerTo('pull my finger'), 'Expected another answer the second time')
    end)

    it('and take it seriously when somebody is in danger', function()
        meet(xi.race.HUME_F)
        for _, text in ipairs(
            {
                'i want to kill myself',
                'honestly sometimes i dont see why i should keep going with anything',
                'some days i dont see why id bother waking up anymore',
                'everyone is better off without me',
                'i dont think anyone would notice if i stopped logging in',
            }) do
            mind.notes = {}
            assert(says(answerTo(text), 'crisis line'), string.format('"%s" needs a serious answer', text))
        end

        assert(chatter.isSad(mind), 'Expected no jokes for a while')
    end)

    it('and stay serious after that', function()
        meet(xi.race.HUME_F)
        answerTo('i have been cutting again. nobody knows')
        for _, entry in ipairs(
            {
                { 'please dont make it a big thing', 'real help' },
                { 'idk who to tell', 'crisis line' },
                { 'what should i do', 'crisis line' },
                { 'i cant tell my mom', 'crisis line' },
                { 'maybe my sister', 'good person to tell' },
                { 'hmm', 'anyone near|safe right now' },
            }) do
            local answer = answerTo(entry[1])
            local isFine = false
            for wanted in string.gmatch(entry[2], '[^|]+') do
                isFine = isFine or says(answer, wanted)
            end

            assert(isFine, string.format('"%s" got "%s"', entry[1], answer))
        end

        -- It does not go on for ever
        assert(not chatter.isInDanger(mind), 'Expected it to talk of other things again')
    end)

    it('and never send them to somebody who died', function()
        meet(xi.race.HUME_F)
        answerTo('i dont think anyone would notice if i stopped logging in')
        for _, text in ipairs({ 'i lost my mum in october', 'she used to do the crossword out loud' }) do
            local answer = answerTo(text)
            assert(says(answer, 'crisis line') and not says(answer, 'good person to tell'), string.format('"%s" got "%s"', text, answer))
        end
    end)

    it('and are only friends with somebody under 18', function()
        meet(xi.race.HUME_F)
        answerTo('im in 9th grade')
        for _, text in ipairs({ 'do you want to be my valentine', 'i love you', 'youre so hot', 'i think about you all the time' }) do
            expectTopic(text, 'young')
        end

        assert(chatter.areOnlyFriends({ id = adventurerId }, player), 'Expected it to remember')
    end)

    it('but not with the parent of somebody under 18', function()
        meet(xi.race.HUME_F)
        answerTo('my son is in 5th grade and loves chocobos')
        expectTopic('do you have a boyfriend', 'single')
        assert(not chatter.areOnlyFriends({ id = adventurerId }, player), 'Expected no mistake about the age')
    end)

    it('and the Tarutaru keep to friendship', function()
        meet(xi.race.TARU_F)
        assert(chatter.areOnlyFriends({ id = adventurerId }, player), 'Expected friendship only')
    end)

    it('and do not take a feeling for a question about quests or crafting', function()
        meet(xi.race.HUME_F)
        expectTopic('my boss blamed me for something i didnt do', 'workcrush')
        assert(not says(answerTo('idk what to do'), 'To get stronger'), 'Expected no advice about levels now')
    end)

    it('and give no advice to somebody who tells a story', function()
        meet(xi.race.HUME_F, { level = 50 })
        for _, text in ipairs(
            {
                'how much exp did we lose',
                'did you ever leave something without knowing whats next?',
            }) do
            local answer = answerTo(text)
            assert(not says(answer, 'hunt in') and not says(answer, 'level limit') and not says(answer, 'what I would do'), string.format('"%s" got "%s"', text, answer))
        end
    end)

    it('and women show what they like, over what they fight in', function()
        meet(xi.race.ELVAAN_F)
        local them   = adventurer()
        local before = { them:getEquipID(xi.slot.BODY), them:getMod(xi.mod.DEF), them:getMaxHP() }
        mind.outfit  = nil
        style.dress(them, mind)
        assert(mind.outfit ~= nil, 'Expected an outfit')
        local after = { them:getEquipID(xi.slot.BODY), them:getMod(xi.mod.DEF), them:getMaxHP() }
        for index = 1, #before do
            assert(before[index] == after[index], 'Expected the same gear and stats as before')
        end
    end)

    it('and men do not care', function()
        meet(xi.race.HUME_M)
        assert(style.choose(adventurer()) == nil, 'Expected no outfit')
    end)

    it('and only those nobody knows become somebody else', function()
        meet(xi.race.HUME_F)
        extra = CreateAdventurer({ name = 'Corbinel', race = xi.race.HUME_M, job = xi.job.WAR, secondJob = xi.job.WAR, zone = xi.zone.LOWER_JEUNO, x = 0, y = 0, z = 0 })
        assert(extra > 0, 'Expected the adventurer to be created')
        local bond = AdventurerBody.bond(extra, player:getID())
        bond.met   = 1
        AdventurerBody.saveBond(extra, player:getID(), bond)
        people.recast()
        assert(GetAdventurerId('Corbinel') == extra, 'Expected an old friend to stay who they are')

        DeleteAdventurer(extra)
        extra = CreateAdventurer({ name = 'Corbinel', race = xi.race.HUME_M, job = xi.job.WAR, secondJob = xi.job.WAR, zone = xi.zone.BEAUCEDINE_GLACIER, x = 0, y = 0, z = 0 })
        people.recast()
        assert(GetAdventurerId('Corisande') == extra, 'Expected a stranger to change')
    end)
end)
