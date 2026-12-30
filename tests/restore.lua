-- A character's own data on another PC: the guild's copy must survive the login and is offered back.
-- Runs on the clients and clock of live.lua: run.py gives them, the client stubs and the released versions.
local function testRestore()
    local me,p1,p2=names.raid1,names.raid2,names.raid3
    guild="Alpha"
    local on,gear,fight={},0,false
    GetNumGuildMembers=function() return 3,3,3 end
    GetGuildRosterShowOffline=function() return true end
    GetGuildRosterInfo=function(i)
        local n=names["raid"..i]
        return n.."-Forever","Member",i==1 and 2 or i-2,60,nil,nil,nil,nil,on[n] or false,nil,"MAGE"
    end
    GetInventoryItemID=function(_,slot) return slot==5 and gear or 0 end
    InCombatLockdown=function() return fight end
    local function deep(t)
        if type(t)~="table" then return t end
        local r={}
        for k,v in pairs(t) do r[k]=deep(v) end
        return r
    end
    -- What is on the wire is not shared between the clients.
    C_EncodingUtil.SerializeCBOR=function(p)
        packets[#packets+1]=deep(p)
        return tostring(#packets)..string.rep("A",p.v and 300 or 0)
    end
    C_EncodingUtil.DeserializeCBOR=function(x) return deep(packets[tonumber(x:match("^%d+"))]) end
    local function reset()
        if RaidManagerForeverRestorePopup then RaidManagerForeverRestorePopup:Hide() end
        for _,f in ipairs(frames) do f.events=nil end
        clients={}
        advance(120)
        for fn in pairs(pumps) do pumps[fn]=nil end
        on,gear,fight,denied={},0,false,false
    end
    local function scan() for _,c in ipairs(clients) do active=c c.guild.scan() end end
    local function fresh() return {language="en",settings={}} end
    -- As at PLAYER_LOGIN and PLAYER_ENTERING_WORLD.
    local function start(n,root,db,record,reload)
        local player=names.player
        names.player,on[n]=n,true
        local c=client(n,root,db or fresh())
        c.captureError=function(e) error(e,0) end
        c.me=record or {updatedAt=0,equip={},wishlist={},class="MAGE"}
        c.db[n],c.bank=c.me,{}
        active=c
        c.guild.scan()
        c.me.equip=c.equipment("player")
        c.changed()
        c.guild.events.PLAYER_ENTERING_WORLD(not reload,reload)
        scan()
        names.player=player
        return c
    end
    local function out(c)
        for i=#clients,1,-1 do if clients[i]==c then table.remove(clients,i) end end
        on[c.name]=nil
        scan()
        tick(1)
        advance(120)
    end
    local function back(c) clients[#clients+1]=c on[c.name]=true scan() end
    local slots={"HEAD","CHEST","LEGS"}
    local function wish(c,n) for i=1,n do c.me.wishlist[c.hints[slots[i]][1]]={slot=slots[i],p=1} end c.changed() end
    local function size(t) local n=0 for _ in pairs(t or {}) do n=n+1 end return n end
    local function held(c) local v=c.guild.db.WISHLIST[me] return v and size(v.wishlist),v end
    local function popup() return RaidManagerForeverRestorePopup and RaidManagerForeverRestorePopup:IsShown() end
    local function press(c,text)
        for i=#frames,1,-1 do
            local w=frames[i]
            if w:visible() and w.scripts.OnClick and w.label and w.label.value==text then active=c w.scripts.OnClick(w,"LeftButton") return end
        end
        error("no button "..text)
    end
    local function said(text)
        for _,w in ipairs(frames) do if w:visible() and tostring(w.value or ""):find(text,1,true) then return true end end
    end
    -- A full character on the first PC, known to everyone who is online.
    local function full()
        local a=start(me)
        tick(30)
        a.me.main,a.me.off,a.me.note="HEAL","RDD","hello"
        a.me.got={[279493]=GetServerTime()}
        wish(a,3)
        tick(15)
        return a
    end

    -- An empty PC, guild members of every kind.
    for _,v in ipairs({{"this version"},{"1.4.19",RELEASED_ADDON},{"1.0.9",LAST_ADDON},{"1.0.0",OLD_ADDON}}) do
        reset()
        local b=start(p1,v[2])
        out(full())
        assert(held(b)==3,v[1])
        local a=start(me)
        for i=1,45 do tick(1) assert(held(b)==3,v[1]..": the copy is safe after "..i.." s") if popup() then break end end
        assert(popup(),v[1]..": the question")
        assert(said("Your guild has saved data of this character.") and said("From "..p1),v[1]..": from whom")
        assert(size(a.me.wishlist)==0,"nothing is taken before the answer")
        tick(60)
        assert(held(b)==3 and size(a.me.wishlist)==0,v[1]..": it waits for the answer")
        press(a,"Import")
        assert(not popup() and size(a.me.wishlist)==3 and a.me.main=="HEAL" and a.me.off=="RDD" and a.me.note=="hello" and a.me.got[279493])
        tick(20)
        local n,record=held(b)
        assert(n==3 and record.rev==a.guild.db.WISHLIST[me].rev and not next(a.guild.db.dirty),v[1]..": the new revision arrived")
        wish(a,1) a.assign(a.hints.HEAD[1]) tick(15)
        assert(held(b)==2,v[1]..": later changes travel as usual")
        -- The next login asks nothing.
        local db,rec=RaidManagerForeverDB,a.me
        out(a)
        a=start(me,nil,db,deep(rec)) tick(45)
        assert(not popup() and held(b)==2 and not a.guild.db.ownBase,v[1]..": no second question")
    end

    -- A PC with an old list and other gear on: the newer copy wins only by consent.
    for _,answer in ipairs({"Import","Not now","X"}) do
        reset()
        local b=start(p1)
        local db=fresh()
        local a=start(me,nil,db)
        tick(30) wish(a,1) tick(15)
        local oldDB,oldMe=deep(db),deep(a.me)
        wish(a,3) tick(15)
        out(a)
        assert(held(b)==3)
        gear=77
        fight=true
        a=start(me,nil,oldDB,oldMe) tick(45)
        assert(held(b)==3 and not popup(),"no window in a fight")
        fight=false tick(2)
        assert(popup() and said("Your guild has newer data of this character.") and said("This PC: "))
        -- /reload while the window is open: the check starts again, nothing has leaked.
        RaidManagerForeverRestorePopup:Hide()
        out(a)
        a=start(me,nil,deep(oldDB),deep(a.me),true) tick(45)
        assert(popup() and held(b)==3,"the question survives /reload")
        press(a,answer) tick(20)
        if answer=="Import" then
            assert(size(a.me.wishlist)==3 and held(b)==3 and not a.restore.kept())
        else
            assert(size(a.me.wishlist)==1 and held(b)==1,"the list of this PC stays and is published")
            local copy=a.restore.kept()
            assert(copy and size(copy.v.wishlist)==3 and copy.from==p1,"the copy is kept")
            local kept,rec=RaidManagerForeverDB,deep(a.me)
            out(a)
            a=start(me,nil,kept,rec) tick(45)
            assert(not popup() and a.restore.kept(),"the same copy is not offered twice")
            active=a a.restore.show(a.restore.kept()) press(a,"Import") tick(20)
            assert(size(a.me.wishlist)==3 and held(b)==3 and not a.restore.kept())
        end
        assert(select(2,held(b)).equip[5]==77,"gear is always the live one")
    end

    -- Two copies of different age: the newest one is offered, whoever answers first.
    for _,order in ipairs({1,2}) do
        reset()
        local b,c=start(p1),start(p2)
        local a=start(me)
        tick(30) wish(a,2) tick(15)
        local late=order==1 and b or c
        out(late)
        wish(a,3) tick(15) out(a)
        back(late)
        clients={late,late==b and c or b}
        a=start(me) tick(45)
        assert(popup() and said("3  "),"the newest of two")
        press(a,"Import") tick(20)
        assert(size(a.me.wishlist)==3 and held(b)==3 and held(c)==3)
    end

    -- Nobody has a copy, or nobody is there: no question. An empty record waits for someone to
    -- answer and then for the member who does have the copy.
    do
        reset()
        local b=start(p1)
        out(full()) out(b)
        local a=start(me) tick(90)
        assert(not popup() and a.restore.holding(),"alone in the guild with nothing to show")
        back(b) tick(45)
        assert(held(b)==3 and popup(),"the member who came later has the copy")
        press(a,"Import") tick(20)
        assert(held(b)==3)
        reset()
        b=start(p1)
        a=start(me) tick(45)
        assert(not popup() and not a.restore.holding() and held(b)==0,"a new character is published")
        wish(a,2) tick(15)
        assert(held(b)==2)
        -- Cleared by hand: old copies are not offered.
        for id in pairs(a.me.wishlist) do a.me.wishlist[id]=nil end
        local old=deep(b.guild.db.WISHLIST[me])
        a.changed() tick(15)
        local db,rec=RaidManagerForeverDB,deep(a.me)
        out(a)
        b.guild.db.WISHLIST[me]=old
        a=start(me,nil,db,rec) tick(45)
        assert(not popup() and held(b)==0,"cleared on purpose")
        -- A solo player's list without anyone to ask is released.
        reset()
        a=start(me,nil,nil,{updatedAt=5,equip={},wishlist={},class="MAGE",main="HEAL"}) wish(a,2) tick(5)
        b=start(p1) tick(45)
        assert(held(b)==2)
    end

    -- The guild was already emptied by another PC: the PC with the list repairs it silently.
    do
        reset()
        local b=start(p1)
        local db=fresh()
        local a=start(me,nil,db) tick(30) wish(a,3) tick(15)
        out(a)
        local v=b.guild.db.WISHLIST[me]
        v.wishlist,v.rev={},GetServerTime()*1000
        a=start(me,nil,db,deep(a.me)) tick(50)
        assert(not popup() and held(b)==3,"the empty copy gives way")
    end

    -- Forged packets: nothing changes without Import, broken records are not even offered.
    do
        reset()
        local b=start(p1)
        local a=start(me)
        tick(2)
        local function forge(v,c)
            active=b
            v.rev,v.by,v.updatedAt,v.class,v.equip=GetServerTime()*1000+5000,v.by or me,1,"MAGE",{}
            b.guild.message({c=c or "OWN_COPY",d="WISHLIST",k=me,v=v},me)
        end
        forge({wishlist={[279493]={slot="HEAD",p=1}}})
        tick(3)
        assert(not a.guild.db.ownCopy and size(a.me.wishlist)==0)
        active=b
        for _,p in ipairs({{c="OWN_ASK"},{c="OWN_HAVE",o=me},{c="OWN_HAVE",o=me,r=1e18,w=true},{c="OWN_GET"},{c="OWN_NEW",x={}}}) do
            b.guild.message(p) b.guild.message(p,me)
        end
        tick(45)
        assert(not popup(),"a copy nobody asked for is not offered")
        -- A list that breaks the limits loses what does not fit.
        local head=a.hints.HEAD
        local list=a.restore.rows({wishlist={[head[1]]={slot="HEAD",p=1},[head[2]]={slot="HEAD",p=1},[999]={slot="HEAD",p=1}},rev=1})
        assert(list[1][3]:find("^1 "),list[1][3])
    end

    -- Released clients skip the new messages: an error in them would stop this run.
    for _,root in ipairs({RELEASED_ADDON,LAST_ADDON,OLD_ADDON}) do
        reset()
        local b,c=start(p1,root),start(p2)
        out(full())
        local a=start(me)
        for _=1,45 do tick(1) if popup() then break end end
        press(a,"Import") tick(20)
        assert(held(b)==3 and held(c)==3,"old and new members keep the same record")
    end

    -- Both languages and the Settings entry.
    do
        reset()
        local b=start(p1)
        out(full())
        local a=start(me)
        a.language="uk"
        tick(45)
        assert(popup() and said("Повернути мої дані") and said("порожньо"))
        press(a,"Не зараз")
        a.language="en"
        active=a
        a.openSettings() advance(1)
        assert(said("Import saved copy"))
        press(a,"Import saved copy")
        press(a,"X")
        assert(a.restore.kept() and not popup(),"closing the window opened from Settings keeps the copy")
    end
    reset()
    print("Own data from the guild: empty and outdated PC, consent, newest of several, offline holders, /reload, forged copies, 1.4.19, 1.0.9 and 1.0.0 OK")
end
testRestore()
