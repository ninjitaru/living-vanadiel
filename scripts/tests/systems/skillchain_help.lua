describe('Skillchain help', function()
    ---@type CClientEntityPair
    local player
    local mob
    local lines
    local bars

    local help = xi.skillchainHelp

    -- Everything the help shows is kept here
    local function tickFor(seconds)
        for _ = 1, math.ceil(seconds / 0.4) do
            xi.test.world:tick()
        end

        for _, packet in pairs(player.packets:getIncoming()) do
            if packet.type == 0x017 then
                local chars = {}
                for index = 0, packet.size - 1 do
                    local byte = packet.data[index]
                    if byte and byte >= 0x20 and byte < 0x7F then
                        table.insert(chars, string.char(byte))
                    end
                end

                local text = table.concat(chars)
                if string.find(text, '[Chain]', 1, true) then
                    table.insert(lines, text)
                end
            end
        end

        player.packets:clear()
    end

    local function said(part)
        for _, line in ipairs(lines) do
            if string.find(line, part, 1, true) then
                return true
            end
        end

        return false
    end

    local function arm(job, weapon, level)
        local one = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE, job = job, level = level })
        one:addItem(weapon)
        one:equipItem(weapon, nil, xi.slot.MAIN)
        for skill = 1, 12 do
            one:setSkillLevel(skill, 3000)
        end

        one:setLevel(level)
        help.start(one)
        return one
    end

    local function prepare(job, weapon, level)
        player = arm(job, weapon, level)
        mob    = player.entities:moveTo('Wild_Rabbit')
        mob:respawn()
        mob:setMobLevel(80)
        mob:setUnkillable(true)
        mob:setMobMod(xi.mobMod.NO_MOVE, 1)
        stub('xi.combat.physicalHitRate.getPhysicalHitRate', 1)
        player.actions:engage(mob)
        tickFor(4)
        lines = {}
        bars  = nil
    end

    local function strike(skill)
        mob:setHP(mob:getMaxHP())
        player:setHP(player:getMaxHP())
        player.entities:moveTo(mob:getID())
        if not player:isEngaged() then
            player.actions:engage(mob)
            tickFor(1)
        end

        local before = SkillchainInfo.window(mob)
        player:setTP(1000)
        for _ = 1, 10 do
            if player:getTP() >= 1000 then
                player.actions:useWeaponskill(mob, skill)
            end

            tickFor(0.4)
            local window = SkillchainInfo.window(mob)
            if window and (not before or window.closesIn > before.closesIn) then
                return
            end

            before = window
        end

        error('Expected the weapon skill to hit')
    end

    -- The game client only knows what it is sent
    local function watchBars()
        local build  = help.bars
        local update = help.update
        local who

        -- Players of earlier tests are still around
        stub('xi.skillchainHelp.update', function(one)
            who = one:getID()
            update(one)
        end)

        stub('xi.skillchainHelp.bars', function(...)
            local made = build(...)
            if who == player:getID() then
                bars = made
            end

            return made
        end)
    end

    -- Or they would claim the same monster in the next test
    after_each(function()
        mob:setUnkillable(false)
        mob:setMobMod(xi.mobMod.NO_MOVE, 0)
        mob:despawn()
        player:gotoZone(xi.zone.EAST_RONFAURE)
    end)

    it('knows what two weapon skills make', function()
        local cases =
        {
            { xi.weaponskill.TACHI_ENPI,    xi.weaponskill.TACHI_HOBAKU  },
            { xi.weaponskill.TACHI_GOTEN,   xi.weaponskill.TACHI_KAGERO  },
            { xi.weaponskill.TACHI_GEKKO,   xi.weaponskill.TACHI_YUKIKAZE },
            { xi.weaponskill.TACHI_KASHA,   xi.weaponskill.TACHI_GEKKO   },
            { xi.weaponskill.TACHI_JINPU,   xi.weaponskill.TACHI_ENPI    },
            { xi.weaponskill.TACHI_KAGERO,  xi.weaponskill.TACHI_JINPU   },
            { xi.weaponskill.TACHI_FUDO,    xi.weaponskill.TACHI_FUDO    },
        }

        prepare(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        mob:setMobLevel(1)
        local linked = 0
        for _, case in ipairs(cases) do
            tickFor(5)
            mob:delStatusEffect(xi.effect.SKILLCHAIN)
            mob:setHP(mob:getMaxHP())
            local chain, level = SkillchainInfo.combine(case[1], case[2])
            player.actions:skillchain(mob, case[1], case[2])

            local window = SkillchainInfo.window(mob)
            assert(window, 'Expected the last weapon skill to leave something open')
            assert(window.level == level, string.format('%u and %u: expected level %u, got %u', case[1], case[2], level, window.level))
            if level > 0 then
                linked = linked + 1
                assert(window.type == chain, string.format('%u and %u: expected type %u, got %u', case[1], case[2], chain, window.type))
            end
        end

        assert(linked >= 3, string.format('Expected more of these to link than %u', linked))
    end)

    it('tells the multiplier the game uses', function()
        prepare(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        for level = 1, 4 do
            for count = 1, 5 do
                local times = xi.combat.skillchain.getMultiplier(level, count)
                assert(times >= 0.5 and times <= 2.7, string.format('level %u, step %u: %.2f', level, count, times))
            end
        end

        for element = xi.element.FIRE, xi.element.DARK do
            local told = xi.spells.damage.getMagicBurstMultiplier(player, mob, element, 1)
            local real = xi.spells.damage.calculateIfMagicBurst(player, mob, element, 1) * xi.spells.damage.calculateIfMagicBurstBonus(player, mob, xi.magic.spell.STONE, xi.skill.ELEMENTAL_MAGIC, element)
            assert(math.abs(told - real) < 0.001, string.format('element %u: told %.2f, but it is %.2f', element, told, real))
        end
    end)

    it('shows which weapon skill makes what, and how much it adds', function()
        prepare(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        watchBars()
        strike(xi.weaponskill.TACHI_ENPI)
        tickFor(1)
        assert(said('Wait 3 seconds, then '), 'Expected a line about the next weapon skill')
        assert(bars and string.find(bars[1].title, '^WAIT'), 'Expected the bars to say wait')
        assert(#bars >= 2 and string.find(bars[2].title, '%+%d+$'), 'Expected a weapon skill with its bonus')

        tickFor(4)
        assert(string.find(bars[1].title, '^NOW!'), string.format('Expected the bars to say now, got %s', bars[1].title))
        for _, bar in ipairs(bars) do
            assert(#bar.title <= 16, string.format('"%s" does not fit', bar.title))
            assert(bar.value >= 0 and bar.value <= 100, string.format('%s: %d', bar.title, bar.value))
        end

        tickFor(8)
        assert(player:getLocalVar('[Chains]bars') == 0, 'Expected the bars to be gone once it is over')
    end)

    it('shows what a magic burst is worth', function()
        prepare(xi.job.RDM, xi.item.BRONZE_SWORD, 50)
        watchBars()
        mob:addStatusEffect(xi.effect.SKILLCHAIN, { power = xi.skillchainType.DISTORTION, tier = 2, subPower = 1, duration = 9, origin = player })
        tickFor(2)
        assert(said('Distortion! Burst within'), 'Expected a line about the magic burst')
        assert(said(string.format('Ice x%.2f', xi.spells.damage.getMagicBurstMultiplier(player, mob, xi.element.ICE, 1))), table.concat(lines, ' / '))

        local found = false
        for _, bar in ipairs(bars or {}) do
            found = found or string.find(bar.title, '^MB ') ~= nil
        end

        assert(found, 'Expected a bar with the magic burst')
    end)

    it('tells why it did not work', function()
        prepare(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        strike(xi.weaponskill.TACHI_FUDO)
        tickFor(4)
        assert(SkillchainInfo.link(mob, xi.weaponskill.TACHI_KAGERO) == 0, 'precondition: these two do not link')
        strike(xi.weaponskill.TACHI_KAGERO)
        assert(said('does not link'), table.concat(lines, ' / '))

        -- Someone else goes right after that
        local first = player
        player      = arm(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        first.actions:inviteToParty(player)
        player.actions:acceptPartyInvite()
        player.entities:moveTo(mob:getID())
        player.actions:engage(mob)
        tickFor(4)
        local second = player
        player       = first
        strike(xi.weaponskill.TACHI_FUDO)
        player = second
        tickFor(0.4)
        lines = {}
        strike(xi.weaponskill.TACHI_FUDO)
        assert(said('Too early!'), table.concat(lines, ' / '))
        first:gotoZone(xi.zone.EAST_RONFAURE)
    end)

    it('stays quiet when a player turned it off', function()
        prepare(xi.job.SAM, xi.item.MASAMUNE_99, 99)
        watchBars()
        help.setMode(player, help.mode.OFF)
        strike(xi.weaponskill.TACHI_ENPI)
        tickFor(3)
        assert(#lines == 0 and not bars, string.format('Expected nothing, got %s and %s', table.concat(lines, ' / '), bars and 'bars' or 'no bars'))

        help.setMode(player, help.mode.CHAT)
        tickFor(10)
        strike(xi.weaponskill.TACHI_ENPI)
        tickFor(3)
        assert(#lines > 0 and not bars, 'Expected only chat')
        assert(player:getCharVar('[Chains]mode') == help.mode.CHAT, 'Expected it to be remembered')
    end)
end)
