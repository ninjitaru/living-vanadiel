-----------------------------------
-- Who each of them is: where they come from, their family, what they like, fear and dream of. Nothing is stored. It follows from
-- their id, so they never contradict themselves, and nobody has to write 150 lives.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.persona = xi.adventurers.persona or {}

local persona = xi.adventurers.persona

local isWoman = set{ xi.race.HUME_F, xi.race.ELVAAN_F, xi.race.TARU_F, xi.race.MITHRA }

-- { one of them, all of them, youngest, oldest }. All of them are grown up.
local peoples =
{
    [xi.race.HUME_M  ] = { 'Hume',     'Humes',     21, 38 },
    [xi.race.HUME_F  ] = { 'Hume',     'Humes',     21, 36 },
    [xi.race.ELVAAN_M] = { 'Elvaan',   'Elvaan',    23, 45 },
    [xi.race.ELVAAN_F] = { 'Elvaan',   'Elvaan',    22, 42 },
    [xi.race.TARU_M  ] = { 'Tarutaru', 'Tarutaru',  24, 48 },
    [xi.race.TARU_F  ] = { 'Tarutaru', 'Tarutaru',  24, 46 },
    [xi.race.MITHRA  ] = { 'Mithra',   'Mithra',    21, 35 },
    [xi.race.GALKA   ] = { 'Galka',    'Galka',     40, 110 },
}

local homes =
{
    [xi.nation.SANDORIA] = { 'San d\'Oria', { 'a narrow house near the cathedral', 'a farm at the edge of Ronfaure', 'a room above a tannery in the south', 'the old quarter by the knights\' barracks' } },
    [xi.nation.BASTOK  ] = { 'Bastok',      { 'a loud little flat above the market', 'the mining district', 'a workshop near the Metalworks', 'a house at the port that always smelled of oil' } },
    [xi.nation.WINDURST] = { 'Windurst',    { 'a crooked house by the water', 'a hut in the woods', 'a street full of scholars and cats', 'a house with a garden near the walls' } },
}

local families =
{
    'two little brothers who think I am a hero. I let them',
    'my grandmother, who raised me and still writes me every week',
    'a twin sister who stayed home. She has the sense in the family',
    'my parents and four siblings. It was never quiet',
    'only my mother. She sews, and everything I own has been mended twice',
    'my father, a fisherman. He talks to his boat more than to people',
    'an uncle who told me adventurers die young. I write him every birthday to prove him wrong',
    'nobody by blood. My family is who I travel with',
    'a big sister in the guard. She taught me to fight, and to lose',
    'my parents. They sell bread, and they worry',
}

-- Galka have neither parents nor children. They remember other lives, if they are lucky.
local galkaFamilies =
{
    'no family, we Galka are reborn. But the old miners looked after me',
    'nobody in the way you mean it. We Galka come back, we are not born. I have good friends instead',
    'none. An old smith found me and gave me a hammer. That was enough',
}

local foods =
{
    'apple pie', 'mushroom stew', 'grilled hare', 'roast mutton', 'fish kebabs', 'sushi', 'pumpkin pie', 'tomato soup', 'a meat kebab straight from the fire',
    'rolanberry pie', 'salmon', 'dhalmel stew', 'rice balls', 'ginger cookies', 'tacos', 'melon pie', 'pea soup', 'a good omelette', 'pizza', 'buttered bread and cheese',
}

local worstFoods = { 'boiled crayfish', 'goblin pie', 'anything with eggplant', 'slime juice', 'dried fish older than me', 'San d\'Orian carrots', 'wild onions' }
local drinks     = { 'orange juice', 'Selbina milk', 'hot tea', 'grape juice', 'Windurstian tea', 'apple juice', 'melon juice', 'coffee', 'chocolate milk' }

-- { what it is, why }
local hobbies =
{
    { 'fishing',                 'The line does not care how strong you are. You just have to wait' },
    { 'drawing maps',            'I like to see where I have been. And how often I walked in circles' },
    { 'singing when nobody hears', 'It makes long roads shorter' },
    { 'collecting pretty stones', 'Each one is a place. I still know which is which' },
    { 'cooking for others',      'People are honest when they eat' },
    { 'watching the stars',      'They look the same from every city. That is a comfort' },
    { 'reading old letters and books', 'Somebody was here before us and wrote it down. Is that not wonderful' },
    { 'chocobo riding',          'The wind, and nobody talking to me for a while' },
    { 'gardening',               'I break things for a living. It is nice to see something grow' },
    { 'sewing',                  'After a fight my hands want something quiet to do' },
    { 'playing cards',           'I lose a lot. The stories at the table are worth it' },
    { 'sleeping in the sun',     'You should try it before you laugh' },
}

-- { the dream, why }
local dreams =
{
    { 'to see every place on the map once',                    'I grew up looking at one wall. I want to know what is behind all the others' },
    { 'to open a little inn by the sea',                       'I have slept in so many bad ones. I know exactly how a good one should be' },
    { 'to be so good at what I do that people tell stories',   'Not for the fame. Well. A little for the fame' },
    { 'to fly an airship myself',                              'I watched them every day as a child. Nobody up there ever looked sad' },
    { 'to find out what was there before all of us',           'Those towers and ruins did not build themselves, and nobody can tell me who did' },
    { 'to buy my family a house with a proper roof',           'They gave me everything when there was nothing to give' },
    { 'to raise chocobos',                                     'They are loyal, they are warm, and they never ask what you plan to do with your life' },
    { 'that nobody has to fight the beastmen any more',        'I have seen their camps. They cook dinner too' },
    { 'to learn from a real master one day',                   'I know enough by now to see how much I do not know' },
    { 'a quiet life, some day. Not yet',                       'I want to have earned it first' },
}

