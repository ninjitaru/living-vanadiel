-----------------------------------
-- The adventurers' brain. The server calls onThink about once a second for each one that is online.
-- AdventurerBody sends what a game client would, so the usual rules decide whether it works.
-- See docs/living-adventurers/design.md
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}

local settings =
{
    followDistance   = 4,   -- Yalms kept behind the player
    joinFightWithin  = 25,  -- Yalms to a fight worth joining
    awayBeforeBye    = 30,  -- Seconds the player may be in another zone
    idleBeforeBye    = 180, -- Seconds the player may do nothing, plus up to this much again with patience
    waitForRaise     = 180, -- Seconds to lie dead near a player
    waitAlone        = 20,  -- Seconds to lie dead without one
    huntRange        = 500, -- Yalms to look for something to hunt
    attackRange      = 25,  -- The server refuses to start a fight from 30
    errandMinutes    = 10,
    maxLevelGap      = 5,   -- Levels a job may be behind the player and still be useful
}

local jobGear =
{
    [xi.job.WAR] = { xi.item.ONION_SWORD,  xi.slot.MAIN  },
    [xi.job.MNK] = { xi.item.WHITE_BELT,   xi.slot.WAIST },
    [xi.job.WHM] = { xi.item.ONION_ROD,    xi.slot.MAIN  },
    [xi.job.BLM] = { xi.item.ONION_STAFF,  xi.slot.MAIN  },
    [xi.job.RDM] = { xi.item.ONION_DAGGER, xi.slot.MAIN  },
    [xi.job.THF] = { xi.item.ONION_KNIFE,  xi.slot.MAIN  },
}

local raceGear =
{
    [xi.race.HUME_M  ] = { xi.item.HUME_TUNIC,        xi.item.HUME_M_GLOVES,     xi.item.HUME_SLACKS,       xi.item.HUME_M_BOOTS       },
    [xi.race.HUME_F  ] = { xi.item.HUME_VEST,         xi.item.HUME_F_GLOVES,     xi.item.HUME_PANTS,        xi.item.HUME_F_BOOTS       },
    [xi.race.ELVAAN_M] = { xi.item.ELVAAN_JERKIN,     xi.item.ELVAAN_GLOVES,     xi.item.ELVAAN_M_CHAUSSES, xi.item.ELVAAN_M_LEDELSENS },
    [xi.race.ELVAAN_F] = { xi.item.ELVAAN_BODICE,     xi.item.ELVAAN_GAUNTLETS,  xi.item.ELVAAN_F_CHAUSSES, xi.item.ELVAAN_F_LEDELSENS },
    [xi.race.TARU_M  ] = { xi.item.TARUTARU_KAFTAN,   xi.item.TARUTARU_MITTS,    xi.item.TARUTARU_BRACCAE,  xi.item.TARUTARU_CLOMPS    },
    [xi.race.TARU_F  ] = { xi.item.TARUTARU_KAFTAN,   xi.item.TARUTARU_MITTS,    xi.item.TARUTARU_BRACCAE,  xi.item.TARUTARU_CLOMPS    },
    [xi.race.MITHRA  ] = { xi.item.MITHRAN_SEPARATES, xi.item.MITHRAN_GAUNTLETS, xi.item.MITHRAN_LOINCLOTH, xi.item.MITHRAN_GAITERS    },
    [xi.race.GALKA   ] = { xi.item.GALKAN_SURCOAT,    xi.item.GALKAN_BRACERS,    xi.item.GALKAN_BRAGUETTE,  xi.item.GALKAN_SANDALS     },
}

local weaponSkill =
{
    [xi.job.WAR] = xi.weaponskill.FAST_BLADE,
    [xi.job.MNK] = xi.weaponskill.COMBO,
    [xi.job.WHM] = xi.weaponskill.SHINING_STRIKE,
    [xi.job.BLM] = xi.weaponskill.HEAVY_SWING,
    [xi.job.RDM] = xi.weaponskill.WASP_STING,
    [xi.job.THF] = xi.weaponskill.WASP_STING,
}

-- Best spell first: { spell, level }
local cures =
{
    [xi.job.WHM] = { { xi.magic.spell.CURE_III, 21 }, { xi.magic.spell.CURE_II, 11 }, { xi.magic.spell.CURE, 1 } },
    [xi.job.RDM] = { { xi.magic.spell.CURE_III, 26 }, { xi.magic.spell.CURE_II, 14 }, { xi.magic.spell.CURE, 3 } },
}

