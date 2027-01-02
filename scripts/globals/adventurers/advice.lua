-----------------------------------
-- Answers to general questions: the best weapon now and at the highest level, where to level, what to do next, which quests
-- matter most, where somebody is, and what an adventurer is doing. The questions need no name of a thing or a place.
-----------------------------------
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/guide')
require('scripts/globals/adventurers/question')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
require('scripts/globals/chain_bonus')
require('scripts/globals/regimes')
-----------------------------------
local ultimates = require('scripts/globals/adventurers/ultimates')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.advice  = xi.adventurers.advice or {}
xi.adventurers.bonds   = xi.adventurers.bonds or {}
xi.adventurers.helping = xi.adventurers.helping or {}

local advice   = xi.adventurers.advice
local bonds    = xi.adventurers.bonds
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local guide    = xi.adventurers.guide
local helping  = xi.adventurers.helping
local question = xi.adventurers.question
local talk     = xi.adventurers.talk
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words

local says = words.says

local highest     = 99  -- The level where growing ends
local bigGroup    = 3   -- From this many on they can take on stronger monsters
local followUp    = 120 -- Seconds in which "and at max level?" still is about weapons
local laterLevels = 10  -- How far ahead a weapon is worth planning for

local function aJob(job)
    return string.format('%s %s', string.find(guide.jobNames[job], '^[AEIOU]') and 'an' or 'a', guide.jobNames[job])
end

-- Ultimate weapons have their stage in the name, like "Ragnarok 99 Ii"
local function plainName(itemId)
    return (string.gsub(gear.itemName(itemId), ' %d+ ?I*i*$', ''))
end

-----------------------------------
-- Weapons
-----------------------------------

-- What takes no luck, no party and no skill
local isSimple = { shop = true, guild = true, sparks = true, drop = true, quest = true }

local function firstSimple(list, least)
    for _, entry in ipairs(list) do
        for _, way in ipairs(entry.score >= least and entry.ways or {}) do
            if isSimple[way.kind] and not way.notorious and not way.hunt then
                return entry, way
            end
        end
    end
end

local kindNames =
{
    [xi.skill.GREAT_SWORD ] = 'great sword', [xi.skill.GREAT_AXE] = 'great axe', [xi.skill.GREAT_KATANA] = 'great katana', [xi.skill.SWORD  ] = 'sword',
    [xi.skill.AXE         ] = 'axe',         [xi.skill.DAGGER   ] = 'dagger',    [xi.skill.STAFF       ] = 'staff',        [xi.skill.KATANA ] = 'katana',
    [xi.skill.SCYTHE      ] = 'scythe',      [xi.skill.POLEARM  ] = 'polearm',   [xi.skill.CLUB        ] = 'club',
}

-- The best weapon for this player at a level, an easier one if it is hard to get, and the next one to look forward to
-- about: another job or level, see question.about. skill: only this kind of weapon.
advice.weapon = function(mind, player, level, tell, about, skill)
    local own  = player:getMainLvl()
    local who  = about and about.who or player
    local job  = who:getMainJob()
    local list = gear.bestWeapons(who, level, 12, nil, skill)
    if skill and #list == 0 then
        talk.speak(mind, string.format('That is no weapon for %s. But:', aJob(job)), tell)
        skill = nil
        list  = gear.bestWeapons(who, level, 12)
    end

    local best, dream = talk.realistic(player, list, level)
    question.keep(mind, 'weapon', { job = job, level = level, skill = skill })
    if not best then
        talk.speak(mind, string.format('I know no good weapon for %s of level %u that anyone can get.', aJob(job), level), tell)
        return
    end

    local name = gear.itemName(best.item)
    if player:hasItem(best.item) then
        talk.speak(mind, string.format('You already have the best I know of for %s of level %u: the %s.', aJob(job), level, name), tell)
    else
        talk.adviseItem(mind, player, best.item, best.ways, string.format('The best %s for %s of level %u is the %s.', skill and kindNames[skill] or 'weapon', aJob(job), level, name), tell)
        local simple, way = firstSimple(list, best.score * 0.6)
        if simple and not isSimple[best.ways[1].kind] then
            talk.speak(mind, string.format('Easier to get is the %s. %s', gear.itemName(simple.item), gear.describeWay(player, way)), tell)
        elseif dream then
            talk.speak(mind, string.format('The %s is even better, but hard to get.', gear.itemName(dream.item)), tell)
        end
    end

    if level >= highest then
        talk.speak(mind, 'Then there are the ultimate weapons. Ask me about those if you have a lot of time.', tell)
    elseif level == own and job == player:getMainJob() then
        local later = talk.realistic(player, gear.bestWeapons(player, math.min(level + laterLevels, highest), 12, nil, skill), level)
        if later and later.score > best.score * 1.1 then
            talk.speak(mind, string.format('After that, look forward to the %s at level %u.', gear.itemName(later.item), gear.levelOf(later.item)), tell)
        end
    end
