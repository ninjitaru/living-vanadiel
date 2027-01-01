describe('Adventurers and the outcome of a fight', function()
    local tactics = xi.adventurers.tactics

    local function hits(list)
        local result = {}
        for _, hit in ipairs(list) do
            table.insert(result, { at = hit[1], damage = hit[2], extra = hit[3] or 0 })
        end

        return { hits = result }
    end

    -- Everyone hits now, or the same people make a skillchain that adds 900
    local now   = hits({ { 0, 300 }, { 0, 300 }, { 0, 300 } })
    local chain = hits({ { 2, 300 }, { 5.5, 600, 300 }, { 9, 900, 600 } })

    it('make a skillchain in a long fight', function()
        assert(tactics.pick(6000, 50, { now, chain }, math.huge) == chain)
    end)

    it('hit at once when that is enough', function()
        assert(tactics.pick(600, 50, { now, chain }, math.huge) == now)
    end)

    it('use a skillchain when only that kills', function()
        assert(tactics.pick(1300, 50, { now, chain }, math.huge) == chain)
    end)

    it('do what they still can when someone is about to fall', function()
        assert(tactics.pick(6000, 50, { now, chain }, 1) == now)
    end)

    it('go for the kill when it comes before someone falls', function()
        assert(tactics.pick(1300, 20, { now, chain }, 12) == chain)
    end)

    -----------------------------------
    -- To cure or to go on
    -----------------------------------

    local function person(id, hpp, tp)
        local maxHp = 1000
        return
        {
            getID = function()
                return id
            end,

            getHPP = function()
                return hpp
            end,

            getHP = function()
                return hpp * maxHp / 100
            end,

            getTP = function()
                return tp or 0
            end,

            isAlive = function()
                return true
            end,

            checkDistance = function()
                return 5
            end,
        }
    end

    -- A healer, and a friend who loses so much HP a second. hp is what the monster has left.
    local function battle(hp, friend, loses)
        local healer = person(1, 100)
        local fight  =
        {
            since   = 0,
            seenAt  = 10,
            hp      = hp,
            dealt   = { { at = 9, amount = 500 } },
            list    = { healer, friend },
            members = { [1] = { lost = {}, healed = {} }, [friend:getID()] = { lost = { { at = 9, amount = loses * 10 } }, healed = {} } },
            cures   = {},
        }
        return fight, healer
    end

    it('cure before they go on when the fight is long', function()
        local friend        = person(2, 40)
        local fight, healer = battle(8000, friend, 30)
        fight.choice        = { at = 10, ends = 160, kills = false, steps = { { who = 1 } } }
        assert(tactics.chooseCure(fight, healer, 60, 20, 10) == friend)
    end)

    it('finish it first when their own hit ends the fight in time', function()
        local friend        = person(2, 40)
        local fight, healer = battle(900, friend, 30)
        fight.choice        = { at = 10, ends = 4, kills = true, steps = { { who = 1 } } }
        assert(tactics.chooseCure(fight, healer, 60, 20, 10) == nil)
    end)

    it('cure when the others finish it without them', function()
        local friend        = person(2, 40)
        local fight, healer = battle(900, friend, 30)
        fight.choice        = { at = 10, ends = 4, kills = true, steps = { { who = 2 } } }
        assert(tactics.chooseCure(fight, healer, 60, 20, 10) == friend)
    end)

    it('cure when the kill would come too late', function()
        local friend        = person(2, 40)
        local fight, healer = battle(900, friend, 100)
        fight.choice        = { at = 10, ends = 4, kills = true, steps = { { who = 1 } } }
        local hurt, urgent  = tactics.chooseCure(fight, healer, 60, 20, 10)
        assert(hurt == friend and urgent, 'Expected an urgent cure')
    end)

    it('do not cure the same one twice', function()
        local friend        = person(2, 40)
        local fight, healer = battle(8000, friend, 30)
        tactics.claimCure(fight, person(3, 100), friend, 10, 3)
        assert(tactics.chooseCure(fight, healer, 60, 20, 10) == nil)
        assert(tactics.chooseCure(fight, healer, 60, 20, 15) == friend)
    end)
end)