local nukes =
{
    [xi.job.BLM] =
    {
        { xi.magic.spell.THUNDER,  21 },
        { xi.magic.spell.BLIZZARD, 17 },
        { xi.magic.spell.FIRE,     13 },
        { xi.magic.spell.AERO,      9 },
        { xi.magic.spell.WATER,     5 },
        { xi.magic.spell.STONE,     1 },
    },
}

local isHealer = set{ xi.job.WHM, xi.job.RDM }

-----------------------------------
-- Getting ready
-----------------------------------

-- One-handed weapons fit both hands, so those need the slot
local function wear(adventurer, itemId, slot)
    if not itemId then
        return
    end

    if not adventurer:hasItem(itemId) then
        adventurer:addItem({ id = itemId, silent = true })
    end

    adventurer:equipItem(itemId, nil, slot)
end

-- Learns what its level allows. Players buy these as scrolls.
local function learn(adventurer, spells)
    for _, entry in ipairs(spells or {}) do
        if
            adventurer:getMainLvl() >= entry[2] and
            not adventurer:hasSpell(entry[1])
        then
            adventurer:addSpell(entry[1], { silentLog = true })
        end
    end
end

local function prepare(adventurer, mind)
    local job   = adventurer:getMainJob()
    local level = adventurer:getMainLvl()
    if mind.readyJob == job and mind.readyLevel == level then
        return
    end

    if mind.readyJob ~= job then
        for _, itemId in ipairs(raceGear[adventurer:getRace()] or {}) do
            wear(adventurer, itemId)
        end

        wear(adventurer, unpack(jobGear[job] or {}))
    end

    learn(adventurer, cures[job])
    learn(adventurer, nukes[job])

    mind.readyJob   = job
    mind.readyLevel = level
end

-----------------------------------
-- Talking. Fixed lines, no AI model.
-----------------------------------

local function say(adventurer, mind, friendly, plain)
    AdventurerBody.say(adventurer:getID(), mind.sociability >= 50 and friendly or plain)
end

-----------------------------------
-- Choosing a job
-----------------------------------

-- Points for each job it could bring. The highest wins, and staying as it is wins a tie.
xi.adventurers.chooseJob = function(adventurer, mind, companion)
    local current  = adventurer:getMainJob()
    local best     = current
    local bestScore

    local hasHealer  = false
    local hasFighter = false
    if companion then
        for _, member in pairs(companion:getParty()) do
            if member:getID() ~= adventurer:getID() then
                local job  = member:getMainJob()
                hasHealer  = hasHealer or isHealer[job] == true
                hasFighter = hasFighter or (not isHealer[job] and job ~= xi.job.BLM)
            end
        end
    end

    for job = xi.job.WAR, xi.job.THF do
        local score = 0
        local level = adventurer:getJobLevel(job)

        if job == current then
            score = score + 8
        end

        if job == mind.favouriteJob then
            score = score + 12
        elseif job == mind.secondJob then
            score = score + 6
        end

        if companion then
            local gap = companion:getMainLvl() - level
            if gap > settings.maxLevelGap and job ~= current then
                score = score - 1000
            end

            score = score - math.max(gap, 0) * 4

            if not hasHealer and isHealer[job] then
                -- White mages cure from level 1, red mages from 3
                score = score + 20 + mind.kindness / 10 + (job == xi.job.WHM and 4 or 0)
            elseif hasHealer and not hasFighter and not isHealer[job] and job ~= xi.job.BLM then
                score = score + 20 + mind.courage / 10
            end
        elseif
            job == mind.secondJob and
            mind.curiosity >= 60 and
            level + 3 < adventurer:getJobLevel(mind.favouriteJob)
        then
            -- Curious ones do not let their second job fall far behind
            score = score + 20
        end

        if
            not bestScore or
            score > bestScore or
            (score == bestScore and job == current)
        then
            best      = job
            bestScore = score
        end
    end

    return best
end

-- Returns whether it changed
local function changeJobIfUseful(adventurer, mind, companion)
    local job = xi.adventurers.chooseJob(adventurer, mind, companion)
    if job == adventurer:getMainJob() then
        return false
    end

    AdventurerBody.changeJob(adventurer:getID(), job)
    if adventurer:getMainJob() ~= job then
        return false
    end

    prepare(adventurer, mind)
    if companion then
        say(adventurer, mind, 'We could use a different job here. Give me a second... there we go!', 'Changed jobs. Ready.')
    end

    return true
end

-----------------------------------
-- Fighting
-----------------------------------

local function bestSpell(adventurer, spells)
    for _, entry in ipairs(spells or {}) do
        if
            adventurer:getMainLvl() >= entry[2] and
            adventurer:hasSpell(entry[1]) and
            adventurer:getMP() >= (GetSpell(entry[1]) and GetSpell(entry[1]):getMPCost() or 0) and
            not adventurer:hasRecast(xi.recast.MAGIC, entry[1])
        then
            return entry[1]
        end
    end
