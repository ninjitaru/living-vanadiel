-----------------------------------
-- What is best for the whole fight: how long until the monster is dead, and does everyone live that long?
-- It learns from what happens: how fast the monster and each member lose HP, how fast they get TP, and what each weapon
-- skill really did. Every choice is played through in a small forecast, and the one that ends the fight first wins, as long
-- as nobody falls before that.
-----------------------------------
require('scripts/globals/adventurers/roles')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.tactics = xi.adventurers.tactics or {}

local tactics = xi.adventurers.tactics
local roles   = xi.adventurers.roles

local window     = 15   -- Seconds to look back
local leastTime  = 4    -- Seconds before it trusts what it saw
local usualFight = 60   -- Seconds a fight takes, as long as nothing is known
local usualTp    = 15   -- TP a second, as long as nothing is known
local beatTime   = 3.5  -- Seconds from one weapon skill of a skillchain to the next
local burstAfter = 3    -- Seconds from a skillchain to the burst on it
local careful    = 0.8  -- Part of the expected damage to count on, because some of it misses
local idleTp     = 0.6  -- Part of a weapon skill that is lost when its TP comes on top of 1000
local badCast    = 4500 -- Milliseconds. Spells that take this long hurt.
local forgetTime = 60   -- Seconds after a fight

-- [monster id] = what is known about the fight against it
local fights = {}

-- [fighter id] = { mark, hits = { [weapon skill id] = { average, times } }, perPoint }
local learned = {}

-----------------------------------
-- Watching
-----------------------------------

local function rateOf(samples, now)
    while samples[1] and samples[1].at < now - window do
        table.remove(samples, 1)
    end

    local sum = 0
    for _, sample in ipairs(samples) do
        sum = sum + sample.amount
    end

    return sum
end

local function markOf(fighter)
    return string.format('%u %u %u', fighter:getEquipID(xi.slot.MAIN), fighter:getMainJob(), fighter:getMainLvl())
end

local function pointsOf(skill)
    return 20 + skill.skill
end

local function entryOf(fighter)
    local id    = fighter:getID()
    local mark  = markOf(fighter)
    local entry = learned[id]
    if not entry or entry.mark ~= mark then
        entry       = { mark = mark, hits = {} }
        learned[id] = entry
    end

    return entry
end

-- What a weapon skill really did
tactics.learn = function(fighter, skill, damage)
    if damage <= 0 then
        return
    end

    local entry = entryOf(fighter)
    local hit   = entry.hits[skill.id] or { average = damage, times = 0 }
    hit.times   = hit.times + 1
    hit.average = hit.average + (damage - hit.average) / math.min(hit.times, 5)

    local perPoint       = damage / pointsOf(skill)
    entry.hits[skill.id] = hit
    entry.perPoint       = entry.perPoint and entry.perPoint * 0.7 + perPoint * 0.3 or perPoint
end

local function listenTo(member)
    if member:getLocalVar('[Tactics]listens') == 1 then
        return
    end

    member:setLocalVar('[Tactics]listens', 1)
    member:addListener('WEAPONSKILL_USE', 'ADVENTURER_TACTICS', function(fighter, target, skill, tp, action, damage)
        for _, known in ipairs(SkillchainInfo.weaponSkills(fighter)) do
            if known.id == skill:getID() then
                tactics.learn(fighter, known, damage or 0)
            end
        end
    end)
end

-- Damage of a weapon skill: what it did before, or a guess from the weapon
tactics.weaponSkillDamage = function(fighter, skill)
    local entry = entryOf(fighter)
    local hit   = entry.hits[skill.id]
    if hit and hit.times >= 2 then
        return hit.average
    end

    return pointsOf(skill) * (entry.perPoint or (10 + fighter:getWeaponDmg() * 2.5) / 120)
end

-- Everyone can see what a monster starts to cast
local function listenToMonster(target)
    target:addListener('MAGIC_START', 'ADVENTURER_TACTICS', function(monster, victim, spell)
        local fight = fights[monster:getID()]
        if fight and spell then
            -- Once it has shown one that hits everyone, that is the one to wait for
            fight.casts     = true
            fight.hasArea   = fight.hasArea or spell:isAoE()
            fight.element   = spell:getSkillType() == xi.skill.ELEMENTAL_MAGIC and spell:getElement() or fight.element
            fight.isBadCast = spell:isAoE() or (not fight.hasArea and spell:getCastTime() >= badCast)
        end
    end)
end

-- Whether it is casting something that hurts a lot, which is worth stopping
tactics.isBadCast = function(fight, target)
    return fight.isBadCast == true and target:getCurrentAction() == xi.action.category.MAGIC_CASTING
end

local function membersOf(adventurer)
    local list = {}
    for _, member in pairs(adventurer:getParty()) do
        if member:isAlive() and member:getZoneID() == adventurer:getZoneID() then
            table.insert(list, member)
        end
    end

    return list
