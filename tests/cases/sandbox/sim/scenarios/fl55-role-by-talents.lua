-- FL-55: the talents set the role one time, the choice by hand wins, unknown players carry "?",
-- a long guild name is whole and pushes the player on. HUB-36..HUB-39.
local sim = require("sim")
local F, points
-- The simulator has no talent trees: these are a paladin's, as the client describes them.
points = { 0, 11, 40 }
G.C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(n) return n == 1 and 101 or nil end
G.C_Traits = G.C_Traits or {}
G.C_Traits.GetConfigInfo = function() return { treeIDs = { 1100 } } end
G.C_Traits.GetGroupDisplayInfoByTreeID = function()
    return { { groupID = 1, skillLineID = 594 }, { groupID = 2, skillLineID = 267 }, { groupID = 3, skillLineID = 184 } }
end
G.C_Traits.GetGroupCurrencyInfo = function()
    local out = {}
    for i = 1, 3 do out[i] = { traitNodeGroupID = i, currencyInfos = { { spent = points[i] } } } end
    return out
end
openAddon("Home")
F = addon()
local H = F.hub
local function shot(name) hover(G.Minimap) wait(1) draw() saveScene(name) end
F.me.class, F.me.main, F.me.off = "PALADIN", "RDD", nil
G.RaidManagerForeverDB.roleSet = nil
sim.fireEvent("PLAYER_TALENT_UPDATE")
wait(4)
expect(F.me.main == "MDD", "Retribution is MDD, got " .. tostring(F.me.main))
expect(F.guild.db.WISHLIST[F.name].main == "MDD", "the guild gets it")
points = { 0, 40, 11 }
sim.fireEvent("PLAYER_TALENT_UPDATE")
wait(4)
expect(F.me.main == "MDD", "a respec changes nothing: the role is set one time")

local now = G.GetServerTime()
record("Drunk Wolf", "WISHLIST", "Drunk Wolf", { class = "WARRIOR", updatedAt = now, equip = {}, tier = "000000", wishlist = {} }, "WISH_UPD")
wait(1)
nav("Rosters & Members")
wait(1)
expect(find("?"), "nobody knows the warrior's role")
H.title = function() return "Knights of the Silver Hand" end
H.w, H.h = 1180, 640
H.go(2)
H.draw()
shot("role-members")
local plate
for _, b in ipairs(H.shell.pool.button) do
    if b:IsVisible() and b.label and (b.label:GetText() or ""):find(F.name, 1, true) then plate = b end
end
click(plate)
wait(.5)
shot("role-picker")
for _, b in ipairs(H.dialog.pool.button) do
    -- The first row is the main role, the second the offspec; the page behind has the same words.
    if b:IsVisible() and b.label:GetText() == "HEAL" and b:GetWidth() > 60 then click(b) break end
end
wait(.5)
sim.fireEvent("PLAYER_TALENT_UPDATE")
wait(4)
expect(F.me.main == "HEAL", "a choice by hand is kept")
click("By talents")
wait(.5)
expect(F.me.main == "TANK", "back to the talents")
H.close()
-- The narrowest window, both roles, the switched off Auto Sync.
F.me.off = "HEAL"
F.spec.show()
H.w, H.h = 980, 500
F.ThemeManager.setTextSize("big")
H.draw()
shot("role-narrow")
F.guild.settings.autoUpdate = false
H.draw()
shot("role-narrow-sync")
F.guild.settings.autoUpdate = true
F.guild.board.open(10)
wait(1)
shot("role-board")
noErrors()
