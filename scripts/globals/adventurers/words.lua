-----------------------------------
-- Understanding what people type, spelling mistakes included.
-- A mistake is a letter too many, too few, wrong, or swapped with the next one.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.words = xi.adventurers.words or {}

local words = xi.adventurers.words

-- Real words that are close to something they listen for, so never a spelling mistake
local realWords = set{
    'near', 'year', 'hear', 'dear', 'bear', 'wear', 'fear', 'tear',
    'gears', 'farm', 'form', 'warm', 'firm', 'fame', 'far', 'from',
    'there', 'here', 'were', 'where', 'when', 'then', 'them', 'they',
    'what', 'that', 'than', 'this', 'thus', 'with', 'wish',
    'step', 'shop', 'ship', 'stop', 'top', 'later', 'letter', 'better',
    'latter', 'water', 'line', 'like', 'live', 'love', 'give',
    'gave', 'have', 'cave', 'come', 'some', 'same', 'came', 'game',
    'name', 'time', 'side', 'tide', 'take', 'make', 'talk', 'walk',
    'want', 'went', 'sent', 'must', 'most', 'much', 'such', 'each',
    'reach', 'teach', 'peach', 'beach', 'craft', 'raft', 'draft',
    'cook', 'book', 'look', 'took', 'good', 'food', 'wood', 'cloth',
    'smith', 'bone', 'gone', 'done', 'none', 'gold', 'cold',
    'hold', 'told', 'sold', 'help', 'held', 'hell', 'hello', 'call',
    'tall', 'ball', 'fall', 'hall', 'well', 'will', 'kill',
    'find', 'kind', 'mind', 'fine', 'mine', 'friend', 'fight', 'right', 'light', 'might', 'night', 'level', 'never', 'over',
    'quit', 'quite', 'guest', 'quest', 'best', 'rest', 'test', 'west',
    'east', 'last', 'fast', 'just', 'trust', 'drop', 'crop',
    'root', 'rout', 'route', 'thing', 'think', 'thank', 'thanks', 'your',
    'four', 'hour', 'our', 'out', 'put', 'but', 'let', 'get',
    'got', 'not', 'now', 'how', 'who', 'why', 'way', 'day',
    'say', 'may', 'can', 'man', 'ran', 'and', 'any', 'are',
    'was', 'saw',
    'sure', 'pure', 'cure', 'need', 'seed', 'feed', 'ride', 'hide',
    'wide', 'king', 'ring', 'sing', 'wing', 'bring', 'going',
    'doing', 'being', 'sorry', 'story', 'party', 'part', 'port', 'sort',
    'short', 'sword', 'word', 'work', 'world', 'use', 'she',
}

-- They tell nothing about which place or thing somebody means
local filler = set{
    'the', 'a', 'an', 'to', 'is', 'my', 'i', 'im',
    'you', 'me', 'us', 'we', 'it', 'its', 'get', 'go',
    'where', 'how', 'can', 'do',
    'for', 'in', 'at', 'of', 'and', 'or', 'with', 'want',
    'need', 'find', 'please', 'from', 'on', 'what', 'about', 'make',
    'some',
    'way', 'does', 'did', 'will', 'would', 'could', 'who', 'that',
    'this', 'your', 'if', 'be', 'are', 'any', 'so', 'by',
    'there',
    'take', 'craft', 'quest', 'help', 'drops', 'drop', 'buy', 'best',
    'gear', 'know', 'tell', 'hey', 'hi', 'hello', 'have', 'got',
}

-- More words that are what they are, and no misspelled name of something else
for word in string.gmatch([[
about above after again against ago all almost alone along already also always am another anyone
anything anyway anywhere around ask asked away back bad bed been before began behind being believe
below better between big bit black blue both boy bring broke brother brought but call called
came care carry cat catch change clean close clothes cold color come coming cook could cry
cup cut dad dance dark day days dead deep did die died different dinner dirty does
dog doing done door down draw dream dress drink drive dry each early easy eat eight
else end enough even evening ever every everyone everything eye eyes face fact fall family far
fast father fear feel feeling feet fell felt few fight find fine finish fire first five
floor fly follow food foot forever forget forgot found four free friend front full fun funny
game gave getting girl give glad goes going gone good gotten great green grow guess guy
guys had half hand happen happy hard has hate head hear heard heart held her here
high hill him his hit hold home hope hot hour house hug hungry hurt idea inside
instead into jump just keep kept kid kids kind kiss knew last late later laugh leave
leaves left less let life light like line list listen little live lived lives living long
look looked looking lose lost lot love luck mad made man many married may maybe mean
men might mind mine miss money month more morning most mother move much must myself name
near never new next nice night nobody none nor nose not nothing now off often old
once one only open other our out outside over own paid paint part party past pay
people person pick place play played please point poor pretty problem proud pull put quick quiet
quite rain ran read ready real really red rest rich right road room run sad said
same sat save saw say says school sea second see seem seen sell send sent seven
shall she shoes short should show shut sick side since sing single sister sit six sky
sleep slow small smell smile snow soft sold something sometimes song soon sorry sound speak spend
stand star start stay still stone stop story strong stuff stupid such summer sun sure sweet
table talk ten than thank thanks their them then these they thing things think third those
though thought three through till time times tired today together told tomorrow tonight too took top
town tree tried true try trying turn two under until up upon use used very visit
voice wait walk walking wall wanted wants war warm was wash watch water wear weather week
weird well went were wet when which while white whole whose why wife win wind winter
wish within without woman wonder word words work worked working world worry worse worst worth write
wrong year years yell yellow yes yesterday yet young yourself train twice ways takes taken making
boxes standing neighbours seat meal wheel heal real beat bear boat coat boot root hair fair
pair shops sells selling buys buying prices price date letter bow pie egg map key bag flute horn harp tea milk bread butter cake apple banana orange onion potato rice salt sugar
honey cheese cookie cookies fish stone iron rose lily card cards dice doll lamp desk bench pot carpet mirror clock
]], '%a+') do
    realWords[word] = true
