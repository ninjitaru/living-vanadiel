-----------------------------------
-- How adventurers work together on skillchains and magic bursts, and how they teach a player to.
-- They look for the order of weapon skills that does the most damage for everyone who is ready. Casters wait for the skillchain.
-----------------------------------
require('scripts/globals/skillchain_help')
require('scripts/globals/adventurers/spellbook')
require('scripts/globals/adventurers/tactics')
require('scripts/globals/adventurers/talk')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.chains = xi.adventurers.chains or {}

local chains    = xi.adventurers.chains
local help      = xi.skillchainHelp
local spellbook = xi.adventurers.spellbook
local tactics   = xi.adventurers.tactics
local talk      = xi.adventurers.talk

local patience     = 15   -- Seconds to wait for a player who is ready
local holdUntil    = 2900 -- TP. More than 3000 is wasted.
local waits        = { 0, 5, 15, 30, 45 } -- Seconds to wait for more partners. What is best depends on the fight.
local lastMoment   = 2.5  -- Seconds left when it closes in the player's place
local castReserve  = 0.8  -- Seconds to spare for a magic burst
local planTime     = 20   -- Seconds before it looks for a better order
local playerCloses = 1.1  -- The player gets the big number, unless someone else is stronger
local burstShare   = 1.5  -- Damage of a spell for the first guess, in weapon skills
local lessons      = 3    -- Times it explains something before it gets brief

local casters = set{ xi.job.BLM, xi.job.RDM, xi.job.SCH, xi.job.GEO }

-----------------------------------
-- What everyone can do
-----------------------------------

local known = {}

-- The weapon skills of someone. { all, linking, strongest }
chains.skillsOf = function(entity)
    local id    = entity:getID()
    local entry = known[id]
    local mark  = string.format('%u %u %u', entity:getEquipID(xi.slot.MAIN), entity:getMainJob(), entity:getMainLvl())
    if entry and entry.mark == mark and entry.till > GetSystemTime() then
        return entry
    end

    entry = { mark = mark, till = GetSystemTime() + 30, all = SkillchainInfo.weaponSkills(entity), linking = {} }
    for _, skill in ipairs(entry.all) do
        -- The ones that hit everything around wake up more than one monster
        if skill.chains and not skill.isAoE then
            table.insert(entry.linking, skill)
            if not entry.strongest or skill.skill >= entry.strongest.skill then
                entry.strongest = skill
            end
        end
    end

    entry.strongest = entry.strongest or entry.all[1]
    known[id]       = entry
    return entry
end

-- Everyone in the party who fights this monster
local function fightersOf(adventurer, target)
    local list = {}
    for _, member in pairs(adventurer:getParty()) do
        local foe = member:isAlive() and member:getZoneID() == adventurer:getZoneID() and member:isEngaged() and member:getTarget()
        if foe and foe:getID() == target:getID() then
            table.insert(list, member)
        end
    end

    table.sort(list, function(a, b)
        return a:getID() < b:getID()
    end)

    return list
end

-- Someone who can do magic bursts, or nil
local function casterIn(adventurer)
    for _, member in pairs(adventurer:getParty()) do
        if casters[member:getMainJob()] and member:isAlive() then
            return member
        end
    end
end

-----------------------------------
-- The best order
-----------------------------------

-- [skill id] = { [type] = { type, level } }. Type 0 and a pair of skills are for the first step.
local links = {}

local function linkOf(key, skillId, find)
    links[skillId]      = links[skillId] or {}
    local link          = links[skillId][key] or { find() }
    links[skillId][key] = link
    return link[1], link[2]
end

local function firstLink(openerId, skillId)
    return linkOf(1000 + openerId, skillId, function()
        return SkillchainInfo.combine(openerId, skillId)
    end)
end

local function nextLink(type, skillId)
    return linkOf(type, skillId, function()
        return SkillchainInfo.extend(type, skillId)
    end)
end

-- The player gets the big number, unless someone else is stronger
local function weightOf(fighter)
    return AdventurerBody.isAdventurer(fighter:getID()) and 1 or playerCloses
