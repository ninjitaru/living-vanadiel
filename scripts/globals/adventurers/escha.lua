-----------------------------------
-- The way to Escha - Ru'Aun. No zone line leads there, only the Undulating Confluence in Misareaux Coast, so it is not on the
-- map that travel.lua reads. A trip there is one to Misareaux Coast and a step through it.
-----------------------------------
require('scripts/globals/adventurers/travel')
-----------------------------------
xi = xi or {}
xi.adventurers = xi.adventurers or {}
xi.adventurers.escha = xi.adventurers.escha or {}

local escha  = xi.adventurers.escha
local travel = xi.adventurers.travel

local walkSpeed = 5  -- Yalms per second
local stepTime  = 15 -- Seconds to go through it

-- Where it is on either side, and where people come out of it
local outside = { -49.0, -23.3, 572.5, 0 }
local inside  = { 0.0, -34.1, -471.9, 0 }
local arrival = { -0.4, -34.3, -467.0, 192 }
local back    = { -57.4, -21.5, 568.9, 160 }

local function secondsTo(pos, goal)
    return math.sqrt((pos[1] - goal[1]) ^ 2 + (pos[3] - goal[3]) ^ 2) / walkSpeed + stepTime
end

local planOnMap = travel.plan

travel.plan = function(traveller, from, pos, to, mode)
    local coast = xi.zone.MISAREAUX_COAST
    local isle  = xi.zone.ESCHA_RUAUN
    if from == to or (from ~= isle and to ~= isle) then
        return planOnMap(traveller, from, pos, to, mode)
    end

    if from == isle then
        local trip    = planOnMap(traveller, coast, back, to, mode)
        local seconds = secondsTo(pos, inside)
        if trip then
            table.insert(trip.legs, 1, { kind = 'confluence', from = isle, start = inside, to = coast, arrival = back, seconds = seconds, rides = false })
            trip.seconds = trip.seconds + seconds
        end

        return trip
    end

    local trip = planOnMap(traveller, from, pos, coast, mode)
    if trip then
        local last    = trip.legs[#trip.legs]
        local seconds = secondsTo(last and last.arrival or pos, outside)
        table.insert(trip.legs, { kind = 'confluence', from = coast, start = outside, to = isle, arrival = arrival, seconds = seconds, rides = false })
        trip.seconds = trip.seconds + seconds
    end

    return trip
end

local describeOnMap = travel.describe

travel.describe = function(trip)
    local legs  = {}
    local parts = {}
    for _, leg in ipairs(trip.legs) do
        if leg.kind ~= 'confluence' then
            table.insert(legs, leg)
        elseif leg.to == xi.zone.ESCHA_RUAUN then
            parts.last = 'go through the Undulating Confluence, in the north of Misareaux Coast'
        else
            parts.first = 'go back through the Undulating Confluence to Misareaux Coast'
        end
    end

    local all = { parts.first }
    table.insert(all, #legs > 0 and describeOnMap({ legs = legs }) or nil)
    table.insert(all, parts.last)
    return table.concat(all, ', then ')
end

local missingOnMap = travel.missing

-- The story opens the land around it
travel.missing = function(traveller, to)
    local pos  = traveller:getPos()
    local what = missingOnMap(traveller, to)
    if
        what or
        to ~= xi.zone.ESCHA_RUAUN or
        travel.plan(traveller, traveller:getZoneID(), { pos.x, pos.y, pos.z }, to, { basic = true })
    then
        return what
    end

    return 'the Chains of Promathia missions up to "The Mothercrystals"'
end

-- On foot nobody gets out of there. Returns whether this one is on its way out.
escha.leave = function(adventurer)
    return adventurer:getZoneID() == xi.zone.ESCHA_RUAUN and travel.go(adventurer, xi.zone.MISAREAUX_COAST)
end

return escha
