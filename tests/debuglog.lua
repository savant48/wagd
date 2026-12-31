-- The debug log. Runs after the smoke.lua stubs, with the addon loaded and logged in.
local D=F.DebugLog
RaidManagerForeverLog=nil
event("ADDON_LOADED","RaidManagerForever")
event("PLAYER_LOGIN")
local store=RaidManagerForeverLog
assert(type(store)=="table" and store.v==1 and store.main and store.net,"the saved table is its own")
assert(RaidManagerForeverDB.main==nil and RaidManagerForeverDB.debugLog==nil)
D.clear()
local function last(name) local r=store[name] return r[r.at] end
local function has(text) return D.report(nil,100000):find(text,1,true)~=nil end

-- A line: tenths of a second, code, values. Nothing raw can break it.
F.log("LOOT","given","Savant Moltenmind",18814,nil,true)
assert(last("main"):match("^%d+|LOOT|given|Savant Moltenmind|18814|%-|true$"),last("main"))
F.log("X","a|b\nc")
assert(last("main"):match("|a/b/c$"))
local savedSecret=issecretvalue
issecretvalue=function(v) return v=="hidden" end
F.log("X","hidden",1)
assert(last("main"):match("|<secret>|1$"))
issecretvalue=savedSecret
F.log("X",("я"):rep(200))
assert(#last("main")<200 and last("main"):sub(-2)=="я","cut between letters")
F.log("X",{})

-- The ring: the oldest goes, the order stays; sync has a ring of its own.
D.clear()
F.log("LOOT","precious")
for i=1,2500 do F.logNet("IN","SYNC_DATA "..i,"Anna Reed",10) end
assert(#store.net==2000 and has("precious"),"sync pushed out the loot")
D.clear()
for i=1,4100 do F.log("N",i) end
assert(#store.main==4000 and store.main.at==100)
local text=D.report(nil,100000)
assert(not text:find("N  100\n",1,true) and text:find("N  101\n",1,true) and text:match("N  4100$"))
assert(select(2,D.report())==1500 and D.report():find("Older lines left out: 2500",1,true) and D.report():match("N  4100$"))

-- Repeats within five seconds are one line.
D.clear()
for _=1,42 do F.logNet("IN","SYNC_DATA WISHLIST","Anna Reed",100) end
F.logNet("IN","SYNC_DATA WISHLIST","Bjorn Ashe",100)
F.logNet("IN","SYNC_DATA WISHLIST","Anna Reed",100)
assert(#store.net==2 and has("SYNC_DATA WISHLIST  Anna Reed  x43  4300B"),D.report())
advance(6)
F.logNet("IN","SYNC_DATA WISHLIST","Anna Reed",100)
assert(select(2,D.report():gsub("SYNC_DATA WISHLIST  Anna Reed",""))==2,"after five seconds a new line")

-- /reload: the order survives a full ring, lines written before the load are kept.
D.clear()
for i=1,4100 do F.log("N",i) end
local copy={v=1,main={at=store.main.at},net={at=0}}
for i,v in ipairs(store.main) do copy.main[i]=v end
RaidManagerForeverLog=copy
D.attach()
store=RaidManagerForeverLog
assert(store~=copy and store.main.at==4000 and store.main[4000]:match("|N|4100$"))
F.log("AFTER")
assert(has("AFTER"))
-- Damaged data does no harm.
for _,bad in ipairs({5,{main=3,net="x"},{main={at="?",1,{},"100|OLD"}}}) do
    RaidManagerForeverLog=bad
    D.attach()
    store=RaidManagerForeverLog
    F.log("ALIVE")
    assert(has("ALIVE"))
end

-- Period, mark, off.
D.clear()
F.log("OLD") advance(20*60) F.log("NEW")
assert(has("OLD") and not D.report(15):find("OLD",1,true) and D.report(15):find("NEW",1,true) and D.report(60):find("OLD",1,true))
SlashCmdList.RAIDMANAGERFOREVER("mark Water WAS given")
assert(has("MARK  Water WAS given"))
D.setEnabled(false)
assert(RaidManagerForeverDB.debugLog==false and not D.enabled())
local n=D.count()
F.log("X") F.logNet("X") event("PLAYER_REGEN_DISABLED")
assert(D.count()==n and not D.mark("x"))
RaidManagerForeverLog=nil D.attach() store=RaidManagerForeverLog
assert(not D.enabled(),"off survives /reload")
D.setEnabled(true)
assert(RaidManagerForeverDB.debugLog==nil and D.enabled())

-- Surroundings; a simulated raid is marked.
D.clear()
event("PLAYER_REGEN_DISABLED") event("PLAYER_REGEN_ENABLED")
event("PLAYER_ENTERING_WORLD",true,false)
assert(has("FIGHT  start") and has("FIGHT  end") and has("START  login") and has("ZONE"))
F.preview={} F.log("LOOT","test") F.preview=nil
assert(has("LOOT*  test"))
F.captureError("Interface/AddOns/RaidManagerForever/Core.lua:1: made up")
assert(has("ERROR  LUA  Core.lua:1  made up"))

-- The window in both languages, clearing in two clicks, a mark from it.
local H=F.hub
local function find(label)
    for _,w in ipairs(H.dialog.pool.button) do if w:visible() and w.label and w.label.value==label and w.scripts.OnClick then return w end end
end
local function click(label) local w=assert(find(label),label) w.scripts.OnClick(w,"LeftButton") end
for _,lang in ipairs({"uk","en"}) do
    F.language=lang
    F.openSettings()
    SlashCmdList.RAIDMANAGERFOREVER("log")
    assert(find(F.T("Evening")) and find(F.T("Select all")))
    local box=H.dialog.scrolls.debugLog.editor
    assert(box:GetText()==box.report and box.report:find("RaidManagerForever Debug Log",1,true))
    click(F.T("15 min")) click(F.T("Evening"))
    click(F.T("Add mark"))
    for _,w in ipairs(H.dialog.pool.field) do if w:visible() then w:SetText("from the window") end end
    click(F.T("Add mark"))
    assert(has("MARK  from the window"))
end
click("Clear") assert(D.count()>0) click("Confirm clear") assert(D.count()==0)

-- The button in Settings: only when something was written, marked or not, even with the log off.
F.language="en"
local function row()
    for _,w in ipairs(frames) do if w:visible() and w.label and w.label.value=="Debug Log" and w.scripts.OnClick then return w end end
end
F.openSettings()
D.setEnabled(false) D.clear() H.redraw()
assert(row().enabled==false,"nothing to take")
D.setEnabled(true) H.redraw()
assert(row().enabled~=false,"a line without a mark is enough")
D.setEnabled(false) H.redraw()
assert(row().enabled~=false,"what was kept can be taken with the log off")
D.setEnabled(true)

-- Speed: a line must stay cheap in a fight. A generous limit, for slow machines.
local t=os.clock()
for i=1,20000 do F.log("LOOT","answer","Savant Moltenmind",i,"Need") end
assert(os.clock()-t<1,"logging is slow")
print("debug log: rings, repeats, reload, damaged data, secrets, off, marks, window and speed OK")
