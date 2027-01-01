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

    it('gives every ingredient and the crystal back when a craft fails', function()
        for _ = 1, 10 do
            failAtMantle()
            assert(player:getItemCount(xi.item.SPOOL_OF_WOOL_THREAD) == 1)
            assert(player:getItemCount(xi.item.BEHEMOTH_HIDE) == 1)
            assert(player:getItemCount(xi.item.ICE_CRYSTAL) == 1)
            player:delContainerItems(xi.inv.INVENTORY)
        end
    end)

    it('makes five times as much on a critical success', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 100)
        player:setSkillLevel(xi.skill.WOODWORKING, 10)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(crystal, { log })
        assert(player:getItemCount(lumber) == 5, string.format('made %u', player:getItemCount(lumber)))
        player.assert.no:hasItem(crystal)
    end)

    it('makes the usual amount without one', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 0)
        player:setSkillLevel(xi.skill.WOODWORKING, 10)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(crystal, { log })
        assert(player:getItemCount(lumber) == 1)
    end)

    it('gives equipment three big bonuses and keeps the name of its maker', function()
        xi.test.world:setSetting('map.CRAFT_CRITICAL_CHANCE', 100)
        player:setSkillLevel(xi.skill.LEATHERCRAFT, 700)
        player:setMod(xi.mod.SYNTH_SUCCESS_RATE, 100)
        xi.test.world:setSeed(1)
        craft(xi.item.GLACIER_CRYSTAL, { xi.item.SPOOL_OF_WOOL_THREAD, xi.item.BEHEMOTH_HIDE })

        -- Only the better crystals write the maker's name on it
        local mantle = player:findItem(xi.item.BEHEMOTH_MANTLE)
        assert(mantle, 'no mantle')
        local seen  = {}
        local level = mantle:getReqLvl()
        for slot = 1, 3 do
            local augment = mantle:getExData().augments[slot]
            assert(augment and augment.id > 0, string.format('no bonus %u', slot))
            assert(not seen[augment.id], 'the same bonus twice')
            assert(augment.value + 1 >= 4 + math.floor(level / 6) or augment.id <= 12, string.format('only %u', augment.value + 1))
            seen[augment.id] = true
        end

        local chain = mantle:getExData().augments[4]
        assert(chain.id == 332 and chain.value + 1 >= 2, 'no bonus for skillchains')
        player:setLevel(99)
        player:equipItem(xi.item.BEHEMOTH_MANTLE, nil, xi.slot.BACK)
        assert(player:getMod(xi.mod.SKILLCHAINDMG) == (chain.value + 1) * 100, string.format('it does not count: %u', player:getMod(xi.mod.SKILLCHAINDMG)))
        assert(mantle:getSignature() == player:getName(), 'the maker is not on it')
    end)
end)
