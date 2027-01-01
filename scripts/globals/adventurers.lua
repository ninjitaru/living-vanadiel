-----------------------------------
-- The adventurers' brain. The server calls onThink about once a second for each one that is online.
-- AdventurerBody sends what a game client would, so the usual rules decide whether it works.
-- See docs/living-adventurers/design.md
-----------------------------------
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/chains')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/helping')
require('scripts/globals/adventurers/people')
require('scripts/globals/adventurers/tactics')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/work')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}

local bonds    = xi.adventurers.bonds
local chains   = xi.adventurers.chains
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local helping  = xi.adventurers.helping
local tactics  = xi.adventurers.tactics
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local work     = xi.adventurers.work

local settings =
{
    followDistance   = 4,   -- Yalms kept behind the player
    joinFightWithin  = 25,  -- Yalms to a fight worth joining
    awayBeforeBye    = 30,  -- Seconds the player may be in another zone
    idleBeforeBye    = 300, -- Seconds the player may do nothing, plus up to this much again with patience
    waitForRaise     = 180, -- Seconds to lie dead near a player
    waitAlone        = 20,  -- Seconds to lie dead without one
    huntRange        = 500, -- Yalms to look for something to hunt
    searchRange      = 3000, -- The same when there is nothing close, so the whole zone
    attackRange      = 25,  -- The server refuses to start a fight from 30
    errandMinutes    = 10,
    maxLevelGap      = 5,   -- Levels a job may be behind the player and still be useful
    gearLevels       = 5,   -- They look for better gear every this many levels
    gearMinutes      = 30,  -- To get one item before trying something else
    giveUpHours      = 2,   -- Before trying again for an item they could not get
    followAfter      = 4,   -- Seconds before they come after a player who left the zone
    waitForPrey      = 60,  -- Seconds without anything to hunt before they try another zone
    caution          = 900, -- Seconds they pick easier fights after dying
    healerReserve    = 50,  -- Percent of MP below which healers only heal
    afterCast        = 2.5, -- Seconds after a spell before the next one
    talkRange        = 5,   -- Yalms to a shopkeeper or someone to trade with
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

-- Best spell first: { spell, level }
local cures =
{
    [xi.job.WHM] =
    {
        { xi.magic.spell.CURE_IV,      41 },
        { xi.magic.spell.CURE_III,     21 },
        { xi.magic.spell.CURE_II,      11 },
        { xi.magic.spell.CURE,          1 },
    },

    [xi.job.RDM] =
    {
        { xi.magic.spell.CURE_IV,      48 },
        { xi.magic.spell.CURE_III,     26 },
        { xi.magic.spell.CURE_II,      14 },
        { xi.magic.spell.CURE,          3 },
    },
}

local nukes =
{
    [xi.job.BLM] =
    {
        { xi.magic.spell.THUNDER_IV,   75 },
        { xi.magic.spell.BLIZZARD_IV,  74 },
        { xi.magic.spell.FIRE_IV,      73 },
        { xi.magic.spell.AERO_IV,      72 },
        { xi.magic.spell.WATER_IV,     70 },
        { xi.magic.spell.STONE_IV,     68 },
        { xi.magic.spell.THUNDER_III,  66 },
        { xi.magic.spell.BLIZZARD_III, 64 },
        { xi.magic.spell.FIRE_III,     62 },
        { xi.magic.spell.AERO_III,     59 },
        { xi.magic.spell.WATER_III,    55 },
        { xi.magic.spell.STONE_III,    51 },
        { xi.magic.spell.THUNDER_II,   46 },
        { xi.magic.spell.BLIZZARD_II,  42 },
        { xi.magic.spell.FIRE_II,      38 },
        { xi.magic.spell.AERO_II,      34 },
        { xi.magic.spell.WATER_II,     30 },
        { xi.magic.spell.STONE_II,     26 },
        { xi.magic.spell.THUNDER,      21 },
        { xi.magic.spell.BLIZZARD,     17 },
        { xi.magic.spell.FIRE,         13 },
        { xi.magic.spell.AERO,          9 },
        { xi.magic.spell.WATER,         5 },
        { xi.magic.spell.STONE,         1 },
    },
}

-- What healers add to a skillchain when everyone is well
local burstSpells =
{
    [xi.job.BLM] = nukes[xi.job.BLM],
    [xi.job.WHM] =
    {
        { xi.magic.spell.BANISH_III,   65 },
        { xi.magic.spell.HOLY,         50 },
        { xi.magic.spell.BANISH_II,    30 },
        { xi.magic.spell.BANISH,        5 },
    },

    [xi.job.RDM] =
    {
        { xi.magic.spell.THUNDER_III,  75 },
        { xi.magic.spell.BLIZZARD_III, 73 },
        { xi.magic.spell.FIRE_III,     71 },
        { xi.magic.spell.AERO_III,     69 },
        { xi.magic.spell.WATER_III,    67 },
        { xi.magic.spell.STONE_III,    65 },
        { xi.magic.spell.THUNDER_II,   60 },
        { xi.magic.spell.BLIZZARD_II,  55 },
        { xi.magic.spell.FIRE_II,      50 },
        { xi.magic.spell.AERO_II,      45 },
        { xi.magic.spell.WATER_II,     40 },
        { xi.magic.spell.STONE_II,     35 },
        { xi.magic.spell.THUNDER,      29 },
        { xi.magic.spell.BLIZZARD,     24 },
        { xi.magic.spell.FIRE,         19 },
        { xi.magic.spell.AERO,         14 },
        { xi.magic.spell.WATER,         9 },
        { xi.magic.spell.STONE,         4 },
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

    gear.wearBest(adventurer)
    learn(adventurer, cures[job])
    learn(adventurer, burstSpells[job])
    travel.learn(adventurer)
    crafting.learnRanks(adventurer)

    mind.readyJob   = job
    mind.readyLevel = level
end

-----------------------------------
-- Talking. Fixed lines, no AI model.
-----------------------------------

local function say(adventurer, mind, friendly, plain)
    talk.speak(mind, mind.sociability >= 50 and friendly or plain)
end

-----------------------------------
-- Choosing a job
-----------------------------------

-- What a party still needs, most important first. A party of six gets a healer, someone in front, a black mage and a
-- second healer, and two more of whatever they like.
local function missingRole(adventurer, companion)
    local healers  = 0
    local fighters = 0
    local casters  = 0
    local size     = 0
    for _, member in pairs(companion:getParty()) do
        size = size + 1
        if member:getID() ~= adventurer:getID() then
            local job = member:getMainJob()
            if isHealer[job] then
                healers = healers + 1
            elseif job == xi.job.BLM then
                casters = casters + 1
            else
                fighters = fighters + 1
            end
        end
    end

    if healers == 0 then
        return 'healer'
    elseif fighters == 0 then
        return 'fighter'
    elseif size >= 4 and casters == 0 then
        return 'caster'
    elseif size >= 5 and healers == 1 then
        return 'healer'
    end
end

local function hasRole(job, role)
    if role == 'healer' then
        return isHealer[job] == true
    elseif role == 'caster' then
        return job == xi.job.BLM
    end

    return role == 'fighter' and not isHealer[job] and job ~= xi.job.BLM
end

-- The highest level in a party counts for everyone's EXP. So next to a player it is never above them. What it earns still
-- goes to its real level, which it has again after they part.
local function syncLevel(adventurer, mind, companion)
    if
        adventurer:hasStatusEffect(xi.effect.LEVEL_SYNC) or
        adventurer:hasStatusEffect(xi.effect.LEVEL_RESTRICTION) or
        (not companion and mind.hasGroup)
    then
        return
    end

    local real = adventurer:getJobLevel(adventurer:getMainJob())
    local cap  = companion and companion:getMainLvl() or 0
    if cap >= real then
        cap = 0
    end

    if
        adventurer:levelRestriction() ~= cap or
        (cap > 0 and adventurer:getMainLvl() > cap)
    then
        adventurer:levelRestriction(cap)
        if cap > 0 and not mind.notes.saidLevel then
            mind.notes.saidLevel = true
            talk.speak(mind, string.format('I am level %u, but with you I fight like level %u. That way you lose no EXP.', real, cap))
        end
    end
end

-- The level it would have in a job. Among friends it can fill a gap with any job, as good as its best one if that is not
-- above the player.
local function levelIn(adventurer, job, companion)
    local level = adventurer:getJobLevel(job)
    if companion then
        local highest = 0
        for other = xi.job.WAR, xi.job.THF do
            highest = math.max(highest, adventurer:getJobLevel(other))
        end

        level = math.max(level, math.min(highest, companion:getMainLvl()))
    end

    return level
end

-- Points for each job it could bring. The highest wins, and staying as it is wins a tie.
xi.adventurers.chooseJob = function(adventurer, mind, companion)
    local current = adventurer:getMainJob()
    local best    = current
    local role    = companion and missingRole(adventurer, companion) or nil
    local bestScore

    for job = xi.job.WAR, xi.job.THF do
        local score = 0
        local level = levelIn(adventurer, job, companion)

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
            if hasRole(job, role) then
                -- White mages cure from level 1, red mages from 3
                score = score + 40 + (job == xi.job.WHM and 4 or 0)
            end
        elseif
            job == mind.secondJob and
            mind.curiosity >= 60 and
            level < math.floor(adventurer:getJobLevel(mind.favouriteJob) / 2)
        then
            -- A support job counts for half of the main job at most, so curious ones keep it at that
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

    local level = levelIn(adventurer, job, companion)
    if adventurer:getMainLvl() < level then
        adventurer:setLevel(level)
        adventurer:capAllSkills()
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

-- HP that a cure gives back, about
local cureSizes =
{
    [xi.magic.spell.CURE    ] = 30,
    [xi.magic.spell.CURE_II ] = 90,
    [xi.magic.spell.CURE_III] = 190,
    [xi.magic.spell.CURE_IV ] = 400,
}

-- The strongest in an emergency. Otherwise one that is not mostly wasted.
local function cure(adventurer, mind, member, isUrgent)
    local missing = member:getMaxHP() - member:getHP()
    local fitting = {}
    for _, entry in ipairs(cures[adventurer:getMainJob()]) do
        if isUrgent or cureSizes[entry[1]] <= missing * 1.1 then
            table.insert(fitting, entry)
        end
    end

    return cast(adventurer, mind, member, fitting, isUrgent and 4 or 6)
end

-- Cures whoever is worst off. Kind ones step in earlier. In a fight it depends on how that goes.
local function cureSomeone(adventurer, mind, companion, battle)
    if not cures[adventurer:getMainJob()] then
        return false
    end

    local comfort = 45 + mind.kindness * 0.3
    if battle then
        local hurt, isUrgent = tactics.chooseCure(battle, adventurer, comfort, 20, mind.now)
        if hurt and cure(adventurer, mind, hurt, isUrgent) then
            tactics.claimCure(battle, adventurer, hurt, mind.now, 3)
            return true
        end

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

    return worst:getHPP() < comfort and cure(adventurer, mind, worst, worst:getHPP() < 30)
end

-- Whoever the monster attacks should not make it any angrier
local function isHunted(adventurer, target)
    local prey = target:getTarget()
    return prey ~= nil and prey:getID() == adventurer:getID() and adventurer:getHPP() < 80
end

-- A spell of the skillchain's element that lands in time, or nil. Healers keep enough MP to cure, unless it ends the fight.
local function chooseBurst(adventurer, mind, target, battle)
    local job    = adventurer:getMainJob()
    local spells = burstSpells[job]
    if not spells or mind.now < (mind.nextBurst or 0) then
        return nil
    end

    local spell   = chains.findBurst(adventurer, mind, target, spells, battle)
    local isSaver = isHealer[job] and adventurer:getMPP() < settings.healerReserve
    local isLast  = battle.finisher and battle.finisher.who == adventurer:getID() and battle.finisher.till > mind.now
    return (isLast or not isSaver) and spell or nil
end

local function fight(adventurer, mind, companion, target)
    local battle = tactics.watch(adventurer, target, mind.now)
    chains.decide(adventurer, mind, companion, target, battle)
    local spell = chooseBurst(adventurer, mind, target, battle)
    if cureSomeone(adventurer, mind, companion, battle) then
        return
    end

    chains.comment(adventurer, mind, companion, target)
    if spell then
        AdventurerBody.cast(adventurer:getID(), target, spell)
        mind.nextBurst = mind.now + GetSpell(spell):getCastTime() / 1000 + settings.afterCast
        mind.nextCast  = mind.nextBurst
        return
    end

    local skill = chains.choose(adventurer, mind, companion, target, battle)
    if skill then
        battle.decidedAt = nil
        AdventurerBody.weaponSkill(adventurer:getID(), target, skill)
        return
    end

    local isRace = tactics.isRace(battle, isHealer)
    if
        isRace or
        (not chains.isComing(target, battle) and not isHunted(adventurer, target))
    then
        cast(adventurer, mind, target, nukes[adventurer:getMainJob()], isRace and 6 or 12)
    end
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
    -- Even the brave rest first while they are new, or after they lost
    local limit = 75 - mind.courage * 0.35
    if adventurer:getMainLvl() < 10 or mind.losses then
        limit = 75
    end

    local tired = adventurer:getHPP() < limit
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
-- Loot
-----------------------------------

-- Casts lots for what it can use. In a party, whatever suits the player is theirs.
local function answerTreasure(adventurer, mind, companion)
    for _, entry in ipairs(AdventurerBody.treasure(adventurer:getID())) do
        local wants = not companion and adventurer:getFreeSlotsCount() > 3
        if companion then
            local plan      = mind.notes.plan
            local isPlanned = plan and plan.item == entry.item
            local suitsThem = gear.improves(companion, entry.item) ~= nil or isPlanned
            wants           = not suitsThem and gear.improves(adventurer, entry.item) ~= nil
            if isPlanned and plan.mine then
                wants = true
            end
        end

        AdventurerBody.answerTreasure(adventurer:getID(), entry.slot, wants)
    end
end

-- Something new to wear?
local function checkGear(adventurer, mind)
    if mind.now >= (mind.nextGearCheck or 0) and not adventurer:isEngaged() then
        mind.nextGearCheck = mind.now + 15
        return gear.wearBest(adventurer)
    end

    return false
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

    talk.speakNext(adventurer, mind)
    bonds.save(adventurer, mind)
    AdventurerBody.leaveParty(adventurer:getID())
    mind.notes.greeted  = false
    mind.nextErrand     = 0
    mind.notes.plan     = nil
    mind.notes.quest    = nil
    mind.notes.together = nil
    mind.notes.offer    = nil
end

-- They go to other zones with a player only after agreeing on it. Returns whether it is seeing to that.
local function followAcross(adventurer, mind)
    local together = mind.notes.together
    if not together or not mind.inParty then
        return false
    end

    local player = GetPlayerByID(together.player)
    if not player or mind.now > together.till then
        mind.notes.together = nil
        return false
    end

    local away = player:getZoneID() ~= adventurer:getZoneID()
    if
        not away or
        player:getStatus() ~= xi.status.NORMAL or
        player:inMogHouse() or
        player:getInstance() or
        player:getBattlefield()
    then
        mind.leftSince = nil
        return away
    end

    mind.leftSince = mind.leftSince or mind.now
    if
        mind.now - mind.leftSince >= settings.followAfter and
        not adventurer:isEngaged()
    then
        local pos = player:getPos()
        adventurer:setPos(pos.x, pos.y, pos.z, pos.rot, player:getZoneID())
    end

    return true
end

-- Looks for the monster they agreed on. Returns whether it leads the way.
local function leadToPrey(adventurer, mind, companion)
    local plan = mind.notes.plan
    if not plan then
        return false
    end

    if plan.mine and gear.spare(adventurer, plan.item) >= plan.count then
        mind.notes.plan = nil
        helping.thank(mind, plan)
        return false
    elseif not plan.mine and companion:getItemCount(plan.item) >= plan.count then
        mind.notes.plan = nil
        talk.speak(mind, string.format('There it is, your %s! That was worth it.', gear.itemName(plan.item)))
        return false
    end

    if mind.zone ~= plan.zone then
        return false
    end

    local id   = adventurer:getID()
    local prey = AdventurerBody.findPrey(id, settings.searchRange, xi.mobDifficulty.TOO_WEAK, xi.mobDifficulty.INCREDIBLY_TOUGH, 0, 0, plan.name)
    if not prey then
        if mind.now >= (mind.nextPreyNews or 0) then
            mind.nextPreyNews = mind.now + 300
            talk.speak(mind, string.format('No %s around right now. Let us look around.', string.gsub(plan.monster, '_', ' ')))
        end

        return false
    end

    -- Wait for the player to catch up
    if adventurer:checkDistance(companion) > 20 then
        return false
    end

    if mind.leading ~= prey:getID() then
        mind.leading = prey:getID()
        talk.speak(mind, string.format('I see one, %u yalms away. Follow me!', adventurer:checkDistance(prey)))
    end

    if adventurer:checkDistance(prey) <= 15 then
        AdventurerBody.attack(id, prey)
    else
        AdventurerBody.travel(id, prey:getXPos(), prey:getYPos(), prey:getZPos())
    end

    return true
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

    bonds.together(adventurer, mind, companion)
    if not mind.notes.greeted then
        mind.notes.greeted = true
        if not bonds.greet(adventurer, mind, companion) then
            say(adventurer, mind, 'Thanks for having me! Lead the way.', 'Lead on.')
        end

        changeJobIfUseful(adventurer, mind, companion)
        return
    end

    answerTreasure(adventurer, mind, companion)

    local target = partyTarget(adventurer, companion)
    if target then
        standUp(adventurer)
        AdventurerBody.attack(adventurer:getID(), target)
        return
    end

    if cureSomeone(adventurer, mind, companion) then
        return
    end

    if
        work.receive(adventurer, mind) or
        work.fillOrder(adventurer, mind) or
        work.handOver(adventurer, mind)
    then
        return
    end

    if
        not companion:isEngaged() and
        not isResting(adventurer) and
        adventurer:getHPP() > 60 and
        (leadToPrey(adventurer, mind, companion) or helping.lead(adventurer, mind, companion))
    then
        return
    end

    if not companion:isEngaged() then
        checkGear(adventurer, mind)
        if not helping.askForHelp(adventurer, mind, companion) then
            talk.suggest(adventurer, mind, companion)
        end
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

-- Every few levels, and after a change of job, it is time for better gear
local function gearMark(adventurer)
    return adventurer:getMainJob() * 100 + math.floor(adventurer:getMainLvl() / settings.gearLevels)
end

local function chooseErrand(adventurer, mind)
    local notes  = mind.notes
    notes.failed = notes.failed or {}
    if notes.gearDone ~= gearMark(adventurer) then
        notes.wish = notes.wish or gear.chooseErrand(adventurer, notes.failed, mind.now, function(way, itemId)
            return work.effortOf(adventurer, mind, way, itemId)
        end)

        if notes.wish then
            notes.wish.till = notes.wish.till or mind.now + settings.gearMinutes * 60
            mind.errand     = 'gear'
            mind.nextErrand = notes.wish.till
            AdventurerBody.setErrand(adventurer:getID(), 'gear')
            return
        end

        notes.gearDone = gearMark(adventurer)
    end

    -- Brave ones hunt more, curious ones explore more, patient ones craft more
    local hunt   = 20 + mind.courage
    local wander = 20 + mind.curiosity
    local create = 20 + mind.patience
    local errand = math.randomInt(1, hunt + wander) <= hunt and 'hunt' or 'explore'
    if
        math.randomInt(1, hunt + wander + create) <= create and
        work.planPractice(adventurer, mind)
    then
        errand = 'craft'
    end

    mind.errand     = errand
    mind.nextErrand = mind.now + settings.errandMinutes * 60
    AdventurerBody.setErrand(adventurer:getID(), errand)
end

local function endWish(mind, itemId, failed)
    if failed then
        mind.notes.failed[itemId] = mind.now + settings.giveUpHours * 3600
    end

    mind.notes.wish = nil
    mind.nextErrand = 0
end

-- Tries its luck in another zone for its level. Returns whether there is one.
local function goElsewhere(adventurer, mind)
    local grounds = AdventurerAtlas.huntingGrounds(mind.zone, adventurer:getMainLvl(), 3)
    for _, ground in ipairs(utils.shuffle(grounds)) do
        if ground ~= mind.zone and travel.go(adventurer, ground) then
            mind.noPreySince = nil
            return true
        end
    end

    return false
end

-- It lost a fight. The next one is easier and with another monster. After three, or when no place is safe, it goes elsewhere.
local function learnFromDeath(adventurer, mind)
    mind.losses   = (mind.losses or 0) + 1
    mind.lostAt   = mind.now
    mind.skipPrey = mind.prey
    mind.chasing  = nil
    mind.nextStep = 0
    local isBad   = mind.losses % 3 == 0 or adventurer:hasStatusEffect(xi.effect.GESTATION)
    if isBad and mind.errand == 'hunt' and not mind.inParty then
        goElsewhere(adventurer, mind)
    end
end

-- The hardest fight it dares: difficulty, and the highest level or 0
local function hardestFor(adventurer, mind)
    if mind.losses and mind.now - mind.lostAt > settings.caution then
        mind.losses = nil
    end

    -- Everything looks tough to a beginner, so they go by level
    local level  = adventurer:getMainLvl()
    local losses = mind.losses or 0
    if level < 5 then
        return xi.mobDifficulty.TOUGH, losses > 0 and level or level + 1
    end

    local hardest = mind.courage >= 70 and xi.mobDifficulty.TOUGH or xi.mobDifficulty.EVEN_MATCH
    return math.max(xi.mobDifficulty.EASY_PREY, hardest - losses), 0
end

-- Goes after the nearest monster of a kind, or any that it would win against. Brave ones accept a harder fight.
local function chase(adventurer, mind, name)
    local id      = adventurer:getID()
    local easiest = name and xi.mobDifficulty.TOO_WEAK or xi.mobDifficulty.EASY_PREY
    local skip    = mind.skipPrey or 0

    local hardest, highest = hardestFor(adventurer, mind)
    local prey = AdventurerBody.findPrey(id, settings.huntRange, easiest, hardest, skip, highest, name) or
        AdventurerBody.findPrey(id, settings.searchRange, easiest, hardest, skip, highest, name)

    -- Rather something a bit too hard than nothing at all
    if not prey and highest > 0 then
        prey = AdventurerBody.findPrey(id, settings.searchRange, easiest, hardest, skip, highest + 1, name)
    end

    if not prey then
        mind.skipPrey = nil
        return false
    end

    if adventurer:checkDistance(prey) <= settings.attackRange then
        mind.chasing = nil
        mind.prey    = prey:getID()
        AdventurerBody.attack(id, prey)
        return true
    end

    -- Give up on one it cannot get to
    if mind.chasing ~= prey:getID() then
        mind.chasing     = prey:getID()
        mind.chaseEndsAt = mind.now + 90 + adventurer:checkDistance(prey) / 4
    elseif mind.now > mind.chaseEndsAt then
        mind.skipPrey = mind.chasing
        mind.chasing  = nil
        return true
    end

    AdventurerBody.travel(id, prey:getXPos(), prey:getYPos(), prey:getZPos())
    return true
end

local function hunt(adventurer, mind)
    local level = adventurer:getMainLvl()
    if AdventurerAtlas.isHuntingGround(mind.zone, level) then
        if chase(adventurer, mind) then
            mind.noPreySince = nil
            return true
        end

        -- Some may come back soon, but not forever
        mind.noPreySince = mind.noPreySince or mind.now
        return mind.now - mind.noPreySince > settings.waitForPrey and goElsewhere(adventurer, mind)
    end

    local ground = AdventurerAtlas.findHuntingGround(mind.zone, level)
    return ground ~= 0 and travel.go(adventurer, ground)
end

work.chase = chase

-- Goes to where the item is and gets it. Returns whether it is busy with that.
local function seekGear(adventurer, mind)
    local wish = mind.notes.wish
    if not wish then
        return false
    end

    if adventurer:hasItem(wish.item) then
        mind.nextGearCheck = 0
        checkGear(adventurer, mind)
        endWish(mind, wish.item, false)
        return true
    end

    if work.getGear(adventurer, mind, wish) == 'failed' then
        endWish(mind, wish.item, true)
    end

    return true
end

local function practise(adventurer, mind)
    local result = work.practise(adventurer, mind)
    if result ~= 'busy' then
        mind.nextErrand = 0
    end

    return true
end

-- Riding ends as soon as there is something else to do
local function ride(adventurer, mind)
    local mounted = adventurer:hasStatusEffect(xi.effect.MOUNTED)
    local wants   = mind.rides and AdventurerAtlas.canRide(mind.zone)
    if wants and not mounted then
        adventurer:addStatusEffect(xi.effect.MOUNTED, { duration = 1800, origin = adventurer, silent = true })
    elseif mounted and not wants then
        adventurer:delStatusEffectSilent(xi.effect.MOUNTED)
    end

    return wants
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
        adventurer:delStatusEffectSilent(xi.effect.MOUNTED)
        AdventurerBody.attack(adventurer:getID(), attacker)
        return
    end

    answerTreasure(adventurer, mind, nil)
    if ride(adventurer, mind) then
        return
    end

    if rest(adventurer, mind) then
        return
    end

    checkGear(adventurer, mind)
    if work.receive(adventurer, mind) or work.fillOrder(adventurer, mind) then
        return
    end

    work.helpOthers(adventurer, mind)
    if mind.travels then
        return
    end

    if mind.now >= (mind.nextErrand or 0) then
        local wish = mind.notes.wish
        if wish and wish.till and mind.now >= wish.till then
            endWish(mind, wish.item, true)
        end

        changeJobIfUseful(adventurer, mind, nil)
        chooseErrand(adventurer, mind)
        return
    end

    if mind.now < (mind.nextStep or 0) then
        return
    end

    if mind.errand == 'gear' then
        mind.nextStep = mind.now + 2
        if seekGear(adventurer, mind) then
            return
        end
    elseif mind.errand == 'craft' then
        mind.nextStep = mind.now + 2
        if practise(adventurer, mind) then
            return
        end
    elseif mind.errand == 'hunt' then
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

xi.adventurers.onStart = function()
    travel.start()
end

---@param adventurer CBaseEntity
---@param mind table Its personality, plus notes that last until it logs out
---@param companion CBaseEntity? The player it is in a party with, if that player is in this zone
xi.adventurers.onThink = function(adventurer, mind, companion)
    if adventurer:isDead() then
        mind.isBeaten = true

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
    if mind.isBeaten then
        mind.isBeaten = nil
        learnFromDeath(adventurer, mind)
    end

    if not mind.arrived then
        mind.arrived = true
        travel.unlockHere(adventurer)
        bonds.catchUp(adventurer, mind)
        crafting.learnRanks(adventurer)
    end

    syncLevel(adventurer, mind, companion)
    prepare(adventurer, mind)
    talk.speakNext(adventurer, mind)

    if mind.notes.offer and mind.notes.offer.till < mind.now then
        mind.notes.offer = nil
    end

    if followAcross(adventurer, mind) then
        return
    end

    if mind.hasGroup and shouldLeave(mind) then
        sayGoodbye(adventurer, mind)
    elseif companion then
        travelTogether(adventurer, mind, companion)
    elseif not mind.inParty then
        runErrand(adventurer, mind)
    end
end
