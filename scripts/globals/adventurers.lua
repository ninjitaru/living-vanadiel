-----------------------------------
-- The adventurers' brain. The server calls onThink about once a second for each one that is online.
-- AdventurerBody sends what a game client would, so the usual rules decide whether it works.
-- See docs/living-adventurers/design.md
-----------------------------------
require('scripts/globals/adventurers/abilities')
require('scripts/globals/adventurers/advice')
require('scripts/globals/adventurers/knowledge')
require('scripts/globals/adventurers/ai')
require('scripts/globals/adventurers/arena')
require('scripts/globals/adventurers/bonds')
require('scripts/globals/adventurers/chains')
require('scripts/globals/adventurers/chatter')
require('scripts/globals/adventurers/company')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/escha')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/growth')
require('scripts/globals/adventurers/heirlooms')
require('scripts/globals/adventurers/helping')
require('scripts/globals/adventurers/magic')
require('scripts/globals/adventurers/people')
require('scripts/globals/adventurers/plays')
require('scripts/globals/adventurers/roles')
require('scripts/globals/adventurers/spellbook')
require('scripts/globals/adventurers/style')
require('scripts/globals/adventurers/supplies')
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
local growth    = xi.adventurers.growth
local helping   = xi.adventurers.helping
local magic     = xi.adventurers.magic
local plays     = xi.adventurers.plays
local roles     = xi.adventurers.roles
local spellbook = xi.adventurers.spellbook
local style     = xi.adventurers.style
local supplies  = xi.adventurers.supplies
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
    detour           = 6,   -- Yalms that a better place in a fight may be further on foot than it looks
    walkOver         = 6,   -- Seconds to walk over to someone before a song or a roll
    comfortAtWait    = 92,  -- Percent of HP that healers give everyone before something that hits all
    growEvery        = 300, -- Seconds before they spend merit and job points again
    talkRange        = 5,   -- Yalms to a shopkeeper or someone to trade with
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

local spell = xi.magic.spell

-- Best first. Who can cast what is up to the server's spell data, see spellbook.lua.
local cures =
{
    spell.CURE_VI,
    spell.CURE_V,
    spell.CURE_IV,
    spell.CURE_III,
    spell.CURE_II,
    spell.CURE,
}

-- On everyone around someone
local partyCures =
{
    spell.CURAGA_V,
    spell.CURAGA_IV,
    spell.CURAGA_III,
    spell.CURAGA_II,
    spell.CURAGA,
}

local nukes =
{
    spell.THUNDER_V,
    spell.BLIZZARD_V,
    spell.FIRE_V,
    spell.AERO_V,
    spell.WATER_V,
    spell.STONE_V,
    spell.THUNDER_IV,
    spell.BLIZZARD_IV,
    spell.FIRE_IV,
    spell.AERO_IV,
    spell.WATER_IV,
    spell.STONE_IV,
    spell.THUNDER_III,
    spell.BLIZZARD_III,
    spell.FIRE_III,
    spell.AERO_III,
    spell.WATER_III,
    spell.STONE_III,
    spell.THUNDER_II,
    spell.BLIZZARD_II,
    spell.FIRE_II,
    spell.AERO_II,
    spell.WATER_II,
    spell.STONE_II,
    spell.THUNDER,
    spell.BLIZZARD,
    spell.FIRE,
    spell.AERO,
    spell.WATER,
    spell.STONE,
}

-- What a white mage adds to a skillchain when everyone is well
local holySpells = { spell.BANISH_III, spell.HOLY_II, spell.HOLY, spell.BANISH_II, spell.BANISH }

local function burstSpellsOf(adventurer)
    local job = adventurer:getMainJob()
    if job == xi.job.WHM then
        return holySpells
    end

    return (roles.isNuker[job] or job == xi.job.RDM) and nukes or nil
end

-----------------------------------
-- Getting ready
-----------------------------------

