-- -----------------------------------------------------------------------------
-- How well does a party of one player and five adventurers fight?
--
-- OFF BY DEFAULT. It only registers tests when XI_RUN_BENCHMARKS=1 is set.
-- tools/adventurer_fights.sh runs it and adds up the results.
--
-- Every fight is against a real monster with its own strength, skills and scripts. The party is gathered the way a player
-- would: invite five, and they choose what to be. Everyone wears ordinary equipment of their level, see gear.isOrdinary.
-- Nobody gets up again during a fight, unless XI_FIGHTS_REVIVE is set.
--
--   XI_FIGHTS_ONLY     patterns for the names below, like "boss" or "Serket,50"
--   XI_FIGHTS_REPEATS  fights of each kind (default 4)
--   XI_FIGHTS_OLDER    wear what was good this many levels ago (default 0)
--   XI_FIGHTS_HEIRLOOMS  how likely they own the best equipment of the game, in percent for each slot (default 0)
--   XI_FIGHTS_REVIVE   1 = the fallen get up after a while, as the settings of this fork have it (default: they stay down)
--   XI_FIGHTS_PARTY    what the five like to be, like PLD,WHM,BRD,COR,SAM. They stay that. "random" = any jobs
--   XI_FIGHTS_PLAYER   "simple" only hits (default), "helps" also uses the weapon skills they ask for
-- -----------------------------------------------------------------------------

if os.getenv('XI_RUN_BENCHMARKS') ~= '1' then
    return
end

local only    = os.getenv('XI_FIGHTS_ONLY') or ''
local repeats = tonumber(os.getenv('XI_FIGHTS_REPEATS') or '') or 4
local older   = tonumber(os.getenv('XI_FIGHTS_OLDER') or '') or 0
local helps   = os.getenv('XI_FIGHTS_PLAYER') == 'helps'
local wanted  = os.getenv('XI_FIGHTS_PARTY') or ''
local verbose = os.getenv('XI_FIGHTS_VERBOSE') == '1'
local lucky   = tonumber(os.getenv('XI_FIGHTS_HEIRLOOMS') or '') or 0
local revives = os.getenv('XI_FIGHTS_REVIVE') == '1'

local function isWanted(name)
    for pattern in string.gmatch(only, '[^,]+') do
        if string.find(name, pattern) then
            return true
        end
    end

    return only == ''
end

