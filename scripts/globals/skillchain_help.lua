-----------------------------------
-- Shows a player what their next weapon skill would make of the open skillchain, and what a magic burst is worth.
-- As bars on the screen, as chat lines, or both. See !chains.
-----------------------------------
require('scripts/combat/skillchain')
require('scripts/globals/spells/damage_spell')
-----------------------------------
xi = xi or {}
xi.skillchainHelp = xi.skillchainHelp or {}

local help = xi.skillchainHelp

help.mode =
{
    BOTH = 0,
    BARS = 1,
    CHAT = 2,
    OFF  = 3,
}

-- By skillchain type, as in xi.skillchainType. The short ones fit on a bar.
help.names  = { 'Transfixion', 'Compression', 'Liquefaction', 'Scission', 'Reverberation', 'Detonation', 'Induration', 'Impaction', 'Gravitation', 'Distortion', 'Fusion', 'Fragmentation', 'Light', 'Darkness', 'Light', 'Darkness' }
local short = { 'Tran', 'Comp', 'Liqu', 'Scis', 'Reve', 'Deto', 'Indu', 'Impa', 'Grav', 'Dist', 'Fusi', 'Frag', 'Ligh', 'Dark', 'Lig2', 'Dar2' }

help.elements =
{
    [xi.element.FIRE   ] = 'Fire',
    [xi.element.ICE    ] = 'Ice',
    [xi.element.WIND   ] = 'Wind',
    [xi.element.EARTH  ] = 'Earth',
    [xi.element.THUNDER] = 'Thunder',
    [xi.element.WATER  ] = 'Water',
    [xi.element.LIGHT  ] = 'Light',
    [xi.element.DARK   ] = 'Dark',
}

local maxSkills    = 3   -- Weapon skills on the bars
local maxBursts    = 2   -- Elements on the bars
local bestChain    = 270 -- Percent that fills a bar, without the bonus of equipment
local bestBurst    = 3   -- Multiplier that fills a bar, without it
local waitingTime  = 3   -- Seconds after a weapon skill before the next one can link
local ticksBetween = 2  -- Server ticks from one look to the next, a bit less than a second

-----------------------------------
-- What would happen
-----------------------------------

-- 'fast_blade' to 'Fast Blade'
help.pretty = function(name)
    return (string.gsub(string.gsub(name, '_', ' '), '(%a)([%w\']*)', function(first, rest)
        return string.format('%s%s', string.upper(first), rest)
    end))
end

-- Every weapon skill that links with the open skillchain, best first: { id, name, type, level, bonus }.
-- bonus is how much of its damage the skillchain adds, in percent.
help.links = function(entity, target, window)
    local list = {}
    for _, skill in ipairs(SkillchainInfo.weaponSkills(entity)) do
        local chain, level = SkillchainInfo.link(target, skill.id)
        if chain > 0 then
            local bonus = xi.combat.skillchain.getMultiplierOn(target, chain, level, window.count + 1, entity)
            table.insert(list, { id = skill.id, name = help.pretty(skill.name), type = chain, level = level, bonus = math.floor(bonus * 100 + 0.5), skill = skill.skill })
        end
    end

    table.sort(list, function(a, b)
        if a.bonus ~= b.bonus then
            return a.bonus > b.bonus
        elseif a.skill ~= b.skill then
            return a.skill > b.skill
        end

        return a.id < b.id
    end)

    return list
end

-- The elements that burst on a skillchain, best first: { element, times }
help.bursts = function(caster, target, chain, count)
    local list = {}
    for element = xi.element.FIRE, xi.element.DARK do
        if xi.data.element.skillchainElementTable[element][chain] > 0 then
            table.insert(list, { element = element, times = xi.spells.damage.getMagicBurstMultiplier(caster, target, element, count) })
        end
    end

    table.sort(list, function(a, b)
        if a.times == b.times then
            return a.element < b.element
        end

        return a.times > b.times
    end)

    return list
end

-----------------------------------
-- Showing it
-----------------------------------

help.getMode = function(player)
    local known = player:getLocalVar('[Chains]mode')
    if known == 0 then
        known = player:getCharVar('[Chains]mode') + 1
        player:setLocalVar('[Chains]mode', known)
    end

    return known - 1
end

help.setMode = function(player, mode)
    player:setCharVar('[Chains]mode', mode)
    player:setLocalVar('[Chains]mode', mode + 1)
    help.clear(player)
end

local function tell(player, text)
    player:printToPlayer(string.format('[Chain] %s', text), xi.msg.channel.SYSTEM_3)
end

help.clear = function(player)
    if player:getLocalVar('[Chains]bars') == 1 then
        player:setLocalVar('[Chains]bars', 0)
        player:objectiveUtility()
    end
end

-- Some battles use the same bars
local function barsAreFree(player)
    return not player:getBattlefield() and not player:getInstance()
end

