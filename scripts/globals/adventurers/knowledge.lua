-----------------------------------
-- Answers to "how does this work": out of howto.lua, and out of the server's own data about jobs, monsters and weapon skills.
-----------------------------------
require('scripts/combat/skillchain')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/guide')
require('scripts/globals/adventurers/question')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/words')
require('scripts/globals/skillchain_help')
-----------------------------------
local howto   = require('scripts/globals/adventurers/howto')
local learned = require('scripts/globals/adventurers/learned')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.knowledge = xi.adventurers.knowledge or {}

local knowledge = xi.adventurers.knowledge
local gear      = xi.adventurers.gear
local guide     = xi.adventurers.guide
local help      = xi.skillchainHelp
local question  = xi.adventurers.question
local talk      = xi.adventurers.talk
local travel    = xi.adventurers.travel
local words     = xi.adventurers.words

local says = words.says

-----------------------------------
-- How things work
-----------------------------------

-- By its key, for the AI, or by the words in a question
-- The one with exactly this key, or nil
knowledge.byKey = function(key)
    local simple = words.simplify(key)
    for _, entry in ipairs(howto) do
        if simple == entry.key then
            return entry
        end
    end
end

knowledge.find = function(text)
    local named = knowledge.byKey(string.match(words.simplify(text), '^explain (.+)') or '')
    if named then
        return named
    end

    for _, entry in ipairs(howto) do
        for _, wanted in ipairs(entry.words) do
            local all = entry.key ~= 'sky' or not says(text, { 'escha' })
            for _, word in ipairs(wanted) do
                all = all and says(text, { word })
            end

            if all then
                return entry
            end
        end
    end
end

-- Which support job goes well with a job
local partners =
{
    [xi.job.WAR] = 'Ninja keeps you alive, Monk hits harder',   [xi.job.MNK] = 'Warrior',                                [xi.job.WHM] = 'Black Mage for more MP, later Scholar',
    [xi.job.BLM] = 'White Mage, later Red Mage or Scholar',     [xi.job.RDM] = 'White Mage to heal, Black Mage to nuke, Ninja to fight', [xi.job.THF] = 'Ninja, or Warrior to hit harder',
    [xi.job.PLD] = 'Warrior for Provoke, later Ninja',          [xi.job.DRK] = 'Warrior, later Samurai',                 [xi.job.BST] = 'Ninja, or White Mage when you are alone',
    [xi.job.BRD] = 'White Mage, or Ninja in front',             [xi.job.RNG] = 'Ninja, or Warrior',                      [xi.job.SAM] = 'Warrior',
    [xi.job.NIN] = 'Warrior',                                   [xi.job.DRG] = 'Warrior or Samurai, White Mage when you are alone', [xi.job.SMN] = 'White Mage',
    [xi.job.BLU] = 'Ninja, or Warrior',                         [xi.job.COR] = 'Ranger or Ninja',                        [xi.job.PUP] = 'Warrior or Monk',
    [xi.job.DNC] = 'Ninja or Warrior',                          [xi.job.SCH] = 'White Mage, Black Mage or Red Mage',     [xi.job.GEO] = 'White Mage or Red Mage',
    [xi.job.RUN] = 'Ninja or Samurai',
}

local askSupport = { 'sj', 'subjob', 'sub job', 'support job', 'sub' }

local function answerSupport(mind, player, text, tell)
    if not says(text, askSupport) or not says(text, { 'best', 'good', 'goes', 'better', 'recommend', 'which', 'what', 'should' }) or says(text, { 'quest', 'get', 'unlock' }) then
        return false
    end

    local about = question.about(mind, player, text)
    talk.speak(mind, string.format('With %s I would take: %s. It only counts for half your level, so choose it for its tricks.', guide.jobNames[about.job], partners[about.job]), tell)
    return true
end

-----------------------------------
-- When somebody learns it
-----------------------------------

local learnedIndex

local function findLearned(text)
    if not learnedIndex then
        local names = {}
        for name, jobs in pairs(learned.levels) do
            table.insert(names, { name, { name = name, jobs = jobs } })
        end

        table.sort(names, function(a, b)
            return a[1] < b[1]
        end)

        learnedIndex = words.index(names)
    end

    local found, sure = words.find(text, learnedIndex)
    return sure and sure ~= 'guess' and found or nil
end

