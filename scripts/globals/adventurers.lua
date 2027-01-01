-----------------------------------
-- The adventurers' brain. The server calls onThink about once a second for each one that is online.
-- AdventurerBody sends what a game client would, so the usual rules decide whether it works.
-- See docs/living-adventurers/design.md
-----------------------------------
require('scripts/globals/adventurers/abilities')
require('scripts/globals/adventurers/ai')
require('scripts/globals/adventurers/arena')
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/chains')
require('scripts/globals/adventurers/company')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/helping')
require('scripts/globals/adventurers/magic')
require('scripts/globals/adventurers/people')
require('scripts/globals/adventurers/roles')
require('scripts/globals/adventurers/tactics')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/work')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}

local abilities = xi.adventurers.abilities
local ai        = xi.adventurers.ai
local arena     = xi.adventurers.arena
local bonds     = xi.adventurers.bonds
local chains    = xi.adventurers.chains
local company   = xi.adventurers.company
local crafting  = xi.adventurers.crafting
local gear      = xi.adventurers.gear
local helping   = xi.adventurers.helping
local magic     = xi.adventurers.magic
local roles     = xi.adventurers.roles
local tactics   = xi.adventurers.tactics
local talk      = xi.adventurers.talk
local travel    = xi.adventurers.travel
local work      = xi.adventurers.work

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
    leftBehind       = 15,  -- Yalms to the player that are too many
    catchUpAfter     = 12,  -- Seconds without getting any closer before they turn up next to the player
    followAfter      = 4,   -- Seconds before they come after a player who left the zone
    waitForPrey      = 60,  -- Seconds without anything to hunt before they try another zone
    caution          = 900, -- Seconds they pick easier fights after dying
    healerReserve    = 50,  -- Percent of MP below which healers only heal
    backAt           = 16,  -- Yalms from the monster for those who heal and cast
    backNear         = 12,  -- They step back when it is closer
    reserveBelow     = 30,  -- A black mage cures too when every healer has less than this percentage of MP
    backNearest      = 5,   -- The same where walls are in the way
    frontAngle       = 1.1, -- Radians to either side of where the monster looks. A breath reaches them there.
    backFar          = 19,  -- And come closer when it is further
    nukesOftenAt     = 50,  -- Percent of MP above which a black mage casts twice as often
    burstWait        = 8,   -- Seconds it then waits for a skillchain at most
    nukesAfter       = 8,   -- Seconds into a fight before a black mage starts
    nukesBelow       = 1,   -- Part of the tank's enmity that a black mage may have after a spell
    sitBelow         = 65,  -- Percent of MP below which those at the back sit down when they have nothing to do
    backOffBelow     = 55,  -- Percent of HP at which a fighter stops hitting a monster that came for them
    supportAbove     = 25,  -- Percent of MP below which they only cure and burst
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
    [xi.job.PLD] = { xi.item.ONION_SWORD,  xi.slot.MAIN  },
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
        { xi.magic.spell.CURE_V,       61 },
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

    -- From their support job, for when the healers run dry
    [xi.job.BLM] =
    {
        { xi.magic.spell.CURE_III,     42 },
        { xi.magic.spell.CURE_II,      22 },
        { xi.magic.spell.CURE,         18 },
    },

    -- Mostly for themselves
    [xi.job.PLD] =
    {
        { xi.magic.spell.CURE_IV,      55 },
        { xi.magic.spell.CURE_III,     30 },
        { xi.magic.spell.CURE_II,      17 },
        { xi.magic.spell.CURE,          5 },
    },
}

