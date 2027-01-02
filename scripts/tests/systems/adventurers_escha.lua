-- Getting the best armor from abjurations, and favours that are in no quest log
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
    } ADVENTURER_ESCHA_TEST_CHAT;
]]

describe('Adventurers and the strong monsters of Escha', function()
    ---@type CClientEntityPair
    local player
    local adventurerId
    local heard

    local gear       = xi.adventurers.gear
    local helping    = xi.adventurers.helping
    local travel     = xi.adventurers.travel
    local sources    = require('scripts/globals/adventurers/gear_sources')
    local questSteps = require('scripts/globals/adventurers/quest_steps')
    local entrance   = { -0.4, -34.3, -467.0 }

    local function nothing()
    end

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

    local function meet(zone, x, y, z)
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
                zone        = zone,
                x           = x,
                y           = y,
                z           = z,
            })
        assert(adventurerId > 0, 'Expected the adventurer to be created')

        player = xi.test.world:spawnPlayer({ zone = zone, job = xi.job.WAR, level = 99 })
        player:setPos(x, y, z, 0)
        tickFor(3)
        adventurer():setLevel(99)

        heard = {}
        AdventurerBody.mindOf(adventurerId).nextTip = math.huge
        for _, way in ipairs({ 'say', 'tell' }) do
            local original = AdventurerBody[way]
            stub(string.format('AdventurerBody.%s', way), function(id, first, second)
                table.insert(heard, second or first)
                original(id, first, second)
            end)
        end
    end

    local function team()
        player.actions:inviteToParty(adventurer())
        expectWithin(8, 'Expected the adventurer to join', function()
            return player:getPartySize() == 2
        end)
    end

    local function chat(message)
        xi.test.world:skipTime(2)
        local packet = ffi.new('ADVENTURER_ESCHA_TEST_CHAT')
        packet.Kind = 4
        ffi.copy(packet.Str, message)
        player.packets:send(0x0B5, packet, ffi.sizeof(packet))
    end

    local function expectAnswer(text)
        assert(tickFor(20, function()
            return string.find(table.concat(heard, ' '), text, 1, true) ~= nil
        end), string.format('Expected "%s", got "%s"', text, table.concat(heard, ' ')))
    end

    -- The first armor of item level 119 that an abjuration gives and this one can wear. isRare: it takes more than the ore.
    local function findArmor(someone, isRare)
        local best
        for itemId, source in pairs(sources) do
            local trade = source.abjurations and source.abjurations[1]
            if
                trade and
                trade[9] and
                (trade[9] ~= gear.eschiteOre) == isRare and
                xi.adventurers.crafting.recipeFor(trade[2]) and
                GetReadOnlyItem(itemId):getILvl() == 119 and
                someone:canEquipItem(itemId) and
                (not best or itemId < best)
            then
                best = itemId
            end
        end

        assert(best, 'Expected some armor from an abjuration')
        return best, sources[best].abjurations[1]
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

    it('know the way there and back', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.LUFAISE_MEADOWS, level = 99 })
        local pos   = player:getPos()
        local trip  = travel.plan(player, xi.zone.LUFAISE_MEADOWS, { pos.x, pos.y, pos.z }, xi.zone.ESCHA_RUAUN)
        assert(trip and #trip.legs > 1, string.format('Expected a way there, got %s', trip and travel.describe(trip) or 'none'))
        assert(string.find(travel.describe(trip), 'to Misareaux Coast, then go through the Undulating Confluence', 1, true), travel.describe(trip))

        local home = travel.plan(player, xi.zone.ESCHA_RUAUN, entrance, xi.zone.LUFAISE_MEADOWS)
        assert(home and #home.legs > 1, 'Expected a way back')
        assert(string.find(travel.describe(home), 'go back through the Undulating Confluence', 1, true), travel.describe(home))
    end)

    it('say which mission opens the way', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        chat('how do i get to escha ruaun')
        expectAnswer('You need the Chains of Promathia missions up to "The Mothercrystals"')
    end)

    it('never recommend armor nobody can finish when the strong monsters stay away', function()
        player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = 99 })
        local rare = findArmor(player, true)
        local ore  = findArmor(player, false)
        xi.test.world:setSetting('main.ESCHA_HUNT_RESPAWN', 0)
        assert(#gear.ways(player, gear.eschiteOre) == 0, 'Expected no ore')
        assert(not gear.hunt(player, xi.item.ORMOLU_INGOT), 'Expected no hunt')
        local told = gear.describeWay(player, gear.ways(player, rare)[1])
        assert(string.find(told, 'that is only in the A.M.A.N. Trove, in about 1 chest in 75', 1, true), told)
        told = gear.describeWay(player, gear.ways(player, ore)[1])
        assert(string.find(told, 'takes Eschite Ore, and I know no way to get that', 1, true), told)
        for _, slot in ipairs(gear.slots) do
            for _, upgrade in ipairs(gear.upgradesFor(player, slot)) do
                assert(upgrade.item ~= rare and upgrade.item ~= ore, 'Expected it not to come up')
                for _, way in ipairs(upgrade.ways) do
                    assert(way.kind ~= 'domain' and not way.hunt, 'Expected nothing that takes those monsters')
                end
            end
        end

        -- With them, nothing of this is for lower levels
        xi.test.world:setSetting('main.ESCHA_HUNT_RESPAWN', 600)
        player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = 75 })
        assert(not gear.hunt(player, gear.eschiteOre), 'Expected no hunt at level 75')
    end)

    it('know a way to everything that each armor from an abjuration takes', function()
        player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = 99 })
        local crafting = xi.adventurers.crafting
        local isKnown  = {}
        local function know(itemId)
            if isKnown[itemId] == nil then
                isKnown[itemId] = false
                for _, way in ipairs(gear.ways(player, itemId)) do
                    if way.kind ~= 'craft' and way.kind ~= 'trove' and way.kind ~= 'abjuration' then
                        isKnown[itemId] = true
                        return true
                    end
                end

                local recipe = crafting.recipeFor(itemId) or crafting.luckyRecipeFor(itemId)
                local isMade = recipe ~= nil
                for ingredient in pairs(recipe and recipe.needs or {}) do
                    isMade = isMade and know(ingredient)
                end

                isKnown[itemId] = isMade
            end

            return isKnown[itemId]
        end

        local count = 0
        for itemId, source in pairs(sources) do
            local trade = source.abjurations and source.abjurations[1]
            if trade and GetReadOnlyItem(itemId):getILvl() == 119 then
                count = count + 1
                assert(know(trade[1]) and know(trade[2]), string.format('Expected a way to all it takes for %s (%u)', gear.itemName(itemId), itemId))
                assert(not gear.ways(player, itemId)[1].scarce, 'Expected nothing to be out of reach')
            end
        end

        assert(count == 110, string.format('Expected 110 pieces, got %u', count))
    end)

    it('know how to get the rare materials', function()
        player = xi.test.world:spawnPlayer({ job = xi.job.WAR, level = 99 })
        for itemId, text in pairs({
            [xi.item.CLUMP_OF_IMPERIAL_TEA_LEAVES] = 'by harvesting in Bhaflau Thickets, about 1 time in 10. Bring a few of these: Sickle.',
            [xi.item.ETHEREAL_SQUAMA             ] = 'That takes Yellow Abyssite.',
            [xi.item.MUCULENT_INGOT              ] = 'That takes Orange Abyssite.',
            [xi.item.INGOT_OF_BEFOULED_SILVER    ] = 'That takes Purple Abyssite.',
            [xi.item.HANDFUL_OF_DRAGON_SCALES    ] = 'Trade this to the ??? there: Honey Wine.',
            [2497                                ] = 'Tattered Hippogryph Wing, Cracked Wivre Horn, Mucid Ahriman Eyeball.',
            [xi.item.ORMOLU_INGOT                ] = 'Byakko, one of the strong monsters in Escha Ruaun, drops it about 1 time in 2.',
            [xi.item.FREYAS_TEAR                 ] = 'Trade this to the ??? there: Romaeve Spring Water. Beat what comes first, 2 times, and it follows.',
            [xi.item.CHUNK_OF_KUNWU_ORE          ] = 'the battle "Ouryu Cometh" in Riverne Site A01 (up to 18 people), almost every time. Trade a Cloud Evoker to get in. That one is a reward of "Brothers" in Bearclaw Pinnacle',
            [xi.item.CHUNK_OF_DURIUM_ORE         ] = 'Monsters in Abyssea La Theine sometimes leave a gold chest behind',
        }) do
            local way  = gear.ways(player, itemId)[1]
            local told = way and gear.describeWay(player, way) or 'nothing'
            assert(string.find(told, text, 1, true), told)
        end
    end)

    it('tell where a rare material for a cursed piece is', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        chat('where can i get carmine scale mail')
        expectAnswer('to Alphollon C Meriard')
        expectAnswer('Dragon Scales: Fafnir drops it in Dragons Aery')
        expectAnswer('Want to hunt in Escha together?')
    end)

    -- The monster that these drops come from has to appear when somebody does what the adventurers say
    it('are right about the monsters that have to be called', function()
        for _, call in ipairs({
            { xi.zone.BATALLIA_DOWNS,  xi.keyItem.YELLOW_ABYSSITE, 'Verthandi'    },
            { xi.zone.NORTH_GUSTABERG, xi.keyItem.ORANGE_ABYSSITE, 'Blobdingnag'  },
            { xi.zone.XARCABARD,       xi.keyItem.PURPLE_ABYSSITE, 'Lord_Ruthven' },
        }) do
            player    = xi.test.world:spawnPlayer({ zone = call[1], job = xi.job.WAR, level = 99 })
            local mob = GetMobByID(zones[call[1]].mob.VOIDWALKER[call[2]][1])
            assert(mob and mob:getName() == call[3], string.format('Expected %s, got %s', call[3], mob and mob:getName() or 'nothing'))
            player:addKeyItem(call[2])
            player:setPos(mob:getXPos(), mob:getYPos(), mob:getZPos(), 0)
            xi.voidwalker.onHealing(player)
            assert(mob:getStatus() == xi.status.UPDATE and not player:hasKeyItem(call[2]), string.format('Expected %s to come', call[3]))
        end

        player = xi.test.world:spawnPlayer({ zone = xi.zone.DRAGONS_AERY, job = xi.job.WAR, level = 99 })
        player:addItem(xi.item.JUG_OF_HONEY_WINE)
        player.entities:moveTo('qm_fafnir')
        player.actions:tradeNpc('qm_fafnir', { xi.item.JUG_OF_HONEY_WINE })
        tickFor(2)
        assert(GetMobByID(zones[xi.zone.DRAGONS_AERY].mob.FAFNIR):isSpawned(), 'Expected Fafnir to come')
    end)

    it('are right about the tea leaves', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.BHAFLAU_THICKETS, job = xi.job.WAR, level = 99 })
        local point   = GetNPCByID(zones[xi.zone.BHAFLAU_THICKETS].npc.HARVESTING[1])
        local isThere = tickFor(120, function()
            for _, item in ipairs(player:getFreeSlotsCount() < 3 and player:getItems() or {}) do
                player:delItem(item:getID(), player:getItemCount(item:getID()))
            end

            player:addItem(xi.item.SICKLE)
            point:setStatus(xi.status.NORMAL)
            player:setPos(point:getXPos(), point:getYPos(), point:getZPos(), 0)
            player.actions:tradeNpc(point, { xi.item.SICKLE })
            if player:isInEvent() then
                player.events:finish()
            end

            return player:hasItem(xi.item.CLUMP_OF_IMPERIAL_TEA_LEAVES)
        end)

        assert(isThere and player:hasItem(xi.item.CLUMP_OF_IMPERIAL_TEA_LEAVES), 'Expected tea leaves from harvesting')
    end)

    it('explain an abjuration and offer to hunt for it', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        local armor = findArmor(player, false)
        chat(string.format('where can i get %s', gear.itemName(armor)))
        expectAnswer('to Alphollon C Meriard in Northern San d\'Oria')
        expectAnswer('400 Domain Points. You have 0')
        expectAnswer('Eschite Ore')
        expectAnswer('Want to hunt in Escha together?')
        chat('yes')
        expectAnswer('We\'re after the strong ones')
        local plan = AdventurerBody.mindOf(adventurerId).notes.plan
        assert(plan.hunt and plan.count == 1 and plan.points == 400, 'Expected it to go for the ore and the points')
    end)

    it('hunt for the rare material first, as many as it takes', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        local armor, trade = findArmor(player, true)
        chat(string.format('where can i get %s', gear.itemName(armor)))
        expectAnswer(string.format('%s: ', gear.itemName(trade[9])))
        expectAnswer('one of the strong monsters in Escha Ruaun')
        expectAnswer('Want to hunt in Escha together?')
        chat('yes')
        expectAnswer('We\'re after the strong ones')
        local plan = AdventurerBody.mindOf(adventurerId).notes.plan
        assert(plan.hunt and plan.count >= 1 and plan.item ~= gear.eschiteOre, 'Expected it to go for the material')
        assert(next(gear.hunted(plan.item)), 'Expected a monster that has it')
    end)

    it('go past the strong ones that do not have it', function()
        meet(xi.zone.ESCHA_RUAUN, 80, -40, -215)
        team()
        for name in pairs(xi.eschaHunts.monsters) do
            local mob = player:getZone():queryEntitiesByName(name)[1]
            if not mob:isSpawned() or not mob:isAlive() then
                mob:spawn()
            end
        end

        -- Ark Angel HM is right there, Ark Angel MR has the cloth
        chat('where can i get serica cloth')
        expectAnswer('Ark Angel MR, one of the strong monsters')
        expectAnswer('Want to farm it together?')
        chat('yes')
        expectAnswer('I see one')
        expectWithin(120, 'Expected it to attack one of them', function()
            player:setPos(adventurer():getXPos(), adventurer():getYPos(), adventurer():getZPos(), 0)
            return adventurer():isEngaged()
        end)

        local target = adventurer():getTarget():getName()
        assert(gear.hunted(xi.item.SQUARE_OF_SERICA_CLOTH)[target], string.format('Expected one that has it, got %s', target))
    end)

    it('are right about Olla Grande', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.THE_SHRINE_OF_RUAVITAU, job = xi.job.WAR, level = 99 })
        player:addItem(xi.item.FLASK_OF_ROMAEVE_SPRING_WATER)
        player.entities:moveTo('qm1')
        player.actions:tradeNpc('qm1', { xi.item.FLASK_OF_ROMAEVE_SPRING_WATER })
        for _, name in ipairs({ 'Olla_Pequena', 'Olla_Media' }) do
            tickFor(2)
            local mob = player:getZone():queryEntitiesByName(name)[1]
            assert(mob:isSpawned(), string.format('Expected %s to come', name))
            player:claimAndKillMob(mob)
        end

        tickFor(2)
        assert(player:getZone():queryEntitiesByName('Olla_Grande')[1]:isSpawned(), 'Expected Olla Grande to come')
    end)

    it('are right about Ouryu and the Cloud Evoker', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.RIVERNE_SITE_A01, job = xi.job.WAR, level = 99 })
        player:addItem(xi.item.CLOUD_EVOKER)
        player.bcnm:enter('Unstable_Displacement', xi.battlefield.id.OURYU_COMETH, { xi.item.CLOUD_EVOKER })
        local ouryu = GetMobByID(zones[xi.zone.RIVERNE_SITE_A01].mob.OURYU)
        assert(player:getBattlefield() and ouryu:isSpawned(), 'Expected Ouryu in there')
        player:claimAndKillMob(ouryu)
        assert(tickFor(20, function()
            return player:hasItem(xi.item.CHUNK_OF_KUNWU_ORE)
        end) or player:hasItem(xi.item.CHUNK_OF_KUNWU_ORE), 'Expected Kunwu Ore from it')
    end)

    it('come along, lead to the strong ones, and find their own way out', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        chat('where can i get eschite ore')
        expectAnswer('Want to farm it together?')
        chat('yes')
        expectAnswer('We\'re after the strong ones')
        player:gotoZone(xi.zone.ESCHA_RUAUN)
        player:setPos(entrance[1], entrance[2], entrance[3], 0)
        expectWithin(60, 'Expected it to come along', function()
            return AdventurerBody.whereIs(adventurerId) == xi.zone.ESCHA_RUAUN and GetPlayerByID(adventurerId) ~= nil
        end)

        expectAnswer('I see one')
        expectWithin(90, 'Expected it to attack one of them', function()
            player:setPos(adventurer():getXPos(), adventurer():getYPos(), adventurer():getZPos(), 0)
            return adventurer():isEngaged()
        end)

        assert(xi.eschaHunts.monsters[adventurer():getTarget():getName()], 'Expected one of the hunts')
        adventurer():getTarget():setHP(0)
        player:addItem(gear.eschiteOre)
        expectAnswer('There it is, your Eschite Ore!')

        -- No zone line leads out of there
        AdventurerBody.leaveParty(adventurerId)
        expectWithin(200, 'Expected it to leave', function()
            return AdventurerBody.whereIs(adventurerId) == xi.zone.MISAREAUX_COAST
        end)
    end)

    it('spend their Domain Points in Norg', function()
        meet(xi.zone.NORG, -20, 0, -40)
        adventurer():setCurrency('domain_points', 5000)
        adventurer():setCurrency('spark_of_eminence', 0)
        adventurer():setGil(0)
        local mind = AdventurerBody.mindOf(adventurerId)
        local wish = gear.chooseErrand(adventurer(), {}, mind.now, nothing)
        assert(wish and wish.way.kind == 'domain', string.format('Expected it to go to Zurim, got %s', wish and wish.way.kind or 'nothing'))
        AdventurerBody.travelToZone(adventurerId, 0)
        mind.nextErrand = 0
        mind.notes.wish = nil
        expectWithin(200, 'Expected it to pay with Domain Points', function()
            return adventurer():getCurrency('domain_points') < 5000
        end)
    end)

    it('have a curse lifted for the armor', function()
        meet(xi.zone.NORTHERN_SAN_DORIA, 90, -1, 130)
        local armor, trade = findArmor(adventurer(), false)
        adventurer():addItem({ id = trade[1], silent = true })
        adventurer():addItem({ id = trade[2], silent = true })
        local mind = AdventurerBody.mindOf(adventurerId)
        local wish = { item = armor, way = gear.ways(adventurer(), armor)[1] }
        assert(xi.adventurers.work.effortOf(adventurer(), mind, wish.way, armor), 'Expected it to think it can do that')
        AdventurerBody.travelToZone(adventurerId, 0)
        mind.errand     = 'gear'
        mind.nextErrand = math.huge
        mind.notes.wish = wish
        expectWithin(120, string.format('Expected it to get %s', gear.itemName(armor)), function()
            return adventurer():hasItem(armor)
        end)

        assert(not adventurer():hasItem(trade[1]) and not adventurer():hasItem(trade[2]), 'Expected both to be used up')
    end)

    it('get a piece now and then while nobody watches', function()
        meet(xi.zone.NORTHERN_SAN_DORIA, 90, -1, 130)
        adventurer():setCurrency('domain_points', 450)
        xi.adventurers.bonds.tryHunts(adventurer())
        assert(adventurer():getCurrency('domain_points') == 50, string.format('Expected it to pay for one, %u left', adventurer():getCurrency('domain_points')))
    end)

    -- Does just what they are told, once for the first key and once for another one
    local function getKey(wanted)
        local way   = { log = 'favour', quest = 'SAHAGIN_KEY' }
        local steps = questSteps.favour.SAHAGIN_KEY
        for index, step in ipairs(steps.together) do
            local isAsked = index == 3 and player:getCharVar('SahaginKeyItems') > 0
            local isOver  = isAsked or helping.isStepDone(player, way, step)
            if not isOver then
                local stop  = steps.visit[step.visit]
                local other = step.instead and player:getCharVar(step.instead.var[1]) == step.instead.var[2]
                local trade = other and step.instead.trade or step.trade
                if player:getZoneID() ~= stop[1] then
                    player:gotoZone(stop[1])
                end

                player.entities:moveTo(stop[2])
                if trade then
                    assert(trade[1][1] == wanted, 'Expected Hurr to want something else')
                    local items = {}
                    for _, entry in ipairs(trade) do
                        player:addItem({ id = entry[1], quantity = entry[2], silent = true })
                        table.insert(items, { itemId = entry[1], quantity = entry[2] })
                    end

                    player.actions:tradeNpc(stop[2], items)
                else
                    player.entities:gotoAndTrigger(stop[2])
                end

                tickFor(1)
                player.events:finish()
                assert(helping.isStepDone(player, way, step) or index == 3, string.format('Expected step %u to be done', index))
            end
        end

        assert(player:hasItem(xi.item.SAHAGIN_KEY), 'Expected the key')
        assert(gear.questStatus(player, 'favour', 'SAHAGIN_KEY') == xi.questStatus.QUEST_COMPLETED, 'Expected it to count as done')
    end

    it('know every step to the Sahagin Key, also for another one', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.NORG, job = xi.job.WAR, level = 75 })
        getKey(xi.item.MYTHRIL_BEASTCOIN)
        player:delItem(xi.item.SAHAGIN_KEY, 1)
        assert(gear.questStatus(player, 'favour', 'SAHAGIN_KEY') == xi.questStatus.QUEST_ACCEPTED, 'Expected that there can be another one')
        player:setCharVar('SahaginKeyItems', 2)
        getKey(xi.item.GOLD_BEASTCOIN)
    end)

    it('help with the Sahagin Key', function()
        meet(xi.zone.NORG, -20, 0, -40)
        team()
        chat('where can i get a sahagin key')
        expectAnswer('"The Sahagin Key". Talk to Gimb in Norg')
        expectAnswer('Shall we do it together?')
        chat('yes')
        expectAnswer('Let\'s do "The Sahagin Key"!')

        -- What takes some work first: the coins for the doors, and the shell from the water
        for _, item in ipairs({ xi.item.GOLD_BEASTCOIN, xi.item.SILVER_BEASTCOIN }) do
            player:addItem(item)
        end

        player:addItem(xi.item.MYTHRIL_BEASTCOIN, 3)
        AdventurerBody.mindOf(adventurerId).notes.plan = nil
        expectAnswer('You can fish it up in Sea Serpent Grotto')
        player:addItem(xi.item.NORG_SHELL)
        expectAnswer('Talk to Gimb.')
        player:setCharVar('SahaginKeyProgress', 1)
        player:gotoZone(xi.zone.SEA_SERPENT_GROTTO)
        expectAnswer('Bou is behind the Gold Door')
    end)
end)
