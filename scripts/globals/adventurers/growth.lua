-----------------------------------
-- What goes on after the highest level: merit points and job points, and what each job spends them on first.
-- Whatever the list of a job does not name comes after it, in the order of the menu.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.growth = xi.adventurers.growth or {}

local growth = xi.adventurers.growth

local merit = xi.merit
local jp    = xi.jp
local job   = xi.job

local meritsFrom     = 75   -- The level at which merit points begin
local jobPointsFrom  = 99
local meritsPerHour  = 1.5  -- While nobody is watching, like a player who takes breaks
local pointsPerHour  = 4
local mostPointsOnce = 2100 -- All there is to buy for one job
local sparksPerHour  = 400  -- Like someone who does a few goals a day, so that a full set takes two or three days
local mostSparks     = 99999
local domainPerHour  = 10   -- Domain Points, like someone who joins a few hunts in Escha a day

-- Everyone in a kind shares these, after what their job wants
local shared =
{
    fighter = { merit.STR, merit.CRIT_HIT_RATE, merit.ENEMY_CRIT_RATE, merit.MAX_HP, merit.EVASION_SKILL, merit.PARRYING_SKILL },
    tank    = { merit.MAX_HP, merit.ENMITY_INCREASE, merit.ENEMY_CRIT_RATE, merit.VIT, merit.SHIELD_SKILL, merit.PARRYING_SKILL, merit.EVASION_SKILL },
    archer  = { merit.AGI, merit.CRIT_HIT_RATE, merit.ENMITY_DECREASE, merit.MAX_HP, merit.EVASION_SKILL },
    caster  = { merit.INT, merit.ENMITY_DECREASE, merit.MAX_MP, merit.SPELL_INTERRUPTION_RATE, merit.DARK_MAGIC_SKILL, merit.ENFEEBLING_MAGIC_SKILL },
    healer  = { merit.MND, merit.ENMITY_DECREASE, merit.MAX_MP, merit.SPELL_INTERRUPTION_RATE, merit.HEALING_MAGIC_SKILL, merit.ENHANCING_MAGIC_SKILL },
}

