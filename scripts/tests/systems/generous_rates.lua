describe('Drops and notorious monsters', function()
    ---@type CClientEntityPair
    local player

    local manta = 17489925 -- Devil Manta: angel skin 5%, shall shell 10%, manta skin 15%
    local kills = 300

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.KUFTAL_TUNNEL, job = xi.job.WAR, level = 75 })
        player:setUnkillable(true)
    end)

    -- How many of an item a number of kills brings
    local function farm(itemId)
        local mob   = player.entities:get(manta)
        local count = 0
        for _ = 1, kills do
            player:delContainerItems(xi.inv.INVENTORY)
            mob:spawn()
            player:claimAndKillMob(mob, { waitForDespawn = true })
            count = count + (player:hasItem(itemId) and 1 or 0)
        end

        return count / kills * 100
    end

    local function expectBetween(rate, low, high)
        assert(rate >= low and rate <= high, string.format('Expected %u to %u percent, but got %.1f', low, high, rate))
    end

    it('multiplies the chance of a drop', function()
        xi.test.world:setSetting('map.DROP_RATE_MULTIPLIER', 3)
        xi.test.world:setSetting('map.DROP_RATE_MINIMUM', 0)
        expectBetween(farm(xi.item.MANTA_SKIN), 33, 57)
    end)

    it('never drops anything more rarely than the minimum', function()
        xi.test.world:setSetting('map.DROP_RATE_MULTIPLIER', 1)
        xi.test.world:setSetting('map.DROP_RATE_MINIMUM', 40)
        expectBetween(farm(xi.item.PIECE_OF_ANGEL_SKIN), 29, 51)
    end)

    it('gives rare treasure of a battlefield a fair share', function()
        local loot =
        {
            {
                { itemId = xi.item.POTION,       weight = 990 },
                { itemId = xi.item.LEAPING_BOOTS, weight = 10 },
            },
        }

        local function share()
            local count = 0
            for _ = 1, 4000 do
                count = count + (utils.selectFromLootGroups(player, loot)[1].itemId == xi.item.LEAPING_BOOTS and 1 or 0)
            end

            return count / 40
        end

        xi.test.world:setSetting('map.DROP_RATE_MINIMUM', 0)
        expectBetween(share(), 0, 2)
        xi.test.world:setSetting('map.DROP_RATE_MINIMUM', 10)
        expectBetween(share(), 7, 12)
    end)

    it('brings a notorious monster back within the limit', function()
        xi.test.world:setSetting('map.NM_RESPAWN_MAX', 1800)
        player:gotoZone(xi.zone.ROLANBERRY_FIELDS)
        local simurgh = player.entities:get(zones[xi.zone.ROLANBERRY_FIELDS].mob.SIMURGH)
        simurgh:respawn()
        xi.test.world:tick()
        player:claimAndKillMob(simurgh, { waitForDespawn = true })
        xi.test.world:skipTime(900)
        xi.test.world:tick(xi.tick.SPAWN)
        simurgh.assert.no:isSpawned()

        xi.test.world:skipTime(1000)
        xi.test.world:tick(xi.tick.SPAWN)
        simurgh.assert:isSpawned()
    end)

    it('limits how long a lottery stays closed', function()
        xi.test.world:setSetting('map.NM_RESPAWN_MAX', 1800)
        assert(xi.mob.nmCooldown(7200) == 1800, 'Expected a long wait to be cut')
        assert(xi.mob.nmCooldown(600) == 600, 'Expected a short one to stay')
        xi.test.world:setSetting('map.NM_RESPAWN_MAX', 0)
        assert(xi.mob.nmCooldown(7200) == 7200, 'Expected no limit')
    end)
end)
