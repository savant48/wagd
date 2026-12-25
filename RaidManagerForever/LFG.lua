local _, F = ...
local H,G,U,T=F.hub,F.guild,F.ui,F.T
local M=U.M
local gold,muted,white,green=H.gold,H.muted,H.white,H.green

-- Guild Looking for Group. Ads live minutes, so this is not a sync domain: no
-- revisions and no catch-up. The LFG_* commands carry no `d` and no `k`, which every
-- released version drops without a word. Only the leader writes an ad, and only
-- the own one is saved (db.lfg), to survive /reload.
local LFG={}
F.lfg=LFG
G.lfg=LFG

local SECTION,DUNGEONS=8,2
local BEAT,TTL,GRACE=60,180,1800
local ROLES={"TANK","HEAL","DPS"}
local roleVariant={TANK={"role_TANK","7dd3fc"},HEAL={"role_HEAL",green},DPS={"role_RDD","e8a9ff"}}
local gameRole={TANK="TANK",HEALER="HEAL",DAMAGER="DPS"}
local mainRole={TANK="TANK",HEAL="HEAL",MDD="DPS",RDD="DPS"}

local groups,requests,joined,unseen,known={}, {}, {}, {}, {}
local sentState,sentAt,askedAt,answeredAt,blinkUntil=nil,0,-100,-100,0
local beating,pendingRefresh,drawnCount,relogged
local clocks={}
local alert,popup,popupData
local draft

local function now() return GetServerTime() end
local function cut(s,limit)
    if #s<=limit then return s end
    while limit>0 and s:byte(limit+1)>=128 and s:byte(limit+1)<192 do limit=limit-1 end
    return s:sub(1,limit)
end
-- Text written by other players must not carry colour or link codes into the UI.
local function plain(s) return (s:gsub("|","||")) end
local function level()
    local n=UnitLevel and UnitLevel("player")
    return F.readable(n) and type(n)=="number" and n or nil
end

-- On, in a guild and not a demo: the only state in which anything is sent or shown.
function LFG.on() return G.active() and G.key and G.shares("LFG") and true or false end
local function mine()
    local store=G.db and G.db.lfg
    return store and F.name and store[F.name] or nil
end
LFG.mine=mine
local function visible() return F.mainVisible() and H.section==SECTION and true or false end

-- Dungeons as the game's group finder knows them -------------------------------
local function activityInfo(id)
    if not (C_LFGList and C_LFGList.GetActivityInfoTable) then return end
    local ok,info=pcall(C_LFGList.GetActivityInfoTable,id)
    if ok and type(info)=="table" then return info end
end
local function activityName(info,fallback)
    local name=info and (info.fullName or info.shortName)
    if F.readable(name) and type(name)=="string" and name~="" then return name end
    return fallback
end
local function isDungeon(info)
    if not info then return false end
    if info.categoryID and info.categoryID~=DUNGEONS then return false end
    return not info.maxNumPlayers or info.maxNumPlayers<=5
end
function LFG.activities()
    local list={}
    if not (C_LFGList and C_LFGList.GetAvailableActivities) then return list end
    local ok,ids=pcall(C_LFGList.GetAvailableActivities,DUNGEONS)
    if not ok or type(ids)~="table" then return list end
    local mineLevel=level()
    for _,id in ipairs(ids) do
        local info=activityInfo(id)
        local name=isDungeon(info) and activityName(info)
        if name then
            local low,high=info.minLevel or info.minLevelSuggestion or 0,info.maxLevelSuggestion or 0
            list[#list+1]={id=id,n=name,low=low,
                fits=not mineLevel or mineLevel>=low and (high==0 or mineLevel<=high)}
        end
    end
    table.sort(list,function(a,b) if a.low~=b.low then return a.low<b.low end return a.n<b.n end)
    return list
end

-- The group as the game has it -------------------------------------------------
local function memberRole(name,unit,grouped)
    if grouped and UnitGroupRolesAssigned then
        local role=UnitGroupRolesAssigned(unit)
        if F.readable(role) and gameRole[role] then return gameRole[role] end
    end
    -- The game has no role: the addon's main, and only for a guild member.
    if name==F.name then return mainRole[F.me.main] end
    if G.members[name] then
        local record=G.db.WISHLIST[name]
        return record and mainRole[record.main] or nil
    end