-- { kind, merits, job points }, best first
local wishes =
{
    [job.WAR] =
    {
        'fighter',
        { merit.DOUBLE_ATTACK_RATE, merit.BERSERK_RECAST, merit.SAVAGERY, merit.WARRIORS_CHARGE, merit.UPHEAVAL, merit.GREAT_AXE_SKILL },
        { jp.DOUBLE_ATTACK_EFFECT, jp.BERSERK_EFFECT, jp.WARCRY_EFFECT, jp.AGGRESSOR_EFFECT, jp.BLOOD_RAGE_EFFECT },
    },

    [job.MNK] =
    {
        'fighter',
        { merit.KICK_ATTACK_RATE, merit.COUNTER_RATE, merit.INVIGORATE, merit.PENANCE, merit.SHIJIN_SPIRAL, merit.HAND_TO_HAND_SKILL },
        { jp.KICK_ATTACKS_EFFECT, jp.IMPETUS_EFFECT, jp.FOCUS_EFFECT, jp.DODGE_EFFECT },
    },

    [job.WHM] =
    {
        'healer',
        { merit.CURE_CAST_TIME, merit.REGEN_EFFECT, merit.PROTECTRA_V, merit.SHELLRA_V, merit.DEVOTION, merit.BAR_SPELL_EFFECT },
        { jp.REGEN_DURATION, jp.AFFLATUS_SOLACE_EFFECT, jp.DIVINE_SEAL_EFFECT, jp.BAR_SPELL_EFFECT },
    },

    [job.BLM] =
    {
        'caster',
        { merit.LIGHTNING_MAGIC_POTENCY, merit.ICE_MAGIC_POTENCY, merit.ANCIENT_MAGIC_BURST_DMG, merit.ELEMENTAL_MAGIC_ACCURACY, merit.ELEMENTAL_MAGIC_SKILL },
        { jp.MAGIC_DMG_BONUS, jp.MAGIC_BURST_DMG_BONUS, jp.BLM_MAGIC_ACC_BONUS, jp.MANAWELL_EFFECT },
    },

    [job.RDM] =
    {
        'healer',
        { merit.CONVERT_RECAST, merit.PHALANX_II, merit.SLOW_II, merit.PARALYZE_II, merit.DIA_III, merit.ENFEEBLING_MAGIC_SKILL },
        { jp.ENHANCING_DURATION, jp.ENFEEBLE_DURATION, jp.RDM_MAGIC_ACC_BONUS, jp.RDM_MAGIC_ATK_BONUS, jp.CONVERT_EFFECT },
    },

    [job.THF] =
    {
        'fighter',
        { merit.TRIPLE_ATTACK_RATE, merit.SNEAK_ATTACK_RECAST, merit.TRICK_ATTACK_RECAST, merit.ASSASSINS_CHARGE, merit.FEINT, merit.EXENTERATOR, merit.DAGGER_SKILL },
        { jp.TRIPLE_ATTACK_EFFECT, jp.SNEAK_ATTACK_EFFECT, jp.TRICK_ATTACK_EFFECT, jp.CONSPIRATOR_EFFECT },
    },

    [job.PLD] =
    {
        'tank',
        { merit.SENTINEL_RECAST, merit.RAMPART_RECAST, merit.IRON_WILL, merit.GUARDIAN, merit.CHIVALRY, merit.REQUIESCAT, merit.SWORD_SKILL },
        { jp.SENTINEL_EFFECT, jp.PALISADE_EFFECT, jp.DIVINE_EMBLEM_EFFECT, jp.ENLIGHT_EFFECT },
    },

    [job.DRK] =
    {
        'fighter',
        { merit.LAST_RESORT_EFFECT, merit.LAST_RESORT_RECAST, merit.DESPERATE_BLOWS, merit.DIABOLIC_EYE, merit.ENTROPY, merit.SCYTHE_SKILL },
        { jp.LAST_RESORT_EFFECT, jp.ENDARK_EFFECT, jp.SCARLET_DELIRIUM_DURATION, jp.SOULEATER_DURATION },
    },

    [job.BST] =
    {
        'fighter',
        { merit.SIC_RECAST, merit.CALL_BEAST_RECAST, merit.BEAST_AFFINITY, merit.KILLER_INSTINCT, merit.RUINATOR, merit.AXE_SKILL },
        { jp.READY_EFFECT, jp.PET_ATK_SPD_BONUS, jp.PET_ACC_BONUS, jp.SPUR_EFFECT },
    },

    [job.BRD] =
    {
        'archer',
        { merit.MINUET_EFFECT, merit.MADRIGAL_EFFECT, merit.NIGHTINGALE, merit.TROUBADOUR, merit.SINGING_SKILL, merit.WIND_INSTRUMENT_SKILL },
        { jp.MINUET_EFFECT, jp.SONG_ACC_BONUS, jp.LULLABY_DURATION, jp.MARCATO_EFFECT },
    },

    [job.RNG] =
    {
        'archer',
        { merit.RAPID_SHOT_RATE, merit.SHARPSHOT_RECAST, merit.SNAPSHOT, merit.RECYCLE, merit.LAST_STAND, merit.ARCHERY_SKILL, merit.MARKSMANSHIP_SKILL },
        { jp.DOUBLE_SHOT_EFFECT, jp.VELOCITY_SHOT_EFFECT, jp.BARRAGE_EFFECT, jp.SHARPSHOT_EFFECT },
    },

    [job.SAM] =
    {
        'fighter',
        { merit.STORE_TP_EFFECT, merit.ZANSHIN_ATTACK_RATE, merit.OVERWHELM, merit.IKISHOTEN, merit.TACHI_SHOHA, merit.GREAT_KATANA_SKILL },
        { jp.ZANSHIN_EFFECT, jp.HASSO_EFFECT, jp.MEDITATE_EFFECT, jp.SEIGAN_EFFECT },
    },

    [job.NIN] =
    {
        'tank',
        { merit.SUBTLE_BLOW_EFFECT, merit.YONIN_EFFECT, merit.INNIN_EFFECT, merit.BLADE_SHUN, merit.KATANA_SKILL, merit.NINJUTSU_SKILL },
        { jp.YONIN_EFFECT, jp.INNIN_EFFECT, jp.NINJUTSU_CAST_TIME_BONUS, jp.ISSEKIGAN_EFFECT, jp.TACTICAL_PARRY_EFFECT },
    },

    [job.DRG] =
    {
        'fighter',
        { merit.JUMP_RECAST, merit.HIGH_JUMP_RECAST, merit.STRAFE_EFFECT, merit.EMPATHY, merit.STARDIVER, merit.POLEARM_SKILL },
        { jp.JUMP_EFFECT, jp.WYVERN_ATTR_BONUS, jp.HIGH_JUMP_EFFECT, jp.WYVERN_MAX_HP_BONUS },
    },

    [job.SMN] =
    {
        'healer',
        { merit.AVATAR_PHYSICAL_ATTACK, merit.AVATAR_PHYSICAL_ACCURACY, merit.WIND_BLADE, merit.HEAVENLY_STRIKE, merit.SUMMONING_MAGIC_SKILL },
        { jp.BLOOD_PACT_DMG_BONUS, jp.SUMMON_PHYS_ATK_BONUS, jp.SUMMON_ACC_BONUS, jp.AVATARS_FAVOR_EFFECT },
    },

    [job.BLU] =
    {
        'fighter',
        { merit.PHYSICAL_POTENCY, merit.MAGICAL_ACCURACY, merit.ASSIMILATION, merit.ENCHAINMENT, merit.REQUIESCAT, merit.SWORD_SKILL, merit.BLUE_MAGIC_SKILL },
        { jp.BLUE_MAGIC_POINT_BONUS, jp.BLUE_PHYS_AE_ACC_BONUS, jp.EFFLUX_EFFECT, jp.CHAIN_AFFINITY_EFFECT },
    },

    [job.COR] =
    {
        'archer',
        { merit.PHANTOM_ROLL_RECAST, merit.QUICK_DRAW_ACCURACY, merit.WINNING_STREAK, merit.LOADED_DECK, merit.LAST_STAND, merit.MARKSMANSHIP_SKILL },
        { jp.PHANTOM_ROLL_DURATION, jp.TRIPLE_SHOT_EFFECT, jp.COR_RANGED_ACC_BONUS, jp.OPTIMAL_RANGE_BONUS },
    },

    [job.PUP] =
    {
        'fighter',
        { merit.AUTOMATON_SKILLS, merit.REPAIR_EFFECT, merit.FINE_TUNING, merit.OPTIMIZATION, merit.SHIJIN_SPIRAL, merit.HAND_TO_HAND_SKILL },
        { jp.AUTOMATON_HP_MP_BONUS, jp.PUP_MARTIAL_ARTS_EFFECT, jp.REPAIR_EFFECT, jp.ACTIVATE_EFFECT },
    },

    [job.DNC] =
    {
        'fighter',
        { merit.HASTE_SAMBA_EFFECT, merit.STEP_ACCURACY, merit.CLOSED_POSITION, merit.NO_FOOT_RISE, merit.EXENTERATOR, merit.DAGGER_SKILL },
        { jp.WALTZ_POTENCY_BONUS, jp.STEP_DURATION, jp.SAMBA_DURATION, jp.FLOURISH_II_EFFECT },
    },

    [job.SCH] =
    {
        'caster',
        { merit.MAX_SUBLIMATION, merit.GRIMOIRE_RECAST, merit.STORMSURGE, merit.ENLIGHTENMENT, merit.ELEMENTAL_MAGIC_SKILL, merit.HEALING_MAGIC_SKILL },
        { jp.STRATAGEM_EFFECT_I, jp.STRATAGEM_EFFECT_II, jp.STRATAGEM_EFFECT_III, jp.SUBLIMATION_EFFECT, jp.LIGHT_ARTS_EFFECT },
    },

    [job.GEO] =
    {
        'caster',
        { merit.FULL_CIRCLE_EFFECT, merit.LIFE_CYCLE_RECAST, merit.PRIMEVAL_ZEAL, merit.CURATIVE_RECANTATION, merit.GEOMANCY_SKILL, merit.ELEMENTAL_MAGIC_SKILL },
        { jp.INDI_SPELL_DURATION, jp.LIFE_CYCLE_EFFECT, jp.GEO_MAGIC_ATK_BONUS, jp.GEO_MAGIC_ACC_BONUS },
    },

    [job.RUN] =
    {
        'tank',
        { merit.VALLATION_EFFECT, merit.RUNE_ENHANCE, merit.BATTUTA, merit.INSPIRATION, merit.RESOLUTION, merit.GREAT_SWORD_SKILL },
        { jp.RUNE_ENCHANTMENT_EFFECT, jp.VALLATION_DURATION, jp.VIVACIOUS_PULSE_EFFECT, jp.SWORDPLAY_EFFECT },
    },
}

