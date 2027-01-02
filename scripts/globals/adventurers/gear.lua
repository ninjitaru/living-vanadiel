-----------------------------------
-- What adventurers know about equipment: what is best for someone right now, and how to get it.
-- "Best" is the highest score among items with a known way to get them that their level can manage: a monster, shop,
-- guild, quest, battlefield, chest or craft.
-----------------------------------
require('scripts/globals/adventurers/supplies')
require('scripts/globals/adventurers/travel')
require('scripts/globals/adventurers/words')
require('scripts/globals/chain_bonus')
-----------------------------------
local learned  = require('scripts/globals/adventurers/learned')
local sources  = require('scripts/globals/adventurers/gear_sources')
local steps    = require('scripts/globals/adventurers/quest_steps')
local supplies = xi.adventurers.supplies
local travel   = xi.adventurers.travel
local words    = xi.adventurers.words
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.gear = xi.adventurers.gear or {}

local gear = xi.adventurers.gear

-----------------------------------
-- What each kind of job wants. Points for one of each.
-----------------------------------

local wants =
{
    fighter =
    {
        [xi.mod.STR          ] = 1.5,
        [xi.mod.DEX          ] = 1.2,
        [xi.mod.VIT          ] = 0.3,
        [xi.mod.AGI          ] = 0.2,
        [xi.mod.ATT          ] = 0.6,
        [xi.mod.ACC          ] = 1,
        [xi.mod.HASTE_GEAR   ] = 0.08, -- 100 is 1%
        [xi.mod.DOUBLE_ATTACK] = 4,
        [xi.mod.TRIPLE_ATTACK] = 6,
        [xi.mod.CRITHITRATE  ] = 3,
        [xi.mod.STORETP      ] = 0.8,
        [xi.mod.EVA          ] = 0.2,
        [xi.mod.DEF          ] = 0.25,
        [xi.mod.HP           ] = 0.08,
    },
    tank =
    {
        [xi.mod.DEF          ] = 0.5,
        [xi.mod.HP           ] = 0.15,
        [xi.mod.VIT          ] = 1,
        [xi.mod.ENMITY       ] = 1.5,
        [xi.mod.STR          ] = 0.6,
        [xi.mod.DEX          ] = 0.6,
        [xi.mod.MND          ] = 0.3,
        [xi.mod.ACC          ] = 0.6,
        [xi.mod.ATT          ] = 0.3,
        [xi.mod.HASTE_GEAR   ] = 0.05,
        [xi.mod.MP           ] = 0.05,
    },
    archer =
    {
        [xi.mod.AGI          ] = 1.3,
        [xi.mod.STR          ] = 0.8,
        [xi.mod.RACC         ] = 1.2,
        [xi.mod.RATT         ] = 0.7,
        [xi.mod.STORETP      ] = 0.8,
        [xi.mod.DEF          ] = 0.2,
        [xi.mod.HP           ] = 0.06,
    },
    nuker =
    {
        [xi.mod.INT          ] = 2,
        [xi.mod.MATT         ] = 2.5,
        [xi.mod.MACC         ] = 1.2,
        [xi.mod.MAGIC_DAMAGE ] = 1.5,
        [xi.mod.MP           ] = 0.12,
        [xi.mod.MPHEAL       ] = 2,
        [xi.mod.REFRESH      ] = 12,
        [xi.mod.FASTCAST     ] = 2,
        [xi.mod.DEF          ] = 0.15,
        [xi.mod.HP           ] = 0.05,
    },
    healer =
    {
        [xi.mod.MND          ] = 2,
        [xi.mod.CURE_POTENCY ] = 3,
        [xi.mod.MP           ] = 0.15,
        [xi.mod.MPHEAL       ] = 2.5,
        [xi.mod.REFRESH      ] = 12,
        [xi.mod.FASTCAST     ] = 2,
        [xi.mod.ENMITY       ] = -0.5,
        [xi.mod.DEF          ] = 0.2,
        [xi.mod.HP           ] = 0.06,
    },
    bard =
    {
        [xi.mod.CHR          ] = 2,
        [xi.mod.MP           ] = 0.05,
        [xi.mod.DEF          ] = 0.25,
        [xi.mod.HP           ] = 0.1,
        [xi.mod.ACC          ] = 0.4,
        [xi.mod.HASTE_GEAR   ] = 0.05,
    },
    battlemage =
    {
        [xi.mod.INT          ] = 1,
        [xi.mod.MND          ] = 1.2,
        [xi.mod.MATT         ] = 1.5,
        [xi.mod.MACC         ] = 1.2,
        [xi.mod.CURE_POTENCY ] = 1.5,
        [xi.mod.MP           ] = 0.12,
        [xi.mod.MPHEAL       ] = 1.5,
        [xi.mod.REFRESH      ] = 12,
        [xi.mod.FASTCAST     ] = 2,
        [xi.mod.STR          ] = 0.5,
        [xi.mod.DEX          ] = 0.4,
        [xi.mod.ACC          ] = 0.4,
        [xi.mod.HASTE_GEAR   ] = 0.05,
        [xi.mod.DEF          ] = 0.25,
        [xi.mod.HP           ] = 0.08,
    },
}

