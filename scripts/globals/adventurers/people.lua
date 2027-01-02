-----------------------------------
-- Who lives in Vana'diel. The special ones have a home where a player meets them first; after that they travel too, but
-- keep coming back to it. The others can be anywhere that suits their level.
-----------------------------------
require('scripts/globals/homepoint')
require('scripts/globals/adventurers/persona')
require('scripts/globals/adventurers/roles')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.people = xi.adventurers.people or {}

local people  = xi.adventurers.people
local persona = xi.adventurers.persona
local roles   = xi.adventurers.roles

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
    { 'Corisande',  zone.PORT_SAN_DORIA,         6, race.HUME_F,   job.THF, 30, 40, 90, 20, 95, xi.nation.SANDORIA },
    { 'Yvraine',    zone.WEST_RONFAURE,          5, race.ELVAAN_F, job.BRD, 60, 60, 70, 50, 40, xi.nation.SANDORIA },
    { 'Tiphaine',   zone.LA_THEINE_PLATEAU,     17, race.ELVAAN_F, job.DRG, 80, 50, 60, 40, 30, xi.nation.SANDORIA },
    { 'Ghislane',   zone.JUGNER_FOREST,         24, race.ELVAAN_F, job.DRK, 70, 30, 95, 30, 35, xi.nation.SANDORIA },

    -- Bastok
    { 'Brunhold',   zone.BASTOK_MINES,          15, race.GALKA,    job.MNK, 85, 65, 20, 80, 25, xi.nation.BASTOK },
    { 'Karolina',   zone.BASTOK_MARKETS,        10, race.HUME_F,   job.BLM, 50, 55, 80, 40, 90, xi.nation.BASTOK },
    { 'Ingrun',     zone.PORT_BASTOK,           22, race.HUME_F,   job.WAR, 95, 45, 15, 70, 20, xi.nation.BASTOK },
    { 'Dietmar',    zone.METALWORKS,            30, race.HUME_M,   job.SCH, 45, 60, 65, 95, 50, xi.nation.BASTOK },
    { 'Wilhelmine', zone.NORTH_GUSTABERG,        4, race.HUME_F,   job.PLD, 75, 70, 60, 30, 85, xi.nation.BASTOK },
    { 'Gundrada',   zone.KONSCHTAT_HIGHLANDS,   19, race.HUME_F,   job.RUN, 90, 80, 40, 85, 15, xi.nation.BASTOK },
    { 'Sieglinde',  zone.PASHHOW_MARSHLANDS,    26, race.HUME_F,   job.COR, 65, 35, 75, 50, 40, xi.nation.BASTOK },

    -- Windurst
    { 'Popokko',    zone.WINDURST_WATERS,        9, race.TARU_M,   job.BLM, 35, 60, 95, 25, 95, xi.nation.WINDURST },
    { 'Kimimi',     zone.WINDURST_WALLS,        20, race.TARU_F,   job.WHM, 25, 98, 50, 85, 75, xi.nation.WINDURST },
    { 'Tazhna',     zone.WINDURST_WOODS,        14, race.MITHRA,   job.BRD, 70, 50, 85, 20, 80, xi.nation.WINDURST },
    { 'Ryumomo',    zone.PORT_WINDURST,          7, race.TARU_F,   job.GEO, 55, 75, 70, 60, 85, xi.nation.WINDURST },
    { 'Sahjira',    zone.EAST_SARUTABARUTA,      5, race.MITHRA,   job.MNK, 85, 45, 65, 15, 60, xi.nation.WINDURST },
    { 'Milulu',     zone.TAHRONGI_CANYON,       18, race.TARU_F,   job.PLD, 98, 55, 55, 30, 90, xi.nation.WINDURST },
    { 'Rehnya',     zone.MERIPHATAUD_MOUNTAINS, 28, race.MITHRA,   job.RNG, 75, 40, 90, 35, 45, xi.nation.WINDURST },

    -- Jeuno and the ports
    { 'Valdrada',   zone.LOWER_JEUNO,           35, race.HUME_F,   job.PLD, 80, 60, 40, 60, 65, xi.nation.BASTOK },
    { 'Oriane',     zone.UPPER_JEUNO,           40, race.ELVAAN_F, job.WHM, 45, 90, 35, 90, 55, xi.nation.SANDORIA },
    { 'Shantolu',   zone.PORT_JEUNO,            33, race.TARU_F,   job.BLM, 60, 30, 85, 20, 95, xi.nation.WINDURST },
    { 'Halvardt',   zone.RULUDE_GARDENS,        50, race.GALKA,    job.WAR, 90, 50, 25, 75, 20, xi.nation.BASTOK },
    { 'Merrick',    zone.SELBINA,               20, race.HUME_M,   job.COR, 50, 65, 80, 55, 90, xi.nation.BASTOK },
    { 'Nashira',    zone.MHAURA,                21, race.MITHRA,   job.RDM, 60, 70, 75, 60, 70, xi.nation.WINDURST },
    { 'Kazuha',     zone.NORG,                  55, race.HUME_F,   job.SAM, 95, 30, 45, 65, 15, xi.nation.BASTOK },
    { 'Tijahra',    zone.KAZHAM,                32, race.MITHRA,   job.NIN, 80, 60, 70, 40, 80, xi.nation.WINDURST },
    { 'Dunyazha',   zone.RABAO,                 45, race.MITHRA,   job.SAM, 85, 70, 60, 95, 30, xi.nation.BASTOK },

    -- The wild
    { 'Saltbeard',  zone.VALKURM_DUNES,         16, race.GALKA,    job.WAR, 70, 85, 30, 95, 70, xi.nation.BASTOK },
    { 'Emmeline',   zone.BUBURIMU_PENINSULA,    20, race.HUME_F,   job.WHM, 55, 88, 65, 70, 60, xi.nation.WINDURST },
    { 'Frostine',   zone.BEAUCEDINE_GLACIER,    42, race.ELVAAN_F, job.SMN, 70, 35, 60, 80, 20, xi.nation.SANDORIA },
    { 'Quilla',     zone.QUFIM_ISLAND,          24, race.HUME_F,   job.RDM, 65, 60, 55, 50, 75, xi.nation.SANDORIA },
    { 'Oldroot',    zone.THE_SANCTUARY_OF_ZITAH, 48, race.GALKA,   job.WHM, 50, 92, 50, 98, 25, xi.nation.WINDURST },
}

