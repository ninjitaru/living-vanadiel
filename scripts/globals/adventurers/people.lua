-----------------------------------
-- Who lives in Vana'diel. The special ones have a home where a player meets them first; after that they travel too, but
-- keep coming back to it. The others can be anywhere that suits their level.
-----------------------------------
require('scripts/globals/homepoint')
require('scripts/globals/adventurers/roles')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.people = xi.adventurers.people or {}

local people = xi.adventurers.people
local roles  = xi.adventurers.roles

local job  = xi.job
local race = xi.race
local zone = xi.zone

-- Each home town and each stretch of wild has someone to take the hits, someone to heal and someone who strengthens the
-- others. { name, home, level, race, job, courage, kindness, curiosity, patience, sociability, nation }
people.special =
{
    -- San d'Oria
    { 'Audemar',    zone.SOUTHERN_SAN_DORIA,    12, race.ELVAAN_M, job.PLD, 90, 70, 20, 60, 80, xi.nation.SANDORIA },
    { 'Liselle',    zone.NORTHERN_SAN_DORIA,    18, race.ELVAAN_F, job.WHM, 40, 95, 30, 90, 70, xi.nation.SANDORIA },
    { 'Corbinel',   zone.PORT_SAN_DORIA,         6, race.HUME_M,   job.THF, 30, 40, 90, 20, 95, xi.nation.SANDORIA },
    { 'Yvraine',    zone.WEST_RONFAURE,          5, race.ELVAAN_F, job.BRD, 60, 60, 70, 50, 40, xi.nation.SANDORIA },
    { 'Tancrede',   zone.LA_THEINE_PLATEAU,     17, race.ELVAAN_M, job.DRG, 80, 50, 60, 40, 30, xi.nation.SANDORIA },
    { 'Ghislane',   zone.JUGNER_FOREST,         24, race.ELVAAN_F, job.DRK, 70, 30, 95, 30, 35, xi.nation.SANDORIA },

    -- Bastok
    { 'Brunhold',   zone.BASTOK_MINES,          15, race.GALKA,    job.MNK, 85, 65, 20, 80, 25, xi.nation.BASTOK },
    { 'Karolina',   zone.BASTOK_MARKETS,        10, race.HUME_F,   job.BLM, 50, 55, 80, 40, 90, xi.nation.BASTOK },
    { 'Ironmoss',   zone.PORT_BASTOK,           22, race.GALKA,    job.WAR, 95, 45, 15, 70, 20, xi.nation.BASTOK },
    { 'Dietmar',    zone.METALWORKS,            30, race.HUME_M,   job.SCH, 45, 60, 65, 95, 50, xi.nation.BASTOK },
    { 'Wilhelmine', zone.NORTH_GUSTABERG,        4, race.HUME_F,   job.PLD, 75, 70, 60, 30, 85, xi.nation.BASTOK },
    { 'Graystone',  zone.KONSCHTAT_HIGHLANDS,   19, race.GALKA,    job.RUN, 90, 80, 40, 85, 15, xi.nation.BASTOK },
    { 'Sieghard',   zone.PASHHOW_MARSHLANDS,    26, race.HUME_M,   job.COR, 65, 35, 75, 50, 40, xi.nation.BASTOK },

    -- Windurst
    { 'Popokko',    zone.WINDURST_WATERS,        9, race.TARU_M,   job.BLM, 35, 60, 95, 25, 95, xi.nation.WINDURST },
    { 'Kimimi',     zone.WINDURST_WALLS,        20, race.TARU_F,   job.WHM, 25, 98, 50, 85, 75, xi.nation.WINDURST },
    { 'Tazhna',     zone.WINDURST_WOODS,        14, race.MITHRA,   job.BRD, 70, 50, 85, 20, 80, xi.nation.WINDURST },
    { 'Ryumomo',    zone.PORT_WINDURST,          7, race.TARU_F,   job.GEO, 55, 75, 70, 60, 85, xi.nation.WINDURST },
    { 'Sahjira',    zone.EAST_SARUTABARUTA,      5, race.MITHRA,   job.MNK, 85, 45, 65, 15, 60, xi.nation.WINDURST },
    { 'Miklovo',    zone.TAHRONGI_CANYON,       18, race.TARU_M,   job.PLD, 98, 55, 55, 30, 90, xi.nation.WINDURST },
    { 'Rehnya',     zone.MERIPHATAUD_MOUNTAINS, 28, race.MITHRA,   job.RNG, 75, 40, 90, 35, 45, xi.nation.WINDURST },

    -- Jeuno and the ports
    { 'Valdric',    zone.LOWER_JEUNO,           35, race.HUME_M,   job.PLD, 80, 60, 40, 60, 65, xi.nation.BASTOK },
    { 'Oriane',     zone.UPPER_JEUNO,           40, race.ELVAAN_F, job.WHM, 45, 90, 35, 90, 55, xi.nation.SANDORIA },
    { 'Shantolu',   zone.PORT_JEUNO,            33, race.TARU_F,   job.BLM, 60, 30, 85, 20, 95, xi.nation.WINDURST },
    { 'Halvardt',   zone.RULUDE_GARDENS,        50, race.GALKA,    job.WAR, 90, 50, 25, 75, 20, xi.nation.BASTOK },
    { 'Merrick',    zone.SELBINA,               20, race.HUME_M,   job.COR, 50, 65, 80, 55, 90, xi.nation.BASTOK },
    { 'Nashira',    zone.MHAURA,                21, race.MITHRA,   job.RDM, 60, 70, 75, 60, 70, xi.nation.WINDURST },
    { 'Kazuho',     zone.NORG,                  55, race.HUME_M,   job.SAM, 95, 30, 45, 65, 15, xi.nation.BASTOK },
    { 'Tijahra',    zone.KAZHAM,                32, race.MITHRA,   job.NIN, 80, 60, 70, 40, 80, xi.nation.WINDURST },
    { 'Dunewalker', zone.RABAO,                 45, race.GALKA,    job.SAM, 85, 70, 60, 95, 30, xi.nation.BASTOK },

    -- The wild
    { 'Saltbeard',  zone.VALKURM_DUNES,         16, race.GALKA,    job.WAR, 70, 85, 30, 95, 70, xi.nation.BASTOK },
    { 'Emmeline',   zone.BUBURIMU_PENINSULA,    20, race.HUME_F,   job.WHM, 55, 88, 65, 70, 60, xi.nation.WINDURST },
    { 'Frostine',   zone.BEAUCEDINE_GLACIER,    42, race.ELVAAN_F, job.SMN, 70, 35, 60, 80, 20, xi.nation.SANDORIA },
    { 'Quillon',    zone.QUFIM_ISLAND,          24, race.HUME_M,   job.RDM, 65, 60, 55, 50, 75, xi.nation.SANDORIA },
    { 'Oldroot',    zone.THE_SANCTUARY_OF_ZITAH, 48, race.GALKA,   job.WHM, 50, 92, 50, 98, 25, xi.nation.WINDURST },
}

