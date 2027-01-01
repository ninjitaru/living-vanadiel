describe('Revive in place', function()
    ---@type CClientEntityPair
    local player

    local adventurerId = 0

    local function tickFor(seconds)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
            player.packets:clear()
        end
    end

    local function die(target)
        target:setHP(0)
        xi.test.world:tick()
        assert(target:isDead(), 'precondition: they should be dead')
    end

    -- Checks they are still down shortly before the delay ends, and up shortly after
    local function expectRevivalAfter(target, delay)
        tickFor(delay - 2)
        assert(target:isDead(), string.format('Expected them to still be down before %u seconds', delay))
        tickFor(4)
        assert(target:isAlive(), string.format('Expected them to be up after %u seconds', delay))
        tickFor(3)
    end

    before_each(function()
        xi.test.world:setSetting('main.REVIVE_IN_PLACE', true)
        xi.test.world:setSetting('main.REVIVE_DELAY', 10)
        xi.test.world:setSetting('main.REVIVE_DELAY_STEP', 10)
        xi.test.world:setSetting('main.REVIVE_DELAY_MAX', 120)
        xi.test.world:setSetting('main.REVIVE_STREAK_RESET', 600)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.RDM, level = 50 })
        player:setPos(-126, -62, 273, 0)
        tickFor(1)
    end)

    after_each(function()
        if adventurerId > 0 then
            DeleteAdventurer(adventurerId)
            adventurerId = 0
        end
    end)

    it('gets a player up where they fell with full HP and MP', function()
        player:setMP(0)
        player:setCharVar('expLost', 0)
        die(player)
        expectRevivalAfter(player, 10)

        assert(player:getZoneID() == xi.zone.WEST_RONFAURE, 'Expected them to stay in the zone')
        assert(player:checkDistance(-126, -62, 273) < 1, 'Expected them to stay where they fell')
        assert(player:getHP() == player:getMaxHP(), 'Expected full HP')
        assert(player:getMP() == player:getMaxMP() and player:getMaxMP() > 0, 'Expected full MP')
        assert(not player:hasStatusEffect(xi.effect.WEAKNESS), 'Expected no weakness')
        assert(player:getCharVar('expLost') == 0 and player:getMainLvl() == 50, 'Expected no EXP to be lost')
        assert(player:getAnimation() == xi.animation.NONE, 'Expected them to stand')
    end)

    it('waits 10 seconds longer for each death in a row, up to 2 minutes', function()
        for death = 1, 14 do
            die(player)
            expectRevivalAfter(player, math.min(death * 10, 120))
        end
    end)

    it('starts again at 10 seconds after a while alive', function()
        -- The count expires by the real clock, which skipTime does not move, so use short times and wait for them
        xi.test.world:setSetting('main.REVIVE_DELAY', 1)
        xi.test.world:setSetting('main.REVIVE_STREAK_RESET', 1)
        die(player)
        assert(player:getCharVar('[Revive]streak') == 1, 'Expected the first death to count')
        tickFor(6)
        assert(player:isAlive(), 'precondition: they should be up')

        local waitUntil = GetSystemTime() + 3
        while GetSystemTime() < waitUntil do
            xi.test.world:tick()
        end

        assert(player:getCharVar('[Revive]streak') == 0, 'Expected the count to be forgotten')
        die(player)
        assert(player:getCharVar('[Revive]streak') == 1, 'Expected to count from the start again')
    end)

    it('gets a player up who logs in dead, without counting another death', function()
        die(player)
        xi.player.onGameIn(player, true, false)
        assert(player:getCharVar('[Revive]streak') == 1, 'Expected logging in not to count as a death')
        expectRevivalAfter(player, 10)
    end)

    it('does not let an old timer cut a new wait short', function()
        die(player)
        tickFor(5)
        player:revive()
        tickFor(3)
        assert(player:isAlive(), 'precondition: they should be up')

        die(player)
        tickFor(8)
        assert(player:isDead(), 'Expected the first timer to be ignored')
        tickFor(14)
        assert(player:isAlive(), 'Expected the second timer to work')
    end)

    it('leaves the dead alone when it is off', function()
        xi.test.world:setSetting('main.REVIVE_IN_PLACE', false)
        die(player)
        tickFor(30)
        assert(player:isDead(), 'Expected them to stay down')
    end)

    local function makeDangerous(mob)
        mob:setAggressive(true)
        mob:setMobMod(xi.mobMod.ALWAYS_AGGRO, 1)
        mob:setMobMod(xi.mobMod.DETECTION, xi.detects.HEARING)
    end

    -- A beginner in Davoi, next to an orc that attacks on sight
    local function goToDanger()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.DAVOI, job = xi.job.WAR, level = 10 })
        tickFor(1)
        for _, mob in pairs(player:getZone():getMobs()) do
            if mob:isSpawned() and string.find(mob:getName(), 'Orcish') then
                makeDangerous(mob)
                player:setPos(mob:getXPos() + 1, mob:getYPos(), mob:getZPos(), 0)
                return mob
            end
        end
    end

    local function isHunted(target)
        for _, mob in pairs(target:getZone():getMobs()) do
            local prey = mob:isEngaged() and mob:getTarget()
            if prey and prey:getID() == target:getID() then
                return true
            end
        end

        return false
    end

    -- Monsters look for prey when a game client reports where it is. With beside, they stay next to that one.
    local function isNoticedWithin(target, seconds, beside)
        for _ = 1, seconds do
            local near = beside or target
            target.actions:move(near:getXPos(), near:getYPos(), near:getZPos())
            tickFor(1)
            if isHunted(target) or target:isDead() then
                return true
            end
        end

        return false
    end

    it('gets a player up away from monsters that would attack', function()
        local mob = goToDanger()
        assert(mob, 'precondition: an aggressive monster')
        die(player)
        local fell = player:getPos()
        tickFor(12)
        assert(player:isAlive(), 'Expected them to be up')
        assert(player:checkDistance(fell.x, fell.y, fell.z) > 10, 'Expected them to be somewhere else')
        assert(player:getHP() == player:getMaxHP(), 'Expected full HP')
        assert(not isNoticedWithin(player, 10), 'Expected nothing to attack right away')

        -- It may have walked on or be gone by now. A new one is as harmless as any other.
        player.entities:get(mob:getID()):respawn()
        tickFor(1)
        makeDangerous(mob)
        assert(isNoticedWithin(player, 30, mob), 'Expected an attack next to it, or this proves nothing')
    end)

    it('hides a player when no place is safe', function()
        local mob = goToDanger()
        die(player)
        tickFor(1)
        xi.player.getUp(player, nil)
        tickFor(5)
        assert(player:isAlive(), 'Expected them to be up')
        assert(not isNoticedWithin(player, 10, mob), 'Expected no monster to see them')
        player.actions:engage(mob)
        tickFor(1)
        assert(not player:isEngaged(), 'Expected them not to attack either')

        player:delStatusEffect(xi.effect.GESTATION)
        assert(isNoticedWithin(player, 20, mob), 'Expected it to be over when they cancel it')
    end)

    -- A crowd of monsters in an open field: as many rows as columns, this many yalms apart
    local function raiseCrowd(rows, apart, hearing)
        local crowd  = {}
        local zone   = player:getZone()
        local middle = player:getPos()
        for row = 1, rows do
            for column = 1, rows do
                local x   = middle.x + (row - (rows + 1) / 2) * apart
                local z   = middle.z + (column - (rows + 1) / 2) * apart
                local mob = zone:insertDynamicEntity({
                    objtype      = xi.objType.MOB,
                    name         = string.format('Crowd%u_%u', row, column),
                    template     = 'Orcish_Fighter',
                    templateZone = xi.zone.DAVOI,
                    minLevel     = 30,
                    maxLevel     = 30,
                    x            = x,
                    y            = middle.y,
                    z            = z,
                    isAggroable  = true,
                })
                assert(mob, 'precondition: a monster')
                mob:setSpawn(x, middle.y, z, 0)
                mob:spawn()
                mob:setAggressive(true)
                mob:setMobMod(xi.mobMod.ALWAYS_AGGRO, 1)
                mob:setMobMod(xi.mobMod.DETECTION, xi.detects.HEARING)
                mob:setMobMod(xi.mobMod.SOUND_RANGE, hearing)
                table.insert(crowd, mob)
            end
        end

        return crowd
    end

    local function removeCrowd(crowd)
        for _, mob in ipairs(crowd) do
            DespawnMob(mob:getID())
        end

        tickFor(5)
        for _, mob in ipairs(crowd) do
            assert(not mob:isSpawned(), 'Expected the crowd to be gone')
        end
    end

    -- Nothing is made up here: they attack, and the player falls
    local function letThemKill()
        player:setLevel(10)
        for _ = 1, 120 do
            player.actions:move(player:getXPos(), player:getYPos(), player:getZPos())
            tickFor(1)
            if player:isDead() then
                return player:getPos()
            end
        end

        error('Expected the crowd to kill the player')
    end

    it('gets a player up outside a crowd that killed them', function()
        local crowd = raiseCrowd(7, 8, 20)
        local fell  = letThemKill()
        tickFor(14)
        assert(player:isAlive() and player:getHP() == player:getMaxHP(), 'Expected them to be up with full HP')

        local away = player:checkDistance(fell.x, fell.y, fell.z)
        assert(away > 24, string.format('Expected them to be outside the crowd, but they are %u yalms away', away))
        assert(not isNoticedWithin(player, 15), 'Expected nothing to attack')
        assert(not player:hasStatusEffect(xi.effect.GESTATION), 'Expected no need to hide')
        removeCrowd(crowd)
    end)

    it('hides a player who was killed by a crowd without end', function()
        local crowd = raiseCrowd(9, 55, 60)
        letThemKill()
        tickFor(14)
        assert(player:isAlive() and player:hasStatusEffect(xi.effect.GESTATION), 'Expected them to be up and hidden')
        assert(not isNoticedWithin(player, 15), 'Expected nothing to attack')

        player:delStatusEffect(xi.effect.GESTATION)
        assert(isNoticedWithin(player, 20), 'Expected an attack once it is over, or this proves nothing')
        removeCrowd(crowd)
    end)

    it('works for adventurers too', function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        adventurerId = CreateAdventurer({ name = 'Testadventurer', zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273 })
        tickFor(2)
        local adventurer = GetPlayerByID(adventurerId)
        assert(adventurer, 'Expected the adventurer to arrive')

        die(adventurer)
        expectRevivalAfter(adventurer, 10)
        assert(adventurer:getHP() == adventurer:getMaxHP(), 'Expected full HP')
        assert(adventurer:getZoneID() == xi.zone.WEST_RONFAURE, 'Expected it to stay in the zone')
        die(adventurer)
        expectRevivalAfter(adventurer, 20)
    end)
end)
