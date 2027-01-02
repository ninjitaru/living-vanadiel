---@diagnostic disable: undefined-field
-- -----------------------------------------------------------------------------
-- What do adventurers answer to lines they have never heard?
--
-- OFF BY DEFAULT. It only registers tests when XI_RUN_BENCHMARKS=1 is set.
-- tools/adventurer_chat_bench.py runs it, with or without the real AI, and writes down every answer so that somebody can
-- judge them.
--
--   XI_CHAT_DIR    folder with talks.txt: per line an id, "party" or "tell", "THF 25 BASTOK_MARKETS" for the player ("- - -" for
--                  anybody), and what they say, all split by tabs
--   XI_CHAT_PART   "2/5" = only every fifth talk, beginning with the second
--   XI_CHAT_AI     1 = the AI is there. Its questions and answers go through files in the folder
-- -----------------------------------------------------------------------------

local folder = os.getenv('XI_CHAT_DIR')
if os.getenv('XI_RUN_BENCHMARKS') ~= '1' or not folder then
    return
end

local ffi = require('ffi')

local part, parts = string.match(os.getenv('XI_CHAT_PART') or '1/1', '^(%d+)/(%d+)$')
local hasAi       = os.getenv('XI_CHAT_AI') == '1'
local patience    = 20000 -- Milliseconds

pcall(ffi.cdef, 'void Sleep(uint32_t ms);')
pcall(ffi.cdef, 'int usleep(uint32_t us);')

local function rest(ms)
    if ffi.os == 'Windows' then
        ffi.C.Sleep(ms)
    else
        ffi.C.usleep(ms * 1000)
    end
end

-- Different people, so that not only one kind is judged
local somebody =
{
    { name = 'Mirelle', race = xi.race.HUME_F,   job = xi.job.WHM, level = 24, sociability = 75, kindness = 80, zone = xi.zone.LOWER_JEUNO     },
    { name = 'Sashira', race = xi.race.MITHRA,   job = xi.job.THF, level = 41, sociability = 90, kindness = 40, zone = xi.zone.WINDURST_WOODS  },
    { name = 'Aldrecq', race = xi.race.ELVAAN_M, job = xi.job.PLD, level = 60, sociability = 25, kindness = 60, zone = xi.zone.SOUTHERN_SAN_DORIA },
    { name = 'Pokirra', race = xi.race.TARU_F,   job = xi.job.BLM, level = 33, sociability = 60, kindness = 50, zone = xi.zone.LOWER_JEUNO     },
    { name = 'Yvenne',  race = xi.race.ELVAAN_F, job = xi.job.DRG, level = 75, sociability = 20, kindness = 30, zone = xi.zone.BASTOK_MARKETS  },
}

local talks, byId = {}, {}
for line in io.lines(folder .. '/talks.txt') do
    local id, where, job, level, zone, text = string.match(line, '^([^\t]+)\t([^\t]+)\t(%S+) (%S+) (%S+)\t([^\r]+)')
    if id and not byId[id] then
        byId[id] = { id = id, where = where, job = xi.job[job], level = tonumber(level), zone = xi.zone[zone], lines = {} }
        table.insert(talks, byId[id])
    end

    if id then
        table.insert(byId[id].lines, text)
    end
end

describe('What adventurers answer', function()
    local adventurerId = 0
    local waiting      = {}
    local asked        = 0

    local function writeFile(name, text)
        local file = assert(io.open(name .. '.part', 'wb'))
        file:write(text)
        file:close()
        assert(os.rename(name .. '.part', name))
    end

    before_each(function()
        xi.test.world:setSetting('main.ENABLE_ADVENTURERS', true)
        xi.adventurers.ai.forget()
        waiting = {}
        asked   = 0
    end)

    after_each(function()
        DeleteAdventurer(adventurerId)
        xi.adventurers.persona.forget()
    end)

    for index, talk in ipairs(talks) do
        if (index - 1) % tonumber(parts) == tonumber(part) - 1 then
            it(talk.id, function()
                local who    = somebody[(index - 1) % #somebody + 1]
                local zone   = talk.zone or who.zone
                local spot   = talk.zone and xi.adventurers.travel.spotIn(zone) or { 0, 0, 0 }
                adventurerId = CreateAdventurer(
                    {
                        name        = who.name,
                        race        = who.race,
                        job         = who.job,
                        secondJob   = xi.job.WAR,
                        level       = who.level,
                        courage     = 50,
                        kindness    = who.kindness,
                        curiosity   = 0,
                        patience    = 100,
                        sociability = who.sociability,
                        zone        = zone,
                        x           = spot[1],
                        y           = spot[2],
                        z           = spot[3],
                    })
                assert(adventurerId > 0, 'Expected the adventurer to be created')
                xi.adventurers.persona.forget()

                local player = xi.test.world:spawnPlayer({ zone = zone, job = talk.job or xi.job.RDM, level = talk.level or who.level })
                player:setPos(unpack(spot))
                for _ = 1, 10 do
                    xi.test.world:tick()
                    player.packets:clear()
                end

                local mind     = AdventurerBody.mindOf(adventurerId)
                mind.nextTip   = math.huge
                mind.nextErrand = math.huge
                mind.nextStep  = math.huge

                -- Every second one is a friend already
                local bond = AdventurerBody.bond(adventurerId, player:getID())
                if index % 2 == 0 then
                    bond.isFriend, bond.met, bond.trust = true, 4, 60
                    AdventurerBody.saveBond(adventurerId, player:getID(), bond)
                end

                local answers = {}
                stub('AdventurerBody.aiUsage', function()
                    return { today = 0, month = 0, seenAt = hasAi and GetSystemTime() or 0, kinds = {} }
                end)

                stub('AdventurerBody.askAi', function(charId, playerId, kind, scene)
                    asked      = asked + 1
                    local name = string.format('%s/%s-%u', folder, talk.id, asked)
                    writeFile(name .. '.ask', scene)
                    for _ = 1, patience / 50 do
                        local file = io.open(name .. '.answer', 'rb')
                        if file then
                            table.insert(answers, { charId = charId, playerId = playerId, kind = kind, answer = file:read('*a') })
                            file:close()
                            break
                        end

                        rest(50)
                    end
                end)

                stub('AdventurerBody.takeAnswers', function()
                    waiting = answers
                    answers = {}
                    return waiting
                end)

                local out = {}
                for number, text in ipairs(talk.lines) do
                    local before = asked
                    mind.lines   = {}
                    mind.inParty = talk.where == 'party'
                    xi.adventurers.onHear(GetPlayerByID(adventurerId), mind, player, text, talk.where == 'tell')
                    local raw = ''
                    if asked > before then
                        raw = answers[1] and answers[1].answer or 'none'
                        xi.adventurers.ai.tickedAt = nil
                        xi.adventurers.ai.tick()
                    end

                    local said = {}
                    for _, line in ipairs(mind.lines) do
                        table.insert(said, line.text)
                    end

                    local talked = mind.notes.talked
                    table.insert(out, table.concat({ talk.id, number, who.name, asked > before and 'ai' or 'written', raw, talked and talked.kept and tostring(talked.kept.id) or '', text, table.concat(said, ' ') }, '\t'))
                    mind.lines = {}
                    xi.test.world:skipTime(6)
                    xi.test.world:tick()
                    player.packets:clear()
                end

                writeFile(string.format('%s/%s.said', folder, talk.id), table.concat(out, '\n') .. '\n')
            end)
        end
    end
end)
