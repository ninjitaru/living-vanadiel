-----------------------------------
-- How adventurers work together on skillchains and magic bursts, and how they teach a player to.
-- They look for the order of weapon skills that does the most damage for everyone who is ready. Casters wait for the skillchain.
-----------------------------------
require('scripts/globals/skillchain_help')
require('scripts/globals/adventurers/talk')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.chains = xi.adventurers.chains or {}

local chains = xi.adventurers.chains
local help   = xi.skillchainHelp
local talk   = xi.adventurers.talk

local holdTime     = 15   -- Seconds to keep TP for a partner
local holdUntil    = 2900 -- TP. More than 3000 is wasted.
local almostReady  = 500  -- TP of a partner worth waiting for
local leastHealth  = 15   -- Percent of a monster that will not live through a skillchain
local lastMoment   = 2.5  -- Seconds left when it closes in the player's place
local castReserve  = 0.8  -- Seconds to spare for a magic burst
local planTime     = 20   -- Seconds before it looks for a better order
local playerCloses = 1.3  -- The player gets the big number, unless someone else is much stronger
local burstWeight  = 12   -- Points a magic burst is worth when there is a caster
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

local function hasCaster(adventurer)
    for _, member in pairs(adventurer:getParty()) do
        if casters[member:getMainJob()] and member:isAlive() then
            return true
        end
    end

    return false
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

-- The last weapon skill decides the damage, and the player gets the big number unless someone else is much stronger
local function strengthOf(fighter, skill)
    return (20 + skill.skill) * (AdventurerBody.isAdventurer(fighter:getID()) and 1 or playerCloses)
end

-- The order of weapon skills that does the most damage together, everyone once: { { who, skill, type, level, count } }, score.
-- start tells what is open already: { type, count }, or { open = true, count = 0 } after a single weapon skill. Without it the
-- first step opens.
-- It looks at every order, but a skillchain of the same type with the same people left is only worked out once.
chains.plan = function(fighters, target, withCaster, start)
    local solved = {}
    local worths = {}

    local function worth(fighter, skill, type, level, count)
        local key   = type * 10 + count
        worths[key] = worths[key] or
        {
            times = xi.combat.skillchain.getMultiplierOn(target, type, level, count),
            burst = withCaster and burstWeight * help.bursts(fighter, target, type, count)[1].times or 0,
        }

        return strengthOf(fighter, skill) * worths[key].times + worths[key].burst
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
                    local score = worth(fighter, skill, type, level, count) + after.score
                    if score > found.score then
                        found = { score = score, step = { who = fighter:getID(), skill = skill, type = type, level = level, count = count }, after = after }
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
                if after.score > chosen.score then
                    chosen = { score = after.score, step = { who = fighter:getID(), skill = skill, type = 0, level = 0, count = 0 }, after = after }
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

local function withTp(fighters, least)
    local list = {}
    for _, fighter in ipairs(fighters) do
        if fighter:getTP() >= least then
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

        plans[mark] = { till = now + planTime, steps = chains.plan(people, target, hasCaster(adventurer)) }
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

    local bonus = xi.combat.skillchain.getMultiplier(after.level, after.count) * 100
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
        talk.call(adventurer, mind, string.format('Go on, %s! That makes %s, +%u%%.', help.pretty(step.skill.name), help.names[step.type], xi.combat.skillchain.getMultiplier(step.level, step.count) * 100))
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

-- While something is open. Anything that does not link would put an end to it.
local function continueChain(adventurer, mind, player, fighters, target, window)
    local me    = adventurer:getID()
    local ready = withTp(fighters, 1000)
    local start = { type = window.type, count = window.count }
    if window.level == 0 then
        start = { open = true, count = 0 }
    end

    local steps = chains.plan(ready, target, hasCaster(adventurer), start)
    local step  = steps[1]
    if step and player and step.who == player:getID() then
        if mind.wentLast then
            tellNext(adventurer, mind, step)
        end

        -- Leave it to the player for as long as there is time
        if window.closesIn > lastMoment then
            return nil
        end

        local others = {}
        for _, fighter in ipairs(ready) do
            if fighter:getID() ~= player:getID() then
                table.insert(others, fighter)
            end
        end

        step = chains.plan(others, target, hasCaster(adventurer), start)[1]
    end

    if not step or step.who ~= me or window.readyIn > 0 then
        return nil
    end

    -- Someone may be casting for a magic burst, which needs the element that is there now
    if
        window.level > 0 and
        window.closesIn > lastMoment and
        isSomeoneCasting(adventurer) and
        not shareElement(window.type, step.type)
    then
        return nil
    end

    return step.skill
