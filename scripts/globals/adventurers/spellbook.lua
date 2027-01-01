-----------------------------------
-- Which spells someone knows and can cast. Levels come from the server's own spell data, so this works for every job.
-----------------------------------
require('scripts/globals/adventurers/supplies')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.spellbook = xi.adventurers.spellbook or {}

local spellbook = xi.adventurers.spellbook
local supplies  = xi.adventurers.supplies

local spell = xi.magic.spell
local group = xi.magic.spellGroup

-- A scholar needs the right addendum for these. Other jobs cast them as usual.
local whiteAddendum = set
{
    spell.POISONA,
    spell.PARALYNA,
    spell.BLINDNA,
    spell.SILENA,
    spell.STONA,
    spell.VIRUNA,
    spell.CURSNA,
    spell.ERASE,
    spell.RAISE_II,
    spell.RAISE_III,
    spell.RERAISE,
    spell.RERAISE_II,
    spell.RERAISE_III,
}

local blackAddendum = set
{
    spell.FIRE_IV,
    spell.FIRE_V,
    spell.BLIZZARD_IV,
    spell.BLIZZARD_V,
    spell.AERO_IV,
    spell.AERO_V,
    spell.STONE_IV,
    spell.STONE_V,
    spell.THUNDER_IV,
    spell.THUNDER_V,
    spell.WATER_IV,
    spell.WATER_V,
    spell.SLEEP,
    spell.SLEEP_II,
    spell.BREAK,
    spell.DISPEL,
}

-- The level at which a job gets a spell, or nil if it never does
spellbook.levelOf = function(spellId, job)
    local entry = GetSpell(spellId)
    local level = entry and entry:getLevel(job) or 0
    return level > 0 and level <= 99 and level or nil
end

local function fits(spellId, job, level)
    local needed = spellbook.levelOf(spellId, job)
    return needed ~= nil and needed <= level
end

-- Whether their main or support job is good enough for it
spellbook.knows = function(someone, spellId)
    return fits(spellId, someone:getMainJob(), someone:getMainLvl()) or
        fits(spellId, someone:getSubJob(), someone:getSubLvl())
end

-- Only matters to those who have the spell from being a scholar and not from their other job
local function lacksAddendum(adventurer, spellId)
    local addendum = whiteAddendum[spellId] and xi.effect.ADDENDUM_WHITE or
        (blackAddendum[spellId] and xi.effect.ADDENDUM_BLACK)
    if not addendum or adventurer:hasStatusEffect(addendum) then
        return false
    end

    local mainJob = adventurer:getMainJob()
    local subJob  = adventurer:getSubJob()
    return not (mainJob ~= xi.job.SCH and fits(spellId, mainJob, adventurer:getMainLvl())) and
        not (subJob ~= xi.job.SCH and fits(spellId, subJob, adventurer:getSubLvl()))
end

-- Blue magic has to be made ready before a fight
local function isPrepared(adventurer, entry)
    if entry:getSpellGroup() ~= group.BLUE then
        return true
    end

    for _, spellId in pairs(adventurer:getSetBlueSpells()) do
        if spellId == entry:getID() then
            return true
        end
    end

    return false
end

-- Ninja spells use up a tool, and the server keeps which one where the others have their MP
local function canPay(adventurer, entry)
    if entry:getSpellGroup() == group.NINJUTSU then
        return supplies.hasTool(adventurer, entry:getMPCost())
    end

    return adventurer:getMP() >= entry:getMPCost()
end

-- Whether they could cast it now if it has no recast
spellbook.canCast = function(adventurer, spellId)
    return spellbook.knows(adventurer, spellId) and
        adventurer:hasSpell(spellId) and
        canPay(adventurer, GetSpell(spellId)) and
        isPrepared(adventurer, GetSpell(spellId)) and
        not lacksAddendum(adventurer, spellId)
end

-- What stops them from using one kind of magic at all
spellbook.isSilenced = function(adventurer)
    return adventurer:hasStatusEffect(xi.effect.SILENCE) or adventurer:hasStatusEffect(xi.effect.MUTE)
end

-- The first of a list, best first, that they can cast. Nil as well when that one is not ready yet, unless orWorse is set.
spellbook.ready = function(adventurer, spells, orWorse)
    if spellbook.isSilenced(adventurer) then
        return nil
    end

    for _, spellId in ipairs(spells) do
        if spellbook.canCast(adventurer, spellId) then
            if not adventurer:hasRecast(xi.recast.MAGIC, spellId) then
                return spellId
            elseif not orWorse then
                return nil
            end
        end
    end
end

-- Learns everything of a list that its jobs allow. Players buy these as scrolls.
spellbook.learn = function(adventurer, spells)
    for _, spellId in ipairs(spells) do
        if
            spellbook.knows(adventurer, spellId) and
            not adventurer:hasSpell(spellId)
        then
            adventurer:addSpell(spellId, { silentLog = true })
        end
    end
end

-- Whether a spell is one of those that trusts and monsters use, which nobody learns
spellbook.isForPlayers = function(spellId)
    local entry = GetSpell(spellId)
    return entry ~= nil and entry:getSpellGroup() ~= group.TRUST and entry:getSpellGroup() ~= group.NONE
end

return spellbook