-- Each job's kind, how much the damage of its weapon matters, and its weapon skills from best to worst
local skill = xi.skill
local jobs  =
{
    [xi.job.WAR] = { 'fighter',    1,   { [skill.GREAT_AXE] = 1, [skill.AXE] = 0.95, [skill.GREAT_SWORD] = 0.9, [skill.SWORD] = 0.85, [skill.SCYTHE] = 0.85 } },
    [xi.job.MNK] = { 'fighter',    1,   { [skill.HAND_TO_HAND] = 1 } },
    [xi.job.WHM] = { 'healer',     0.2, { [skill.CLUB] = 1, [skill.STAFF] = 0.9 } },
    [xi.job.BLM] = { 'nuker',      0.1, { [skill.STAFF] = 1, [skill.CLUB] = 0.8 } },
    [xi.job.RDM] = { 'battlemage', 0.5, { [skill.SWORD] = 1, [skill.DAGGER] = 0.95 } },
    [xi.job.THF] = { 'fighter',    1,   { [skill.DAGGER] = 1, [skill.SWORD] = 0.6 } },
    [xi.job.PLD] = { 'tank',       0.8, { [skill.SWORD] = 1, [skill.CLUB] = 0.7 } },
    [xi.job.DRK] = { 'fighter',    1,   { [skill.SCYTHE] = 1, [skill.GREAT_SWORD] = 1 } },
    [xi.job.BST] = { 'fighter',    1,   { [skill.AXE] = 1 } },
    [xi.job.BRD] = { 'bard',       0.3, { [skill.DAGGER] = 1, [skill.STAFF] = 0.8, [skill.SWORD] = 0.8, [skill.STRING_INSTRUMENT] = 1, [skill.WIND_INSTRUMENT] = 1 } },
    [xi.job.RNG] = { 'archer',     0.3, { [skill.AXE] = 1, [skill.DAGGER] = 1, [skill.ARCHERY] = 1, [skill.MARKSMANSHIP] = 1 } },
    [xi.job.SAM] = { 'fighter',    1,   { [skill.GREAT_KATANA] = 1, [skill.POLEARM] = 0.8 } },
    [xi.job.NIN] = { 'fighter',    1,   { [skill.KATANA] = 1, [skill.DAGGER] = 0.6 } },
    [xi.job.DRG] = { 'fighter',    1,   { [skill.POLEARM] = 1 } },
    [xi.job.SMN] = { 'healer',     0.1, { [skill.STAFF] = 1, [skill.CLUB] = 0.8 } },
    [xi.job.BLU] = { 'fighter',    1,   { [skill.SWORD] = 1 } },
    [xi.job.COR] = { 'archer',     0.3, { [skill.SWORD] = 1, [skill.DAGGER] = 1, [skill.MARKSMANSHIP] = 1 } },
    [xi.job.PUP] = { 'fighter',    1,   { [skill.HAND_TO_HAND] = 1 } },
    [xi.job.DNC] = { 'fighter',    1,   { [skill.DAGGER] = 1, [skill.SWORD] = 0.6 } },
    [xi.job.SCH] = { 'nuker',      0.1, { [skill.STAFF] = 1, [skill.CLUB] = 0.8 } },
    [xi.job.GEO] = { 'nuker',      0.1, { [skill.CLUB] = 1, [skill.STAFF] = 0.9 } },
    [xi.job.RUN] = { 'tank',       0.9, { [skill.GREAT_SWORD] = 1, [skill.SWORD] = 0.7 } },
}

gear.slots =
{
    xi.slot.MAIN,  xi.slot.SUB,   xi.slot.RANGED, xi.slot.HEAD, xi.slot.BODY,  xi.slot.HANDS, xi.slot.LEGS,
    xi.slot.FEET,  xi.slot.NECK,  xi.slot.WAIST,  xi.slot.EAR1, xi.slot.EAR2, xi.slot.RING1, xi.slot.RING2, xi.slot.BACK,
}

-- Two alike: never the same item in both
local twin =
{
    [xi.slot.SUB  ] = xi.slot.MAIN,
    [xi.slot.EAR2 ] = xi.slot.EAR1,
    [xi.slot.RING2] = xi.slot.RING1,
}

gear.slotNames =
{
    [xi.slot.MAIN ] = 'weapon',
    [xi.slot.SUB  ] = 'shield hand',
    [xi.slot.RANGED] = 'ranged weapon',
    [xi.slot.HEAD ] = 'headgear',
    [xi.slot.BODY ] = 'body armor',
    [xi.slot.HANDS] = 'gloves',
    [xi.slot.LEGS ] = 'legs',
    [xi.slot.FEET ] = 'boots',
    [xi.slot.NECK ] = 'necklace',
    [xi.slot.WAIST] = 'belt',
    [xi.slot.EAR1 ] = 'earring',
    [xi.slot.EAR2 ] = 'earring',
    [xi.slot.RING1] = 'ring',
    [xi.slot.RING2] = 'ring',
    [xi.slot.BACK ] = 'cape',
}

-----------------------------------
-- Scoring
-----------------------------------

local gil       = 65535
local infoById  = {}
local modScores = {}

local function infoOf(itemId)
    if infoById[itemId] == nil then
        -- Gil sits in the inventory as an item too
        infoById[itemId] = itemId ~= gil and AdventurerAtlas.equipment(itemId) or false
    end

    return infoById[itemId]
end

local function modScore(itemId, kind)
    modScores[kind] = modScores[kind] or {}
    if not modScores[kind][itemId] then
        local item  = GetReadOnlyItem(itemId)
        local score = 0
        for mod, points in pairs(wants[kind]) do
            score = score + item:getMod(mod) * points
        end

        modScores[kind][itemId] = score
    end

    return modScores[kind][itemId]
end

local rangedSkills = set{ xi.skill.ARCHERY, xi.skill.MARKSMANSHIP, xi.skill.STRING_INSTRUMENT, xi.skill.WIND_INSTRUMENT }

-- A weapon they never practised misses a lot, so it only counts for part of its damage
local function practice(someone, weaponSkill)
    local highest = someone:getMaxSkillLevel(someone:getMainLvl(), someone:getMainJob(), weaponSkill)
    if highest <= 0 then
        return 0
    end

    return 0.4 + 0.6 * math.min(1, someone:getCharSkillLevel(weaponSkill) / 10 / highest)
end

-- A weapon in each hand, from being a ninja, dancer or thief or from their support job
local function usesBothHands(someone)
    return someone:hasTrait(xi.trait.DUAL_WIELD)
end

-- Whether it can go in this slot at all, whatever their level
local function fits(someone, info, slot)
    if
        not info or
        bit.band(info.slots, bit.lshift(1, slot)) == 0 or
        bit.band(info.jobs, bit.lshift(1, someone:getMainJob() - 1)) == 0
    then
        return false
    end

    if slot == xi.slot.SUB then
        return info.shield or
            (usesBothHands(someone) and not info.twoHanded and info.skill ~= xi.skill.HAND_TO_HAND and jobs[someone:getMainJob()][3][info.skill] ~= nil)
    elseif slot == xi.slot.RANGED then
        return rangedSkills[info.skill] == true and jobs[someone:getMainJob()][3][info.skill] ~= nil
    elseif slot == xi.slot.MAIN then
        return jobs[someone:getMainJob()][3][info.skill] ~= nil
    end

    return true
end

