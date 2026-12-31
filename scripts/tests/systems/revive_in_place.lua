describe('Revive in place', function()
    ---@type CClientEntityPair
    local player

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

    it('works for adventurers too', function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        local id = CreateAdventurer({ name = 'Testadventurer', zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273 })
        tickFor(2)
        local adventurer = GetPlayerByID(id)
        assert(adventurer, 'Expected the adventurer to arrive')

        local before = adventurer:getPos()
        die(adventurer)
        expectRevivalAfter(adventurer, 10)
        assert(adventurer:getHP() == adventurer:getMaxHP(), 'Expected full HP')
        assert(adventurer:checkDistance(before.x, before.y, before.z) < 25, 'Expected it to stay nearby')
        die(adventurer)
        expectRevivalAfter(adventurer, 20)
        DeleteAdventurer(id)
    end)
end)
