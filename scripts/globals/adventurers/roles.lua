-----------------------------------
-- Who does what in a party: one takes the hits, others heal, fight or cast from a distance.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.roles = xi.adventurers.roles or {}

local roles = xi.adventurers.roles

local supportLevel = 18 -- The quest for a support job starts here
local paladinLevel = 30 -- The quest to become a paladin too

-- The support job that helps each job the most, of those they know
local support =
{
    [xi.job.WAR] = xi.job.MNK,
    [xi.job.MNK] = xi.job.WAR,
    [xi.job.WHM] = xi.job.BLM,
    [xi.job.BLM] = xi.job.WHM,
    [xi.job.RDM] = xi.job.WHM,
    [xi.job.THF] = xi.job.WAR,
    [xi.job.PLD] = xi.job.WAR,
}

roles.isHealer = set{ xi.job.WHM, xi.job.RDM }
roles.isBack   = set{ xi.job.WHM, xi.job.RDM, xi.job.BLM, xi.job.SMN, xi.job.SCH, xi.job.GEO } -- They keep their distance
local isTank   = set{ xi.job.PLD, xi.job.RUN, xi.job.NIN }

-----------------------------------
-- Jobs
-----------------------------------

-- What a party still needs, most important first. A party of six gets a healer, someone who takes the hits, a black mage, a
-- red mage who heals and strengthens the others, and fighters for the rest.
roles.missing = function(adventurer, companion)
    local healers = 0
    local helpers = 0
    local tanks   = 0
    local casters = 0
    local size    = 0

    -- Until they can be paladins, a warrior has to do
    local hasPaladins = companion:getMainLvl() >= paladinLevel
    for _, member in pairs(companion:getParty()) do
        size = size + 1
        if member:getID() ~= adventurer:getID() then
            local job = member:getMainJob()
            if roles.isHealer[job] then
                healers = healers + 1
                helpers = helpers + (job == xi.job.RDM and 1 or 0)
            elseif job == xi.job.BLM then
                casters = casters + 1
            elseif
                isTank[job] or
                (job == xi.job.WAR and not hasPaladins and AdventurerBody.isAdventurer(member:getID()))
            then
                tanks = tanks + 1
            end
        end
    end

    if healers == 0 then
        return 'healer'
    elseif size >= 3 and tanks == 0 then
        return 'tank'
    elseif size >= 4 and casters == 0 then
        return 'caster'
    elseif size >= 5 and healers == 1 then
        -- One of each, so that a white mage does not change because there is a red one
        return helpers == 0 and 'helper' or 'curer'
    elseif size >= 5 then
        return 'fighter'
    end
end

roles.has = function(job, role, level)
    if role == 'healer' then
        return roles.isHealer[job] == true
    elseif role == 'helper' then
        return job == xi.job.RDM
    elseif role == 'curer' then
        return job == xi.job.WHM
    elseif role == 'fighter' then
        return not roles.isBack[job] and not isTank[job]
    elseif role == 'caster' then
        return job == xi.job.BLM
    elseif role == 'tank' then
        return job == (level >= paladinLevel and xi.job.PLD or xi.job.WAR)
    end

    return false
end

-- A support job counts for half of the main job at most, so they keep it at that
roles.supportJob = function(adventurer)
    local job   = support[adventurer:getMainJob()]
    local level = adventurer:getMainLvl()
    if not job or level < supportLevel then
        return
    end

    if adventurer:getSubJob() ~= job then
        adventurer:unlockJob(job)
        adventurer:changesJob(job)
    end

    if adventurer:getSubLvl() < math.floor(level / 2) then
        adventurer:setsLevel(math.max(adventurer:getJobLevel(job), math.floor(level / 2)))
    end
end

-- Whether their main or support job is good enough. levels is { [job] = level }.
roles.knows = function(someone, levels)
    return (levels[someone:getMainJob()] or 100) <= someone:getMainLvl() or
        (levels[someone:getSubJob()] or 100) <= someone:getSubLvl()
end

-----------------------------------
-- In a fight
-----------------------------------

-- Who the monster should be looking at: a paladin, or else a warrior, or else the player. Nobody in a party of two.
roles.tankOf = function(members)
    if #members < 3 then
        return nil
    end

    local best
    local bestScore = 0
    for _, member in ipairs(members) do
        local job   = member:getMainJob()
        local score = 0
        if isTank[job] then
            score = 4
        elseif job == xi.job.WAR then
            score = AdventurerBody.isAdventurer(member:getID()) and 3 or 2
        elseif not roles.isBack[job] then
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
