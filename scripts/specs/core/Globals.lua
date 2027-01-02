---@meta

---@return integer
function GarbageCollectStep()
end

---@return integer
function GarbageCollectFull()
end

---@param npcid integer
---@param command string
---@return nil
function SendEntityVisualPacket(npcid, command)
end

---@nodiscard
---@param zoneId integer
---@return CZone?
function GetZone(zoneId)
end

---@nodiscard
---@param itemId xi.item
---@return CItem?
function GetItemByID(itemId)
end

---@nodiscard
---@param itemId xi.item
---@return number
function GetItemFlagsByID(itemId)
end

---@nodiscard
---@param itemId xi.item
---@return number
function GetItemLevelRequirementsByID(itemId)
end

---@nodiscard
---@param npcid integer
---@param instanceObj CInstance?
---@return CBaseEntity?
function GetNPCByID(npcid, instanceObj)
end

---@nodiscard
---@param npcid integer
---@param instanceObj CInstance?
---@return CBaseEntity?
function GetMobByID(npcid, instanceObj)
end

---@nodiscard
---@param mobid integer
---@param instanceObj CInstance?
---@param arg3 boolean?
---@return CBaseEntity?
function GetEntityByID(mobid, instanceObj, arg3)
end

---@param updateType integer?
---@return nil
function WeekUpdateConquest(updateType)
end

---@nodiscard
---@param region xi.region
---@return xi.nation
function GetRegionOwner(region)
end

---@nodiscard
---@param region xi.region
---@return integer
function GetRegionInfluence(region)
end

---@nodiscard
---@param nation xi.nation
---@return integer
function GetNationRank(nation)
end

---@nodiscard
---@return integer
function GetConquestBalance()
end

---@param points integer
---@return nil
function AddImperialDefense(points)
end

---@nodiscard
---@return boolean
function IsConquestAlliance()
end

---@param requestingZoneId xi.zone
---@param executorZoneId xi.zone
---@param str string
---@return nil
function SendLuaFuncStringToZone(requestingZoneId, executorZoneId, str)
end

---@nodiscard
---@param id integer
---@return CItem?
function GetReadOnlyItem(id)
end

---@nodiscard
---@param id integer
---@return CAbility?
function GetAbility(id)
end

---@nodiscard
---@param id xi.magic.spell
---@return CSpell?
function GetSpell(id)
end

---@param mobid integer
---@param arg2 CInstance|integer?
---@param arg3 integer?
---@return CBaseEntity?
function SpawnMob(mobid, arg2, arg3)
end

---@param mobid integer
---@param arg2 CInstance|integer?
---@return nil
function DespawnMob(mobid, arg2)
end

---@nodiscard
---@param name string
---@return CBaseEntity?
function GetPlayerByName(name)
end

---@nodiscard
---@param pid integer
---@return CBaseEntity?
function GetPlayerByID(pid)
end

---@nodiscard
---@param playerId integer
---@return boolean
function PlayerHasValidSession(playerId)
end

---@nodiscard
---@param name string
---@return integer
function GetPlayerIDByName(name)
end

---@param playerId integer
---@param cellId integer
---@param posX number
---@param posY number
---@param posZ number
---@param rot integer
---@return nil
function SendToJailOffline(playerId, cellId, posX, posY, posZ, rot)
end

---@nodiscard
---@return integer
function GetSystemTime()
end

---@class ChocoboRacerStats
---@field str integer
---@field ["end"] integer
---@field dsc integer
---@field rcp integer

---@class ChocoboRacer : ChocoboRaceEntry
---@field name string
---@field item xi.chocoboRacing.sectionEvent
---@field orders xi.chocoboRacing.order
---@field size xi.chocoboRacing.jockeySize
---@field color xi.chocoboRaising.color
---@field gender xi.chocoboRaising.gender
---@field weather xi.chocoboRaising.weather
---@field temperament xi.chocoboRaising.temperament
---@field ability1 xi.chocoboRaising.ability
---@field ability2 xi.chocoboRaising.ability
---@field stats ChocoboRacerStats

---@class ChocoboRaceResult
---@field raceNo integer
---@field weather integer
---@field places integer[]? 0-based place of each chocobo, once the race has run
---@field runAt integer? 0 until the race has run
---@field intro integer[]? Values sent with each half of the field, once the race has run
---@field chocobos ChocoboRacer[]
---@field sections ChocoboRaceSection[]? The race sections, once the race has run

