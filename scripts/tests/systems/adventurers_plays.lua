-----------------------------------
-- Adventurers of every job: whether they do in a fight what their job is for.
-----------------------------------

describe('Adventurers play their job', function()
    ---@type CClientEntityPair
    local player
    local ids  = {}
    local gone = {}
    local mob

    local job    = xi.job
    local effect = xi.effect

    -- Where a real player could stand: not inside a slope, and with a clear view
    local function standBeside()
        for turn = 0, 7 do
            local spot = { x = mob:getXPos() + math.cos(turn * math.pi / 4) * 2, y = mob:getYPos(), z = mob:getZPos() + math.sin(turn * math.pi / 4) * 2 }
            player:setPos(spot.x, spot.y, spot.z, 0)
            if mob:getZone():isNavigablePoint(spot) and player:canSee(mob) then
                return
            end
        end
    end

    -- The monster goes after whoever holds its attention, and a real player goes along
    local function stayClose()
        if
            mob and
            mob:isAlive() and
            player:isEngaged() and
            player:checkDistance(mob) > 3
        then
            standBeside()
        end
    end

    local function tickFor(seconds, done)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
            player.packets:clear()
            stayClose()
            if done and done() then
                return true
            end
        end

        return false
    end

    local function expectWithin(seconds, message, done)
        assert(tickFor(seconds, done), message)
    end

    -- A monster that neither dies nor hurts anyone much, and no others
    local function meetMonster(level)
        player      = xi.test.world:spawnPlayer({ zone = xi.zone.JUGNER_FOREST, job = job.WAR, level = level })
        local found = player.entities:get('Fraelissa')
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
        mob:setUnkillable(true)
        player:setPos(mob:getXPos() + 8, mob:getYPos(), mob:getZPos(), 0)
        player:addMod(xi.mod.HP, 5000)
        player:setHP(player:getMaxHP())
    end

    -- Everyone keeps the job they have
    local function gather(jobs, level)
        stub('xi.adventurers.chooseJob', function(one)
            return one:getMainJob()
        end)

        for index, main in ipairs(jobs) do
            local id = CreateAdventurer({ name = string.format('Play%s', string.char(96 + index)), job = main, secondJob = main == job.WAR and job.MNK or job.WAR, race = index, level = level, zone = player:getZoneID(), x = player:getXPos(), y = player:getYPos(), z = player:getZPos(), kindness = 50, courage = 50, patience = 50, curiosity = 0 })
            table.insert(ids, id)
            expectWithin(4, 'precondition: it is there', function()
                return GetPlayerByID(id) ~= nil
            end)

            player.actions:inviteToParty(GetPlayerByID(id))
            expectWithin(8, 'precondition: it joins', function()
                return player:getPartySize() == index + 1
            end)
        end

        expectWithin(90, 'precondition: everyone is ready', function()
            for _, id in ipairs(ids) do
                if not AdventurerBody.mindOf(id).notes.greeted then
                    return false
                end
            end

            return true
        end)

        for index, main in ipairs(jobs) do
            local one = GetPlayerByID(ids[index])
            assert(one:getMainJob() == main, string.format('precondition: expected job %u, got %u', main, one:getMainJob()))
            one:capAllSkills()
            one:addMod(xi.mod.HP, 3000)
            one:setHP(one:getMaxHP())
            one:setMP(one:getMaxMP())
        end
    end

    local function fightUntil(seconds, message, done)
        player.actions:engage(mob)
        expectWithin(seconds, message, function()
            mob:setHP(mob:getMaxHP())
            return done()
        end)
    end

    local function effectsOf(someone)
        local names = {}
        for _, one in pairs(someone:getStatusEffects()) do
            table.insert(names, tostring(one:getEffectType()))
        end

        return table.concat(names, ' ')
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

    -- { job, what it should have some time in the fight, whether the player should have it too }
    local strengthens =
    {
        DRK = { job.DRK, { effect.LAST_RESORT } },
        SAM = { job.SAM, { effect.HASSO } },
        RNG = { job.RNG, { effect.SHARPSHOT, effect.VELOCITY_SHOT } },
        BRD = { job.BRD, { effect.MARCH, effect.MINUET }, true },
        COR = { job.COR, { effect.CHAOS_ROLL, effect.SAMURAI_ROLL }, true },
        DNC = { job.DNC, { effect.DRAIN_SAMBA } },
        SCH = { job.SCH, { effect.LIGHT_ARTS, effect.ADDENDUM_WHITE } },
        RUN = { job.RUN, { effect.SWORDPLAY } },
        NIN = { job.NIN, { effect.COPY_IMAGE, effect.YONIN } },
    }

    for name, entry in pairs(strengthens) do
        it(string.format('as %s', name), function()
            meetMonster(75)
            gather({ entry[1], job.WAR }, 75)
            standBeside()
            local one  = GetPlayerByID(ids[1])
            local seen = {}
            player.actions:engage(mob)
            local isDone = tickFor(180, function()
                mob:setHP(mob:getMaxHP())
                one:delStatusEffect(effect.BUST) -- That is only bad luck
                local count = 0
                for _, wanted in ipairs(entry[2]) do
                    seen[wanted] = seen[wanted] or ((entry[3] and player or one):hasStatusEffect(wanted))
                    count        = count + (seen[wanted] and 1 or 0)
                end

                return count == #entry[2]
            end)

            assert(isDone, string.format('Expected its effects. It has: %s (TP %u, MP %u, fights: %s, %.1f yalms away, support job %u level %u)', effectsOf(one), one:getTP(), one:getMP(), tostring(one:isEngaged()), one:checkDistance(mob), one:getSubJob(), one:getSubLvl()))
        end)
    end

    -- { job, what should happen some time in the fight }
    local acts =
    {
        SMN = { job.SMN, function(one)
            return one:getPet() ~= nil and one:getPet():isEngaged()
        end },

        BST = { job.BST, function(one)
            return one:getPet() ~= nil and one:getPet():isEngaged()
        end },

        PUP = { job.PUP, function(one)
            return one:getPet() ~= nil and one:getPet():isEngaged() and (one:hasStatusEffect(effect.FIRE_MANEUVER) or one:hasStatusEffect(effect.OVERLOAD))
        end },

        DRG = { job.DRG, function(one)
            -- In a hard fight the two become one after a while
            return (one:getPet() ~= nil or one:hasRecast(xi.recast.ABILITY, 0, 0)) and one:hasRecast(xi.recast.ABILITY, 158, 0)
        end },

        GEO = { job.GEO, function(one)
            return one:hasStatusEffect(effect.COLURE_ACTIVE) and one:getPet() ~= nil and mob:hasStatusEffect(effect.GEO_EVASION_DOWN)
        end },

        BLU = { job.BLU, function(one)
            return one:hasStatusEffect(effect.HASTE) and one:getMPP() < 70
        end },
    }

    for name, entry in pairs(acts) do
        it(string.format('as %s', name), function()
            meetMonster(75)
            gather({ entry[1], job.WAR }, 75)
            standBeside()
            local one = GetPlayerByID(ids[1])
            player.actions:engage(mob)
            local isDone = tickFor(120, function()
                mob:setHP(mob:getMaxHP())
                return entry[2](one)
            end)

            local pet = one:getPet()
            assert(isDone, string.format('Expected it to do its work. It has: %s (sees the monster: %s, pet: %s, pet fights: %s, MP %u of %u, fights: %s, %.1f yalms away)', effectsOf(one), tostring(one:canSee(mob)), pet and pet:getName() or 'none', tostring(pet and pet:isEngaged()), one:getMP(), one:getMaxMP(), tostring(one:isEngaged()), one:checkDistance(mob)))
        end)
    end

    it('and get to a monster that they can not walk to', function()
        meetMonster(75)
        gather({ job.SAM, job.WAR }, 75)
        standBeside()
        local one = GetPlayerByID(ids[1])
        player.actions:engage(mob)
        expectWithin(40, 'precondition: it fights', function()
            return one:isEngaged()
        end)

        -- As if it were on a ledge: whatever it does, it stays there. Walking would take it a few yalms at most.
        mob:setMobMod(xi.mobMod.NO_MOVE, 1)
        local isThere = tickFor(30, function()
            mob:setHP(mob:getMaxHP())
            if one:checkDistance(mob) < 7 then
                return true
            end

            one:setPos(mob:getXPos() + 14, mob:getYPos(), mob:getZPos(), 0)
            return false
        end)

        mob:setMobMod(xi.mobMod.NO_MOVE, 0)
        assert(isThere, string.format('Expected it to be back in the fight. It is %.1f yalms away', one:checkDistance(mob)))
    end)

    for name, main in pairs({ RNG = job.RNG, COR = job.COR }) do
        it(string.format('as %s, and shoot', name), function()
            meetMonster(75)
            gather({ main, job.WAR }, 75)
            standBeside()
            local one  = GetPlayerByID(ids[1])
            local ammo = one:getEquipID(xi.slot.AMMO)
            assert(ammo > 0, 'Expected it to carry something to shoot with')
            local before = one:getItemCount(ammo)
            local hidden = { one = 0, player = 0 }
            local isDone = pcall(fightUntil, 120, '', function()
                hidden.one    = hidden.one + (one:canSee(mob) and 0 or 1)
                hidden.player = hidden.player + (player:canSee(mob) and 0 or 1)
                return one:getItemCount(ammo) < before - 2
            end)

            assert(isDone, string.format('Expected it to shoot. Shots: %d. Of 300 moments it did not see the monster in %d, the player in %d. Distances %.1f and %.1f, fights: %s', before - one:getItemCount(ammo), hidden.one, hidden.player, one:checkDistance(mob), player:checkDistance(mob), tostring(one:isEngaged())))
        end)
    end

    for name, main in pairs({ BRD = job.BRD, BLM = job.BLM }) do
        it(string.format('as %s, and put a second monster to sleep', name), function()
            meetMonster(75)
            gather({ main, job.WAR }, 75)
            standBeside()
            local one   = GetPlayerByID(ids[1])
            local other = GetMobByID(gone[1])
            other:spawn()
            tickFor(1)
            other:setUnkillable(true)
            other:setPos(mob:getXPos() + 4, mob:getYPos(), mob:getZPos(), 0)
            player.actions:engage(mob)
            tickFor(3)
            other:updateEnmity(player)
            local isDone = tickFor(40, function()
                mob:setHP(mob:getMaxHP())
                return other:hasStatusEffect(effect.SLEEP_I) or other:hasStatusEffect(effect.SLEEP_II) or other:hasStatusEffect(effect.LULLABY)
            end)

            local battle = xi.adventurers.tactics.of(mob)
            local loose  = battle and xi.adventurers.plays.findLoose(one, { target = mob, fight = battle })
            local enemy  = other:getTarget()
            local seen   = string.format('%s (attacks %s, alive: %s, %.1f yalms away, found: %s, it does: %s, MP %u)', other:getName(), enemy and enemy:getName() or 'nobody', tostring(other:isAlive()), one:checkDistance(other), tostring(loose), one:getCurrentAction(), one:getMP())
            other:setUnkillable(false)
            DespawnMob(other:getID())
            assert(isDone, string.format('Expected it to sleep: %s', seen))
        end)
    end

    it('as DNC, healing with a waltz', function()
        meetMonster(75)
        gather({ job.DNC }, 75)
        local one = GetPlayerByID(ids[1])
        one:setTP(1000)
        player:setHP(player:getMaxHP() * 0.3)
        local before = player:getHP()
        fightUntil(40, 'Expected a waltz on the player', function()
            one:setTP(1000)
            return player:getHP() > before + 100
        end)
    end)

    it('as COR, and seldom going bust', function()
        meetMonster(75)
        gather({ job.COR, job.WAR }, 75)
        local one   = GetPlayerByID(ids[1])
        local rolls = 0
        local busts = 0
        local total = 0
        player.actions:engage(mob)
        for _ = 1, 12 do
            one:resetRecasts()
            for _, wanted in ipairs({ effect.BUST, effect.CHAOS_ROLL, effect.SAMURAI_ROLL, effect.DOUBLE_UP_CHANCE }) do
                one:delStatusEffect(wanted)
            end

            tickFor(20, function()
                mob:setHP(mob:getMaxHP())
                return one:hasStatusEffect(effect.BUST)
            end)

            rolls = rolls + 1
            busts = busts + (one:hasStatusEffect(effect.BUST) and 1 or 0)
            total = total + one:getLocalVar('corsairRollTotal')
        end

        assert(busts <= 4, string.format('Expected few busts, got %u of %u', busts, rolls))
        assert(total / rolls > 4, string.format('Expected it to double up, got %.1f on average', total / rolls))
    end)
end)
