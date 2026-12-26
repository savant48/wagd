-- FL-13: the real Forever Leveling BiS, when RMF_FLB names its folder; without it, no Import FLB button. FLB-01, FLB-02.
setProfile({ level = 60 })
openAddon("Raids & Wishlist")
if not G.ForeverLevelingBiS_API then
    expectNoText("Import FLB")
    print("FLB is not loaded: only the state without it was checked")
else
    print("FLB is loaded")
    click("Import FLB")
    wait(4)
    draw()
    saveScene("preview")
    local before = 0
    for _ in pairs(addon().me.wishlist) do before = before + 1 end
    expect(before == 0, "a preview changes nothing before Apply Import")
end
noErrors()
