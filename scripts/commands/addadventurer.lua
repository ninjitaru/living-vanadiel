-----------------------------------
-- func: addadventurer <name> (race) (job)
-- desc: Creates an adventurer where you stand. Race, favourite job and personality are random if left out.
--     : Needs ENABLE_ADVENTURERS to log in.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 4,
    parameters = 'sii'
}

commandObj.onTrigger = function(player, name, race, job)
    if name == nil then
        player:printToPlayer('!addadventurer <name> (race 1-8) (job 1-6)')
        return
    end

    local pos    = player:getPos()
    local charId = CreateAdventurer(
        {
            name     = name,
            race     = race,
            job      = job,
            nation   = player:getNation(),
            zone     = player:getZoneID(),
            x        = pos.x,
            y        = pos.y,
            z        = pos.z,
            rotation = pos.rot,
        })

    if charId == 0 then
        player:printToPlayer(string.format('Could not create %s. Use 3 to 15 letters and an unused name.', name))
        return
    end

    player:printToPlayer(string.format('Created adventurer %s (%u).', name, charId))
end

return commandObj
