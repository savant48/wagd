-- FL-36: a guild of 600 shown with "Show players without the addon". Only the cards in view are drawn,
-- while scrolling and on every redraw; the last card is reachable and its button works. ROS-14.
local sim = require("sim")
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
for i = #rmfWorld.members + 1, 600 do
    rmfWorld.members[i] = { name = ("Member%04d Surname"):format(i), rank = 3, rankName = "Raider",
        class = "MAGE", online = false, level = 60 }
end
sim.fireEvent("GUILD_ROSTER_UPDATE")
wait(2)
openAddon("Rosters & Members")
record("Lyra Dawnwhisper", "ROSTERS", "long1", { owner = "Test Hero", core = { "Test Hero" }, bench = {}, size = 10,
    name = "Long list" }, "ROSTER_UPD")
wait(1)
click("Show players without the addon")
wait(2)

local list = H.body.scrolls.guild
-- Every card, its badges and role boxes are boxes of the list.
local function drawn()
    local n = 0
    for _, box in ipairs(list.pool.box) do if box:IsShown() then n = n + 1 end end
    return n
end
local skins = 0
local skin = F.ThemeManager.skin
F.ThemeManager.skin = function(...) skins = skins + 1 return skin(...) end

expect(list.limit > 30000, "600 cards make a long list, got " .. list.limit)
expect(drawn() < 80, "only the cards in view are drawn, boxes: " .. drawn())
skins = 0
H.redraw()
expect(skins < 200, "a redraw does not style a card per member: " .. skins)

local wheel = list.viewport:GetScript("OnMouseWheel")
skins = 0
for _ = 1, 40 do
    wheel(list.viewport, -1)
    wait(.05)
end
expect(list.offset == 40 * 52, "the wheel moved the list, offset " .. list.offset)
-- 40 steps cross about 36 cards; drawing all 600 again on any step would be thousands.
expect(skins < 800, "scrolling styles only the cards that come into view: " .. skins)
expect(drawn() < 80, "boxes after scrolling: " .. drawn())

local function card(name)
    for _, l in ipairs(list.pool.label) do
        if l:IsShown() and (l:GetText() or ""):find(name, 1, true) then return l end
    end
end
list:scrollTo(list.limit)
wait(.3)
expect(card("Member0600"), "the last member is drawn at the end")
saveScene("end")
list:scrollTo(math.floor(list.limit / 2))
wait(.3)
expect(card("Member03"), "the middle of the list is drawn")
list:scrollTo(list.limit)
wait(.3)

-- A button on a card that was drawn by scrolling works.
local bench
for _, b in ipairs(list.pool.button) do
    if b:IsShown() and b.label:GetText() == "+ Bench" and (not bench or b:GetTop() < bench:GetTop()) then bench = b end
end
expect(bench, "a + Bench button at the end of the list")
click(bench)
wait(1)
expect(#GF.db.ROSTERS.long1.bench == 1 and GF.db.ROSTERS.long1.bench[1] == "Member0600 Surname", "the last member went to the bench")
F.ThemeManager.skin = skin
noErrors()