local function prepare(adventurer, mind)
    local job   = adventurer:getMainJob()
    local level = adventurer:getMainLvl()

    -- It stays as it is in the middle of a fight
    local support = roles.chooseSupport(adventurer, adventurer:getParty())
    if
        mind.readyJob == job and
        mind.readyLevel == level and
        (mind.readySupport == support or adventurer:isEngaged())
    then
        return
    end

    if mind.readyJob ~= job then
        for _, itemId in ipairs(raceGear[adventurer:getRace()] or {}) do
            supplies.wear(adventurer, itemId)
        end

        supplies.firstGear(adventurer)
    end

    roles.supportJob(adventurer, support)
    gear.wearBest(adventurer)
    supplies.check(adventurer)
    for _, list in ipairs({ cures, partyCures, nukes, holySpells }) do
        spellbook.learn(adventurer, list)
    end

    magic.learn(adventurer)
    plays.learn(adventurer)
    travel.learn(adventurer)
    crafting.learnRanks(adventurer)

    style.dress(adventurer, mind)
    mind.readyJob     = job
    mind.readyLevel   = level
    mind.readySupport = support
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
        for other = xi.job.WAR, xi.job.RUN do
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

    for job = xi.job.WAR, xi.job.RUN do
        local score = 0
        local level = levelIn(adventurer, job, companion)
        local fit   = roles.fit(job, role, level)

        local isOpen = roles.isOpen(job, math.max(level, adventurer:getMainLvl()), mind)
        if job ~= current and not isOpen then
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
            if fit > 0 then
                score = score + 40 + fit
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

    AdventurerBody.changeJob(adventurer:getID(), job, 0)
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
        supplies.check(adventurer)
        mind.borrowedAt = level
        say(adventurer, mind, 'We could use a different job here. Give me a second... there we go!', 'Changed jobs. Ready.')
    end

    return true
end

-----------------------------------
-- Fighting
-----------------------------------

-- For a moment after a spell the server refuses everything else, and a try in that time is lost
local function isLocked(adventurer, mind)
    if adventurer:getCurrentAction() == xi.action.category.MAGIC_CASTING then
        mind.isCasting = true
        return true
    elseif mind.isCasting then
        mind.isCasting  = false
        mind.lockedTill = mind.now + settings.afterCast
    end

    return mind.now < (mind.lockedTill or 0)
end

local function cast(adventurer, mind, target, spells, wait)
    local isReady = mind.now >= (mind.nextCast or 0) and not isLocked(adventurer, mind)
    local found   = isReady and spellbook.ready(adventurer, spells, true)
    if not found then
        return false
    end

    AdventurerBody.cast(adventurer:getID(), target, found)
    mind.nextCast = mind.now + wait
    return true
end

-- HP that a cure gives back, about
local cureSizes =
{
    [spell.CURE    ] = 30,
    [spell.CURE_II ] = 90,
    [spell.CURE_III] = 190,
    [spell.CURE_IV ] = 400,
    [spell.CURE_V  ] = 650,
    [spell.CURE_VI ] = 900,
}

-- The strongest in an emergency. Otherwise one that is not mostly wasted.
local function cure(adventurer, mind, member, isUrgent)
    local missing = member:getMaxHP() - member:getHP()
    local fitting = {}
    for _, spellId in ipairs(cures) do
        if isUrgent or cureSizes[spellId] <= missing * 1.1 then
            table.insert(fitting, spellId)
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

-- Healers always. Others who can cure step in once those have little MP left, or when there are none.
local function isHealing(adventurer, battle)
    return roles.isHealer[adventurer:getMainJob()] == true or
        not battle or
        tactics.areHealersBelow(battle, roles.isHealer, settings.reserveBelow)
end

-- Cures whoever is worst off. Kind ones step in earlier. In a fight it depends on how that goes.
local function cureSomeone(adventurer, mind, companion, battle, wanted)
    if adventurer:getMP() == 0 or not spellbook.ready(adventurer, cures, true) then
        return false
    elseif adventurer:getMainJob() == xi.job.PLD then
        return cureAsTank(adventurer, mind, battle)
    elseif not isHealing(adventurer, battle) then
        return false
    elseif battle and cureEveryone(adventurer, mind, battle) then
        return true
    end

    local comfort = wanted or 45 + mind.kindness * 0.3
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
    local spells = burstSpellsOf(adventurer)
    if not spells or mind.now < (mind.nextBurst or 0) then
        return nil
    end

    local found   = chains.findBurst(adventurer, mind, target, spells, battle)
    local isSaver = roles.isHealer[adventurer:getMainJob()] and adventurer:getMPP() < settings.healerReserve
    local isLast  = battle.finisher and battle.finisher.who == adventurer:getID() and battle.finisher.till > mind.now
    return (isLast or not isSaver) and found or nil
