-----------------------------------
-- Talking about anything: the weather, their life, yours, jokes, food, love, and what was said a moment ago.
-- What they say is in chatter_lines.lua, who they are in persona.lua. The functions below answer what depends on the world or
-- on the two who talk. With AI chat on, the model answers what is only half understood. See talk.lua.
-----------------------------------
require('scripts/globals/adventurers/company')
require('scripts/globals/adventurers/crafting')
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/persona')
require('scripts/globals/adventurers/talk')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
-----------------------------------
local written = require('scripts/globals/adventurers/chatter_lines')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.chatter = xi.adventurers.chatter or {}
xi.adventurers.guide   = xi.adventurers.guide or {}

local chatter  = xi.adventurers.chatter
local company  = xi.adventurers.company
local crafting = xi.adventurers.crafting
local gear     = xi.adventurers.gear
local guide    = xi.adventurers.guide
local persona  = xi.adventurers.persona
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words

local goesOn    = 180   -- Seconds in which "why?" is about what was said before
local hopeAfter = 43200 -- Seconds until they ask how something went
local grownUp   = 18    -- Years

-----------------------------------
-- Words in full
-----------------------------------

-- How players shorten. A word can stand for more than one.
local full =
{
    u = 'you', ur = 'your', r = 'are', y = 'why', ya = 'you', yall = 'you', im = 'i am', ive = 'i have', ill = 'i will', id = 'i would', youre = 'you are', yr = 'your',
    whats = 'what is', wats = 'what is', wat = 'what', wut = 'what', hows = 'how is', whos = 'who is', wheres = 'where is', whens = 'when is', whys = 'why is', thats = 'that is', theres = 'there is',
    hes = 'he is', shes = 'she is', its = 'it is', lets = 'let us', were = 'were', theyre = 'they are', weve = 'we have', youve = 'you have', youd = 'you would', youll = 'you will',
    dont = 'do not', doesnt = 'does not', didnt = 'did not', isnt = 'is not', arent = 'are not', wasnt = 'was not',
    werent = 'were not', cant = 'can not', couldnt = 'could not', wouldnt = 'would not', shouldnt = 'should not', wont = 'will not',
    havent = 'have not', hasnt = 'has not', aint = 'is not',
    wanna = 'want to', gonna = 'going to', gotta = 'have to', gimme = 'give me', lemme = 'let me', kinda = 'kind of', sorta = 'kind of', dunno = 'do not know', idk = 'i do not know', outta = 'out of', lotta = 'lot of',
    sup = 'what is up', wassup = 'what is up', wazzup = 'what is up', wyd = 'what are you doing', hru = 'how are you', hbu = 'how about you', wbu = 'what about you', ily = 'i love you', imu = 'i miss you', ilu = 'i love you',
    thx = 'thanks', thnx = 'thanks', tx = 'thanks', tks = 'thanks', ty = 'thank you', tyvm = 'thank you', tysm = 'thank you', yw = 'you are welcome', np = 'no problem', nps = 'no problem', pls = 'please', plz = 'please', sry = 'sorry', srry = 'sorry',
    gz = 'congratulations', gratz = 'congratulations', grats = 'congratulations', congrats = 'congratulations', gj = 'good job', gg = 'good game', gl = 'good luck', wd = 'well done', wb = 'welcome back',
    gn = 'good night', nite = 'night', gm = 'good morning', mornin = 'morning', cya = 'see you', ttyl = 'talk to you later', g2g = 'got to go', gtg = 'got to go', bbl = 'be back later', bbs = 'be back soon',
    lol = 'laugh', lmao = 'laugh', rofl = 'laugh', lmfao = 'laugh', haha = 'laugh', hahaha = 'laugh', hahahaha = 'laugh', hehe = 'laugh', heh = 'laugh', ha = 'laugh', lool = 'laugh', jaja = 'laugh', kek = 'laugh',
    ok = 'ok', okay = 'ok', okey = 'ok', k = 'ok', kk = 'ok', yea = 'yes',
    yeah = 'yes', yep = 'yes', yup = 'yes', ye = 'yes', yas = 'yes', aye = 'yes',
    nah = 'no', nope = 'no', naw = 'no', nvm = 'nevermind', rly = 'really', srsly = 'seriously',
    bc = 'because', cuz = 'because', cause = 'because', coz = 'because', tho = 'though', tmr = 'tomorrow',
    tmrw = 'tomorrow', tonite = 'tonight', rn = 'right now', atm = 'right now', bday = 'birthday', fav = 'favourite',
    fave = 'favourite', favorite = 'favourite', favourites = 'favourite',
    color = 'colour', armor = 'armour', mum = 'mother', mom = 'mother', mama = 'mother', dad = 'father',
    papa = 'father', bf = 'boyfriend', gf = 'girlfriend', ppl = 'people', sm1 = 'someone', somebody = 'someone',
    noone = 'nobody', everybody = 'everyone', anybody = 'anyone',
    lvl = 'level', lv = 'level', lvls = 'level', xp = 'experience', exp = 'experience', wep = 'weapon',
    acc = 'accuracy', def = 'defense', att = 'attack', atk = 'attack', mats = 'materials', pt = 'party',
    tele = 'teleport', windy = 'windy', bot = 'bot', jk = 'just kidding', btw = '', tbh = '',
    ngl = '', imo = '', pls2 = '', omw = 'on my way', irl = 'irl',
    b4 = 'before', gr8 = 'great', l8r = 'later', cos = 'because', tht = 'that', nd = 'and',
    n = 'and', abt = 'about', wth = 'what the hell', wtf = 'what the hell', omg = 'omg', omfg = 'omg',
}

-- They carry little of what a sentence is about
local light = set{
    'a', 'an', 'the', 'i', 'you', 'me', 'my', 'your',
    'it', 'is', 'are', 'am', 'was', 'do', 'did', 'to',
    'of', 'in', 'on', 'at', 'for', 'so', 'and', 'or',
    'that', 'this', 'we', 'us', 'be', 'have', 'has', 'had',
    'can', 'not', 'with', 'what', 'how', 'just', 'very', 'really',
    'some', 'any',
}

-- A text as a list of words, without short forms
local function inFull(text)
    local list = {}
    for word in string.gmatch(words.simplify(text), '%S+') do
        word = string.gsub(word, '(%a)%1%1+', '%1%1') -- "sooooo"
        for part in string.gmatch(full[word] or word, '%S+') do
            table.insert(list, part)
        end
    end

    return list
end

-----------------------------------
-- Patterns of words
-----------------------------------

local parseChoice

local signs = set{ '*', '^', '$', '_', '#' }

-- One word, a group in brackets, or a sign. Returns it and where it ends.
local function parseAtom(pattern, at)
    local sign = string.sub(pattern, at, at)
    if sign == '(' then
        return parseChoice(pattern, at + 1)
    elseif signs[sign] then
        return { sign = sign }, at + 1
    end

    local word, after = string.match(pattern, '^(%w+)()', at)
    assert(word, string.format('Can not read "%s" at %u', pattern, at))
    if not full[word] then
        return { word = word }, after
    end

    local parts = {}
    for part in string.gmatch(full[word], '%S+') do
        table.insert(parts, { word = part })
    end

    return { any = { parts } }, after
end

