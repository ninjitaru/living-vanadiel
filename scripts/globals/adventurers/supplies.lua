-----------------------------------
-- What a job can not do without: a first weapon, an instrument, something to shoot with, ninja tools, and the dice that teach
-- rolls. Adventurers pay for it like everyone else, but never go without because they are poor.
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.supplies = xi.adventurers.supplies or {}

local supplies = xi.adventurers.supplies

local item = xi.item
local slot = xi.slot
local ja   = xi.jobAbility

local stack     = 99
local gunKind   = 1  -- What the server calls a gun. Crossbows are 0.
local fewAt     = 20 -- They get more when they have this many left
local onePrice  = 10 -- Gil for one, about

-- What each job starts with: { { item, slot } }
local first =
{
    [xi.job.WAR] = { { item.ONION_SWORD,    slot.MAIN  } },
    [xi.job.MNK] = { { item.WHITE_BELT,     slot.WAIST } },
    [xi.job.WHM] = { { item.ONION_ROD,      slot.MAIN  } },
    [xi.job.BLM] = { { item.ONION_STAFF,    slot.MAIN  } },
    [xi.job.RDM] = { { item.ONION_DAGGER,   slot.MAIN  } },
    [xi.job.THF] = { { item.ONION_KNIFE,    slot.MAIN  } },
    [xi.job.PLD] = { { item.ONION_SWORD,    slot.MAIN  } },
    [xi.job.DRK] = { { item.BRONZE_ZAGHNAL, slot.MAIN  } },
    [xi.job.BST] = { { item.BRONZE_AXE,     slot.MAIN  } },
    [xi.job.BRD] = { { item.ONION_DAGGER,   slot.MAIN  }, { item.MAPLE_HARP, slot.RANGED } },
    [xi.job.RNG] = { { item.ONION_KNIFE,    slot.MAIN  }, { item.SHORTBOW,   slot.RANGED } },
    [xi.job.SAM] = { { item.MUMEITO,        slot.MAIN  } },
    [xi.job.NIN] = { { item.KUNAI,          slot.MAIN  } },
    [xi.job.DRG] = { { item.HARPOON,        slot.MAIN  } },
    [xi.job.SMN] = { { item.ONION_STAFF,    slot.MAIN  } },
    [xi.job.BLU] = { { item.ONION_SWORD,    slot.MAIN  } },
    [xi.job.COR] = { { item.ONION_SWORD,    slot.MAIN  }, { item.FIREFLY,    slot.RANGED } },
    [xi.job.PUP] = { { item.ANIMATOR,       slot.RANGED } },
    [xi.job.DNC] = { { item.ONION_KNIFE,    slot.MAIN  } },
    [xi.job.SCH] = { { item.ONION_STAFF,    slot.MAIN  } },
    [xi.job.GEO] = { { item.ONION_ROD,      slot.MAIN  } },
    [xi.job.RUN] = { { item.ONION_SWORD,    slot.MAIN  } },
}

-- Ammunition, best first: { item, level }
local arrows  = { { item.SCORPION_ARROW, 40 }, { item.SILVER_ARROW, 24 }, { item.IRON_ARROW, 14 }, { item.BONE_ARROW, 7 }, { item.WOODEN_ARROW, 1 } }
local bolts   = { { item.DARKSTEEL_BOLT, 52 }, { item.MYTHRIL_BOLT, 40 }, { item.CROSSBOW_BOLT, 1 } }
local bullets = { { item.STEEL_BULLET, 66 }, { item.SILVER_BULLET, 50 }, { item.BULLET, 22 }, { item.BRONZE_BULLET, 1 } }

-- What beasts come for
local jugs =
{
    { item.JUG_OF_SUN_WATER,              75 },
    { item.JUG_OF_SCARLET_SAP,            63 },
    { item.JUG_OF_QUADAV_BUG_BROTH,       53 },
    { item.JUG_OF_RICH_HUMUS,             51 },
    { item.JUG_OF_FAMOUS_CARROT_BROTH,    43 },
    { item.JUG_OF_TREE_SAP,               38 },
    { item.JUG_OF_BUG_BROTH,              33 },
    { item.JUG_OF_MEAT_BROTH,             28 },
    { item.JUG_OF_CARROT_BROTH,           23 },
}

