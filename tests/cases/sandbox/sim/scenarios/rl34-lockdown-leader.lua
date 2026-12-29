-- RL-34: the leader under lockdown: start, rolls and answers by hand; what the drafts say; a foreign draft in the box.
openAddon()
slash("/rmf")
local F = addon()
local L, me = F.Loot, rmfWorld.me
-- The simulator's chat window shows no raid chat; the game's General window does.
for _, e in ipairs({ "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" }) do G.ChatFrame1:RegisterEvent(e) end
local raid = raidOf(10, { master = me })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
openLoot({ 278615, 278664 })
lockdown(true)
wait(1)
click("Loot Table")
wait(.5)
expectText("Confirm with Enter")
local function said(kind)
    local out = {}
    for _, w in ipairs(rmfWorld.whispers) do if w.text:find("^!FWL2:" .. kind) then out[#out + 1] = w end end
    return out
end
click("Start all")
wait(.3)
expect(not b.drops[1].started, "nothing starts before Enter")
saveScene("01-start-draft")
key("ESCAPE")
wait(.3)
expect(not b.drops[1].started and #said("P") == 0, "Escape cancels")
click("Start all")
wait(.3)
key("ENTER")
wait(.5)
expect(b.drops[1].started and b.drops[2].started, "Enter starts")
expect(#said("P") == 1 and said("P")[1].kind == "RAID", "one raid line: " .. #said("P"))
for i = 3, 6 do
    fire("CHAT_MSG_RAID", "!FWL2:V:" .. b.wire .. ":" .. F.encode(278615, 4) .. F.encode(1, 1) .. F.encode((i % 3 + 2) * 4, 1) .. ("0"):rep(8), raid[i], "", "", raid[i], "", 0, 0, "", 0, 5, nil, 0, false, false, false, false, {})
end
wait(.3)
expect(b.drops[1].rows[raid[3]].answer, "answers come by chat")
click("Roll")
wait(.3)
click("Roll now")
wait(.3)
expect(b.drops[1].rolled and #sentRaid("R") == 0, "rolled here, sent nowhere")
expectText("Share rolls")
saveScene("02-share-rolls")
click("Share rolls")
wait(.3)
key("ENTER")
wait(.3)
expect(#said("R") == 1, "the rolls line")
-- Unlocked: rolls of an item rolled in lockdown are not sent by themselves either.
L.select(L.run, b, b.drops[2])
wait(.3)
click("Roll")
wait(.2)
click("Roll now")
wait(.2)
expect(b.drops[2].rolled ~= nil, "the second drop is rolled in lockdown")
lockdown(false)
wait(2)
-- FINDING D-1: correct is one R packet for the second drop now.
expect(#sentRaid("R") == 0, "rolls after the unlock: " .. #sentRaid("R"))
expect(L.leader(b) and L.drop == b.drops[2], "state " .. tostring(L.leader(b)) .. tostring(L.drop and L.drop.index) .. tostring(L.drop and L.drop.rolled))
saveScene("03-after-unlock")
expectText("Share rolls")
noErrors()