-- "what lvl is trick attack"
local function answerLearned(mind, text, tell)
    local full = question.inFull(text)
    if not says(full, { 'what level', 'which level', 'level is', 'level do', 'level does', 'when do', 'when does', 'level for' }) then
        return false
    end

    local found = findLearned(full)
    if not found then
        return false
    end

    local parts = {}
    for short, level in pairs(found.jobs) do
        table.insert(parts, { level = level, text = string.format('%s at level %u', guide.jobNames[xi.job[short]], level) })
    end

    table.sort(parts, function(a, b)
        return a.level == b.level and a.text < b.text or a.level < b.level
    end)

    local names = {}
    for index = 1, math.min(5, #parts) do
        table.insert(names, parts[index].text)
    end

    talk.speak(mind, string.format('%s? You get it as %s.', help.pretty(found.name), table.concat(names, ', ')), tell)
    return true
end

-----------------------------------
-- Monsters with a name
-----------------------------------

-- "where does leaping lizzy spawn"
local function answerMonster(mind, player, text, tell)
    if not says(text, { 'where', 'drop', 'drops', 'spawn', 'spawns', 'find', 'get', 'odds', 'chance', 'chances' }) then
        return false
    end

    local monster = gear.findMonster(text)
    if not monster then
        return false
    end

    local parts = {}
    for index = 1, math.min(3, #monster.items) do
        local drop = monster.items[index]
        table.insert(parts, string.format('%s, %s', gear.itemName(drop.item), gear.oddsOf(drop.chance)))
    end

    talk.speak(mind, string.format('%s lives in %s, level %u. It drops: %s.', gear.pretty(monster.shown), travel.zoneName(monster.zone), monster.level, table.concat(parts, '; ')), tell)
    talk.speak(mind, 'It does not come back right after it was beaten, so bring some patience.', tell)
    return true
end

-----------------------------------
-- Skillchains by name
-----------------------------------

local skillIndex
local skillByName = {}

local function loadSkills()
    local names = {}
    for _, entry in ipairs(learned.skills) do
        local skill = { name = entry[1], id = entry[2], weapon = entry[3], level = entry[4], jobs = set(entry[5]) }
        skillByName[words.simplify(skill.name)] = skill
        table.insert(names, { skill.name, skill })
    end

    skillIndex = words.index(names)
end

-- The weapon skills in a text, in the order they are named
local function skillsIn(text)
    if not skillIndex then
        loadSkills()
    end

    local simple = string.format(' %s ', words.simplify(text))
    local found  = {}
    for name, skill in pairs(skillByName) do
        local at = string.find(simple, string.format(' %s ', name), 1, true)
        if at then
            table.insert(found, { at = at, size = #name, skill = skill })
        end
    end

    -- "Red Lotus Blade" is no "Lotus Blade"
    table.sort(found, function(a, b)
        return a.at == b.at and a.size > b.size or a.at < b.at
    end)

    local list = {}
    local last = 0
    for _, entry in ipairs(found) do
        if entry.at >= last then
            table.insert(list, entry.skill)
            last = entry.at + entry.size
        end
    end

    if #list == 0 then
        local skill, sure = words.find(text, skillIndex)
        if sure == 'exact' or sure == 'close' then
            return { skill }
        end
    end

    return list
end

local function chainIn(text)
    for chain = 1, 14 do
        if says(text, { help.names[chain] }) and not says(text, { 'light spirit', 'dark knight' }) then
            return chain
        end
    end
end

local function burstsOn(chain)
    local names = {}
    for element = xi.element.FIRE, xi.element.DARK do
        if xi.data.element.skillchainElementTable[element][chain] > 0 then
            table.insert(names, help.elements[element])
        end
    end

    return table.concat(names, ', ')
end

-- What somebody can use with one kind of weapon
local function skillsWith(who, weapon)
    if not skillIndex then
        loadSkills()
    end

    local job  = who:getMainJob()
    local most = who:getMaxSkillLevel(who:getMainLvl(), job, xi.skill[string.upper(weapon)])
    local list = {}
    for _, entry in ipairs(learned.skills) do
        local skill = skillByName[words.simplify(entry[1])]
        for short in pairs(skill.jobs) do
            if skill.weapon == weapon and skill.level > 0 and skill.level <= most and xi.job[short] == job then
                table.insert(list, skill)
            end
        end
    end

    return list
end

-- The highest skillchain of two lists, the strongest weapon skills first
local function bestPair(openers, closers)
    local best
    for _, first in ipairs(openers) do
        for _, second in ipairs(closers) do
            local chain, tier = SkillchainInfo.combine(first.id, second.id)
            local value       = chain > 0 and tier * 10000 + second.level * 2 + first.level or 0
            if value > (best and best.value or 0) then
                best = { value = value, first = first, second = second, chain = chain }
            end
        end
    end

    return best
end

-- Which weapon they ask about, or the one their job is best with
local usualWeapon =
{
    [xi.job.WAR] = 'great_axe', [xi.job.MNK] = 'hand_to_hand', [xi.job.WHM] = 'club',   [xi.job.BLM] = 'staff',        [xi.job.RDM] = 'sword',  [xi.job.THF] = 'dagger',
    [xi.job.PLD] = 'sword',     [xi.job.DRK] = 'scythe',       [xi.job.BST] = 'axe',    [xi.job.BRD] = 'dagger',       [xi.job.RNG] = 'archery', [xi.job.SAM] = 'great_katana',
    [xi.job.NIN] = 'katana',    [xi.job.DRG] = 'polearm',      [xi.job.SMN] = 'staff',  [xi.job.BLU] = 'sword',        [xi.job.COR] = 'marksmanship', [xi.job.PUP] = 'hand_to_hand',
    [xi.job.DNC] = 'dagger',    [xi.job.SCH] = 'staff',        [xi.job.GEO] = 'club',   [xi.job.RUN] = 'great_sword',
}

local function keepChain(mind, chain)
    mind.notes.chain = { type = chain, at = GetSystemTime() }
end

-- "what do fast blade and savage blade make", "what can the blm burst on that". Returns whether it was one of these.
local function answerChain(mind, player, text, tell)
    local skills  = skillsIn(text)
    local known   = mind.notes.chain
    local recent  = known and GetSystemTime() - known.at < 180 and known.type or nil
    local isBurst = says(text, { 'burst', 'bursts', 'mb' })
    if #skills >= 2 then
        local parts = {}
        for _, pair in ipairs({ { skills[1], skills[2] }, { skills[2], skills[1] } }) do
            local chain = SkillchainInfo.combine(pair[1].id, pair[2].id)
            if chain > 0 then
                if #parts == 0 then
                    keepChain(mind, chain)
                end

                table.insert(parts, string.format('%s, then %s makes %s. On that, burst %s.', help.pretty(pair[1].name), help.pretty(pair[2].name), help.names[chain], burstsOn(chain)))
            end
        end

        talk.speak(mind, #parts > 0 and table.concat(parts, ' ') or string.format('%s and %s do not link, in no order.', help.pretty(skills[1].name), help.pretty(skills[2].name)), tell)
        return true
    end

    local chain = chainIn(text)
    if isBurst and (chain or recent) then
        talk.speak(mind, string.format('On %s, burst %s. Cast right after the skillchain shows, it has to finish within nine seconds.', help.names[chain or recent], burstsOn(chain or recent)), tell)
        return true
    end

    local isChain = says(text, { 'skillchain', 'skillchains', 'skill chain', 'sc', 'chain', 'chains' })
    local isAlone = says(text, { 'alone', 'solo', 'by myself', 'on my own', 'self' })
    local about   = isChain and question.about(mind, player, text)
    local jobs    = question.jobsIn(text)
    if isChain and #skills == 0 and #jobs >= 2 then
        -- "what can mnk and war do at 22"
        local lists = {}
        for index = 1, 2 do
            lists[index] = skillsWith(question.standIn(player, jobs[index], about.level), usualWeapon[jobs[index]])
        end

        local one, other = bestPair(lists[1], lists[2]), bestPair(lists[2], lists[1])
        local isSwapped  = other and (not one or other.value > one.value)
        local best       = isSwapped and other or one
        if best then
            keepChain(mind, best.chain)
            talk.speak(mind, string.format('The %s opens with %s, and the %s closes with %s. That makes %s. On it, burst %s.', guide.jobNames[jobs[isSwapped and 2 or 1]], help.pretty(best.first.name), guide.jobNames[jobs[isSwapped and 1 or 2]], help.pretty(best.second.name), help.names[best.chain], burstsOn(best.chain)), tell)
        else
            talk.speak(mind, string.format('At level %u a %s and a %s have no weapon skills that link, with their usual weapons.', about.level, guide.jobNames[jobs[1]], guide.jobNames[jobs[2]]), tell)
        end

        return true
    elseif not isChain or (#skills == 0 and not isAlone) then
        return false
    end

    local weapon  = #skills > 0 and skills[1].weapon or usualWeapon[about.job]
    local closers = skillsWith(about.who, weapon)
    local best    = bestPair(#skills > 0 and { skills[1] } or closers, closers)
    if not best then
        talk.speak(mind, string.format('With the weapon skills of %s at level %u I see no good pair. Somebody with another weapon has to help.', guide.jobNames[about.job], about.level), tell)
        return true
    end

    keepChain(mind, best.chain)
    talk.speak(mind, string.format('%s, then %s makes %s. Leave three seconds in between, and use the second within ten. A mage can burst %s on it.', help.pretty(best.first.name), help.pretty(best.second.name), help.names[best.chain], burstsOn(best.chain)), tell)
    if isAlone then
        talk.speak(mind, about.job == xi.job.SAM and 'Alone you need TP for both: use Sekkanoki before the first one, then it only takes 1000. Meditate gives you more.' or 'Alone you need the TP for the second one within those ten seconds, and that is hard without a Samurai\'s tricks.', tell)
    end

    return true
end

-----------------------------------
-- Dangerous roads
-----------------------------------

-- The most dangerous zone of a trip for a level, or nil: zone, level of the monsters
knowledge.danger = function(trip, level)
    local worst
    local strongest = level + 4
    for _, leg in ipairs(trip and trip.legs or {}) do
        local monsters = leg.kind == 'walk' and learned.danger[leg.to] or 0
        if monsters > strongest then
            worst     = leg.to
            strongest = monsters
        end
    end

    return worst, strongest
end

-- "what level is safe for that walk"
local function answerSafe(mind, player, text, tell)
    local subject = question.recent(mind)
    if not subject or subject.kind ~= 'place' or not says(text, { 'safe', 'dangerous', 'danger', 'aggro', 'survive', 'die' }) then
        return false
    end

    local zone, level = knowledge.danger(subject.trip, 0)
    if not zone then
        talk.speak(mind, 'Nothing on that way attacks by itself, as far as I know. You can go at any level.', tell)
        return true
    end

    talk.speak(mind, string.format('The worst part is %s: many monsters there are about level %u and attack by themselves. From level %u on it is quiet, before that keep to the walls, or use sneak and invisible.', travel.zoneName(zone), level, math.min(99, level + 10)), tell)
    return true
end

-- "should i hold a staff or a dagger as bard": the one with the better weapons at their level
local function answerWhichWeapon(mind, player, text, tell)
    local kinds = talk.weaponsIn(text)
    if not kinds or not (talk.asksFor(text) or says(text, { 'should i', 'do i', 'better' }) or question.levelIn(question.inFull(text)) or question.jobIn(text)) then
        return false
    end

    local about = question.about(mind, player, text)
    local chosen, most
    for _, kind in ipairs(kinds) do
        local best = talk.realistic(player, gear.bestWeapons(about.who, about.level, 12, nil, kind), about.level)
        if best and (not most or best.score > most) then
            chosen = kind
            most   = best.score
        end
    end

    if not chosen then
        return false
    end

    xi.adventurers.advice.weapon(mind, player, about.level, tell, about, chosen)
    return true
end

-----------------------------------
-- Which of these it is
-----------------------------------

-- Returns whether it answered. Jokes and stories are for others, see talk.asksFor.
knowledge.answer = function(mind, player, text, tell)
    if answerWhichWeapon(mind, player, text, tell) then
        return true
    elseif not talk.asksFor(text) then
        return false
    elseif
        answerSafe(mind, player, text, tell) or
        answerSupport(mind, player, text, tell) or
        answerChain(mind, player, text, tell)
    then
        return true
    end

    -- "What should i craft first to skill up" is for their lessons
    local entry = not says(text, { 'craft', 'crafting' }) and knowledge.find(text)
    local job   = entry and string.match(entry.key, '^unlock (.+)')
    if entry and not (job and player:getMainLvl() >= xi.settings.main.ADVANCED_JOB_LEVEL and guide.find(player, text)) then
        talk.speak(mind, entry.text, tell)
        return true
    end

    return answerLearned(mind, text, tell) or answerMonster(mind, player, text, tell)
end

return knowledge
