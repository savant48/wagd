-- FL-50: the roster board: every ten side by side, dragging between rosters, the size of the
-- window, Escape and × back to the tab, a fight, no rights, a sync, a deleted roster, 20 and 40, Ukrainian.
-- ROS-24..ROS-31.
local sim, scene = require("sim"), require("scene")
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
local now = G.GetServerTime()
local WOLF, LYRA, ME = "Drunk Wolf", "Lyra Dawnwhisper", "Test Hero"
local kinds = { { "WARRIOR", "TANK", "MDD" }, { "DRUID", "TANK", "HEAL" }, { "PRIEST", "HEAL", "RDD" }, { "PALADIN", "HEAL", "TANK" },
    { "ROGUE", "MDD" }, { "WARRIOR", "MDD", "TANK" }, { "SHAMAN", "MDD", "HEAL" }, { "MAGE", "RDD" }, { "HUNTER", "RDD" }, { "WARLOCK", "RDD" } }
local first = { "Grim", "Mossy", "Elda", "Tarn", "Rix", "Varg", "Zulka", "Nella", "Fenn", "Morwen" }
local last = { "Stonefist", "Brightwell", "Quickblade", "Redmane", "Longshot", "Oakheart" }
local function who(r, i) return first[i] .. " " .. last[r] end
local people = {}
for r = 1, 6 do for i = 1, 10 do people[#people + 1] = { who(r, i), kinds[i] } end end
for _, m in ipairs({ { "Bran Steelgrip", kinds[1] }, { "Maeve Silverleaf", kinds[3] }, { "Orin Dusthoof", { "DRUID", "HEAL", "TANK" } },
    { "Rook Blackthorn", kinds[5] }, { "Yara Flamekiss", kinds[8] } }) do people[#people + 1] = m end
for _, m in ipairs(people) do
    rmfWorld.members[#rmfWorld.members + 1] = { name = m[1], rank = 3, rankName = "Raider", class = m[2][1], online = true, level = 60 }
end
sim.fireEvent("GUILD_ROSTER_UPDATE")
wait(2)
openAddon("Rosters & Members")
for _, m in ipairs(people) do
    record(m[1], "WISHLIST", m[1], { class = m[2][1], main = m[2][2], off = m[2][3], updatedAt = now, equip = {}, tier = "000000",
        wishlist = {} }, "WISH_UPD")
end
local days = { "Wed / Sun 20:00–23:00", "Tue / Fri 20:00–23:00", "Mon / Thu / Sat 21:00–23:30  •  Barrow Deeps", "Thu / Sat 20:00–23:00",
    "Mon / Wed 19:00–22:00", "Sun 15:00–19:00" }
local function roster(r, without, bench)
    local core = {}
    for i = 1, 10 do if not (without or ""):find("," .. i .. ",", 1, true) then core[#core + 1] = who(r, i) end end
    record(LYRA, "ROSTERS", "board" .. r, { owner = LYRA, core = core, bench = bench or {}, size = 10, name = "Out Of Meta 10 #" .. r,
        schedule = days[r] }, "ROSTER_UPD")
end
roster(3, ",2,9,") roster(1) roster(2, ",10,", { who(2, 10) }) roster(6, ",2,7,10,") roster(4, ",4,") roster(5, ",9,")
wait(2)

local function rec(r) return GF.db.ROSTERS["board" .. r] end
local function where(r, name)
    for _, key in ipairs({ "core", "bench" }) do
        for _, n in ipairs(rec(r)[key]) do if n == name then return key .. (key == "core" and ":" .. GF.rosterRole(rec(r), n) or "") end end
    end
    return nil
end
local function is(r, name, place, why)
    expect(where(r, name) == place, why .. ": " .. name .. " in #" .. r .. " is " .. tostring(where(r, name)))
end
local function centre(frame, dx, dy)
    local k = frame:GetEffectiveScale()
    return { (frame:GetLeft() + (dx or frame:GetWidth() / 2)) * k, sim.screenHeight - (frame:GetTop() - (dy or frame:GetHeight() / 2)) * k }
end
local function pane(key) return H.body.scrolls[key] end
local function card(key, name)
    for _, box in ipairs(pane(key).pool.box) do
        if box:IsVisible() and box.grab and box.grab.name == name then return centre(box, 40, 12) end
    end
    expect(false, "no card of " .. name .. " in " .. key)
end
-- The targets of a column in the order they are drawn.
local function spot(r, what)
    local list = pane("column" .. r)
    local order = { TANK = 1, HEAL = 2, MDD = 3, RDD = 4 }
    local t = list.pool.target[order[what] or ({ bench = 5, core = 6 })[what]]
    return centre(t, t:GetWidth() * .4, what == "core" and t:GetHeight() - 14 or 12)
end
local function put(from, to) drag(from, to) wait(.4) end
local function button(text, list)
    for _, kind in ipairs({ "button", "top" }) do
        for _, b in ipairs(list.pool[kind] or {}) do if b:IsVisible() and b.label:GetText() == text then return b end end
    end
end
local function press(text, list)
    local b = button(text, list)
    expect(b, "no button " .. text)
    click(centre(b)) wait(.4)
end
local function board() return H.section == H.BOARD and H.win:IsShown() end

-- 1. The way in: a size without rosters is grey.
saveScene("tab")
expect(button("All 10s", H.body):IsEnabled() and not button("All 20s", H.body):IsEnabled(), "only the size there is")
local w0, h0 = H.w, H.h
local x0, y0 = H.win:GetLeft(), H.win:GetTop()
press("All 10s", H.body)
expect(board() and H.w > w0, "the board is open and wide: " .. H.w)
expect(H.body.used and pane("column6"), "six columns")
expectText("Unassigned  (14)")
saveScene("board")

-- 2. Dragging: between rosters, inside one, onto the bench, off a roster, from the guild.
put(card("column1", who(1, 6)), spot(3, "TANK"))
is(3, who(1, 6), "core:TANK", "moved") is(1, who(1, 6), nil, "and gone from the first")
expect(#rec(1).core == 9 and #rec(3).core == 9, "nobody lost or doubled")
wait(4)
expect(#sentPackets("ROSTER_UPD") >= 2, "both rosters are sent")
put(card("column1", who(1, 5)), spot(1, "bench"))
is(1, who(1, 5), "bench", "to the bench")
put(card("column1", who(1, 5)), spot(4, "bench"))
is(4, who(1, 5), "bench", "bench to another bench") is(1, who(1, 5), nil, "bench to another bench")
local panel = H.body.pool.target[1]
put(card("column4", who(1, 5)), centre(panel, panel:GetWidth() / 2, panel:GetHeight() * .7))
is(4, who(1, 5), nil, "off the roster")
wait(1)
put(card("people", "Yara Flamekiss"), spot(5, "RDD"))
is(5, "Yara Flamekiss", "core:RDD", "from the guild")
put(card("column5", "Yara Flamekiss"), { 5, 5 })
is(5, "Yara Flamekiss", "core:RDD", "past every target nothing happens")

-- Past the cells: the role of the profile, whatever it was here before.
put(card("column3", who(1, 6)), spot(3, "core"))
is(3, who(1, 6), "core:MDD", "the free places")
put(card("column3", who(1, 6)), spot(3, "core"))
is(3, who(1, 6), "core:MDD", "already there")
put(card("column3", who(1, 6)), spot(3, "TANK"))
local head = H.body.pool.target[1 + 4]
put(card("column3", who(1, 6)), centre(head))
is(4, who(1, 6), "core:MDD", "the name of another roster")
is(3, who(1, 6), nil, "and gone")
put(card("people", "Bran Steelgrip"), spot(6, "core"))
is(6, "Bran Steelgrip", "core:TANK", "from the guild")
local chosen = button("10 (6)", H.body)
expect(chosen and not chosen:IsMouseEnabled(), "the chosen size takes no clicks")

-- 3. Nobody is said to be missing: a roster decides its own tanks and healers.
expectNoText("needs TANK") expectNoText("needs HEAL") expectNoText("Missing:")
expectText("Free places: 2")

-- 4. A sync in the middle keeps the page.
record(LYRA, "ROSTERS", "board6", { owner = LYRA, core = { who(6, 1), who(1, 1) }, bench = {}, size = 10, name = "Out Of Meta 10 #6" }, "ROSTER_UPD")
wait(1)
expect(board(), "still open")
expectText("2×")
saveScene("twice")

-- 5. The size: dragged by the corner, kept apart from the main window's.
local corner, wide = centre(H.handles.corner), H.w
put(corner, { corner[1] - 300, corner[2] - 60 })
local w1, h1 = H.w, H.h
expect(w1 < wide and w1 >= 760 and h1 >= 500, "smaller: " .. w1 .. "x" .. h1)
expect(G.RaidManagerForeverDB.board.width == w1 and G.RaidManagerForeverDB.board.height == h1, "and saved")
saveScene("resized")
key("ESCAPE")
wait(.5)
expect(H.win:IsShown() and H.section == 2, "Escape goes back to the tab")
expect(H.w == w0 and H.h == h0, "at its own size")
expect(math.abs(H.win:GetLeft() - x0) < 1 and math.abs(H.win:GetTop() - y0) < 1, "and place")
press("All 10s", H.body)
expect(H.w == w1 and H.h == h1, "the board keeps its size")

-- 6. A fight.
local at = card("column1", who(1, 1))
G.InCombatLockdown = function() return true end
sim.fireEvent("PLAYER_REGEN_DISABLED") wait(.5)
local b1 = #rec(1).core
drag(at, spot(2, "TANK")) wait(.4)
expect(#rec(1).core == b1 and board(), "nothing moves in a fight")
G.InCombatLockdown = function() return false end
sim.fireEvent("PLAYER_REGEN_ENABLED") wait(.5)

-- 7. Edit roster on top of the board, then × back.
for _, b in ipairs(H.body.pool.button) do
    if b:IsVisible() and b.glyph and b.glyph:IsShown() and b:GetWidth() < 23 and b:GetTop() < H.win:GetTop() - 40 then click(centre(b)) break end
end
wait(.4)
expectText("Edit roster")
saveScene("edit")
key("ESCAPE") wait(.3)
expect(board(), "the form closes, the board stays")
for _, b in ipairs(H.body.pool.button) do
    if b:IsVisible() and b:GetRight() > H.win:GetRight() - 12 and b:GetTop() > H.win:GetTop() - 12 then click(centre(b)) break end
end
wait(.4)
expect(H.win:IsShown() and H.section == 2 and H.w == w0, "× does the same")

-- 8. 20 and 40, Ukrainian.
local core = {}
for r = 1, 4 do for i = 1, 10 do core[#core + 1] = who(r, i) end end
record(LYRA, "ROSTERS", "forty", { owner = LYRA, core = core, bench = { "Rook Blackthorn" }, size = 40, name = "Main raid" }, "ROSTER_UPD")
wait(1)
press("All 40s", H.body)
expectText("Main raid")
saveScene("forty")
H.setLanguage("uk") wait(.5)
saveScene("forty-uk")
click("10 (6)") wait(.4)
saveScene("board-uk")
key("ESCAPE") wait(.4)
saveScene("tab-uk")
H.setLanguage("en") wait(.3)

-- 9. A raider looks, and changes nothing.
setRank(ME, 3)
wait(1)
nav("Rosters & Members")
press("All 10s", H.body)
drag(centre(pane("column1").pool.box[2], 40, 12), spot(2, "TANK")) wait(.3)
expect(#rec(1).core == b1, "a raider moves nobody")

-- 10. The samples of /rmf dev: shown, never written.
key("ESCAPE") wait(.3)
setRank(ME, 0) wait(1)
local active = GF.active
GF.active = function() return false end
H.go(2) wait(.3)
press("All 10s", H.body)
expect(pane("column3") and board(), "three sample rosters")
saveScene("samples")
local name
for _, box in ipairs(pane("column1").pool.box) do if box:IsVisible() and box.grab then name = box.grab.name break end end
drag(card("column1", name), spot(2, "RDD")) wait(.4)
expectText("UI preview")
GF.active = active
noErrors()
