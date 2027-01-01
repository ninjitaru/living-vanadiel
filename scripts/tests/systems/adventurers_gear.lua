describe('Adventurers and their gear', function()
    local function nothing()
    end

    ---@type CClientEntityPair
    local player
    local adventurerId

    local gear   = xi.adventurers.gear
    local travel = xi.adventurers.travel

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

    local function meet(params)
        adventurerId = CreateAdventurer(
            {
                name        = 'Testadventurer',
                race        = xi.race.MITHRA,
                job         = params.job or xi.job.WAR,
                secondJob   = params.job or xi.job.WAR,
                courage     = 0,
                kindness    = 50,
                curiosity   = 0,
                patience    = 100,
                sociability = 50,
                zone        = params.zone,
                x           = params.x,
                y           = params.y,
                z           = params.z,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')

        player = xi.test.world:spawnPlayer({ zone = params.zone, level = params.level or 1 })
        player:setPos(params.x, params.y, params.z, 0)
        tickFor(3)
        adventurer():setLevel(params.level or 1)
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

    it('wear the best they carry', function()
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = 10 })
        for _, item in ipairs({ xi.item.BRONZE_HARNESS, xi.item.SCALE_MAIL, xi.item.BRONZE_CAP }) do
            adventurer():addItem({ id = item, silent = true })
        end

        expectWithin(20, 'Expected it to change clothes', function()
            return adventurer():getEquipID(xi.slot.BODY) == xi.item.SCALE_MAIL and
                adventurer():getEquipID(xi.slot.HEAD) == xi.item.BRONZE_CAP
        end)
    end)

    it('pick gear that suits the job', function()
        player = xi.test.world:spawnPlayer({ job = xi.job.WHM, level = 30 })
        local forHealer = gear.best(player, xi.slot.MAIN)
        assert(forHealer, 'Expected a weapon for a white mage')

        player = xi.test.world:spawnPlayer({ job = xi.job.THF, level = 30 })
        local forThief = gear.best(player, xi.slot.MAIN)
        assert(forThief, 'Expected a weapon for a thief')
        assert(forHealer.item ~= forThief.item, 'Expected different weapons')
    end)

    it('only wish for what their level can get', function()
        for _, level in ipairs({ 1, 20, 50, 75 }) do
            player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = level })
            local wishes = gear.wishes(player)
            assert(#wishes > 0, string.format('Expected wishes at level %u', level))
            for _, wish in ipairs(wishes) do
                assert(player:canEquipItem(wish.item, true), string.format('Expected to be able to wear %s', gear.itemName(wish.item)))
                assert(#gear.describeWay(player, wish.ways[1]) > 0, 'Expected to know how to get it')
            end
        end
    end)

    it('buy better gear by themselves', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45, level = 10 })
        adventurer():setGil(20000)
        local mind = AdventurerBody.mindOf(adventurerId)
        local wish = gear.chooseErrand(adventurer(), {}, mind.now, nothing)
        assert(wish and wish.way.kind == 'shop', 'Expected it to know a shop')
        local nearby = set{ xi.zone.SOUTHERN_SAN_DORIA, xi.zone.NORTHERN_SAN_DORIA, xi.zone.PORT_SAN_DORIA }
        assert(nearby[wish.way.zone], string.format('Expected a shop nearby, got %s', travel.zoneName(wish.way.zone)))

        -- It may have set off to hunt before it had any gil
        AdventurerBody.travelToZone(adventurerId, 0)
        mind.nextErrand = 0
        mind.notes.wish = nil

        -- It may leave for the next shop right after
        local gil
        expectWithin(300, string.format('Expected it to buy and wear %s', gear.itemName(wish.item)), function()
            local zone = AdventurerBody.whereIs(adventurerId)
            if zone ~= player:getZoneID() then
                player:gotoZone(zone)
            end

            local entity = GetPlayerByID(adventurerId)
            if entity and entity:getEquipID(wish.slot) == wish.item then
                gil = entity:getGil()
            end

            return gil ~= nil
        end)

        assert(gil < 20000, 'Expected it to pay')
    end)

    it('know what sparks are good for at the highest level', function()
        player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = 99, zone = xi.zone.SOUTHERN_SAN_DORIA })
        player:setCurrency('spark_of_eminence', 1234)
        local kinds = {}
        for _, way in ipairs(gear.ways(player, xi.item.EMINENT_VOULGE)) do
            kinds[way.kind] = gear.describeWay(player, way)
        end

        assert(kinds.sparks, 'Expected it to know who has it')
        assert(string.find(kinds.sparks, '7000 Sparks of Eminence', 1, true), kinds.sparks)
        assert(string.find(kinds.sparks, 'You have 1234', 1, true), kinds.sparks)
    end)

    it('trade sparks for the best of their level', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -85, y = 1, z = -45, level = 99 })
        adventurer():setCurrency('spark_of_eminence', 99999)
        adventurer():setGil(0)
        local mind = AdventurerBody.mindOf(adventurerId)
        local wish = gear.chooseErrand(adventurer(), {}, mind.now, nothing)
        assert(wish and wish.way.kind == 'sparks', string.format('Expected it to go for sparks, got %s', wish and wish.way.kind or 'nothing'))
        AdventurerBody.travelToZone(adventurerId, 0)
        mind.nextErrand = 0
        mind.notes.wish = nil
        expectWithin(300, 'Expected it to pay with sparks', function()
            local zone = AdventurerBody.whereIs(adventurerId)
            if zone ~= player:getZoneID() then
                player:gotoZone(zone)
            end

            local entity = GetPlayerByID(adventurerId)
            return entity ~= nil and entity:getCurrency('spark_of_eminence') < 99000
        end)
    end)

    it('take the fastest way they have unlocked', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA, level = 30 })
        player:setGil(10000)
        player:setPos(-100, -2, -45, 0)
        local pos  = { -100, -2, -45 }
        local walk = travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, pos, xi.zone.VALKURM_DUNES)
        assert(walk and walk.legs[1].kind == 'walk', 'Expected to walk at first')

        -- As if it had been to Selbina
        for index, point in pairs(xi.homepoint.points) do
            if point.dest[5] == xi.zone.SELBINA then
                player:addTeleport(xi.teleport.type.HOMEPOINT, index % 32, math.floor(index / 32))
            end
        end

        local fast = travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, pos, xi.zone.VALKURM_DUNES)
        assert(fast and fast.legs[1].kind == 'homepoint', 'Expected to use the home point')
        assert(fast.seconds < walk.seconds, 'Expected it to be faster')
        assert(fast.gil > 0, 'Expected it to cost gil')

        player:setGil(0)
        local poor = travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, pos, xi.zone.VALKURM_DUNES)
        assert(poor and poor.legs[1].kind == 'walk', 'Expected to walk without gil')
    end)

    it('know which exits cannot be reached on foot', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })
        local pos  = { -100, -2, -45 }
        local trip = travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, pos, xi.zone.RUAUN_GARDENS, { basic = true })
        assert(not trip, 'Expected no way to Sky without its key item')

        -- A cliff splits North Gustaberg, so coming straight from Konschtat does not lead to the mines
        local mines = travel.plan(player, xi.zone.SOUTHERN_SAN_DORIA, pos, xi.zone.PALBOROUGH_MINES, { basic = true })
        assert(mines, 'Expected a way to Palborough')
        local text = travel.describe(mines)
        assert(not string.find(text, 'Konschtat Highlands, North Gustaberg to', 1, true), text)
    end)

    it('take the home point themselves', function()
        meet({ zone = xi.zone.SOUTHERN_SAN_DORIA, x = -100, y = -2, z = -45, level = 30 })
        adventurer():setGil(5000)
        for index, point in pairs(xi.homepoint.points) do
            if point.dest[5] == xi.zone.SELBINA then
                adventurer():addTeleport(xi.teleport.type.HOMEPOINT, index % 32, math.floor(index / 32))
            end
        end

        local mind = AdventurerBody.mindOf(adventurerId)
        mind.nextErrand = mind.now + 10000
        mind.errand     = 'rest'
        assert(travel.go(adventurer(), xi.zone.SELBINA), 'Expected it to know a way')
        assert(adventurer():getGil() < 5000, 'Expected it to pay')

        expectWithin(150, 'Expected it to leave by the crystal', function()
            return not IsAdventurerOnline(adventurerId) or adventurer():getZoneID() ~= xi.zone.SOUTHERN_SAN_DORIA
        end)

        player:gotoZone(xi.zone.SELBINA)
        expectWithin(60, 'Expected it in Selbina', function()
            local entity = GetPlayerByID(adventurerId)
            return entity and entity:getZoneID() == xi.zone.SELBINA
        end)
    end)
end)