end

-- Which weapon skill to use now: id, or nil to keep the TP
chains.choose = function(adventurer, mind, player, target)
    local tp     = adventurer:getTP()
    local window = SkillchainInfo.window(target)
    if not window then
        mind.toldStep = nil
        mind.wentLast = nil
    end

    if tp < 1000 then
        mind.holdsSince = nil
        if window and window.level > 0 and player and mind.wentLast then
            continueChain(adventurer, mind, player, fightersOf(adventurer, target), target, window)
        end

        return nil
    end

    local strongest = chains.skillsOf(adventurer).strongest
    local fighters  = fightersOf(adventurer, target)
    if not strongest then
        return nil
    elseif #fighters < 2 then
        return strongest.id
    end

    if window then
        local skill   = continueChain(adventurer, mind, player, fighters, target, window)
        mind.wentLast = skill ~= nil or mind.wentLast
        return skill and skill.id
    end

    mind.holdsSince = mind.holdsSince or mind.now
    local canHold   = mind.now - mind.holdsSince < holdTime and tp < holdUntil
    local steps     = planFor(adventurer, mind, withTp(fighters, almostReady), target)
    if target:getHPP() < leastHealth then
        return strongest.id
    end

    -- Nobody starts before the last one of them is ready. After a while, those who are go ahead.
    if not canHold then
        local others = {}
        for _, fighter in ipairs(withTp(fighters, 1000)) do
            if not player or fighter:getID() ~= player:getID() then
                table.insert(others, fighter)
            end
        end

        steps = planFor(adventurer, mind, others, target)
    end

    local isIn = false
    for _, step in ipairs(steps) do
        isIn = isIn or step.who == adventurer:getID()
    end

    if #steps < 2 or not isIn then
        -- It would spoil what the others are about to do
        return #steps < 2 and strongest.id or nil
    end

    for _, step in ipairs(steps) do
        local fighter = byId(fighters, step.who)
        if not fighter or fighter:getTP() < 1000 then
            return nil
        end
    end

    if steps[1].who ~= adventurer:getID() then
        askToOpen(adventurer, mind, player, steps)
        return nil
    end

    announceOpening(adventurer, mind, player, steps)
    mind.wentLast = true
    return steps[1].skill.id
end

-- The best spell that still finishes in time, or nil. spells are { spell, level }, strongest first.
chains.findBurst = function(adventurer, target, spells)
    local window = SkillchainInfo.window(target)
    if not window or window.level == 0 then
        return nil
    end

    local best
    local bestScore = 0
    for index, entry in ipairs(spells) do
        local spell   = GetSpell(entry[1])
        local element = spell and spell:getElement() or 0
        if
            spell and
            element >= xi.element.FIRE and
            xi.data.element.skillchainElementTable[element][window.type] > 0 and
            adventurer:getMainLvl() >= entry[2] and
            adventurer:hasSpell(entry[1]) and
            adventurer:getMP() >= spell:getMPCost() and
            not adventurer:hasRecast(xi.recast.MAGIC, entry[1]) and
            spell:getCastTime() / 1000 + castReserve < window.closesIn
        then
            local score = (#spells - index + 4) * xi.spells.damage.getMagicBurstMultiplier(adventurer, target, element, window.count)
            if score > bestScore then
                best      = entry[1]
                bestScore = score
            end
        end
    end

    return best
end

-- Whether a skillchain is about to happen, so that casters keep their MP for it
chains.isComing = function(adventurer, mind, target)
    local window = SkillchainInfo.window(target)
    if window then
        return window.level == 0
    end

    local fighters = fightersOf(adventurer, target)
    return #fighters >= 2 and #planFor(adventurer, mind, withTp(fighters, almostReady), target) >= 2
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
