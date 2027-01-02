-----------------------------------
-- The best equipment in the game, which a few own from the start
-----------------------------------
describe('Adventurers with heirlooms', function()
    ---@type CClientEntityPair
    local player
    local id

    local gear      = xi.adventurers.gear
    local heirlooms = xi.adventurers.heirlooms
    local ultimates = require('scripts/globals/adventurers/ultimates')
    local versions  = require('scripts/globals/adventurers/ultimate_stages')

    local function arrive(job, level, chance, name)
        name = name or 'Heira'
        xi.test.world:setSetting('main.ADVENTURER_HEIRLOOM_CHANCE', chance)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.SELBINA, job = xi.job.WAR, level = 30 })
        DeleteAdventurer(GetAdventurerId(name) or 0)
        id     = CreateAdventurer({ name = name, job = job, secondJob = xi.adventurers.roles.bestSupport(job), race = 1, level = level, curiosity = 0, patience = 100, sociability = 50, kindness = 50, courage = 0, zone = player:getZoneID(), x = player:getXPos(), y = player:getYPos(), z = player:getZPos() })
        xi.adventurers.persona.forget()
        for _ = 1, 100 do
            xi.test.world:tick()
            player.packets:clear()
            if GetPlayerByID(id) then
                -- Or it may leave on a trip
                AdventurerBody.standStill(id, 600)
                if AdventurerBody.mindOf(id).arrived then
                    break
                end
            end
        end

        return assert(GetPlayerByID(id), 'precondition: it is there')
    end

    local function answerTo(text)
        local mind = AdventurerBody.mindOf(id)
        mind.lines = {}
        xi.adventurers.onHear(GetPlayerByID(id), mind, player, text, true)
        local parts = {}
        for _, line in ipairs(mind.lines) do
            table.insert(parts, line.text)
        end

        mind.lines = {}
        return table.concat(parts, ' ')
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.test.world:setSetting('main.MAX_LEVEL', 99)
        xi.adventurers.ai.forget()
    end)

    after_each(function()
        DeleteAdventurer(id)
    end)

    it('roll for each slot, for their favourite job', function()
        local one   = arrive(xi.job.WAR, 10, 0)
        local rolls = 0
        local found = 0
        for job = xi.job.WAR, xi.job.RUN do
            local someone = xi.adventurers.question.standIn(one, job, 99)
            for _ = 1, 40 do
                rolls = rolls + #gear.slots
                for slot, itemId in pairs(heirlooms.roll(one, job, 20, math.random)) do
                    found = found + 1
                    assert(gear.goesIn(someone, itemId, slot), string.format('%s is nothing for slot %u of job %u', gear.itemName(itemId), slot, job))
                end
            end
        end

        -- Some slots have nothing for a job, so it is a little less than 20%
        local share = found / rolls * 100
        assert(share > 14 and share < 22, string.format('Expected nearly 20 percent, got %.1f', share))
    end)

    it('get an ultimate weapon, and never the same piece twice', function()
        local one = arrive(xi.job.WAR, 10, 0)
        for job = xi.job.WAR, xi.job.RUN do
            local owned = heirlooms.roll(one, job, 100, math.random)
            local isIt  = false
            local seen  = {}
            for _, itemId in pairs(owned) do
                assert(not seen[itemId], string.format('%s comes twice', gear.itemName(itemId)))
                seen[itemId] = true
                isIt         = isIt or utils.contains(itemId, versions.growing[job] or ultimates[job].best)
            end

            assert(isIt, string.format('Expected an ultimate weapon for job %u', job))
            assert(owned[xi.slot.BODY] and owned[xi.slot.RING1] and owned[xi.slot.RING2] and owned[xi.slot.EAR1] and owned[xi.slot.BACK], 'Expected something for the other slots')
            assert(not owned[xi.slot.SUB] or not gear.fillsBothHands(owned[xi.slot.MAIN]), 'Expected no second hand next to a big weapon')
        end
    end)

    it('have only one chance in their life', function()
        local one    = arrive(xi.job.WAR, 10, 100)
        local mind   = AdventurerBody.mindOf(id)
        local before = heirlooms.of(id)
        assert(#before >= 12, 'precondition: it owns a lot')
        for _ = 1, 3 do
            heirlooms.settle(one, mind)
        end

        local after = heirlooms.of(id)
        assert(#after == #before, 'Expected nothing new')
        for index, entry in ipairs(after) do
            assert(entry.item == before[index].item, 'Expected the same as before')
        end
    end)

    it('own nothing when it is turned off', function()
        arrive(xi.job.WAR, 10, 0)
        assert(#heirlooms.of(id) == 0, 'Expected nothing')
        assert(GetCharVar(id, 'Heirlooms') == 0, 'Expected that it still has its chance')
    end)

    it('have a better chance when they are one of the unique ones', function()
        xi.test.world:setSetting('main.ADVENTURER_HEIRLOOM_CHANCE_UNIQUE', 100)
        arrive(xi.job.PLD, 10, 0, xi.adventurers.people.special[1][1])
        assert(#heirlooms.of(id) >= 12, 'Expected the other chance for it')
    end)

    it('leave it at home until they are strong enough', function()
        local one = arrive(xi.job.WAR, 50, 100)
        for _, entry in ipairs(heirlooms.of(id)) do
            assert(not one:hasItem(entry.item), string.format('%s should be at home', gear.itemName(entry.item)))
        end

        assert(one:getEquipID(xi.slot.MAIN) > 0, 'Expected it to look for a weapon of its level all the same')
    end)

    it('wear it at the highest level, and never sell or give it', function()
        local one = arrive(xi.job.WAR, 99, 100)
        assert(heirlooms.isOne(id, one:getEquipID(xi.slot.MAIN)), 'Expected its ultimate weapon in the hand')
        for slot = 0, xi.MAX_SLOTID do
            one:unequipItem(slot)
        end

        local free = one:getFreeSlotsCount()
        player:setLevel(99)
        for _, slot in ipairs(gear.findJunk(one, function()
            return false
        end)) do
            for _, item in ipairs(one:getItems()) do
                assert(item:getSlotID() ~= slot or not heirlooms.isOne(id, item:getID()), 'Expected it not to be sold')
            end
        end

        local gift = gear.findGift(one, player, {})
        assert(not gift or not heirlooms.isOne(id, gift), 'Expected it not to be given away')
        for _, entry in ipairs(heirlooms.of(id)) do
            assert(gear.spare(one, entry.item) == 0, 'Expected none to spare')
        end

        assert(one:getFreeSlotsCount() == free, 'precondition: nothing else happened')
    end)

    it('wear nearly all of it, in every job', function()
        for _, job in ipairs({ xi.job.PLD, xi.job.BLM, xi.job.RNG, xi.job.NIN, xi.job.BRD, xi.job.PUP }) do
            local one   = arrive(job, 99, 100)
            local worn  = 0
            local lacks = {}
            for _, entry in ipairs(heirlooms.of(id)) do
                local other = ({ [xi.slot.RING1] = xi.slot.RING2, [xi.slot.RING2] = xi.slot.RING1, [xi.slot.EAR1] = xi.slot.EAR2, [xi.slot.EAR2] = xi.slot.EAR1 })[entry.slot] or entry.slot
                if
                    one:getEquipID(entry.slot) == entry.item or
                    one:getEquipID(other) == entry.item
                then
                    worn = worn + 1
                else
                    table.insert(lacks, string.format('%s in slot %u (%s, %s, %.1f, but %s with %.1f)', gear.itemName(entry.item), entry.slot, tostring(one:hasItem(entry.item)), tostring(one:canEquipItem(entry.item)), gear.score(one, entry.item, entry.slot), gear.itemName(one:getEquipID(entry.slot)), gear.score(one, one:getEquipID(entry.slot), entry.slot)))
                end
            end

            assert(heirlooms.isOne(id, one:getEquipID(xi.slot.MAIN)) or job == xi.job.RNG, string.format('Expected job %u to hold its weapon', job))
            assert(#lacks <= 3, string.format('Job %u does not wear %s', job, table.concat(lacks, ', ')))
            DeleteAdventurer(id)
        end
    end)

    local function think()
        for _ = 1, 20 do
            xi.test.world:tick()
            player.packets:clear()
        end
    end

    -- The stages of a weapon that it carries
    local function carried(one, last)
        local list = {}
        for _, stage in ipairs(versions.stages[last]) do
            if one:hasItem(stage[2]) then
                table.insert(list, stage[2])
            end
        end

        return list
    end

    it('have an ultimate weapon that grows with them', function()
        local one  = arrive(xi.job.PLD, 74, 100)
        local last = heirlooms.of(id)[1].item
        assert(#carried(one, last) == 0, 'Expected it at home before level 75')
        for level = 75, 99 do
            one:setLevel(level)
            think()
            local wanted = heirlooms.stageFor(last, level)
            local list   = carried(one, last)
            assert(gear.levelOf(wanted) <= level and gear.levelOf(wanted) > level - 5, string.format('Expected a stage close to level %u', level))
            assert(#list == 1 and list[1] == wanted, string.format('Expected only the stage for level %u, got %u', level, #list))
            assert(one:getEquipID(xi.slot.MAIN) == wanted, string.format('Expected it in the hand at level %u, but it holds %s', level, gear.itemName(one:getEquipID(xi.slot.MAIN))))
        end

        assert(one:getEquipID(xi.slot.MAIN) == last, 'Expected the last stage at level 99')
    end)

    it('hold their weapon from the first level that it is there, in every job', function()
        for job, list in pairs(versions.growing) do
            for _, last in ipairs(list) do
                local first = versions.stages[last][1]
                assert(first[1] <= 80 and gear.levelOf(first[2]) == first[1], string.format('%s starts late', gear.itemName(last)))
                for _, stage in ipairs(versions.stages[last]) do
                    local someone = xi.adventurers.question.standIn(player, job, stage[1])
                    assert(gear.goesIn(someone, stage[2], xi.slot.MAIN) or gear.goesIn(someone, stage[2], xi.slot.RANGED), string.format('%s is not for job %u', gear.itemName(stage[2]), job))
                end
            end
        end
    end)

    it('take the stage for the level of the party', function()
        local one  = arrive(xi.job.WHM, 99, 100) -- What a party of two needs, so it keeps its job
        local last = heirlooms.of(id)[1].item
        assert(one:hasItem(last), 'precondition: it has the last stage')
        player:setLevel(81)
        player.actions:inviteToParty(one)
        for _ = 1, 5 do
            think()
        end

        assert(one:getMainLvl() == 81, 'precondition: it fights at the level of the player')
        local wanted = heirlooms.stageFor(last, 81)
        assert(one:getEquipID(xi.slot.MAIN) == wanted and #carried(one, last) == 1, string.format('Expected the stage for level 81: holds %s, carries %u %s, job %u, free %u', gear.itemName(one:getEquipID(xi.slot.MAIN)), #carried(one, last), tostring(carried(one, last)[1]), one:getMainJob(), one:getFreeSlotsCount()))
        player:setLevel(99)
        for _ = 1, 5 do
            think()
        end

        assert(one:getEquipID(xi.slot.MAIN) == last and #carried(one, last) == 1, 'Expected the last stage again')
    end)

    it('answer the same in a tell', function()
        arrive(xi.job.WAR, 50, 100)
        local weapon = string.match(gear.itemName(heirlooms.of(id)[1].item), '^%a+')
        player.packets:clear()
        local said = {}
        stub('xi.adventurers.company.write', function(_, _, line)
            table.insert(said, line)
        end)

        xi.adventurers.onHearFar(id, player, 'can i have your ' .. weapon .. '?', true)
        local answer = table.concat(said, ' ')
        assert(string.find(answer, 'No, sorry', 1, true), answer)
    end)

    it('tell the story, and say no in a friendly way', function()
        arrive(xi.job.WAR, 50, 100)
        local weapon = string.match(gear.itemName(heirlooms.of(id)[1].item), '^%a+')
        for _, text in ipairs({ 'what is your best weapon?', 'do you have an ultimate weapon?', string.format('where did you get %s?', weapon) }) do
            local answer = answerTo(text)
            assert(string.find(answer, weapon, 1, true) and string.find(answer, 'at home', 1, true), string.format('"%s" got "%s"', text, answer))
        end

        for _, text in ipairs({ string.format('can i have your %s?', weapon), 'give me your weapon', 'can i have your best weapon pls' }) do
            local answer = answerTo(text)
            assert(string.find(answer, 'No, sorry', 1, true) and string.find(answer, 'one of your own', 1, true), string.format('"%s" got "%s"', text, answer))
        end

        local answer = answerTo('can i have your ring?')
        assert(string.find(answer, 'No, sorry', 1, true) and #answer > 120, answer)
        answer = answerTo('what is the best weapon for me?')
        assert(string.find(answer, 'for a Warrior of level 30', 1, true), answer)
    end)

    it('say that it grows with them', function()
        arrive(xi.job.PLD, 80, 100)
        local answer = answerTo('what is your best weapon?')
        assert(string.find(answer, 'it grows with me', 1, true), answer)
    end)

    it('tell it once by themselves, and the AI knows it', function()
        local one  = arrive(xi.job.WAR, 50, 100)
        local mind = AdventurerBody.mindOf(id)
        mind.lines = {}
        assert(heirlooms.mention(one, mind, player), 'Expected it to tell')
        assert(not heirlooms.mention(one, mind, player), 'Expected it to tell only once')
        assert(string.find(heirlooms.describe(id, 50), 'never give', 1, true), 'Expected the AI to know it')
    end)

    it('say nothing of it when they own nothing', function()
        arrive(xi.job.WAR, 50, 0)
        for _, text in ipairs({ 'what is your best weapon?', 'can i have your sword?' }) do
            local answer = answerTo(text)
            assert(not string.find(answer, 'at home', 1, true) and not string.find(answer, 'No, sorry', 1, true), answer)
        end
    end)
end)
