-----------------------------------
-- What adventurers know about getting around: every way to travel, and which one is fastest for someone.
-- The unlocks, prices and places come from the scripts of each travel system.
-----------------------------------
require('scripts/globals/adventurers/words')
require('scripts/globals/conquest')
require('scripts/globals/homepoint')
require('scripts/globals/maws')
require('scripts/globals/rental_chocobo')
require('scripts/globals/teleports')
-----------------------------------
local survival = require('scripts/globals/teleports/survival_guide_map')
local walks    = require('scripts/globals/adventurers/walks')
local learned  = require('scripts/globals/adventurers/learned')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.travel = xi.adventurers.travel or {}

local travel = xi.adventurers.travel
local words  = xi.adventurers.words

local walkSpeed  = 5   -- Yalms per second
local rideSpeed  = 8
local detour     = 1.4 -- Paths are longer than a straight line
local zoneChange = 10  -- Seconds to load the next zone
local unlockTime = 300 -- What it is worth to need one thing less that is not unlocked yet
local menuTime   = 15  -- Seconds to use a crystal, book or guard

travel.shortcutZones = 3 -- Further away than this and they offer a shortcut

-----------------------------------
-- Places the other scripts do not list
-----------------------------------

-- { zone, dock, zone it goes to, where it arrives, seconds between departures, seconds on board, gil, key item }
local ships =
{
    { xi.zone.SELBINA,              { 18, -1.4, -57    }, xi.zone.MHAURA,               { 14.9, -3.4, 18.4, 192 }, 1152, 1100, 100 },
    { xi.zone.MHAURA,               { 8.1, -1.4, 5.2   }, xi.zone.SELBINA,              { 32.5, -2.5, -45.5, 192 }, 1152, 1100, 100 },
    { xi.zone.MHAURA,               { 8.1, -1.4, 5.2   }, xi.zone.AHT_URHGAN_WHITEGATE, { -11, 2, -142, 192 }, 1152, 1100, 0, xi.keyItem.BOARDING_PERMIT },
    { xi.zone.AHT_URHGAN_WHITEGATE, { -11, 2, -142     }, xi.zone.MHAURA,               { 14.9, -3.4, 18.4, 192 }, 1152, 1100, 0 },
    { xi.zone.AHT_URHGAN_WHITEGATE, { 11, 2, 142       }, xi.zone.NASHMAU,              { 11, 2, -102, 128 }, 1152, 700, 300 },
    { xi.zone.NASHMAU,              { 11, 2, -102      }, xi.zone.AHT_URHGAN_WHITEGATE, { 11, 2, 142, 64 }, 1152, 700, 300 },
    { xi.zone.PORT_SAN_DORIA,       { -1, 0, 44        }, xi.zone.PORT_JEUNO,           { -87, 12, 116, 128 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.PORT_JEUNO,           { -87, 12, 116     }, xi.zone.PORT_SAN_DORIA,       { -1, 0, 44, 128 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.PORT_BASTOK,          { -36, 7, -58      }, xi.zone.PORT_JEUNO,           { -50, 12, -116, 0 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.PORT_JEUNO,           { -50, 12, -116    }, xi.zone.PORT_BASTOK,          { -36, 7, -58, 194 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.PORT_WINDURST,        { 228, -3, 76      }, xi.zone.PORT_JEUNO,           { 16, 12, -117, 0 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.PORT_JEUNO,           { 16, 12, -117     }, xi.zone.PORT_WINDURST,        { 228, -3, 76, 160 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS },
    { xi.zone.KAZHAM,               { -4, -3, 14       }, xi.zone.PORT_JEUNO,           { -24, 12, 116, 128 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS_FOR_KAZHAM },
    { xi.zone.PORT_JEUNO,           { -24, 12, 116     }, xi.zone.KAZHAM,               { -4, -3, 14, 66 }, 864, 550, 200, xi.keyItem.AIRSHIP_PASS_FOR_KAZHAM },
}

local airships = set{ xi.keyItem.AIRSHIP_PASS, xi.keyItem.AIRSHIP_PASS_FOR_KAZHAM }

local stables =
{
    [xi.zone.SOUTHERN_SAN_DORIA   ] = { -16.2, 1.5, -101.4 },
    [xi.zone.BASTOK_MINES         ] = { 43.8, 0.7, -108.6 },
    [xi.zone.WINDURST_WOODS       ] = { 136.1, -5.2, -126.8 },
    [xi.zone.UPPER_JEUNO          ] = { -56.3, 8, 109 },
    [xi.zone.LOWER_JEUNO          ] = { -89.2, -0.1, -200.1 },
    [xi.zone.PORT_JEUNO           ] = { 0, 8, 1.3 },
    [xi.zone.RABAO                ] = { 6.6, -0.5, -77.9 },
    [xi.zone.KAZHAM               ] = { -55.1, -10, -95.4 },
    [xi.zone.NORG                 ] = { -10.3, -0.7, -50.5 },
    [xi.zone.AL_ZAHBI             ] = { -65.3, 0, -39.5 },
    [xi.zone.LA_THEINE_PLATEAU    ] = { 453.7, 24.2, 20.2 },
    [xi.zone.KONSCHTAT_HIGHLANDS  ] = { 244.7, 24, 296.9 },
    [xi.zone.TAHRONGI_CANYON      ] = { 101.5, 40, 360.8 },
    [xi.zone.YHOATOR_JUNGLE       ] = { -273.3, 0.3, -149.8 },
    [xi.zone.EASTERN_ALTEPA_DESERT] = { -55.7, 3.9, 232.5 },
    [xi.zone.WAJAOM_WOODLANDS     ] = { -201, -10, 93.2 },
}

-- The guard who sends their own citizens to outposts
local outpostGuards =
{
    [xi.nation.SANDORIA] = { xi.zone.NORTHERN_SAN_DORIA, { 109.8, -0.2, -4.8   }, { 49, -1, 29, 164    } },
    [xi.nation.BASTOK  ] = { xi.zone.BASTOK_MINES,       { 94.4, 0.6, -66.1    }, { 89, 0, -66, 0      } },
    [xi.nation.WINDURST] = { xi.zone.PORT_WINDURST,      { 193.1, -12, 215.6   }, { 193, -12, 220, 64  } },
}

-- White mage spells. The crystal comes from the crag, or from its zone for the last three.
local teleportSpells =
{
    { xi.magic.spell.TELEPORT_HOLLA, 36, xi.keyItem.HOLLA_GATE_CRYSTAL,   xi.teleport.id.HOLLA },
    { xi.magic.spell.TELEPORT_DEM,   36, xi.keyItem.DEM_GATE_CRYSTAL,     xi.teleport.id.DEM   },
    { xi.magic.spell.TELEPORT_MEA,   36, xi.keyItem.MEA_GATE_CRYSTAL,     xi.teleport.id.MEA   },
    { xi.magic.spell.TELEPORT_YHOAT, 38, xi.keyItem.YHOATOR_GATE_CRYSTAL, xi.teleport.id.YHOAT },
    { xi.magic.spell.TELEPORT_ALTEP, 38, xi.keyItem.ALTEPA_GATE_CRYSTAL,  xi.teleport.id.ALTEP },
    { xi.magic.spell.TELEPORT_VAHZL, 42, xi.keyItem.VAHZL_GATE_CRYSTAL,   xi.teleport.id.VAHZL },
}

-----------------------------------
-- What they can explain. The words that ask for it, and the answer.
-----------------------------------

travel.methods =
{
    { { 'home point', 'homepoint', 'crystal' }, 'Touch a home point crystal once and you can always return to it from any other one. It is free inside the same city, and 500 to 1000 gil elsewhere.' },
    { { 'survival guide' }, 'Survival guides are books found in most wild zones. Read each one once, then travel between them for 1000 gil or 50 tabs.' },
    { { 'outpost' }, 'Outpost guards take you home, and the guard in your home city sends you out again. You must do a supply run to each outpost first.' },
    { { 'airship' }, 'Airships link each home city with Jeuno, and Jeuno with Kazham, for 200 gil. You need an airship pass, which comes from your nation\'s missions. Kazham has its own pass.' },
    { { 'ferry', 'boat', 'ship' }, 'Ferries run between Selbina and Mhaura, Mhaura and Aht Urhgan Whitegate, and Whitegate and Nashmau. They are slow but need no missions, except a permit for Aht Urhgan.' },
    { { 'chocobo', 'mount' }, 'A chocobo is much faster than walking and monsters leave you alone. Do the chocobo quest in Upper Jeuno at level 20, then rent one at any stable.' },
    { { 'teleport' }, 'White mages teleport from level 36 to the crags of Holla, Dem and Mea, and later to Yhoator, Altepa and Xarcabard. Everyone in the party needs the gate crystal of that place.' },
    { { 'warp' }, 'Black mages learn Warp at level 17, and Warp II sends a friend. Both take you to your home point. Anyone can use an instant warp scroll.' },
    { { 'escape', 'tractor' }, 'Black mages learn Escape at level 29. It takes the whole party to the entrance of a dungeon.' },
    { { 'maw', 'shadowreign', 'past' }, 'Cavernous Maws lead to the past. The first ones are in Batallia Downs, Rolanberry Fields and Sauromugue Champaign.' },
    { { 'waypoint', 'adoulin' }, 'Waypoints link Adoulin with its wild zones. They run on kinetic units, which you get by trading crystals to one.' },
    { { 'runic portal', 'assault' }, 'Runic portals go from Whitegate to the staging points. Visit each staging point once, then use an imperial standing permit.' },
    { { 'unity' }, 'Unity masters in the cities warp you near their wanted monsters, for some Unity accolades.' },
    { { 'abyssea' }, 'Abyssea is entered through the maws of Abyssea, after a talk with Joachim in Port Jeuno. You need traverser stones to stay.' },
    { { 'zone line', 'walk', 'on foot' }, 'Every zone line on the map leads to the next zone. Walking is free, and it lets you unlock home points and survival guides on the way.' },
}

travel.explain = function(text)
    for _, method in ipairs(travel.methods) do
        for _, word in ipairs(method[1]) do
            if words.says(text, { word }) then
                return method[2]
            end
        end
    end
end

-----------------------------------
-- Zone names
-----------------------------------

local spelling =
{
    [xi.zone.SOUTHERN_SAN_DORIA ] = 'Southern San d\'Oria',
    [xi.zone.NORTHERN_SAN_DORIA ] = 'Northern San d\'Oria',
    [xi.zone.PORT_SAN_DORIA     ] = 'Port San d\'Oria',
    [xi.zone.CHATEAU_DORAGUILLE ] = 'Chateau d\'Oraguille',
    [xi.zone.RULUDE_GARDENS     ] = 'Ru\'Lude Gardens',
    [xi.zone.KING_RANPERRES_TOMB] = 'King Ranperre\'s Tomb',
    [xi.zone.CRAWLERS_NEST      ] = 'Crawlers\' Nest',
    [xi.zone.RUAUN_GARDENS      ] = 'Ru\'Aun Gardens',
    [xi.zone.FEIYIN             ] = 'Fei\'Yin',
}

local nicknames =
{
    ['jeuno'      ] = xi.zone.LOWER_JEUNO,
    ['sandy'      ] = xi.zone.SOUTHERN_SAN_DORIA,
    ['san doria'  ] = xi.zone.SOUTHERN_SAN_DORIA,
    ['sandoria'   ] = xi.zone.SOUTHERN_SAN_DORIA,
    ['bastok'     ] = xi.zone.BASTOK_MARKETS,
    ['windurst'   ] = xi.zone.WINDURST_WOODS,
    ['windy'      ] = xi.zone.WINDURST_WOODS,
    ['dunes'      ] = xi.zone.VALKURM_DUNES,
    ['ronfaure'   ] = xi.zone.WEST_RONFAURE,
    ['gustaberg'  ] = xi.zone.NORTH_GUSTABERG,
    ['sarutabaruta'] = xi.zone.WEST_SARUTABARUTA,
    ['whitegate'  ] = xi.zone.AHT_URHGAN_WHITEGATE,
    ['aht urhgan' ] = xi.zone.AHT_URHGAN_WHITEGATE,
    ['sky'        ] = xi.zone.RUAUN_GARDENS,
    ['altepa'     ] = xi.zone.EASTERN_ALTEPA_DESERT,
    ['delkfutt'   ] = xi.zone.LOWER_DELKFUTTS_TOWER,
    ['adoulin'    ] = xi.zone.WESTERN_ADOULIN,
}

local smallWords = set{ 'of', 'the', 'de' }
local zoneNames
local zoneIndex

local vague = set{ 'castle', 'temple', 'dynamis', 'abyssea', 'cloister', 'eastern', 'western', 'northern', 'southern', 'throne', 'chamber', 'outpost', 'residential' }

local function loadZoneNames()
    zoneNames = {}
    local names = {}
    local short = {}
    for key, zone in pairs(xi.zone) do
        local parts = {}
        for word in string.gmatch(string.lower(key), '[^_]+') do
            local first = #parts == 0 or not smallWords[word]
            table.insert(parts, first and string.gsub(word, '^%l', string.upper) or word)
        end

        if #parts > 1 and parts[#parts] == 'S' then
            parts[#parts] = '[S]'
        end

        zoneNames[zone] = spelling[zone] or table.concat(parts, ' ')
        table.insert(names, { zoneNames[zone], zone })

        -- One telling word is enough, such as "Valkurm" or "Garlaige"
        local first = string.match(words.simplify(zoneNames[zone]), '^%a+')
        if
            first and
            #first >= 6 and
            parts[#parts] ~= '[S]' and
            not vague[first]
        then
            table.insert(short, { first, zone })
        end
    end

    -- Several zones can share a word, and pairs has no fixed order
    table.sort(short, function(a, b)
        return a[2] < b[2]
    end)

    for name, zone in pairs(nicknames) do
        table.insert(names, { name, zone })
    end

    for _, entry in ipairs(short) do
        table.insert(names, entry)
    end

    zoneIndex = words.index(names)
end

travel.zoneName = function(zone)
    if not zoneNames then
        loadZoneNames()
    end

    return zoneNames[zone] or 'somewhere'
end

-- The zone somebody mentions and how sure that is, see words.find
travel.findZone = function(text)
    if not zoneIndex then
        loadZoneNames()
    end

    -- "From Windurst to Jeuno" is about Jeuno
    local simple = words.simplify(text)
    local target = string.match(simple, ' from .- to (.+)') or string.match(simple, '^from .- to (.+)') or string.match(simple, '(.+) from ')
    local zone, sure, name = words.find(target or text, zoneIndex)
    if target and not zone then
        return words.find(text, zoneIndex)
    end

    return zone, sure, name
end

-----------------------------------
-- Ways out of a zone, other than walking
-----------------------------------

local pointsByZone
local guidesByZone

local function loadPoints()
    pointsByZone = {}
    guidesByZone = {}
    for index, point in pairs(xi.homepoint.points) do
        local zone = point.dest[5]
        pointsByZone[zone] = pointsByZone[zone] or {}
        table.insert(pointsByZone[zone], { index = index, point = point })
    end

    for _, guide in pairs(survival.survivalGuides) do
        guidesByZone[guide.zoneId] = guide
    end
end

local function hasPoint(traveller, index)
    return traveller:hasTeleport(xi.teleport.type.HOMEPOINT, index % 32, math.floor(index / 32))
end

local function hasGuide(traveller, guide)
    return traveller:hasTeleport(xi.teleport.type.SURVIVAL, guide.groupIndex - 1, guide.group - 1)
end

-- Each of these calls add(link) for the ways to leave a zone. everything ignores what the traveller has unlocked, and
-- link.locked counts how much that is.

local function addShips(traveller, zone, everything, basic, add)
    for _, ship in ipairs(ships) do
        if
            ship[1] == zone and
            (basic or everything or not ship[8] or traveller:hasKeyItem(ship[8]))
        then
            add({
                kind    = airships[ship[8]] and 'airship' or 'ferry',
                start   = ship[2],
                to      = ship[3],
                arrival = ship[4],
                seconds = ship[5] / 2 + ship[6],
                gil     = ship[7],
                locked  = ship[8] and not traveller:hasKeyItem(ship[8]) and 1 or 0,
            })
        end
    end
end

local function addHomePoints(traveller, zone, everything, add)
    -- Either end must be a crystal. The one here only has to exist.
    for _, here in ipairs(pointsByZone[zone] or {}) do
        for toZone, there in pairs(pointsByZone) do
            for _, entry in ipairs(toZone ~= zone and there or {}) do
                local known = hasPoint(traveller, entry.index)
                if everything or known then
                    local free = here.point.group == entry.point.group and entry.point.group ~= 0
                    add({
                        kind    = 'homepoint',
                        start   = here.point.dest,
                        to      = toZone,
                        arrival = entry.point.dest,
                        seconds = menuTime,
                        gil     = free and 0 or 500 * entry.point.fee,
                        locked  = known and 0 or 1,
                    })
                    break
                end
            end
        end
    end
end

local function addGuides(traveller, zone, everything, add)
    local guide = guidesByZone[zone]
    local knowsGuide = guide and hasGuide(traveller, guide)
    if guide and (everything or knowsGuide) then
        for toZone, other in pairs(guidesByZone) do
            local knowsOther = hasGuide(traveller, other)
            if toZone ~= zone and (everything or knowsOther) then
                add({
                    kind    = 'guide',
                    start   = { guide.posX, guide.posY, guide.posZ },
                    to      = toZone,
                    arrival = { other.posX, other.posY, other.posZ, other.posRot },
                    seconds = menuTime,
                    gil     = 1000,
                    locked  = (knowsGuide and 0 or 1) + (knowsOther and 0 or 1),
                })
            end
        end
    end
end

local function addOutposts(traveller, zone, add)
    local guard = outpostGuards[traveller:getNation()]
    for region, outpost in pairs(xi.conquest.outposts) do
        local dest = xi.teleport.outpostDestinations[region]
        if
            guard and
            dest and
            xi.conquest.canTeleportToOutpost(traveller, region)
        then
            local fee = xi.conquest.outpostFee(traveller, region)
            if guard[1] == zone then
                add({ kind = 'outpost', start = guard[2], to = outpost.zone, arrival = dest, seconds = menuTime, gil = fee })
            elseif outpost.zone == zone then
                add({ kind = 'outpost', start = dest, to = guard[1], arrival = guard[3], seconds = menuTime, gil = fee })
            end
        end
    end
end

local function addChocobos(traveller, zone, everything, add)
    local stable = xi.rentalChocobo.chocoboInfo[zone]
    if
        stable and
        stables[zone] and
        traveller:getMainLvl() >= stable.levelReq and
        (everything or traveller:hasKeyItem(xi.keyItem.CHOCOBO_LICENSE))
    then
        local level = traveller:getMainLvl()
        add({
            kind    = 'chocobo',
            start   = stables[zone],
            to      = stable.pos and stable.pos[5] or zone,
            arrival = stable.pos or stables[zone],
            seconds = menuTime,
            gil     = stable.premiumCost and 100 + level * 2 or 50 + level,
            rides   = true,
            locked  = traveller:hasKeyItem(xi.keyItem.CHOCOBO_LICENSE) and 0 or 1,
        })
    end
end

local function addSpells(traveller, zone, add)
    if traveller:getMainJob() == xi.job.WHM then
        for _, entry in ipairs(teleportSpells) do
            local dest = xi.teleport.destination[entry[4]]
            if
                dest[5] ~= zone and
                traveller:getMainLvl() >= entry[2] and
                traveller:hasSpell(entry[1]) and
                traveller:hasKeyItem(entry[3])
            then
                add({ kind = 'spell', to = dest[5], arrival = dest, seconds = 30, gil = 0 })
            end
        end
    end
end

local function addMaws(traveller, zone, add)
    local maw = xi.maws.pastMaws[zone]
    if maw and traveller:hasTeleport(xi.teleport.type.PAST_MAW, maw.bit) then
        local back = xi.maws.pastMaws[maw.dest[5]]
        add({ kind = 'maw', start = back and back.dest or maw.dest, to = maw.dest[5], arrival = maw.dest, seconds = menuTime, gil = 0 })
    end
end

local function forEachLink(traveller, zone, everything, basic, add)
    addShips(traveller, zone, everything, basic, add)
    if basic then
        return
    end

    if not pointsByZone then
        loadPoints()
    end

    addHomePoints(traveller, zone, everything, add)
    addGuides(traveller, zone, everything, add)
    addOutposts(traveller, zone, add)
    addChocobos(traveller, zone, everything, add)
    addSpells(traveller, zone, add)
    addMaws(traveller, zone, add)
end

-----------------------------------
-- The fastest trip
-----------------------------------

local exitsByZone = {}

local function exitsOf(zone)
    if not exitsByZone[zone] then
        exitsByZone[zone] = {}
        for _, exit in ipairs(AdventurerAtlas.exits(zone)) do
            -- Mog House doors lead back to the same zone
            if exit.to ~= zone then
                exit.kind    = 'walk'
                exit.seconds = 0
                table.insert(exitsByZone[zone], exit)
            end
        end
    end

    return exitsByZone[zone]
end

-- Exits that can only be used the other way: { from, to }
local oneWay =
{
    { xi.zone.JUGNER_FOREST, xi.zone.KING_RANPERRES_TOMB },
}

local function has(keyItem)
    return function(traveller)
        return traveller:hasKeyItem(keyItem)
    end
end

local function carries(item)
    return function(traveller)
        return traveller:hasItem(item)
    end
end

local function finished(log, mission)
    return function(traveller)
        return traveller:hasCompletedMission(log, mission)
    end
end

local function never()
    return false
end

local function hasQuadavSet(traveller)
    return traveller:hasKeyItem(xi.keyItem.SILVER_BELL) and
        traveller:hasKeyItem(xi.keyItem.CORUSCANT_ROSARY) and
        traveller:hasKeyItem(xi.keyItem.BLACK_MATINEE_NECKLACE)
end

local function isHeavy(traveller)
    return traveller:getRace() == xi.race.GALKA or traveller:hasKeyItem(xi.keyItem.LOADSTONE)
end

-- Doors on the way that not everyone can open: { whether this traveller can, what it takes }.
-- walks.lua says which walk passes which one. Nobody is ever sent through a door they cannot open.
local locks =
{
    moon       = { has(xi.keyItem.MOONGATE_PASS), 'a Moongate Pass, from a search inside Ro\'Maeve' },
    sky        = { has(xi.keyItem.CERULEAN_CRYSTAL), 'the Cerulean Crystal, from the Rise of the Zilart missions' },
    orb        = { has(xi.keyItem.CRIMSON_ORB), 'the Crimson Orb, from a quest that starts with Sedal-Godjal in Davoi' },
    torch      = { has(xi.keyItem.YAGUDO_TORCH), 'a Yagudo Torch, from the nation missions' },
    charm      = { has(xi.keyItem.PORTAL_CHARM), 'the Portal Charm, for which you trade a rolanberry to Kupipi in Heavens Tower' },
    rhinostery = { has(xi.keyItem.RHINOSTERY_CERTIFICATE), 'a Rhinostery Certificate, from the quest Toraimarai Turmoil in Windurst' },
    stones     = { has(xi.keyItem.POUCH_OF_WEIGHTED_STONES), 'a Pouch of Weighted Stones, found in Garlaige Citadel, or friends to open the gate' },
    plate      = { has(xi.keyItem.CAST_METAL_PLATE), 'a Cast Metal Plate, from someone on Mount Zhayolm' },
    lamian     = { carries(xi.item.LAMIAN_FANG_KEY), 'a Lamian Fang Key, which the Lamiae drop' },
    tonberry   = { carries(xi.item.UGGALEPIH_KEY), 'an Uggalepih Key, which the Tonberries drop' },
    worship    = { finished(xi.mission.log_id.COP, xi.mission.id.cop.THE_SECRETS_OF_WORSHIP), 'the Chains of Promathia mission "The Secrets of Worship"' },
    city       = { finished(xi.mission.log_id.COP, xi.mission.id.cop.THE_LOST_CITY), 'the Chains of Promathia mission "The Lost City"' },
    altepa     = { never, 'someone to open that door from the inside' },
    lanterns   = { never, 'the lanterns in there to be lit with rancor flames' },
    quadav     = { hasQuadavSet, 'the Silver Bell, the Coruscant Rosary and the Black Matinee Necklace' },
    weight     = { isHeavy, 'a Loadstone or a Galka, to be heavy enough for the door' },
}

-- Exits where the door is right at the zone line, so that no walk shows it: [from] = { [to] = lock }
local gates =
{
    [xi.zone.ROMAEVE         ] = { [xi.zone.HALL_OF_THE_GODS] = 'moon' },
    [xi.zone.HALL_OF_THE_GODS] = { [xi.zone.RUAUN_GARDENS   ] = 'sky'  },
}

-- Whether every walk to this neighbour passes a locked door
local function isLockedOff(zone, to)
    local passes = false
    for _, exit in ipairs(AdventurerAtlas.exits(zone)) do
        for _, entrance in ipairs(exit.to == to and walks[zone] or {}) do
            local yalms = entrance[4][exit.exit] or -1

            -- Right next to the exit is where someone comes out of it
            if yalms >= 10 then
                if not entrance[5] or not entrance[5][exit.exit] then
                    return false
                end

                passes = true
            end
        end
    end

    return passes
end

-- The server's own routes only know the zone lines, so tell it which ones not to use
travel.start = function()
    for _, exit in ipairs(oneWay) do
        AdventurerAtlas.block(exit[1], exit[2])
    end

    for from, exits in pairs(gates) do
        for to, _ in pairs(exits) do
            AdventurerAtlas.block(from, to)
        end
    end

    for zone, _ in pairs(walks) do
        for _, exit in ipairs(AdventurerAtlas.exits(zone)) do
            if isLockedOff(zone, exit.to) then
                AdventurerAtlas.block(zone, exit.to)
            end
        end
    end
end

-- The lock on the way from a node to an exit that stops this traveller, or nil
local function lockTo(traveller, node, exit)
    local lock = gates[node.zone] and gates[node.zone][exit.to]
    if not lock and node.entrance and node.entrance[5] then
        lock = node.entrance[5][exit.exit]
    end

    if lock and not locks[lock][1](traveller) then
        return lock
    end
end

local function isOneWay(from, to)
    for _, exit in ipairs(oneWay) do
        if exit[1] == from and exit[2] == to then
            return true
        end
    end

    return false
end

local function away(a, b)
    return math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2) * detour
end

-- The closest known way into the zone, and how far off that is
local function entranceNear(zone, pos)
    local closest
    local gap
    for _, entrance in ipairs(walks[zone] or {}) do
        -- Another floor is further than it looks
        local distance = away(pos, entrance) + math.abs(pos[2] - entrance[2]) * 3
        if not gap or distance < gap then
            closest = entrance
            gap     = distance
        end
    end

    return closest, gap
end

-- Cliffs and water split some zones into parts that are not connected. A name for the part this entrance is in.
local partOf = {}

local function nameOfPart(zone, entrance)
    if not entrance then
        return zone
    end

    if not partOf[entrance] then
        local closed = {}
        for _, exit in ipairs(exitsOf(zone)) do
            if entrance[4][exit.exit] == -1 then
                table.insert(closed, exit.exit)
            end
        end

        partOf[entrance] = string.format('%u %s', zone, table.concat(closed, ' '))
    end

    return partOf[entrance]
end

-- Yalms on foot to an exit, or nil if it cannot be reached from there
local function walkTo(node, exit)
    local known = node.entrance and node.entrance[4][exit.exit] or -2
    if known == -1 then
        return nil
    elseif known >= 0 and node.gap < 30 then
        return known + node.gap
    end

    return away(node.pos, exit.start)
end

-- How much longer a way round may take, in seconds
local detourTime = 1800

-- mode.basic:      only zone lines and ships, whoever asks
-- mode.everything: as if every crystal, book, pass and license were unlocked. Locked doors stay locked.
-- mode.careful:    a level: rather a long way round than past monsters that are too strong for it
-- mode.anyDoor:    also through locked doors, to find out what someone is missing
-- Returns { legs, seconds, gil }, or nil if there is no way there
travel.plan = function(traveller, from, pos, to, mode)
    mode = mode or {}
    if from == to then
        return { legs = {}, seconds = 0, gil = 0 }
    end

    local purse = traveller:getGil()
    if mode.basic or mode.everything then
        purse = math.huge
    end

    local open = {}
    local best = { [false] = {}, [true] = {} }
    local done = { [false] = {}, [true] = {} }

    -- On foot and riding are separate, because riding makes the zones after it faster
    local function add(node)
        node.entrance, node.gap = entranceNear(node.zone, node.pos)
        node.part               = nameOfPart(node.zone, node.entrance)

        local known = best[node.rides][node.part]
        if not known or node.weight < known then
            best[node.rides][node.part] = node.weight
            table.insert(open, node)
        end
    end

    local function reach(node, link, rides, yalms, lock)
        local walk    = yalms or (link.start and away(node.pos, link.start)) or 0
        local speed   = node.rides and rideSpeed or walkSpeed
        local cost    = walk / speed + link.seconds + zoneChange
        local seconds = node.seconds + cost
        local weight  = node.weight + cost + (link.locked or 0) * unlockTime
        if mode.careful and link.to ~= to and (learned.danger[link.to] or 0) > mode.careful + 10 then
            weight = weight + detourTime
        end

        local gil     = node.gil + (link.gil or 0)
        if gil <= purse then
            add({ zone = link.to, pos = link.arrival, seconds = seconds, weight = weight, gil = gil, rides = rides, previous = node, link = link, cost = cost, lock = lock })
        end
    end

    add({ zone = from, pos = pos, seconds = 0, weight = 0, gil = 0, rides = false })

    while #open > 0 do
        local nearest = 1
        for index = 2, #open do
            if open[index].weight < open[nearest].weight then
                nearest = index
            end
        end

        local node = open[nearest]
        open[nearest] = open[#open]
        open[#open]   = nil

        if node.zone == to then
            local trip = { legs = {}, seconds = node.seconds, gil = node.gil }
            while node.previous do
                table.insert(trip.legs, 1, {
                    kind    = node.link.kind,
                    from    = node.previous.zone,
                    start   = node.link.start or node.previous.pos,
                    exit    = node.link.exit,
                    to      = node.zone,
                    arrival = node.pos,
                    seconds = node.cost,
                    rides   = node.previous.rides,
                    lock    = node.lock,
                })
                node = node.previous
            end

            return trip
        end

        if not done[node.rides][node.part] then
            done[node.rides][node.part] = true
            for _, exit in ipairs(exitsOf(node.zone)) do
                local lock  = lockTo(traveller, node, exit)
                local yalms = not isOneWay(node.zone, exit.to) and (mode.anyDoor or not lock) and walkTo(node, exit)
                if yalms then
                    reach(node, exit, node.rides and AdventurerAtlas.canRide(exit.to), yalms, lock)
                end
            end

            forEachLink(traveller, node.zone, mode.everything, mode.basic, function(link)
                reach(node, link, link.rides == true)
            end)
        end
    end
end

-----------------------------------
-- Telling someone about it
-----------------------------------

local steps =
{
    homepoint = 'take the home point to %s',
    guide     = 'use the survival guide to %s',
    outpost   = 'ask the outpost guard for %s',
    airship   = 'take the airship to %s',
    ferry     = 'take the ferry to %s',
    chocobo   = 'rent a chocobo, which starts in %s',
    spell     = 'teleport to %s',
    maw       = 'step through the maw to %s',
}

-- "walk through A and B to C, then take the airship to D"
travel.describe = function(trip)
    local parts = {}
    local index = 1
    while index <= #trip.legs do
        local leg = trip.legs[index]
        if leg.kind == 'walk' then
            local through = {}
            while trip.legs[index + 1] and trip.legs[index + 1].kind == 'walk' do
                table.insert(through, travel.zoneName(trip.legs[index].to))
                index = index + 1
            end

            local verb = leg.rides and 'ride' or 'walk'
            local goal = travel.zoneName(trip.legs[index].to)
            if #through == 0 then
                table.insert(parts, string.format('%s to %s', verb, goal))
            else
                table.insert(parts, string.format('%s through %s to %s', verb, table.concat(through, ', '), goal))
            end
        else
            table.insert(parts, string.format(steps[leg.kind], travel.zoneName(leg.to)))
        end

        index = index + 1
    end

    return table.concat(parts, ', then ')
end

travel.minutes = function(trip)
    local minutes = math.max(1, math.ceil(trip.seconds / 60))
    return string.format('%u minute%s', minutes, minutes == 1 and '' or 's')
end

-- A place in a zone to begin from, or nil
travel.spotIn = function(zone)
    if not pointsByZone then
        loadPoints()
    end

    local here = pointsByZone[zone] and pointsByZone[zone][1]
    if here then
        return { here.point.dest[1], here.point.dest[2], here.point.dest[3] }
    end

    local exit = exitsOf(zone)[1]
    return exit and { exit.arrival[1], exit.arrival[2], exit.arrival[3] }
end

-- What someone still needs to get into a zone, or nil if no door is in the way
travel.missing = function(traveller, to)
    local pos  = traveller:getPos()
    local trip = travel.plan(traveller, traveller:getZoneID(), { pos.x, pos.y, pos.z }, to, { basic = true, anyDoor = true })
    for _, leg in ipairs(trip and trip.legs or {}) do
        if leg.lock then
            return locks[leg.lock][2]
        end
    end
end

-- The place next to a zone, right where its zone line is: { zone, x, y, z, rotation }. Also how many zones away it is.
travel.findEdge = function(traveller, to)
    local pos  = traveller:getPos()
    local trip = travel.plan(traveller, traveller:getZoneID(), { pos.x, pos.y, pos.z }, to, { basic = true })
    if not trip or #trip.legs == 0 then
        return nil, 0
    end

    local last = trip.legs[#trip.legs]
    local spot = { last.start[1], last.start[2], last.start[3], last.start[4] or 0 }

    -- Where you stand after coming out of it, which is close to the line but not on it
    for _, exit in ipairs(exitsOf(to)) do
        if last.kind == 'walk' and exit.to == last.from then
            spot = exit.arrival
        end
    end

    return { zone = last.from, x = spot[1], y = spot[2], z = spot[3], rotation = spot[4] or 0 }, #trip.legs
end

-----------------------------------
-- An adventurer's own unlocks
-----------------------------------

local crystals =
{
    [xi.zone.LA_THEINE_PLATEAU    ] = xi.keyItem.HOLLA_GATE_CRYSTAL,
    [xi.zone.KONSCHTAT_HIGHLANDS  ] = xi.keyItem.DEM_GATE_CRYSTAL,
    [xi.zone.TAHRONGI_CANYON      ] = xi.keyItem.MEA_GATE_CRYSTAL,
    [xi.zone.YHOATOR_JUNGLE       ] = xi.keyItem.YHOATOR_GATE_CRYSTAL,
    [xi.zone.EASTERN_ALTEPA_DESERT] = xi.keyItem.ALTEPA_GATE_CRYSTAL,
    [xi.zone.XARCABARD            ] = xi.keyItem.VAHZL_GATE_CRYSTAL,
}

-- Unlocks what a player would touch on the way through
travel.unlockHere = function(adventurer)
    if not pointsByZone then
        loadPoints()
    end

    local zone = adventurer:getZoneID()
    for _, here in ipairs(pointsByZone[zone] or {}) do
        if not hasPoint(adventurer, here.index) then
            adventurer:addTeleport(xi.teleport.type.HOMEPOINT, here.index % 32, math.floor(here.index / 32))
        end
    end

    local guide = guidesByZone[zone]
    if guide and not hasGuide(adventurer, guide) then
        adventurer:addTeleport(xi.teleport.type.SURVIVAL, guide.groupIndex - 1, guide.group - 1)
    end

    if crystals[zone] and not adventurer:hasKeyItem(crystals[zone]) then
        adventurer:addKeyItem(crystals[zone])
    end
end

-- What it would have learned by now
travel.learn = function(adventurer)
    if
        adventurer:getMainLvl() >= 20 and
        not adventurer:hasKeyItem(xi.keyItem.CHOCOBO_LICENSE)
    then
        adventurer:addKeyItem(xi.keyItem.CHOCOBO_LICENSE)
    end

    for _, entry in ipairs(adventurer:getMainJob() == xi.job.WHM and teleportSpells or {}) do
        if
            adventurer:getMainLvl() >= entry[2] and
            not adventurer:hasSpell(entry[1])
        then
            adventurer:addSpell(entry[1], { silentLog = true })
        end
    end
end

-- Pays for a trip and sets off. Returns whether there is a way.
travel.go = function(adventurer, zone)
    local pos  = adventurer:getPos()
    local trip = travel.plan(adventurer, adventurer:getZoneID(), { pos.x, pos.y, pos.z }, zone)
    if not trip or #trip.legs == 0 then
        return false
    end

    if trip.gil > 0 then
        adventurer:delGil(trip.gil)
    end

    AdventurerBody.startTrip(adventurer:getID(), trip.legs)
    return true
end

-- Someone to talk to. Some people are there twice, because scenes have their own hidden copy.
---@param zone CZone
---@param name string
travel.findPerson = function(zone, name)
    local hidden
    for _, entity in ipairs(zone:queryEntitiesByName(name)) do
        if entity:getStatus() == xi.status.NORMAL then
            return entity
        end

        hidden = hidden or entity
    end

    return hidden
end

return travel