end

local function cast(adventurer, mind, target, spells, wait)
    if mind.now < (mind.nextCast or 0) then
        return false
    end

    local spell = bestSpell(adventurer, spells)
    if not spell then
        return false
    end

    AdventurerBody.cast(adventurer:getID(), target, spell)
    mind.nextCast = mind.now + wait
    return true
end

-- Cures whoever is worst off. Kind ones step in earlier.
local function cureSomeone(adventurer, mind, companion)
    local spells = cures[adventurer:getMainJob()]
    if not spells then
        return false
    end

    local worst = adventurer
    if companion then
        for _, member in pairs(companion:getParty()) do
            if
                member:isAlive() and
                member:getZoneID() == adventurer:getZoneID() and
                adventurer:checkDistance(member) < 20 and
                member:getHPP() < worst:getHPP()
            then
                worst = member
            end
        end
    end

    return worst:getHPP() < 45 + mind.kindness * 0.3 and cast(adventurer, mind, worst, spells, 6)
end

local function fight(adventurer, mind, companion, target)
    if cureSomeone(adventurer, mind, companion) then
        return
    end

    if adventurer:getTP() >= 1000 then
        AdventurerBody.weaponSkill(adventurer:getID(), target, weaponSkill[adventurer:getMainJob()])
        return
    end

    cast(adventurer, mind, target, nukes[adventurer:getMainJob()], 12)
end

-- The monster someone in the party is fighting, or one that is attacking them
local function partyTarget(adventurer, companion)
    for _, member in pairs(companion:getParty()) do
        if
            member:getID() ~= adventurer:getID() and
            member:getZoneID() == adventurer:getZoneID() and
            member:isEngaged()
        then
            local target = member:getTarget()
            if
                target and
                target:isMob() and
                target:isAlive() and
                adventurer:checkDistance(target) <= settings.joinFightWithin
            then
                return target
            end
        end
    end

    return AdventurerBody.findAttacker(adventurer:getID(), settings.joinFightWithin)
end

local function isResting(adventurer)
    return adventurer:getAnimation() == xi.animation.HEALING
end

-- Returns whether it is busy resting. Brave ones get up and carry on sooner.
local function rest(adventurer, mind)
    local tired = adventurer:getHPP() < 75 - mind.courage * 0.35
    if cures[adventurer:getMainJob()] or nukes[adventurer:getMainJob()] then
        tired = tired or adventurer:getMPP() < 30
    end

    if isResting(adventurer) then
        local fullMagic = adventurer:getMaxMP() == 0 or adventurer:getMPP() >= 90
        if adventurer:getHPP() >= 95 and fullMagic then
            AdventurerBody.rest(adventurer:getID(), false)
            return false
        end

        return true
    end

    if tired then
        AdventurerBody.rest(adventurer:getID(), true)
    end

    return tired
end

local function standUp(adventurer)
    if isResting(adventurer) then
        AdventurerBody.rest(adventurer:getID(), false)
    end
end

-----------------------------------
-- With a player
-----------------------------------

local function sayGoodbye(adventurer, mind)
    if mind.awayFor >= settings.awayBeforeBye then
        say(adventurer, mind, 'Looks like we got separated. I will find something to do. See you around!', 'We got separated. Until next time.')
    else
        say(adventurer, mind, 'You look busy, so I will get on with my own errands. Find me any time!', 'I have things to do. Until next time.')
    end

    if adventurer:isEngaged() then
        AdventurerBody.disengage(adventurer:getID())
    end

    AdventurerBody.leaveParty(adventurer:getID())
    mind.greeted    = false
    mind.nextErrand = 0
end

local function shouldLeave(mind)
    return mind.awayFor >= settings.awayBeforeBye or
        mind.idleFor >= settings.idleBeforeBye * (1 + mind.patience / 100)
end

local function travelTogether(adventurer, mind, companion)
    AdventurerBody.setErrand(adventurer:getID(), 'party')
    if mind.travels then
        AdventurerBody.travelToZone(adventurer:getID(), 0)
    end

    AdventurerBody.follow(adventurer:getID(), companion:getID(), settings.followDistance)

    if adventurer:isEngaged() then
        fight(adventurer, mind, companion, adventurer:getTarget())
        return
    end

    if not mind.greeted then
        mind.greeted = true
        say(adventurer, mind, 'Thanks for having me! Lead the way.', 'Lead on.')
        changeJobIfUseful(adventurer, mind, companion)
        return
    end

    local target = partyTarget(adventurer, companion)
    if target then
        standUp(adventurer)
        AdventurerBody.attack(adventurer:getID(), target)
        return
    end

    if cureSomeone(adventurer, mind, companion) then
        return
    end

    -- Keep up with the player before sitting down
    if adventurer:checkDistance(companion) > settings.followDistance * 3 then
        standUp(adventurer)
        return
    end

    rest(adventurer, mind)
