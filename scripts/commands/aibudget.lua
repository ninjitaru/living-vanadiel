-----------------------------------
-- func: aibudget
-- desc: Shows how many AI tokens the adventurers used, for what, and whether the budget stopped them.
-----------------------------------
---@type TCommand
local commandObj = {}

commandObj.cmdprops =
{
    permission = 0,
    parameters = ''
}

local states =
{
    off   = 'AI chat is switched off in settings/main.lua.',
    away  = 'AI chat is not running. Start tools/adventurer_ai.py next to the server.',
    day   = 'Today\'s budget is used up. They use their written lines until tomorrow (UTC).',
    month = 'The budget of these 30 days is used up. They use their written lines for now.',
}

local kinds =
{
    chat   = 'Chatting',
    sorted = 'Finding out which question of the game it was',
    failed = 'No usable answer',
    party  = 'Party chat',
    tell   = 'Private messages',
}

commandObj.onTrigger = function(player)
    local ai = xi.adventurers.ai
    ai.usage = nil
    local problem = ai.problem()
    local usage   = AdventurerBody.aiUsage()
    player:printToPlayer(states[problem] or 'AI chat is running.')
    player:printToPlayer(string.format('Today: %u of %u tokens. Last 30 days: %u of %u.', usage.today, xi.settings.main.ADVENTURER_AI_DAILY_TOKENS, usage.month, xi.settings.main.ADVENTURER_AI_MONTHLY_TOKENS))
    for _, entry in ipairs(usage.kinds) do
        player:printToPlayer(string.format('%s: %u answers, %u tokens read, %u written, %u not answered because of the budget.', kinds[entry.kind] or entry.kind, entry.calls, entry.read, entry.written, entry.stopped))
    end
end

return commandObj