---@nodiscard
---@param raceNo integer
---@return ChocoboRaceResult?
function LoadChocoboRaceResult(raceNo)
end

---@param data ChocoboRaceResult
---@return nil
function SaveChocoboRaceResult(data)
end

---@nodiscard
---@param raceNo integer
---@return integer[] quills Quills on each of the 28 quinella pairs
function GetChocoboRaceQuills(raceNo)
end

---@param raceNo integer
---@param pair integer 0-27 in toteboard order
---@param quills integer
---@return nil
function AddChocoboRaceQuills(raceNo, pair, quills)
end

---@class LinkshellConciergeSlotRow
---@field slotIndex integer
---@field linkshellid integer
---@field ownerCharId integer
---@field groupKey integer
---@field flag integer
---@field lang integer
---@field membersGoal integer
---@field activeTier integer
---@field characteristics integer
---@field tz integer
---@field days integer
---@field times integer
---@field postedDate integer
---@field name string
---@field color integer

---@class LinkshellConciergeSlotData
---@field linkshellid integer
---@field ownerCharId integer
---@field groupKey integer
---@field flag integer
---@field lang integer
---@field membersGoal integer
---@field activeTier integer
---@field characteristics integer
---@field tz integer
---@field days integer
---@field times integer
---@field postedDate integer

---@nodiscard
---@param zoneId integer
---@return LinkshellConciergeSlotRow[]
function LoadLinkshellConciergeSlots(zoneId)
end

---@param zoneId integer
---@param slotIndex integer
---@param data LinkshellConciergeSlotData
---@return nil
function SetLinkshellConciergeSlot(zoneId, slotIndex, data)
end

---@param zoneId integer
---@param slotIndex integer
---@return nil
function DeleteLinkshellConciergeSlot(zoneId, slotIndex)
end

---@param zoneId integer
---@param linkshellid integer
---@return nil
function DecrementLinkshellConciergeMembersGoal(zoneId, linkshellid)
end

---@nodiscard
---@return integer
function JstMidnight()
end

---@nodiscard
---@return integer
function JstDayOfTheYear()
end

---@nodiscard
---@return integer
function JstDayOfTheMonth()
end

---@nodiscard
---@return integer
function JstDayOfTheWeek()
end

---@nodiscard
---@return integer
function JstYear()
end

---@nodiscard
---@return integer
function JstMonth()
end

---@nodiscard
---@return integer
function JstHour()
end

---@nodiscard
---@return integer
function NextConquestTally()
end

---@nodiscard
---@param intervalSeconds integer
---@return integer
function NextGameTime(intervalSeconds)
end

---@nodiscard
---@return integer
function NextJstDay()
end

---@nodiscard
---@return integer
function NextJstWeek()
end

---@nodiscard
---@return integer
function VanadielTime()
end

---@nodiscard
---@return integer
function VanadielTOTD()
end

---@nodiscard
---@return integer
function VanadielHour()
end

---@nodiscard
---@return integer
function VanadielMinute()
end

---@nodiscard
---@return integer
function VanadielDayOfTheYear()
end

---@nodiscard
---@return integer
function VanadielDayOfTheMonth()
end

---@nodiscard
---@return integer
function VanadielDayOfTheWeek()
end

---@nodiscard
---@return integer
function VanadielYear()
end

---@nodiscard
---@return integer
function VanadielMonth()
end

---@nodiscard
---@return integer
function VanadielUniqueDay()
end

---@nodiscard
---@return integer
function VanadielDayElement()
end

---@nodiscard
---@return integer
function VanadielMoonPhase()
end

---@nodiscard
---@return integer
function VanadielMoonDirection()
end

---@nodiscard
---@return integer
function VanadielRSERace()
end

---@nodiscard
---@return integer
function VanadielRSELocation()
end

---@param ElevatorID integer
---@return nil
function RunElevator(ElevatorID)
end

---@nodiscard
---@param id integer
---@return integer
function GetElevatorState(id)
end

---@nodiscard
---@param zoneId xi.zone
---@return integer?
function GetVoyageDeparture(zoneId)
end

---@nodiscard
---@param name string
---@return integer
function GetServerVariable(name)
end

---@param name string
---@param value integer
---@param expiry integer?
---@return nil
function SetServerVariable(name, value, expiry)
end

---@nodiscard
---@param varName string
---@return integer
function GetVolatileServerVariable(varName)
end