end

-- What players type for short. Only what can not be the name of anything.
local shortFor =
{
    smth = 'something', sth = 'something', smthing = 'something', sumthing = 'something', ppl = 'people', peeps = 'people', gud = 'good', gd = 'good',
    wut = 'what', wat = 'what', whar = 'where', wher = 'where', plz = 'please', pls = 'please', tho = 'though', itll = 'it will',
    youll = 'you will', theyll = 'they will', whatll = 'what will', thatll = 'that will',
}

-- How people really say it. "As it is" and "here I am" stay as they are, and so does "I have a sword".
local shorter =
{
    { 'can not',    'can\'t'    },
    { 'cannot',     'can\'t'    },
    { 'will not',   'won\'t'    },
    { 'do not',     'don\'t'    },
    { 'does not',   'doesn\'t'  },
    { 'did not',    'didn\'t'   },
    { 'is not',     'isn\'t'    },
    { 'are not',    'aren\'t'   },
    { 'was not',    'wasn\'t'   },
    { 'were not',   'weren\'t'  },
    { 'would not',  'wouldn\'t' },
    { 'could not',  'couldn\'t' },
    { 'should not', 'shouldn\'t' },
    { 'have not',   'haven\'t'  },
    { 'has not',    'hasn\'t'   },
    { 'I am',       'I\'m'      },
    { 'I will',     'I\'ll'     },
    { 'I would',    'I\'d'      },
    { 'you are',    'you\'re'   },
    { 'you will',   'you\'ll'   },
    { 'we are',     'we\'re'    },
    { 'they are',   'they\'re'  },
    { 'it is',      'it\'s'     },
    { 'that is',    'that\'s'   },
    { 'there is',   'there\'s'  },
    { 'what is',    'what\'s'   },
    { 'let us',     'let\'s'    },
}

-- "What is it", "there it is, all"
local isShortWord = set{ 'it', 'this', 'that', 'he', 'she', 'they', 'there' }
local keepsLong   = set{ 'how', 'what', 'where', 'who', 'as', 'than', 'whatever', 'here', 'which', 'way', 'not' }

words.casual = function(text)
    for _, pair in ipairs(shorter) do
        for _, each in ipairs({ pair, { (string.gsub(pair[1], '^%l', string.upper)), (string.gsub(pair[2], '^%l', string.upper)) } }) do
            local isDenial = string.find(each[1], 'not$') ~= nil
            text = string.gsub(text, '()%f[%a]' .. each[1] .. '%f[%A]()', function(from, to)
                local before = string.lower(string.match(string.sub(text, 1, from - 1), '(%a+) $') or '')
                local after  = string.match(text, '^ (%a+)', to)
                local goesOn = after and not (string.find(each[1], ' is$') and isShortWord[string.lower(after)])
                if isDenial or (goesOn and not keepsLong[before]) then
                    return each[2]
                end
            end)
        end
    end

    return text
end

-- More of them, out of a text that is spelled right
words.learn = function(text)
    for word in string.gmatch(string.lower(text), '%a+') do
        realWords[word] = true
    end
end

-- Whether it is a word like any other, and not only a name
words.isOrdinary = function(word)
    return realWords[word] == true or filler[word] == true
end

-- Only small letters, digits and single spaces
words.simplify = function(text)
    text = string.gsub(string.lower(text), '\'', '')
    text = string.gsub(string.gsub(text, '[^%w]+', ' '), '^%s*(.-)%s*$', '%1')
    return (string.gsub(text, '%a+', shortFor))
end

local function split(text)
    local list = {}
    for word in string.gmatch(words.simplify(text), '%S+') do
        table.insert(list, word)
    end

    return list
end

-----------------------------------
-- Counting mistakes
-----------------------------------

local rows = { {}, {}, {} }