-- Everybody else, in the order in which they appear. Three of four are women, whatever ADVENTURER_COUNT is. { name, race }
people.names =
{
    { 'Gerswinde', race.HUME_F }, { 'Cateline', race.ELVAAN_F }, { 'Chichiri', race.TARU_F }, { 'Berengar', race.HUME_M },
    { 'Ashkara', race.MITHRA }, { 'Mathilde', race.HUME_F }, { 'Eglantine', race.ELVAAN_F }, { 'Aldwin', race.ELVAAN_M },
    { 'Gugumi', race.TARU_F }, { 'Behnuri', race.MITHRA }, { 'Rosamund', race.HUME_F }, { 'Dudumaro', race.TARU_M },
    { 'Isolde', race.ELVAAN_F }, { 'Lulupe', race.TARU_F }, { 'Chahla', race.MITHRA }, { 'Bouldergaze', race.GALKA },
    { 'Brigida', race.HUME_F }, { 'Perrine', race.ELVAAN_F }, { 'Nanako', race.TARU_F }, { 'Leofric', race.HUME_M },
    { 'Dahliyah', race.MITHRA }, { 'Hedwiga', race.HUME_F }, { 'Ysabeau', race.ELVAAN_F }, { 'Dorvane', race.ELVAAN_M },
    { 'Rarimi', race.TARU_F }, { 'Fahrii', race.MITHRA }, { 'Reinhild', race.HUME_F }, { 'Mamorio', race.TARU_M },
    { 'Jehanne', race.ELVAAN_F }, { 'Susuki', race.TARU_F }, { 'Jaleena', race.MITHRA }, { 'Coalbrow', race.GALKA },
    { 'Zelinde', race.HUME_F }, { 'Melisende', race.ELVAAN_F }, { 'Yuyuko', race.TARU_F }, { 'Lennart', race.HUME_M },
    { 'Khilra', race.MITHRA }, { 'Clothild', race.HUME_F }, { 'Tristane', race.ELVAAN_F }, { 'Hadrien', race.ELVAAN_M },
    { 'Zozonna', race.TARU_F }, { 'Lehkoni', race.MITHRA }, { 'Fabrizia', race.HUME_F }, { 'Papayo', race.TARU_M },
    { 'Vivienne', race.ELVAAN_F }, { 'Kororo', race.TARU_F }, { 'Mahrii', race.MITHRA }, { 'Flintback', race.GALKA },
    { 'Garnette', race.HUME_F }, { 'Ivarre', race.ELVAAN_F }, { 'Pipiran', race.TARU_F }, { 'Hollis', race.HUME_M },
    { 'Nahzuri', race.MITHRA }, { 'Jocosa', race.HUME_F }, { 'Aveline', race.ELVAAN_F }, { 'Joscelin', race.ELVAAN_M },
    { 'Momolu', race.TARU_F }, { 'Pahreen', race.MITHRA }, { 'Marisol', race.HUME_F }, { 'Totorro', race.TARU_M },
    { 'Blanchefleur', race.ELVAAN_F }, { 'Ririka', race.TARU_F }, { 'Qiltara', race.MITHRA }, { 'Gravelsong', race.GALKA },
    { 'Philomene', race.HUME_F }, { 'Celestine', race.ELVAAN_F }, { 'Bobodda', race.TARU_F }, { 'Konradin', race.HUME_M },
    { 'Rhaskia', race.MITHRA }, { 'Ursoline', race.HUME_F }, { 'Delphine', race.ELVAAN_F }, { 'Gaspard', race.ELVAAN_M },
    { 'Hohoppa', race.TARU_F }, { 'Sohrii', race.MITHRA }, { 'Kunigunde', race.HUME_F }, { 'Jajalo', race.TARU_M },
    { 'Fleurette', race.ELVAAN_F }, { 'Jajali', race.TARU_F }, { 'Tahmina', race.MITHRA }, { 'Mossback', race.GALKA },
    { 'Leonore', race.HUME_F }, { 'Giselle', race.ELVAAN_F }, { 'Kekeru', race.TARU_F }, { 'Volkmar', race.HUME_M },
    { 'Velkhari', race.MITHRA }, { 'Adelheid', race.HUME_F }, { 'Honorine', race.ELVAAN_F }, { 'Theobald', race.ELVAAN_M },
    { 'Tetemi', race.TARU_F }, { 'Yahliya', race.MITHRA }, { 'Ottilie', race.HUME_F }, { 'Tetemo', race.TARU_M },
    { 'Oriabelle', race.ELVAAN_F }, { 'Mumuri', race.TARU_F }, { 'Zahrani', race.MITHRA }, { 'Oakenmaw', race.GALKA },
    { 'Sunniva', race.HUME_F }, { 'Sabine', race.ELVAAN_F }, { 'Papaya', race.TARU_F }, { 'Wolfram', race.HUME_M },
    { 'Amberiya', race.MITHRA }, { 'Annika', race.HUME_F }, { 'Solenne', race.ELVAAN_F }, { 'Emeric', race.ELVAAN_M },
    { 'Fafari', race.TARU_F }, { 'Kindiri', race.MITHRA }, { 'Theodora', race.HUME_F }, { 'Slatebreaker', race.GALKA },
    { 'Yolande', race.ELVAAN_F }, { 'Cocotte', race.TARU_F }, { 'Loamila', race.MITHRA }, { 'Zacharie', race.ELVAAN_M },
    { 'Valeska', race.HUME_F }, { 'Henrike', race.HUME_F }, { 'Lisbeth', race.HUME_F }, { 'Eldergrip', race.GALKA },
}