end

-- The order of weapon skills that does the most damage together, everyone once, and its score. A step is
-- { who, skill, type, level, count, damage, added, burst }: damage is the weapon skill, added the skillchain on top.
-- start tells what is open already: { type, count }, or { open = true, count = 0 } after a single weapon skill. Without it the
-- first step opens.
-- It looks at every order, but a skillchain of the same type with the same people left is only worked out once.
chains.plan = function(fighters, target, withCaster, start)
    local solved = {}
    local worths = {}

    -- Equipment makes the skillchains of some stronger than those of others
    local worn = {}
    for index, fighter in ipairs(fighters) do
        worn[index] = 1 + xi.chainBonus.skillchain(fighter) / 100
    end

    local function stepOf(index, skill, type, level, count)
        local key   = type * 10 + count
        worths[key] = worths[key] or
        {
            times = type > 0 and xi.combat.skillchain.getMultiplierOn(target, type, level, count) or 0,
            burst = type > 0 and withCaster and help.bursts(withCaster, target, type, count)[1].times * burstShare or 0,
        }

        local fighter = fighters[index]
        local damage  = tactics.weaponSkillDamage(fighter, skill)
        local times   = worths[key].times * worn[index]
        local step    =
        {
            who    = fighter:getID(),
            skill  = skill,
            type   = type,
            level  = level,
            count  = count,
            times  = times,
            damage = damage,
            added  = damage * times,
            burst  = damage * worths[key].burst,
        }

        return step, damage + step.added * weightOf(fighter) + step.burst
    end

    local function best(used, state)
        local key = string.format('%u %s %u', used, state.type or state.opener and string.format('after %u', state.opener) or 'open', state.count)
        if solved[key] then
            return solved[key]
        end

        local found = { score = 0 }
        for index, fighter in ipairs(fighters) do
            local bit1 = bit.lshift(1, index - 1)
            for _, skill in ipairs(bit.band(used, bit1) == 0 and chains.skillsOf(fighter).linking or {}) do
                local type, level
                if state.open then
                    type, level = SkillchainInfo.link(target, skill.id)
                elseif state.opener then
                    type, level = firstLink(state.opener, skill.id)
                else
                    type, level = nextLink(state.type, skill.id)
                end

                if type > 0 then
                    local count = math.min(state.count + 1, xi.combat.skillchain.maxLinks)
                    local after = best(bit.bor(used, bit1), { type = type, count = count })
                    local step, score = stepOf(index, skill, type, level, count)
                    if score + after.score > found.score then
                        found = { score = score + after.score, step = step, after = after }
                    end
                end
            end
        end

        solved[key] = found
        return found
    end

    local steps = {}
    local chosen
    if start then
        chosen = best(0, start)
    else
        chosen = { score = 0 }
        for index, fighter in ipairs(fighters) do
            for _, skill in ipairs(chains.skillsOf(fighter).linking) do
                local after = best(bit.lshift(1, index - 1), { opener = skill.id, count = 0 })
                local step, score = stepOf(index, skill, 0, 0, 0)
                if after.step and score + after.score > chosen.score then
                    chosen = { score = score + after.score, step = step, after = after }
                end
            end
        end
    end

    local score = chosen.score
    while chosen and chosen.step do
        table.insert(steps, chosen.step)
        chosen = chosen.after
    end

    return steps, score
end

-- Those who can use a weapon skill within so many seconds
local function readyWithin(fighters, fight, seconds)
    local list = {}
    for _, fighter in ipairs(fighters) do
        if tactics.timeToTp(fight, fighter) <= seconds then
            table.insert(list, fighter)
        end
    end

    return list
end

local function without(fighters, player)
    local list = {}
    for _, fighter in ipairs(fighters) do
        if not player or fighter:getID() ~= player:getID() then
            table.insert(list, fighter)
        end
    end

    return list
end

-- [monster and people] = { steps, till }. The whole party shares it.
local plans = {}

