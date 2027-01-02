-----------------------------------
-- What the women among them like to look like. They fight in what has the best stats and show what they like best, which is
-- what players do with /lockstyle. The rules are the same: it has to be theirs, and one of their jobs has to be able to wear it.
-----------------------------------
require('scripts/globals/adventurers/gear')
require('scripts/globals/adventurers/persona')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.style = xi.adventurers.style or {}

local gear    = xi.adventurers.gear
local persona = xi.adventurers.persona
local style   = xi.adventurers.style

local keepFor = 7 * 86400 -- Seconds before they feel like something else

-- By taste: { what they call it, { head, body, hands, legs, feet } }. 0 is bare.
local outfits =
{
    elegant =
    {
        { 'long dress with the tiara', { xi.item.DECENNIAL_TIARA, xi.item.DECENNIAL_DRESS, 0, xi.item.DECENNIAL_HOSE, 0 } },
        { 'festival dress with the red ribbon', { xi.item.SCARLET_RIBBON, xi.item.NOVENNIAL_DRESS, 0, xi.item.NOVENNIAL_HOSE, xi.item.NOVENNIAL_THIGH_BOOTS } },
        { 'evening dress with the corsage', { 13931, 14384, 0, 14249, 14116 } },
        { 'seer\'s tunic', { 15163, 14424, 14856, 14325, 15313 } },
        { 'noble\'s tunic', { 12477, 12605, 12733, 12861, 12989 } },
        { 'houppelande', { xi.item.ERRANT_HAT, xi.item.ERRANT_HOUPPELANDE, xi.item.ERRANT_CUFFS, xi.item.ERRANT_SLOPS, xi.item.ERRANT_PIGACHES } },
    },

    cute =
    {
        { 'stage costume', { xi.item.STARLET_FLOWER, xi.item.STARLET_JABOT, xi.item.STARLET_GLOVES, xi.item.STARLET_SKIRT, xi.item.STARLET_BOOTS } },
        { 'rabbit cap with the school uniform', { xi.item.RABBIT_CAP, xi.item.PUPILS_CAMISA, 0, xi.item.PUPILS_TROUSERS, xi.item.PUPILS_SHOES } },
        { 'warm winter robe', { xi.item.DREAM_HAT, xi.item.DREAM_ROBE, xi.item.DREAM_MITTENS, xi.item.DREAM_PANTS, xi.item.DREAM_BOOTS } },
        { 'chocobo riding outfit', { xi.item.CHOCOBO_BERET, 13810, 14072, 14294, 14173 } },
        { 'apron with the chef\'s hat', { xi.item.CHEFS_HAT, xi.item.CULINARIANS_APRON, 15050, 14297, 14176 } },
        { 'tunic with the purple ribbon', { xi.item.PURPLE_RIBBON, xi.item.MERCENARY_CAPTAINS_DOUBLET, xi.item.MERCENARY_CAPTAINS_GLOVES, xi.item.MERCENARY_CAPTAINS_HOSE, xi.item.MERCENARY_CAPTAINS_GAITERS } },
    },

    eastern =
    {
        { 'flower yukata', { 0, xi.item.OMINA_YUKATA, 0, 0, 0 } },
        { 'festival yukata', { 0, xi.item.ONNAGUSA_YUKATA, 0, 0, 0 } },
        { 'yukata with the red ribbon', { xi.item.SCARLET_RIBBON, xi.item.LADYS_YUKATA, 0, 0, 0 } },
        { 'princess yukata', { 0, xi.item.HIMEGAMI_YUKATA, 0, 0, 0 } },
        { 'festival happi', { xi.item.SANDOGASA, 25778, 0, 0, 0 } },
    },

    outdoors =
    {
        { 'rider\'s coat', { xi.item.CHOCOBO_BERET, 13811, 14073, 14295, 14174 } },
        { 'field tunic', { xi.item.SPROUT_BERET, 14374, 14817, 14297, 14176 } },
        { 'fishing tunic', { 0, 13808, 14070, 14292, 14171 } },
        { 'straw hat and overalls', { 27733, 27879, 28023, 0, 28302 } },
        { 'black jupon with the beret', { 15243, 14499, 14908, 15579, 15664 } },
    },

    dark =
    {
        { 'witch hat and the long cloak', { xi.item.WITCH_HAT, xi.item.EERIE_CLOAK, 0, 0, 0 } },
        { 'dark silk coat', { xi.item.SILK_HAT, xi.item.SILK_COAT, 12732, xi.item.SILK_SLOPS, xi.item.SILK_PUMPS } },
        { 'black jupon', { 15242, 14498, 14907, 15578, 15663 } },
        { 'black cotehardie', { 13574, 13754, 14908, 15579, 15664 } },
        { 'night doublet', { 15161, 14422, 14854, 14323, 15311 } },
    },
}

