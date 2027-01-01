-----------------------------------
-- Equipment that makes skillchains and magic bursts stronger. Only on this fork.
-- The best weapons of every five levels have it, the best armor a little, and ultimate weapons the most. Items that were
-- crafted with a critical success have their own, which the game client shows on them.
--
-- The one who closes a skillchain and the one who casts a magic burst bring their own bonus.
-----------------------------------
local items = require('scripts/globals/chain_bonus_items')
-----------------------------------
xi = xi or {}
xi.chainBonus = xi.chainBonus or {}

local bonus = xi.chainBonus

-- Percent. A level 4 skillchain on the fifth link goes from 2.7 to 12.7 times the damage with it.
bonus.most = 370

-- Where it is in an entry
local column =
{
    LEVEL      = 1,
    SKILLCHAIN = 2,
    BURST      = 3,
}

-- Only the best weapon counts, and every other piece on top of it. Nothing counts for someone below its level.
local function fromItems(entity, kind)
    if not xi.settings.main.ENABLE_CHAIN_BONUS or not entity:isPC() then
        return 0
    end

    local level  = entity:getMainLvl()
    local weapon = 0
    local others = 0
    for slot = xi.slot.MAIN, xi.slot.BACK do
        local entry = items[entity:getEquipID(slot)]
        if entry and entry[column.LEVEL] <= level then
            if slot <= xi.slot.RANGED then
                weapon = math.max(weapon, entry[kind])
            else
                others = others + entry[kind]
            end
        end
    end

    return weapon + others
end

-- Percent more skillchain damage, with what the game itself gives for some items
bonus.skillchain = function(entity)
    local usual = entity:getMod(xi.mod.SKILLCHAINDMG) / 100
    local added = fromItems(entity, column.SKILLCHAIN)
    return added > 0 and math.max(usual, math.min(usual + added, bonus.most)) or usual
end

-- Percent more magic burst damage. What the game itself gives comes on top, and has its own limit.
bonus.burst = function(entity)
    return math.min(fromItems(entity, column.BURST), bonus.most)
end

-- What a single item adds: percent on skillchains, percent on magic bursts
bonus.ofItem = function(itemId)
    local entry = xi.settings.main.ENABLE_CHAIN_BONUS and items[itemId]
    return entry and entry[column.SKILLCHAIN] or 0, entry and entry[column.BURST] or 0
end

-- The same in words, or nil if it adds nothing
bonus.describe = function(itemId)
    local skillchain, burst = bonus.ofItem(itemId)
    if skillchain > 0 and burst > 0 then
        return string.format('+%u%% skillchain and +%u%% magic burst damage', skillchain, burst)
    elseif skillchain > 0 then
        return string.format('+%u%% skillchain damage', skillchain)
    elseif burst > 0 then
        return string.format('+%u%% magic burst damage', burst)
    end
end

return bonus
