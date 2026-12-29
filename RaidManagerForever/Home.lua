local _,F=...
local G,H,T,U=F.guild,F.hub,F.T,F.ui
local M=U.M
local gold,muted,white,green=H.gold,H.muted,H.white,H.green

-- Guild statistics: nothing here is sent, saved or synced.
local home={section=9}
F.home=home
local MAX_LEVEL,MAX_SKILL=60,300
local MEDIA="Interface\\AddOns\\RaidManagerForever\\Media\\"
local CLASSES={{"WARRIOR","Warrior"},{"MAGE","Mage"},{"HUNTER","Hunter"},{"ROGUE","Rogue"},{"DRUID","Druid"},
    {"PRIEST","Priest"},{"PALADIN","Paladin"},{"WARLOCK","Warlock"},{"SHAMAN","Shaman"}}
-- The class colours at full strength: the usual ones run together on a thin ring.
local RING={}
for _,c in ipairs(CLASSES) do RING[c[1]]="ring_"..c[1] end
-- Classes with one possible role. The others are not guessed.
local CLASS_ROLE={MAGE="RDD",WARLOCK="RDD",HUNTER="RDD",ROGUE="MDD"}
local PROFESSIONS={{171,"Alchemy"},{333,"Enchanting"},{202,"Engineering"},{197,"Tailoring"},{164,"Blacksmithing"},
    {165,"Leatherworking"},{186,"Mining"},{182,"Herbalism"},{393,"Skinning"}}
local mainProfession={}
for _,p in ipairs(PROFESSIONS) do mainProfession[p[1]]=true end

-- Professions of the whole guild as the game's own guild list has them. Whether this
-- server fills them in is unknown, so it is tried quietly; once it clearly gives
-- nothing it is not asked again until the next login.
local game={}
local WAIT={}
local function readGame()
    if not C_TradeSkillUI.IsGuildTradeSkillsEnabled() then return end
    local club=C_Club.GetGuildClubId()
    if not F.readable(club) or not club then return WAIT end
    if not game.asked then
        game.asked=GetTime()
        if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
        if QueryGuildRecipes then pcall(QueryGuildRecipes) end
        -- The answer may arrive without any event that redraws the page.
        C_Timer.After(11,G.refresh)
    end
    local ids=C_Club.GetClubMembers(club)
    if not F.readable(ids) or not ids or #ids==0 then return WAIT end
    local result={counts={},shared=0}
    for _,member in ipairs(ids) do
        local info=C_Club.GetMemberInfo(club,member)
        if not F.readable(info) then return WAIT end
        local any=false
        for i=1,2 do
            local id=info and info["profession"..i.."ID"]
            local rank=info and info["profession"..i.."Rank"]
            if not F.readable(id) or not F.readable(rank) then return WAIT end
            if id and mainProfession[id] then
                any=true
                if (rank or 0)>=MAX_SKILL then result.counts[id]=(result.counts[id] or 0)+1 end
            end
        end
        if any then result.shared=result.shared+1 end
    end
    if result.shared==0 then
        if GetTime()-game.asked<10 then return WAIT end
        return
    end
    return result
end
function home.gameProfessions()
    if game.off then return end
    if game.data and GetTime()-game.at<10 then return game.data end
    -- A chat lockdown hides the values; that says nothing about the server.
    if F.locked() then return game.data end
    if not (C_Club and C_Club.GetGuildClubId and C_Club.GetClubMembers and C_Club.GetMemberInfo
        and C_TradeSkillUI and C_TradeSkillUI.IsGuildTradeSkillsEnabled) then
        game.off=true
        return
    end
    local ok,result=pcall(readGame)
    if ok and result==WAIT then return game.data end
    if not ok or not result then
        -- After a success an empty answer is a hiccup, not a missing feature.
        if not game.data then game.off=true end
        return game.data
    end
    game.data,game.at=result,GetTime()
    return result
end