end

local function isResting(adventurer)
    return adventurer:getAnimation() == xi.animation.HEALING
end

local function standUp(adventurer)
    if isResting(adventurer) then
        AdventurerBody.rest(adventurer:getID(), false)
    end
end

local function castOn(adventurer, mind, target, spellId)
    AdventurerBody.cast(adventurer:getID(), target, spellId)
    mind.nextCast = mind.now + GetSpell(spellId):getCastTime() / 1000 + settings.afterCast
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

-- Whether it can walk there without a long way around
local function isCloseBy(adventurer, spot)
    local walk = AdventurerBody.walkLength(adventurer:getID(), spot.x, spot.y, spot.z)
    if walk < 0 then
        -- Nothing is known from a place that is not on the map for walking, and there it should not stay
        return not adventurer:getZone():isNavigablePoint({ x = adventurer:getXPos(), y = adventurer:getYPos(), z = adventurer:getZPos() })
    end

    return walk < adventurer:checkDistance(spot) * 1.5 + settings.detour
end

-- A breath hits everyone in front of the monster, so only the one it attacks stays there. The other fighters go behind it.
-- Whoever shoots also needs to see it. Hitting works from behind a rock, shooting does not.
local function lacksView(adventurer, target)
    return supplies.canShoot(adventurer) and not adventurer:canSee(target)
end

local function isWellPlaced(adventurer, target, prey, tank)
    if lacksView(adventurer, target) then
        return false
    end

    return not tank or
        prey:getID() == adventurer:getID() or
        tank:getID() == adventurer:getID() or
        turnFromFront(target, adventurer:getXPos(), adventurer:getZPos()) > settings.frontAngle
end

local function takePlace(adventurer, mind, target, tank)
    local prey = target:getTarget()
    if
        mind.now < (mind.nextPlace or 0) or
        not prey or
        isWellPlaced(adventurer, target, prey, tank)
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
        if zone:isNavigablePoint(spot) and isCloseBy(adventurer, spot) then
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
                zone:isNavigablePoint(spot) and
                isCloseBy(adventurer, spot)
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

    local barrier = magic.chooseBarrier(adventurer, battle, mind.now)
    if not barrier then
        return false
    end

    standUp(adventurer)
    if adventurer:checkDistance(battle.tank) < 7 then
        castOn(adventurer, mind, adventurer, barrier)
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
        plays.canCalm(adventurer, { target = target, fight = battle }) or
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

    local found = spellbook.ready(adventurer, nukes, true)
    return found ~= nil and roles.anger(adventurer, target, battle.tank, tactics.spellDamage(adventurer, target, GetSpell(found))) > settings.nukesBelow
end

-- Everything besides cures and damage. Healers keep what they need to cure. Returns whether it cast something.
local function supportParty(adventurer, mind, target, battle)
    local lasts = battle.hp / tactics.pace(battle)
    local found, who = magic.chooseRemedy(adventurer, battle, mind.now)
    if found then
        castOn(adventurer, mind, who, found)
        return true
    end

    local flash = battle.tank and battle.tank:getID() == adventurer:getID() and magic.chooseFlash(adventurer)
    if flash then
        castOn(adventurer, mind, target, flash)
        return true
    end

    local own = magic.chooseOwn(adventurer, battle, lasts, isHunted(adventurer, target))
    if own then
        castOn(adventurer, mind, adventurer, own)
        return true
    end

    if
        adventurer:getMainJob() == xi.job.PLD or
        adventurer:getMPP() < settings.supportAbove
    then
        return false
    end

    found = magic.chooseWeakening(adventurer, target, battle, lasts, mind.now)
    if found then
        castOn(adventurer, mind, target, found)
        return true
    end

    found, who = magic.chooseSupport(adventurer, battle, lasts, mind.now)
    if found then
        castOn(adventurer, mind, who, found)
        return true
    end

    return false
end