---@class WorldPass
---@field code integer
---@field expiry integer

---@class WorldPassInvite
---@field joined integer
---@field inviteeClaims integer
---@field inviterClaims integer

---@nodiscard
---@param inviterId integer
---@return WorldPass?
function GetActiveWorldPass(inviterId)
end

---@param inviterId integer
---@param expiry integer
---@return integer
function IssueWorldPass(inviterId, expiry)
end

---@nodiscard
---@param inviterId integer
---@param inviteeId integer
---@return WorldPassInvite?
function GetWorldPassInvite(inviterId, inviteeId)
end

---@param inviteeId integer
---@param inviteeClaims integer
---@param inviterClaims integer
---@return nil
function SetWorldPassClaims(inviteeId, inviteeClaims, inviterClaims)
end

---@nodiscard
---@param inviterId integer
---@return integer
function CountWorldPassInvites(inviterId)
end

---@param name string
---@param value integer
---@param expiry integer?
---@return nil
function SetVolatileServerVariable(name, value, expiry)
end

---@nodiscard
---@param charId integer
---@param varName string
---@return integer
function GetCharVar(charId, varName)
end

---@param charId integer
---@param varName string
---@param value integer
---@param expiry integer?
---@return nil
function SetCharVar(charId, varName, value, expiry)
end

---@param varName string
---@return nil
function ClearCharVarFromAll(varName)
end

---@return nil
function Terminate()
end

---@param target CBaseEntity
---@param table table
---@param offset number
---@param degrees number
---@return nil
function DrawIn(target, table, offset, degrees)
end

---@nodiscard
---@param mobid integer
---@return integer
function GetMobRespawnTime(mobid)
end

---@param mobid integer
---@param allowRespawn boolean
---@return nil
function DisallowRespawn(mobid, allowRespawn)
end

---@nodiscard
---@param minutes integer
---@return table
function GetRecentFishers(minutes)
end

---@nodiscard
---@param table table
---@param radius number
---@param theta number
---@return table
function NearLocation(table, radius, theta)
end

---@nodiscard
---@param target CBaseEntity
---@param distance number
---@param theta number
---@return table
function GetFurthestValidPosition(target, distance, theta)
end

---@nodiscard
---@param PLuaBaseEntity CBaseEntity
---@param dial integer
---@return integer
function SelectDailyItem(PLuaBaseEntity, dial)
end

---@nodiscard
---@param name string
---@return integer
function GetItemIDByName(name)
end

---@param playerName string
---@param itemId integer
---@param quantity integer
---@param senderText string
---@return integer
function SendItemToDeliveryBox(playerName, itemId, quantity, senderText)
end

---@param recordTable table
---@return nil
function RoeParseRecords(recordTable)
end

---@param timedSchedule table
---@return nil
function RoeParseTimed(timedSchedule)
end

---@param expToDifficultyTable table
---@param incrediblyEasyPreyLevel integer
---@param incrediblyEasyPreyMinExp integer
---@return nil
function LoadExpDifficultyCurves(expToDifficultyTable, incrediblyEasyPreyLevel, incrediblyEasyPreyMinExp)
end

--@return table
function GetFishingContest()
end

--@return nil
function InitNewFishingContest()
end

--@param fishId integer
--@param measure integer
--@param criteria integer
--@return nil
function SetContestParameters(fishId, measure, criteria)
end

--@return nil
function ProgressFishingContest()
end

--@return nil
function InitializeFishingContestSystem()
end

-- Generates a normally distributed number (mean, standard deviation). Optional
-- bounds truncate the distribution to [lower, upper] exactly, with no rejection
-- sampling; pass nil for lower to set only an upper bound.
-- Examples:
-- math.randomNormal(3.5, 1.5)         : No bounds.
-- math.randomNormal(3.5, 1.5, 2, 7)   : Truncated to [2, 7].
-- math.randomNormal(3.5, 1.5, 0)      : Lower bound 0, no upper bound.
-- math.randomNormal(3.5, 1.5, nil, 7) : No lower bound, upper bound 7.
---@nodiscard
---@param mean number
---@param stddev number Standard deviation; values <= 0 collapse the distribution to mean.
---@param lower number? Optional lower bound.
---@param upper number? Optional upper bound.
---@return number
function math.randomNormal(mean, stddev, lower, upper)
end

