local _,F=...
local S,H,T=F.samples,F.hub,F.T
local gold,muted,white,green=H.gold,H.muted,H.white,H.green
local byJob,player,job,recipe=false,7,"Enchanting","Enchant Weapon - Spell Power"
local search,personal,craft,starred="","","",{}
local professions={"Tailoring","Enchanting","Alchemy","Blacksmithing","Leatherworking","Engineering","Skinning","Herbalism","Mining"}
local purple={"1b1628","734471","ff91ff"}
-- Draw the two refresh arrows once per pooled button using native UI lines.
local function refreshMark(button,primary)
    if not button.CreateLine then return end
    local mark=button.refreshMark
    if not mark then
        mark=CreateFrame("Frame",nil,button)
        button.refreshMark=mark
        mark:SetSize(16,16)
        mark:SetPoint("LEFT",button,"LEFT",10,0)
        mark.lines={}
        local function stroke(x,y,a,b)
            local line=mark:CreateLine(nil,"ARTWORK")
            line:SetThickness(1.6)
            line:SetStartPoint("CENTER",mark,x,y)
            line:SetEndPoint("CENTER",mark,a,b)
            table.insert(mark.lines,line)
        end
        for side=-1,1,2 do
            local x,y=-6*side,0
            for step=1,10 do
                local angle=step*math.pi/11
                local a,b=-side*6*math.cos(angle),side*6*math.sin(angle)
                stroke(x,y,a,b)
                x,y=a,b
            end
            stroke(x,y,side*2,y)
            stroke(x,y,x,side*5.5)
        end
    end
    for _,line in ipairs(mark.lines) do line:SetColorTexture(F.ui.rgb(primary and "100f09" or gold)) end
    mark:Show()
end
local function matches(value,query)
    return value:lower():find(query:match("^%s*(.-)%s*$"):lower(),1,true)
end
local function favorite(s,x,y,id)
    s:button(x,y,28,28,"",function()
        starred[id]=not starred[id] or nil
        if H.body.scrolls.players then H.body.scrolls.players.offset=0 end
        H.redraw()
    end,starred[id] and "bad" or "nav",12)
end
local function person(s,x,y,w,p,size)
    s:label(x,y,11,21,"•",p.online and green or "475569",15,true)
    s:label(x+14,y,w-14,21,H.name(p),white,size or 12,true)
end
local function status(p)
    return T(p.online and "Online" or "Offline")
