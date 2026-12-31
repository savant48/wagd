-- Windows that are built when first asked for: a script cut short, and an opening in a fight.
-- Runs after the smoke.lua stubs, once per MODE.
event("PLAYER_LOGIN")
local L,B=F.Loot,F.bonus
local fighting=false
InCombatLockdown=function() return fighting end
local failed,said={},{}
geterrorhandler=function() return function(e) failed[#failed+1]=tostring(e) end end
local say=F.say
F.say=function(text) said[#said+1]=text say(text) end
L.blocked=function() end
B.available=function() return true end

local run={started=1,raid="Onyxia's Lair",bosses={{at=1,name="Onyxia",drops={}}}}
local function archiveShown()
    local n=0
    for _,w in ipairs(frames) do if w.detail and w.state and w:visible() then n=n+1 end end
    return n
end

local function shown(name) return function() return _G[name] and _G[name]:IsShown() end end
local windows={
    table={name="RaidManagerForeverLootWindow",open=L.open,size=950000},
    bonus={name="RaidManagerForeverBonusWindow",open=L.openBonus,size=490000},
    history={open=function() L.openEvent(run) end,size=700000,shown=function() return archiveShown()==1 end},
}
-- Stops fn after so many Lua instructions, as the client stops a script by time. The hook
-- of a coroutine is its own, so it is set on every one started meanwhile.
local function cutAfter(steps,fn)
    local create=coroutine.create
    local stopped=false
    coroutine.create=function(body)
        local co=create(body)
        debug.sethook(co,function() debug.sethook(co) stopped=true error("script ran too long",0) end,"",steps)
        return co
    end
    local ok,err=pcall(fn)
    coroutine.create=create
    assert(ok,err)
    return stopped
end
local function stray(first)
    for i=first+1,#frames do
        local w=frames[i]
        if w.variant and w:visible() then return w.variant end
    end
    return nil
end

if MODE:find("^cut") then
    -- Every way to cut it short: nothing on the screen, one error, and the next click works.
    local which,share=MODE:match("^cut (%a+) (%d+)")
    local v=windows[which]
    if which=="history" then F.toggle() end
    local first=#frames
    -- The share is of the whole build, in percent.
    assert(cutAfter(math.floor(v.size*share/100),v.open),"the build was not cut: "..MODE)
    assert(#failed==1 and failed[1]:find("too long"),"one error is logged: "..#failed)
    assert(said[#said]=="The window could not be built. Open it again or type /reload.")
    assert(not stray(first),"left on the screen: "..tostring(stray(first)))
    assert(not L.visible())
    v.open()
    local w=_G[v.name]
    assert((v.shown or shown(v.name))() and #failed==1,"the next click opens a whole window")
    if which=="table" then
        assert(w.menu and not w.menu:IsShown() and w.give,"the drop-down menu is there and hidden")
        w.boss.scripts.OnClick(w.boss)
        w:Hide()
        assert(not L.visible())
    end
    return
end

if MODE=="fight" then
    for _,which in ipairs({"table","bonus"}) do
        local v=windows[which]
        fighting=true
        local before=#frames
        v.open()
        v.open()
        assert(#frames==before,"the click itself built "..which)
        local parts,largest=0,0
        for _=1,60 do
            local was=#frames
            advance(.25)
            if #frames>was then parts,largest=parts+1,math.max(largest,#frames-was) end
        end
        assert(#failed==0,failed[1])
        assert(_G[v.name]:IsShown(),which.." did not open by itself")
        assert(parts>=8 and largest<650,which..": "..parts.." parts, the largest "..largest)
        print("window opened in a fight: "..which..", "..parts.." parts, the largest "..largest.." OK")
        _G[v.name]:Hide()
        before=#frames
        v.open()
        assert(_G[v.name]:IsShown() and #frames==before,"built twice")
        _G[v.name]:Hide()
        fighting=false
    end
    -- The history of an event lies in a dialog of the main window.
    F.toggle()
    fighting=true
    L.openEvent(run)
    assert(archiveShown()==0)
    for _=1,40 do advance(.25) end
    assert(#failed==0,failed[1])
    assert(archiveShown()==1,"the history did not open by itself")
    print("event loot opened in a fight OK")
    return
end

if MODE=="fight, closed" then
    -- The main window was closed before the history was ready: nothing comes up.
    F.toggle()
    fighting=true
    L.openEvent(run)
    F.toggle()
    assert(not F.mainVisible())
    for _=1,40 do advance(.25) end
    assert(#failed==0 and archiveShown()==0 and not F.mainVisible())
    fighting=false
    F.toggle()
    L.openEvent(run)
    assert(archiveShown()==1)
    print("event loot asked for and closed at once: stays closed OK")
    return
end

if MODE=="fight ends" then
    -- Half of the parts are there: a click out of the fight finishes the window at once.
    fighting=true
    L.open()
    advance(1)
    assert(not L.visible() and not RaidManagerForeverLootWindow:IsShown())
    fighting=false
    L.open()
    assert(L.visible() and #failed==0)
    L.hideTable()
    advance(10)
    assert(not L.visible(),"the queued click opened it again")
    print("window asked in a fight that ended: opens once OK")
    return
end

if MODE=="small" then
    -- The small ones have no parts: they are hidden from the first line, and kept when whole.
    local builders,seen={},{}
    local function look(fn,depth)
        if seen[fn] or depth>12 then return end
        seen[fn]=true
        for i=1,60 do
            local name,value=debug.getupvalue(fn,i)
            if not name then break end
            if type(value)=="function" then
                local file=debug.getinfo(value,"S").short_src:match("([^/]+)%.lua$")
                if name:find("^build") and file then builders[file.."."..name]=value end
                look(value,depth+1)
            end
        end
    end
    for _,module in ipairs({F.lfg,F.guild.invites,L}) do
        for _,fn in pairs(module) do if type(fn)=="function" then look(fn,1) end end
    end
    local make,style=CreateFrame,F.ThemeManager.skin
    -- Cut at the first thing painted.
    local function cut(fn,...)
        local top
        CreateFrame=function(kind,name,parent)
            local f=make(kind,name,parent)
            if name then top=f end
            return f
        end
        F.ThemeManager.skin=function() error("script ran too long",0) end
        local ok=pcall(fn,...)
        CreateFrame,F.ThemeManager.skin=make,style
        assert(not ok and top,"not cut")
        assert(not top.shown,"left on the screen")
    end
    cut(assert(builders["LFG.buildPopup"]))
    cut(assert(builders["Invites.buildPopup"]))
    cut(assert(builders["LootUI.buildCard"]),1)
    cut(F.askMark)
    F.quick.wanted=function() return true end
    cut(F.quick.update)
    F.quick.update()
    assert(RaidManagerForeverQuickPanel:IsShown() and RaidManagerForeverQuickPanel.built)
    print("small windows cut short: hidden, whole the next time OK")
end
