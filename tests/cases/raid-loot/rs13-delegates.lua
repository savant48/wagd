-- A leader without a role: how many officers write the same history down, and boss-name progress.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, X = "Lena Leaderson", "Petro Raiderchuk"
local officers = { "Andrii Officerko", "Bohdan Officerko", "Danylo Officerko", "Hryhorii Officerko" }
local function night(size)
    local people, raid = { { L, 2 }, { X, 2 } }, { L, X }
    for _, n in ipairs(officers) do people[#people + 1] = { n, 1 } raid[#raid + 1] = n end
    local w = E.world({ people = people })
    w.ev = S.eventBy(w[officers[2]], "Night", { invites = raid })
    S.raid(raid, L) S.enter(BD)
    -- size: characters of an encoded history or LOOT_FINAL.
    S.pad = function(p) return (p.c == "LOOT_FINAL" or p.k and p.k:sub(1, 2) == "l:") and size or 0 end
    local from = #S.log + 1
    E.boss(w[L], 1, "Chillhowl", 4711, X)
    S.tick(150)
    local writers, parts, finish = {}, 0, 0
    for i = from, #S.log do
        local m = S.log[i]
        if m.tag == "FGH1" then parts = parts + 1 finish = m.at if m.from ~= L then writers[m.from] = (writers[m.from] or 0) + 1 end end
    end
    S.pad = nil
    local n, t = 0, {} for k, v in pairs(writers) do if v > 1 or size == 0 then n = n + 1 end t[#t + 1] = k .. "=" .. v end
    table.sort(t)
    return n, parts, table.concat(t, ", "), E.seen(w, w.ev)
end
local n, parts, who, run = night(0)
S.check("RS13-1", run and n == 1, "4 офіцери в рейді, короткий запис: пише один → " .. who)
n, parts, who, run = night(12000)
S.check("RS13-2", run and n == 1, "4 офіцери, запис рейду на 40 людей (~12 КБ): пише один → " .. who .. "; пакетів " .. parts)
