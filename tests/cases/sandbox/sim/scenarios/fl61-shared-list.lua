-- FL-61: a wishlist shared in chat opens in Gear Check with that player chosen: a guildmate, a stranger and
-- without a guild; one's own link; a click in Demand; back; Export. My Character is always me. CHAT-11 to CHAT-14.
wait(3)
local F = addon()
local H, N = F.hub, F.nav
local now = G.GetServerTime()
local class = F.tierClasses.WARRIOR
local wolf, pug, lyra = "Drunk Wolf", "Pug Stranger", "Lyra Dawnwhisper"
local wish = F.hints.LEGS[1]
local function shot(name) wait(.5) draw() saveScene(name) end
local function at() return F.raidPlace.id() end
F.assign(F.hints.HEAD[2], "HEAD", 1)
F.assign(F.hints.CHEST[1], "CHEST", 2)
record(lyra, "WISHLIST", lyra, { class = "PRIEST", main = "HEAL", updatedAt = now - 7200, tier = "000000", rev = now * 1000,
    equip = { [5] = F.hints.CHEST[1] }, wishlist = {} }, "WISH_UPD")
wait(1)
formRaid({ F.name, lyra, wolf, pug })
wait(1)

-- The line goes through the game's own chat filters, as a raid message does.
local function shares(name, seconds)
    local gear = {}
    for i = 1, 19 do gear[i] = 0 end
    for i, slot in ipairs({ 1, 3, 10, 7, 8, 5 }) do gear[slot] = class[1][i] or 0 end
    local text = "!FWL:" .. F.pack({ class = "WARRIOR", updatedAt = now + seconds, tier = "000000", equip = gear,
        wishlist = { [wish] = { slot = F.slot(wish), p = 1 }, [F.hints.HEAD[2]] = { slot = "HEAD", p = 2 } } }, true)
    local _, link = G.ChatFrameUtil.ProcessMessageEventFilters(G.ChatFrame1, "CHAT_MSG_RAID", text, name,
        "", "", name, "", 0, 0, "", 0, 1)
    expect(link and link:find("Updated Wishlist: " .. name, 1, true), "the chat shows a link for " .. name)
    return function()
        G.SetItemRef(link:match("|H(.-)|h"), link, "LeftButton", G.ChatFrame1)
        wait(1)
        draw()
    end
end
local own = F.pack(F.me, true)
local openWolf, openPug, openOwn = shares(wolf, 10), shares(pug, 20), shares(F.name, 30)
expect(F.pack(F.me, true) == own and F.db[F.name] == F.me, "nobody's list replaces mine")

openAddon("Raids & Wishlist")
if find("Water orders") then click("No") wait(.5) end -- the mage's question lies over the page
click("My Character") wait(.5)
expect(at() == "1:2", "my page")
shot("mine")
openWolf()
expect(at() == "1:5:" .. wolf, "the guildmate is chosen in Gear Check")
shot("guildmate")
slash("/rmf") wait(.5) slash("/rmf") wait(.5)
expect(at() == "1:5:" .. wolf, "opened again on the same player")
openPug()
expect(at() == "1:5:" .. pug, "the stranger is chosen in Gear Check")
expectNoText("My character")
shot("stranger")
click("Export Wish List") wait(.5)
expect(find("Export Wish List   •   " .. pug), "the export is of the player on screen")
shot("export")
click("Done") wait(.5)
click(lyra) wait(.5) click(pug) wait(.5)
expect(at() == "1:5:" .. pug, "the stranger stays in the list")
click(N.buttons[-1]) wait(.5)
expect(at() == "1:5:" .. wolf, "back to the first player")
click(N.buttons[-1]) wait(.5)
expect(at() == "1:2", "back to my page")

H.go(9) wait(.5)
openOwn()
expect(at() == "1:2", "my own link opens my page")

F.showLoot("Selected item", { wish }, wish) wait(.5)
local demand = at()
click(wolf) wait(.5)
expect(at() == "1:5:" .. wolf, "Demand opens Gear Check too")
click(N.buttons[-1]) wait(.5)
expect(at() == demand, "back to Demand")
click("My Character") wait(.5)
expect(at() == "1:2", "My Character is mine")

-- The smallest window, big text, Ukrainian.
F.ThemeManager.setTextSize("big") H.setLanguage("uk") wait(.5)
G.RaidManagerForeverDB.layout = { width = 980, height = 500, chat = 190 }
H.w, H.h, H.chatW, H.chat = 980, 500, 190, true
H.close() H.draw() F.fitMain() wait(.5)
openPug()
shot("small-uk")
F.ThemeManager.setTextSize("normal") H.setLanguage("en") wait(.5)

rmfWorld.guild = nil
guildChanged()
wait(2)
shares(pug, 40)()
expect(at() == "1:5:" .. pug, "the same without a guild")
expectNoText("You are not in a guild.")
shot("no-guild")
noErrors()
