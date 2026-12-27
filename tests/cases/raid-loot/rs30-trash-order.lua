local N = { "Anna Leaderson", "Boris Raiderenko", "Clara Priestova", "Denis Hunterov", "Elena Roguelyn", "Fedir Mageson" }
local CL = { "MAGE", "WARRIOR", "PRIEST", "HUNTER", "ROGUE", "WARLOCK" }
local X, Y, Z = 279493, 278555, 278666
for i, n in ipairs(N) do S.member(n, i == 1 and 0 or 2, CL[i]) end
local a, b, c, d, e, f = S.client(N[1], CL[1]), S.client(N[2], CL[2]), S.client(N[3], CL[3]), S.client(N[4], CL[4]), S.client(N[5], CL[5])
S.tick(30)
local ev = S.eventBy(a, "Night", { invites = { N[1], N[2], N[3], N[4], N[5] } })
local g
local function fresh(names, leader, master)
    g = S.raid(names or { N[1], N[2], N[3], N[4], N[5] }, leader or N[1], master or N[1])
    S.enter("Barrow Deeps")
end
local bossNo = 3000
local function kill(name, items, who)
    bossNo = bossNo + 1
    S.kill(bossNo, name, 4711)
    if items then S.open(who or a, items) S.tick(1) end
end
local function last(kind) for i = #S.log, 1, -1 do local m = S.log[i] if m.tag == "FWL1" and m.text:sub(3, 3) == kind then return m end end end
local function count(kind, from) local n = 0 for _, m in ipairs(S.log) do if m.tag == "FWL1" and m.text:sub(3, 3) == kind and (not from or m.from == from) then n = n + 1 end end return n end
local function inject(to, from, body, ch) S.event(to, "CHAT_MSG_ADDON", "FWL1", "L:" .. body, ch or "RAID", from) end
-- Trash after a boss, corpses opened late, items of other kinds, late loot. 900001: a leather chest off trash.
fresh()
kill("Chillhowl", { X, Y }) S.start(a) S.tick(1)
S.loot(N[2], X) S.tick(1)
S.open(a, { 900001 }) S.tick(1)
S.check("RS30-1", #S.boss(a).drops == 2, "a leather chest off trash is not added to the boss (drops: " .. #S.boss(a).drops .. ")")
S.loot(N[3], Y) S.tick(4)
S.check("RS30-2", S.history(b, ev) ~= nil, "the boss is finished once its own items are given")
-- raiders: green looted by somebody
S.loot(N[4], 900002) S.tick(1)
local extra = 0 for _, q in ipairs(S.boss(c).drops) do if q.id >= 900000 then extra = extra + 1 end end
S.check("RS30-3", extra == 0, "greens the others loot do not join the boss at the raiders (" .. extra .. ")")
S.start(a) S.tick(1)
-- corpse of A opened after B died
S.kill(4001, "Khalith the Dreadspinner", 4711) S.kill(4002, "Elder Tangleclaw", 4711)
S.open(a, { 279496 }) S.tick(1)
S.check("RS30-4", S.boss(a).name == "Khalith the Dreadspinner" or #S.boss(a).drops == 0, "an item of the first boss is not written to the second (" .. S.boss(a).name .. ")")
-- the previous boss's last item given after the next kill
S.exit() S.tick(1) S.enter("Barrow Deeps")
kill("Well of Sorrow", { 279495, 278661 }) S.start(a) S.tick(1) S.loot(N[2], 279495) S.tick(1)
S.kill(4004, "Amethrax", 4711) S.loot(N[3], 278661) S.tick(4)
local found for _, x in ipairs(S.history(b, ev) and S.history(b, ev).bosses or {}) do if x.name == "Well of Sorrow" then found = x end end
S.check("RS30-5", found and found.drops[2].winner == N[3], "an item given after the next pull is over stays with its boss in the event")
local am = S.boss(a)
S.check("RS30-6", #am.drops == 0, "and does not appear on the new boss (drops " .. #am.drops .. ")")
-- late loot (16 min) with nothing opened
S.tick(1) S.now = S.now + 960 S.loot(N[4], 279494) S.tick(1)
local got for _, q in ipairs(S.boss(a).drops) do if q.id == 279494 then got = true end end
S.check("RS30-7", got, "an item received 16 minutes after the kill is recorded")
-- tracked kinds
local F = a.F
local function t(id, colour) return S.as(a, F.Loot.track, id, "|c" .. (colour or "ffa335ee") .. "|Hitem:" .. id .. "|h[x]|h|r") and true or false end
local old = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id)
    if id == 910001 then return id, "Recipe", "Plans", "INVTYPE_NON_EQUIP_IGNORE", 1, 9, 4 end
    if id == 910002 then return id, "Quest", "Quest", "INVTYPE_NON_EQUIP_IGNORE", 1, 12, 0 end
    if id == 910003 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    if id == 910004 then return id, "Misc", "Mount", "INVTYPE_NON_EQUIP_IGNORE", 1, 15, 5 end
    if id == 910005 then return id, "Armor", "Cloth", "INVTYPE_CHEST", 1, 4, 1 end
    return old(id)
end
print("       tracked: recipe " .. tostring(t(910001)) .. ", quest " .. tostring(t(910002)) .. ", bag " .. tostring(t(910003)) .. ", mount " .. tostring(t(910004)) .. ", any armour " .. tostring(t(910005)) .. ", Onyxia's head " .. tostring(t(18422)))
S.check("RS30-8", t(910001) and t(910003) and t(910004), "epic recipes, bags and mounts outside the catalog can be put to a vote")
S.check("RS30-10", not t(910003, "ff1eff00") and not t(910002), "green bags and epic quest items outside the catalog stay out")
-- Need on a bag and a recipe: open to everybody, without a wishlist priority.
local plain = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id)
    if id == 17966 then return id, "Container", "Bag", "INVTYPE_BAG", 1, 1, 0 end
    if id == 18291 then return id, "Recipe", "Schematic", "INVTYPE_NON_EQUIP_IGNORE", 1, 9, 3 end
    return plain(id)
end
S.tick(1) kill("Elder Tangleclaw", { 17966, 18291 }) S.start(a) S.tick(1)
S.check("RS30-11", S.vote(b, 1, 1) == true and S.vote(c, 2, 1) == true, "Need on a bag and a recipe without a wishlist priority") S.tick(1)
local bag, plan = S.boss(a).drops[1], S.boss(a).drops[2]
S.check("RS30-12", bag.rows[N[2]].answer == 1 and not bag.rows[N[2]].p and plan.rows[N[3]].answer == 1, "and the leader has both answers")
S.roll(a, 1) S.tick(1)
S.check("RS30-13", S.boss(c).drops[1].rolled ~= nil and S.boss(c).drops[1].rows[N[2]].roll ~= nil, "the roll reaches the raid")
C_Item.GetItemInfoInstant = plain
S.check("RS30-9", t(18422), "the head of Onyxia can")
