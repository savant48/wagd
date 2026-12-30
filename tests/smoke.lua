-- Run with Lua 5.1 from the project root. No live client or game files required.
local now, locked, denied, nextCode, frames, tickers, timers, sent = 20,false,false,0,{},{},{},{}
local names = {player="Savant Moltenmind",raid1="Savant Moltenmind",raid2="Summer Rain",raid3="Amber Light"}
local function noop() end
local methods = {}
local function widget(parent)
    local w = setmetatable({scripts={},parent=parent,shown=true},{__index=methods})
    frames[#frames+1]=w
    return w
end
for m in ("SetScale SetSize SetPoint SetAllPoints SetColorTexture SetTextColor SetTexCoord SetTexture SetJustifyH SetWordWrap RegisterForClicks RegisterForDrag SetFrameStrata SetFrameLevel SetMovable SetClampedToScreen EnableMouse EnableMouseWheel SetOwner SetItemByID EnableKeyboard SetFocus AddMessage SetHitRectInsets"):gmatch("%S+") do methods[m]=noop end
for m in ("SetOrientation SetMinMaxValues SetValueStep SetObeyStepOnDrag SetThumbTexture"):gmatch("%S+") do methods[m]=noop end
for m in ("SetFont SetWidth SetJustifyV SetAlpha SetVertexColor SetBlendMode SetRotation SetShadowColor SetShadowOffset"):gmatch("%S+") do methods[m]=noop end
function methods:SetScrollChild(child) self.child=child end
function methods:SetVerticalScroll(v) self.scroll=v end
function methods:GetEffectiveScale() return self.scale or (self.parent and self.parent:GetEffectiveScale()) or 1 end
function methods:GetLeft() return 0 end
function methods:GetTop() return 720 end
function methods:GetStringHeight() return 14*math.ceil(self:GetStringWidth()/self.width) end
function methods:GetStringWidth() return #tostring(self.value or "")*5 end
time=os.time
function methods:SetValue(n)
    self.sliderValue=n
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,n) end
end
methods.CreateLine=widget
function methods:RegisterEvent(e) self.events=self.events or {} self.events[e]=true end
methods.SetFontObject=noop
function methods:SetNumeric(value) self.numeric=value end
-- The client's single error handler, plus another addon already using it.
local foreignSeen={}
local errorHandler=function(err) foreignSeen[#foreignSeen+1]=err end
function geterrorhandler() return errorHandler end
function seterrorhandler(fn) errorHandler=fn end
function methods:CreateAnimationGroup() return widget(self) end
methods.CreateAnimation=widget
methods.SetFromAlpha,methods.SetToAlpha,methods.SetDuration,methods.SetLooping=noop,noop,noop,noop
function methods:Play() self.playing=true end
function methods:Stop() self.playing=false end
function methods:IsPlaying() return self.playing or false end
function methods:SetUnit(unit) self.unit,self.display=unit,nil end
function methods:SetDisplayInfo(id) self.display,self.unit=id,nil end
-- ModelScene and its player actor.
methods.TransitionToModelSceneID,methods.EnableMouseWheel,methods.SetAllPoints=noop,noop,noop
function methods:GetPlayerActor(_,_,race,sex)
    self.actor=self.actor or widget(self)
    self.actor.tag=race and race..sex
    return self.actor
end
function methods:SetModelByUnit(unit,_,_,_,_,_,race)
    self.standIn,self.race,self.tried=unit,race,{}
    self.loads=(self.loads or 0)+1
    return true
end
function methods:Undress() self.tried={} end
function methods:TryOn(link,hand) self.tried[#self.tried+1]=link..(hand and " "..hand or "") return 0 end
methods.SetThickness,methods.SetStartPoint,methods.SetEndPoint=noop,noop,noop
methods.CreateTexture=widget
methods.CreateFontString=widget
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetScript(k,fn) self.scripts[k]=fn end
function methods:GetScript(k) return self.scripts[k] end
function methods:SetMaxBytes(n) self.maxBytes=n end
function methods:SetText(t)
    self.value=t
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:SetMultiLine(value) self.multiline=value end
function methods:SetCursorPosition(value) self.cursor=value end
function methods:HighlightText() self.highlighted=self:GetText() end
methods.SetAutoFocus,methods.SetFontObject,methods.SetMaxLetters=noop,noop,noop
methods.ClearFocus=noop
function methods:SetEnabled(value) self.enabled=not not value end
function methods:IsEnabled() return self.enabled~=false end
function methods:SetHeight(value) self.height=value end
methods.SetHighlightTexture,methods.AddLine,methods.ClearAllPoints=noop,noop,noop
function methods:GetParent() return self.parent end
function methods:SetPoint(a,b,c,x,y)
    self.point,self.relativeTo,self.relative,self.x,self.y=a,b,c,x,y
end
function methods:GetPoint() return self.point,self.relativeTo,self.relative,self.x,self.y end
function methods:SetAlpha(value) self.alpha=value end
function methods:SetScale(s) self.scale=s end
function methods:GetScale() return self.scale or 1 end
function methods:GetText() return self.value or "" end
function methods:GetWidth() return 1360 end
function methods:GetHeight() return 768 end
function methods:GetFrameLevel() return 1 end
function methods:SetShown(v)
    if v==self.shown then return end
    self.shown=v
    local fn=self.scripts[v and "OnShow" or "OnHide"]
    if fn then fn(self) end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:IsShown() return self.shown end
function methods:IsMouseOver() return false end
function methods:SetAttribute(k,v) self[k]=v end
function methods:SetChecked(value) self.checked=value end
function methods:GetAttribute(k) return self[k] end
function methods:SetParent(parent) self.parent=parent end
function methods:visible() return self.shown and (not self.parent or self.parent:visible()) end
methods.IsVisible=methods.visible
function CreateFrame(kind,name,p) local f=widget(p) if name then _G[name]=f end return f end
local function click(label)
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnClick and
            ((w.label and tostring(w.label.value):find(label,1,true)) or (w.title and tostring(w.title.value):find(label,1,true))) then
            w.scripts.OnClick(w,"LeftButton") return
        end
    end
    error("button not found "..label)
end
-- Raid Browser bosses are switches: this leaves only the named one ticked.
local function onlyBoss(name)
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnClick and w.label and w.label.value=="Clear" and w.enabled~=false then
            w.scripts.OnClick(w,"LeftButton") break
        end
    end
    click(name)
end
UIParent,GameTooltip,ChatFrame1EditBox,ChatFrame1=widget(),widget(),widget(),widget()
function GameTooltip:AddLine(value) self.line=value end
Minimap=widget(UIParent)
Minimap.HookScript=methods.SetScript
function Minimap:GetWidth() return 160 end
function Minimap:GetHeight() return 160 end
function Minimap:GetCenter() return 100,100 end
function Minimap:GetEffectiveScale() return 0.75 end
function GetCursorPosition() return 75,150 end
DEFAULT_CHAT_FRAME=ChatFrame1
SlashCmdList,UISpecialFrames,RAID_CLASS_COLORS={},{},{MAGE={r=1,g=1,b=1}}
date=os.date
function GetTime() return now end
function GetServerTime() return 1800000000+math.floor(now) end
-- WoW Forever commonly returns the surname separately, including for the player.
function UnitName(u)
    local name=names[u]
    if name then return name:match("^(%S+) (.+)$") end
end
function UnitGUID(u) return "guid"..u end
function UnitClass() return "Mage","MAGE",8 end
LE_PARTY_CATEGORY_HOME,LE_PARTY_CATEGORY_INSTANCE=1,2
function IsInRaid() return true end
-- No matchmade instance group unless a scenario replaces this.
function IsInGroup(category) return category~=LE_PARTY_CATEGORY_INSTANCE end
IsInGuild,UnitIsGroupLeader=IsInRaid,IsInRaid
-- The Dev module is a separate load-on-demand addon; tests/nodev.lua runs without it.
local devLoaded
C_AddOns={
    DoesAddOnExist=function(name) return name=="RaidManagerForever_Dev" end,
    LoadAddOn=function(name)
        assert(name=="RaidManagerForever_Dev")
        if not devLoaded then
            devLoaded=true
            for file in io.lines(name.."/"..name..".toc") do
                file=file:gsub("\r","")
                if file:match("%.lua$") then assert(loadfile(name.."/"..file))(name,{}) end
            end
        end
        return true
    end,
}
function IsInInstance() return locked end
function InCombatLockdown() return false end
function GetNumGroupMembers() return 3 end
function GetInventoryItemID(unit,slot) return (unit=="player" and 100 or 200)+slot end
local bags = {[0]={279031},[4]={280451}}
NUM_BAG_SLOTS=4
C_Container={
    GetContainerNumSlots=function(bag)
        assert(bag>=0 and bag<=4)
        return bag==0 and 16 or #(bags[bag] or {})
    end,
    GetContainerItemID=function(bag,slot) return bags[bag][slot] end,
}
function CanInspect(u) return u=="raid2" end
local inspection
function NotifyInspect(u) inspection=u end
ClearInspectPlayer=noop
function IsShiftKeyDown() return false end
function IsAltKeyDown() return false end
local filter,linkHandler
ChatFrame1.editBox=ChatFrame1EditBox
local chatBox,activeChat=ChatFrame1EditBox,nil
ChatFrameUtil={
    GetActiveWindow=function() return activeChat end,
    ChooseBoxForSend=function() return chatBox end,
    OpenChat=function(text,frame)
        assert(frame==(activeChat and activeChat.chatFrame or ChatFrame1))
        chatBox:Show()
        chatBox:SetFocus()
        -- Forever queues even an empty string until the next edit-box update.
        chatBox.pendingText=text
        return chatBox
    end,
    AddMessageEventFilter=function(_,fn) filter=fn end,
}
local function chatFrameUpdate()
    if chatBox.pendingText then
        chatBox:SetText(chatBox.pendingText)
        chatBox.pendingText=nil
    end
end
LinkTypes={AddOn="addon"}
local handlers={}
EventRegistry={}
function EventRegistry:RegisterCallback(event,f,owner)
    handlers[event]=function(...) f(owner,...) end
    if event=="SetItemRef" then linkHandler=f end
end
function EventRegistry:TriggerEvent(event,...)
    if handlers[event] then handlers[event](...) end
end
function methods:OnPreSendText()
    EventRegistry:TriggerEvent("ChatFrame.OnEditBoxPreSendText",self)
end
C_Timer={After=function(delay,fn) timers[#timers+1]={now+delay,fn} end,
    NewTicker=function(delay,fn) tickers[delay]=fn end}
local function advance(seconds)
    for _=1,seconds*4 do
        now=now+0.25
        for i=#timers,1,-1 do if timers[i][1]<=now then table.remove(timers,i)[2]() end end
        for _,fn in pairs(tickers) do fn() end
    end
end
C_ChatInfo={RegisterAddonMessagePrefix=noop,InChatMessagingLockdown=function() return denied end,
    SendAddonMessage=function(tag,msg,ch,to)
        if tag=="RMFSum" then return 0 end -- warlock summons: tests/summon.lua
        if tag=="RMFEat" then return 0 end -- mage water: tests/food.lua
        assert(not locked and not denied and #msg<=255 and tag=="FWL1")
        sent[#sent+1]={msg,ch,to}
        local result=nextCode
        nextCode=0
        return result
    end}
C_Item={GetItemInfoInstant=function(id) return id,nil,nil,"" end,
    GetItemInfo=function(id) return "Gear "..id,"[Gear "..id.."]",nil,nil,nil,nil,nil,nil,nil,123 end}
UnitIsConnected=UnitIsConnected or function() return true end
local F={}
local addon="RaidManagerForever"
RaidManagerForeverDB={language="en",guideSeen=true}
for file in io.lines(addon.."/"..addon..".toc") do
    file=file:gsub("\r","")
    if file:match("%.lua$") then assert(loadfile(addon.."/"..file))(addon,F) end
end
local function event(e,...)
    for _,f in ipairs(frames) do
        if f.scripts.OnEvent and f.events and f.events[e] then f.scripts.OnEvent(f,e,...) end
    end
end
local function testForeverNames()
    local db=RaidManagerForeverDB
    local full=names.player
    local function record()
        return {class="MAGE",updatedAt=12,tier="000000",equip=F.equipment("player"),
            wishlist={[279493]={slot="HANDS",p=1}}}
    end
    local old=record()
    old.pendingSync=false
    db.playerDB={Savant=old,[full]=record()}
    db.tierBank={Savant={FEET=true}}
    db.raidHistory={Savant={}}
    local history=db.raidHistory.Savant
    event("PLAYER_LOGIN")
    assert(F.name==full and F.me==old and F.db[full]==old and not F.db.Savant)
    assert(F.bank.FEET and not db.tierBank.Savant and F.Loot.history==history and not db.raidHistory.Savant)
    assert(F.me.wishlist[279493].p==1 and F.roster[full] and not F.roster.Savant)
    assert(#F.tierRows(false)==3 and #F.tierRows(true)==3)
    F.receive("FWL1","D:10:1:1:"..F.pack(old),"GUILD",full)
    assert(F.db[full]==F.me and not F.db.Savant)
    F.me.wishlist={} F.bank.FEET=nil

    local savedName=UnitName
    UnitName=function() return full,"Moltenmind" end
    assert(F.unitName("player")==full)
    UnitName=function() return "Savant" end
    assert(not F.unitName("player"))
    UnitNameUnmodified=function() return "Savant","Moltenmind" end
    assert(F.unitName("player")==full)
    UnitNameUnmodified=nil
    GetUnitName=function(unit,withSurname) assert(withSurname) return full end
    assert(F.unitName("player")==full)
    GetUnitName=nil
    UnitName=savedName

    local other=names.raid2
    names.raid2="Savant Frostwind"
    event("UNIT_NAME_UPDATE","raid2")
    assert(F.roster[full] and F.roster[names.raid2] and #F.tierRows(true)==3)
    names.raid2=other
    event("UNIT_NAME_UPDATE","raid2")
    local function checkMigration()
        local legacy=record()
        legacy.pendingSync=true
        local store={playerDB={Savant=legacy,["Savant Frostwind"]=record()}}
        F.migrateLocalName(store,full,"MAGE")
        assert(store.playerDB.Savant==legacy and not store.playerDB[full])
        store.playerDB["Savant Frostwind"]=nil
        store.playerDB[full]=record()
        store.playerDB[full].wishlist[279493].p=2
        F.migrateLocalName(store,full,"MAGE")
        assert(store.playerDB.Savant==legacy and store.playerDB[full].wishlist[279493].p==2)
        store.playerDB[full]=nil
        F.migrateLocalName(store,full,"MAGE")
        assert(store.playerDB[full]==legacy and not store.playerDB.Savant and legacy.pendingSync)
    end
    checkMigration()
    print("Forever split names, cache echo, bank, history, matching first names and conflicting wishes OK")
end
testForeverNames()
event("PLAYER_ENTERING_WORLD")
assert(F.me.tier=="100200")
advance(5)
assert(#sent>=4 and F.me.equip[19]==119)
local ids, bosses={},0
for _,r in ipairs(F.raids) do
    for _,b in ipairs(r.bosses) do
        if not b.group then bosses=bosses+1 end
        assert(#b.items>0)
        for _,id in ipairs(b.items) do ids[id]=true assert(F.index[id]) end
    end
end
for i,id in ipairs(F.catalog) do assert(ids[id] and F.index[id]==i) end
assert(bosses==23 and #F.catalog<683)
print("catalog",bosses,#F.catalog)
SlashCmdList.RAIDMANAGERFOREVER()
-- The first window of a session opens on Home.
assert(F.hub.section==9)
click("Raids & Wishlist")
click("Raid Browser")
assert(RaidManagerForeverWindow.share:visible() and RaidManagerForeverWindow.share.enabled)
assert(RaidManagerForeverWindow:GetScale()<.92)
local function itemClick(id,mouse)
    for _,w in ipairs(frames) do
        if w.id==id and w:visible() and w.scripts.OnClick then w.scripts.OnClick(w,mouse) return end
    end
    error("item not found "..id)
end
itemClick(279493,"LeftButton")
assert(not F.me.wishlist[279493])
click("P1|r     ")
assert(F.me.wishlist[279493].p==1)
assert(not RaidManagerForeverWindow.export:visible())
click("My Character")
do
    local function checkPaperDoll()
        local worn,slots,wish={},{}
        for _,w in ipairs(frames) do
            if w:visible() then
                if w.value=="WORN" then worn[#worn+1]=w end
                for _,slot in ipairs({"HEAD","HANDS","WEAPON_MAIN","WEAPON_OFF","RANGED","OTHER"}) do
                    if w.value==F.labels[slot] then slots[slot]=w.parent end
                end
                if w.id==279493 and w.scripts.OnClick then wish=w end
            end
        end
        assert(#worn==2 and worn[1].relativeTo<worn[2].relativeTo)
        assert(slots.HEAD.relative==slots.HANDS.relative and slots.HEAD.relativeTo<slots.HANDS.relativeTo)
        for _,slot in ipairs({"WEAPON_OFF","RANGED","OTHER"}) do
            assert(slots[slot].relative==slots.WEAPON_MAIN.relative)
        end
        assert(slots.WEAPON_MAIN.relative<slots.HEAD.relative)
        assert(wish.parent==slots.HANDS and wish.relativeTo>worn[2].width)
        assert(wish.relativeTo+wish.width<=slots.HANDS.width)
    end
    checkPaperDoll()
    F.resizeRaids(552,426)
    checkPaperDoll()
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
end
do
    local before=F.pack(F.me)
    click("Export Wish List")
    local editor=F.hub.dialog.scrolls.wishlistCSV.editor
    local header="Character,Priority,Slot,ItemID,ItemName,Raid,Boss"
    assert(editor:visible() and editor.multiline and editor.highlighted==editor:GetText())
    assert(editor.highlighted==header.."\n"..F.name..",P1,Hands,279493,Chillhowl's Dominion,Barrow Deeps,Chillhowl")
    editor.highlighted=nil
    click("Select all")
    assert(editor.highlighted==editor:GetText() and F.pack(F.me)==before)
    editor.scripts.OnEscapePressed(editor)
    assert(not editor:visible())
    local old=F.englishItems[279493]
    F.englishItems[279493]={'A, "B"'}
    local text,count=F.wishlistCSV("Summer Rain",{[279493]={p=3,slot="HANDS"},[21108]={p=1,slot="OTHER"}})
    F.englishItems[279493]=old
    local multi,n=F.wishlistCSV(F.name,{[266436]={slot="OTHER",p=2}})
    assert(n==1 and multi:find(',Hyjal Summit,"Sylvestris Dusksong, Elder Minderel, Anara Chillwind"',1,true))
    assert(count==2 and text==header..'\nSummer Rain,P1,Other,21108,Draconic for Dummies,Onyxia\'s Lair,Onyxia\nSummer Rain,P3,Hands,279493,"A, ""B""",Barrow Deeps,Chillhowl')
end
itemClick(279493,"RightButton")
click("Clear")
assert(not F.me.wishlist[279493])
click("Export Wish List")
assert(F.hub.dialog.scrolls.wishlistCSV.editor.highlighted=="Character,Priority,Slot,ItemID,ItemName,Raid,Boss")
click("Done")
local a,b=unpack(F.hints.HEAD)
assert(F.assign(a,"HEAD",1))
assert(not F.assign(b,"HEAD",1) and F.me.wishlist[a])
assert(F.assign(b,"HEAD",1,a) and not F.me.wishlist[a])
local one,other=unpack(F.hints.ONE)
local two=F.hints.TWO[1]
assert(F.assign(one,"WEAPON_MAIN",1))
assert(F.assign(other,"WEAPON_OFF",1))
local ok,conflicts=F.assign(two,"WEAPON_MAIN",1)
assert(not ok and #conflicts==2)
assert(F.assign(two,"WEAPON_MAIN",1,one))
assert(not F.me.wishlist[one] and not F.me.wishlist[other])
assert(not F.assign(other,"WEAPON_OFF",1))
for _,slot in ipairs({"FINGER","TRINKET"}) do
    local ii=F.hints[slot]
    for i=1,2 do assert(F.assign(ii[i],slot,1)) end
    assert(not F.assign(ii[3],slot,1))
    assert(not F.assign(ii[4],slot,1))
    assert(F.assign(ii[4],slot,1,ii[2]) and not F.me.wishlist[ii[2]])
    assert(F.assign(ii[4],slot,3))
    assert(#F.occupants(F.me.wishlist,slot,1)==1)
end
print("UI selection, capacities and conflicts OK")
F.me.wishlist={}
for slot in pairs(F.slots) do
    local pool=slot=="WEAPON_OFF" and F.hints.ONE or F.hints[slot]
    for p=1,3 do
        for j=1,F.capacity(slot) do
            assert(F.assign(pool[(p-1)*F.capacity(slot)+j],slot,p))
        end
    end
end
local payload=F.pack(F.me)
assert(#payload==193)
click("Export Wish List")
do
    local csv=F.hub.dialog.scrolls.wishlistCSV.editor.highlighted
    local _,n=csv:gsub("\n","")
    assert(n==54 and #csv>1024)
    assert(F.pack(F.me)==payload)
end
click("Done")
locked=true
sent={}
advance(4)
assert(#sent==0 and F.me.pendingSync and RaidManagerForeverWindow.share:visible())
click("Share in Chat")
chatFrameUpdate()
local preview="[FWL: Wishlist + gear + Tier 1]"
assert(ChatFrame1EditBox.chatType=="RAID" and ChatFrame1EditBox.value==preview)
ChatFrame1EditBox:OnPreSendText()
assert(ChatFrame1EditBox.chatType=="RAID" and ChatFrame1EditBox.value=="!FWL:"..payload.."100200")
assert(#ChatFrame1EditBox.value==204)
local raidCheck=IsInRaid
IsInRaid=function() return false end
chatBox=widget()
chatBox:Hide()
function chatBox:SetChatType(channel) self.chatType=channel end
function chatBox:UpdateHeader() self.header=self.chatType end
click("Share in Chat")
chatFrameUpdate()
assert(chatBox.value==preview)
chatBox:OnPreSendText()
assert(chatBox:IsShown() and chatBox.header=="PARTY" and chatBox.value==ChatFrame1EditBox.value)
chatBox:SetText("Unfinished message")
click("Share in Chat")
chatFrameUpdate()
assert(chatBox:GetText()=="Unfinished message" and #sent==0)
IsInRaid=raidCheck
activeChat=chatBox
activeChat.chatFrame=widget()
function chatBox:GetChatType() return self.chatType end
local function draftShare(channel)
    chatBox:SetText("")
    chatBox.chatType=channel
    click("Share in Chat")
    chatFrameUpdate()
    assert(chatBox:GetText()==preview)
end
for _,channel in ipairs({"PARTY","RAID","SAY","GUILD","WHISPER"}) do
    draftShare(channel)
    assert(chatBox.chatType=="RAID")
    ChatFrame1EditBox:OnPreSendText()
    chatBox:OnPreSendText()
    assert(chatBox.value=="!FWL:"..payload.."100200")
end
draftShare("PARTY")
chatBox:SetText("Custom text")
chatBox:OnPreSendText()
assert(chatBox.value=="Custom text")
for _,channel in ipairs({"GUILD","SAY","YELL","INSTANCE_CHAT"}) do
    draftShare("RAID")
    chatBox:SetChatType(channel)
    chatBox:OnPreSendText()
    assert(chatBox.value=="",channel)
end
draftShare("RAID")
chatBox:SetChatType("PARTY")
chatBox:OnPreSendText()
assert(chatBox.value=="!FWL:"..payload.."100200")
local groupCheck=IsInGroup
IsInGroup=function() return true end
draftShare("RAID")
assert(chatBox.chatType=="INSTANCE_CHAT")
chatBox:OnPreSendText()
assert(chatBox.value=="!FWL:"..payload.."100200")
IsInGroup=function() return false end
IsInRaid=function() return false end
chatBox:SetText("")
F.share()
chatFrameUpdate()
assert(chatBox:GetText()=="")
IsInGroup,IsInRaid=groupCheck,raidCheck
for _,evt in ipairs({"ChatFrame.OnEditBoxHide","ChatFrame.OnEditBoxFocusLost"}) do
    draftShare("PARTY")
    EventRegistry:TriggerEvent(evt,chatBox)
    chatBox:OnPreSendText()
    assert(chatBox.value==preview)
end
chatBox.OnPreSendText=false
chatBox:SetText("")
click("Share in Chat")
chatFrameUpdate()
assert(chatBox.value==ChatFrame1EditBox.value and chatBox.chatType=="RAID")
activeChat=nil
chatBox=ChatFrame1EditBox
assert(#sent==0)
print("compact preview, party inside raid, channel fallback, edits and cancellation OK")
print("single-click raid and party chat, deferred edit-box update and draft protection OK")
local hidden,link=filter(nil,nil,ChatFrame1EditBox.value,names.raid2)
assert(not hidden and link:find("Updated Wishlist: Summer Rain",1,true))
assert(F.pack(F.db[names.raid2])==payload)
assert(F.db[names.raid2].tier=="100200")
linkHandler(nil,link:match("|H(.-)|h"))
assert(RaidManagerForeverWindow:IsShown())
click("Export Wish List")
assert(F.hub.dialog.scrolls.wishlistCSV.editor.highlighted:find("\nSummer Rain,P1,",1,true))
click("Done")
filter(nil,nil,"!FWL:"..payload:sub(1,-2),names.raid3)
assert(not F.db[names.raid3])
locked=false
denied=true
advance(1)
assert(#sent==0)
denied=false
nextCode=11
advance(1)
assert(F.me.pendingSync and #sent==1 and RaidManagerForeverWindow.share:visible())
advance(5)
assert(not F.me.pendingSync and RaidManagerForeverWindow.share.enabled)
denied=true
advance(1)
assert(RaidManagerForeverWindow.share:visible() and not RaidManagerForeverWindow.share.enabled)
denied=false
advance(1)
assert(RaidManagerForeverWindow.share.enabled)

-- All six group events accept both formats and strip the realm suffix.
local packed=F.pack(F.me,true)
local compact="!FWL~v4~"..packed:sub(1,9)..packed:sub(86)
for n,evt in ipairs({"INSTANCE_CHAT","INSTANCE_CHAT_LEADER","RAID","RAID_LEADER","PARTY","PARTY_LEADER"}) do
    for k,msg in ipairs({"!FWL:"..packed,compact}) do
        local who="Peer"..n.."x"..k.." Far"
        local skip,shown,original=filter(nil,"CHAT_MSG_"..evt,msg,who.."-OtherRealm")
        assert(not skip and shown:find(who,1,true) and original==who.."-OtherRealm")
        assert(F.db[who] and F.db[who].tier=="100200")
        F.db[who]=nil
    end
end

-- A long wishlist no longer fits with equipment and falls back to the compact form.
do
    local mine,full=F.me.wishlist,{}
    local count=0
    for _,id in ipairs(F.catalog) do
        local slot=F.slot(id)
        for p=1,3 do
            if count<90 and #F.conflicts(full,id,slot,p)==0 then
                full[id]={slot=slot,p=p}
                count=count+1
                break
            end
        end
    end
    assert(count>=80,count)
    F.me.wishlist=full
    chatBox:SetText("")
    F.share()
    chatFrameUpdate()
    assert(chatBox:GetText()=="[FWL: Wishlist + Tier 1]")
    chatBox:OnPreSendText()
    local msg=chatBox:GetText()
    assert(msg:sub(1,8)=="!FWL~v4~" and #msg<=255)
    assert(filter(nil,"CHAT_MSG_PARTY",msg,"Long List")==false and F.db["Long List"])
    F.db["Long List"]=nil
    F.me.wishlist=mine
    chatBox:SetText("")
end
sent={}
F.receive("FWL1","VER:"..GetServerTime(),"RAID",names.raid3)
advance(2)
assert(sent[1][1]=="GET" and sent[1][2]=="WHISPER" and sent[1][3]==names.raid3)
sent={}
F.receive("FWL1","GET","WHISPER",names.raid3)
advance(2)
assert(#sent==3 and sent[3][1]:match("^S:"))
for i=3,1,-1 do F.receive("FWL1",sent[i][1],"WHISPER",names.raid3) end
assert(F.pack(F.db[names.raid3])==payload)
assert(F.db[names.raid3].tier=="100200")
print("54 wishes + 19 slots, chat, lockdown, retry, GET and reordered chunks OK")
local ring=F.hints.FINGER[1]
F.db[names.raid3].wishlist[ring].p=2
F.me.wishlist[ring].p=3
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "|Hitem:"..ring..":0|h[Item]|h" end
event("LOOT_OPENED")
assert(not RaidManagerForeverLootWindow and not F.mainVisible())
assert(RaidManagerForeverLootNotice:IsShown() and not (RaidManagerForeverLootVote and RaidManagerForeverLootVote:IsShown()))
assert(RaidManagerForeverLootAlert:IsShown() and RaidManagerForeverLootAlert.pulse:IsPlaying())
click("Dismiss")
assert(RaidManagerForeverLootAlert:IsShown(),"the icon outlives the dismissed window")
advance(6)
assert(RaidManagerForeverLootAlert:IsShown() and not RaidManagerForeverLootAlert.pulse:IsPlaying())
RaidManagerForeverLootAlert.scripts.OnClick(RaidManagerForeverLootAlert,"LeftButton")
assert(F.Loot.visible() and not RaidManagerForeverLootAlert:IsShown())
RaidManagerForeverLootWindow:Hide()
assert(not RaidManagerForeverLootNotice:IsShown() and not (RaidManagerForeverLootVote and RaidManagerForeverLootVote:IsShown()))
advance(1)
assert(inspection=="raid2")
event("INSPECT_READY",UnitGUID("raid2"))
advance(1)
LOOT_ITEM,LOOT_ITEM_MULTIPLE="%s receives loot: %s.","%s receives loot: %sx%d."
LOOT_ITEM_SELF="You receive loot: %s"
event("CHAT_MSG_LOOT","|Hplayer:Summer Rain:1|h[Summer Rain]|h receives loot: "..GetLootSlotLink()..".","")
event("ENCOUNTER_LOOT_RECEIVED",123,ring,GetLootSlotLink(),1,names.raid3)
local rows=F.candidates(ring)
assert(#rows==3 and rows[1].name==names.raid2 and rows[2].name==names.raid3 and rows[3].p==3)
assert(rows[1].acquired and rows[2].acquired and rows[1].equip[11]==211 and rows[1].equip[12]==212)
assert(F.db[names.raid2].equip[11]==111)
F.me.wishlist[ring].p=1
F.db[names.raid3].wishlist[ring].p=1
print("loot, ranking, acquisition, inspect overlay OK")
local original=F.db[names.raid2]
original.updatedAt=original.updatedAt+1
filter(nil,nil,"!FWL:"..payload,names.raid2)
assert(original==F.db[names.raid2])
assert(F.me==RaidManagerForeverDB.playerDB[names.player])
local cold,loads=true,0
local cached=C_Item.GetItemInfo
C_Item.GetItemInfo=function(id)
    if not cold or id~=279493 then return cached(id) end
end
C_Item.GetItemIconByID=function() return 123 end
Item={CreateFromItemID=function(_,id)
    assert(id==279493)
    return {ContinueOnItemLoad=function(_,cb)
        loads=loads+1
        C_Timer.After(0.5,function() cold=false cb() end)
    end}
end}
assert(not F.mainVisible() and not F.Loot.visible())
SlashCmdList.RAIDMANAGERFOREVER("")
assert(RaidManagerForeverWindow:IsShown() and not F.Loot.visible())
click("Raid Browser")
advance(1)
assert(loads==1 and not cold)
local found=false
for _,w in ipairs(frames) do
    if w:visible() and w.value=="[Gear 279493]" then found=true end
end
assert(found)
IsAltKeyDown=function() return true end
itemClick(279493,"LeftButton")
assert(F.lootVisible())
SlashCmdList.RAIDMANAGERFOREVER()
assert(not RaidManagerForeverWindow:IsShown())
print("stale snapshot, saved state, async load, alt-click and toggle OK")

SlashCmdList.RAIDMANAGERFOREVER()
click("Raid Browser")
local search
for _,w in ipairs(frames) do
    if w.scripts.OnTextChanged and w:visible() and w~=F.hub.input then search=w end
end
local function visible(s)
    for _,w in ipairs(frames) do
        if w:visible() and w.value and tostring(w.value):find(s,1,true) then return true end
    end
    return false
end
assert(search and search:visible())
do
    local page=search.parent.parent
    local backgrounds={}
    for _,w in ipairs(frames) do
        if w.parent==page and (w.variant=="panel") then
            backgrounds[#backgrounds+1]=w
        end
    end
    assert(#backgrounds==2)
    for _,height in ipairs({590,426,640,500}) do
        F.resizeRaids(552,height)
        for _,panel in ipairs(backgrounds) do
            assert(-panel.relative+panel.height==page.height)
        end
    end
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
end
local waiting=true
C_Item.GetItemInfo=function(id)
    if id==279047 and waiting then return end
    return cached(id)
end
function Item:CreateFromItemID(id)
    assert(id==279047)
    return {ContinueOnItemLoad=function(_,cb)
        C_Timer.After(0.5,function() waiting=false cb() end)
    end}
end
search:SetText("  gEaR 279047 ")
assert(visible("Loading item names"))
advance(5)
assert(not waiting and visible("[Gear 279047]") and visible("Onyxia's Lair  /  Onyxia"))
assert(not visible("[Gear 279493]"))
itemClick(279047,"LeftButton")
assert(F.lootVisible() and visible("Search results") and visible("[Gear 279047]"))
click("Raid Browser")
search:SetText("278496")
assert(visible("Hyjal Summit  /  Bandalar"))
IsAltKeyDown=function() return false end
itemClick(278496,"LeftButton")
click("P1|r     ")
if not F.me.wishlist[278496] or F.me.wishlist[278496].p~=1 then
    click("[Gear "..F.hints.HANDS[1].."]")
end
assert(F.me.wishlist[278496].p==1)
search:SetText("266436")
assert(visible("1 match|r") and visible("Sylvestris Dusksong, Elder Minderel, Anara Chillwind"))
search:SetText("[.*")
assert(visible("No matching loot"))
search.scripts.OnEscapePressed(search)
assert(search:GetText()=="" and visible("[Gear 279493]") and visible("View boss demand"))
search:SetText("279047")
click("View results demand")
assert(F.lootVisible() and visible("Search results"))
click("Raid Browser")
click("Khalith")
assert(search:GetText()=="" and visible("[Gear 279496]"))
print("all-raid search, async names, ID, sources, deduplication, priority, demand and clear OK")

local function testDemand()
    click("Demand")
    local field
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnTextChanged and w~=F.hub.input then field=w end
    end
    assert(field and visible("Search item name or ID"))
    click("All raids")
    click("Hyjal Summit (20)")
    click("All bosses")
    click("Bandalar")
    assert(visible("[Gear 278496]") and not visible("[Gear 279493]"))
    field:SetText("GeAr 279047")
    assert(visible("No items match this search.") and not visible("[Gear 279047]"))
    click("Hyjal Summit (20)")
    click("All raids")
    assert(visible("[Gear 279047]") and visible("Onyxia"))
    local id,guest=279047,"Cached Raider"
    local wish={p=2,slot=F.slot(id)}
    local record=F.db[names.raid2]
    local old=record.wishlist[id]
    record.wishlist[id]=wish
    F.db[guest]={wishlist={[id]=wish},equip={},updatedAt=GetServerTime()}
    itemClick(id,"LeftButton")
    assert(visible(names.raid2) and not visible(guest))
    click("Current raid")
    assert(visible(guest))
    click("All cached players")
    assert(not visible(guest))
    record.wishlist[id],F.db[guest]=old,nil
    field.scripts.OnEscapePressed(field)
    assert(field:GetText()=="")
    -- "Only my wishes" keeps the list to the player's own wishlist, and the choice is saved.
    local mineBefore=F.me.wishlist
    F.me.wishlist={[id]=wish}
    click("All raids")
    click("All raids")
    click("Only my wishes")
    assert(RaidManagerForeverDB.demandMine and visible("[Gear 279047]") and not visible("[Gear 278496]"))
    click("All raids")
    click("Hyjal Summit (20)")
    click("All bosses")
    click("Bandalar")
    assert(visible("Nothing on your wishlist here.") and not visible("[Gear 278496]"))
    -- An item asked for by name is shown even though nobody here wishes it.
    F.showLoot("Selected item",{278496},278496)
    assert(visible("[Gear 278496]"))
    click("Only my wishes")
    assert(not RaidManagerForeverDB.demandMine)
    F.me.wishlist=mineBefore
    click("Raid Browser")
    click("View boss demand")
    assert(visible("Khalith the Dreadspinner") and visible("[Gear 279496]"))
    click("Raid Browser")
    -- Outside a raid both tabs show every cached player; entering or leaving a raid
    -- switches them, even with the window open, and a manual choice lasts until then.
    local raidCheck,partyCount,inRaid=IsInRaid,GetNumSubgroupMembers,true
    IsInRaid=function() return inRaid end
    GetNumSubgroupMembers=function() return 0 end
    local function roster(raid) inRaid=raid event("GROUP_ROSTER_UPDATE") advance(1) end
    for _,tab in ipairs({"Demand","Set Priority"}) do
        roster(true)
        click(tab)
        assert(visible("Current raid") and not visible("All cached players"))
        roster(false)
        assert(visible("All cached players") and not visible("Current group"))
        click("All cached players")
        assert(visible("Current group"))
        roster(false)
        assert(visible("Current group") and not visible("All cached players"))
        roster(true)
        assert(visible("Current raid"))
        click("Current raid")
        roster(true)
        assert(visible("All cached players"))
        roster(false)
        roster(true)
        assert(visible("Current raid") and not visible("All cached players"))
    end
    -- A change while the window is closed applies on the next open.
    F.toggle()
    roster(false)
    F.toggle()
    assert(visible("All cached players"))
    IsInRaid=raidCheck
    event("GROUP_ROSTER_UPDATE") advance(1)
    GetNumSubgroupMembers=partyCount
    click("Raid Browser")
    assert(not visible("Loot settings") and not visible("Raid Loot"))
    -- Settings opened from the loot table returns to it on close.
    F.Loot.open()
    local main,loot=RaidManagerForeverWindow,RaidManagerForeverLootWindow
    local settings
    for _,w in ipairs(frames) do
        if w.parent==loot and w.label and w.label.value=="Settings" then settings=w end
    end
    settings.scripts.OnClick(settings,"LeftButton")
    assert(main:IsShown() and not loot:IsShown())
    F.toggle()
    advance(.25) -- a frame later: Escape would hide it with the main window
    assert(loot:IsShown() and not main:IsShown())
    loot:Hide()
    F.toggle()
    assert(main:IsShown() and not loot:IsShown())
    F.hub.go(1)
    click("Raid Browser")
    print("Demand filters, name search, raid candidates and browser handoff OK")
end
testDemand()

local function testRaidResize()
    click("Raid Browser")
    onlyBoss("Chillhowl")
    local drops
    for _,raid in ipairs(F.raids) do
        for _,boss in ipairs(raid.bosses) do if boss.name=="Chillhowl" then drops=boss.items end end
    end
    assert(#drops==11)
    local function rows()
        local shown={}
        for _,w in ipairs(frames) do
            if w.pic and w.slotBelow and w:visible() then shown[#shown+1]=w end
        end
        return shown
    end
    local function x(region) return region.relativeTo end
    F.resizeRaids(984,590)
    assert(#rows()==9 and visible("1 - 9  /  11"))
    F.resizeRaids(984,820)
    assert(#rows()==11 and visible("1 - 11  /  11"))
    F.resizeRaids(984,500)
    assert(#rows()<9)
    F.resizeRaids(984,820)
    local gaps={}
    -- The slot column is as wide as its words; rows share its right edge.
    local function edge(row) return x(row.slot)+row.slot.width end
    for _,width in ipairs({700,984,1500}) do
        F.resizeRaids(width,820)
        local row=rows()[11] -- a row created by resizing stretches like the first ones
        local first=rows()[1]
        assert(row.width==first.width and edge(row)==edge(first) and x(row.levels[1].parent)==x(first.levels[1].parent))
        assert(x(row.title)-x(row.pic)==41 and x(row.source)-x(row.pic)==41)
        assert(x(first.title)-x(first.pic)==41 and row.pic.width==30)
        gaps[#gaps+1]=edge(row)
    end
    assert(gaps[1]<gaps[2] and gaps[2]<gaps[3])
    click("Set Priority")
    local cells={}
    for _,w in ipairs(frames) do
        if w.cells and w:visible() then cells[#cells+1]=w.cells[1] end
    end
    for _,width in ipairs({700,1500}) do
        F.resizeRaids(width,820)
        assert(x(cells[1].label)-x(cells[1].tex)==21)
    end
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
    click("Raid Browser")
    print("raid lists grow with height and text stays beside icons OK")
end
testRaidResize()

local mini=RaidManagerForeverMinimapButton
assert(mini:visible() and mini.x<0 and mini.y<0)
mini.scripts.OnEnter(mini)
assert(GameTooltip.value=="RaidManagerForever")
mini.scripts.OnClick(mini,"LeftButton")
assert(not RaidManagerForeverWindow:IsShown())
mini.scripts.OnClick(mini,"LeftButton")
assert(RaidManagerForeverWindow:IsShown())
mini.scripts.OnDragStart(mini)
mini.scripts.OnUpdate(mini)
mini.scripts.OnDragStop(mini)
assert(not mini.scripts.OnUpdate and math.abs(mini.x)<0.001 and mini.y==85)
assert(math.abs(RaidManagerForeverDB.minimapAngle-math.pi/2)<0.001)
Minimap.GetHeight=function() return 200 end
Minimap.scripts.OnSizeChanged()
assert(mini.y==105)
mini.parent=UIParent
mini.y=14
Minimap.scripts.OnSizeChanged()
assert(mini.y==14)
print("minimap tooltip, toggle, scaled drag, saved angle, resizing and collector layout OK")

local tokenCount,pieceCount,seen=0,0,{}
for _,tokens in pairs(F.tierTokens) do
    for i,id in ipairs(tokens) do
        assert(F.index[id] and F.hint[id]==F.tierSlots[i] and not seen[id])
        seen[id]=true
        tokenCount=tokenCount+1
    end
end
for class,sets in pairs(F.tierClasses) do
    for _,pieces in ipairs(sets) do
        assert(#pieces==6)
        for i,id in ipairs(pieces) do
            assert(not seen[id] and sets.lookup[id].slot==i)
            seen[id]=true
            pieceCount=pieceCount+1
        end
    end
end
assert(tokenCount==18 and pieceCount==108)
click("Set Priority")
assert(visible("My Tier 1   2/6"))
local oldTime=F.me.updatedAt
bags[0]={279031,279031,280455,279029,280999,279034,279037}
event("BAG_UPDATE_DELAYED")
assert(F.me.tier=="200210" and F.me.updatedAt>oldTime)
local tierTime=F.me.updatedAt
event("BAG_UPDATE_DELAYED")
assert(F.me.updatedAt==tierTime)
local inv=GetInventoryItemID
function GetInventoryItemID(unit,i)
    if unit=="player" and i==1 then return 280455 end
    if unit=="player" and i==3 then return 280454 end
    return inv(unit,i)
end
event("PLAYER_EQUIPMENT_CHANGED")
local own=F.tierRow(F.name)
assert(own.count==4 and own.cells[1].source=="Worn" and own.cells[2].source=="Worn")
assert(own.cells[4].source=="Bag" and own.cells[5].source=="Token")
click("In bank")
assert(RaidManagerForeverDB.tierBank[F.name].HEAD and F.tierRow(F.name).count==4)
advance(1)
click("In bank")
assert(not F.bank.HEAD)
locked=true
sent={}
F.toggleBank("CHEST")
advance(1)
assert(F.me.pendingSync and #sent==0 and F.me.tier=="206210" and visible("My Tier 1   5/6"))
local before=F.tierRow(F.name)
assert(before.cells[3].source=="Bank" and not before.cells[6].source)
local data=F.pack(F.me,true)
filter(nil,nil,"!FWL:"..data,"Test Character")
local other=F.tierRow("Test Character")
assert(other.count==5 and other.cells[3].source=="Bank")
filter(nil,nil,"!FWL:"..F.pack(F.me),"Legacy Player")
assert(not F.tierRow("Legacy Player").known)
filter(nil,nil,"!FWL:"..F.pack(F.me).."555555","Bad Data")
assert(not F.db["Bad Data"])
locked=false
F.receive("FWL1","S:"..F.me.updatedAt..":206210","WHISPER","Legacy Player")
assert(F.tierRow("Legacy Player").count==5)
F.receive("FWL1","S:"..(F.me.updatedAt-1)..":000000","WHISPER","Legacy Player")
assert(F.tierRow("Legacy Player").count==5)
print("tier IDs, bags, equipment, class exclusion, duplicates, manual bank, chat and legacy sync OK")

F.db[names.raid2].wishlist[279040]={slot="FEET",p=2}
F.db[names.raid3].wishlist[279040]={slot="FEET",p=1}
F.me.wishlist[279040]=nil
local eligible=F.tierRows(false,"Warden",6,false)
assert(#eligible==3 and eligible[1].name==names.raid3 and eligible[2].name==names.raid2)
assert(F.tierRows(false,nil,nil,true)[1].name==F.name)
assert(F.tierRows(false,nil,nil,false)[1].count==2)
assert(#F.tierRows(false,"Sentinel")==0)
assert(#F.tierRows(true,nil,nil)==5)
event("ENCOUNTER_LOOT_RECEIVED",123,279040,"",1,names.raid3)
assert(F.tierRow(names.raid3).cells[6].source=="Loot" and #F.tierRows(false,"Warden",6)==2)
F.roster["New Member"]={class="DRUID",unit="raid4"}
assert(#F.tierRows(false,nil,nil)==4 and #F.tierRows(false,nil,6)==2)
F.inspected["New Member"]={at=GetServerTime(),equip={[1]=280998,[3]=280976,[5]=280994,[10]=280991}}
local druid=F.tierRow("New Member")
assert(not druid.known and druid.count==4)
click("Warden")
click("Feet")
assert(visible("Missing Feet") and visible("PLAYERS   2"))
click("Missing Feet")
assert(visible("PLAYERS   4"))
click("Sentinel")
assert(visible("No matching players"))
click("All tokens")
click("Fewest pieces first")
assert(visible("Most pieces first"))
print("tier group, token demand, priority sorting, loot, partial inspection, variants and filters OK")
bags[4]={280451,279040,280452}
event("BAG_UPDATE_DELAYED")
assert(F.tierRow(F.name).count==6)
bags[4]={}
event("BAG_UPDATE_DELAYED")
assert(F.tierRow(F.name).count==5 and F.tierRow(F.name).cells[4].source=="Token")
bags[0]={}
event("BAG_UPDATE_DELAYED")
assert(F.tierRow(F.name).count==3 and RaidManagerForeverDB.tierBank[F.name].CHEST)
advance(5)
local old="Legacy Player"
F.db[old].tier=nil
sent={}
F.receive("FWL1","VER:"..F.db[old].updatedAt,"WHISPER",old)
advance(4)
F.receive("FWL1","VER:"..F.db[old].updatedAt,"WHISPER",old)
advance(1)
assert(#sent==1 and sent[1][1]=="GET" and sent[1][3]==old)
print("complete set, bag removals, bank persistence and missing set sync recovery OK")

local function testDeveloper()
    assert(not F.dev)
    C_AddOns.LoadAddOn("RaidManagerForever_Dev")
    assert(F.dev)
    local bossesTested,itemsTested=0,0
    for _,raid in ipairs(F.raids) do
        for _,boss in ipairs(raid.bosses) do
            if not boss.group then
                bossesTested=bossesTested+1
                local sim=F.dev.newPreview(boss,boss.items,true)
                assert(#F.tierRows(false,nil,nil,false,sim)==12)
                for _,id in ipairs(boss.items) do
                    local choices=F.candidates(id,false,sim)
                    assert(#choices>=3,boss.name.." "..id.." candidates "..#choices)
                    local last=0
                    for _,candidate in ipairs(choices) do
                        assert(candidate.p>=last)
                        last=candidate.p
                        if F.slots[candidate.slot][2] then
                            for _,pos in ipairs(F.slots[candidate.slot]) do assert(candidate.equip[pos]) end
                        end
                    end
                    itemsTested=itemsTested+1
                end
            end
        end
    end
    print("boss previews",bossesTested,"item sources",itemsTested)
    local function control(x,y)
        for _,w in ipairs(frames) do
            if w:visible() and w.scripts.OnClick and w.parent==RaidManagerForeverDeveloper and
               w.relativeTo==x and w.relative==-y then
                w.scripts.OnClick(w,"LeftButton")
                return
            end
        end
        error("No test control at "..x..","..y)
    end
    local snapshot=F.pack(F.me,true)
    local saved,me=F.db,F.me
    local normalScale=RaidManagerForeverWindow:GetScale()
    sent={}
    inspection=nil
    local leader=UnitIsGroupLeader
    UnitIsGroupLeader=function() return false end
    if F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    SlashCmdList.RAIDMANAGERFOREVER("dev")
    local dev=RaidManagerForeverDeveloper
    assert(F.preview and dev:visible() and dev.parent==UIParent and not F.mainVisible())
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(dev:visible() and F.mainVisible())
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(dev:visible() and not F.mainVisible() and not F.preview.killed)
    click("Kill boss")
    assert(F.preview.killed and #F.preview.items==3)
    local notice=RaidManagerForeverLootNotice
    assert(not (RaidManagerForeverLootVote and RaidManagerForeverLootVote:IsShown()) and notice:visible())
    notice.open.scripts.OnClick()
    assert(F.Loot.visible() and not (RaidManagerForeverLootVote and RaidManagerForeverLootVote:IsShown()))
    click("Start item")
    assert(F.Loot.boss.drops[1].started and not F.Loot.boss.drops[2].started)
    click("Start all")
    RaidManagerForeverLootWindow:Hide()
    F.Loot.refresh()
    local vote,second,third=RaidManagerForeverLootVote,RaidManagerForeverLootVote2,RaidManagerForeverLootVote3
    local test=F.preview
    assert(dev:visible() and not F.mainVisible() and not F.Loot.visible() and not notice:visible())
    assert(vote:visible() and second:visible() and third:visible())
    assert(vote.drop~=second.drop and second.drop~=third.drop and vote.relativeTo==third.relativeTo)
    assert(vote.y~=second.y or vote.x~=second.x)
    local firstDrop=vote.drop
    vote.edit:SetText("first item")
    second.edit:SetText("second item")
    assert(vote.relativeTo.point=="BOTTOM" and vote:GetScale()<=F.guild.settings.uiScale/100)
    assert(not notice:visible() and not F.Loot.visible() and not F.mainVisible())
    second.actions[3].scripts.OnClick()
    assert(not second:visible() and vote:visible() and vote.edit:GetText()=="first item")
    vote.actions[2].scripts.OnClick()
    assert(firstDrop.rows[test.name].note=="first item" and not F.Loot.visible())
    assert(test.run.bosses[1].drops[2].rows[test.name].note=="second item")
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    local tableWin=RaidManagerForeverLootWindow
    assert(tableWin:visible() and dev:visible() and not F.mainVisible() and third:visible())
    assert(tableWin.relativeTo==third.relativeTo and third.x>=968)
    tableWin:Hide()
    assert(F.preview==test and not F.mainVisible() and third:visible())
    third:Hide()
    local first=F.preview.items[1]
    local testRows=F.candidates(first,false,F.preview)
    assert(#testRows==10)
    control(276,481)
    click("Award loot")
    assert(not F.mainVisible() and F.preview.awards[first]==testRows[2].name)
    click("Test views")
    assert(visible("Acquired") and F.mainVisible())
    click("Undo award")
    advance(1)
    assert(not visible("Acquired") and not next(F.preview.awards))
    click("Empty list")
    assert(visible("No one in your raid or party"))
    click("Show wishes")
    click("Test Character")
    assert(visible("Back to loot"))
    click("Back to loot")
    click("Random 3")
    click("Kill boss")
    assert(#F.preview.items==3)
    assert(#F.preview.run.bosses==2 and not F.preview.run.bosses[1].closed,"a boss with items left stays open next to the new one")
    assert(not F.Loot.visible() and F.Loot.leader(F.Loot.boss))
    notice.open.scripts.OnClick()
    assert(dev:visible() and not F.mainVisible() and tableWin:visible() and not notice:visible())
    local previewDrop=F.Loot.drop
    local assigned=F.Loot.boss.drops[2]
    F.Loot.give(F.Loot.boss,assigned,F.preview.name)
    click("Start all")
    assert(not assigned.started and not F.Loot.canStart(F.Loot.boss,assigned))
    assert(not F.Loot.start(F.Loot.boss,assigned))
    F.Loot.roll(F.Loot.boss,previewDrop)
    assert(previewDrop.rolled and previewDrop.rows[F.preview.name].roll)
    F.Loot.give(F.Loot.boss,previewDrop,F.preview.name)
    assert(previewDrop.winner==F.preview.name and F.preview.acquired[F.preview.name][previewDrop.id])
    click("Reset test")
    assert(not F.mainVisible() and dev:visible() and not tableWin:visible() and not vote:visible())
    assert(not F.preview.killed and not next(F.preview.acquired))
    control(276,100)
    assert(F.preview.boss.name=="Khalith the Dreadspinner")
    control(12,67)
    assert(F.preview.boss.name=="Onyxia")
    click("Clear")
    -- Toggle just the Warden helm on the simulator's loot list.
    local chosen=false
    for _,w in ipairs(frames) do
        if w.check and w:visible() then
            w.parent.scripts.OnMouseWheel(w.parent,-5)
            break
        end
    end
    for _,w in ipairs(frames) do
        if w.id==279031 and w.check and w:visible() then
            w.scripts.OnClick(w,"LeftButton")
            chosen=true
            break
        end
    end
    assert(chosen)
    click("Kill boss")
    assert(#F.preview.items==1 and F.preview.items[1]==279031)
    assert(dev:visible() and not F.mainVisible())
    local winner=F.candidates(279031,false,F.preview)[1].name
    local before=F.tierRow(winner,nil,F.preview).count
    click("Award loot")
    click("Test views")
    click("Set Priority")
    local awarded=F.tierRow(winner,nil,F.preview)
    assert(awarded.count==before+1 and awarded.cells[1].source=="Loot")
    click("Close preview")
    click("Undo award")
    assert(F.tierRow(winner,nil,F.preview).count==before)
    advance(2)
    assert(not inspection and #sent==0)
    assert(not F.db[winner] and not F.tierLoot[winner] and not F.acquired[winner])
    click("Exit test")
    assert(not F.preview and not dev:visible() and not F.mainVisible())
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(not visible("SIMULATION"))
    assert(visible("Most pieces first"))
    assert(F.db==saved and F.me==me and F.pack(F.me,true)==snapshot)
    assert(RaidManagerForeverWindow:GetScale()==normalScale)
    click("Dev")
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(F.preview and dev:visible() and not F.mainVisible())
    UnitIsGroupLeader=leader
    SlashCmdList.RAIDMANAGERFOREVER("dev")
    event("LOOT_OPENED")
    assert(not F.preview and not F.Loot.visible() and not F.mainVisible())
    -- Two copies of one token are separate drops with separate awards.
    SlashCmdList.RAIDMANAGERFOREVER("dev")
    dev=RaidManagerForeverDeveloper
    click("Clear")
    click("+ Copy")
    assert(F.preview and not F.preview.killed)
    click("Random 3")
    click("+ Copy")
    click("Kill boss")
    local drops=F.preview.run.bosses[1].drops
    assert(#F.preview.items==4 and #drops==4)
    local twin
    for i,d in ipairs(drops) do if d.copy==2 then twin=i end end
    assert(twin and drops[twin-1].id==drops[twin].id and drops[twin-1].copy==1)
    for i=2,twin do control(276,450) end
    click("Award loot")
    assert(drops[twin].winner and not drops[twin-1].winner)
    click("Undo award")
    assert(not drops[twin].winner and not next(F.preview.awards))

    -- Raider view: no leader controls until the Dev panel acts as the leader.
    click("View as: Raid Leader")
    assert(F.preview.asRaider and not F.Loot.leader(F.Loot.boss) and not F.Loot.canConfigure())
    assert(not F.Loot.start(F.Loot.boss))
    click("Start vote (RL)")
    assert(F.preview.asRaider and drops[1].started and drops[4].started)
    assert(RaidManagerForeverLootVote:visible())
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    assert(visible("Live   /   Read only") and not RaidManagerForeverLootWindow.give:IsShown())
    -- The roll goes to the drop the loot table shows, not the one picked in the Dev panel.
    F.Loot.select(F.preview.run,F.Loot.boss,drops[3])
    click("Roll (RL)")
    assert(drops[3].rolled and not drops[1].rolled and not drops[twin].rolled)
    F.Loot.select(F.preview.run,F.Loot.boss,drops[twin])
    click("Roll (RL)")
    assert(drops[twin].rolled and drops[twin].roller~=F.preview.name)
    click("Re-roll / Simulate votes")
    local others=0
    for name,r in pairs(drops[twin].rows) do
        assert(r.roll>=1 and r.roll<=100)
        if name~=F.preview.name and r.answer then others=others+1 end
    end
    assert(others>0 and not drops[twin].rows[F.preview.name].answer and F.preview.asRaider)
    click("View as: Raider")
    assert(not F.preview.asRaider and F.Loot.leader(F.Loot.boss))
    -- As raid leader the table has its own Roll button for the shown drop.
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    F.Loot.select(F.preview.run,F.Loot.boss,drops[2])
    local table_=RaidManagerForeverLootWindow
    drops[2].rolled=nil F.Loot.refresh()
    assert(table_.roll:IsShown() and table_.roll.enabled and not drops[2].rolled)
    table_.roll.scripts.OnClick(table_.roll,"LeftButton")
    assert(drops[2].rolled and not drops[1].rolled)
    assert(table_.close.width==32 and table_.close.height==28)
    -- The header ends at the same edge as the rows and the bottom bar.
    assert(table_.close.x+table_.close.width==table_.give.relativeTo+table_.give.width)
    assert(table_.close.x+table_.close.width==table_.item.relativeTo+table_.item.width)
    -- Roll bonus in the simulation: its own rosters and journal, nothing reaches the guild.
    do
        local B,who=F.bonus,drops[1].rows
        local id,name=B.current(),next(who)
        assert(id=="dev:1" and B.add(name,10,id) and B.add(name,-3,"dev:2") and B.balance(name,id)==7-7+10)
        assert(B.balance(name,"dev:2")==-3 and #B.managed()==2)
        who[name].answer,who[name].auto=1,nil
        B.apply(F.Loot.boss,drops[1])
        assert(who[name].bonus==10 and B.balance(name,id)==0 and B.history(name,id)[1].item==drops[1].id)
        F.Loot.openBonus()
        assert(F.Loot.bonusWindow:IsShown() and F.Loot.bonusWindow.roster:IsShown())
        F.Loot.bonusWindow:Hide()
        who[name].bonus=nil
        for _,r in pairs(RaidManagerForeverDB.guilds or {}) do assert(not next(r.BONUS or {})) end
    end
    click("Exit test")
    assert(not F.preview and not dev:visible())
    print("developer controls, kill, awards, duplicate drops, raider view, isolation, close and live loot handoff OK")
end
testDeveloper()

local function testRaidLoot()
    local L=F.Loot
    local leader,save,open=true,nil,true
    local same=F.hints.FINGER[1]
    local other=F.tierTokens.Sentinel[1]
    if F.tierClasses.MAGE.lookup[other] then other=F.tierTokens.Warden[1] end
    if F.tierClasses.MAGE.lookup[other] then other=F.tierTokens.Harbinger[1] end
    assert(L.unusable(other,"MAGE",true))
    assert(not L.unusable(F.tierTokens[F.tierClasses.MAGE.family][1],"MAGE",true))
    function UnitIsGroupLeader(unit)
        if unit=="player" or unit=="raid1" then return leader end
        return unit=="raid2" and not leader
    end
    function GetInstanceInfo() return "Test raid","raid",9,nil,nil,nil,nil,777 end
    function GetNumSavedInstances() return save and 1 or 0 end
    function GetSavedInstanceInfo() return "Test raid",save,5200,9,true,false,5,true,40,nil,nil,nil,nil,777 end
    local loot={same,same,other}
    function GetNumLootItems() return #loot end
    function GetLootSlotLink(slot) return loot[slot] and "|Hitem:"..loot[slot]..":0|h[Item]|h" end
    local corpse="first"
    function GetLootSourceInfo() return corpse end
    function IsMasterLooter() return open and leader end
    local given
    function GetMasterLootCandidate(slot,index) assert(slot==1 or slot==2) return names["raid"..index] end
    function GiveMasterLoot(slot,index) given={slot,index} end
    event("PLAYER_ENTERING_WORLD")
    event("ENCOUNTER_END",101,"First",9,3,0)
    assert(not L.run)
    event("ENCOUNTER_END",101,"First",9,3,1)
    event("BOSS_KILL",101,"First")
    local run=L.run
    local pending=run.key
    assert(#run.bosses==1 and not run.lockID)
    assert(L.history[pending]==run)
    save=9876
    event("UPDATE_INSTANCE_INFO")
    assert(L.run==run and L.history[run.key]==run and not L.history[pending] and run.lockID=="5-9876")
    F.me.wishlist[same]=nil
    locked=true
    event("LOOT_OPENED")
    event("LOOT_OPENED")
    local b=run.bosses[1]
    local function draft(fn)
        chatBox:Hide()
        chatBox:SetText("")
        activeChat=nil
        fn()
        chatFrameUpdate()
        assert(chatBox.chatType=="RAID" and chatBox:GetText():find("FWL Raid Loot",1,true))
        chatBox:OnPreSendText()
        local msg=chatBox:GetText()
        assert(msg:sub(1,6)=="!FWL2:" and #msg<=255)
        chatBox:Hide()
        return msg
    end
    assert(#b.drops==3 and L.boss==b and not RaidManagerForeverLootVote:IsShown())
    local d,d2=b.drops[1],b.drops[2]
    local me=d.rows[F.name]
    assert(not me.roll and not me.answer and not L.vote(b,d,1))
    local council=RaidManagerForeverLootWindow
    local popup=RaidManagerForeverLootVote
    assert(not council:IsShown() and not L.canAnswer(b,d))
    click("Dismiss")
    event("LOOT_OPENED")
    assert(not RaidManagerForeverLootNotice:visible() and not council:visible() and not popup:visible())
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    assert(council.dropIcon.id==same and council.start:visible())
    assert(L.options.scale==nil and council:GetScale()<=F.guild.settings.uiScale/100)
    chatBox:Hide()
    chatBox:SetText("")
    L.start(b,d)
    chatFrameUpdate()
    leader=false
    chatBox:OnPreSendText()
    assert(chatBox:GetText()=="" and not d.started and not L.start(b,d))
    chatBox:Hide()
    leader=true
    -- Outside a raid there is nothing to set up, and the command says why.
    do
        local told
        local say,may=F.say,L.canConfigure
        F.say=function(text) told=text end
        L.canConfigure=function() return false end
        SlashCmdList.RAIDMANAGERFOREVER("lootsettings")
        F.say,L.canConfigure=say,may
        assert(told=="Response buttons are set by the raid leader while in a raid.")
    end
    SlashCmdList.RAIDMANAGERFOREVER("lootsettings")
    local H=F.hub
    assert(F.mainVisible() and H.section==7 and not RaidManagerForeverSettings)
    assert(visible("Response buttons") and not visible("Loot popup scale"))
    -- The label and the 18px box left of it share a row.
    local function upgrade()
        local page,label=H.body.scrolls.settings
        for _,w in ipairs(page.pool.button) do
            if w:visible() and w.label.value==F.T("Upgrade") then label=w break end
        end
        for _,w in ipairs(page.pool.button) do
            if w:visible() and w.width==18 and w.relativeTo==label.relativeTo-18 and w.relative==label.relative-1 then
                return label,w.variant=="checked"
            end
        end
    end
    local label,on=upgrade()
    assert(on)
    label.scripts.OnClick(label,"LeftButton")
    assert(L.options.responses==2 and not select(2,upgrade()))
    -- Losing raid lead removes the whole section from the open page.
    leader=false
    event("PARTY_LEADER_CHANGED") advance(1)
    assert(not visible("Response buttons") and not visible("Upgrade"))
    leader=true
    event("PARTY_LEADER_CHANGED") advance(1)
    assert(visible("Response buttons"))
    local language=F.language
    F.language="uk" H.redraw()
    assert(visible("Кнопки відповідей") and visible(F.T("Applied to new votes. Need and Pass stay visible.")))
    assert(F.T("Applied to new votes. Need and Pass stay visible.")~="Applied to new votes. Need and Pass stay visible.")
    for _,key in ipairs({"All cached players","Current group","Current raid"}) do assert(F.T(key)~=key) end
    F.language=language H.redraw()
    H.win:Hide()
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    local one=draft(function() L.start(b,d2) assert(not d2.started) end)
    assert(d2.started and not d.started and popup.drop==d2 and not popup.actions[2]:IsShown())
    assert(not L.vote(b,d2,2) and L.canAnswer(b,d2))
    assert(not L.start(b,d2))
    popup:Hide()
    click("Settings")
    assert(H.section==7 and not council:visible())
    local again=upgrade()
    again.scripts.OnClick(again,"LeftButton")
    assert(L.options.responses==3)
    H.win:Hide()
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    local share=draft(function() L.start(b) end)
    assert(d.started and b.drops[3].started and popup.drop==d)
    assert(not RaidManagerForeverLootVote2:visible() and not L.canAnswer(b,b.drops[3]))
    assert(RaidManagerForeverLootSync:visible())
    popup.actions[1].scripts.OnClick()
    assert(not me.answer and popup.actions[2]:IsShown() and not L.vote(b,d2,2))
    assert(b.drops[3].rows[F.name].auto and b.drops[3].rows[F.name].answer==4)
    -- Need is for P1 only.
    F.me.wishlist[same]={slot="FINGER",p=3}
    L.refresh()
    assert(not L.vote(b,d,1) and not me.answer and popup.wish:GetText():find("Need is for P1",1,true))
    F.me.wishlist[same]={slot="FINGER",p=1}
    L.refresh()
    local note="Закриває 4/6 — +15% 🔥"
    popup.letter.scripts.OnClick()
    assert(popup.field:IsShown() and popup.edit:GetText()=="")
    popup.edit:SetText("  "..note.."  ")
    L.refresh()
    assert(popup.letter.value==note and not me.note and not me.answer)
    assert(popup.wish:GetText()=="Choose an answer to save your note.")
    popup.edit.scripts.OnEnterPressed()
    assert(not popup.field:IsShown() and not me.answer)
    popup.actions[1].scripts.OnClick()
    assert(me.answer==1 and me.p==1 and me.gear[1]==111 and me.gear[2]==112)
    assert(me.note==note and d.log[1].note==note)
    assert(not popup:visible() and not d2.rows[F.name].note)
    local function checkTooltip(r)
        for _,w in ipairs(frames) do
            if w:visible() and w.entry==r and w.letter then
                w.letter.scripts.OnEnter(w.letter)
                assert(GameTooltip.value==r.name and GameTooltip.line==r.note)
                w.letter.scripts.OnLeave()
                return
            end
        end
        error("Missing note icon")
    end
    checkTooltip(me)
    assert(L.vote(b,d2,3) and d2.rows[F.name].answer==3 and me.answer==1)
    assert(not L.vote(b,d2,2))
    local msg=draft(function() L.sendVotes(b,true) end)
    filter(nil,"CHAT_MSG_RAID",msg,names.raid2)
    filter(nil,"CHAT_MSG_RAID",msg,names.raid2)
    assert(d.rows[names.raid2].answer==1 and #d.log==2 and d2.rows[names.raid2].answer==3)
    assert(d.rows[names.raid2].note==note and not d2.rows[names.raid2].note)
    L.receive(names.raid3,msg:sub(7,-2))
    assert(not d.rows[names.raid3].answer)
    L.prompt(b,d,true)
    popup.letter.scripts.OnClick()
    assert(popup.edit:GetText()==note)
    popup.edit:SetText("discard")
    popup.edit.scripts.OnEscapePressed()
    assert(popup.edit:GetText()==note and not popup.field:IsShown())
    local long=string.rep("ї",75)
    assert(L.cleanNote(long.."й")==long and L.cleanNote("  ")==nil)
    assert(L.vote(b,d,1,long) and L.vote(b,d2,3,long))
    L.refresh()
    assert(RaidManagerForeverLootSync.send.label:GetText()=="Send 1/2")
    for page=1,2 do
        local part=draft(function() L.sendVotes(b,true) end)
        filter(nil,"CHAT_MSG_RAID",part,names.raid2)
        L.refresh()
        assert(RaidManagerForeverLootSync.send.label:GetText()==(page==1 and "Send 2/2" or "Send 1/2"))
    end
    assert(d.rows[names.raid2].note==long and d2.rows[names.raid2].note==long)
    assert(L.vote(b,d,1,"") and L.vote(b,d2,3," "))
    local cleared=draft(function() L.sendVotes(b,true) end)
    assert(cleared:sub(7,8)=="V:")
    filter(nil,"CHAT_MSG_RAID",cleared,names.raid2)
    assert(not d.rows[names.raid2].note and not d2.rows[names.raid2].note)
    assert(L.vote(b,d,1,note))
    L.receive(names.raid3,"V:"..b.wire..":!!!!!!!!!!!!!!")
    assert(not d.rows[names.raid3].answer)

    leader=false
    L.refresh()
    assert(not L.leader(b) and not council.roll:IsShown() and not council.give:IsShown())
    L.roll(b,d)
    L.give(b,d,F.name)
    assert(not me.roll and not given)
    leader=true
    L.refresh()
    click("Roll")
    assert(d.roller==F.name and me.roll>=1 and me.roll<=100 and not d2.rolled)
    local before=me.roll
    L.roll(b,d)
    assert(before==me.roll)
    -- An applied roll bonus counts in the order and travels with the rolls (Bonus.lua gives it).
    do
        local n2,n3=names.raid2,names.raid3
        local rows={[F.name]={name=F.name,answer=1,roll=90,bonus=-5},[n2]={name=n2,answer=1,roll=2,bonus=120},
            [n3]={name=n3,answer=2,roll=100}}
        assert(L.total(rows[F.name])==85 and L.total(rows[n2])==122)
        local order=L.rows({rows=rows})
        assert(order[1].name==n2 and order[2].name==F.name and order[3].name==n3)
        me.bonus,d.rows[n2].bonus=-105,999
        local packet=draft(function() L.sendRoll(b,d,true) end)
        assert(#packet<=255)
        local mine,roller,rolled=me.roll,d.roller,d.rolled
        local lead=UnitIsGroupLeader
        local wire=packet:sub(7)
        d.rolled,me.bonus,d.rows[n2].bonus=nil,nil,nil
        UnitIsGroupLeader=function() return true end
        L.receive(n3,wire)
        UnitIsGroupLeader=lead
        assert(me.bonus==-105 and d.rows[n2].bonus==999 and me.roll==mine)
        me.bonus,d.rows[n2].bonus,d.roller,d.rolled=nil,nil,roller,rolled
    end
    -- "B:" names the roster of the raid; only a raid member's packet reaches Bonus.lua.
    do
        local hear,heard=F.bonus.hear
        F.bonus.hear=function(sender,id,leads) heard=sender.."|"..id.."|"..tostring(not not leads) end
        L.receive(names.raid3,"B:"..GetServerTime()..":Some Body:123")
        F.bonus.hear=hear
        assert(heard==names.raid3.."|Some Body:123|false",tostring(heard))
    end
    local rolls=draft(function() L.sendRoll(b,d,true) end)
    local remote=names.raid2
    me.roll,d.rows[remote].roll,d.rows[names.raid3].roll=10,45,100
    d.rows[names.raid3].answer=2
    local mineP,theirP=me.p,d.rows[remote].p
    me.p,d.rows[remote].p=1,1
    local sorted=L.rows(d)
    assert(sorted[1].name==remote and sorted[2]==me and sorted[3].answer==2)
    -- Priority outranks the roll inside one answer; no wish comes after P3.
    d.rows[remote].p=2
    assert(L.rows(d)[1]==me)
    d.rows[remote].p=nil
    assert(L.rows(d)[1]==me and L.rows(d)[2].name==remote)
    me.p,d.rows[remote].p=mineP,theirP
    open=false
    assert(not L.candidate(b,d,remote))
    open=true
    assert(L.candidate(b,d2,remote)==2)
    loot[2]=other
    L.give(b,d2,remote)
    assert(not given)
    loot[2]=same
    council.item.scripts.OnClick()
    click("#2   [Gear "..same.."]")
    L.refresh()
    assert(L.drop==d2)
    for _,w in ipairs(frames) do
        if w:visible() and w.entry==d2.rows[remote] and w.player then w.scripts.OnClick(w) break end
    end
    click("Give Loot")
    assert(not given)
    click("Confirm give")
    assert(given[1]==2 and given[2]==2 and not d2.winner and L.pending)
    event("LOOT_SLOT_CLEARED",2)
    event("ENCOUNTER_LOOT_RECEIVED",101,same,"",1,remote)
    event("CHAT_MSG_LOOT","|Hplayer:Summer Rain:1|h[Summer Rain]|h receives loot: "..GetLootSlotLink(1)..".","")
    assert(d2.winner==remote and not d.winner and not L.pending)
    event("LOOT_OPENED")
    assert(#b.drops==3 and not L.canStart(b,d2) and not L.bindings[d2])
    loot={same,other}
    event("LOOT_OPENED")
    assert(#b.drops==3 and L.bindings[d].slot==1 and not L.bindings[d2])
    event("LOOT_CLOSED")
    assert(not L.candidate(b,d,remote))
    event("BOSS_KILL",102,"Second")
    assert(#run.bosses==2 and L.live(b),"items left: the first boss stays open after the second kill")
    L.refresh()
    council.boss.scripts.OnClick()
    click("First  (3)")
    L.refresh()
    assert(L.boss==b and council.give:IsShown() and council.roll:IsShown())
    checkTooltip(me)
    local savedGear=me.gear[1]
    F.me.equip[11]=991
    assert(me.gear[1]==savedGear)
    save=12345
    event("UPDATE_INSTANCE_INFO")
    assert(run.ended and not L.run)
    leader=false
    event("BOSS_KILL",101,"First")
    event("LOOT_OPENED")
    -- A raider's own corpse goes on record without a card, an alert or a slot to give from.
    assert(#L.run.bosses[1].drops==2 and not L.run.bosses[1].wire and not next(L.bindings))
    assert(not RaidManagerForeverLootNotice:visible() and not popup:visible())
    L.run.bosses[1].drops={}
    L.toggleResponse(2)
    assert(L.options.responses==3 and not L.canConfigure())
    filter(nil,"CHAT_MSG_RAID",share,names.raid3)
    assert(#L.run.bosses[1].drops==0)
    filter(nil,"CHAT_MSG_RAID_LEADER",one,remote)
    local remoteBoss=L.run.bosses[1]
    assert(#remoteBoss.drops==1 and remoteBoss.drops[1].copy==2 and remoteBoss.drops[1].rules==2)
    assert(not L.vote(remoteBoss,remoteBoss.drops[1],2))
    filter(nil,"CHAT_MSG_RAID_LEADER",share,remote)
    filter(nil,"CHAT_MSG_RAID_LEADER",one,remote)
    assert(#remoteBoss.drops==3)
    local received=remoteBoss.drops[2]
    assert(received.copy==1 and received.rules==3)
    assert(not L.canAnswer(remoteBoss,remoteBoss.drops[3]) and not L.canStart(remoteBoss,received))
    assert(received and not received.rolled)
    filter(nil,"CHAT_MSG_RAID",rolls,names.raid3)
    assert(not received.rolled)
    filter(nil,"CHAT_MSG_RAID_LEADER",rolls,remote)
    assert(received.rows[F.name].roll==before and received.roller==remote)
    SlashCmdList.RAIDMANAGERFOREVER("loot")
    assert(L.visible() and not L.leader(L.boss))
    L.select(run,b,d)
    L.refresh()
    assert(not L.live(b) and #L.rows(d)==3)
    event("PLAYER_ENTERING_WORLD")
    assert(L.history[run.key].bosses[1].drops[2].winner==remote)
    assert(L.history[run.key].bosses[1].drops[1].rows[F.name].note==note)
    leader,locked=true,false
    advance(25) -- the question after a loading screen has been asked by now
    sent={}
    event("BOSS_KILL",103,"Third")
    corpse="third"
    loot={other,same}
    event("LOOT_OPENED")
    advance(1)
    local third=L.run.bosses[#L.run.bosses]
    -- Opening the corpse tells the raid what dropped, and nothing more: no vote starts.
    local lists={}
    for _,out in ipairs(sent) do
        if out[1]:sub(1,2)=="L:" then lists[#lists+1]=out[1] end
    end
    assert(#lists==1 and lists[1]=="L:D:"..third.wire..":"..F.encode(other,4)..F.encode(1,1)..F.encode(same,4)..F.encode(1,1))
    assert(not third.drops[1].started and not third.drops[2].started)
    L.start(third,third.drops[1])
    advance(1)
    assert(third.drops[1].started and not third.drops[2].started)
    assert(not RaidManagerForeverLootVote:visible() and not RaidManagerForeverLootSync:visible())
    local published
    for _,out in ipairs(sent) do
        if out[1]:sub(1,4)=="L:P:" then published=out[1] end
    end
    assert(published=="L:P:"..third.wire..":3"..F.encode(other,4)..F.encode(1,1))
    -- A wished item without an equipment slot (Key to the Kingdom) offers Need in a real raid.
    local key=228166
    local oldWish=F.me.wishlist[key]
    F.me.wishlist[key]={slot="OTHER",p=1}
    RaidManagerForeverLootWindow:Hide()
    event("BOSS_KILL",104,"Fourth")
    corpse="fourth"
    loot={key}
    event("LOOT_OPENED")
    local fourth=L.run.bosses[#L.run.bosses]
    local wished=fourth.drops[1]
    assert(wished.id==key and wished.rows[F.name].p==1)
    L.start(fourth,wished)
    advance(1)
    local card
    for i=1,#fourth.drops+4 do
        local c=_G["RaidManagerForeverLootVote"..(i==1 and "" or i)]
        if c and c.drop==wished then card=c end
    end
    assert(card and card.actions[1].enabled and card.wish:GetText():find("P1",1,true))
    assert(L.vote(fourth,wished,1) and wished.rows[F.name].answer==1)
    F.me.wishlist[key]=oldWish
    print("private detection, selective automatic publishing and silent auto pass OK")
    print("note drafts, UTF-8, tooltips, multi-message votes, editing, clearing and history OK")
    print("leader-only launch, cancel on demotion, stable copy IDs, leader button rules and auto-pass suppression OK")
    print("raid lockouts, two kills, duplicate drops, eligibility, votes, roles, chat, sorting, roll and GiveMasterLoot OK")
end
testRaidLoot()
-- Equipped in the history is what was worn at the kill.
do
    local L=F.Loot
    local saved=L.run
    local function row() return {slot="FINGER",gear={0,0}} end
    local drop={id=900,rows={A=row(),B=row()},winner="B"}
    local boss={at=GetServerTime(),drops={drop}}
    L.run={bosses={boss}}
    L.inspect("A",{[11]=1,[12]=2})
    L.inspect("A",{[11]=3,[12]=4})
    assert(drop.rows.A.gear[1]==1 and drop.rows.A.gear[2]==2,"the first look after the kill stays")
    L.inspect("B",{[11]=900})
    assert(drop.rows.B.gear[1]==0,"the winner wears the item already")
    L.inspect("B",{[11]=5})
    assert(drop.rows.B.gear[1]==5,"a player reached after the award is filled in")
    boss.at,boss.closed=GetServerTime()-600,GetServerTime()
    drop.rows.A=row()
    L.inspect("A",{[11]=7})
    assert(drop.rows.A.gear[1]==0,"an old kill is not inspected")
    L.run=saved
    print("gear at the kill: first look, winner, late fill and old kills OK")
end

local function testVoteGrid()
    local L=F.Loot
    SlashCmdList.RAIDMANAGERFOREVER("dev")
    local boss=F.raids[1].bosses[1]
    local wished=boss.items[1]
    local oldWish=F.me.wishlist[wished]
    local real={slot=F.slot(wished),p=1}
    F.me.wishlist[wished]=real
    local packets=#sent
    F.preview=F.dev.newPreview(boss,boss.items,true)
    local mine=F.preview.db[F.preview.name].wishlist
    assert(mine[wished].p==1 and mine[wished]~=real)
    for id in pairs(mine) do assert(F.me.wishlist[id]) end
    L.simulate(F.preview)
    assert(L.start(L.boss))
    assert(#boss.items==11 and not L.visible() and not F.mainVisible())
    assert(RaidManagerForeverLootVote.drop.id==wished and RaidManagerForeverLootVote.actions[1].enabled)
    assert(L.vote(L.boss,L.boss.drops[1],1) and F.me.wishlist[wished]==real and #sent==packets)
    L.refresh()
    F.preview=F.dev.newPreview(boss,boss.items,true)
    L.simulate(F.preview)
    assert(L.start(L.boss))
    local first=RaidManagerForeverLootVote
    first.edit:SetText("Keep this draft")
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(not first:visible() and RaidManagerForeverDeveloper:visible())
    SlashCmdList.RAIDMANAGERFOREVER("")
    assert(first:visible() and first.edit:GetText()=="Keep this draft")
    local function checkGrid()
        L.refresh()
        local dock=first.relativeTo
        local frames={}
        for i=1,#boss.items do
            local card=_G["RaidManagerForeverLootVote"..(i==1 and "" or i)]
            assert(card:visible() and card.drop.index==i and card.relativeTo==dock)
            frames[i]=card
        end
        frames[#frames+1]=L.visible() and RaidManagerForeverLootWindow or RaidManagerForeverLootNotice
        -- Centred; shifted right only when the centre would cover the Developer panel.
        local dev,screen=F.developerWidth(),UIParent:GetWidth()
        local centred=(screen-dock.width*dock.scale)/2
        local shift=dock.x*dock.scale
        assert(math.abs(shift-math.max(0,dev-centred))<0.01)
        assert(centred+shift>=dev-0.01 and centred+shift+dock.width*dock.scale<=screen+0.01)
        assert(dock.height*dock.scale<=UIParent:GetHeight())
        for i,f in ipairs(frames) do
            local k=f.scale/dock.scale
            local box={x=f.x*k,y=f.y*k,width=f.width*k,height=f.height*k}
            frames[i]=box
            f=box
            assert(f.x>=0 and f.y<=0.01 and f.x+f.width<=dock.width+0.01 and f.height-f.y<=dock.height+0.01)
            for j=1,i-1 do
                local other=frames[j]
                assert(f.x+f.width<=other.x or other.x+other.width<=f.x or
                    f.height-f.y<=-other.y or other.height-other.y<=-f.y)
            end
        end
    end
    checkGrid()
    UIParent.GetWidth=function() return 1024 end
    checkGrid()
    RaidManagerForeverLootNotice.open.scripts.OnClick()
    checkGrid()
    UIParent.GetWidth=nil
    checkGrid()
    -- Without the Developer panel the column is always centred.
    local width=F.developerWidth
    F.developerWidth=function() return 0 end
    L.refresh()
    assert(first:visible() and first.relativeTo.x==0)
    F.developerWidth=width
    F.me.wishlist[wished]=oldWish
    F.exitPreview()
    assert(not first:visible() and not F.mainVisible() and not L.visible())
    print("11 independent item windows, no overlaps, retained draft, optional table and detached Dev OK")
end
testVoteGrid()

local function testErrorLog()
    local E,H=F.ErrorLog,F.hub
    E.clear()
    advance(2)
    local savedStack,savedSecret=debugstack,issecretvalue
    local trace="Interface/AddOns/RaidManagerForever/ErrorLog.lua:9: in function <ErrorLog>\n"
        .."[Interface/AddOns/RaidManagerForever/Sync.lua]:397: in function <Sync>\n[C]: in function 'xpcall'"
    debugstack=function() return trace end
    ADDON_PATH="Interface/AddOns/RaidManagerForever/"
    local ours="["..ADDON_PATH.."Sync.lua]:397: attempt to index local 'v' (a nil value)"
    local seen=#foreignSeen

    -- Chained handler: ours is stored, everything is still passed on.
    geterrorhandler()(ours)
    assert(#foreignSeen==seen+1 and #E.entries()==1)
    local record=RaidManagerForeverDB.errorLog[1]
    assert(record.where=="Sync.lua:397" and record.why=="attempt to index local 'v' (a nil value)")
    assert(record.kind=="LUA" and record.count==1 and not record.stack:find("ErrorLog",1,true)
        and not record.stack:find("xpcall",1,true))

    -- Another addon's error has only our logger in its stack.
    debugstack=function()
        return "Interface/AddOns/RaidManagerForever/ErrorLog.lua:9: in function <x>\nInterface/AddOns/Details/core.lua:1: in main chunk"
    end
    geterrorhandler()("Interface/AddOns/Details/core.lua:1: boom")
    assert(#E.entries()==1 and #foreignSeen==seen+2)
    debugstack=function() return trace end

    advance(2)
    geterrorhandler()(ours)
    assert(#E.entries()==1 and record.count==2 and record.lastSeen>record.firstSeen)

    -- Errors swallowed by protected calls are still recorded.
    advance(2)
    local ok=xpcall(function() error(ADDON_PATH.."Comms.lua:12: bad packet 0x1234",0) end,F.captureError)
    assert(not ok and #E.entries()==2 and E.entries()[1].where=="Comms.lua:12")
    assert(E.entries()[1].fp:find("0xADDR",1,true))

    advance(2)
    issecretvalue=function(v) return v=="hidden" end
    geterrorhandler()("hidden")
    assert(E.entries()[1].why=="<Secret Value Lua Error>")
    issecretvalue=savedSecret

    advance(2)
    event("ADDON_ACTION_BLOCKED","OtherAddon","TargetUnit()")
    event("ADDON_ACTION_FORBIDDEN","RaidManagerForever","InviteUnit()")
    assert(E.entries()[1].kind=="BLOCKED" and E.entries()[1].why=="Protected action blocked: InviteUnit()")

    -- Storm throttle, the 50 entry cap and the 30 day retention.
    E.clear()
    advance(2)
    for n=1,200 do geterrorhandler()(ADDON_PATH.."UI.lua:"..n..": storm") end
    assert(#E.entries()==10,#E.entries())
    for n=11,70 do
        advance(1)
        geterrorhandler()(ADDON_PATH.."UI.lua:"..n..": storm")
    end
    assert(#E.entries()==50 and E.entries()[1].where=="UI.lua:70" and E.entries()[50].where=="UI.lua:21")
    E.entries()[50].lastSeen=GetServerTime()-2592001
    E.purge()
    assert(#E.entries()==49)

    -- Settings row, list, export and clearing.
    E.clear()
    local function row()
        for _,w in ipairs(frames) do
            if w:visible() and w.label and tostring(w.label.value):find("^Error Logs %(") then return w end
        end
    end
    F.openSettings()
    assert(row().label.value=="Error Logs (0)" and row().enabled==false)
    SlashCmdList.RAIDMANAGERFOREVER("errors")
    assert(not visible("Export all"))
    advance(2)
    geterrorhandler()(ours)
    advance(2)
    geterrorhandler()(ADDON_PATH.."Hub.lua:1: second")
    H.redraw()
    assert(row().label.value=="Error Logs (2)" and row().enabled)
    SlashCmdList.RAIDMANAGERFOREVER("errors")
    assert(visible("Export all") and visible("Sync.lua:397"))
    click("Export selected")
    local report=H.dialog.scrolls.errExport.editor
    assert(report.highlighted==report:GetText() and report:GetText():find("Entries: 1",1,true)
        and report:GetText():find("Hub.lua:1",1,true))
    click("Back")
    -- The return button is "Назад", not the cloak slot.
    local language=F.language
    F.language="uk"
    click("Export all")
    assert(visible("Назад"))
    F.language=language
    click("Назад")
    click("Export all")
    assert(report:GetText():find("Entries: 2",1,true) and report:GetText():find("Sync.lua:397",1,true))
    click("Back")
    click("Clear Error Log")
    assert(#E.entries()==2)
    click("Confirm clear")
    assert(#E.entries()==0 and #RaidManagerForeverDB.errorLog==0 and row().enabled==false)

    -- A broken Hub still gives the player something to copy.
    advance(2)
    geterrorhandler()(ours)
    local open=F.openErrorDialog
    F.openErrorDialog=function() error(ADDON_PATH.."Hub.lua:5: cannot build",0) end
    SlashCmdList.RAIDMANAGERFOREVER("errors")
    local fallback=RaidManagerForeverErrorFallback
    assert(fallback:IsShown() and fallback.box:GetText():find("Sync.lua:397",1,true))
    fallback:Hide()
    F.openErrorDialog=open
    E.clear()
    H.close()
    debugstack,ADDON_PATH=savedStack,nil
    print("error log filtering, dedup, throttle, limits, retention, settings UI, export and fallback OK")
end
testErrorLog()

-- The window that offers a text to copy: a character's name, a theme.
local function testCopyWindow()
    local H=F.hub
    local language=F.language
    F.openSettings()
    local text="Savant Moltenmind"
    for _,lang in ipairs({"uk","en"}) do
        F.language=lang
        H.redraw()
        assert(not visible("Request Feature") and not visible("Запропонувати функцію"),"the button is gone")
        H.copyWindow(F.T("Copy Character Name"),nil,text)
        local box=H.dialog.scrolls.copyText.editor
        assert(box:visible() and box:GetText()==text and box.highlighted==text)
        assert(visible(lang=="uk" and "Натисніть Ctrl+C" or "Press Ctrl+C"))
        -- Typing over or erasing the text restores it.
        for _,typed in ipairs({"x",""}) do
            box.value,box.highlighted=typed,nil
            box.scripts.OnTextChanged(box,true)
            assert(box:GetText()==text and box.highlighted==text)
        end
        box.scripts.OnEscapePressed(box)
        assert(not box:visible())
    end
    -- Ctrl+C or Cmd+C closes the window when C is released, not while it is pressed.
    local saved={IsControlKeyDown,IsMetaKeyDown,IsShiftKeyDown,IsAltKeyDown}
    local held={}
    IsControlKeyDown=function() return held.ctrl end
    IsMetaKeyDown=function() return held.meta end
    IsShiftKeyDown=function() return held.shift end
    IsAltKeyDown=function() return held.alt end
    local function open()
        held={}
        H.copyWindow(F.T("Copy Character Name"),nil,text)
        return H.dialog.scrolls.copyText.editor
    end
    local function stroke(box,key,mods,release)
        held=mods
        box.scripts.OnKeyDown(box,key)
        assert(box:visible(),"the box must survive the key press")
        held=release or mods
        box.scripts.OnKeyUp(box,key)
    end
    for _,mods in ipairs({{ctrl=true},{meta=true}}) do
        for _,release in ipairs({mods,{}}) do
            local box=open()
            stroke(box,"C",mods,release)
            assert(not box:visible(),"copy closes the window")
        end
    end
    local box=open()
    stroke(box,"C",{})
    stroke(box,"C",{},{ctrl=true})
    stroke(box,"A",{ctrl=true})
    stroke(box,"LCTRL",{ctrl=true})
    stroke(box,"C",{shift=true})
    stroke(box,"C",{alt=true})
    stroke(box,"C",{ctrl=true,shift=true})
    stroke(box,"C",{ctrl=true,alt=true})
    assert(box:visible())
    -- A press whose release never arrived does not carry over to the next opening.
    held={ctrl=true}
    box.scripts.OnKeyDown(box,"C")
    box.scripts.OnEscapePressed(box)
    box=open()
    stroke(box,"C",{})
    assert(box:visible())
    box.scripts.OnEscapePressed(box)
    IsControlKeyDown,IsMetaKeyDown,IsShiftKeyDown,IsAltKeyDown=unpack(saved,1,4)
    F.language=language
    H.redraw()
    print("copy window: languages, read-only field, Ctrl+C close and Escape OK")
end
testCopyWindow()
local function testUsuryDemo()
    local H=F.hub
    F.openSettings()
    assert(H.section==7)
    local function rows()
        local n=0
        for _,w in ipairs(H.body.scrolls.debts.pool.box) do if w:visible() and w.height==54 then n=n+1 end end
        return n
    end
    local function rules()
        local n=0
        for _,w in ipairs(H.body.scrolls.debts.pool.rule or {}) do if w:visible() then n=n+1 end end
        return n
    end
    local packets=#sent
    click("Usury")
    local owed,owe,waiting=F.usury.totals()
    assert(H.section==6 and visible("Owed to me") and owed==3704500 and owe==0 and waiting==2)
    assert(rows()==4 and rules()==2 and F.usury.badge()==0)
    click("Settled (30d)")
    assert(rows()==1 and rules()==2)
    click("Active")
    assert(rows()==3 and rules()==0)
    click("All guild")
    assert(rows()==2)
    click("My records")
    -- "All" is also the start of "All guild", so match the whole label.
    for _,w in ipairs(H.body.pool.button) do
        if w:visible() and w.label:GetText()=="All" then w.scripts.OnClick(w,"LeftButton") break end
    end
    assert(rows()==4)
    -- A search without a match says so, and the caption goes away with the first row.
    local search
    for _,w in ipairs(H.body.pool.field) do if w:visible() then search=w end end
    assert(not visible("No debt records found."))
    search:SetText("nobody at all")
    advance(1)
    assert(rows()==0 and visible("No debt records found."))
    search:SetText("")
    advance(1)
    assert(rows()==4 and not visible("No debt records found."))
    click("Money received")
    assert(visible("UI preview"))
    click("Done")
    click("+ Record debt")
    click("Drunk Wolf")
    local numeric={}
    for _,w in ipairs(H.dialog.pool.field) do if w:visible() then numeric[#numeric+1]=w end end
    assert(#numeric==3)
    numeric[1]:SetText("12")
    numeric[3]:SetText(string.rep("я",90))
    assert(#numeric[3]:GetText()==120)
    click("Create")
    assert(visible("UI preview") and #sent==packets)
    click("Done")
    for _,theme in ipairs({"modern","hybrid"}) do
        F.ThemeManager.apply(theme)
        H.go(6)
        assert(rows()==4)
    end
    print("usury demo: states, strikethrough, filters, record modal and themes OK")
end
testUsuryDemo()
-- Switching skins must not move, resize, add or remove a single widget.
local function testSkins()
    local H,T=F.hub,F.ThemeManager
    local function snapshot()
        local out={}
        local function add(surface,tag)
            for kind,pool in pairs(surface.pool) do
                for i,w in ipairs(pool) do
                    if i<=surface.used[kind] and w:visible() then
                        out[#out+1]=table.concat({tag,kind,i,tostring(w.x),tostring(w.relative),tostring(w.width),tostring(w.height)},":")
                    end
                end
            end
            for key,list in pairs(surface.scrolls or {}) do
                if list.viewport:visible() then
                    for kind,pool in pairs(list.pool) do
                        for i,w in ipairs(pool) do
                            if i<=list.used[kind] and w:visible() then
                                out[#out+1]=table.concat({tag,key,kind,i,tostring(w.x),tostring(w.relative),tostring(w.width),tostring(w.height)},":")
                            end
                        end
                    end
                end
            end
        end
        add(H.shell,"shell") add(H.body,"body") add(H.dialog,"dialog")
        for _,frame in ipairs({H.win,H.body.frame,H.raids,H.dock.frame}) do
            out[#out+1]=table.concat({tostring(frame.x),tostring(frame.relative),tostring(frame.width),tostring(frame.height),tostring(frame:GetScale())},":")
        end
        table.sort(out)
        return table.concat(out,"\n")
    end
    assert(T.theme=="hybrid" and T.allowSwitch)
    H.chat=true
    for section=1,7 do
        T.apply("hybrid")
        H.go(section)
        local hybrid=snapshot()
        T.apply("modern")
        assert(H.section==section and snapshot()==hybrid,"layout moved in section "..section)
    end
    for _,open in ipairs({F.usury.open,F.openErrorDialog}) do
        T.apply("hybrid")
        H.go(6)
        open()
        local hybrid=snapshot()
        H.close()
        T.apply("modern")
        open()
        assert(snapshot()==hybrid)
        H.close()
    end
    T.apply("hybrid")
    -- The removed theme and unknown values migrate; the default applies to new players.
    for saved,expected in pairs({classic="hybrid",bogus="hybrid",modern="modern",hybrid="hybrid"}) do
        local settings={uiTheme=saved}
        T.load(settings,{})
        assert(settings.uiTheme==expected and T.theme==expected)
    end
    local fresh={}
    T.load(fresh,{})
    assert(fresh.uiTheme=="hybrid")
    local legacy={}
    T.load(legacy,{theme="classic"})
    assert(legacy.uiTheme=="hybrid")
    T.allowSwitch=false
    local locked={uiTheme="modern"}
    T.load(locked,{})
    assert(T.theme=="hybrid")
    T.apply("modern")
    assert(T.theme=="hybrid")
    H.go(7)
    assert(not visible(F.T("Theme editor")) and not visible(F.T("theme_hybrid")))
    T.allowSwitch=true
    H.go(7)
    assert(visible(F.T("Theme editor")) and visible("Hybrid (Warcraft)") and not visible("Modern"))
    click("Hybrid (Warcraft)")
    assert(visible("Modern") and visible(F.T("theme_frost")))
    click("Modern")
    assert(T.theme=="modern" and not visible(F.T("theme_frost")))
    T.apply("hybrid")
    H.chat=false
    H.go(1)
    print("skins: identical layout, switching, saved theme migration and locked skin OK")
end
testSkins()
local function testThemes()
    local H,T,E=F.hub,F.ThemeManager,F.themeEditor
    T.apply("hybrid")
    -- Every colour of the palette has a square in the editor, and every square is a real colour.
    local listed={}
    for _,g in ipairs(E.groups) do
        for _,r in ipairs(g.rows) do
            for _,slot in ipairs(r.slots) do
                assert(type(T.palette[slot[1]])=="string","unknown role "..slot[1])
                listed[slot[1]]=true
            end
        end
    end
    -- Never painted by themselves: unused in the addon, or only the start value of a listed role.
    for token in ([[headerBg tabHoverBg cardHoverBg btnHoverTop btnHoverBottom btnPressedBg dangerHoverBg
        inputFocusBorder scrollThumbHover primaryHoverTop primaryHoverBottom staticOwnBg staticOwnBorder
        successBg successBorder gain]]):gmatch("%a+") do listed[token]=true end
    for token,value in pairs(T.palette) do
        if type(value)=="string" and value:match("^%x%x%x%x%x%x$") then assert(listed[token],"no square for "..token) end
    end
    -- Every group draws in both languages; every built-in theme has its own name.
    local language=F.language
    H.go(7) E.open()
    for _,tongue in ipairs({"en","uk"}) do
        F.language=tongue
        for i=1,#E.groups do E.group=i H.redraw() end
    end
    F.language=language
    E.group=1
    for _,entry in ipairs(T.list()) do assert(T.name(entry.id)~="theme_"..entry.id) end
    -- The first change to a built-in makes a copy; the built-in keeps its colours.
    local stock=T.palette.windowBg
    E.select("windowBg","Main window","Fill")
    E.set("301020")
    local id=T.theme
    assert(not T.isBuiltin(id) and T.palette.windowBg=="301020" and F.guild.settings.uiTheme==id)
    assert(T.stock("windowBg")==stock and T.overridden("windowBg"))
    E.set(nil)
    assert(T.palette.windowBg==stock and not T.overridden("windowBg"))
    T.setColor("p1","abcdef")
    assert(T.rename(id,"  Ni|ght;  ") and T.name(id)=="Night")
    assert(not T.rename(id,"  "))
    -- A shared line makes the same theme; rubbish does not.
    local line=T.export(id)
    assert(line:match("^RMFT1;Night;hybrid;") and line:find("p1=abcdef",1,true))
    assert(E.import(line))
    local copy=T.theme
    assert(copy~=id and T.name(copy)=="Night 2" and T.palette.p1=="abcdef")
    for _,bad in ipairs({"","hello","RMFT1;x;nobase;","RMFT2;x;hybrid;"}) do assert(not E.import(bad),bad) end
    assert(T.theme==copy)
    T.resetColors()
    assert(T.palette.p1~="abcdef")
    -- Deleting goes back to the theme the copy was made from.
    assert(T.delete(copy) and T.theme=="hybrid" and not T.exists(copy))
    assert(not T.delete("hybrid"))
    -- Broken saved themes are dropped or repaired, never an error.
    local saved=F.guild.settings.uiTheme
    local settings={uiTheme="custom7"}
    T.load(settings,{themes={seq="x",custom={custom7={name=5,base="gone",colors={p1="zzzzzz",p2="ABCDEF"}},custom8="broken",[3]={}}}})
    assert(T.theme=="custom7" and T.palette.p2=="abcdef" and T.palette.p1~="zzzzzz")
    assert(T.custom().base=="hybrid" and not T.exists("custom8"))
    local lost={uiTheme="custom99"}
    T.load(lost,{themes="nonsense"})
    assert(lost.uiTheme=="hybrid")
    -- The picker's colour maths goes there and back.
    for _,hex in ipairs({"000000","ffffff","ff0000","00ff00","0000ff","301020","e3b554"}) do
        assert(E.toHex(E.toRGB(E.toHSV(hex)))==hex,hex)
    end
    F.guild.settings.uiTheme=saved
    T.load(F.guild.settings,RaidManagerForeverDB)
    T.apply("hybrid")
    E.close()
    H.go(1)
    print("themes: every role has a square, copy, share, delete and saved data OK")
end
testThemes()

-- Rounded corners: radii by size, one corner set per variant, square without the media.
local function testCorners()
    local T=F.ThemeManager
    for _,case in ipairs({{100,24,4},{36,15,4},{18,9,3},{7,200,2},{200,4,2},{300,2,0},{600,300,6},{599,300,4}}) do
        assert(T.radius(case[1],case[2])==case[3],"radius of "..case[1].."x"..case[2])
    end
    assert(T.radius(7,200,true)==3)
    local function sized(w,h)
        local f=widget()
        f.width,f.height,f.textures=w,h,{}
        f.GetWidth=function(self) return self.width end
        f.GetHeight=function(self) return self.height end
        f.CreateTexture=function(self)
            local t=widget(self)
            t.points={}
            t.SetPoint=function(tex,a,_,_,x,y) tex.points[a]={x,y} end
            t.ClearAllPoints=function(tex) tex.points={} end
            t.SetTexture=function(tex,file) tex.file=file end
            t.SetColorTexture=function(tex) tex.file=nil end
            t.SetDrawLayer=function(tex,layer,sub) tex.layer,tex.sub=layer,sub end
            self.textures[#self.textures+1]=t
            return t
        end
        return f
    end
    local function rounded(f,shape)
        local out={}
        for i,t in ipairs(shape.corner) do out[i]=t.shown and t.file and t.file:match("Round\\(%w+)$") or "-" end
        return table.concat(out," ")
    end
    local card=sized(150,50)
    T.skin(card,"card")
    assert(card.round==4 and rounded(card,card.bg)=="Fill Fill Fill Fill" and rounded(card,card.edges)=="Rim4 Rim4 Rim4 Rim4")
    assert(card.bg.mid.points.TOPLEFT[2]==-4 and card.bg.cap.points.TOPLEFT[1]==4)
    local header=sized(900,38)
    T.skin(header,"header")
    assert(rounded(header,header.bg)=="Fill Fill - -" and rounded(header,header.edges)=="Rim6 Rim6 - -")
    assert(header.edges.lines[2].points.BOTTOMLEFT[1]==0 and header.edges.lines[1].points.TOPLEFT[1]==6)
    local side=sized(188,500)
    T.skin(side,"sidebar")
    assert(rounded(side,side.bg)=="- - Fill -")
    T.skin(side,"dock")
    assert(rounded(side,side.bg)=="- - - Fill")
    -- A pooled frame changes size and variant: the corners follow.
    card.width,card.height=800,400
    T.fit(card)
    assert(rounded(card,card.edges)=="Rim6 Rim6 Rim6 Rim6")
    T.skin(card,"divider")
    card.height=1
    T.fit(card)
    assert(card.round==0 and rounded(card,card.bg)=="- - - -")
    T.square=true
    local plain=sized(150,50)
    T.skin(plain,"card")
    assert(plain.round==0 and plain.bg.mid.shown and not plain.bg.cap.shown)
    T.square=false
    -- Skinning again with nothing changed touches no texture; a new size does.
    local same=sized(150,50)
    T.skin(same,"card")
    local calls=0
    for _,t in ipairs(same.textures) do
        for _,name in ipairs({"SetPoint","SetTexture","SetColorTexture"}) do
            local real=t[name]
            t[name]=function(...) calls=calls+1 return real(...) end
        end
    end
    T.skin(same,"card")
    assert(calls==0,"repeated skin must be free, made "..calls)
    T.skin(same,"inset") assert(calls>0)
    calls=0 same.width,same.height=800,400 T.fit(same)
    assert(calls>0 and rounded(same,same.edges)=="Rim6 Rim6 Rim6 Rim6")
    -- Boxes share a frame level: each nesting depth gets its own sublevel.
    local inner=sized(100,30)
    T.skin(inner,"card")
    T.raise(inner,2)
    assert(inner.bg.mid.sub==4 and inner.bg.corner[1].sub==4 and inner.edges.lines[1].layer=="BORDER")
    local surface=F.hub.surface(UIParent,0,0,400,300,1)
    local outer=surface:box(0,0,200,100,"card")
    local row=surface:box(10,10,180,29,"class_SHAMAN")
    local badge=surface:box(20,16,40,17,"role_RDD")
    local beside=surface:box(210,0,100,100,"card")
    assert(outer.rect.depth==0 and row.rect.depth==1 and badge.rect.depth==2 and beside.rect.depth==0)
    surface:begin()
    assert(surface:box(20,16,40,17,"role_RDD").rect.depth==0)
    surface.frame:Hide()
    -- Reopening another tab draws it alone; the raid pages catch up when shown.
    if F.mainVisible() then F.toggle() end
    F.toggle() F.hub.go(2) F.toggle()
    local draws,draw=0,F.hub.draw
    F.hub.draw=function(...) draws=draws+1 return draw(...) end
    F.toggle()
    assert(draws==1 and F.mainVisible() and F.hub.section==2,"reopen draws "..draws)
    local shown,catch=0,F.raidsShown
    F.raidsShown=function() shown=shown+1 catch() end
    F.hub.go(1)
    assert(shown==1)
    -- On another section the raid pages are neither anchored again nor refreshed.
    local H,touched=F.hub,0
    H.go(2)
    local inRaids={}
    for _,w in ipairs(frames) do
        local up=w.parent
        while up and up~=H.raids do up=up.parent end
        if up then inRaids[#inRaids+1]=w end
    end
    assert(#inRaids>0)
    for _,w in ipairs(inRaids) do
        w.ClearAllPoints=function() touched=touched+1 end
        w.SetText=function() touched=touched+1 end
    end
    H.draw() F.refresh() advance(1)
    assert(touched==0,"hidden raid pages touched "..touched)
    H.go(1)
    assert(touched>0,"raid pages must catch up")
    for _,w in ipairs(inRaids) do w.ClearAllPoints,w.SetText=nil,nil end
    F.hub.draw,F.raidsShown=draw,catch
    F.toggle()
    print("corners: radii, header and sidebar sets, resize, dividers and missing media OK")
end
testCorners()

local function testSlicing()
    local H=F.hub
    if F.mainVisible() then F.toggle() end
    F.toggle() advance(1)
    -- Everything a page shows: its widgets in order, scrolled lists included.
    local function snapshot(s,out)
        out=out or {}
        for _,kind in ipairs({"box","button","item","top","label","field","check","image","rule","name"}) do
            for i=1,s.used[kind] or 0 do
                local w=s.pool[kind][i]
                out[#out+1]=table.concat({kind,tostring(w.shown),tostring(w.label and w.label.value or w.value),
                    tostring(w.x),tostring(w.y),tostring(w.width),tostring(w.height)}," ")
            end
        end
        local keys={}
        for key,list in pairs(s.scrolls or {}) do if list.viewport.shown then keys[#keys+1]=key end end
        table.sort(keys)
        for _,key in ipairs(keys) do out[#out+1]="scroll "..key snapshot(s.scrolls[key],out) end
        return out
    end
    local function page() return table.concat(snapshot(H.body),"\n") end
    local sections,whole={2,3,4,5,6,7,8,9},{}
    for _,i in ipairs(sections) do H.go(i) H.go(i) whole[i]=page() end

    -- Every look at the clock costs a millisecond: a few widgets fit in one frame.
    local clock=0
    debugprofilestop=function() clock=clock+1 return clock end
    local function finish()
        local frames=0
        while H.drawn~=H.section do
            advance(.25)
            frames=frames+1
            assert(frames<2000,"section "..H.section.." never finished")
        end
        return frames
    end
    for _,i in ipairs(sections) do
        H.go(1)
        H.go(i)
        local heavy=#whole[i]>2000
        -- The shell is there at once, the page follows.
        assert(H.body.frame.shown and H.shell.used.button>5)
        if heavy then assert(H.drawn~=i and #page()<#whole[i],"section "..i.." drew in one frame") end
        local frames=finish()
        assert(not heavy or frames>0)
        assert(page()==whole[i],"section "..i.." differs when drawn in portions")
        -- A finished page redraws within the frame, so it never blinks.
        H.redraw() assert(H.drawn==i and page()==whole[i],"redraw of "..i)
        H.filter() assert(H.drawn==i and page()==whole[i],"filter of "..i)
        H.draw() assert(H.drawn==i,"draw of "..i)
    end

    -- A newer tab drops the unfinished one: its portions never come.
    H.go(1) H.go(2) advance(.25)
    assert(H.drawn~=2)
    local drawn2,build=0,H.builders[2]
    H.go(5)
    H.builders[2]=function(s) drawn2=drawn2+1 return build(s) end
    finish()
    advance(2)
    assert(drawn2==0 and page()==whole[5],"stale portions of the old tab")
    H.builders[2]=build

    -- The raid pages are another tab too.
    H.go(1) H.go(3) assert(H.drawn~=3)
    H.go(1)
    local empty=page()
    advance(2)
    assert(page()==empty and H.drawn==1)

    -- Closing the window stops the drawing; opening it starts the page anew.
    H.go(5)
    assert(H.drawn~=5)
    H.win:Hide()
    local left=page()
    advance(2)
    assert(page()==left and H.drawn==nil,"drawing went on behind a closed window")
    F.toggle()
    assert(H.section==5 and H.drawn~=5)
    finish()
    assert(page()==whole[5])

    -- Updates while the page is appearing start it again, a few times at most.
    H.go(1) H.go(2)
    local starts=0
    H.builders[2]=function(s) starts=starts+1 return build(s) end
    H.redraw() assert(H.drawn~=2)
    H.redraw() assert(H.drawn~=2)
    H.redraw() assert(H.drawn==2 and starts==3 and page()==whole[2],"restarts "..starts)
    advance(2)
    assert(starts==3 and page()==whole[2])
    H.builders[2]=build

    -- Touching a half drawn page completes it first: clicks and the wheel.
    H.go(1) H.go(2) assert(H.drawn~=2)
    local card=H.body.pool.box[1]
    card.IsMouseOver=function() return false end
    card.scripts.OnMouseUp(card,"LeftButton")
    assert(H.drawn~=2)
    while (H.body.used.button or 0)<1 do advance(.25) end
    assert(H.drawn~=2,"the page finished before the click")
    local first=H.body.pool.button[1]
    local kept,clicked=first and first.action,false
    assert(first,"a button must be there after the first portion")
    first.action=function() clicked=H.drawn==2 and page()==whole[2] end
    first.scripts.OnClick(first)
    assert(clicked,"a click must meet the whole page")
    first.action=kept
    H.go(1) H.go(2) assert(H.drawn~=2)
    local field
    while not field do
        advance(.25)
        field=H.body.used.field and H.body.used.field>0 and H.body.pool.field[1]
        assert(H.drawn~=2 or field)
    end
    -- A text the addon wrote itself is not typing.
    if H.drawn~=2 then field.scripts.OnTextChanged(field) assert(H.drawn~=2) end

    -- An error stops the page and reaches the game's error handler.
    local seen,handler={},geterrorhandler()
    seterrorhandler(function(e) seen[#seen+1]=e end)
    H.go(1)
    H.builders[2]=function() error("broken page") end
    H.go(2) advance(1)
    assert(#seen==1 and seen[1]:find("broken page"),"errors "..#seen)
    H.builders[2]=build
    seterrorhandler(handler)

    debugprofilestop=nil
    H.go(9)
    F.toggle()
    print("sliced pages: portions, identical result, cancellation, restarts, touch and errors OK")
end
testSlicing()
local function testCommandList()
    local H,L=F.hub,F.Loot
    local saved={w=H.w,h=H.h,chat=H.chat,language=F.language,can=L.canConfigure,dev=F.hasDevModule}
    L.canConfigure=function() return true end
    local function texts()
        local found={}
        for _,l in ipairs(H.body.scrolls.settings.pool.label) do
            if l:visible() then found[tostring(l.value)]=l end
        end
        return found
    end
    for _,language in ipairs({"en","uk"}) do
        for _,hasDev in ipairs({true,false}) do
            F.language=language
            F.hasDevModule=function() return hasDev end
            F.openSettings()
            H.w,H.h,H.chat=980,500,true
            H.draw()
            local found=texts()
            assert(found[F.T("Chat commands")] and found[F.T("Response buttons")])
            local bottom=0
            for _,c in ipairs(F.commands) do
                local name=c[1]=="" and F.slash or F.slash.." "..c[1]
                if c.dev and not hasDev then assert(not found[name] and not found[F.T(c[2])])
                else
                    assert(found[name] and found[F.T(c[2])],name)
                    bottom=math.max(bottom,-found[name].relative+found[name].height)
                end
            end
            local page=H.body.scrolls.settings
            assert(bottom<=page.h+page.limit,"command list leaves the page: "..bottom)
            local response=found[F.T("Applied to new votes. Need and Pass stay visible.")]
            assert(-response.relative+response.height<-found[F.T("Chat commands")].relative)
        end
    end
    F.language,L.canConfigure,F.hasDevModule=saved.language,saved.can,saved.dev
    H.w,H.h,H.chat=saved.w,saved.h,saved.chat
    H.draw()
    H.go(1)
    H.win:Hide()
    print("settings command list: both languages, minimum window, Dev row only with the module OK")
end
testCommandList()
local function testTabSettings()
    local H,G,L=F.hub,F.guild,F.Loot
    local saved={w=H.w,h=H.h,chat=H.chat,chatW=H.chatW,language=F.language,can=L.canConfigure}
    local function nav()
        local rows={}
        for _,b in ipairs(H.shell.pool.button) do
            if b:visible() and b.relativeTo==6 then rows[#rows+1]={y=-b.relative,text=b.label.value} end
        end
        table.sort(rows,function(p,q) return p.y<q.y end)
        return rows
    end
    -- Checkboxes of the Tabs table: [1] Show tab, [2] Data exchange, top to bottom.
    local function boxes()
        local page,out=H.body.scrolls.settings,{{},{}}
        for row,title in ipairs({"Professions","Bank","Usury","Looking for Group"}) do
            local name
            for _,b in ipairs(page.pool.button) do
                if b:visible() and b.relativeTo==-10 and b.label.value==F.T(title) then name=b end
            end
            local found={}
            for _,b in ipairs(page.pool.button) do
                if b:visible() and b.width==18 and b.relative==name.relative-1 then found[#found+1]=b end
            end
            table.sort(found,function(p,q) return p.relativeTo<q.relativeTo end)
            assert(#found==2)
            out[1][row],out[2][row]=found[1],found[2]
        end
        return out
    end
    local function press(column,row) local b=boxes()[column][row] b.scripts.OnClick(b,"LeftButton") end
    F.openSettings()
    assert(#nav()==9 and #boxes()[1]==4 and #boxes()[2]==4)
    for column=1,2 do for row=1,4 do assert(boxes()[column][row].variant=="checked") end end
    for row,title in ipairs({"Professions","Bank","Usury","Looking for Group"}) do
        local section=({4,5,6,8})[row]
        H.go(section)
        F.openSettings()
        press(1,row)
        local shown=nav()
        assert(#shown==8 and not H.tabShown(section) and H.section==7)
        for i=1,7 do
            assert(shown[i].y==48+(i-1)*34,"gap in the menu")
            assert(not tostring(shown[i].text):find(F.T(title),1,true))
        end
        H.go(section)
        assert(H.section==1,"a hidden tab cannot be opened")
        -- A hidden tab that is already selected moves to another one.
        H.section=section
        H.draw()
        assert(H.section==1 and H.raids:IsShown() and not H.body.frame:IsShown())
        F.openSettings()
        press(1,row)
        assert(#nav()==9 and H.tabShown(section))
    end
    for row=1,4 do press(1,row) end
    assert(#nav()==5 and H.usuryNav==nil and H.lfgNav==nil)
    H.refreshNav()
    for row=1,4 do press(1,row) end
    assert(#nav()==9)
    for row,d in ipairs({"PROFS","BANK","DEBTS","LFG"}) do
        press(2,row)
        assert(not G.shares(d) and G.settings.noSync[d] and H.tabShown(({4,5,6,8})[row]),"the switches are independent")
    end
    assert(G.shares("ROSTERS") and G.shares("EVENTS") and G.shares("WISHLIST"))
    G.setShares("WISHLIST",false)
    assert(G.shares("WISHLIST"))
    for row=1,4 do press(2,row) end
    assert(G.shares("PROFS") and G.shares("BANK") and G.shares("DEBTS") and G.shares("LFG") and not next(G.settings.noSync))

    -- Every checkbox and every label beside one explains itself, in both languages.
    L.canConfigure=function() return true end
    local function tipOf(w)
        GameTooltip.value,GameTooltip.line=nil,nil
        w.enter()
        local title,body=GameTooltip.value,GameTooltip.line
        GameTooltip:Show()
        w.scripts.OnLeave(w)
        assert(not GameTooltip:IsShown())
        assert(title and body and not title:find("tip_",1,true) and not body:find("tip_",1,true),title)
        return title.."|"..body
    end
    for _,language in ipairs({"en","uk"}) do
        F.language=language
        F.openSettings()
        local page=H.body.scrolls.settings
        local count,seen=0,{}
        for _,box in ipairs(page.pool.button) do
            if box:visible() and box.width==18 then
                count=count+1
                local text=tipOf(box)
                assert(not seen[text],"two options share a tooltip: "..text)
                seen[text]=true
            end
        end
        -- Auto Sync, the LFG alert, the quick panel, the mouse buttons, the sound, eight switches in Tabs, two response buttons and the debug log.
        assert(count==16,count)
        for _,name in ipairs({"Auto Sync","lfg_alert","Show quick panel in raid","Mouse side buttons: back / forward","Play a sound with the icon","Keep a debug log","Professions","Bank","Usury","Looking for Group",
            "Show tab","Data exchange","Upgrade","Offspec"}) do
            local label
            for _,w in ipairs(page.pool.button) do
                if w:visible() and w.width~=18 and w.label.value==F.T(name) then label=w end
            end
            tipOf(assert(label,name))
        end
    end

    -- Everything Settings can hold fits or scrolls, without overlaps, at any window size.
    local function rect(w) return w.relativeTo,-w.relative,w.relativeTo+w.width,-w.relative+w.height end
    for _,leader in ipairs({true,false}) do
        L.canConfigure=function() return leader end
        for _,language in ipairs({"en","uk"}) do
            -- The splitter leaves the chat at most H.w-760 wide.
            for _,size in ipairs({{980,500,true},{980,500,false},{1180,580,false},{1600,900,true}}) do
                F.language=language
                F.openSettings()
                H.w,H.h,H.chat,H.chatW=size[1],size[2],size[3],220
                H.draw()
                local page=H.body.scrolls.settings
                local drawn={}
                for _,kind in ipairs({"button","label"}) do
                    for i=1,page.used[kind] do
                        local w=page.pool[kind][i]
                        if w:visible() then drawn[#drawn+1]=w end
                    end
                end
                for i,w in ipairs(drawn) do
                    local x,y,r,bottom=rect(w)
                    assert(r<=page.w,"Settings is wider than the page: "..tostring(w.value or w.label.value))
                    assert(bottom<=page.h+page.limit,"Settings leaves the page")
                    for j=i+1,#drawn do
                        local x2,y2,r2,bottom2=rect(drawn[j])
                        assert(r<=x2 or r2<=x or bottom<=y2 or bottom2<=y,"overlap at "..language.." "..size[1]..": "
                            ..tostring(w.value or w.label.value).." / "..tostring(drawn[j].value or drawn[j].label.value))
                    end
                end
                assert(page.rail:IsShown()==(page.limit>0))
                assert((page.w<H.body.w)==(page.limit>0),"the scrollbar takes width only when it is there")
                if size[1]==1600 then assert(page.limit==0,"limit "..page.limit.." w "..page.w.." h "..page.h) end
            end
        end
    end
    -- Opening Settings again starts at the top.
    F.language="en"
    H.w,H.h,H.chat=980,500,true
    H.draw()
    local page=H.body.scrolls.settings
    page:scrollTo(page.limit)
    assert(page.offset>0)
    H.redraw()
    assert(page.offset>0,"a redraw keeps the place")
    F.openSettings()
    assert(page.offset==0)
    F.language,L.canConfigure=saved.language,saved.can
    H.w,H.h,H.chat,H.chatW=saved.w,saved.h,saved.chat,saved.chatW
    H.draw()
    H.go(1)
    H.win:Hide()
    print("tab settings: hide, restore, independent exchange switches and minimum window OK")
end
testTabSettings()
local function testNotifySound()
    local N,settings=F.notify,F.guild.settings
    local saved={sound=settings.sound,pick=settings.soundPick,volume=settings.soundVolume,
        time=GetTime,play=PlaySoundFile,after=C_Timer.After}
    local clock,heard=GetTime()+100,{}
    GetTime=function() return clock end
    PlaySoundFile=function(path,channel) assert(channel=="Master") heard[#heard+1]=path:match("Sounds\\(.+)$") end
    C_Timer.After=function() end
    settings.sound,settings.soundPick,settings.soundVolume=nil,nil,nil
    local used=0
    local function raise(kind,key)
        used=used+1
        N.set(kind,{key or "sound"..used},{title="x",icon="x",open=function() end})
    end
    local function last(expected) assert(heard[#heard]==expected,tostring(heard[#heard])) end
    raise("lfg") last("sonar-100.ogg")
    -- A summon interrupts the pause, another group notification does not.
    raise("summon") last("horn-100.ogg")
    raise("request") raise("invite")
    assert(#heard==2,#heard)
    clock=clock+5
    raise("invite") last("fanfare-100.ogg")
    -- Repainting the same key, other icons, and the player's own request stay silent.
    clock=clock+5
    raise("lfg","same") local count=#heard
    clock=clock+5
    raise("lfg","same") raise("loot") raise("debt") raise("summon","mine:s:1") raise("queue","on:s")
    assert(#heard==count,#heard)
    N.setPick("summon","cuckoo") N.setVolume(40) raise("queue") last("cuckoo-40.ogg")
    clock=clock+5
    raise("water") last("bubbles-40.ogg")
    clock=clock+5
    raise("waterQueue") last("bubbles-40.ogg")
    clock=clock+5
    count=#heard raise("water","mine:s:2") raise("waterQueue","on:t") assert(#heard==count)
    clock=clock+5
    N.setPick("summon","") count=#heard raise("summon") assert(#heard==count)
    N.setPick("summon","gone") assert(N.pick("summon")=="horn")
    N.setSoundOn(false) raise("lfg") assert(#heard==count)
    -- Every listed sound ships in every volume step.
    for _,sound in ipairs(N.sounds) do
        for v=N.volumeStep,N.volumeMax,N.volumeStep do
            local file=assert(io.open("RaidManagerForever/Media/Sounds/"..sound[1].."-"..v..".ogg","rb"),sound[1])
            file:close()
        end
    end
    -- The Settings block: the bar follows the mouse in steps and saves on release.
    N.setSoundOn(true)
    F.openSettings()
    local page=F.hub.body.scrolls.settings
    local bar=page.pool.volume[1]
    bar.done(60)
    assert(N.volume()==60)
    last("horn-60.ogg") -- "gone" fell back to the default
    for _,kind in ipairs({"summon","queue","water","waterQueue","invite","lfg","request","reply"}) do N.set(kind,{}) end
    for _,kind in ipairs({"loot","debt"}) do N.set(kind,{}) end
    F.hub.win:Hide()
    settings.sound,settings.soundPick,settings.soundVolume=saved.sound,saved.pick,saved.volume
    GetTime,PlaySoundFile,C_Timer.After=saved.time,saved.play,saved.after
    print("notification sounds: groups, priority, silence, volume files and settings OK")
end
testNotifySound()
local function testAlertAnimation()
    local N,settings=F.notify,F.guild.settings
    local saved,after=settings.alertStyle,C_Timer.After
    local later={}
    C_Timer.After=function(_,fn) later[#later+1]=fn end
    settings.alertStyle=nil
    assert(N.style()=="rays")
    for _,style in ipairs(N.styles) do
        N.setStyle(style[1])
        N.demo()
        local icon=N.button("demo")
        assert(icon:IsShown() and icon.pulse:IsPlaying())
        -- Every frame of one period, then it rests.
        for i=1,40 do icon.pulse.driver.scripts.OnUpdate(icon.pulse.driver,.05) end
        icon.pulse:Stop()
        assert(not icon.pulse:IsPlaying() and not icon.pulse.driver:IsShown())
    end
    -- An older preview's timer must not take the newer one away.
    later={}
    N.demo() N.demo()
    later[2]() assert(N.button("demo"):IsShown())
    later[4]() assert(not N.button("demo"):IsShown())
    N.setStyle("nonsense") assert(N.style()=="rays")
    settings.alertStyle,C_Timer.After=saved,after
    for _,file in ipairs({"Burst","Wave","Flash"}) do
        assert(io.open("RaidManagerForever/Media/"..file..".tga","rb"),file):close()
    end
    print("alert animations: both styles, preview and textures OK")
end
testAlertAnimation()
local function testHeader()
    local H,G=F.hub,F.guild
    local saved={key=G.key,w=H.w,h=H.h,off=H.off}
    F.toggle()
    local function parts()
        local title,plate
        for _,l in ipairs(H.shell.pool.label) do
            if l:visible() and l.value==H.title() then title=l end
        end
        for _,b in ipairs(H.shell.pool.button) do
            if b:visible() and b.label and tostring(b.label.value):find(F.name,1,true) then plate=b end
        end
        return title,plate
    end
    G.key,H.off=nil,"HEAL"
    H.draw()
    local title,plate=parts()
    assert(H.title()=="RaidManagerForever" and title and plate)
    G.key="Alliance:Night Watch"
    H.draw()
    title,plate=parts()
    assert(H.title()=="Night Watch" and title)
    assert(plate.relativeTo==title.relativeTo+title:GetStringWidth()+16)
    local name=H.measure(F.name,F.ui.M.fontMd,true)+2
    assert(plate.width==10+name+12+2*F.ui.M.roleW+8+8+15+8)
    local badge
    for _,w in ipairs(H.shell.pool.top) do
        if w:visible() and w.width==F.ui.M.roleW and not badge then badge=w end
    end
    assert(badge.relativeTo==plate.relativeTo+10+name+12)
    local two=plate.width
    H.off=nil
    H.draw()
    title,plate=parts()
    assert(plate.width==two-F.ui.M.roleW-8)
    G.key="Alliance:"..string.rep("Long Guild ",12)
    H.w,H.h=980,500
    H.draw()
    title,plate=parts()
    assert(plate.relativeTo==title.relativeTo+title:GetStringWidth()+16)
    -- The longest name the game allows is whole, at its usual size, and pushes the player on.
    G.key="Alliance:"..string.rep("W",24)
    H.off="HEAL"
    H.draw()
    title,plate=parts()
    assert(title and title.value==string.rep("W",24))
    assert(plate.relativeTo==title.relativeTo+title:GetStringWidth()+16)
    assert(plate.relativeTo+plate.width<=H.w-233,"the player reaches the next button")
    G.key,H.w,H.h,H.off=saved.key,saved.w,saved.h,saved.off
    H.draw()
    H.win:Hide()
    print("header: guild name, content-sized player plate and long name at minimum width OK")
end
testHeader()
local function testGuide()
    local H,Q,db=F.hub,F.guide,RaidManagerForeverDB
    local lang,section=F.language,H.section
    local function card()
        local seen={}
        local c=Q.card()
        for _,l in ipairs(c.pool.label or {}) do if l:visible() then seen[#seen+1]=tostring(l.value) end end
        return table.concat(seen,"|")
    end
    -- Opening to show a page of its own never starts the guide.
    db.guideSeen=nil
    F.toggle(true)
    assert(not Q.active())
    F.toggle()
    -- The first opening does; closing the window remembers nothing.
    F.toggle()
    assert(Q.active() and card():find("Welcome",1,true))
    F.toggle()
    assert(not Q.active() and not db.guideSeen)
    F.toggle()
    assert(Q.active())
    -- Skip: remembered.
    click("Skip")
    assert(not Q.active() and db.guideSeen==true)
    F.toggle() F.toggle()
    assert(not Q.active())
    -- The whole tour, from the command.
    H.go(9)
    SlashCmdList.RAIDMANAGERFOREVER("guide")
    click("Show me")
    local pages={H.section}
    for i=1,6 do
        assert(card():find(i.." / 7",1,true),card())
        click("Next")
        pages[#pages+1]=H.section
    end
    assert(table.concat(pages,",")=="7,7,1,2,3,4,9",table.concat(pages,","))
    click("Back")
    assert(H.section==4 and card():find("6 / 7",1,true))
    click("Next")
    db.guideSeen=nil
    click("Done")
    assert(not Q.active() and db.guideSeen==true and H.section==9)
    -- Escape skips.
    Q.open()
    assert(H.dismiss() and not Q.active() and F.mainVisible())
    -- It holds nothing: the player goes where they like and the card stays on its step,
    -- and a language picked in Settings is its language at once.
    db.guideSeen=nil
    Q.open() click("Show me")
    H.go(2)
    assert(Q.active() and H.section==2 and card():find("1 / 7",1,true))
    H.go(7)
    H.setLanguage("uk")
    assert(Q.active() and card():find("Налаштування",1,true),card())
    H.setLanguage("en")
    assert(card():find("Settings",1,true))
    Q.stop()
    assert(not db.guideSeen)
    -- Hidden tabs: the step about them is left out.
    local settings=F.guild.settings
    local hidden=settings.hiddenTabs
    settings.hiddenTabs={PROFS=true,BANK=true,DEBTS=true,LFG=true}
    H.draw()
    Q.open() click("Show me")
    assert(card():find("1 / 6",1,true),card())
    settings.hiddenTabs=hidden
    Q.stop()
    F.language,db.language,db.guideSeen=lang,lang,true
    H.go(section)
    H.win:Hide()
    print("guide: first opening, skip, walk, Escape, free navigation, hidden tabs and language OK")
end
testGuide()
local function testGuildHub()
    local H=F.hub
    assert(SLASH_RAIDMANAGERFOREVER1=="/rmf")
    for _,id in ipairs(F.catalog) do assert(F.englishItems[id],id) end
    -- The catalog once kept only the first four stats of an item.
    assert(F.englishItems[228166][3]=="+22 Sta  +23 Int  +18 Spi  +98 Spell Dmg  +98 Healing  +1 Crit  +5 Spell Penetration")
    assert(F.englishItems[278929][3]=="+14 Sta  +28 Int  +19 Spi  +10 Spell Dmg  +29 Healing")
    SlashCmdList.RAIDMANAGERFOREVER("settings")
    assert(H.section==7 and H.body.frame:visible() and not H.overlay.frame:visible())
    assert(not H.dock.frame:visible() and not H.handles.split:visible())
    for _,button in ipairs(H.shell.pool.button) do
        if button:visible() and button.relativeTo==H.w-80 then button.scripts.OnClick(button,"LeftButton") break end
    end
    assert(H.dock.frame:visible() and H.handles.split:visible())
    click("Українська")
    advance(.5)
    assert(RaidManagerForeverDB.language=="uk" and visible("Мова інтерфейсу") and not visible("Каталог рейдів"))
    click("Рейди & Вішліст")
    click("Каталог рейдів")
    assert(visible("Пріоритет сетів") and not visible("Сети"))
    assert(not visible("Finger P1") and not visible("Trinket P1") and visible("Поділитися в чат"))
    local before=F.pack(F.me,true)
    local packets=#sent
    click("Ростери & Склад")
    assert(visible("Загальний склад гільдії"))
    local function pressCard(surface,i)
        local b=surface.pool.box[i]
        assert(b:visible() and b.scripts.OnMouseUp)
        b.IsMouseOver=function() return true end
        b.scripts.OnMouseUp(b,"LeftButton")
    end
    local function drag(handle,dx,dy)
        local saved=GetCursorPosition
        local scale=handle:GetEffectiveScale()
        handle.scripts.OnMouseDown(handle,"LeftButton")
        GetCursorPosition=function() return 75+dx*scale,150-dy*scale end
        handle.scripts.OnUpdate(handle,.02)
        handle.scripts.OnMouseUp(handle,"LeftButton")
        assert(not handle.scripts.OnUpdate)
        GetCursorPosition=saved
    end
    local panes=H.body.scrolls
    assert(panes.roster.limit>0 and panes.guild.limit>0)
    local badges=0
    for _,l in ipairs(panes.roster.pool.label) do
        if l:visible() and l.width==36 and l.height==15 then badges=badges+1 end
    end
    assert(badges>12)
    for _,i in ipairs({2,3,4,5,1}) do
        pressCard(H.body,2*i-1)
        assert(panes.roster.offset==0 and panes.roster.viewport:visible())
    end
    H.body.pool.field[1]:SetText("Lyra")
    assert(visible("Загальний склад гільдії  (1)") and panes.guild.limit==0)
    H.body.pool.field[1]:SetText("")
    click("Створити ростер")
    assert(visible("Назва ростера"))
    H.close()
    local function testEventDate(s)
        local picker=s.datePicker
        local function press(b) b.scripts.OnClick(b,"LeftButton") end
        local function expectDate(weekday,value)
            assert(picker.label:GetText()==F.T(weekday)..", "..value)
            assert(not s.dateMenu or not s.dateMenu.frame:visible())
        end
        expectDate("Fri","31.12.2027")
        local raid=s.raidPicker.label:GetText()
        s.pool.field[3]:SetText("19:45")
        press(picker)
        local cal=s.dateMenu.calendar
        local function pick(value)
            assert(cal.frame:visible())
            for j=1,cal.used.button do
                local b=cal.pool.button[j]
                if b.label:GetText()==value then press(b) return end
            end
            error("Missing calendar button "..value)
        end
        pick("›")
        assert(visible(F.T("January").." 2028"))
        pick("‹")
        assert(visible(F.T("December").." 2027"))
        cal.frame.scripts.OnMouseWheel(cal.frame,-1)
        pick("›")
        assert(visible(F.T("February").." 2028"))
        pick("29")
        expectDate("Tue","29.02.2028")
        press(picker)
        assert(visible(F.T("February").." 2028"))
        pick("›")
        press(s.dateMenu.pool.button[1])
        expectDate("Tue","29.02.2028")
        press(picker)
        pick(F.T("Today"))
        expectDate("Thu","30.12.2027")
        press(picker)
        pick(F.T("Tomorrow"))
        expectDate("Fri","31.12.2027")
        assert(s.raidPicker.label:GetText()==raid and s.pool.field[3]:GetText()=="19:45")
    end
    local function testEventFields(i,prefix,expected)
        local savedClock=C_DateAndTime
        if i==1 then
            C_DateAndTime={GetCurrentCalendarTime=function() return {year=2027,month=12,monthDay=30} end}
        end
        pressCard(H.body,2*i-1)
        click(F.T("Create event"))
        local s=H.dialog
        local title,comment=s.pool.field[1],s.pool.field[2]
        assert(visible(F.T("Event name")) and visible(F.T("Short comment")))
        local sized={}
        for _,raid in ipairs(F.raids) do
            if raid.size==F.samples.groups[i].size then sized[#sized+1]=raid.name end
        end
        -- The only raid of a size comes preselected, in the picker and the title.
        local only=#sized==1 and sized[1]
        if only then assert(s.raidPicker.label:GetText()==only) end
        assert(title:GetText()==(only and prefix.." — "..only or prefix) and comment:GetText()=="")
        assert(s.pool.field[3]:GetText()=="20:00" and s.pool.field[4]:GetText()=="23:00")
        assert(not visible(F.T("Accepted")) and not visible(F.T("Pending")))
        comment:SetText("Bring flasks")
        s.raidPicker.scripts.OnClick(s.raidPicker)
        local menu=s.raidMenu.scrolls.raids
        local options={}
        for _,raid in ipairs(F.raids) do
            if raid.size==F.samples.groups[i].size then options[#options+1]=raid.name end
        end
        assert(menu.used.button==#options and menu.viewport:visible())
        local choice
        for j,name in ipairs(options) do
            local b=menu.pool.button[j]
            assert(b.label:GetText()==name)
            if name==expected then choice=b end
        end
        choice.scripts.OnClick(choice)
        assert(not menu.viewport:visible() and s.raidPicker.label:GetText()==expected)
        assert(title:GetText()==prefix.." — "..expected)
        title:SetText("Custom title")
        s.raidPicker.scripts.OnClick(s.raidPicker)
        menu.pool.button[1].scripts.OnClick(menu.pool.button[1])
        if i==1 then testEventDate(s) end
        C_DateAndTime=savedClock
        assert(title:GetText()=="Custom title" and comment:GetText()=="Bring flasks")
        H.close()
    end
    testEventFields(2,"Kerchuk 10","Barrow Deeps")
    testEventFields(4,"Persetron 20","Hyjal Summit")
    testEventFields(5,"Persetron 40","Onyxia's Lair")
    table.insert(F.raids,{size=10,name="Additional test raid"})
    testEventFields(3,"Savant 10","Additional test raid")
    table.remove(F.raids)
    testEventFields(1,"Persetron 10","Barrow Deeps")
    -- A roster with picked raid days sets the new event's day and times.
    local S=F.guild.schedule
    local plan=S.parse("Вт / Thu 9:30-22:00  •  Farm")
    assert(plan.days[2] and plan.days[4] and plan.from=="09:30" and plan.to=="22:00" and plan.note=="Farm")
    assert(not S.parse("Farm nights 20:00-23:00") and not S.parse("Tue / Thu") and not S.parse(nil))
    assert(S.compose({[4]=true,[2]=true},"20:00","23:00","")=="Tue / Thu 20:00–23:00")
    local line=S.compose({[2]=true},"20:00","23:00"," Вечірні рейди ")
    assert(line=="Tue 20:00–23:00  •  Вечірні рейди" and S.parse(line).note=="Вечірні рейди")
    assert(S.compose({},"","","Farm")=="Farm" and not S.compose({true},"25:00","23:00",""))
    F.samples.groups[1].schedule="Tue / Thu 19:30–22:00"
    pressCard(H.body,1)
    click(F.T("Create event"))
    local wday=H.dialog.datePicker.raidDate.wday
    assert((wday==3 or wday==5) and H.dialog.pool.field[3]:GetText()=="19:30" and H.dialog.pool.field[4]:GetText()=="22:00")
    H.close()
    F.samples.groups[1].schedule=nil
    click("Створити ростер")
    click(F.T("Tue"))
    assert(visible(F.T("Raid days")) and H.dialog.pool.field[2]:GetText()=="20:00")
    H.close()
    click("Створити подію")
    assert(visible("Дата рейду") and H.dialog.scrolls.invites.limit>0)
    click("+ Vaelen Sunstrider")
    H.dialog.pool.field[5]:SetText("Guest Name")
    click("+ Додати")
    click(H.dialog.datePicker.label:GetText())
    click("Сьогодні")
    assert(visible("Guest Name") and visible("Склад події   (11)") and #F.samples.groups[1].core==9)
    H.close()
    panes.roster:scrollTo(panes.roster.limit)
    click("Raid ID #482910")
    assert(H.overlay.frame:visible() and H.dialog.scrolls.attendance.used.box==12)
    H.close()
    click("Календар")
    assert(visible("Грудень 2026") and visible("24.12.2026") and visible("+3 ще"))
    assert(visible("Поза ростером  (1)") and visible("Склад ростера  (7)"))
    local day=panes.day
    local view=day.viewport
    local function finishScroll()
        if view.scripts.OnUpdate then view.scripts.OnUpdate(view,.4) end
    end
    local function testEventHistory()
        local L=F.Loot
        local original={L.view,L.boss,L.drop,L.run}
        local event=F.samples.events[1]
        local sample=event.loot
        assert(L.eventRun(event)==sample and not L.eventRun(F.samples.events[2]))
        assert(not visible("Таблиця луту"))
        click("Barrow Deeps")
        finishScroll()
        assert(visible("23.12.2026") and visible("Таблиця луту") and visible("Босів 4   /   Предметів 8"))
        click("Raid ID #482910")
        local board=H.dialog.content
        local list=board.list.scrolls.raid
        local function received(name) return "Отримав |r"..H.nick(name) end
        -- The list: every boss with its items, no item open yet.
        assert(board:visible() and board.state.view==sample and not board.state.drop)
        assert(list.viewport:visible() and not board.detail:visible() and not visible("Видати лут"))
        for _,b in ipairs(sample.bosses) do
            assert(visible(b.name))
            for _,d in ipairs(b.drops) do if d.winner then assert(visible(d.winner.."|r")) end end
        end
        local function row(d)
            for _,w in ipairs(list.pool.name) do if w:visible() and w.drop==d then return w end end
            error("no row for the drop")
        end
        -- A rolled bonus is shown with the total, and only for the winner.
        local rolled=sample.bosses[2].drops[1]
        local won=rolled.rows[rolled.winner]
        local saved={won.roll,won.bonus}
        won.roll,won.bonus=73,10
        F.refresh() advance(.25)
        assert(visible("83  (|cff77e2cf+10|r)"))
        won.roll,won.bonus=saved[1],saved[2]
        local open=sample.bosses[2].drops[2]
        local owner=open.winner
        open.winner=nil
        F.refresh() advance(.25)
        assert(visible("Не видано"))
        open.winner=owner
        local empty=sample.bosses[3].drops
        sample.bosses[3].drops={}
        F.refresh() advance(.25)
        assert(visible("Луту немає"))
        sample.bosses[3].drops=empty
        F.refresh() advance(.25)
        -- A small window: the list scrolls, and keeps its place behind an item.
        list:scrollTo(60)
        local at=list.offset
        assert(at==math.min(60,list.limit))
        -- Shift links the item and does not open it.
        local shift,link=IsShiftKeyDown,ChatFrameUtil
        local linked
        IsShiftKeyDown=function() return true end
        ChatFrameUtil={LinkItem=function(id) linked=id end}
        row(rolled).scripts.OnClick(row(rolled),"LeftButton")
        IsShiftKeyDown,ChatFrameUtil=shift,link
        assert(linked==rolled.id and not board.state.drop)
        row(open).scripts.OnClick(row(open),"LeftButton")
        assert(board.detail:visible() and not list.viewport:visible())
        assert(board.state.boss==sample.bosses[2] and board.state.drop==open and visible(received(open.winner)))
        board.detail.icons[1].scripts.OnClick(board.detail.icons[1])
        assert(board.state.drop==rolled and visible(received("Lyra Dawnwhisper")))
        click("Назад")
        assert(not board.state.drop and list.viewport:visible() and not board.detail:visible() and list.offset==at)
        -- Attendance lies over the history; Escape comes back to the same place.
        list:scrollTo(60)
        click("Учасники рейду")
        assert(board:visible() and H.veil.frame:visible() and H.popupWindow.scrolls.attendance.used.box==12)
        assert(H.dismiss() and not H.veil.frame:visible() and board:visible() and list.offset==at)
        click("Учасники рейду")
        H.close()
        assert(not H.veil.frame:visible())
        assert(not board:visible() and H.section==3)
        local saved={raid=event.raid,started=sample.started,lockID="7-482910",bosses={sample.bosses[4]}}
        event.loot=nil
        F.refresh()
        advance(.25)
        assert(not visible("Таблиця луту"))
        L.history.mockSaved=saved
        F.refresh()
        advance(.25)
        assert(L.eventRun(event)==saved and visible("Босів 1"))
        click("Таблиця луту")
        assert(board.state.view==saved and not board.state.drop and visible("Well of Sorrow"))
        event.loot=sample
        assert(L.eventRun(event)==saved)
        H.close()
        assert(not L.eventRun({raid="Other raid",lockID=saved.lockID}))
        assert(not L.eventRun({raid=event.raid,lockID="8-482910"}))
        L.history.mockOther={raid=event.raid,lockID="9-482910",bosses=sample.bosses}
        assert(not L.eventRun(event))
        assert(L.eventRun({raid=event.raid,lockID=saved.lockID})==saved)
        L.history.mockOther,L.history.mockSaved=nil,nil
        assert(L.eventRun({raid=event.raid,lockID=saved.lockID,loot=saved})==saved)
        assert(L.view==original[1] and L.boss==original[2] and L.drop==original[3] and L.run==original[4])
        click("Karazhan Crypts")
        finishScroll()
        assert(not visible("Таблиця луту"))
    end
    testEventHistory()
    assert(view.child==day.frame and day.limit>day.h and day.thumb:visible())
    local n=0
    for _,b in ipairs(day.pool.box) do if b.scripts.OnMouseUp then n=n+1 end end
    assert(n==5 and day.offset==0 and not panes.roster.viewport:visible())
    for _,b in ipairs(H.body.pool.button) do
        if b:visible() then assert(not tostring(b.label.value):match("^%d%d:%d%d$")) end
    end
    view.scripts.OnMouseWheel(view,-1)
    assert(view.scroll==52)
    drag(day.thumb,0,900)
    assert(view.scroll==day.limit)
    click("Onyxia's Lair")
    finishScroll()
    assert(day.offset>0 and day.offset<day.limit)
    assert(visible("Onyxia's Lair (Швидкий забіг)") and visible("Підтвердити"))
    click("Karazhan Crypts")
    finishScroll()
    assert(day.offset==0)
    click("+3 ще")
    finishScroll()
    assert(day.offset>day.h)
    local offset=day.offset
    drag(H.handles.split,-70,0)
    assert(H.chatW==306 and H.win.width==1180 and day.offset==offset)
    drag(H.handles.split,70,0)
    drag(H.handles.right,-80,0)
    assert(H.win.width==1100 and H.win.height==580)
    drag(H.handles.bottom,0,-50)
    assert(H.win.height==530)
    drag(H.handles.corner,-500,-500)
    assert(H.win.width==980 and H.win.height==500 and H.chatW==220)
    -- Calendar is drawn 5% smaller, so its own units cover proportionally more.
    assert(H.body.frame:GetScale()==.95 and H.body.w==math.floor((H.w-H.chatW-F.ui.M.sidebarW-20)/.95))
    assert(H.body.h==math.floor(446/.95) and day.offset<=day.limit)
    assert(RaidManagerForeverDB.layout.width==980 and RaidManagerForeverDB.layout.chat==220)
    drag(H.handles.corner,200,80)
    drag(H.handles.split,-16,0)
    assert(H.w==1180 and H.h==580 and H.chatW==236)
    click("›")
    assert(visible("Січень 2027") and visible("24.12.2026"))
    for i,b in ipairs(H.body.pool.box) do
        if b:visible() and b.scripts.OnMouseUp then pressCard(H.body,i) break end
    end
    assert(visible("01.01.2027") and day.limit==0 and not day.thumb:visible())
    click("Професії")
    assert(visible("Опитування..."))
    advance(1)
    assert(visible("Актуально") and visible("Enchant Weapon - Spell Power") and panes.players.limit>0)
    local status,check
    for _,label in ipairs(H.body.pool.label) do
        if label:visible() and label:GetText()=="Актуально" then status=label end
    end
    for _,box in ipairs(H.body.pool.box) do
        if box:visible() and box.glyph and box.glyph:visible() then check=box end
    end
    assert(status and check and check.relativeTo+check.width<status.relativeTo)
    assert(-check.relative+check.height/2==-status.relative+status.height/2)
    local function testWhisper()
        assert(H.dock.frame:GetScale()==1 and not visible("Шепіт"))
        local function plain(s) return (s:gsub("|cff%x%x%x%x%x%x",""):gsub("|r","")) end
        assert(plain(H.dock.pool.label[3].value):find("[19:42] Persetron Ironward: О 20:30",1,true))
        assert(plain(H.dock.pool.button[1].label.value):find("[19:45] Vaelen Sunstrider: [Оновлено вішліст]",1,true))
        click("Оновлено вішліст")
        assert(H.dialog.frame:visible() and visible("Netherwind Crown"))
        H.close()
        local originalBox=chatBox
        chatBox=widget()
        chatBox:Hide()
        function chatBox:SetTellTarget(name) self:SetAttribute("tellTarget",name) end
        function chatBox:SetChatType(channel) self:SetAttribute("chatType",channel) end
        function chatBox:UpdateHeader()
            self.header=self:GetAttribute("chatType").." "..(self:GetAttribute("tellTarget") or "")
        end
        chatBox:SetScript("OnShow",function(self) self:SetChatType("SAY") end)
        ChatFrameUtil.ActivateChat=function(box)
            activeChat=box
            box:Show()
            box:SetFocus()
            box:UpdateHeader()
        end
        local function checkRecipient(name)
            chatFrameUpdate()
            assert(activeChat==chatBox and chatBox:IsShown())
            assert(chatBox:GetAttribute("tellTarget")==name and chatBox.header=="WHISPER "..name)
            assert(chatBox:GetText()=="" and not H.chat and not H.target)
        end
        H.input:SetText("Guild draft")
        H.chat=false H.draw()
        local function message(s,x)
            for _,b in ipairs(s.pool.button) do
                if b:visible() and b.width==28 and b.relativeTo==x then
                    assert(b.label.value=="")
                    b.scripts.OnClick(b)
                    return
                end
            end
            error("message icon not found")
        end
        chatBox:Show()
        chatBox:SetText("My game draft")
        message(H.body,H.body.w-42)
        assert(not activeChat and chatBox:GetText()=="My game draft")
        chatBox:SetText("")
        chatBox.setText=1
        message(H.body,H.body.w-42)
        assert(not activeChat and not chatBox:GetAttribute("tellTarget"))
        chatBox.setText=0
        chatBox:Hide()
        message(H.body,H.body.w-42)
        checkRecipient("Lyra Dawnwhisper")
        message(panes.players,panes.players.w-72)
        checkRecipient("Drunk Wolf")
        click("По професіях")
        message(panes.makers,panes.makers.w-38)
        checkRecipient("Lyra Dawnwhisper")
        click("По гравцях")
        H.chat=true H.draw()
        assert(H.input:GetText()=="Guild draft")
        chatBox:Hide()
        ChatFrameUtil.ActivateChat=nil
        chatBox,activeChat=originalBox,nil
    end
    testWhisper()
    H.body.pool.field[2]:SetText("healing")
    assert(visible("Enchant Weapon - Healing Power") and not visible("Enchant Weapon - Spell Power"))
    H.body.pool.field[2]:SetText("")
    click("Оновити професії")
    assert(visible("Tailoring") and visible("Skinning"))
    pressCard(H.dialog,4)
    click("Синхронізувати")
    assert(visible("Skinning (300)") and visible("Dragonscale Skinning"))
    click("По професіях")
    click("Alchemy")
    assert(visible("Flask of Supreme Power"))
    click("Flask of Supreme Power")
    assert(visible("Drunk Wolf"))
    click("Банк")
    assert(visible("Хімія & Рейд") and visible("15/98"))
    local slots=0
    for _,w in ipairs(H.body.pool.item) do
        if w:visible() and w.width==w.height and w.width==F.ui.M.iconMd then
            slots=slots+1
            if slots==1 then w.scripts.OnEnter(w) end
        end
    end
    assert(slots==98 and visible("Black Lotus"))
    H.body.pool.field[1]:SetText("lotus")
    click("Спорядження BoE")
    assert(H.body.pool.field[1]:GetText()=="lotus" and not visible("Black Lotus"))
    H.body.pool.field[1]:SetText("")
    click("Запросити дані")
    assert(visible("Пошук..."))
    advance(1)
    assert(visible("4965g") and visible("Запросити дані (11с)") and visible("Отримано актуальні дані"))
    advance(11)
    assert(not visible("Запросити дані (") and not visible("Отримано актуальні дані"))
    click("Хімія & Рейд")
    assert(visible("16/98"))
    click("Спорядження BoE")
    click("Налаштування")
    click("English")
    assert(H.section==7 and visible("Interface language") and not visible("BoE gear"))
    assert(not H.overlay.frame:visible() and visible("Raids & Wishlist"))
    local rosterTab
    for _,b in ipairs(H.shell.pool.button) do
        if b:visible() and b.label:GetText()=="Rosters & Members" then rosterTab=b end
    end
    assert(rosterTab and rosterTab.label.width>=130)
    click("Rosters & Members")
    testEventFields(1,"Persetron 10","Barrow Deeps")
    click("Bank")
    assert(visible("BoE gear"))
    click("Raids & Wishlist")
    click("Raid Browser")
    local share=H.win.share
    assert(-share.glyph.relative+share.glyph.height/2==share.height/2)
    assert(visible("Search all raids by name or ID"))
    assert(F.pack(F.me,true)==before and #sent==packets)
    GetLocale=function() return "deDE" end
    assert(F.ui.item(279493):find("Chillhowl's Dominion",1,true))
    GetLocale=nil
    H.chat=false H.draw()
    assert(not H.dock.frame:visible() and H.win.width==H.w and H.body.w==H.w-F.ui.M.sidebarW-20 and not H.handles.split:visible())
    print("Guild Hub: raid date picker, event loot, late sync, attendance, scrolling, native whisper, guild chat, professions, bank, resize and isolation OK")
end
testGuildHub()
-- IsMouseOver is pure geometry in the client: it is true for hidden and covered
-- frames too. Only OnEnter says that the mouse really is on a widget.
local function testHiddenHover()
    local H=F.hub
    local over,owner=methods.IsMouseOver,GameTooltip.SetOwner
    local owners={}
    local anchor
    GameTooltip.SetOwner=function(_,f,a) owners[#owners+1]=f anchor=a end
    local function redraw()
        F.resizeRaids(H.body.w,H.body.h)
        F.refresh()
        advance(1)
        H.draw()
    end
    local function unused(surface)
        for kind,pool in pairs(surface.pool) do
            for i=(surface.used[kind] or 0)+1,#pool do
                assert(not pool[i]:visible(),"leftover "..kind.." on section "..H.section)
            end
        end
        for _,list in pairs(surface.scrolls or {}) do
            if list.viewport:visible() then unused(list) end
        end
    end
    local function quiet(where)
        redraw()
        assert(#owners==0,"a tooltip nobody hovered for: "..where)
        assert(H.raids:visible()==(H.section==1) and H.body.frame:visible()==(H.section~=1))
        unused(H.body) unused(H.shell)
    end
    H.go(1)
    click("Raid Browser")
    onlyBoss("Chillhowl")
    methods.IsMouseOver=function() return true end
    quiet("Raid Browser")
    for _,view in ipairs({"My Character","Demand","Set Priority","Raid Browser"}) do
        click(view)
        owners={}
        quiet(view)
        for i=2,7 do
            H.go(i)
            owners={}
            quiet(view.." -> section "..i)
            H.go(1)
            owners={}
        end
    end
    -- The item editor covers the browser rows.
    itemClick(279493,"LeftButton")
    owners={}
    quiet("item editor")
    click("Cancel")
    -- A hovered row still follows the wheel, and stops when the mouse leaves.
    local row
    for _,w in ipairs(frames) do
        if w.pic and w.slotBelow and w:visible() then row=w break end
    end
    assert(row and row.id)
    -- A browser row shows its tooltip over the icon and the name only.
    owners={}
    methods.IsMouseOver=function(f) return f==row end
    row.scripts.OnEnter(row)
    assert(#owners==0)
    methods.IsMouseOver=function(f) return f==row or f==row.title end
    row.scripts.OnUpdate(row)
    row.scripts.OnUpdate(row)
    assert(#owners==1 and owners[1]==row)
    methods.IsMouseOver=function(f) return f==row end
    row.scripts.OnUpdate(row)
    row.scripts.OnLeave(row)
    assert(#owners==1 and not row.scripts.OnUpdate)
    methods.IsMouseOver=function() return true end
    owners={}
    row.scripts.OnEnter(row)
    assert(owners[1]==row)
    -- A browser row puts its tooltip in one spot over the priority buttons.
    assert(anchor=="ANCHOR_NONE")
    owners={}
    row.parent.scripts.OnMouseWheel(row.parent,-1)
    assert(owners[1]==row)
    row.scripts.OnLeave(row)
    owners={}
    redraw()
    assert(#owners==0)
    -- Typing keeps the focused search box; boxes the new page lacks must not stay.
    methods.IsMouseOver=over
    H.go(4)
    click("By player")
    local fields=H.body.used.field
    local people=F.samples.people
    local saved={}
    for i,p in ipairs(people) do saved[i],p.jobs=p.jobs,{} end
    H.filter()
    assert(H.body.used.field<fields)
    unused(H.body)
    for i,p in ipairs(people) do p.jobs=saved[i] end
    H.go(1)
    GameTooltip.SetOwner=owner
    print("Hidden pages: no tooltips without hover, no leftover widgets between tabs OK")
end
testHiddenHover()

local function testHotkey()
    local H=F.hub
    local saved={IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown,InCombatLockdown}
    local bound,taken={},{}
    GetBindingAction=function(key) return taken[key] or "" end
    ClearOverrideBindings=function() bound={} end
    SetOverrideBindingClick=function(_,_,key,name) bound[key]=name end
    local held={}
    IsControlKeyDown=function() return held.ctrl end
    IsShiftKeyDown=function() return held.shift end
    IsAltKeyDown=function() return held.alt end
    RaidManagerForeverDB.hotkey=nil
    -- The default is taken only while the game leaves it free.
    F.applyHotkey()
    assert(bound["SHIFT-J"]=="RaidManagerForeverHotkey")
    local open=F.mainVisible()
    RaidManagerForeverHotkey.scripts.OnClick(RaidManagerForeverHotkey)
    assert(F.mainVisible()~=open)
    taken["SHIFT-J"]="TOGGLEGUILDTAB"
    F.applyHotkey()
    assert(not next(bound) and F.hotkey()==nil)
    taken["SHIFT-J"]=nil
    F.applyHotkey()
    if not F.mainVisible() then F.toggle() end
    H.go(7)
    local function catcher()
        for _,w in ipairs(frames) do if w.scripts.OnKeyDown and w.scripts.OnEvent and w:visible() then return w end end
    end
    local function press(key) local c=catcher() c.scripts.OnKeyDown(c,key) end
    click("Shift-J")
    held.shift=true
    press("LSHIFT")
    assert(catcher(),"a lone modifier is not a shortcut")
    press("K")
    assert(RaidManagerForeverDB.hotkey=="SHIFT-K" and bound["SHIFT-K"] and not bound["SHIFT-J"] and not catcher())
    -- A key the game uses is taken only after a confirmation.
    held.shift=nil taken.M="TOGGLEWORLDMAP"
    click("Shift-K")
    press("M")
    assert(RaidManagerForeverDB.hotkey=="SHIFT-K")
    click("Use it anyway")
    assert(RaidManagerForeverDB.hotkey=="M" and bound.M)
    -- "M" is part of many captions, so find the shortcut button by its whole label.
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnClick and w.label and w.label.value=="M" then w.scripts.OnClick(w,"LeftButton") break end
    end
    press("ESCAPE")
    assert(RaidManagerForeverDB.hotkey=="M" and not catcher())
    click("Clear")
    assert(RaidManagerForeverDB.hotkey==false and not next(bound))
    InCombatLockdown=function() return true end
    click("Not set")
    assert(not catcher())
    RaidManagerForeverDB.hotkey=nil
    IsControlKeyDown,IsShiftKeyDown,IsAltKeyDown,InCombatLockdown=unpack(saved,1,4)
    GetBindingAction,ClearOverrideBindings,SetOverrideBindingClick=nil,nil,nil
    H.go(1)
    print("Window shortcut: free default, capture, taken key confirmation, clear and combat OK")
end
testHotkey()
-- Escape hides the stand-in frame; what lies on top of the window goes first.
local function testEscape()
    local H=F.hub
    local win,escape=RaidManagerForeverWindow,RaidManagerForeverEscape
    local listed={}
    for _,name in ipairs(UISpecialFrames) do listed[name]=true end
    assert(listed.RaidManagerForeverEscape and not listed.RaidManagerForeverWindow)
    if not win:IsShown() then SlashCmdList.RAIDMANAGERFOREVER() end
    H.go(7)
    assert(win:IsShown() and escape:IsShown())
    H.modal(300,200,"Something")
    escape:Hide()
    assert(win:IsShown() and escape:IsShown() and not H.overlay.frame:IsShown())
    click("Noto Sans")
    assert(visible("Philosopher"))
    escape:Hide()
    assert(win:IsShown() and not visible("Philosopher"))
    -- A dialog closes the open font list too.
    click("Noto Sans")
    H.modal(300,200,"Something")
    assert(not visible("Philosopher"))
    H.close()
    escape:Hide()
    assert(not win:IsShown() and not escape:IsShown())
    SlashCmdList.RAIDMANAGERFOREVER()
    assert(win:IsShown() and escape:IsShown())
    -- Closed by its own button, the window leaves nothing for Escape to take.
    win:Hide()
    assert(not escape:IsShown())
    SlashCmdList.RAIDMANAGERFOREVER()
    H.go(1)
    print("Escape: dialog, then menu, then window OK")
end
testEscape()
-- Names take the class colour, and only a cut line shows its whole text.
local function testNamesAndTips()
    local H,ui=F.hub,F.ui
    F.guild.members["Color Probe"]={class="DRUID"}
    assert(H.classHex("Color Probe")==H.classColors.DRUID and H.classHex("Color Probe","MAGE")==H.classColors.MAGE)
    assert(H.nick("Nobody Known")==ui.color("Nobody Known",H.white))
    F.guild.members["Color Probe"]=nil
    local shown
    local set=GameTooltip.SetText
    GameTooltip.SetText=function(_,text) shown=text end
    local line={GetText=function() return "The whole line" end,IsTruncated=function() return false end}
    ui.fullTip({},line)
    assert(not shown)
    line.IsTruncated=function() return true end
    ui.fullTip({},line)
    assert(shown=="The whole line")
    GameTooltip.SetText=set
    print("Class colours and tooltips of cut lines OK")
end
testNamesAndTips()

-- Head of Onyxia: the faction's head, its quest reward and the pair they form.
local function testQuestHead()
    local horde,alliance,pendant,signet,talisman=18422,18423,18404,18403,18406
    local faction="Horde"
    local saved={UnitFactionGroup,F.me.wishlist,GameTooltip.line}
    UnitFactionGroup=function() return faction end
    F.me.wishlist={}
    local list=F.me.wishlist
    local function pair(reward,p)
        local head,wish=list[horde],list[reward]
        assert(head and wish and head.slot=="OTHER" and wish.slot==F.slot(reward)
            and head.p==p and wish.p==p and head.link==reward and wish.link==horde)
    end
    local function find(id)
        for _,w in ipairs(frames) do if w.id==id and w:visible() then return w end end
    end
    local function press(id,mouse)
        local w=assert(find(id),"item not found "..id)
        w.scripts.OnClick(w,mouse or "LeftButton")
    end
    local function said(text)
        for _,w in ipairs(frames) do
            local value=w.value or w.label and w.label.value
            if w:visible() and tostring(value):find(text,1,true) then return true end
        end
        return false
    end
    local function hover(w)
        GameTooltip.line=nil
        -- The mouse is on the icon: browser rows show a tooltip only there or on the name.
        local over=methods.IsMouseOver
        methods.IsMouseOver=function() return true end
        w.scripts.OnEnter(w)
        w.scripts.OnLeave(w)
        methods.IsMouseOver=over
        return GameTooltip.line
    end
    -- Rewards stay out of the catalog: its positions are the chat format.
    for _,id in ipairs(F.questRewards) do
        assert(not F.index[id] and F.wishable(id) and F.englishItems[id])
    end
    assert(F.index[horde] and F.index[alliance] and F.catalogRevision=="A")
    assert(F.slot(pendant)=="NECK" and F.slot(signet)=="FINGER" and F.slot(talisman)=="TRINKET")

    assert(F.head()==horde and F.hiddenItem(alliance) and not F.wishable(alliance))
    assert(not F.assign(alliance,"OTHER",1) and not F.assignPair(alliance,pendant,1))
    faction="Alliance"
    assert(F.head()==alliance and F.hiddenItem(horde))
    faction="Horde"
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) click("Raid Browser")
    local search
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnTextChanged and w~=F.hub.input then search=w end
    end
    search:SetText("Head of Onyxia")
    search:SetText(tostring(alliance))
    advance(1)
    assert(not find(alliance),"the other faction's head is never offered")
    search:SetText(tostring(horde))
    advance(1)

    -- A priority opens the choice of reward; nothing is written until one is picked.
    press(horde)
    click("P2|r     ")
    assert(not next(list) and said("Choose the reward you want for the head."))
    assert(said("Onyxia Tooth Pendant") or find(pendant))
    press(pendant)
    pair(pendant,2)
    advance(1)
    assert(hover(find(horde))=="Linked with: Onyxia Tooth Pendant")
    click("My Character") advance(1)
    assert(hover(find(pendant))=="Linked with: Head of Onyxia")
    assert(hover(find(horde))=="Linked with: Onyxia Tooth Pendant")

    -- Editing the reward edits the pair; another reward removes the old one.
    press(pendant,"RightButton")
    click("P2|r     ")
    press(signet)
    pair(signet,2)
    assert(not list[pendant])

    -- Priority and removal act on both halves, whichever is addressed.
    assert(F.assign(signet,"FINGER",3))
    pair(signet,3)
    assert(F.assign(horde,"OTHER",1))
    pair(signet,1)
    assert(F.assign(signet,"FINGER",nil) and not next(list))
    assert(F.assignPair(horde,talisman,1))
    assert(F.assign(horde,"OTHER",nil) and not next(list))

    -- Both places are taken: two ordinary replacements, then both halves at once.
    local necklace,other=18205,21108
    assert(F.assign(necklace,"NECK",1) and F.assign(other,"OTHER",1))
    local ok,conflicts,full=F.assignPair(horde,pendant,1)
    assert(not ok and conflicts[1]==necklace and full==pendant)
    ok,conflicts,full=F.assignPair(horde,pendant,1,{[necklace]=true})
    assert(not ok and conflicts[1]==other and full==horde)
    assert(list[necklace] and list[other] and not list[horde] and not list[pendant],"no half of a pair")
    F.hub.go(1) click("Raid Browser")
    search:SetText(tostring(horde)) advance(1)
    press(horde)
    click("P1|r     ")
    press(pendant)
    assert(said("Neck is full. Click an item to replace it."))
    press(necklace)
    assert(said("Other is full. Click an item to replace it.") and list[necklace] and not list[horde])
    press(other)
    pair(pendant,1)
    assert(not list[necklace] and not list[other])

    -- An ordinary replacement of one half takes the other with it.
    assert(not F.assign(necklace,"NECK",1))
    assert(F.assign(necklace,"NECK",1,pendant))
    assert(list[necklace] and not list[pendant] and not list[horde])
    F.assign(necklace,"NECK",nil)

    -- A half left alone by an older client is an ordinary wish.
    list[pendant]={slot="NECK",p=1,link=horde}
    assert(not F.partner(list,pendant))
    assert(F.assignPair(horde,signet,2) and not list[pendant])
    pair(signet,2)

    -- Demand: who wants the head, how much and for what; receipt and ownership.
    local guest="Cached Raider"
    F.db[guest]={equip={},updatedAt=GetServerTime(),class="MAGE",
        wishlist={[horde]={slot="OTHER",p=1,link=talisman},[talisman]={slot="TRINKET",p=1,link=horde}}}
    local rows=F.candidates(horde,true)
    assert(rows[1].name==guest and rows[1].reward==talisman and not rows[1].pair)
    F.showLoot("Selected item",{signet},signet) advance(1)
    click("Current raid") advance(1)
    assert(said("Onyxia Blood Talisman") and said("Dragonslayer's Signet") and said("REWARD"))
    F.recordLoot(F,guest,horde) advance(1)
    assert(F.candidates(horde,true)[1].pair=="head" and said("Head received"))
    F.db[guest].equip[13]=talisman
    F.refresh() advance(1)
    assert(F.candidates(horde,true)[1].pair=="owned" and said("Reward owned"))
    F.db[guest].equip[13]=nil
    F.acquired[guest]=nil
    F.acquired[F.name]={[signet]=true}
    assert(F.pairState(F,F.name,horde,signet)=="owned")
    F.acquired[F.name]=nil
    click("All cached players")

    -- Loot windows and the Need card.
    F.db[guest].wishlist={[horde]={slot="OTHER",p=1,link=talisman},[talisman]={slot="TRINKET",p=1,link=horde}}
    local state={name=F.name,db={[F.name]=F.me,[guest]=F.db[guest]},inspected={},acquired={},tierLoot={},
        roster={[F.name]={class="MAGE"},[guest]={class="MAGE"}},boss={name="Onyxia"},items={horde},awards={}}
    F.preview=state
    F.Loot.simulate(state)
    local boss=state.run.bosses[1]
    local drop=boss.drops[1]
    assert(drop.rows[guest].reward==talisman and drop.rows[F.name].reward==signet)
    F.Loot.start(boss)
    advance(1)
    assert(said("Wishlist   /   P2   /   Dragonslayer's Signet"))
    assert(not F.Loot.vote(boss,drop,1) and F.Loot.vote(boss,drop,2))
    F.Loot.open() advance(1)
    assert(hover(assert(find(talisman),"reward in the loot table"))=="Linked with: Head of Onyxia")
    RaidManagerForeverLootWindow:Hide()
    F.Loot.closeVote()
    F.preview=nil
    F.db[guest]=nil

    local csv,count=F.wishlistCSV(F.name,list)
    assert(count==2 and csv:find("18403,Dragonslayer's Signet,Onyxia's Lair,Head of Onyxia quest",1,true))
    -- The head is shared in chat by its catalog position; the reward cannot be.
    assert(#F.pack(F.me,true)>0)
    F.hub.close()
    UnitFactionGroup,F.me.wishlist,GameTooltip.line=saved[1],saved[2],saved[3]
    print("Quest head: faction, reward choice, replacement, pair edits, demand, loot and tooltips OK")
end
testQuestHead()

local function testWornWish()
    local me=F.me
    local saved={me.wishlist,me.equip,me.class,F.roster[F.name]}
    F.roster[F.name]=nil
    me.class="MAGE"
    local head
    for id in pairs(F.index) do
        if F.slot(id)=="HEAD" and not F.questHead[id] then head=math.min(head or id,id) end
    end
    if not F.mainVisible() then F.toggle() end
    F.hub.go(1) click("My Character")
    local function card()
        F.refresh() advance(1)
        for _,w in ipairs(frames) do
            if w.value=="Head" and w.parent.variant and w:visible() then return w.parent.variant end
        end
    end
    local token,piece=F.tierTokens[F.tierClasses.MAGE.family][1],F.tierClasses.MAGE[1][1]
    for p=1,3 do
        me.wishlist,me.equip={[head]={p=p,slot="HEAD"}},{[1]=head}
        assert(card()=="wishP"..p)
        me.equip={}
        assert(card()=="card")
        -- A worn set piece fulfils the wish for its token.
        me.wishlist,me.equip={[token]={p=p,slot="HEAD"}},{[1]=piece}
        assert(card()=="wishP"..p)
    end
    me.wishlist,me.equip,me.class,F.roster[F.name]=unpack(saved,1,4)
    F.refresh() advance(1)
    print("My Character: worn wishes tint the card by priority, tier tokens included OK")
end
testWornWish()
local function testWishTint()
    local saved={F.me.wishlist,F.db.Owner,F.db.Wanter}
    if not F.mainVisible() then F.toggle() end
    F.hub.go(1) click("Raid Browser") advance(1)
    local function rows()
        local found={}
        for _,w in ipairs(frames) do
            if w.levels and w.id and w:visible() then found[#found+1]=w end
        end
        return found
    end
    local id=rows()[1].id
    local function tint()
        F.refresh() advance(1)
        for _,row in ipairs(rows()) do if row.id==id then return row.variant end end
    end
    for p=1,3 do
        F.me.wishlist={[id]={slot=F.slot(id),p=p}}
        assert(tint()=="wishP"..p)
    end
    F.me.wishlist={}
    assert(tint()=="item")
    local first=id

    -- A drop takes the highest priority among those who still need it.
    local drop={id=first,rows={A={p=3},B={p=2},C={},D={p=1,auto=true}}}
    assert(F.Loot.need(drop)==2,"Auto Pass cannot use it")
    drop.rows.Owner={p=1}
    F.db.Owner={updatedAt=GetServerTime(),got={[F.owned.track(first)]=1},equip={},wishlist={}}
    assert(F.Loot.need(drop)==2,"an owner does not need it")
    drop.winner="Owner"
    assert(F.Loot.need(drop)==1,"giving the drop out keeps its colour")
    assert(F.Loot.need({id=first,rows={C={}}})==nil and F.Loot.need({id=first})==nil)
    F.me.wishlist,F.db.Owner,F.db.Wanter=unpack(saved,1,3)
    F.refresh() advance(1)
    print("Wish tint: Raid Browser rows by my priority, drops by the highest priority still needed OK")
end
testWishTint()
local function testPlayerTip()
    local H,tip=F.hub,GameTooltip
    local saved={GetNumGuildMembers,GetGuildRosterInfo,GetPlayerInfoByGUID,UnitFactionGroup,tip.AddLine,tip.SetText,tip.SetOwner,tip.unit}
    local lines,online={},false
    GetNumGuildMembers=function() return 1 end
    GetGuildRosterInfo=function() return "Aggre Sivve","Member",3,34,"Rogue","Duskwood","","",online,0,"ROGUE",0,0,false,false,0,"Player-1" end
    GetPlayerInfoByGUID=function() return "Rogue","ROGUE","Night Elf","NightElf",2,"Aggre Sivve" end
    UnitFactionGroup=function() return "Alliance","Alliance" end
    tip.AddLine=function(_,v) lines[#lines+1]=v end
    tip.SetText=function(_,v) lines[#lines+1]=v end
    tip.SetOwner=function() end
    tip.unit=nil
    H.playerTip(UIParent,"Aggre Sivve")
    local text=table.concat(lines,"|")
    assert(text:find("Aggre Sivve",1,true) and text:find("Level 34 Night Elf (Player)|Rogue|Alliance",1,true),text)
    assert(not text:find("Duskwood",1,true),"offline members have no current zone")
    online,lines=true,{}
    H.playerTip(UIParent,"Aggre Sivve")
    assert(lines[#lines]=="Duskwood")
    -- The right-click menu follows the roster: invite or request, whisper, copy.
    local menu,items,did={MenuUtil,GetDisplayedInviteType,C_PartyInfo},{},nil
    MenuUtil={CreateContextMenu=function(_,build)
        items={}
        build(nil,{CreateTitle=function(_,t) items.title=t end,
            CreateButton=function(_,t,fn) items[#items+1]=t items[t]=fn end})
    end}
    local invite="INVITE"
    GetDisplayedInviteType=function() return invite end
    C_PartyInfo={InviteUnit=function(n) did="invite "..n end,RequestInviteFromUnit=function(n) did="request "..n end}
    H.playerMenu(UIParent,"Aggre Sivve")
    assert(items.title=="Aggre Sivve" and table.concat(items,"|")=="Invite|Whisper|Copy Character Name")
    items.Invite()
    assert(did=="invite Aggre Sivve")
    invite="REQUEST_INVITE"
    H.playerMenu(UIParent,"Aggre Sivve")
    items["Request to Join Group"]()
    assert(did=="request Aggre Sivve")
    items["Copy Character Name"]()
    assert(H.dialog.scrolls.copyText.editor:GetText()=="Aggre Sivve")
    H.close()
    online=false
    H.playerMenu(UIParent,"Aggre Sivve")
    assert(#items==1 and items[1]=="Copy Character Name")
    online=true
    MenuUtil,GetDisplayedInviteType,C_PartyInfo=unpack(menu,1,3)
    -- Someone the game can see gets the client's own unit tooltip.
    H.playerTip(UIParent,F.name)
    assert(tip.unit=="player")
    GetNumGuildMembers,GetGuildRosterInfo,GetPlayerInfoByGUID,UnitFactionGroup,tip.AddLine,tip.SetText,tip.SetOwner,tip.unit=unpack(saved,1,8)
    print("player tooltip: roster lines and visible unit OK")
end
testPlayerTip()

-- "Back" is two things: the cloak slot here, the error log's return button above.
-- The slot stays English in Ukrainian too.
local function testBackSlot()
    local language=F.language
    local function exact(s)
        for _,w in ipairs(frames) do
            if w:visible() and w.value==s then return w end
        end
    end
    F.language="uk" F.relabel()
    F.showCharacter(F.name)
    assert(exact("Back") and not exact("Назад"))
    click(F.T("Raid Browser"))
    click(F.T("All slots"))
    click("Back")
    advance(1)
    -- The menu stays open: both the ticked entry and the closed button say "Back".
    assert(exact("Back") and not exact("Назад"))
    -- The button no longer says "All slots", so this is the menu entry: it clears and closes.
    click(F.T("All slots"))
    advance(1)
    F.language="en" F.relabel()
    F.showCharacter(F.name)
    assert(exact("Back") and not exact("slot_back"))
    assert(F.labels.BACK=="Back" and F.T("Back")=="Back")
    F.language=language F.relabel()
    F.showCharacter(F.name)
    F.hub.win:Hide()
    print("Back slot and return button: slot stays English, button translated OK")
end
testBackSlot()

local function testWishCount()
    local language=F.language
    F.language="uk"
    for n,word in pairs({[0]="побажань",[1]="побажання",[4]="побажання",[5]="побажань",[11]="побажань",
        [14]="побажань",[21]="побажання",[54]="побажання",[111]="побажань"}) do
        assert(F.wishCount(n)==n.." "..word,F.wishCount(n))
    end
    F.language="en" assert(F.wishCount(5)=="5 wishes")
    F.language=language
    print("Ukrainian wish counts OK")
end
testWishCount()

-- Raid Browser: P1-P3 on every row, type and slot filters, Shift links, Alt demand.
local function testBrowserControls()
    local saved={F.me.wishlist,IsShiftKeyDown,IsAltKeyDown,ChatFrameUtil.LinkItem,C_Item.GetItemInfo,
        C_Item.GetItemInfoInstant,UnitFactionGroup,DEFAULT_CHAT_FRAME.AddMessage,Item.CreateFromItemID}
    local shift,alt,linked,said_=false,false,{},{}
    IsShiftKeyDown=function() return shift end
    IsAltKeyDown=function() return alt end
    ChatFrameUtil.LinkItem=function(id,link) linked[#linked+1]={id,link} end
    DEFAULT_CHAT_FRAME.AddMessage=function(_,text) said_[#said_+1]=text end
    C_Item.GetItemInfo=function(id) return "Gear "..id,"[Gear "..id.."]",nil,nil,nil,nil,nil,nil,nil,123 end
    Item.CreateFromItemID=function() return {ContinueOnItemLoad=function() end} end
    UnitFactionGroup=function() return "Horde" end
    F.me.wishlist={}
    local list=F.me.wishlist
    local function said(text)
        for _,w in ipairs(frames) do
            if w:visible() and w.value and tostring(w.value):find(text,1,true) then return w end
        end
    end
    local function rows()
        local found={}
        for _,w in ipairs(frames) do if w.levels and w:visible() then found[#found+1]=w end end
        return found
    end
    local function row(id)
        for _,w in ipairs(rows()) do if w.id==id then return w end end
    end
    local function press(w,mouse) w.scripts.OnClick(w,mouse or "LeftButton") advance(1) end
    local function level(id,p) press(assert(row(id),"row not found "..id).levels[p]) end
    -- A widget by its exact caption; "nth" picks the menu entry behind a same-named button.
    local function named(text,nth)
        for _,w in ipairs(frames) do
            if w.scripts.OnClick and w:visible() and w.label and w.label.value==text then
                nth=(nth or 1)-1
                if nth==0 then return w end
            end
        end
    end
    local function widgetFor(id)
        for _,w in ipairs(frames) do
            if w.id==id and not w.levels and w.scripts.OnClick and w:visible() then return w end
        end
    end
    local function lastLink(id)
        local entry=assert(linked[#linked],"nothing linked")
        assert(entry[1]==id and entry[2]=="[Gear "..id.."]")
        linked={}
    end

    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) click("Raid Browser") advance(1)
    local search
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnTextChanged and w~=F.hub.input then search=w end
    end
    local gloves,other=279493,F.hints.HANDS[1]
    search:SetText(tostring(gloves)) advance(1)

    level(gloves,1)
    assert(list[gloves].p==1 and list[gloves].slot=="HANDS")
    assert(row(gloves).levels[1].variant=="prio1" and row(gloves).levels[2].variant=="plain")
    level(gloves,2)
    assert(list[gloves].p==2 and row(gloves).levels[2].variant=="prio2" and row(gloves).levels[1].variant=="plain")
    level(gloves,2)
    assert(not list[gloves] and row(gloves).levels[2].variant=="plain")

    -- A full place asks what to replace and changes nothing by itself.
    assert(F.assign(other,"HANDS",1))
    level(gloves,1)
    assert(list[other] and not list[gloves] and said("Click an item below to replace it."))
    shift=true press(assert(widgetFor(other)))
    lastLink(other)
    assert(list[other] and not list[gloves],"Shift links instead of replacing")
    shift=false press(assert(widgetFor(other)))
    assert(list[gloves].p==1 and not list[other])

    -- The quest head: every priority button opens the reward choice.
    local head,pendant=18422,18404
    search:SetText(tostring(head)) advance(1)
    for _,p in ipairs({2,1,1}) do
        local before=list[head] and list[head].p
        level(head,p)
        assert((list[head] and list[head].p)==before and said("Choose the reward you want for the head."))
        press(assert(widgetFor(pendant)))
        assert(list[head].p==p and list[pendant].p==p and list[head].link==pendant)
        assert(row(head).levels[p].variant=="prio"..p)
    end

    -- Shift links from the row and its buttons; nothing is edited or opened.
    search:SetText(tostring(gloves)) advance(1)
    shift=true
    press(row(gloves)) lastLink(gloves)
    level(gloves,3) lastLink(gloves)
    assert(list[gloves].p==1 and not F.lootVisible() and not said("Select a priority"))
    C_Item.GetItemInfo=function() end
    press(row(gloves))
    assert(#linked==0 and said_[#said_]:find("still loading",1,true))
    C_Item.GetItemInfo=function(id) return "Gear "..id,"[Gear "..id.."]",nil,nil,nil,nil,nil,nil,nil,123 end
    shift=false

    -- Alt opens demand for an item and for a boss.
    alt=true
    press(row(gloves))
    assert(F.lootVisible() and said("Search results"))
    click("Raid Browser")
    search.scripts.OnEscapePressed(search) advance(1)
    local boss=F.raids[1].bosses[2]
    click(boss.name) advance(1)
    assert(F.lootVisible() and said(boss.name))
    alt=false

    -- My Character, Demand and Set Priority.
    click("My Character") advance(1)
    local wish=assert(widgetFor(gloves))
    press(wish)
    assert(not F.lootVisible() and #linked==0)
    shift=true press(wish) lastLink(gloves) assert(not F.lootVisible())
    shift,alt=false,true press(wish)
    assert(F.lootVisible())
    alt=false
    local entry
    for _,w in ipairs(frames) do
        if w.id==gloves and w.title and w.scripts.OnClick and w:visible() then entry=w end
    end
    shift=true press(assert(entry)) lastLink(gloves)
    local targetLink
    for _,w in ipairs(frames) do
        if w.variant=="chromeless" and w:visible() and w.relative==-26 then targetLink=w end
    end
    press(assert(targetLink)) lastLink(gloves)
    shift=false
    click("Set Priority") advance(1)
    local cell
    for _,w in ipairs(frames) do
        if w.id and w.tex and w.label and w.scripts.OnClick and w:visible() and w.parent.cells then cell=w break end
    end
    shift=true press(assert(cell,"tier cell")) lastLink(cell.id) shift=false
    print("Raid Browser priorities, quest head, chat links and Alt demand OK")

    -- Filters read the client's item data.
    click("Raid Browser") advance(1)
    local raid,target
    for _,r in ipairs(F.raids) do
        for _,b in ipairs(r.bosses) do
            if not target and #b.items>=8 then raid,target=r,b end
        end
    end
    press(named(F.raids[1].name.." ("..F.raids[1].size..")") or assert(named(raid.name.." ("..raid.size..")")))
    press(assert(named(raid.name.." ("..raid.size..")",2) or named(raid.name.." ("..raid.size..")")))
    onlyBoss(target.name) advance(1)
    local ids={}
    for _,id in ipairs(target.items) do if not F.hiddenItem(id) then ids[#ids+1]=id end end
    local cloth,plate,cloak,ring,sword,late=ids[1],ids[2],ids[3],ids[4],ids[5],ids[6]
    local data={[cloth]={"INVTYPE_ROBE",4,1},[plate]={"INVTYPE_HEAD",4,4},[cloak]={"INVTYPE_CLOAK",4,1},
        [ring]={"INVTYPE_FINGER",4,0},[sword]={"INVTYPE_WEAPON",2,7}}
    local loaded=false
    C_Item.GetItemInfoInstant=function(id)
        if id==late and not loaded then return end
        local d=data[id] or id==late and {"INVTYPE_CHEST",4,1} or {"INVTYPE_WAIST",4,2}
        return id,nil,nil,d[1],nil,d[2],d[3]
    end
    local loads={}
    Item.CreateFromItemID=function(_,id)
        return {ContinueOnItemLoad=function(_,cb) loads[id]=cb end}
    end
    local function shown()
        local set,n={},0
        for _,w in ipairs(rows()) do set[w.id]=true n=n+1 end
        return set,n
    end
    local typeButton,slotButton=assert(named("All types")),assert(named("All slots"))
    -- The shared stub calls every widget 1360 wide; the captions need their real width.
    for _,b in ipairs({typeButton,slotButton}) do b.label.GetWidth=function(self) return self.width end end
    local function caption(b) return b.label.value end
    -- A menu entry: the closed buttons may read the same, so they are left out.
    local function entry(value)
        for _,w in ipairs(frames) do
            if w~=typeButton and w~=slotButton and w.label and w.scripts.OnClick
                and w:visible() and w.label.value==value then return w end
        end
    end
    local function menuOf(b) return b==typeButton and "Cloth" or "Head" end
    local function open(b)
        if not entry(menuOf(b)) then press(b) end
        assert(entry(menuOf(b)),"the menu is open")
    end
    -- Ticks or unticks entries; the menu stays open between them.
    local function pick(b,...)
        open(b)
        for _,value in ipairs({...}) do
            press(assert(entry(value),"filter entry "..value))
            assert(entry(value),"picking keeps the menu open")
        end
    end
    local function all(b)
        open(b)
        local menu=entry(menuOf(b)).parent
        local text=b==typeButton and "All types" or "All slots"
        for _,w in ipairs(frames) do
            if w.parent==menu and w.label and w.label.value==text then press(w) break end
        end
        assert(not entry(menuOf(b)),"All closes the menu")
        assert(caption(b)==text)
    end
    local function only(...)
        local set,n=shown()
        assert(n==select("#",...),"rows shown: "..n)
        for _,id in ipairs({...}) do assert(set[id],"missing row "..id) end
    end
    -- A row names the type beside its slot; cloaks and jewellery have none.
    local function row(id)
        for _,w in ipairs(rows()) do if w.id==id then return w end end
    end
    local function slotText(id) return (row(id).slot.value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
    local function named_as(id,want) assert(slotText(id):find("^"..want.."   ilvl %d+$"),slotText(id)) end
    local function slotOnly(id) assert(not slotText(id):find("·",1,true),slotText(id)) end
    F.refresh() advance(1)
    local wishes=F.me.wishlist
    F.me.wishlist={}
    F.refresh() advance(1)
    named_as(cloth,"Chest · Cloth")
    named_as(plate,"Head · Plate")
    named_as(sword,"One%-hand · Sword")
    slotOnly(cloak) slotOnly(ring)
    for _,case in ipairs({{"INVTYPE_2HWEAPON",2,8,"Two%-hand · Sword"},{"INVTYPE_WEAPONMAINHAND",2,15,"Main hand · Dagger"},
        {"INVTYPE_WEAPON",2,0,"One%-hand · Axe"},{"INVTYPE_RANGEDRIGHT",2,19,"Ranged · Wand"},{"INVTYPE_RANGED",2,2,"Ranged · Bow"},
        {"INVTYPE_RANGEDRIGHT",2,3,"Ranged · Gun"},{"INVTYPE_RELIC",4,9,"Ranged · Totem"},{"INVTYPE_RELIC",4,8,"Ranged · Idol"},
        {"INVTYPE_RELIC",4,7,"Ranged · Libram"},{"INVTYPE_SHIELD",4,6,"Off hand · Shield"}}) do
        data[sword]=case
        F.refresh() advance(1)
        named_as(sword,case[4])
    end
    for _,case in ipairs({{"INVTYPE_HOLDABLE",4,0},{"INVTYPE_TRINKET",4,0},{"INVTYPE_NECK",4,0}}) do
        data[sword]=case
        F.refresh() advance(1)
        slotOnly(sword)
    end
    data[sword]={"INVTYPE_WEAPON",2,7}
    F.me.wishlist=wishes
    F.refresh() advance(1)

    pick(typeButton,"Cloth")
    assert(caption(typeButton)=="Cloth" and entry("Cloth").variant=="on" and entry("Plate").variant=="plain")
    only(cloth) -- cloaks, rings and weapons have no armour type
    assert(said("Loading..."))
    loaded=true
    assert(loads[late],"missing item data is requested")
    loads[late]() advance(1)
    only(cloth,late)
    -- Two types at once.
    pick(typeButton,"Plate")
    only(cloth,late,plate)
    assert(caption(typeButton)=="Cloth, Plate" and entry("Cloth").variant=="on" and entry("Plate").variant=="on")
    pick(typeButton,"Cloth")
    only(plate)
    assert(caption(typeButton)=="Plate" and entry("Cloth").variant=="plain")
    -- Unticking the last one is the same as "All".
    pick(typeButton,"Plate")
    assert(caption(typeButton)=="All types" and select(2,shown())>=6)
    -- Two slots at once, and both filters together.
    pick(slotButton,"Head","Back")
    only(plate,cloak)
    assert(caption(slotButton)=="Head, Back")
    pick(typeButton,"Cloth","Plate")
    only(plate)
    all(typeButton)
    only(plate,cloak)
    pick(slotButton,"Rings","Main hand","Off hand")
    local set=shown()
    assert(set[plate] and set[cloak] and set[ring] and set[sword])
    -- What does not fit the button is counted; the menu order does not follow clicks.
    assert(caption(slotButton):find("^Head.* %+%d$"),caption(slotButton))
    all(slotButton)
    pick(slotButton,"Legs","Head")
    pick(typeButton,"Cloth")
    assert(select(2,shown())==0 and said("No items match these filters."))
    press(assert(named("Reset filters")))
    assert(caption(typeButton)=="All types" and caption(slotButton)=="All slots" and not named("Reset filters"))
    assert(select(2,shown())>=6,"the whole boss list is back")
    -- Filters survive a boss change and apply to search.
    pick(typeButton,"Plate","Cloth")
    onlyBoss((raid.bosses[1]==target and raid.bosses[2] or raid.bosses[1]).name) advance(1)
    assert(caption(typeButton)=="Cloth, Plate" and not entry("Cloth"),"a boss click closes the menu")
    search:SetText(tostring(plate)) advance(1)
    only(plate)
    search:SetText(tostring(cloak)) advance(1)
    assert(select(2,shown())==0 and said("No items match these filters.") and named("Reset filters"))
    search:SetText("[.*") advance(1)
    assert(said("No matching loot") and not named("Reset filters"))
    search.scripts.OnEscapePressed(search) advance(1)
    all(typeButton)

    -- At the minimum width nothing in a row or in the filter line overlaps.
    local long="+22 Sta  +23 Int  +18 Spi  +98 Spell Dmg  +98 Healing  +1 Crit  +5 Spell Penetration"
    local first=rows()[1].id
    local info=F.englishItems[first]
    local oldStats=info[3]
    info[3]=long
    local function plain(line) return (line.value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
    -- Every stat is written, broken only between two of them.
    local function allStats(r)
        local value=plain(r.source)
        assert((value:gsub("\n","  "))==long,value)
        for one in (value.."\n"):gmatch("(.-)\n") do assert(#one*5<=r.source.width,one) end
        return select(2,value:gsub("\n",""))+1
    end
    for _,width in ipairs({552,700,F.hub.body.w}) do
        F.resizeRaids(width,426) advance(1)
        local r=assert(row(first))
        local bar=r.levels[1].parent
        local lines=allStats(r)
        -- Stats keep their colour, on one line or several.
        for _,other in ipairs(rows()) do assert(other.source.value:find("^|c"),other.source.value) end
        local tall=r.height>40
        assert(tall==(width==552),"the row grows only when two lines are not enough")
        assert(lines>=(tall and 3 or width==700 and 2 or 1))
        assert(bar.width==112 and bar.relativeTo+bar.width<=r.width)
        -- Square buttons with the same small margin above and below as between them.
        assert(bar.height==36 and r.levels[1].height==36 and r.levels[1].width==36)
        assert(r.pic.height==30 and r.pic.relative==-math.floor((r.height-30)/2))
        assert(bar.relative==-math.floor((r.height-36)/2))
        assert(r.title.relativeTo+r.title.width<=bar.relativeTo)
        assert(r.source.relativeTo+r.source.width<=bar.relativeTo)
        assert(r.slot.relativeTo+r.slot.width<=bar.relativeTo)
        assert(-r.source.relative+r.source.height<=r.height,"the stats stay inside the row")
        assert(-r.title.relative+r.title.height<=-(tall and r.slot or r.source).relative+1,"title over the line below")
        -- Narrow rows put the type and the item level on two lines.
        local two=r.slotBelow.value~=""
        assert(two==(width==700),"two lines only when narrow")
        if two then assert(not r.slot.value:find("ilvl") and r.slotBelow.value:find("ilvl")) end
        if tall then
            -- A grown row moves them under the name, above the stats.
            assert(r.slot.value:find("ilvl") and -r.slot.relative+r.slot.height<=-r.source.relative)
        else
            assert(r.source.relativeTo+r.source.width<=r.slot.relativeTo+.5)
            assert(r.title.relativeTo+r.title.width<=r.slot.relativeTo+.5)
        end
        for p=1,2 do
            assert(r.levels[p].relativeTo+r.levels[p].width<=r.levels[p+1].relativeTo)
        end
        -- One height for the list, and every row stays above the page buttons.
        for _,other in ipairs(rows()) do
            assert(other.height==r.height and -other.relative+other.height<=r.parent.height-28+2)
        end
        local types,slots=named("All types"),named("All slots")
        assert(types.relativeTo+types.width<=slots.relativeTo)
    end
    info[3]=oldStats
    F.resizeRaids(F.hub.body.w,F.hub.body.h)

    F.hub.close()
    F.me.wishlist,IsShiftKeyDown,IsAltKeyDown,ChatFrameUtil.LinkItem,C_Item.GetItemInfo,
        C_Item.GetItemInfoInstant,UnitFactionGroup,DEFAULT_CHAT_FRAME.AddMessage,Item.CreateFromItemID=
        saved[1],saved[2],saved[3],saved[4],saved[5],saved[6],saved[7],saved[8],saved[9]
    print("Raid Browser type and slot filters and minimum width OK")
end
testBrowserControls()

-- Raid Browser bosses are switches: several at once, All, Clear, one merged loot list.
local function testBossSwitches()
    local saved={F.me.wishlist,IsAltKeyDown,C_Item.GetItemInfo,C_Item.GetItemInfoInstant}
    local alt=false
    IsAltKeyDown=function() return alt end
    C_Item.GetItemInfo=function(id) return "Gear "..id,"[Gear "..id.."]",nil,nil,nil,nil,nil,nil,nil,123 end
    F.me.wishlist={}
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) click("Raid Browser") advance(1)
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
    local function press(w) assert(w).scripts.OnClick(w,"LeftButton") advance(1) end
    local function named(text)
        for _,w in ipairs(frames) do
            if w.scripts.OnClick and w:visible() and w.label and w.label.value==text then return w end
        end
    end
    local function said(text)
        for _,w in ipairs(frames) do
            if w:visible() and w.value and tostring(w.value):find(text,1,true) then return w end
        end
    end
    local function navRow(boss)
        for _,w in ipairs(frames) do if w.entry==boss and w:visible() then return w end end
    end
    local function on(boss)
        local row=assert(navRow(boss),boss.name)
        -- The lit button alone tells a chosen boss.
        assert(row.variant=="on" or row.variant=="rowAlt")
        return row.variant=="on"
    end
    local function rows()
        local found={}
        for _,w in ipairs(frames) do if w.levels and w:visible() then found[#found+1]=w end end
        return found
    end
    local area
    -- The whole list from top to bottom: item IDs, and boss names of the header rows.
    local function listed()
        area=rows()[1] and rows()[1].parent
        if not area then return {} end
        local out,seen={},{}
        for _=1,15 do area.scripts.OnMouseWheel(area,1) end
        for _=1,15 do
            for _,w in ipairs(rows()) do
                if not seen[w.entry] then
                    seen[w.entry]=true
                    local head=type(w.entry)=="table"
                    assert(w.boss:visible()==head and w.pic:visible()==not head and (w.id==nil)==head)
                    out[#out+1]=head and w.entry.boss.name or w.entry
                end
            end
            area.scripts.OnMouseWheel(area,-1)
        end
        for _=1,15 do area.scripts.OnMouseWheel(area,1) end
        return out
    end
    local function same(want)
        local got=listed()
        assert(#got==#want,#got.." rows, not "..#want)
        for i,v in ipairs(want) do assert(got[i]==v,"row "..i..": "..tostring(got[i])) end
    end
    local function openRaid(raid)
        for _,r in ipairs(F.raids) do
            local b=named(r.name.." ("..r.size..")")
            if b then press(b) break end
        end
        local last
        for _,w in ipairs(frames) do
            if w.scripts.OnClick and w:visible() and w.label and w.label.value==raid.name.." ("..raid.size..")" then last=w end
        end
        press(last)
    end
    local function heading(name)
        for _,w in ipairs(frames) do
            if w:visible() and w.value==name and w.relative==-31 then return true end
        end
    end
    local barrow,hyjal,onyxia=F.raids[1],F.raids[2],F.raids[3]
    openRaid(barrow)
    local one,two,three=barrow.bosses[1],barrow.bosses[2],barrow.bosses[3]
    press(named("Clear"))
    for _,boss in ipairs(barrow.bosses) do assert(not on(boss)) end
    assert(#rows()==0 and said("Pick one or more bosses") and not said("0 drops") and not named("Reset filters"))
    assert(not named("Clear").enabled and not named("View boss demand").enabled)

    -- Two bosses, ticked in the wrong order: the list still follows the boss list.
    press(navRow(two))
    assert(on(two) and not on(one) and heading(two.name) and named("View boss demand").enabled)
    same(two.items)
    press(navRow(one))
    assert(on(one) and on(two) and not on(three))
    local want={}
    for _,id in ipairs(one.items) do want[#want+1]=id end
    want[#want+1]=two.name
    for _,id in ipairs(two.items) do want[#want+1]=id end
    same(want)
    assert(said(#one.items+#two.items.." drops") and heading(one.name))
    -- The heading follows the boss at the top of the list, and a new choice scrolls up.
    for _=1,20 do area.scripts.OnMouseWheel(area,-1) end
    assert(heading(two.name) and rows()[1].entry~=one.items[1])
    press(navRow(three))
    assert(heading(one.name) and rows()[1].entry==one.items[1])
    press(navRow(three))

    -- Type and slot filters work on the merged list; a boss with nothing left has no row.
    local cloth,ring=one.items[2],two.items[3]
    C_Item.GetItemInfoInstant=function(id)
        if id==cloth then return id,nil,nil,"INVTYPE_ROBE",nil,4,1 end
        if id==ring then return id,nil,nil,"INVTYPE_FINGER",nil,4,0 end
        return id,nil,nil,"INVTYPE_LEGS",nil,4,4
    end
    press(named("All slots")) press(named("Chest")) press(named("Rings"))
    same({cloth,two.name,ring})
    press(named("All types")) press(named("Cloth"))
    same({cloth})
    press(navRow(one))
    assert(#rows()==0 and said("No items match these filters.") and heading(two.name))
    press(named("Reset filters"))
    same(two.items)
    press(navRow(one))

    -- Demand for several bosses lists what they drop together; one boss works as before.
    press(named("View bosses demand"))
    assert(F.lootVisible() and said("Selected bosses") and said("[Gear "..one.items[1].."]"))
    click("Raid Browser") advance(1)
    assert(on(one) and on(two),"the choice outlives another tab")
    alt=true press(navRow(three)) alt=false
    assert(F.lootVisible() and said(three.name) and not said("Selected bosses"))
    click("Raid Browser") advance(1)
    assert(on(three) and not on(one) and not on(two),"Alt goes to that boss alone")

    -- All ticks everything, Trash included; each raid keeps its own choice.
    press(named("All"))
    for _,boss in ipairs(barrow.bosses) do assert(on(boss)) end
    assert(named("All").variant=="on" and barrow.bosses[#barrow.bosses].group)
    press(navRow(two))
    assert(not on(two) and named("All").variant~="on")
    openRaid(onyxia)
    assert(on(onyxia.bosses[1]),"a raid opens on its first boss")
    openRaid(hyjal)
    local shared,holders=266436,{}
    for _,boss in ipairs(hyjal.bosses) do
        for _,id in ipairs(boss.items) do if id==shared then holders[#holders+1]=boss end end
    end
    assert(#holders==3)
    press(named("Clear"))
    for _,boss in ipairs(holders) do press(navRow(boss)) end
    -- A shared item is listed once, under the first boss, and names the others.
    local times,ids=0,listed()
    for _,id in ipairs(ids) do if id==shared then times=times+1 end end
    assert(times==1)
    for _=1,40 do
        local row
        for _,w in ipairs(rows()) do if w.id==shared then row=w end end
        if row then
            local text=row.source.value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("%s+"," ")
            assert(text:find("Also: "..holders[2].name..", "..holders[3].name,1,true),text)
            times=0 break
        end
        area.scripts.OnMouseWheel(area,-1)
    end
    assert(times==0)
    -- On a narrow page everything still stands inside its row.
    F.resizeRaids(552,426) advance(1)
    for _,w in ipairs(rows()) do
        if w.id then assert(-w.source.relative+w.source.height<=w.height)
        else assert(-w.boss.relative+18<=w.height) end
    end
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
    openRaid(barrow)
    assert(on(one) and not on(two) and on(three),"the choice of the first raid is kept")

    -- A search hides the ticks; a boss clicked there is shown alone.
    local search
    for _,w in ipairs(frames) do
        if w:visible() and w.scripts.OnTextChanged and w~=F.hub.input then search=w end
    end
    search:SetText(tostring(shared)) advance(1)
    assert(not on(one) and not said("Also:") and named("View results demand"))
    press(navRow(two))
    assert(search:GetText()=="" and on(two) and not on(one) and not on(three))
    same(two.items)
    F.hub.close()
    F.me.wishlist,IsAltKeyDown,C_Item.GetItemInfo,C_Item.GetItemInfoInstant=saved[1],saved[2],saved[3],saved[4]
    print("Raid Browser boss switches: several, All, Clear, filters, shared items and demand OK")
end
testBossSwitches()
-- The history of the window: back and forward, what a place brings back, what is no step.
local function testNavigation()
    local H,N=F.hub,F.nav
    local saved={F.me.wishlist,F.db,RaidManagerForeverDB.mouseNav}
    local first,second=F.raids[1],F.raids[2]
    F.me.wishlist={}
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    local function on(way) return N.buttons[way].enabled end
    local function at(title)
        local shown
        for _,w in ipairs(frames) do
            if w:visible() and w.variant=="subtabActive" and w.label then shown=w.label.value end
        end
        assert(H.section==1 and shown==title,tostring(shown).." instead of "..title)
    end
    local function subtab(name) click(name) advance(1) end
    H.go(9) H.go(1) subtab("Raid Browser")

    -- Another character, the demand for an item, and back to that character.
    F.db=setmetatable({["Nav Friend"]={class="MAGE",updatedAt=now,equip={},wishlist={}}},{__index=saved[2]})
    F.showCharacter("Nav Friend")
    local id=first.bosses[1].items[1]
    F.showLoot("Selected item",{id},id)
    at("Demand")
    assert(on(-1) and not on(1))
    N.go(-1)
    at("Gear Check")
    assert(F.raidPlace.title()=="Nav Friend" and on(1))
    N.go(1) at("Demand")
    local asked=F.raidPlace.id()
    -- A second demand does not lose the first one.
    N.go(-1)
    local other=first.bosses[2].items[1]
    F.showLoot("Selected item",{id},id)
    F.showLoot("Selected item",{other},other)
    assert(F.raidPlace.id()~=asked and not on(1))
    N.go(-1)
    assert(F.raidPlace.save().page.focus==id)
    N.go(-1)
    assert(F.raidPlace.title()=="Nav Friend")
    -- A player whose data is gone is passed over.
    F.showLoot("Selected item",{id},id)
    F.db=saved[2]
    N.go(-1) at("Raid Browser")

    -- Raid, bosses, search and scrolling return; choosing them was no step.
    local before=F.raidPlace.id()
    local page=F.raidPlace.save().page
    page.raid,page.picks,page.text,page.items=second,{[second.bosses[1]]=true,[second.bosses[2]]=true},"",3
    F.raidPlace.load({tab=1,page=page})
    assert(F.raidPlace.id()==before)
    H.go(6)
    F.raidPlace.load({tab=1,page={raid=first,picks={},text="zzz",nav=0,items=0}})
    H.go(6)
    N.go(-1) N.go(-1)
    page=F.raidPlace.save().page
    assert(page.raid==first and page.text=="zzz")
    F.raidPlace.load({tab=1,page={raid=second,picks={[second.bosses[1]]=true,[second.bosses[2]]=true},text="",nav=0,items=3}})
    H.go(3) N.go(-1)
    page=F.raidPlace.save().page
    assert(page.raid==second and page.picks[second.bosses[2]] and page.text=="" and page.items==3,page.items)
    -- The same page again is no step, and a new one drops the way forward.
    assert(on(1)) H.go(1) assert(on(1)) H.go(7) assert(not on(1))
    -- A hidden tab is passed over.
    H.go(5) H.go(9)
    local hidden=F.guild.settings.hiddenTabs
    F.guild.settings.hiddenTabs={BANK=true}
    N.go(-1) assert(H.section==7)
    F.guild.settings.hiddenTabs=hidden
    N.go(1) assert(H.section==5)

    -- An open dialog holds the page.
    H.modal(300,200,"Form")
    N.go(-1) assert(H.section==5 and H.overlay.frame:IsShown())
    H.close()
    -- The guide leaves nothing behind.
    local back=on(-1)
    N.quietly(function() H.go(3) end) H.go(5)
    assert(on(-1)==back)

    -- The side buttons of the mouse: over the window only, and only while switched on.
    H.go(9)
    local win=RaidManagerForeverWindow
    event("GLOBAL_MOUSE_DOWN","Button4") assert(H.section==9)
    win.IsMouseOver=function() return true end
    event("GLOBAL_MOUSE_DOWN","LeftButton") assert(H.section==9)
    event("GLOBAL_MOUSE_DOWN","Button4") assert(H.section~=9)
    event("GLOBAL_MOUSE_DOWN","Button5") assert(H.section==9)
    local above=widget()
    GetMouseFoci=function() return {above} end
    event("GLOBAL_MOUSE_DOWN","Button4") assert(H.section==9)
    above.parent=win
    RaidManagerForeverDB.mouseNav=false
    event("GLOBAL_MOUSE_DOWN","Button4") assert(H.section==9)
    RaidManagerForeverDB.mouseNav=nil
    event("GLOBAL_MOUSE_DOWN","Button4") assert(H.section~=9)
    win.IsMouseOver,GetMouseFoci=nil,nil

    -- No more than fifty steps are kept.
    for i=1,60 do H.go(i%2==0 and 9 or 7) end
    local n=0
    while on(-1) do N.go(-1) n=n+1 end
    assert(n==49,n)
    F.me.wishlist,F.db,RaidManagerForeverDB.mouseNav=unpack(saved,1,3)
    H.go(1) subtab("Raid Browser")
    print("history: back, forward, what returns, what is skipped, dialogs, guide, mouse buttons OK")
end
testNavigation()
-- A list shared in chat opens in Gear Check, whoever the player is; My Character is one's own.
local function testSharedList()
    local H,N,G=F.hub,F.nav,F.guild
    local saved={F.me.wishlist,F.db,G.members,G.personShown,G.db}
    G.db={WISHLIST={["Hidden Mate"]={equip={},updatedAt=1}},PROFS={},ROSTERS={},EVENTS={}}
    local pug,hidden="Pug Stranger","Hidden Mate"
    local wish=F.hints.LEGS[1]
    local clock=GetServerTime()
    F.me.wishlist={[F.hints.HEAD[1]]={slot="HEAD",p=1}}
    F.db=setmetatable({},{__index=saved[2]})
    G.members=setmetatable({[hidden]={rank=2,class="PRIEST"}},{__index=saved[3]})
    G.personShown=function(name) return name~=hidden end
    if not F.mainVisible() then F.toggle(true) end
    local function at() return F.raidPlace.id() end
    local function shares(name,head,seconds)
        local gear={} for i=1,19 do gear[i]=0 end
        gear[1]=head
        local record={class="WARRIOR",updatedAt=clock+seconds,tier="000000",equip=gear,wishlist={[wish]={slot="LEGS",p=1}}}
        local _,link=filter(nil,"CHAT_MSG_RAID","!FWL:"..F.pack(record,true),name)
        return function() linkHandler(nil,link:match("|H(.-)|h")) advance(1) end
    end
    local function export()
        click("Export Wish List") advance(1)
        local csv
        for _,w in ipairs(frames) do if w.csv and w:visible() then csv=w.csv end end
        H.close()
        return csv
    end
    local function listed(name)
        for _,found in ipairs(F.gear.search("")) do if found==name then return true end end
        return false
    end

    -- Not in the guild: hearing the list opens nothing, the click does.
    H.go(9) H.go(1) click("My Character") advance(1)
    local own=F.pack(F.me,true)
    local openPug=shares(pug,101,10)
    assert(at()=="1:2" and not listed(pug))
    openPug()
    assert(at()=="1:5:"..pug and F.raidPlace.title()==pug and listed(pug))
    local gear=F.gear.record(pug)
    assert(gear.source=="chat" and gear.equip[1]==101 and gear.at==clock+10)
    local csv=export()
    assert(csv:find(pug,1,true) and csv:find(","..wish..",",1,true),"the export is of the player on screen")
    -- The search of the list never hides the player who was asked for.
    F.raidPlace.load({tab=5,page={query="zzz",selected=nil,members=0}})
    openPug()
    assert(at()=="1:5:"..pug and F.raidPlace.save().page.query=="")
    -- A member of a team that is not shown joins the list too, and back returns to the first.
    local openHidden=shares(hidden,102,10)
    assert(not listed(hidden))
    openHidden()
    assert(at()=="1:5:"..hidden and listed(hidden) and listed(pug))
    N.go(-1) assert(at()=="1:5:"..pug)
    -- Then the empty search from above, and the page where it all began.
    N.go(-1) assert(at()=="1:5:nil")
    N.go(-1) assert(at()=="1:2","back to my own page: "..at())
    csv=export()
    assert(csv:find(F.name,1,true) and not csv:find(pug,1,true))
    -- One's own link and one's own row in Demand stay on My Character; a forged list changes nothing.
    H.go(9)
    shares(F.name,103,20)()
    assert(at()=="1:2" and F.pack(F.me,true)==own and F.db[F.name]==F.me)
    F.showCharacter(pug) assert(at()=="1:5:"..pug)
    F.showCharacter(F.name) assert(at()=="1:2")
    -- The right button edits only one's own wishes.
    F.showCharacter(pug) advance(1)
    local icon
    for _,w in ipairs(frames) do if w.id==wish and w.wishes==F.db[pug].wishlist and w:visible() then icon=w end end
    icon.scripts.OnClick(icon,"RightButton")
    assert(not F.raidPlace.blocked(),"no editor for another player's wish")
    -- A newer list from the guild wins over the one in chat, and the other way round.
    G.db.WISHLIST[pug]={equip={[1]=104},updatedAt=clock+30}
    assert(F.gear.record(pug).equip[1]==104)
    G.db.WISHLIST[pug].updatedAt=clock+5
    assert(F.gear.record(pug).equip[1]==101)
    G.db.WISHLIST[pug]=nil
    -- Without any guild it is the same; when the data is gone, so is the player.
    G.members={}
    F.showCharacter(pug) advance(1)
    assert(at()=="1:5:"..pug and #F.gear.search("")>=1 and F.gear.search("pug")[1]==pug)
    H.go(9)
    F.db[pug]=nil
    assert(not listed(pug) and F.gear.gone(pug))
    N.go(-1)
    assert(at()~="1:5:"..pug)
    H.close()
    F.me.wishlist,F.db,G.members,G.personShown,G.db=saved[1],saved[2],saved[3],saved[4],saved[5]
    F.refresh() advance(1)
    print("shared wishlist: Gear Check for strangers and hidden teams, own page untouched, back and export OK")
end
testSharedList()
-- The role by the talents: the points of the three trees, as the game's talent window counts them.
local function testTalents()
    local H,R,G=F.hub,F.spec,F.guild
    local me,db=F.me,RaidManagerForeverDB
    local saved={me.main,me.off,me.class,db.roleSet,H.main,H.off,H.unsure,C_Traits,C_SpecializationInfo,G.profile,UnitLevel}
    local lines={PALADIN={594,267,184},DRUID={574,134,573},PRIEST={613,56,78},MAGE={237,8,6}}
    local points,sent={{0,0,0},{0,0,0}},0
    C_SpecializationInfo={GetCombatConfigIDForSpecGroup=function(n) return points[n] and 100+n end}
    C_Traits={GetConfigInfo=function() return {treeIDs={1}} end,
        GetGroupDisplayInfoByTreeID=function()
            local out={} for i,l in ipairs(lines[me.class]) do out[i]={groupID=i,skillLineID=l} end return out
        end,
        GetGroupCurrencyInfo=function(config,ids)
            local out={} for i=#ids,1,-1 do out[#out+1]={traitNodeGroupID=ids[i],currencyInfos={{spent=points[config-100][i]}}} end return out
        end}
    G.profile=function() sent=sent+1 end
    UnitLevel=function() return 60 end
    local function fresh(class,main,a,b,c)
        me.class,me.main,me.off,db.roleSet,sent=class,main,nil,nil,0
        points[1]={a,b,c}
        R.apply()
        return me.main
    end
    assert(fresh("PALADIN",nil,0,11,40)=="MDD" and sent==1 and H.main=="MDD" and not H.unsure)
    assert(fresh("PALADIN",nil,31,20,0)=="HEAL" and fresh("PALADIN",nil,0,40,11)=="TANK")
    assert(fresh("DRUID",nil,31,0,20)=="RDD" and fresh("PRIEST",nil,20,31,0)=="HEAL" and fresh("MAGE",nil,0,0,51)=="RDD")
    -- The old default RDD is corrected; another role was chosen by hand and stays.
    assert(fresh("PALADIN","RDD",0,40,11)=="TANK" and fresh("PALADIN","HEAL",0,40,11)=="HEAL" and sent==0)
    -- No points: nothing is set, and the plate asks.
    assert(fresh("PALADIN",nil,0,0,0)==nil and sent==0)
    R.show() assert(H.unsure and H.main=="MDD")
    -- Then talents come, and the role is set: that was the one time.
    points[1]={0,11,40} R.apply() assert(me.main=="MDD" and sent==1 and R.settled())
    points[1]={0,40,11} R.apply() R.apply() assert(me.main=="MDD" and sent==1)
    -- By talents reads them again; a choice by hand is never touched, RDD included.
    me.off="TANK" R.apply(true) assert(me.main=="TANK" and me.off==nil and sent==2)
    fresh("PRIEST","RDD",0,0,0) me.main="RDD" R.settle()
    points[1]={0,40,0} R.apply() assert(me.main=="RDD" and sent==0)
    -- The second group counts only when the first one is empty.
    points[1],points[2]={0,0,0},{51,0,0} R.apply(true) assert(me.main=="HEAL")
    -- A client that answers with an error changes nothing.
    C_Traits.GetGroupCurrencyInfo=function() error("no") end
    assert(R.detect()==nil)
    -- Other players: what an old version sent for want of a choice, and what nobody knows.
    assert(R.of("PALADIN","RDD")=="MDD" and R.of("MAGE",nil)=="RDD" and R.of("SHAMAN","RDD")=="RDD")
    local role,unsure=R.of("PALADIN",nil) assert(role=="MDD" and unsure)
    role,unsure=R.of("ROGUE",nil) assert(role=="MDD" and not unsure)
    me.main,me.off,me.class,db.roleSet,H.main,H.off,H.unsure,C_Traits,C_SpecializationInfo,G.profile,UnitLevel=unpack(saved,1,11)
    H.draw()
    print("role by talents: trees, old default, one time only, own choice, unknown players OK")
end
testTalents()

local function testTierPiece()
    local saved={F.me.wishlist,IsShiftKeyDown,ChatFrameUtil.LinkItem,C_Item.GetItemInfo}
    local shift,linked=false,nil
    IsShiftKeyDown=function() return shift end
    ChatFrameUtil.LinkItem=function(id) linked=id end
    C_Item.GetItemInfo=function(id) return "Gear "..id,"[Gear "..id.."]",nil,nil,nil,nil,nil,nil,nil,id end

    local token=F.tierTokens.Warden[1]
    local druid=F.tierClasses.DRUID
    local function pick(record) return F.tierPiece(token,"DRUID",record) end
    assert(F.tierPiece(token,"MAGE",{})==F.tierClasses.MAGE[1][1])
    assert(not F.tierPiece(token,nil,{}) and not F.tierPiece(F.tierTokens.Sentinel[1],"MAGE",{}))
    assert(not F.tierPiece(druid[1][1],"DRUID",{}),"a class piece is not a token")
    assert(not pick({}),"nothing tells a druid's sets apart")
    -- The bag code or the worn piece of this slot, then the set held most.
    assert(pick({tier="300000"})==druid[2][1])
    assert(pick({equip={[1]=druid[3][1]}})==druid[3][1])
    assert(pick({equip={[3]=druid[4][2],[5]=druid[4][3],[10]=druid[2][4]}})==druid[4][1])
    assert(not pick({equip={[3]=druid[4][2],[10]=druid[2][4]}}),"a tie stays a token")

    F.me.wishlist={}
    assert(F.assign(token,"HEAD",1))
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) F.showCharacter(F.name) advance(1)
    local function wishIcon()
        for _,w in ipairs(frames) do
            if w.id==token and w.tex and w:visible() then return w end
        end
    end
    local w=assert(wishIcon(),"wished token icon")
    assert(w.pictured==F.tierClasses.MAGE[1][1])
    shift=true w.scripts.OnClick(w,"LeftButton")
    assert(linked==w.pictured)

    F.hub.close()
    F.me.wishlist,IsShiftKeyDown,ChatFrameUtil.LinkItem,C_Item.GetItemInfo=
        saved[1],saved[2],saved[3],saved[4]
    print("My Character shows the class set piece for a wished token OK")
end
testTierPiece()

-- The corner of the raid pages: the info button, Share in Chat to its left in a group.
local function testRaidCorner()
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) click("Raid Browser") advance(1)
    local win=RaidManagerForeverWindow
    local grouped,instance=IsInGroup,F.instanceGroup
    local function regroup(on)
        IsInGroup=function() return on end
        F.instanceGroup=function() return false end
        F.refresh() advance(1)
    end
    local function onEdge(w)
        return win.info:visible() and math.abs(win.info.relativeTo+win.info.width-(w or F.hub.body.w))<=1
    end
    regroup(false)
    assert(not win.share:visible() and onEdge())
    F.resizeRaids(1100,600)
    assert(onEdge(1100))
    F.resizeRaids(F.hub.body.w,F.hub.body.h)
    regroup(true)
    assert(win.share:visible() and onEdge())
    assert(math.abs(win.share.relativeTo+win.share.width+6-win.info.relativeTo)<=1)
    -- The button explains the three priorities on hover.
    local said,add={},GameTooltip.AddLine
    GameTooltip.AddLine=function(_,line) said[#said+1]=line end
    win.info.scripts.OnEnter(win.info)
    GameTooltip.AddLine=add
    assert(not win.info.scripts.OnClick and not win.info.scripts.OnMouseDown)
    assert(#said==3 and said[1]:find("P1",1,true) and said[1]:find("best in slot",1,true))
    assert(said[2]:find("upgrade",1,true) and said[3]:find("off-spec",1,true))
    IsInGroup,F.instanceGroup=grouped,instance
    F.refresh() F.hub.close()
    print("raid pages: info button and Share in Chat in the corner OK")
end
testRaidCorner()

-- The Forever Leveling BiS import is gone. A player who had it, with auto-sync on:
-- the wishes stay ordinary ones, the settings go, and the other addon is never called.
local function testNoFLB()
    local saved={db=RaidManagerForeverDB.account,me=F.me.wishlist,timers=C_Timer.After}
    local called=0
    ForeverLevelingBiS_API=setmetatable({version=9},{__index=function() called=called+1 end})
    local id,token=F.hints.HEAD[1],F.hints.HANDS[1]
    local list={[id]={slot="HEAD",p=1},[token]={slot="HANDS",p=2}}
    F.me.wishlist=list
    local root={tierBank={},account={chars={},main=F.name,at=1},flbBadges=false,
        flbSync={[F.name]={auto=true,skip={},imported={[id]={slot="HEAD",p=1}},options={depth=3}},["Old Twink"]={auto=true}}}
    F.guild.initAlts(root)
    assert(root.flbSync==nil and root.flbBadges==nil,"the settings of the import are gone")
    assert(root.account.chars["Old Twink"]==true,"a character known only by them is still mine")
    F.guild.initAlts(root)
    assert(root.account.chars["Old Twink"]==true)
    F.guild.initAlts(RaidManagerForeverDB)
    assert(F.me.wishlist==list and list[id].p==1 and list[token].p==2)

    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.hub.go(1) click("Raid Browser") advance(1)
    event("PLAYER_EQUIPMENT_CHANGED",1,false) advance(20)
    event("PLAYER_ENTERING_WORLD") advance(20)
    assert(not RaidManagerForeverSyncAlert and not RaidManagerForeverSyncPopup and not F.flb and not F.flbsync)
    for _,w in ipairs(frames) do
        local text=w.label and w.label.value or w.value
        assert(not (w:visible() and tostring(text):find("FLB",1,true)),tostring(text))
    end
    assert(called==0,"the other addon is never asked")
    -- What was imported is changed and removed like any other wish.
    assert(F.assign(id,"HEAD",3) and F.me.wishlist[id].p==3)
    F.hub.close()
    ForeverLevelingBiS_API,F.me.wishlist=nil,saved.me
    print("Forever Leveling BiS import removed: old wishes stay, nothing runs OK")
end
testNoFLB()

local function testProfessionFilters()
    local H,R=F.hub,F.recipes
    local T=F.T
    local saved={C_Item.GetItemInfoInstant,C_Item.GetItemInfo,C_Item.GetItemIconByID,C_Spell,C_TradeSkillUI,Item,
        F.samples.people[1].jobs,IsShiftKeyDown,ChatFrameUtil.LinkItem,language=F.language}
    local shift,linked=false
    IsShiftKeyDown=function() return shift end
    ChatFrameUtil.LinkItem=function(item,link) linked=item or link end
    -- id: output item, equip location, item class, subclass.
    local items={[9001]={"INVTYPE_CHEST",4,4},[9002]={"INVTYPE_HEAD",4,4},[9003]={"INVTYPE_HAND",4,3},
        [9004]={"INVTYPE_WEAPON",2,7},[9005]={"",7,1},[9006]={"INVTYPE_BAG",1,0}}
    local recipes={[1001]=9001,[1002]=9002,[1003]=9003,[1004]=9004,[1005]=9005,[1006]=9006,[1007]=9007}
    local names={[1001]="Iron Plate",[1002]="Iron Helm",[1003]="Iron Hands",[1004]="Iron Axe",[1005]="Iron Bits",
        [1006]="Iron Satchel",[1007]="Iron Mystery",[20034]="Зачарування: Хрестоносець",[13612]="Enchant Gloves - Mining",
        [990001]="Enchant Bracer - Brand New",[1008]="No Data"}
    local callbacks={}
    Item={CreateFromItemID=function(_,id) return {ContinueOnItemLoad=function(_,fn) callbacks[id]=fn end} end}
    C_Item.GetItemInfoInstant=function(id)
        local v=items[id]
        if v then return id,nil,nil,v[1],134400,v[2],v[3] end
        if id>=9000 then return end
        return id,nil,nil,""
    end
    C_Item.GetItemInfo=function(id)
        if id==8002 then return end
        return "Mat "..id,"[Mat "..id.."]",2
    end
    C_Item.GetItemIconByID=function() return 134400 end
    C_Spell={GetSpellName=function(id) return names[id] end}
    C_TradeSkillUI={
        GetRecipeOutputItemData=function(id) return {itemID=recipes[id]} end,
        GetRecipeSchematic=function(id)
            if id==1008 then error("no data") end
            if not recipes[id] then return {recipeType=3,reagentSlotSchematics={}} end
            return {recipeType=1,outputItemID=recipes[id],quantityMin=2,quantityMax=3,reagentSlotSchematics={
                {reagentType=1,quantityRequired=8,reagents={{itemID=8001}}},
                {reagentType=1,quantityRequired=2,reagents={{itemID=8002}}},
                {reagentType=0,quantityRequired=1,reagents={{itemID=8003}}},
            }}
        end,
    }
    local function info(id) return R.info(id) end
    assert(info(1001).type=="Plate" and info(1001).slot=="CHEST")
    local hands,axe=info(1003),info(1004)
    assert(hands.type=="Mail",hands.type) assert(axe.type=="Weapons",axe.type) assert(axe.slot=="ONE",tostring(axe.slot))
    assert(info(1005).type=="Materials" and info(1005).slot==nil and info(1006).type=="Bags" and info(1006).slot==nil)
    -- Slots of enchants come from the spell ID, whatever language the name is in.
    assert(info(20034).type=="Enchants" and info(20034).slot=="ONE")
    assert(info(13612).slot=="HANDS" and info(990001).slot=="WRIST")
    assert(info(1008).type=="Other items")
    assert(info(1007).pending and callbacks[9007],"unknown item is requested")

    local recipeIDs={}
    for _,id in ipairs({1001,1002,1003,1004,1005,1006,1007}) do recipeIDs[id]=true end
    -- A profession no sample player has, so only these recipes are listed.
    F.samples.people[1].jobs={{id=186,name="Mining",skill=300,recipeIDs=recipeIDs}}
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.language="en"
    H.go(4) advance(1)
    click("By profession")
    click("Mining")
    local list=H.body.scrolls.crafts
    local function listed()
        local out={}
        for i=1,list.used.item or 0 do out[#out+1]=list.pool.item[i].label:GetText() end
        for i=1,list.used.button or 0 do
            local value=list.pool.button[i].label:GetText()
            if names[1001]==value or tostring(value):find("Iron",1,true) then out[#out+1]=value end
        end
        return " "..table.concat(out,", ")
    end
    local function has(name) return listed():find(name,1,true)~=nil end
    local function filterButton(text)
        for i=1,H.body.used.button do
            local b=H.body.pool.button[i]
            if b:visible() and b.label:GetText()==text then return b end
        end
        error("no filter button "..text)
    end
    local function open(text) local b=filterButton(text) b.scripts.OnClick(b,"LeftButton") end
    local function options()
        local menu,out=H.body.scrolls.filtermenu,{}
        assert(menu.viewport:visible())
        for i=1,menu.used.button do out[#out+1]=menu.pool.button[i].label:GetText() end
        return out,menu
    end
    local function choose(text)
        local _,menu=options()
        for i=1,menu.used.button do
            local b=menu.pool.button[i]
            if b.label:GetText():find(text,1,true)==1 then b.scripts.OnClick(b,"LeftButton") return end
        end
        error("no option "..text)
    end
    assert(has("Iron Plate") and has("Iron Mystery"))
    open("All types")
    local types=table.concat(options(),"|")
    assert(types=="All types|Mail  (1)|Plate  (2)|Weapons  (1)|Bags  (1)|Materials  (1)",types)
    choose("Plate")
    assert(has("Iron Plate") and has("Iron Helm") and not has("Iron Hands") and not has("Iron Axe"))
    assert(visible("2 / 7") and visible(T("Still loading: %d"):format(1)) and not has("Iron Mystery"))
    -- Only slots that the chosen type has.
    open("All slots")
    assert(table.concat(options(),"|")=="All slots|Head  (1)|Chest  (1)")
    choose("Head")
    assert(has("Iron Helm") and not has("Iron Plate") and visible("1 / 7"))
    H.body.pool.field[1]:SetText("hands")
    assert(visible("No recipes match these filters.") and visible("0 / 7"))
    H.body.pool.field[1]:SetText("")
    -- One click clears both.
    open("×")
    assert(has("Iron Plate") and has("Iron Hands") and not visible("2 / 7"))
    filterButton("All types") filterButton("All slots")
    -- A late item joins the right filter once the client describes it.
    open("All types") choose("Plate")
    assert(not has("Iron Mystery"))
    items[9007]={"INVTYPE_LEGS",4,4}
    callbacks[9007]() advance(1)
    assert(has("Iron Mystery") and not visible(T("Still loading: %d"):format(1)))
    open("×")

    -- The same filters in the player view, over all of one player's professions.
    click("By player")
    H.body.pool.field[1]:SetText("Savant")
    local card=H.body.scrolls.players.pool.box[1]
    card.IsMouseOver=function() return true end
    card.scripts.OnMouseUp(card,"LeftButton")
    card.IsMouseOver=nil
    H.body.pool.field[1]:SetText("")
    local book=H.body.scrolls.personal
    local function cells()
        local out={}
        for i=1,book.used.button or 0 do
            local value=book.pool.button[i].label:GetText()
            -- The header of a profession folds it: it is not a recipe.
            if not tostring(value):find("%(%d+%)$") then out[#out+1]=value end
        end
        return table.concat(out,",")
    end
    assert(cells():find("Iron Plate",1,true))
    open("All slots") choose("Main hand")
    assert(cells()=="Iron Axe",cells())
    open("All types")
    assert(table.concat(options(),"|")=="All types|Weapons  (1)")
    choose("Weapons")
    open("Main hand")
    assert(table.concat(options(),"|"):find("Off hand  (1)",1,true))
    choose("All slots")
    open("Weapons") choose("All types")
    assert(cells():find("Iron Plate",1,true))

    -- Rarer results come first and carry their colour; enchants stay plain.
    local colors,info=ITEM_QUALITY_COLORS,C_Item.GetItemInfo
    ITEM_QUALITY_COLORS={[3]={hex="|cff0070dd"},[4]={hex="|cffa335ee"}}
    C_Item.GetItemInfo=function(id)
        local quality=id==9002 and 4 or id==9006 and 3 or 2
        return "Mat "..id,"[Mat "..id.."]",id~=8002 and quality or nil
    end
    H.redraw()
    assert(cells():find("^|cffa335eeIron Helm|r,|cff0070ddIron Satchel|r,Iron Axe,"),cells())
    click("By profession")
    local top=H.body.scrolls.crafts.pool.button
    assert(top[1].label:GetText()=="|cffa335eeIron Helm|r" or top[2].label:GetText()=="|cffa335eeIron Helm|r")
    assert(visible("|cffa335eeIron Helm|r"))
    assert(R.quality(R.info(20034))==1 and R.paint("Enchant",1)=="Enchant")
    click("By player")
    ITEM_QUALITY_COLORS,C_Item.GetItemInfo=colors,info
    H.redraw()

    -- The reagent tooltip next to the item tooltip.
    local lines,itemTip,spell={}
    methods.ClearLines=function() lines={} end
    methods.AddDoubleLine=function(_,left,right) lines[#lines+1]=left.." "..right end
    methods.GetRect=function(self) if self.rect then return unpack(self.rect) end end
    local tooltip={AddLine=GameTooltip.AddLine,SetOwner=GameTooltip.SetOwner}
    local api
    GameTooltip.SetOwner=function(self,owner,anchor) self.owner,self.anchor=owner,anchor end
    GameTooltip.GetOwner=function(self) return self.owner end
    GameTooltip.SetItemByID=function(_,id) itemTip=id end
    GameTooltip.SetSpellByID=function(_,id) spell=id end
    local plate
    for i=1,book.used.button do if book.pool.button[i].label:GetText()=="Iron Plate" then plate=book.pool.button[i] end end
    -- Over the empty part of a cell: the reagent box only, beside the cell.
    local onText,past=false
    plate.label.IsMouseOver=function(_,_,_,_,right) past=right return onText end
    itemTip=nil
    plate.enter()
    local tip=assert(RaidManagerForeverReagentTooltip)
    local watcher=assert(RaidManagerForeverRecipeHover)
    assert(tip:IsShown() and #lines>0 and not itemTip and not GameTooltip:IsShown())
    assert(tip.relativeTo==plate,"by the cell")
    -- The name counts as wide as its drawn text, not its field.
    assert(past==plate.label:GetStringWidth()-plate.label:GetWidth(),past)
    -- Onto the name and back off it without leaving the cell.
    onText=true
    watcher.scripts.OnUpdate(watcher,.1)
    assert(itemTip==9001 and GameTooltip:IsShown() and tip.relativeTo==GameTooltip)
    onText=false
    watcher.scripts.OnUpdate(watcher,.1)
    assert(not GameTooltip:IsShown() and tip:IsShown() and tip.relativeTo==plate)
    plate.scripts.OnLeave(plate)
    assert(not tip:IsShown())
    onText=true
    plate.enter()
    assert(itemTip==9001 and GameTooltip.owner==plate and tip:IsShown())
    local text=table.concat(lines,"; ")
    assert(text:find("Mat 8001|r ×8",1,true) or text:find("Mat 8001 ×8",1,true),text)
    assert(text:find("Loading... #8002 ×2",1,true) and not text:find("8003",1,true),text)
    assert(text:find("Makes ×2–3",1,true),text)
    -- Placed clear of the item tooltip once both rectangles are known.
    plate.rect,GameTooltip.rect={100,500,150,30},{258,300,300,230}
    watcher.scripts.OnUpdate(watcher,.1)
    assert(tip.point=="BOTTOMLEFT" and tip.relativeTo==UIParent)
    plate.rect,GameTooltip.rect=nil,nil
    -- It goes away with the item tooltip.
    plate.scripts.OnLeave(plate)
    assert(not tip:IsShown() and not GameTooltip:IsShown())
    shift=true plate.action() shift=false
    assert(linked==9001)
    -- A plain click does nothing here, so the cell has no pressed look.
    local pressed
    plate.press.SetColorTexture=function(_,_,_,_,a) pressed=a end
    H.redraw()
    plate.press.SetColorTexture=nil
    assert(pressed==0,tostring(pressed))
    plate.enter()
    GameTooltip.shown=false
    watcher.scripts.OnUpdate(watcher,.1)
    assert(not tip:IsShown(),"hidden with the item tooltip")

    -- No data at all, and no API at all: a plain line, never an error.
    api,C_TradeSkillUI=C_TradeSkillUI,nil
    plate.enter()
    assert(tip:IsShown() and #lines==0)
    plate.scripts.OnLeave(plate)
    assert(R.info(424242).type=="Other items")

    -- By profession the chosen recipe lists its reagents above the crafters.
    local recipeID=plate.recipe
    plate.label.IsMouseOver=nil
    click("By profession")
    assert(visible("The game gave no reagent data.") and not visible("Reagents"))
    C_TradeSkillUI=api
    H.redraw()
    local rows=H.body.scrolls.reagents
    assert(rows.viewport:visible() and visible("Reagents") and visible("Makes ×2–3"))
    assert(visible("Mat 8001") and visible("×8") and visible("Loading... #8002") and visible("×2"))
    assert(not visible("Mat 8003"),"optional reagents stay out")
    local makers=H.body.scrolls.makers
    assert(makers.viewport.point and rows.limit==0)
    local cell
    for _,b in ipairs(H.body.scrolls.crafts.pool.button) do if b:IsShown() and b.recipe==recipeID then cell=b end end
    assert(cell,"no cell by profession")
    itemTip=nil
    cell.enter()
    assert(not tip:IsShown() and not itemTip and not GameTooltip:IsShown(),"no reagent box in this list")
    cell.label.IsMouseOver=function() return true end
    watcher.scripts.OnUpdate(watcher,.1)
    assert(itemTip==9001 and GameTooltip.owner==cell)
    cell.scripts.OnLeave(cell)
    cell.label.IsMouseOver=nil
    assert(not tip:IsShown() and not GameTooltip:IsShown())
    local entry=rows.pool.item[1]
    entry.enter()
    assert(itemTip==8001 and GameTooltip.owner==entry)
    entry.scripts.OnLeave(entry)
    linked=nil entry.action()
    assert(not linked,"a plain click does nothing")
    shift=true entry.action() shift=false
    assert(linked==8001)
    -- A name that arrives later repaints the box.
    local late=C_Item.GetItemInfo
    C_Item.GetItemInfo=function(id) return "Mat "..id,"[Mat "..id.."]",2 end
    callbacks[8002]() advance(1)
    assert(visible("Mat 8002") and not visible("Loading... #8002"))
    C_Item.GetItemInfo=late
    -- A long list scrolls inside the box and leaves room for the crafters.
    local get=C_TradeSkillUI.GetRecipeSchematic
    C_TradeSkillUI.GetRecipeSchematic=function(id)
        local slots={}
        for i=1,30 do slots[i]={reagentType=1,quantityRequired=i,reagents={{itemID=8100+i}}} end
        return {recipeType=1,outputItemID=recipes[id],reagentSlotSchematics=slots}
    end
    for _,language in ipairs({"en","uk"}) do
        F.language=language
        H.redraw()
        rows,makers=H.body.scrolls.reagents,H.body.scrolls.makers
        assert(rows.limit>0 and rows.used.item<30 and makers.h>=90,makers.h)
        -- A fast wheel: one step at once, the rest together on the next frame, and
        -- the tooltip of what comes under the mouse waits until the wheel rests.
        local view=rows.viewport
        for _=1,3 do view.scripts.OnMouseWheel(view,-1) end
        assert(rows.offset==52,rows.offset)
        local row,tips=rows.pool.item[1],0
        local tip=row.enter
        row.enter=function() tips=tips+1 end
        row.IsMouseOver=function() return true end
        row.scripts.OnEnter(row)
        assert(tips==0)
        view.scripts.OnUpdate(view,.02)
        assert(rows.offset==156,rows.offset)
        view.scripts.OnUpdate(view,.02)
        assert(not view.scripts.OnUpdate and not rows.wheelTo)
        advance(1)
        row.IsMouseOver,row.enter=nil,tip
        rows:scrollTo(rows.limit)
        assert(visible("Mat 8130"))
        rows:scrollTo(0)
    end
    assert(visible("Реагенти"))
    F.language="en"
    C_TradeSkillUI.GetRecipeSchematic=get
    H.redraw()
    click("By player")

    -- The Shopping module: without it there is nothing, with it a button by each recipe.
    local function carts(surface)
        local out={}
        for i=1,surface.used.button or 0 do
            local b=surface.pool.button[i]
            if b.picture and b.picture:IsShown() then out[#out+1]=b end
        end
        return out
    end
    assert(not F.shop and #carts(book)==0)
    local bags,count={},C_Item.GetItemCount
    C_Item.GetItemCount=function(id) return bags[id] or 0 end
    RaidManagerForeverShoppingDB=nil
    assert(loadfile("RaidManagerForever_Shopping/Shopping.lua"))()
    local shop=assert(F.shop)
    local function surfaceOf()
        for _,w in ipairs(frames) do
            if w.surface and w.surface.viewport and w:visible() then
                local parent=w
                while parent and parent~=RaidManagerForeverShoppingWindow do parent=parent.parent end
                if parent then return w.surface end
            end
        end
        error("no list")
    end
    H.redraw()
    local _,named=cells():gsub("Iron","")
    assert(#carts(book)==named and named>0,"one button per recipe")
    assert(#carts(H.body)==1,"the button that shows the list")
    -- With the module a cell has no reagent box, on the name or off it: the cart button has them.
    local function noBox(surface)
        local cell
        for _,b in ipairs(surface.pool.button) do if b:IsShown() and b.recipe then cell=b break end end
        assert(cell,"no recipe cell")
        for _,over in ipairs({false,true}) do
            cell.label.IsMouseOver=function() return over end
            cell.enter()
            assert(not RaidManagerForeverReagentTooltip:IsShown(),"reagents with the module")
            assert((GameTooltip:IsShown() and true or false)==over)
            cell.scripts.OnLeave(cell)
        end
        cell.label.IsMouseOver=nil
    end
    noBox(book)
    click("By profession")
    noBox(H.body.scrolls.crafts)
    click("By player")
    local add=carts(book)[1]
    add.enter()
    assert(GameTooltip:IsShown() and itemTip and #lines>0)
    add.scripts.OnLeave(add)
    add.action()
    local window=assert(RaidManagerForeverShoppingWindow)
    local items=RaidManagerForeverShoppingDB.items
    assert(window:IsShown() and #items==1 and items[1].count==1)
    carts(book)[1].action()
    assert(#items==1 and items[1].count==2,"a second press is a second craft")
    shop.close()
    assert(not window:IsShown())
    carts(H.body)[1].action()
    assert(window:IsShown())
    -- By profession: one button, right of the chosen recipe's name.
    click("By profession")
    assert(#carts(H.body)==2 and #carts(H.body.scrolls.crafts)==0)
    click("By player")
    -- Two recipes of 8 and 2 reagents a craft, and what the bags hold.
    RaidManagerForeverShoppingDB.items={}
    items=RaidManagerForeverShoppingDB.items
    shop.add(1001,"Iron Plate") shop.add(1002,"Iron Helm")
    items[1].open,items[2].open=true,true
    local function amounts(expected)
        for _,text in ipairs(expected) do
            local found=0
            for _,w in ipairs(frames) do if w:visible() and w.value==text[1] then found=found+1 end end
            assert(found==text[2],text[1].." "..found)
        end
    end
    shop.refresh() amounts({{"0/8",2},{"0/16",1}})
    bags[8001]=8 shop.refresh() amounts({{"8/8",2},{"8/16",1}})
    -- A recipe never shows more than it takes, the total does.
    bags[8001]=40 shop.refresh() amounts({{"8/8",2},{"40/16",1}})
    -- Typing a number of crafts multiplies the reagents and keeps the box.
    local field
    for _,w in ipairs(frames) do if w:visible() and w.numeric and w.value=="1" and not field then field=w end end
    field=assert(RaidManagerForeverShoppingWindow and field,"quantity box")
    field:SetText("3")
    assert(items[1].count==3 and field:visible())
    amounts({{"24/24",1},{"40/32",1},{"0/6",1}})
    -- At the auction house each reagent has a button that searches for exactly it.
    local function lenses()
        local out={}
        local list=surfaceOf()
        for i=1,list.used.button or 0 do
            local b=list.pool.button[i]
            if b:visible() and b.glyph and b.glyph:IsShown() and b.width==18 then out[#out+1]=b end
        end
        return out
    end
    -- Away from the auction house the buttons are there, dim, and only explain themselves.
    local function dim(expected)
        local list=lenses()
        assert(#list>0)
        for _,b in ipairs(list) do assert((b.alpha or 1)==(expected and .45 or 1),tostring(b.alpha)) end
        list[1].enter()
        list[1].action()
    end
    local said
    local tipText=GameTooltip.SetText
    GameTooltip.SetText=function(_,text) said=text end
    dim(true)
    assert(said=="Open the auction house to search")
    local query,typed,category,page
    AuctionHouseFrameDisplayMode={Buy="buy"}
    AuctionHouseFrame=CreateFrame("Frame",nil,UIParent)
    AuctionHouseFrame.SetDisplayMode=function(_,mode) page,typed=mode,nil end
    AuctionHouseFrame.SearchBar={SetSearchText=function(_,text) typed=text end,
        StartSearch=function() query=typed end}
    AuctionHouseFrame.GetCategoriesList=function() return {SetSelectedCategory=function(_,c) category=c or "none" end} end
    event("AUCTION_HOUSE_SHOW") advance(1)
    -- Two recipes of two reagents each, and the two totals.
    assert(#lenses()==6,#lenses())
    dim(false)
    assert(said=="Search at the auction house")
    lenses()[1].action()
    -- The Buy page first, then the text, then the game's own search.
    assert(page=="buy" and query=="Mat 8001" and typed=="Mat 8001" and category=="none")
    -- The searched reagent opened in the results gets what is still missing.
    local amounts_,onSale={},{}
    local hook=hooksecurefunc
    hooksecurefunc=hooksecurefunc or function(object,name,after)
        local own=object[name]
        object[name]=function(...) own(...) after(...) end
    end
    AuctionHouseFrameMixin={Event={CommoditiesQuantitySelectionChanged="quantity"}}
    local page=CreateFrame("Frame",nil,UIParent)
    page.BuyDisplay={}
    page.SetItemIDAndPrice=function(self,id) self.item,self.BuyDisplay.resultsLoaded=id,false end
    page.GetItemID=function(self) return self.item end
    AuctionHouseFrame.CommoditiesBuyFrame=page
    AuctionHouseFrame.TriggerEvent=function(_,name,n) assert(name=="quantity") amounts_[#amounts_+1]=n end
    local function results()
        page.BuyDisplay.resultsLoaded=true
        event("COMMODITY_SEARCH_RESULTS_RECEIVED") advance(1)
    end
    local function open(id) page:SetItemIDAndPrice(id) results() end
    local held=bags[8001]
    bags[8001]=5
    -- The total line of 8001 takes 32, the line under Iron Plate 24.
    lenses()[5].action()
    open(8002)
    assert(#amounts_==0,"another item is left alone")
    open(8001)
    assert(#amounts_==1 and amounts_[1]==27,tostring(amounts_[1]))
    results()
    assert(#amounts_==1,"filled once an opening")
    open(8001)
    assert(#amounts_==2)
    lenses()[1].action()
    open(8001)
    assert(amounts_[3]==19,tostring(amounts_[3]))
    bags[8001]=40
    open(8001)
    assert(#amounts_==3,"nothing is missing")
    event("AUCTION_HOUSE_CLOSED") advance(1)
    bags[8001]=5
    open(8001)
    assert(#amounts_==3,"a new visit starts clean")
    bags[8001],hooksecurefunc,AuctionHouseFrameMixin=held,hook,nil
    -- A name the client has not sent yet: nothing is searched.
    query=nil
    lenses()[6].action()
    assert(not query)
    AuctionHouseFrame:Hide()
    event("AUCTION_HOUSE_CLOSED") advance(1)
    query=nil
    dim(true)
    assert(not query and said=="Open the auction house to search")
    GameTooltip.SetText=tipText
    AuctionHouseFrame,AuctionHouseFrameDisplayMode=nil,nil
    -- Collapsed, a recipe is one line; the totals collapse too.
    click("–")
    assert(not items[1].open)
    amounts({{"24/24",0},{"40/32",1}})
    items[2].open=nil
    RaidManagerForeverShoppingDB.totalsClosed=true shop.refresh()
    amounts({{"40/32",0}})
    RaidManagerForeverShoppingDB.totalsClosed=nil
    -- Soulbound reagents cannot be bought: neither the recipe nor the total lists them.
    local info=C_Item.GetItemInfo
    local soul={[8001]=1}
    C_Item.GetItemInfo=function(id)
        return "Mat "..id,"[Mat "..id.."]",2,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,soul[id] or 0
    end
    items[1].open=true
    shop.refresh()
    assert(not visible("Mat 8001") and visible("Mat 8002"))
    soul[8002]=4
    shop.refresh()
    assert(not visible("Mat 8002") and visible("Nothing to buy for this recipe."))
    -- Bound only when used: it can still be traded.
    soul[8001],soul[8002]=2,nil
    shop.refresh()
    assert(visible("Mat 8001"))
    items[1].open=nil
    C_Item.GetItemInfo=info
    F.language="uk" shop.refresh()
    assert(visible("Список покупок") and visible("Усі реагенти"))
    F.language="en" shop.refresh()
    click("Clear")
    assert(#RaidManagerForeverShoppingDB.items==0 and visible("The list is empty."))
    shop.close()
    F.shop,C_Item.GetItemCount,RaidManagerForeverShoppingDB=nil,count,nil
    H.redraw()
    assert(#carts(book)==0 and #carts(H.body)==0)

    -- Placement keeps clear of the item tooltip, the comparisons and the name.
    local function free(w,h,button,main,others)
        local x,y=R.spot(w,h,1920,1080,button,main,others)
        assert(x>=0 and y>=0 and x+w<=1920 and y+h<=1080,"on screen")
        local taken={button,main,unpack(others)}
        for _,o in ipairs(taken) do
            assert(x+w<=o[1] or x>=o[3] or y+h<=o[2] or y>=o[4],"overlap "..x..","..y)
        end
        return x,y
    end
    local x=free(250,200,{300,500,500,530},{508,300,858,530},{})
    assert(x>=858)
    free(250,200,{300,500,500,530},{508,300,858,530},{{862,300,1162,530},{1166,300,1466,530}})
    free(250,200,{1600,500,1900,530},{1242,200,1592,530},{{940,200,1238,530}})
    free(300,300,{100,40,300,70},{308,0,708,70},{{712,0,1112,300},{1116,0,1516,300}})
    methods.ClearLines,methods.AddDoubleLine,methods.GetRect=nil,nil,nil
    GameTooltip.SetOwner,GameTooltip.GetOwner,GameTooltip.SetItemByID,GameTooltip.SetSpellByID=tooltip.SetOwner,nil,nil,nil
    H.go(1)
    C_Item.GetItemInfoInstant,C_Item.GetItemInfo,C_Item.GetItemIconByID,C_Spell,C_TradeSkillUI,Item,
        F.samples.people[1].jobs,IsShiftKeyDown,ChatFrameUtil.LinkItem=unpack(saved,1,9)
    F.language=saved.language
    print("Professions: type and slot filters, late items, both views, reagent tooltip and placement OK")
end
testProfessionFilters()
local function testTextSizeAndFolds()
    local H,theme=F.hub,F.ThemeManager
    local settings=F.guild.settings
    local language,jobs,own,other=F.language,F.samples.people[1].jobs,F.samples.people[1].name,F.samples.people[2].name
    if not F.mainVisible() then SlashCmdList.RAIDMANAGERFOREVER("") end
    F.language="en"

    -- Text size: every registered line follows it, the window scale does not move.
    local function sizes(factor)
        for line,set in pairs(theme.fonts) do
            assert(math.abs(line.textPx-set[1]*factor)<.001 or line.fits and factor>1 and line.textPx>=set[1] and line.textPx<=set[1]*factor,
                tostring(line.textPx).." of "..set[1].." at "..factor)
        end
    end
    local scale=settings.uiScale
    assert(settings.textSize==nil and F.ui.textFactor()==1) sizes(1)
    H.go(7) H.flush()
    click("Big") H.flush()
    assert(settings.textSize=="big" and F.ui.textFactor()==1.15 and settings.uiScale==scale) sizes(1.15)
    click("Small") H.flush()
    assert(settings.textSize=="small") sizes(.9)
    click("Normal") H.flush()
    assert(settings.textSize==nil,"Normal is not stored") sizes(1)
    settings.textSize="enormous"
    assert(F.ui.textFactor()==1,"a value of a later version reads as Normal")
    settings.textSize=nil

    -- A text too wide for its room gives the size back, never below Normal.
    local line=F.ui.text(UIParent,0,0,100,20,"")
    local need=8
    line.GetWidth=function() return 100 end
    line.GetStringWidth=function(self) return need*(self.textPx or 11) end
    theme.setTextSize("big")
    F.ui.font(line,11)
    assert(math.abs(line.textPx-12.5)<.001,line.textPx)
    need=20 F.ui.font(line,11)
    assert(line.textPx==11,line.textPx)
    need=2 F.ui.font(line,11)
    assert(math.abs(line.textPx-12.65)<.001,line.textPx)
    theme.setTextSize("normal")
    theme.fonts[line]=nil

    -- Professions, By player: each header folds its own list.
    F.samples.people[1].jobs={{name="Tailoring",skill=300,recipes={"Robe","Belt","Cape"}},
        {name="Enchanting",skill=290,recipes={"Glow","Spark"}}}
    H.go(4) H.flush()
    click("By player")
    local function choose(name)
        H.body.pool.field[1]:SetText(name)
        local card=H.body.scrolls.players.pool.box[1]
        card.IsMouseOver=function() return true end
        card.scripts.OnMouseUp(card,"LeftButton")
        card.IsMouseOver=nil
        H.body.pool.field[1]:SetText("")
    end
    choose(own)
    local book=H.body.scrolls.personal
    local function shown()
        local out={}
        for i=1,book.used.button or 0 do out[#out+1]=book.pool.button[i].label:GetText() end
        return ","..table.concat(out,",")..","
    end
    local function has(name) return shown():find(","..name..",",1,true)~=nil end
    assert(has("Robe") and has("Glow"),"unfolded by default: "..shown())
    click("Tailoring (300)")
    assert(not has("Robe") and has("Glow") and has("Tailoring (300)"),shown())
    -- Kept over other players and tabs.
    choose(other) choose(own)
    assert(not has("Robe") and has("Glow"),shown())
    H.go(1) H.go(4) H.flush()
    book=H.body.scrolls.personal
    assert(not has("Robe") and has("Glow"),shown())
    -- A search opens what it finds and leaves the saved fold alone.
    local field
    for i=1,H.body.used.field do
        local f=H.body.pool.field[i]
        if f:visible() and f:GetText()=="" then field=f end
    end
    field:SetText("rob")
    assert(has("Robe"),shown())
    click("Tailoring (300)")
    assert(not has("Robe"),"folding still works while searching")
    field:SetText("robe")
    assert(has("Robe"),"a new query shows its matches again")
    field:SetText("")
    assert(not has("Robe") and has("Glow"),shown())
    click("Tailoring (300)")
    assert(has("Robe") and has("Glow"),shown())

    F.samples.people[1].jobs,F.language=jobs,language
    H.go(1)
    print("Text size and folding professions OK")
end
testTextSizeAndFolds()

local function testOwned()
    local O=F.owned
    local saved={C_Container,GetInventoryItemID,IsInInstance,GetTradePlayerItemLink,F.me.got,F.me.gotRaid,F.me.wishlist,F.me.class}
    local bag,worn,inside,size,trade={}, {},false,16,{}
    C_Container={GetContainerNumSlots=function(b) return b==0 and size or 0 end,
        GetContainerItemID=function(b,cell) return bag[cell] end}
    GetInventoryItemID=function(_,slot) return worn[slot] end
    IsInInstance=function() return inside end
    GetTradePlayerItemLink=function(slot) return trade[slot] and "|Hitem:"..trade[slot]..":|h[x]|h" end
    F.me.class,F.me.got,F.me.gotRaid="MAGE",nil,nil
    local first,second,third=F.hints.HEAD[1],F.hints.HEAD[2],F.hints.HEAD[3]
    local class=F.tierClasses.MAGE
    local token,piece=F.tierTokens[class.family][1],class[1][1]
    local backpack=17966
    local function traded(id)
        trade={id} O.events.TRADE_ACCEPT_UPDATE() trade={} O.events.TRADE_CLOSED()
    end

    -- Only tracked gear is remembered, a set piece as its token, worn or in bags.
    bag={first,backpack,6948} worn={[1]=piece}
    O.scan()
    assert(F.me.got[first] and F.me.got[token] and not F.me.got[piece])
    assert(not F.me.got[backpack] and not F.me.got[6948],"bags, hearthstones and such are ignored")
    bag={} worn={} O.scan()
    assert(F.me.got[first] and F.me.got[token],"remembered after it is gone")

    -- A drop inside an instance is provisional until the first scan outside.
    inside=true bag={second,third} O.scan()
    assert(F.me.got[second] and F.me.gotRaid[second])
    bag={third} O.scan()
    assert(F.me.got[second],"still provisional while inside")
    inside=false O.scan()
    assert(not F.me.got[second] and F.me.got[third] and not next(F.me.gotRaid))

    -- Unreadable bags change nothing.
    inside=true bag={second} O.scan()
    inside=false size=0 O.scan()
    assert(F.me.got[second] and F.me.gotRaid[second])
    size=16 O.scan()

    -- A trade takes a fresh mark back; a cancelled one and an old mark stay.
    bag={second} O.scan()
    traded(second) advance(2)
    assert(F.me.got[second],"cancelled trade")
    advance(12)
    traded(second) bag={} advance(2)
    assert(not F.me.got[second])
    F.me.got[first]=GetServerTime()-13*3600 bag={first} O.scan()
    traded(first) bag={} advance(2)
    assert(F.me.got[first])
    advance(12)

    -- Leaving an instance rescans and then pulls what others reported.
    local G,syncs=F.guild,0
    local sync,settings=G.sync,G.settings
    G.sync,G.settings=function() syncs=syncs+1 end,{autoUpdate=true}
    inside=true O.events.PLAYER_ENTERING_WORLD() advance(4)
    assert(syncs==0)
    inside=false O.events.PLAYER_ENTERING_WORLD() advance(4)
    assert(syncs==1)
    G.sync,G.settings=sync,settings

    -- What was seen looted counts only until the owner reports after it.
    local now=GetServerTime()
    local record={updatedAt=now-10}
    local state={name=F.name,db={Other=record},acquired={Other={[piece]=now}}}
    assert(O.has(state,"Other",token),"old version or no report yet")
    record.got={}
    assert(O.has(state,"Other",token))
    record.updatedAt=now+10
    assert(not O.has(state,"Other",token),"the owner's later report wins")
    record.got={[token]=now}
    assert(O.has(state,"Other",token) and not O.has(state,"Other",first))

    -- The tick on My Character.
    F.me.wishlist={[first]={slot="HEAD",p=1},[second]={slot="HEAD",p=2}}
    F.me.got={[first]=now}
    if not F.mainVisible() then F.toggle() end
    F.showCharacter(F.name) advance(1)
    local ticks={}
    for _,w in ipairs(frames) do
        if w.check and w.id and w:visible() then ticks[w.id]=w.check:IsShown() end
    end
    assert(ticks[first]==true and ticks[second]==false)

    -- Worn gear ticks without any "got" report, a set piece as its token.
    local reward,head=F.questRewards[1],F.questHeads.Horde
    local other={updatedAt=now+10,got={},equip={[1]=piece,[2]=reward},
        wishlist={[token]={slot="HEAD",p=1},[first]={slot="HEAD",p=2},
            [head]={slot="OTHER",p=1,link=reward},[reward]={slot="NECK",p=1,link=head}}}
    state={name=F.name,db={Other=other},acquired={}}
    assert(O.has(state,"Other",token) and O.has(state,"Other",reward))
    assert(O.has(state,"Other",head),"the worn reward proves the paired head")
    assert(not O.has(state,"Other",first))
    other.wishlist[head].link=nil
    assert(not O.has(state,"Other",head),"a head without a reward wish has no evidence")

    -- Demand ticks the wished item in each player's equipped column.
    local oldDB,oldRoster=F.db,F.roster
    F.db={Wearer={class="MAGE",updatedAt=now,equip={[1]=first},wishlist={[first]={slot="HEAD",p=1}}},
        Other={class="MAGE",updatedAt=now,equip={[1]=second},wishlist={[first]={slot="HEAD",p=2}}}}
    F.roster={Wearer={class="MAGE"},Other={class="MAGE"}}
    F.showLoot("Selected item",{first},first) advance(1)
    local worn={}
    for _,w in ipairs(frames) do
        if w.gear and w.entry and w:visible() then worn[w.entry.name]=w.gear[1].check:IsShown() end
    end
    assert(worn.Wearer==true and worn.Other==false)
    F.db,F.roster=oldDB,oldRoster
    RaidManagerForeverWindow:Hide()

    C_Container,GetInventoryItemID,IsInInstance,GetTradePlayerItemLink,F.me.got,F.me.gotRaid,F.me.wishlist,F.me.class=unpack(saved,1,8)
    print("Received items: tracked gear only, provisional in instances, trades, witnesses and the tick OK")
end
testOwned()
local function testGearScore()
    local S=F.score
    local saved={C_Item.GetItemInfo,GetInventoryItemID,GetInventoryItemLink,C_Item.GetDetailedItemLevelInfo,F.me.class,F.equipment,Item}
    -- One item: quality, item level, slot. Epics under 100 are worth more than blue ones.
    assert(S.item(3,63,"INVTYPE_ROBE")==64 and S.item(4,65,"INVTYPE_CHEST")==74)
    assert(S.item(4,62,"INVTYPE_2HWEAPON")==141 and S.item(5,65,"INVTYPE_CHEST")==96)
    assert(S.item(1,60,"INVTYPE_CHEST")==0 and S.item(4,60,"INVTYPE_BODY")==0 and S.item(4,60,"")==0)
    assert(S.item(4,200,"INVTYPE_HEAD")==310 and S.item(2,3,"INVTYPE_HEAD")==0)

    local loc={"HEAD","NECK","SHOULDER","BODY","CHEST","WAIST","LEGS","FEET","WRIST","HAND","FINGER","FINGER","TRINKET","TRINKET","CLOAK",
        "WEAPON","WEAPON","RANGED"}
    local data,asked,cold={},0,{}
    C_Item.GetItemInfo=function(id)
        id=tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
        asked=asked+1
        local d=data[id]
        if d and not cold[id] then return "Gear","link",d[1],d[2],0,"","",1,"INVTYPE_"..d[3],1 end
    end
    C_Item.GetDetailedItemLevelInfo=nil
    Item={CreateFromItemID=function() return {ContinueOnItemLoad=function() end} end}
    local serial=900000
    -- "spec" is "quality:item level" by slot; "two" is a two-handed weapon in the main hand.
    local function set(spec,two)
        local equip={}
        for slot=1,19 do equip[slot]=0 end
        for slot,entry in pairs(spec) do
            serial=serial+1
            equip[slot]=serial
            data[serial]={entry[1],entry[2],two and slot==16 and "2HWEAPON" or loc[slot]}
        end
        return equip
    end
    local function all(quality,levels)
        local out={}
        for slot,level in pairs(levels) do out[slot]={quality,level} end
        return out
    end
    local blue=all(3,{62,63,60,[5]=63,[6]=58,[7]=61,[8]=59,[9]=57,[10]=59,[11]=61,[12]=61,[13]=60,[14]=61,[15]=63,[18]=60})
    blue[16]={4,62}
    local mage=set(blue,true)
    assert(S.of({equip=mage},"MAGE")==771,"dungeon set")
    local bare={}
    for slot,entry in pairs(blue) do
        if slot~=2 and slot~=18 and (slot<11 or slot>14) then bare[slot]=entry end
    end
    assert(S.of({equip=set(bare,true)},"MAGE")==577,"empty slots give nothing")
    local mail=set(all(4,{65,68,68,[5]=65,[6]=68,[7]=65,[8]=65,[9]=68,[10]=65,[11]=65,[12]=68,[13]=65,[14]=68,[15]=68,[16]=70,[17]=70,[18]=70}))
    assert(S.of({equip=mail},"HUNTER")==928,"a hunter's bow counts, the blades hardly do")
    local copy={unpack(mail)}
    assert(S.of({equip=copy},"ROGUE")==928,"the same pieces on another class")
    local plate=set(all(4,{70,72,72,[5]=75,[6]=70,[7]=72,[8]=70,[9]=75,[10]=70,[11]=72,[12]=75,[13]=72,[14]=72,[15]=70,[16]=70,[18]=65}),true)
    assert(S.of({equip=plate},"WARRIOR")==990,"raid set")
    assert(S.color(771)=="bankRare" and S.color(990)=="bankEpic" and S.color(577)=="bankUncommon" and S.color(1001)=="quality5" and S.color(0)=="quality0")

    -- Drawing again counts nothing; unknown gear has no number.
    local before=asked
    local other={equip=mage}
    assert(S.of(other,"MAGE")==771 and asked==before)
    local points,loading=S.of({equip={}},"MAGE")
    assert(points==nil and loading==false)
    points,loading=S.of({equip=set({})},"MAGE")
    assert(points==nil and loading==false)

    -- The own number: once for a whole change of set, and only when the gear is different.
    local worn=mage
    F.me.class="MAGE"
    GetInventoryItemLink=function(_,slot) return worn[slot]~=0 and "item:"..worn[slot] or nil end
    GetInventoryItemID=function(_,slot) return worn[slot]~=0 and worn[slot] or nil end
    F.equipment=function() local out={} for slot=1,19 do out[slot]=worn[slot] end return out end
    for slot=1,18 do event("PLAYER_EQUIPMENT_CHANGED",slot,true) end
    asked=0
    advance(1)
    assert(S.of(F.me)==771 and asked==16,"one count for eighteen events: "..asked)
    asked=0
    event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(1)
    assert(asked==0,"the same gear is not counted again")

    -- My Character shows it and draws without counting.
    -- Width of what is seen, without the colour codes; "wide" is one letter.
    local measure,wide=methods.GetUnboundedStringWidth,5
    methods.GetUnboundedStringWidth=function(self)
        return #tostring(self.value or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")*wide
    end
    F.showCharacter(F.name) advance(1)
    assert(visible("GearScore") and visible("771"))
    wide=16 F.refresh() advance(1)
    assert(visible("GS ") and visible("771") and not visible("GearScore"),"a narrow doll keeps the number")
    wide=5 F.refresh() advance(1)
    assert(visible("GearScore"))
    methods.GetUnboundedStringWidth=measure
    asked=0
    local function counted() local n=0 for _ in pairs(cold) do n=n+1 end return n end
    -- Late item data: dots instead of half a number, then the number by itself.
    worn=plate
    cold[plate[1]],cold[plate[5]]=true,true
    event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(1)
    points,loading=S.of(F.me)
    assert(points==nil and loading==true and counted()==2 and visible("..."))
    cold={}
    event("GET_ITEM_INFO_RECEIVED",plate[1],true) event("GET_ITEM_INFO_RECEIVED",plate[5],true)
    advance(1)
    assert(S.of(F.me)==990 and visible("990"))

    -- A fight hides the gear: the last number stays, the new one comes at its end.
    local open=F.equipment
    worn=mage
    F.equipment=function() end
    event("PLAYER_EQUIPMENT_CHANGED",16,true) advance(1)
    assert(S.of(F.me)==990)
    F.equipment=open
    event("PLAYER_REGEN_ENABLED") advance(1)
    assert(S.of(F.me)==771)

    -- Nothing about it is saved or sent.
    assert(F.me.gearScore==nil and F.me.score==nil)
    C_Item.GetItemInfo,GetInventoryItemID,GetInventoryItemLink,C_Item.GetDetailedItemLevelInfo,F.me.class,F.equipment,Item=unpack(saved,1,7)
    event("PLAYER_EQUIPMENT_CHANGED",1,true) advance(1)
    RaidManagerForeverWindow:Hide()
    print("GearScore: formula, hunter, empty slots, one count per change, late items and fights OK")
end
testGearScore()
-- Last: it logs in again on empty saved data.
-- A new install is English and stays so after the next login; an older one that never chose keeps Ukrainian.
do
    local saved,me,lang=RaidManagerForeverDB,F.me,F.language
    local function login() F.me=nil event("PLAYER_LOGIN") return F.language end
    RaidManagerForeverDB={guideSeen=true}
    assert(login()=="en" and login()=="en" and RaidManagerForeverDB.language=="en")
    RaidManagerForeverDB={guideSeen=true,playerDB={}}
    assert(login()=="uk" and RaidManagerForeverDB.language=="uk")
    RaidManagerForeverDB,F.me,F.language=saved,me,lang
    print("default language: English for a new install, Ukrainian kept for an old one OK")
end
