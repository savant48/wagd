-- FL-54: the arrows of the window header: My Character -> Demand -> back, another player's page, the
-- calendar, the roster board, side mouse buttons, a deleted roster, the narrow window. HUB-30..HUB-35.
local sim = require("sim")
openAddon("Raids & Wishlist")
local F = addon()
local H, N = F.hub, F.nav
local function shot(name) hover(G.Minimap) wait(1) draw() saveScene(name) end
local function arrow(way) click(N.buttons[way]) wait(.6) end
local function on(way) return N.buttons[way]:IsEnabled() end
local now = G.GetServerTime()

local wish = F.raids[1].bosses[2].items[1]
for _, boss in ipairs(F.raids[1].bosses) do
    for _, id in ipairs(boss.items) do
        if F.slot(id) == "BACK" then wish = id end
    end
end
expect(F.assign(wish, F.slot(wish), 1), "a wish to look at")
record("Drunk Wolf", "WISHLIST", "Drunk Wolf", { class = "WARRIOR", main = "MDD", updatedAt = now, equip = {}, tier = "000000",
    wishlist = { [wish] = { p = 1, slot = F.slot(wish), at = now } } }, "WISH_UPD")
wait(1)
click("My Character")
wait(.5)
shot("character")

-- Alt+click a wish of mine.
local cell
local function look(frame)
    if frame.id == wish and frame:IsVisible() and frame:GetObjectType() == "Button" then cell = frame end
    for _, child in ipairs({ frame:GetChildren() }) do look(child) end
end
look(H.win)
local alt = G.IsAltKeyDown
G.IsAltKeyDown = function() return true end
click(cell)
G.IsAltKeyDown = alt
wait(.5)
expect(find("Selected item"), "Alt+click opens Demand")
expect(on(-1) and not on(1), "back is on, forward is not")
shot("demand")
hover(N.buttons[-1])
wait(.3)
expect(find("Back: My Character"), "the tooltip names the place")
draw() saveScene("tooltip")
arrow(-1)
expect(find("Export Wish List"), "back on My Character")
expect(on(1), "forward leads to Demand")
shot("back")
arrow(1)
expect(find("Selected item"), "forward to Demand")

-- A player from the list, their item, and back to that player, not to me.
click("Drunk Wolf")
wait(.5)
F.showLoot("Selected item", { wish }, wish)
wait(.5)
arrow(-1)
expect(F.raidPlace.title() == "Drunk Wolf", "back to the other player")

-- The menu is a part of the history; the roster board gives the window back.
nav("Rosters & Members")
record("Lyra Dawnwhisper", "ROSTERS", "nav1", { owner = "Lyra Dawnwhisper", core = { "Test Hero" }, bench = {}, size = 10, name = "Nav ten" }, "ROSTER_UPD")
wait(1)
local w = H.w
click("All 10s")
wait(1)
expect(H.section == H.BOARD, "the board is open")
shot("board")
arrow(-1)
expect(H.section == 2 and H.w == w, "the board goes back to the rosters")
nav("Calendar")

-- The side buttons, over the window and beside it.
hover(H.win)
sim.fireEvent("GLOBAL_MOUSE_DOWN", "Button4")
wait(.5)
expect(H.section == 2, "Button4 over the window goes back")
sim.fireEvent("GLOBAL_MOUSE_DOWN", "Button5")
wait(.5)
expect(H.section == 3, "Button5 goes forward")
hover(G.Minimap)
sim.fireEvent("GLOBAL_MOUSE_DOWN", "Button4")
wait(.5)
expect(H.section == 3, "outside the window the button is not ours")

-- A roster opened on purpose and then deleted is passed over.
nav("Home")
F.guild.openRoster("nav1")
wait(.5)
nav("Usury")
F.guild.db.ROSTERS.nav1 = nil
F.guild.refresh()
wait(1)
arrow(-1)
expect(H.section == 9, "the deleted roster is skipped, section " .. H.section)
shot("home")

nav("Settings")
expect(find("Mouse side buttons: back / forward"), "the switch is in Settings")
shot("settings")
-- The narrowest window, big text, a long guild name.
H.title = function() return "Knights of the Silver Hand" end
H.w, H.h = 980, 500
F.ThemeManager.setTextSize("big")
F.showCharacter(F.name)
shot("narrow")
F.language = "uk"
F.relabel()
H.go(7)
shot("ukrainian")
noErrors()