end

-- How to begin one that can be built here
local function describeStart(reach)
    local weapon, level, first, kind, zone = unpack(reach)
    if kind == 'relic' then
        return string.format('What you can build here is the %s, up to level %u. It begins with %s, which drops in %s. Switchstix in %s turns it into the real one, for a lot of Dynamis coins. Then the Magian Moogles in %s have trials that make it stronger.',
            plainName(weapon), level, gear.oneOf(first), travel.zoneName(zone), travel.zoneName(xi.zone.CASTLE_ZVAHL_BAILEYS), travel.zoneName(xi.zone.RULUDE_GARDENS))
    end

    return string.format('What you can build here is the %s, up to level %u. Take the %s from the Splintery Chest in %s, and do the trials of the Magian Moogles next to it. Most of them are in Abyssea.',
        plainName(weapon), level, gear.itemName(first), travel.zoneName(xi.zone.RULUDE_GARDENS))
end

-- The ultimate weapon of a job, how far somebody gets with one here, and the best at the highest level without one
advice.ultimate = function(mind, player, job, tell)
    local entry = ultimates[job]
    local names = {}
    for _, itemId in ipairs(entry.best) do
        table.insert(names, plainName(itemId))
    end

    talk.speak(mind, string.format('At the very top, many people would give %s the %s. The last stage has item level 119 and %s.', aJob(job), table.concat(names, ' or the '), xi.chainBonus.describe(entry.best[1])), tell)
    talk.speak(mind, 'But I know of nobody around here who could finish one of those.', tell)
    if entry.reach then
        talk.speak(mind, describeStart(entry.reach), tell)
    end

    if job ~= player:getMainJob() then
        return
    end

    local best = gear.bestWeapons(player, highest, 1)[1]
    if best then
        talk.speak(mind, string.format('%s at level %u is the %s. %s', entry.reach and 'Less work and very good' or 'So the best you can get', highest, gear.itemName(best.item), gear.describeWay(player, best.ways[1])), tell)
    end

    if best and entry.reach then
        local slot     = best.slot
        local isBetter = gear.score(player, entry.reach[1], slot) > best.score
        talk.speak(mind, string.format('Of those two I would rather have the %s.', plainName(isBetter and entry.reach[1] or best.item)), tell)
    end
end

-----------------------------------
-- Where to level
-----------------------------------

local homeOf =
{
    [xi.nation.SANDORIA] = xi.zone.SOUTHERN_SAN_DORIA,
    [xi.nation.BASTOK  ] = xi.zone.BASTOK_MARKETS,
    [xi.nation.WINDURST] = xi.zone.WINDURST_WOODS,
}

local function homeCity(player)
    return homeOf[player:getNation()] or xi.zone.LOWER_JEUNO
end