-- What some were called before, in a world that began with other people. A new one is made when a player knows the old one.
people.formerly =
{
    Corbinel = 'Corisande', Tancrede = 'Tiphaine', Ironmoss = 'Ingrun', Graystone = 'Gundrada',
    Sieghard = 'Sieglinde', Miklovo = 'Milulu', Valdric = 'Valdrada', Kazuho = 'Kazuha',
    Dunewalker = 'Dunyazha', Quillon = 'Quilla', Fulcard = 'Aveline', Kunibert = 'Blanchefleur',
    Norbert = 'Celestine', Odalric = 'Delphine', Quennel = 'Kunigunde', Sigwald = 'Fleurette',
    Wendelin = 'Jajali', Ansgar = 'Leonore', Drogon = 'Giselle', Ingomar = 'Adelheid',
    Lothaire = 'Honorine', Nivard = 'Tetemi', Ottokar = 'Ottilie', Sebald = 'Oriabelle',
    Ulbrecht = 'Mumuri', Fafaro = 'Sunniva', Amberfist = 'Sabine', Deepvein = 'Papaya',
    Emberjaw = 'Amberiya', Hammerfell = 'Annika', Kindlerock = 'Solenne', Loamhand = 'Fafari',
    Quarrymane = 'Kindiri', Rustmantle = 'Theodora', Thundermane = 'Yolande', Umberclaw = 'Cocotte',
    Basaltine = 'Loamila', Cedarbark = 'Valeska', Duskmane = 'Henrike', Fernwhisper = 'Lisbeth',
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

local function createOrdinary(name, kin)
    -- More beginners than veterans
    local level  = 1 + math.floor(98 * math.randomFloat(0, 1) ^ 2.2)
    local nation = math.randomInt(0, 2)
    local start  = utils.randomEntry(cities[nation])
    if math.randomInt(1, 100) > 25 then
        local grounds = AdventurerAtlas.huntingGrounds(start, level, 6)
        start         = #grounds > 0 and utils.randomEntry(grounds) or start
    end

    local favourite, second = pairFor(people.rarestJob())
    return create({ name = name, race = kin, level = level, nation = nation, job = favourite, secondJob = second }, start)
end

-- In a world that began with other people, those that no player knows yet become who they are in the lists above
people.recast = function()
    local raceOf = {}
    for _, person in ipairs(people.special) do
        raceOf[person[1]] = person[4]
    end

    for _, person in ipairs(people.names) do
        raceOf[person[1]] = person[2]
    end

    local count = 0
    for _, someone in ipairs(AdventurerBody.everybody()) do
        local name = people.formerly[someone.name] or someone.name
        if
            not someone.isKnown and
            raceOf[name] and
            (name ~= someone.name or raceOf[name] ~= someone.race) and
            AdventurerBody.recast(someone.id, name, raceOf[name], someone.face)
        then
            count = count + 1
        end
    end

    persona.forget()
    return count
end

-- Whether somebody of this name is there, also by the name from before
local function isThere(name)
    if GetAdventurerId(name) then
        return true
    end

    for before, now in pairs(people.formerly) do
        if now == name and GetAdventurerId(before) then
            return true
        end
    end

    return false
end

local nextPerson = 1
local isSettled  = false

-- Creates one more. Returns whether there may be others to create.
xi.adventurers.populate = function(wanted)
    if not isSettled then
        isSettled = true
        people.recast()
        people.settleJobs()
    end

    while wanted do
        local special = people.special[nextPerson]
        local person  = people.names[nextPerson - #people.special]
        nextPerson    = nextPerson + 1
        if special and not isThere(special[1]) then
            createSpecial(special)
            return true
        elseif person and not isThere(person[1]) then
            createOrdinary(unpack(person))
            return true
        elseif not special and not person then
            return false
        end
    end

    return false
end

return people