-- A healer among several, with MP to spare
local function isSpare(adventurer, battle)
    if adventurer:getMPP() < settings.nukesOftenAt then
        return false
    end

    for _, member in ipairs(battle.list) do
        local isHealer = roles.isHealer[member:getMainJob()]
        if isHealer and member:getID() ~= adventurer:getID() then
            return true
        end
    end

    return false
end

local function attackWithMagic(adventurer, mind, target, battle)
    local job = adventurer:getMainJob()
    if arena.stopsMagic(target) or arena.savesMagic(target) then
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
    local isNeeded = roles.isHealer[job] and not isRace and not isSpare(adventurer, battle)
    if isNeeded or not roles.isNuker[job] then
        return
    end

    if
        isRace or
        (not chains.isComing(target, battle, hasPlenty and settings.burstWait or nil) and not isHunted(adventurer, target) and not wouldPullIt(adventurer, target, battle, mind.now))
    then
        cast(adventurer, mind, target, nukes, (isRace or hasPlenty) and 6 or 12)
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

-- Stops hitting it until everyone is ready for what comes
local function holdBack(adventurer, mind, target, battle)
    if adventurer:isEngaged() then
        AdventurerBody.disengage(adventurer:getID())
    end

    if
        battle.tank and
        battle.tank:getID() == adventurer:getID() and
        mind.now > (mind.warnedTill or 0)
    then
        mind.warnedTill = mind.now + 30
        talk.speak(mind, 'Hold on, stop hitting it! It is about to hurt all of us. Let us heal first.')
    end
end

-- Whether it keeps its distance. Two people alone can not do without the blows of either.
local function staysBack(adventurer, companion)
    return companion ~= nil and companion:getPartySize() >= 3 and roles.isBack[adventurer:getMainJob()] == true
end

-- Does what its job is for besides cures and damage: songs, rolls, runes, dances, shadows. Returns whether it is busy with it.
local function play(adventurer, mind, state)
    local found = plays.choose(adventurer, mind, state)
    if not found or (found.spell and mind.now < (mind.nextCast or 0)) then
        return false
    end

    standUp(adventurer)
    if plays.reaches(adventurer, found) then
        mind.goingSince = nil
    else
        -- Something may be in the way, so after a while it has to do from here
        mind.goingSince = mind.goingSince or mind.now
        if mind.now - mind.goingSince < settings.walkOver then
            local go        = adventurer:isEngaged() and AdventurerBody.fightFrom or AdventurerBody.travel
            mind.standsBack = false
            go(adventurer:getID(), found.near:getXPos(), found.near:getYPos(), found.near:getZPos())
            return true
        end

        mind.goingSince = nil
    end

    plays.note(adventurer, mind, state, found)
    if found.spell then
        castOn(adventurer, mind, found.target, found.spell)
    elseif found.shoots then
        AdventurerBody.shoot(adventurer:getID(), found.target)
    else
        AdventurerBody.ability(adventurer:getID(), found.target, found.ability)
    end

    return true
end

local function useAbilities(adventurer, mind, target, battle)
    local isWaiting = isLocked(adventurer, mind)
    if not abilities.isFree(adventurer) then
        return false
    end

    -- Whoever has something to do right after a spell waits for it, or the next spell would always come first
    local state = abilities.stateOf(adventurer, target, battle, battle.hp / tactics.pace(battle), mind.now)
    if isWaiting then
        local found = plays.choose(adventurer, mind, state)
        return found ~= nil and (not found.spell or mind.now >= (mind.nextCast or 0))
    end

    return abilities.use(adventurer, state) or play(adventurer, mind, state)
end

-- Whether the player can fight it from where they stand, and this one can not
local function isCutOff(adventurer, companion, target, reach)
    if companion:checkDistance(target) > reach then
        return false
    end

    return adventurer:checkDistance(target) > reach or
        (lacksView(adventurer, target) and companion:canSee(target))
end