-- How good an item is for someone. 0 if they cannot use it.
gear.score = function(someone, itemId, slot)
    local info = itemId and itemId > 0 and infoOf(itemId)
    if not fits(someone, info, slot) then
        return 0
    end

    local job   = jobs[someone:getMainJob()]
    local score = modScore(itemId, job[1]) + 0.1
    if
        info.damage and
        info.damage > 0 and
        slot <= xi.slot.RANGED and
        info.delay > 0
    then
        local damage = info.damage
        local matter = slot == xi.slot.RANGED and 1 or job[2]
        if info.skill == xi.skill.HAND_TO_HAND then
            -- Both fists hit, on top of what bare hands do
            damage = (damage + 3 + someone:getMainLvl() / 3) * 2
        end

        -- Two weapons are faster than one
        if
            slot == xi.slot.MAIN and
            not info.twoHanded and
            info.skill ~= xi.skill.HAND_TO_HAND and
            usesBothHands(someone)
        then
            matter = matter * 1.15
        end

        score = score + damage / info.delay * 600 * matter * job[3][info.skill] * practice(someone, info.skill)
    end

    -- Skillchains are about a tenth of what a fighter does, magic bursts more of what a caster does
    local skillchain, burst = xi.chainBonus.ofItem(itemId)
    local part              = job[1] == 'nuker' and burst * 0.3 or skillchain * 0.1
    return math.max(score * (1 + part / 100), 0.1)
end

local function usable(someone, itemId, level)
    return infoOf(itemId).level <= (level or someone:getMainLvl()) and someone:canEquipItem(itemId)
end

local function wornScore(someone, slot)
    return gear.score(someone, someone:getEquipID(slot), slot)
end

local function holdsTwoHanded(someone)
    local info = infoOf(someone:getEquipID(xi.slot.MAIN))
    return info and (info.twoHanded or info.skill == xi.skill.HAND_TO_HAND)
end

-----------------------------------
-- Ways to get an item
-----------------------------------

gear.eschiteOre = 9130

gear.craftNames =
{
    ['Wood'   ] = 'Woodworking',
    ['Smith'  ] = 'Smithing',
    ['Gold'   ] = 'Goldsmithing',
    ['Cloth'  ] = 'Clothcraft',
    ['Leather'] = 'Leathercraft',
    ['Bone'   ] = 'Bonecraft',
    ['Alchemy'] = 'Alchemy',
    ['Cook'   ] = 'Cooking',
}

local function addShops(ways, source)
    for _, shop in ipairs(source.shops or {}) do
        -- Some prices are only there to keep people from buying it
        if shop[1] < 1000000 then
            table.insert(ways, { kind = 'shop', price = shop[1], zone = shop[2], npc = shop[3], x = shop[4], y = shop[5], z = shop[6] })
        end
    end

    for _, shop in ipairs(source.guilds or {}) do
        table.insert(ways, { kind = 'guild', price = shop[1], zone = shop[2], npc = shop[3], x = shop[4], y = shop[5], z = shop[6] })
    end

    for _, shop in ipairs(source.sparks or {}) do
        table.insert(ways, { kind = 'sparks', sparks = shop[1], zone = shop[2], npc = shop[3], x = shop[4], y = shop[5], z = shop[6] })
    end
end

-- The strong monsters of escha_hunts.lua are an idea of this fork. Without them there is no ore and there are no Domain Points.
local function isHuntOn()
    return xi.settings.main.ESCHA_HUNT_RESPAWN > 0
end

-- Where a curse is lifted. scarce: what nobody can get for it.
local function addAbjurations(ways, source)
    for _, trade in ipairs(source.abjurations or {}) do
        table.insert(ways, { kind = 'abjuration', trades = { trade[1], trade[2] }, counts = {}, zone = trade[3], npc = trade[4], x = trade[5], y = trade[6], z = trade[7], scarce = trade[8] or (not isHuntOn() and trade[9]) or nil })
    end
end

-- What those who beat the strong monsters of escha_hunts.lua can get
local function addHighest(ways, source, isMaterial)
    for _, shop in ipairs(isHuntOn() and source.domain or {}) do
        table.insert(ways, { kind = 'domain', points = shop[1], zone = shop[2], npc = shop[3], x = shop[4], y = shop[5], z = shop[6] })
    end

    if source.trove then
        table.insert(ways, { kind = 'trove', zone = xi.zone.LOWER_JEUNO, chance = source.trove, isMaterial = isMaterial })
    end
end

-- What a monster really drops here, from the chance in its list: see AdjustDropRate in charutils.cpp
local function dropChance(listed)
    return math.min(100, math.max(listed * xi.settings.map.DROP_RATE_MULTIPLIER, xi.settings.map.DROP_RATE_MINIMUM))
end

-- What takes a tool, a rod or something to call a monster with. They tell about these, but do not do them alone.
local function addErrands(ways, source, level)
    for _, spot in ipairs(source.fishing or {}) do
        table.insert(ways, { kind = 'fish', zone = spot[1], skill = spot[2] })
    end

    for _, spot in ipairs(source.gathering or {}) do
        table.insert(ways, { kind = 'gather', zone = spot[1], how = spot[2], tool = spot[3], chance = spot[4] })
    end

    for _, monster in ipairs(source.called or {}) do
        -- A whole party goes after these
        if monster[3] <= level + 15 then
            table.insert(ways, { kind = 'call', zone = monster[1], monster = monster[2], chance = dropChance(monster[4]), trades = monster[5], passes = monster[6], after = monster[7] })
        end
    end
end

-- How far someone is with a quest. Those without a quest log tell it by what they give and where they keep count.
gear.questStatus = function(someone, log, questId)
    local favour = log == 'favour' and steps.favour[questId]
    if not favour then
        return someone:getQuestStatus(log, questId)
    elseif someone:hasItem(favour.gives) then
        return xi.questStatus.QUEST_COMPLETED
    end

    return someone:getCharVar(favour.progress) > 0 and xi.questStatus.QUEST_ACCEPTED or xi.questStatus.QUEST_AVAILABLE
end

