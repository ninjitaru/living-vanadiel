-----------------------------------
-- func: chains
-- desc: Chooses how to see skillchains and magic bursts: on, bars, chat or off.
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
    if not mode then
        player:printToPlayer('Use !chains on, bars, chat or off.')
        return
    end

    help.setMode(player, mode)
    player:printToPlayer(string.format('Skillchain help: %s.', choice))
end

return commandObj
