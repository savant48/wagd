-- FL-49: a roster by mouse: any place in Core, Core and Bench, from the guild and back, 11 of 10, past every
-- target, a sync in the middle, a scrolled list, a narrow window, no rights, a fight, the event form, who left the
-- guild. ROS-16..ROS-23, ROS-26.
local sim, scene = require("sim"), require("scene")
wait(3)
local F = addon()
local GF, H = F.guild, F.hub
local now = G.GetServerTime()
local NES, WOLF, LYRA, ME = "Nesus Druidenko", "Drunk Wolf", "Lyra Dawnwhisper", "Test Hero"
local people = {
    { NES, "DRUID", "MDD", "TANK" }, { "Sly Fox", "ROGUE", "MDD" }, { "Holy Ram", "PALADIN", "HEAL", "TANK" },
    { "Dark Owl", "WARLOCK", "RDD" }, { "Storm Elk", "SHAMAN", "HEAL", "RDD" }, { "Keen Hawk", "HUNTER", "RDD" },
    { "Iron Boar", "WARRIOR", "TANK", "MDD" }, { "Frost Lynx", "MAGE", "RDD" }, { "Red Viper", "ROGUE", "MDD" },
    { "Calm Heron", "PRIEST", "HEAL" }, { "Old Badger", "WARRIOR", "MDD", "TANK" }, { "Zed Lastman", "HUNTER", "RDD" },
}
for _, m in ipairs(people) do
    rmfWorld.members[#rmfWorld.members + 1] = { name = m[1], rank = 3, rankName = "Raider", class = m[2], online = true, level = 60 }
end
people[#people + 1] = { WOLF, "WARRIOR", "TANK", "MDD" }
people[#people + 1] = { LYRA, "PRIEST", "HEAL", "RDD" }
sim.fireEvent("GUILD_ROSTER_UPDATE")
wait(2)
openAddon("Rosters & Members")
for _, m in ipairs(people) do
    record(m[1], "WISHLIST", m[1], { class = m[2], main = m[3], off = m[4], updatedAt = now, equip = {}, tier = "000000",
        wishlist = {} }, "WISH_UPD")
end
local function roster(core, bench, extra)
    local r = { owner = ME, core = core, bench = bench or {}, size = 10, name = "Persetron's 10" }
    for k, v in pairs(extra or {}) do r[k] = v end
    record(LYRA, "ROSTERS", "drag1", r, "ROSTER_UPD")
    wait(.5)
end
roster({ ME, WOLF, LYRA, NES })
wait(1)

local function rec() return GF.db.ROSTERS.drag1 end
local function where(name)
    for _, key in ipairs({ "core", "bench" }) do
        for _, n in ipairs(rec()[key]) do if n == name then return key .. (key == "core" and ":" .. GF.rosterRole(rec(), n) or "") end end
    end
    return nil
end
local function is(name, place, why)
    local at = where(name)
    expect(at == place, why .. ": " .. name .. " is in " .. tostring(at) .. ", not " .. tostring(place))
end
local function plain(text) return (text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
local function pane() return H.body.scrolls.roster end
local function guild() return H.body.scrolls.guild end
local function centre(frame, dx, dy)
    local k = frame:GetEffectiveScale()
    return { (frame:GetLeft() + (dx or frame:GetWidth() / 2)) * k, sim.screenHeight - (frame:GetTop() - (dy or frame:GetHeight() / 2)) * k }
end
-- A place on the player's card: on the name by default, "body" near the card's lower edge.
local function card(list, name, body)
    for _, box in ipairs(list.pool.box) do
        if box:IsShown() and box.grab and box.grab.name == name then
            return body and centre(box, 4, box:GetHeight() - 4) or centre(box, 40, 14)
        end
    end
end
-- The guild list draws only what is in view: turn it to the player first.
local function member(name)
    local list = guild()
    for at = 0, list.limit + 60, 60 do
        list:scrollTo(at) wait(.1)
        local found = card(list, name)
        local v = list.viewport
        if found and found[2] > sim.screenHeight - v:GetTop() * v:GetEffectiveScale() + 10
            and found[2] < sim.screenHeight - v:GetBottom() * v:GetEffectiveScale() - 40 then return found end
    end
    expect(false, "no card of " .. name)
end
local function button(text, list)
    for _, b in ipairs(list.pool.button) do if b:IsShown() and b.label:GetText() == text then return b end end
end
local function plus() click(centre(button("+", pane()))) wait(.4) end
local function target(what)
    local s = what == "guild" and H.body or pane()
    local order = { TANK = 1, HEAL = 2, MDD = 3, RDD = 4, bench = 5, guild = 1 }
    return s.pool.target[order[what]]
end
-- Low in the target, clear of the cards on top.
local function spot(what)
    local t = target(what)
    return centre(t, t:GetWidth() * .4, what == "guild" and t:GetHeight() * .62 or t:GetHeight() - 8)
end
local function put(from, to) drag(from, to) wait(.4) end
local held
local function send(kind, at) scene.input({ type = kind, x = at[1], y = at[2], button = "LeftButton" }) end
local function press(at) held = at send("move", at) send("down", at) end
local function carry(to)
    for i = 1, 20 do
        send("move", { held[1] + (to[1] - held[1]) * i / 20, held[2] + (to[2] - held[2]) * i / 20 })
        sim.tick(1 / 60)
    end
    held = to
end
local function release() send("up", held) wait(.4) end

-- 1. Nesus is a melee by profile and tanks here.
is(NES, "core:MDD", "by the profile")
expectText("Core team   (4 of 10)")
expect(not rec().roles, "nothing is saved for the profile's role")
put(card(pane(), NES), spot("TANK"))
is(NES, "core:TANK", "dragged to TANK")
expect(rec().roles[NES] == "TANK" and GF.db.WISHLIST[NES].main == "MDD", "the roster has the role, the profile is untouched")
wait(4)
local sentRoster = sentPackets("ROSTER_UPD")
expect(sentRoster[#sentRoster].v.roles[NES] == "TANK", "and it is sent")
saveScene("tank")

-- 2. The moment of dragging: the copy, the places offered, the one under the mouse.
press(card(pane(), WOLF, true))
carry(spot("MDD"))
expect(H.dragged() and H.dragged().name == WOLF, "picked up by the card itself")
expect(H.ghost.frame:IsVisible() and target("MDD").fill:IsShown() and target("HEAL").ring:IsShown() and not target("HEAL").fill:IsShown(),
    "the place under the mouse is lit, the others are offered")
expect(not target("TANK").ring:IsShown(), "the card's own place is not offered")
saveScene("carrying")
release()
is(WOLF, "core:MDD", "by the body of the card")
expect(not H.ghost.frame:IsShown() and not target("MDD").fill:IsShown(), "nothing is left on the screen")
put(card(pane(), WOLF), spot("TANK"))
is(WOLF, "core:TANK", "back to the profile's role")
expect(not rec().roles[WOLF], "which needs no saved role")

-- 3. Core and Bench: the place is remembered, "+" returns to it.
put(card(pane(), NES), spot("bench"))
is(NES, "bench", "to the bench")
plus()
is(NES, "core:TANK", "the + button returns to the same place")
put(card(pane(), NES), spot("bench"))
put(card(pane(), NES), spot("HEAL"))
is(NES, "core:HEAL", "from the bench to any place")
put(card(pane(), NES), spot("TANK"))
-- On the words "Core team", past the cells: the role of the profile.
local whole = pane().pool.target[6]
local function heading() return centre(whole, 60, 16) end
press(card(pane(), NES)) carry(heading())
expect(whole.fill:IsShown() and not target("TANK").fill:IsShown(), "the whole Core team is lit")
saveScene("core-team")
release()
is(NES, "core:MDD", "dropped on Core team")
expect(not (rec().roles or {})[NES], "and nothing is saved for the profile's role")
put(card(pane(), NES), spot("TANK"))
put(card(pane(), NES), spot("bench"))
put(card(pane(), NES), heading())
is(NES, "core:MDD", "from the bench: not the place it had")
put(member("Sly Fox"), heading())
is("Sly Fox", "core:MDD", "from the guild")
GF.move("drag1", "Sly Fox") wait(.4)
put(card(pane(), NES), spot("TANK"))

-- 4. From the guild to a place and to the bench.
press(member("Sly Fox"))
carry(spot("bench"))
saveScene("guild-to-bench")
release()
is("Sly Fox", "bench", "from the guild to the bench")
put(member("Holy Ram"), spot("TANK"))
is("Holy Ram", "core:TANK", "from the guild to a place")

-- 5. Back among the guild members: off the roster, and the place is forgotten.
press(card(pane(), "Holy Ram"))
carry(spot("guild"))
expectText("Remove from roster")
expect(target("guild").fill:IsShown(), "the panel says it removes")
saveScene("remove")
release()
is("Holy Ram", nil, "removed")
expect(not rec().roles["Holy Ram"], "with the role")
expect(not H.overlay.frame:IsShown(), "without a question")
put(member("Holy Ram"), spot("bench"))
put(card(pane(), "Sly Fox"), spot("guild"))
plus()
is("Holy Ram", "core:HEAL", "the old place is not remembered after a removal")

-- 6. Past every target, the same place, and a press without a move.
local rev = rec().rev
put(card(pane(), WOLF), { 6, 6 })
put(card(pane(), WOLF), spot("TANK"))
put(member("Dark Owl"), spot("guild"))
click(card(pane(), WOLF)) wait(.3)
expect(rec().rev == rev and not H.dragged(), "nothing changed")

-- 7. Escape lets go.
press(card(pane(), WOLF)) carry(spot("bench"))
key("ESCAPE") wait(.2)
expect(not H.dragged() and H.win:IsShown(), "Escape drops the card, the window stays")
release()
is(WOLF, "core:TANK", "after Escape")

-- 8. A sync in the middle: saved at once, drawn after the release, nothing lost.
press(card(pane(), WOLF)) carry(spot("bench"))
local before = #rec().core
local copy = GF.copy(rec())
copy.core[#copy.core + 1] = "Dark Owl"
copy.rev = G.GetServerTime() * 1000 + 500
if copy.rev <= rec().rev then copy.rev = rec().rev + 1 end
record(LYRA, "ROSTERS", "drag1", copy, "ROSTER_UPD")
wait(.5)
expect(#rec().core == before + 1, "the data is taken")
expect(H.dragged() and H.ghost.frame:IsVisible() and not card(pane(), "Dark Owl"), "the page waits")
release()
is(WOLF, "bench", "the drop goes on top of the new data")
is("Dark Owl", "core:RDD", "which stays")
expect(card(pane(), "Dark Owl"), "and is drawn")
-- The roster is deleted under the hand.
local keep = GF.copy(rec())
press(card(pane(), WOLF)) carry(spot("TANK"))
GF.db.ROSTERS.drag1 = { deleted = true, owner = ME, rev = keep.rev, by = keep.by }
release()
expectChat("This roster was deleted")
GF.db.ROSTERS.drag1 = keep
H.redraw() wait(.3)

-- 9. More than the raid size: by the button and by the mouse.
roster({ ME, WOLF, LYRA, NES, "Holy Ram", "Dark Owl", "Storm Elk", "Keen Hawk", "Iron Boar", "Frost Lynx" }, {},
    { roles = { [NES] = "TANK" }, rev = rec().rev + 1 })
expectText("Core team   (10 of 10)")
put(member("Calm Heron"), spot("HEAL"))
is("Calm Heron", "core:HEAL", "into a full Core")
expectText("Core team   (11 of 10)")
saveScene("eleven")
click("Edit roster") wait(.5)
fill(1, "Persetron's Ten")
click("Save") wait(.5)
expect(rec().name == "Persetron's Ten" and #rec().core == 11 and rec().roles[NES] == "TANK", "the form saves with 11 players")
click("Create event") wait(.5)
expectText("Event roster   (11)")
local function rows(role)
    for _, b in ipairs(H.dialog.scrolls.invites.pool.button) do
        if b:IsShown() and b.label:GetText() == role and b.mark == "found" then return true end
    end
end
expect(rows("TANK"), "a chosen TANK")
-- Nesus's row, for the picture.
for _, l in ipairs(H.dialog.scrolls.invites.pool.label) do
    if l:IsShown() and plain(l:GetText()) == NES then
        local list = H.dialog.scrolls.invites
        for i, n in ipairs(rec().core) do if n == NES then list:scrollTo((i - 1) * 33) end end
    end
end
wait(.2)
saveScene("event-form")
click("Create event and notify players") wait(1)
local ev, evID
for id, e in pairs(GF.db.EVENTS) do if e.startTs then ev, evID = e, id end end
local n = 0
for _ in pairs(ev and ev.invites or {}) do n = n + 1 end
expect(n == 11 and ev.invites[NES] == "TANK" and ev.invites[ME] ~= "TANK", "11 invited, Nesus as a tank")
nav("Calendar") wait(.5)
saveScene("calendar")
nav("Rosters & Members")
put(card(pane(), NES), spot("HEAL"))
expect(GF.db.EVENTS[evID].invites[NES] == "TANK", "an event made before keeps its roles")
put(card(pane(), NES), spot("TANK"))

-- 10. A scrolled guild list: the card taken is the one under the mouse, and the list keeps its place.
guild():scrollTo(guild().limit) wait(.3)
expect(guild().offset > 0 and card(guild(), "Zed Lastman"), "the end of the list")
pane():scrollTo(120) wait(.2)
put(card(guild(), "Zed Lastman"), spot("RDD"))
is("Zed Lastman", "core:RDD", "from the end of a long list")
expect(guild().offset > 0, "the list stays scrolled")
guild():scrollTo(0)

-- 11. A narrow window: one column, the pane follows the mouse to the Bench.
H.w, H.h = 980, 500
H.chat = true
H.draw() wait(.5)
pane():scrollTo(0) wait(.2)
saveScene("narrow")
press(card(pane(), WOLF))
local v = pane().viewport
carry(centre(v, v:GetWidth() / 2, v:GetHeight() - 8))
for _ = 1, 240 do sim.tick(1 / 60) end
expect(pane().offset > 100, "the pane scrolls near its edge, offset " .. pane().offset)
carry(spot("bench"))
saveScene("narrow-carrying")
release()
is(WOLF, "bench", "to the bench of a narrow window")
F.language = "uk" H.draw() wait(.5)
pane():scrollTo(0) wait(.2)
expectText("Основний склад   (11 з 10)")
press(card(pane(), LYRA)) carry(spot("guild"))
expectText("Прибрати з ростера")
saveScene("uk-narrow")
key("ESCAPE") release()
F.language = "en"
H.w, H.h, H.chat = 1180, 580, false
H.draw() wait(.5)

-- 12. A fight: picked up before it, dropped nowhere; grey buttons that say why; the page itself works.
roster({ ME, WOLF, LYRA, NES }, { "Sly Fox" }, { roles = { [NES] = "TANK" }, rev = rec().rev + 1 })
rev = rec().rev
press(card(pane(), WOLF)) carry(spot("bench"))
G.InCombatLockdown = function() return true end
sim.fireEvent("PLAYER_REGEN_DISABLED") wait(.3)
expect(not H.dragged(), "the fight takes the card away")
release()
expect(not card(pane(), WOLF) and not card(guild(), "Dark Owl"), "no card can be taken")
for _, b in ipairs({ { "+", pane() }, { "–", pane() }, { "×", pane() }, { "+ Core", guild() }, { "+ Bench", guild() } }) do
    local found = button(b[1], b[2])
    expect(found and not found:IsEnabled(), b[1] .. " is grey")
    if found then click(centre(found)) end
end
wait(.4)
GF.move("drag1", WOLF, "bench")
expect(rec().rev == rev and not H.overlay.frame:IsShown(), "nothing changes in a fight")
hover(centre(button("–", pane()))) wait(.2)
expectText("Rosters cannot be changed in combat")
saveScene("combat")
nav("Calendar") nav("Rosters & Members")
expectText("Core team   (4 of 10)")
click("Edit roster") wait(.4)
expect(not button("Delete", H.dialog):IsEnabled(), "no deleting either")
G.InCombatLockdown = function() return false end
sim.fireEvent("PLAYER_REGEN_ENABLED") wait(.3)
expect(button("Delete", H.dialog):IsEnabled(), "the open form follows the fight")
click("Cancel") wait(.4)
expect(card(pane(), WOLF) and button("+", pane()):IsEnabled(), "everything is back by itself")

-- 13. No rights: nothing to take, no targets that answer; rights lost under the hand.
press(card(pane(), WOLF)) carry(spot("bench"))
setRank(ME, 3)
release()
expect(rec().rev == rev, "rights are checked again on the release")
expectChat("You can no longer change this roster")
wait(.5)
expect(not card(pane(), WOLF) and not card(guild(), "Dark Owl"), "a raider takes no card")
saveScene("no-rights")
setRank(ME, 0) wait(.5)

-- 14. Someone leaves the guild: hidden at once, taken off the list after a second look at a complete list.
record(LYRA, "SYNC_NOTHING", "x", {}) -- unknown domains are ignored
GF.synced = true
for i, m in ipairs(rmfWorld.members) do if m.name == NES then table.remove(rmfWorld.members, i) break end end
sim.fireEvent("GUILD_ROSTER_UPDATE") wait(.5)
expectText("Core team   (3 of 10)")
expect(where(NES), "one list is not enough")
wait(7) sim.fireEvent("GUILD_ROSTER_UPDATE")
wait(30)
is(NES, nil, "left the guild")
expect(not rec().roles, "with the role")
is(WOLF, "core:TANK", "the others stay")
-- A window closed under the hand.
press(card(pane(), WOLF)) carry(spot("bench"))
H.win:Hide() wait(.2)
expect(not H.dragged(), "closing the window lets go")
release()
is(WOLF, "core:TANK", "and changes nothing")
noErrors()
