-- FL-29: Raid Browser type and slot filters pick several values at once. Cases WL-07, WL-12.
openAddon("Raids & Wishlist")
wait(1)
local F = addon()
local function rows()
    local n = 0
    local function look(frame)
        if frame.levels and frame:IsVisible() then n = n + 1 end
        for _, child in ipairs({ frame:GetChildren() }) do look(child) end
    end
    look(F.hub.win)
    return n
end
local function shot(name) wait(1) draw() saveScene(name) end
local total = rows()

-- WL-14: each row names the type beside its slot.
click("Clear") -- bosses are switches: leave only the next one
click("Well of Sorrow")
shot("types-on-rows")
expect(find("Legs · "), "armour rows name their type")
expect(find("Two-hand · "), "weapon rows name their type")
F.resizeRaids(552, 426)
F.refresh()
shot("types-on-rows-narrow")
F.resizeRaids(F.hub.body.w, F.hub.body.h)
F.refresh()
click("Clear")
click("Chillhowl")

click("All types")
click("Cloth")
click("Leather")
expect(find("Cloth, Leather"), "both types are on the button")
shot("types-menu")
click("All slots")
click("Head")
click("Legs")
expect(find("Head, Legs"), "both slots are on the button")
shot("slots-menu")
click("Rings")
click("Back")
expect(find("Head, Back, Legs +1"), "what does not fit is counted")
shot("slots-counted")
click("All slots") -- the menu entry: the button now lists the slots
expect(find("All slots") and find("Cloth, Leather"), "All clears the slots only")
shot("types-only")
F.language = "uk"
F.relabel()
F.refresh()
click("Cloth, Leather")
wait(1)
shot("ukrainian")
F.language = "en"
F.relabel()
-- The narrowest page: the names must fit.
F.resizeRaids(552, 426)
F.refresh()
if not find("Mail") then click("Cloth, Leather") end
shot("narrow-types")
click("All slots")
click("Shoulder")
click("Main hand")
shot("narrow-slots")
F.resizeRaids(F.hub.body.w, F.hub.body.h)
F.refresh()
print("boss rows before filtering: " .. total .. ", after the last filter: " .. rows())
noErrors()
