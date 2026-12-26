-- RL-11: 20 players, two identical items and two tier tokens: separate rows, votes, rolls and winners; class auto pass.
openAddon()
slash("/rmf")
local F, W = addon(), rmfWorld
local L, me = F.Loot, W.me
local raid = raidOf(20, { master = me })
enterRaid("Hyjal Summit", 2950, { size = 20 })
lockout("Hyjal Summit", 2950, 88)
bossDies(4001, "The Wild King")
openLoot({ 279026, 279026, 279025, 278481 })
click("Loot Table") wait(.3)
click("Start all") wait(1)
local b = L.run.bosses[1]
expect(#b.drops == 4 and b.drops[1].copy == 1 and b.drops[2].copy == 2, "copies are numbered")
for _, m in ipairs({ { 2, 1, 1 }, { 6, 2, nil }, { 9, 2, nil } }) do -- warrior P1, shaman upgrade, warlock upgrade
    voteFrom(raid[m[1]], b.wire, { { 279026, 1, m[2], m[3] }, { 279026, 2, 3 }, { 279025, 1, 4 } })
end
wait(.5)
local autos = {}
for _, r in ipairs(L.rows(b.drops[1])) do if r.auto then autos[r.class] = true end end
local list = {} for c in pairs(autos) do list[#list + 1] = c end table.sort(list)
print("auto pass on the Harbinger token before their packets: " .. table.concat(list, " "))
saveScene("01-token-votes")
click("#1") wait(.3)
saveScene("02-drop-menu")
click("#2") wait(.3)
click("Roll") wait(.3)
expect(b.drops[2].rolled and not b.drops[1].rolled, "the second copy rolls alone")
L.select(L.run, b, b.drops[1])
wait(.2)
click(raid[2]) click("Give Loot") wait(.2) click("Confirm give") wait(.3)
receivesLoot(raid[2], 279026, 1)
wait(3)
L.select(L.run, b, b.drops[2]) wait(.2)
click(raid[6]) click("Give Loot") wait(.2) click("Confirm give") wait(.3)
receivesLoot(raid[6], 279026, 2)
wait(.5)
expect(b.drops[1].winner == raid[2] and b.drops[2].winner == raid[6], "each copy has its own winner")
saveScene("03-both-given")
-- The same player wins both copies within two seconds.
openLoot({ 279026, 279026 }, 99)
noErrors()
