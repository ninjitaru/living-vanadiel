---@diagnostic disable: undefined-field
local ffi = require('ffi')

ffi.cdef [[
    typedef struct {
        uint16_t id : 9;
        uint16_t size : 7;
        uint16_t sync;
        uint8_t  Kind;
        uint8_t  unknown00;
        char     Str[128];
    } ADVENTURER_CHAINS_TEST_CHAT;
]]

describe('Adventurers and skillchains', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local chains = xi.adventurers.chains
    local tactics = xi.adventurers.tactics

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
                job         = xi.job.WAR,
                secondJob   = xi.job.WAR,
                courage     = 50,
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

        player = xi.test.world:spawnPlayer({ zone = params.zone, job = params.job or xi.job.WAR, level = params.level or 1 })
        player:setPos(params.x, params.y, params.z, 0)
        tickFor(3)
        adventurer():setLevel(params.level or 1)

        -- Everything it says is kept here
        heard = {}
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.nextTip = mind.now + 100000
        local say  = AdventurerBody.say
        local tell = AdventurerBody.tell
        stub('AdventurerBody.say', function(id, text)
            table.insert(heard, text)
            say(id, text)
        end)

        stub('AdventurerBody.tell', function(id, listener, text)
            table.insert(heard, text)
            tell(id, listener, text)
        end)
    end

    local function team()
        player.actions:inviteToParty(adventurer())
        expectWithin(8, 'Expected the adventurer to join', function()
            return player:getPartySize() == 2
        end)
    end

    -- Types it like a real client does
    local function chat(message, kind)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_CHAINS_TEST_CHAT')
        packet.Kind = kind or 0
        ffi.copy(packet.Str, message)
        player.packets:send(0x0B5, packet, ffi.sizeof(packet))
    end

    local function hears(text)
        return string.find(table.concat(heard, ' '), text, 1, true) ~= nil
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 180)
        adventurerId = 0
    end)

    local mob

    after_each(function()
        DeleteAdventurer(adventurerId)

        -- Other tests fight the same rabbit
        if mob then
            mob:setUnkillable(false)
            mob:setAutoAttackEnabled(true)
            mob:setMobMod(xi.mobMod.NO_MOVE, 0)
            mob:despawn()
        end

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    local function arm(entity, weapon, level)
        entity:addItem({ id = weapon, silent = true })
        entity:equipItem(weapon, nil, xi.slot.MAIN)
        for skill = 1, 12 do
            entity:setSkillLevel(skill, level * 30)
        end

        entity:setLevel(level)
    end

    -- Both next to a monster that does not die
    local function face(params)
        meet({ zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273, level = params.level, job = params.job })
        if params.theirJob then
            AdventurerBody.changeJob(adventurerId, params.theirJob, 0)
            tickFor(1)
            adventurer():setLevel(params.level)
        end

        team()
        stub('xi.adventurers.chooseJob', function(one)
            return one:getMainJob()
        end)

        stub('xi.combat.physicalHitRate.getPhysicalHitRate', 1)
        tickFor(2)
        arm(player, params.mine, params.level)
        arm(adventurer(), params.theirs, params.level)
        mob = player.entities:moveTo('Wild_Rabbit')
        mob:respawn()
        mob:setMobLevel(40)
        mob:setUnkillable(true)
        mob:setAutoAttackEnabled(false)
        mob:setMobMod(xi.mobMod.NO_MOVE, 1)
        adventurer():setPos(mob:getXPos() + 1, mob:getYPos(), mob:getZPos(), 0)
        player.actions:engage(mob)
        AdventurerBody.attack(adventurerId, mob)
        tickFor(2)
        mob:setHP(mob:getMaxHP())
    end

    local function keepHealthy()
        player.entities:moveTo(mob:getID())
        mob:setHP(mob:getMaxHP())
        player:setHP(player:getMaxHP())
    end

    -- Six of them with the same weapon skills, all ready
    local function dreamTeam(skills)
        local linking = {}
        for _, id in ipairs(skills) do
            table.insert(linking, { id = id, name = 'test', skill = 200 })
        end

        stub('xi.adventurers.chains.skillsOf', { linking = linking, all = linking, strongest = linking[1] })
        stub('xi.adventurers.tactics.weaponSkillDamage', 100)
        stub('xi.chainBonus.skillchain', 0)
        local people = {}
        for index = 1, 6 do
            table.insert(people, {
                getID = function()
                    return index
                end,
            })
        end

        return people
    end

    -- What a plan adds, and whether the game agrees with each step
    local function check(steps)
        local type  = 0
        local total = 0
        for index, step in ipairs(steps) do
            if index == 2 then
                type = SkillchainInfo.combine(steps[1].skill.id, step.skill.id)
            elseif index > 2 then
                type = SkillchainInfo.extend(type, step.skill.id)
            end

            assert(type == step.type, string.format('step %u: expected type %u, got %u', index, type, step.type))
            if index > 1 then
                total = total + xi.combat.skillchain.getMultiplierOn(mob, step.type, step.level, step.count)
            end
        end

        return total
    end

    -- Every order there is, the slow way
    local function tryAll(skills, left, used, type, count)
        if left == 0 then
            return 0
        end

        local most = 0
        for _, id in ipairs(skills) do
            local result, level
            if count == 0 then
                result, level = SkillchainInfo.combine(used, id)
            else
                result, level = SkillchainInfo.extend(type, id)
            end

            if result > 0 then
                local gain = xi.combat.skillchain.getMultiplierOn(mob, result, level, math.min(count + 1, 5))
                most       = math.max(most, gain + tryAll(skills, left - 1, id, result, count + 1))
            end
        end

        return most
    end

    it('plan the order that does the most damage, up to level 4 on the fifth skillchain', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        local skills = { xi.weaponskill.TACHI_FUDO, xi.weaponskill.TACHI_KASHA, xi.weaponskill.TACHI_GEKKO, xi.weaponskill.TACHI_KAITEN, xi.weaponskill.SAVAGE_BLADE, xi.weaponskill.SWIFT_BLADE }
        local people = dreamTeam(skills)
        local steps  = chains.plan(people, mob, false)
        local total  = check(steps)
        local last   = steps[#steps]
        local most   = 0
        for _, id in ipairs(skills) do
            most = math.max(most, tryAll(skills, 5, id, 0, 0))
        end

        assert(math.abs(total - most) < 0.001, string.format('Expected %.2f, got %.2f', most, total))
        assert(#steps == 6 and last.level == 4 and last.count == 5, string.format('Expected level 4 on the fifth, got level %u on number %u', last.level, last.count))
        assert(xi.combat.skillchain.getMultiplier(last.level, last.count) == 2.7, 'Expected the most the server allows')
    end)

    it('do the most with ordinary weapon skills too', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        local skills = { xi.weaponskill.FAST_BLADE, xi.weaponskill.BURNING_BLADE, xi.weaponskill.RED_LOTUS_BLADE, xi.weaponskill.VORPAL_BLADE, xi.weaponskill.RAGING_AXE, xi.weaponskill.SMASH_AXE }
        local people = dreamTeam(skills)
        local most   = 0
        for _, id in ipairs(skills) do
            most = math.max(most, tryAll(skills, 5, id, 0, 0))
        end

        local total = check(chains.plan(people, mob, false))
        assert(most > 0 and math.abs(total - most) < 0.001, string.format('Expected %.2f, got %.2f', most, total))
    end)

    it('let the player close', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        local steps = chains.plan({ player, adventurer() }, mob, false)
        assert(#steps == 2, 'Expected a skillchain')
        assert(steps[2].who == player:getID(), 'Expected the player to close')
    end)

    it('open when the player is ready, and say what to do', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        local pair = chains.plan({ player, adventurer() }, mob, false)[2]
        adventurer():setTP(1100)
        player:setTP(600)
        for _ = 1, 4 do
            keepHealthy()
            player:setTP(600)
            tickFor(1)
            assert(not SkillchainInfo.window(mob), 'Expected it to wait for the player')
        end

        player:setTP(1000)
        expectWithin(8, string.format('Expected it to open, heard %s', table.concat(heard, ' ')), function()
            keepHealthy()
            player:setTP(1000)
            return SkillchainInfo.window(mob) ~= nil
        end)

        assert(hears('Count to three, then use'), string.format('Expected it to say how, got %s', table.concat(heard, ' ')))
        tickFor(3.4)
        keepHealthy()
        player:setTP(1000)
        player.actions:useWeaponskill(mob, pair.skill.id)
        expectWithin(5, 'Expected a skillchain', function()
            keepHealthy()
            local window = SkillchainInfo.window(mob)
            return window and window.level == pair.level and window.type == pair.type
        end)
    end)

    it('carry out a long skillchain in a party', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        local more = {}
        for index, weapon in ipairs({ xi.item.BRONZE_AXE, xi.item.BRONZE_SWORD, xi.item.BRONZE_AXE }) do
            local id = CreateAdventurer({ name = string.format('Member%s', string.char(96 + index)), job = xi.job.WAR, secondJob = xi.job.WAR, level = 30, zone = xi.zone.WEST_RONFAURE, x = mob:getXPos(), y = mob:getYPos(), z = mob:getZPos() })
            table.insert(more, id)
            tickFor(4)
            player.actions:inviteToParty(GetPlayerByID(id))
            tickFor(8, function()
                return player:getPartySize() == index + 2
            end)

            arm(GetPlayerByID(id), weapon, 30)
        end

        -- The player only watches
        player:setTP(0)
        local fighters = { adventurer() }
        for _, id in ipairs(more) do
            table.insert(fighters, GetPlayerByID(id))
        end

        for _, fighter in ipairs(fighters) do
            fighter:setPos(mob:getXPos() + 1, mob:getYPos(), mob:getZPos(), 0)
            AdventurerBody.attack(fighter:getID(), mob)
        end

        mob:delStatusEffect(xi.effect.SKILLCHAIN)
        tickFor(1)
        for _, fighter in ipairs(fighters) do
            fighter:setTP(1000)
        end

        local plan  = chains.plan(fighters, mob, false)
        local count = 0
        local level = 0
        tickFor(40, function()
            keepHealthy()
            player:setTP(0)
            local window = SkillchainInfo.window(mob)
            if window and window.count > count then
                count = window.count
                level = window.level
            end

            return count >= #plan - 1
        end)

        for _, id in ipairs(more) do
            DeleteAdventurer(id)
        end

        assert(#plan >= 3, string.format('precondition: a plan with more than two, got %u', #plan))
        assert(count == #plan - 1, string.format('Expected %u skillchains in a row, got %u', #plan - 1, count))
        assert(level == plan[#plan].level, string.format('Expected it to end on level %u, got %u', plan[#plan].level, level))
    end)

    it('do not break a skillchain that is open', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        mob:addStatusEffect(xi.effect.SKILLCHAIN, { power = xi.skillchainType.LIGHT, tier = 3, subPower = 1, duration = 9, origin = player })
        adventurer():setTP(3000)
        local mind = AdventurerBody.mindOf(adventurerId)
        assert(chains.choose(adventurer(), mind, player, mob, tactics.watch(adventurer(), mob, mind.now)) == nil, 'Expected it to keep its TP')
    end)

    it('break it when one strong hit ends the fight', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        assert(adventurer():isEngaged(), 'precondition: it fights')

        mob:setHP(20)
        adventurer():setTP(1000)
        player:setTP(0)

        -- Nothing they have links with this one
        stub('xi.adventurers.chains.plan', {})
        mob:addStatusEffect(xi.effect.SKILLCHAIN, { power = 0, tier = 0, subPower = 0, duration = 9, origin = player })
        local mind  = AdventurerBody.mindOf(adventurerId)
        local fight = tactics.watch(adventurer(), mob, mind.now + 1)
        fight.decidedAt = nil
        assert(chains.choose(adventurer(), mind, player, mob, fight), 'Expected it to hit')
    end)

    it('burst magic of the right element', function()
        face({ job = xi.job.WAR, theirJob = xi.job.BLM, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.ASH_STAFF })
        tickFor(6)
        adventurer():setMP(adventurer():getMaxMP())
        local mind = AdventurerBody.mindOf(adventurerId)
        mind.nextCast  = mind.now + 60
        mind.nextBurst = nil
        tickFor(3)

        local cast
        mob:addListener('MAGIC_TAKE', 'CHAIN_TEST', function(_, _, spell)
            cast = cast or spell:getElement()
        end)

        mob:addStatusEffect(xi.effect.SKILLCHAIN, { power = xi.skillchainType.INDURATION, tier = 1, subPower = 1, duration = 9, origin = player })
        expectWithin(9, string.format('Expected a spell, it has job %u and %u MP', adventurer():getMainJob(), adventurer():getMP()), function()
            keepHealthy()
            return cast ~= nil
        end)

        assert(cast == xi.element.ICE, string.format('Expected ice, got element %u', cast))
    end)

    it('explain it when a player asks', function()
        face({ job = xi.job.WAR, level = 30, mine = xi.item.BRONZE_SWORD, theirs = xi.item.BRONZE_SWORD })
        player:disengage()
        chat('how do skillchians work', 4)
        tickFor(20)
        assert(hears('Two weapon skills in a row make a skillchain'), table.concat(heard, ' '))
        assert(hears('For us:') and hears('magic burst'), table.concat(heard, ' '))
    end)
end)
