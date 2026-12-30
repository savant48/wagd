-- FL-16: Escape closes one layer at a time, the font list, lootsettings, class colours, the opened recipe.
-- HUB-03, HUB-11, SET-04, CMD-01, PROF-10.
openAddon("Settings")
local F = addon()
local H = F.hub

H.copyWindow(F.T("Copy Character Name"), nil, "Savant Moltenmind")
wait(.3)
key("ESCAPE")
wait(.3)
expect(F.mainVisible() and not H.overlay.frame:IsShown(), "Escape closes the dialog and keeps the window")

click("Noto Sans")
wait(.3)
expectText("Philosopher")
key("ESCAPE")
wait(.3)
expect(F.mainVisible(), "Escape closes the font list only")

H.go(1)
wait(.3)
click("Barrow Deeps (10)")
wait(.3)
key("ESCAPE")
wait(.3)
expect(F.mainVisible(), "Escape closes the raid menu only")
key("ESCAPE")
wait(.3)
expect(not F.mainVisible(), "the next Escape closes the window")

slash("/rmf lootsettings")
wait(.5)
expect(F.mainVisible() and H.section == 7, "lootsettings opens Settings")
expectChat("Response buttons are set by the raid leader while in a raid.")

expect(H.nick("Lyra Dawnwhisper"):find(F.ThemeManager.text(H.classColors.PRIEST), 1, true), "a guild member's name takes the class colour")
H.go(1)
click("Gear Check")
wait(.3)
draw()
saveScene("gear")
noErrors()