local dice =
{
    ja.CORSAIRS_ROLL,
    ja.NINJA_ROLL,
    ja.HUNTERS_ROLL,
    ja.CHAOS_ROLL,
    ja.MAGUSS_ROLL,
    ja.HEALERS_ROLL,
    ja.DRACHEN_ROLL,
    ja.CHORAL_ROLL,
    ja.MONKS_ROLL,
    ja.BEAST_ROLL,
    ja.SAMURAI_ROLL,
    ja.EVOKERS_ROLL,
    ja.ROGUES_ROLL,
    ja.WARLOCKS_ROLL,
    ja.FIGHTERS_ROLL,
    ja.PUPPET_ROLL,
    ja.GALLANTS_ROLL,
    ja.WIZARDS_ROLL,
    ja.DANCERS_ROLL,
    ja.SCHOLARS_ROLL,
}

local isSupply = { [item.SHIHEI] = true }
for _, list in ipairs({ arrows, bolts, bullets, jugs }) do
    for _, entry in ipairs(list) do
        isSupply[entry[1]] = true
    end
end

-- Whether it is something to keep and not to sell
supplies.isSupply = function(itemId)
    return isSupply[itemId] == true
end

local function hasJob(adventurer, job)
    return adventurer:getMainJob() == job or adventurer:getSubJob() == job
end

local function stockUp(adventurer, itemId, least, amount)
    if adventurer:getItemCount(itemId) > (least or fewAt) then
        return true
    end

    adventurer:delGil(math.min((amount or stack) * onePrice, adventurer:getGil()))
    return adventurer:addItem({ id = itemId, quantity = amount or stack, silent = true }) ~= nil and adventurer:getItemCount(itemId) > 0
end

-- One-handed weapons fit both hands, so those need the slot
supplies.wear = function(adventurer, itemId, where)
    if not adventurer:hasItem(itemId) then
        adventurer:addItem({ id = itemId, silent = true })
    end

    adventurer:equipItem(itemId, nil, where)
end

supplies.firstGear = function(adventurer)
    for _, entry in ipairs(first[adventurer:getMainJob()] or {}) do
        supplies.wear(adventurer, entry[1], entry[2])
    end
end

-- What fits the bow or gun in its hands
local function ammunitionFor(adventurer)
    local kind = adventurer:getWeaponSkillType(slot.RANGED)
    if kind == xi.skill.ARCHERY then
        return arrows
    elseif kind == xi.skill.MARKSMANSHIP then
        return adventurer:getWeaponSubSkillType(slot.RANGED) == gunKind and bullets or bolts
    end

    return adventurer:getMainJob() == xi.job.BST and jugs or {}
end

-- Called when it gets ready and after every fight
supplies.check = function(adventurer)
    if hasJob(adventurer, xi.job.NIN) then
        stockUp(adventurer, item.SHIHEI)
    end

    local ammunition = ammunitionFor(adventurer)
    local isJug      = ammunition == jugs
    for _, entry in ipairs(ammunition) do
        if adventurer:getMainLvl() >= entry[2] then
            if
                stockUp(adventurer, entry[1], isJug and 2 or nil, isJug and 6 or nil) and
                adventurer:getEquipID(slot.AMMO) ~= entry[1]
            then
                adventurer:equipItem(entry[1], nil, slot.AMMO)
            end

            break
        end
    end

    if hasJob(adventurer, xi.job.COR) then
        for _, abilityId in ipairs(dice) do
            if adventurer:canLearnAbility(abilityId) == 0 then
                adventurer:addLearnedAbility(abilityId)
            end
        end
    end
end

-- Whether it has the tool that a ninja spell uses up. The server keeps that where other spells have their MP.
supplies.hasTool = function(adventurer, toolId)
    return adventurer:getItemCount(toolId) > 0
end

supplies.canShoot = function(adventurer)
    local kind = adventurer:getWeaponSkillType(slot.RANGED)
    return (kind == xi.skill.ARCHERY or kind == xi.skill.MARKSMANSHIP) and adventurer:getEquipID(slot.AMMO) > 0
end

supplies.hasInstrument = function(adventurer)
    local kind = adventurer:getWeaponSkillType(slot.RANGED)
    return kind == xi.skill.STRING_INSTRUMENT or kind == xi.skill.WIND_INSTRUMENT
end

return supplies
