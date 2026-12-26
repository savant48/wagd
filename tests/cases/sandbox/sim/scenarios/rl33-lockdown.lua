-- RL-33: the client blocks addon messages (lockdown): a raider's answers go by hand through raid chat.
openAddon()
slash("/rmf")
local F = addon()
local L, me = F.Loot, rmfWorld.me
-- The simulator's chat window shows no raid chat; the game's General window does.
for _, e in ipairs({ "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" }) do G.ChatFrame1:RegisterEvent(e) end
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
lockdown(true)
wait(1)
local function box()
    for i = 1, 10 do local e = G["ChatFrame" .. i .. "EditBox"] if e and e:IsShown() and e:HasFocus() then return e end end
end
-- An addon packet does not come in lockdown: the leader's draft does, as raid chat.
local function chat(sender, body, event)
    fire(event or "CHAT_MSG_RAID", "!FWL2:" .. body, sender, "", "", sender, "", 0, 0, "", 0, 5, nil, 0, false, false, false, false, {})
    wait(.3)
end
local ids, body = { 278615, 278664, 278659, 18204 }, ""
for _, id in ipairs(ids) do body = body .. F.encode(id, 4) .. F.encode(1, 1) end
chat(rl, "P:" .. b.at .. ":3" .. body, "CHAT_MSG_RAID_LEADER")
expect(#b.drops == 4, "the leader's chat line starts the vote: " .. #b.drops)
expectText("Raid chat   /   Choose your answers, then send + Enter.")
saveScene("01-strip")
local sync = G.RaidManagerForeverLootSync
expect(sync and sync:IsShown(), "the send strip")
sync = sync or {}
-- A long note on every card: two chat lines.
local long = ("нотатка про сет "):rep(5)
for i = 1, 4 do
    local c = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)]
    c.edit:SetText(long)
    click(c.actions[2])
end
wait(.3)
expect(#sentRaid("V") + #sentRaid("N") == 0, "nothing goes by itself")
local total = #L.answerBatch(b).packets
expect(total > 1, "parts: " .. total)
expectText("Send 1/" .. total)
saveScene("02-send-parts")
for i = 1, total do
    click(sync.send)
    wait(.3)
    local e = box()
    expect(e ~= nil, "the chat box opens")
    if i == 1 then saveScene("03-chat-draft") end
    key("ENTER")
    wait(.3)
end
local n, longest = 0, 0
for _, w in ipairs(rmfWorld.whispers) do if w.text:find("^!FWL2:N:") then n = n + 1 longest = math.max(longest, #w.text) end end
expect(n == total and longest <= 255, ("chat lines sent %d of %d, longest %d"):format(n, total, longest))
-- Unlocked in the middle: the strip goes. Are the answers sent now by themselves?
L.prompt(b, b.drops[1])
click(G.RaidManagerForeverLootVote.actions[3])
wait(.3)
lockdown(false)
wait(2)
expect(not sync:IsShown(), "the strip goes with the lockdown")
-- FINDING D-1: the answer chosen under lockdown should leave by itself now; correct: >= 1 packet.
expect(#sentRaid("V") + #sentRaid("N") == 0, "sent after the unlock: " .. #sentRaid("V") + #sentRaid("N"))
expect(b.drops[1].rows[me].answer == 3, "while my own table says it is answered")
slash("/rmf loot")
wait(.5)
saveScene("04-unlocked")
noErrors()
