-- FL-06: the game blocks addon messages: Paused, In queue, then everything leaves. SYNC-04, SYNC-05.
openAddon("Raids & Wishlist")
wait(20)
local F = addon()
lockdown(true)
wait(2)
expect(F.guild.status() == "Paused", "nothing to send: Paused, got " .. tostring(F.guild.status()))
expectText("Paused")
local before = #rmfWorld.sent
click("P1")
wait(12)
expect(F.guild.status() == "Queue", "a change waits: Queue, got " .. tostring(F.guild.status()))
expectText("In queue")
expect(#rmfWorld.sent == before, "nothing left during the block")
saveScene("queued")
lockdown(false)
wait(12)
expect(#rmfWorld.sent > before, "the change left after the block")
expect(F.guild.status() ~= "Queue" and F.guild.status() ~= "Paused", "no held state: " .. tostring(F.guild.status()))
-- A throttle code keeps the packet
before = #rmfWorld.sent
rmfWorld.code = 3
click("P2")
wait(12)
expect(#rmfWorld.sent == before, "a throttled send does not count")
rmfWorld.code = 0
wait(30)
expect(#rmfWorld.sent > before, "and is repeated later")
noErrors()