-- The page of a Field Manual or Grounds Tome that fits best, or nil
local function findPage(zone, level, target)
    local pages, isField = xi.regime.pagesOf(zone)
    local best
    for index, page in ipairs(pages) do
        local gap = math.abs((page[5] + page[6]) / 2 - target)
        if
            page[5] >= level - 6 and
            page[6] <= target + 3 and
            (not best or gap < best.gap)
        then
            best = { index = index, lowest = page[5], highest = page[6], gap = gap, book = isField and 'Field Manual' or 'Grounds Tome' }
        end
    end

    return best
end

-- The level of the monsters to go for. In a group stronger ones are worth it, and above the highest level they have to be.
local function targetFor(player)
    local level = player:getMainLvl()
    if level >= highest then
        return highest + 3
    end

    return player:getPartySize() >= bigGroup and level >= 10 and level + 2 or level
end

-- Good places for this player's level that they can get to, the best first: { zone, seconds, page }
advice.grounds = function(player)
    local level  = player:getMainLvl()
    local target = targetFor(player)
    local pos    = player:getPos()
    local found  = {}

    -- On an island there may be nothing for them on foot
    local zones = AdventurerAtlas.huntingGrounds(player:getZoneID(), target, 6)
    if #zones == 0 then
        zones = AdventurerAtlas.huntingGrounds(homeCity(player), target, 3)
    end

    for _, zone in ipairs(zones) do
        local place = { pos.x, pos.y, pos.z }
        local trip  = travel.plan(player, player:getZoneID(), place, zone) or travel.plan(player, player:getZoneID(), place, zone, { basic = true })
        if trip then
            -- The pages of a book are worth some more walking
            local page = findPage(zone, level, target)
            table.insert(found, { zone = zone, page = page, seconds = trip.seconds, cost = trip.seconds + (page and 0 or 300) })
        end
    end

    table.sort(found, function(a, b)
        if a.cost == b.cost then
            return a.zone < b.zone
        end

        return a.cost < b.cost
    end)

    return found, target - 3, target + 1
end

local function describePage(page)
    return page and string.format(' Look for the %s there and choose page %u, for level %u to %u. It gives extra experience.', page.book, page.index, page.lowest, page.highest) or ''
end

-- Experience is lost on those who have to pass a test first
local function atLimit(player)
    return player:getMainLvl() == player:getLevelCap() and player:getMainLvl() < xi.settings.main.MAX_LEVEL
end

local function tellLimit(mind, player, tell)
    local entry = guide.find(player, 'limit break')
    talk.speak(mind, string.format('You are at your level limit of %u, so more experience does nothing. First you have to raise it.', player:getLevelCap()), tell)
    if entry then
        helping.tellStory(mind, player, entry, false, tell)
    end
end

advice.level = function(mind, player, tell, about)
    local who   = about and about.who or player
    local level = who:getMainLvl()
    question.keep(mind, 'level', { job = who:getMainJob(), level = level })
    if who == player and atLimit(player) then
        tellLimit(mind, player, tell)
        return
    end

    local grounds, lowest, top = advice.grounds(who)
    local first                = grounds[1]
    if not first then
        talk.speak(mind, string.format('I know no good place for level %u that you can get to from here. Go to a big town and ask me again.', level), tell)
        return
    end

    if level >= highest then
        talk.speak(mind, 'You can not get any higher. From now on it is about merit points and job points.', tell)
        if not player:hasKeyItem(xi.keyItem.JOB_BREAKER) then
            talk.speak(mind, string.format('For job points you need the Job Breaker. Ask the Nomad Moogle in %s for it.', travel.zoneName(xi.zone.RULUDE_GARDENS)), tell)
        end
    end

    local where = first.zone == player:getZoneID() and 'right here' or string.format('in %s', travel.zoneName(first.zone))
    talk.speak(mind, string.format('At level %u I would hunt %s. There are many monsters of level %u to %u.%s', level, where, math.max(1, lowest), top, describePage(first.page)), tell)
    if grounds[2] then
        talk.speak(mind, string.format('%s is good too.%s', travel.zoneName(grounds[2].zone), describePage(grounds[2].page)), tell)
    end

    if level < highest and player:getPartySize() < bigGroup then
        talk.speak(mind, 'With three or more of us we could take on stronger ones, for more experience each.', tell)
    end

    if first.zone ~= player:getZoneID() and who == player then
        talk.speak(mind, 'Shall we go there together? Say "yes".', tell)
        talk.offer(mind, player, { kind = 'hunt', zone = first.zone })
    end
