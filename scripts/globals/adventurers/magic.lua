-----------------------------------
-- Magic that helps the party: protection, speed, cures for ailments, and spells that weaken the monster.
-----------------------------------
require('scripts/globals/adventurers/roles')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.magic = xi.adventurers.magic or {}

local magic = xi.adventurers.magic
local roles = xi.adventurers.roles

local spell     = xi.magic.spell
local effect    = xi.effect
local areaRange = 9    -- Yalms that a spell on the whole party reaches
local castRange = 20
local triesEach = 2    -- Before they accept that a monster resists something
local worthIt   = 20   -- Seconds a fight must still take for a spell that weakens

-----------------------------------
-- What there is. Best first: { spell, { [job] = level } }
-----------------------------------

-- On everyone at once, before a fight
local shields =
{
    {
        effect = effect.PROTECT,
        spells =
        {
            { spell.PROTECTRA_IV,  { [xi.job.WHM] = 63 } },
            { spell.PROTECTRA_III, { [xi.job.WHM] = 47 } },
            { spell.PROTECTRA_II,  { [xi.job.WHM] = 27 } },
            { spell.PROTECTRA,     { [xi.job.WHM] = 7  } },
        },
    },
    {
        effect = effect.SHELL,
        spells =
        {
            { spell.SHELLRA_IV,    { [xi.job.WHM] = 68 } },
            { spell.SHELLRA_III,   { [xi.job.WHM] = 57 } },
            { spell.SHELLRA_II,    { [xi.job.WHM] = 37 } },
            { spell.SHELLRA,       { [xi.job.WHM] = 17 } },
        },
    },
}

-- On one person, when it was dispelled during a fight
local singleShields =
{
    {
        effect = effect.PROTECT,
        spells =
        {
            { spell.PROTECT_IV,  { [xi.job.WHM] = 63, [xi.job.RDM] = 63 } },
            { spell.PROTECT_III, { [xi.job.WHM] = 47, [xi.job.RDM] = 47 } },
            { spell.PROTECT_II,  { [xi.job.WHM] = 27, [xi.job.RDM] = 27 } },
            { spell.PROTECT,     { [xi.job.WHM] = 7,  [xi.job.RDM] = 7  } },
        },
    },
    {
        effect = effect.SHELL,
        spells =
        {
            { spell.SHELL_IV,    { [xi.job.WHM] = 68, [xi.job.RDM] = 68 } },
            { spell.SHELL_III,   { [xi.job.WHM] = 57, [xi.job.RDM] = 57 } },
            { spell.SHELL_II,    { [xi.job.WHM] = 37, [xi.job.RDM] = 37 } },
            { spell.SHELL,       { [xi.job.WHM] = 17, [xi.job.RDM] = 17 } },
        },
    },
}

-- On everyone close by, against the element of what a monster casts
local barriers =
{
    [xi.element.FIRE   ] = { effect = effect.BARFIRE,     spells = { { spell.BARFIRA,     { [xi.job.WHM] = 17 } } } },
    [xi.element.ICE    ] = { effect = effect.BARBLIZZARD, spells = { { spell.BARBLIZZARA, { [xi.job.WHM] = 21 } } } },
    [xi.element.WIND   ] = { effect = effect.BARAERO,     spells = { { spell.BARAERA,     { [xi.job.WHM] = 13 } } } },
    [xi.element.EARTH  ] = { effect = effect.BARSTONE,    spells = { { spell.BARSTONRA,   { [xi.job.WHM] = 5  } } } },
    [xi.element.THUNDER] = { effect = effect.BARTHUNDER,  spells = { { spell.BARTHUNDRA,  { [xi.job.WHM] = 25 } } } },
    [xi.element.WATER  ] = { effect = effect.BARWATER,    spells = { { spell.BARWATERA,   { [xi.job.WHM] = 9  } } } },
}

local stun    = { { spell.STUN,    { [xi.job.BLM] = 45 } } }
local haste   = { { spell.HASTE,   { [xi.job.WHM] = 40, [xi.job.RDM] = 48 } } }
local refresh = { { spell.REFRESH, { [xi.job.RDM] = 41 } } }
local flash   = { { spell.FLASH,   { [xi.job.PLD] = 37 } } }
local dispel  = { { spell.DISPEL,  { [xi.job.RDM] = 32 } } }
local aspir   = { { spell.ASPIR,   { [xi.job.BLM] = 25 } } }
local regen   =
{
    { spell.REGEN_III, { [xi.job.WHM] = 66 } },
    { spell.REGEN_II,  { [xi.job.WHM] = 44 } },
    { spell.REGEN,     { [xi.job.WHM] = 21, [xi.job.RDM] = 21 } },
}

