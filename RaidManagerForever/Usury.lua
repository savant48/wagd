local _, F = ...
local H,G,U,T,S=F.hub,F.guild,F.ui,F.T,F.samples
local M=U.M
local gold,muted,white,green=H.gold,H.muted,H.white,H.green
local amber,line="warning","94a3b8"

-- Guild debt book. "1:<id>" is written only by the lender, "2:<id>" only by the borrower.
local Y={}
F.usury=Y
local HISTORY,DECLINED_HISTORY=2592000,604800
local MAX_AMOUNT=99999990000

local scope,filter,query="mine","all",""

local function cut(s,limit)
    if #s<=limit then return s end
    while limit>0 and s:byte(limit+1)>=128 and s:byte(limit+1)<192 do limit=limit-1 end
    return s:sub(1,limit)
end
local function response(id) return G.db.DEBTS["2:"..id] end
local function locked(r) return r and (r.state=="APPROVED" or r.state=="SENT") end

-- Sync ------------------------------------------------------------------------
function Y.allowed(k,v,n,old)
    if type(k)~="string" then return false end
    if k:sub(1,2)=="1:" then
        if type(v.id)~="string" or k~="1:"..v.id or v.lender~=n then return false end
        if old and (v.lender~=old.lender or v.borrower~=old.borrower) then return false end
        if v.deleted then
            if type(v.deletedAt)~="number" then return false end
            return not (old and (old.settledAt or locked(response(v.id))))
        end
        if type(v.borrower)~="string" or v.borrower==v.lender or not (G.members[v.borrower] or old) then return false end
        if type(v.amount)~="number" or v.amount%1~=0 or v.amount<100 or v.amount>MAX_AMOUNT then return false end
        if type(v.createdAt)~="number" or v.settledAt and type(v.settledAt)~="number" then return false end
        if v.comment and (type(v.comment)~="string" or #v.comment>120) then return false end
        return not old or v.amount==old.amount and v.comment==old.comment and v.createdAt==old.createdAt
            and (not old.settledAt or v.settledAt~=nil)
    end
    if type(v.debt)~="string" or k~="2:"..v.debt or v.borrower~=n or type(v.updatedAt)~="number" then return false end
    local base=G.db.DEBTS["1:"..v.debt]
    -- A settled debt may still receive its history, but its answer can no longer change.
    if not base or base.deleted or base.borrower~=n or base.settledAt and old then return false end
    if v.state=="DECLINED" then return not locked(old) end
    return v.state=="APPROVED" or v.state=="SENT"
end

-- Expired history must not come back from a peer that has not cleaned up yet.
function Y.stale(v)
    local now=GetServerTime()
    return (tonumber(v.deletedAt or v.settledAt) or now)<now-HISTORY
        or v.state=="DECLINED" and (tonumber(v.updatedAt) or now)<now-DECLINED_HISTORY
end

function Y.expired(debts,members,complete)
    local now,ids=GetServerTime(),{}
    for k,v in pairs(debts) do
        local id=k:match("^1:(.+)$")
        if id then
            local r=debts["2:"..id]
            if (v.deletedAt or v.settledAt or now)<now-HISTORY
                or r and r.state=="DECLINED" and (r.updatedAt or v.createdAt or now)<now-DECLINED_HISTORY
                or complete and not members[v.lender] and not members[v.borrower] then ids[#ids+1]=id end
        end
    end
    return ids
end

-- Records ---------------------------------------------------------------------
local function state(v,r)
    if v.settledAt then return "SETTLED" end
    if not r then return "PENDING" end
    return r.state=="APPROVED" and "ACTIVE" or r.state
end

local demo
local function demoEntries()
    if not demo then
        demo={}
        for i,d in ipairs(S.debts) do
            demo[i]={id="demo"..i,other=d.other,mine=d.mine,amount=d.amount,comment=d.comment,state=d.state,
                createdAt=GetServerTime()-d.age,settledAt=d.state=="SETTLED" and GetServerTime()-d.age/2 or nil}
        end
    end
    for _,e in ipairs(demo) do
        e.lender=e.mine=="lender" and F.name or e.other
        e.borrower=e.mine=="borrower" and F.name or e.other
    end
    return demo
end

function Y.entries()
    if not G.active() then return demoEntries() end
    local out={}
    for k,v in pairs(G.db.DEBTS) do
        if k:sub(1,2)=="1:" and not v.deleted then
            out[#out+1]={id=v.id,lender=v.lender,borrower=v.borrower,amount=v.amount,comment=v.comment,
                createdAt=v.createdAt,settledAt=v.settledAt,state=state(v,response(v.id)),
                answered=response(v.id) and response(v.id).updatedAt}
        end
    end
    return out
end

local function needsMe(e)
    return e.state=="PENDING" and e.borrower==F.name or e.state=="SENT" and e.lender==F.name
end

function Y.totals(list)
    local owed,owe,waiting=0,0,0
    for _,e in ipairs(list or Y.entries()) do
        if e.state=="ACTIVE" or e.state=="SENT" then
            if e.lender==F.name then owed=owed+e.amount end
            if e.borrower==F.name then owe=owe+e.amount end
        end
        if needsMe(e) then waiting=waiting+1 end
    end
    return owed,owe,waiting
end

function Y.badge()
    if not G.active() or not G.db then return 0 end
    local _,_,waiting=Y.totals()
    return waiting
end

-- A debt that waits for my answer or my confirmation of the money.
function Y.notify()
    local waiting={}
    if G.active() and G.db and G.shares("DEBTS") and H.tabShown(6) then
        for _,e in ipairs(Y.entries()) do if needsMe(e) then waiting[#waiting+1]=e end end
    end
    local keys={}
    for i,e in ipairs(waiting) do keys[i]=F.name..":"..e.id..":"..e.state..":"..(e.answered or 0) end
    table.sort(keys)
    local function open()
        if F.deferred(open) then return end
        if not F.mainVisible() then F.toggle(true) end
        H.go(6)
    end
    F.notify.set("debt",keys,{title="Usury",icon="Interface\\Icons\\INV_Misc_Coin_01",persist=true,
        lines=function()
            local list={}
            for _,e in ipairs(waiting) do
                list[#list+1]=(e.state=="PENDING" and e.lender or e.borrower).."  -  "
                    ..T(e.state=="PENDING" and "Awaiting approval" or "Money sent")
            end
            return list
        end,
        open=open})
end

local function shown(e)
    local mine=e.lender==F.name or e.borrower==F.name
    if scope=="mine" then
        if not mine then return false end
    elseif e.state=="PENDING" or e.state=="DECLINED" then return false end
    if filter=="settled" and e.state~="SETTLED" then return false end
    if filter=="active" and (e.state=="SETTLED" or e.state=="DECLINED") then return false end
    if query=="" then return true end
    return (e.lender.."\n"..e.borrower.."\n"..(e.comment or "")):lower():find(query:lower(),1,true)~=nil
end

local function order(a,b)
    local p,q=needsMe(a),needsMe(b)
    if p~=q then return p end
    local x,y=a.state=="SETTLED",b.state=="SETTLED"
    if x~=y then return y end
    local s,t=x and a.settledAt or a.createdAt,x and b.settledAt or b.createdAt
    if s~=t then return s>t end
    return a.id<b.id
end

-- Actions ---------------------------------------------------------------------
local function reply(e,value)
    G.put("DEBTS","2:"..e.id,{debt=e.id,borrower=F.name,state=value,updatedAt=GetServerTime()},"DEBT_REPLY")
end
local function settle(e)
    local v=G.copy(G.db.DEBTS["1:"..e.id])
    if not v or v.deleted then return end
    v.settledAt=GetServerTime()
    G.put("DEBTS","1:"..e.id,v,"DEBT_SETTLE")
end
local function remove(e)
    G.put("DEBTS","1:"..e.id,{id=e.id,lender=e.lender,borrower=e.borrower,deleted=true,
        deletedAt=GetServerTime()},"DEBT_DELETE")
end
function Y.create(borrower,amount,comment)
    local id=G.id()
    return G.put("DEBTS","1:"..id,{id=id,lender=F.name,borrower=borrower,amount=amount,
        comment=comment~="" and comment or nil,createdAt=GetServerTime()},"DEBT_CREATE")
end

local function act(fn,...)
    if not G.active() then return H.demo() end
    fn(...)
    H.refreshNav()
    H.redraw()
end

-- View ------------------------------------------------------------------------
local function money(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    local g,s=math.floor(copper/10000),math.floor(copper%10000/100)
    return g.."g"..(s>0 and " "..s.."s" or "")
end
local function person(name)
    local member=G.active() and G.members[name]
    local class=member and member.class
    if not G.active() then
        for _,p in ipairs(S.people) do if p.name==name then class=p.classID end end
        if name==F.name then class=F.me.class end
    end
    return H.name({name=name,classID=class})
end

H.places[6]={
    save=function() return {scope=scope,filter=filter,query=query} end,
    load=function(p) scope,filter,query=p.scope,p.filter,p.query end,
}
local draft
local function candidates(search)
    local out={}
    if G.active() then
        for name,m in pairs(G.members) do
            if name~=F.name then out[#out+1]={name=name,classID=m.class,online=m.online} end
        end
    else
        for _,p in ipairs(S.people) do if p.name~=F.name then out[#out+1]=p end end
    end
    local found={}
    for _,p in ipairs(out) do
        if p.name:lower():find(search:lower(),1,true) then found[#found+1]=p end
    end
    table.sort(found,function(a,b)
        if (a.online and true or false)~=(b.online and true or false) then return a.online and true or false end
        return a.name<b.name
    end)
    return found
end

local function save()
    local gp,sp=tonumber(draft.gold) or 0,tonumber(draft.silver) or 0
    local amount=gp*10000+sp*100
    if not draft.who then F.say("Choose a borrower.") return end
    if sp>99 or amount<100 or amount>MAX_AMOUNT then F.say("Enter a valid amount.") return end
    if not G.active() then H.demo() return end
    local comment=cut((draft.comment:gsub("[|%z\1-\31\127]","")),120)
    if not Y.create(draft.who,amount,comment) then return end
    H.close()
    H.refreshNav()
    H.redraw()
end

local function form()
    local s=H.modal(420,276,T("Record debt"))
    s:label(18,42,384,18,T("Borrower"),muted)
    if not draft.who then
        local list
        local function paint()
            list:begin()
            local people=candidates(draft.search)
            list:rows(people,28,function(p,y)
                list:button(0,y,list.w,M.btnH,H.name(p),function() draft.who=p.name form() end,"dark",nil,true)
            end)
            list:scrollTo(0)
        end
        local field=s:field(18,62,384,M.inputH,T("Select guild member..."),draft.search,function(v)
            draft.search=v
            paint()
        end)
        list=s:scroll("borrowers",18,94,384,134)
        paint()
        field:SetFocus()
    else
        local member=G.active() and G.members[draft.who]
        local class=member and member.class
        for _,p in ipairs(not G.active() and S.people or {}) do if p.name==draft.who then class=p.classID end end
        s:button(18,62,384,M.btnH,H.name({name=draft.who,classID=class}),function() draft.who=nil form() end,"dark",nil,true)
        s:label(18,94,384,18,T("Amount"),muted)
        local function number(x,w,key,digits,label,icon)
            local field=s:field(x,114,w,M.inputH,T(label),draft[key],function(v) draft[key]=v end)
            field:SetNumeric(true)
            field:SetMaxLetters(digits)
            local coin=s:get("image",x+w+5,119,14,14)
            coin:SetTexture(icon)
            coin:SetTexCoord(0,1,0,1)
            coin:SetVertexColor(1,1,1)
        end
        number(18,140,"gold",7,"Gold","Interface\\MoneyFrame\\UI-GoldIcon")
        number(188,90,"silver",2,"Silver","Interface\\MoneyFrame\\UI-SilverIcon")
        s:label(18,146,384,18,T("Reason / comment"),muted)
        local field
        field=s:field(18,166,384,M.inputH,T("E.g. Mount loan, flasks, BoE..."),draft.comment,function(v)
            local short=cut(v,120)
            draft.comment=short
            if short~=v then field:SetText(short) end
        end)
    end
    s:button(174,236,110,M.btnLgH,T("Cancel"),H.close,"plain")
    s:button(292,236,110,M.btnLgH,T("Create"),save,"primary")
end
function Y.open()
    draft={search="",gold="",silver="0",comment=""}
    form()
end

local function row(list,e,y,width)
    local settled=e.state=="SETTLED"
    local alpha=settled and .62 or 1
    local card=list:glow(list:box(0,y,width,54,needsMe(e) and "cardAttention" or "card"))
    card:SetAlpha(alpha)
    local left=width-386
    local names=person(e.borrower).."  "..U.color("›",muted).."  "..person(e.lender)
    local title=list:label(8,y+7,left,18,names,white,M.fontMd,true)
    title:SetAlpha(alpha)
    local note=date("%d.%m %H:%M",e.createdAt)..(e.comment and "  •  "..G.plain(e.comment) or "")
    local detail=list:label(8,y+29,left,16,note,muted,M.fontSm)
    detail:SetAlpha(alpha)
    if e.comment then list:full(detail,8,y+29,left,16) end
    local sum=money(e.amount)
    local value=list:label(width-372,y+17,112,20,sum,settled and muted or gold,M.fontMd,true,"RIGHT")
    value:SetAlpha(alpha)
    if settled then
        -- Forever FontStrings have no strikethrough, so the lines are drawn on top.
        list:rule(8,y+16,math.min(left,title:GetStringWidth()),line)
        local w=math.min(112,H.measure(sum,M.fontMd,true))
        list:rule(width-260-w,y+27,w,line)
    end

    local mine=e.lender==F.name
    local other=mine and e.borrower or e.lender
    local badge,tint=T("Awaiting approval"),gold
    if e.state=="ACTIVE" then badge,tint=T("Approved"),white
    elseif e.state=="SENT" then badge,tint=T("Money sent"),amber
    elseif e.state=="DECLINED" then badge,tint=T("Rejected"),"danger"
    elseif settled then badge,tint=T("Settled").." "..date("%d.%m",e.settledAt),green end
    list:label(width-248,y+5,240,18,badge,tint,M.fontSm,true,"RIGHT")

    local buttons={}
    local function add(text,fn,theme,w) buttons[#buttons+1]={text,fn,theme,w or 100} end
    if mine or e.borrower==F.name then
        if e.state=="PENDING" then
            if mine then add(T("Cancel"),function() act(remove,e) end,"bad")
            else
                add(T("Approve"),function() act(reply,e,"APPROVED") end,"good")
                add(T("Reject"),function() act(reply,e,"DECLINED") end,"bad")
            end
        elseif e.state=="ACTIVE" or e.state=="SENT" then
            if mine then add(T("Money received"),function() act(settle,e) end,e.state=="SENT" and "primary" or "good",130)
            elseif e.state=="ACTIVE" then add(T("Money sent"),function() act(reply,e,"SENT") end,"soft",130)
            else add(T("Undo"),function() act(reply,e,"APPROVED") end,"plain") end
        elseif e.state=="DECLINED" and mine then add(T("Dismiss debt"),function() act(remove,e) end,"plain") end
        add("",function() H.whisper({name=other}) end,"plain",28)
    end
    local x=width-8
    for i=#buttons,1,-1 do
        local b=buttons[i]
        x=x-b[4]
        list:button(x,y+25,b[4],M.btnH,b[1],b[2],b[3],b[1]=="" and 7 or nil)
        x=x-5
    end
end

H.builders[6]=function(s)
    local all=Y.entries()
    local owed,owe,waiting=Y.totals(all)
    local card=math.min(190,math.floor((s.w-176)/3))
    for i,v in ipairs({{"Owed to me",money(owed),green},{"I owe",money(owe),amber},{"Awaiting action",tostring(waiting),gold}}) do
        local x=(i-1)*(card+6)
        s:box(x,0,card,42)
        s:label(x+9,3,card-18,16,T(v[1]),muted,M.fontSm)
        s:label(x+9,20,card-18,18,v[2],v[3],M.fontLg,true)
    end
    s:button(s.w-150,7,150,M.btnLgH,T("+ Record debt"),Y.open,"primary")

    local x=0
    local function toggle(label,w,on,fn)
        s:button(x,50,w,M.btnH,T(label),function() fn() H.redraw() end,on and "on" or "plain")
        x=x+w+4
    end
    toggle("My records",96,scope=="mine",function() scope="mine" end)
    toggle("All guild",96,scope=="guild",function() scope="guild" end)
    x=x+6
    toggle("All",48,filter=="all",function() filter="all" end)
    toggle("Active",70,filter=="active",function() filter="active" end)
    toggle("Settled (30d)",118,filter=="settled",function() filter="settled" end)
    s:search(x+4,50,s.w-x-4,T("Search player or comment..."),query,function(v)
        query=v
        H.filter()
    end)

    local entries={}
    for _,e in ipairs(all) do if shown(e) then entries[#entries+1]=e end end
    table.sort(entries,order)
    local top=82
    if G.active() and not G.shares("DEBTS") then
        s:label(0,top,s.w,18,T("Exchange off: your changes will be sent after you turn it on."),gold,M.fontSm)
        top=102
    end
    local list=s:scroll("debts",0,top,s.w,s.h-top)
    list:rows(entries,58,function(e,y) row(list,e,y,list.w) end)
    -- After rows(): it clears whatever the list held before.
    if #entries==0 then list:label(0,28,list.w,30,T("No debt records found."),muted,M.fontMd,false,"CENTER") end
end
