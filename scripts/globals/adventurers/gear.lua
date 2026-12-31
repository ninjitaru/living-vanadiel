-----------------------------------
-- What adventurers know about equipment: what is best for someone right now, and how to get it.
-- "Best" is the highest score among items with a known drop, shop or quest that their level can manage.
-- Crafted items count as an upgrade if someone has one, but nobody is sent out to get them.
-----------------------------------
require('scripts/globals/adventurers/travel')
-----------------------------------
local sources = require('scripts/globals/adventurers/gear_sources')
local travel  = xi.adventurers.travel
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
    [xi.job.BRD] = { 'bard',       0.3, { [skill.DAGGER] = 1, [skill.STAFF] = 0.8, [skill.SWORD] = 0.8 } },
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
    [xi.slot.EAR2 ] = xi.slot.EAR1,
    [xi.slot.RING2] = xi.slot.RING1,
}

gear.slotNames =
{
    [xi.slot.MAIN ] = 'weapon',
    [xi.slot.SUB  ] = 'shield',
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

local rangedSkills = set{ xi.skill.ARCHERY, xi.skill.MARKSMANSHIP }

-- A weapon they never practised misses a lot, so it only counts for part of its damage
local function practice(someone, weaponSkill)
    local highest = someone:getMaxSkillLevel(someone:getMainLvl(), someone:getMainJob(), weaponSkill)
    if highest <= 0 then
        return 0
    end

    return 0.4 + 0.6 * math.min(1, someone:getCharSkillLevel(weaponSkill) / 10 / highest)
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
        return info.shield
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

        score = score + damage / info.delay * 600 * matter * job[3][info.skill] * practice(someone, info.skill)
    end

    return math.max(score, 0.1)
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

-- The ways that someone of this level can manage, easiest first: { kind, zone, ... }
gear.ways = function(someone, itemId)
    local source = sources[itemId]
    local level  = someone:getMainLvl()
    local ways   = {}
    if not source then
        return ways
    end

    for _, shop in ipairs(source.shops or {}) do
        -- Some prices are only there to keep people from buying it
        if shop[1] < 1000000 then
            table.insert(ways, { kind = 'shop', price = shop[1], zone = shop[2], npc = shop[3], x = shop[4], y = shop[5], z = shop[6] })
        end
    end

    for _, drop in ipairs(source.drops or {}) do
        local notorious = drop[7]
        local highest   = level + (notorious and 2 or 4)
        if
            drop[4] <= highest and
            AdventurerAtlas.isWild(drop[1])
        then
            table.insert(ways, { kind = 'drop', zone = drop[1], monster = drop[2], name = drop[3], lowest = drop[4], highest = drop[5], chance = drop[6], notorious = notorious })
        end
    end

    for _, quest in ipairs(source.quests or {}) do
        if
            quest[7] <= level and
            not utils.contains(itemId, quest[8]) and
            someone:getQuestStatus(quest[1], quest[2]) ~= xi.questStatus.QUEST_COMPLETED
        then
            table.insert(ways, { kind = 'quest', log = quest[1], quest = quest[2], title = quest[3], npc = quest[4], zone = quest[5], fame = quest[6], trades = quest[8] })
        end
    end

    return ways
end

gear.itemName = function(itemId)
    local item = GetReadOnlyItem(itemId)
    local name = item and string.gsub(item:getName(), '_', ' ') or 'thing'
    return (string.gsub(string.gsub(name, '^%l', string.upper), ' %l', string.upper))
end

local function pretty(name)
    if string.sub(name, 1, 1) == '_' then
        return 'the door'
    end

    return (string.gsub(name, '_', ' '))
end

gear.describeWay = function(someone, way)
    local zone = travel.zoneName(way.zone)
    if way.kind == 'shop' then
        return string.format('%s sells it in %s for about %u gil.', pretty(way.npc), zone, way.price)
    elseif way.kind == 'drop' then
        local what = way.notorious and 'a rare one, so be patient' or string.format('level %u to %u', way.lowest, way.highest)
        local odds = way.chance >= 60 and 'almost every time' or string.format('about 1 time in %u', math.max(2, math.floor(100 / way.chance + 0.5)))
        return string.format('%s drops it in %s (%s), %s.', pretty(way.monster), zone, what, odds)
    end

    local text = string.format('It is the reward for the quest "%s". Talk to %s in %s.', way.title, pretty(way.npc), zone)
    if someone:getQuestStatus(way.log, way.quest) == xi.questStatus.QUEST_ACCEPTED then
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
        upgrade.ways = gear.ways(someone, upgrade.item)
        if #upgrade.ways > 0 then
            table.insert(reachable, upgrade)
        end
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

local function isWorn(someone, item)
    for slot = 0, xi.MAX_SLOTID do
        local worn = someone:getEquippedItem(slot)
        if
            worn and
            worn:getID() == item:getID() and
            worn:getSlotID() == item:getSlotID() and
            worn:getLocationID() == item:getLocationID()
        then
            return true
        end
    end

    return false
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
            gear.improves(player, itemId)
        then
            return itemId
        end
    end
end

-- Inventory slots of what it can sell: no use to it now, and equipment only once outgrown
gear.findJunk = function(adventurer)
    local junk = {}
    for _, item in ipairs(adventurer:getItems()) do
        local itemId = item:getID()
        local info   = infoOf(itemId)
        local useful = info and info.level > adventurer:getMainLvl() - 10
        if
            item:getSlotID() > 0 and
            not useful and
            not isWorn(adventurer, item)
        then
            table.insert(junk, item:getSlotID())
        end
    end

    return junk
end

-----------------------------------
-- What an adventurer can get by itself
-----------------------------------

-- The upgrade worth the most for the effort: { item, slot, way }. failed holds items it gave up on.
gear.chooseErrand = function(adventurer, failed, now)
    local best
    local bestValue = 0
    for _, slot in ipairs(gear.slots) do
        for index, upgrade in ipairs(gear.upgradesFor(adventurer, slot)) do
            -- The best few are enough. The rest would only be replaced again.
            if index > 8 then
                break
            end

            for _, way in ipairs(upgrade.ways) do
                local effort
                if way.kind == 'shop' and way.price <= adventurer:getGil() then
                    effort = 5
                elseif
                    way.kind == 'drop' and
                    not way.notorious and
                    way.chance >= 1 and
                    way.highest <= adventurer:getMainLvl() + 1
                then
                    effort = 5 + 100 / way.chance
                end

                if effort and (failed[upgrade.item] or 0) <= now then
                    local legs  = #AdventurerAtlas.findRoute(adventurer:getZoneID(), way.zone)
                    local there = way.zone == adventurer:getZoneID() or legs > 0
                    local value = upgrade.gain / (effort + legs * 3)
                    if there and value > bestValue then
                        best      = { item = upgrade.item, slot = slot, way = way }
                        bestValue = value
                    end
                end
            end
        end
    end

    return best
end

-----------------------------------
-- Items people ask about
-----------------------------------

local itemsByName

-- The equipment somebody mentions, or nil
gear.findItem = function(text)
    if not itemsByName then
        itemsByName = {}
        for itemId, _ in pairs(sources) do
            table.insert(itemsByName, { travel.simplify(gear.itemName(itemId)), itemId })
        end

        table.sort(itemsByName, function(a, b)
            if #a[1] == #b[1] then
                return a[2] < b[2]
            end

            return #a[1] > #b[1]
        end)
    end

    local padded = string.format(' %s ', travel.simplify(text))
    for _, entry in ipairs(itemsByName) do
        if string.find(padded, string.format(' %s ', entry[1]), 1, true) then
            return entry[2]
        end
    end
end

return gear