-- a|b|c up to the closing bracket or the end
parseChoice = function(pattern, at)
    local choice = { any = { {} } }
    while at <= #pattern do
        local sign = string.sub(pattern, at, at)
        if sign == ')' then
            return choice, at + 1
        elseif sign == '|' then
            table.insert(choice.any, {})
            at = at + 1
        elseif sign == ' ' then
            at = at + 1
        else
            local atom
            atom, at       = parseAtom(pattern, at)
            local modifier = atom.any and string.match(pattern, '^[%?%*%+]', at)
            if modifier then
                atom.least = modifier == '+' and 1 or 0
                atom.most  = modifier == '?' and 1 or 6
                at         = at + 1
            end

            table.insert(choice.any[#choice.any], atom)
        end
    end

    return choice, at
end

-- Typed words by wanted word, so that spelling is only looked at once per text
local spelled = {}

local exactly = false

local function isWord(typed, wanted)
    if typed == wanted then
        return true
    elseif
        exactly or
        #wanted < 5 or
        string.byte(typed) ~= string.byte(wanted) or
        (#wanted == 5 and #typed == 5 and string.byte(typed, 2) == string.byte(wanted, 2) and string.byte(typed, 5) == string.byte(wanted, 5))
    then
        return false
    end

    spelled[typed] = spelled[typed] or {}
    if spelled[typed][wanted] == nil then
        spelled[typed][wanted] = words.same(typed, wanted)
    end

    return spelled[typed][wanted]
end

local matchList

-- rest goes on behind this atom and returns a score, or nil when that does not fit
local function matchGroup(group, count, text, at, rest)
    local best = count >= (group.least or 1) and rest(at) or nil
    if count < (group.most or 1) then
        for _, sequence in ipairs(group.any) do
            local score = matchList(sequence, 1, text, at, function(after)
                return after > at and matchGroup(group, count + 1, text, after, rest) or nil
            end)

            best = score and math.max(score, best or 0) or best
        end
    end

    return best
end

local function matchSign(sign, text, at, rest)
    if sign == '^' then
        return at == 1 and rest(at) or nil
    elseif sign == '$' then
        return at == #text + 1 and rest(at) or nil
    elseif sign == '_' then
        return text[at] and rest(at + 1) or nil
    elseif sign == '#' then
        return text[at] and string.find(text[at], '^%d') and rest(at + 1) or nil
    end

    local best
    for skip = 0, math.min(3, #text - at + 1) do
        local score = rest(at + skip)
        best = score and math.max(score - skip * 0.5, best or 0) or best
    end

    return best
end

-- Matches a list of atoms from a word on. The score is how many letters fit that say something.
matchList = function(list, index, text, at, rest)
    local atom = list[index]
    if not atom then
        return rest(at)
    end

    local function goOn(after)
        return matchList(list, index + 1, text, after, rest)
    end

    if atom.sign then
        return matchSign(atom.sign, text, at, goOn)
    elseif atom.any then
        return matchGroup(atom, 0, text, at, goOn)
    elseif not text[at] or not isWord(text[at], atom.word) then
        return nil
    end

    local score = goOn(at + 1)
    return score and score + (light[atom.word] and 1 or #atom.word)
end

local function atTheEnd()
    return 0.1
end

-- How well a pattern fits anywhere in a text and from which word on, or nil
local function matches(pattern, text)
    local best, bestAt
    for at = 1, #text do
        for _, sequence in ipairs(pattern.any) do
            local score = matchList(sequence, 1, text, at, atTheEnd)
            if score and score > (best or 0) then
                best   = score
                bestAt = at
            end
        end
    end

    return best, bestAt
end

local byId = {}
for _, entry in ipairs(written.lines) do
    byId[entry.id] = entry
    entry.patterns = {}
    for _, ask in ipairs(entry.asks) do
        table.insert(entry.patterns, (parseChoice(ask, 1)))
    end
end

local function patterns(...)
    local list = {}
    for _, ask in ipairs({ ... }) do
        table.insert(list, (parseChoice(ask, 1)))
    end

    return list
end

local function fits(list, text)
    for _, pattern in ipairs(list) do
        if matches(pattern, text) then
            return true
        end
    end

    return false
end

-----------------------------------
-- Helpers for the answers
-----------------------------------

-- talk about: who (persona), self (level, job, zone ...), player, bond, text (words in full), said, notes, adventurer, mind

local function isOutgoing(about)
    return about.self.sociability >= 50
end

-- One of the lines, but not the one from last time
local function either(about, loud, quiet)
    local list  = isOutgoing(about) and loud or quiet or loud
    local used  = about.notes.used or {}
    local index = math.randomInt(1, #list)
    if #list > 1 and used[list[1]] == index then
        index = index % #list + 1
    end

    used[list[1]]    = index
    about.notes.used = used
    about.others     = { list, list == loud and quiet or loud }
    return list[index]
end

local function has(about, ...)
    return fits(patterns(...), about.text)
end

local order = { stranger = 1, acquaintance = 2, companion = 3, friend = 4, good = 5, close = 6, partner = 7 }

local function isAtLeast(about, rank)
    return order[company.rank(about.bond)] >= order[rank]
end

-- Always the same answer of the same person about the same thing: 1 to count
local function opinion(about, thing, count)
    local value = about.who.id * 31
    for index = 1, #thing do
        value = (value * 33 + string.byte(thing, index)) % 1000003
    end

    return value % count + 1
end

-- They told that they are not grown up. Then nobody flirts with them.
local function isYoung(about)
    if about.notes.isYoung == nil then
        about.notes.isYoung = false
        for _, memory in ipairs(AdventurerBody.memories(about.who.id, about.player:getID(), 40)) do
            about.notes.isYoung = about.notes.isYoung or memory.kind == 'young'
        end
    end

    return about.notes.isYoung
end

-- Feelings that only grown-ups have for each other. The Tarutaru keep out of it altogether.
local function keepsToFriendship(about)
    if isYoung(about) then
        return either(about, { 'No, {player}. You are too young for that with me. But you are a good friend. Come, tell me about your day instead.', 'Friends, {player}, and nothing else. You are still young. Friends who share cookies and run away from crabs!' }, { 'No. You are young, and we are friends. That is plenty. Tell me about your day.', 'No. You are too young for that, and I look after my friends. Let us talk about something else.' })
    elseif about.who.isTaru then
        return either(about,
            { 'Aw! But I already gave my heart to cookies and magic. You can be my very best friend. That comes with more snacks.' },
            { 'I am better at friendship than at that. I am very good at friendship, though.' })
    end
end

local skies =
{
    [xi.weather.NONE         ] = { 'A calm sky', 'Good for walking.' },
    [xi.weather.SUNSHINE     ] = { 'Bright sunshine', 'My armour is going to fry an egg.' },
    [xi.weather.CLOUDS       ] = { 'Clouds everywhere', 'Cosy, in a grey way.' },
    [xi.weather.FOG          ] = { 'Nothing but fog', 'I only know where you are because you talk.' },
    [xi.weather.HOT_SPELL    ] = { 'This heat', 'Even the flies walk today.' },
    [xi.weather.HEAT_WAVE    ] = { 'This terrible heat', 'I dream of a bucket of cold water.' },
    [xi.weather.RAIN         ] = { 'Rain', 'My boots have opinions about it.' },
    [xi.weather.SQUALL       ] = { 'It is pouring', 'I am more puddle than person.' },
    [xi.weather.DUST_STORM   ] = { 'Dust in everything', 'I had some for lunch.' },
    [xi.weather.SAND_STORM   ] = { 'A real sandstorm', 'Keep your mouth closed. I learned it the crunchy way.' },
    [xi.weather.WIND         ] = { 'A fresh wind', 'Hold on to your hat.' },
    [xi.weather.GALES        ] = { 'Such a storm', 'I saw a rarab fly by. It looked surprised.' },
    [xi.weather.SNOW         ] = { 'Snow', 'Everything is so quiet.' },
    [xi.weather.BLIZZARDS    ] = { 'A blizzard', 'I stopped feeling my nose a while ago.' },
    [xi.weather.THUNDER      ] = { 'Thunder in the air', 'Do not stand under the tree.' },
    [xi.weather.THUNDERSTORMS] = { 'A real thunderstorm', 'And we both wear metal. Clever.' },
    [xi.weather.AURORAS      ] = { 'Lights in the sky', 'People walk for weeks to see that. Look up!' },
    [xi.weather.STELLAR_GLARE] = { 'Such a strange, bright light', 'It is beautiful. I do not trust it.' },
    [xi.weather.GLOOM        ] = { 'This gloom', 'It makes you walk closer together.' },
    [xi.weather.DARKNESS     ] = { 'Dark, at this hour', 'The old people would stay inside today.' },
}

local days = { [0] = 'Firesday', 'Earthsday', 'Watersday', 'Windsday', 'Iceday', 'Lightningday', 'Lightsday', 'Darksday' }

-- By the hour
local function partOfDay()
    local hour = VanadielHour()
    return hour < 4 and 'the middle of the night' or hour < 7 and 'early morning' or hour < 11 and 'morning' or hour < 14 and 'noon' or hour < 18 and 'afternoon' or hour < 21 and 'evening' or 'night'
end

local function moonName()
    local phase    = VanadielMoonPhase()
    local isWaxing = VanadielMoonDirection() == 2
    if phase >= 90 then
        return 'a full moon'
    elseif phase <= 10 then
        return 'a new moon'
    end

    return string.format('%s %s moon', isWaxing and 'a growing' or 'a shrinking', phase >= 40 and phase <= 60 and 'half' or phase > 60 and 'bright' or 'thin')
end

local function weatherAt(about)
    return about.player:getWeather(true)
end

local function jobName(job)
    return guide.jobNames[job]
end

-- How they feel, from what goes on around them
local function moodOf(about)
    if about.who.isGoodSky[weatherAt(about)] and math.randomInt(1, 3) == 1 then
        return string.format('We have %s, and I love that.', about.who.weather)
    end

    local news = company.news(about.who.id, GetSystemTime() - 7 * 86400)
    return news or either(about, { 'My bag is half full and so am I.', 'I had {food2} today. It is a good day when it starts like that.', 'A bit tired, a bit hungry, very much alive.', 'The road was kind today.' })
end

local function weaponOf(about)
    local item = about.adventurer and about.adventurer:getEquipID(xi.slot.MAIN) or 0
    return item > 0 and gear.itemName(item) or 'weapon'
end

-- What they call the player: the name, or what the player asked for
local function nickOf(about)
    local notes = about.notes
    if not notes.nick then
        for _, memory in ipairs(AdventurerBody.memories(about.who.id, about.player:getID(), 40)) do
            notes.nick = notes.nick or (memory.kind == 'nick' and memory.detail) or nil
        end

        notes.nick = notes.nick or about.player:getName()
    end

    return notes.nick
end

-- What the words in { } stand for
local live =
{
    player = nickOf,

    city = function(about)
        return about.who.nation
    end,

    zone = function(about)
        return travel.zoneName(about.self.zone)
    end,

    job = function(about)
        return jobName(about.self.job)
    end,

    level = function(about)
        return tostring(about.self.level)
    end,

    craft = function(about)
        return crafting.names[about.who.id % 8 + 1]
    end,

    mood = moodOf,

    myweather = function(about)
        return about.who.weather
    end,

    weapon = weaponOf,
    day    = function()
        return days[VanadielDayOfTheWeek()]
    end,
}

-- Fills in the words in { } and sees to capital letters
local function fill(about, text)
    for _ = 1, 2 do
        text = string.gsub(text, '{(%w+)}', function(name)
            local value = live[name] and live[name](about) or about.who[name]
            return value and tostring(value) or name
        end)
    end

    text = string.gsub(text, '( [Aa]) ([AEIOU]%l)', '%1n %2') -- "an Elvaan"
    text = string.gsub(text, '^%l', string.upper)
    text = string.gsub(text, '([%.!%?] )(%l)', function(stop, letter)
        return stop .. string.upper(letter)
    end)

    return (string.gsub(string.gsub(text, '%.%.+', '.'), '([!%?])%.', '%1'))
end

chatter.fill = fill

-- Whether this is a kindness that counts, at most every ten minutes
local lastKind = {}

local function addTrust(about, points)
    local pair = string.format('%u %u', about.who.id, about.player:getID())
    if points > 0 and GetSystemTime() - (lastKind[pair] or 0) <= 600 then
        return
    end

    lastKind[pair]    = points > 0 and GetSystemTime() or lastKind[pair]
    about.bond.trust  = math.max(0, about.bond.trust + points)
    AdventurerBody.saveBond(about.who.id, about.player:getID(), about.bond)
end

local function remember(about, kind, detail)
    AdventurerBody.remember(about.who.id, about.player:getID(), kind, string.sub(detail or '', 1, 80))
end

-----------------------------------
-- Answers that depend on something. Each returns what to say, and maybe { why, more, back, yes, no } for what may follow.
-- false when something else has to answer.
-----------------------------------

local run = {}

-- About the two of them ---------------

run.rank = function(about)
    return company.closenessOf(about.bond), { why = 'Because of what we did together, and a bit because of how you say hello.', back = 'I asked myself the same about you. I hope I am on your list.' }
end

run.metbefore = function(about)
    local story, when = company.story(about.who.id, about.player:getID())
    if story then
        return string.format('Of course I know you! I still think of %s, %s.', story, when)
    elseif about.bond.met > 0 then
        return 'We have met, yes. We just never did much together. That can be changed!'
    end

    return either(about, { 'Not yet! I would remember that face. I am {name}.' }, { 'I do not think so. I am {name}.' })
end

run.friends = function(about)
    if isAtLeast(about, 'friend') then
        return either(about, { 'You, if you still have to ask! And {family}.' }, { 'You are one of them. I do not have many, and I know each one well.' }), { why = 'You came back. That is most of it.' }
    end

    return either(about, { 'Somebody I met on the ferry, years ago. We fought over the last {food2} and shared it in the end. We still write.' }, { 'I have a few good ones, spread over the whole map. There is room for one more.' }),
        { why = 'Because they told me when I was wrong. And then stayed for dinner.' }
end

run.love = function(about)
    return keepsToFriendship(about) or company.talkOfLove(about.self, about.player:getID(), about.bond),
        { why = 'You laugh at the right places, and you stay when it rains. I do not need a longer list.', back = 'You know what I think of you. I said it with my whole face.' }
end

run.part = function(about)
    return company.partWays(about.self, about.player:getID(), about.bond)
end

run.missyou = function(about)
    if isAtLeast(about, 'friend') then
        addTrust(about, 1)
        return either(about, { 'I missed you too! Let us not wait so long next time.', 'Aw. Then come and get me more often!' }, { 'I thought of you too.', 'It was quiet without you.' })
    end

    return either(about, { 'You did? We have only just begun, and I already like how this is going.' }, { 'That is kind. I did notice that it was quiet.' })
end

local flirts =
{
    stranger = { { 'Oh! Well, good taste is rare these days. What is your name again, charmer?', 'Ha! Does that line work in Jeuno? It nearly worked here.' }, { 'You say that to everyone with a sword.', 'Thank you. I never know where to look when somebody says that.' } },
    friend   = { { 'Stop it, I am turning the colour of a boiled crab. No, do not stop.', 'You are not hard to look at either, {player}.' }, { 'You notice things like that? Hm. Good to know.', 'From you I believe it, a little.' } },
    partner  = { { 'Come here and say that again, closer.', 'And all yours. Lucky you. Lucky me, too.' }, { 'You still say that. I still like it.', 'Only when you are looking.' } },
}

run.flirt = function(about)
    local friendly = keepsToFriendship(about) and 'Thank you, {player}! You look rather splendid yourself. Is that a new hat?'
    if friendly then
        return friendly
    end

    addTrust(about, 1)
    local lines = flirts[company.rank(about.bond) == 'partner' and 'partner' or isAtLeast(about, 'friend') and 'friend' or 'stranger']
    return either(about, unpack(lines)), { why = 'Because I like to hear it. Is that so bad?', back = 'You? You look like trouble, {player}. The good kind.', more = 'No, no. Now you say something else nice. That is how it works.' }
end

run.sweet = function(about)
    if keepsToFriendship(about) then
        return 'That is a lovely thing to say to a friend. I would share my last cookie with you.'
    end

    addTrust(about, 1)
    if isAtLeast(about, 'friend') then
        return either(about, { 'You say such things and then expect me to walk in a straight line? Come here.' }, { 'I do not have a clever answer. I will just keep that one, for the cold nights.' })
    end

    return either(about, { 'That is the sweetest thing I heard this week. Slowly, though! I do not even know how you take your tea.' }, { 'That is a big sentence for such a short acquaintance. But a beautiful one.' })
end

run.single = function(about)
    if company.rank(about.bond) == 'partner' then
        return 'I have you. Did you forget already? I can remind you.'
    elseif keepsToFriendship(about) then
        return 'I am happily on my own, with a bag full of snacks and good friends.'
    end

    return either(about, { 'Single, yes! The road is a jealous companion. Why, are you asking for a friend, or for yourself?' }, { 'There is nobody. I have not been in a hurry. Why do you ask?' }),
        { why = 'I want somebody who walks next to me, not behind me. They are hard to find.', back = 'That is what I wanted to hear. Your turn, be honest!', more = 'My type? Somebody who laughs easily and carries their own bag.' }
end

run.closer = function(about)
    if keepsToFriendship(about) then
        return 'Here, sit next to me. Friends may be quiet together, too.'
    elseif isAtLeast(about, 'friend') then
        addTrust(about, 1)
        return either(about, { 'Yes. Here. The whole world can wait outside for a while.', 'Come here. Your hands are cold! Give me both.' }, { 'I would like that.', 'Stay as long as you want. I am not going anywhere.' })
    end

    return either(about, { 'Look at you, so bold! Sit here next to me. We start with that.' }, { 'You may sit with me. The rest takes time.' })
end

run.kiss = function(about)
    if keepsToFriendship(about) then
        return 'No, no. A handshake! A very warm one.'
    elseif company.rank(about.bond) == 'partner' then
        return either(about, { 'One. All right, two. And now everybody is looking, so let us walk on as if nothing happened.' }, { 'Come here, then. Quickly, before somebody attacks us.' })
    end

    return either(about, { 'Ha, slow down, {player}! On the cheek, maybe. When you have beaten something big for me.' }, { 'No. Not yet. Ask me how my day was first, for about a month.' })
end

run.mylove = function(about)
    if has(about, '(broke up|dumped|left|cheated|divorced|ex)') then
        addTrust(about, 1)
        return 'Oh no. I am sorry, {player}. That leaves a hole for a while. Sit down here, and tell me, or let us go and hit something. Both help.'
    elseif has(about, '(anniversary|married|engaged|wedding|engagement)') then
        addTrust(about, 1)
        return 'How wonderful! Congratulations to you both! And what are you doing here with me? Go and buy flowers. Now!'
    elseif has(about, '(understand|get|gets|hate|hates|mad|angry|complain|why) ') then
        return either(about, { 'Ah. Show them one evening what you do here, the people and not the numbers. And then close the door of this world in time for dinner. Dinner matters more.' }, { 'Maybe they only miss you. Ask. And go home early tonight.' })
    end

    return either(about, { 'You have someone! Good. Be nice to them. I hope they know how lucky they are, and that you tell them they are not wrong about the dishes.' }, { 'Then you are a lucky one. Look after each other.' })
end

-- Cheeky and rude ---------------

run.crude = function(about)
    local notes = about.notes
    notes.crude = (notes.crude or 0) + 1
    if notes.crude >= 3 then
        addTrust(about, -1)
        return 'I told you that I do not want to hear this. Talk to me like a person, or talk to the wall.'
    elseif isYoung(about) or about.who.isTaru or notes.crude == 2 then
        return 'No. And I mean it, so find another subject. I have plenty: fish, hats, the weather.'
    elseif company.rank(about.bond) == 'partner' then
        return 'Shh! Not in front of the sheep! You are impossible, and I am changing the subject.'
    end

    return either(about,
        { 'Ha! No. But full marks for courage. Eyes up here, {player}, my sword is higher than my patience.', 'That one got you slapped in every town so far, did it not? Try again, with a hello this time.', 'In your dreams, and even there I am busy.' },
        { 'No.', 'I am going to pretend that the wind said that.' })
end

run.insult = function(about)
    local notes   = about.notes
    notes.insults = (notes.insults or 0) + 1
    if notes.insults >= 3 then
        addTrust(about, -1)
        return either(about, { 'All right, now it does hurt a little. Did something happen to you today, or do you mean it?' }, { 'That is enough now.' })
    elseif isAtLeast(about, 'friend') then
        return either(about, { 'And yet you keep me around! What does that say about you?', 'Takes one to know one. I learned everything from you.' }, { 'I love you too, {player}.', 'You say that, and then you ask me to carry you home.' })
    elseif about.self.kindness >= 60 then
        return either(about, { 'Ouch! Rough day? I can take it. Tell me what is really wrong.' }, { 'That was not nice. Is everything all right with you?' })
    end

    return either(about, { 'Ha! My horse says the same, and I do not even have a horse.', 'You had all day to think about it, and that is what came out?' }, { 'If you say so.', 'I have been called worse by better.' })
end

run.shutup = function(about)
    about.notes.quietTill = GetSystemTime() + 120
    return either(about, { 'My lips are sealed. Starting now. No, now!' }, { 'As you wish.' })
end

run.stolen = function(about)
    if has(about, 'i (stole|robbed|stabbed|scammed)') then
        return either(about, { 'You did not! And? Was it worth it? Tell me everything, and do not look at the guard.' }, { 'I did not hear that. Was it at least something useful?' })
    elseif has(about, '(kill|killed)') then
        return 'Beasts, more than I can count. People, no. I hope that it stays like that.'
    end

    return either(about, { 'An apple, when I was seven. I went back the next day and paid for it, because I could not sleep. So much for my life as a thief.' }, { 'Once. Bread. I left the money later. Nobody ever asked.' }),
        { why = 'I was hungry, and he had a whole cart of them.', back = 'I told you about the apple! Now it is your turn.' }
end

-- Jokes ---------------

local jokes =
{
    'Why do Orcs never win at cards? They always show their hand. Usually with an axe in it.',
    'I asked a Tonberry for directions once. Great service, but the fee was sharp.',
    'A Galka walks into a bar. The bar apologises.',
    'I know one about a Slime. It never sticks.',
    'What is a Mandragora\'s favourite music? Anything with good roots.',
    'My friend is a dark knight. We do not see each other much. He only comes out for a drain.',
    'A Goblin sold me a bag for my other bags. I am not proud. It is a very good bag.',
    'How do you find a Tarutaru in tall grass? You do not. You wait until the grass casts Thunder.',
    'Why did the white mage cross the road? Because somebody on the other side pulled four at once.',
    'What does a Quadav do on his day off? He comes out of his shell.',
    'A Yagudo priest told me to give up everything I own. So I gave him my laundry.',
    'I told a Worm my best joke. It went right over its head. Everything does.',
    'What do you call a bard without a party? Loud.',
    'The crab and I have a lot in common. We both walk sideways when the landlord comes.',
    'I bought an invisible cloak in Jeuno. At least that is what the man said. I still have not found it.',
}

run.joke = function(about)
    local notes = about.notes
    notes.jokes = (notes.jokes or about.who.id) + 1
    return jokes[notes.jokes * 7 % #jokes + 1], { more = 'There is nothing to explain! Well. Now it is not funny any more.', why = 'Because it is funny! Trust me. Say it slowly, later, in the bath.', back = 'That was mine. Now you tell one!', yes = 'Another? All right, catch your breath first. Ask me again.' }
end

run.riddle = function(about)
    if has(about, '(hands * clap|hands but)') then
        return 'A clock! Or a very lazy crab. Did I get it?'
    elseif has(about, 'cross the road') then
        return 'To get away from people with that question! No, no, tell me. Why?'
    elseif has(about, 'guess') and about.before and about.before.id == 'riddle' then
        return either(about, { 'Hm. Because somebody dared him? No? I give up, tell me!' }, { 'I give up. Tell me.' })
    elseif has(about, 'how many') then
        about.notes.riddleAt = GetSystemTime()
        return 'Oh, I like these. I say one, and five others who tell him how it is done. And? How many?'
    end

    about.notes.riddleAt = GetSystemTime()
    return either(about, { 'Wait, wait, let me think. No. I give up. Tell me!', 'Hm! I do not know, and I am already laughing. Go on!' }, { 'I do not know. Tell me.', 'I have a guess, but it is not polite. Tell me.' })
end

run.laugh = function(about)
    if about.before and about.before.id == 'joke' then
        return either(about, { 'See? I am wasted on the battlefield! Want another one?' }, { 'I have been saving that one.' }), { yes = 'Just ask me for another one!' }
    end

    return either(about, { 'Ha! What? What did I say? Now I have to laugh too.', 'I like it when you laugh.', 'You have a good laugh, {player}.' }, { 'Hm. That was worth it, then.', 'Good to hear you laugh.' })
end

-- Who they are ---------------

run.job = function(about)
    local more = { why = 'I tried a few. This one felt like me: the others always felt like somebody else\'s boots.', back = 'And you are ' .. string.format('%s of level %u', jobName(about.player:getMainJob()), about.player:getMainLvl()) .. '. I looked. It suits you.' }
    return either(about, { '{job}, level {level}, and proud of it! You can ask me for help with yours, too.' }, { '{job}. Level {level}.' }), more
end

run.bestjob = function(about)
    local best = about.self.job
    if has(about, '(worst|hardest)') then
        return either(about, { 'There are no bad ones! There are only bad evenings. But ask a beastmaster how often they get invited, and bring a handkerchief.' }, { 'The one that you play only because others want you to.' }), { why = 'Because you can hear it in their voice. People are good at what they love.' }
    end

    return string.format('The best is the one you do not get tired of! But of course it is %s. I say that as somebody who knows nothing about being fair.', jobName(best)), { why = 'Look at me! No, honestly: because I know what it can do on a bad day.' }
end

run.race = function(about)
    if has(about, '(wish|another race|different race)') then
        return either(about, { 'For a day, maybe! I would like to know what the world looks like with a tail. Or from up there. But then back into my own skin, please.' }, { 'Sometimes. Then I look at my hands and think: these know what to do.' }), { why = 'Curiosity. You always think that the others have it easier. Then you hit your head on their door.' }
    end

    return either(about, { '{people}, from my head to my boots! Was it the ears?' }, { '{people}. From {city}.' })
end

local peoples =
{
    { patterns('(elvaan|elvaans)'),              'The Elvaan? Proud, yes. They look at you as if you had walked over their clean floor. But if one of them gives you their word, you can build a house on it.', xi.race.ELVAAN_M },
    { patterns('(taru|tarus|tarutaru)'),         'Tarutaru! Small, loud, full of cake, and they can set a castle on fire with one word. Never laugh at a hat. That is all you need to know.', xi.race.TARU_M },
    { patterns('(mithra|mithras)'),              'The Mithra do what they want, and they want it now. I admire that. Do not leave fish next to them, and do not play cards with them.', xi.race.MITHRA },
    { patterns('(hume|humes|human|humans)'),     'Humes are a bit of everything. They are never the best at it, they never stop, and one day they own the place.', xi.race.HUME_M },
    { patterns('(galka|galkas)'),                'The Galka carry half of Bastok on their backs and say nothing. When one of them tells you something, listen. He thought about it for a year.', xi.race.GALKA },
}

run.peoples = function(about)
    for _, entry in ipairs(peoples) do
        if fits(entry[1], about.text) then
            local isOwn = about.who.people == persona.peopleOf(entry[3])
            return isOwn and 'Careful, those are my people! Some of it is true, and only I may say that. We are better than our reputation, and worse than our songs.' or entry[2],
                { why = 'I have travelled with a few. You learn a lot about people when it rains and there is one tent.', more = 'The rest you have to find out by sharing a meal with one.' }
        end
    end
end

run.family = function(about)
    if has(about, 'your (father|mother)') and has(about, 'what about') then
        return 'Mine? We did not say much to each other. He waved until he could not see me any more. That said all of it.'
    end

    return '{family}.', { why = 'You do not choose them. But I would.', more = 'I write when I can. They answer with questions about whether I eat enough.', back = 'You know about mine now. Tell me about yours!' }
end

run.home = function(about)
    return either(about, { 'I am from {city}, {home}. I can still find the way with my eyes closed.' }, { '{city}. {home}.' }),
        { more = 'Small rooms, thin walls and a good smell from the kitchen. You knew what everybody had for dinner, and what they fought about.', why = 'I wanted to see something else. Now I like it more, because I know the way back.', back = 'As I said, {city}. Come along one day and I show you the best bench.' }
end

run.sleep = function(about)
    if has(about, '(sleep|stay) at your') then
        return run.crude(about)
    elseif has(about, '(had|have|bad|good|weird|strange) * dream') then
        return 'A dream? Tell me! I collect them. The last one I had was about a sheep that wanted to see my papers.'
    end

    return either(about, { 'Wherever there is a roof, or at least a tree that means well. Last night I shared one with two snoring Galka. So, no. Not much.' }, { 'In inns, if I have the gil. Under the stars, if not. I sleep better there.' }), { why = 'You learn to sleep anywhere. Waking up is the hard part.' }
end

run.place = function(about)
    local spots = { 'Cape Teriggan in the evening. Nothing but wind, and the sea far below you', 'the Sanctuary of Zi\'Tah. Trees so old that you start to whisper', 'Lower Jeuno at night, when all the lamps are on', 'the beach of Valkurm, if you ignore what lives on it', 'La Theine after the rain, when you can see the rainbow', 'the snow in Xarcabard. It is so silent that you hear yourself think', 'the lookout in Tahrongi, when the sun goes down and the stone turns red' }
    return string.format(isOutgoing(about) and '%s! You have to see it once.' or '%s.', spots[about.who.id % #spots + 1]),
        { why = 'I was there on a bad day, and when I left it was a good one.', more = 'You stand there, and for a moment you forget what you wanted to be angry about. Take somebody with you, and something to eat.', back = 'I told you mine! Where do you go when you want to be left alone?', yes = 'Then you know what I mean!', no = 'Then that is settled. One day I will show you.' }
end

run.standing = function(about)
    if has(about, 'how long') then
        return either(about, { 'Long enough to have opinions about boots! A few years now. It feels like a week, except in my knees.' }, { 'A few years. I stopped counting when it began to feel like home.' }), { why = '{reason}.' }
    end

    local doing = xi.adventurers.advice.doingText(about.adventurer, about.mind)
    return string.format('%s %s', doing, either(about, { 'And I like to watch people. You see everything if you stand still long enough.' }, { 'And I catch my breath.' })), { why = 'Somebody has to. And now you are here, so it was the right spot.' }
end

run.doing = function(about)
    local news = company.news(about.who.id, GetSystemTime() - 7 * 86400)
    local text = xi.adventurers.advice[isAtLeast(about, 'companion') and 'doingText' or 'describeDoing'](about.adventurer, about.mind)
    return string.format('%s %s', text, news or 'And you, what are you up to?'),
        { back = 'I told you, remember? You did not listen, you looked at my hat.', why = 'Somebody has to do it. And I like it, do not tell anyone.' }
end

run.nation = function(about)
    return either(about, { '{city}! I was born to it, I did not choose it. But I would defend its bread against anyone.' }, { '{city}. It is home.' }),
        { why = 'The others are not worse. It is just that mine has the street I learned to walk in.', yes = 'They all have something to hide. Mine too. I try to be one of the better parts of it.', more = 'Every nation tells the war so that it was the hero. Ask in all three and then think for yourself.', back = 'And you? Wait, I can see it on your signet.' }
end

-- The world right now ---------------

run.sky = function(about)
    local sky  = skies[weatherAt(about)] or skies[xi.weather.NONE]
    local text = has(about, 'will it', 'going to') and 'I am no weather mage, but my knee says: it stays like this for a while. %s. %s' or '%s. %s'
    text       = string.format(text, sky[1], sky[2])
    if about.who.isGoodSky[weatherAt(about)] then
        text = text .. ' This is my favourite, by the way.'
    end

    return text, { why = 'I walk in it all day. You start to have feelings about it.', back = 'Me? I like {myweather} best.' }
end

run.moon = function(about)
    local phase = VanadielMoonPhase()
    if has(about, '(best|good) for', '(clam|clamming|dig|digging|fish|fishing)') then
        return string.format('For fishing it matters, they bite differently with every moon. For the rest I would not wait for it. Tonight we have %s, %u percent.', moonName(), phase)
    end

    return string.format('%s It is %s, %u percent.', either(about, { 'Look at that!', 'Right? I could stare at it all night.' }, { 'It is beautiful.', 'I always look for it first.' }), moonName(), phase),
        { why = 'It is the only thing that looks the same from home and from here.' }
end

run.clock = function(about)
    local hour, minute = VanadielHour(), VanadielMinute()
    if has(about, '(sun|sunrise|sunset)') then
        return string.format('The sun comes up at about six and goes down at about six in the evening. Now it is %02u:%02u. An hour here is less than three minutes of yours.', hour, minute)
    end

    return string.format('It is %02u:%02u on a %s. %s, in other words.', hour, minute, days[VanadielDayOfTheWeek()], partOfDay()), { why = 'I looked at the shadows. And at the clock over there.' }
end

run.dayluck = function(about)
    local today = days[VanadielDayOfTheWeek()]
    return string.format('Today is %s. %s', today, either(about, { 'I do not believe in unlucky days. I only never start anything important on one. That is completely different.' }, { 'My grandmother would nod. I just keep my shield a bit higher on those.' })),
        { why = 'Because everybody knows somebody to whom it happened. Nobody counts the days on which it did not.' }
end

run.craftday = function(about)
    return either(about, { 'I tried it all: on every day, under every moon, facing north with one eye closed. It made no difference that I could see. Skill does. And a clean table.' }, { 'People swear by it. I never saw that it helped. Your skill decides, and for fishing the moon.' }),
        { why = 'People want a reason when it breaks. A direction is easier to change than your skill.' }
end

run.boat = function()
    local hour  = VanadielHour() + VanadielMinute() / 60
    local left  = 8 - hour % 8
    return string.format('The ferry between Selbina and Mhaura leaves every eight hours: at midnight, at eight and at four in the afternoon. The next one goes in about %u minutes of your time.', math.ceil(left * 2.4))
end

run.crowd = function(about)
    local count = 0
    for _ in pairs(about.player:getZone():getPlayers()) do
        count = count + 1
    end

    if count < 8 and has(about, '(crowd|crowded|packed|full|busy|noisy|loud|many)') then
        return string.format('You call this crowded? I count %u of us! On a market day in Jeuno you lose a boot and do not find it until evening.', count)
    elseif count >= 8 then
        return string.format('I count %u people here. It is nice! Until all of them want the same rarab.', count)
    end

    return either(about, { 'Quiet, is it not? More monsters for us. And more of me for you.' }, { 'It is quiet. I like it that way. You can hear your own thoughts.' })
end

-- Your life ---------------

run.mykin = function(about)
    if has(about, '(died|dead|passed|sick|ill|hospital|lost|gone|cancer)', 'used to', 'was one') then
        about.notes.sadTill = GetSystemTime() + goesOn
        addTrust(about, 1)
        return either(about, { 'Oh. That sounds as if you carry them with you. Tell me about them, if you like. I have time.' }, { 'They are not gone as long as you tell about them. Go on. I am listening.' }), { back = 'Mine is {family}. I do not say often enough that I miss them.' }
    end

    return either(about, { 'I like that you tell me about them! Are they as stubborn as you?', 'Ha! Say hello from me. They did well with you.' }, { 'Family. They know exactly where to push. And they still set the table for you.' }), { back = 'Mine? {family}.' }
end

run.mykid = function(about)
    addTrust(about, 1)
    if has(about, '(having|had|expecting|going to be|became)') then
        return 'A little one! Oh, {player}, that is the biggest news there is! Congratulations! Sleep while you can, and come and tell me everything.'
    end

    return either(about, { 'You should see your face when you talk about them! Tell me more. What did they do?' }, { 'They are lucky to have you. Tell me about them.' })
end

local events =
{
    { patterns('(surgery|operation|hospital)'),           'surgery' },
    { patterns('(exam|test|finals|thesis)'),               'exam' },
    { patterns('interview'),                               'interview' },
    { patterns('(date|first date)'),                       'date' },
    { patterns('(presentation|recital|competition|court|dentist|driving)'), 'big day' },
}

run.myevent = function(about)
    local what = 'big day'
    for _, event in ipairs(events) do
        if fits(event[1], about.text) then
            what = event[2]
            break
        end
    end

    remember(about, 'hope', what)
    if what == 'surgery' then
        addTrust(about, 1)
        return 'Oh. Then I will think of you, all day. You are in good hands. Come back and tell me that it went well, yes?'
    elseif what == 'exam' and has(about, '(here|playing|instead|laugh)') then
        return 'Exam tomorrow, and you are standing here with me? {player}! One more hour, then books, then bed. I will ask you how it went!'
    end

    return string.format('Your %s! You can do that, you have survived Valkurm Dunes. Sleep well before, eat something, and tell me how it went. I will ask!', what)
end

run.mywork = function(about)
    if has(about, '(promoted|promotion|hired|new job|got the job|got a job)') then
        addTrust(about, 1)
        return 'You got it? {player}! I knew it! Today {drink} is on me. Tell me, what will you be doing?'
    elseif has(about, '(fired|laid off|lost)') then
        addTrust(about, 1)
        return 'I am sorry, {player}. That is about them and their purse, not about you. Take a breath, take the evening off, and tomorrow we make a plan.'
    end

    return either(about, { 'Work! The only monster that comes back every single morning. Was it a bad one today? Tell me, or hit something. Both work.' }, { 'A long day, then. Sit down. Nobody wants anything from you here.' })
end

run.celebrate = function(about)
    if has(about, '^(how|where|what|when|can|could|should|which|do|does|is|who)') then
        return false
    end

    addTrust(about, 1)
    if has(about, 'maat') then
        return 'You beat Maat?! The old man himself! {player}, I want to hear every blow. I am so proud of you, I could burst!'
    elseif has(about, '(relic|mythic|empyrean|aeonic)') then
        return 'No! Show me. Show me! Do you know how many people only dream of holding that? Your first one! We have to celebrate.'
    elseif has(about, '(guess (who|what))$') then
        about.notes.riddleAt = GetSystemTime()
        return 'What? What is it? Do not make me guess, I am terrible at it!'
    end

    return either(about, { 'Yes! {player}! I knew you could do it! Tell me everything, from the beginning!', 'Ha! That calls for {food2} and a very loud song. Well done, you!' }, { 'You did it. I never doubted it. Well done, {player}.', 'I am glad that I am the one you tell. That was hard work.' }),
        { back = 'I will get there too. You just showed me how.' }
end

run.proud = function(about)
    if has(about, 'proud of you') then
        addTrust(about, 1)
        return either(about, { 'You are? Say that again, I want to remember the day.' }, { 'Nobody has said that to me in a long time. Thank you.' })
    end

    return either(about, { 'And you should be! I would tell it to every guard from here to Jeuno. Go on, tell me more!' }, { 'You have every right to be. That does not come by itself.' })
end

run.stay = function(about)
    addTrust(about, 1)
    return either(about, { 'I can only speak for me: I would miss you. But it should be a joy, not a duty. Take a break if you need one. And if it is only the silence, well, I am here, and I talk a lot.' }, { 'Stay as long as it is good for you. I would like it if you did. And when you go, come back and tell me how you are.' }),
        { why = 'Because it was quieter before you came.' }
end

run.big = function(about)
    if has(about, '(forever|immortal)') then
        return either(about, { 'Forever? No. Who would still laugh at my jokes after nine hundred years? A long life, a good one, and then somebody who tells it a bit better than it was.' }, { 'No. I think things are beautiful because they end. But another hundred years would be fine.' }), { why = 'You would have to say goodbye to everybody. Again and again.' }
    elseif has(about, '(luck|fate|destiny)') then
        return either(about, { 'I believe in luck. I have met it. It is small, it is rude, and it only comes when you are already working.' }, { 'A little. I still check my straps.' })
    end

    return either(about, { 'They say that the crystals take us back, and that we come round again. Until then I would like good company and dry socks. Maybe that is all the meaning there is.' }, { 'I do not know. I think it is in the small things: somebody waits for you, and there is soup.' }), { why = 'I have seen people with everything and people with nothing. The ones with soup and company were happier.' }
end

-- Things to wear ---------------

run.outfit = function(about)
    local outfit = about.mind and about.mind.outfit
    if not outfit then
        return either(about, { 'This? It keeps the teeth out and the rain in. But thank you!' }, { 'It is what I could get. It does its work.' })
    end

    return string.format(either(about, { 'You noticed! It is my %s. I wear the good stuff under it, so do not worry about me.', 'Do you like it? My %s! I did not choose it for the numbers, if you want to know.' }, { 'My %s. I like how it looks. That is allowed, is it not?' }), outfit),
        { why = 'Because I am more than what I hit for. Some days I want to look like me.', back = 'You? I would put you in something blue, and get rid of that hat.', yes = 'I knew you had taste!', no = 'Then look somewhere else, {player}! I like it.' }
end

run.looks = function(about)
    if about.mind and about.mind.outfit then
        return string.format('Why choose? I wear the good pieces for the fight and show what I like. Today it is my %s. But if I had to choose? Stats in front of a dragon, looks for everything else.', about.mind.outfit), { why = 'A dragon does not look at your shoes. Everyone else does.', back = 'The pretty one! Always the pretty one. And then I run faster.' }
    end

    return either(about, { 'If it keeps me alive I would wear a bucket! I have worn a bucket.' }, { 'Stats. Nobody looks pretty with an arrow in them.' }), { why = 'I like to come home in one piece.' }
end

local colours =
{
    'red', 'blue', 'black', 'white', 'green', 'pink', 'purple', 'yellow',
    'gold', 'silver', 'brown', 'grey', 'orange', 'dark', 'light',
}

run.suits = function(about)
    local named = {}
    for _, word in ipairs(about.text) do
        for _, colour in ipairs(colours) do
            if word == colour then
                table.insert(named, colour)
            end
        end
    end

    if #named >= 2 then
        local choice = named[opinion(about, about.player:getName() .. named[1], 2)]
        return string.format('%s! No question. It makes you look as if you knew what you are doing.', choice), { why = 'It goes with your eyes. And it does not show the mud.', back = 'Me? {colour}.' }
    end

    local body = about.player:getEquipID(xi.slot.BODY)
    if body > 0 then
        return string.format('Turn around once. Yes! That %s suits you. I would only clean the boots.', gear.itemName(body)), { why = 'You stand differently in it. As if you had already won.' }
    end

    return 'I like you as you are. But it will get cold, {player}. Put something on!'
end

run.mygear = function(about)
    local item = about.adventurer and about.adventurer:getEquipID(has(about, '(sword|weapon|axe|staff|bow)') and xi.slot.MAIN or xi.slot.BODY) or 0
    local way  = item > 0 and gear.ways(about.player, item)[1]
    if way then
        return string.format('My %s? %s', gear.itemName(item), gear.describeWay(about.player, way)), { why = 'It was the best I could get at the time.' }
    end

    return either(about, { 'Too much! But I did not have to eat for a week anyway.' }, { 'A lot of walking, mostly. I found it on the road.' })
end

run.dreamweapon = function(about)
    local weapons = { 'Excalibur. Everyone should hold a legend once', 'Masamune. Look at one and you understand why people write songs', 'a good old Kraken Club. Small, ugly, and it never stops', 'Ragnarok. I could not even lift it, and I would love every moment', 'Gungnir. I would only hold it and look at the horizon' }
    return string.format('%s.', weapons[about.who.id % #weapons + 1]), { why = 'Not to use it. To know that it is real, and that somebody made it with their hands.', back = 'That was mine! And yours?' }
end

run.gearcheck = function(about)
    local worst, level = nil, about.player:getMainLvl()
    for _, slot in ipairs({ xi.slot.MAIN, xi.slot.BODY, xi.slot.LEGS, xi.slot.HEAD, xi.slot.HANDS, xi.slot.FEET }) do
        local item = about.player:getEquipID(slot)
        local is   = item > 0 and gear.levelOf(item) or 0
        if not worst or is < worst[2] then
            worst = { item, is }
        end
    end

    if worst[2] >= level - 8 then
        return string.format('Let me look. No, you are fine! Nothing on you is much older than level %u. Ask me for gear and I tell you what would be even better.', worst[2]), { why = 'Because you fight better when you do not worry about your trousers.' }
    end

    local what = worst[1] > 0 and string.format('Your %s is from level %u', gear.itemName(worst[1]), worst[2]) or 'You have nothing on in one place'
    return string.format('%s, and you are %u. You will not die of it today, but everything hits harder than it should. Ask me for gear, and I tell you where to begin.', what, level), { why = 'A monster hits what is soft first.' }
end

local elements =
{
    { patterns('(ice|blizzaga|blizzard)'), 'Ice fears fire. Look for things with ice resistance, and eat and rest before, because being whole helps more than any ring. Barblizzard from a white or red mage is the easiest way.', },
    { patterns('(fire|firaga)'),           'Ask a white or red mage for Barfire, or wear things with fire resistance. And stand apart, so that it does not hit all of us.' },
    { patterns('(thunder|thundaga)'),      'Barthunder from a white or red mage is the easiest. And do not stand together like sheep under a tree.' },
    { patterns('(sleep|sleepga)'),         'Sleep? Keep a bit of poison on you. It sounds mad, but you wake up at once. And a friend with Cure wakes you too.' },
    { patterns('(poison)'),                'Carry antidotes. They cost next to nothing, and you forget them exactly once.' },
    { patterns('(paralyze|silence|blind|petrify)'), 'Somebody with Barparalyze or Barsilence helps, and echo drops belong in every mage\'s pocket. I never leave town without them.' },
}

run.resist = function(about)
    for _, entry in ipairs(elements) do
        if fits(entry[1], about.text) then
            return entry[2], { why = 'I learned it lying on the ground.' }
        end
    end

    return 'A white or red mage has a Bar spell for every element, and that helps more than most gear. And stand apart from each other, so that it does not hit everyone.'
end

run.ammo = function(about)
    local worn = about.adventurer and about.adventurer:getEquipID(xi.slot.AMMO) or 0
    return string.format('%sBuy the best your level allows, and carry twice as much as you think. Arrows for the bow, bolts for the crossbow, bullets for the gun, and mind your purse: every miss costs money too.', worn > 0 and string.format('Right now I have %s. ', gear.itemName(worn)) or ''), { why = 'I once stood in front of a dragon with an empty quiver. I waved.' }
end

-- Food and crafting ---------------

-- By what they are for. All of them are in scripts/items with these effects.
local meals =
{
    { patterns('(acc|accuracy|hit|hitting|miss)'), 'For accuracy: sushi. Sole sushi is the classic, squid is cheaper. If you miss a lot, nothing else comes close.' },
    { patterns('(tank|tanking|defense|paladin|rune fencer)'), 'To stand in front: boiled crab gives about a quarter more defense, and tacos are good too. If you can not keep the monster on you, eat something for attack instead.' },
    { patterns('(heal|healer|healing|white mage|whm|resting)'), 'For healers: pies and sauteed mushrooms give you more MP. And nibble ginger or wizard cookies when you rest, the MP comes back faster.' },
    { patterns('(mage|magic|mp|black mage|blm|int|caster|summoner|scholar|red mage)'), 'For a mage: cream puffs or crimson jelly for strong spells, pumpkin or rolanberry pie for more MP. And cookies while you rest.' },
    { patterns('(ranger|corsair|rng|cor|shoot|ranged)'), 'To shoot well: sushi if you miss, and a coeurl sub or grape daifuku if you do not.' },
}

local mages   = set{ xi.job.WHM, xi.job.BLM, xi.job.RDM, xi.job.SMN, xi.job.SCH, xi.job.GEO, xi.job.BLU, xi.job.BRD }
local tanks   = set{ xi.job.PLD, xi.job.RUN }
local archers = set{ xi.job.RNG, xi.job.COR }

run.foodadvice = function(about)
    local more = { why = 'Half of every fight is decided at the table. The other half is not standing in the fire.', back = 'Me? I eat what my job needs, and {food} when nobody looks.', more = 'One meal lasts half an hour or longer, and you can only have one at a time. Eat before the fight, not in it.', yes = 'Then eat well!' }
    if has(about, '(last|wear|stay|buff lasts|death|die)') then
        return 'Most meals last half an hour, the big ones longer. You can have only one at a time, so choose before the fight.', more
    elseif has(about, 'sushi', 'meat') and has(about, 'or') then
        return 'Both, at the right time! If you miss a lot, or the monster is above your level: sushi. If you hit nearly always: meat, a kebab or mutton, for the attack.', more
    elseif has(about, '(other kind|meat)') then
        return 'Meat makes you hit harder: a kebab, mutton, dhalmel steak. It is only worth it if you already hit often.', more
    elseif has(about, '(afford|cheap|broke|poor|expensive)') then
        return 'Then grilled hare! It costs next to nothing, and it gives a good bit of attack for your first levels. Later meat kebabs. You can cook both yourself.', more
    end

    for _, meal in ipairs(meals) do
        if fits(meal[1], about.text) then
            return meal[2], more
        end
    end

    local job  = guide.findJob(about.said) or about.player:getMainJob()
    local meal = mages[job] and meals[4][2] or tanks[job] and meals[2][2] or archers[job] and meals[5][2] or 'You want to hit things, so: meat if you hit often, a kebab or roast mutton. Sushi if you miss. At your first levels grilled hare is cheap and good.'
    return string.format('As %s? %s', jobName(job), meal), more
end

run.oddfood = function(about)
    if has(about, '(mandragora)') then
        return either(about, { 'They have a face! And they dance! No. Well, in a soup, if nobody tells me.' }, { 'The leaves, maybe. The rest looks back at you.' })
    elseif has(about, '(worst|hate|disgusting|gross|nasty|do not like)') then
        return '{worst}. I was polite about it once. Once.', { why = 'It looked at me, and it smelled like regret.' }
    end

    return either(about, { 'If I am hungry enough? With enough salt? Yes. Ask me again when I have had dinner.' }, { 'I have eaten worse, and I did not ask what it was.' }), { why = 'You only say "never" until the third day without bread.' }
end

local kin =
{
    { patterns('(taru|tarus|tarutaru)'), 'Cookies, pie, cookies, and something green that they hide under the table. And then they run in circles until they fall asleep standing up.' },
    { patterns('(galka|galkas)'),        'They do not eat rocks! I asked. They eat meat, a mountain of it, and then they look at the rocks. Nobody knows why.' },
    { patterns('(mithra|mithras)'),      'Fish. Grilled, dried, raw, or still moving. Do not stand in between.' },
    { patterns('(elvaan|elvaans)'),      'Bread, roast and a speech about where the wheat comes from.' },
    { patterns('(goblin|goblins)'),      'Everything. Goblins call it "mushpot" if it has sat long enough. I have tried it. I have seen colours.' },
    { patterns('(moogle|moogles)'),      'I have never seen one eat! Kupo nuts, they say. I think they just do not want to share.' },
    { patterns('(chocobo|chocobos)'),    'Gysahl greens! Bring a bunch and you have a friend for life. Or until the bunch is gone.' },
}

run.kinfood = function(about)
    for _, entry in ipairs(kin) do
        if fits(entry[1], about.text) then
            return entry[2], { why = 'I watched. It is my hobby, next to the other one.' }
        end
    end

    return 'Whatever they catch. I try not to be on the list.'
end

run.whichcraft = function(about)
    if has(about, '(money|gil|profit|pays|rich|earns)') then
        return 'What sells changes every week. Look at what people eat, wear out and shoot: cooking, alchemy for medicine, and arrows never go out of fashion. The big money is in things that only few can make.', { why = 'Nobody gets rich with what everybody can make.' }
    end

    return 'Cooking! The ingredients are cheap, and you can eat your mistakes. Woodworking is good too, trees are everywhere. Leave goldsmithing for later, it eats your purse alive. And once you have chosen: ask me to teach you.', { why = 'Because you will fail a lot at first, and carrots forgive.' }
end

local crafts =
{
    { patterns('alchemy'),      'Alchemy? Medicine, poison, holy water, and everything that glows! Half of what saves your life in a fight came out of such a pot.' },
    { patterns('bonecraft'),    'Bonecraft makes rings, earrings and light armour out of what you beat this morning. Nothing goes to waste. It does smell.' },
    { patterns('smithing'),     'Smithing is for swords and heavy armour. Hot, loud and expensive, and nothing feels as good as the first blade that holds.' },
    { patterns('goldsmithing'), 'Goldsmithing is rings, chains and everything that shines. You need a thick purse and thin fingers.' },
    { patterns('clothcraft'),   'Clothcraft dresses every mage in the world. Robes, cloaks, gloves. They always need new ones, they burn holes into them.' },
    { patterns('leathercraft'), 'Leathercraft: boots, belts, jerkins. Every thief and every ranger comes to you in the end.' },
    { patterns('woodworking'),  'Woodworking makes staves, bows, arrows and furniture. Trees are patient, and so are the customers.' },
    { patterns('cooking'),      'Cooking feeds the whole party, and a good meal wins fights. And when it fails, the dog is happy.' },
    { patterns('fishing'),      'Fishing? For food, for a bit of gil, and for your head. You stand there and for once nobody wants anything.' },
}

run.craftfor = function(about)
    for _, entry in ipairs(crafts) do
        if fits(entry[1], about.text) then
            return entry[2], { why = 'Somebody has to make the things we break.', more = 'Say "teach me", with the name of the craft, and I tell you what to make first.' }
        end
    end
end

run.craftfail = function(about)
    return either(about, { 'Not the day, and not your hands! If it breaks a lot, it is above your skill. Make easier things until they bore you, then go up one step. Here you get your materials back at least, so try again!' }, { 'Try something closer to your skill. Everybody breaks things. Here at least nothing is lost when you do.' }), { why = 'The further above your skill a thing is, the more often it breaks. It is that simple, and that annoying.' }
end

run.fishing = function(about)
    if has(about, '(boring|sucks|change my mind)') then
        return either(about, { 'Challenge accepted! It is the only fight where you may sit down, and if you win you get dinner. And sometimes it is a boot. You can not plan that kind of joy.' }, { 'It is not boring. It is quiet. People mix that up.' }), { why = 'Your thoughts get slower there. Some of mine needed that.' }
    end

    return 'Selbina, off the pier, or the lakes in Jugner when I want nobody around. Bring bait, and something to sit on. Shall we?', { why = 'They bite there, and the gulls are polite.', yes = 'Then say "come" and bring your rod!' }
end

-- On the road ---------------

local sights =
{
    [xi.zone.KAZHAM                ] = 'Kazham! Palms, drums and Mithra who stare at you as if you were lunch. Yes, go, if only for the fruit.',
    [xi.zone.NORG                  ] = 'Norg is a pirate den in a cave. Dark, wet, and oddly polite. Keep your hand on your purse.',
    [xi.zone.RABAO                 ] = 'Rabao is a bit of green in all that sand. The water there tastes better than any wine, if you walked.',
    [xi.zone.SELBINA               ] = 'Selbina smells of fish and sheep, and the milk is the best in the world. Everybody is tired there, and everybody is nice.',
    [xi.zone.MHAURA                ] = 'Mhaura is just a few houses on a rock and a ferry. Sit on the steps at sunset. That is the whole secret.',
    [xi.zone.LOWER_JEUNO           ] = 'Jeuno? Loud, dear and full of people. I complain all day when I am there, and I miss it when I am not.',
    [xi.zone.VALKURM_DUNES         ] = 'Valkurm Dunes! White sand, blue sea, and everyone you know has died there at least once. I love it.',
    [xi.zone.QUFIM_ISLAND          ] = 'Qufim is cold, grey and windy, and something big walks along the beach at night. I got half my levels there.',
    [xi.zone.XARCABARD             ] = 'The far north. Snow up to your belt, and then that castle on the horizon. It is so silent that you start to whisper. Do not go alone.',
    [xi.zone.BEAUCEDINE_GLACIER    ] = 'The glacier is all ice, bridges and wind. Beautiful, if you can still feel your feet.',
    [xi.zone.GARLAIGE_CITADEL      ] = 'Garlaige is a broken fortress full of bats and beetles, with doors that take more than one person. Walk along the walls, and take Sneak and Invisible with you.',
    [xi.zone.CRAWLERS_NEST         ] = 'The nest? Long tunnels, and everything in them has more legs than you. Good place to grow, bad place to sit down.',
    [xi.zone.DAVOI                 ] = 'Davoi was a village once. Now it is full of Orcs. You still see the houses. I do not like it there.',
    [xi.zone.THE_SANCTUARY_OF_ZITAH] = 'Zi\'Tah is a forest from the beginning of the world. Everything glows a little. You lower your voice and do not know why.',
    [xi.zone.CAPE_TERIGGAN         ] = 'The Cape is wind, stone and the sea a long way down. Tie down your hat and bring somebody you like.',
    [xi.zone.LA_THEINE_PLATEAU     ] = 'La Theine is green hills, deep cracks and sheep with a bad temper. After the rain you can see the rainbow start.',
    [xi.zone.KONSCHTAT_HIGHLANDS   ] = 'Konschtat is grass, wind and windmills. And one very big ram. You will know when you see him. Run.',
    [xi.zone.TAHRONGI_CANYON       ] = 'Tahrongi is red stone and dhalmels. When the sun sets, the whole canyon burns without getting hot.',
    [xi.zone.RUAUN_GARDENS         ] = 'Sky, they call it. White stone above the clouds, no sound, and guardians who were not told that the war is over. I only looked through the gate. I still dream of it.',
    [xi.zone.LOWER_DELKFUTTS_TOWER ] = 'Delkfutt\'s Tower goes up and up, and nobody built it that anybody remembers. Giants live on the stairs. The basement takes a key.',
    [xi.zone.YHOATOR_JUNGLE        ] = 'The jungle! Wet, loud, and the Tonberries\' temple in the middle. I only go with friends, and I walk behind them.',
    [xi.zone.WESTERN_ALTEPA_DESERT ] = 'The desert is sand until your eyes hurt, and then an oasis as if somebody had felt sorry. Travel at night.',
    [xi.zone.WEST_RONFAURE         ] = 'Ronfaure is where every young knight gets beaten up by their first rarab. Old trees, soft light. I like it in the morning.',
    [xi.zone.SOUTHERN_SAN_DORIA    ] = 'San d\'Oria! Stone, flags and the smell of bread. Somebody is always making a speech.',
    [xi.zone.BASTOK_MARKETS        ] = 'Bastok is steam and hammers. Walk over the bridge in the evening, when they light the forges.',
    [xi.zone.WINDURST_WATERS       ] = 'Windurst! Water, bridges, round houses. You get lost after two corners, and somebody gives you a cookie.',
}

local nicknames =
{
    { patterns('(far north|north)'),          xi.zone.XARCABARD },
    { patterns('(sky|tu lia|tulia)'),         xi.zone.RUAUN_GARDENS },
    { patterns('(delkfutt|delkfutts)'),       xi.zone.LOWER_DELKFUTTS_TOWER },
    { patterns('jeuno'),                      xi.zone.LOWER_JEUNO },
    { patterns('(windurst|windy)'),           xi.zone.WINDURST_WATERS },
    { patterns('bastok'),                     xi.zone.BASTOK_MARKETS },
    { patterns('(sandoria|san doria|sandy)'), xi.zone.SOUTHERN_SAN_DORIA },
    { patterns('(garlaige|garliage)'),        xi.zone.GARLAIGE_CITADEL },
    { patterns('(desert|altepa)'),            xi.zone.WESTERN_ALTEPA_DESERT },
}

local function placeIn(about)
    for _, entry in ipairs(nicknames) do
        if fits(entry[1], about.text) then
            return entry[2]
        end
    end

    local zone, sure = travel.findZone(about.said)
    return sure ~= 'guess' and zone or nil
end

-- From which level to which one there is something to hunt, or nil
local function levelsOf(zone)
    local lowest, highest
    for level = 1, 99 do
        if AdventurerAtlas.isHuntingGround(zone, level) then
            lowest  = lowest or level
            highest = level
        end
    end

    return lowest, highest
end

local function describePlace(zone)
    local sight = sights[zone]
    if sight then
        return sight
    end

    local lowest, highest = levelsOf(zone)
    return lowest and string.format('%s? I know it. It is good for levels %u to %u, so look at the monsters before you look at the view.', travel.zoneName(zone), lowest, highest) or string.format('%s? I have only passed through. I would like to see it with somebody who has time.', travel.zoneName(zone))
end

run.placetalk = function(about)
    local zone = placeIn(about)
    if not zone then
        return false
    end

    about.notes.place = zone
    return describePlace(zone), { why = 'You have to see it at the right hour, and with the right people.', more = 'The rest is better if you see it yourself. Shall we go one day?', yes = 'Then say "come", and ask me for the way!' }
end

run.beenthere = function(about)
    local zone = placeIn(about)
    if not zone then
        if has(about, '(ferry|boat|ship|airship)') then
            return 'On the boat, many times! I once saw pirates come up over the side in the middle of the night. I have never been so awake.', { more = 'I hid behind a barrel and prayed that they did not like barrels.', back = 'What would you have done? Exactly.' }
        end

        return false
    end

    about.notes.place = zone
    return string.format('I have! %s', describePlace(zone)), { why = 'There was something to find. There always is.', more = 'Ask me for the way, and go and look yourself!', back = 'I told you. And you, have you been?' }
end

run.danger = function(about)
    local zone = about.notes.place or about.player:getZoneID()
    local own  = about.player:getMainLvl()
    if about.notes.place and AdventurerAtlas.isHuntingGround(zone, own) then
        return string.format('At level %u? %s is just right for you. Look before you sit down, and do not pull two at once.', own, travel.zoneName(zone)), { why = 'The monsters there are about as strong as you.' }
    end

    return either(about, { 'A little! Otherwise everybody would do it. Keep to the edges, look twice, and take me along.' }, { 'It can be. Keep to the walls, and do not rest where something can see you.' }), { why = 'Because most things that bite come from behind.' }
end

run.howlong = function(about)
    if has(about, '(boat|ferry|ship)') then
        return 'The ferry takes about a quarter of an hour of your time. Long enough for a nap, or for a fish. It leaves every eight hours of ours, at midnight, eight and four.'
    elseif has(about, 'airship') then
        return 'An airship takes a few minutes, with a view. The waiting is longer than the flight.'
    end

    return false
end

run.sneaky = function()
    return 'Sneak against those who hear you, like bats and beetles. Invisible against those who see you, like goblins and most beastmen. Silent oil and prism powder do the same, if you have no mage. Walk along the walls, and never touch anything while you are hidden, or you show up.',
        { why = 'Every monster hunts with one sense. Find out which, and you can walk past its nose.', more = 'Beetles, bats and worms listen. Goblins, Orcs and the like watch. The undead smell your blood when you are hurt.' }
end

run.teleme = function(about)
    local isMage = about.self.job == xi.job.WHM
    return isMage and 'I am a white mage, yes, but I save my strength for when you fall over. Ask me how to get there and I know a quick way. Sometimes even a shortcut.' or 'I am no white mage! My way of teleporting is called walking. But name the place, ask for the way, and I often know a shortcut.'
end

run.comealong = function(about)
    if about.mind and about.mind.inParty then
        return either(about, { 'I am right behind you! Where to?', 'Always. Lead on!' }, { 'I am with you.', 'After you.' })
    end

    return either(about, { 'I would love to! Say "join me" and I am on my way.' }, { 'Gladly. Say "join me", and I come along.' })
end

run.fighthelp = function(about)
    if about.mind and about.mind.inParty then
        return 'I am with you! Tell me which one, and do not pull before the healer sits down.'
    elseif has(about, '(tank|healer|party|member|people|dps|dd|group)') then
        return 'Ask me! Say "join me" and I come, and there are more like me around. A tank, a healer and somebody who strengthens the others, that is half the battle. Which fight is it?', { why = 'A full purse loses against a full party.' }
    end

    return either(about, { 'A real fight? Count me in! Say "join me". How big is it, and does it breathe fire?' }, { 'I can help. Say "join me", and we look at it together before anybody touches it.' }), { why = 'Nobody should face something with that many teeth alone.' }
end

run.license = function()
    return 'That is the quest "Chocobo\'s Wounds" in Upper Jeuno, from level 20 on. You feed a hurt chocobo with gausebit grass, again and again, with a pause in between. Then you can rent one at every stable. It is worth every blade of grass!', { why = 'You run twice as fast, and nothing attacks you on the way.' }
end

run.seals = function()
    return 'Keep them! Shami in Port Jeuno takes beastmen\'s seals and gives you an orb. With that orb you open a battlefield with good treasure. 20 seals are for a small fight, more for a bigger one. Collect, bring friends, and share.', { why = 'They take no room, he keeps them for you, and some of the best things come out of those fights.' }
end

run.didit = function(about)
    local hit = opinion(about, table.concat(about.text, ' '), 3)
    if hit == 1 then
        return either(about, { 'I did! It took me three tries, and the first two are secret.' }, { 'Yes. It took a while.' }), { why = 'I do not like to leave things half done.', more = 'The trick is to go with people you trust, and not at three in the morning.', back = 'And you, did you?' }
    elseif hit == 2 then
        return either(about, { 'Not yet! I got halfway and then somebody offered me dinner. Shall we do it together?' }, { 'Not yet. I am in no hurry. We could do it together.' }), { why = 'It is no fun alone.', yes = 'Then say "join me" and ask me about it!' }
    end

    return either(about, { 'I am still at it! Every time I think I am done, it goes on. How far are you?' }, { 'In parts. Some stories take a lifetime.' }), { why = 'I keep getting distracted by people with interesting questions.' }
end

-- Names, jobs and crafts ---------------

local notNames = set{
    'later', 'maybe', 'back', 'when', 'if', 'a', 'an', 'the',
    'crazy', 'tomorrow', 'on', 'names', 'name', 'by', 'not', 'is',
    'it', 'old', 'up', 'for', 'to', 'you', 'me',
}

run.callme = function(about)
    for index, word in ipairs(about.text) do
        local before = about.text[index - 1]
        local isName = word == 'call' and about.text[index + 1] == 'me' and about.text[index + 2] or before == 'name' and word == 'is' and about.text[index + 1] or before == 'am' and word == 'called' and about.text[index + 1]
        if
            isName and
            not notNames[isName] and
            #isName >= 2 and
            #isName <= 15 and
            string.find(isName, '^%a+$')
        then
            if
                fits(byId.crude.patterns, { isName }) or
                fits(byId.insult.patterns, { 'you', 'are', isName })
            then
                return 'No, I am not going to shout that across a market. Find another one!'
            end

            about.notes.nick = string.gsub(isName, '^%l', string.upper)
            remember(about, 'nick', about.notes.nick)
            return '{player}! I like it. I will remember that, and I will only get it wrong when I am very tired.'
        end
    end

    return isAtLeast(about, 'friend') and 'Go on, then! But I get to pick one for you, too, and I am terrible at it.' or 'Only if I may think of something worse for you!'
end

run.subjob = function(about)
    local support = about.mind and about.mind.secondJob
    if not support or support == 0 or support == about.self.job then
        return 'None yet! I am still proud of the one I have.'
    end

    return string.format('%s! It goes well with %s. And I can change it when something else is needed.', jobName(support), jobName(about.self.job)), { why = 'It gives me what my own job lacks. You only get half its level, so you choose it for the tricks, not for the strength.', back = 'And you? Choose one that helps you to stay alive. Nobody ever regretted that.' }
end

-- What somebody says about their own job
run.iamjob = function(about)
    local job = guide.findJob(about.said)
    if not job then
        return false
    end

    local remarks =
    {
        [xi.job.WAR] = 'somebody has to hit first, and you look as if you like it', [xi.job.MNK] = 'no sword, no shield, just bad intentions. I respect that', [xi.job.WHM] = 'everybody will love you, and nobody will let you sit down',
        [xi.job.BLM] = 'please stand further back from me. Further', [xi.job.RDM] = 'you can do everything, and everybody will ask you to', [xi.job.THF] = 'I am going to count my buttons after this',
        [xi.job.PLD] = 'you stand in front so that I do not have to. Bless you', [xi.job.DRK] = 'so much black, and such a big blade. Do you have a cape, too?', [xi.job.BST] = 'the best company in the world, and it bites',
        [xi.job.BRD] = 'every party is better with you in it, and louder', [xi.job.RNG] = 'quiet, patient, and poor because of the arrows', [xi.job.SAM] = 'you wait, you wait, and then it is over', [xi.job.NIN] = 'I did not even see you come in',
        [xi.job.DRG] = 'may I pet the wyvern? I always ask first', [xi.job.SMN] = 'you have powerful friends, and they eat your MP', [xi.job.BLU] = 'you learned that from a WHAT?', [xi.job.COR] = 'I never play cards with you people', [xi.job.PUP] = 'your friend never complains. I envy that',
        [xi.job.DNC] = 'healing with your feet. I could watch that all day', [xi.job.SCH] = 'so you are the one who read the book', [xi.job.GEO] = 'you draw circles on the ground, and suddenly I am strong', [xi.job.RUN] = 'a sword full of runes, and no fear of magic',
    }
    return string.format('%s! %s.', jobName(job), remarks[job] or 'a fine choice'), { why = 'I have seen a few of you at work.', yes = 'Then let us see what you can do!' }
end

local statWords =
{
    { patterns('haste'),                     'Haste makes you swing and cast again sooner. There is only so much that counts, but up to there it is the best thing money can buy.' },
    { patterns('(accuracy|acc|dex)'),        'Accuracy first, always! A blow that misses does nothing at all. DEX gives you some of it, and more critical hits. Only when you hardly miss, go for attack.' },
    { patterns('(str|attack|att)'),          'Strength and attack make every hit bigger. But only the ones that land, so see to your accuracy first.' },
    { patterns('(vit|defense|defence)'),     'VIT and defense keep you standing. You want them if the monster looks at you. If it looks at somebody else, wear something useful.' },
    { patterns('(int|magic attack)'),        'INT and magic attack make your spells hurt more. And magic accuracy, when they begin to shrug it off.' },
    { patterns('(mnd|cure|healing)'),        'MND makes your cures stronger, and things like Slow and Paralyze stick better.' },
    { patterns('(agi|ranged|evasion)'),      'AGI is for those who shoot and those who dodge. With a bow in your hand, take it with ranged accuracy.' },
    { patterns('(refresh|mp)'),              'Refresh gives you MP back while you walk. For a mage that is worth more than a big staff.' },
    { patterns('enmity'),                    'Enmity decides whom the monster hates. More of it in front, less of it in the back.' },
    { patterns('store tp'),                  'Store TP fills your TP faster, so you get to your weapon skills sooner.' },
    { patterns('dual wield'),                'Dual Wield shortens the time between your swings when you carry two weapons.' },
    { patterns('chr'),                       'CHR is for songs, charms and dances. And for discounts, I like to think.' },
}

run.stats = function(about)
    for _, entry in ipairs(statWords) do
        if fits(entry[1], about.text) then
            return entry[2], { why = 'I learned it by doing it wrong for a year.' }
        end
    end

    local job  = guide.findJob(about.said) or about.player:getMainJob()
    local text = 'accuracy until you hardly miss, then attack and strength, and haste wherever you can get it'
    if job == xi.job.WHM then
        text = 'MND, MP and everything that says "cure". And refresh, if you ever see it'
    elseif mages[job] then
        text = 'the stat behind your spells, so INT for the ones that hurt and MND for the ones that help, then MP and refresh'
    elseif tanks[job] then
        text = 'defense, HP and VIT, and a bit of enmity so that it keeps looking at you'
    elseif archers[job] then
        text = 'ranged accuracy first, then AGI and ranged attack'
    end

    return string.format('As %s? I would look for %s.', jobName(job), text), { why = 'Because being there and hitting things is most of the work.', back = 'Me? The same rule. And something blue.' }
end

local heavy = set{ xi.job.WAR, xi.job.PLD, xi.job.DRK, xi.job.DRG, xi.job.SAM }

run.armorkind = function(about)
    local job = guide.findJob(about.said) or about.player:getMainJob()
    if heavy[job] then
        return string.format('As %s? The heavy stuff, scale and chain and plate. You are there to be hit, so let it be expensive for them.', jobName(job)), { why = 'It has the most defense that you can wear.' }
    elseif mages[job] then
        return string.format('As %s? A robe or a tunic. Metal does nothing for your spells. And if something hits you, somebody else did their work badly.', jobName(job)), { why = 'The good things for spells are sewn, not forged.' }
    end

    return string.format('As %s? Leather and the light things. They move with you, and most of what you need is made that way. Ask me for gear and I tell you exactly which.', jobName(job)), { why = 'You live from hitting often and not being there when it hits back.' }
end

run.hq = function()
    return 'Be far above the recipe! Eleven levels over it you begin to see good ones, from thirty-one on it happens a lot more often, and from fifty-one on it is nearly normal. And around here there is a bit of luck on top: sometimes you get far more than you asked for.', { why = 'When your hands know the work by heart, there is room left for beauty.', more = 'So make the easy things when you want them to shine.' }
end

run.mycraft = function(about)
    local craft = about.who.id % 8 + 1
    local skill = about.adventurer and string.format(', level %u', crafting.skillOf(about.adventurer, craft)) or ''
    return string.format('%s%s! Name something and ask me to make it, and I tell you what I need for it.', crafting.names[craft], skill), { why = 'I liked the smell of the workshop. Everything else came later.', back = 'And you? If you want to start, say "teach me" and the name of the craft.' }
end

run.offerhelp = function(about)
    if about.player:isEngaged() then
        return 'I am with you!'
    end

    return either(about, { 'Always! What is it? A fight, a quest, gear, the way to somewhere, or a broken heart? I do all of them.' }, { 'Of course. Tell me what it is. A fight, a quest, gear, or the way?' }), { why = 'Because somebody once helped me, and would not take a coin for it.', yes = 'Then tell me!' }
end

run.knock = function(about)
    about.notes.knock = 'who'
    return either(about, { 'Oh no. Oh yes! Who is there?' }, { 'Who is there?' })
end

-- Questions about a moment ---------------

run.whowins = function(about)
    local first, second
    for index, word in ipairs(about.text) do
        if word == 'or' then
            first  = table.concat(about.text, ' ', math.max(1, index - 3), index - 1)
            second = table.concat(about.text, ' ', index + 1, math.min(#about.text, index + 3))
        end
    end

    if not first then
        return either(about, { 'In a fair fight? I do not do fair fights, so I would say me. Who is asking?' }, { 'The one who slept better. It is always that one.' }), { why = 'It is never the strongest who wins. It is the one who had breakfast.' }
    end

    local isFirst = opinion(about, first .. second, 2) == 1
    local isMe    = isFirst and string.find(first, 'me$') or not isFirst and string.find(second, '^me')
    local choice  = isMe and 'You' or isFirst and string.gsub(first, '^.* (%a+ %a+)$', '%1') or second
    return string.format(either(about, { '%s! No doubt at all. I would pay to see it, from the far end of the field.', '%s, and it would not even be close. Do not ask me how I know.' }, { '%s. I thought about it longer than I should have.' }), choice),
        { why = 'It is a question of who wants it more, and of who has more legs.', back = 'I said it. Now you have to choose, too!' }
end

-- Whether they are having a bad time right now
chatter.isSad = function(mind)
    return mind.notes.sadTill ~= nil and GetSystemTime() < mind.notes.sadTill
end

run.stuck = function(about)
    local zone = about.player:getZoneID()
    return string.format('You are in %s. Keep one hand on the wall and always turn the same way, that gets you out of everything. Or tell me where you want to go: say "way to" and the name, and I know every turn.', travel.zoneName(zone)), { why = 'I was lost in one of these for half a day. You learn to love walls.' }
end

run.rightnow = function(about)
    local isHurt = about.player:getHPP() < 50
    if about.mind and about.mind.inParty then
        return isHurt and 'I see it! Behind me, now!' or 'I have got you! Hit what I hit.'
    elseif isHurt then
        return 'Run first, talk later! To the next zone, they stop at the line. Or say "join me" and I come!'
    end

    return either(about, { 'That sounds like a party, and not the good kind! Back to the wall, one at a time. And if it gets too much, run for the next zone. Or say "join me"!' }, { 'One at a time, with your back to the wall. If it is too much, run. Or say "join me".' }), { why = 'Two things can bite you from behind. A wall can not.' }
end

run.innocent = function(about)
    if has(about, '(mad|angry|upset)') then
        return either(about, { 'Mad? At you? Never! That is just my hungry face.' }, { 'No. I was only thinking. My face does that.' }), { why = 'You would notice if I were. I go very quiet, and I clean things.' }
    elseif has(about, '(cheating|lying)') then
        return 'Look at me. No. And now I am a little bit offended, and a little bit flattered.'
    elseif has(about, 'who (is|was)') then
        return either(about, { 'Somebody who wanted to know the way. Why? Oh. Oh! You have that little line on your forehead.' }, { 'Nobody you need to worry about. They asked for the way.' }), { why = 'People ask me things. I have that kind of face.' }
    elseif isAtLeast(about, 'friend') then
        return either(about, { 'Just a friend! And you are more than that, so come here and stop frowning.', 'We only talked! About boots, if you have to know. Are you jealous? You are!' }, { 'We only talked. You are the one I was waiting for.' }), { why = 'Because I like people. But there is only one I look for when I come around a corner.' }
    end

    return either(about, { 'Ha! I only asked for the way. I am like that with everybody, it is the face. Why, were you watching me?' }, { 'We only talked. Were you watching?' })
end

local guildTowns =
{
    { patterns('cooking'),                          xi.zone.WINDURST_WATERS     },
    { patterns('(smithing|blacksmith)'),            xi.zone.METALWORKS, xi.zone.NORTHERN_SAN_DORIA },
    { patterns('alchemy'),                          xi.zone.BASTOK_MINES        },
    { patterns('(bonecraft|clothcraft)'),           xi.zone.WINDURST_WOODS      },
    { patterns('goldsmithing'),                     xi.zone.BASTOK_MARKETS      },
    { patterns('leathercraft'),                     xi.zone.SOUTHERN_SAN_DORIA  },
    { patterns('woodworking'),                      xi.zone.NORTHERN_SAN_DORIA  },
    { patterns('(fishing|fishermans|fishermens)'), xi.zone.PORT_WINDURST       },
}

run.guildwhere = function(about)
    for _, entry in ipairs(guildTowns) do
        if fits(entry[1], about.text) then
            local second = entry[3] and string.format(', and there is one in %s, too', travel.zoneName(entry[3])) or ''
            return string.format('In %s%s. You smell it before you see it. Ask me for the way, if you like. They close at night and one day of the week.', travel.zoneName(entry[2]), second), { why = 'Every town has the craft that it was born with.' }
        end
    end

    return 'Every craft has its own, and they are spread over the three nations. Which one do you need?'
end

run.zonelevel = function(about)
    local zone = placeIn(about)
    if not zone then
        return false
    end

    local lowest, highest = levelsOf(zone)
    if not lowest then
        return string.format('For %s? There is hardly anything to hunt, so come as you are.', travel.zoneName(zone))
    end

    local own   = about.player:getMainLvl()
    local range = highest - lowest > 20 and string.format('From about %u on', lowest) or string.format('About %u to %u', lowest, highest)
    local text  = own < lowest and string.format('You are %u, so give it a little time, or take friends.', own) or own > highest and 'You can walk through it whistling.' or 'That is just right for you.'
    return string.format('For %s? %s. %s', travel.zoneName(zone), range, text), { why = 'That is how strong they are in there. I counted my bruises.', more = 'Go in with a full stomach, and look twice before you sit down.' }
end

-- Small words, which mean nothing without what was said before ---------------

run.ack = function(about)
    local entry = about.before
    if entry and entry.yes then
        return entry.yes
    elseif entry and entry.id == 'fighthelp' or entry and entry.id == 'comealong' then
        return run.comealong(about)
    elseif about.notes.saidAck then
        about.notes.saidAck = nil
        return ''
    end

    about.notes.saidAck = true
    return either(about, { 'Good! And now?', 'Settled, then. Anything else on your mind?' }, { 'Good.', 'Hm.' })
end

run.nope = function(about)
    local entry = about.before
    if about.notes.riddleAt and GetSystemTime() - about.notes.riddleAt < goesOn then
        return either(about, { 'No? Then I give up. Tell me before I burst!' }, { 'Then I do not know. Tell me.' })
    elseif entry and entry.no then
        return entry.no
    end

    return either(about, { 'No? All right, no hard feelings. Tell me what you would like, then.' }, { 'That is fine.', 'As you like.' })
end

run.really = function(about)
    if about.before then
        return either(about, { 'Really! Would I lie to you? All right, I would, but not about this.', 'Cross my heart! Ask anybody.' }, { 'Really.', 'I do not joke about that.' })
    end

    return either(about, { 'I know! The world is a strange place.', 'Right?' }, { 'It is so.' })
end

-----------------------------------
-- What was said before
-----------------------------------

-- Short words that only make sense after something else
local follow =
{
    { 'guess', patterns('^(guess|take a guess|try|come on guess|have a guess)$') },
    { 'why',   patterns('^(why|how come|but why|and why|why not|what for|why is that|why though)$', '^why (that|this) (one|nation|job|place|name|town|colour|color)', '^(why|how come) (that|this|not|so|do|did|is|would|you|it|them|him|her|then|the)( _)?( _)?( _)?( _)?$', 'what makes you say', '^(because|for what reason)$', '^who did it$') },
    { 'back',  patterns('^(and|so|ok|what about|how about|no|good|great) (you|yours|your)( then| though)?$', '^(you|yours)$', '(what|how) about (you|yours)$', '^(and )?(what|how) about your( own)? _$', 'not much you', '^what would you (wear|do|choose|pick|say|have done|eat)$', '^(your|ur) turn$') },
    { 'more',  patterns('^(go on|continue|tell me( more)?|and|and then|then what|more|like what|such as|explain|how so|what (happened|then|else|next)|and what (happened|then))( then| next| to (him|her|you|them|it))?$', 'tell me more', '^what (did you do|is it like|was it like|do you mean|happened)( then| next)?$', '^what do you mean', 'what (was|is) (it|that) like', '^did (he|she|they|you) (get away|win|make it)( with it)?') },
    { 'same',  patterns('^(same|me too|me neither|likewise|same here|i would have( done)?( the)? same|i know right|relatable|i feel you|i agree|agreed|exactly|so true|true that|you too|too|id have done the same)( laugh| here| to be honest)*$', 'i would have done the same') },
    { 'which', patterns('^which (one|ones|is it|do you mean)( though)?$', '^what one$') },
    { 'daily', patterns('^(like )?((every day|everyday)|always|all the time|every time|how often)$', '^like every day$') },
}

-- Words that tell how somebody feels about what they say
local joyful = patterns('(yay|woo|woot|finally|awesome|amazing|best|won|win|wins|love|lovely|happy|excited|great|perfect|passed|lucky|beautiful|free|wonderful|proud|dropped|success|party time|cannot wait|can not wait)')
-- Word for word: "lonely" is not a misspelled "lovely"
local function isExactly(list, text)
    exactly      = true
    local isThat = fits(list, text)
    exactly      = false
    return isThat
end

local bitter = patterns('(lost|lose|died|broke|broken|ugh|hate|hates|worst|stupid|failed|fail|sad|cry|cried|crying|tired|sick|hurt|hurts|unfair|wrong|stole|stolen|robbed|blamed|angry|furious|annoying|terrible|awful|horrible|scared|afraid|stuck|screwed|sucks|ruined)')
local turned = { i = 'you', me = 'you', my = 'your', mine = 'yours', you = 'me', your = 'my', yours = 'mine', myself = 'yourself', we = 'you', us = 'you', our = 'your', am = 'are' }

-- A short remark said back, like people do: "a crab and two bats" - "A crab and two bats?"
local function echoOf(about)
    local isShort = #about.text >= 2 and #about.text <= 6
    if
        not isShort or
        not has(about, '^(a|an|the|my|she|he|they|it|two|three|some|another)') or
        has(about, '(laugh|ok|yes|no|what|how|why|who|you|i|am|me|not|never)')
    then
        return nil
    end

    local list = {}
    for index, word in ipairs(about.text) do
        list[index] = turned[word] or word
    end

    return (string.gsub(table.concat(list, ' '), '^%l', string.upper))
end

-- On what they have to say to anything that fits no line, by the shape of the sentence. Weak ones go to the AI first.
local shapes =
{
    {
        id   = 'choice',
        asks = patterns('_ or _'),
        run  = function(about)
            if #about.text > 9 then
                return false
            end

            for index, word in ipairs(about.text) do
                if word == 'or' and about.text[index - 1] and about.text[index + 1] then
                    local choice = opinion(about, about.text[index - 1] .. about.text[index + 1], 2) == 1 and about.text[index - 1] or about.text[index + 1]
                    if light[choice] or choice == 'what' or choice == 'not' then
                        return false
                    end

                    return string.format(either(about, { 'Oh, %s! Every single time.', '%s, and I would fight you for it.' }, { '%s, I think.', '%s.' }), choice), { why = 'I just know. My stomach decides such things, not my head.', back = 'I said it already! Now you.' }
                end
            end
        end,
    },
    {
        id   = 'ever',
        asks = patterns('(have you|did you|you) ever', '^ever '),
        run  = function(about)
            if opinion(about, table.concat(about.text, ' '), 2) == 1 then
                return either(about, { 'Once! It is a long story, and I do not look good in it. You?' }, { 'Once. I would do it differently today. And you?' }), { more = 'It was raining, I was young, and somebody said "I bet you can not". You know the rest.', why = 'Somebody dared me.', yes = 'Then you know! We should start a club.', no = 'Keep it like that!' }
            end

            return either(about, { 'Never! Should I? You make it sound like fun.' }, { 'No, never. Have you?' }), { yes = 'And? How was it?', no = 'Then we have something to look forward to.' }
        end,
    },
    {
        id   = 'like',
        asks = patterns('(do you|would you|you) (like|love|enjoy|hate|mind|prefer|want|care)'),
        run  = function(about)
            if opinion(about, about.text[#about.text] or '', 3) > 1 then
                return either(about, { 'I do! More than I should admit. And you?' }, { 'I do, yes. You too?' }), { why = 'Some things you like before you know why. That is one of them.', yes = 'I knew it. Good taste!', no = 'More for me, then!' }
            end

            return either(about, { 'Hm, not so much. But I have been wrong before. Should I give it a try?' }, { 'Not really. But I do not mind if you do.' }), { why = 'We did not get along the first time. I am willing to try again.', yes = 'All right. For you.' }
        end,
    },
    {
        id   = 'believe',
        asks = patterns('(do|did) you (actually |really )?(believe|think|know|remember)', 'what do you think', 'do you agree', 'your opinion'),
        run  = function(about)
            return either(about, { 'Honestly? I change my mind about that every other week. This week I would say yes. What do you think?' }, { 'I am not sure. I would have to sleep on it. What do you say?' }), { why = 'I have met clever people on both sides of that, and they all had good stories.' }
        end,
    },
    {
        id   = 'favourite',
        asks = patterns('(favourite|best|worst)', 'what is your'),
        run  = function(about)
            return either(about, { 'Only one? That is cruel! Ask me tomorrow and I say something else. What is yours?' }, { 'Hard to say. I would need to think about it. What is yours?' }), { why = 'I like too many things. It is a good problem.' }
        end,
    },
    {
        id   = 'whatif',
        asks = patterns('(what if|imagine|if you could|if i could|would you)'),
        run  = function(about)
            return either(about, { 'Ha, what a thought! I would try it once, just to be able to tell the story. And you?' }, { 'I would think about it for a long time, and then do it anyway. You?' }), { why = 'Because the best stories start with something you should not have tried.' }
        end,
    },
    {
        id   = 'hope',
        asks = patterns('^(i hope|hope|i wish|i want|i would like|i need|i would love)'),
        run  = function(about)
            return either(about, { 'I hope you get it, {player}. And if I can help, you only have to ask.' }, { 'I hope it works out for you.' }), { back = 'Me? {dream}.' }
        end,
    },
    {
        id   = 'love',
        asks = patterns('^(i (really )?(love|like|hate|miss|prefer|enjoy))'),
        run  = function(about)
            if has(about, 'hate') then
                return either(about, { 'Uh, strong words! What did it do to you?' }, { 'I can hear that. What happened?' })
            end

            return either(about, { 'I can see that, your whole face lights up! Tell me why.' }, { 'That is nice to hear. What do you like most about it?' }), { why = 'I like it when people talk about what they love. They forget to be shy.' }
        end,
    },
    {
        id   = 'justdid',
        asks = patterns('^(i|we) (just |finally |really |also )?(got|went|saw|met|found|made|did|had|was|were|watched|read|bought|started|finished|tried|played|told|heard|learned|ate|slept|used to)'),
        run  = function(about)
            return either(about, { 'Did you? And then? You can not stop there!', 'Oh? Tell me more, I have time and no manners.' }, { 'Is that so? How was it?', 'Hm. And then?' })
        end,
    },
    {
        id   = 'iam',
        asks = patterns('^i am'),
        run  = function(about)
            return either(about, { 'Are you? Since when? Tell me more about that, {player}.' }, { 'I see. How is that for you?' }), { back = 'I am {name}, and that is trouble enough for one life.' }
        end,
    },
    {
        id   = 'why',
        asks = patterns('^why'),
        run  = function(about)
            return either(about, { 'I have asked myself that, too! My best guess is that somebody thought it was a good idea, once, late at night.' }, { 'I do not know. I have wondered about it myself.' }), { more = 'If I find out, you are the first I tell.' }
        end,
    },
    {
        id   = 'canyou',
        asks = patterns('^(can|could|will|would|may|shall|should) (you|i|we)'),
        run  = function(about)
            if opinion(about, table.concat(about.text, ' '), 3) > 1 then
                return either(about, { 'For you? I can try! But do not look at me while I do it.', 'I think so! And if not, it will at least be funny.' }, { 'I think so, yes.', 'We can try.' }), { why = 'You only know when you have tried.' }
            end

            return either(about, { 'Ha! Ask me again when I have slept, then I may say yes.', 'I would love to say yes, but I know myself.' }, { 'Better not. Not today.', 'I do not think so. But I like that you ask.' })
        end,
    },
    {
        -- Yes or no, about them. Everybody always gives the same answer to the same question.
        id   = 'aboutme',
        asks = patterns('^(so |and )?(are|were|do|did|have|is|was|does) (you|your)', '^(so |and )?(what|who|where|when|how|which) * (you|your)( |$)'),
        run  = function(about)
            if has(about, '^(so |and )?(what|who|where|when|how|which)') then
                return either(about, { 'Oh, nobody ever asked me that! Let me think about it, and you go first.', 'That changes every week with me. What would you say?' }, { 'I would have to think about that. You first.', 'I never found the right words for it. And you?' }), { why = 'Good questions need a walk before they get an answer.', more = 'I told you, I need to walk first!' }
            end

            if opinion(about, table.concat(about.text, ' '), 5) > 2 then
                return either(about, { 'Yes! More than I should, if you ask the others. And you?', 'I do not like to brag, but yes!' }, { 'Yes. Sometimes more than I want.', 'I suppose so, yes.' }), { why = 'I was always like that. My grandmother said that it grows out. It did not.', back = 'You do, too, I can tell.' }
            end

            return either(about, { 'Me? No! Well. Once. But nobody can prove it.', 'Not really, no! Do I look like it?' }, { 'No. Why, do I look like it?', 'Not so far.' }), { why = 'It never came up, and I was busy being hungry.', back = 'So you do! Tell me.' }
        end,
    },
    {
        id   = 'askback',
        asks = patterns('^(and |ok |so |or )?(who|what|where|when|how|which|why)$', '^(and |ok |so |or )?(who|what|where|when|how|which|why) _( _)?( _)?$'),
        run  = function(about)
            return about.before and (either(about, { 'Ha, you want to know it exactly! Honestly? I make half of it up while I walk.', 'Now you have got me! I have not thought that far. What would you say?' }, { 'I have not thought that far.', 'I leave that open. What would you say?' })) or nil
        end,
    },
    {
        id   = 'whatis',
        asks = patterns('^(who|what|where|when|how|which|is|are|does|do|did|was|were)'),
        run  = function(about)
            return either(about, { 'You got me there! I could make something up, but you would notice.', 'No idea! Somebody in Jeuno surely knows, and wants gil for it.' }, { 'That I do not know.', 'I have wondered about that, too.' }), { why = 'I only ever learned what bites, what shines and what tastes good.', more = 'If I hear something, you are the first to know.' }
        end,
    },
    {
        id   = 'listening',
        asks = patterns('_'),
        run  = function(about)
            if about.notes.sadTill and GetSystemTime() < about.notes.sadTill then
                return either(about, { 'I am here. Take your time.', 'That must have been hard. Go on, if you want to.', 'I do not have clever words for that. But I am listening, and I am not going anywhere.' }, { 'I am here.', 'Take your time.', 'I understand. Tell me more, if you like.' })
            elseif about.notes.asked then
                return either(about, { 'Ha, I should have known! It fits you.', 'Is that so? I like that answer.', 'Good answer! I would have guessed something else.' }, { 'That fits you.', 'I thought so.', 'A good answer.' })
            end

            local echo = echoOf(about)
            if string.find(about.said, '?', 1, true) then
                return either(about, { 'Now you have got me! What do you think?', 'Hm! If I say yes, do I have to get up?', 'Good question! I would say yes, and then run.' }, { 'I would have to think about that.', 'Maybe. What do you think?', 'I am not sure. Would you like it?' })
            end

            if isExactly(joyful, about.text) then
                return either(about, { 'No! Really? {player}, that is wonderful!', 'Ha! Look at you! I want to hear all of it.' }, { 'That is good to hear. I mean it.', 'Good. You earned that.' })
            elseif isExactly(bitter, about.text) then
                return either(about, { 'Ugh, no! That is not fair. Are you all right?', 'Oh no. Come, sit down for a moment and tell me.' }, { 'That is hard. I am sorry.', 'That should not happen. Are you all right?' })
            elseif echo then
                return string.format(either(about, { '%s? Ha! And what happens now?', '%s? You can not just say that and stop!' }, { '%s? Hm. Go on.', '%s? I like that.' }), echo), { why = 'I only like to hear you explain things.' }
            end

            return either(about, { 'Ha! I know what you mean.', 'Oh? Tell me more!', 'Hm! I never looked at it like that.', 'I hear you.', 'Is that so?' }, { 'I hear you.', 'Mm. I know what you mean.', 'Hm. Tell me more.', 'Is that so?' })
        end,
    },
}

-- What to answer a follow-up with, from what they said before
local function goOn(about, kind)
    local entry = about.before
    if
        entry and
        entry[kind] and
        about.notes.said and
        about.notes.said[entry[kind]]
    then
        return either(about, { 'That is all I have on that, {player}! Ask me something harder.' }, { 'There is nothing more to tell.' })
    end

    if kind == 'guess' then
        about.notes.riddleAt = GetSystemTime()
        return either(about, { 'Hm! Because somebody bet him a {food2}? No? I give up!' }, { 'I am bad at guessing. Tell me.' })
    elseif not entry then
        return nil
    elseif kind == 'why' then
        return entry.why or either(about, { 'Why not? No, honestly: it just feels right, and I trust that.' }, { 'I never found a good reason. It is like that.' })
    elseif kind == 'back' then
        return entry.back or either(about, { 'Me? About the same as you, I think. Only with worse boots.' }, { 'The same, more or less.' })
    elseif kind == 'more' then
        return entry.more or entry.why or either(about, { 'There is not much more to it! But if you bring {drink}, I can make it longer.' }, { 'That was all of it, really.' })
    elseif kind == 'same' then
        return either(about, { 'Ha! I knew we would get along.', 'You too? Then we are two, and that makes it normal.' }, { 'Then you know how it is.', 'Good. I thought I was the only one.' })
    elseif kind == 'which' then
        return either(about, { 'The one I just told you about! Or the other one. Honestly, follow your heart.' }, { 'The first one. It usually is.' })
    end

    return either(about, { 'Whenever I can! Life is short, and the road is long.' }, { 'Most days, yes.' })
end

-----------------------------------
-- What they know about the world
-----------------------------------

-- Everything in the lines is spelled right, so none of it is ever a misspelled name
for _, entry in ipairs(written.lines) do
    for _, list in ipairs({ entry.loud or {}, entry.quiet or {}, entry.asks or {} }) do
        for _, line in ipairs(list) do
            words.learn(line)
        end
    end
end

for _, entry in ipairs(written.lore) do
    entry.patterns = patterns(unpack(entry.names))
end

local asksLore = patterns('^(who|what|why|is|are|was|were|do|does|did|so)', '(tell|know|heard|think|believe|story|legend|history|about|deal with|feel|sorry|hate|shady|really|true)')
local noLore   = patterns('(quest|mission|missions|where do|where can|how do|how can|how to|how far|how long|beat|kill|dying|unlock|drop|farm|sell|buy|make|craft|synth|drink|eat|exercise|dress|get to|way to|shortcut|walk|travel|worth)')
local askTale  = patterns('(old |any |a )?(legend|legends|tale|tales|fairy tale|ghost story)', 'tell me a story', 'story (from|of|about) (your|this|the)')

local tales =
{
    ['San d\'Oria'] = 'They tell of a knight who stood guard at a gate for a king who was already dead. Nobody dared to tell him. On quiet nights in Ronfaure you can hear his armour. My grandmother said: be faithful, but ask questions.',
    ['Bastok'     ] = 'In the mines they tell of a light that walks ahead of you when you are lost. Follow it, and you find the way out. But leave your pickaxe behind as a thank you. Every miner knows somebody who did not.',
    ['Windurst'   ] = 'They say that the stars were once Mandragoras who danced too high. When one falls, it only wants to go home. So you put a cup of water on the windowsill. I still do.',
}

-- What they ask about comes first: "why do yagudo hate windurst" is about the yagudo
local function loreIn(about)
    local best, bestAt, bestScore
    for _, entry in ipairs(written.lore) do
        for _, name in ipairs(entry.patterns) do
            local score, at = matches(name, about.text)
            if
                score and
                (not best or at < bestAt or (at == bestAt and score > bestScore))
            then
                best, bestAt, bestScore = entry, at, score
            end
        end
    end

    return best
end

local function findLore(about)
    if fits(noLore, about.text) then
        return nil
    elseif fits(askTale, about.text) then
        return { id = 'tale', text = tales[about.who.nation], why = 'Because somebody has to keep it alive. Now it is your turn.', more = 'The rest depends on who tells it, and on how late it is.' }
    elseif not fits(asksLore, about.text) then
        return nil
    end

    return loreIn(about)
end

-----------------------------------
-- Answering
-----------------------------------

-- Nobody answers these from somebody who is too young with more than friendship
local aboutLove = patterns('(love|falling for|crush|kiss|marry|valentine|date|sexy|beautiful|cute|girlfriend|boyfriend|wife|husband|partner|cuddle|in love|go out with|hot|hottie|handsome|gorgeous|naked|body|flirt|flirting|romance|romantic|married|sleep with|nude|nudes)')

local greetings = set{ 'hi', 'hello', 'hey', 'yo', 'hiya', 'oh', 'well', 'btw', 'um', 'hmm', 'haha', 'laugh' }

-- What they told about their age, and hopes that they ask about later
local isYear = patterns('i am (only |just )?#$', 'i am (only |just )?# (so|but|and|lol|laugh|btw|though)', '^i am (only )?#(years old|years|yo|year old)?$', 'i am (only )?# (years|year|yo)', 'i (just )?turned #')

-- "My 8th grade teacher", but not "my son is in 5th grade"
local isPupil = patterns('i am (still )?in (#|first|second|third|fourth|fifth|sixth|seventh|eighth|ninth|tenth) (th |st |nd |rd )?grade', 'my (#|sixth|seventh|eighth|ninth|tenth) (th )?grade', 'i am (still )?in (middle|elementary|primary|high) school', 'in (#|sixth|seventh|eighth|ninth|tenth) (th )?grade (class|lol|laugh|and|now|so)', 'i am (only |just |still )?(a )?(minor|teen|teenager|underage)', 'i am not (18|an adult|grown up)( yet)?', 'my (mom|mum|dad|parents) (will not let|wont let|does not let|doesnt let) me')
local isOfOther = patterns('(son|daughter|kid|kids|child|children|brother|sister|niece|nephew|cousin|student|students|teach|was|when|back in)')

local function noteAge(about)
    if fits(isPupil, about.text) and not fits(isOfOther, about.text) then
        about.notes.isYoung = true
        remember(about, 'young', '')
        return
    elseif not fits(isYear, about.text) then
        return
    end

    for _, word in ipairs(about.text) do
        local years = tonumber(string.match(word, '^(%d+)'))
        if years and years >= 5 and years < grownUp then
            about.notes.isYoung = true
            remember(about, 'young', '')
        end
    end
end

-- Whether they said that, by its id or what it runs, right before
local function isAfter(about, what)
    local before = about.before
    return before ~= nil and (before.id == what or before.run == what)
end

-- The written line that fits best: the entry and how much of the text it is about, 0 to 1
local function findLine(about)
    local best, bestScore
    for _, entry in ipairs(written.lines) do
        local isOpen = not entry.near or isAtLeast(about, entry.near)
        if
            isOpen and
            (not entry.after or isAfter(about, entry.after))
        then
            exactly = entry.exact == true
            for _, each in ipairs(entry.patterns) do
                local score = matches(each, about.text)
                score       = score and score + (entry.near and 0.5 or 0) + (entry.after and 4 or 0) + (entry.weak and -3 or 0)
                if score and score >= (bestScore or -math.huge) then
                    best      = entry
                    bestScore = score
                end
            end
        end
    end

    exactly     = false
    local total = 0
    for _, word in ipairs(about.text) do
        total = total + (light[word] and 1 or #word)
    end

    return best, best and math.min(1, math.max(0, bestScore) / math.max(1, total)) or 0
end

-- Puts an answer together. extra is what may follow: why, more, back, yes, no.
local function answerWith(about, id, text, extra, trust)
    if trust then
        addTrust(about, trust)
    end

    extra = extra or {}
    local kept = { id = id, why = extra.why, more = extra.more, back = extra.back, yes = extra.yes, no = extra.no }

    -- What they can say instead, when they have said this one before
    local others = {}
    for _, list in ipairs(about.others or {}) do
        for _, other in ipairs(list) do
            if not string.find(other, '%', 1, true) then
                table.insert(others, fill(about, other))
            end
        end
    end

    return { text = fill(about, text), kept = kept, id = id, others = others }
end

-- What these say is different every time somebody asks
local changing = set{ 'doing', 'standing', 'sky', 'moon', 'clock', 'boat', 'crowd', 'gearcheck', 'rank', 'love' }

-- After these nobody makes jokes for a while
local sad = set{ 'grief', 'sad', 'crisis', 'lonely', 'quitgame', 'lost' }

local function fromEntry(about, entry)
    if sad[entry.id] or entry.mood then
        about.notes.sadTill = GetSystemTime() + goesOn
    end

    entry = entry.run and not run[entry.run] and byId[entry.run] or entry
    if not entry.run then
        return answerWith(about, entry.id, either(about, entry.loud, entry.quiet), entry, entry.trust)
    end

    local text, extra = nil, nil
    if run[entry.run] then
        text, extra = run[entry.run](about)
    end

    local found = text and answerWith(about, entry.id, text, extra) or nil
    if found then
        found.kept.run = entry.run
        found.isNew    = changing[entry.run]
    end

    return found
end

-- The second and the last line of a knock-knock joke
local function answerKnock(about)
    local notes = about.notes
    if not notes.knock then
        return nil
    end

    local isWho = notes.knock == 'who'
    local text  = string.format('%s who?', about.said)
    notes.knock = isWho and 'end' or nil
    if not isWho then
        text = either(about, { 'Oh no. No! That is terrible. I am going to tell it to everybody.', 'Ha! I walked right into it!' }, { 'I saw it coming, and it still got me.' })
    end

    return { text = fill(about, text), id = 'knock', kept = { id = 'knock' }, isFirst = true, isSure = true }
end

-- What to say to somebody in danger after the first answer: the words, and the answers to them. The first that fits counts.
local inDanger =
{
    -- Somebody who died is nobody to tell
    {
        patterns('(died|dead|death|funeral|grave|buried|passed away|pass away)', '(lost|miss|missing) (my|our|her|him) *', '(she|he|they) (used to|always|would have)', 'give anything'),
        {
            'I am so sorry. Somebody like that leaves a silence that nobody else fills, and there is no date when it has to be over. You should not carry this alone. Is there anyone who would sit with you today, or a crisis line you could call?',
            'Tell me about them, as much as you like. I am listening. And please let somebody near you know how heavy it has become, or call a crisis line. They know grief, too.',
        },
    },
    {
        patterns('(who|how) * (tell|talk|call|ask|trust|even)', 'what (should|do|can) i (do|say|tell)', '(no idea|do not know) (who|how|what)', 'help( me)?$'),
        { 'Anyone you trust: family, a friend, a doctor, a teacher. If that is too hard, a crisis line. You can call or write to them, and you do not have to say your name. Who comes to mind first?' },
    },
    {
        patterns('i am (really |all )?(fine|ok|okay|safe|good|alright|better)', '(joke|joking|kidding|did not mean it)'),
        { 'I am glad that you answer me. Still, please tell somebody you trust about it today, so that you do not carry it alone.' },
    },
    {
        patterns('(big|huge) (deal|thing|drama)', '(do not|please) * (tell|worry|freak out|overreact)', '(forget it|never mind|nevermind|secret|between us|it is nothing)'),
        { 'I will not make a scene. But you matter to me, and you deserve real help with this, from somebody who can sit next to you. Who could you tell today?' },
    },
    {
        patterns('(thank|thanks|i will|i did|told|called|promise)'),
        { 'Thank you. That takes courage. Do not wait with it: today, if you can. And come back afterwards, I want to know how you are.' },
    },
    {
        patterns('(cannot|can not|could not|do not|will not|would not|does not|nobody|no one|noone|never) * (tell|talk|know|knows|care|cares|understand|understands|listen|listens|believe|help|helps)', '^(no|nah|nope)'),
        { 'That sounds lonely, and I am sorry. A crisis line is there for exactly this. They listen, they do not judge, and you can write to them if you do not want to talk. Will you try it?' },
    },
    {
        patterns('(sister|brother|sis|bro|mom|mum|dad|mother|father|parents|friend|friends|aunt|uncle|grandma|grandpa|teacher|doctor|therapist|counselor|cousin|wife|husband|girlfriend|boyfriend|roommate|nurse|coach|family)'),
        { 'That is a good person to tell. Do it soon, today if you can. You do not need the right words. "I am not okay, and I need help" is enough.' },
    },
}

local stillThere = { 'I am still here, {player}. Are you safe right now? If not, please call the emergency number, or go to somebody near you.', 'Take your time. But I want somebody with you who can really help. Is there anyone near you, or a crisis line you can call?' }
local careFor    = 900 -- Seconds without a word about it until they talk of other things again
local careTurns  = 6   -- Or this many answers

-- One serious answer is not enough: no small talk while somebody may be in danger. Real questions about the game still get through.
local function answerInDanger(about)
    local danger = about.notes.danger
    if not chatter.isInDanger(about.mind) then
        return nil
    end

    danger.turns        = danger.turns - 1
    danger.at           = GetSystemTime()
    about.notes.sadTill = danger.at + careFor
    for _, each in ipairs(inDanger) do
        if fits(each[1], about.text) then
            return { text = fill(about, either(about, each[2])), id = 'crisis', kept = { id = 'crisis' }, isFirst = true, isSure = true, isNew = true }
        end
    end

    return { text = fill(about, either(about, stillThere)), id = 'crisis', kept = { id = 'crisis' }, isSure = true, isNew = true }
end

-- Only too much when it comes from somebody young
local sweetTalk = patterns('(think|thinking|dream|dreaming|dreamt) (of|about) you', '(miss|like|need|want|adore) you', 'feelings for you', '(be|stay) (with you|mine|together)', 'be my (gf|bf|girl|boy|man|woman|one)', 'you are (my everything|mine|so pretty|pretty)')

-- What goes before everything else: somebody in danger, and no talk of love with the young
local function answerWithCare(about, entry, share)
    if entry and entry.id == 'crisis' then
        local found        = fromEntry(about, entry)
        found.isFirst      = true
        found.isSure       = true
        found.isNew        = true
        about.notes.danger = { at = GetSystemTime(), turns = careTurns }
        return found
    end

    local careful = answerInDanger(about)
    if careful then
        return careful
    end

    local isLove = entry and entry.topic == 'romance' and share > 0.3
    if
        isYoung(about) and
        (isLove or fits(aboutLove, about.text) or fits(sweetTalk, about.text))
    then
        return { text = fill(about, keepsToFriendship(about)), id = 'young', kept = { id = 'young' }, isFirst = true, isSure = true }
    end
end

-- "Why?", "and you?", "tell me more": goes on with what they said before
local function answerFollowUp(about, entry, share)
    if
        entry and
        entry.first and
        not entry.weak and
        share > 0.5
    then
        return nil
    end

    local before = about.before
    for _, kind in ipairs(follow) do
        local text = fits(kind[2], about.text) and goOn(about, kind[1])
        if text then
            return { text = fill(about, text), kept = before or { id = kind[1] }, id = kind[1], isFirst = true, isSure = before == nil or before.id ~= 'ai' }
        end
    end
end

-- A tale of their people
local function answerTale(about, entry, share)
    local tale  = findLore(about)
    local story = tale and answerWith(about, tale.id or tale.names[1], tale.text, tale)
    if
        not story or
        (entry and entry.first and (share > 0.5 or entry.run == 'riddle'))
    then
        return nil
    end

    story.isFirst = true
    story.isSure  = true
    return story
end

local staysRiddle = set{ 'nope', 'ack', 'riddle' }

-- The end of a riddle can be anything
local function answerSolution(about, entry, share)
    local notes    = about.notes
    local isOther  = entry and (share > 0.8 or staysRiddle[entry.run])
    local isRiddle = notes.riddleAt and GetSystemTime() - notes.riddleAt < goesOn
    if
        not isRiddle or
        isOther or
        string.find(about.said, '?', 1, true)
    then
        return nil
    end

    notes.riddleAt = nil
    return { text = fill(about, either(about, { 'Ha! Oh no. That is so bad that it is good again. I am going to steal it.', 'Oh, I see! I am still laughing. Tell me another one!' }, { 'I should have seen that coming. Good one.', 'That is terrible. I like it.' })), id = 'solved', isFirst = true, isSure = true }
end

-- The written line
local function answerLine(about, entry, share)
    local found = entry and fromEntry(about, entry)
    if not found then
        return nil
    end

    local isGood  = share >= 0.55 or (entry.first and share >= 0.4) or #about.text <= 3
    found.isFirst = (entry.first and share > 0.1) or share > 0.45
    found.isSure  = not entry.weak and isGood
    found.share   = share
    return found
end

-- From the kind of sentence alone
local function answerShape(about)
    for _, shape in ipairs(shapes) do
        if fits(shape.asks, about.text) then
            local text, extra = shape.run(about)
            if text then
                local found   = answerWith(about, shape.id, text, extra)
                found.isShape = true
                return found
            end
        end
    end
end

-- Whether a line that is about so little of the text counts all the same
local function isWorthIt(entry, share)
    return share >= (entry.first and 0.05 or 0.12) or
        sad[entry.id] ~= nil or
        entry.mood ~= nil or
        entry.id == 'crisis'
end

-- What somebody would say to this, or nil. { text, id, isSure, isFirst }: isFirst goes before gear, quests and places, and what
-- is not sure is better left to the AI, if there is one.
---@param self table { id, name, level, job, zone, sociability, kindness }
chatter.find = function(self, adventurer, mind, player, bond, said)
    local who  = persona.of(self.id)
    local text = inFull(said)
    if not who or #text == 0 then
        return nil
    end

    spelled = {}
    local notes  = mind.notes
    local about  = { who = who, self = self, adventurer = adventurer, mind = mind, notes = notes, player = player, bond = bond, said = said, text = text }
    about.before = notes.talked and GetSystemTime() - notes.talked.at < goesOn and notes.talked.kept or nil

    -- "Hey, how do I get to Jeuno?" is not about the hey
    if #text >= 4 and greetings[text[1]] then
        table.remove(text, 1)
    end

    noteAge(about)
    notes.asked = about.before and about.before.asked or nil
    local knock = answerKnock(about)
    if knock then
        return knock
    end

    local entry, share = findLine(about)
    if entry and not isWorthIt(entry, share) then
        entry, share = nil, 0
    end

    local found = answerWithCare(about, entry, share) or
        answerFollowUp(about, entry, share) or
        answerTale(about, entry, share) or
        answerSolution(about, entry, share) or
        answerLine(about, entry, share)
    if found then
        return found
    end

    local lore = loreIn(about)
    if lore and not fits(noLore, text) then
        return answerWith(about, lore.names[1], lore.text, lore)
    end

    return answerShape(about)
end

-- Whether nobody of the two should talk of love
chatter.areOnlyFriends = function(self, player)
    local who = persona.of(self.id)
    return who ~= nil and (who.isTaru or isYoung({ who = who, player = player, notes = {} }))
end

-- The world around them in a few words, for ai.lua
chatter.around = function(player, mind)
    local sky  = skies[player:getWeather(true)] or skies[xi.weather.NONE]
    local text = string.format('Around you: %s, %s.', string.lower(sky[1]), partOfDay())
    if mind and mind.outfit then
        text = string.format('%s You wear your %s, because you like how it looks.', text, mind.outfit)
    end

    return text
end

-- Call this when the answer is really given. Nobody tells the same thing twice as if it were new. Returns what to say.
chatter.keep = function(mind, found)
    local notes = mind.notes
    local text  = found.text
    local kept  = found.kept or {}
    notes.said  = notes.said or {}
    if notes.said[text] and not found.isNew then
        local other
        for _, each in ipairs({ found.others or {}, { kept.more, kept.why } }) do
            for _, line in ipairs(each) do
                other = other or (not notes.said[line] and line) or nil
            end
        end

        text = other or (#text > 60 and string.format('I told you already, did I not? %s', text)) or text
    end

    kept.asked         = string.find(text, '%?$') ~= nil
    notes.said[text]   = true
    notes.talked       = { at = GetSystemTime(), kept = kept }
    return text
end

-- Whether somebody said that they may hurt themselves, a moment ago
chatter.isInDanger = function(mind)
    local danger = mind.notes.danger
    return danger ~= nil and danger.turns > 0 and GetSystemTime() - danger.at <= careFor
end

-- After an answer about gear, quests or places nothing of the small talk before goes on
chatter.turnTo = function(mind)
    mind.notes.talked = { at = GetSystemTime(), kept = { id = 'facts' } }
end

-- What they want to know when they meet again: how something went that somebody told them about
chatter.askHope = function(charId, playerId)
    local asked = {}
    for _, memory in ipairs(AdventurerBody.memories(charId, playerId, 30)) do
        local age = GetSystemTime() - memory.at
        if memory.kind == 'hoped' then
            asked[memory.detail] = true
        elseif
            memory.kind == 'hope' and
            not asked[memory.detail] and
            age > hopeAfter and
            age < 14 * 86400
        then
            AdventurerBody.remember(charId, playerId, 'hoped', memory.detail)
            return string.format('Tell me, how did your %s go?', memory.detail)
        end
    end
end

return chatter
