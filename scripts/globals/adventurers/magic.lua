-----------------------------------
-- Magic that helps the party: protection, speed, cures for ailments, and spells that weaken the monster.
-----------------------------------
require('scripts/globals/adventurers/roles')
require('scripts/globals/adventurers/spellbook')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.magic = xi.adventurers.magic or {}

local magic     = xi.adventurers.magic
local roles     = xi.adventurers.roles
local spellbook = xi.adventurers.spellbook

local spell     = xi.magic.spell
local effect    = xi.effect
local areaRange = 9    -- Yalms that a spell on the whole party reaches
local castRange = 20
local triesEach = 2    -- Before they accept that a monster resists something
local worthIt   = 20   -- Seconds a fight must still take for a spell that weakens
local isHard    = 60   -- The same for those that only a strong monster deserves

-----------------------------------
-- What there is, best first. Who can cast it at which level is in the spell data.
-----------------------------------

-- On everyone at once, before a fight
local shields =
{
    {
        effect = effect.PROTECT,
        spells =
        {
            spell.PROTECTRA_V,
            spell.PROTECTRA_IV,
            spell.PROTECTRA_III,
            spell.PROTECTRA_II,
            spell.PROTECTRA,
        },
    },
    {
        effect = effect.SHELL,
        spells =
        {
            spell.SHELLRA_V,
            spell.SHELLRA_IV,
            spell.SHELLRA_III,
            spell.SHELLRA_II,
            spell.SHELLRA,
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
            spell.PROTECT_V,
            spell.PROTECT_IV,
            spell.PROTECT_III,
            spell.PROTECT_II,
            spell.PROTECT,
        },
    },
    {
        effect = effect.SHELL,
        spells =
        {
            spell.SHELL_V,
            spell.SHELL_IV,
            spell.SHELL_III,
            spell.SHELL_II,
            spell.SHELL,
        },
    },
}

-- On everyone close by, against the element of what a monster casts
local barriers =
{
    [xi.element.FIRE   ] = { effect = effect.BARFIRE,     spells = { spell.BARFIRA } },
    [xi.element.ICE    ] = { effect = effect.BARBLIZZARD, spells = { spell.BARBLIZZARA } },
    [xi.element.WIND   ] = { effect = effect.BARAERO,     spells = { spell.BARAERA } },
    [xi.element.EARTH  ] = { effect = effect.BARSTONE,    spells = { spell.BARSTONRA } },
    [xi.element.THUNDER] = { effect = effect.BARTHUNDER,  spells = { spell.BARTHUNDRA } },
    [xi.element.WATER  ] = { effect = effect.BARWATER,    spells = { spell.BARWATERA } },
}

-- The same against what has already hit a friend in this fight
local wards =
{
    [effect.SLEEP_I      ] = { effect = effect.BARSLEEP,    spells = { spell.BARSLEEPRA } },
    [effect.SLEEP_II     ] = { effect = effect.BARSLEEP,    spells = { spell.BARSLEEPRA } },
    [effect.LULLABY      ] = { effect = effect.BARSLEEP,    spells = { spell.BARSLEEPRA } },
    [effect.POISON       ] = { effect = effect.BARPOISON,   spells = { spell.BARPOISONRA } },
    [effect.PARALYSIS    ] = { effect = effect.BARPARALYZE, spells = { spell.BARPARALYZRA } },
    [effect.BLINDNESS    ] = { effect = effect.BARBLIND,    spells = { spell.BARBLINDRA } },
    [effect.SILENCE      ] = { effect = effect.BARSILENCE,  spells = { spell.BARSILENCERA } },
    [effect.PETRIFICATION] = { effect = effect.BARPETRIFY,  spells = { spell.BARPETRA } },
    [effect.PLAGUE       ] = { effect = effect.BARVIRUS,    spells = { spell.BARVIRA } },
    [effect.DISEASE      ] = { effect = effect.BARVIRUS,    spells = { spell.BARVIRA } },
}

-- For themselves. Those in front want to take less damage, those at the back only need it when a monster comes for them.
local own =
{
    { effect = effect.PHALANX,      forTank = true, spells = { spell.PHALANX } },
    { effect = effect.ENMITY_BOOST, forTank = true, spells = { spell.CRUSADE } },
    { effect = effect.STONESKIN,    spells = { spell.STONESKIN } },
}

local stun    = { spell.STUN }
local flurry  = { spell.FLURRY_II, spell.FLURRY }
local phalanx = { spell.PHALANX_II }
local haste   = { spell.HASTE_II, spell.HASTE }
local refresh = { spell.REFRESH_III, spell.REFRESH_II, spell.REFRESH }
local flash   = { spell.FLASH }
local dispel  = { spell.DISPEL }
local aspir   = { spell.ASPIR_III, spell.ASPIR_II, spell.ASPIR }
local regen   =
{
    spell.REGEN_V,
    spell.REGEN_IV,
    spell.REGEN_III,
    spell.REGEN_II,
    spell.REGEN,
}

-- Most important first
local weakening =
{
    { effect = effect.SLOW,      immunity = xi.immunity.SLOW,     spells = { spell.SLOW_II, spell.SLOW } },
    { effect = effect.PARALYSIS, immunity = xi.immunity.PARALYZE, spells = { spell.PARALYZE_II, spell.PARALYZE } },
    { effect = effect.BLINDNESS, immunity = xi.immunity.BLIND,    spells = { spell.BLIND_II, spell.BLIND } },
    { effect = effect.SILENCE,   immunity = xi.immunity.SILENCE,  spells = { spell.SILENCE }, forCasters = true },
    { effect = effect.DIA,       spells = { spell.DIA_III, spell.DIA_II, spell.DIA } },
    { effect = effect.EVASION_DOWN,       isLong = true, spells = { spell.DISTRACT_II, spell.DISTRACT } },
    { effect = effect.MAGIC_EVASION_DOWN, isLong = true, spells = { spell.FRAZZLE_II, spell.FRAZZLE } },
    { effect = effect.ADDLE,              isLong = true, spells = { spell.ADDLE_II, spell.ADDLE }, forCasters = true },
}