growth.meritsFor = function(someone)
    local entry = wishes[someone:getMainJob()]
    local list  = {}
    for _, wanted in ipairs({ entry[2], shared[entry[1]] }) do
        for _, one in ipairs(wanted) do
            table.insert(list, one)
        end
    end

    return list
end

-- Ten for each job, numbered from 32 times the job
growth.jobPointsFor = function(someone)
    local own  = someone:getMainJob()
    local list = {}
    local seen = {}
    for _, one in ipairs(wishes[own][3]) do
        table.insert(list, one)
        seen[one] = true
    end

    for one = own * 32, own * 32 + 9 do
        if not seen[one] then
            table.insert(list, one)
        end
    end

    return list
end

-- Once it arrives, and then now and then. hours is how long ago the last time was.
growth.grow = function(adventurer, hours)
    local id    = adventurer:getID()
    local level = adventurer:getJobLevel(adventurer:getMainJob())
    adventurer:addCurrency('spark_of_eminence', math.ceil(hours * sparksPerHour), mostSparks)
    if level < meritsFrom then
        return
    end

    if not adventurer:hasKeyItem(xi.keyItem.LIMIT_BREAKER) then
        adventurer:addKeyItem(xi.keyItem.LIMIT_BREAKER)
    end

    -- Levels come first. What it gets while somebody is around it earns in its fights.
    AdventurerBody.earnMerits(id, level >= jobPointsFrom)
    local merits = level >= jobPointsFrom and math.floor(hours * meritsPerHour) or 0
    while merits > 0 do
        local part = math.min(merits, 30)
        adventurer:setMerits(math.min(adventurer:getMeritCount() + part, 30))
        merits = AdventurerBody.spendMerits(id, growth.meritsFor(adventurer)) > 0 and merits - part or 0
    end

    AdventurerBody.spendMerits(id, growth.meritsFor(adventurer))
    if level < jobPointsFrom then
        return
    end

    if not adventurer:hasKeyItem(xi.keyItem.JOB_BREAKER) then
        adventurer:addKeyItem(xi.keyItem.JOB_BREAKER)
    end

    adventurer:addCurrency('domain_points', math.floor(hours * domainPerHour), mostSparks)
    local points = math.min(math.floor(hours * pointsPerHour), mostPointsOnce)
    while points > 0 do
        local part = math.min(points, 500)
        adventurer:addJobPoints(adventurer:getMainJob(), part)
        points = AdventurerBody.spendJobPoints(id, growth.jobPointsFor(adventurer)) > 0 and points - part or 0
    end

    AdventurerBody.spendJobPoints(id, growth.jobPointsFor(adventurer))
end

return growth
