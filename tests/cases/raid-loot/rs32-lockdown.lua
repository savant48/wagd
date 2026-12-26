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
-- everyone locked (as in an encounter): the leader starts by hand
local function lock(on, list) for _, x in ipairs(list or { a, b, c, d, e }) do x.locked = on S.event(x, "ADDON_RESTRICTION_STATE_CHANGED") end end
lock(true)
S.start(a) S.tick(.5)
S.check("RS32-1", not S.boss(a).drops[1].started and draft(a):find("FWL", 1, true), "locked: Start makes a draft and starts nothing yet")
local t = enter(a) S.tick(1)
S.check("RS32-2", t:sub(1, 8) == "!FWL2:P:" and S.boss(b).drops[1] and S.boss(b).drops[1].started and S.boss(a).drops[1].started, "after Enter everyone who can read the chat has the vote")
S.vote(b, 1, 2) S.vote(b, 2, 2) S.tick(1)
S.check("RS32-3", S.boss(a).drops[1].rows[N[2]].answer == nil, "(a click alone does not send while locked)")
S.as(b, b.F.Loot.sendVotes, S.boss(b), true) t = enter(b) S.tick(1)
S.check("RS32-4", S.boss(a).drops[1].rows[N[2]].answer == 2 and S.boss(e).drops[2].rows[N[2]].answer == 2, "Send answers and Enter bring the answers")
S.vote(c, 1, 2) S.tick(1)
lock(false) S.tick(30)
S.check("RS32-5", S.boss(a).drops[1].rows[N[3]].answer == 2, "an answer clicked while locked leaves by itself once the lock ends")
S.roll(a, 1) S.tick(1)
-- leader free, one raider locked: he misses P
kill("Khalith the Dreadspinner", { 279496, 278664 })
lock(true, { d }) S.start(a) S.vote(b, 1, 2) S.tick(2) S.roll(a, 1) S.tick(1)
lock(false, { d }) S.tick(30)
S.check("RS32-6", S.boss(d).drops[1] and S.boss(d).drops[1].started ~= nil, "a raider locked during Start gets the vote after the lock ends")
-- only the leader is locked
kill("Elder Tangleclaw", { 279497, 278668 }) S.start(a) S.tick(1)
lock(true, { a }) S.vote(b, 1, 2) S.tick(2) lock(false, { a }) S.tick(30)
S.check("RS32-7", S.boss(a).drops[1].rows[N[2]].answer == 2, "answers sent while only the leader was locked arrive later")
-- rolls while locked
kill("Well of Sorrow", { 279495 }) S.start(a) S.tick(1) lock(true)
S.roll(a, 1) S.tick(1) lock(false) S.tick(30)
S.check("RS32-8", S.boss(a).drops[1].rolled ~= nil, "(the leader has rolled)")
S.check("RS32-9", S.boss(b).drops[1].rolled ~= nil, "a roll made while locked reaches raiders by itself after the lock ends")
-- locked and the chat text hidden from addons
kill("Amethrax", { 279494 }) lock(true) S.start(a) S.tick(.5)
local all = {} for _, n in ipairs(N) do all[n] = true end
enter(a, all) S.tick(1) lock(false) S.tick(30)
S.check("RS32-10", S.boss(a).drops[1].started ~= nil and S.boss(b).drops[1] ~= nil, "if the client hides chat text from addons, the vote still reaches raiders later")
-- the leader loses leadership before Enter
kill("Sonya Darkhallow", { 279503 }) lock(true) S.start(a) S.tick(.5) g.master = N[2] S.lead(g, N[2]) t = enter(a)
S.check("RS32-11", t == "" and not S.boss(a).drops[1].started, "leadership lost before Enter cancels the start")
