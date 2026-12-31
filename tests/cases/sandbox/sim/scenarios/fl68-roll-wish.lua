-- FL-68: my P1-P3 on the game's own Need / Greed / Pass window. LOOT-112.
openAddon("Home")
local F = addon()
local ids = { 278204, 278272, 279503 }
local other
for id in pairs(F.index) do
    if not F.hiddenItem(id) and not F.questHead[id] and id ~= ids[1] and id ~= ids[2] and id ~= ids[3] and (not other or id < other) then other = id end
end
for p, id in ipairs(ids) do F.me.wishlist[id] = { slot = F.slot(id), p = p } end
if F.mainVisible() then F.toggle() end
local rolling = {}
G.GetLootRollItemLink = function(roll) return rolling[roll] and "|cffa335ee|Hitem:" .. rolling[roll] .. "::::::::60:::::|h[x]|h|r" end
G.GetLootRollItemInfo = function(roll)
    if rolling[roll] then return 134400, F.itemName(rolling[roll]), 1, 4, true, true, true, false, 0, 0, 0, 0, false end
end
G.GetLootRollTimeLeft = function() return 40000 end
local pressed = 0
G.RollOnLoot = function() pressed = pressed + 1 end
local function mark(i)
    for _, f in ipairs({ G["GroupLootFrame" .. i]:GetChildren() }) do if f.badge then return f end end
end
local function roll(id, item) rolling[id] = item; G.GroupLootContainer_AddRoll(id, 60000) end

roll(1, ids[1]) roll(2, ids[2]) roll(3, ids[3]) roll(4, other)
roll(5, ids[2]) -- waits: the game has four frames
wait(.5)
for p = 1, 3 do
    local m = mark(p)
    expect(m and m:IsVisible() and m.text:GetText() == "P" .. p, "P" .. p .. " is marked")
    expect(m.rings[1]:IsShown(), "P" .. p .. " has a frame")
end
expect(not mark(4), "an item outside the wishlist has no mark")
saveScene("p1-p2-p3")
-- The mark does not take the clicks of the game's buttons.
click(G.GroupLootFrame1.LootButtonContainer.NeedButton)
expect(pressed == 1, "Need still reaches the game")
fire("CANCEL_LOOT_ROLL", 1)
wait(.5)
expect(G.GroupLootFrame1.rollID == 5 and mark(1).text:GetText() == "P2", "the waiting item takes the frame and its own mark")
-- Already mine.
F.me.got = { [F.owned.track(ids[3])] = 1 }
F.refresh()
wait(.5)
expect(mark(3):IsVisible() and mark(3).owned and not mark(3).rings[1]:IsShown(), "grey sign without a frame")
saveScene("owned")
expect(F.DebugLog.report(15):find("ROLL", 1, true) ~= nil, "the log has the rolls")
