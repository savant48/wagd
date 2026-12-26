-- FL-14: Join in the invite popup while the main window is open. Case INV-02. Look at the saved scene: the main
-- window is drawn over the popup (both are DIALOG); only the game shows whether a player sees the same.
openAddon("Home")
local F = addon()
local now, lyra, me = G.GetServerTime(), "Lyra Dawnwhisper", addon().name
record(lyra, "ROSTERS", lyra .. ":2", { owner = lyra, name = "Night", size = 10, core = { lyra, me }, bench = {} }, "ROSTER_UPD")
record(lyra, "EVENTS", lyra .. ":3", { owner = lyra, roster = lyra .. ":2", title = "Night raid", raid = "Barrow Deeps", size = 10,
    invites = { [lyra] = "HEAL", [me] = "RDD" }, startTs = now + 1800, endTs = now + 9000 }, "EVENT_CREATE")
wait(1)
F.guild.rsvp({ id = lyra .. ":3" }, "Confirmed")
wait(1)
expect(F.guild.db.EVENTS["r:" .. lyra .. ":3:" .. me], "my answer is saved")
record(lyra, "EVENTS", "i:" .. lyra .. ":3", { event = lyra .. ":3", active = true, rl = lyra, ts = now, expiresAt = now + 2700 }, "INVITE")
wait(1.5)
local popup, main = G.RaidManagerForeverInvitePopup, G.RaidManagerForeverWindow
expect(popup and popup:IsShown(), "the popup is shown")
saveScene("popup")
if popup and popup:IsShown() then
    local join
    local function look(f)
        for _, child in ipairs({ f:GetChildren() }) do
            if child:GetObjectType() == "Button" then
                for _, r in ipairs({ child:GetRegions() }) do
                    if r:GetObjectType() == "FontString" and r:GetText() == "Join" then join = child end
                end
            end
            look(child)
        end
    end
    look(popup)
    expect(popup:GetBottom() < main:GetTop(), "the two windows overlap on this screen")
    click(join)
    wait(3)
    expect(#sentPackets("INV_REQ") == 1, "Join asks the raid leader once")
end
noErrors()
