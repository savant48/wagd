local _, F = ...
-- Warlock summons in a raid group. A warlock who agrees takes requests; every client in the
-- raid keeps the same queue from the raid's addon messages, and a warlock who starts on a
-- player claims them, so two warlocks never summon the same one. Nothing runs inside an
-- instance. The cast itself is always the warlock's click on a secure button.
local T,U=F.T,F.ui
local M=U.M
local S={}
F.summon=S

-- When the addon itself asks a mage (water) or a warlock (summon) to take orders. The first
-- choice is the default. Starting by hand is always possible.
local CHOICES={
    water={{"group","In any group"},{"raid","Only in a raid"},{"guild","Only with a guildmate in the group"},
        {"raidguild","Only in a raid with guildmates"},{"never","Never"}},
    summon={{"raid","In every raid"},{"raidguild","Only in a raid with guildmates"},{"never","Never"}},
}
local function guildmate()
    for name in pairs(F.roster) do
        if name~=F.name and F.guild.members[name] then return true end
    end
    return false
end
F.asks={}
function F.asks.list(kind) return CHOICES[kind] end
function F.asks.get(kind)
    local chosen=(F.guild.settings or {})[kind.."When"]
    for _,v in ipairs(CHOICES[kind]) do if v[1]==chosen then return chosen end end
    return CHOICES[kind][1][1]
end
function F.asks.set(kind,value)
    F.guild.settings[kind.."When"]=value~=CHOICES[kind][1][1] and value or nil
end
function F.asks.now(kind)
    local when=F.asks.get(kind)
    if when=="never" or when~="group" and when~="guild" and not IsInRaid() then return false end
    return when=="group" or when=="raid" or guildmate()
end