-- Worst first. isFor tells who suffers from it: 'all', 'caster' or 'fighter'. A healer who rests gets up for the grave ones.
local ailments =
{
    { effect = effect.PETRIFICATION, isFor = 'all',     spells = { spell.STONA }, isGrave = true },
    { effect = effect.SLEEP_I,       isFor = 'all',     spells = { spell.CURE }, isGrave = true }, -- Any cure wakes them
    { effect = effect.SLEEP_II,      isFor = 'all',     spells = { spell.CURE }, isGrave = true },
    { effect = effect.LULLABY,       isFor = 'all',     spells = { spell.CURE }, isGrave = true },
    { effect = effect.DOOM,          isFor = 'all',     spells = { spell.CURSNA }, isGrave = true },
    { effect = effect.MAX_HP_DOWN,   isFor = 'fighter', spells = { spell.ERASE }, isGrave = true },
    { effect = effect.SILENCE,       isFor = 'caster',  spells = { spell.SILENA }, isGrave = true },
    { effect = effect.PARALYSIS,     isFor = 'all',     spells = { spell.PARALYNA } },
    { effect = effect.CURSE_I,       isFor = 'all',     spells = { spell.CURSNA } },
    { effect = effect.PLAGUE,        isFor = 'all',     spells = { spell.VIRUNA } },
    { effect = effect.DISEASE,       isFor = 'all',     spells = { spell.VIRUNA } },
    { effect = effect.BLINDNESS,     isFor = 'fighter', spells = { spell.BLINDNA } },
    { effect = effect.POISON,        isFor = 'all',     spells = { spell.POISONA } },
}

local erase     = { spell.ERASE }
local erasables = { effect.SLOW, effect.BIND, effect.WEIGHT, effect.DEFENSE_DOWN, effect.ATTACK_DOWN, effect.ACCURACY_DOWN, effect.BIO, effect.ELEGY }

local function everything()
    local list = {}
    local function add(spells)
        for _, entry in ipairs(spells) do
            table.insert(list, entry)
        end
    end

    for _, kind in ipairs({ shields, singleShields, barriers, wards, own, weakening, ailments }) do
        for _, entry in pairs(kind) do
            add(entry.spells)
        end
    end

    for _, spells in ipairs({ stun, haste, flurry, phalanx, refresh, flash, dispel, aspir, regen, erase }) do
        add(spells)
    end

    return list
end

-- Learns what its level allows
magic.learn = function(adventurer)
    spellbook.learn(adventurer, everything())
end

-----------------------------------
-- Choosing
-----------------------------------

local ready = spellbook.ready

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
            fight.ailment = ailment.effect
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

-- What the one in front needs to stand there: protection, and regen once it is hurt
local function chooseGuard(adventurer, tank, reaches)
    for _, shield in ipairs(singleShields) do
        local cast = ready(adventurer, shield.spells)
        if cast and reaches(tank, 'shield', shield.effect) then
            return cast
        end
    end

    local armor = adventurer:getMPP() > 40 and ready(adventurer, phalanx)
    if armor and reaches(tank, 'phalanx', effect.PHALANX) then
        return armor
    end

    local mend = tank:getHPP() < 90 and ready(adventurer, regen)
    return mend and reaches(tank, 'regen', effect.REGEN) and mend or nil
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

    local guard = tank and chooseGuard(adventurer, tank, reaches)
    if guard then
        return guard, tank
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

    local aim = adventurer:getMPP() > 60 and ready(adventurer, flurry)
    for _, member in ipairs(aim and fight.list or {}) do
        if
            roles.shoots[member:getMainJob()] and
            not member:hasStatusEffect(effect.HASTE) and
            reaches(member, 'haste', effect.FLURRY)
        then
            return aim, member
        end
    end
end

-- Something to take less damage oneself, or nil
magic.chooseOwn = function(adventurer, fight, lasts, isHunted)
    local isTank = fight.tank ~= nil and fight.tank:getID() == adventurer:getID()
    if lasts < worthIt or adventurer:getMPP() < 50 then
        return nil
    end

    for _, entry in ipairs(own) do
        local isWanted = entry.forTank and isTank or (not entry.forTank and not isTank and isHunted)
        local cast     = isWanted and not adventurer:hasStatusEffect(entry.effect) and ready(adventurer, entry.spells)
        if cast then
            return cast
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
            (not weakness.isLong or lasts > isHard) and
            not (weakness.immunity and target:hasImmunity(weakness.immunity)) and
            not target:hasStatusEffect(weakness.effect) and
            claim(fight, adventurer, string.format('weaken %u', weakness.effect), now)
        then
            fight.tries[cast] = tries + 1
            return cast
        end
    end
end

-- Against what the monster casts and what it did to someone, when the one in front does not have it
magic.chooseBarrier = function(adventurer, fight, now)
    local tank = fight.tank
    if not tank or not tank:isAlive() then
        return nil
    end

    for what, barrier in pairs({ barrier = barriers[fight.element or 0], ward = wards[fight.ailment or 0] }) do
        local cast = not tank:hasStatusEffect(barrier.effect) and ready(adventurer, barrier.spells)
        if cast and claim(fight, adventurer, what, now) then
            return cast
        end
    end
end

-- Stops what the monster is casting
magic.chooseStun = function(adventurer, target)
    return not target:hasStatusEffect(effect.STUN) and
        not target:hasImmunity(xi.immunity.STUN) and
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