end

-- Everyone of the party who is here and alive
tactics.near = membersOf

-- Looks at the fight once a second, whoever asks first
tactics.watch = function(adventurer, target, now)
    local id    = target:getID()
    local fight = fights[id]
    if not fight or now - fight.seenAt > window then
        for key, old in pairs(fights) do
            if now - old.seenAt > forgetTime then
                fights[key] = nil
            end
        end

        fight      = { since = now, seenAt = now - 1, hp = target:getHP(), dealt = {}, members = {}, cures = {}, claims = {}, tries = {} }
        fights[id] = fight
        listenToMonster(target)
    end

    -- Never kept for later, because someone may leave in the meantime
    fight.list = membersOf(adventurer)
    fight.tank = roles.tankOf(fight.list)
    if fight.seenAt >= now then
        return fight
    end

    fight.seenAt = now
    table.insert(fight.dealt, { at = now, amount = math.max(0, fight.hp - target:getHP()) })
    fight.hp = target:getHP()
    for _, member in ipairs(fight.list) do
        listenTo(member)
        local known = fight.members[member:getID()]
        if not known then
            known = { hp = member:getHP(), tp = member:getTP(), lost = {}, gained = {}, healed = {} }
            fight.members[member:getID()] = known
        end

        table.insert(known.lost, { at = now, amount = math.max(0, known.hp - member:getHP()) })
        table.insert(known.healed, { at = now, amount = math.max(0, member:getHP() - known.hp) })
        table.insert(known.gained, { at = now, amount = math.max(0, member:getTP() - known.tp) })
        known.hp = member:getHP()
        known.tp = member:getTP()
    end

    return fight
end

local function timeOf(fight)
    return math.min(fight.seenAt - fight.since, window)
end

-- What is known about the fight against a monster, or nil
tactics.of = function(target)
    return fights[target:getID()]
end

-- HP a second that the monster loses
tactics.pace = function(fight)
    local seconds = timeOf(fight)
    local dealt   = rateOf(fight.dealt, fight.seenAt)
    if seconds < leastTime or dealt <= 0 then
        return fight.hp / usualFight
    end

    return dealt / seconds
end

-- Seconds until this member falls. With healing, what the healers did lately goes on.
tactics.timeToFall = function(fight, member, withHealing)
    local known   = fight.members[member:getID()]
    local seconds = math.max(timeOf(fight), leastTime)
    if not known then
        return math.huge
    end

    local lost = rateOf(known.lost, fight.seenAt)
    if withHealing then
        lost = lost - rateOf(known.healed, fight.seenAt)
    end

    return lost > 0 and member:getHP() / (lost / seconds) or math.huge
end

-- Seconds until the first of them falls
tactics.firstToFall = function(fight)
    local least = math.huge
    for _, member in ipairs(fight.list) do
        least = math.min(least, tactics.timeToFall(fight, member, true))
    end

    return least
end

-- TP a second
local function tpPace(fight, fighter)
    local known   = fight.members[fighter:getID()]
    local seconds = timeOf(fight)
    local gained  = known and rateOf(known.gained, fight.seenAt) or 0
    if seconds < leastTime or gained <= 0 then
        return usualTp
    end

    return gained / seconds
end

-- Seconds until someone can use a weapon skill. Never for those who keep their distance.
tactics.timeToTp = function(fight, fighter)
    if not fighter:isEngaged() then
        return math.huge
    end

    return math.max(0, 1000 - fighter:getTP()) / tpPace(fight, fighter)
end

-- Damage that is lost when someone who is ready waits so many seconds
tactics.costOfWaiting = function(fight, fighter, skill, seconds)
    local idle = math.max(0, seconds - tactics.timeToTp(fight, fighter))
    return idle * tpPace(fight, fighter) / 1000 * tactics.weaponSkillDamage(fighter, skill) * idleTp
end

-----------------------------------
-- The forecast
-----------------------------------

-- Seconds until the monster is dead. hits are { at, damage, extra }, where extra is the part that only this choice gives.
-- What remains after the last hit goes on at the usual pace. cost is damage that waiting for this takes away.
-- Hits after the first of them falls do not count, because that changes everything.
-- Also returns whether one of the hits kills it, and the damage they do before that time.
tactics.forecast = function(hp, pace, hits, before, cost)
    local done   = 0
    local extra  = -(cost or 0)
    local ending = 0
    local early  = 0
    for _, hit in ipairs(hits) do
        done = done + hit.damage * careful
        if hit.at <= before then
            early  = early + hit.damage * careful
            extra  = extra + hit.extra * careful
            ending = hit.at
        end

        if done >= hp then
            return hit.at, true, early
        end
    end

    return math.max(ending, (hp - extra) / math.max(pace, 0.01)), false, early
end