-- Generates a pseudo-random integer in [lower, upper] (both endpoints inclusive).
-- Identical to math.random(lower, upper), but explicit about its semantics at the
-- call site. Fractional bounds are rounded to the nearest integer.
---@nodiscard
---@param lower number
---@param upper number
---@return integer
function math.randomInt(lower, upper)
end

-- Generates a pseudo-random double in [lower, upper) (half-open), regardless of
-- whether the bounds are whole numbers. This is the only way to request a float
-- range with whole-number bounds: math.random(2.0, 7.0) rolls integers, because
-- LuaJIT cannot tell 7.0 from 7.
---@nodiscard
---@param lower number
---@param upper number
---@return number
function math.randomFloat(lower, upper)
end

-- Saves a new adventurer and returns its character id, or 0 if it could not be created.
-- Race, look, nation, favourite job (job), secondJob and the traits from 0 to 100 are random if left out.
---@param params { name: string, zone: xi.zone, race: xi.race?, face: integer?, size: integer?, job: xi.job?, secondJob: xi.job?, nation: xi.nation?, courage: integer?, kindness: integer?, curiosity: integer?, patience: integer?, sociability: integer?, level: integer?, home: xi.zone?, x: number?, y: number?, z: number?, rotation: integer? }
---@return integer
function CreateAdventurer(params)
end

-- Logs an adventurer out and deletes its account and character.
---@param charId integer
---@return boolean
function DeleteAdventurer(charId)
end

---@nodiscard
---@param charId integer
---@return boolean
function IsAdventurerOnline(charId)
end

-- The character id of the adventurer with this name, or nil if there is none.
---@nodiscard
---@param name string
---@return integer?
function GetAdventurerId(name)
end

-- The saved personality and errand of an adventurer, or nil if there is none with that id.
---@nodiscard
---@param charId integer
---@return { courage: integer, kindness: integer, curiosity: integer, patience: integer, sociability: integer, favouriteJob: xi.job, secondJob: xi.job, errand: string, errandSince: integer }?
function GetAdventurerMind(charId)
end

-- What scripts/globals/adventurers.lua can make an adventurer do. The first argument is its character id.
---@class SkillchainInfo Answers what a skillchain would become, without changing anything
---@field weaponSkills fun(entity: CBaseEntity): table[] What the client lists: { id, name, skill, type, chains, isAoE }
---@field window fun(target: CBaseEntity): table? The open skillchain: { type, level, count, readyIn, closesIn }, in seconds
---@field link fun(target: CBaseEntity, skillId: integer): integer, integer What a weapon skill makes of it: type, level. 0 when it does not link
---@field combine fun(openerId: integer, closerId: integer): integer, integer What two weapon skills make: type, level
---@field extend fun(type: integer, skillId: integer): integer, integer What a weapon skill makes of a skillchain of this type: type, level
SkillchainInfo = {}

