-----------------------------------
-- Questions about the game: for the job, the level and the place that somebody names, and no advice for those who only tell a story
-----------------------------------
describe('Adventurers understand questions', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local mind

    local function meet(job, level, zone)
        adventurerId = CreateAdventurer(
            {
                name        = 'Aldwin',
                race        = xi.race.HUME_M,
                job         = xi.job.WAR,
                secondJob   = xi.job.WAR,
                level       = level,
                courage     = 50,
                kindness    = 50,
                curiosity   = 0,
                patience    = 100,
                sociability = 50,
                zone        = zone,
                x           = 0,
                y           = 0,
                z           = 0,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')
        xi.adventurers.persona.forget()

        player = xi.test.world:spawnPlayer({ zone = zone, job = job, level = level })
        player:setPos(0, 0, 0, 0)
        for _ = 1, 10 do
            xi.test.world:tick()
            player.packets:clear()
        end

        mind            = AdventurerBody.mindOf(adventurerId)
        mind.nextTip    = math.huge
        mind.nextErrand = math.huge
        mind.nextStep   = math.huge
    end

    local function answerTo(text)
        mind.lines = {}
        xi.test.world:skipTime(5)
        xi.adventurers.onHear(GetPlayerByID(adventurerId), mind, player, text, true)
        local parts = {}
        for _, line in ipairs(mind.lines) do
            table.insert(parts, line.text)
        end

        mind.lines = {}
        return table.concat(parts, ' ')
    end

    local function expect(list)
        for _, entry in ipairs(list) do
            local answer = answerTo(entry[1])
            assert(string.find(answer, entry[2], 1, true), string.format('"%s": expected "%s", got "%s"', entry[1], entry[2], answer))
        end
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.adventurers.ai.forget()
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)
    end)

    it('about another job or level, and go on from there', function()
        meet(xi.job.WAR, 40, xi.zone.BASTOK_MARKETS)
        expect(
            {
                { 'best weapon for my thf at 25', 'for a Thief of level 25' },
                { 'what about at 50', 'for a Thief of level 50' },
                { 'and for drg?', 'for a Dragoon of level 50' },
                { 'what gear for a whm lvl 30?', 'For a White Mage of level 30' },
                { 'and the legs?', 'Legs for a White Mage of level 30' },
                { 'which sword for pld 52', 'The best sword for a Paladin of level 52' },
                { 'where to level at 20?', 'At level 20' },
                { 'and at 30?', 'At level 30' },
                { 'where should i level', 'At level 40' },
                { 'best weapon for me?', 'for a Warrior of level 40' },
                { 'which belt is good 4 mnk at 24', 'Belt for a Monk of level 24' },
                { 'scythe or great sword at 33?', 'of level 33' },
            })
    end)

    it('and only name what somebody can get', function()
        meet(xi.job.WAR, 1, xi.zone.BASTOK_MARKETS)
        local gear     = xi.adventurers.gear
        local question = xi.adventurers.question
        local talk     = xi.adventurers.talk
        for _, job in ipairs({ xi.job.WAR, xi.job.WHM, xi.job.BLM, xi.job.THF, xi.job.PLD, xi.job.DRG }) do
            for _, level in ipairs({ 10, 25, 50, 75 }) do
                local who  = question.standIn(player, job, level)
                local best = talk.realistic(player, gear.bestWeapons(who, level, 12), level)
                assert(best, string.format('Expected a weapon for job %u at level %u', job, level))
                assert(gear.levelOf(best.item) <= level, string.format('%s is too high for level %u', gear.itemName(best.item), level))
                assert(not talk.isHard(player, best.item, best.ways[1], level), string.format('%s is out of reach at level %u', gear.itemName(best.item), level))
            end
        end
    end)

    it('about the way from another place', function()
        meet(xi.job.WAR, 20, xi.zone.SOUTHERN_SAN_DORIA)
        expect(
            {
                { 'how do i get from windurst to jeuno?', 'From Windurst Woods to Lower Jeuno' },
                { 'and from bastok?', 'From Bastok Markets to Lower Jeuno' },
                { 'safest way to selbina from bastok?', 'From Bastok Markets to Selbina' },
                { 'what level is safe for that walk?', 'The worst part is' },
                { 'once i am in kazham, how do i reach norg?', 'From Kazham to Norg' },
                { 'how do i get to jeuno?', 'To get to Lower Jeuno' },
            })
    end)

    it('about a way that they survive', function()
        meet(xi.job.DRG, 10, xi.zone.SOUTHERN_SAN_DORIA)
        local learned = require('scripts/globals/adventurers/learned')
        local trip    = xi.adventurers.travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, { 0, 0, 0 }, xi.zone.LOWER_JEUNO, { careful = 10 })
        assert(trip, 'Expected a way to Jeuno')
        for _, leg in ipairs(trip.legs) do
            assert((learned.danger[leg.to] or 0) < 40, string.format('Zone %u is no place for level 10', leg.to))
        end
    end)

    it('about things, monsters, skillchains and what jobs learn', function()
        meet(xi.job.WAR, 40, xi.zone.BASTOK_MARKETS)
        expect(
            {
                { 'where do yagudo necklaces drop?', 'Yagudo Bead Necklace?' },
                { 'where can i get orcish axes?', 'Orcish Axe?' },
                { 'where does leaping lizzy spawn?', 'Leaping Lizzy lives in South Gustaberg' },
                { 'what level is trick attack?', 'Trick Attack at level 30' },
                { 'what lvl do i get refresh?', 'Red Mage at level 41' },
                { 'what skillchain do fast blade and red lotus blade make?', 'Fast Blade, then Red Lotus Blade makes' },
                { 'what can the blm burst on that?', 'burst ' },
                { 'what bursts on fusion?', 'On Fusion, burst Fire, Light' },
                { 'should i hold a staff or a dagger as bard?', 'for a Bard of level 40' },
                { 'best sj for drg?', 'With Dragoon I\'d take' },
            })
    end)

    it('and how things work', function()
        meet(xi.job.WHM, 30, xi.zone.LOWER_JEUNO)
        for _, entry in ipairs(require('scripts/globals/adventurers/howto')) do
            assert(#entry.text <= 230, string.format('"%s" is too long', entry.key))
            local found = xi.adventurers.knowledge.find(string.format('explain %s', entry.key))
            assert(found == entry, string.format('"%s" found "%s"', entry.key, found and found.key or 'nothing'))
        end

        expect(
            {
                { 'how do i get the chocobo licence?', 'chocobo' },
                { 'what is signet for?', 'rystal' },
            })
    end)

    it('but give no advice to those who tell a story', function()
        meet(xi.job.THF, 25, xi.zone.LOWER_JEUNO)
        for _, text in ipairs(
            {
                'my dad collects axes, our garage looks like a weapon shop',
                'shes 5 months. has one tooth and uses it as a weapon',
                'my boss gave me a quest today: find the stapler',
                'what an experience with the phone company, 5 people and not one answer',
                'where would you take someone on a first date around here',
                'my upstairs neighbor is either moving a piano or doing skillchains himself',
                'leveled up irl today, turned 40, zero stat points',
                'my own belt broke at the bank today',
            })
        do
            local answer = answerTo(text)
            for _, word in ipairs({ 'level ', 'drops', 'quest "', 'skillchain', 'For your', 'sells it' }) do
                assert(not string.find(answer, word, 1, true), string.format('"%s" got "%s"', text, answer))
            end
        end
    end)
end)
