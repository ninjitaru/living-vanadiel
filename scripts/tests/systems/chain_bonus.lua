describe('Equipment that makes skillchains and magic bursts stronger', function()
    ---@type CClientEntityPair
    local player

    ---@type CTestEntity
    local mob

    local bonus = xi.chainBonus

    -- How many times the damage of the last hit a skillchain does
    local function measure(level, count)
        mob:delStatusEffect(xi.effect.SKILLCHAIN)
        mob:setHP(mob:getMaxHP())
        mob:addStatusEffect(xi.effect.SKILLCHAIN, { power = xi.skillchainType.LIGHT_II, tier = level, subPower = count, duration = 9, origin = player })
        return xi.combat.skillchain.calculateSkillchainDamage(player, mob, 1000) / 1000
    end

    local function wear(itemId, slot)
        player:unequipItem(slot)
        player:addItem({ id = itemId, silent = true })
        player:equipItem(itemId, nil, slot)
        assert(player:getEquipID(slot) == itemId, string.format('precondition: they should wear %u', itemId))
    end

    before_each(function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.SAM, level = 99 })
        player:setUnkillable(true)
        mob = player.entities:moveTo('Wild_Rabbit')
        mob:respawn()
        mob:setUnkillable(true)
        stub('xi.spells.damage.calculateDayAndWeather', 1)

        -- What a job and a monster bring along
        player:setMod(xi.mod.SKILLCHAINBONUS, 0)
        for element = xi.element.FIRE, xi.element.DARK do
            mob:setMod(xi.data.element.getElementalResistanceRankModifier(element), 0)
        end
    end)

    after_each(function()
        mob:setUnkillable(false)
        mob:despawn()
    end)

    it('takes level 4 on the fifth from 2.7 to 12.7 times with the last stage of an ultimate weapon', function()
        local usual = measure(4, 5)
        assert(math.abs(usual - 2.7) < 0.01, string.format('without: %.2f', usual))

        wear(xi.item.AMANOMURAKUMO_119_III, xi.slot.MAIN)
        local most = measure(4, 5)
        assert(math.abs(most - 12.69) < 0.02, string.format('with: %.2f', most))

        -- A weak skillchain stays weak, so the long one is still worth the effort
        assert(math.abs(measure(1, 1) - 0.5 * 4.7) < 0.02, string.format('the weakest: %.2f', measure(1, 1)))
    end)

    it('gives more with every stage, and the last one is the biggest step', function()
        local stages =
        {
            xi.item.AMANOMURAKUMO_75, xi.item.AMANOMURAKUMO_80, xi.item.AMANOMURAKUMO_85, xi.item.AMANOMURAKUMO_90, xi.item.AMANOMURAKUMO_95,
            xi.item.AMANOMURAKUMO_99, xi.item.AMANOMURAKUMO_99_II, xi.item.AMANOMURAKUMO_119, xi.item.AMANOMURAKUMO_119_II, xi.item.AMANOMURAKUMO_119_III,
        }

        local before = 0
        local step   = 0
        local last   = 0
        for index, itemId in ipairs(stages) do
            local now = bonus.ofItem(itemId)
            assert(now > before, string.format('stage %u gives %u after %u', index, now, before))
            step   = math.max(step, last)
            last   = index > 1 and now - before or 0
            before = now
        end

        assert(before == bonus.most, 'the last one should give the most')
        assert(last > step, string.format('the last step is %u, another one %u', last, step))
    end)

    it('gives casters the same for a magic burst', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = xi.job.BLM, level = 99 })
        local usual = xi.spells.damage.getMagicBurstMultiplier(player, mob, xi.element.THUNDER, 5)
        wear(xi.item.LAEVATEINN_119_III, xi.slot.MAIN)
        local most = xi.spells.damage.getMagicBurstMultiplier(player, mob, xi.element.THUNDER, 5)

        -- 1.25 for a burst, 0.6 for a monster without a weakness and 0.5 for the fifth link
        assert(math.abs((most - usual) / 2.35 - 3.7) < 0.01, string.format('%.2f to %.2f', usual, most))
    end)

    it('counts only the best weapon, and nothing that is above their level', function()
        wear(xi.item.AMANOMURAKUMO_119_III, xi.slot.MAIN)
        assert(bonus.skillchain(player) == bonus.most)
        player:setLevel(50)
        assert(bonus.skillchain(player) == 0, 'Expected nothing from a weapon for level 99')
    end)

    it('can be switched off', function()
        wear(xi.item.AMANOMURAKUMO_119_III, xi.slot.MAIN)
        xi.test.world:setSetting('main.ENABLE_CHAIN_BONUS', false)
        assert(math.abs(measure(4, 5) - 2.7) < 0.01)
    end)

    it('has a best weapon for every five levels, each better than the last', function()
        local best = {}
        for itemId, entry in pairs(require('scripts/globals/chain_bonus_items')) do
            local item = GetReadOnlyItem(itemId)
            if
                item and
                item:isType(xi.itemType.WEAPON) and
                entry[2] < 150 and
                entry[1] < 99
            then
                local step = math.floor((entry[1] - 1) / 5)
                best[step] = math.max(best[step] or 0, entry[2])
            end
        end

        for step = 0, 18 do
            assert(best[step] and best[step] > (best[step - 1] or 0), string.format('level %u gives %s', step * 5 + 1, tostring(best[step])))
        end
    end)
end)
