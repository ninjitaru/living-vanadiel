-----------------------------------
-- Adventurers in a bigger party: who takes the hits, who stands where, and what they help each other with.
-----------------------------------

describe('Adventurers in a party', function()
    ---@type CClientEntityPair
    local player
    local ids = {}
    local gone = {}
    local mob

    local gear  = xi.adventurers.gear
    local magic = xi.adventurers.magic
    local roles = xi.adventurers.roles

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

    -- The first adventurer with a job
    local function byJob(job)
        for _, id in ipairs(ids) do
            local someone = GetPlayerByID(id)
            if someone and someone:getMainJob() == job then
                return someone
            end
        end

        local seen = {}
        for index, id in ipairs(ids) do
            local one = GetPlayerByID(id)
            table.insert(seen, one and string.format('%u: %u/%u fav %u second %u', index, one:getMainJob(), one:getSubJob(), AdventurerBody.mindOf(id).favouriteJob, AdventurerBody.mindOf(id).secondJob) or 'gone')
        end

        error(string.format('Expected someone to be job %u, there are %s', job, table.concat(seen, ', ')))
    end

    -- A monster that is always there, and no others to hunt
    local function meetMonster(level, zone, name)
        player      = xi.test.world:spawnPlayer({ zone = zone, job = xi.job.WAR, level = level })
        local found = player.entities:get(name)
        mob         = GetMobByID(found:getID())
        for _, other in pairs(mob:getZone():getMobs()) do
            if other:getID() ~= mob:getID() and other:isSpawned() then
                DespawnMob(other:getID())
                table.insert(gone, other:getID())
            end
        end

        mob:spawn()
        tickFor(1)
        mob:setMobMod(xi.mobMod.NO_AGGRO, 1)
        player:setPos(mob:getXPos() + 8, mob:getYPos(), mob:getZPos(), 0)
    end

    local function gather(jobs, level)
        for index, job in ipairs(jobs) do
            local id = CreateAdventurer({ name = string.format('Role%s', string.char(96 + index)), job = job, secondJob = job, race = index, level = level, zone = player:getZoneID(), x = player:getXPos(), y = player:getYPos(), z = player:getZPos(), kindness = 50, courage = 50, patience = 50, curiosity = 0 })
            table.insert(ids, id)
            expectWithin(4, 'precondition: it is there', function()
                return GetPlayerByID(id) ~= nil
            end)

            player.actions:inviteToParty(GetPlayerByID(id))
            expectWithin(8, 'precondition: it joins', function()
                return player:getPartySize() == index + 1
            end)
        end

        -- Some finish their own fight first
        expectWithin(90, 'precondition: everyone is ready', function()
            for _, id in ipairs(ids) do
                if not AdventurerBody.mindOf(id).notes.greeted then
                    return false
                end
            end

            return true
        end)

        tickFor(4)
    end

    -- What a fight looks like to them
    local function fightOf(tank)
        return { tank = tank, list = { tank }, claims = {}, tries = {}, cures = {}, dealt = {}, members = {} }
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        ids  = {}
        gone = {}
        mob  = nil
    end)

    after_each(function()
        for _, id in ipairs(ids) do
            DeleteAdventurer(id)
        end

        if mob then
            mob:setUnkillable(false)
            DespawnMob(mob:getID())
        end

        -- Other tests need the neighbours
        for _, id in ipairs(gone) do
            SpawnMob(id)
        end
    end)

    it('become what a party of six needs, with support jobs', function()
        meetMonster(30, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WAR, xi.job.MNK, xi.job.THF, xi.job.THF, xi.job.WAR }, 30)
        local count = {}
        for _, id in ipairs(ids) do
            local job  = GetPlayerByID(id):getMainJob()
            count[job] = (count[job] or 0) + 1
            assert(GetPlayerByID(id):getSubLvl() == 15, string.format('Expected a support job at half the level, got %u', GetPlayerByID(id):getSubLvl()))
        end

        local seen = {}
        for job, number in pairs(count) do
            table.insert(seen, string.format('%u %s', number, xi.jobName[job][1]))
        end

        local party = table.concat(seen, ', ')
        assert(count[xi.job.PLD] == 1, string.format('Expected one paladin. There are %s', party))
        assert(count[xi.job.BLM] == 1, string.format('Expected one black mage. There are %s', party))
        assert(count[xi.job.WHM] == 1, 'Expected one white mage')
        assert(count[xi.job.RDM] == 1, 'Expected one red mage')
        local paladin = byJob(xi.job.PLD)
        assert(roles.tankOf(player:getParty()):getID() == paladin:getID(), 'Expected the paladin to take the hits')
    end)

    it('are of every kind, with everything a party needs in each nation', function()
        local people = xi.adventurers.people
        local near   = {}
        for _, person in ipairs(people.special) do
            local nation = person[11]
            near[nation] = near[nation] or {}
            for _, place in ipairs({ 'healer', 'tank', 'backer', 'damage' }) do
                if roles.fit(person[5], place, 30) >= 2 then
                    near[nation][place] = (near[nation][place] or 0) + 1
                end
            end
        end

        for nation = xi.nation.SANDORIA, xi.nation.WINDURST do
            for _, place in ipairs({ 'healer', 'tank', 'backer', 'damage' }) do
                assert((near[nation][place] or 0) >= 1, string.format('Expected nation %u to have someone for the place of %s', nation, place))
            end
        end

        -- Whoever comes next fills the biggest gap
        player = xi.test.world:spawnPlayer({ zone = xi.zone.JUGNER_FOREST, job = xi.job.WAR, level = 30 })
        for index = 1, 23 do
            local before = AdventurerBody.favourites()
            local least  = math.huge
            for job = xi.job.WAR, xi.job.RUN do
                least = math.min(least, before[job])
            end

            local job = people.rarestJob()
            assert(before[job] == least, string.format('Expected a rare job, got %u', job))
            table.insert(ids, CreateAdventurer({ name = string.format('Rare%s', string.char(96 + index)), job = job, secondJob = roles.bestSupport(job), race = 1, level = 10, zone = xi.zone.SELBINA, x = 0, y = 0, z = 0 }))
        end

        local after = AdventurerBody.favourites()
        for job = xi.job.WAR, xi.job.RUN do
            assert(after[job] >= 1, string.format('Expected someone who likes job %u', job))
        end
    end)

    it('choose a support job that fits the party and their level', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.JUGNER_FOREST, job = xi.job.WAR, level = 60 })
        local function someone(id, job, level)
            return
            {
                getID = function()
                    return id
                end,

                getMainJob = function()
                    return job
                end,

                getMainLvl = function()
                    return level
                end,
            }
        end

        local warrior = someone(1, xi.job.WAR, 60)
        local paladin = someone(2, xi.job.PLD, 60)
        local white   = someone(3, xi.job.WHM, 60)
        local mage    = someone(4, xi.job.BLM, 80)
        assert(roles.chooseSupport(warrior, { warrior, white }) == xi.job.NIN, 'Expected shadows when nobody else takes the hits')
        assert(roles.chooseSupport(warrior, { warrior, white, paladin }) == xi.job.SAM, 'Expected a samurai behind a paladin')
        assert(roles.chooseSupport(mage, { mage, white }) == xi.job.SCH, 'Expected a scholar next to a healer')
        assert(roles.chooseSupport(mage, { mage, warrior }) == xi.job.WHM, 'Expected cures when nobody else has them')
        for job = xi.job.WAR, xi.job.RUN do
            for level = 1, 99 do
                local support = roles.chooseSupport(someone(1, job, level), {})
                assert(support and support ~= job, string.format('Expected a support job for job %u', job))
            end
        end
    end)

    it('keep the monster on the one in front, the mages away from it and the fighters out of its breath', function()
        meetMonster(30, xi.zone.ROLANBERRY_FIELDS, 'Ochu')
        gather({ xi.job.WHM, xi.job.PLD, xi.job.BRD, xi.job.RDM, xi.job.WAR }, 30)
        mob:setUnkillable(true)
        for _, member in pairs(player:getParty()) do
            member:capAllSkills()
            gear.borrow(member)
            member:setHP(member:getMaxHP())
            member:setMP(member:getMaxMP())
        end

        local paladin = byJob(xi.job.PLD)
        local fighter = byJob(xi.job.WAR)
        local white   = byJob(xi.job.WHM)
        player.actions:engage(mob)

        local function keepUp()
            mob:setHP(mob:getMaxHP())
        end

        tickFor(20, keepUp)

        local function angleTo(someone)
            return math.atan2(someone:getZPos() - mob:getZPos(), someone:getXPos() - mob:getXPos())
        end

        -- Percentages of the time, over a minute and a half
        local function measure()
            local samples = 225
            local onTank  = 0
            local behind  = 0
            local near    = 0
            for _ = 1, samples do
                tickFor(0.4, keepUp)
                assert(not white:isEngaged(), 'Expected the white mage not to fight')
                local prey = mob:getTarget()
                onTank     = onTank + (prey and prey:getID() == paladin:getID() and 1 or 0)
                near       = near + (white:checkDistance(mob) < 8 and 1 or 0)
                local turn = math.abs(angleTo(fighter) - angleTo(paladin))
                turn       = turn > math.pi and 2 * math.pi - turn or turn
                behind     = behind + (turn > 1 and 1 or 0)
            end

            return onTank * 100 / samples, near * 100 / samples, behind * 100 / samples
        end

        -- Luck decides a lot in one fight, so a bad minute does not count yet
        local seen = {}
        for _ = 1, 3 do
            for _, member in pairs(player:getParty()) do
                member:setMP(member:getMaxMP())
            end

            local onTank, near, behind = measure()
            if onTank > 40 and near < 50 and behind > 40 then
                return
            end

            table.insert(seen, string.format('on the paladin %u%%, white mage close %u%%, fighter elsewhere %u%% (fights: %s, %u yalms away)', onTank, near, behind, tostring(fighter:isEngaged()), fighter:checkDistance(mob)))
        end

        error(string.format('Expected everyone to keep their place: %s', table.concat(seen, '; ')))
    end)

    it('fill the place of someone who leaves', function()
        meetMonster(30, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WHM, xi.job.WAR, xi.job.THF }, 30)
        local white = byJob(xi.job.WHM)
        AdventurerBody.leaveParty(white:getID())
        expectWithin(20, 'Expected someone else to heal', function()
            for _, id in ipairs(ids) do
                local someone = GetPlayerByID(id)
                if
                    someone and
                    someone:getID() ~= white:getID() and
                    roles.isHealer[someone:getMainJob()]
                then
                    return true
                end
            end

            return false
        end)
    end)

    it('wake each other up, and ward off what happened once', function()
        meetMonster(75, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WHM, xi.job.PLD }, 75)
        local white   = byJob(xi.job.WHM)
        local paladin = byJob(xi.job.PLD)
        local fight   = fightOf(paladin)
        fight.list    = { paladin, white }
        paladin:setPos(white:getXPos(), white:getYPos(), white:getZPos(), 0)
        paladin:addStatusEffect(xi.effect.SLEEP_I, { power = 1, duration = 60, origin = mob })
        local cure, who = magic.chooseRemedy(white, fight, 100)
        assert(cure == xi.magic.spell.CURE and who:getID() == paladin:getID(), 'Expected a cure to wake the paladin')
        assert(magic.chooseBarrier(white, fight, 100) == xi.magic.spell.BARSLEEPRA, 'Expected something against sleep')
        paladin:delStatusEffectSilent(xi.effect.SLEEP_I)
    end)

    it('fight side by side when there are only two', function()
        meetMonster(30, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WHM }, 30)
        player:addMod(xi.mod.HP, 2000)
        player:setHP(player:getMaxHP())
        player.actions:engage(mob)
        expectWithin(15, 'Expected the white mage to help', function()
            return byJob(xi.job.WHM):isEngaged()
        end)
    end)

    it('free the paladin from silence and from lost HP first', function()
        meetMonster(50, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WHM, xi.job.WAR }, 50)
        local white   = byJob(xi.job.WHM)
        local paladin = GetPlayerByID(ids[2])
        AdventurerBody.changeJob(ids[2], xi.job.PLD, 0)
        local fight = fightOf(paladin)
        white:setMP(white:getMaxMP())
        assert(magic.chooseRemedy(white, fight, 1, true) == nil, 'precondition: nothing to cure')

        paladin:addStatusEffect(xi.effect.SILENCE, { power = 1, duration = 60, origin = mob })
        local spell, who = magic.chooseRemedy(white, fight, 10, true)
        assert(spell == xi.magic.spell.SILENA and who:getID() == ids[2], 'Expected Silena on the paladin')
        paladin:delStatusEffect(xi.effect.SILENCE)

        paladin:addStatusEffect(xi.effect.MAX_HP_DOWN, { power = 50, duration = 60, origin = mob })
        spell, who = magic.chooseRemedy(white, fight, 20, true)
        assert(spell == xi.magic.spell.ERASE and who:getID() == ids[2], 'Expected Erase on the paladin')

        white:addStatusEffect(xi.effect.SILENCE, { power = 1, duration = 60, origin = mob })
        assert(magic.chooseRemedy(white, fight, 30, true) == nil, 'Expected a silent mage not to try')
    end)

    it('raise the barrier against what the monster casts', function()
        meetMonster(50, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WHM }, 50)
        local white = byJob(xi.job.WHM)
        local fight = fightOf(player)
        white:setMP(white:getMaxMP())
        assert(magic.chooseBarrier(white, fight, 1) == nil, 'Expected nothing before it casts')

        fight.element = xi.element.EARTH
        assert(magic.chooseBarrier(white, fight, 10) == xi.magic.spell.BARSTONRA, 'Expected Barstonra against earth')
        player:addStatusEffect(xi.effect.BARSTONE, { power = 50, duration = 60, origin = white })
        assert(magic.chooseBarrier(white, fight, 20) == nil, 'Expected it only once')
    end)

    it('borrow gear for a job they take for the party, and give it back', function()
        meetMonster(50, xi.zone.JUGNER_FOREST, 'Fraelissa')
        gather({ xi.job.WAR }, 50)
        local helper = GetPlayerByID(ids[1])
        assert(helper:getMainJob() == xi.job.WHM, 'precondition: it changed jobs')

        local borrowed = {}
        for _, item in ipairs(helper:getItems()) do
            if gear.isBorrowed(item) then
                table.insert(borrowed, item:getID())
                assert(gear.isOrdinary(item:getID(), 50), 'Expected only ordinary gear')
                assert(gear.spare(helper, item:getID()) == 0, 'Expected it not to give borrowed gear away')
            end
        end

        assert(#borrowed >= 8, string.format('Expected it to be dressed, got %u items', #borrowed))
        for _, slot in ipairs(gear.findJunk(helper, function()
            return false
        end)) do
            assert(not gear.isBorrowed(helper:getStorageItem(xi.inv.INVENTORY, slot, 0xFF)), 'Expected it not to sell borrowed gear')
        end

        player.actions:leaveParty()
        expectWithin(60, 'Expected it to go back to its own job', function()
            return helper:getMainJob() == xi.job.WAR
        end)

        for _, item in ipairs(helper:getItems()) do
            assert(not gear.isBorrowed(item), 'Expected it to give everything back')
        end
    end)
end)