-- The ways that someone can manage, easiest first: { kind, zone, ... }. A craft has no zone. level is for looking ahead.
gear.ways = function(someone, itemId, level)
    local source = sources[itemId]
    level        = level or someone:getMainLvl()
    local ways   = {}
    if not source then
        return ways
    end

    addShops(ways, source)
    for _, drop in ipairs(source.drops or {}) do
        local notorious = drop[7]
        local isHunt    = drop[8] == true
        local highest   = level + (notorious and 2 or 4)
        if isHunt then
            highest = level >= 99 and isHuntOn() and math.huge or 0
        end

        if
            drop[4] <= highest and
            AdventurerAtlas.isWild(drop[1])
        then
            table.insert(ways, { kind = 'drop', zone = drop[1], monster = drop[2], name = drop[3], lowest = drop[4], highest = drop[5], chance = dropChance(drop[6]), listed = drop[6], notorious = notorious, hunt = isHunt })
        end
    end

    for _, quest in ipairs(source.quests or {}) do
        if
            quest[7] <= level and
            not utils.contains(itemId, quest[8]) and
            gear.questStatus(someone, quest[1], quest[2]) ~= xi.questStatus.QUEST_COMPLETED
        then
            table.insert(ways, { kind = 'quest', log = quest[1], quest = quest[2], title = quest[3], npc = quest[4], zone = quest[5], fame = quest[6], trades = quest[8], counts = quest[9] or {} })
        end
    end

    -- { kind, skill needed }. Someone else may be able to make it.
    if source.craft then
        table.insert(ways, { kind = 'craft', craft = source.craft[1], skill = source.craft[2] })
    end

    for _, battle in ipairs(source.battles or {}) do
        if battle[3] <= level then
            table.insert(ways, { kind = 'battle', zone = battle[1], title = battle[2], limit = battle[3], players = battle[4], entry = battle[5], pass = battle[6], chance = battle[7] })
        end
    end

    for _, chest in ipairs(source.chests or {}) do
        table.insert(ways, { kind = 'chest', zone = chest[1], chest = chest[2], key = chest[3], chance = chest[4] })
    end

    for _, casket in ipairs(source.caskets or {}) do
        table.insert(ways, { kind = 'casket', zone = casket[1], chance = casket[2] })
    end

    addAbjurations(ways, source)
    addErrands(ways, source, level)
    if level >= 99 then
        addHighest(ways, source, not infoOf(itemId))
    end

    return ways
end

gear.itemName = function(itemId)
    local item = GetReadOnlyItem(itemId)
    local name = item and string.gsub(item:getName(), '_', ' ') or 'thing'

    -- "Ash lumber" is enough for a piece of it
    if not infoOf(itemId) then
        name = string.gsub(name, '^%l+ of ', '')
    end

    return (string.gsub(string.gsub(name, '^%l', string.upper), ' %l', string.upper))
end

local isPair = bit.bor(bit.lshift(1, xi.slot.HANDS), bit.lshift(1, xi.slot.LEGS), bit.lshift(1, xi.slot.FEET))

-- "a Dagger", "an Ash Lumber", "a pair of Leather Gloves"
gear.oneOf = function(itemId)
    local name = gear.itemName(itemId)
    local info = infoOf(itemId)
    if info and bit.band(info.slots, isPair) ~= 0 and string.find(name, '[^s]s$') then
        return string.format('a pair of %s', name)
    end

    return string.format('%s %s', string.find(name, '^[AEIOU]') and 'an' or 'a', name)
end

local function pretty(name)
    if string.sub(name, 1, 1) == '_' then
        return 'the door'
    end

    return (string.gsub(name, '_', ' '))
end

gear.pretty = pretty

-- "about 1 time in 20"
local function oddsOf(chance)
    if chance >= 60 then
        return 'almost every time'
    end

    return string.format('about 1 time in %u', math.max(2, math.floor(100 / chance + 0.5)))
end

gear.oddsOf = oddsOf

local function describeBattle(way, zone)
    local limit = way.limit > 0 and string.format('level limit %u, ', way.limit) or ''
    local text  = string.format('It is a reward of the battle "%s" in %s (%sup to %u people), %s.', way.title, zone, limit, way.players, oddsOf(way.chance))
    if way.entry > 0 then
        local before = sources[way.entry] and sources[way.entry].battles
        local where  = 'Shami in Port Jeuno has those for beastmen\'s seals.'
        if before then
            where = string.format('That one is a reward of "%s" in %s, %s.', before[1][2], travel.zoneName(before[1][1]), oddsOf(before[1][7]))
        end

        return string.format('%s Trade %s to get in. %s', text, gear.oneOf(way.entry), where)
    elseif way.pass > 0 then
        return string.format('%s You need a special pass to get in.', text)
    end

    return text
end

-- A monster that only comes when somebody does the right thing
local function describeCall(way, zone)
    local text = string.format('%s drops it in %s, %s, but somebody has to call it.', pretty(way.monster), zone, oddsOf(way.chance))
    if #way.trades > 0 then
        local names = {}
        for _, itemId in ipairs(way.trades) do
            table.insert(names, gear.itemName(itemId))
        end

        text = string.format('%s Trade this to the ??? there: %s.', text, table.concat(names, ', '))
        return way.after and string.format('%s Beat what comes first, %u times, and it follows.', text, way.after) or text
    elseif string.find(way.passes[1], 'Abyssite', 1, true) then
        return string.format('%s That takes %s. Buy a Clear Abyssite from Assai Nybaem in Ru\'Lude Gardens, rest where it points, and beat what comes. With luck it changes into a better one.', text, way.passes[1])
    end

    return string.format('%s Touch the ??? there with these key items: %s.', text, table.concat(way.passes, ', '))
end

