describe('Adventurers understand spelling mistakes', function()
    local gear   = xi.adventurers.gear
    local travel = xi.adventurers.travel
    local words  = xi.adventurers.words

    it('count mistakes', function()
        for _, case in ipairs({ { 'sword', 'sword', 0 }, { 'sowrd', 'sword', 1 }, { 'swrd', 'sword', 1 }, { 'swoord', 'sword', 1 }, { 'swprd', 'sword', 1 }, { 'swp', 'sword', nil } }) do
            local count = words.mistakes(case[1], case[2], 2)
            assert(count == case[3], string.format('%s and %s: got %s', case[1], case[2], tostring(count)))
        end
    end)

    it('recognize a place', function()
        local cases =
        {
            ['how do i get to valkrum dunes'      ] = xi.zone.VALKURM_DUNES,
            ['where is garliage citadel'          ] = xi.zone.GARLAIGE_CITADEL,
            ['way to crawlers nset'               ] = xi.zone.CRAWLERS_NEST,
            ['how do i get to crawler nest'       ] = xi.zone.CRAWLERS_NEST,
            ['route to la thiene plataeu'         ] = xi.zone.LA_THEINE_PLATEAU,
            ['how to get to qufim iland'          ] = xi.zone.QUFIM_ISLAND,
            ['take me to selbnia'                 ] = xi.zone.SELBINA,
            ['how do i get to mhuara'             ] = xi.zone.MHAURA,
            ['go to jugnar forest'                ] = xi.zone.JUGNER_FOREST,
            ['how do i go to sothern sandoria'    ] = xi.zone.SOUTHERN_SAN_DORIA,
            ['way to pashow marshlands'           ] = xi.zone.PASHHOW_MARSHLANDS,
            ['how do i reach the eldime necropols'] = xi.zone.THE_ELDIEME_NECROPOLIS,
        }

        for text, zone in pairs(cases) do
            local found, sure = travel.findZone(text)
            assert(found == zone, string.format('"%s" became %s (%s)', text, found and travel.zoneName(found) or 'nothing', sure or ''))
        end
    end)

    it('recognize an item', function()
        local cases =
        {
            ['where can i get an acetics ring'] = 'Ascetics Ring',
            ['where do i find scale male'     ] = 'Scale Mail',
            ['make me a bronz dagger'         ] = 'Bronze Dagger',
            ['how do i make ash lumbr'        ] = 'Ash Lumber',
            ['who drops leaping bots'         ] = 'Leaping Boots',
            ['can you make a bronz sword'     ] = 'Bronze Sword',
            ['where to buy brass harnes'      ] = 'Brass Harness',
            ['how do i get emperor hairpn'    ] = 'Emperor Hairpin',
        }

        for text, name in pairs(cases) do
            local found, sure = gear.findItem(text)
            assert(found and gear.itemName(found) == name, string.format('"%s" became %s (%s)', text, found and gear.itemName(found) or 'nothing', sure or ''))
        end
    end)

    it('recognize a quest', function()
        for text, title in pairs({ ['how do i do the seamstres quest'] = 'The Seamstress', ['fahter and son quest'] = 'Father and Son' }) do
            local found = gear.findQuest(text)
            assert(found and found.quest[3] == title, string.format('"%s" became %s', text, found and found.quest[3] or 'nothing'))
        end
    end)

    it('do not hear a place or thing in small talk', function()
        for _, text in ipairs({
            'nice weather today', 'hello there', 'lets go', 'i am tired', 'what are you doing', 'good fight everyone', 'where are you from',
            'thank you so much', 'that was close', 'wait for me please', 'how old are you', 'i need to sleep soon',
        }) do
            local zone, sureZone = travel.findZone(text)
            local item, sureItem = gear.findItem(text)
            assert(not zone or sureZone == 'guess', string.format('"%s" became %s', text, zone and travel.zoneName(zone) or ''))
            assert(not item or sureItem == 'guess', string.format('"%s" became %s', text, item and gear.itemName(item) or ''))
        end
    end)

    it('recognize words they listen for, but not other real words', function()
        assert(words.says('any qeust for me', { 'quest' }), 'Expected a swapped letter to be fine')
        assert(words.says('upgarde my armr', { 'upgrade' }), 'Expected upgrade')
        assert(words.says('teach me goldsmtihing', { 'goldsmithing' }), 'Expected goldsmithing')
        assert(words.says('i want to lvel leathercrft', { 'leathercraft' }), 'Expected leathercraft')
        assert(not words.says('be our guest', { 'quest' }), 'Expected guest to stay guest')
        assert(not words.says('i hear you', { 'gear' }), 'Expected hear to stay hear')
        assert(not words.says('stay near me', { 'gear' }), 'Expected near to stay near')
    end)

    it('answer fast enough', function()
        travel.findZone('warm up')
        gear.findItem('warm up')
        local started = os.clock()
        for _ = 1, 20 do
            gear.findItem('where can i find a verry strnge itme of somekind')
        end

        local each = (os.clock() - started) / 20 * 1000
        assert(each < 25, string.format('Expected less than 25 ms for each question, got %.1f', each))
    end)
end)
