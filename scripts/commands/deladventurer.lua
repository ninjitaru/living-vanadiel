-----------------------------------
-- func: deladventurer <name>
-- desc: Permanently deletes an adventurer that is online.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 4,
    parameters = 's'
}

commandObj.onTrigger = function(player, name)
    local target = name and GetPlayerByName(name)
    if not target then
        player:printToPlayer('!deladventurer <name of an adventurer that is online>')
        return
    end

    -- Refuses anyone who is not an adventurer
    if not DeleteAdventurer(target:getID()) then
        player:printToPlayer(string.format('%s is not an adventurer.', name))
        return
    end

    player:printToPlayer(string.format('Deleted adventurer %s.', name))
end

return commandObj
