-- RL-40: how much a raid's loot weighs: the real CBOR + deflate + base64 of C_EncodingUtil, in 230-byte parts.
openAddon()
raidOf(10)
slash("/rmf")
local F = addon()
local GG = F.guild
local E = G.C_EncodingUtil
math.randomseed(7)
local classes = { "WARRIOR", "MAGE", "PRIEST", "ROGUE", "HUNTER", "WARLOCK", "DRUID", "PALADIN", "SHAMAN" }
local first = { "Garr", "Iris", "Luna", "Nyx", "Orin", "Rook", "Sera", "Thorn" }
local last = { "Stoneward", "Vale", "Duskveil", "Brightshield", "Blackwell" }
local notes = { "Закриваю сет", "Replacing a blue item", "Беру тільки якщо нікому не треба, це на другий спек", "BiS до кінця фази" }
local all = {}
for _, r in ipairs(F.raids) do for _, b in ipairs(r.bosses) do for _, id in ipairs(b.items) do all[#all + 1] = id end end end
local function run(bosses, drops, players)
    local names = {}
    for i = 1, players do names[i] = first[(i - 1) % 8 + 1] .. " " .. last[math.floor((i - 1) / 8) + 1] end
    local at = G.GetServerTime() - 9000
    local out = { started = at, raid = "Barrow Deeps", lockID = "0-1234567", bosses = {} }
    for b = 1, bosses do
        at = at + 600 + math.random(200)
        local boss = { id = 3000 + b, name = F.raids[1].bosses[(b - 1) % 9 + 1].name, at = at, wire = at, closed = at + 300, distributed = true, guildKey = GG.key, players = {}, drops = {} }
        for i, n in ipairs(names) do boss.players[n] = classes[i % 9 + 1] end
        for d = 1, drops do
            local drop = { id = all[math.random(#all)], copy = 1, index = d, at = at + 5, started = at + 10, rules = 3, rows = {}, log = {}, rolled = at + 100, roller = names[1], awarded = at + 120 }
            for i, n in ipairs(names) do
                local auto = math.random() < .4 or nil
                local answer = auto and 4 or math.random(4)
                local p = answer == 1 and math.random(3) or nil
                local gear = { all[math.random(#all)], math.random() < .2 and all[math.random(#all)] or 0 }
                local note = not auto and math.random() < .15 and notes[math.random(4)] or nil
                drop.rows[n] = { name = n, class = classes[i % 9 + 1], slot = "chest", auto = auto, answer = answer, p = p, gear = gear, note = note, reported = true, updated = at + 10 + math.random(60), roll = math.random(100) }
                drop.log[#drop.log + 1] = { at = at + 10 + math.random(60), player = n, answer = answer, auto = auto, p = p, gear = gear, note = note }
            end
            drop.winner = names[math.random(players)]
            drop.log[#drop.log + 1] = { at = at + 120, winner = drop.winner }
            boss.drops[d] = drop
        end
        out.bosses[b] = boss
    end
    return out
end
local function parts(packet)
    local cbor = E.SerializeCBOR(packet)
    local text = E.EncodeBase64(E.CompressString(cbor))
    return math.ceil(#text / 230), #cbor, #text
end
local report = {}
local size = {}
for _, c in ipairs({ { 9, 3, 10 }, { 13, 4, 20 }, { 1, 4, 40 }, { 10, 4, 40 } }) do
    local b, d, p = c[1], c[2], c[3]
    local r = run(b, d, p)
    local function packet(v) return { c = "EVENT_RAID_ID_UPD", d = "EVENTS", k = "l:Test Hero:e1", v = { event = "Test Hero:e1", ts = r.started, run = v, by = "Test Hero", rev = 1798000000000 } } end
    local n, cbor, text = parts(packet(r))
    local f = parts({ c = "LOOT_FINAL", run = r })
    local slim = GG.copy(r)
    for _, x in ipairs(slim.bosses) do for _, y in ipairs(x.drops) do y.log = nil end end
    local s = parts(packet(slim))
    local tiny = GG.copy(slim)
    for _, x in ipairs(tiny.bosses) do for _, y in ipairs(x.drops) do for _, z in pairs(y.rows) do z.updated, z.reported, z.gear, z.slot, z.class, z.name = nil end end end
    local t = parts(packet(tiny))
    local one = { started = r.started, raid = r.raid, lockID = r.lockID, bosses = { r.bosses[b] } }
    local only = parts(packet(one))
    -- The record is sent again after every boss.
    local total = 0
    for i = 1, b do
        local part = { started = r.started, raid = r.raid, lockID = r.lockID, bosses = {} }
        for k = 1, i do part.bosses[k] = r.bosses[k] end
        total = total + (parts(packet(part)))
    end
    size[b .. "x" .. d .. "x" .. p] = n
    report[#report + 1] = ("%dx%dx%d cbor=%d base64=%d parts=%d sec5=%.0f sec3=%.0f final=%d total=%d nolog=%d slim=%d lastboss=%d"):format(b, d, p, cbor, text, n, math.max(0, n - 9) / 5, math.max(0, n - 9) / 3, f, total, s, t, only)
end
rmfWorld.sizes = report
-- The real pump: how long LOOT_FINAL of the 9 x 3 x 10 raid takes.
local r = run(9, 3, 10)
-- The same raid over the real pump, one boss after another, with the record's own deltas.
local ev = raidEvent("Barrow Deeps", { invites = { rmfWorld.me } })
local function sent() local n = 0 for _, m in ipairs(rmfWorld.sent) do if m.prefix == "FGH1" then n = n + 1 end end return n end
local function growth(b, d, p)
    local whole = run(b, d, p)
    wait(5)
    local from, last = sent(), 0
    for i = 1, b do
        local part = { started = whole.started, raid = whole.raid, lockID = whole.lockID, bosses = {} }
        for k = 1, i do part.bosses[k] = whole.bosses[k] end
        local was = sent()
        GG.put("EVENTS", "l:" .. ev, { event = ev, ts = GG.db.EVENTS[ev].startTs, run = part }, "EVENT_RAID_ID_UPD")
        wait(60)
        last = sent() - was
    end
    return ("%dx%dx%d over the pump: %d parts in all, the last boss %d"):format(b, d, p, sent() - from, last)
end
report[#report + 1] = growth(9, 3, 10)
report[#report + 1] = growth(10, 4, 40)
local before, t0 = #rmfWorld.sent, G.GetTime()
GG.forward(r)
local want = parts({ c = "LOOT_FINAL", run = r })
local waited = 0
while #rmfWorld.sent - before < want and waited < 400 do wait(1) waited = waited + 1 end
report[#report + 1] = ("pump: %d parts in %.0f s"):format(want, G.GetTime() - t0)
-- A server that lets through 10 at once and then one a second (result 3 = throttled), as other WoW clients do.
local real = G.C_ChatInfo.SendAddonMessage
local allow, seen, out = 10, G.GetTime(), {}
G.C_ChatInfo.SendAddonMessage = function(prefix, text, channel, target)
    local t = G.GetTime()
    allow, seen = math.min(10, allow + (t - seen)), t
    if allow < 1 then return 3 end
    allow = allow - 1
    out[#out + 1] = { t = t, text = text }
    return real(prefix, text, channel, target)
end
wait(15)
local big = run(10, 4, 40)
out = {}
GG.forward(big)
local need = parts({ c = "LOOT_FINAL", run = big })
for _ = 1, 100 do if #out >= need then break end wait(10) end
G.C_ChatInfo.SendAddonMessage = real
local took = out[#out].t - out[1].t
report[#report + 1] = ("throttled to 1/s: %d of %d parts in %.0f s"):format(#out, need, took)
-- The same parts in the same rhythm come to me from a guild member: is the packet put together?
local got = false
local mine = GG.delegate
GG.delegate = function() got = true end
for _, m in ipairs(out) do GG.receive(m.text, "GUILD", "Garr Stoneward") end
report[#report + 1] = "all parts at once are read: " .. tostring(got)
expect(got, "all parts at once are read")
got = false
for k, m in ipairs(out) do
    if k > 1 and m.t > out[k - 1].t then wait(m.t - out[k - 1].t) end
    GG.receive(m.text:gsub("^1~%d+~", "1~999~"), "GUILD", "Garr Stoneward")
end
report[#report + 1] = "in the real rhythm: " .. tostring(got)
GG.delegate = mine
rmfWorld.sizes = report
-- The sizes stay far under the hard limit of 1024 parts, at the addon's own pace also under 120 s.
expect(size["9x3x10"] < 60 and size["13x4x20"] < 180 and size["1x4x40"] < 40 and size["10x4x40"] < 280, table.concat(report, "\n"))
-- FINDING D-6: correct: read as well when the server lets one part a second through.
expect(took > 120 and not got, "took " .. took .. ", read " .. tostring(got))
noErrors()