end

-----------------------------------
-- What to do
-----------------------------------

-- The first of these that is not done: a support job, the next level limit, a set of armor, a new job. By what it is good for.
local function bigQuests(player)
    local level = player:getMainLvl()
    local found = {}
    local story = guide.next(player)
    if story then
        table.insert(found, { 'The story', story })
    end

    local support = not player:hasJob(xi.job.NONE) and guide.findSupport(player)
    if support then
        table.insert(found, { string.format('A support job from level %u on', xi.settings.main.SUBJOB_QUEST_LEVEL), support })
    end

    local limit = player:getLevelCap() < xi.settings.main.MAX_LEVEL and level >= player:getLevelCap() - 10 and guide.find(player, 'limit break')
    if limit then
        table.insert(found, { string.format('Levels above %u', player:getLevelCap()), limit })
    end

    local set = level >= 40 and guide.find(player, 'artifact armor')
    if set then
        table.insert(found, { string.format('The armor of %s', aJob(player:getMainJob())), set })
    end

    return found
end

advice.major = function(mind, player, tell)
    local list = bigQuests(player)
    if #list == 0 then
        talk.speak(mind, 'You have done all the big ones I know of. Well done!', tell)
        return
    end

    local parts = {}
    for _, entry in ipairs(list) do
        table.insert(parts, string.format('%s: "%s"', entry[1], entry[2].title))
    end

    talk.speak(mind, string.format('These matter most for you now. %s.', table.concat(parts, '. ')), tell)
    if player:getMainLvl() >= 30 then
        talk.speak(mind, 'New jobs have quests too. Ask me how to unlock one.', tell)
    end

    helping.tellStory(mind, player, list[1][2], false, tell)
end

-- Somebody who does not know where to begin gets one thing of each kind, and an offer for the first
advice.next = function(mind, player, tell)
    local level = player:getMainLvl()
    if atLimit(player) then
        tellLimit(mind, player, tell)
        return
    end

    local story  = guide.next(player)
    local ground = advice.grounds(player)[1]
    local weapon = gear.bestWeapons(player, level, 1)[1]
    talk.speak(mind, string.format('You are %s of level %u, so this is what I would do.', aJob(player:getMainJob()), level), tell)
    if ground then
        talk.speak(mind, string.format('%s: hunt in %s.', level < highest and 'To get stronger' or 'For merit points', travel.zoneName(ground.zone)), tell)
    end

    local lacksSupport = level >= xi.settings.main.SUBJOB_QUEST_LEVEL and not player:hasJob(xi.job.NONE)
    local support      = lacksSupport and guide.findSupport(player)
    if support then
        talk.speak(mind, string.format('Very important: you have no support job yet. That is the quest "%s".', support.title), tell)
    end

    if weapon and not player:hasItem(weapon.item) then
        talk.speak(mind, string.format('For your gear: get yourself %s. Ask me for the best weapon and I tell you how.', gear.oneOf(weapon.item)), tell)
    end

    if story then
        talk.speak(mind, 'And for the story:', tell)
        helping.tellStory(mind, player, story, false, tell)
    elseif ground and ground.zone ~= player:getZoneID() then
        talk.speak(mind, 'Shall we go hunting together? Say "yes".', tell)
        talk.offer(mind, player, { kind = 'hunt', zone = ground.zone })
    end
end

advice.lost = function(mind, player, tell)
    local home = homeCity(player)
    talk.speak(mind, string.format('No worries! This is %s.', travel.zoneName(player:getZoneID())), tell)
    if player:getZoneID() ~= home then
        talk.giveDirections(mind, player, home, tell)
    end

    talk.speak(mind, 'Name any place and I tell you the way. Or ask me what to do next.', tell)