-- What their own job is famous for. Who is proud of it wears it as soon as they can.
local jobOutfits =
{
    [xi.job.WAR] = { xi.item.FIGHTERS_MASK, xi.item.FIGHTERS_LORICA, xi.item.FIGHTERS_MUFFLERS, xi.item.FIGHTERS_CUISSES, xi.item.FIGHTERS_CALLIGAE },
    [xi.job.MNK] = { xi.item.TEMPLE_CROWN, xi.item.TEMPLE_CYCLAS, xi.item.TEMPLE_GLOVES, xi.item.TEMPLE_HOSE, xi.item.TEMPLE_GAITERS },
    [xi.job.WHM] = { xi.item.HEALERS_CAP, xi.item.HEALERS_BLIAUT, xi.item.HEALERS_MITTS, xi.item.HEALERS_PANTALOONS, xi.item.HEALERS_DUCKBILLS },
    [xi.job.BLM] = { xi.item.WIZARDS_PETASOS, xi.item.WIZARDS_COAT, xi.item.WIZARDS_GLOVES, xi.item.WIZARDS_TONBAN, xi.item.WIZARDS_SABOTS },
    [xi.job.RDM] = { xi.item.WARLOCKS_CHAPEAU, xi.item.WARLOCKS_TABARD, xi.item.WARLOCKS_GLOVES, xi.item.WARLOCKS_TIGHTS, xi.item.WARLOCKS_BOOTS },
    [xi.job.THF] = { xi.item.ROGUES_BONNET, xi.item.ROGUES_VEST, xi.item.ROGUES_ARMLETS, xi.item.ROGUES_CULOTTES, xi.item.ROGUES_POULAINES },
    [xi.job.PLD] = { xi.item.GALLANT_CORONET, xi.item.GALLANT_SURCOAT, xi.item.GALLANT_GAUNTLETS, xi.item.GALLANT_BREECHES, xi.item.GALLANT_LEGGINGS },
    [xi.job.DRK] = { xi.item.CHAOS_BURGEONET, xi.item.CHAOS_CUIRASS, xi.item.CHAOS_GAUNTLETS, xi.item.CHAOS_FLANCHARD, xi.item.CHAOS_SOLLERETS },
    [xi.job.BST] = { xi.item.BEAST_HELM, xi.item.BEAST_JACKCOAT, xi.item.BEAST_GLOVES, xi.item.BEAST_TROUSERS, xi.item.BEAST_GAITERS },
    [xi.job.BRD] = { xi.item.CHORAL_ROUNDLET, xi.item.CHORAL_JUSTAUCORPS, xi.item.CHORAL_CUFFS, xi.item.CHORAL_CANNIONS, xi.item.CHORAL_SLIPPERS },
    [xi.job.RNG] = { xi.item.HUNTERS_BERET, xi.item.HUNTERS_JERKIN, xi.item.HUNTERS_BRACERS, xi.item.HUNTERS_BRACCAE, xi.item.HUNTERS_SOCKS },
    [xi.job.SAM] = { xi.item.MYOCHIN_KABUTO, xi.item.MYOCHIN_DOMARU, xi.item.MYOCHIN_KOTE, xi.item.MYOCHIN_HAIDATE, xi.item.MYOCHIN_SUNE_ATE },
    [xi.job.NIN] = { xi.item.NINJA_HATSUBURI, xi.item.NINJA_CHAINMAIL, xi.item.NINJA_TEKKO, xi.item.NINJA_HAKAMA, xi.item.NINJA_KYAHAN },
    [xi.job.DRG] = { xi.item.DRACHEN_ARMET, xi.item.DRACHEN_MAIL, xi.item.DRACHEN_FINGER_GAUNTLETS, xi.item.DRACHEN_BRAIS, xi.item.DRACHEN_GREAVES },
    [xi.job.SMN] = { xi.item.EVOKERS_HORN, xi.item.EVOKERS_DOUBLET, xi.item.EVOKERS_BRACERS, xi.item.EVOKERS_SPATS, xi.item.EVOKERS_PIGACHES },
    [xi.job.BLU] = { xi.item.MAGUS_KEFFIYEH, xi.item.MAGUS_JUBBAH, xi.item.MAGUS_BAZUBANDS, xi.item.MAGUS_SHALWAR, xi.item.MAGUS_CHARUQS },
    [xi.job.COR] = { xi.item.CORSAIRS_TRICORNE, xi.item.CORSAIRS_FRAC, xi.item.CORSAIRS_GANTS, xi.item.CORSAIRS_CULOTTES, xi.item.CORSAIRS_BOTTES },
    [xi.job.PUP] = { xi.item.PUPPETRY_TAJ, xi.item.PUPPETRY_TOBE, xi.item.PUPPETRY_DASTANAS, xi.item.PUPPETRY_CHURIDARS, xi.item.PUPPETRY_BABOUCHES },
    [xi.job.DNC] = { xi.item.DANCERS_TIARA_F, xi.item.DANCERS_CASAQUE_F, xi.item.DANCERS_BANGLES_F, xi.item.DANCERS_TIGHTS_F, xi.item.DANCERS_TOE_SHOES_F },
    [xi.job.SCH] = { xi.item.SCHOLARS_MORTARBOARD, xi.item.SCHOLARS_GOWN, xi.item.SCHOLARS_BRACERS, xi.item.SCHOLARS_PANTS, xi.item.SCHOLARS_LOAFERS },
}

