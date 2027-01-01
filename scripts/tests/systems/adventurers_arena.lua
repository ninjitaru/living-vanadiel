-----------------------------------
-- Adventurers in battlefields: whom to fight first and when to wait.
-----------------------------------

describe('Adventurers in a battlefield', function()
    local arena = xi.adventurers.arena

    local function nobody()
        return false
    end

    -- Only what the choice looks at
    local function monster(name, away, hpp)
        return
        {
            away = away,

            getName = function()
                return name
            end,

            getHPP = function()
                return hpp or 100
            end,

            hasStatusEffect = nobody,
            getUntargetable = nobody,
            isSpawned       = function()
                return true
            end,

            isAlive = function()
                return true
            end,
        }
    end

    local function someoneAmong(monsters)
        return
        {
            checkDistance = function(_, mob)
                return mob.away
            end,

            getBattlefield = function()
                return
                {
                    getMobs = function()
                        return monsters
                    end,
                }
            end,
        }
    end

    local function party(...)
        local list = {}
        for _, hpp in ipairs({ ... }) do
            table.insert(list,
                {
                    getHPP = function()
                        return hpp
                    end,
                })
        end

        return { list = list }
    end

    it('fight the closest one when it does not matter', function()
        local near = monster('Goblin', 3)
        assert(arena.pick(someoneAmong({ monster('Goblin', 9), near })) == near)
    end)

    it('leave alone what comes back at once', function()
        local plates = monster('Exoplates', 12)
        assert(arena.pick(someoneAmong({ monster('Orbital', 2), plates })) == plates)
    end)

    it('go for the black mage first', function()
        local mage = monster('Triarius_V-VIII', 20)
        assert(arena.pick(someoneAmong({ monster('Centurio_V-III', 2), monster('Princeps_V-XI', 5), mage })) == mage)
    end)

    it('wait for the healers before something that hits everyone', function()
        local plates = monster('Exoplates', 3, 40)
        assert(arena.shouldWait(plates, party(100, 50), 0, true), 'Expected them to wait')
        assert(not arena.shouldWait(plates, party(100, 90), 0, true), 'Expected them to go on once everyone is ready')
        assert(not arena.shouldWait(plates, party(100, 50), 0, false), 'Expected them to go on when nobody can heal')
        assert(not arena.shouldWait(monster('Exoplates', 3, 55), party(100, 50), 0, true), 'Expected them to go on far from a mark')
        assert(not arena.shouldWait(monster('Goblin', 3, 40), party(100, 50), 0, true), 'Expected them to go on with any other')

        local battle = party(100, 50)
        assert(arena.shouldWait(plates, battle, 0, true), 'Expected them to wait')
        assert(not arena.shouldWait(plates, battle, 60, true), 'Expected them to go on after a while')
    end)
end)