---@class AdventurerBody
---@field attack fun(charId: integer, target: CBaseEntity)
---@field disengage fun(charId: integer)
---@field cast fun(charId: integer, target: CBaseEntity, spellId: integer)
---@field weaponSkill fun(charId: integer, target: CBaseEntity, skillId: integer)
---@field goHome fun(charId: integer)
---@field follow fun(charId: integer, leaderId: integer, distance: number)
---@field travel fun(charId: integer, x: number, y: number, z: number)
---@field fightFrom fun(charId: integer, x: number, y: number, z: number)
---@field walkLength fun(charId: integer, x: number, y: number, z: number): number
---@field roam fun(charId: integer, moveOn: boolean)
---@field rest fun(charId: integer, on: boolean)
---@field leaveParty fun(charId: integer)
---@field changeJob fun(charId: integer, job: xi.job, support: xi.job|0)
---@field say fun(charId: integer, message: string)
---@field tell fun(charId: integer, listener: CBaseEntity, message: string)
---@field talk fun(charId: integer, npc: CBaseEntity)
---@field travelToZone fun(charId: integer, zone: xi.zone|0)
---@field startTrip fun(charId: integer, legs: table[])
---@field buy fun(charId: integer, item: xi.item, quantity: integer): boolean
---@field buyFromGuild fun(charId: integer, item: xi.item, quantity: integer): boolean
---@field craft fun(charId: integer, crystal: xi.item, ingredients: xi.item[]): boolean
---@field tradeNpc fun(charId: integer, npc: CBaseEntity, items: integer[][]): boolean
---@field acceptTrade fun(charId: integer): 'none'|'open'
---@field mail fun(charId: integer, receiverId: integer, item: xi.item, quantity: integer): boolean
---@field bond fun(charId: integer, playerId: integer): table
---@field saveBond fun(charId: integer, playerId: integer, bond: table)
---@field friendsOf fun(playerId: integer): { id: integer, name: string, level: integer, zone: xi.zone, online: boolean, sociability: integer, kindness: integer, courage: integer, job: xi.job }[]
---@field remember fun(charId: integer, playerId: integer, kind: string, detail: string)
---@field memories fun(charId: integer, playerId: integer, count: integer): { kind: string, detail: string, at: integer }[]
---@field askAi fun(charId: integer, playerId: integer, kind: string, scene: string)
---@field takeAnswers fun(): { charId: integer, playerId: integer, kind: string, answer: string }[]
---@field aiUsage fun(): { today: integer, month: integer, seenAt: integer, kinds: { kind: string, calls: integer, read: integer, written: integer, stopped: integer }[] }
---@field call fun(charId: integer, player: CBaseEntity): ''|'unknown'|'full'|'here'|'busy'
---@field pick fun(charId: integer, option: integer)
---@field online fun(): integer[]
---@field standStill fun(charId: integer, seconds: integer)
---@field whereIs fun(charId: integer): xi.zone|0
---@field sell fun(charId: integer, slot: integer)
---@field treasure fun(charId: integer): { slot: integer, item: xi.item }[]
---@field answerTreasure fun(charId: integer, slot: integer, wants: boolean)
---@field offerTrade fun(charId: integer, player: CBaseEntity, item: xi.item, quantity: integer)
---@field continueTrade fun(charId: integer): 'waiting'|'open'|'closed'
---@field cancelTrade fun(charId: integer)
---@field findPrey fun(charId: integer, range: number, easiest: xi.mobDifficulty, hardest: xi.mobDifficulty, skipId: integer, highest: integer, name: string?): CBaseEntity?
---@field findAttackers fun(charId: integer, range: number): CBaseEntity[]
---@field ability fun(charId: integer, target: CBaseEntity, ability: xi.jobAbility)
---@field shoot fun(charId: integer, target: CBaseEntity)
---@field canUse fun(charId: integer, ability: xi.jobAbility): boolean
---@field learnJob fun(charId: integer, job: xi.job, level: integer)
---@field setFavourites fun(charId: integer, favourite: xi.job, second: xi.job): boolean
---@field recast fun(charId: integer, name: string, race: xi.race, face: integer): boolean
---@field everybody fun(): { id: integer, name: string, nation: xi.nation, race: xi.race, face: integer, isKnown: boolean }[]
---@field dress fun(charId: integer, items: table<xi.slot, xi.item>)
---@field favourites fun(): table<integer, integer>
---@field undecided fun(): { id: integer, name: string }[]
---@field setBlueMagic fun(charId: integer, spells: xi.magic.spell[])
---@field spendMerits fun(charId: integer, merits: xi.merit[]): integer
---@field spendJobPoints fun(charId: integer, points: xi.jp[]): integer
---@field earnMerits fun(charId: integer, on: boolean)
---@field setErrand fun(charId: integer, errand: string)
---@field mindOf fun(charId: integer): table?
---@field isAdventurer fun(charId: integer): boolean
AdventurerBody = {}

-- Where monsters live and how to walk there. Zones are 0 when there is none.
---@class AdventurerAtlas
---@field isWild fun(zone: xi.zone): boolean
---@field isHuntingGround fun(zone: xi.zone, level: integer): boolean
---@field findHuntingGround fun(from: xi.zone, level: integer): xi.zone|0
---@field findMonster fun(from: xi.zone, name: string): xi.zone|0
---@field findRoute fun(from: xi.zone, to: xi.zone): xi.zone[]
---@field huntingGrounds fun(from: xi.zone, level: integer, count: integer): xi.zone[]
---@field block fun(from: xi.zone, to: xi.zone)
---@field exits fun(zone: xi.zone): { exit: integer, to: xi.zone, start: number[], arrival: number[] }[]
---@field canRide fun(zone: xi.zone): boolean
---@field equipment fun(item: xi.item): { level: integer, jobs: integer, slots: integer, shield: boolean, skill: xi.skill?, damage: integer?, delay: integer?, twoHanded: boolean? }?
AdventurerAtlas = {}
