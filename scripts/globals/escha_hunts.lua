-----------------------------------
-- The strong monsters of Escha - Ru'Aun, for a party of six
-- Each waits at its own place and comes back a while after it fell. Everyone who was there gets Domain Points, which Zurim in
-- Norg takes for abjurations and more. What they drop is in data/zones/escha_ruaun/mobs.yaml.
-- This is an idea of this fork, see docs/living-adventurers/not-the-real-game.md.
-- All of them are where people can walk to from the entrance. The portals to the other islands cost silt, which nothing
-- gives in this server.
-- https://www.bg-wiki.com/ffxi/Category:Escha
-----------------------------------
xi = xi or {}
xi.eschaHunts = xi.eschaHunts or {}

local mostPoints = 99999

-- The Domain Points for each and where it waits, by its name on a running server
xi.eschaHunts.monsters =
{
    ['Pakecet'     ] = { points =  50, at = {  107.0, -40.0, -432.6 } },
    ['Ark_Angel_TT'] = { points =  50, at = { -107.0, -40.0, -432.6 } },
    ['Ark_Angel_GK'] = { points =  50, at = {  175.0, -40.0, -405.0 } },
    ['Ark_Angel_EV'] = { points =  50, at = { -175.0, -40.0, -405.0 } },
    ['Ark_Angel_HM'] = { points =  50, at = {   80.0, -40.0, -200.0 } },
    ['Ark_Angel_MR'] = { points =  50, at = {  -80.0, -40.0, -200.0 } },
    ['Seiryu'      ] = { points =  75, at = {  140.0, -40.0, -165.0 } },
    ['Suzaku'      ] = { points =  75, at = { -140.0, -40.0, -165.0 } },
    ['Genbu'       ] = { points =  75, at = {   80.0, -40.0, -140.0 } },
    ['Byakko'      ] = { points =  75, at = {  -80.0, -40.0, -140.0 } },
    ['Kouryu'      ] = { points = 150, at = {    0.0, -44.0, -115.0 } },
}

-- There are more of each in the zone data. Only the first one is used.
xi.eschaHunts.onInitialize = function(zone)
    local wait = xi.settings.main.ESCHA_HUNT_RESPAWN
    if wait <= 0 then
        return
    end

    for name, hunt in pairs(xi.eschaHunts.monsters) do
        local mob = zone:queryEntitiesByName(name)[1]
        if mob then
            mob:setSpawn(hunt.at[1], hunt.at[2], hunt.at[3], math.randomInt(0, 255))
            mob:setRespawnTime(wait)
            mob:spawn()
        end
    end
end

-- They fight whoever wants to, and leave everyone else alone
xi.eschaHunts.onMobSpawn = function(mob)
    mob:setMobMod(xi.mobMod.NO_AGGRO, 1)
end

-- Called for everyone in the party who was there
xi.eschaHunts.onMobDeath = function(mob, player, optParams)
    local hunt = xi.eschaHunts.monsters[mob:getName()]
    if not player or not hunt then
        return
    end

    player:addCurrency('domain_points', hunt.points, mostPoints)
    player:printToPlayer(string.format('You get %u Domain Points and have %u now.', hunt.points, player:getCurrency('domain_points')), xi.msg.channel.SYSTEM_3)
end