-- How many mistakes turn a into b, or nil if it is more than most
words.mistakes = function(a, b, most)
    if a == b then
        return 0
    elseif math.abs(#a - #b) > most then
        return nil
    end

    local before, previous, current = rows[1], rows[2], rows[3]
    for column = 0, #b do
        previous[column] = column
    end

    for row = 1, #a do
        local letter  = string.byte(a, row)
        local lowest  = row
        current[0]    = row
        for column = 1, #b do
            local other = string.byte(b, column)
            local cost  = previous[column - 1]
            if letter ~= other then
                cost = math.min(cost, previous[column], current[column - 1]) + 1
                if
                    row > 1 and
                    column > 1 and
                    letter == string.byte(b, column - 1) and
                    string.byte(a, row - 1) == other
                then
                    cost = math.min(cost, before[column - 2] + 1)
                end
            end

            current[column] = cost
            lowest          = math.min(lowest, cost)
        end

        if lowest > most then
            return nil
        end

        before, previous, current = previous, current, before
    end

    return previous[#b] <= most and previous[#b] or nil
end

-- Two short words that only have two letters the wrong way round
local function isSwapped(a, b)
    return #a == #b and words.mistakes(a, b, 1) == 1 and string.byte(a, 1) + string.byte(a, 2) + string.byte(a, 3) == string.byte(b, 1) + string.byte(b, 2) + string.byte(b, 3)
end

words.same = function(typed, wanted)
    if typed == wanted then
        return true
    elseif realWords[typed] or #typed < 3 or #wanted < 3 then
        return false
    elseif #wanted <= 4 then
        return isSwapped(typed, wanted)
    end

    local count = words.mistakes(typed, wanted, #wanted >= 9 and 2 or 1)
    return count ~= nil and (count < 2 or string.byte(typed) == string.byte(wanted))
end

-- Whether a text has any of these words or phrases in it
words.says = function(text, phrases)
    local typed = split(text)
    for _, phrase in ipairs(phrases) do
        local wanted = split(phrase)
        for first = 1, #typed - #wanted + 1 do
            local all = true
            for index = 1, #wanted do
                all = all and words.same(typed[first + index - 1], wanted[index])
            end

            if all then
                return true
            end
        end
    end

    return false
end

-----------------------------------
-- Names
-----------------------------------

-- Which letters a word has, as bits. Two words that share few of them need no closer look.
local function lettersOf(word)
    local letters = 0
    for index = 1, #word do
        letters = bit.bor(letters, bit.lshift(1, string.byte(word, index) % 32))
    end

    return letters
end

local function countBits(value)
    local count = 0
    while value ~= 0 do
        value = bit.band(value, value - 1)
        count = count + 1
    end

    return count
end

-- Makes a list to search from { { name, value } }
words.index = function(entries)
    local index = { exact = {}, names = {} }
    local function add(name, entry)
        local tidy = string.gsub(name, ' ', '')
        if #tidy >= 3 and not index.exact[name] then
            index.exact[name] = entry
            table.insert(index.names, { entry = entry, tidy = tidy, letters = lettersOf(tidy) })
        end
    end

    for _, entry in ipairs(entries) do
        local name = words.simplify(entry[1])
        add(name, entry)

        -- Nobody bothers to type "the"
        add((string.gsub(name, '^the ', '')), entry)
    end

    return index
end

-- Every run of up to four words, longest first
local function runsOf(typed)
    local runs = {}
    for size = math.min(5, #typed), 1, -1 do
        for first = 1, #typed - size + 1 do
            table.insert(runs, { first = first, last = first + size - 1, name = table.concat(typed, ' ', first, first + size - 1) })
        end
    end

    return runs
end

local function findExact(runs, index)
    for _, run in ipairs(runs) do
        local entry = index.exact[run.name]
        if entry and not filler[run.name] then
            return entry, run
        end
    end
end

-- The name with the fewest mistakes for its length. within is a run that has to be part of it.
local function findClosest(typed, runs, index, within)
    local best
    local bestShare = 1
    for _, run in ipairs(runs) do
        local tidy  = string.gsub(run.name, ' ', '')
        local wider = not within or (run.first <= within.first and run.last >= within.last and #run.name > #within.name)
        if
            wider and
            #tidy >= 4 and
            not filler[typed[run.first]] and
            not filler[typed[run.last]] and
            not (run.first == run.last and realWords[tidy])
        then
            local letters = lettersOf(tidy)
            for _, name in ipairs(index.names) do
                local most = math.min(4, math.floor(#name.tidy / 4))
                if
                    math.abs(#name.tidy - #tidy) <= most and
                    countBits(bit.bxor(letters, name.letters)) <= most * 2
                then
                    local count = words.mistakes(tidy, name.tidy, most)
                    local share = count and count / #name.tidy
                    if share and share < bestShare then
                        best      = name.entry
                        bestShare = share
                    end
                end
            end
        end
    end

    return best, bestShare
end

-- The value of the name that a text mentions, and how sure that is: 'exact', 'close' or 'guess'. Also its name.
words.find = function(text, index)
    local typed       = split(text)
    local runs        = runsOf(typed)
    local entry, run  = findExact(runs, index)
    local best, share = findClosest(typed, runs, index, run)

    -- "Bronz dagger" is a Bronze Dagger, although there is a Dagger too
    if entry and (not best or share > 0.17) then
        return entry[2], 'exact', entry[1]
    elseif best then
        return best[2], share <= 0.17 and 'close' or 'guess', best[1]
    end
end

return words
