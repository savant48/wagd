local _,F=...
local G,H,T,M=F.guild,F.hub,F.T,F.ui.M
-- Guild and community chat of the right panel. Nothing here talks to other addons.
-- Chat is kept in RaidManagerForeverDB.chatLog, and what the client still holds of a
-- club channel is merged into it. Every C_Club call is optional and may fail.
local C={}
F.chat=C
-- NEAR: how far apart two copies of one text may be. SKEW: the same for copies that
-- cannot be compared, one readable and one a client token.
local KEEP,CHANNELS,NEAR,SKEW=200,10,60,10
local guildTint,clubTint,bothTint,warnTint="chatGuild","chatClub","chatBoth","chatWarn"
-- The send target button of the Both view: its caption, colour and the next target.
local TARGETS={
    guild={"Send to: Guild",guildTint,"club"},
    club={"Send to: Community",clubTint,"both"},
    both={"Send to: Both chats",bothTint,"guild"},
}
-- The lockdown warning of the current draw and the height it takes when shown.
local notice,noticeHeight,wasLocked
local requested,cache,pruned={},{},nil

local function now() return GetServerTime() end
local function locked()
    return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() and true or false
end
local function has(value) return F.readable(value) and value~=nil end
-- A C_Club call that is missing, fails or returns a secret reads as no answer.
local function club(name,...)
    local fn=C_Club and C_Club[name]
    if not fn then return end
    local ok,result=pcall(fn,...)
    if ok and F.readable(result) then return result end
end

-- Optional settings; without them the panel is the plain guild chat.
local function view()
    local root=RaidManagerForeverDB
    if type(root.chatView)~="table" then root.chatView={} end
    return root.chatView
end
local function channelKey(clubId,streamId) return "c:"..tostring(clubId)..":"..tostring(streamId) end
local function guildKey() return G.key and "g:"..G.key end

local function store()
    local root=RaidManagerForeverDB
    if type(root.chatLog)~="table" then root.chatLog={} end
    if pruned~=root.chatLog then
        pruned=root.chatLog
        -- |K names only mean something in the session that received them.
        for _,log in pairs(pruned) do
            for i=#log,1,-1 do if log[i].temp then table.remove(log,i) end end
        end
    end
    return root.chatLog
