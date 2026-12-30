-- FL-65: the first opening of Raid Loot is cut short by the game (script ran too long) on the sixth row
-- of its drop-down menu, then opened again; the first opening in a fight; Roll bonus and the loot of an event. LOOT-108.
openAddon()
slash("/rmf")
wait(1)
local F = addon()
local L, U = F.Loot, F.ui
local fighting = false
G.InCombatLockdown = function() return fighting end
local raid = raidOf(20, { leader = "Garr Stoneward", master = "Garr Stoneward" })
enterRaid("Barrow Deeps", 2900)
lockout("Barrow Deeps", 2900, 4711)
bossDies(3338, "Old Gloomlurker")
local b = L.run.bosses[1]
startFrom(raid[2], b.at, { 278420 }, 3)
wait(.5)
local function shown(name) return G[name] ~= nil and G[name]:IsShown() end

-- The cut: exactly where the player's window was cut.
local shape = getmetatable(F.ThemeManager.shape(G.CreateFrame("Frame"), "BORDER", 0, true))
local paint = shape.color
local rows, seen, cut = 0, {}, false
shape.color = function(self, ...)
    local up = self.host:GetParent()
    up = up and up:GetParent()
    if self.ring and not cut and up and up.variant == "popup" then
        if not seen[self.host] then seen[self.host] = true rows = rows + 1 end
        if rows == 6 then cut = true error("script ran too long", 0) end
    end
    return paint(self, ...)
end
local caught = {}
local handler = G.geterrorhandler
G.geterrorhandler = function() return function(e) caught[#caught + 1] = tostring(e) end end
slash("/rmf loot")
wait(.5)
shape.color, G.geterrorhandler = paint, handler
expect(cut and #caught == 1, "cut on the sixth row, one error: " .. #caught)
expect(not shown("RaidManagerForeverLootWindow"), "a half built window is not shown")
saveScene("01-cut-nothing-shown")

-- The next click, now in a fight: a part per frame, and the window opens by itself.
fighting = true
slash("/rmf loot")
expect(not shown("RaidManagerForeverLootWindow"), "the click itself does not build it")
wait(3)
local win = G.RaidManagerForeverLootWindow
expect(shown("RaidManagerForeverLootWindow"), "opened by itself, still in the fight")
expect(win.menu and not win.menu:IsShown(), "no empty menu in the corner")
for i = 1, 16 do local k = G["RaidManagerForeverLootVote" .. (i == 1 and "" or i)] if k and k:IsShown() then k:Hide() end end
wait(.3)
saveScene("02-whole-in-fight")
click("Old Gloomlurker")
wait(.3)
expect(win.menu:IsShown(), "the menu opens")
saveScene("03-menu")
click("Old Gloomlurker")
wait(.3)
expect(not win.menu:IsShown(), "and closes")
click(win.close)
wait(.3)
expect(not shown("RaidManagerForeverLootWindow"), "X closes it")
slash("/rmf loot")
wait(.2)
expect(shown("RaidManagerForeverLootWindow"), "the second opening is at once")
click(win.close)

slash("/rmf roll")
wait(3)
expect(shown("RaidManagerForeverBonusWindow"), "Roll bonus opens in the fight too")
saveScene("04-bonus-in-fight")
G.RaidManagerForeverBonusWindow:Hide()

slash("/rmf")
wait(1)
L.openEvent(L.run)
wait(3)
expectText("Old Gloomlurker")
saveScene("05-event-loot-in-fight")
noErrors()
