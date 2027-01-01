-----------------------------------
-- After the highest level: merit points and job points.
-----------------------------------

describe('Adventurers at the highest level', function()
    ---@type CClientEntityPair
    local player
    local id

    local growth = xi.adventurers.growth

    local function arrive(job, level)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SELBINA, job = xi.job.WAR, level = level })
        DeleteAdventurer(GetAdventurerId('Growa') or 0)
        id     = CreateAdventurer({ name = 'Growa', job = job, secondJob = xi.adventurers.roles.bestSupport(job), race = 1, level = level, zone = player:getZoneID(), x = player:getXPos(), y = player:getYPos(), z = player:getZPos() })
        for _ = 1, 50 do
            xi.test.world:tick()
            player.packets:clear()
            if GetPlayerByID(id) then
                break
            end
        end

        return assert(GetPlayerByID(id), 'precondition: it is there')
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.MAX_LEVEL', 99)
    end)

    after_each(function()
        DeleteAdventurer(id)
    end)

    it('have a wish list for every job, with nothing twice', function()
        arrive(xi.job.WAR, 10)
        for job = xi.job.WAR, xi.job.RUN do
            local one =
            {
                getMainJob = function()
                    return job
                end,
            }

            for _, list in ipairs({ growth.meritsFor(one), growth.jobPointsFor(one) }) do
                local seen = {}
                for _, wish in ipairs(list) do
                    assert(wish and not seen[wish], string.format('Expected job %u to ask for everything once, but %s comes twice', job, tostring(wish)))
                    seen[wish] = true
                end
            end
        end
    end)

    it('spend what they earned on what suits their job', function()
        local one = arrive(xi.job.WAR, 99)
        assert(one and one:getMainLvl() == 99, 'precondition: it is level 99')
        growth.grow(one, 200)
        assert(one:getMerit(xi.merit.DOUBLE_ATTACK_RATE) > 0, 'Expected merits in double attack')
        assert(one:getMerit(xi.merit.UPHEAVAL) > 0, 'Expected merits in its weapon skill')
        assert(one:getJobPointLevel(xi.jp.DOUBLE_ATTACK_EFFECT) == 20, 'Expected all job points in double attack')
        assert(one:getMeritCount() <= 30, 'Expected it not to hoard')
    end)

    it('do nothing of it before they are good enough', function()
        local one = arrive(xi.job.WAR, 50)
        growth.grow(one, 200)
        assert(one:getMeritCount() == 0, 'Expected no merit points at level 50')
        assert(not one:hasKeyItem(xi.keyItem.LIMIT_BREAKER), 'Expected it not to break its limits yet')
    end)
end)