-- On everyone around someone
local partyCures =
{
    { xi.magic.spell.CURAGA_III,       51 },
    { xi.magic.spell.CURAGA_II,        31 },
    { xi.magic.spell.CURAGA,           16 },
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

    roles.supportJob(adventurer)
    gear.wearBest(adventurer)
    learn(adventurer, cures[job])
    learn(adventurer, burstSpells[job])
    learn(adventurer, job == xi.job.WHM and partyCures or nil)
    magic.learn(adventurer)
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
    local role    = companion and roles.missing(adventurer, companion) or nil
    local bestScore

    for job = xi.job.WAR, xi.job.PLD do
        local score = 0
        local level = levelIn(adventurer, job, companion)
        local fits  = roles.has(job, role, level)

        -- Nobody is a paladin for fun
        if job == xi.job.PLD and job ~= current and not fits then
            score = score - 2000
        end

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
            if fits then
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

    if not adventurer:hasJob(job) then
        adventurer:unlockJob(job)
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
        gear.borrow(adventurer)
        mind.borrowedAt = level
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
    if
        mind.now < (mind.nextCast or 0) or
        adventurer:hasStatusEffect(xi.effect.SILENCE)
    then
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
    [xi.magic.spell.CURE_V  ] = 650,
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

-- After a blow that hit everyone. Returns whether it is worth it.
local function cureEveryone(adventurer, mind, battle)
    if adventurer:getMainJob() ~= xi.job.WHM then
        return false
    end

    local hurt = {}
    for _, member in ipairs(battle.list) do
        if member:getHPP() < 65 and adventurer:checkDistance(member) < 20 then
            table.insert(hurt, member)
        end
    end

    local middle = hurt[1]
    local near   = 0
    for _, member in ipairs(hurt) do
        near = near + (middle:checkDistance(member) < 10 and 1 or 0)
    end

    return near >= 3 and cast(adventurer, mind, middle, partyCures, 6)
end

-- Every cure also makes the monster angry at whoever casts it, so a paladin has two reasons for it
local function cureAsTank(adventurer, mind, battle)
    local hasPlenty = adventurer:getMPP() > 40
    if adventurer:getHPP() < (hasPlenty and 80 or 60) then
        return cure(adventurer, mind, adventurer, adventurer:getHPP() < 35)
    end

    for _, member in ipairs(battle and hasPlenty and battle.list or {}) do
        if
            member:getHPP() < 80 and
            adventurer:checkDistance(member) < 20 and
            cure(adventurer, mind, member, false)
        then
            return true
        end
    end

    return false
end

-- Healers always. A black mage steps in once they have little MP left.
local function isHealing(adventurer, battle)
    local job = adventurer:getMainJob()
    if job == xi.job.BLM then
        return battle ~= nil and
            adventurer:getSubJob() == xi.job.WHM and
            tactics.areHealersBelow(battle, roles.isHealer, settings.reserveBelow)
    end

    return roles.isHealer[job] == true
end

-- Cures whoever is worst off. Kind ones step in earlier. In a fight it depends on how that goes.
local function cureSomeone(adventurer, mind, companion, battle)
    local job = adventurer:getMainJob()
    if not cures[job] then
        return false
    elseif job == xi.job.PLD then
        return cureAsTank(adventurer, mind, battle)
    elseif not isHealing(adventurer, battle) then
        return false
    elseif battle and cureEveryone(adventurer, mind, battle) then
        return true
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

-- Whoever the monster attacks should not make it any angrier. With less HP than usual even full HP is not much.
local function isHunted(adventurer, target)
    local prey = target:getTarget()
    return prey ~= nil and
        prey:getID() == adventurer:getID() and
        (adventurer:getHPP() < 80 or adventurer:hasStatusEffect(xi.effect.MAX_HP_DOWN))
end

-- A spell of the skillchain's element that lands in time, or nil. Healers keep enough MP to cure, unless it ends the fight.
local function chooseBurst(adventurer, mind, target, battle)
    local job    = adventurer:getMainJob()
    local spells = burstSpells[job]
    if not spells or mind.now < (mind.nextBurst or 0) then
        return nil
    end

    local spell   = chains.findBurst(adventurer, mind, target, spells, battle)
    local isSaver = roles.isHealer[job] and adventurer:getMPP() < settings.healerReserve
    local isLast  = battle.finisher and battle.finisher.who == adventurer:getID() and battle.finisher.till > mind.now
    return (isLast or not isSaver) and spell or nil
end

local function isResting(adventurer)
    return adventurer:getAnimation() == xi.animation.HEALING
end

local function standUp(adventurer)
    if isResting(adventurer) then
        AdventurerBody.rest(adventurer:getID(), false)
    end
end

local function castOn(adventurer, mind, target, spell)
    AdventurerBody.cast(adventurer:getID(), target, spell)
    mind.nextCast = mind.now + GetSpell(spell):getCastTime() / 1000 + settings.afterCast
end

-- How far someone stands from the middle of what the monster looks at, in radians. It always turns to whom it attacks.
local function turnFromFront(target, x, z)
    local prey = target:getTarget()
    if not prey then
        return math.pi
    end

    local front = math.atan2(prey:getZPos() - target:getZPos(), prey:getXPos() - target:getXPos())
    local own   = math.atan2(z - target:getZPos(), x - target:getXPos())
    local turn  = math.abs(front - own)
    return turn > math.pi and 2 * math.pi - turn or turn
end

-- A breath hits everyone in front of the monster, so only the one it attacks stays there. The other fighters go behind it.
local function takePlace(adventurer, mind, target, tank)
    local prey = target:getTarget()
    if
        mind.now < (mind.nextPlace or 0) or
        not tank or
        not prey or
        prey:getID() == adventurer:getID() or
        tank:getID() == adventurer:getID() or
        turnFromFront(target, adventurer:getXPos(), adventurer:getZPos()) > settings.frontAngle
    then
        return
    end

    mind.nextPlace = mind.now + 3
    local zone     = adventurer:getZone()
    local front    = math.atan2(prey:getZPos() - target:getZPos(), prey:getXPos() - target:getXPos())
    local away     = target:getMeleeRange(adventurer) * 0.7
    local side     = adventurer:getID() % 2 == 0 and 1 or -1

    -- Still in front after the last try means that it could not get there, so it is the next one's turn
    local turns    = { 2.7, -2.7, 2.1, -2.1, 1.6, -1.6 }
    mind.placeTry  = mind.placedFor == target:getID() and mind.placeTry + 1 or 0
    mind.placedFor = target:getID()
    for index = 0, #turns - 1 do
        local turn  = turns[(mind.placeTry + index) % #turns + 1]
        local angle = front + turn * side
        local spot  = { x = target:getXPos() + math.cos(angle) * away, y = target:getYPos(), z = target:getZPos() + math.sin(angle) * away }
        if zone:isNavigablePoint(spot) then
            AdventurerBody.fightFrom(adventurer:getID(), spot.x, spot.y, spot.z)
            return
        end
    end
end

-- Those at the back keep out of reach of blows that hit everyone near the monster, but close enough to help. What counts most
-- is that they see the fight, because nobody can cast through a wall, and that they reach the one in front.
local function keepAway(adventurer, mind, target, tank)
    if adventurer:getCurrentAction() == xi.action.category.MAGIC_CASTING then
        return
    end

    local id   = adventurer:getID()
    local away = adventurer:checkDistance(target)
    local isFar = away > settings.backFar or (tank ~= nil and tank:isAlive() and adventurer:checkDistance(tank) > settings.backFar)
    if isFar or not adventurer:canSee(target) then
        -- After that it stays where it can see
        mind.blindAt    = not isFar and target:getID() or mind.blindAt
        mind.standsBack = false
        standUp(adventurer)
        AdventurerBody.travel(id, target:getXPos(), target:getYPos(), target:getZPos())
        return
    end

    local nearest = mind.blindAt == target:getID() and settings.backNearest or settings.backNear
    local isSafe  = isHunted(adventurer, target) or turnFromFront(target, adventurer:getXPos(), adventurer:getZPos()) > settings.frontAngle
    if away >= nearest and (isSafe or mind.now < (mind.nextMove or 0)) then
        if not mind.standsBack then
            AdventurerBody.travel(id, adventurer:getXPos(), adventurer:getYPos(), adventurer:getZPos())
            mind.standsBack = true
        end

        return
    elseif mind.now < (mind.nextMove or 0) then
        return
    end

    mind.nextMove = mind.now + 4
    local zone    = adventurer:getZone()
    local facing  = math.atan2(adventurer:getZPos() - target:getZPos(), adventurer:getXPos() - target:getXPos())
    for _, distance in ipairs({ settings.backAt, nearest + 1 }) do
        for _, turn in ipairs({ 0, 0.5, -0.5, 1, -1, 1.6, -1.6, 2.4, -2.4, 3.1 }) do
            local spot = { x = target:getXPos() + math.cos(facing + turn) * distance, y = target:getYPos(), z = target:getZPos() + math.sin(facing + turn) * distance }
            if
                (not tank or tank:checkDistance(spot) < settings.backFar - 1) and
                (isSafe or turnFromFront(target, spot.x, spot.z) > settings.frontAngle) and
                zone:isNavigablePoint(spot)
            then
                mind.standsBack = true
                standUp(adventurer)
                AdventurerBody.travel(id, spot.x, spot.y, spot.z)
                return
            end
        end
    end
end

-- Goes to those in front for a moment to protect them from the element that the monster uses. Returns whether it is busy.
local function raiseBarrier(adventurer, mind, battle)
    if
        adventurer:getCurrentAction() == xi.action.category.MAGIC_CASTING or
        mind.now < (mind.nextCast or 0) or
        tactics.chooseCure(battle, adventurer, 50, 20, mind.now)
    then
        return false
    end

    local spell = magic.chooseBarrier(adventurer, battle, mind.now)
    if not spell then
        return false
    end

    standUp(adventurer)
    if adventurer:checkDistance(battle.tank) < 7 then
        castOn(adventurer, mind, adventurer, spell)
    else
        mind.standsBack = false
        AdventurerBody.travel(adventurer:getID(), battle.tank:getXPos(), battle.tank:getYPos(), battle.tank:getZPos())
    end

    return true
end

-- Gets up as soon as someone needs it. Returns whether it is still down.
local function staysDown(adventurer, mind, target, battle)
    if not isResting(adventurer) then
        return false
    end

    local isNeeded = isHealing(adventurer, battle) and
        ((adventurer:getMP() >= 24 and tactics.chooseCure(battle, adventurer, 60, 20, mind.now) ~= nil) or
        magic.chooseRemedy(adventurer, battle, mind.now, true) ~= nil)
    local open     = SkillchainInfo.window(target)
    local canBurst = open ~= nil and open.level > 0 and adventurer:getMPP() > settings.healerReserve
    if
        isNeeded or
        canBurst or
        (tactics.isBadCast(battle, target) and magic.chooseStun(adventurer, target) ~= nil) or
        isHunted(adventurer, target) or
        adventurer:getMPP() >= 90 or
        tactics.isRace(battle, roles.isHealer)
    then
        AdventurerBody.rest(adventurer:getID(), false)
    end

    return true
end

-- Nothing to do right now, so it sits down. MP decides long fights.
local function catchBreath(adventurer, mind, target, battle)
    if
        adventurer:getMPP() < settings.sitBelow and
        mind.now >= (mind.nextCast or 0) and
        adventurer:checkDistance(target) >= settings.backNearest and
        adventurer:getCurrentAction() ~= xi.action.category.MAGIC_CASTING and
        not isHunted(adventurer, target) and
        battle.hp / tactics.pace(battle) > 30
    then
        AdventurerBody.rest(adventurer:getID(), true)
    end
end

-- A black mage waits until the one in front can keep its attention after the spell
local function wouldPullIt(adventurer, target, battle, now)
    if not battle.tank or not battle.tank:isAlive() then
        return false
    elseif now - battle.since < settings.nukesAfter then
        return true
    end

    local spell = bestSpell(adventurer, nukes[adventurer:getMainJob()])
    return spell ~= nil and roles.anger(adventurer, target, battle.tank, tactics.spellDamage(adventurer, target, GetSpell(spell))) > settings.nukesBelow
end

-- Everything besides cures and damage. Healers keep what they need to cure. Returns whether it cast something.
local function supportParty(adventurer, mind, target, battle)
    local lasts = battle.hp / tactics.pace(battle)
    local spell, who = magic.chooseRemedy(adventurer, battle, mind.now)
    if spell then
        castOn(adventurer, mind, who, spell)
        return true
    end

    local flash = battle.tank and battle.tank:getID() == adventurer:getID() and magic.chooseFlash(adventurer)
    if flash then
        castOn(adventurer, mind, target, flash)
        return true
    end

    if
        adventurer:getMainJob() == xi.job.PLD or
        adventurer:getMPP() < settings.supportAbove
    then
        return false
    end

    spell = magic.chooseWeakening(adventurer, target, battle, lasts, mind.now)
    if spell then
        castOn(adventurer, mind, target, spell)
        return true
    end

    spell, who = magic.chooseSupport(adventurer, battle, lasts, mind.now)
    if spell then
        castOn(adventurer, mind, who, spell)
        return true
    end

    return false
end

local function attackWithMagic(adventurer, mind, target, battle)
    if arena.stopsMagic(target) then
        return
    end

    local aspir = magic.chooseAspir(adventurer, target)
    if aspir and mind.now >= (mind.nextCast or 0) then
        castOn(adventurer, mind, target, aspir)
        return
    end

    -- MP that is left when the fight ends was no use to anyone, so with plenty of it there is no long wait for a burst
    local isRace    = tactics.isRace(battle, roles.isHealer)
    local hasPlenty = adventurer:getMPP() > settings.nukesOftenAt
    if
        isRace or
        (not chains.isComing(target, battle, hasPlenty and settings.burstWait or nil) and not isHunted(adventurer, target) and not wouldPullIt(adventurer, target, battle, mind.now))
    then
        cast(adventurer, mind, target, nukes[adventurer:getMainJob()], (isRace or hasPlenty) and 6 or 12)
    end
end

-- A fighter that the monster came for stops until the one in front has it back. Returns whether it waits.
local function backsOff(adventurer, mind, target, battle)
    if
        not isHunted(adventurer, target) or
        not battle.tank or
        not battle.tank:isAlive() or
        battle.tank:getID() == adventurer:getID() or
        tactics.isRace(battle, roles.isHealer) or
        target:getHPP() < 10
    then
        return false
    end

    local isWeak = adventurer:getHPP() < settings.backOffBelow or adventurer:hasStatusEffect(xi.effect.MAX_HP_DOWN)
    if adventurer:isEngaged() and isWeak then
        AdventurerBody.disengage(adventurer:getID())
    end

    return true
end

-- Whether it keeps its distance. Two people alone can not do without the blows of either.
local function staysBack(adventurer, companion)
    return companion ~= nil and companion:getPartySize() >= 3 and roles.isBack[adventurer:getMainJob()] == true
end

local function fight(adventurer, mind, companion, target)
    local other = companion and arena.choose(adventurer, mind, companion, target) or target
    if other:getID() ~= target:getID() and adventurer:isEngaged() then
        AdventurerBody.attack(adventurer:getID(), other)
        return
    end

    target = other
    local battle = tactics.watch(adventurer, target, mind.now)
    chains.decide(adventurer, mind, companion, target, battle)
    if staysBack(adventurer, companion) then
        if raiseBarrier(adventurer, mind, battle) then
            return
        end

        keepAway(adventurer, mind, target, battle.tank)
        if staysDown(adventurer, mind, target, battle) then
            return
        end
    end

    -- This can not wait
    local isCasting = adventurer:getCurrentAction() == xi.action.category.MAGIC_CASTING
    local stun      = not isCasting and tactics.isBadCast(battle, target) and magic.chooseStun(adventurer, target)
    if stun then
        castOn(adventurer, mind, target, stun)
        return
    end

    if abilities.use(adventurer, mind, target, battle, battle.hp / tactics.pace(battle)) then
        return
    end

    local spell = not arena.stopsMagic(target) and chooseBurst(adventurer, mind, target, battle) or nil
    if cureSomeone(adventurer, mind, companion, battle) then
        return
    end

    chains.comment(adventurer, mind, companion, target)
    if spell then
        castOn(adventurer, mind, target, spell)
        mind.nextBurst = mind.nextCast
        return
    end

    if adventurer:isEngaged() then
        takePlace(adventurer, mind, target, battle.tank)
    end

    if backsOff(adventurer, mind, target, battle) then
        return
    end

    local skill = adventurer:isEngaged() and not arena.stopsWeapons(target) and chains.choose(adventurer, mind, companion, target, battle)
    if skill then
        battle.decidedAt = nil
        AdventurerBody.weaponSkill(adventurer:getID(), target, skill)
        return
    end

    if
        mind.now >= (mind.nextCast or 0) and
        supportParty(adventurer, mind, target, battle)
    then
        return
    end

    attackWithMagic(adventurer, mind, target, battle)
    if staysBack(adventurer, companion) then
        catchBreath(adventurer, mind, target, battle)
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
        if mind.borrowedAt and adventurer:getMainLvl() >= mind.borrowedAt + 5 then
            mind.borrowedAt = adventurer:getMainLvl()
            gear.borrow(adventurer)
            return true
        end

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
    if mind.bond and mind.notes.quest then
        AdventurerBody.remember(adventurer:getID(), mind.bond.player, 'open', mind.notes.quest.way.title)
    end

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
        helping.thank(adventurer, mind, companion, plan)
        return false
    elseif not plan.mine and companion:getItemCount(plan.item) >= plan.count then
        mind.notes.plan = nil
        bonds.add(mind, 5)
        company.remember(adventurer, companion, 'hunt', gear.itemName(plan.item))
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

-- A player can drop from a ledge that has no way down. Someone who does not get any closer just turns up next to them.
local function catchUp(adventurer, mind, companion)
    local away = adventurer:checkDistance(companion)
    if
        away < settings.leftBehind or
        away < (mind.leftBehindAt or math.huge) - 3
    then
        mind.leftBehindAt    = away >= settings.leftBehind and away or nil
        mind.leftBehindSince = mind.now
        return
    end

    if mind.now - mind.leftBehindSince > settings.catchUpAfter then
        mind.leftBehindAt = nil
        adventurer:setPos(companion:getXPos(), companion:getYPos(), companion:getZPos(), companion:getRotPos())
    end
end

-- Says hello and takes the job that the party needs. Looks again whenever someone comes or leaves. Returns whether it is busy.
local function settleIn(adventurer, mind, companion, target)
    local isNew = not mind.notes.greeted
    if isNew then
        mind.notes.greeted = true
        if not bonds.greet(adventurer, mind, companion) then
            say(adventurer, mind, 'Thanks for having me! Lead the way.', 'Lead on.')
        end
    elseif target or mind.partySize == companion:getPartySize() then
        return false
    end

    mind.partySize = companion:getPartySize()
    return changeJobIfUseful(adventurer, mind, companion) or isNew
end

local function joinFight(adventurer, mind, companion, target)
    if staysBack(adventurer, companion) then
        fight(adventurer, mind, companion, target)
        return
    end

    standUp(adventurer)
    local battle = tactics.watch(adventurer, target, mind.now)
    if
        not abilities.shouldHold(adventurer, target, battle, mind.now) and
        not backsOff(adventurer, mind, target, battle)
    then
        AdventurerBody.attack(adventurer:getID(), target)
    end
end

-- Protect and Shell before the next fight. Returns whether it cast one.
local function protectParty(adventurer, mind)
    if isResting(adventurer) or mind.now < (mind.nextCast or 0) then
        return false
    end

    local shield, who = magic.chooseShield(adventurer, tactics.near(adventurer))
    if shield then
        castOn(adventurer, mind, who, shield)
    end

    return shield ~= nil
end

-- A battlefield is a fight of its own, behind a door. Whoever is in the party when the player signs up for it may go in, but
-- has to be let in. Returns whether it waits at the door.
local function followInside(adventurer, mind, companion)
    local field = companion:getBattlefield()
    if not field then
        if adventurer:getBattlefield() then
            adventurer:leaveBattlefield(1)
        end

        mind.leftOutside = nil
        return false
    elseif adventurer:getBattlefield() then
        -- Everyone starts at the same place, but the player gets there a moment later
        if
            adventurer:checkDistance(companion) > settings.joinFightWithin and
            not companion:isInEvent()
        then
            adventurer:setPos(companion:getXPos(), companion:getYPos(), companion:getZPos(), companion:getRotPos())
        end

        return false
    elseif companion:isInEvent() then
        return true
    end

    if
        adventurer:hasStatusEffect(xi.effect.BATTLEFIELD) and
        not mind.leftOutside
    then
        standUp(adventurer)
        adventurer:enterBattlefield()
        if adventurer:getBattlefield() then
            adventurer:setPos(companion:getXPos(), companion:getYPos(), companion:getZPos(), companion:getRotPos())
            return true
        end
    end

    if not mind.leftOutside then
        mind.leftOutside = true
        talk.speak(mind, 'They do not let me in with you. Good luck! I will wait here.')
    end

    return true
end

local function travelTogether(adventurer, mind, companion)
    AdventurerBody.setErrand(adventurer:getID(), 'party')
    if followInside(adventurer, mind, companion) then
        return
    end

    if mind.travels then
        AdventurerBody.travelToZone(adventurer:getID(), 0)
    end

    local isBack = staysBack(adventurer, companion)
    local target = not adventurer:isEngaged() and arena.choose(adventurer, mind, companion, partyTarget(adventurer, companion)) or nil
    if not target or not isBack then
        mind.standsBack = nil
        AdventurerBody.follow(adventurer:getID(), companion:getID(), settings.followDistance)
    end

    if adventurer:isEngaged() and isBack then
        AdventurerBody.disengage(adventurer:getID())
        return
    elseif adventurer:isEngaged() then
        fight(adventurer, mind, companion, adventurer:getTarget())
        return
    end

    if not target then
        arena.lookAround(adventurer, mind)
        catchUp(adventurer, mind, companion)
    end

    bonds.together(adventurer, mind, companion)
    if settleIn(adventurer, mind, companion, target) then
        return
    end

    answerTreasure(adventurer, mind, companion)

    if target then
        joinFight(adventurer, mind, companion, target)
        return
    end

    if protectParty(adventurer, mind) then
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
        if
            not helping.askForHelp(adventurer, mind, companion) and
            not helping.suggestStory(mind, companion)
        then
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
    if mind.hasGroup and mind.bond then
        AdventurerBody.remember(adventurer:getID(), mind.bond.player, 'fell', travel.zoneName(mind.zone))
    end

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
        company.remember(adventurer, nil, 'found', gear.oneOf(wish.item))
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

    -- The party is over, and so is the job it took for that
    if mind.borrowedAt then
        mind.borrowedAt = nil
        mind.nextErrand = mind.now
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

        gear.giveBack(adventurer)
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

-- A new level is something to tell a friend
local function noteLevel(adventurer, mind)
    local level = adventurer:getJobLevel(mind.favouriteJob)
    if level > (mind.bestLevel or level) then
        company.remember(adventurer, nil, 'level', tostring(level))
    end

    mind.bestLevel = level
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

    noteLevel(adventurer, mind)
    ai.tick()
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
