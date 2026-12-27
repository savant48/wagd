-- FL-28: the info button on the raid pages, alone and in a raid, both languages, the smallest window. Case WISH info.
openAddon("Raids & Wishlist")
local win = G.RaidManagerForeverWindow
local function tip(name)
    local b = win.info
    b:GetScript("OnEnter")(b)
    wait(.3)
    draw()
    saveScene(name)
    expectText("P1")
    b:GetScript("OnLeave")(b)
end
expect(win.info:IsVisible(), "the info button is shown")
tip("solo-en")
formRaid({ "Test Hero", "Lyra Dawnwhisper", "Drunk Wolf" })
wait(3)
tip("raid-en")
local H = addon().hub
H.setLanguage("uk")
wait(1)
tip("raid-uk")
H.w, H.h = 980, 500
H.draw()
wait(1)
draw()
saveScene("raid-uk-min")
noErrors()
