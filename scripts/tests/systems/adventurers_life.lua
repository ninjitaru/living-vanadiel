describe('Adventurers live on', function()
    local function nothing()
    end

    local crafting = xi.adventurers.crafting
    local people   = xi.adventurers.people
    local travel   = xi.adventurers.travel
    local work     = xi.adventurers.work

    ---@type CClientEntityPair
    local player
    local ids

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

    local function create(name, params)
        local details = { name = name, job = xi.job.WAR, zone = xi.zone.WEST_RONFAURE, x = -126, y = -62, z = 273 }
        for key, value in pairs(params or {}) do
            details[key] = value
        end

        local id = CreateAdventurer(details)
        assert(id > 0, string.format('Expected %s to be created', name))
        table.insert(ids, id)
        return id
    end

    local function onlineCount()
        return #AdventurerBody.online()
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        ids            = {}
        crafting.board = {}
    end)

    after_each(function()
        for _, id in ipairs(ids) do
            DeleteAdventurer(id)
        end

        -- Mistakes in a script only show up in the log
        for _, line in pairs(xi.test.world:getLogs()) do
            assert(not string.find(line, 'could not think') and not string.find(line, 'could not answer'), line)
        end
    end)

    it('are never more than twelve in a zone', function()
        stub('xi.adventurers.onThink', nothing)
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        for index = 1, 15 do
            create(string.format('Crowd%s', string.char(96 + index)))
        end

        tickFor(40)
        assert(onlineCount() == 12, string.format('Expected 12, got %u', onlineCount()))
    end)

    it('all have a name of their own and a place to start', function()
        local seen = {}
        for _, person in ipairs(people.special) do
            assert(not seen[person[1]], string.format('%s is there twice', person[1]))
            seen[person[1]] = true
        end

        for _, name in ipairs(people.names) do
            assert(not seen[name], string.format('%s is there twice', name))
            seen[name] = true
        end

        assert(#people.special + #people.names >= xi.settings.main.ADVENTURER_COUNT, 'Expected enough people')
        for _, person in ipairs(people.special) do
            assert(people.placeIn(person[2]), string.format('Expected a place for %s in %s', person[1], travel.zoneName(person[2])))
        end
    end)

    it('fill the world', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        for _ = 1, 40 do
            assert(xi.adventurers.populate(true), 'Expected one more')
        end

        for _, list in ipairs({ people.special, people.names }) do
            for _, person in ipairs(list) do
                local id = GetAdventurerId(type(person) == 'table' and person[1] or person)
                if id then
                    table.insert(ids, id)
                end
            end
        end

        assert(#ids == 40, string.format('Expected 40, got %u', #ids))
    end)

    it('get better while nobody is looking', function()
        player   = xi.test.world:spawnPlayer({ zone = xi.zone.BASTOK_MINES })
        local id = create('Awayperson', { level = 10 })
        tickFor(2)
        xi.test.world:skipVanaDays(5 * 25)
        tickFor(2)
        player:gotoZone(AdventurerBody.whereIs(id))
        assert(tickFor(20, function()
            return IsAdventurerOnline(id)
        end), 'Expected to meet it')

        tickFor(4)
        local entity = GetPlayerByID(id)
        assert(entity and entity:getMainLvl() > 14, string.format('Expected a higher level, got %u', entity and entity:getMainLvl() or 0))
        assert(entity:getEquipID(xi.slot.BODY) ~= 0, 'Expected it to wear something')
    end)

    it('make things and get better at it', function()
        player      = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        player:setPos(-126, -62, 273, 0)
        local id    = create('Crafterperson')
        local think = xi.adventurers.onThink
        stub('xi.adventurers.onThink', nothing)
        tickFor(3)
        local entity = GetPlayerByID(id)
        assert(entity and think, 'Expected it to be there')
        local recipe = crafting.recipeFor(xi.item.CHUNK_OF_COPPER_ORE) or crafting.lesson(entity, 1, { hardest = 8, purse = 10000, hunts = 5 })
        assert(recipe, 'Expected something to make')
        entity:addItem({ id = recipe.crystal, quantity = 4, silent = true })
        for itemId, count in pairs(recipe.needs) do
            for _ = 1, count * 4 do
                entity:addItem({ id = itemId, silent = true })
            end
        end

        local mind       = AdventurerBody.mindOf(id)
        mind.notes.craft = { recipe = recipe, times = 4, memory = {} }
        local result
        for _ = 1, 200 do
            tickFor(1)
            mind.now  = mind.now + 1
            mind.zone = xi.zone.WEST_RONFAURE
            result    = work.practise(entity, mind)
            if result ~= 'busy' then
                break
            end
        end

        assert(result == 'done', string.format('Expected it to finish, got %s', result))
        assert(entity:hasItem(recipe.item) or entity:hasItem(recipe.better), 'Expected the result')
        assert(crafting.skillOf(entity, recipe.craft) > 0, 'Expected it to learn')
    end)

    it('pass on what another one is looking for', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.WEST_RONFAURE })
        player:setPos(-126, -62, 273, 0)
        stub('xi.adventurers.onThink', nothing)
        local first  = create('Giver')
        local second = create('Seeker')
        tickFor(4)
        local giver  = GetPlayerByID(first)
        local seeker = GetPlayerByID(second)
        assert(giver and seeker, 'Expected both')
        giver:addItem({ id = xi.item.ASH_LOG, quantity = 3, silent = true })
        seeker:setGil(1000)
        crafting.ask(second, 'Seeker', { [xi.item.ASH_LOG] = 2 }, 1000, false)

        local function keep()
            return 0
        end

        assert(crafting.helpOthers(giver, 1, keep) == xi.item.ASH_LOG, 'Expected it to help')
        assert(seeker:getItemCount(xi.item.ASH_LOG) == 2, 'Expected the logs')
        assert(giver:getItemCount(xi.item.ASH_LOG) == 1, 'Expected one log to be left')
        assert(seeker:getGil() < 1000, 'Expected it to pay')

        -- A player gets it by mail
        crafting.ask(player:getID(), player:getName(), { [xi.item.ASH_LOG] = 1 }, 1000, true)
        assert(crafting.helpOthers(giver, 1, keep) == xi.item.ASH_LOG, 'Expected it to help the player')
        assert(giver:getItemCount(xi.item.ASH_LOG) == 0, 'Expected it to be sent')
    end)

    it('never plan a way through a door someone can not open', function()
        player = xi.test.world:spawnPlayer({ zone = xi.zone.TEMPLE_OF_UGGALEPIH, level = 75 })
        local temple = xi.zone.TEMPLE_OF_UGGALEPIH
        local start  = people.placeIn(temple)
        local from   = { start[1], start[2], start[3] }
        player:setPos(from[1], from[2], from[3], 0)
        assert(not travel.plan(player, temple, from, xi.zone.SACRIFICIAL_CHAMBER), 'Expected no way in')
        assert(not travel.plan(player, temple, from, xi.zone.SACRIFICIAL_CHAMBER, { everything = true }), 'Expected no way in with every crystal either')
        assert(travel.missing(player, xi.zone.SACRIFICIAL_CHAMBER), 'Expected to know what is missing')

        player:addItem(xi.item.UGGALEPIH_KEY)
        assert(travel.plan(player, temple, from, xi.zone.SACRIFICIAL_CHAMBER), 'Expected a way in with the key')
        assert(not travel.missing(player, xi.zone.SACRIFICIAL_CHAMBER), 'Expected nothing to be missing')
        assert(#AdventurerAtlas.findRoute(temple, xi.zone.SACRIFICIAL_CHAMBER) == 0, 'Expected unseen trips to stay out')
    end)
end)
