describe('Adventurers find their way', function()
    ---@type CClientEntityPair
    local player
    local adventurerId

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

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        adventurerId = 0
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    it('know that monsters live outside of cities', function()
        assert(not AdventurerAtlas.isWild(xi.zone.SOUTHERN_SAN_DORIA), 'Expected a city not to be wild')
        assert(AdventurerAtlas.isWild(xi.zone.WEST_RONFAURE), 'Expected fields to be wild')
        assert(AdventurerAtlas.isWild(xi.zone.KING_RANPERRES_TOMB), 'Expected a dungeon to be wild')

        for _, city in ipairs({ xi.zone.SOUTHERN_SAN_DORIA, xi.zone.BASTOK_MINES, xi.zone.WINDURST_WOODS, xi.zone.LOWER_JEUNO }) do
            for level = 1, 75 do
                assert(not AdventurerAtlas.isHuntingGround(city, level), string.format('Expected no hunting in city %u', city))
            end
        end
    end)

    it('know the closest hunting ground from every starting city', function()
        local near =
        {
            [xi.zone.SOUTHERN_SAN_DORIA] = set{ xi.zone.EAST_RONFAURE, xi.zone.WEST_RONFAURE },
            [xi.zone.PORT_SAN_DORIA    ] = set{ xi.zone.EAST_RONFAURE, xi.zone.WEST_RONFAURE },
            [xi.zone.BASTOK_MINES      ] = set{ xi.zone.SOUTH_GUSTABERG, xi.zone.NORTH_GUSTABERG, xi.zone.ZERUHN_MINES },
            [xi.zone.WINDURST_WOODS    ] = set{ xi.zone.EAST_SARUTABARUTA, xi.zone.WEST_SARUTABARUTA },
        }

        for city, expected in pairs(near) do
            local ground = AdventurerAtlas.findHuntingGround(city, 1)
            assert(expected[ground], string.format('From %u they would hunt in %u', city, ground))
        end
    end)

    it('move on to harder zones as they level up', function()
        for _, level in ipairs({ 1, 5, 10, 15, 20, 30, 40, 50 }) do
            local ground = AdventurerAtlas.findHuntingGround(xi.zone.SOUTHERN_SAN_DORIA, level)
            assert(ground ~= 0, string.format('Expected somewhere to hunt at level %u', level))
            assert(#AdventurerAtlas.findRoute(xi.zone.SOUTHERN_SAN_DORIA, ground) > 0, 'Expected a way there')
        end

        assert(not AdventurerAtlas.isHuntingGround(xi.zone.WEST_RONFAURE, 30), 'Expected Ronfaure to be too easy at level 30')
    end)

    it('know where to find a certain monster', function()
        assert(AdventurerAtlas.findMonster(xi.zone.SOUTHERN_SAN_DORIA, 'Orcish_Fodder') ~= 0, 'Expected orcs near San d\'Oria')
        assert(AdventurerAtlas.isWild(AdventurerAtlas.findMonster(xi.zone.WINDURST_WOODS, 'Orcish_Fodder')), 'Expected orcs to be findable from Windurst')
        assert(AdventurerAtlas.findMonster(xi.zone.WINDURST_WOODS, 'No_Such_Monster') == 0, 'Expected no place for a made up monster')
    end)

    local function createInCity()
        adventurerId = CreateAdventurer(
            {
                name      = 'Testadventurer',
                job       = xi.job.WAR,
                courage   = 100,
                curiosity = 0,
                zone      = xi.zone.SOUTHERN_SAN_DORIA,
                x         = -100,
                y         = -2,
                z         = -45,
            })
    end

    it('decide by themselves to walk out of the city and hunt', function()
        createInCity()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })
        player:setPos(-100, -2, -45, 0)
        tickFor(5)
        assert(IsAdventurerOnline(adventurerId), 'Expected it to be in the city')

        -- Nobody tells it where to go
        expectWithin(3000, 'Expected it to leave the city', function()
            return not IsAdventurerOnline(adventurerId)
        end)

        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not walk to its exit'), line)
        end

        -- Follow it out. It must be there and find something to fight.
        local ground = AdventurerBody.whereIs(adventurerId)
        assert(AdventurerAtlas.isHuntingGround(ground, 1), 'Expected it to go somewhere to hunt')
        player:gotoZone(ground)
        expectWithin(10, 'Expected it to have arrived outside', function()
            return IsAdventurerOnline(adventurerId)
        end)

        assert(GetPlayerByID(adventurerId):getZoneID() == ground, 'Expected it in the hunting ground')
        expectWithin(3000, 'Expected it to find a monster', function()
            local zone = AdventurerBody.whereIs(adventurerId)
            if zone ~= player:getZoneID() then
                player:gotoZone(zone)
            end

            local entity = GetPlayerByID(adventurerId)
            return entity and entity:isEngaged()
        end)
    end)

    it('travel while nobody is watching', function()
        createInCity()
        AdventurerBody.travelToZone(adventurerId, xi.zone.LA_THEINE_PLATEAU)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.BASTOK_MINES })

        local legs = #AdventurerAtlas.findRoute(xi.zone.SOUTHERN_SAN_DORIA, xi.zone.LA_THEINE_PLATEAU)
        assert(legs >= 2, 'Expected more than one zone to cross')
        tickFor(2)
        for _ = 1, legs do
            xi.test.world:skipTime(301)
            tickFor(1)
        end

        player:gotoZone(xi.zone.LA_THEINE_PLATEAU)
        expectWithin(10, 'Expected it to have arrived', function()
            return IsAdventurerOnline(adventurerId)
        end)

        assert(GetPlayerByID(adventurerId):getZoneID() == xi.zone.LA_THEINE_PLATEAU, 'Expected it in La Theine')
    end)
end)