end
local function party()
    local grouped=IsInGroup() and true or false
    local units={}
    if grouped and IsInRaid() then
        for i=1,40 do units[#units+1]="raid"..i end
    elseif grouped then
        units[1]="player"
        for i=1,4 do units[#units+1]="party"..i end
    end
    local list,seen={},{}
    local function add(unit,name)
        if not name or seen[name] then return end
        seen[name]=true
        local _,class=UnitClass(unit)
        list[#list+1]={n=name,r=memberRole(name,unit,grouped),
            c=F.readable(class) and type(class)=="string" and class or nil}
    end
    add("player",F.name)
    for _,unit in ipairs(units) do add(unit,F.unitName(unit)) end
    return list
end
local function canLead() return not IsInGroup() or UnitIsGroupLeader("player") and true or false end
local function tally(members)
    local have={TANK=0,HEAL=0,DPS=0}
    for _,m in ipairs(members) do if m.r then have[m.r]=have[m.r]+1 end end
    return have
end
local function total(need) return need.TANK+need.HEAL+need.DPS end
-- Free places by role. Members without a role still take a seat of the five.
local function free(want,members)
    local have,need=tally(members),{}
    for _,r in ipairs(ROLES) do need[r]=math.max(0,(want[r] or 0)-have[r]) end
    local seats=math.max(0,5-#members)
    for _,r in ipairs({"DPS","HEAL","TANK"}) do
        need[r]=need[r]-math.max(0,math.min(need[r],total(need)-seats))
    end
    return need
end
function LFG.defaults()
    local members=party()
    return free({TANK=1,HEAL=1,DPS=3},members),members
end

-- Redraw and clock --------------------------------------------------------------
local paintAlert,paintPopup,schedule
function LFG.count()
    if not LFG.on() then return 0 end
    local n=mine() and 1 or 0
    for _ in pairs(groups) do n=n+1 end
    return n
end
local function redraw()
    if H.win and H.win:IsShown() then
        if drawnCount~=LFG.count() then H.refreshNav() end
        if H.section==SECTION and not H.overlay.frame:IsShown() then H.redraw() end
    end
    drawnCount=LFG.count()
    paintAlert()
end

-- Own ad -------------------------------------------------------------------------
local function snapshot(ad,members,need)
    local list={}
    for i,a in ipairs(ad.a) do list[i]={id=a.id,n=a.n} end
    return {c="LFG_SET",id=ad.id,a=list,wq=ad.wq,need=need,m=members,t=ad.t,at=ad.at}
end
local function fingerprint(members,need)
    local parts={need.TANK,need.HEAL,need.DPS}
    for _,m in ipairs(members) do parts[#parts+1]=m.n..":"..(m.r or "")..":"..(m.c or "") end
    return table.concat(parts,";")
end
local function forget()
    if G.db and G.db.lfg then G.db.lfg[F.name]=nil end
    requests,sentState={},nil
    if popupData and popupData.kind~="post" then popupData=nil paintPopup() end
end
function LFG.close(full)
    local ad=mine()
    if not ad then return end
    if G.shares("LFG") then G.message({c="LFG_END",id=ad.id},nil,"lfg") end
    forget()
    if full then F.say("Your group is full. The guild listing is closed.") end
    redraw()
end
-- Sends the ad when it differs from what left last, or when forced (heartbeat).
local function publish(force)
    local ad=mine()
    if not ad or not LFG.on() or not G.members[F.name] then return end
    if now()>ad.at+GRACE then LFG.close() return end
    if not canLead() then LFG.close() return end
    local members=party()
    local need=free(ad.want,members)
    if #members>5 or total(need)==0 then LFG.close(true) return end
    local state=fingerprint(members,need)
    local changed=state~=sentState
    if not changed and not force then return end
    sentState,sentAt=state,GetTime()
    G.message(snapshot(ad,members,need),nil,"lfg")
    for _,m in ipairs(members) do requests[m.n]=nil end
    if changed then redraw() end
end
-- Roster events come in bursts.
function LFG.changed()
    if pendingRefresh or not mine() then return end
    pendingRefresh=true
    C_Timer.After(1,function() pendingRefresh=nil publish() end)
end
function LFG.create(form)
    if not LFG.on() or not canLead() then return end
    local list={}
    for i,a in ipairs(form.a) do list[i]={id=a.id,n=cut(a.n,100)} end
    if #list==0 and not form.wq then F.say("Choose a dungeon or Weekly quest.") return end
    local members=party()
    local have,want,wanted=tally(members),{},0
    for _,r in ipairs(ROLES) do
        want[r]=have[r]+(form.need[r] or 0)
        wanted=wanted+(form.need[r] or 0)
    end
    if wanted==0 or total(free(want,members))==0 then F.say("Nobody is needed: the group is full.") return end
    local old=mine()
    G.db.lfg=G.db.lfg or {}
    local text=cut((form.t or ""):match("^%s*(.-)%s*$"),120)
    G.db.lfg[F.name]={id=old and old.id or now(),a=list,wq=form.wq or nil,want=want,
        t=text~="" and text or nil,at=now()+math.max(0,math.min(1440,math.floor(form.minutes or 0)))*60,
        game=form.game or nil}
    sentState=nil
    publish(true)
    schedule()
    redraw()
    return true
end

-- Other people's ads ---------------------------------------------------------------
local function drop(leader)
    if not groups[leader] then return false end
    groups[leader],unseen[leader],joined[leader]=nil,nil,nil
    return true
end
local function short(s,limit) return type(s)=="string" and #s<=limit end
local function parse(p)
    if type(p.id)~="number" or type(p.at)~="number" or type(p.a)~="table" or type(p.need)~="table"
        or type(p.m)~="table" then return end
    if p.at<now()-GRACE or p.at>now()+2*86400 then return end
    local g={id=p.id,at=p.at,wq=p.wq and true or nil,a={},need={},m={}}
    for i=1,math.min(#p.a,40) do
        local a=p.a[i]
        if type(a)~="table" or type(a.id)~="number" or not short(a.n,100) then return end
        g.a[i]={id=a.id,n=a.n}
    end
    for _,r in ipairs(ROLES) do
        local n=p.need[r] or 0
        if type(n)~="number" or n<0 or n>5 or n%1~=0 then return end
        g.need[r]=n
    end
    for i=1,math.min(#p.m,5) do
        local m=p.m[i]
        if type(m)~="table" or not short(m.n,64) then return end
        g.m[i]={n=m.n,r=roleVariant[m.r] and m.r or nil,c=short(m.c,20) and m.c or nil}
    end
    if p.t~=nil then
        if not short(p.t,240) then return end
        g.t=p.t
    end
    if #g.a==0 and not g.wq then return end
    return g
end
local handlers={}
function handlers.LFG_SET(p,n,ch)
    if ch~="GUILD" then return end
    local g=parse(p)
    if not g then return end
    if total(g.need)==0 then if drop(n) then redraw() end return end
    g.leader,g.seen=n,GetTime()
    local old=groups[n]
    if old and old.id~=g.id then joined[n]=nil end
    groups[n]=g
    local key=n..":"..g.id
    if not known[key] then
        known[key]=true
        if not visible() then unseen[n],blinkUntil=true,GetTime()+5 end
    end
    schedule()
    redraw()
end
function handlers.LFG_END(p,n,ch)
    if ch~="GUILD" or not groups[n] or groups[n].id~=p.id then return end
    drop(n)
    redraw()
end
function handlers.LFG_ASK(_,_,ch)
    if ch~="GUILD" or not mine() or GetTime()-answeredAt<10 then return end
    answeredAt=GetTime()
    -- Spread the answers of many leaders.
    C_Timer.After(.5+math.random()*2.5,function() publish(true) end)
end
local function reply(name,id,reason) G.message({c="LFG_REPLY",id=id,r=reason},name) end
function handlers.LFG_JOIN(p,n,ch)
    if ch~="WHISPER" or type(p.id)~="number" or not roleVariant[p.role] then return end
    local ad=mine()
    if not ad or ad.id~=p.id then reply(n,p.id,"CLOSED") return end
    if total(free(ad.want,party()))==0 then reply(n,p.id,"FULL") return end
    local fresh=not requests[n]
    requests[n]={role=p.role,at=GetTime()}
    if fresh then
        F.say(string.format(T("%s wants to join your group (%s)."),n,p.role))
        popupData={kind="join",name=n}
        paintPopup()
    end
    schedule()
    redraw()
end
local answers={INVITED="%s is inviting you.",FULL="%s has no free spots.",
    DECLINED="%s declined your request.",CLOSED="%s closed the listing."}
function handlers.LFG_REPLY(p,n,ch)
    local asked=joined[n]
    if ch~="WHISPER" or not asked or asked.id~=p.id or not answers[p.r] then return end
    asked.state=p.r
    F.say(string.format(T(answers[p.r]),n))
    redraw()
end
function LFG.receive(p,n,ch)
    if handlers[p.c] and G.shares("LFG") then handlers[p.c](p,n,ch) end
end

-- Requests -------------------------------------------------------------------------
function LFG.invite(name)
    local ad,request=mine(),requests[name]
    if not ad or not request then return end
    if total(free(ad.want,party()))==0 then
        reply(name,ad.id,"FULL")
    elseif C_PartyInfo and C_PartyInfo.InviteUnit then
        C_PartyInfo.InviteUnit(name)
        reply(name,ad.id,"INVITED")
    else
        F.say("Inviting is unavailable.")
        return
    end
    requests[name]=nil
    if popupData and popupData.name==name then popupData=nil paintPopup() end
    redraw()
end
function LFG.decline(name)
    local ad=mine()
    if not ad or not requests[name] then return end
    requests[name]=nil
    reply(name,ad.id,"DECLINED")
    if popupData and popupData.name==name then popupData=nil paintPopup() end
    redraw()
end
function LFG.join(leader,role)
    local g=groups[leader]
    if not g or not roleVariant[role] or not LFG.on() then return end
    joined[leader]={id=g.id,at=GetTime()}
    G.message({c="LFG_JOIN",id=g.id,role=role},leader)
    redraw()
end
function LFG.ask()
    if not LFG.on() or GetTime()-askedAt<30 then return end
    askedAt=GetTime()
    G.message({c="LFG_ASK"},nil,"lfg-ask")
end
function LFG.refresh() paintAlert() end
function LFG.seen()
    for name in pairs(unseen) do unseen[name]=nil end
    paintAlert()
end

-- Housekeeping ----------------------------------------------------------------------
local function prune()
    local changed=false
    for leader,g in pairs(groups) do
        local member=G.members[leader]
        if not member or GetTime()-g.seen>=TTL or now()>g.at+GRACE
            or member.online==false and GetTime()-g.seen>15 then
            changed=drop(leader) or changed
        end
    end
    for name,request in pairs(requests) do
        if GetTime()-request.at>=600 then requests[name],changed=nil,true end
    end
    return changed
end
local function clock(at)
    local left=at-now()
    local value=math.abs(left)
    local text=string.format("%d:%02d",math.floor(value/60),value%60)
    if left<0 then return "-"..text,"fda4af" end
    return text,white
end
local function beat()
    beating=false
    local changed=prune()
    local ad=mine()
    if ad and LFG.on() and G.members[F.name] then
        if now()>ad.at+GRACE then LFG.close()
        else publish(GetTime()-sentAt>=BEAT) end
    end
    if changed then redraw() else
        if visible() then
            for line,at in pairs(clocks) do
                local text,tint=clock(at)
                line:SetText(text)
                U.tint(line,tint)
            end
        end
        if alert and alert:IsShown() and GetTime()>=blinkUntil then paintAlert() end
    end
    schedule()
end
function schedule()
    if beating or not (mine() or next(groups) or next(requests)) then return end
    beating=true
    C_Timer.After(1,beat)
end

-- Alert icon --------------------------------------------------------------------------
local ICON="Interface\\AddOns\\RaidManagerForever\\Media\\Icon"
local function wantsAlert()
    return LFG.on() and G.settings.lfgAlert~=false and H.tabShown(SECTION) and next(unseen)~=nil
end
-- The guild's own crest when the client can draw it, else the addon icon.
local function crest(f)
    local info
    if C_GuildInfo and C_GuildInfo.GetGuildTabardInfo then
        local ok,value=pcall(C_GuildInfo.GetGuildTabardInfo,"player")
        if ok and type(value)=="table" and (value.emblemFileID or 0)>0 then info=value end
    end
    f.icon:SetTexCoord(0,1,0,1)
    f.icon:SetVertexColor(1,1,1)
    f.back:SetVertexColor(1,1,1)
    if info then
        local drawn=SetSmallGuildTabardTextures
            and pcall(SetSmallGuildTabardTextures,"player",f.icon,f.back)
        if not drawn then
            f.icon:SetTexture(info.emblemFileID)
            local c,b=info.emblemColor,info.backgroundColor
            if c then f.icon:SetVertexColor(c.r,c.g,c.b) end
            f.back:SetTexture(136467)
            if b then f.back:SetVertexColor(b.r,b.g,b.b) end
        end
    else
        f.back:SetTexture(136467)
        f.icon:SetTexture(ICON)
    end
end
local function buildAlert()
    local f=CreateFrame("Button","RaidManagerForeverLFGAlert",UIParent)
    f:SetSize(44,44)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local at=G.settings.lfgIcon
    if at then f:SetPoint(at.point,UIParent,at.relative,at.x,at.y)
    else f:SetPoint("TOP",UIParent,"TOP",220,-130) end
    f.back=f:CreateTexture(nil,"BACKGROUND")
    f.back:SetSize(36,36)
    f.back:SetPoint("CENTER")
    f.icon=f:CreateTexture(nil,"ARTWORK")
    f.icon:SetSize(28,28)
    f.icon:SetPoint("CENTER")
    if f.CreateMaskTexture and f.icon.AddMaskTexture then
        local mask=f:CreateMaskTexture()
        mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(f.icon)
        f.icon:AddMaskTexture(mask)
    end
    local rim=f:CreateTexture(nil,"OVERLAY")
    rim:SetTexture(136430)
    rim:SetSize(73,73)
    rim:SetPoint("TOPLEFT")
    f.pulse=f:CreateAnimationGroup()
    local fade=f.pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(.15)
    fade:SetDuration(.5)
    f.pulse:SetLooping("BOUNCE")
    f:SetScript("OnDragStart",function(self) GameTooltip:Hide() self:StartMoving() end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local point,_,relative,x,y=self:GetPoint()
        G.settings.lfgIcon={point=point,relative=relative,x=x,y=y}
    end)
    f:SetScript("OnClick",function(_,key)
        GameTooltip:Hide()
        if key~="RightButton" then LFG.open() end
        LFG.seen()
    end)
    f:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
        GameTooltip:SetText(T("Looking for Group"))
        for leader in pairs(unseen) do GameTooltip:AddLine(leader,1,1,1) end
        GameTooltip:AddLine(T("Click to open. Right click to dismiss."),.6,.6,.6)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f:Hide()
    return f
end
function paintAlert()
    if not wantsAlert() then
        if alert then alert.pulse:Stop() alert:Hide() end
        return
    end
    alert=alert or buildAlert()
    if not alert:IsShown() then crest(alert) alert:Show() end
    if GetTime()<blinkUntil then
        if not alert.pulse:IsPlaying() then alert.pulse:Play() end
    else
        alert.pulse:Stop()
        alert:SetAlpha(1)
    end
end

-- Small window: post in the guild too, close with the game listing, a join request ------
local function buildPopup()
    local f=CreateFrame("Frame","RaidManagerForeverLFGPopup",UIParent)
    f:SetSize(300,92)
    f:SetPoint("TOP",UIParent,"TOP",0,-228)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    U.style(U.panel(f,0,0,300,92),"window")
    local top=U.panel(f,0,0,300,92)
    local function line(x,y,w,h,tint,size,bold)
        local l=U.text(top,x,y,w,h,"")
        U.font(l,size,bold)
        U.tint(l,tint)
        return l
    end
    f.title=line(10,6,256,20,gold,M.fontMd,true)
    f.text=line(10,28,280,28,white,M.fontSm)
    f.text:SetWordWrap(true)
    f.close=U.button(top,272,6,20,20,"X",function() popupData=nil paintPopup() end)
    f.yes=U.button(top,10,60,136,M.btnH,"",function() if f.accept then f.accept() end end)
    U.style(f.yes,"primary")
    f.no=U.button(top,154,60,136,M.btnH,"",function() if f.refuse then f.refuse() end end)
    f:Hide()
    return f
end
local function dismiss() popupData=nil paintPopup() end
function paintPopup()
    local data=popupData
    if not data then
        if popup then popup:Hide() end
        return
    end
    popup=popup or buildPopup()
    popup:SetScale((G.settings.uiScale or 85)/100)
    local title,text,yes,no
    if data.kind=="post" then
        title,text="Looking for Group","Post in the guild too?"
        yes,no="Post","Not now"
        popup.accept=function()
            dismiss()
            LFG.form(data.form)
        end
        popup.refuse=dismiss
    elseif data.kind=="close" then
        title,text="Looking for Group","The game listing is gone. Close the guild listing too?"
        yes,no="Close listing","Keep"
        popup.accept=function() dismiss() LFG.close() end
        popup.refuse=dismiss
    else
        local request=requests[data.name]
        if not request then dismiss() return end
        title="Join request"
        text=string.format(T("%s wants to join your group (%s)."),data.name,request.role)
        yes,no="Invite","Decline"
        popup.accept=function() LFG.invite(data.name) end
        popup.refuse=function() LFG.decline(data.name) end
    end
    popup.title:SetText(T(title))
    popup.text:SetText(T(text))
    popup.yes.label:SetText(T(yes))
    popup.no.label:SetText(T(no))
    popup:Show()
end

-- The game's group finder ------------------------------------------------------------
local function listedDungeons()
    if not (C_LFGList and C_LFGList.GetActiveEntryInfo) then return {} end
    local ok,entry=pcall(C_LFGList.GetActiveEntryInfo)
    if not ok or type(entry)~="table" then return {} end
    local ids=entry.activityIDs or {entry.activityID}
    local list={}
    if not F.readable(ids) or type(ids)~="table" then return list end
    for _,id in ipairs(ids) do
        local info=F.readable(id) and activityInfo(id)
        local name=isDungeon(info) and activityName(info)
        if name then list[#list+1]={id=id,n=name} end
    end
    return list
end
local function listingChanged(created)
    if created==true then
        local list=listedDungeons()
        if #list==0 or not LFG.on() or not H.tabShown(SECTION) or mine() or not canLead() then return end
        popupData={kind="post",form={a=list,game=true}}
        paintPopup()
    elseif C_LFGList and C_LFGList.HasActiveEntryInfo and not C_LFGList.HasActiveEntryInfo() then
        if popupData and popupData.kind=="post" then dismiss() end
        local ad=mine()
        if ad and ad.game then
            popupData={kind="close"}
            paintPopup()
        end
    end
end

-- Tab -----------------------------------------------------------------------------------
function LFG.open()
    if not F.mainVisible() then F.toggle() end
    H.go(SECTION)
end
local function stepper(s,x,y,r)
    s:badge(x,y+3,44,18,r,roleVariant[r][2],roleVariant[r][1])
    s:button(x+48,y,24,M.btnH,"-",function() draft.need[r]=math.max(0,draft.need[r]-1) LFG.drawForm() end)
    s:label(x+72,y,26,M.btnH,tostring(draft.need[r]),white,M.fontMd,true,"CENTER")
    s:button(x+98,y,24,M.btnH,"+",function() draft.need[r]=math.min(4,draft.need[r]+1) LFG.drawForm() end)
end
local function chosen(id)
    for i,a in ipairs(draft.a) do if a.id==id then return i end end
end
function LFG.drawForm()
    local s=H.modal(520,446,T(mine() and "Edit group" or "Create group"))
    s:label(18,44,200,18,T("Dungeons"),gold,M.fontMd,true)
    s:button(352,42,150,M.btnSmH,T(draft.all and "Only my level" or "All levels"),function()
        draft.all=not draft.all LFG.drawForm()
    end)
    local shown={}
    local all=LFG.activities()
    for _,a in ipairs(all) do if draft.all or a.fits or chosen(a.id) then shown[#shown+1]=a end end
    if #shown==0 then shown=all end
    -- A dungeon from the game listing may not be in the available list.
    for _,a in ipairs(draft.a) do
        local found=false
        for _,other in ipairs(shown) do if other.id==a.id then found=true end end
        if not found then table.insert(shown,1,a) end
    end
    local rows={{wq=true,n=T("Weekly quest")}}
    for _,a in ipairs(shown) do rows[#rows+1]=a end
    local list=s:scroll("lfgDungeons",18,66,484,170)
    for i,a in ipairs(rows) do
        local y=(i-1)*22
        local on
        if a.wq then on=draft.wq else on=chosen(a.id) end
        local function toggle()
            if a.wq then draft.wq=not draft.wq or nil
            elseif chosen(a.id) then table.remove(draft.a,chosen(a.id))
            else draft.a[#draft.a+1]={id=a.id,n=a.n} end
            LFG.drawForm()
        end
        local box=list:button(2,y+2,18,18,"",toggle,on and {"checked","100f09"} or {"check",white})
        if on then H.symbol(box,15,1,1,16,"0b0e16") end
        list:button(24,y,list.w-28,22,plain(a.n),toggle,{"nav",a.wq and gold or white},nil,true)
    end
    list:finish(#rows*22)
    local y=244
    if #all==0 then
        s:label(18,y-6,484,16,T("The game gave no dungeon list."),muted,M.fontSm)
    end
    y=256
    s:label(18,y,200,18,T("Looking for"),gold,M.fontMd,true)
    for i,r in ipairs(ROLES) do stepper(s,18+(i-1)*164,y+20,r) end
    y=308
    s:label(18,y,200,18,T("Starts in (minutes)"),gold,M.fontMd,true)
    for i,n in ipairs({0,5,10,15,30}) do
        s:button(18+(i-1)*56,y+20,52,M.btnH,tostring(n),function()
            draft.minutes,draft.custom=n,"" LFG.drawForm()
        end,draft.custom=="" and draft.minutes==n and "on" or "plain")
    end
    local own=s:field(304,y+20,120,M.btnH,T("Other"),draft.custom,function(v)
        draft.custom=v
        if tonumber(v) then draft.minutes=tonumber(v) end
    end,true)
    own:SetNumeric(true)
    own:SetMaxLetters(4)
    y=360
    s:field(18,y,484,M.btnH,T("Short comment"),draft.t,function(v) draft.t=v end,true)
    s:button(18,400,110,M.btnLgH,T("Cancel"),H.close)
    s:button(352,400,150,M.btnLgH,T(mine() and "Save" or "Post"),function()
        if LFG.create(draft) then H.close() H.redraw() end
    end,"primary")
end
-- prefill: {a=dungeons,game=true} from the game listing.
function LFG.form(prefill)
    if not LFG.on() then return end
    if not canLead() then F.say("Only the group leader can post.") return end
    LFG.open()
    local ad=mine()
    local need,members=LFG.defaults()
    draft={a={},need=need,minutes=0,custom="",t=""}
    if ad then
        for i,a in ipairs(ad.a) do draft.a[i]={id=a.id,n=a.n} end
        draft.wq,draft.t,draft.game,draft.need=ad.wq,ad.t or "",ad.game,free(ad.want,members)
        draft.minutes=math.max(0,math.ceil((ad.at-now())/60))
        draft.custom=tostring(draft.minutes)
    elseif prefill then
        for i,a in ipairs(prefill.a) do draft.a[i]={id=a.id,n=a.n} end
        draft.game=prefill.game
    end
    LFG.drawForm()
end
local function rolePicker(leader)
    local s=H.modal(300,150,T("Want to join"))
    s:label(16,44,268,20,T("Choose your role"),muted)
    for i,r in ipairs(ROLES) do
        s:button(16+(i-1)*91,70,86,30,r,function()
            H.close()
            LFG.join(leader,r)
        end,mainRole[F.me.main]==r and "primary" or "plain")
    end
    s:button(184,112,100,M.btnH,T("Cancel"),H.close)
end

local function title(g)
    local parts={}
    if g.wq then parts[1]=T("Weekly quest") end
    for _,a in ipairs(g.a) do
        parts[#parts+1]=plain(activityName(activityInfo(a.id),a.n))
    end
    return table.concat(parts,"  /  ")
end
local function person(s,x,y,m,w)
    s:label(x,y,w,18,H.name({name=plain(m.n),classID=m.c}),white,M.fontMd,true)
    s:playerHover(x,y,w,18,m.n)
end
-- Returns the height of the card.
local function card(list,g,top,w,own)
    local asked=own and {} or nil
    if own then
        for name in pairs(requests) do asked[#asked+1]=name end
        table.sort(asked)
    end
    local x,y,columns=10,54,0
    local places={}
    for _,m in ipairs(g.m) do
        local width=H.measure(m.n,M.fontMd,true)+56
        if columns>0 and x+width>w-10 then x,y,columns=10,y+22,0 end
        places[#places+1]={x,y,width,m}
        x,columns=x+width+8,columns+1
    end
    y=y+24
    local commentY=g.t and y
    if g.t then y=y+20 end
    local buttonsY=y+2
    y=buttonsY+M.btnH+8
    local requestsY=y
    if own then y=y+#asked*26 end
    local height=y
    list:box(0,top,w,height,own and "cardSelected" or "card")
    local name=list:label(10,top+6,w-90,20,title(g),gold,M.fontMd,true)
    name:SetWordWrap(false)
    local text,tint=clock(g.at)
    clocks[list:label(w-76,top+6,66,20,text,tint,M.fontLg,true,"RIGHT")]=g.at
    local leader={n=g.leader}
    for _,m in ipairs(g.m) do if m.n==g.leader then leader=m end end
    local lw=H.measure(leader.n,M.fontMd,true)+4
    person(list,10,top+30,leader,lw)
    local nx=lw+24
    list:label(nx,top+30,70,18,T("Needed:"),muted,M.fontSm)
    nx=nx+H.measure(T("Needed:"),M.fontSm)+10
    for _,r in ipairs(ROLES) do
        if g.need[r]>0 then
            list:badge(nx,top+30,58,18,r.." "..g.need[r],roleVariant[r][2],roleVariant[r][1])
            nx=nx+62
        end
    end
    for _,p in ipairs(places) do
        local m=p[4]
        if m.r then list:badge(p[1],top+p[2],40,18,m.r,roleVariant[m.r][2],roleVariant[m.r][1])
        else list:badge(p[1],top+p[2],40,18,"?",muted) end
        person(list,p[1]+46,top+p[2],m,p[3]-46)
    end
    if g.t then list:label(10,top+commentY,w-20,18,plain(g.t),muted,M.fontSm) end
    if own then
        list:button(10,top+buttonsY,110,M.btnH,T("Edit"),function() LFG.form() end,"soft")
        list:button(126,top+buttonsY,130,M.btnH,T("Close listing"),function() LFG.close() end,"bad")
        for i,who in ipairs(asked) do
            local row=top+requestsY+(i-1)*26
            local role=requests[who].role
            list:badge(10,row+3,40,18,role,roleVariant[role][2],roleVariant[role][1])
            local member=G.members[who]
            person(list,56,row+3,{n=who,c=member and member.class},math.max(60,w-280))
            list:button(w-214,row,100,M.btnH,T("Invite"),function() LFG.invite(who) end,"primary")
            list:button(w-108,row,98,M.btnH,T("Decline"),function() LFG.decline(who) end)
        end
    else
        list:button(10,top+buttonsY,110,M.btnH,T("Whisper"),function() H.whisper({name=g.leader}) end)
        local mineJoin=joined[g.leader]
        -- A request without an answer may be sent again after a minute.
        local waiting=mineJoin and (mineJoin.state=="INVITED" or not mineJoin.state and GetTime()-mineJoin.at<60)
        local label=waiting and (mineJoin.state and "Invited" or "Request sent") or "Want to join"
        local b=list:button(126,top+buttonsY,150,M.btnH,T(label),not waiting and function() rolePicker(g.leader) end or nil,
            waiting and "plain" or "primary")
        b:SetEnabled(not waiting)
    end
    return height
end

H.onOpen[SECTION]=function() LFG.ask() end
H.builders[SECTION]=function(s)
    clocks={}
    local ad=mine()
    s:label(0,0,s.w-170,28,T("Looking for Group"),gold,M.fontLg,true)
    local note
    if not G.active() or not G.key then note="Join a guild to use Looking for Group."
    elseif not G.shares("LFG") then note="Looking for Group exchange is off. Turn it on in Settings."
    elseif not ad and not canLead() then note="Only the group leader can post." end
    if LFG.on() and not ad then
        local b=s:button(s.w-160,0,160,M.btnLgH,T("Create group"),canLead() and function() LFG.form() end or nil,"primary")
        b:SetEnabled(canLead())
    end
    local top=36
    if note then
        s:label(0,top,s.w,18,T(note),gold,M.fontSm)
        top=top+22
    end
    if not LFG.on() then return end
    local ordered={}
    for _,g in pairs(groups) do ordered[#ordered+1]=g end
    table.sort(ordered,function(a,b) if a.at~=b.at then return a.at<b.at end return a.leader<b.leader end)
    local list=s:scroll("lfg",0,top,s.w,s.h-top)
    local y,w=0,list.w
    if ad then
        local members=party()
        y=y+card(list,{leader=F.name,a=ad.a,wq=ad.wq,t=ad.t,at=ad.at,m=members,need=free(ad.want,members)},y,w,true)+8
    end
    for _,g in ipairs(ordered) do y=y+card(list,g,y,w)+8 end
    if y==0 then list:label(0,28,w,30,T("No groups are looking for members right now."),muted,M.fontMd,false,"CENTER") end
    list:finish(y)
    if F.mainVisible() then LFG.seen() end
end

-- Lifecycle -----------------------------------------------------------------------------
-- A guild change or a new login: nothing from before may stay.
function LFG.reset()
    groups,requests,joined,unseen,known={}, {}, {}, {}, {}
    sentState,askedAt,answeredAt,popupData=nil,-100,-100,nil
    paintPopup()
    paintAlert()
end
-- The saved ad is for /reload only: a leader who left the game has no listing.
local function discard()
    if not relogged or not G.key then return end
    relogged=false
    forget()
end
local function entered(initial)
    if initial~=true then return end
    relogged=true
    discard()
end
function LFG.login()
    discard()
    local db=G.db
    C_Timer.After(4+math.random()*3,function()
        if G.db~=db then return end
        LFG.ask()
        publish(true)
        schedule()
        redraw()
    end)
end
function LFG.shares(on)
    if on then
        askedAt=-100
        LFG.login()
    else
        local ad=mine()
        if ad then G.message({c="LFG_END",id=ad.id},nil,"lfg") forget() end
        LFG.reset()
    end
end
LFG.events={
    PLAYER_ENTERING_WORLD=entered,
    GROUP_ROSTER_UPDATE=LFG.changed,
    PLAYER_ROLES_ASSIGNED=LFG.changed,
    ROLE_CHANGED_INFORM=LFG.changed,
    PARTY_LEADER_CHANGED=LFG.changed,
    UNIT_NAME_UPDATE=LFG.changed,
    LFG_LIST_ACTIVE_ENTRY_UPDATE=listingChanged,
}
local frame=CreateFrame("Frame")
for event in pairs(LFG.events) do pcall(frame.RegisterEvent,frame,event) end
frame:SetScript("OnEvent",function(_,event,...)
    if not F.me or not G.live or not G.db then return end
    local args={...}
    xpcall(function() LFG.events[event](unpack(args)) end,F.captureError)
end)
