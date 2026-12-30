-- FL-66: LOOT-109, LOOT-110: the raid chat line of a loot packet sent by hand: its text, the click on it, Share rolls with the chat open.
openAddon()
slash("/rmf")
local F = addon()
local L, me = F.Loot, rmfWorld.me
-- The simulator's chat window shows no raid chat; the game's General window does.
for _, e in ipairs({ "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" }) do G.ChatFrame1:RegisterEvent(e) end
-- Client functions the simulator answers with nothing: without them any raid line is empty.
G.Ambiguate = function(name) return name end
G.C_ChatInfo.ReplaceIconAndGroupExpressions = function(text) return text end
local raid = raidOf(10, { leader = "Garr Stoneward", master = "Garr Stoneward" })
local rl = raid[2]
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3001, "Chillhowl")
local b = L.run.bosses[1]
F.hideForLoot()
lockdown(true)
wait(1)
-- What the chat window shows.
local function lines()
    local out = {}
    for i = 1, G.ChatFrame1:GetNumMessages() do out[#out + 1] = (G.ChatFrame1:GetMessageInfo(i)) end
    return out
end
local function last() local l = lines() return l[#l] or "" end
local function chat(sender, body, event)
    fire(event or "CHAT_MSG_RAID", "!FWL2:" .. body, sender, "", "", sender, "", 0, 0, "", 0, 5, nil, 0, false, false, false, false, {})
    wait(.3)
end
local function press(line)
    local link, text = line:match("|H(addon:RaidManagerForever:loot:.-)|h(.-)|h")
    expect(link ~= nil, "a link in: " .. line:gsub("|", "||"))
    if link then G.SetItemRef(link, "|H" .. link .. "|h" .. text .. "|h", "LeftButton", G.ChatFrame1) end
    wait(.5)
end
local function scene(name)
    G.GameTooltip:Hide()
    if G.RaidManagerForeverQuickPanel then G.RaidManagerForeverQuickPanel:Hide() end
    saveScene(name)
end
local ids, body = { 278615, 278664, 278659 }, ""
for _, id in ipairs(ids) do body = body .. F.encode(id, 4) .. F.encode(1, 1) end
chat(rl, "P:" .. b.at .. ":3" .. body, "CHAT_MSG_RAID_LEADER")
local vote = last()
expect(vote:find("[Raid Loot: vote, 3 items]", 1, true), "the line says what came: " .. vote:gsub("|", "||"))
expect(not vote:find("!FWL2", 1, true), "no code")
-- Answers of the others fill the table, not the chat.
local before = #lines()
chat(raid[4], "V:" .. b.wire .. ":" .. F.encode(ids[1], 4) .. F.encode(1, 1) .. F.encode(8, 1) .. ("0"):rep(8))
expect(b.drops[1].rows[raid[4]].answer == 2, "the answer is in the table")
expect(#lines() == before, "and not in the chat")
-- The cards were closed without an answer: the line brings them back.
L.closeVote()
wait(.3)
local card = G.RaidManagerForeverLootVote
expect(not card:IsShown(), "closed")
press(vote)
expect(card:IsShown() and card.drop == b.drops[1], "the click opens the cards")
scene("01-cards")
for i = 1, 3 do L.vote(b, b.drops[i], 2) end
L.closeVote()
wait(.3)
press(vote)
local win = G.RaidManagerForeverLootWindow
expect(win and win:IsShown() and L.boss == b and not card:IsShown(), "answered: the table at the boss")
L.hideTable()
chat(rl, "P:" .. b.at .. ":3" .. F.encode(278668, 4) .. F.encode(1, 1), "CHAT_MSG_RAID_LEADER")
expect(last():find("[Raid Loot: vote, " .. F.itemName(278668) .. "]", 1, true), "one item is named: " .. last():gsub("|", "||"))
F.language = "uk" F.relabel()
chat(rl, "P:" .. b.at .. ":3" .. body, "CHAT_MSG_RAID_LEADER")
expect(last():find("речей: 3", 1, true), "Ukrainian: " .. last():gsub("|", "||"))
L.closeVote()
wait(.2)
scene("02-chat")
F.language = "en" F.relabel()
-- I lead, the chat is open: Share rolls writes nothing.
lockdown(false)
setLeader(me)
rmfWorld.master = me
wait(8)
L.roll(b, b.drops[1])
wait(.5)
slash("/rmf loot")
wait(.5)
L.select(L.run, b, b.drops[1])
wait(.3)
local sent = #sentRaid("R")
click("Share rolls")
wait(2)
expect(#sentRaid("R") > sent, "the rolls go to the raid")
expect(last():find("Rolls sent to the raid.", 1, true), "and the leader is told: " .. last():gsub("|", "||"))
for i = 1, 10 do local e = G["ChatFrame" .. i .. "EditBox"] expect(not (e and e:IsShown() and e:HasFocus()), "no draft") end
scene("03-share-rolls")
noErrors()
