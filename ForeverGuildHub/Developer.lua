local _, F = ...
local T=F.T

-- Synthetic records live only in the preview. Never register fake units with
-- the client's event system or swap out the SavedVariables tables.
local raiders = {
    {"Mira Dawnfall","MAGE"}, {"Garr Stoneward","WARRIOR"}, {"Iris Vale","PRIEST"},
    {"Thorn Ashwood","DRUID"}, {"Rook Blackwell","ROGUE"}, {"Sera Stormcall","SHAMAN"},
    {"Finn Wildheart","HUNTER"}, {"Orin Brightshield","PALADIN"}, {"Nyx Duskveil","WARLOCK"},
    {"Luna Frostwind","MAGE"}, {"Bram Ironhide","WARRIOR"}, {"Tess Amberleaf","PRIEST"},
}
local tokens = {}
for _,ids in pairs(F.tierTokens) do
    for slot,id in ipairs(ids) do tokens[id] = slot end
end

local function sampleGear(seed,excluded)
    local gear = {}
    for slot,positions in pairs(F.slots) do
        local pool = F.hints[slot]
        if pool then
            local cursor = seed
            for _,position in ipairs(positions) do
                for attempt=1,#pool do
                    local id = pool[cursor % #pool+1]
                    cursor = cursor+1
                    if not tokens[id] and not excluded[id] then
                        gear[position] = id
                        break
                    end
                end
            end
        end
    end
    return gear
end

function F.newPreview(boss,items,killed)
    local state = {boss=boss,items=items,killed=killed,name=raiders[1][1],bank={},
        db={},roster={},inspected={},acquired={},tierLoot={},awards={}}
    local excluded = {}
    for _,id in ipairs(items) do excluded[id] = true end
    local now = GetServerTime()
    for n,player in ipairs(raiders) do
        local name,class = player[1],player[2]
        local gear = sampleGear(n,excluded)
        local codes = {0,0,0,0,0,0}
        for i=1,n%7 do
            local id = F.tierClasses[class][1][i]
            if i%4 == 1 then gear[F.slots[F.tierSlots[i]][1]] = id
            elseif i%4 == 2 then codes[i] = 2
            elseif i%4 == 3 then codes[i] = 1
            else codes[i] = 6 end
        end
        state.db[name] = {class=class,equip=gear,wishlist={},updatedAt=now-n*45,codes=codes}
        state.roster[name] = {class=class}
        if n%3 == 0 then state.inspected[name] = {at=now,equip=gear} end
    end
    -- Rotate the first candidate per drop, keeping wishes within slot limits
    -- and leaving the tested token's slot open for every eligible recipient.
    for k,id in ipairs(items) do
        local slot, accepted = F.slot(id),0
        for j=1,#raiders do
            local name = raiders[(j+k-2)%#raiders+1][1]
            local r = state.db[name]
            local tokenSlot = tokens[id]
            if not tokenSlot or F.tierClasses[r.class].lookup[id] then
                for offset=0,2 do
                    local p = (accepted+offset)%3+1
                    if #F.conflicts(r.wishlist,id,slot,p)==0 then
                        r.wishlist[id] = {slot=slot,p=p}
                        accepted = accepted+1
                        if tokenSlot then
                            r.codes[tokenSlot] = 0
                            r.equip[F.slots[slot][1]] = nil
                        end
                        break
                    end
                end
            end
            if accepted >= (k == 1 and 10 or 6) then break end
        end
    end
    for _,r in pairs(state.db) do
        r.tier = table.concat(r.codes)
        r.codes = nil
    end
    return state
end

local function award(state,id,name)
    local boss=state.run and state.run.bosses[#state.run.bosses]
    for _,d in ipairs(boss and boss.drops or {}) do
        if d.id==id then
            if state.awards[id] then d.winner,d.awarded=nil,nil
            else d.winner,d.awarded=name,GetServerTime() end
        end
    end
    if state.awards[id] then
        state.awards[id] = nil
        state.acquired,state.tierLoot = {},{}
        for other,recipient in pairs(state.awards) do F.recordLoot(state,recipient,other) end
    else
        state.awards[id] = name
        F.recordLoot(state,name,id)
    end
end

local developer
local function buildDeveloper(ui)
    local panel=CreateFrame("Frame","ForeverGuildHubDeveloper",UIParent)
    panel:SetSize(318,628)
    panel:SetScale(math.min(1,(UIParent:GetHeight()-20)/628,(UIParent:GetWidth()-20)/318))
    panel:SetPoint("LEFT",UIParent,"LEFT",10,0)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    panel:Hide()
    panel:SetScript("OnHide",function() F.exitPreview() end)
    table.insert(UISpecialFrames,"ForeverGuildHubDeveloper")
    panel:EnableMouse(true)
    ui.background(panel,0.043,0.059,0.087,0.99)
    ui.background(ui.panel(panel,0,0,318,3),0.94,0.55,0.22)
    local gold,muted = "ffd681","abbaca"
    local function label(y,h,value,font)
        return ui.text(panel,12,y,294,h,value,font or "GameFontHighlightSmall")
    end
    local function action(x,y,w,value,fn)
        return ui.button(panel,x,y,w,28,value,fn)
    end
    label(10,28,"Developer  /  Raid test","GameFontNormalLarge")
    action(276,10,30,"X",F.exitPreview)
    label(40,20,ui.color("Local only. No real items are awarded.",muted))
    local raidIndex,bossIndex,raid,boss,chosen,simulation
    local recipient,previous,focused,rows
    local function setup(r,b)
        if r~=raidIndex then simulation=nil end
        raidIndex,bossIndex = r,b
        raid = F.raids[r]
        boss = raid.bosses[b]
        chosen,previous,recipient = {},nil,1
        for i=1,math.min(3,#boss.items) do chosen[boss.items[i]] = true end
        F.closeTestView()
        F.Loot.resetUI()
        F.preview = F.newPreview(boss,boss.items,false)
        panel.redraw(boss.items[1])
    end
    local function moveBoss(delta)
        local i = bossIndex
        repeat i = (i-1+delta)%#raid.bosses+1 until not raid.bosses[i].group
        setup(raidIndex,i)
    end
    local function picker(y,fn)
        action(12,y,30,"<",function() fn(-1) end)
        action(276,y,30,">",function() fn(1) end)
        return ui.text(panel,44,y,230,28,"","GameFontNormal","CENTER")
    end
    local raidName = picker(67,function(delta) setup((raidIndex-1+delta)%#F.raids+1,1) end)
    local bossName = picker(100,moveBoss)
    local selection = label(135,20,"")
    local pool = ui.list(panel,12,159,294,221,6,function(row,w,h)
        row.check = ui.text(row,4,0,28,h,"","GameFontNormal","CENTER")
        row.title = ui.text(row,36,0,w-40,h,"","GameFontHighlightSmall")
        ui.tipTarget(row)
        row:SetScript("OnClick",function(self)
            chosen[self.id] = not chosen[self.id] or nil
            panel.redraw(focused)
        end)
    end,function(row,id)
        row.id = id
        row.title:SetText((ui.item(id)))
        row.check:SetText(chosen[id] and "[x]" or "[ ]")
        ui.active(row,chosen[id])
    end)
    local function selectedItems()
        local ids = {}
        for _,id in ipairs(boss.items) do if chosen[id] then ids[#ids+1]=id end end
        return ids
    end
    action(12,386,114,"Random 3",function()
        local bag = {}
        for i,id in ipairs(boss.items) do bag[i] = id end
        chosen = {}
        for i=1,math.min(3,#bag) do chosen[table.remove(bag,math.random(#bag))] = true end
        panel.redraw(focused)
    end)
    action(132,386,70,"Clear",function() chosen = {} panel.redraw(focused) end)
    local kill = action(208,386,98,"Kill boss",function()
        local ids = selectedItems()
        if #ids == 0 then return end
        F.closeTestView()
        F.Loot.resetUI()
        F.preview = F.newPreview(boss,ids,true)
        previous,recipient = nil,1
        panel.redraw(ids[1])
        F.Loot.simulate(F.preview,simulation)
        simulation=F.preview.run
    end)
    local phase = label(425,22,"","GameFontNormal")
    local current = picker(450,function(delta)
        local items=F.preview.items
        for i,id in ipairs(items) do
            if id==focused then panel.redraw(items[(i-1+delta)%#items+1]) return end
        end
    end)
    local who = picker(481,function(delta)
        if #rows == 0 then return end
        recipient = (recipient-1+delta)%#rows+1
        panel.redraw(focused)
    end)
    local give = action(12,517,294,"Award loot",function()
        local s = F.preview
        if not s.killed or not rows[recipient] then return end
        award(s,focused,rows[recipient].name)
        panel.redraw(focused)
        F.refresh()
    end)
    action(12,556,144,"Loot Table",function() F.Loot.open() end)
    action(162,556,144,"Reset test",function() simulation=nil setup(raidIndex,bossIndex) end)
    action(12,590,144,"Test views",function() F.openTestView(F.preview,focused) end)
    action(162,590,144,"Exit test",F.exitPreview)
    local lastBoss
    function panel.redraw(id)
        local s = F.preview
        id=id or focused
        focused=id
        if previous ~= id then previous,recipient = id,1 end
        raidName:SetText(raid.name)
        bossName:SetText(boss.name)
        local count = #selectedItems()
        selection:SetText(ui.color(T("DROPS FOR NEXT KILL").."    "..count.." / "..#boss.items,gold))
        pool:update(boss.items,lastBoss ~= boss)
        lastBoss = boss
        kill:SetEnabled(count > 0)
        ui.active(kill,count > 0)
        phase:SetText(s.killed and T("Boss defeated").."  /  "..#s.items.." "..T("drops") or T("Preview  /  Choose drops and kill boss"))
        local isDrop = false
        for _,drop in ipairs(s.items) do if drop == id then isDrop = true end end
        local ready = s.killed and isDrop and not s.empty
        rows = ready and F.candidates(id,false,s) or {}
        local player = rows[recipient]
        local winner = s.awards[id]
        current:SetText(isDrop and ui.item(id) or T("Select a drop."))
        who:SetText(winner or (player and ui.priority(player.p).."   "..player.name) or T("Select a candidate"))
        give:SetEnabled(player ~= nil)
        give.label:SetText(winner and T("Undo award") or T("Award loot"))
        ui.active(give,player ~= nil)
    end
    function panel.start()
        simulation=nil
        setup(raidIndex or 1,bossIndex or 1)
    end
    return panel
end

function F.refreshDeveloper()
    if F.preview and developer and developer:IsShown() then developer.redraw() end
end

function F.exitPreview()
    if not F.preview then return end
    F.preview=nil
    if F.guild.live and F.mainVisible() then F.hub.go(F.hub.section) end
    F.closeTestView()
    developer:Hide()
    F.Loot.resetUI()
    F.fitMain()
end

function F.toggleDeveloper()
    if F.preview then F.exitPreview() return end
    if not developer then developer=buildDeveloper(F.ui) end
    developer:Show()
    developer.start()
    if F.guild.live and F.mainVisible() then F.hub.go(F.hub.section) end
    if F.mainVisible() then F.fitMain() end
end

function F.developerWidth()
    return F.preview and developer and developer:IsShown() and 338*developer:GetScale() or 0
end
