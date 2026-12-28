-- FL-39: /reload in a fight and a click on the minimap button at once: the window is
-- built a part per frame and opens by itself, still in the fight. Case HUB-10.
openAddon()
expect(G.RaidManagerForeverWindow ~= nil, "built ahead out of a fight")
reload()
G.InCombatLockdown = function() return true end
fire("PLAYER_REGEN_DISABLED")
local F = addon()
local function open() return G.RaidManagerForeverWindow and G.RaidManagerForeverWindow:IsShown() end
expect(not G.RaidManagerForeverWindow, "not built yet after /reload")
local button = G.RaidManagerForeverMinimapButton
click(button)
click(button)
expect(not open(), "the click itself does not build the window")
wait(3)
expect(open(), "opened by itself, still in the fight")
saveScene("01-opened-in-fight")
noErrors()
nav("Settings")
wait(1)
nav("Raids & Wishlist")
wait(1)
saveScene("02-raids-in-fight")
noErrors()
