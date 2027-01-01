-----------------------------------
-- func: chains
-- desc: Chooses how to see skillchains and magic bursts: on, bars, chat or off. Without one it tells what the equipment adds.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = 's'
}

commandObj.onTrigger = function(player, choice)
    local help  = xi.skillchainHelp
    local modes =
    {
        on   = help.mode.BOTH,
        both = help.mode.BOTH,
        bars = help.mode.BARS,
        chat = help.mode.CHAT,
        off  = help.mode.OFF,
    }

    local mode = modes[string.lower(choice or '')]
    if not choice or choice == '' then
        player:printToPlayer(string.format('Your equipment: +%u%% skillchain damage when you close, +%u%% magic burst damage. The most is +%u%%.', xi.chainBonus.skillchain(player), xi.chainBonus.burst(player), xi.chainBonus.most))
        for slot = xi.slot.MAIN, xi.slot.BACK do
            local itemId = player:getEquipID(slot)
            local text   = itemId > 0 and xi.chainBonus.describe(itemId)
            if text then
                player:printToPlayer(string.format('%s: %s', xi.adventurers.gear.itemName(itemId), text))
            end
        end
    end

    if not mode then
        player:printToPlayer('Use !chains on, bars, chat or off.')
        return
    end

    help.setMode(player, mode)
    player:printToPlayer(string.format('Skillchain help: %s.', choice))
end

return commandObj