-- The best order for these people, which is good for a while
local function planFor(adventurer, mind, people, target)
    local now  = mind.now
    local mark = string.format('%u', target:getID())
    for _, fighter in ipairs(people) do
        mark = string.format('%s %u', mark, fighter:getID())
    end

    if not plans[mark] or plans[mark].till < now then
        for key, old in pairs(plans) do
            if old.till < now then
                plans[key] = nil
            end
        end

        plans[mark] = { till = now + planTime, steps = chains.plan(people, target, casterIn(adventurer)) }
    end

    return plans[mark].steps
end

local function byId(fighters, id)
    for _, fighter in ipairs(fighters) do
        if fighter:getID() == id then
            return fighter
        end
    end
end

-----------------------------------
-- Talking about it
-----------------------------------

-- How often it explained something. Returns whether it should again.
local function teaches(mind, what)
    local taught = mind.notes.taught or {}
    taught[what] = (taught[what] or 0) + 1

    mind.notes.taught = taught
    return taught[what] <= lessons
end

-- The opener says so. If the player is next, also what to do.
local function announceOpening(adventurer, mind, player, steps)
    local skill = help.pretty(steps[1].skill.name)
    local after = steps[2]
    if not player or not after or after.who ~= player:getID() then
        talk.call(adventurer, mind, string.format('%s!', skill))
        return
    end

    local bonus = after.times * 100
    local close = help.pretty(after.skill.name)
    if teaches(mind, 'close') then
        talk.call(adventurer, mind, string.format('%s! Count to three, then use %s. That makes %s, +%u%% of your damage.', skill, close, help.names[after.type], bonus))
    else
        talk.call(adventurer, mind, string.format('%s! Your turn: %s.', skill, close))
    end
end

local function askToOpen(adventurer, mind, player, steps)
    if player and steps[1].who == player:getID() and mind.asked ~= steps then
        mind.asked = steps
        talk.call(adventurer, mind, string.format('Open with %s and I go on with %s. That makes %s.', help.pretty(steps[1].skill.name), help.pretty(steps[2].skill.name), help.names[steps[2].type]))
    end
end

-- In the middle of a longer one. Only the one who went last says it, so it is said once.
local function tellNext(adventurer, mind, step)
    if mind.toldStep ~= step.count then
        mind.toldStep = step.count
        talk.call(adventurer, mind, string.format('Go on, %s! That makes %s, +%u%%.', help.pretty(step.skill.name), help.names[step.type], step.times * 100))
    end
end

local celebrated = {}

local function isCasterPlayer(player)
    return casters[player:getMainJob()] or casters[player:getSubJob()] or false
end

-- Once for each skillchain, by whoever sees it first
chains.comment = function(adventurer, mind, player, target)
    local window = player and SkillchainInfo.window(target)
    if not window or window.level == 0 then
        return
    end

    local key  = target:getID()
    local last = celebrated[key]
    if last and last.count == window.count and last.till > mind.now then
        return
    end

    celebrated[key] = { count = window.count, till = mind.now + 10 }
    if isCasterPlayer(player) and teaches(mind, 'burst') then
        local names = {}
        for _, burst in ipairs(help.bursts(player, target, window.type, window.count)) do
            table.insert(names, help.elements[burst.element])
        end

        talk.call(adventurer, mind, string.format('%s! Cast %s now, that is almost double damage.', help.names[window.type], table.concat(names, ' or ')))
    elseif teaches(mind, 'praise') then
        talk.call(adventurer, mind, string.format('%s! Nice.', help.names[window.type]))
    end
end

-----------------------------------
-- Choosing what to do
-----------------------------------

local function isSomeoneCasting(adventurer)
    for _, member in pairs(adventurer:getParty()) do
        if
            member:getID() ~= adventurer:getID() and
            casters[member:getMainJob()] and
            member:getCurrentAction() == xi.action.category.MAGIC_CASTING
        then
            return true
        end
    end

    return false
end