local tickTime  = 0.4
local longest   = 1800 -- Seconds a fight may take
local readyTime = 45  -- Seconds between meeting the monster and the first hit
local fights    =
{
    { name = 'monster30 Death Jacket',     level = 30, zone = xi.zone.YUHTUNGA_JUNGLE,       mob = 'Death_Jacket'        },
    { name = 'monster30 Tabar Beak',       level = 30, zone = xi.zone.SAUROMUGUE_CHAMPAIGN,  mob = 'Tabar_Beak'          },
    { name = 'monster30 Ochu',             level = 30, zone = xi.zone.ROLANBERRY_FIELDS,     mob = 'Ochu'                },
    { name = 'monster50 Rumble Crawler',   level = 50, zone = xi.zone.CRAWLERS_NEST,         mob = 'Rumble_Crawler'      },
    { name = 'monster50 Dragonfly',        level = 50, zone = xi.zone.CRAWLERS_NEST,         mob = 'Dragonfly'           },
    { name = 'monster50 Chamber Beetle',   level = 50, zone = xi.zone.GARLAIGE_CITADEL,      mob = 'Chamber_Beetle'      },
    { name = 'monster75 Ovinnik',          level = 75, zone = xi.zone.KUFTAL_TUNNEL,         mob = 'Ovinnik'             },
    { name = 'monster75 Greater Cockatrice', level = 75, zone = xi.zone.KUFTAL_TUNNEL,       mob = 'Greater_Cockatrice'  },
    { name = 'monster75 Ladon',            level = 75, zone = xi.zone.KUFTAL_TUNNEL,         mob = 'Ladon'               },
    { name = 'boss30 Fraelissa',           level = 30, zone = xi.zone.JUGNER_FOREST,         mob = 'Fraelissa'           },
    { name = 'boss30 Dosetsu Tree',        level = 30, zone = xi.zone.QUFIM_ISLAND,          mob = 'Dosetsu_Tree'        },
    { name = 'boss30 Argus',               level = 30, zone = xi.zone.MAZE_OF_SHAKHRAMI,     mob = 'Argus'               },
    { name = 'boss50 Skewer Sam',          level = 50, zone = xi.zone.GARLAIGE_CITADEL,      mob = 'Skewer_Sam'          },
    { name = 'boss50 Voluptuous Vilma',    level = 50, zone = xi.zone.YUHTUNGA_JUNGLE,       mob = 'Voluptuous_Vilma'    },
    { name = 'boss50 Waraxe Beak',         level = 50, zone = xi.zone.MERIPHATAUD_MOUNTAINS, mob = 'Waraxe_Beak'         },
    { name = 'boss75 Lord of Onzozo',      level = 75, zone = xi.zone.LABYRINTH_OF_ONZOZO,   mob = 'Lord_of_Onzozo'      },
    { name = 'boss75 Narasimha',           level = 75, zone = xi.zone.LABYRINTH_OF_ONZOZO,   mob = 'Narasimha'           },
    { name = 'boss75 Charybdis',           level = 75, zone = xi.zone.SEA_SERPENT_GROTTO,    mob = 'Charybdis'           },

    -- Bosses picked at random after the tactics were done, to see whether they only suit the ones above
    { name = 'fresh30 Quu Domi',          level = 30, zone = xi.zone.CASTLE_OZTROJA,        mob = 'Quu_Domi_the_Gallant' },
    { name = 'fresh30 Steelbiter Gudrud', level = 30, zone = xi.zone.DAVOI,                 mob = 'Steelbiter_Gudrud'   },
    { name = 'fresh30 Hercules Beetle',   level = 30, zone = xi.zone.CARPENTERS_LANDING,    mob = 'Hercules_Beetle'     },
    { name = 'fresh50 Bashe',             level = 50, zone = xi.zone.SAUROMUGUE_CHAMPAIGN,  mob = 'Bashe'               },
    { name = 'fresh50 Bilopdop',          level = 50, zone = xi.zone.DAVOI,                 mob = 'Bilopdop'            },
    { name = 'fresh50 Bloodtear Baldurf', level = 50, zone = xi.zone.LA_THEINE_PLATEAU,     mob = 'Bloodtear_Baldurf'   },
    { name = 'fresh75 Taxim',              level = 75, zone = xi.zone.GUSTAV_TUNNEL,         mob = 'Taxim'               },
    { name = 'fresh75 Leshonki',          level = 75, zone = xi.zone.THE_BOYAHDA_TREE,      mob = 'Leshonki'            },
    { name = 'fresh75 Bodach',            level = 75, zone = xi.zone.BOSTAUNIEUX_OUBLIETTE, mob = 'Bodach'              },

    -- The highest level
    { name = 'monster99 Kuftal Delver',        level = 99, zone = xi.zone.KUFTAL_TUNNEL,          mob = 'Kuftal_Delver'       },
    { name = 'monster99 Boulder Eater',        level = 99, zone = xi.zone.GUSTAV_TUNNEL,          mob = 'Boulder_Eater'       },
    { name = 'monster99 Mandragora',           level = 99, zone = xi.zone.CEIZAK_BATTLEGROUNDS,   mob = 'Blanched_Mandragora' },
    { name = 'monster99 Tangaroa',             level = 99, zone = xi.zone.KUFTAL_TUNNEL,          mob = 'Tangaroa'            },
    { name = 'monster99 Stachysaurus',         level = 99, zone = xi.zone.LA_THEINE_PLATEAU,      mob = 'Stachysaurus'        },
    { name = 'monster99 Warblade Beak',        level = 99, zone = xi.zone.MERIPHATAUD_MOUNTAINS,  mob = 'Warblade_Beak'       },
    { name = 'monster99 Bai Hu',               level = 99, zone = xi.zone.THE_SHRINE_OF_RUAVITAU, mob = 'Bai_Hu'              },

    -- These have 50,000 HP and more
    { name = 'king99 Fafnir',                   level = 99, zone = xi.zone.DRAGONS_AERY,            mob = 'Fafnir'              },
    { name = 'king99 Nidhogg',                  level = 99, zone = xi.zone.DRAGONS_AERY,            mob = 'Nidhogg'             },
    { name = 'king99 Behemoth',                 level = 99, zone = xi.zone.BEHEMOTHS_DOMINION,      mob = 'Behemoth'            },
    { name = 'king99 King Behemoth',            level = 99, zone = xi.zone.BEHEMOTHS_DOMINION,      mob = 'King_Behemoth'       },
    { name = 'king99 Kirin',                    level = 99, zone = xi.zone.THE_SHRINE_OF_RUAVITAU,  mob = 'Kirin'               },
    { name = 'king99 Cerberus',                 level = 99, zone = xi.zone.MOUNT_ZHAYOLM,           mob = 'Cerberus'            },
    { name = 'king99 Khimaira',                 level = 99, zone = xi.zone.CAEDARVA_MIRE,           mob = 'Khimaira'            },
    { name = 'king99 Tiamat',                   level = 99, zone = xi.zone.ATTOHWA_CHASM,           mob = 'Tiamat'              },

    -- The strong ones of Escha - Ru'Aun
    { name = 'escha99 Pakecet',                  level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Pakecet' },
    { name = 'escha99 Ark Angel HM',             level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Ark_Angel_HM' },
    { name = 'escha99 Ark Angel MR',             level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Ark_Angel_MR' },
    { name = 'escha99 Ark Angel TT',             level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Ark_Angel_TT' },
    { name = 'escha99 Ark Angel EV',             level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Ark_Angel_EV' },
    { name = 'escha99 Ark Angel GK',             level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Ark_Angel_GK' },
    { name = 'escha99 Byakko',                   level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Byakko' },
    { name = 'escha99 Genbu',                    level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Genbu' },
    { name = 'escha99 Seiryu',                   level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Seiryu' },
    { name = 'escha99 Suzaku',                   level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Suzaku' },
    { name = 'escha99 Kouryu',                   level = 99, zone = xi.zone.ESCHA_RUAUN, mob = 'Kouryu' },

    -- Players used to bring more than one party for these
    { name = 'giant75 King Vinegarroon',   level = 75, zone = xi.zone.WESTERN_ALTEPA_DESERT, mob = 'King_Vinegarroon'    },
    { name = 'giant75 Serket',             level = 75, zone = xi.zone.GARLAIGE_CITADEL,      mob = 'Serket'              },
    { name = 'giant75 Simurgh',            level = 75, zone = xi.zone.ROLANBERRY_FIELDS,     mob = 'Simurgh'             },
}

-- The battlefields that missions need, at the level most players do them
local arenas =
{
    { name = 'mission Save the Children 20',    level = 20, zone = xi.zone.GHELSBA_OUTPOST,      door = 'Hut_Door',    arena = xi.battlefield.id.SAVE_THE_CHILDREN           },
    { name = 'mission Ruins of FeiYin 55',      level = 55, zone = xi.zone.QUBIA_ARENA,          door = 'BC_Entrance', arena = xi.battlefield.id.RANK_5_MISSION              },
    { name = 'mission Shadow Lord 65',          level = 65, zone = xi.zone.THRONE_ROOM,          door = '_4l1',        arena = xi.battlefield.id.SHADOW_LORD_BATTLE          },
    { name = 'mission Secret Weapon 70',        level = 70, zone = xi.zone.HORLAIS_PEAK,         door = 'BC_Entrance', arena = xi.battlefield.id.THE_SECRET_WEAPON           },
    { name = 'mission Moon Reading 75',         level = 75, zone = xi.zone.FULL_MOON_FOUNTAIN,   door = 'MS_Entrance', arena = xi.battlefield.id.MOON_READING                },
    { name = 'zilart Temple of Uggalepih 65',   level = 65, zone = xi.zone.SACRIFICIAL_CHAMBER,  door = '_4j0',        arena = xi.battlefield.id.TEMPLE_OF_UGGALEPIH         },
    { name = 'zilart Quicksand Caves 70',       level = 70, zone = xi.zone.CHAMBER_OF_ORACLES,   door = 'SC_Entrance', arena = xi.battlefield.id.THROUGH_THE_QUICKSAND_CAVES },
    { name = 'zilart Delkfutts Tower 75',       level = 75, zone = xi.zone.STELLAR_FULCRUM,      door = '_4z0',        arena = xi.battlefield.id.RETURN_TO_DELKFUTTS_TOWER   },
    { name = 'zilart Ark Angel Hume 75',        level = 75, zone = xi.zone.LALOFF_AMPHITHEATER,  door = 'qm1_1',       arena = xi.battlefield.id.ARK_ANGELS_1                },
    { name = 'zilart Ark Angel Mithra 75',      level = 75, zone = xi.zone.LALOFF_AMPHITHEATER,  door = 'qm1_3',       arena = xi.battlefield.id.ARK_ANGELS_3                },
    { name = 'zilart Celestial Nexus 75',       level = 75, zone = xi.zone.THE_CELESTIAL_NEXUS,  door = '_513',        arena = xi.battlefield.id.CELESTIAL_NEXUS             },
    { name = 'promathia Ancient Vows 50',       level = 50, zone = xi.zone.MONARCH_LINN,         door = 'SD_Entrance', arena = xi.battlefield.id.ANCIENT_VOWS                },
    { name = 'promathia Darkness Named 60',     level = 60, zone = xi.zone.THE_SHROUDED_MAW,     door = 'MC_Entrance', arena = xi.battlefield.id.DARKNESS_NAMED, prey = 'Diabolos' },
    { name = 'promathia Savage 65',             level = 65, zone = xi.zone.MONARCH_LINN,         door = 'SD_Entrance', arena = xi.battlefield.id.SAVAGE                      },
    { name = 'promathia One to be Feared 75',   level = 75, zone = xi.zone.SEALIONS_DEN,         door = '_0w0',        arena = xi.battlefield.id.ONE_TO_BE_FEARED, exit = 'Airship_Door' },
    { name = 'promathia Dawn 75',               level = 75, zone = xi.zone.EMPYREAL_PARADOX,     door = 'TR_Entrance', arena = xi.battlefield.id.DAWN                        },
}

local companions =
{
    { xi.job.WAR, xi.job.MNK },
    { xi.job.WHM, xi.job.BLM },
    { xi.job.THF, xi.job.WAR },
    { xi.job.BLM, xi.job.WHM },
    { xi.job.RDM, xi.job.WHM },
}

local jobNames = {}
local jobIds   = {}
for job = xi.job.WAR, xi.job.RUN do
    jobNames[job]              = xi.jobName[job][1]
    jobIds[xi.jobName[job][1]] = job
end

-- Who comes along: always the same five, any five, or the ones that were asked for
local function chooseCompanions()
    if wanted == '' then
        return companions
    end

    local list = {}
    for name in string.gmatch(wanted, '%u+') do
        table.insert(list, { jobIds[name], xi.adventurers.roles.bestSupport(jobIds[name]) })
    end

    while #list < 5 do
        local job = math.random(xi.job.WAR, xi.job.RUN)
        table.insert(list, { job, xi.adventurers.roles.bestSupport(job) })
    end

    return list
end

-- The best ordinary equipment of their level, the same way as an adventurer who takes another job for a party
local function dress(someone)
    local gear = xi.adventurers.gear
    gear.borrow(someone, older)
    if verbose then
        local names = {}
        for _, slot in ipairs(gear.slots) do
            if someone:getEquipID(slot) > 0 then
                table.insert(names, gear.itemName(someone:getEquipID(slot)))
            end
        end

        print(string.format('[GEAR] %s %u: %s', jobNames[someone:getMainJob()], someone:getMainLvl(), table.concat(names, ', ')))
    end
end

describe('#benchmark Adventurer fights', function()
    ---@type CClientEntityPair
    local player
    local ids = {}

    -- A tick only moves the clock for movement and attacks. Monsters look at the time of day, for example to land again after
    -- two minutes, so that has to go on as well: one minute of Vana'diel takes 2.4 seconds.
    local sinceMinute = 0
    local function moveClock()
        sinceMinute = sinceMinute + tickTime
        if sinceMinute < 2.4 then
            return
        end

        sinceMinute = sinceMinute - 2.4
        local minute = VanadielHour() * 60 + VanadielMinute() + 1
        xi.test.world:setVanaTime(math.floor(minute / 60) % 24, minute % 60)
    end

    local function tickFor(seconds, done)
        for _ = 1, math.ceil(seconds / tickTime) do
            xi.test.world:tick()
            moveClock()
            player.packets:clear()
            if done and done() then
                return true
            end
        end

        return false
    end

    -- Somewhere flat, a bit away from the monster
    local function placeNear(mob)
        local zone = mob:getZone()
        for _, away in ipairs({ 20, 16, 12, 8 }) do
            for step = 0, 15 do
                local angle = step * math.pi / 8
                local pos   = { x = mob:getXPos() + math.cos(angle) * away, y = mob:getYPos(), z = mob:getZPos() + math.sin(angle) * away }
                if zone:isNavigablePoint(pos) then
                    return pos
                end
            end
        end

        return { x = mob:getXPos() + 2, y = mob:getYPos(), z = mob:getZPos() }
    end

    -- Only this one. The neighbours would make every fight a different one.
    local function clearAround(mob)
        for _, other in pairs(mob:getZone():getMobs()) do
            if other:getID() ~= mob:getID() then
                DisallowRespawn(other:getID(), true)
                if other:isSpawned() then
                    DespawnMob(other:getID())
                end
            end
        end
    end

    -- The party, and the monster if there is one
    local function gather(fight)
        player = xi.test.world:spawnPlayer({ zone = fight.zone, job = xi.job.WAR, level = fight.level })
        local mob
        local pos
        if fight.mob then
            mob = GetMobByID(player.entities:get(fight.mob):getID())
            clearAround(mob)
            mob:spawn()
            tickFor(1)
            pos = placeNear(mob)
            mob:setMobMod(xi.mobMod.NO_AGGRO, 1)
        else
            pos = xi.adventurers.travel.findPerson(player:getZone(), fight.door):getPos()
        end

        player:setPos(pos.x, pos.y, pos.z, 0)
        if fight.level >= 18 then
            player:changesJob(xi.job.MNK)
            player:setsLevel(math.floor(fight.level / 2))
        end

        for index, jobs in ipairs(chooseCompanions()) do
            local id = CreateAdventurer({ name = string.format('Fighter%s', string.char(96 + index)), job = jobs[1], secondJob = jobs[2], race = index, level = fight.level, zone = fight.zone, x = pos.x, y = pos.y, z = pos.z, kindness = 50, courage = 50, patience = 50 })
            table.insert(ids, id)
            tickFor(2, function()
                return GetPlayerByID(id) ~= nil
            end)

            player.actions:inviteToParty(GetPlayerByID(id))
            tickFor(8, function()
                return player:getPartySize() == index + 1
            end)
        end

        assert(player:getPartySize() == 6, 'Expected a full party')
        tickFor(4)
        for _, one in pairs(player:getParty()) do
            one:capAllSkills()
            dress(one)
            one:setHP(one:getMaxHP())
            one:setMP(one:getMaxMP())
            one:setTP(0)
        end

        tickFor(readyTime)
        for _, one in pairs(player:getParty()) do
            one:setMP(one:getMaxMP())
        end

        return mob
    end

    -- A player who only hits. The other kind also does what the adventurers ask for.
    local function play(mob)
        if player:isDead() then
            return
        end

        if player:checkDistance(mob) > mob:getMeleeRange(player) * 0.9 then
            local away = math.max(player:checkDistance(mob), 0.1)
            local part = mob:getMeleeRange(player) * 0.7 / away
            player:setPos(mob:getXPos() + (player:getXPos() - mob:getXPos()) * part, mob:getYPos(), mob:getZPos() + (player:getZPos() - mob:getZPos()) * part, 0)
        end

        player:lookAt(mob:getPos())
        if not player:isEngaged() then
            player.actions:engage(mob)
        end

        if not helps or player:getTP() < 1000 then
            return
        end

        for _, id in ipairs(ids) do
            local mind = AdventurerBody.mindOf(id)
            local skill = mind and xi.adventurers.chains.playersTurn and xi.adventurers.chains.playersTurn(player, mob)
            if skill then
                player.actions:useWeaponskill(mob, skill)
                return
            end
        end
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        if wanted ~= '' and wanted ~= 'random' then
            stub('xi.adventurers.chooseJob', function(adventurer)
                return adventurer:getMainJob()
            end)
        end

        xi.test.world:setSetting('main.ADVENTURER_LOGOUT_DELAY', 180)
        xi.test.world:setSetting('main.REVIVE_IN_PLACE', true)
        xi.test.world:setSetting('main.ADVENTURER_HEIRLOOM_CHANCE', lucky)
        xi.test.world:setSetting('main.REVIVE_DELAY', revives and 10 or 3600)
        xi.test.world:setSetting('main.REVIVE_DELAY_MAX', revives and 120 or 3600)
        ids = {}
    end)

    after_each(function()
        for _, id in ipairs(ids) do
            DeleteAdventurer(id)
        end
    end)

    local function nameOf(one)
        return one:getID() == player:getID() and 'player' or jobNames[one:getMainJob()]
    end

    -- Only for a closer look at why they lose
    local function listenClosely(mob, everyone, log)
        for _, one in ipairs(everyone) do
            one:addListener('TAKE_DAMAGE', 'FIGHT_BLOW', function(victim, amount, attacker, kind)
                if amount > victim:getMaxHP() * 0.3 then
                    table.insert(log.story, string.format('[TIME]    %s loses %u of %u (kind %s)', nameOf(victim), amount, victim:getMaxHP(), tostring(kind)))
                end
            end)
        end

        mob:addListener('WEAPONSKILL_USE', 'FIGHT_MOVE', function(_, victim, skill, tp, action, damage)
            table.insert(log.story, string.format('[TIME]    uses skill %u for %s', skill:getID(), tostring(damage)))
        end)

        mob:addListener('MAGIC_USE', 'FIGHT_SPELL', function(_, victim, spell)
            table.insert(log.story, string.format('[TIME]    casts %u', spell:getID()))
        end)
    end

    local function listen(mob, everyone, log)
        mob:addListener('WEAPONSKILL_STATE_ENTER', 'FIGHT', function()
            log.skills = log.skills + 1
        end)

        for _, one in ipairs(everyone) do
            one:addListener('WEAPONSKILL_USE', 'FIGHT_SKILL', function()
                log.ws = log.ws + 1
            end)

            one:addListener('MAGIC_USE', 'FIGHT_MAGIC', function(caster, target, spell)
                local open = mob:isAlive() and SkillchainInfo.window(mob)
                if spell:getSkillType() == xi.skill.HEALING_MAGIC then
                    log.cures = log.cures + 1
                elseif spell:getSkillType() == xi.skill.ELEMENTAL_MAGIC then
                    log.nukes  = log.nukes + 1
                    log.bursts = log.bursts + (open and open.level > 0 and 1 or 0)
                end
            end)
        end

        if verbose then
            listenClosely(mob, everyone, log)
        end
    end

    local function countLinks(mob, log)
        local open = mob:isAlive() and SkillchainInfo.window(mob) or nil
        if
            open and
            open.level > 0 and
            (open.count ~= log.lastCount or open.closesIn > log.lastClose + 1)
        then
            log.links = log.links + 1
            log.top   = math.max(log.top, open.count)
        end

        log.lastCount = open and open.count or 0
        log.lastClose = open and open.closesIn or 0
    end

    local function countFallen(everyone, log)
        for index, one in ipairs(everyone) do
            if one:isDead() and not log.fallen[index] then
                log.fallen[index] = true
                table.insert(log.timeline, string.format('%s@%u', nameOf(one), log.seconds))
            end
        end
    end

    local function describeMoment(mob, everyone, log)
        local state = {}
        for _, one in ipairs(everyone) do
            table.insert(state, string.format('%s %u/%u%s%u', nameOf(one), one:getHPP(), one:getMPP(), one:getAnimation() == xi.animation.HEALING and 'z' or '@', one:checkDistance(mob)))
        end

        local prey = mob:isAlive() and mob:getTarget() or nil
        table.insert(log.story, string.format('[TIME] %u mob %u%% on %s | %s', log.seconds, mob:isAlive() and mob:getHPP() or 0, prey and nameOf(prey) or '-', table.concat(state, ' ')))
    end

    local function battle(mob, everyone)
        local log =
        {
            seconds = 0, onTank = 0, ws = 0, links = 0, top = 0, bursts = 0, cures = 0, nukes = 0, skills = 0,
            lastCount = 0, lastClose = 0, fallen = {}, timeline = {}, story = {},
        }

        listen(mob, everyone, log)
        mob:setMobMod(xi.mobMod.NO_AGGRO, 0)
        while mob:isAlive() and log.seconds < longest and #log.timeline < 6 do
            play(mob)
            tickFor(tickTime)
            log.seconds = log.seconds + tickTime
            local prey  = mob:isAlive() and mob:getTarget() or nil
            if prey and prey:getMainJob() == xi.job.PLD then
                log.onTank = log.onTank + tickTime
            end

            countLinks(mob, log)
            countFallen(everyone, log)
            if verbose and log.seconds % 20 < tickTime then
                describeMoment(mob, everyone, log)
            end
        end

        for _, listener in ipairs({ 'FIGHT', 'FIGHT_MOVE', 'FIGHT_SPELL' }) do
            mob:removeListener(listener)
        end

        return log
    end

    local function describeParty(everyone)
        local party = {}
        for _, one in ipairs(everyone) do
            table.insert(party, string.format('%s/%s%u', jobNames[one:getMainJob()], jobNames[one:getSubJob()] or '-', one:getMainLvl()))
        end

        return table.concat(party, ' ')
    end

    -- The closest one that can be fought
    local function finishScenes()
        if player:isInEvent() then
            player.events:expect({ finishOption = 0 })
        end
    end

    -- One battlefield waits at a door between its three rounds
    local function goOn(fight)
        if
            fight.exit and
            player:isAlive() and
            not player:isInEvent() and
            player:getLocalVar('[OTBF]battleCompleted') > 0
        then
            player.entities:gotoAndTrigger(fight.exit, { eventId = 32003, finishOption = 99 + player:getLocalVar('[OTBF]battleCompleted') })
            tickFor(1)
            if player:isInEvent() then
                player.events:expect({ updates = { 0 } })
            end
        end
    end

    local function describeArena(arena, everyone)
        local state = {}
        for _, one in ipairs(everyone) do
            local foe = one:isEngaged() and one:getTarget() or nil
            table.insert(state, string.format('%s %u/%u@%u %s', nameOf(one), one:getHPP(), one:getMPP(), one:checkDistance(player), foe and foe:getName() or '-'))
        end

        table.insert(arena.story, string.format('[TIME] %u %s | %s', arena.seconds, arena.lastCount, table.concat(state, ' ')))
    end

    -- From the entrance until it is won, lost or too late
    local function takeArena(fight)
        -- Never kept for longer: whoever leaves the zone is somebody new afterwards
        local function everyone()
            local list = { player }
            for _, id in ipairs(ids) do
                table.insert(list, GetPlayerByID(id))
            end

            return list
        end

        local arena = { seconds = 0, inside = 0, fallen = {}, left = 0, story = {} }
        local time  = GetSystemTime
        stub('GetSystemTime', function()
            return time() + math.floor(arena.seconds)
        end)

        -- Only the fight counts here. together_on_stories.lua plays the missions.
        for _, content in ipairs(xi.battlefield.contentsByZone[fight.zone]) do
            if content.battlefieldId == fight.arena then
                local onWin               = content.onBattlefieldWin
                content.checkRequirements = function()
                    return true
                end

                content.onBattlefieldWin = function(...)
                    arena.isWon = true
                    return onWin(...)
                end
            end
        end

        -- What the story before it gives everyone
        for _, light in ipairs({ xi.keyItem.LIGHT_OF_VAHZL, xi.keyItem.LIGHT_OF_MEA, xi.keyItem.LIGHT_OF_HOLLA, xi.keyItem.LIGHT_OF_DEM, xi.keyItem.LIGHT_OF_ALTAIEU }) do
            player:addKeyItem(light)
        end

        finishScenes()
        player.bcnm:enter(fight.door, fight.arena)
        tickFor(20, function()
            arena.inside = 0
            for _, one in ipairs(everyone()) do
                arena.inside = arena.inside + (one:getBattlefield() and 1 or 0)
            end

            return arena.inside == #ids + 1
        end)

        while player:getBattlefield() and arena.seconds < longest do
            finishScenes()
            local prey = xi.adventurers.arena.pick(player, fight.prey) -- It listens to what the adventurers say about it
            if not prey then
                goOn(fight)
            end

            local foe  = player:isEngaged() and player:getTarget() or nil
            if prey then
                arena.left = prey:getHPP()
                if foe and foe:getID() ~= prey:getID() then
                    player.actions:changeTarget(prey)
                end

                local known = xi.adventurers.tactics.of(prey)
                if
                    known and
                    xi.adventurers.arena.shouldWait(prey, known, known.seenAt, true)
                then
                    player:disengage()
                else
                    play(prey)
                end
            end

            tickFor(tickTime)
            arena.seconds = arena.seconds + tickTime
            if verbose and arena.seconds % 20 < tickTime then
                arena.lastCount = prey and string.format('%s %u%% away %u', prey:getName(), prey:getHPP(), player:checkDistance(prey)) or 'nobody'
                describeArena(arena, everyone())
            end

            local down    = 0
            for _, one in ipairs(everyone()) do
                local name = one:getName()
                down = down + (one:isDead() and 1 or 0)
                if one:isDead() and not arena.fallen[name] then
                    arena.fallen[name] = string.format('%s@%u', nameOf(one), arena.seconds)
                end
            end

            if down == #ids + 1 then
                break
            end
        end

        finishScenes()
        return arena
    end

    for _, fight in ipairs(arenas) do
        for round = 1, isWanted(fight.name) and repeats or 0 do
            it(string.format('%s %u', fight.name, round), function()
                gather(fight)
                local everyone = { player }
                for _, id in ipairs(ids) do
                    table.insert(everyone, GetPlayerByID(id))
                end

                local party  = describeParty(everyone)
                local arena  = takeArena(fight)
                local deaths = 0
                local fell   = {}
                for _, text in pairs(arena.fallen) do
                    deaths = deaths + 1
                    table.insert(fell, text)
                end

                -- Only failed tests show what they print
                error(string.format('[FIGHT] name=%s|won=%u|time=%u|left=%u|deaths=%u|inside=%u|party=%s|fell=%s\n%s', fight.name, arena.isWon and 1 or 0, arena.seconds, arena.left, deaths, arena.inside, party, table.concat(fell, ' '), table.concat(arena.story, '\n')))
            end)
        end
    end

    for _, fight in ipairs(fights) do
        for round = 1, isWanted(fight.name) and repeats or 0 do
            it(string.format('%s %u', fight.name, round), function()
                local mob      = gather(fight)
                local everyone = { player }
                for _, id in ipairs(ids) do
                    table.insert(everyone, GetPlayerByID(id))
                end

                local party = describeParty(everyone)
                local hp    = mob:getMaxHP()
                local level = mob:getMainLvl()
                local log   = battle(mob, everyone)
                local isWon = mob:isDead()
                local left  = isWon and 0 or mob:getHPP()
                DespawnMob(mob:getID())

                -- Only failed tests show what they print
                error(string.format('[FIGHT] name=%s|won=%u|time=%u|left=%u|hp=%u|level=%u|deaths=%u|onTank=%u|ws=%u|links=%u|top=%u|bursts=%u|cures=%u|nukes=%u|skills=%u|party=%s|fell=%s\n%s',
                    fight.name, isWon and 1 or 0, log.seconds, left, hp, level, #log.timeline, log.onTank / log.seconds * 100, log.ws, log.links, log.top, log.bursts, log.cures, log.nukes, log.skills,
                    party, table.concat(log.timeline, ' '), table.concat(log.story, '\n')))
            end)
        end
    end
end)
