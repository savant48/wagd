-- LOOT-109: the raid chat line of a loot packet sent by hand: what it says, and what a click on it does.
-- Chat of each client on its own: filters, the send hook, one shared edit box.
local CB, FL = {}, {}
ChatFrameUtil.AddMessageEventFilter = function(ev, fn) local n = table.concat({ UnitName("player") }, " ") FL[n] = FL[n] or {} FL[n][ev] = fn end
EventRegistry.RegisterCallback = function(_, ev, fn, owner) local n = table.concat({ UnitName("player") }, " ") CB[n] = CB[n] or {} CB[n][ev] = function(...) fn(owner, ...) end end
local function draft(c) local t = ChatFrame1EditBox.pendingText or ChatFrame1EditBox.value or "" ChatFrame1EditBox.pendingText = nil ChatFrame1EditBox:SetText(t) return t end
-- Enter: the client asks the addon, then the raid reads the text. hidden: those whose client hides the text.
local function enter(c, hidden)
    draft(c)
    S.as(c, function() local f = CB[c.name]["ChatFrame.OnEditBoxPreSendText"] f(ChatFrame1EditBox) end)
    local text = ChatFrame1EditBox:GetText() ChatFrame1EditBox:SetText("") ChatFrame1EditBox:Hide()
    if text ~= "" then for _, x in ipairs(S.clients) do if x.group == c.group and not (hidden and hidden[x.name]) then S.as(x, FL[x.name].CHAT_MSG_RAID, nil, "CHAT_MSG_RAID", text, c.name) end end end
    return text
end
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
fresh()
kill("Chillhowl", { X, Y, Z })

local function lock(on) for _, x in ipairs({ a, b, c, d, e }) do x.locked = on S.event(x, "ADDON_RESTRICTION_STATE_CHANGED") end end
local all = {} for _, n in ipairs(N) do all[n] = true end
-- One raid line in several chat windows of a client. Returns the line as shown, or nil if hidden.
local function read(x, text, from, windows)
    local line
    for i = 1, windows or 1 do
        local hide, out = S.as(x, FL[x.name].CHAT_MSG_RAID, nil, "CHAT_MSG_RAID", text, from)
        line = not hide and (out or text) or nil
    end
    return line