-- { the fear, why }
local fears =
{
    { 'deep water',                 'I fell off a pier when I was small. You do not forget that' },
    { 'Tonberries',                 'They walk so slowly. That is the worst part' },
    { 'being forgotten',            'You see so many graves without a name on the road' },
    { 'spiders. Yes, still',        'Eight legs are four too many' },
    { 'being the last one standing', 'Falling is not so bad. Watching the others fall is' },
    { 'the dark in the old crypts', 'The dark itself is fine. It is what breathes in it' },
    { 'heights',                    'I take the airship with my eyes closed' },
    { 'getting old without having lived', 'So I said yes to the road' },
}

-- Why they became an adventurer
local reasons =
{
    'I wanted to see if the stories were true. Most are not. The good ones are',
    'somebody had to earn money, and I was the one who could hit things',
    'I had a quarrel at home and walked out of the gate. Then I liked what was behind it',
    'an adventurer once carried me home when I was lost. I wanted to be that for somebody',
    'I was bored. Honestly. That is all',
    'I was looking for somebody. I did not find them, but I found out that I like the road',
}

local colours  = { 'blue, like the sea at Selbina', 'green', 'red', 'white', 'black. It hides the stains', 'purple', 'gold, and I am not ashamed of it', 'the orange of a campfire' }
local animals  = { 'chocobos', 'cats, and do not tell the Mithra I said it like that', 'rarabs. I feel bad every time I have to fight one', 'sheep. They mind their own business', 'dhalmels. So much neck', 'owls' }
local weathers =
{
    { 'rain',     set{ xi.weather.RAIN, xi.weather.SQUALL } },
    { 'snow',     set{ xi.weather.SNOW, xi.weather.BLIZZARDS } },
    { 'sunshine', set{ xi.weather.NONE, xi.weather.SUNSHINE } },
    { 'wind',     set{ xi.weather.WIND, xi.weather.GALES } },
    { 'fog',      set{ xi.weather.FOG } },
    { 'a proper thunderstorm', set{ xi.weather.THUNDER, xi.weather.THUNDERSTORMS } },
}
local tastes   = { 'elegant', 'cute', 'eastern', 'outdoors', 'dark', 'proud' }
local humours  = { 'dry', 'silly', 'teasing' }
local quirks   =
{
    'I talk in my sleep', 'I always count the doors when I enter a place', 'I can not pass a chocobo without saying hello', 'I hum when I am nervous', 'I name my weapons',
    'I keep every letter I get', 'I always sit facing the door', 'I can not whistle, and it bothers me', 'I eat the crust first', 'I lose every pair of gloves I buy',
}

-----------------------------------
-- Putting one together
-----------------------------------

-- A number from 1 to count that is always the same for the same person and question
local function roll(id, question, count)
    local value = id * 7919 + question * 104729
    value       = bit.bxor(value, bit.rshift(value, 7)) % 2147483647
    return (value * 48271) % 2147483647 % count + 1
end

local function pick(id, question, list)
    return list[roll(id, question, #list)]
end

local function build(entry)
    local id       = entry.id
    local isGalka  = entry.race == xi.race.GALKA
    local kin      = peoples[entry.race]
    local home     = homes[entry.nation] or homes[xi.nation.BASTOK]
    local best     = roll(id, 4, #foods)
    local who      =
    {
        id        = id,
        name      = entry.name,
        race      = entry.race,
        isWoman   = isWoman[entry.race] == true,
        isTaru    = entry.race == xi.race.TARU_M or entry.race == xi.race.TARU_F,
        people    = kin[1],
        peoples   = kin[2],
        age       = kin[3] + roll(id, 1, kin[4] - kin[3] + 1) - 1,
        nation    = home[1],
        home      = pick(id, 2, home[2]),
        family    = pick(id, 3, isGalka and galkaFamilies or families),
        food      = foods[best],
        food2     = foods[best % #foods + 1],
        worst     = pick(id, 5, worstFoods),
        drink     = pick(id, 6, drinks),
        colour    = pick(id, 11, colours),
        animal    = pick(id, 12, animals),
        taste     = pick(id, 14, tastes),
        humour    = pick(id, 15, humours),
        quirk     = pick(id, 16, quirks),
        reason    = pick(id, 17, reasons),
    }

    who.hobby, who.hobbyWhy     = unpack(pick(id, 7, hobbies))
    who.dream, who.dreamWhy     = unpack(pick(id, 8, dreams))
    who.fear, who.fearWhy       = unpack(pick(id, 9, fears))
    who.weather, who.isGoodSky  = unpack(pick(id, 13, weathers))
    return who
end

-- What one of them is called
persona.peopleOf = function(race)
    return peoples[race][1]
end

local known = {}

-- Who an adventurer is, or nil for anybody else
persona.of = function(charId)
    if known[charId] == nil then
        for _, entry in ipairs(AdventurerBody.everybody()) do
            known[entry.id] = known[entry.id] or build(entry)
        end

        known[charId] = known[charId] or false
    end

    return known[charId] or nil
end

-- After somebody was created or changed
persona.forget = function()
    known = {}
end

return persona