local describe =
{
    ['shop'] = function(someone, way, zone)
        return string.format('%s sells it in %s for about %u gil.', pretty(way.npc), zone, way.price)
    end,

    ['guild'] = function(someone, way, zone)
        return string.format('The guild shop of %s in %s sells it for about %u gil. Guilds close at night and on holidays.', pretty(way.npc), zone, way.price)
    end,

    ['sparks'] = function(someone, way, zone)
        return string.format('%s in %s trades it for %u Sparks of Eminence. You have %u. You get them for Records of Eminence, the goals in your quest menu.', pretty(way.npc), zone, way.sparks, someone:getCurrency('spark_of_eminence'))
    end,

    ['domain'] = function(someone, way, zone)
        return string.format('%s in %s has it for %u Domain Points. You have %u. The strong monsters in Escha - Ru\'Aun give them to everyone who is there.', pretty(way.npc), zone, way.points, someone:getCurrency('domain_points'))
    end,

    ['abjuration'] = function(someone, way, zone)
        local text = string.format('Trade %s and %s to %s in %s for it.', gear.itemName(way.trades[1]), gear.itemName(way.trades[2]), pretty(way.npc), zone)
        if not way.scarce then
            return text
        end

        local trove = sources[way.scarce] and sources[way.scarce].trove
        local where = trove and string.format('that is only in the A.M.A.N. Trove, in about 1 chest in %u. I would not wait for it', 100 / trove) or 'I know no way to get that'
        if way.scarce == way.trades[1] then
            return string.format('%s The first one is the trouble: %s.', text, where)
        end

        return string.format('%s The second one takes %s, and %s.', text, gear.itemName(way.scarce), where)
    end,

    ['fish'] = function(someone, way, zone)
        return string.format('You can fish it up in %s, with a fishing skill of about %u.', zone, way.skill)
    end,

    ['gather'] = function(someone, way, zone)
        return string.format('You can get it by %s in %s, %s. Bring a few of these: %s.', way.how, zone, oddsOf(way.chance), gear.itemName(way.tool))
    end,

    ['call'] = function(someone, way, zone)
        return describeCall(way, zone)
    end,

    ['trove'] = function(someone, way, zone)
        if way.isMaterial then
            return string.format('It is in about 1 chest in %u of the A.M.A.N. Trove. Greyson in %s has the orbs to get in, for silver vouchers.', 100 / way.chance, zone)
        end

        return string.format('With a lot of luck it is in a chest of the A.M.A.N. Trove. Greyson in %s has the orbs to get in, for silver vouchers. There is much more of that kind in there, so go for anything good.', zone)
    end,

    ['drop'] = function(someone, way, zone)
        if way.hunt and way.chance < 60 then
            return string.format('%s, one of the strong monsters in %s, drops it %s. Kouryu there can have it too. Bring a full party.', pretty(way.monster), zone, oddsOf(way.chance))
        elseif way.hunt then
            return string.format('The strong monsters in %s drop it. %s does it %s. Bring a full party.', zone, pretty(way.monster), oddsOf(way.chance))
        end

        local what = way.notorious and 'a rare one, so be patient' or string.format('level %u to %u', way.lowest, way.highest)
        return string.format('%s drops it in %s (%s), %s.', pretty(way.monster), zone, what, oddsOf(way.chance))
    end,

    ['craft'] = function(someone, way)
        return string.format('It is made with %s, level %u.', gear.craftNames[way.craft], way.skill)
    end,

    ['battle'] = function(someone, way, zone)
        return describeBattle(way, zone)
    end,

    ['chest'] = function(someone, way, zone)
        return string.format('It can be in a treasure %s in %s, %s. The monsters there drop the %s.', way.chest, zone, oddsOf(way.chance), gear.itemName(way.key))
    end,

    ['casket'] = function(someone, way, zone)
        if string.find(zone, '^Abyssea') then
            return string.format('Monsters in %s sometimes leave a gold chest behind, and each thing in there is it %s.', zone, oddsOf(way.chance))
        end

        return string.format('Monsters in %s sometimes leave a casket behind, and it can be in there, %s.', zone, oddsOf(way.chance))
    end,
}

gear.describeWay = function(someone, way)
    local zone = way.zone and travel.zoneName(way.zone)
    if describe[way.kind] then
        return describe[way.kind](someone, way, zone)
    end

    local text = string.format('It is the reward for the quest "%s". Talk to %s in %s.', way.title, pretty(way.npc), zone)
    if gear.questStatus(someone, way.log, way.quest) == xi.questStatus.QUEST_ACCEPTED then
        text = string.format('It is the reward for "%s", which you already started. See %s in %s.', way.title, pretty(way.npc), zone)
    elseif way.fame > 1 then
        text = string.format('%s You need fame level %u there.', text, way.fame)
    end

    if #way.trades > 0 then
        local names = {}
        for _, itemId in ipairs(way.trades) do
            table.insert(names, gear.itemName(itemId))
        end

        text = string.format('%s Bring: %s.', text, table.concat(names, ', '))
    end

    return text
end

-----------------------------------
-- The best there is
-----------------------------------

local candidates = {}

-- Every item with a source that a job can use in a slot, by level
local function candidatesFor(someone, slot)
    local key = someone:getMainJob() * 32 + slot
    if not candidates[key] then
        candidates[key] = {}
        for itemId, _ in pairs(sources) do
            if fits(someone, infoOf(itemId), slot) then
                table.insert(candidates[key], itemId)
            end
        end

        table.sort(candidates[key])
    end

    return candidates[key]
end

-- Everything better than what they wear in one slot, best first: { item, slot, score, gain, ways }
gear.upgradesFor = function(someone, slot)
    local found = {}
    if slot == xi.slot.SUB and holdsTwoHanded(someone) then
        return found
    end

    local worn  = wornScore(someone, slot)
    local other = twin[slot] and someone:getEquipID(twin[slot]) or 0
    if slot == xi.slot.EAR1 or slot == xi.slot.RING1 then
        other = someone:getEquipID(slot + 1)
    end

    for _, itemId in ipairs(candidatesFor(someone, slot)) do
        if itemId ~= other and usable(someone, itemId) then
            local score = gear.score(someone, itemId, slot)
            if score > worn * 1.02 + 0.2 then
                table.insert(found, { item = itemId, slot = slot, score = score, gain = score - worn })
            end
        end
    end

    table.sort(found, function(a, b)
        if a.score == b.score then
            return a.item < b.item
        end

        return a.score > b.score
    end)

    -- Looking up the ways is the slow part, so it waits until the order is known
    local reachable = {}
    for _, upgrade in ipairs(found) do
        upgrade.ways = {}
        for _, way in ipairs(gear.ways(someone, upgrade.item)) do
            if not way.scarce then
                table.insert(upgrade.ways, way)
            end
        end

        if #upgrade.ways > 0 then
            table.insert(reachable, upgrade)
        end
    end

    return reachable
end

gear.levelOf = function(itemId)
    return infoOf(itemId).level
end

-- Whether any job they know can wear it, which is all it takes to show it
gear.canShow = function(someone, itemId)
    local info = infoOf(itemId)
    for job = xi.job.WAR, info and xi.job.RUN or 0 do
        if
            bit.band(info.jobs, bit.lshift(1, job - 1)) ~= 0 and
            someone:getJobLevel(job) >= info.level
        then
            return true
        end
    end

    return false
end

