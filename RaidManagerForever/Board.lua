local _,F=...
-- The roster board: every roster of one size side by side. It takes the main window over as
-- a page of its own width (H.wide in Hub.lua); Escape and × give Rosters & Members back.
-- Whatever is moved here changes the rosters at once, by the same records as that tab.
local G,H,T=F.guild,F.hub,F.T
local U=F.ui
local M=U.M
local desk=G.desk
local gold,muted,white=H.gold,H.muted,H.white
local ORDER={"TANK","HEAL","MDD","RDD"}
local MIN,GAP=172,8
local B={}
G.board=B
local size,first,query,filter=10,1,"","All"
local S,names,times,live

-- "10 #2" stands before "10 #10".
local function sortKey(name)
    return (name:lower():gsub("%d+",function(d) return ("0"):rep(8-#d)..d end))
end
local function open()
    S,names,times,live=desk.view()
    local columns,count,at={},{},{}
    for i=1,S.shown or #S.groups do
        local g=S.groups[i]
        count[g.size]=(count[g.size] or 0)+1
        if g.size==size then
            local c={g=g,key=g.id or i,name=T(names[i]),time=desk.schedule(times[i] or ""),places={TANK={},HEAL={},MDD={},RDD={}},bench={}}
            if live then c.edit=G.manages(G.db.ROSTERS[g.id]) else c.edit=H.officer end
            for _,id in ipairs(g.core) do table.insert(c.places[desk.place(g,S.people[id])],id) end
            for _,id in ipairs(g.bench) do c.bench[#c.bench+1]=id end
            columns[#columns+1]=c
        end
    end
    for _,c in ipairs(columns) do c.sort=sortKey(c.name) end
    table.sort(columns,function(a,b)
        if a.sort~=b.sort then return a.sort<b.sort end
        return tostring(a.key)<tostring(b.key)
    end)
    -- at[person]: the columns they are in.
    for _,c in ipairs(columns) do
        for _,list in ipairs({c.g.core,c.g.bench}) do
            for _,id in ipairs(list) do
                at[id]=at[id] or {}
                table.insert(at[id],c)
            end
        end
    end
    return columns,count,at
end
local function fits(id,role)
    local p=S.people[id]
    return p.main==role or p.off==role
end
local function listed(p)
    return not live or G.members[p.name] and G.personShown(p.name)
        and (G.settings.showMembersWithoutAddon or G.usesAddon(p.name))
end
-- Online first, then those whose main role is the chosen one, then by name.
local function rank(list,role)
    table.sort(list,function(a,b)
        local p,r=S.people[a],S.people[b]
        if (not p.online)~=(not r.online) then return not r.online end
        if role and (p.main==role)~=(r.main==role) then return p.main==role end
        return p.name<r.name
    end)
    return list
end

-- Everything that changes a roster from here. "item" is {roster,name}; no "to" removes.
local function put(item,to,dest,role)
    if not live then return H.demo() end
    if item.roster and not desk.changeable(item.roster) then return end
    if not to then G.move(item.roster,item.name) return end
    if item.roster~=to and not desk.changeable(to) or not G.members[item.name] then return end
    if item.roster and item.roster~=to then G.shift(item.roster,to,item.name,dest,role)
    else G.move(to,item.name,dest,role) end
end

local function tip(b,title,line)
    b.enter=function()
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        GameTooltip:SetText(title,1,1,1,1,true)
        if line then GameTooltip:AddLine(line,.8,.84,.9,true) end
        GameTooltip:Show()
    end
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
-- badges: {role,off} from the left. Returns nothing; the name shrinks before it is cut.
local function card(s,p,x,y,w,badges,left)
    local room=w-(left or 6)-6-#badges*39
    local px=H.measure(p.name,11)>room and 9 or 11
    local label=s:label(x+(left or 6),y,room,25,H.name(p),white,px)
    s:playerHover(x+(left or 6),y,math.min(room,label:GetStringWidth()),25,p.name)
    for i,b in ipairs(badges) do s:role(x+w-5-(#badges-i+1)*39+3,y+5,b[1],b[2]) end
    return label
end
local function dot(s,p,x,y)
    s:label(x+6,y,10,25,"•",p.online and "onlineDot" or "offlineDot",14,true)
end

-- One player in a column. "place" is where they stand: "bench" or a role.
local function member(s,c,id,x,y,w,place,at)
    local p=S.people[id]
    local box=s:glow(s:box(x,y,w,25,H.classTint(p)))
    if c.edit and not G.fighting() then
        s:grab(box,{roster=c.g.id,key=c.key,name=p.name,main=p.main,from="roster",at=c.key..":"..place,h=29,paint=desk.carried(p)})
    end
    local badges={}
    local twice=#(at[id] or {})>1
    if place=="bench" or place~=p.main then badges[1]={F.spec.badge(p)}
    elseif p.off then badges[1]={p.off,true} end
    local inner=twice and w-29 or w
    card(s,p,x,y,inner,badges)
    if twice then
        s:badge(x+w-29,y+5,24,15,"2×",gold,"badgeGold")
        local others={}
        for _,o in ipairs(at[id]) do if o~=c then others[#others+1]=o.name end end
        tip(s:playerHover(x+w-29,y+5,24,15),p.name,T("Also in: %s"):format(table.concat(others,", ")))
    end
end
-- "core" is the target of the whole Core: any place in it but the cells.
local function column(s,c,at,core)
    local w=s.w
    local across=w>=700 and 4 or w>=350 and 2 or 1
    local cell=math.floor((w-(across-1)*6)/across)
    local y=0
    local function accepts(place)
        return function(item) return c.edit and item.at~=c.key..":"..place end
    end
    local function drop(dest,role)
        return function(item) put(item,c.g.id,dest,role) end
    end
    for from=1,#ORDER,across do
        local rows=1
        for i=from,from+across-1 do
            rows=math.max(rows,#c.places[ORDER[i]])
        end
        local height=27+rows*28
        for i=from,from+across-1 do
            local role=ORDER[i]
            local x,people=(i-from)*(cell+6),c.places[role]
            s:box(x,y,cell,height,"inset")
            s:label(x+8,y+3,90,20,role,H.roleStyle(role)[2],11,true)
            s:label(x+cell-45,y+3,38,20,#people,muted,11,true,"RIGHT")
            for n,id in ipairs(people) do member(s,c,id,x+5,y+24+(n-1)*28,cell-10,role,at) end
            if #people==0 then s:label(x+8,y+24,cell-16,25,T("Empty"),muted,11) end
            s:target(x,y,cell,height,{accepts=accepts(role),drop=drop("core",role)})
        end
        y=y+height+6
    end
    local free=c.g.size-#c.g.core
    if free>0 then
        s:box(0,y,w,25,"inset")
        s:label(8,y,w-16,25,T("Free places: %d"):format(free),muted,11)
        y=y+31
    end
    local coreEnd=y
    local rows=math.ceil(#c.bench/across)
    local height=26+rows*28
    s:box(0,y,w,height,"inset")
    s:label(8,y+3,w-60,20,T("Bench"),"info",11,true)
    s:label(w-45,y+3,38,20,#c.bench,muted,11,true,"RIGHT")
    for i,id in ipairs(c.bench) do
        member(s,c,id,5+(i-1)%across*(cell+6),y+24+math.floor((i-1)/across)*28,across==1 and w-10 or cell-10,"bench",at)
    end
    s:target(0,y,w,height,{accepts=accepts("bench"),drop=drop("bench")})
    -- Last: the first target under the mouse takes the card.
    s:target(0,0,w,coreEnd-4,core)
    s:finish(y+height+4)
end

local function unassigned(s,x,y,w,h,at)
    local all,shown={},{}
    local q=query:match("^%s*(.-)%s*$"):lower()
    for id,p in ipairs(S.people) do
        if listed(p) and not at[id] then
            all[#all+1]=id
            if (filter=="All" or fits(id,filter)) and p.name:lower():find(q,1,true) then shown[#shown+1]=id end
        end
    end
    rank(shown,filter~="All" and filter or nil)
    s:label(x+12,y+6,w-24,22,T("Unassigned").."  ("..#all..")",gold,13,true)
    s:search(x+10,y+32,w-20,T("Search name..."),query,function(v)
        query=v s.scrolls.people.offset=0 H.filter()
    end)
    local bw=(w-20+4)/5
    for i,r in ipairs({"All","TANK","RDD","MDD","HEAL"}) do
        s:button(x+10+math.floor((i-1)*bw),y+62,math.floor(bw)-4,22,T(r),function()
            filter=r s.scrolls.people.offset=0 H.redraw()
        end,filter==r and "primary" or "plain",nil,false,10)
    end
    local list=s:scroll("people",x+8,y+92,w-12,h-100)
    list:rows(shown,28,function(id,top)
        local p=S.people[id]
        local box=list:glow(list:box(0,top,list.w,25,H.classTint(p)))
        if not G.fighting() then
            list:grab(box,{name=p.name,main=p.main,from="guild",h=29,paint=desk.carried(p)})
        end
        dot(list,p,0,top)
        local badges={{F.spec.badge(p)}}
        if p.off and H.measure(p.name,11)<=list.w-18-6-78 then badges[2]={p.off,true} end
        card(list,p,0,top,list.w,badges,18)
    end)
    -- Bringing a player back here takes them off the roster.
    s:target(x,y,w,h,{danger=true,label=T("Remove from roster"),
        accepts=function(item) return item.from=="roster" end,drop=function(item) put(item) end},true)
end

H.builders[H.BOARD]=function(s)
    local columns,count,at=open()
    local w,h=s.w,s.h
    -- Header.
    local team=live and G.shownTeam()
    -- The arrows of the history stand before it, as in the usual header.
    local left=232
    local room=w-20-left-GAP
    local per=math.max(1,math.min(#columns,math.floor((room+GAP)/(MIN+GAP))))
    -- What the size buttons, the page turner and the cross leave. The name is never cut:
    -- first the word before it goes, then the icon.
    local x,free=108,w-24-54-(#columns>per and 134 or 0)
    for _,n in ipairs({10,20,40}) do if count[n] or n==size then free=free-70 end end
    local name=team and G.teamName(team) or H.title()
    local title=s:label(x,0,1000,M.headerH,T("Rosters").."  •  "..name,gold,M.fontLg,true)
    title:SetWidth(0)
    local wide=H.wholeText(title)
    if x+wide>free then title:SetText(name) wide=H.wholeText(title) end
    if x+wide>free then
        x=76
        title:ClearAllPoints()
        U.place(title,x,0,1000,M.headerH)
        title:SetWidth(0)
    else H.symbol(s:box(76,7,24,24,"chromeless"),2,3,3,18,gold) end
    x=x+wide+24
    for _,n in ipairs({10,20,40}) do
        if count[n] or n==size then
            s:button(x,7,64,M.btnH,n.." ("..(count[n] or 0)..")",n~=size and function() B.open(n) end or nil,n==size and "on" or "plain")
            x=x+70
        end
    end
    s:button(w-41,7,31,M.btnH,"",B.close,"plain",13)

    local top=M.headerH+10
    local ph=h-top-10
    first=math.max(1,math.min(first,#columns-per+1))
    local right=w-54
    if #columns>per then
        local function turn(by) return function()
            first=first+by
            for i=1,per do if s.scrolls["column"..i] then s.scrolls["column"..i].offset=0 end end
            H.redraw()
        end end
        local prev,next_=s:button(right-120,7,26,M.btnH,"‹",turn(-1)),s:button(right-26,7,26,M.btnH,"›",turn(1))
        prev:SetEnabled(first>1) prev:SetAlpha(first>1 and 1 or .4)
        local more=first+per<=#columns
        next_:SetEnabled(more) next_:SetAlpha(more and 1 or .4)
        s:label(right-92,7,64,M.btnH,first.."–"..(first+per-1).." / "..#columns,muted,11,false,"CENTER")
    end
    -- Panels.
    s:box(10,top,left,ph)
    unassigned(s,10,top,left,ph,at)
    if #columns==0 then
        s:label(left+30,top+10,300,24,T("Empty"),muted)
        return
    end
    local cw=math.floor((room-(per-1)*GAP)/per)
    for i=1,per do
        local c=columns[first+i-1]
        local cx=10+left+GAP+(i-1)*(cw+GAP)
        s:box(cx,top,cw,ph)
        local gear=c.edit and live and 26 or 0
        local n=#c.g.core
        -- Names often differ only at the end: set smaller before they are cut.
        local nameW,px=cw-62-gear,12
        while px>9 and H.measure(c.name,px,true)>nameW do px=px-1 end
        s:full(s:label(cx+8,top+5,nameW,22,c.name,gold,px,true),cx+8,top+5,nameW,22)
        s:label(cx+cw-54-gear,top+5,48,22,U.color(n,n>c.g.size and "negative" or n==c.g.size and H.green or gold).." / "..c.g.size,muted,11,true,"RIGHT")
        if gear>0 then
            local b=s:button(cx+cw-28,top+6,22,20,"",function() desk.edit(c.g.id) end,"nav",6)
            tip(b,T("Edit roster"))
        end
        s:full(s:label(cx+10,top+27,cw-20,18,c.time,muted,10),cx+10,top+27,cw-20,18)
        s:box(cx+1,top+49,cw-2,1,"divider")
        -- The head of the column and everything around the cells: the role of the profile.
        local core={accepts=function(item) return c.edit and item.at~=c.key..":"..item.main end,
            drop=function(item) put(item,c.g.id,"core",desk.ownRole(item)) end}
        s:target(cx,top,cw,50,core)
        column(s:scroll("column"..i,cx+6,top+56,cw-8,ph-62),c,at,core)
    end
end

-- Until the player sizes the board, it is as wide as its rosters ask for.
function B.size()
    local columns=open()
    local n=math.max(2,#columns)
    return 260+(size==40 and math.max(720,n*300) or n*(size==20 and 230 or 214)),650
end
function B.open(n)
    F.nav.step(function()
        if n~=size then first=1 end
        size,query,filter=n,"","All"
        H.go(H.BOARD)
    end)
end
function B.close() H.go(2) end
H.places[H.BOARD]={
    title=function() return T("All %ds"):format(size) end,
    save=function() return {size=size,first=first,query=query,filter=filter} end,
    load=function(p) size,first,query,filter=p.size,p.first,p.query,p.filter end,
}
-- Escape goes back to the tab.
H.closers[#H.closers+1]=function()
    if H.section~=H.BOARD then return end
    B.close()
    return true
end
