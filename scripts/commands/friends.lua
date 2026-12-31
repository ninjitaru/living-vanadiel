-----------------------------------
-- func: friends
-- desc: Lists the adventurers you made friends with, and where they are.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

commandObj.onTrigger = function(player)
    local friends = xi.adventurers.talk.listFriends(player)
    if #friends == 0 then
        player:printToPlayer('You have no friends yet. Meet an adventurer and say "be my friend".')
        return
    end

    for _, friend in ipairs(friends) do
        player:printToPlayer(friend)
    end

    player:printToPlayer('Use !call <name> or /tell <name> come.')
end

return commandObj
