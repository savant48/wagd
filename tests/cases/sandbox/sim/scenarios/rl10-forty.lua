-- RL-10: Onyxia with 40 players and long names: pages, order, the head with its reward, votes and rolls, the table of one page of ten.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(40, { master = me, strangers = { "Maximilianus Thunderbrewer", "Wilhelminaxx Ironfoundersson" } })
raidEvent("Onyxia's Lair", { size = 40, core = raid })
local function wants(name, class, head, reward, p)
    record(name, "WISHLIST", name, { class = class, equip = {}, tier = "000000", updatedAt = G.GetServerTime(),
        wishlist = { [head] = { slot = "OTHER", p = p, link = reward }, [reward] = { slot = F.slot(reward), p = p, link = head } } }, "WL_OPS")
end
wants(raid[2], "WARRIOR", 18422, 18404, 1)
wants(raid[3], "PRIEST", 18422, 18406, 2)
wait(1)
enterRaid("Onyxia's Lair", 249, { size = 40 })
lockout("Onyxia's Lair", 249, 77)
bossDies(1084, "Onyxia")
openLoot({ 18422, 279031, 18205, 17068 })
click("Loot Table") wait(.3)
click("Start all") wait(1)
saveScene("01-forty-start")
local b = L.run.bosses[1]
expect(#L.rows(b.drops[1]) == 40, "every raider has a row")
for i = 2, 40 do
    -- Need is for P1 only: the P2 player answers Upgrade.
    local a = i == 2 and 1 or i == 3 and 2 or i % 3 + 2
    voteFrom(raid[i], b.wire, { { 18422, 1, a, i <= 3 and i - 1 or nil, 17068, 0 }, { 18205, 1, 4 } })
end
wait(.5)
click("Roll") wait(.3)
expect(not b.drops[1].rolled, "I have not answered: the first click only warns")
click("Roll now") wait(.5)
saveScene("02-forty-rolled")
local rows = L.rows(b.drops[1])
for i = 1, 4 do print(i, rows[i].name, rows[i].answer, rows[i].p, rows[i].roll, rows[i].reward) end
expect(rows[1].name == raid[2] and rows[1].reward == 18404 and rows[2].reward == 18406, "P1, then P2, each with the reward")
print("R packet length", #sentRaid("R")[1])
for _ = 1, 3 do click(">") wait(.2) end
saveScene("03-forty-last-page")
expectText("31 - 40")
for n in pairs(b.drops[1].rows) do expect(#n > 0) end
noErrors()