local slots = { xi.slot.HEAD, xi.slot.BODY, xi.slot.HANDS, xi.slot.LEGS, xi.slot.FEET }

-- Whether one of its jobs can wear all of it
local function canShow(adventurer, pieces)
    for _, itemId in ipairs(pieces) do
        if itemId > 0 and not gear.canShow(adventurer, itemId) then
            return false
        end
    end

    return true
end

-- What it would like to show right now: a name and the pieces. nil for those who do not care, or when it has nothing nicer.
style.choose = function(adventurer)
    local who = persona.of(adventurer:getID())
    if not who or not who.isWoman then
        return nil
    end

    local ofJob = jobOutfits[adventurer:getMainJob()]
    if who.taste == 'proud' and ofJob and canShow(adventurer, ofJob) then
        return 'outfit of my job', ofJob
    end

    local found = {}
    for _, outfit in ipairs(outfits[who.taste] or outfits.outdoors) do
        if canShow(adventurer, outfit[2]) then
            table.insert(found, outfit)
        end
    end

    if #found > 0 then
        local outfit = found[(who.id + math.floor(GetSystemTime() / keepFor)) % #found + 1]
        return outfit[1], outfit[2]
    end
end

-- Puts it on, unless it is on already
style.dress = function(adventurer, mind)
    local name, pieces = style.choose(adventurer)
    if mind.outfit == name then
        return
    end

    mind.outfit = name
    local items = {}
    for index, itemId in ipairs(pieces or {}) do
        if itemId > 0 then
            items[slots[index]] = itemId
        end
    end

    AdventurerBody.dress(adventurer:getID(), items)
end

return style