local function shareElement(one, other)
    for element = xi.element.FIRE, xi.element.DARK do
        local row = xi.data.element.skillchainElementTable[element]
        if row[one] > 0 and row[other] > 0 then
            return true
        end
    end

    return false
end

-- Seconds until everyone in a plan has the TP
local function waitOf(steps, fighters, fight)
    local longest = 0
    for _, step in ipairs(steps) do
        longest = math.max(longest, tactics.timeToTp(fight, byId(fighters, step.who)))
    end

    return longest
end

-- Everyone who is ready uses the best they have, right now. The player decides for themselves.
local function allAtOnce(fighters, fight, player)
    local hits = {}
    for _, fighter in ipairs(without(readyWithin(fighters, fight, 0), player)) do
        local strongest = chains.skillsOf(fighter).strongest
        if strongest then
            table.insert(hits, { at = 0, damage = tactics.weaponSkillDamage(fighter, strongest), extra = 0 })
        end
    end

    return #hits > 0 and { hits = hits } or nil
end

-- New skillchains: with those who are ready, or with more of them a bit later
local function openings(adventurer, mind, player, fighters, target, fight)
    local choices = {}
    local sizes   = {}
    local isFull  = false
    for _, fighter in ipairs(fighters) do
        isFull = isFull or (fighter:getTP() >= holdUntil and AdventurerBody.isAdventurer(fighter:getID()))
    end

    -- After a while they go on without a player who does something else
    local isReady    = player and player:getTP() >= 1000
    fight.readySince = isReady and (fight.readySince or mind.now) or nil
    if fight.readySince and mind.now - fight.readySince > patience then
        fighters = without(fighters, player)
    end

    for _, seconds in ipairs(isFull and { 0 } or waits) do
        local people = readyWithin(fighters, fight, seconds)
        if #people >= 2 and not sizes[#people] then
            sizes[#people] = true
            local steps    = planFor(adventurer, mind, people, target)
            if #steps >= 2 then
                local wait = waitOf(steps, fighters, fight)
                local cost = 0
                for _, step in ipairs(steps) do
                    cost = cost + tactics.costOfWaiting(fight, byId(fighters, step.who), step.skill, wait)
                end

                table.insert(choices, { steps = steps, cost = cost, hits = tactics.hitsOf(steps, wait) })
            end
        end
    end

    return choices
end

-- Ways to go on with the one that is open
local function continuations(adventurer, player, fighters, target, fight, open)
    local start = { type = open.type, count = open.count }
    if open.level == 0 then
        start = { open = true, count = 0 }
    end

    local choices = {}
    local people  = open.closesIn <= lastMoment and without(fighters, player) or fighters
    local sizes   = {}
    for _, seconds in ipairs({ 0, math.max(0, open.closesIn - 1) }) do
        local able = readyWithin(people, fight, seconds)
        if #able > 0 and not sizes[#able] then
            sizes[#able]   = true
            local steps    = chains.plan(able, target, casterIn(adventurer), start)
            local first    = steps[1] and tactics.timeToTp(fight, byId(fighters, steps[1].who)) or 0
            local hasBegun = #steps > 0
            if hasBegun and first < open.closesIn then
                table.insert(choices, { steps = steps, isOpen = true, hits = tactics.hitsOf(steps, math.max(open.readyIn, first)) })
            end
        end
    end

    return choices
end

-- What the party does now. Everyone gets the same answer, so they act together:
-- { steps } for a skillchain, with isOpen when it goes on, {} for everyone at once, or nil to wait.
chains.decide = function(adventurer, mind, player, target, fight)
    if fight.decidedAt == mind.now then
        return fight.choice
    end

    local fighters = fightersOf(adventurer, target)
    local open     = SkillchainInfo.window(target)
    local choices  = {}
    if open then
        choices = continuations(adventurer, player, fighters, target, fight, open)
    end

    -- Nothing links any more. Casters get a moment for their magic burst before something else takes its place.
    local isBurstTime = open and open.level > 0 and (isSomeoneCasting(adventurer) or (casterIn(adventurer) and open.closesIn > 5))
    if #choices == 0 and not isBurstTime then
        choices = openings(adventurer, mind, player, fighters, target, fight)
    end

    local atOnce = allAtOnce(fighters, fight, player)
    if atOnce then
        table.insert(choices, atOnce)
    end

    local choice   = tactics.pick(target:getHP(), tactics.pace(fight), choices, tactics.firstToFall(fight))
    fight.decidedAt = mind.now
    if choice and not choice.steps and isBurstTime and not choice.kills then
        choice = nil
    end

    if choice then
        choice.at = mind.now
    end

    fight.choice = choice
    return choice
end

-- The next step of an open one, or nil to wait. Anything that does not link would put an end to it.
local function continueChain(adventurer, mind, player, target, steps)
    local open = SkillchainInfo.window(target)
    local step = steps[1]
    if player and step.who == player:getID() then
        if mind.wentLast then
            tellNext(adventurer, mind, step)
        end

        return nil
    end

    if
        step.who ~= adventurer:getID() or
        adventurer:getTP() < 1000 or
        not open or
        open.readyIn > 0
    then
        return nil
    end

    -- Someone may be casting for a magic burst, which needs the element that is there now
    if
        open.level > 0 and
        open.closesIn > lastMoment and
        isSomeoneCasting(adventurer) and
        not shareElement(open.type, step.type)
    then
        return nil
    end

    return step.skill
end

-- Which weapon skill to use now: id, or nil to keep the TP
chains.choose = function(adventurer, mind, player, target, fight)
    if not SkillchainInfo.window(target) then
        mind.toldStep = nil
        mind.wentLast = nil
    end

    local choice    = chains.decide(adventurer, mind, player, target, fight)
    local strongest = chains.skillsOf(adventurer).strongest
    local isReady   = adventurer:getTP() >= 1000
    if not choice or not strongest then
        return nil
    elseif not choice.steps then
        return isReady and strongest.id or nil
    elseif choice.isOpen then
        local skill   = continueChain(adventurer, mind, player, target, choice.steps)
        mind.wentLast = skill ~= nil or mind.wentLast
        return skill and skill.id
    end

    local steps = choice.steps
    local me    = adventurer:getID()
    local isIn  = false
    local isOn  = true
    for _, step in ipairs(steps) do
        local member = GetPlayerByID(step.who)
        isIn         = isIn or step.who == me
        isOn         = isOn and member ~= nil and member:getTP() >= 1000
    end

    if not isIn then
        -- It would spoil what the others are about to do, but more TP than this is wasted
        return adventurer:getTP() >= holdUntil and strongest.id or nil
    elseif not isOn then
        return nil
    elseif steps[1].who ~= me then
        askToOpen(adventurer, mind, player, steps)
        return nil
    end

    announceOpening(adventurer, mind, player, steps)
    mind.wentLast = true
    return steps[1].skill.id
end

-- What the party asks a player to use right now, or nil
chains.playersTurn = function(player, target)
    local fight  = tactics.of(target)
    local choice = fight and fight.choice
    local step   = choice and choice.steps and choice.steps[1]
    if not step or step.who ~= player:getID() or player:getTP() < 1000 then
        return nil
    end

    local open = SkillchainInfo.window(target)
    if choice.isOpen then
        return open and open.readyIn <= 0 and step.skill.id or nil
    end

    for _, other in ipairs(choice.steps) do
        local member = GetPlayerByID(other.who)
        if not member or member:getTP() < 1000 then
            return nil
        end
    end

    return step.skill.id
end

-- The spell for a magic burst, or nil: it finishes in time and does the most, or is the cheapest that kills.
-- spells are { spell, level }.
chains.findBurst = function(adventurer, mind, target, spells, fight)
    local open = SkillchainInfo.window(target)
    if not open or open.level == 0 then
        return nil
    end

    local hp     = target:getHP()
    local choice = fight.choice
    local goesOn = choice and choice.isOpen and not choice.kills and #choice.steps > 0
    local best
    for _, spellId in ipairs(spells) do
        local spell   = GetSpell(spellId)
        local element = spell and spell:getElement() or 0
        if
            spell and
            element >= xi.element.FIRE and
            xi.data.element.skillchainElementTable[element][open.type] > 0 and
            spellbook.canCast(adventurer, spellId) and
            not adventurer:hasRecast(xi.recast.MAGIC, spellId) and
            spell:getCastTime() / 1000 + castReserve < open.closesIn
        then
            local cost   = spell:getMPCost()
            local damage = tactics.spellDamage(adventurer, target, spell, open.count)
            local kills  = damage * 0.8 >= hp
            local isBetter
            if not best or kills ~= best.kills then
                isBetter = not best or kills
            elseif kills then
                isBetter = cost < best.cost
            else
                isBetter = damage > best.damage
            end

            if isBetter then
                best = { spell = spellId, damage = damage, kills = kills, cost = cost, seconds = spell:getCastTime() / 1000 }
            end
        end
    end

    -- The next link gives more, so the last MP waits for it
    if
        not best or
        (goesOn and not best.kills and adventurer:getMP() < best.cost * 2)
    then
        return nil
    end

    if best.kills then
        fight.finisher = { who = adventurer:getID(), till = mind.now + 1, seconds = best.seconds }
    end

    return best.spell
end

-- Whether there is a skillchain to come before the fight is over. Casters keep their MP for it, because a burst does twice
-- as much with the same MP. within is how many seconds they would wait for it, or nil for as long as it takes.
chains.isComing = function(target, fight, within)
    local open = SkillchainInfo.window(target)
    if open then
        return open.level == 0
    end

    local choice = fight.choice
    return choice ~= nil and
        choice.steps ~= nil and
        choice.hits[2].at < math.min(fight.hp / tactics.pace(fight), within or math.huge)
end

-----------------------------------
-- When a player asks
-----------------------------------

chains.explain = function(adventurer, mind, player, tell)
    talk.speak(mind, 'Two weapon skills in a row make a skillchain. Leave three seconds after the first, and use the second within ten. The second one decides the damage, so the strongest of us closes.', tell)

    local foe   = player:isEngaged() and player:getTarget() or player
    local steps = chains.plan({ adventurer, player }, foe, false)
    local last  = steps[2]
    if last then
        local isMine = steps[1].who == adventurer:getID()
        local first  = string.format(isMine and 'I open with %s, you close with %s' or 'You open with %s, I close with %s', help.pretty(steps[1].skill.name), help.pretty(last.skill.name))
        talk.speak(mind, string.format('For us: %s. That makes %s and adds %u%% of the last hit.', first, help.names[last.type], xi.combat.skillchain.getMultiplier(last.level, 1) * 100), tell)
        talk.speak(mind, 'With more of us it can go on. Every step adds more. The most is a second Light or Darkness on the fifth skillchain, after six weapon skills. Nothing links after that one.', tell)
    else
        talk.speak(mind, 'With the weapon skills we have now, the two of us can not make one yet. Raise your weapon skill, or try another weapon.', tell)
    end

    talk.speak(mind, string.format('Good weapons make it stronger. Mine adds %u%%, yours %u%%. The best there is adds %u%%. Type !chains to see what you wear.', xi.chainBonus.skillchain(adventurer), xi.chainBonus.skillchain(player), xi.chainBonus.most), tell)
    talk.speak(mind, 'After a skillchain, a spell of its element nearly doubles in damage. That is a magic burst. Wait until you see the skillchain, then cast right away. It has to finish within nine seconds.', tell)
    if last then
        local names = {}
        for _, burst in ipairs(help.bursts(player, foe, last.type, 1)) do
            table.insert(names, help.elements[burst.element])
        end

        talk.speak(mind, string.format('On %s, cast %s. Use !chains to choose how you see all this.', help.names[last.type], table.concat(names, ' or ')), tell)
    end
end

return chains