-- The same in a fight, for someone who has no way to a monster that the player stands next to
local function getToFight(adventurer, mind, companion, target)
    local away  = adventurer:checkDistance(target)
    local reach = target:getMeleeRange(adventurer) + 1
    local last  = mind.apart
    if
        not companion or
        not isCutOff(adventurer, companion, target, reach) or
        not last or
        mind.now - last.seen > 3 or
        away < last.away - 3
    then
        mind.apart = { since = mind.now, seen = mind.now, away = away }
        return
    end

    last.seen = mind.now
    if mind.now - last.since > settings.catchUpAfter then
        mind.apart = nil
        adventurer:setPos(companion:getXPos(), companion:getYPos(), companion:getZPos(), companion:getRotPos())
    end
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

    if useAbilities(adventurer, mind, target, battle) then
        return
    end

    local waits = arena.shouldWait(target, battle, mind.now, not tactics.isRace(battle, roles.isHealer))
    local burst = not waits and not arena.stopsMagic(target) and not arena.savesMagic(target) and chooseBurst(adventurer, mind, target, battle) or nil
    local comfort = waits and settings.comfortAtWait or nil
    if cureSomeone(adventurer, mind, companion, battle, comfort) then
        return
    end

    if waits then
        holdBack(adventurer, mind, target, battle)
        return
    end

    chains.comment(adventurer, mind, companion, target)
    if burst then
        castOn(adventurer, mind, target, burst)
        mind.nextBurst = mind.nextCast
        return
    end

    if adventurer:isEngaged() then
        takePlace(adventurer, mind, target, battle.tank)
        getToFight(adventurer, mind, companion, target)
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

    return AdventurerBody.findAttackers(adventurer:getID(), settings.joinFightWithin)[1]
end

-- Returns whether it is busy resting. Brave ones get up and carry on sooner.
local function rest(adventurer, mind)
    -- Even the brave rest first while they are new, or after they lost
    local limit = 75 - mind.courage * 0.35
    if adventurer:getMainLvl() < 10 or mind.losses then
        limit = 75
    end

    local tired = adventurer:getHPP() < limit
    if roles.usesMagic[adventurer:getMainJob()] then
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

-- Whether someone has what they agreed to get
local function hasPlanned(someone, plan, count)
    return count >= plan.count and (not plan.points or someone:getCurrency('domain_points') >= plan.points)
end

-- The monster they agreed on, or the closest of the strong ones in Escha that will do. All of them give points.
local function findPlanned(adventurer, plan, count)
    local best
    local bestAway = math.huge
    local names    = { [plan.name] = true }
    if plan.hunt then
        names = count < plan.count and gear.hunted(plan.item) or xi.eschaHunts.monsters
    end

    for name in pairs(names) do
        local prey = AdventurerBody.findPrey(adventurer:getID(), settings.searchRange, xi.mobDifficulty.TOO_WEAK, xi.mobDifficulty.INCREDIBLY_TOUGH, 0, 0, name)
        local away = prey and adventurer:checkDistance(prey) or math.huge
        if away < bestAway then
            best     = prey
            bestAway = away
        end
    end

    return best
end

-- Looks for the monster they agreed on. Returns whether it leads the way.
local function leadToPrey(adventurer, mind, companion)
    local plan = mind.notes.plan
    if not plan then
        return false
    end

    local count = plan.mine and gear.spare(adventurer, plan.item) or companion:getItemCount(plan.item)
    local isMet = hasPlanned(plan.mine and adventurer or companion, plan, count)
    if isMet and plan.mine then
        mind.notes.plan = nil
        helping.thank(adventurer, mind, companion, plan)
        return false
    elseif isMet then
        mind.notes.plan = nil
        bonds.add(mind, 5)
        company.remember(adventurer, companion, 'hunt', gear.itemName(plan.item))
        talk.speak(mind, plan.count > 0 and string.format('There it is, your %s! That was worth it.', gear.itemName(plan.item)) or 'That is enough Domain Points. Zurim in Norg takes them.')
        return false
    end

    if mind.zone ~= plan.zone then
        return false
    end

    local id   = adventurer:getID()
    local prey = findPlanned(adventurer, plan, count)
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
        arena.prepare(adventurer, companion)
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

    local attacker = AdventurerBody.findAttackers(adventurer:getID(), settings.joinFightWithin)[1]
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
    if mind.travels or xi.adventurers.escha.leave(adventurer) then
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
        xi.adventurers.heirlooms.settle(adventurer, mind)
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
    if mind.now > (mind.growAt or 0) and not adventurer:isEngaged() then
        mind.growAt = mind.now + settings.growEvery
        growth.grow(adventurer, settings.growEvery / 3600)
    end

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
