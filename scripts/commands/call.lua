-----------------------------------
-- func: call <name>
-- desc: Calls an adventurer friend into your party, wherever it is. Without a name, everyone who fits.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = 's'
}

commandObj.onTrigger = function(player, name)
    local called = 0
    for _, friend in ipairs(AdventurerBody.friendsOf(player:getID())) do
        if not name or string.lower(name) == string.lower(friend.name) then
            local refusal = xi.adventurers.talk.join(friend.id, player)
            player:printToPlayer(string.format('%s: %s', friend.name, refusal or 'On my way!'))
            called = called + 1
        end
    end

    if called == 0 then
        player:printToPlayer(name and string.format('%s is not on your friend list.', name) or 'You have no friends yet.')
    end
end

return commandObj