end

-----------------------------------
-- What an adventurer is doing
-----------------------------------

local function describeErrand(adventurer, mind)
    local notes = mind.notes or {}
    if mind.errand == 'gear' and notes.wish and notes.wish.item then
        return string.format('I am trying to get %s for myself.', gear.oneOf(notes.wish.item))
    elseif mind.errand == 'craft' then
        return adventurer and string.format('I am practising %s.', crafting.names[bonds.favouriteCraft(adventurer)]) or 'I am practising my craft.'
    elseif mind.errand == 'hunt' then
        return 'I am hunting to get stronger.'
    end

    return 'I am having a look around. There is always something new to see.'
end

-- adventurer is nil for one that is far away
advice.doingText = function(adventurer, mind)
    local notes = mind and mind.notes or {}
    if notes.plan then
        return string.format('We are after %s, remember?', gear.pretty(notes.plan.monster or gear.itemName(notes.plan.item)))
    elseif notes.quest and notes.quest.way.title then
        return string.format('We are doing "%s" together.', notes.quest.way.title)
    elseif mind and mind.inParty then
        return 'I am travelling with the party. Where to next?'
    end

    local text = describeErrand(adventurer, mind or {})
    return mind and mind.travels and string.format('I am on the road. %s', text) or text
end

-- The same with who it is, for those who are not in its party
advice.describeDoing = function(adventurer, mind)
    local text = advice.doingText(adventurer, mind)
    if adventurer and not mind.inParty then
        local about = string.format('I am %s of level %u.', aJob(adventurer:getMainJob()), adventurer:getMainLvl())
        text        = string.format('%s %s Say "join me" if you want company.', text, about)
    end

    return text
end

advice.doing = function(adventurer, mind, player, tell)
    talk.speak(mind, advice.describeDoing(adventurer, mind), tell)
end

-----------------------------------
-- Which question it is
-----------------------------------

local ask =
{
    doing    = { 'what are you doing', 'what are you up to', 'what you doing', 'what r u doing', 'what u doing', 'whatcha doing', 'wyd', 'where are you going', 'where are you off to', 'are you busy' },
    lost     = { 'so lost', 'totally lost', 'completely lost', 'i am lost', 'im lost', 'we are lost', 'got lost', 'lost my way', 'where am i', 'where are we' },
    next     =
    {
        'what should i do', 'what should we do', 'what shall i do', 'what shall we do', 'what do i do', 'what to do', 'what can i do', 'what can we do',
        'what now', 'what next', 'whats next', 'any advice', 'im new', 'i am new', 'new here', 'new player',
        'where do i start', 'where to start', 'how do i start', 'where should i start',
    },
    lose     = { 'lose', 'lost', 'losing' }, -- "How much exp did we lose?"
    quest    = { 'quest', 'quests', 'mission', 'missions', 'story', 'stories' },
    major    = { 'major', 'main', 'important', 'big', 'critical', 'essential', 'must do', 'key quests' },
    weapon   = { 'weapon', 'weapons' },
    other    = { 'weapon skill', 'weaponskill', 'artifact', 'quest', 'quests' },
    gear     = { 'gear', 'equipment', 'armor', 'bis' },
    ultimate = { 'ultimate', 'ultimates', 'relic weapon', 'mythic', 'mythics', 'empyrean', 'empyrean weapon', 'aeonic', 'aeonics', 'ergon', 'prime weapon', 'rema' },
    max      = { 'max level', 'maximum level', 'highest level', 'top level', 'at max', 'maxed', 'endgame', 'end game', 'level cap', 'at cap', 'best of all', 'in the game' },
    level    =
    {
        'where to level', 'where should i level', 'where can i level', 'where do i level', 'where can we level', 'where should we level', 'place to level', 'places to level',
        'spot to level', 'level up', 'level faster', 'level fast', 'leveling', 'exp', 'experience', 'grind',
        'grinding', 'where to hunt', 'where should i hunt', 'where can i hunt', 'what should i hunt', 'hunting ground', 'hunting grounds', 'merit points', 'good camp', 'best camp', 'where should i go', 'do people level', 'do ppl level',
        'job points', 'capacity points',
    },
}