-- Everybody else
people.names =
{
    'Aldwin',    'Berengar',  'Cateline',  'Dorvane',   'Eglantine', 'Fulcard',   'Gerswinde', 'Hadrien',   'Isolde',    'Joscelin',
    'Kunibert',  'Leofric',   'Mathilde',  'Norbert',   'Odalric',   'Perrine',   'Quennel',   'Rosamund',  'Sigwald',   'Theobald',
    'Ursoline',  'Volkmar',   'Wendelin',  'Ysabeau',   'Zacharie',  'Ansgar',    'Brigida',   'Clothild',  'Drogon',    'Emeric',
    'Fabrizia',  'Gaspard',   'Hedwiga',   'Ingomar',   'Jehanne',   'Konradin',  'Lothaire',  'Melisende', 'Nivard',    'Ottokar',
    'Philomene', 'Reinhild',  'Sebald',    'Tristane',  'Ulbrecht',  'Vivienne',  'Wolfram',   'Zelinde',   'Bobodda',   'Chichiri',
    'Dudumaro',  'Fafaro',    'Gugumi',    'Hohoppa',   'Jajalo',    'Kekeru',    'Lulupe',    'Mamorio',   'Nanako',    'Papayo',
    'Rarimi',    'Susuki',    'Totorro',   'Yuyuko',    'Zozonna',   'Kororo',    'Pipiran',   'Momolu',    'Tetemo',    'Ririka',
    'Ashkara',   'Behnuri',   'Chahla',    'Dahliyah',  'Fahrii',    'Jaleena',   'Khilra',    'Lehkoni',   'Mahrii',    'Nahzuri',
    'Pahreen',   'Qiltara',   'Rhaskia',   'Sohrii',    'Tahmina',   'Velkhari',  'Yahliya',   'Zahrani',   'Amberfist', 'Bouldergaze',
    'Coalbrow',  'Deepvein',  'Emberjaw',  'Flintback', 'Gravelsong', 'Hammerfell', 'Kindlerock', 'Loamhand', 'Mossback', 'Oakenmaw',
    'Quarrymane', 'Rustmantle', 'Slatebreaker', 'Thundermane', 'Umberclaw', 'Basaltine', 'Cedarbark', 'Duskmane', 'Eldergrip', 'Fernwhisper',
    'Garnette',  'Hollis',    'Ivarre',    'Jocosa',    'Lennart',   'Marisol',
}