function home.collect()
    local data={total=0,known=0,online=0,top=0,addon=0,chosen=0,alts=0,classes={},roles={},unknown=0,
        professions={},shared=0,rosters={}}
    for _,r in ipairs(H.roles) do data.roles[r]={chosen=0,guessed=0} end
    local jobs={}
    for name,m in pairs(G.members) do
        data.known=data.known+1
        if m.online then data.online=data.online+1 end
        if (m.level or 0)>=MAX_LEVEL then data.top=data.top+1 end
        if m.class then data.classes[m.class]=(data.classes[m.class] or 0)+1 end
        if G.usesAddon(name) then data.addon=data.addon+1 end
        -- The raw record: G.person() would call every unknown player RDD.
        local record=F.db[name]
        local main=record and record.main
        local role=main and data.roles[main]
        if role then
            role.chosen,data.chosen=role.chosen+1,data.chosen+1
        elseif CLASS_ROLE[m.class] then
            role=data.roles[CLASS_ROLE[m.class]]
            role.guessed=role.guessed+1
        else
            data.unknown=data.unknown+1
        end
        local shared=G.db.PROFS[name]
        if shared and next(shared.jobs) then jobs[#jobs+1]=shared.jobs end
    end
    data.total=math.max(data.known,GetNumGuildMembers and GetNumGuildMembers() or 0)
    for _,others in pairs(G.alts()) do data.alts=data.alts+#others end
    local live=home.gameProfessions()
    if live then
        data.fromGame,data.professions,data.shared=true,live.counts,live.shared
    else
        data.shared=#jobs
        for _,set in ipairs(jobs) do
            for id,job in pairs(set) do
                if job.skill>=MAX_SKILL then data.professions[id]=(data.professions[id] or 0)+1 end
            end
        end
    end
    for _,id in ipairs(G.sorted(G.db.ROSTERS)) do
        local a=G.db.ROSTERS[id]
        if not a.deleted and a.core and G.teamShown(G.validTeam(a.team)) then
            data.rosters[#data.rosters+1]={id=id,name=a.name,size=a.size,raids=G.raidProgress(a.size,G.progress(id))}
        end
    end
    return data
end

local function percent(n,of) return of>0 and math.floor(n/of*100+.5) or 0 end
local function fill(s,x,y,w,h,hex,alpha)
    local t=s:get("rule",x,y,w,h)
    local r,g,b=U.rgb(hex)
    t:SetColorTexture(r,g,b,alpha or 1)
    return t
end
local function fitted(s,x,y,w,h,value,tint,size,bold,align)
    while size>8 and H.measure(value,size,bold)>w do size=size-1 end
    return s:label(x,y,w,h,value,tint,size,bold,align)
end
local function panel(s,x,y,w,h,title,sub)
    s:box(x,y,w,h,"panel")
    local used=0
    if title then
        local l=s:label(x+10,y+4,w-20,20,title,gold,12,true)
        used=math.min(w-20,l:GetStringWidth())+6
    end
    if sub and w-20-used>40 then fitted(s,x+10+used,y+5,w-20-used,20,sub,muted,10) end
end
local function message(s,x,y,w,value)
    local l=s:label(x,y,w,0,value,muted,M.fontMd,false,"CENTER")
    l:SetWordWrap(true)
    l:SetHeight(0)
    local h=math.max(14,math.ceil(l:GetStringHeight()))
    l:SetHeight(h)
    return h
end

local function tiles(s,w,data)
    local gap=8
    local tw=math.floor((w-gap*3)/4)
    local first=T("%d online · level 60: %d"):format(data.online,data.top)
    if data.alts>0 then
        local longer=first.." · "..T("alts: %d"):format(data.alts)
        if H.measure(longer,10)<=tw-20 then first=longer end
    end
    local function share(n,none)
        return n==0 and none or T("%d%% of characters"):format(percent(n,data.total))
    end
    local rows={
        {data.total,"Characters",data.known<data.total and T("known %d of %d"):format(data.known,data.total) or first},
        {data.addon,"With the addon",share(data.addon)},
        {data.chosen,"Chose a role",share(data.chosen)},
        {data.shared,data.fromGame and "Have professions" or "Shared professions",share(data.shared,T("nobody yet"))},
    }
    for i,row in ipairs(rows) do
        local x=(i-1)*(tw+gap)
        s:box(x,0,tw,50,"card")
        local number=s:label(x+10,3,tw-20,28,tostring(row[1]),white,19,true)
        local at=math.min(tw-20,number:GetStringWidth())+17
        fitted(s,x+at,8,tw-at-6,20,T(row[2]),gold,11,true)
        fitted(s,x+10,29,tw-18,18,row[3] or "",muted,10)
    end
end

-- Panel-coloured cuts between the sectors; `edges` are shares of the circle.
local function cuts(r,size,edges)
    local host,used=r.host,0
    if host.CreateLine then
        local cr,cg,cb=U.rgb(F.ThemeManager.tokens().panelBg)
        for _,share in ipairs(edges) do
            used=used+1
            local line=r.cuts[used]
            if not line then
                line=host:CreateLine(nil,"ARTWORK")
                r.cuts[used]=line
            end
            local x,y=math.sin(share*2*math.pi),math.cos(share*2*math.pi)
            local from,to=size/2-8,size/2+1
            line:SetStartPoint("CENTER",host,x*from,y*from)
            line:SetEndPoint("CENTER",host,x*to,y*to)
            line:SetThickness(2.6)
            line:SetColorTexture(cr,cg,cb,1)
            line:Show()
        end
    end
    for i=used+1,#r.cuts do r.cuts[i]:Hide() end
end

-- A donut made of paused cooldown sweeps: the whole ring in the last colour, then
-- ever shorter sweeps of the running total on top of it.
local function ring(s,x,y,size,parts,total)
    local r=s.ring
    if not r then
        r=CreateFrame("Frame",nil,s.frame)
        r:SetFrameLevel(s.frame:GetFrameLevel()+3)
        r.base=r:CreateTexture(nil,"ARTWORK")
        r.base:SetAllPoints()
        r.base:SetTexture(MEDIA.."Ring.tga")
        r.sweeps={}
        local centre=CreateFrame("Frame",nil,r)
        centre:SetAllPoints()
        centre:SetFrameLevel(s.frame:GetFrameLevel()+20)
        r.host,r.cuts=centre,{}
        r.number=U.text(centre,0,0,1,1,"",nil,"CENTER")
        r.caption=U.text(centre,0,0,1,1,"",nil,"CENTER")
        s.ring=r
    end
    r:ClearAllPoints()
    U.place(r,x,y,size,size)
    r:Show()
    for i,l in ipairs({r.number,r.caption}) do
        l:ClearAllPoints()
        U.place(l,0,i==1 and size/2-18 or size/2+3,size,i==1 and 22 or 14)
        U.font(l,i==1 and 18 or 9,i==1)
        U.tint(l,i==1 and white or muted)
    end
    r.number:SetText(tostring(total))
    r.caption:SetText(T("characters"))
    local sum=0
    for _,p in ipairs(parts) do sum=sum+p.n end
    r.base:SetShown(sum>0)
    if sum==0 then
        for _,c in ipairs(r.sweeps) do c:Hide() end
        cuts(r,size,{})
        return
    end
    local used,running=0,0
    local shown={}
    for _,p in ipairs(parts) do
        if p.n>0 then
            running=running+p.n
            shown[#shown+1]={hex=p.hex,share=running/sum}
        end
    end
    r.base:SetVertexColor(U.rgb(shown[#shown].hex))
    -- A client without these cooldown calls keeps the plain ring; the legend
    -- beside it still carries every number.
    local ok=pcall(function()
        for i=#shown-1,1,-1 do
            used=used+1
            local c=r.sweeps[used]
            if not c then
                c=CreateFrame("Cooldown",nil,r)
                c:SetAllPoints()
                c:SetSwipeTexture(MEDIA.."Ring.tga")
                c:SetReverse(true)
                c:SetDrawEdge(false)
                c:SetDrawBling(false)
                c:SetHideCountdownNumbers(true)
                c.noCooldownCount=true
                r.sweeps[used]=c
            end
            c:SetFrameLevel(s.frame:GetFrameLevel()+3+used)
            local cr,cg,cb=U.rgb(shown[i].hex)
            c:SetSwipeColor(cr,cg,cb,1)
            c:Show()
            -- A paused sweep could keep its old moment instead of taking the new one.
            if c.Resume then c:Resume() end
            c:SetCooldown(GetTime()-shown[i].share*100,100)
            c:Pause()
        end
    end)
    if not ok then used=0 end
    local edges={}
    if ok and #shown>1 then
        for _,p in ipairs(shown) do edges[#edges+1]=p.share end
    end
    cuts(r,size,edges)
    for i=used+1,#r.sweeps do r.sweeps[i]:Hide() end
end

local function classPanel(s,x,y,w,data)
    panel(s,x,y,w,204,T("Classes"))
    local order={}
    for i,c in ipairs(CLASSES) do order[i]={name=c[2],n=data.classes[c[1]] or 0,hex=RING[c[1]],at=i} end
    table.sort(order,function(a,b) if a.n~=b.n then return a.n>b.n end return a.at<b.at end)
    ring(s,x+12,y+32,140,order,data.known)
    local lx=x+164
    local lw=w-174
    for i,c in ipairs(order) do
        local ly=y+28+(i-1)*19
        fill(s,lx,ly+5,8,8,c.hex)
        local value=percent(c.n,data.known).."%"
        if lw>=130 then value=value.." · "..c.n end
        s:label(lx+12,ly,lw-12-56,18,c.name,c.hex,11)
        s:label(lx+lw-70,ly,70,18,value,muted,11,false,"RIGHT")
    end
end

local function rolePanel(s,x,y,w,data)
    panel(s,x,y,w,204,T("Roles"),T("main spec"))
    local most=math.max(1,data.unknown)
    for _,v in pairs(data.roles) do most=math.max(most,v.chosen+v.guessed) end
    local track=w-20-42-58
    local function bar(at,solid,striped,hex)
        s:box(x+52,at+4,track,9,"inset")
        local a=math.floor(solid/most*track+.5)
        local b=math.floor(striped/most*track+.5)
        if a>0 then fill(s,x+52,at+4,a,9,hex) end
        for dx=a,a+b-1,4 do fill(s,x+52+dx,at+4,math.min(2,a+b-dx),9,hex) end
    end
    local at=y+28
    for _,r in ipairs({"TANK","HEAL","MDD","RDD"}) do
        local v,style=data.roles[r],H.roleStyle(r)
        s:role(x+10,at+1,r)
        bar(at,v.chosen,v.guessed,style[2])
        s:label(x+w-64,at,54,18,v.chosen..(v.guessed>0 and " "..U.color("+"..v.guessed,muted) or ""),white,11,false,"RIGHT")
        at=at+21
    end
    s:label(x+10,at,36,18,"?",muted,11,true,"CENTER")
    bar(at,data.unknown,0,"chartUnknown")
    s:label(x+w-64,at,54,18,tostring(data.unknown),white,11,false,"RIGHT")
    at=at+24
    for _,line in ipairs({"Solid: chosen by the player.","+N and stripes: by class only.","?: no addon or no choice yet."}) do
        fitted(s,x+10,at,w-20,14,T(line),muted,10)
        at=at+14
    end
end

local function professionPanel(s,x,y,w,data)
    local sub=data.fromGame and T("whole guild") or data.shared>0 and T("of %d who shared"):format(data.shared)
    panel(s,x,y,w,204,T("Professions").." "..MAX_SKILL,sub or nil)
    local off=not data.fromGame and not G.shares("PROFS")
    if off or data.shared==0 then
        local h=message(s,x+12,y+44,w-24,T(off and "Professions exchange is off in Settings."
            or "Nobody has shared professions yet. They appear after Sync professions on the Professions tab."))
        if H.tabShown(4) and not off then
            s:button(x+math.floor(w/2)-80,y+56+h,160,M.btnH,T("Open Professions"),function() H.go(4) end,"soft")
        end
        return
    end
    local tw,th=math.floor((w-28)/3),53
    for i,p in ipairs(PROFESSIONS) do
        local tx,ty=x+10+(i-1)%3*(tw+4),y+29+math.floor((i-1)/3)*(th+4)
        s:box(tx,ty,tw,th,"card")
        s:label(tx,ty+6,tw,24,tostring(data.professions[p[1]] or 0),white,17,true,"CENTER")
        fitted(s,tx+1,ty+31,tw-2,16,p[2],muted,10,false,"CENTER")
    end
end

local firstRoster=1
local function rosterRow(s,y,w,data)
    local heading=s:label(0,y,w-70,21,T("Roster progress"),gold,12,true)
    local used=math.min(w-70,heading:GetStringWidth())+8
    fitted(s,used,y+1,w-70-used,21,T("most bosses in one event"),muted,10)
    local list=data.rosters
    if #list==0 then
        s:box(0,y+24,w,96,"panel")
        message(s,16,y+42,w-32,T("No rosters yet. Progress appears after the first event with recorded loot."))
        s:button(math.floor(w/2)-90,y+82,180,M.btnH,T("Rosters & Members"),function() H.go(2) end,"soft")
        return y+120
    end
    local gap=8
    local fit=math.max(1,math.floor((w+gap)/(176+gap)))
    local count=math.min(fit,#list)
    local cw=math.floor((w-gap*(count-1))/count)
    firstRoster=math.max(1,math.min(firstRoster,#list-count+1))
    if #list>count then
        s:button(w-60,y,28,21,"‹",function() firstRoster=firstRoster-1 H.redraw() end)
        s:button(w-28,y,28,21,"›",function() firstRoster=firstRoster+1 H.redraw() end)
    end
    local lines=2
    for _,r in ipairs(list) do lines=math.max(lines,#r.raids) end
    local height=34+lines*30
    for i=1,count do
        local r=list[firstRoster+i-1]
        local x=(i-1)*(cw+gap)
        s:card(x,y+24,cw,height,false,function() G.openRoster(r.id) end)
        s:label(x+8,y+28,cw-48,20,r.name,white,12,true)
        s:badge(x+cw-34,y+31,27,16,r.size,gold,"badgeGold")
        for j,raid in ipairs(r.raids) do
            local at=y+24+28+(j-1)*30
            s:label(x+8,at,cw-60,14,raid.name,muted,10)
            s:label(x+cw-54,at,46,14,raid.down.."/"..raid.total,raid.down>0 and green or muted,10,false,"RIGHT")
            local step=(cw-16+2)/math.max(1,raid.total)
            for k=1,raid.total do
                local from=math.floor((k-1)*step+.5)
                fill(s,x+8+from,at+17,math.max(1,math.floor(k*step+.5)-from-2),7,k<=raid.down and "progressDone" or "progressTodo")
            end
        end
    end
    return y+24+height
end

local function page(s)
    local w=s.w
    if s.ring then s.ring:Hide() end
    local data=home.collect()
    tiles(s,w,data)
    local y=58
    if w>=700 then
        local a=math.floor(w*.4+.5)
        local c=math.floor((w-a-16)/2)
        classPanel(s,0,y,a,data)
        rolePanel(s,a+8,y,c,data)
        professionPanel(s,a+c+16,y,w-a-c-16,data)
        y=y+212
    else
        local c=math.floor((w-8)/2)
        classPanel(s,0,y,w,data)
        rolePanel(s,0,y+212,c,data)
        professionPanel(s,c+8,y+212,w-c-8,data)
        y=y+424
    end
    return rosterRow(s,y+2,w,data)
end

-- A guild window that hides offline members hides them from the roster too. Read
-- the whole roster once per visit, then put the player's choice back.
local fetched
local function fetchOffline()
    if fetched or not G.key then return end
    fetched=true
    if not (GetGuildRosterShowOffline and SetGuildRosterShowOffline) or GetGuildRosterShowOffline() then return end
    SetGuildRosterShowOffline(true)
    G.scan()
    SetGuildRosterShowOffline(false)
end
H.onOpen[home.section]=function() fetched,firstRoster=nil,1 end
H.places[home.section]={save=function() return firstRoster end,load=function(p) firstRoster=p end}

H.builders[home.section]=function(s)
    if G.active() then fetchOffline() end
    if not (G.active() and G.key and G.members[F.name]) then
        local loading=G.active() and IsInGuild()
        s:box(0,0,s.w,s.h,"panel")
        local h=message(s,40,math.floor(s.h/2)-44,s.w-80,T(loading and "Loading the guild roster..."
            or "Home shows guild statistics, so it needs a guild. The wishlist, raids and loot work without one."))
        s:button(math.floor(s.w/2)-90,math.floor(s.h/2)-30+h,180,M.btnH,T("Raids & Wishlist"),function() H.go(1) end,"soft")
        return
    end
    local view=s.h
    local list,height=H.fitted(s,"home",0,view,page)
    list:finish(height)
end