-- "Nice exp!" is no question
local asks = { 'where', 'how', 'what', 'which', 'best', 'place', 'places', 'spot', 'spots', 'should', 'recommend', 'need', 'want to' }

local inFull = question.inFull

local function answerWeapon(mind, player, text, tell, said)
    local notes     = mind.notes
    local isRecent  = notes.weaponAt and mind.now - notes.weaponAt < followUp
    local isWeapon  = says(text, ask.weapon) and not says(text, ask.other)
    local isTop     = says(text, ask.ultimate)
    local level     = question.levelIn(text)
    local isHighest = says(text, ask.max) or level == highest
    local isNext    = isRecent and (isHighest or level) and not says(text, ask.gear) and not says(text, ask.level) and (talk.slotIn(text) or xi.slot.MAIN) == xi.slot.MAIN
    local isBest    = isHighest and says(text, ask.gear)
    if
        not isWeapon and
        not isTop and
        not isNext and
        not isBest
    then
        return false
    end

    notes.weaponAt = mind.now
    if isTop or isHighest then
        advice.ultimate(mind, player, guide.findJob(text) or player:getMainJob(), tell)
    else
        local about = question.about(mind, player, said)
        advice.weapon(mind, player, about.level, tell, about, talk.weaponIn(text))
    end

    return true
end

-- "Did you ever leave without knowing what's next?" wants no advice
local function isStory(text)
    return select(2, string.gsub(text, '%S+', '')) > 6 and (string.find(text, 'you ever', 1, true) or string.find(text, 'did you', 1, true)) ~= nil
end

-- What goes before any small talk: what it is doing, where somebody is, and what to do next. Returns whether it was that.
advice.urgent = function(adventurer, mind, player, said, tell)
    local text = inFull(said)
    if says(text, ask.doing) then
        advice.doing(adventurer, mind, player, tell)
    elseif says(text, ask.lost) then
        advice.lost(mind, player, tell)
    elseif says(text, ask.quest) and says(text, ask.major) then
        advice.major(mind, player, tell)
    elseif
        not says(text, ask.quest) and
        not crafting.find(text) and
        says(text, ask.next) and
        not isStory(text)
    then
        advice.next(mind, player, tell)
    else
        return false
    end

    return true
end

-- Plain questions for the best weapon or a place to hunt. They go before small talk, which has words like "best place" too.
local plain =
{
    weapon = { 'best', 'good weapon', 'better', 'which weapon', 'what weapon', 'what kind of weapon', 'should i use', 'recommend' },
    level  = { 'where', 'best place', 'good place', 'best spot', 'good spot', 'best way', 'faster', 'how do i', 'how can i' },
}
advice.isPlain = function(said)
    local text     = inFull(said)
    local isWeapon = (says(text, ask.weapon) or says(text, ask.ultimate)) and not says(text, ask.other)
    return (isWeapon and says(text, plain.weapon)) or (says(text, ask.level) and says(text, plain.level))
end

-- "where do we level after the dunes"
local function isWhereToLevel(text)
    local last = string.match(text, 'where .-(%a+) level%f[%A]')
    return last ~= nil and not says(last, { 'at', 'for', 'of', 'my', 'this', 'that', 'the' })
end

-- Returns whether it was one of these questions. adventurer is nil for one that is far away.
advice.answer = function(adventurer, mind, player, said, tell)
    local text    = inFull(said)
    local isQuest = says(text, ask.quest)
    if isQuest or crafting.find(text) or not talk.asksFor(said) then
        return false
    elseif answerWeapon(mind, player, text, tell, said) then
        return true
    elseif isWhereToLevel(text) or (says(text, ask.level) and says(text, asks) and not says(text, ask.lose)) then
        advice.level(mind, player, tell, question.about(mind, player, said))
    else
        return false
    end

    return true
end

return advice