end
local function syncModal()
    local s=H.modal(454,282,T("Sync professions"))
    local draft={}
    for i,p in ipairs(S.mine) do
        draft[i]=#S.people[1].jobs==0 and i==1
        for _,shared in ipairs(S.people[1].jobs) do if shared==p then draft[i]=true end end
        local y=53+(i-1)*74
        local row,check
        local function paint()
            F.ui.style(row,draft[i] and "221d12" or "0d111a",draft[i] and "d4af37" or "252e44")
            F.ui.style(check,draft[i] and "d4af37" or "141926",draft[i] and "fff0b3" or "333f5c")
            check.glyph:SetShown(draft[i])
        end
        row=s:card(18,y,418,64,draft[i],function() draft[i]=not draft[i] paint() end)
        check=s:box(30,y+23,18,18)
        H.symbol(check,15,1,1,16,"0b0e16")
        paint()
        s:label(61,y+8,235,23,p.name.." ("..p.skill..")",white,12,true)
        s:label(61,y+32,235,19,T("Recipes").."  "..#p.recipes,muted,11)
        s:badge(312,y+22,110,21,T(i==1 and "Crafting" or "Gathering"),i==1 and green or muted)
    end
    s:button(126,225,140,36,T("Cancel"),H.close)
    s:button(276,225,160,36,T("Sync"),function()
        local jobs={}
        for i,p in ipairs(S.mine) do if draft[i] then jobs[#jobs+1]=p end end
        S.people[1].jobs=jobs
        if #jobs>0 then player=1 personal="" end
        H.close() H.redraw()
    end,"primary")
end
local function byPlayer(s)
    local people={}
    for i,p in ipairs(S.people) do if matches(p.name,search) then people[#people+1]=i end end
    local function rank(id)
        local p=S.people[id]
        return (starred[id] and 4 or 0)+(#p.jobs>0 and 2 or 0)+(p.online and 1 or 0)
    end
    table.sort(people,function(a,b)
        if rank(a)~=rank(b) then return rank(a)>rank(b) end
        return S.people[a].name<S.people[b].name
    end)
    local left=math.floor((s.w-16)*5/12)
    s:box(0,60,left,s.h-60)
    s:search(14,74,left-28,T("Search player..."),search,function(v)
        search=v s.scrolls.players.offset=0 H.filter()
    end)
    local list=s:scroll("players",14,118,left-20,s.h-130)
    for j,id in ipairs(people) do
        local p,y=S.people[id],(j-1)*68
        local row=list:card(0,y,list.w,62,player==id,function()
            player=id personal=""
            if s.scrolls.personal then s.scrolls.personal.offset=0 end
            H.redraw()
        end)
        local shared=#p.jobs>0
        if not shared and id~=player then F.ui.style(row,"0b0e16","1a2030") end
        person(list,10,y+6,list.w-92,p)
        local x=11
        if not shared then list:badge(x,y+33,100,19,T("Not shared"),"69788f","141824","22293c") end
        for _,v in ipairs(p.jobs) do
            local label=v.name.." ("..v.skill..")"
            local width=H.measure(label,11,true)+16
            list:badge(x,y+33,width,19,label,green,"182033","205047")
            x=x+width+5
        end
        list:button(list.w-72,y+16,28,28,"",function() H.whisper(p) end,"plain",7)
        favorite(list,list.w-38,y+16,id)
    end
    list:finish(#people*68)
    local p,x,w=S.people[player],left+16,s.w-left-16
    s:box(x,60,w,s.h-60)
    person(s,x+14,78,w-245,p,14)
    s:label(x+219,78,104,21,status(p),muted,11)
    favorite(s,s.w-77,74,player)
    s:button(s.w-42,74,28,28,"",function() H.whisper(p) end,purple,7)
    s:box(x+14,114,w-28,1,"22293c")
    if #p.jobs==0 then
        s:label(x+14,156,w-28,38,T("Professions not shared"),muted,12,false,"CENTER")
        if player==1 then s:button(x+w/2-96,206,192,32,T("Sync professions"),syncModal,"primary") end
        return
    end
    s:search(x+14,128,w-28,T("Search this player's recipes..."),personal,function(v)
        personal=v s.scrolls.personal.offset=0 H.filter()
    end)
    list=s:scroll("personal",x+14,173,w-20,s.h-186)
    local y=0
    for _,v in ipairs(p.jobs) do
        local recipes={}
        for _,r in ipairs(v.recipes) do if matches(r,personal) then recipes[#recipes+1]=r end end
        local h=49+math.max(1,math.ceil(#recipes/2))*39
        list:box(0,y,list.w,h,"0e121b","222a3e")
        list:label(12,y+8,list.w-64,23,v.name.." ("..v.skill..")",gold,12,true)
        list:label(list.w-52,y+8,38,23,#recipes,muted,10,false,"RIGHT")
        for j,r in ipairs(recipes) do
            local width=(list.w-30)/2
            local xx,yy=12+(j-1)%2*(width+6),y+38+math.floor((j-1)/2)*39
            list:box(xx,yy,width,33,"141926","242d44")
            list:label(xx+9,yy,width-18,33,r,white,12):SetWordWrap(true)
        end
        if #recipes==0 then list:label(12,y+38,list.w-24,28,T("No results"),muted) end
        y=y+h+12
    end
    list:finish(y)
end
local function byProfession(s)
    local recipes,counts={},{}
    for _,name in ipairs(professions) do recipes[name]={} counts[name]=0 end
    for i,p in ipairs(S.people) do
        for _,v in ipairs(p.jobs) do
            local map=recipes[v.name]
            for _,r in ipairs(v.recipes) do
                if not map[r] then counts[v.name]=counts[v.name]+1 map[r]={} end
                table.insert(map[r],{id=i,skill=v.skill})
            end
        end
    end
    local names={}
    for r in pairs(recipes[job]) do if matches(r,craft) then names[#names+1]=r end end
    table.sort(names)
    local active=recipes[job][recipe] and matches(recipe,craft) and recipe or names[1]
    local left,mid=math.floor((s.w-32)/4),math.floor((s.w-32)*5/12)
    local x=left+16
    s:box(0,60,left,371)
    for i,name in ipairs(professions) do
        local y=71+(i-1)*39
        s:button(10,y,left-20,34,name,function()
            job=name recipe=nil craft="" s.scrolls.crafts.offset=0 H.redraw()
        end,job==name and "on" or "dark",nil,true)
        s:button(left-52,y+7,32,20,tostring(counts[name]),nil,"plain",nil,false,10,true)
    end
    s:box(x,60,mid,s.h-60)
    s:label(x+14,71,mid-64,25,job,gold,13,true)
    s:label(x+mid-48,71,34,25,#names,muted,11,false,"RIGHT")
    s:box(x+14,103,mid-28,1,"22293c")
    s:search(x+14,116,mid-28,T("Search recipes..."),craft,function(v)
        craft=v s.scrolls.crafts.offset=0 H.filter()
    end)
    local list=s:scroll("crafts",x+14,160,mid-20,s.h-172)
    if #names==0 then list:label(0,28,list.w,30,T("No recipes"),muted,12,false,"CENTER") end
    for i,r in ipairs(names) do
        local online,y=0,(i-1)*43
        local makers=recipes[job][r]
        for _,c in ipairs(makers) do if S.people[c.id].online then online=online+1 end end
        local b=list:button(0,y,list.w,37,r,function() recipe=r H.redraw() end,active==r and "on" or "dark",nil,true,12)
        b.label:SetWidth(list.w-70)
        b.label:SetWordWrap(true)
        list:button(list.w-52,y+8,43,21,F.ui.color(online,green).."/"..#makers,nil,"plain",nil,false,10,true)
    end
    list:finish(#names*43)
    x=x+mid+16
    local width=s.w-x
    s:box(x,60,width,s.h-60)
    s:label(x+12,67,width-24,36,active or T("Select a recipe"),gold,12,true):SetWordWrap(true)
    s:box(x+12,108,width-24,1,"22293c")
    local crafters=recipes[job][active] or {}
    table.sort(crafters,function(a,b)
        local p,q=S.people[a.id],S.people[b.id]
        if p.online~=q.online then return p.online end
        if starred[a.id]~=starred[b.id] then return starred[a.id] or false end
        return p.name<q.name
    end)
    list=s:scroll("makers",x+12,119,width-18,s.h-132)
    if #crafters==0 then list:label(0,28,list.w,30,T("No crafters"),muted,12,false,"CENTER") end
    for i,c in ipairs(crafters) do
        local p,y=S.people[c.id],(i-1)*63
        list:box(0,y,list.w,57,"0e121b","242d42")
        person(list,9,y+6,list.w-87,p)
        list:label(23,y+28,list.w-106,22,F.ui.color(status(p),p.online and green or muted).."  •  "..T("Skill").." "..c.skill,muted,11)
        favorite(list,list.w-72,y+14,c.id)
        list:button(list.w-38,y+14,28,28,"",function() H.whisper(p) end,purple,7)
    end
    list:finish(#crafters*63)
end
local checking
H.onOpen[4]=function()
    local session={}
    checking=session
    C_Timer.After(.65,function()
        if checking~=session then return end
        checking=nil
        if H.section==4 then H.filter() end
    end)
end
H.builders[4]=function(s)
    s:box(0,0,294,39)
    for i,label in ipairs({"By player","By profession"}) do
        s:button(4+(i-1)*146,4,140,31,T(label),function() byJob=i==2 H.redraw() end,byJob==(i==2) and "on" or "nav")
    end
    s:box(0,48,s.w,1,"22293d")
    local synced=#S.people[1].jobs>0
    local status=T(checking and "Checking..." or "Up to date")
    s:label(s.w-357,5,152,29,status,checking and gold or green,11,true,"RIGHT")
    if not checking then
        s:button(s.w-230-H.measure(status,11,true),9,21,21,"",nil,{"0b0e16","0b0e16",green},15)
    end
    local sync=s:button(s.w-192,4,192,31,T("Sync professions"),syncModal,synced and "soft" or "primary")
    refreshMark(sync,not synced)
    if byJob then byProfession(s) else byPlayer(s) end
end


local tab,selected,query=1,nil,""
local tabNames={"Raid supplies","Materials","Enchanting & reagents","BoE gear","Raid trophies"}
local quality={COMMON={"141a25","475569","e2e8f0"},UNCOMMON={"0d241c","22824a","4ade80"},
    RARE={"101f39","295fac","60a5fa"},EPIC={"241636","8945c3","c084fc"}}
local syncedAt,updated,loading,ready="18:20",false,false,0
local function remaining() return math.max(0,math.ceil(ready-GetTime())) end
local function requestLabel()
    if loading then return T("Searching...") end
    local n=remaining()
    return T("Request data")..(n>0 and " ("..n..T("s")..")" or "")
end
-- Simulate the mockup's one newer snapshot locally, with no guild traffic.
local function request()
    if remaining()>0 then return end
    loading,ready=true,GetTime()+12
    local function refresh()
        if H.section==5 then H.filter() end
    end
    local function tick()
        if remaining()==0 then refresh() return end
        if H.section==5 then H.body.request.label:SetText(requestLabel()) end
        C_Timer.After(1,tick)
    end
    refresh()
    C_Timer.After(1,tick)
    C_Timer.After(.55,function()
        loading=false
        local fresh=not updated
        if fresh then
            updated,syncedAt=true,date("%H:%M")
            S.bank[1][1].count=18
            S.bank[1][10]={name="Free Action Potion",count=15,quality="COMMON",icon=134715,
                info="Immunity to Stun and Movement Impairing for 30 sec"}
        end
        refresh()
        if H.section==5 then
            local message=H.body:button((H.body.w-360)/2,6,360,34,
                T(fresh and "Bank updated by Drunk Wolf" or "No newer snapshot"),nil,fresh and "good" or "on",nil,false,12,true)
            C_Timer.After(2,function()
                if H.section==5 and H.body.pool.top[H.body.used.top]==message then H.filter() end
            end)
        end
    end)
end
H.builders[5]=function(s)
    local w,h=s.w,s.h
    local x,occupied,searching=0,0,query:find("%S")
    for i,roman in ipairs({"I","II","III","IV","V"}) do
        local count=0
        for _,it in pairs(S.bank[i]) do
            if i==tab then occupied=occupied+1 end
            if searching and matches(it.name,query) then count=count+1 end
        end
        local name=T(tabNames[i])
        local width=H.measure(name,12,true)+55+(count>0 and 28 or 0)
        local b=s:button(x,0,width,31,name,function() tab=i selected=nil H.redraw() end,i==tab and "on" or "plain")
        b.label:ClearAllPoints()
        F.ui.place(b.label,35,0,width-42-(count>0 and 28 or 0),31)
        s:button(x+8,6,24,19,roman,nil,"link",nil,false,10,true)
        if count>0 then
            s:button(x+width-31,6,24,19,tostring(count),nil,{"10b981","10b981","090c13"},nil,false,10,true)
        end
        x=x+width+6
    end
    local y=x+465>w and 38 or 0
    local who=updated and S.people[6] or S.people[2]
    s:badge(w-460,y,274,31,T("Updated by").."  "..F.ui.color(who.name,white).."  ("..syncedAt..")",muted)
    local enabled=remaining()==0
    s.request=s:button(w-178,y,178,31,requestLabel(),enabled and request or nil,enabled and "primary" or "plain",nil,false,11)
    refreshMark(s.request,enabled)
    y=y+43
    s:box(0,y,w,1,"22293d")
    y=y+12
    s:box(0,y,w,h-y,"121621","2a334a")
    local name=T(tabNames[tab])
    local tw=H.measure(name,14,true)+15
    s:label(15,y+13,tw,30,name,gold,14,true)
    s:label(15+tw,y+13,65,30,occupied.."/98",muted,11)
    s:search(w-421,y+13,224,T("Search items..."),query,function(v) query=v H.filter() end)
    s:badge(w-186,y+13,171,31,(updated and "4965g" or "4820g").."    "..F.ui.color(updated and "80s" or "45s","cbd5e1").."    "..F.ui.color("12c","dc905b"),gold,"0b0e16","283148")
    y=y+56
    local size=math.floor(math.min((w-126)/14,(h-y-119)/7))
    local gridW,gridH=size*14+98,size*7+56
    local start=(w-gridW)/2
    s:box(start,y,gridW,gridH,"090c13","1e2536")
    local footer=y+gridH+10
    s:box(14,footer,w-28,44,"0c1018","222a3e")
    local title=s:label(28,footer,w/2-30,44,"",muted,12,true)
    local info=s:label(w/2,footer,w/2-28,44,"",green,11,false,"RIGHT")
    local slots={}
    local function paint(i)
        local b=slots[i]
        if not b then return end
        local it=S.bank[tab][i]
        local found=searching and it and matches(it.name,query)
        local style=it and quality[it.quality]
        F.ui.style(b,style and style[1] or "0e131e",
            selected==i and "ffffff" or found and gold or style and style[2] or "1b2233")
        b:SetAlpha(searching and not found and .25 or 1)
    end
    local function details(i)
        local prev=selected
        selected=i
        paint(prev) paint(i)
        local it=S.bank[tab][i]
        title:SetText(it and ("|T"..it.icon..":20:20|t  "..F.ui.color("["..it.name.."]",quality[it.quality][3]).."    ×"..it.count) or T("Hover over or select an item"))
        info:SetText(it and it.info or "")
    end
    for i=1,98 do
        local it=S.bank[tab][i]
        local col,row=(i-1)%14,math.floor((i-1)/14)
        local b=s:button(start+10+col*(size+6),y+10+row*(size+6),size,size,"",function() details(it and i or nil) end,"dark")
        slots[i]=b
        paint(i)
        if it then
            if not b.picture then b.picture=b:CreateTexture(nil,"ARTWORK") end
            local n=math.min(28,size-6)
            b.picture:ClearAllPoints()
            F.ui.place(b.picture,(size-n)/2,(size-n)/2,n,n)
            b.picture:SetTexture(it.icon)
            b.picture:SetTexCoord(.07,.93,.07,.93)
            b.picture:Show()
            b.label:SetText(it.count>1 and tostring(it.count) or "")
            b.label:SetJustifyH("RIGHT")
            b.label:ClearAllPoints()
            F.ui.place(b.label,1,size-16,size-5,15)
            F.ui.font(b.label,10,true)
            b.label:SetShadowOffset(1,-1)
            b.label:SetShadowColor(0,0,0,1)
            b.enter=function() details(i) end
        end
    end
    details(selected)
end
