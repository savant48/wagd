-- FL-05: packets of guildmates: a wishlist, an unknown command, unknown fields, garbage, a stranger. SYNC-02, SYNC-06..SYNC-10, ROS-09, PRIO-02.
wait(3)
local F = addon()
local now = G.GetServerTime()
local item = F.hints.HEAD[1]
local function wish(rev, extra)
    local v = { class = "PRIEST", main = "HEAL", updatedAt = now, equip = {}, tier = "000000", rev = rev,
        wishlist = { [item] = { p = 1, slot = "HEAD", at = now } } }
    for k, x in pairs(extra or {}) do v[k] = x end
    return v
end
local name = "Lyra Dawnwhisper"
record(name, "WISHLIST", name, wish(now * 1000), "WISH_UPD")
wait(1)
expect(F.db[name] and F.db[name].wishlist[item].p == 1, "the guildmate's wishlist is stored")
-- A future version: a new command, a new domain, new fields
receive(name, { c = "FROM_THE_FUTURE", d = "MOUNTS", k = "x", v = { rev = now * 1000 } })
record(name, "WISHLIST", name, wish(now * 1000 + 5000, { futureField = { a = 1 } }), "WISH_UPD")
wait(1)
expect(F.db[name] and F.db[name].rev == now * 1000 + 5000, "a record with unknown fields is accepted")
-- An older revision does not win
record(name, "WISHLIST", name, wish(now * 1000 + 10, { wishlist = {} }), "WISH_UPD")
wait(1)
expect(F.db[name] and F.db[name].wishlist[item], "an older revision is ignored")
-- Garbage, a cut packet, a stranger, somebody else's record
receive(name, "AAAA")
fire("CHAT_MSG_ADDON", "FGH1", "1~1~2~", "GUILD", name, "")
fire("CHAT_MSG_ADDON", "FGH1", "9~future~header", "GUILD", name, "")
record("Total Stranger", "WISHLIST", "Total Stranger", wish(now * 1000), "WISH_UPD")
record("Drunk Wolf", "WISHLIST", "Drunk Bear", wish(now * 1000), "WISH_UPD")
record("Drunk Wolf", "ROSTERS", "bad", { owner = "Drunk Wolf", core = {}, bench = {}, size = 10, name = "bad" }, "ROSTER_UPD")
wait(1)
expect(not F.db["Total Stranger"], "a stranger is ignored")
expect(not F.db["Drunk Bear"], "nobody writes another player's wishlist")
expect(not F.guild.db.ROSTERS.bad, "a Raider has no right to make a roster")
openAddon("Raids & Wishlist")
click("Demand")
wait(1)
draw()
saveScene("demand")
local log = G.RaidManagerForeverDB.errorLog or {}
print("errors logged for garbage: " .. #log)
for _, e in ipairs(log) do print(tostring(e.message)) end
