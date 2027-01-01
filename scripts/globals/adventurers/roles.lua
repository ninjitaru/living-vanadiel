-----------------------------------
-- Who does what in a party: one takes the hits, others heal, strengthen the others, fight or cast from a distance.
-- Which jobs suit each place, and which support job helps them most, began as what players recommend to each other. Where
-- tools/adventurer_fights.sh shows that something else wins more often, that counts.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.roles = xi.adventurers.roles or {}

local roles = xi.adventurers.roles

local supportLevel  = 18 -- The quest for a support job starts here
local advancedLevel = 30 -- The quests for the other sixteen jobs too

local job = xi.job

roles.isHealer  = set{ job.WHM, job.RDM, job.SCH }
roles.isBack    = set{ job.WHM, job.RDM, job.BLM, job.SMN, job.SCH, job.GEO } -- They keep their distance
roles.isNuker   = set{ job.BLM, job.SCH, job.GEO }
roles.shoots    = set{ job.RNG, job.COR }
roles.usesMagic = set{ job.WHM, job.BLM, job.RDM, job.PLD, job.SMN, job.BLU, job.SCH, job.GEO }

local isTank  = set{ job.PLD, job.RUN, job.NIN }
local isBasic = set{ job.WAR, job.MNK, job.WHM, job.BLM, job.RDM, job.THF }

-----------------------------------
-- Support jobs
-----------------------------------

