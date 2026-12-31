describe('Craft rules of this fork', function()
    ---@type CClientEntityPair
    local player

    local crystal = xi.item.WIND_CRYSTAL
    local log     = xi.item.ARROWWOOD_LOG
    local lumber  = xi.item.PIECE_OF_ARROWWOOD_LUMBER

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SOUTHERN_SAN_DORIA })
        player:changeContainerSize(xi.inv.INVENTORY, 80)
        player:setMod(xi.mod.SYNTH_SPEED_WOODWORKING, 17000)
        player:setMod(xi.mod.SYNTH_SPEED_LEATHERCRAFT, 17000)
    end)

    local function craft(withCrystal, ingredients)
        assert(player:addItems({ withCrystal, unpack(ingredients) }))
        player.actions:craft(withCrystal, ingredients)
        xi.test.world:skipTime(15)
        xi.test.world:skipTime(15)
    end

    -- Behemoth Mantle, 11 levels under the recipe, so it always fails
    local function failAtMantle()
        player:setSkillLevel(xi.skill.LEATHERCRAFT, 590)
        craft(xi.item.ICE_CRYSTAL, { xi.item.SPOOL_OF_WOOL_THREAD, xi.item.BEHEMOTH_HIDE })
        player.assert.no:hasItem(xi.item.BEHEMOTH_MANTLE)
    end

    it('gives every ingredient back when a craft fails, but not the crystal', function()
        for _ = 1, 10 do
            failAtMantle()
            assert(player:getItemCount(xi.item.SPOOL_OF_WOOL_THREAD) == 1)
            assert(player:getItemCount(xi.item.BEHEMOTH_HIDE) == 1)
            player.assert.no:hasItem(xi.item.ICE_CRYSTAL)
            player:delContainerItems(xi.inv.INVENTORY)
        end
    end)

    it('makes twice as much on a critical success', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 100)
        player:setSkillLevel(xi.skill.WOODWORKING, 10)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(crystal, { log })
        assert(player:getItemCount(lumber) == 2, string.format('made %u', player:getItemCount(lumber)))
    end)

    it('makes the usual amount without one', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 0)
        player:setSkillLevel(xi.skill.WOODWORKING, 10)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(crystal, { log })
        assert(player:getItemCount(lumber) == 1)
    end)

    it('gives equipment a bonus and keeps the name of its maker', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 100)
        player:setSkillLevel(xi.skill.LEATHERCRAFT, 700)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(xi.item.GLACIER_CRYSTAL, { xi.item.SPOOL_OF_WOOL_THREAD, xi.item.BEHEMOTH_HIDE })

        -- Only the better crystals write the maker's name on it
        local mantle = player:findItem(xi.item.BEHEMOTH_MANTLE)
        assert(mantle, 'no mantle')
        local augment = mantle:getExData().augments[1]
        assert(augment and augment.id > 0, 'no bonus')
        assert(mantle:getSignature() == player:getName(), 'the maker is not on it')
    end)
end)
