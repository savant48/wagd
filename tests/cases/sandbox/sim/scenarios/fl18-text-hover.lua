-- FL-18: text with a tooltip does not light up under the mouse on any page; the tooltip stays. ROS-11, CAL-09, SET-12.
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
local now = G.GetServerTime()
local me = "Test Hero"
openAddon("Rosters & Members")
GF.put("ROSTERS", "r1", { owner = me, core = { me, "Drunk Wolf" }, bench = { "Lyra Dawnwhisper" }, size = 10, name = "Evening Ten",
    schedule = "Tue 20:00–23:00  •  Bring flasks" }, "ROSTER_UPD")
GF.put("EVENTS", "e1", { owner = me, roster = "r1", raid = "Barrow Deeps", size = 10, title = "Barrow night", startTs = now + 60,
    endTs = now + 7200, invites = { [me] = "RDD", ["Drunk Wolf"] = "MDD" } }, "EVENT_CREATE")
wait(1)
-- Every hover area over a text, on the page and in its lists.
local function areas()
    local out = {}
    local function look(s)
        for _, b in ipairs(s.pool.name or {}) do if b:IsVisible() then out[#out + 1] = b end end
        for _, l in pairs(s.scrolls or {}) do look(l) end
    end
    look(H.body)
    return out
end
local function quiet(page, least)
    local list = areas()
    expect(#list >= least, page .. ": only " .. #list .. " hover areas")
    for _, b in ipairs(list) do
        expect(b.hover.alpha == 0 and b.press.alpha == 0, page .. ": a text lights up")
        expect(b:IsMouseEnabled(), page .. ": the tooltip area is gone")
    end
end
nav("Rosters & Members")
quiet("Rosters", 9)
hover("Lyra Dawnwhisper")
wait(.3)
expect(G.GameTooltip:IsShown(), "the player's tooltip still opens")
saveScene("rosters")
nav("Calendar")
quiet("Calendar", 2)
saveScene("calendar")
-- Looking for Group: the title, the names and the comment of a listing.
nav("Looking for Group")
receive("Lyra Dawnwhisper", { c = "LFG_SET", id = 7, a = { { id = 1, n = "Ragefire Chasm" } }, wq = true,
    need = { TANK = 1, HEAL = 0, DPS = 2 }, m = { { n = "Lyra Dawnwhisper", r = "HEAL", c = "PRIEST" } }, t = "be nice", at = now })
wait(1)
quiet("LFG", 4)
hover("Ragefire Chasm")
wait(.3)
saveScene("lfg-title")
hover("be nice")
wait(.3)
saveScene("lfg-comment")
-- Usury: the comment of a debt.
nav("Usury")
click("+ Record debt")
wait(.5)
click("Drunk Wolf")
wait(.5)
fill(1, "12")
fill(3, "Mount loan")
click("Create")
wait(1)
quiet("Usury", 1)
hover("Mount loan")
wait(.3)
saveScene("usury-comment")
-- Settings: captions that only explain themselves.
nav("Settings")
wait(.5)
for _ = 1, 30 do wheel(H.body.scrolls.settings.frame, -1) end
wait(.5)
for i, name in ipairs({ "Show tab", "Data exchange" }) do
    local found
    local function look(s)
        for _, b in ipairs(s.pool.button or {}) do
            if b:IsVisible() and b.label:GetText() == name then found = b end
        end
        for _, l in pairs(s.scrolls or {}) do look(l) end
    end
    look(H.body)
    expect(found, "no caption " .. name)
    expect(found.hover.alpha == 0 and found.press.alpha == 0 and not found.glow:IsShown(), name .. " lights up")
    hover(found)
    wait(.3)
    expect(G.GameTooltip:IsShown(), name .. ": the explanation still opens")
    saveScene("settings-" .. i)
end
-- A real button keeps its light.
nav("Rosters & Members")
wait(.5)
local edit
for _, s in ipairs({ H.body, H.body.scrolls.roster }) do
    for _, b in ipairs(s.pool.button or {}) do if b:IsVisible() and b.label:GetText() == "Edit roster" then edit = b end end
end
expect(edit and edit.hover.alpha > 0 and edit.glow:IsShown(), "a button still lights up")
noErrors()