-- { from this level, with someone in front, without }. A scholar at less than 40 only costs time: measured, with a boss that
-- was beaten 6 times of 6 without and never with. Without one, everybody gets hit now and then, and the shadows of a
-- ninja help against that.
local support =
{
    [job.WAR] = { { 75, job.SAM, job.SAM }, { 50, job.SAM, job.NIN }, { 24, job.MNK, job.NIN }, { 1, job.MNK, job.MNK } },
    [job.MNK] = { { 75, job.WAR, job.WAR }, { 24, job.WAR, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.WHM] = { { 80, job.SCH, job.SCH }, { 1, job.BLM, job.BLM } },
    [job.BLM] = { { 80, job.SCH, job.SCH }, { 1, job.WHM, job.WHM } },
    [job.RDM] = { { 80, job.SCH, job.SCH }, { 1, job.WHM, job.WHM } },
    [job.THF] = { { 75, job.WAR, job.WAR }, { 24, job.WAR, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.PLD] = { { 1, job.WAR, job.WAR } },
    [job.DRK] = { { 75, job.SAM, job.SAM }, { 50, job.SAM, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.BST] = { { 30, job.NIN, job.NIN }, { 1, job.WHM, job.WHM } },
    [job.BRD] = { { 1, job.WHM, job.WHM } },
    [job.RNG] = { { 75, job.WAR, job.WAR }, { 30, job.WAR, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.SAM] = { { 75, job.WAR, job.WAR }, { 30, job.WAR, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.NIN] = { { 1, job.WAR, job.WAR } },
    [job.DRG] = { { 50, job.SAM, job.SAM }, { 1, job.WAR, job.WAR } },
    [job.SMN] = { { 1, job.WHM, job.WHM } },
    [job.BLU] = { { 75, job.WAR, job.WAR }, { 30, job.NIN, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.COR] = { { 75, job.DNC, job.DNC }, { 1, job.RNG, job.RNG } },
    [job.PUP] = { { 30, job.WAR, job.WAR }, { 1, job.MNK, job.MNK } },
    [job.DNC] = { { 75, job.WAR, job.WAR }, { 30, job.NIN, job.NIN }, { 1, job.WAR, job.WAR } },
    [job.SCH] = { { 80, job.RDM, job.RDM }, { 1, job.WHM, job.WHM } },
    [job.GEO] = { { 80, job.RDM, job.RDM }, { 1, job.WHM, job.WHM } },
    [job.RUN] = { { 75, job.DRK, job.DRK }, { 1, job.WAR, job.WAR } },
}

-- Without a healer these can do a part of it, and then they need the cures of a white mage
local canStandIn = set{ job.BLM, job.SCH, job.GEO, job.SMN, job.BRD }

-- The support job that helps it most at this level, in this party
roles.chooseSupport = function(someone, members)
    local own       = someone:getMainJob()
    local level     = someone:getMainLvl()
    local hasFront  = false
    local hasHealer = false
    for _, member in pairs(members or {}) do
        if member:getID() ~= someone:getID() then
            hasFront  = hasFront or isTank[member:getMainJob()] == true
            hasHealer = hasHealer or roles.isHealer[member:getMainJob()] == true
        end
    end

    if canStandIn[own] and not hasHealer then
        return job.WHM
    end

    for _, entry in ipairs(support[own] or {}) do
        if level >= entry[1] then
            return hasFront and entry[2] or entry[3]
        end
    end
end

-- The one it ends up with, for what someone likes second best
roles.bestSupport = function(own)
    return support[own][1][2]
end

-- A support job counts for half of the main job at most, so they keep it at that
roles.supportJob = function(adventurer, wanted)
    local level = adventurer:getMainLvl()
    if not wanted or level < supportLevel then
        return
    end

    if adventurer:getSubJob() ~= wanted then
        adventurer:unlockJob(wanted)
        adventurer:changesJob(wanted)
    end

    if adventurer:getSubLvl() < math.floor(level / 2) then
        adventurer:setsLevel(math.max(adventurer:getJobLevel(wanted), math.floor(level / 2)))
    end
end

-- Whether their main or support job is good enough. levels is { [job] = level }.
roles.knows = function(someone, levels)
    return (levels[someone:getMainJob()] or 100) <= someone:getMainLvl() or
        (levels[someone:getSubJob()] or 100) <= someone:getSubLvl()
end

-----------------------------------
-- Jobs
-----------------------------------

-- How well each job fills a place, from 1 to 8. Nobody is in two of the first four unless they can wait for the others to choose:
-- a red mage that counted as the backer made the bard change jobs.
-- Measured on the three hardest bosses at 50 and 75, 12 times each: paladin, white mage, black mage, red mage and dragoon won 33
-- of 36. With a geomancer instead of the black mage it was 29, with a bard 25, with a bard instead of the red mage 24.
local suits =
{
    healer = { [job.WHM] = 8, [job.SCH] = 5, [job.RDM] = 4 },
    tank   = { [job.PLD] = 8, [job.RUN] = 5, [job.NIN] = 3, [job.WAR] = 1 },
    backer = { [job.BLM] = 8, [job.GEO] = 7, [job.BRD] = 6, [job.COR] = 5, [job.DNC] = 3 },

    -- Heals too when it has to, and helps in other ways the rest of the time
    helper = { [job.RDM] = 8, [job.SCH] = 6, [job.SMN] = 4, [job.WHM] = 4 },

    damage =
    {
        [job.DRG] = 8,
        [job.BLM] = 7,
        [job.DRK] = 7,
        [job.SAM] = 7,
        [job.WAR] = 7,
        [job.MNK] = 7,
        [job.RNG] = 7,
        [job.THF] = 5,
        [job.BLU] = 5,
        [job.BST] = 4,
        [job.PUP] = 4,
        [job.DNC] = 3,
        [job.NIN] = 3,
        [job.SMN] = 3,
    },
}

-- The places of a party, most important first: { place, from how many people on, from what level on }
local places =
{
    { 'healer', 1, 1 },
    { 'tank',   3, 1 },
    { 'backer', 4, 1 },
    { 'helper', 5, 1 },
}

-- Until they can be paladins, a warrior has to do
local function suitsAt(place, someone, level)
    local theirs = someone:getMainJob()
    if place == 'tank' and theirs == job.WAR then
        return level < advancedLevel and AdventurerBody.isAdventurer(someone:getID()) and 1 or nil
    end

    return suits[place][theirs]
end

-- What a party still needs without this one, or has nobody better for. Each of the others fills one place.
roles.missing = function(adventurer, companion)
    local others = {}
    local size   = 1
    for _, member in pairs(companion:getParty()) do
        if member:getID() ~= adventurer:getID() then
            size = size + 1
            table.insert(others, member)
        end
    end

    local level = companion:getMainLvl()
    for _, entry in ipairs(places) do
        local place = entry[1]
        if size >= entry[2] and level >= entry[3] then
            local best
            local bestScore = 0
            for index, member in ipairs(others) do
                local score = suitsAt(place, member, level) or 0
                if score > bestScore then
                    best      = index
                    bestScore = score
                end
            end

            if not best or (suitsAt(place, adventurer, level) or 0) > bestScore then
                return place
            end

            table.remove(others, best)
        end
    end

    return size >= 3 and 'damage' or nil
end

-- How well a job fills a place at a level. 0 if it does not.
roles.fit = function(candidate, place, level)
    if
        not place or
        (candidate == job.WAR and place == 'tank' and level >= advancedLevel)
    then
        return 0
    end

    return suits[place][candidate] or 0
end

-- The first six come without a quest. Someone who likes one of the others has been through it.
roles.isOpen = function(candidate, level, mind)
    return isBasic[candidate] == true or
        level >= advancedLevel or
        candidate == mind.favouriteJob
end

-----------------------------------
-- In a fight
-----------------------------------

-- Who the monster should be looking at: a paladin or a rune fencer, or else a warrior, or else the player. Nobody in a
-- party of two.
roles.tankOf = function(members)
    if #members < 3 then
        return nil
    end

    local best
    local bestScore = 0
    for _, member in ipairs(members) do
        local theirs = member:getMainJob()
        local score  = 0
        if isTank[theirs] then
            score = theirs == job.PLD and 6 or (theirs == job.RUN and 5 or 4)
        elseif theirs == job.WAR then
            score = AdventurerBody.isAdventurer(member:getID()) and 3 or 2
        elseif not roles.isBack[theirs] then
            score = 1
        end

        if score > bestScore then
            best      = member
            bestScore = score
        end
    end

    return best
end

-- How angry the monster is at someone, compared with the one in front. Above 1 it comes for them. damage is what they are
-- about to do. Always 0 when nobody is in front.
roles.anger = function(someone, target, tank, damage)
    if not tank or not tank:isAlive() or tank:getID() == someone:getID() then
        return 0
    end

    -- Half of it fades before the next blow or so
    local perDamage = 320 / (31 * target:getMainLvl() / 50 + 6) * 0.75
    local own       = target:getCE(someone) + target:getVE(someone) + (damage or 0) * perDamage
    return own / math.max(target:getCE(tank) + target:getVE(tank), 1)
end

return roles
