local F = _G.RaidManagerForever
if not F then return end
local T=F.T
local dev={}
F.dev=dev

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

function dev.newPreview(boss,items,killed)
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
    local unique,seen={},{}
    for _,id in ipairs(items) do
        if not seen[id] then seen[id]=true unique[#unique+1]=id end
    end
    for k,id in ipairs(unique) do
        local slot, accepted = F.slot(id),0
        for j=1,#raiders do
            local name = raiders[(j+k-2)%#raiders+1][1]
            local r = state.db[name]
            local tokenSlot = tokens[id]
            if name~=state.name and (not tokenSlot or F.tierClasses[r.class].lookup[id]) then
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
    -- The tester's own cards use a copy of the real wishlist; the test never writes it back.
    local mine = state.db[state.name].wishlist
    for id,w in pairs(F.me.wishlist) do mine[id] = {slot=w.slot,p=w.p} end
    return state
end

local function currentBoss()
    local s=F.preview
    return s and s.run and s.run.bosses[#s.run.bosses]
end

-- Toggle one copy, then rebuild receipts from the drops that still have a winner.
local function award(state,d,name)
    if d.winner then d.winner,d.awarded=nil,nil
    else d.winner,d.awarded=name,GetServerTime() end
    state.awards,state.acquired,state.tierLoot={},{},{}
    for _,v in ipairs(currentBoss().drops) do
        if v.winner then
            state.awards[v.id]=v.winner
            F.recordLoot(state,v.winner,v.id)
        end
    end
end

local notes={"Completes my set","Replacing a blue item","For my second spec"}
local function answerFor(d,mask,random)
    local L=F.Loot
    for i,r in ipairs(L.rows(d)) do
        if r.name~=F.preview.name and not r.auto then
            local answer=random and math.random(1,4) or i%4+1
            if answer==1 and r.p~=1 and not L.free(d.id) then answer=2 end
            if not L.enabled(mask,answer) then answer=(r.p==1 or L.free(d.id)) and 1 or 4 end
            L.recordSimVote(d,r.name,answer,r.p,r.gear,(random or i<=4) and notes[answer] or nil,answer<4)
        end
    end
end
function dev.onPublish(_,opened,mask)
    for _,d in ipairs(opened) do answerFor(d,mask) end
end

-- Simulated raiders roll one after another; one of them stays silent, one rolls twice.
function dev.onCall(_,d)
    local L,s,n=F.Loot,F.preview,0
    local function later(delay,name)
        C_Timer.After(delay,function()
            if F.preview==s and d.calling and not d.winner then L.heardRoll(name,math.random(1,100),1,100) end
        end)
    end
    for _,r in ipairs(L.rows(d)) do
        if r.name~=s.name and L.wants(r) then
            n=n+1
            if n~=3 then later(n*.8,r.name) end
            if n==1 then later(1.4,r.name) end
        end
    end
end

-- Lets a raider-view tester trigger what the raid leader would do.
local function asLeader(fn)
    local s=F.preview
    local was=s.asRaider
    s.asRaider=nil
    fn()
    s.asRaider=was
    F.Loot.refresh()
end

local developer
local function buildDeveloper(ui)
    local panel=CreateFrame("Frame","RaidManagerForeverDeveloper",UIParent)
    panel:SetSize(318,730)
    panel:SetScale(math.min(1,(UIParent:GetHeight()-20)/730,(UIParent:GetWidth()-20)/318))
    panel:SetPoint("LEFT",UIParent,"LEFT",10,0)
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart",function(self) self:StartMoving() end)
    panel:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    panel:Hide()
    panel:SetScript("OnHide",function() dev.exit() end)
    table.insert(UISpecialFrames,"RaidManagerForeverDeveloper")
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
    action(276,10,30,"X",dev.exit)
    label(40,20,ui.color("Local only. No real items are awarded.",muted))
    local raidIndex,bossIndex,raid,boss,chosen,simulation
    local recipient,previous,rows,lastPicked,asRaider
    local focused=1
    local function setup(r,b)
        if r~=raidIndex then simulation=nil end
        raidIndex,bossIndex = r,b
        raid = F.raids[r]
        boss = raid.bosses[b]
        chosen,previous,recipient,lastPicked = {},nil,1,nil
        for i=1,math.min(3,#boss.items) do chosen[boss.items[i]] = 1 end
        F.closeTestView()
        F.Loot.resetUI()
        F.preview = dev.newPreview(boss,boss.items,false)
        F.preview.asRaider=asRaider
        panel.redraw(1)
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
            if chosen[self.id] then chosen[self.id]=nil
            else chosen[self.id]=1 lastPicked=self.id end
            panel.redraw()
        end)
    end,function(row,id)
        row.id = id
        row.title:SetText((ui.item(id)))
        local n=chosen[id]
        row.check:SetText(n and (n>1 and "x"..n or "[x]") or "[ ]")
        ui.active(row,n~=nil)
    end)
    local function selectedItems()
        local ids = {}
        for _,id in ipairs(boss.items) do
            for i=1,chosen[id] or 0 do ids[#ids+1]=id end
        end
        return ids
    end
    action(12,386,72,"Random 3",function()
        local bag = {}
        for i,id in ipairs(boss.items) do bag[i] = id end
        chosen = {}
        for i=1,math.min(3,#bag) do chosen[table.remove(bag,math.random(#bag))] = 1 end
        lastPicked=nil
        panel.redraw()
    end)
    action(88,386,54,"Clear",function() chosen = {} lastPicked=nil panel.redraw() end)
    -- Another copy of the last picked item, for two identical tokens off one boss.
    action(146,386,58,"+ Copy",function()
        local id=lastPicked and chosen[lastPicked] and lastPicked
        for _,item in ipairs(boss.items) do
            if not id and chosen[item] then id=item end
        end
        if not id then return end
        chosen[id]=math.min(4,chosen[id]+1)
        panel.redraw()
    end)
    local kill = action(208,386,98,"Kill boss",function()
        local ids = selectedItems()
        if #ids == 0 then return end
        F.closeTestView()
        F.Loot.resetUI()
        F.preview = dev.newPreview(boss,ids,true)
        F.preview.asRaider=asRaider
        previous,recipient = nil,1
        F.Loot.simulate(F.preview,simulation)
        simulation=F.preview.run
        panel.redraw(1)
    end)
    local phase = label(425,22,"","GameFontNormal")
    local current = picker(450,function(delta)
        local n=#F.preview.items
        if n>0 then panel.redraw((focused-1+delta)%n+1) end
    end)
    local who = picker(481,function(delta)
        if #rows == 0 then return end
        recipient = (recipient-1+delta)%#rows+1
        panel.redraw()
    end)
    local function currentDrop()
        local b=currentBoss()
        return b and F.preview.killed and b.drops[focused],b
    end
    local give = action(12,517,294,"Award loot",function()
        local d=currentDrop()
        if not d or not rows[recipient] then return end
        award(F.preview,d,rows[recipient].name)
        panel.redraw()
        F.refresh()
    end)
    action(12,556,144,"Loot Table",function() F.Loot.open() end)
    action(162,556,144,"Reset test",function() simulation=nil setup(raidIndex,bossIndex) end)
    action(12,590,144,"Test views",function() F.openTestView(F.preview,F.preview.items[focused]) end)
    action(162,590,144,"Exit test",dev.exit)
    local view=action(12,624,294,"View as: Raid Leader",function()
        asRaider=not asRaider or nil
        F.preview.asRaider=asRaider
        local L=F.Loot
        L.resetUI()
        local b=currentBoss()
        if b then
            L.select(F.preview.run,b,b.drops[1])
            if asRaider then
                local started={}
                for _,d in ipairs(b.drops) do if d.started then started[#started+1]=d end end
                L.present(b,started)
            else L.offer(b) end
        end
        panel.redraw()
    end)
    -- Roll the item the open loot table shows; without it, the one picked here.
    local function rollDrop()
        local L=F.Loot
        if L.visible() and L.boss and L.boss==currentBoss() and L.drop then return L.drop,L.boss end
        return currentDrop()
    end
    local votes=action(12,658,294,"Re-roll / Simulate votes",function()
        local d,b=rollDrop()
        if not d or d.winner then return end
        if not d.started then asLeader(function() F.Loot.start(b,d) end) end
        -- Answers are closed by a roll: this is the vote restarted.
        if F.Loot.closed(d) then
            F.bonus.giveBack(b,d)
            for _,r in pairs(d.rows) do r.bonus,r.roll=nil,nil end
            d.rolled,d.calling,d.round=nil,nil,(d.round or 0)+1
        end
        answerFor(d,d.rules,true)
        for _,r in pairs(d.rows) do r.roll=math.random(1,100) end
        F.bonus.apply(b,d)
        d.rolled,d.roller=GetServerTime(),raiders[2][1]
        F.Loot.refresh()
        panel.redraw()
    end)
    local leaderStart=action(12,692,108,"Start vote (RL)",function()
        local b=currentBoss()
        if not b or not F.preview.killed then return end
        asLeader(function() F.Loot.start(b) end)
        panel.redraw()
    end)
    local leaderRoll=action(124,692,68,"Roll (RL)",function()
        local d,b=rollDrop()
        if not d then return end
        asLeader(function() F.Loot.roll(b,d) end)
        if d.rolled then d.roller=raiders[2][1] end
        panel.redraw()
    end)
    local leaderCall=action(196,692,110,"Players roll (RL)",function()
        local d,b=rollDrop()
        if not d then return end
        asLeader(function() F.Loot.call(b,d) end)
        panel.redraw()
    end)
    local lastBoss
    function panel.redraw(index)
        local s = F.preview
        focused=math.max(1,math.min(index or focused,#s.items))
        local id=s.items[focused]
        if previous ~= focused then previous,recipient = focused,1 end
        raidName:SetText(raid.name)
        bossName:SetText(boss.name)
        local count = #selectedItems()
        selection:SetText(ui.color(T("DROPS FOR NEXT KILL").."    "..count.." / "..#boss.items,gold))
        pool:update(boss.items,lastBoss ~= boss)
        lastBoss = boss
        kill:SetEnabled(count > 0)
        ui.active(kill,count > 0)
        phase:SetText(s.killed and T("Boss defeated").."  /  "..#s.items.." "..T("drops") or T("Preview  /  Choose drops and kill boss"))
        local d=currentDrop()
        rows = d and not s.empty and F.candidates(id,false,s) or {}
        local player = rows[recipient]
        local winner = d and d.winner
        local copy=d and d.copy and d.copy>1 and "  #"..d.copy or ""
        current:SetText(id and ui.item(id)..copy or T("Select a drop."))
        who:SetText(winner or (player and ui.priority(player.p).."   "..player.name) or T("Select a candidate"))
        give:SetEnabled(player ~= nil)
        give.label:SetText(winner and T("Undo award") or T("Award loot"))
        ui.active(give,player ~= nil)
        view.label:SetText(T(asRaider and "View as: Raider" or "View as: Raid Leader"))
        votes:SetEnabled(d and not d.winner or false)
        ui.active(votes,d and not d.winner)
        leaderStart:SetShown(not not asRaider)
        leaderRoll:SetShown(not not asRaider)
        leaderCall:SetShown(not not asRaider)
    end
    function panel.start()
        simulation,asRaider=nil,nil
        setup(raidIndex or 1,bossIndex or 1)
    end
    return panel
end

function dev.refresh()
    if F.preview and developer and developer:IsShown() then developer.redraw() end
end

function dev.exit()
    if not F.preview then return end
    F.preview=nil
    if F.guild.live and F.mainVisible() then F.hub.go(F.hub.section) end
    F.closeTestView()
    if developer then developer:Hide() end
    F.Loot.resetUI()
    F.fitMain()
end

function dev.toggle()
    if F.preview then dev.exit() return end
    if not developer then developer=buildDeveloper(F.ui) end
    developer:Show()
    developer.start()
    if F.guild.live and F.mainVisible() then F.hub.go(F.hub.section) end
    if F.mainVisible() then F.fitMain() end
end

function dev.width()
    return F.preview and developer and developer:IsShown() and 338*developer:GetScale() or 0
end
