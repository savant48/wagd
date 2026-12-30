-- FL-58: when a mage or a warlock is asked to take orders, and a late "Trade complete.". MF-14, MF-15, SUM-09.
openAddon("Settings")
local F = addon()
local me, lyra, anna = F.name, "Lyra Dawnwhisper", "Anna Stormvale"
local W = rmfWorld
W.members[#W.members + 1] = { name = anna, rank = 3, rankName = "Raider", class = "PRIEST", online = true, level = 60 }
local function class(name, value) for _, m in ipairs(W.members) do if m.name == name then m.class = value end end end
local sim = require("sim")
local settings = F.guild.settings
-- The game's own toast has no config in the simulator and fails on GROUP_LEFT.
if G.QuickJoinToastButton then G.QuickJoinToastButton:UnregisterAllEvents() end
local function page()
    F.hub.draw()
    wait(.5)
    F.hub.body.scrolls.settings:scrollTo(560)
    wait(.5)
end
local function pick(from, to, scene)
    page()
    click(from)
    F.hub.body.scrolls.settings:scrollTo(560)
    wait(.5)
    draw()
    if scene then saveScene(scene) end
    click(to)
    wait(.5)
end
local function regroup()
    W.raid = nil
    sim.fireEvent("GROUP_LEFT")
    sim.fireEvent("GROUP_ROSTER_UPDATE")
    wait(2)
    formRaid({ me, lyra, anna }, true)
    wait(2)
end
local function shown(name) return G[name] and G[name]:IsShown() and true or false end

-- The warlock: three choices, in Ukrainian.
class(me, "WARLOCK")
F.hub.setLanguage("uk")
wait(.5)
pick("У кожному рейді", "Лише в рейді з гільдійцями", "warlock-list-uk")
expect(settings.summonWhen == "raidguild", "the choice is saved")
page()
draw()
saveScene("warlock-uk")
F.hub.setLanguage("en")
wait(.5)
-- The mage: five choices, the first is how it always was.
class(me, "MAGE")
pick("In any group", "Never", "mage-list")
expect(settings.waterWhen == "never", "Never is saved")
page()
draw()
saveScene("mage-never")
slash("/rmf")
regroup()
expect(not shown("RaidManagerForeverFoodAsk"), "Never: the mage is not asked")
slash("/rmf water")
wait(1)
expect(shown("RaidManagerForeverFoodAsk"), "by hand the mage is asked")
click("No")
wait(1)
settings.waterWhen = "raidguild"
regroup()
expect(shown("RaidManagerForeverFoodAsk"), "a raid with guildmates: asked")
click("Yes")
wait(1)

-- The trade outside: the window closes, the game's message comes three seconds later.
G.CheckInteractDistance = function() return true end
G.InitiateTrade = function() end
local unitName = G.UnitName
G.UnitName = function(unit) if unit == "NPC" then return "Lyra", "Dawnwhisper" end return unitName(unit) end
local t = G.GetServerTime()
sim.fireEvent("CHAT_MSG_ADDON", "RMFEat", "R:" .. (t - 30) .. ":1:0", "RAID", lyra, "")
sim.fireEvent("CHAT_MSG_ADDON", "RMFEat", "R:" .. (t - 10) .. ":1:0", "RAID", anna, "")
wait(2)
expect(F.food.waiting() == 2, "two wait")
local link, info = G.GetTradePlayerItemLink, G.GetTradePlayerItemInfo
G.GetTradePlayerItemLink = function(i) return i == 1 and "|cffffffff|Hitem:8079::::::::60:::::|h[Water]|h|r" or nil end
G.GetTradePlayerItemInfo = function(i) if i == 1 then return "Water", 1, 20, 1, nil, false, false, 8079 end return nil, nil, 0, nil, nil, nil, nil, 0 end
sim.fireEvent("TRADE_SHOW")
wait(1)
sim.fireEvent("TRADE_ACCEPT_UPDATE", 1, 1)
sim.fireEvent("TRADE_CLOSED")
wait(3)
expect(F.food.waiting() == 2, "nothing is known yet")
sim.fireEvent("UI_INFO_MESSAGE", 1, G.ERR_TRADE_COMPLETE)
wait(1)
expect(F.food.waiting() == 1, "the late message counts")
-- The same trade cancelled: the order stays.
G.UnitName = function(unit) if unit == "NPC" then return "Anna", "Stormvale" end return unitName(unit) end
sim.fireEvent("TRADE_SHOW")
wait(1)
sim.fireEvent("TRADE_ACCEPT_UPDATE", 1, 0)
sim.fireEvent("TRADE_CLOSED")
wait(8)
expect(F.food.waiting() == 1, "a cancelled trade takes nothing")
G.UnitName, G.GetTradePlayerItemLink, G.GetTradePlayerItemInfo = unitName, link, info

-- The warlock.
settings.waterWhen = nil
W.raid = nil
sim.fireEvent("GROUP_LEFT")
sim.fireEvent("GROUP_ROSTER_UPDATE")
wait(2)
class(me, "WARLOCK")
regroup()
expect(shown("RaidManagerForeverSummonAsk"), "guildmates in the raid: asked")
settings.summonWhen = "never"
regroup()
expect(not shown("RaidManagerForeverSummonAsk"), "Never: the warlock is not asked")
settings.summonWhen = nil
noErrors()
