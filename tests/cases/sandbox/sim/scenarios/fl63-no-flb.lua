-- FL-63: the Forever Leveling BiS import is gone. A player who had it, with auto-sync on and the other addon
-- installed: wishes stay and can be changed, the old settings go, nothing asks anything. FLB-01, FLB-02.
local F = addon()
local H, db = F.hub, G.RaidManagerForeverDB
local calls = 0
G.ForeverLevelingBiS_API = setmetatable({ version = 9 }, { __index = function() calls = calls + 1 end })
local head, hands = F.hints.HEAD[1], F.hints.HANDS[1]
F.assign(head, "HEAD", 1)
F.assign(hands, "HANDS", 2)
db.flbBadges = true
db.flbSync = { ["Test Hero"] = { auto = true, skip = {}, imported = { [head] = { slot = "HEAD", p = 1 } },
    options = { source = "score", depth = 3, mode = "fill", overrides = {} } }, ["Old Twink"] = { auto = true } }
F.guild.initAlts(db)
expect(db.flbSync == nil and db.flbBadges == nil, "the old settings are gone")
expect(db.account.chars["Old Twink"] ~= nil, "the other character is still known")

local function shot(name) wait(.6) draw() expectNoText("FLB") expectNoText("Forever Leveling") saveScene(name) end
openAddon("Raids & Wishlist")
shot("browser")
fire("PLAYER_EQUIPMENT_CHANGED", 1, true)
wait(12)
expect(not G.RaidManagerForeverSyncAlert and not G.RaidManagerForeverSyncPopup, "a change of gear asks nothing")
expect(F.me.wishlist[head].p == 1 and F.me.wishlist[hands].p == 2, "the wishes stay")
click("My Character")
shot("my-character")
F.assign(head, "HEAD", 3)
expect(F.me.wishlist[head].p == 3, "an imported wish changes like any other")
openAddon("Settings")
shot("settings")
formRaid({ "Test Hero", "Lyra Dawnwhisper", "Drunk Wolf" })
wait(3)
H.setLanguage("uk")
H.w, H.h = 980, 500
H.draw()
click(F.T("Raids & Wishlist"))
click(F.T("Raid Browser"))
shot("browser-uk-min-raid")
expect(calls == 0, "the other addon is never asked")
noErrors()