-- Most important first
local weakening =
{
    { effect = effect.SLOW,      immunity = xi.immunity.SLOW,     spells = { { spell.SLOW,     { [xi.job.WHM] = 13, [xi.job.RDM] = 13 } } } },
    { effect = effect.PARALYSIS, immunity = xi.immunity.PARALYZE, spells = { { spell.PARALYZE, { [xi.job.WHM] = 4,  [xi.job.RDM] = 6  } } } },
    { effect = effect.BLINDNESS, immunity = xi.immunity.BLIND,    spells = { { spell.BLIND,    { [xi.job.BLM] = 4,  [xi.job.RDM] = 8  } } } },
    { effect = effect.SILENCE,   immunity = xi.immunity.SILENCE,  spells = { { spell.SILENCE,  { [xi.job.WHM] = 15, [xi.job.RDM] = 18 } } }, forCasters = true },
    { effect = effect.DIA,       spells = { { spell.DIA_II, { [xi.job.RDM] = 31, [xi.job.WHM] = 36 } }, { spell.DIA, { [xi.job.RDM] = 1, [xi.job.WHM] = 3 } } } },
}

-- Worst first. isFor tells who suffers from it: 'all', 'caster' or 'fighter'. A healer who rests gets up for the grave ones.
local ailments =
{
    { effect = effect.PETRIFICATION, isFor = 'all',     spells = { { spell.STONA,    { [xi.job.WHM] = 39 } } }, isGrave = true },
    { effect = effect.DOOM,          isFor = 'all',     spells = { { spell.CURSNA,   { [xi.job.WHM] = 29 } } }, isGrave = true },
    { effect = effect.MAX_HP_DOWN,   isFor = 'fighter', spells = { { spell.ERASE,    { [xi.job.WHM] = 32 } } }, isGrave = true },
    { effect = effect.SILENCE,       isFor = 'caster',  spells = { { spell.SILENA,   { [xi.job.WHM] = 19 } } }, isGrave = true },
    { effect = effect.PARALYSIS,     isFor = 'all',     spells = { { spell.PARALYNA, { [xi.job.WHM] = 9  } } } },
    { effect = effect.CURSE_I,       isFor = 'all',     spells = { { spell.CURSNA,   { [xi.job.WHM] = 29 } } } },
    { effect = effect.PLAGUE,        isFor = 'all',     spells = { { spell.VIRUNA,   { [xi.job.WHM] = 34 } } } },
    { effect = effect.DISEASE,       isFor = 'all',     spells = { { spell.VIRUNA,   { [xi.job.WHM] = 34 } } } },
    { effect = effect.BLINDNESS,     isFor = 'fighter', spells = { { spell.BLINDNA,  { [xi.job.WHM] = 14 } } } },
    { effect = effect.POISON,        isFor = 'all',     spells = { { spell.POISONA,  { [xi.job.WHM] = 6  } } } },
}

local erase     = { { spell.ERASE, { [xi.job.WHM] = 32 } } }
local erasables = { effect.SLOW, effect.BIND, effect.WEIGHT, effect.DEFENSE_DOWN, effect.ATTACK_DOWN, effect.ACCURACY_DOWN, effect.BIO, effect.ELEGY }

local function everything()
    local list = {}
    local function add(spells)
        for _, entry in ipairs(spells) do
            table.insert(list, entry)
        end
    end

    for _, kind in ipairs({ shields, singleShields, barriers, weakening, ailments }) do
        for _, entry in ipairs(kind) do
            add(entry.spells)
        end
    end

    for _, spells in ipairs({ stun, haste, refresh, flash, dispel, aspir, regen, erase }) do
        add(spells)
    end

    return list
end

-- Learns what its level allows. Players buy these as scrolls.
magic.learn = function(adventurer)
    for _, entry in ipairs(everything()) do
        if
            roles.knows(adventurer, entry[2]) and
            not adventurer:hasSpell(entry[1])
        then
            adventurer:addSpell(entry[1], { silentLog = true })
        end
    end
end

-----------------------------------
-- Choosing
-----------------------------------

-- The best one they can cast right now, or nil
local function ready(adventurer, spells)
    if adventurer:hasStatusEffect(effect.SILENCE) then
        return nil
    end

    for _, entry in ipairs(spells) do
        if
            roles.knows(adventurer, entry[2]) and
            adventurer:hasSpell(entry[1]) and
            adventurer:getMP() >= GetSpell(entry[1]):getMPCost()
        then
            return not adventurer:hasRecast(xi.recast.MAGIC, entry[1]) and entry[1] or nil
        end
    end
end

local function isSuffering(member, isFor)
    local job = member:getMainJob()
    if isFor == 'caster' then
        return roles.isBack[job] == true or job == xi.job.PLD
    end

    return isFor == 'all' or not roles.isBack[job]
end

-- Two of them should not do the same. Returns whether it is still free.
local function claim(fight, adventurer, what, now)
    local taken = fight.claims[what]
    if taken and taken.who ~= adventurer:getID() and taken.till > now then
        return false
    end

    fight.claims[what] = { who = adventurer:getID(), till = now + 5 }
    return true
end

-- The one in front first, then whoever is next on the list
local function whoSuffers(adventurer, fight, ailment, now)
    local function isNext(member)
        return member:hasStatusEffect(ailment.effect) and
            isSuffering(member, ailment.isFor) and
            adventurer:checkDistance(member) < castRange and
            claim(fight, adventurer, string.format('%u %u', member:getID(), ailment.effect), now)
    end

    if fight.tank and isNext(fight.tank) then
        return fight.tank
    end

    for _, member in ipairs(fight.list) do
        if isNext(member) then
            return member
        end
    end