-- The weapon skills of a plan as hits. They start after wait seconds.
tactics.hitsOf = function(steps, wait)
    local hits = {}
    for index, step in ipairs(steps) do
        local at = wait + (index - 1) * beatTime
        table.insert(hits, { at = at, damage = step.damage + step.added, extra = step.added })
        if step.burst > 0 then
            table.insert(hits, { at = at + burstAfter, damage = step.burst, extra = step.burst })
        end
    end

    table.sort(hits, function(a, b)
        return a.at < b.at
    end)

    return hits
end

-- The choice that ends the fight first, and before someone falls if any does. When two end it at the same time, the one
-- that hurts it more until then. choices are { hits, cost, ... }. Each gets { ends, kills }.
tactics.pick = function(hp, pace, choices, falls)
    local best
    for _, choice in ipairs(choices) do
        local ends, kills, early = tactics.forecast(hp, pace, choice.hits, falls, choice.cost)
        choice.ends  = ends
        choice.kills = kills
        choice.early = early
        choice.safe  = ends < falls
        local isBetter
        if not best or choice.safe ~= best.safe then
            isBetter = not best or choice.safe
        elseif math.abs(ends - best.ends) > 0.01 then
            isBetter = ends < best.ends
        else
            isBetter = not choice.safe and early > best.early
        end

        if isBetter then
            best = choice
        end
    end

    return best
end

-----------------------------------
-- Magic
-----------------------------------

-- Damage of a spell on average. count is the link of the skillchain it bursts on, or nil without one.
tactics.spellDamage = function(caster, target, spell, count)
    local id  = spell:getID()
    local row = xi.spells.damage.pTable[id]
    if not row then
        return 0
    end

    local element = spell:getElement()
    local damage  = xi.spells.damage.calculateBaseDamage(caster, target, id, spell:getSpellGroup(), spell:getSkillType(), row[1]) *
        xi.spells.damage.calculateElementalStaffBonus(caster, element) *
        xi.spells.damage.calculateElementalAffinityBonus(caster, element) *
        xi.spells.damage.calculateMagicBonusDiff(caster, target, id, spell:getSkillType(), element, 0) *
        xi.combat.damage.calculateDamageAdjustment(target, false, true, false, false) *
        xi.combat.damage.magicalElementSDT(target, element)

    -- A burst is rarely resisted
    return count and damage * xi.spells.damage.getMagicBurstMultiplier(caster, target, element, count) or damage * 0.7
end

-----------------------------------
-- Healing
-----------------------------------

-- Seconds until the monster dies from what this one is about to do itself, or nil
tactics.finishesIn = function(fight, adventurer, now)
    local own = fight.finisher
    if own and own.who == adventurer:getID() and own.till >= now then
        return own.seconds
    end

    local choice = fight.choice
    if not choice or choice.at < now - 1 or not choice.kills then
        return nil
    end

    for _, step in ipairs(choice.steps or {}) do
        if step.who == adventurer:getID() then
            return choice.ends
        end
    end
end

-- MP decides long fights, so a cure that is mostly wasted needs a good reason
local function isInDanger(member, falls)
    return member:getHPP() < 30 or (falls < 7 and member:getHPP() < 65)
end

-- Who to cure now, and whether it is urgent, or nil. comfort is the percent of HP below which they like to help.
tactics.chooseCure = function(fight, adventurer, comfort, range, now)
    local finishes = tactics.finishesIn(fight, adventurer, now)
    local found
    local foundWhen
    for _, member in ipairs(fight.list) do
        local falls    = tactics.timeToFall(fight, member)
        local isUrgent = isInDanger(member, falls)
        local claim    = fight.cures[member:getID()]
        local isTaken  = claim and claim.who ~= adventurer:getID() and claim.till > now and member:getHPP() > 25

        -- Only a kill that comes well before they fall is worth more than a cure
        local canWait = finishes and finishes < falls * 0.7 and member:getHPP() > 15
        if
            member:isAlive() and
            (member:getHPP() < comfort or isUrgent) and
            not isTaken and
            not canWait and
            adventurer:checkDistance(member) < range and
            (not found or falls < foundWhen or (falls == foundWhen and member:getHPP() < found:getHPP()))
        then
            found     = member
            foundWhen = falls
        end
    end

    return found, found and isInDanger(found, foundWhen)
end

-- Whether every healer has less than some percentage of MP left
tactics.areHealersBelow = function(fight, healers, percent)
    for _, member in ipairs(fight.list) do
        if healers[member:getMainJob()] and member:getMPP() >= percent then
            return false
        end
    end

    return true
end

-- Whether nobody can cure any more. Then it is a race, and saving anything for later makes no sense.
tactics.isRace = function(fight, healers)
    return tactics.areHealersBelow(fight, healers, 10)
end

-- So that two healers do not cure the same one
tactics.claimCure = function(fight, adventurer, member, now, seconds)
    fight.cures[member:getID()] = { who = adventurer:getID(), till = now + seconds + 1 }
end

return tactics
