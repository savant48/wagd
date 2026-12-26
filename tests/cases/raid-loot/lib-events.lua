-- Helpers of rs10-rs19: a fresh guild for every case. Loaded with dofile.
local S = STAND
local E = {}
GM = "Zoya Grandmaster" -- online with the addon, never in the raid: she shows what the guild sees
BD = "Barrow Deeps"

-- people = { {name, rank, class, addon=false?, role=?} }, raid = { names }, teams = true for ranks "Team A" (3) and "Team B" (4).
function E.world(o)
    for _, c in ipairs(S.clients) do c.gone = true end
    S.clients, S.byName, S.guild, S.drop = {}, {}, {}, nil
    S.member(GM, 0)
    for _, p in ipairs(o.people) do if not p.stranger then S.member(p[1], p[2], p[3]) end end
    local w = { gm = S.client(GM, "MAGE") }
    for _, p in ipairs(o.people) do if p.addon ~= false then w[p[1]] = S.client(p[1], p[3] or "MAGE") end end
    S.tick(25)
    for _, p in ipairs(o.people) do if p.role then S.role(w.gm, { name = p[1] }, p.role) end end
    if o.teams then
        S.as(w.gm, w.gm.F.guild.saveTeams, { ["Team A"] = true, ["Team B"] = true }, {})
        S.tick(5)
        for _, t in ipairs(w.gm.F.guild.teams()) do w[t.name] = t.id end
    end
    return w
end
-- One boss killed and all its loot handed out. raider gets the item.
function E.boss(leader, id, name, lock, winner, items)
    items = items or { 279493 }
    S.kill(id, name, lock)
    if leader then S.open(leader, { unpack(items) }) S.tick(1) end
    for _, item in ipairs(items) do S.loot(winner, item) S.tick(3) end
    S.tick(30)
end
function E.names(run)
    if not run then return "немає історії" end
    local out = {}
    for _, b in ipairs(run.bosses) do out[#out + 1] = b.name .. "(" .. #b.drops .. ")" end
    return run.lockID .. ": " .. table.concat(out, ", ")
end
-- What the guild (the GM outside the raid) sees on the event.
function E.seen(w, ev) return S.history(w.gm, ev), E.names(S.history(w.gm, ev)) end
return E
