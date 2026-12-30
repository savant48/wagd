-- FL-60: a character without data on this PC. The guild is asked first, nothing of ours is sent
-- meanwhile; the newest copy is offered with its author; Not now keeps it in Settings; Import.
-- Cases SYNC-22..SYNC-26.
wait(1)
local F = addon()
local me, lyra, wolf = "Test Hero", "Lyra Dawnwhisper", "Drunk Wolf"
local now = G.GetServerTime
local slots = { "HEAD", "CHEST", "LEGS", "HANDS", "FEET" }
local function copy(n, age, extra)
    local list = {}
    for i = 1, n do list[F.hints[slots[i]][1]] = { slot = slots[i], p = i > 3 and 2 or 1 } end
    local v = { class = "MAGE", main = "HEAL", off = "RDD", note = "alt: Amber Light", updatedAt = now() - age, equip = {},
        tier = "600000", got = { [F.hints.HEAD[1]] = now() - age }, wishlist = list, rev = (now() - age) * 1000, by = me }
    for k, x in pairs(extra or {}) do v[k] = x end
    return v
end
local function popup() return G.RaidManagerForeverRestorePopup and G.RaidManagerForeverRestorePopup:IsShown() end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function until_(command)
    for _ = 1, 60 do
        local list = sentPackets(command)
        if #list > 0 then return list[#list] end
        wait(.5)
    end
    error("nothing sent: " .. command)
end
local function published()
    for _, p in ipairs(sentPackets("WISHLIST")) do if p.k == me then return true end end
end

-- Two guildmates have copies; the older one answers first.
local ask = until_("OWN_ASK")
expect(ask.channel == "GUILD" and ask.e and ask.r == 0, "the guild is asked for my data")
local old, new = copy(2, 864000), copy(5, 86400)
receive(wolf, { c = "OWN_HAVE", o = me, r = old.rev, w = true })
receive(lyra, { c = "OWN_HAVE", o = me, r = new.rev, w = true })
local get = until_("OWN_GET")
expect(get.channel == "WHISPER" and get.target == lyra, "the newest copy is asked for")
-- One nobody asked for changes nothing.
receive(wolf, { c = "OWN_COPY", d = "WISHLIST", k = me, v = copy(1, 10) }, "WHISPER")
receive(lyra, { c = "OWN_COPY", d = "WISHLIST", k = me, v = new }, "WHISPER")
for _ = 1, 60 do if popup() then break end wait(.5) end
expect(popup(), "the question is on screen")
expectText("Your guild has saved data of this character.")
expectText("From " .. lyra)
expectText("alt: Amber Light")
expect(not published(), "my empty record has not left")
expect(count(F.me.wishlist) == 0, "nothing is taken before the answer")
draw()
saveScene("60-question")

-- Not now: mine is published, the copy waits in Settings.
click("Not now")
for _ = 1, 60 do if published() then break end wait(.5) end
expect(not popup() and published(), "my own record leaves after the answer")
expect(count(F.me.wishlist) == 0, "Not now takes nothing")
openAddon("Settings")
wait(.5)
for _ = 1, 12 do F.hub.body.scrolls.settings:scrollTo(420) end
wait(.5)
draw()
expectText("Restore my data")
saveScene("60-settings")
click("Import saved copy")
wait(.5)
draw()
expect(popup(), "the kept copy opens again")

-- In Ukrainian. The main window is shut: a page behind may have its own Import.
slash("/rmf")
wait(.5)
F.language = "uk"
F.restore.show(F.restore.kept())
wait(.5)
draw()
expectText("Повернути мої дані")
saveScene("60-ukrainian")
F.language = "en"
F.restore.show(F.restore.kept())
wait(.5)
click("Import")
wait(1)
expect(count(F.me.wishlist) == 5 and F.me.main == "HEAL" and F.me.off == "RDD" and F.me.note == "alt: Amber Light", "everything is back")
expect(F.bank.HEAD and F.me.got[F.hints.HEAD[1]], "bank flag and received item are back")
expect(not F.restore.kept(), "the copy is used up")
openAddon("Raids & Wishlist")
wait(1)
draw()
saveScene("60-restored")
slash("/rmf")

-- This PC is behind: another one was used since. No window in a fight; the X is Not now.
F.guild.db.ownSeen = nil
F.guild.db.ownCopy = nil
local mine = count(F.me.wishlist)
F.restore.enter()
wait(2)
local newer = copy(3, 0, { rev = now() * 1000 + 60000, note = "from the other PC" })
receive(lyra, { c = "OWN_HAVE", o = me, r = newer.rev, w = true })
wait(5)
receive(lyra, { c = "OWN_COPY", d = "WISHLIST", k = me, v = newer }, "WHISPER")
for _ = 1, 60 do if popup() then break end wait(.5) end
expect(popup(), "a newer copy is offered over an existing list")
draw()
expectText("Your guild has newer data of this character.")
expectText("This PC: ")
saveScene("60-newer")
click("Import")
wait(1)
expect(count(F.me.wishlist) == 3 and mine == 5, "the newer list replaced the old one")
expect(F.me.note == "from the other PC", "the note too")
