-----------------------------------
-- Area: Escha - Ru'Aun
--   NM: Ark Angel HM
-----------------------------------
---@type TMobEntity
local entity = {}

entity.onMobSpawn = function(mob)
    xi.eschaHunts.onMobSpawn(mob)
end

entity.onMobDeath = function(mob, player, optParams)
    xi.eschaHunts.onMobDeath(mob, player, optParams)
end

return entity
