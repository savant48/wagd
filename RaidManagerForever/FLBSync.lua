local _, F = ...
-- Auto-sync with Forever Leveling BiS: after the gear changes, repeat the last
-- manual import and ask before writing anything. Only wishes that an import
-- wrote, and the player has not touched since, are ever moved or removed.
local sync={}
F.flbsync=sync
local T,flb=F.T,F.flb

local SETTLE,RETRY,RETRIES,LOGIN=3,1.5,4,10
local ticket,attempts,resume=0,0,false
local popup,shown

local function state(create)
    local db=RaidManagerForeverDB
    if not db or not F.name then return end
    if not db.flbSync then
        if not create then return end
        db.flbSync={}
    end
    if not db.flbSync[F.name] and create then db.flbSync[F.name]={skip={},imported={}} end
    return db.flbSync[F.name]
end
sync.state=state

-- Shirt and tabard never change a rating.
local function gear()
    local equip=F.equipment("player")
    if not equip then return end
    equip[4],equip[19]=0,0
    return table.concat(equip,",")
end

local function wishCopy(w) return {slot=w.slot,p=w.p,link=w.link} end
local function copy(list)
    local out={}
    for id,w in pairs(list) do out[id]=wishCopy(w) end
    return out
end
local function same(a,b) return a~=nil and b~=nil and a.slot==b.slot and a.p==b.p and a.link==b.link end
local function keys(t)
    local out={}
    for id in pairs(t) do out[#out+1]=id end
    table.sort(out)
    return out
end
local function signature(list)
    local out={}
    for _,id in ipairs(keys(list)) do
        local w=list[id]
        out[#out+1]=id..":"..w.slot..":"..w.p..(w.link and ":"..tostring(w.link) or "")
    end
    return table.concat(out," ")
end

-- Called by Apply Import, after the wishlist has been written.
function sync.remember(options,lines,rows,unchecked,written)
    local s=state(true)
    if not s then return end
    local line
    for _,v in ipairs(lines) do
        if v.line==options.line then line=v end
    end
    local saved={spec=line and line.spec,setup=options.setup,weights=line and line.weights,
        raid=options.raid and options.raid.name,depth=options.depth,mode=options.mode,
        upgrades=options.upgrades,set=options.set,overrides={},source="score"}
    if options.source~="score" then
        for _,list in ipairs(flb.wishLists()) do
            if list.index==options.source then saved.source,saved.list,saved.index="list",list.name,list.index end
        end
    end
    for id,o in pairs(options.overrides) do saved.overrides[id]={p=o.p,slot=o.slot,group=o.group} end
    s.options=saved
    -- An item shown and ticked is wanted again; an unticked one stays out.
    for _,row in ipairs(rows) do
        if not row.status then
            s.skip[row.id]=unchecked[row.id] or nil
            if row.head and not unchecked[row.id] then s.skip[row.head]=nil end
        end
    end
    local imported={}
    for id,w in pairs(s.imported) do
        if same(w,F.me.wishlist[id]) then imported[id]=w end
    end
    for id,w in pairs(written) do imported[id]=w end
    s.imported=imported
    s.gear,s.declined=gear(),nil
    sync.hide()
end

-- The saved settings as plan options, or nil when FLB no longer has them.
local function restore(saved)
    local line=flb.findLine(saved,flb.specLines())
    if not line then return end
    local options={line=line.line,setup=line.setup,depth=saved.depth,mode=saved.mode,
        upgrades=saved.upgrades,set=saved.set,overrides=saved.overrides,source="score"}
    if saved.source=="list" then
        local found
        for _,list in ipairs(flb.wishLists()) do
            if list.name==saved.list and (not found or list.index==saved.index) then found=list.index end
        end
        if not found then return end
        options.source=found
    end
    if saved.raid then
        for _,raid in ipairs(F.raids) do
            if raid.name==saved.raid then options.raid=raid end
        end
        if not options.raid then return end
    end
    return options,line
end

-- Compares the wishlist with what the saved import would give now. Writes
-- nothing to the wishlist. Returns nil when it cannot be worked out.
function sync.plan(waiting)
    local s=state()
    if not (s and s.options and flb.available()) then return end
    local failures=flb.failures
    local options,line=restore(s.options)
    if not options then return end
    local wishlist=F.me.wishlist
    for _,id in ipairs(keys(s.imported)) do
        -- Taken off by hand: not wanted. Moved by hand: the player's own from now on.
        if not wishlist[id] then s.skip[id],s.imported[id]=true,nil
        elseif not same(wishlist[id],s.imported[id]) then s.imported[id]=nil end
    end
    local base,kept,loading=copy(wishlist),{},false
    for id in pairs(s.imported) do
        -- An item FLB cannot rate right now stays where it is, with its pair.
        if flb.loading(id,options.line) then
            kept[id],loading=true,true
            local other=F.partner(wishlist,id)
            if other and s.imported[other] then kept[other]=true end
        end
    end
    for id in pairs(s.imported) do
        if not kept[id] then base[id]=nil end
    end
    options.base,options.waiting,options.skip=base,waiting,s.skip
    local plan=flb.plan(options)
    -- Without FLB's tooltip block Best in slot is unknown: move nothing.
    if flb.failures>failures or plan.noBis then return end
    local target,ours,rows=copy(base),{},{}
    for id in pairs(kept) do ours[id]=true end
    for _,row in ipairs(plan.rows) do
        if not row.status and not s.skip[row.id] and not (row.head and s.skip[row.head]) then rows[#rows+1]=row end
    end
    table.sort(rows,function(a,b)
        if a.p~=b.p then return a.p<b.p end
        return a.id<b.id
    end)
    for _,row in ipairs(rows) do
        if not target[row.id] and F.wishable(row.id) and row.slot==F.slot(row.id,row.slot=="WEAPON_OFF")
            and flb.fits(target,row.id,row.slot,row.p) then
            local had=target[F.head() or 0]
            local head=flb.put(target,row.id,row.slot,row.p)
            ours[row.id]=true
            if head and not had then ours[head]=true end
        end
    end
    local result={target=target,ours=ours,before=signature(wishlist),removed={},moved={},added={},
        pending=plan.pending,loading=loading or next(plan.pending)~=nil,line=line}
    for _,id in ipairs(keys(wishlist)) do
        if not target[id] then result.removed[#result.removed+1]=id
        elseif not same(wishlist[id],target[id])
            -- A hand-made head that only gains its link is not worth a line.
            and (ours[id] or wishlist[id].p~=target[id].p) then result.moved[#result.moved+1]=id end
    end
    for _,id in ipairs(keys(target)) do
        if not wishlist[id] then result.added[#result.added+1]=id end
    end
    result.count=#result.removed+#result.moved+#result.added
    result.signature=result.before.." > "..signature(target)
    return result
end

function sync.hide()
    shown,resume=nil,false
    F.notify.set("sync",{})
    if popup then popup.frame:Hide() end
end

local schedule

local function apply()
    local s,result=state(),shown
    if not (s and result) then return end
    -- The list moved on while the popup was open: work it out again first.
    if signature(F.me.wishlist)~=result.before or gear()~=result.gear then return schedule(0) end
    local list=F.me.wishlist
    for _,id in ipairs(result.removed) do list[id]=nil end
    local imported={}
    for id,w in pairs(result.target) do
        if result.ours[id] then
            list[id],imported[id]=wishCopy(w),wishCopy(w)
        elseif not same(list[id],w) then list[id]=wishCopy(w) end
    end
    s.imported,s.gear,s.declined=imported,result.gear,nil
    sync.hide()
    F.changed()
    F.refresh()
end

local function decline()
    local s=state()
    if s and shown then s.gear,s.declined=shown.gear,shown.signature end
    sync.hide()
end

local function summary(saved,line)
    local parts={(line.label:gsub("|T.-|t%s*",""))}
    parts[#parts+1]=saved.source=="list" and T("flb_src_list"):format(saved.list)
        or saved.raid or T("flb_all_raids")
    parts[#parts+1]=T("flb_depth_p"..saved.depth)
    parts[#parts+1]=T("flb_mode_"..saved.mode)
    return table.concat(parts," · ")
end

local function build()
    local U,H=F.ui,F.hub
    local frame=CreateFrame("Frame","RaidManagerForeverSyncPopup",UIParent)
    frame:SetSize(380,200)
    -- Below the raid invite popup, which sits at -130.
    frame:SetPoint("TOP",UIParent,"TOP",0,-230)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",function(self) self:StartMoving() end)
    frame:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    U.style(frame,"modal")
    return {frame=frame,surface=H.surface(frame,0,0,380,200,1)}
end

local function show(result)
    local H,U=F.hub,F.ui
    local s=state()
    popup=popup or build()
    local lines={}
    local function add(id,sign,tint,slot,p)
        lines[#lines+1]={text=sign..flb.name(id).."  ("..F.slotName(slot)..", "..p..")",tint=tint}
    end
    for _,id in ipairs(result.removed) do
        local w=F.me.wishlist[id]
        add(id,"- ","negative",w.slot,"P"..w.p)
    end
    for _,id in ipairs(result.added) do
        local w=result.target[id]
        add(id,"+ ","gain",w.slot,"P"..w.p)
    end
    for _,id in ipairs(result.moved) do
        local old,new=F.me.wishlist[id],result.target[id]
        add(id,"",H.white,new.slot,old.p==new.p and "P"..new.p or "P"..old.p.." > P"..new.p)
    end
    local height=math.min(#lines,8)*18
    local total=height+142
    popup.frame:SetSize(380,total)
    popup.frame:SetScale((F.guild.settings.uiScale or 85)/100)
    local m=popup.surface
    m.frame:SetSize(380,total)
    m.w,m.h=380,total
    m:begin()
    m:label(14,8,320,22,"Forever Leveling BiS",H.gold,U.M.fontMd,true)
    m:button(344,8,24,22,"X",decline,"plain")
    m:label(14,34,352,18,T("flb_sync_question"),H.white)
    m:label(14,52,352,16,summary(s.options,result.line),H.muted,U.M.fontSm)
    m:label(14,70,352,16,T("flb_sync_changes"):format(#result.added,#result.moved,#result.removed),
        #result.removed>0 and "negative" or H.muted,U.M.fontSm,true)
    local list=m:scroll("flbSync",14,90,352,height)
    for i,line in ipairs(lines) do
        list:label(2,(i-1)*18,list.w-4,18,line.text,line.tint,U.M.fontSm)
    end
    list:finish(#lines*18,0)
    m:button(14,total-40,130,28,T("flb_sync_later"),decline,"plain")
    m:button(236,total-40,130,28,T("flb_sync_apply"),apply,"primary")
    popup.frame:Show()
end

-- Not urgent: the window waits behind the icon until the player opens it.
local function offer(result)
    shown=result
    F.notify.set("sync",{result.signature},{title="Forever Leveling BiS",icon="Interface\\Icons\\INV_Scroll_03",
        keep=true,lines=function() return {T("flb_sync_question")} end,
        open=function() if shown and not InCombatLockdown() then show(shown) end end})
    if popup and popup.frame:IsShown() then show(result) end
end

local function check()
    local s=state()
    if not (s and s.auto and s.options and F.me and flb.available()) then return sync.hide() end
    if InCombatLockdown() then
        resume=true
        return
    end
    -- Best in slot is read off a tooltip: wait while the player looks at one.
    if flb.previewOpen() or GameTooltip:IsShown() then return schedule(SETTLE) end
    local now=gear()
    if not now then return schedule(SETTLE) end
    if now==s.gear then return sync.hide() end
    local result=sync.plan(attempts<RETRIES)
    if not result then return sync.hide() end
    if result.loading and attempts<RETRIES then
        attempts=attempts+1
        for id in pairs(result.pending) do
            if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
        end
        return schedule(RETRY,true)
    end
    result.gear=now
    if result.count==0 then
        -- Still loading items may yet change the answer: look again next time.
        if not result.loading then s.gear,s.declined=now,nil end
        return sync.hide()
    end
    if result.signature==s.declined then
        s.gear=now
        return sync.hide()
    end
    offer(result)
end

-- Only the latest request runs, so a burst of equipment events asks once.
schedule=function(delay,retry)
    if not retry then attempts=0 end
    ticket=ticket+1
    local mine=ticket
    C_Timer.After(delay,function()
        if mine==ticket then check() end
    end)
end

function sync.enabled()
    local s=state()
    return s~=nil and s.auto==true
end

function sync.setEnabled(on)
    local s=state(true)
    if not s then return end
    s.auto=on or nil
    if not on then return sync.hide() end
    if not s.options then F.say("flb_auto_first")
    else schedule(SETTLE) end
end

local events=CreateFrame("Frame")
for _,name in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD",
    "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
    events:RegisterEvent(name)
end
events:SetScript("OnEvent",function(_,event)
    if not F.me or not sync.enabled() then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" then schedule(SETTLE)
    elseif event=="PLAYER_ENTERING_WORLD" then schedule(LOGIN)
    elseif event=="PLAYER_REGEN_DISABLED" then
        if popup and popup.frame:IsShown() then
            popup.frame:Hide()
            resume=true
        end
    elseif resume then
        resume=false
        schedule(SETTLE)
    end
end)
