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