end

-- Something that stops a friend from fighting: spell and target, or nil
magic.chooseRemedy = function(adventurer, fight, now, onlyGrave)
    for _, ailment in ipairs(ailments) do
        local cure   = (ailment.isGrave or not onlyGrave) and ready(adventurer, ailment.spells)
        local member = cure and whoSuffers(adventurer, fight, ailment, now)
        if member then
            return cure, member
        end
    end

    local cure = not onlyGrave and fight.tank and ready(adventurer, erase)
    for _, bad in ipairs(cure and erasables or {}) do
        if
            fight.tank:hasStatusEffect(bad) and
            adventurer:checkDistance(fight.tank) < castRange and
            claim(fight, adventurer, 'erase', now)
        then
            return cure, fight.tank
        end
    end
end

-- Protection that ran out, for when the party is close together: spell and target, or nil
magic.chooseShield = function(adventurer, members)
    for _, shield in ipairs(shields) do
        local cast = ready(adventurer, shield.spells)
        for _, member in ipairs(cast and members or {}) do
            if
                not member:hasStatusEffect(shield.effect) and
                adventurer:checkDistance(member) < areaRange
            then
                return cast, adventurer
            end
        end
    end
end

-- Haste for the one in front first, then whoever fights. Refresh for those who live by their MP. Regen for who gets hit.
magic.chooseSupport = function(adventurer, fight, lasts, now)
    if lasts < worthIt then
        return nil
    end

    local function reaches(member, what, wanted)
        return not member:hasStatusEffect(wanted) and
            adventurer:checkDistance(member) < castRange and
            claim(fight, adventurer, string.format('%u %s', member:getID(), what), now)
    end

    local tank  = fight.tank
    local relax = ready(adventurer, refresh)
    for _, member in ipairs(relax and fight.list or {}) do
        if
            member:getMaxMP() > 100 and
            member:getMPP() < 85 and
            (roles.isBack[member:getMainJob()] or member:getMainJob() == xi.job.PLD) and
            reaches(member, 'refresh', effect.REFRESH)
        then
            return relax, member
        end
    end

    for _, shield in ipairs(tank and singleShields or {}) do
        local cast = ready(adventurer, shield.spells)
        if cast and reaches(tank, 'shield', shield.effect) then
            return cast, tank
        end
    end

    local mend = tank and tank:getHPP() < 90 and ready(adventurer, regen)
    if mend and reaches(tank, 'regen', effect.REGEN) then
        return mend, tank
    end

    local speed = adventurer:getMPP() > 40 and ready(adventurer, haste)
    if speed and tank and reaches(tank, 'haste', effect.HASTE) then
        return speed, tank
    end

    for _, member in ipairs(speed and fight.list or {}) do
        if
            not roles.isBack[member:getMainJob()] and
            member:isEngaged() and
            reaches(member, 'haste', effect.HASTE)
        then
            return speed, member
        end
    end
end

-- What makes the monster weaker, if it does not have that yet and did not resist it too often
magic.chooseWeakening = function(adventurer, target, fight, lasts, now)
    if lasts < worthIt then
        return nil
    end

    local away = ready(adventurer, dispel)
    if
        away and
        target:countEffectWithFlag(xi.effectFlag.DISPELABLE) > 0 and
        claim(fight, adventurer, 'dispel', now)
    then
        return away
    end

    for _, weakness in ipairs(weakening) do
        local cast  = ready(adventurer, weakness.spells)
        local tries = cast and fight.tries[cast] or 0
        if
            cast and
            tries < triesEach and
            (not weakness.forCasters or fight.casts) and
            not (weakness.immunity and target:hasImmunity(weakness.immunity)) and
            not target:hasStatusEffect(weakness.effect) and
            claim(fight, adventurer, string.format('weaken %u', weakness.effect), now)
        then
            fight.tries[cast] = tries + 1
            return cast
        end
    end
end

-- Against what the monster casts, when the one in front does not have it
magic.chooseBarrier = function(adventurer, fight, now)
    local barrier = fight.element and barriers[fight.element]
    local tank    = fight.tank
    if
        barrier and
        tank and
        tank:isAlive() and
        not tank:hasStatusEffect(barrier.effect) and
        claim(fight, adventurer, 'barrier', now)
    then
        return ready(adventurer, barrier.spells)
    end
end

-- Stops what the monster is casting
magic.chooseStun = function(adventurer, target)
    return not target:hasStatusEffect(effect.STUN) and
        ready(adventurer, stun) or nil
end

-- Blinds the monster for a moment, and makes it very angry at the paladin
magic.chooseFlash = function(adventurer)
    return ready(adventurer, flash)
end

-- Takes MP from a monster that has some
magic.chooseAspir = function(adventurer, target)
    return adventurer:getMPP() < 70 and target:getMP() > 50 and ready(adventurer, aspir) or nil
end

return magic
