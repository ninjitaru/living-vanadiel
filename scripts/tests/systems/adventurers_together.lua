describe('Adventurers and a player', function()
    ---@type CClientEntityPair
    local player
    local adventurerId

    local start = { x = -126, y = -62, z = 273 }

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

    -- Neutral traits, so a test only names what matters to it
    local function create(traits)
        local params =
        {
            name        = 'Testadventurer',
            race        = xi.race.MITHRA,
            job         = xi.job.WAR,
            secondJob   = xi.job.THF,
            courage     = 50,
            kindness    = 50,
            curiosity   = 50,
            patience    = 0,
            sociability = 50,
            zone        = xi.zone.WEST_RONFAURE,
            x           = start.x,
            y           = start.y,
            z           = start.z,
        }

        for key, value in pairs(traits or {}) do
            params[key] = value
        end

        adventurerId = CreateAdventurer(params)
        assert(adventurerId > 0, 'Expected the adventurer to be created')
    end

    local function meet(job, level)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = job or xi.job.WAR, level = level or 1 })
        player:setPos(start.x, start.y, start.z, 0)
        tickFor(3)
    end

    local function team()
        player.actions:inviteToParty(adventurer())
        expectWithin(8, 'Expected the adventurer to join', function()
            return player:getPartySize() == 2
        end)

        tickFor(2)
    end

    local function nearestMob()
        local mob = AdventurerBody.findPrey(adventurerId, 500, xi.mobDifficulty.EASY_PREY, xi.mobDifficulty.EVEN_MATCH, 0, 0)
        assert(mob, 'Expected a monster')
        return mob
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

    it('are born with a personality that stays the same', function()
        adventurerId = CreateAdventurer({ name = 'Testadventurer', zone = xi.zone.WEST_RONFAURE, x = start.x, y = start.y, z = start.z })
        local before = GetAdventurerMind(adventurerId)
        meet()
        local race = adventurer():getRace()
        assert(adventurer():getMainJob() == before.favouriteJob, 'Expected it to start as its favourite job')
        assert(before.favouriteJob ~= before.secondJob, 'Expected two different jobs')
        tickFor(120)

        local after = GetAdventurerMind(adventurerId)
        for _, trait in ipairs({ 'courage', 'kindness', 'curiosity', 'patience', 'sociability', 'favouriteJob', 'secondJob' }) do
            assert(before[trait] == after[trait], string.format('Expected %s to stay the same', trait))
        end

        assert(adventurer():getRace() == race, 'Expected the same race')
    end)

    it('differ from each other', function()
        local seen  = {}
        local count = 0
        for i = 1, 8 do
            local id   = CreateAdventurer({ name = string.format('Differs%s', string.char(96 + i)), zone = xi.zone.WEST_RONFAURE })
            local mind = GetAdventurerMind(id)
            local key  = string.format('%d %d %d', mind.courage, mind.kindness, mind.curiosity)
            DeleteAdventurer(id)
            if not seen[key] then
                seen[key] = true
                count     = count + 1
            end
        end

        assert(count >= 7, string.format('Expected different personalities, got %d of 8', count))
    end)

    it('follow the player', function()
        create()
        meet()
        team()
        player.actions:move(start.x + 20, start.y, start.z)
        tickFor(15)
        assert(adventurer():checkDistance(player) < 8, string.format('Expected it to follow, but it is %.1f yalms away', adventurer():checkDistance(player)))
    end)

    it('keep up with a running player', function()
        create()
        meet()
        team()

        -- Players run 2 yalms per tick. Behind one, it must go faster than that.
        local mob = nearestMob()
        player:setPos(mob:getXPos(), mob:getYPos(), mob:getZPos(), 0)
        local fastest = 0
        for _ = 1, 10 do
            local x = adventurer():getXPos()
            local z = adventurer():getZPos()
            tickFor(0.4)
            fastest = math.max(fastest, math.sqrt((adventurer():getXPos() - x) ^ 2 + (adventurer():getZPos() - z) ^ 2))
        end

        assert(fastest > 2 and fastest < 3, string.format('Expected it to run, got %.2f yalms per tick', fastest))
    end)

    it('turn up next to a player they can not walk to', function()
        create()
        meet()
        team()
        player:setPos(start.x + 30, start.y - 40, start.z, 0)
        expectWithin(40, 'Expected it to catch up', function()
            return adventurer():checkDistance(player) < 6
        end)
    end)

    it('join a fight and help win it', function()
        create()
        meet()
        team()

        local mob = nearestMob()
        adventurer():setPos(mob:getXPos() + 3, mob:getYPos(), mob:getZPos(), 0)
        player.actions:engage(mob)
        expectWithin(10, 'Expected the adventurer to attack', function()
            return adventurer():isEngaged()
        end)

        assert(adventurer():getTarget():getID() == mob:getID(), 'Expected it to attack the same monster')

        -- The player stops hitting, so the rest of the fight is the adventurer's
        player:setMod(xi.mod.ACC, -1000)
        expectWithin(180, string.format('Expected the monster to be beaten, but it has %d%% left', mob:getHPP()), function()
            return not mob:isAlive()
        end)
    end)

    it('carry the weapon of their job', function()
        local weapons =
        {
            [xi.job.WAR] = xi.item.ONION_SWORD,
            [xi.job.WHM] = xi.item.ONION_ROD,
            [xi.job.BLM] = xi.item.ONION_STAFF,
            [xi.job.RDM] = xi.item.ONION_DAGGER,
            [xi.job.THF] = xi.item.ONION_KNIFE,
        }

        for job, weapon in pairs(weapons) do
            create({ job = job })
            meet()
            tickFor(3)
            assert(adventurer():getEquipID(xi.slot.MAIN) == weapon, string.format('Expected job %u to hold %u, not %u', job, weapon, adventurer():getEquipID(xi.slot.MAIN)))
            DeleteAdventurer(adventurerId)
        end
    end)

    it('get up again after a rest, with or without magic', function()
        for _, job in ipairs({ xi.job.WAR, xi.job.WHM }) do
            create({ job = job, curiosity = 0 })
            meet()
            adventurer():setHP(1)
            expectWithin(30, 'Expected it to sit down', function()
                return adventurer():getAnimation() == xi.animation.HEALING
            end)

            expectWithin(400, string.format('Expected job %u to get up again', job), function()
                return adventurer():getAnimation() ~= xi.animation.HEALING
            end)

            DeleteAdventurer(adventurerId)
        end
    end)

    it('gain levels from fighting, and keep them', function()
        create({ courage = 100, curiosity = 0 })
        meet()
        assert(adventurer():getMainLvl() == 1, 'Expected it to start at level 1')
        expectWithin(4500, 'Expected it to level up by hunting on its own', function()
            -- It may try its luck in another zone
            local zone = AdventurerBody.whereIs(adventurerId)
            if zone ~= player:getZoneID() then
                player:gotoZone(zone)
            end

            if not IsAdventurerOnline(adventurerId) then
                return false
            end

            local entity = GetPlayerByID(adventurerId)
            return entity and entity:getMainLvl() >= 2
        end)

        local level = adventurer():getMainLvl()
        player:gotoZone(xi.zone.EAST_RONFAURE)
        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 1)
        expectWithin(10, 'Expected it to log out', function()
            return not IsAdventurerOnline(adventurerId)
        end)

        player:gotoZone(xi.zone.WEST_RONFAURE)
        expectWithin(70, 'Expected it to return', function()
            return IsAdventurerOnline(adventurerId)
        end)

        assert(adventurer():getMainLvl() == level, 'Expected it to keep its level')
    end)

    it('match the level of the player, who gets full EXP, and keep what they earn', function()
        -- With a healer there is no reason to change jobs
        create({ level = 16 })
        meet(xi.job.WHM, 10)
        assert(adventurer():getMainLvl() == 16, 'precondition: it is ahead')
        team()
        assert(adventurer():getMainLvl() == 10, string.format('Expected it to match level 10, but it has %u', adventurer():getMainLvl()))
        assert(adventurer():getJobLevel(xi.job.WAR) == 16, 'Expected its real level to stay')

        -- The same monster gives the same, whatever its real level
        local function earn()
            local gains = {}
            for _, member in ipairs({ player, adventurer() }) do
                member:addListener('EXPERIENCE_POINTS', 'TEST_EXP', function(_, _, exp)
                    gains[#gains + 1] = exp
                end)
            end

            local mob = nearestMob()
            mob:setMobLevel(13)
            player:setPos(mob:getXPos() + 1, mob:getYPos(), mob:getZPos(), 0)
            adventurer():setPos(mob:getXPos() + 1, mob:getYPos(), mob:getZPos(), 0)
            mob:updateClaim(player)
            mob:takeDamage(mob:getHP(), player, xi.attackType.PHYSICAL, xi.damageType.SLASHING)
            tickFor(3)
            return gains
        end

        local gains = earn()
        assert(#gains == 2, string.format('Expected both to get EXP, but %u did', #gains))
        assert(gains[1] >= 100, string.format('Expected full EXP, but got %u', gains[1]))
        assert(gains[1] == gains[2], string.format('Expected the same for both, but got %u and %u', gains[1], gains[2]))

        player:setLevel(12)
        tickFor(3)
        assert(adventurer():getMainLvl() == 12, string.format('Expected it to go up with the player, but it has %u', adventurer():getMainLvl()))

        player.actions:leaveParty()
        tickFor(4)
        assert(adventurer():getMainLvl() == 16, string.format('Expected its own level back, but it has %u', adventurer():getMainLvl()))
    end)

    it('pick an easier fight after losing one', function()
        create({ courage = 100, curiosity = 0 })
        meet()
        adventurer():setLevel(20)
        local mind = AdventurerBody.mindOf(adventurerId)
        xi.test.world:setSetting('main.REVIVE_IN_PLACE', true)
        mind.prey = 1234
        adventurer():setHP(0)
        expectWithin(30, 'Expected it to get up again', function()
            return not adventurer():isDead() and mind.losses == 1
        end)

        assert(mind.skipPrey == mind.prey, 'Expected it to leave that monster alone')
    end)

    it('change to a healing job when the party has no healer', function()
        create({ kindness = 90 })
        meet()
        assert(adventurer():getMainJob() == xi.job.WAR, 'Expected it to start as a warrior')
        team()
        assert(adventurer():getMainJob() == xi.job.WHM, 'Expected it to become a white mage')
        assert(adventurer():hasSpell(xi.magic.spell.CURE), 'Expected it to know Cure')

        player:setHP(math.floor(player:getMaxHP() * 0.3))
        local before = player:getHP()
        expectWithin(30, 'Expected it to cure the player', function()
            return player:getHP() > before + 5
        end)
    end)

    it('bring the job that is missing at a useful level', function()
        create({ kindness = 90 })
        meet(xi.job.WAR, 30)
        adventurer():setLevel(28)
        team()
        assert(adventurer():getMainJob() == xi.job.WHM, 'Expected it to become a white mage')
        assert(adventurer():getMainLvl() == 28, string.format('Expected it to be as good at that, got %u', adventurer():getMainLvl()))
    end)

    it('fill the roles of a party of six', function()
        create({ secondJob = xi.job.WAR })
        local more = {}
        for index = 1, 4 do
            more[index] = CreateAdventurer({ name = string.format('Member%s', string.char(96 + index)), job = xi.job.THF, secondJob = xi.job.THF, level = 10, zone = xi.zone.WEST_RONFAURE, x = start.x, y = start.y, z = start.z })
        end

        meet(xi.job.WAR, 10)
        tickFor(4)
        adventurer():setLevel(10)
        team()
        for index, id in ipairs(more) do
            player.actions:inviteToParty(GetPlayerByID(id))
            tickFor(8, function()
                return player:getPartySize() == index + 2
            end)
        end

        local isFull = tickFor(20, function()
            return player:getPartySize() == 6
        end)

        tickFor(10)
        local count = {}
        for _, member in pairs(player:getParty()) do
            count[member:getMainJob()] = (count[member:getMainJob()] or 0) + 1
        end

        for _, id in ipairs(more) do
            DeleteAdventurer(id)
        end

        assert(isFull, 'Expected a full party')
        assert((count[xi.job.WHM] or 0) + (count[xi.job.RDM] or 0) >= 2, 'Expected two healers')
        assert((count[xi.job.WAR] or 0) >= 2, 'Expected a warrior in front besides the player')
    end)

    it('go back to their own errands when the player goes idle', function()
        create()
        meet()
        team()
        assert(GetAdventurerMind(adventurerId).errand == 'party', 'Expected it to be busy with the party')

        tickFor(270)
        assert(player:getPartySize() == 2, 'Expected it to wait a while')

        tickFor(45)
        assert(player:getPartySize() == 1, 'Expected it to leave the party')
        local errand = GetAdventurerMind(adventurerId).errand
        assert(errand == 'hunt' or errand == 'explore', string.format('Expected its own errand, got "%s"', errand))
    end)

    it('wait longer when they are patient', function()
        create({ patience = 100 })
        meet()
        team()
        tickFor(560)
        assert(player:getPartySize() == 2, 'Expected a patient one to wait longer')
        tickFor(80)
        assert(player:getPartySize() == 1, 'Expected it to leave in the end')
    end)

    it('go back to their own errands when the player leaves the zone', function()
        create()
        meet()
        team()
        player:gotoZone(xi.zone.EAST_RONFAURE)
        tickFor(20)
        assert(player:getPartySize() == 2, 'Expected it to wait a little')
        tickFor(20)
        assert(player:getPartySize() == 1, 'Expected it to leave the party')
        assert(IsAdventurerOnline(adventurerId), 'Expected it to carry on')
        local errand = GetAdventurerMind(adventurerId).errand
        assert(errand == 'hunt' or errand == 'explore', string.format('Expected its own errand, got "%s"', errand))
    end)

    it('go to their home point after dying when revival is off', function()
        create()
        meet()
        adventurer():setHP(0)
        tickFor(5)
        assert(adventurer():isDead(), 'Expected it to be dead')
        expectWithin(150, 'Expected it to return from its home point', function()
            local entity = GetPlayerByID(adventurerId)
            return entity and entity:isAlive()
        end)
    end)
end)
