-- FL-64: the debug log: Settings, the window, periods, a mark, /reload, a trade that explains itself. LOG-01..LOG-06.
openAddon("Settings")
local F = addon()
local sim = require("sim")
-- The switch and the button are at the bottom of the page.
local function bottom()
    addon().hub.body.scrolls.settings:scrollTo(math.huge)
    wait(.2)
end
bottom()
expectText("Keep a debug log")
expectText("Error Logs (0)")
draw()
saveScene("settings")
slash("/rmf mark Water was given")
expectChat("Marked in the debug log")

-- A mage closes one trade without accepting it, the next one goes through and the game says so late.
local me, lyra = F.name, "Lyra Dawnwhisper"
for _, m in ipairs(rmfWorld.members) do
    if m.name == me then m.class = "MAGE" elseif m.name == lyra then m.class = "PRIEST" end
end
G.ERR_TRADE_COMPLETE = G.ERR_TRADE_COMPLETE or "Trade complete."
formRaid({ me, lyra }, true)
wait(2)
click("Yes")
wait(1)
sim.fireEvent("CHAT_MSG_ADDON", "RMFEat", "R:" .. G.GetServerTime() .. ":2:1", "RAID", lyra, "")
wait(1)
local unitName = G.UnitName
G.UnitName = function(unit)
    if unit == "NPC" then return "Lyra", "Dawnwhisper" end
    return unitName(unit)
end
G.GetTradePlayerItemLink = function(i) return i <= 2 and "item:8079" or nil end
local itemInfo = G.GetTradePlayerItemInfo
G.GetTradePlayerItemInfo = function(i) if i <= 2 then return "Conjured Crystal Water", 132794, 20, 1, nil, false, false, 8079 end return nil, nil, 0, nil, nil, nil, nil, 0 end
sim.fireEvent("TRADE_SHOW")
wait(1)
sim.fireEvent("TRADE_CLOSED")
wait(7)
sim.fireEvent("UI_INFO_MESSAGE", 1, G.ERR_TRADE_COMPLETE)
sim.fireEvent("TRADE_SHOW")
wait(1)
sim.fireEvent("TRADE_ACCEPT_UPDATE", 1, 1)
sim.fireEvent("TRADE_CLOSED")
wait(2)
sim.fireEvent("UI_INFO_MESSAGE", 1, G.ERR_TRADE_COMPLETE)
wait(1)
local text = F.DebugLog.report(15)
for _, part in ipairs({ "MARK  Water was given", "WATER  order  " .. lyra .. "  2w1f", "WATER  in trade  " .. lyra .. "  2w0f",
    "WATER  trade not completed  " .. lyra .. "  never accepted", "WATER  trade complete ignored",
    "WATER  delivered  " .. lyra .. "  2w0f  order found  Trade complete", "GROUP  raid" }) do
    expect(text:find(part, 1, true) ~= nil, "the log has: " .. part)
end
G.GetTradePlayerItemLink = function() end
G.GetTradePlayerItemInfo = itemInfo

click("Stop accepting")
wait(.5)
slash("/rmf log")
wait(1)
expectText("Debug Log")
expectText("Lines: ")
draw()
saveScene("window")
click("15 min")
click("Evening")
wait(.5)
click("Add mark")
wait(.5)
expectText("What went wrong?")
draw()
saveScene("mark")
click("Back")
wait(.5)
F.language = "uk"
F.hub.close()
slash("/rmf log")
wait(1)
expectText("Журнал подій")
draw()
saveScene("window-uk")
F.hub.close()
slash("/rmf settings")
wait(1)
bottom()
saveScene("settings-uk")
F.language = "en"

-- Off: nothing is added. On again, and it survives /reload.
F.hub.close()
slash("/rmf settings")
F.hub.redraw()
wait(.5)
bottom()
click("Keep a debug log")
local n = F.DebugLog.count()
F.log("TEST", "x")
expect(F.DebugLog.count() == n and G.RaidManagerForeverDB.debugLog == false, "off")
-- The simulator drops a second click in a row on one checkbox, so go through the window.
slash("/rmf log")
wait(1)
expectText("The debug log is off in Settings")
click("Done")
wait(.5)
bottom()
click("Keep a debug log")
wait(.5)
expect(G.RaidManagerForeverDB.debugLog == nil, "on again")
noErrors()
reload()
wait(3)
expect(addon().DebugLog.report(60):find("MARK  Water was given", 1, true) ~= nil, "the log survives /reload")
slash("/rmf log")
wait(1)
click("Clear")
wait(.5)
click("Confirm clear")
wait(.5)
expect(addon().DebugLog.count() == 0, "cleared in two clicks")
noErrors()
