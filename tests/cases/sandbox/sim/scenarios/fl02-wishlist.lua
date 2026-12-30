-- FL-02: P1-P3, moving a priority, clearing, /reload, what the guild gets. Cases WL-01..WL-03, SYNC-01.
openAddon("Raids & Wishlist")
local F = addon()
local function count() local n = 0 for _ in pairs(F.me.wishlist) do n = n + 1 end return n end
local function first() local id, w = next(F.me.wishlist) return id, w and w.p end
expect(count() == 0, "a new character has an empty wishlist")
click("P1")
wait(.5)
local id, p = first()
expect(count() == 1, "one click makes one wish")
local clicked = p
saveScene("wish-set")
wait(30) -- after a login the guild is first asked for a newer copy, and nobody answers here

expect(#sentPackets("WISHLIST") > 0, "the wishlist went to the guild")
reload()
wait(1)
F = addon()
expect(count() == 1 and select(2, first()) == clicked, "the wish survives /reload")
openAddon("Raids & Wishlist")
click("P3") -- the same row: the text found is the last drawn one
wait(.5)
expect(count() == 1 and select(2, first()) == 3, "the priority moves, the wish is not doubled")
click("P3")
wait(.5)
draw()
saveScene("second-click")
print("after a second click on P3: " .. count() .. " wish(es)")
noErrors()
