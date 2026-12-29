-- FL-31: Raid Browser writes every stat of an item, wrapping or growing the row. WL-15.
openAddon("Raids & Wishlist")
local F = addon()
click("Raid Browser")
wait(1)
local function shot(name) wait(1) draw() saveScene(name) end
local function show(width, name)
    if width then F.resizeRaids(width, 426) else F.resizeRaids(F.hub.body.w, F.hub.body.h) end
    F.refresh()
    shot(name)
end
click("Clear") -- bosses are switches: leave only the next one
click("Well of Sorrow")
show(nil, "sorrow")
expect(find("+29 Healing"), "Moonmist Mask writes its fifth stat")
show(700, "sorrow-700")
show(552, "sorrow-narrow")
-- The longest lines: Onyxia drops items with seven stats.
click("Barrow Deeps (10)")
click("Onyxia's Lair (40)")
show(nil, "onyxia")
expect(find("Spell Penetration"), "the seventh stat is written")
show(700, "onyxia-700")
show(552, "onyxia-narrow")
-- Scroll the item list down to the seven-stat staff.
local function list(frame)
    if frame.levels then return frame:GetParent() end
    for _, child in ipairs({ frame:GetChildren() }) do
        local found = list(child)
        if found then return found end
    end
end
local area = list(F.hub.win)
area:GetScript("OnMouseWheel")(area, -2) -- three rows a notch
shot("staff-narrow")
expect(find("Penetration"), "the seventh stat is on screen")
F.resizeRaids(700, 426)
F.refresh()
shot("staff-700")
noErrors()