-- Where the ordinary ones begin, by nation
local cities =
{
    [xi.nation.SANDORIA] = { zone.SOUTHERN_SAN_DORIA, zone.NORTHERN_SAN_DORIA, zone.PORT_SAN_DORIA },
    [xi.nation.BASTOK  ] = { zone.BASTOK_MINES,       zone.BASTOK_MARKETS,     zone.PORT_BASTOK    },
    [xi.nation.WINDURST] = { zone.WINDURST_WATERS,    zone.WINDURST_WALLS,     zone.WINDURST_WOODS },
}

-- Somewhere to stand in a zone: at its home point, or where another zone leads into it
people.placeIn = function(where)
    for _, point in pairs(xi.homepoint.points) do
        if point.dest[5] == where then
            return point.dest
        end
    end

    for _, exit in ipairs(AdventurerAtlas.exits(where)) do
        for _, back in ipairs(AdventurerAtlas.exits(exit.to)) do
            if back.to == where then
                return back.arrival
            end
        end
    end
end

local function create(details, where)
    local place = people.placeIn(where)
    if not place then
        return false
    end

    details.zone     = where
    details.x        = place[1]
    details.y        = place[2]
    details.z        = place[3]
    details.rotation = place[4]
    return CreateAdventurer(details) ~= 0
end

local function createSpecial(person)
    return create({
        name        = person[1],
        home        = person[2],
        level       = person[3],
        race        = person[4],
        job         = person[5],
        secondJob   = roles.bestSupport(person[5]),
        courage     = person[6],
        kindness    = person[7],
        curiosity   = person[8],
        patience    = person[9],
        sociability = person[10],
        nation      = person[11],
    }, person[2])
end

-- What they like to be, and what they bring next to it
local function pairFor(favourite)
    return favourite, roles.bestSupport(favourite)
end

-- One of the jobs that the fewest people like best, so that there are some of each
people.rarestJob = function()
    local count = AdventurerBody.favourites()
    local least = math.huge
    local found = {}
    for candidate = job.WAR, job.RUN do
        local likes = count[candidate] or 0
        if likes < least then
            least = likes
            found = {}
        end

        if likes == least then
            table.insert(found, candidate)
        end
    end

    return utils.randomEntry(found)
end

-- Everyone who came before there were 22 jobs chooses again, and stays as good as they were
people.settleJobs = function()
    local special = {}
    for _, person in ipairs(people.special) do
        special[person[1]] = person[5]
    end

    local undecided = AdventurerBody.undecided()
    for _, isSpecial in ipairs({ true, false }) do
        for _, someone in ipairs(undecided) do
            if (special[someone.name] ~= nil) == isSpecial then
                AdventurerBody.setFavourites(someone.id, pairFor(special[someone.name] or people.rarestJob()))
            end
        end
    end

    return #undecided
end

local function createOrdinary(name)
    -- More beginners than veterans
    local level  = 1 + math.floor(98 * math.randomFloat(0, 1) ^ 2.2)
    local nation = math.randomInt(0, 2)
    local start  = utils.randomEntry(cities[nation])
    if math.randomInt(1, 100) > 25 then
        local grounds = AdventurerAtlas.huntingGrounds(start, level, 6)
        start         = #grounds > 0 and utils.randomEntry(grounds) or start
    end

    local favourite, second = pairFor(people.rarestJob())
    return create({ name = name, level = level, nation = nation, job = favourite, secondJob = second }, start)
end

local nextPerson = 1
local isSettled  = false

-- Creates one more. Returns whether there may be others to create.
xi.adventurers.populate = function(wanted)
    if not isSettled then
        isSettled = true
        people.settleJobs()
    end

    while wanted do
        local special = people.special[nextPerson]
        local name    = people.names[nextPerson - #people.special]
        nextPerson    = nextPerson + 1
        if special and not GetAdventurerId(special[1]) then
            createSpecial(special)
            return true
        elseif name and not GetAdventurerId(name) then
            createOrdinary(name)
            return true
        elseif not special and not name then
            return false
        end
    end

    return false
end

return people
