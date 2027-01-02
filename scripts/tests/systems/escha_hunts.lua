describe('Strong monsters in Escha - Ru\'Aun', function()
    ---@type CClientEntityPair
    local player

    local hunts = xi.eschaHunts

    local function find(name)
        for _, mob in ipairs(player:getZone():queryEntitiesByName(name)) do
            if mob:isSpawned() then
                return mob
            end
        end
    end

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.ESCHA_RUAUN, job = xi.job.WAR, level = 99 })

        -- Another test may have beaten some of them
        for name, _ in pairs(hunts.monsters) do
            local mob = player:getZone():queryEntitiesByName(name)[1]
            if not mob:isSpawned() or not mob:isAlive() then
                mob:spawn()
            end
        end
    end)

    it('wait at their marks, one of each', function()
        for name, hunt in pairs(hunts.monsters) do
            local count = 0
            for _, mob in ipairs(player:getZone():queryEntitiesByName(name)) do
                count = count + (mob:isSpawned() and 1 or 0)
            end

            assert(count == 1, string.format('Expected one %s, got %u', name, count))
            local mob = find(name)
            local pos = mob:getPos()
            assert(math.abs(pos.x - hunt.at[1]) < 25 and math.abs(pos.z - hunt.at[3]) < 25, string.format('Expected %s at its mark, got %d %d %d', name, pos.x, pos.y, pos.z))
            assert(mob:getZone():isNavigablePoint(pos), string.format('Expected %s where people can walk', name))
            assert(mob:getMaxHP() >= 50000, string.format('Expected %s to be strong, got %u', name, mob:getMaxHP()))
        end
    end)

    it('leave people alone until they attack', function()
        local mob = find('Pakecet')
        player:setPos(mob:getXPos() + 3, mob:getYPos(), mob:getZPos(), 0)
        for _ = 1, 25 do
            xi.test.world:tick()
        end

        assert(not mob:isEngaged(), 'Expected it to wait')
    end)

    -- What they have besides the ore is an idea of this fork, see docs/living-adventurers/not-the-real-game.md
    it('drop the rare materials, each its own, and Kouryu one of all', function()
        xi.test.world:setSetting('map.DROP_RATE_MULTIPLIER', 3)
        xi.test.world:setSetting('map.DROP_RATE_MINIMUM', 10)
        local kills     = 60
        local materials =
        {
            ['Pakecet'     ] = xi.item.SEALORD_SKIN,
            ['Genbu'       ] = xi.item.PIECE_OF_STAGHORN_CORAL,
            ['Seiryu'      ] = xi.item.VIAL_OF_BELLADONNA_SAP,
            ['Suzaku'      ] = xi.item.SCARLETITE_INGOT,
            ['Byakko'      ] = xi.item.ORMOLU_INGOT,
            ['Ark_Angel_MR'] = xi.item.SQUARE_OF_SERICA_CLOTH,
            ['Ark_Angel_EV'] = xi.item.SQUARE_OF_PENELOPES_CLOTH,
        }

        player:setUnkillable(true)
        local function beat(name)
            local mob = player:getZone():queryEntitiesByName(name)[1]
            player:delContainerItems(xi.inv.INVENTORY)
            if not mob:isSpawned() then
                mob:spawn()
            end

            player:claimAndKillMob(mob, { waitForDespawn = true })
        end

        for name, material in pairs(materials) do
            local count = 0
            for _ = 1, kills do
                beat(name)
                count = count + (player:hasItem(material) and 1 or 0)
            end

            -- 45 in 100
            assert(count >= kills * 0.22 and count <= kills * 0.7, string.format('Expected it from %s now and then, got %u', name, count))
        end

        local seen = {}
        for _ = 1, kills do
            beat('Kouryu')
            local count = 0
            for _, material in pairs(materials) do
                if player:hasItem(material) then
                    count          = count + 1
                    seen[material] = true
                end
            end

            assert(count == 1 and player:hasItem(xi.adventurers.gear.eschiteOre), string.format('Expected the ore and one material, got %u', count))
        end

        for name, material in pairs(materials) do
            assert(seen[material], string.format('Expected what %s has from Kouryu as well', name))
        end
    end)

    it('give everyone in the party their points, and come back', function()
        local friend = xi.test.world:spawnPlayer({ zone = xi.zone.ESCHA_RUAUN, job = xi.job.WHM, level = 99 })
        player.actions:inviteToParty(friend)
        friend.actions:acceptPartyInvite()
        xi.test.world:tick()
        assert(player:getPartySize() == 2, 'Expected a party')
        local mob = find('Kouryu')
        player:claimAndKillMob(mob)
        xi.test.world:tick()
        assert(player:getCurrency('domain_points') == 150, string.format('Expected 150 points, got %u', player:getCurrency('domain_points')))
        assert(friend:getCurrency('domain_points') == 150, string.format('Expected 150 points for the friend, got %u', friend:getCurrency('domain_points')))
        local wait = mob:getRespawnTime()
        assert(wait > 500 and wait <= xi.settings.main.ESCHA_HUNT_RESPAWN, string.format('Expected it to come back, got %u', wait))
    end)
end)