-- The best weapons for someone's job at any level, whatever they have now: { item, slot, score, ways }. weaponSkill: only this
-- kind, or nil. For those who shoot it
-- is what they shoot with, once there is something.
gear.bestWeapons = function(someone, level, count, wanted, weaponSkill)
    local slot  = wanted or (jobs[someone:getMainJob()][1] == 'archer' and xi.slot.RANGED) or xi.slot.MAIN
    local found = {}
    for _, itemId in ipairs(candidatesFor(someone, slot)) do
        if
            infoOf(itemId).level <= level and
            (not weaponSkill or infoOf(itemId).skill == weaponSkill) and
            someone:canEquipItem(itemId, false)
        then
            table.insert(found, { item = itemId, slot = slot, score = gear.score(someone, itemId, slot) })
        end
    end

    table.sort(found, function(a, b)
        if a.score == b.score then
            return a.item < b.item
        end

        return a.score > b.score
    end)

    local reachable = {}
    for _, entry in ipairs(found) do
        entry.ways = {}
        for _, way in ipairs(gear.ways(someone, entry.item, level)) do
            if not way.scarce then
                table.insert(entry.ways, way)
            end
        end

        if #entry.ways > 0 then
            table.insert(reachable, entry)
        end

        if #reachable >= count then
            break
        end
    end

    if #reachable == 0 and slot == xi.slot.RANGED and not weaponSkill then
        return gear.bestWeapons(someone, level, count, xi.slot.MAIN)
    end

    return reachable
end

-- The best they could be wearing in a slot, or nil when they already are
gear.best = function(someone, slot)
    return gear.upgradesFor(someone, slot)[1]
end

-- The best upgrade for each slot that is not perfect yet, biggest improvement first
gear.wishes = function(someone)
    local wishes = {}
    for _, slot in ipairs(gear.slots) do
        local best = gear.best(someone, slot)
        if best and slot ~= xi.slot.EAR2 and slot ~= xi.slot.RING2 then
            table.insert(wishes, best)
        end
    end

    table.sort(wishes, function(a, b)
        return a.gain > b.gain
    end)

    return wishes
end

-- The slot where an item would improve what they wear, or nil
gear.improves = function(someone, itemId)
    local info = infoOf(itemId)
    if not info or not usable(someone, itemId) then
        return nil
    end

    for _, slot in ipairs(gear.slots) do
        local blocked = slot == xi.slot.SUB and holdsTwoHanded(someone)
        local other   = twin[slot] and someone:getEquipID(twin[slot]) == itemId
        if
            not blocked and
            not other and
            gear.score(someone, itemId, slot) > wornScore(someone, slot) * 1.02 + 0.2
        then
            return slot
        end
    end
end

-----------------------------------
-- What an adventurer carries
-----------------------------------

-- Where someone wears an item, or nil
local function wornSlot(someone, item)
    for slot = 0, xi.MAX_SLOTID do
        local worn = someone:getEquippedItem(slot)
        if
            worn and
            worn:getID() == item:getID() and
            worn:getSlotID() == item:getSlotID() and
            worn:getLocationID() == item:getLocationID()
        then
            return slot
        end
    end
end

local function isWorn(someone, item)
    return wornSlot(someone, item) ~= nil
end

-- Whether it can go in this slot for their job
gear.goesIn = function(someone, itemId, slot)
    return fits(someone, infoOf(itemId), slot) == true
end

-- Whether a weapon leaves no hand free
gear.fillsBothHands = function(itemId)
    local info = infoOf(itemId)
    return info ~= false and (info.twoHanded or info.skill == xi.skill.HAND_TO_HAND)
end