local PREFIX="RMFSum"
local SPELLS={[698]=true,[1229506]=true}
local SHARD=6265
local ICON="Interface\\Icons\\Spell_Shadow_Twilight"
local ROWS=12
-- Seconds: repeat of my state, silence that ends a peer's entry, a "123" entry, a claim
-- without a cast, a claim without a repeat, an offer (the game's dialog lasts two minutes),
-- and how long after joining a warlock's answer still counts as "already accepting".
local BEAT,QUIET,CHAT_TTL,GRACE,CLAIM_QUIET,OFFER_TTL,JOINED,STALE=30,100,600,4,40,130,8,3600
local WORDS={["123"]=true,["sum"]=true}

-- queue[name]={t=,chat=,seen=,offered=}; claims[name]={by=,seen=,casting=,expires=}
local queue,claims,locks,outbox={}, {}, {}, {}
local active,wasRaid,joinedAt,beatAt=false,nil,nil,-100
local declined,popupOpen,windowOpen,offeredByMe=false,false,false,false
local askPopup,popup,window,ticker
local scheduled,session=false,0
-- The question was opened by hand, whatever the settings say.
local wanted=false

local function now() return GetTime() end
local function inRaid() return IsInRaid() and true or false end
local function inCombat() return InCombatLockdown and InCombatLockdown() and true or false end
local function isWarlock()
    local _,class=UnitClass("player")
    local level=UnitLevel and UnitLevel("player")
    return class=="WARLOCK" and (not level or level>=20)
end
local function saved()
    local root=RaidManagerForeverDB
    root.summon=root.summon or {}
    local v=root.summon[F.name]
    if not v then v={} root.summon[F.name]=v end
    return v
end
local function accepting() return active and isWarlock() and saved().answer==true end
local function member(name) return F.roster[name] end
-- Whether this warlock is still to be asked.
local function asking() return active and isWarlock() and saved().answer==nil and (wanted or F.asks.now("summon")) end

local function warlocks()
    local list={}
    for name in pairs(locks) do list[#list+1]=name end
    if accepting() then list[#list+1]=F.name end
    table.sort(list)
    return list
end
-- The accepting warlocks other than me: whom my own request can go to.
local function others()
    local list={}
    for name in pairs(locks) do list[#list+1]=name end
    table.sort(list)
    return list
end

-- Transport -------------------------------------------------------------------
local function flush()
    if F.locked() then return end
    while outbox[1] do
        local text=table.remove(outbox,1)
        local code=C_ChatInfo.SendAddonMessage(PREFIX,text,"RAID")
        -- Refused (throttled or locked): it goes on the next tick.
        if not code or code==0 or code==true then F.logNet("SUMMON","out "..text:sub(1,1),"raid",#text)
        else
            F.logNet("SUMMON","send refused",code)
            table.insert(outbox,1,text)
            return
        end
    end
end
local function send(text)
    for _,waiting in ipairs(outbox) do if waiting==text then return end end
    if #outbox<64 then outbox[#outbox+1]=text end
    flush()
end

-- Queue -------------------------------------------------------------------------
local function ordered(keep)
    local list={}
    for name,e in pairs(queue) do
        if keep(name,e) then list[#list+1]=name end
    end
    table.sort(list,function(a,b)
        if queue[a].t~=queue[b].t then return queue[a].t<queue[b].t end
        return a<b
    end)
    return list
end
local function open() return ordered(function(name,e) return not e.offered and not claims[name] end) end
local function everyone() return ordered(function(name) return name~=F.name end) end
-- The k-th free warlock takes the k-th waiting player, so their buttons never agree.
function S.nextFor(warlock)
    -- Whoever I already took stays on the button: it must not move between the mouse going
    -- down and up. While the ritual runs there is no next one.
    for name,c in pairs(claims) do
        if c.by==warlock and queue[name] then
            if c.casting then return end
            return name
        end
    end
    local waiting={}
    for _,name in ipairs(open()) do if name~=warlock then waiting[#waiting+1]=name end end
    local busy={}
    for _,c in pairs(claims) do busy[c.by]=true end
    local k=0
    for _,name in ipairs(warlocks()) do
        if not busy[name] then
            k=k+1
            if name==warlock then return waiting[k] or waiting[1] end
        end
    end
    return waiting[1]
end

local function position(name)
    for i,other in ipairs(open()) do if other==name then return i end end
end

local function add(name,t,chat)
    local e=queue[name]
    if not e then
        F.log("SUMMON","request",name,chat and "by chat" or nil)
        e={t=t,chat=chat}
        queue[name]=e
    end
    e.t=math.min(e.t,t)
    if not chat then e.chat,e.seen=false,now() end
    return e
end
local function remove(name)
    if queue[name] then F.log("SUMMON","request removed",name) end
    queue[name],claims[name]=nil,nil
end

local update

-- Claims --------------------------------------------------------------------
local function releaseMine(except)
    for name,c in pairs(claims) do
        if c.by==F.name and name~=except then
            claims[name]=nil
            send("U:"..name)
        end
    end
end
-- Two warlocks on one player at the same moment: the name that sorts first keeps it.
local function claim(name,casting)
    local c=claims[name]
    if c and c.by~=F.name and c.by<F.name then F.log("SUMMON","taken by another warlock",name,c.by) return false end
    releaseMine(name)
    if not c or c.by~=F.name then
        F.log("SUMMON","taken",name)
        c={by=F.name,seen=now()}
        claims[name]=c
        send("C:"..name)
    end
    c.casting=casting or c.casting
    c.expires=not c.casting and now()+GRACE or nil
    return true
end

-- The player's own side -----------------------------------------------------
function S.request()
    if not active or #others()==0 then F.say("No warlock is accepting summons.") return end
    declined,popupOpen=false,false
    if not queue[F.name] then
        local t=GetServerTime()
        add(F.name,t)
        send("R:"..t)
    end
    update()
end
function S.cancel()
    popupOpen,offeredByMe=false,false
    if queue[F.name] then
        remove(F.name)
        send("X")
    end
    update()
end
function S.walk()
    declined,popupOpen=true,false
    update()
end
local function arrived()
    offeredByMe=false
    if queue[F.name] then
        remove(F.name)
        send("D")
    end
end

-- The warlock's side --------------------------------------------------------
function S.answer(yes)
    local v=saved()
    v.answer,v.at,wanted=yes and true or false,GetServerTime(),false
    F.log("SUMMON","accepting",yes and "yes" or "no")
    if yes then
        send("W:1")
        send("?")
        windowOpen,beatAt=true,now()
    else
        releaseMine()
        send("W:0")
        windowOpen=false
    end
    update()
end
function S.drop(name)
    if not accepting() or not queue[name] then return end
    remove(name)
    send("G:"..name)
    update()
end
-- How many wait for me to summon them.
function S.waiting() return accepting() and #everyone() or 0 end
-- Why S.toggle would only print a message, or nil.
function S.blocked()
    if not active then return "Summons work in a raid group, outside instances." end
    if not isWarlock() and #others()==0 then return "No warlock is accepting summons." end
end
function S.toggle()
    if not active then F.say("Summons work in a raid group, outside instances.") return end
    if isWarlock() and saved().answer==true then windowOpen=not windowOpen
    elseif isWarlock() then saved().answer,wanted=nil,true
    elseif #others()==0 then F.say("No warlock is accepting summons.")
    else declined,popupOpen=false,true end
    update()
end

-- Casting -----------------------------------------------------------------------
local function casting()
    return UnitChannelInfo and UnitChannelInfo("player") or UnitCastingInfo and UnitCastingInfo("player")
end
local function castStarted(channel)
    if not accepting() then return end
    local target=F.unitName("target")
    if not target or target==F.name or not member(target) then F.log("SUMMON","cast ignored",target,"target is not a raid member") return end
    F.log("SUMMON","cast",target,channel and "ritual" or "start",queue[target] and "requested" or "no request")
    if not claim(target,true) then
        F.say(string.format(T("%s is already summoning %s."),claims[target].by,target))
        return
    end
    local c=claims[target]
    if channel and saved().assist and not c.asked then
        c.asked=true
        C_ChatInfo.SendChatMessage(string.format(T("Summoning %s: 2 players are needed to click the portal."),target),"RAID")
    end
    update()
end
-- Whether the summon reached the player shows a moment later; until then the claim holds.
local function castStopped()
    C_Timer.After(0,function()
        if casting() then return end
        for _,c in pairs(claims) do
            if c.by==F.name and c.casting then c.casting,c.expires=false,now()+GRACE end
        end
    end)
end

-- What the game says about an incoming summon, for any raid member.
local function incoming(unit)
    local api=C_IncomingSummon
    if not api or not F.readable(unit) or not unit then return end
    local name=UnitIsUnit and UnitIsUnit(unit,"player") and F.name or F.unitName(unit)
    local e=name and queue[name]
    if not e then return end
    local status=api.IncomingSummonStatus(unit)
    if not F.readable(status) then return end
    F.log("SUMMON","game status",name,status==1 and "offered" or status==2 and "accepted" or status==3 and "declined" or status)
    if status==1 then
        e.offered=e.offered or now()
        claims[name]=nil
    elseif status==2 then
        if name==F.name then arrived() else remove(name) end
    elseif status==3 then
        e.offered,claims[name]=nil,nil
    end
    update()
end

-- UI ----------------------------------------------------------------------------
-- Centred, its top a quarter of the screen down: a little under the game's own invite prompt.
-- Offsets are in the frame's own units, so they follow the interface size. A dragged one stays.
local function stand(f)
    local scale=((F.guild.settings or {}).uiScale or 85)/100
    f:SetScale(scale)
    if f.moved then return end
    f:ClearAllPoints()
    f:SetPoint("TOP",UIParent,"TOP",0,-math.floor(UIParent:GetHeight()/4/scale+.5))
end
local function dialog(name,w,h,title)
    local f=CreateFrame("Frame",name,UIParent)
    f:SetSize(w,h)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(U.over)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) if not inCombat() then self:StartMoving() end end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() self.moved=true end)
    f.back=U.panel(f,0,0,w,h)
    U.style(f.back,"window")
    f.top=U.panel(f,0,0,w,h)
    f.top:SetFrameLevel(f.back:GetFrameLevel()+2)
    f.title=U.text(f.top,10,6,w-70,20,"")
    U.font(f.title,M.fontMd,true)
    U.tint(f.title,F.hub.gold)
    f.heading=title
    f:Hide()
    return f
end
local function line(parent,x,y,w,size,tint)
    local l=U.text(parent,x,y,w,18,"")
    U.font(l,size,false)
    U.tint(l,tint)
    return l
end

-- "Accept summon requests?" for a warlock who has not answered in this raid.
local function paintAsk(show)
    if not show then if askPopup then askPopup:Hide() end return end
    if not askPopup then
        local f=dialog("RaidManagerForeverSummonAsk",300,116,"Summon requests")
        f.text=line(f.top,10,30,280,M.fontMd,F.hub.white)
        f.check=CreateFrame("CheckButton","RaidManagerForeverSummonAssist",f.top,"UICheckButtonTemplate")
        f.check:SetSize(20,20)
        f.check:SetPoint("TOPLEFT",8,-52)
        f.check:SetScript("OnClick",function(self) saved().assist=self:GetChecked() and true or false end)
        f.assist=line(f.top,32,53,258,M.fontSm,F.hub.muted)
        f.yes=U.button(f.top,10,82,136,M.btnH,"",function() S.answer(true) end)
        U.style(f.yes,"good")
        f.no=U.button(f.top,154,82,136,M.btnH,"",function() S.answer(false) end)
        askPopup=f
    end
    local f=askPopup
    stand(f)
    f.title:SetText(T(f.heading))
    f.text:SetText(T("Accept summon requests from the raid?"))
    f.assist:SetText(T("Request summon assist in raid chat"))
    f.check:SetChecked(saved().assist or false)
    f.yes.label:SetText(T("Yes"))
    f.no.label:SetText(T("No"))
    f:Show()
end

local function status()
    local e=queue[F.name]
    if not e then return "" end
    if e.offered then return T("Accept the summon.") end
    if claims[F.name] then return string.format(T("%s is summoning you."),claims[F.name].by) end
    return string.format(T("Summon: you are #%d in line."),position(F.name) or 1)
end

-- Request a summon, or see where my request stands.
local function paintPopup(list)
    if not popupOpen or #list==0 then
        popupOpen=false
        if popup then popup:Hide() end
        return
    end
    if not popup then
        local f=dialog("RaidManagerForeverSummonPopup",300,88,"Summon")
        f.close=U.button(f.top,272,6,20,20,"X",function() popupOpen=false update() end)
        f.text=line(f.top,10,30,280,M.fontMd,F.hub.white)
        f.go=U.button(f.top,10,54,136,M.btnH,"",function() if queue[F.name] then S.cancel() else S.request() end end)
        f.walk=U.button(f.top,154,54,136,M.btnH,"",function() S.walk() end)
        popup=f
    end
    local f,mine=popup,queue[F.name]
    stand(f)
    f.title:SetText(T(f.heading))
    f.text:SetText(mine and status() or #list==1 and string.format(T("%s accepts summons."),list[1])
        or string.format(T("Warlocks accepting summons: %d"),#list))
    f.go.label:SetText(T(mine and "Cancel request" or "Request summon"))
    U.style(f.go,mine and "bad" or "primary")
    f.walk.label:SetText(T("I will walk"))
    f.walk:SetShown(not mine)
    f:Show()
end

local function secure(name,parent,x,y,w,h)
    local b=CreateFrame("Button",name,parent,"SecureActionButtonTemplate")
    b:SetSize(w,h)
    b:SetPoint("TOPLEFT",x,-y)
    b:RegisterForClicks("AnyUp","AnyDown")
    b:SetAttribute("type","macro")
    U.style(b,"primary")
    b.label=U.text(b,4,0,w-8,h,"",nil,"CENTER")
    b:SetScript("PreClick",function(self)
        if self.target and not inCombat() and accepting() then claim(self.target) update() end
    end)
    return b
end
local function aim(b,name)
    local m=name and member(name)
    b.target=m and name or nil
    local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(698) or "Ritual of Summoning"
    b:SetAttribute("macrotext",m and "/target "..m.unit.."\n/cast "..spell or "")
end

local function buildWindow()
    local f=dialog("RaidManagerForeverSummonWindow",300,120,"Summon queue")
    f.shards=line(f.top,170,7,96,M.fontSm,F.hub.muted)
    f.shards:SetJustifyH("RIGHT")
    f.close=U.button(f.top,272,6,20,20,"X",function()
        if inCombat() then return end
        windowOpen=false
        update()
    end)
    f.next=secure("RaidManagerForeverSummonNext",f.top,10,30,280,M.btnLgH)
    f.empty=line(f.top,10,36,280,M.fontSm,F.hub.muted)
    f.rows={}
    for i=1,ROWS do
        local row=U.panel(f.top,10,64+(i-1)*24,280,22)
        U.style(row,"panel")
        row.name=line(row,6,2,158,M.fontSm,F.hub.white)
        row.note=line(row,164,2,90,M.fontXs,F.hub.muted)
        row.note:SetJustifyH("RIGHT")
        row.go=secure("RaidManagerForeverSummonGo"..i,row,188,1,68,M.btnSmH)
        row.drop=U.button(row,259,1,18,M.btnSmH,"X",function() if row.player then S.drop(row.player) end end)
        f.rows[i]=row
    end
    f.more=line(f.top,10,0,150,M.fontXs,F.hub.muted)
    f.stop=U.button(f.top,170,0,120,M.btnSmH,"",function() if not inCombat() then S.answer(false) end end)
    return f
end

local function paintWindow()
    -- Secure buttons make the window protected: the game forbids touching it in combat.
    if inCombat() then return end
    if not windowOpen or not accepting() then
        if window then window:Hide() end
        return
    end
    window=window or buildWindow()
    local f=window
    stand(f)
    f.title:SetText(T(f.heading))
    local count=C_Item and C_Item.GetItemCount and C_Item.GetItemCount(SHARD) or GetItemCount and GetItemCount(SHARD)
    f.shards:SetText(count and string.format(T("Shards: %d"),count) or "")
    local list,nextName=everyone(),S.nextFor(F.name)
    aim(f.next,nextName)
    f.next:SetShown(nextName~=nil)
    f.next.label:SetText(nextName and string.format(T("Summon next: %s"),nextName) or "")
    f.empty:SetShown(#list==0)
    f.empty:SetText(T("Nobody is waiting."))
    -- The first row starts under the big button, or takes its place when nobody is free.
    local top=(nextName or #list==0) and 64 or 30
    for i,row in ipairs(f.rows) do
        local name=list[i]
        row.player=name
        row:SetShown(name~=nil)
        if name then
            local e,c=queue[name],claims[name]
            local note=e.offered and T("accept the summon…") or c and c.by~=F.name and c.by
                or c and c.casting and T("casting…")
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT",10,-(top+(i-1)*24))
            row.name:SetText(e.chat and name.." · chat" or name)
            row.note:SetText(note or "")
            row.note:SetShown(note and true or false)
            aim(row.go,not note and name or nil)
            row.go:SetShown(not note)
            row.go.label:SetText(T("Summon"))
        end
    end
    local bottom=top+math.min(#list,ROWS)*24+4
    f.more:SetShown(#list>ROWS)
    f.more:SetText(#list>ROWS and string.format(T("+%d more"),#list-ROWS) or "")
    f.more:ClearAllPoints()
    f.more:SetPoint("TOPLEFT",10,-(bottom+2))
    f.stop:ClearAllPoints()
    f.stop:SetPoint("TOPLEFT",170,-bottom)
    f.stop.label:SetText(T("Stop accepting"))
    local height=bottom+M.btnSmH+8
    f:SetHeight(height)
    f.back:SetHeight(height)
    f.top:SetHeight(height)
    f:Show()
end

local function paintIcons(list)
    local mine=active and queue[F.name]
    local keys={}
    if active and #list>0 and (mine or not declined and not popupOpen) then
        keys[1]=mine and "mine:"..session..":"..mine.t or "ask:"..session
    end
    F.notify.set("summon",keys,{title="Summon",icon=ICON,keep=true,
        lines=function()
            if queue[F.name] then return {status()} end
            local lines={}
            for i,name in ipairs(others()) do lines[i]=string.format(T("%s accepts summons."),name) end
            return lines
        end,
        open=function() popupOpen=true update() end})
    local waiting={}
    if accepting() then
        for i,name in ipairs(everyone()) do waiting[i]=session..":"..name..":"..queue[name].t end
        if #waiting==0 then waiting[1]="on:"..session end
    end
    F.notify.set("queue",waiting,{title="Summon queue",icon=ICON,keep=true,
        lines=function() return everyone() end,
        open=function() windowOpen=true update() end})
end

local function paint()
    scheduled=false
    if not F.me then return end
    -- A warlock who takes requests is where the portal will be: they are not offered one.
    local list=active and not accepting() and others() or {}
    paintAsk(asking() and not inCombat())
    paintPopup(list)
    paintIcons(list)
    paintWindow()
end
update=function()
    if scheduled then return end
    scheduled=true
    C_Timer.After(0,paint)
end

-- Life cycle ------------------------------------------------------------------
local function reset()
    queue,claims,locks={}, {}, {}
    popupOpen,offeredByMe,declined,wanted=false,false,false,false
end

local function tick()
    if not active then return end
    local t=now()
    local beat=t-beatAt>=BEAT
    if beat then beatAt=t end
    for name,seen in pairs(locks) do
        if t-seen>QUIET or not member(name) then locks[name]=nil end
    end
    for name,c in pairs(claims) do
        if c.expires and t>=c.expires then
            claims[name]=nil
            if c.by==F.name then send("U:"..name) end
        elseif c.by~=F.name and (t-c.seen>CLAIM_QUIET or not locks[c.by]) then
            claims[name]=nil
        elseif c.by==F.name and t-c.seen>=10 then
            c.seen=t
            send("C:"..name)
        end
    end
    for name,e in pairs(queue) do
        if not member(name) then remove(name)
        elseif e.offered and t-e.offered>OFFER_TTL then e.offered,e.seen=nil,t
        elseif name~=F.name and not e.offered and (e.chat and GetServerTime()-e.t>CHAT_TTL or not e.chat and t-e.seen>QUIET) then
            remove(name)
        end
    end
    local mine=queue[F.name]
    if mine then
        local left=offeredByMe and C_SummonInfo and C_SummonInfo.GetSummonConfirmTimeLeft and C_SummonInfo.GetSummonConfirmTimeLeft()
        if left and left<=0 then arrived()
        elseif #others()==0 and not mine.offered then
            -- Nobody is left to take it.
            if not accepting() then
                remove(F.name)
                send("X")
            end
        elseif beat then send(mine.offered and "O" or "R:"..mine.t) end
    end
    if beat and accepting() then
        saved().at=GetServerTime()
        send("W:1")
    end
    flush()
    update()
end

-- Enters or leaves the state where summons work, and notices that the raid was just joined.
local function check()
    if not F.me then return end
    local raid=inRaid()
    if wasRaid==false and raid then joinedAt=now() end
    wasRaid=raid
    local on=raid and not IsInInstance()
    if on==active then
        if active then update() end
        return
    end
    if on then
        -- An answer given to a raid of long ago is asked again.
        local v=saved()
        if v.at and GetServerTime()-v.at>STALE then v.answer,v.at=nil,nil end
        active=true
        session=session+1
        send("?")
        if accepting() then send("W:1") beatAt=now() end
        ticker=ticker or C_Timer.NewTicker(1,tick)
    else
        -- Old requests are not kept for later: whoever still wants one asks again.
        if raid then
            if queue[F.name] then send("X") end
            if isWarlock() and saved().answer then send("W:0") end
        else outbox={} end
        active=false
        reset()
        if ticker then ticker:Cancel() ticker=nil end
    end
    update()
end

local function receive(prefix,msg,channel,sender)
    if not active or not F.readable(prefix) or prefix~=PREFIX or not F.readable(channel) or channel~="RAID" then return end
    if not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    sender=F.guild.name(sender)
    if not sender or sender==F.name or not member(sender) then return end
    local warlock=member(sender).class=="WARLOCK"
    local kind,value=msg:match("^([%u?]):?(.*)$")
    F.logNet("SUMMON","in "..tostring(kind),sender,#msg)
    if kind=="?" then
        if accepting() then
            send("W:1")
            for name,e in pairs(queue) do if e.chat then send("A:"..e.t..":"..name) end end
            for name,c in pairs(claims) do if c.by==F.name then send("C:"..name) end end
        end
        local mine=queue[F.name]
        if mine then send(mine.offered and "O" or "R:"..mine.t) end
    elseif kind=="W" and warlock then
        if value=="1" then
            local fresh=not locks[sender]
            locks[sender]=now()
            -- A warlock who was accepting before I arrived: ask me in the middle of the screen.
            if fresh and joinedAt and now()-joinedAt<=JOINED and not queue[F.name] and not declined
                and not asking() then popupOpen=true end
        else
            locks[sender]=nil
            for name,c in pairs(claims) do if c.by==sender then claims[name]=nil end end
        end
    elseif kind=="R" then
        local t=tonumber(value)
        if t and t<=GetServerTime()+300 and t>GetServerTime()-86400 then add(sender,t).offered=nil end
    elseif kind=="X" or kind=="D" then
        remove(sender)
    elseif kind=="O" then
        local e=add(sender,queue[sender] and queue[sender].t or GetServerTime())
        e.offered=e.offered or now()
        claims[sender]=nil
    elseif kind=="K" then
        if queue[sender] then queue[sender].offered,claims[sender]=nil,nil end
    elseif kind=="C" and warlock and member(value) then
        local c=claims[value]
        if not c or c.by==sender or sender<c.by then claims[value]={by=sender,seen=now()} end
    elseif kind=="U" and warlock then
        if claims[value] and claims[value].by==sender then claims[value]=nil end
    elseif kind=="G" and warlock then
        if value==F.name then offeredByMe=false end
        remove(value)
    elseif kind=="A" and warlock then
        local t,name=value:match("^(%d+):(.+)$")
        if name and member(name) then add(name,tonumber(t),true) end
    end
    update()
end

local function chat(msg,sender)
    if not active or not F.readable(msg) or not F.readable(sender) or type(msg)~="string" then return end
    if not WORDS[msg:lower():match("^%s*(.-)%s*$")] then return end
    local name=F.guild.name(sender)
    if not name or not member(name) then return end
    if name==F.name then
        if #others()>0 and not queue[F.name] and not accepting() then S.request() end
        return
    end
    add(name,GetServerTime(),true)
    update()
end

local function mySpell(handler)
    return function(unit,_,spell)
        if F.readable(unit) and unit=="player" and F.readable(spell) and SPELLS[spell] then handler() end
    end
end

local events={
    CHAT_MSG_ADDON=receive,
    CHAT_MSG_RAID=chat,
    CHAT_MSG_RAID_LEADER=chat,
    GROUP_ROSTER_UPDATE=function() C_Timer.After(0,check) end,
    GROUP_LEFT=function()
        saved().answer=nil
        C_Timer.After(0,check)
    end,
    PLAYER_ENTERING_WORLD=function()
        -- A loading screen right after an offered summon is the arrival.
        if offeredByMe then arrived() end
        C_Timer.After(1,check)
    end,
    ZONE_CHANGED_NEW_AREA=function()
        if offeredByMe then arrived() end
        C_Timer.After(0,check)
    end,
    CONFIRM_SUMMON=function()
        if not queue[F.name] then return end
        offeredByMe=true
        queue[F.name].offered,claims[F.name]=now(),nil
        send("O")
        update()
    end,
    CANCEL_SUMMON=function()
        if not offeredByMe then return end
        offeredByMe=false
        if queue[F.name] then
            queue[F.name].offered=nil
            send("K")
            send("R:"..queue[F.name].t)
        end
        update()
    end,
    INCOMING_SUMMON_CHANGED=incoming,
    PLAYER_REGEN_DISABLED=function()
        -- The last moment the protected window may still be hidden.
        if window then window:Hide() end
        if askPopup then askPopup:Hide() end
    end,
    PLAYER_REGEN_ENABLED=function() update() end,
    UNIT_SPELLCAST_START=mySpell(function() castStarted(false) end),
    UNIT_SPELLCAST_CHANNEL_START=mySpell(function() castStarted(true) end),
    UNIT_SPELLCAST_STOP=mySpell(castStopped),
    UNIT_SPELLCAST_CHANNEL_STOP=mySpell(castStopped),
    UNIT_SPELLCAST_FAILED=mySpell(castStopped),
    UNIT_SPELLCAST_INTERRUPTED=mySpell(castStopped),
}

function S.init()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    local frame=CreateFrame("Frame","RaidManagerForeverSummonEvents")
    for event in pairs(events) do pcall(frame.RegisterEvent,frame,event) end
    frame:SetScript("OnEvent",function(_,event,...) if F.me and events[event] then events[event](...) end end)
    wasRaid=inRaid()
    C_Timer.After(1,check)
end