end
local function history(key,create)
    local all=store()
    local log=all[key]
    if log or not create then return log or {} end
    local count,oldest,age=0
    for k,v in pairs(all) do
        count=count+1
        local last=v[#v] and v[#v].t or 0
        if not age or last<age then oldest,age=k,last end
    end
    if count>=CHANNELS then all[oldest]=nil end
    log={}
    all[key]=log
    return log
end
-- The client's history may give a text as a |K token that only the game can render.
local function token(text) return text:find("|K",1,true)~=nil end
local function mark(entry) entry.temp=(token(entry.text) or token(entry.n)) or nil end
-- The same message can arrive as a live event (heard) and from the client's club
-- history (id). Each half claims at most one stored line: the closest in time,
-- preferring an equal text. A readable text wins over a token, so it can be saved.
local function add(key,entry)
    local log=history(key,true)
    local match,best
    for i=#log,1,-1 do
        local old=log[i]
        if entry.id and old.id==entry.id then
            if not (old.heard and token(entry.text) and not token(old.text)) then old.text=entry.text mark(old) end
            return
        end
        if old.n==entry.n and (entry.id and not old.id or entry.heard and not old.heard) then
            local apart,same=math.abs(old.t-entry.t),old.text==entry.text
            local score
            if same and apart<=NEAR then score=apart
            elseif not same and token(old.text)~=token(entry.text) and apart<=SKEW then score=NEAR+1+apart end
            if score and (not best or score<best) then match,best=old,score end
        end
    end
    if match then
        match.id,match.heard=match.id or entry.id,match.heard or entry.heard
        match.class=match.class or entry.class
        if token(match.text) and not token(entry.text) then match.text=entry.text end
        mark(match)
        return
    end
    mark(entry)
    local at=#log
    while at>0 and log[at].t>entry.t do at=at-1 end
    table.insert(log,at+1,entry)
    while #log>KEEP do table.remove(log,1) end
end

-- One message of the client's club history. Secret parts are never compared or stored.
local function take(key,message)
    if not has(message) or not has(message.messageId) then return end
    local epoch,position=message.messageId.epoch,message.messageId.position
    if not has(epoch) or not has(position) then return end
    local id=string.format("%.0f:%.0f",epoch,position)
    if has(message.destroyed) and message.destroyed then
        local log=history(key)
        for i=#log,1,-1 do if log[i].id==id then table.remove(log,i) end end
        return
    end
    local author,text=message.author,message.content
    if not has(author) or not has(text) or text=="" then return end
    local n=has(author.name) and G.name(author.name)
    if not n then return end
    local class
    if has(author.classID) and GetClassInfo then class=select(2,GetClassInfo(author.classID)) end
    add(key,{t=math.floor(epoch/1000000),n=n,text=text,id=id,class=class})
end

-- Game communities the character is in, with their channels. The last answer is kept
-- through a chat lockdown, when the client only returns secrets.
function C.channels()
    if not C_Club or locked() then return cache end
    local found={}
    if club("IsEnabled") and (club("IsRestricted") or 0)==0 then
        local character=Enum and Enum.ClubType and Enum.ClubType.Character or 1
        for _,info in ipairs(club("GetSubscribedClubs") or {}) do
            if has(info) and has(info.clubType) and info.clubType==character and has(info.clubId) and has(info.name) then
                for _,stream in ipairs(club("GetStreams",info.clubId) or {}) do
                    if has(stream) and has(stream.streamId) and has(stream.name) then
                        found[#found+1]={club=info.clubId,stream=stream.streamId,name=info.name,channel=stream.name,
                            general=has(stream.streamType) and stream.streamType==0}
                    end
                end
            end
        end
    end
    cache=found
    return found
end
-- The chosen channel, else the General one of the chosen or first community.
function C.selected()
    local v,best,rank=view(),nil,0
    for _,c in ipairs(C.channels()) do
        local r=c.club==v.club and (c.stream==v.stream and 4 or c.general and 3 or 2) or c.general and 1 or .5
        if r>rank then best,rank=c,r end
    end
    return best
end
function C.available() return G.live and not F.preview and C.selected()~=nil end
function C.mode()
    local m=view().mode
    if (m=="club" or m=="both") and C.available() then return m end
    return "guild"
end
function C.target()
    local mode=C.mode()
    if mode=="guild" then return "guild" end
    if mode=="club" or not G.active() then return "club" end
    local to=view().to
    return TARGETS[to] and to or "guild"
end
function C.live() return G.active() or C.mode()~="guild" end

local function guildStream()
    local clubId=club("GetGuildClubId")
    if not clubId then return end
    local kind=Enum and Enum.ClubStreamType and Enum.ClubStreamType.Guild or 1
    for _,stream in ipairs(club("GetStreams",clubId) or {}) do
        if has(stream) and has(stream.streamType) and stream.streamType==kind and has(stream.streamId) then
            return clubId,stream.streamId
        end
    end
end
-- Merges what the client holds of one channel, and asks the server for it once.
local function pull(key,clubId,streamId,again)
    local asked=key.."/"..channelKey(clubId,streamId)
    -- Every time: without the subscription the client brings no new messages.
    club("FocusStream",clubId,streamId)
    if requested[asked] and not again then return end
    local ranges=club("GetMessageRanges",clubId,streamId)
    local last=ranges and ranges[#ranges]
    if has(last) and has(last.newestMessageId) then
        for _,message in ipairs(club("GetMessagesBefore",clubId,streamId,last.newestMessageId,KEEP) or {}) do
            take(key,message)
        end
    end
    if not requested[asked] then
        requested[asked]=true
        club("RequestMoreMessagesBefore",clubId,streamId,nil,100)
    end
end
-- again: reread the client's cache, not only on the first visit of the session.
function C.sync(again)
    if not G.live or F.preview or not C_Club or locked() then return end
    local key=guildKey()
    if key then
        local clubId,streamId=guildStream()
        if clubId then pull(key,clubId,streamId,again) end
    end
    -- Community chat is only followed once the player has asked for it.
    if view().club then
        local c=C.selected()
        if c then pull(channelKey(c.club,c.stream),c.club,c.stream,again) end
    end
end

local function entries()
    local mode,list=C.mode(),{}
    local function append(key,source)
        for _,entry in ipairs(history(key)) do list[#list+1]={entry,source,#list} end
    end
    if mode~="club" and G.active() and guildKey() then append(guildKey(),"guild") end
    if mode~="guild" then
        local c=C.selected()
        append(channelKey(c.club,c.stream),"club")
    end
    if mode=="both" then
        table.sort(list,function(a,b)
            if a[1].t~=b[1].t then return a[1].t<b[1].t end
            return a[3]<b[3]
        end)
    end
    return list,mode
end
local function stamp(t)
    local time=date("%H:%M",t)
    if date("%Y%m%d",t)==date("%Y%m%d",now()) then return time end
    return date("%d.%m ",t)..time
end
-- A message keeps its line: a new one costs one label and one measuring, not a
-- repaint of the whole history. "append" is off when the panel is drawn anew,
-- as the font, the theme or the language may have changed.
local function paint(l,list,mode,append)
    local shown=l.chat or {by={},free={}}
    l.chat=shown
    local seen,y={},0
    for _,row in ipairs(list) do
        local a,source=row[1],row[2]
        local class=a.class or source=="guild" and (G.members[a.n] or {}).class
        local tag=mode=="both" and F.ui.color(T(source=="club" and "[C]" or "[G]").." ",source=="club" and clubTint or guildTint) or ""
        local prefix=F.ui.color("["..stamp(a.t).."] ",H.muted)..tag..H.name({name=a.n,classID=class})..": "
        local value=prefix..a.text
        local line=shown.by[a]
        if not line then
            line=table.remove(shown.free) or {label=F.ui.text(l.frame,0,0,l.w,1,"")}
            line.value,line.y=nil,nil
            shown.by[a]=line
        end
        seen[a]=true
        local label=line.label
        local factor=F.ui.textFactor()
        if not append or line.value~=value or line.w~=l.w or line.factor~=factor then
            line.factor=factor
            line.value,line.w,line.y=value,l.w,nil
            F.ui.font(label,12)
            F.ui.tint(label,source=="club" and clubTint or guildTint)
            label:SetWidth(l.w)
            label:SetWordWrap(true)
            label:SetHeight(0)
            label:SetText(value)
            line.h=math.max(15,label:GetStringHeight()+3)
            label:SetHeight(line.h)
            label:Show()
        end
        if line.y~=y then
            line.y=y
            label:ClearAllPoints()
            label:SetPoint("TOPLEFT",0,-math.floor(y+.5))
        end
        y=y+line.h
    end
    for a,line in pairs(shown.by) do
        if not seen[a] then
            line.label:Hide()
            shown.by[a]=nil
            shown.free[#shown.free+1]=line
        end
    end
    l:finish(y,y)
end
function C.lines(s,append)
    local mode=C.mode()
    local top=49+(mode~="guild" and 30 or 0)
    local bottom=59+(mode=="both" and G.active() and 30 or 0)
    local shut=locked()
    if notice then
        notice:SetShown(shut)
        if shut then bottom=bottom+noticeHeight end
    end
    local l=s:scroll("messages",9,top,s.w-14,s.h-top-bottom)
    paint(l,(entries()),mode,append)
end
local function redraw()
    if H.win and H.win:IsShown() and H.chat then H.draw() end
end
local function update()
    if H.win and H.win:IsShown() and H.chat and H.chatLive and C.live() then C.lines(H.dock,true) end
end

local function choose(mode)
    local v=view()
    v.mode=mode
    local c=mode~="guild" and C.selected()
    if c then v.club,v.stream=c.club,c.stream end
    C.sync()
    H.draw()
end
local function channelName(c) return c.name.." · #"..c.channel end
local function picker()
    local list=C.channels()
    local m=H.modal(360,300,T("Community channel"))
    local l=m:scroll("chatChannels",16,52,328,232)
    local current=C.selected()
    l:rows(list,32,function(c,y)
        l:button(0,y,l.w,M.btnH,channelName(c),function()
            local v=view()
            v.club,v.stream=c.club,c.stream
            H.close()
            C.sync()
            H.draw()
        end,current and c.club==current.club and c.stream==current.stream and "on" or "plain",nil,true)
    end)
end
-- Guild / Community / Both and the chosen channel. Only shown with a community.
function C.header(s,w)
    if not C.available() then return false end
    local mode=C.mode()
    local width=math.floor((w-16)/3)
    for i,option in ipairs({{"guild","Guild"},{"club","Community"},{"both","Both"}}) do
        s:button(8+(i-1)*width,8,width-2,M.btnH,T(option[2]),function() choose(option[1]) end,
            mode==option[1] and "on" or "plain",nil,false,10)
    end
    if mode~="guild" then
        s:button(8,42,w-16,M.btnH,channelName(C.selected()),picker,"soft",nil,true,11)
    end
    return true
end
-- The live panel under the header: messages, the send target and the input.
function C.draw(s)
    local w,h,mode,target=s.w,s.h,C.mode(),C.target()
    C.sync(true)
    local choice=mode=="both" and G.active()
    notice=s:label(10,0,w-20,1,T("Chat is not updating: the game blocks it in combat or in an instance. Missed messages appear afterwards."),warnTint,10)
    notice:SetWordWrap(true)
    notice:SetHeight(0)
    noticeHeight=math.max(14,notice:GetStringHeight())+6
    notice:SetHeight(noticeHeight)
    notice:ClearAllPoints()
    notice:SetPoint("BOTTOMLEFT",s.frame,"BOTTOMLEFT",10,choice and 72 or 42)
    wasLocked=locked()
    C.lines(s)
    if choice then
        local t=TARGETS[target]
        s:button(8,h-66,w-16,M.btnH,T(t[1]),function()
            view().to=t[3]
            H.draw()
        end,{"soft",t[2]},nil,false,11)
    end
    if target~="guild" then
        local hint=target=="both" and "Write to both chats..." or "Write to the community..."
        H.input=s:field(12,h-36,w-55,M.inputH,T(hint),H.clubDraft,function(v) H.clubDraft=v end)
    else
        H.input=s:field(12,h-36,w-55,M.inputH,T("Write to /g..."),H.draft,function(v) H.draft=v end)
    end
    H.input:SetMaxLetters(255)
    s:button(w-37,h-36,M.btnH,M.btnH,"",C.send,"good",14)
    H.input:SetScript("OnEnterPressed",C.send)
end

local blocked
function C.send()
    local text=H.input:GetText()
    if not F.readable(text) or not text:find("%S") or #text>255 then return end
    local target=C.target()
    if target~="club" and not G.key then return end
    -- The community goes first: if the game refuses it, neither chat gets the text,
    -- so sending again cannot double it in the guild.
    if target~="guild" then
        local c,failure=C.selected()
        if not c or locked() then
            failure="Community chat is unavailable right now."
        else
            -- The game may refuse an addon here; the text then stays in the box.
            blocked=false
            local ok=C_Club.SendMessage and pcall(C_Club.SendMessage,c.club,c.stream,text)
            if not ok or blocked then failure="The game did not let the addon send this. Use the Communities window." end
        end
        if failure then
            F.say(T(failure))
            if target=="both" then F.say(T("Nothing was sent to the guild either.")) end
            return
        end
    end
    if target~="club" then (C_ChatInfo.SendChatMessage or SendChatMessage)(text,"GUILD") end
    H.input:SetText("")
end

function G.events.CHAT_MSG_GUILD(msg,sender)
    if not F.readable(msg) or not F.readable(sender) then return end
    local n=G.name(sender)
    if not n or not G.key or type(msg)~="string" then return end
    add(guildKey(),{t=now(),n=n,text=msg,heard=true,class=(G.members[n] or {}).class})
    update()
end

local function followed(clubId,streamId)
    local v=view()
    if not has(clubId) or not has(streamId) or not v.club then return end
    local c=C.selected()
    return c and c.club==clubId and c.stream==streamId and channelKey(clubId,streamId)
end
local signature
local function channelsChanged()
    C.sync()
    local parts={}
    for _,c in ipairs(C.channels()) do parts[#parts+1]=channelKey(c.club,c.stream)..channelName(c) end
    local current=table.concat(parts,"\n")
    -- A redraw takes the focus from the input, so only a changed list redraws.
    if current~=signature then signature=current redraw() else update() end
end
local events={}
function events.CLUB_MESSAGE_ADDED(clubId,streamId,messageId)
    local key=followed(clubId,streamId)
    if not key or locked() then return end
    local message=club("GetMessageInfo",clubId,streamId,messageId)
    if message then take(key,message) update() end
end
events.CLUB_MESSAGE_UPDATED=events.CLUB_MESSAGE_ADDED
-- The store key of a channel the panel keeps: the chosen community one or the guild's.
local function kept(clubId,streamId)
    if not has(clubId) or not has(streamId) or locked() then return end
    local key=followed(clubId,streamId)
    if key or not guildKey() then return key end
    local guild,stream=guildStream()
    if guild==clubId and stream==streamId then return guildKey() end
end
function events.CLUB_MESSAGE_HISTORY_RECEIVED(clubId,streamId)
    local key=kept(clubId,streamId)
    if key then pull(key,clubId,streamId,true) update() end
end
-- Closing the game's Communities window drops the subscription the panel relies on.
-- Take it back and reread what arrived in between.
events.CLUB_STREAM_UNSUBSCRIBED=events.CLUB_MESSAGE_HISTORY_RECEIVED
-- A history request made before the subscription may have been ignored: ask again.
function events.CLUB_STREAM_SUBSCRIBED(clubId,streamId)
    local key=kept(clubId,streamId)
    if not key then return end
    requested[key.."/"..channelKey(clubId,streamId)]=nil
    pull(key,clubId,streamId)
    update()
end
for _,name in ipairs({"INITIAL_CLUBS_LOADED","CLUB_STREAMS_LOADED","CLUB_ADDED","CLUB_REMOVED",
    "CLUB_UPDATED","CLUB_STREAM_ADDED","CLUB_STREAM_REMOVED"}) do events[name]=channelsChanged end
-- Lines missed during a lockdown are still in the client's cache afterwards.
local function catchUp()
    if not locked() then C.sync(true) update() end
end
-- Shows or hides the warning without a redraw, which would take the input's focus.
local function watch()
    local shut=locked()
    if shut==wasLocked then return end
    wasLocked=shut
    if not shut then C.sync(true) end
    update()
end
local function restricted() catchUp() watch() end
events.PLAYER_REGEN_ENABLED=restricted
events.PLAYER_REGEN_DISABLED=watch
events.ADDON_RESTRICTION_STATE_CHANGED=restricted
local function refused(addon,call)
    if addon=="RaidManagerForever" and F.readable(call) and tostring(call):find("SendMessage",1,true) then blocked=true end
end
events.ADDON_ACTION_BLOCKED=refused
events.ADDON_ACTION_FORBIDDEN=refused
local frame=CreateFrame("Frame")
for name in pairs(events) do pcall(frame.RegisterEvent,frame,name) end
frame:SetScript("OnEvent",function(_,name,...)
    if F.me and G.live then events[name](...) end
end)
-- A lockdown can start or end without an event above.
local waited=0
frame:SetScript("OnUpdate",function(_,elapsed)
    waited=waited+(elapsed or 0)
    if waited<1 then return end
    waited=0
    if F.me and G.live then watch() end
end)