end
local function shown(line) return line and line:match("|h(%[.-%])|h") end
local function press(x, line) S.as(x, CB[x.name].SetItemRef, line:match("|H(.-)|h")) S.tick(.5) end
local function said(x)
    local list = {}
    x.F.say = function(t) list[#list + 1] = t end
    return list
end
local toldA, toldB, toldC = said(a), said(b), said(c)
local function cards(x, fn)
    local got, old = {}, x.F.Loot.present
    x.F.Loot.present = function(boss, drops) got[#got + 1] = { boss = boss, n = #drops } return old(boss, drops) end
    fn()
    x.F.Loot.present = old
    return got
end
lock(true)
S.start(a) S.tick(.5)
local vote = enter(a, all)
local line
local got = cards(b, function() line = read(b, vote, N[1], 3) end)
S.check("RS42-1", shown(line) == "[Raid Loot: vote, 3 items]", "the line says what came: " .. tostring(shown(line)))
S.check("RS42-2", #got == 1 and #S.boss(b).drops == 3, "three chat windows, one set of cards")
S.check("RS42-3", shown(read(a, vote, N[1])) == "[Raid Loot: vote, 3 items]", "the sender has the same line")
S.vote(b, 1, 2)
got = cards(b, function() press(b, line) end)
S.check("RS42-4", #got == 1 and got[1].n == 2, "a click opens the cards without an answer: " .. (got[1] and got[1].n or 0))
S.vote(b, 2, 3) S.vote(b, 3, 4)
got = cards(b, function() press(b, line) end)
S.check("RS42-5", #got == 0 and S.as(b, b.F.Loot.visible) and b.F.Loot.boss == S.boss(b), "everything answered: the table at that boss")
S.as(b, b.F.Loot.sendVotes, S.boss(b), true)
local votes = enter(b, all)
S.check("RS42-6", read(a, votes, N[2], 3) == nil and S.boss(a).drops[1].rows[N[2]].answer == 2 and #S.boss(a).drops[1].log == 1, "answers of another are taken once and not shown")
S.check("RS42-7", shown(read(b, votes, N[2])) == "[Raid Loot: my answers]", "my own answers are shown")
S.check("RS42-8", shown(read(a, "!FWL2:Z:1:future", N[2])) == "[Raid Loot]", "an unknown packet has a plain line")
-- the roll, chat shut: by hand as before
S.roll(a, 1) S.tick(.5)
S.as(a, a.F.Loot.sendRoll, S.boss(a), S.boss(a).drops[1], true)
local rolls = enter(a, all)
line = read(b, rolls, N[1])
S.check("RS42-9", rolls:sub(1, 8) == "!FWL2:R:" and shown(line) == "[Raid Loot: rolls, " .. b.F.itemName(S.boss(a).drops[1].id) .. "]", "rolls name the item: " .. tostring(shown(line)))
S.as(b, b.F.Loot.select, S.boss(b) and b.F.Loot.run, S.boss(b), S.boss(b).drops[3])
press(b, line)
S.check("RS42-10", b.F.Loot.drop and b.F.Loot.drop.id == S.boss(a).drops[1].id and b.F.Loot.drop.rolled, "a click on them turns the table to the item")
-- chat open: no line at all
lock(false) S.tick(30)
local from, box = count("R"), ChatFrame1EditBox:GetText()
ChatFrame1EditBox.pendingText = nil
S.as(a, a.F.Loot.sendRoll, S.boss(a), S.boss(a).drops[1], true) S.tick(1)
S.check("RS42-11", count("R") > from and not ChatFrame1EditBox.pendingText and ChatFrame1EditBox:GetText() == box and toldA[#toldA] == "Rolls sent to the raid.", "Share rolls with the chat open goes silently")
-- one item, a fight, a client that never got the vote, no raid
kill("Khalith the Dreadspinner", { 279496 })
local old = vote
S.start(a) S.tick(1)
local one = "!FWL2:P:" .. S.boss(a).wire .. ":3" .. a.F.encode(279496, 4) .. a.F.encode(1, 1)
line = read(b, one, N[1])
S.check("RS42-12", shown(line) == "[Raid Loot: vote, " .. b.F.itemName(279496) .. "]", "one item is named: " .. tostring(shown(line)))
local real = InCombatLockdown
InCombatLockdown = function() return true end
local function card(hide)
    for _, f in ipairs(S.frames) do
        if f.actions and f.drop and f.drop == S.boss(b).drops[1] and f:IsShown() then
            if hide then S.as(b, function() f:Hide() end) end
            return true
        end
    end
    return false
end
local closed = card(true) and not card()
press(b, line) S.tick(1)
InCombatLockdown = real
S.check("RS42-13", closed and card(), "in a fight the click opens the closed card again")
press(b, read(b, old, N[1]))
S.check("RS42-14", b.F.Loot.boss and b.F.Loot.boss.name == "Chillhowl", "an old line opens its own boss")
-- The first opening in a fight is built in parts: the boss of the line must not be lost meanwhile.
local first = d.F.Loot.run.bosses[1]
S.as(d, d.F.Loot.vote, first, first.drops[2], 4) S.as(d, d.F.Loot.vote, first, first.drops[3], 4)
local early = S.as(d, d.F.Loot.visible)
InCombatLockdown = function() return true end
press(d, read(d, old, N[1])) S.tick(10)
InCombatLockdown = real
S.check("RS42-18", not early and S.as(d, d.F.Loot.visible) and d.F.Loot.boss == first, "the first opening in a fight ends at the boss of the line")
press(c, (line:gsub("loot:%d+", "loot:1700000000")))
S.check("RS42-15", toldC[#toldC] == "This loot is not from the current raid. Past raids are in the calendar.", "a vote this client does not have")
S.leave(g, N[3]) S.tick(1)
press(c, line)
S.check("RS42-16", tostring(toldC[#toldC]):find("only in a raid", 1, true), "outside a raid the click explains why")
S.check("RS42-17", (function() S.as(b, CB[b.name].SetItemRef, "addon:RaidManagerForever:" .. N[1]) return true end)(), "a wishlist link still goes its own way")
-- The next evening of the same lockout.
S.exit() for _, n in ipairs({ N[5], N[4], N[2], N[1] }) do S.leave(g, n) end
S.now = S.now + 20 * 3600
fresh()
press(b, line)
S.check("RS42-19", toldB[#toldB] == "This loot is not from the current raid. Past raids are in the calendar." and not S.as(b, b.F.Loot.visible), "a line of an earlier evening points to the calendar")