end

-----------------------------------
-- Alone
-----------------------------------

local function chooseErrand(adventurer, mind)
    -- Brave ones hunt more, curious ones explore more
    local hunt   = 20 + mind.courage
    local wander = 20 + mind.curiosity
    local errand = math.randomInt(1, hunt + wander) <= hunt and 'hunt' or 'explore'

    mind.errand     = errand
    mind.nextErrand = mind.now + settings.errandMinutes * 60
    AdventurerBody.setErrand(adventurer:getID(), errand)
end

-- Goes after the nearest monster worth fighting, or to a zone that has some. Brave ones accept a harder fight.
local function hunt(adventurer, mind)
    local id    = adventurer:getID()
    local level = adventurer:getMainLvl()
    if not AdventurerAtlas.isHuntingGround(mind.zone, level) then
        local ground = AdventurerAtlas.findHuntingGround(mind.zone, level)
        if ground ~= 0 then
            AdventurerBody.travelToZone(id, ground)
        end

        return ground ~= 0
    end

    local hardest = mind.courage >= 70 and xi.mobDifficulty.TOUGH or xi.mobDifficulty.EVEN_MATCH
    local prey    = AdventurerBody.findPrey(id, settings.huntRange, xi.mobDifficulty.EASY_PREY, hardest, mind.skipPrey or 0)
    if not prey then
        mind.skipPrey = nil
        return false
    end

    if adventurer:checkDistance(prey) <= settings.attackRange then
        mind.chasing = nil
        AdventurerBody.attack(id, prey)
        return true
    end

    -- Give up on one it cannot get to
    if mind.chasing ~= prey:getID() then
        mind.chasing     = prey:getID()
        mind.chaseEndsAt = mind.now + 90
    elseif mind.now > mind.chaseEndsAt then
        mind.skipPrey = mind.chasing
        mind.chasing  = nil
        return true
    end

    AdventurerBody.travel(id, prey:getXPos(), prey:getYPos(), prey:getZPos())
    return true
end

local function runErrand(adventurer, mind)
    AdventurerBody.roam(adventurer:getID(), false)

    if adventurer:isEngaged() then
        fight(adventurer, mind, nil, adventurer:getTarget())
        return
    end

    local attacker = AdventurerBody.findAttacker(adventurer:getID(), settings.joinFightWithin)
    if attacker then
        standUp(adventurer)
        AdventurerBody.attack(adventurer:getID(), attacker)
        return
    end

    if rest(adventurer, mind) then
        return
    end

    if mind.travels then
        return
    end

    if mind.now >= (mind.nextErrand or 0) then
        chooseErrand(adventurer, mind)
        changeJobIfUseful(adventurer, mind, nil)
        return
    end

    if mind.now < (mind.nextStep or 0) then
        return
    end

    if mind.errand == 'hunt' then
        mind.nextStep = mind.now + 5
        if hunt(adventurer, mind) then
            return
        end
    end

    -- Nothing here, so carry on from wherever it has wandered to
    mind.nextStep = mind.now + 30
    AdventurerBody.roam(adventurer:getID(), true)
end

-----------------------------------
-- Called by the server
-----------------------------------

---@param adventurer CBaseEntity
---@param mind table Its personality, plus notes that last until it logs out
---@param companion CBaseEntity? The player it is in a party with, if that player is in this zone
xi.adventurers.onThink = function(adventurer, mind, companion)
    if adventurer:isDead() then
        -- xi.player.onPlayerDeath gets it back up
        if xi.settings.main.REVIVE_IN_PLACE then
            return
        end

        mind.diedAt = mind.diedAt or mind.now
        local wait  = companion and settings.waitForRaise or settings.waitAlone
        if mind.now - mind.diedAt >= wait then
            mind.diedAt = nil
            AdventurerBody.goHome(adventurer:getID())
        end

        return
    end

    mind.diedAt = nil
    prepare(adventurer, mind)

    if mind.hasGroup and shouldLeave(mind) then
        sayGoodbye(adventurer, mind)
    elseif companion then
        travelTogether(adventurer, mind, companion)
    elseif not mind.inParty then
        runErrand(adventurer, mind)
    end
end