-- The best of a list for a slot, whether or not there is a way to get it. Not those in except: { [item] = true }.
gear.bestOf = function(someone, slot, list, count, except)
    local found = {}
    for _, itemId in ipairs(list) do
        if
            not except[itemId] and
            fits(someone, infoOf(itemId), slot) and
            usable(someone, itemId)
        then
            table.insert(found, { item = itemId, score = gear.score(someone, itemId, slot) })
        end
    end

    table.sort(found, function(a, b)
        if a.score == b.score then
            return a.item < b.item
        end

        return a.score > b.score
    end)

    local best = {}
    for index = 1, math.min(count, #found) do
        table.insert(best, found[index].item)
    end

    return best
end

-- Puts on the best of what it carries. Returns whether anything changed.
gear.wearBest = function(adventurer)
    local changed = false
    for _, slot in ipairs(gear.slots) do
        local bestItem
        local bestScore = wornScore(adventurer, slot) * 1.02 + 0.2
        for _, item in ipairs(adventurer:getItems()) do
            local itemId = item:getID()
            local info   = infoOf(itemId)
            if
                info and
                fits(adventurer, info, slot) and
                not (slot == xi.slot.SUB and holdsTwoHanded(adventurer)) and
                usable(adventurer, itemId) and
                not isWorn(adventurer, item)
            then
                local score = gear.score(adventurer, itemId, slot)
                if score > bestScore then
                    bestItem  = itemId
                    bestScore = score
                end
            end
        end

        if bestItem then
            adventurer:equipItem(bestItem, nil, slot)
            changed = changed or adventurer:getEquipID(slot) == bestItem
        end
    end

    return changed
end

-----------------------------------
-- Borrowed gear
-----------------------------------
-- Someone who takes another job because a party needs it has nothing to wear for it. It borrows ordinary equipment of its
-- level and gives it back after the party. The name on an item tells which ones are borrowed, also after a restart.

local borrowedName = 'Borrowed'

-- What to borrow by job, level and race: { { item, slot } }
local outfits = {}

-- Something anyone of a level can get: from a shop, a guild, for sparks, from an ordinary monster or a crafter of about that level. Nothing of
-- high quality and nothing from a boss, a battlefield, a chest or a quest.
gear.isOrdinary = function(itemId, level)
    if gear.itemName(itemId):find('%+%d') then
        return false
    end

    local source = sources[itemId]
    for _, drop in ipairs(source.drops or {}) do
        if not drop[7] and drop[4] <= level + 4 then
            return true
        end
    end

    for _, shop in ipairs(source.shops or {}) do
        if shop[1] < 1000000 then
            return true
        end
    end

    return source.guilds ~= nil or source.sparks ~= nil or (source.craft ~= nil and source.craft[2] <= level + 10)
end

gear.isBorrowed = function(item)
    return item:getSignature() == borrowedName
end

-- Gone for good, also when it wears it
gear.takeAway = function(adventurer, item)
    local itemId = item:getID()
    local slot   = wornSlot(adventurer, item)
    if slot then
        adventurer:unequipItem(slot)
    end

    adventurer:delItemAt(itemId, 1, item:getLocationID(), item:getSlotID())
end

gear.giveBack = function(adventurer)
    for _, item in ipairs(adventurer:getItems()) do
        if gear.isBorrowed(item) then
            gear.takeAway(adventurer, item)
        end
    end
end

-- Puts on the best ordinary equipment wherever that beats its own. older leaves out that of the last so many levels.
gear.borrow = function(adventurer, older)
    gear.giveBack(adventurer)
    gear.wearBest(adventurer)

    local level = adventurer:getMainLvl()
    local key   = string.format('%u %u %u %u', adventurer:getMainJob(), level, adventurer:getRace(), older or 0)
    local known = outfits[key]
    if not known then
        -- Worked out as if it had nothing, so that it suits everyone
        known = {}
        for _, slot in ipairs(gear.slots) do
            for _, itemId in ipairs(candidatesFor(adventurer, slot)) do
                if
                    infoOf(itemId).level <= level - (older or 0) and
                    usable(adventurer, itemId) and
                    gear.isOrdinary(itemId, level)
                then
                    table.insert(known, { item = itemId, slot = slot, score = gear.score(adventurer, itemId, slot) })
                end
            end
        end

        table.sort(known, function(a, b)
            if a.score == b.score then
                return a.item < b.item
            end

            return a.score > b.score
        end)

        outfits[key] = known
    end

    local done = {}
    for _, slot in ipairs(gear.slots) do
        for _, entry in ipairs(known) do
            if entry.slot == slot and not done[slot] then
                local blocked = slot == xi.slot.SUB and holdsTwoHanded(adventurer)
                local other   = twin[slot] and adventurer:getEquipID(twin[slot]) == entry.item
                if blocked or entry.score <= wornScore(adventurer, slot) * 1.02 + 0.2 then
                    done[slot] = true
                elseif not other and not adventurer:hasItem(entry.item) then
                    adventurer:addItem({ id = entry.item, signature = borrowedName, silent = true })
                    adventurer:equipItem(entry.item, nil, slot)
                    done[slot] = true
                end
            end
        end
    end
end

-----------------------------------
-- What it has to give away
-----------------------------------

gear.canTrade = function(itemId)
    return bit.band(GetItemFlagsByID(itemId), xi.itemFlag.EXCLUSIVE) == 0
end

-- Something it carries, does not wear and may trade that would improve what a player wears
gear.findGift = function(adventurer, player, refused)
    for _, item in ipairs(adventurer:getItems()) do
        local itemId = item:getID()
        if
            infoOf(itemId) and
            gear.canTrade(itemId) and
            not refused[itemId] and
            not player:hasItem(itemId) and
            not isWorn(adventurer, item) and
            not gear.isBorrowed(item) and
            not xi.adventurers.heirlooms.isOne(adventurer:getID(), itemId) and
            gear.improves(player, itemId)
        then
            return itemId
        end
    end
end

-- Inventory slots of what it can sell: no use to it now, and equipment only once outgrown. keep(item) spares more.
gear.findJunk = function(adventurer, keep)
    local junk = {}
    for _, item in ipairs(adventurer:getItems()) do
        local itemId = item:getID()
        local info   = infoOf(itemId)
        local useful = info and info.level > adventurer:getMainLvl() - 10
        if
            item:getSlotID() > 0 and
            not useful and
            not supplies.isSupply(itemId) and
            not keep(itemId) and
            not gear.isBorrowed(item) and
            not isWorn(adventurer, item) and
            not xi.adventurers.heirlooms.isOne(adventurer:getID(), itemId)
        then
            table.insert(junk, item:getSlotID())
        end
    end

    return junk
end

-- How many it has that it does not wear
gear.spare = function(someone, itemId)
    if
        infoOf(itemId) and
        AdventurerBody.isAdventurer(someone:getID()) and
        xi.adventurers.heirlooms.isOne(someone:getID(), itemId)
    then
        return 0
    end

    local count = someone:getItemCount(itemId)
    for slot = 0, xi.MAX_SLOTID do
        if someone:getEquipID(slot) == itemId then
            count = count - 1
        end
    end

    for _, item in ipairs(someone:getItems()) do
        if
            item:getID() == itemId and
            gear.isBorrowed(item) and
            not isWorn(someone, item)
        then
            count = count - 1
        end
    end

    return math.max(count, 0)
end

-----------------------------------
-- What an adventurer can get by itself
-----------------------------------

-- How much work a way is for an adventurer on its own, or nil if it is not up to that
gear.effort = function(adventurer, way)
    if way.kind == 'shop' and way.price <= adventurer:getGil() then
        return 5
    elseif way.kind == 'guild' and way.price * 1.5 <= adventurer:getGil() then
        return 8
    elseif way.kind == 'sparks' and way.sparks <= adventurer:getCurrency('spark_of_eminence') then
        return 6
    elseif way.kind == 'domain' and way.points <= adventurer:getCurrency('domain_points') then
        return 6
    elseif
        way.kind == 'drop' and
        not way.notorious and
        way.listed >= 1 and
        way.highest <= adventurer:getMainLvl() + 1
    then
        return 5 + 100 / way.listed
    end
end

-- The way to an item that is the least work, with the trip there: way, effort
gear.easiestWay = function(adventurer, itemId)
    local best
    local least
    for _, way in ipairs(gear.ways(adventurer, itemId)) do
        local effort = gear.effort(adventurer, way)
        if effort then
            local legs = #AdventurerAtlas.findRoute(adventurer:getZoneID(), way.zone)
            local near = way.zone == adventurer:getZoneID() or legs > 0
            effort     = effort + legs * 3
            if near and (not least or effort < least) then
                best  = way
                least = effort
            end
        end
    end

    return best, least
end

-- Something good out of the trove for this one, by luck, or nil
gear.fromTrove = function(adventurer)
    if adventurer:getMainLvl() < 99 then
        return nil
    end

    local useful = {}
    for itemId, source in pairs(sources) do
        if
            source.trove and
            not adventurer:hasItem(itemId) and
            gear.improves(adventurer, itemId)
        then
            table.insert(useful, itemId)
        end
    end

    return #useful > 0 and useful[math.randomInt(1, #useful)] or nil
end

-- What Alphollon C Meriard makes of these two
gear.fromAbjuration = function(abjuration, cursed)
    for itemId, source in pairs(sources) do
        for _, trade in ipairs(source.abjurations or {}) do
            if trade[1] == abjuration and trade[2] == cursed then
                return itemId
            end
        end
    end
end

-- The strong monster of Escha that drops this most often, for someone who is up to it
gear.hunt = function(someone, itemId)
    for _, way in ipairs(gear.ways(someone, itemId)) do
        if way.hunt then
            return way
        end
    end
end

-- The names of all strong monsters of Escha that drop this
gear.hunted = function(itemId)
    local names = {}
    for _, drop in ipairs(sources[itemId] and sources[itemId].drops or {}) do
        if drop[8] then
            names[drop[3]] = true
        end
    end

    return names
end

-- The best armor from an abjuration that this one could wear and pay for, and what the abjuration costs, or nil
gear.fromHunts = function(adventurer)
    if adventurer:getMainLvl() < 99 then
        return nil
    end

    for _, slot in ipairs(gear.slots) do
        for _, upgrade in ipairs(gear.upgradesFor(adventurer, slot)) do
            for _, way in ipairs(upgrade.ways) do
                local price = way.kind == 'abjuration' and gear.priceOf(adventurer, way.trades[1])
                if
                    price and
                    price <= adventurer:getCurrency('domain_points') and
                    not string.find(gear.itemName(upgrade.item), '%+%d') and
                    not adventurer:hasItem(upgrade.item)
                then
                    return upgrade.item, price
                end
            end
        end
    end
end

-- What something costs in Domain Points, or nil
gear.priceOf = function(someone, itemId)
    for _, way in ipairs(gear.ways(someone, itemId)) do
        if way.kind == 'domain' then
            return way.points
        end
    end
end

-- The upgrade worth the most for the effort: { item, slot, way }. failed holds items it gave up on.
-- special(way, item) tells the effort of quests and crafts.
gear.chooseErrand = function(adventurer, failed, now, special)
    local best
    local bestValue = 0
    for _, slot in ipairs(gear.slots) do
        for index, upgrade in ipairs(gear.upgradesFor(adventurer, slot)) do
            -- The best few are enough. The rest would only be replaced again.
            if index > 8 then
                break
            end

            if (failed[upgrade.item] or 0) <= now then
                local way, effort = gear.easiestWay(adventurer, upgrade.item)
                for _, other in ipairs(upgrade.ways) do
                    local work = special(other, upgrade.item)
                    if work and (not effort or work < effort) then
                        way    = other
                        effort = work
                    end
                end

                if way and upgrade.gain / effort > bestValue then
                    best      = { item = upgrade.item, slot = slot, way = way }
                    bestValue = upgrade.gain / effort
                end
            end
        end
    end

    return best
end

-----------------------------------
-- Items people ask about
-----------------------------------

local itemIndex

-- What makes a question for a thing out of a word like any other
local askGet = { 'get', 'find', 'buy', 'sell', 'sells', 'sold', 'drop', 'drops', 'farm', 'make', 'craft', 'recipe', 'catch', 'way to' }

-- The item somebody mentions and how sure that is, see words.find
gear.findItem = function(text)
    if not itemIndex then
        local names = {}
        for itemId, _ in pairs(sources) do
            table.insert(names, { gear.itemName(itemId), itemId })
        end

        for _, entry in ipairs(learned.short) do
            if sources[entry[2]] then
                table.insert(names, entry)
            end
        end

        -- Some items share a name, and pairs has no fixed order. The one people wear comes first.
        table.sort(names, function(a, b)
            local first  = infoOf(a[2]) and 0 or 1
            local second = infoOf(b[2]) and 0 or 1
            if first == second then
                return a[2] < b[2]
            end

            return first < second
        end)

        itemIndex = words.index(names)
    end

    -- "Where would you take someone on a first date" is not about the fruit, and "i need to sleep" not about the spell
    local item, sure, name = words.find(text, itemIndex)
    local isCommon         = name and not string.find(name, ' ', 1, true) and words.isOrdinary(string.lower(name))
    if isCommon and not words.says(text, askGet) then
        return nil
    end

    return item, sure, name
end

-- Monsters with a name of their own, and what they drop
local monsterIndex

-- { shown, zone, level, items = { { item, chance } } } of the one that a text names, or nil
gear.findMonster = function(text)
    if not monsterIndex then
        local byName = {}
        local names  = {}
        for itemId, source in pairs(sources) do
            for _, drop in ipairs(source.drops or {}) do
                local key = string.format('%s %u', drop[2], drop[1])
                if drop[7] and not drop[8] and not byName[key] then
                    byName[key] = { shown = drop[2], zone = drop[1], level = drop[5], items = {} }
                    table.insert(names, { string.gsub(drop[2], '_', ' '), byName[key] })
                end

                if byName[key] then
                    table.insert(byName[key].items, { item = itemId, chance = dropChance(drop[6]) })
                end
            end
        end

        for _, monster in pairs(byName) do
            -- What one can wear first
            table.sort(monster.items, function(a, b)
                local first  = infoOf(a.item) and 0 or 1
                local second = infoOf(b.item) and 0 or 1
                return first == second and a.item < b.item or first < second
            end)
        end

        table.sort(names, function(a, b)
            return a[1] == b[1] and a[2].zone < b[2].zone or a[1] < b[1]
        end)

        monsterIndex = words.index(names)
    end

    local found, sure = words.find(text, monsterIndex)
    return sure and sure ~= 'guess' and found or nil
end

-- Every quest that gives equipment, to find one by its title
local questIndex

-- { log, id, title, npc, zone, fame, level, trades, counts } and the items it gives, or nil
gear.questTitle = function(log, questId)
    for _, source in pairs(sources) do
        for _, quest in ipairs(source.quests or {}) do
            if quest[1] == log and quest[2] == questId then
                return quest[3]
            end
        end
    end
end

gear.findQuest = function(text)
    if not questIndex then
        local rewards = {}
        local names   = {}
        for itemId, source in pairs(sources) do
            for _, quest in ipairs(source.quests or {}) do
                if not rewards[quest[3]] then
                    rewards[quest[3]] = { quest = quest, items = {} }
                    table.insert(names, { quest[3], rewards[quest[3]] })
                end

                table.insert(rewards[quest[3]].items, itemId)
            end
        end

        questIndex = words.index(names)
    end

    return words.find(text, questIndex)
end

return gear