-- At most 16 letters each
help.bars = function(window, links, bursts, worn)
    local bars  = {}
    local total = 10 - window.count
    local left  = math.ceil(window.closesIn)
    local title = window.readyIn > 0 and string.format('WAIT %us', math.ceil(window.readyIn)) or string.format('NOW! %us left', left)
    table.insert(bars, { title = #links > 0 and title or string.format('BURST %us left', left), value = utils.clamp(math.floor(window.closesIn * 100 / total), 0, 100) })

    for index = 1, math.min(#links, maxSkills) do
        local link = links[index]
        local name = string.sub(string.gsub(link.name, '[^%w]', ''), 1, 7)
        table.insert(bars, { title = string.format('%s %s+%u', name, short[link.type], link.bonus), value = math.min(100, math.floor(link.bonus * 100 / bestChain / (1 + (worn and worn.skillchain or 0) / 100))) })
    end

    for index = 1, math.min(#bursts, maxBursts) do
        local burst = bursts[index]
        table.insert(bars, { title = string.format('MB %s x%.2f', help.elements[burst.element], burst.times), value = math.min(100, math.floor(burst.times * 100 / bestBurst / (1 + (worn and worn.burst or 0) / 100))) })
    end

    return bars
end

local function listBursts(bursts)
    local parts = {}
    for index = 1, math.min(#bursts, 4) do
        table.insert(parts, string.format('%s x%.2f', help.elements[bursts[index].element], bursts[index].times))
    end

    return table.concat(parts, ', ')
end

-- One line for each new step of a skillchain
local function tellStep(player, window, links, bursts)
    local nextOne = links[1] and string.format('%s makes %s, +%u%% damage', links[1].name, help.names[links[1].type], links[1].bonus)
    if window.level == 0 then
        if nextOne then
            tell(player, string.format('Wait %u seconds, then %s.', waitingTime, nextOne))
        end

        return
    end

    local text = string.format('%s!', help.names[window.type])
    if #bursts > 0 then
        text = string.format('%s Burst within %u seconds: %s.', text, math.floor(window.closesIn), listBursts(bursts))
    end

    tell(player, nextOne and string.format('%s Next, %s.', text, nextOne) or text)
end

-- What they fight, or what they have selected
local function targetOf(player)
    local target = player:isEngaged() and player:getTarget() or player:getCursorTarget()
    return target and target:isMob() and target:isAlive() and target or nil
end

-----------------------------------
-- Called while they play
-----------------------------------

-- The last step they were told about. Not kept when they leave.
local seen = {}

help.update = function(player)
    local mode   = help.getMode(player)
    local target = mode ~= help.mode.OFF and targetOf(player)
    local window = target and SkillchainInfo.window(target)
    if not window then
        seen[player:getID()] = nil
        help.clear(player)
        return
    end

    local links  = help.links(player, target, window)
    local bursts = window.level > 0 and player:getMaxMP() > 0 and help.bursts(player, target, window.type, window.count) or {}

    -- A new step starts the time again
    local last  = seen[player:getID()]
    local isNew = not last or last.target ~= target:getID() or window.closesIn > last.closesIn
    seen[player:getID()] = { target = target:getID(), closesIn = window.closesIn, readyIn = window.readyIn, level = window.level }
    if isNew and mode ~= help.mode.BARS then
        tellStep(player, window, links, bursts)
    end

    if mode ~= help.mode.CHAT and barsAreFree(player) then
        if #links > 0 or #bursts > 0 then
            player:setLocalVar('[Chains]bars', 1)
            player:objectiveUtility({ bars = help.bars(window, links, bursts, { skillchain = xi.chainBonus.skillchain(player), burst = xi.chainBonus.burst(player) }) })
        else
            help.clear(player)
        end
    end
end

-- Why it did not work
help.onWeaponSkill = function(player, target)
    local last   = seen[player:getID()]
    local window = target and SkillchainInfo.window(target)
    if
        not last or
        not window or
        window.level > 0 or
        window.closesIn < 9.5 or
        last.target ~= target:getID() or
        help.getMode(player) == help.mode.OFF
    then
        return
    end

    tell(player, last.readyIn > 0.4 and
        string.format('Too early! Leave %u seconds after the last weapon skill.', waitingTime) or
        'That one does not link with the last one, so it starts a new skillchain.')
end

help.onCast = function(player, target, spell)
    local window = target and target:isMob() and SkillchainInfo.window(target)
    if
        not window or
        window.level == 0 or
        spell:getElement() < xi.element.FIRE or
        spell:getElement() > xi.element.DARK or
        xi.data.element.skillchainElementTable[spell:getElement()][window.type] == 0 or
        help.getMode(player) == help.mode.OFF
    then
        return
    end

    local times   = xi.spells.damage.getMagicBurstMultiplier(player, target, spell:getElement(), window.count)
    local seconds = spell:getCastTime() / 1000
    if seconds < window.closesIn then
        tell(player, string.format('Magic burst, x%.2f damage!', times))
    else
        tell(player, string.format('This takes %.1f seconds to cast, too long for a magic burst.', seconds))
    end
end

-- Every player with a game client gets this when they enter a zone
help.start = function(player)
    if not xi.settings.main.ENABLE_SKILLCHAIN_HELP then
        return
    end

    -- Each needs its own name, because a second one of the same name replaces the first
    player:addListener('TICK', 'SKILLCHAIN_HELP_TICK', function(playerArg)
        local ticks = playerArg:getLocalVar('[Chains]ticks') + 1
        if ticks >= ticksBetween then
            ticks = 0
            help.update(playerArg)
        end

        playerArg:setLocalVar('[Chains]ticks', ticks)
    end)

    player:addListener('WEAPONSKILL_USE', 'SKILLCHAIN_HELP_SKILL', function(playerArg, target)
        help.onWeaponSkill(playerArg, target)
        help.update(playerArg)
    end)

    player:addListener('MAGIC_START', 'SKILLCHAIN_HELP_MAGIC', function(playerArg, target, spell)
        help.onCast(playerArg, target, spell)
    end)
end

return help
