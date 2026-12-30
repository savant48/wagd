local addon, F = ...
local prefix = "FWL1"
local classes = {"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT",
    "SHAMAN","MAGE","WARLOCK","MONK","DRUID","DEMONHUNTER","EVOKER"}
local alphabet = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local digits = {}
for i=1,64 do digits[alphabet:sub(i,i)] = i-1 end

local function encode(n, width)
    local s = ""
    for i=1,width do
        local pos = n % 64 + 1
        s = alphabet:sub(pos,pos)..s
        n = math.floor(n / 64)
    end
    return s
end

local function decode(s, start, width)
    local n = 0
    for i=start,start+width-1 do n = n*64 + digits[s:sub(i,i)] end
    return n
end

F.encode,F.decode=encode,decode

-- 1 revision, 6 timestamp, 1 class, 1 count, 19 x 4 inventory, 2 per wish.
-- Chat adds six tier digits. Hub chat omits inventory and infers the high count bit from length..
function F.pack(record, chat)
    local class, wishes, gear = 0, {}, {}
    for i, token in ipairs(classes) do if token == record.class then class = i end end
    for i=1,19 do gear[i] = encode(record.equip[i] or 0, 4) end
    for i, id in ipairs(F.catalog) do
        local w = record.wishlist[id]
        if w then
            local hand = w.slot == "WEAPON_OFF" and 3 or 0
            wishes[#wishes+1] = encode((i-1)*6 + hand + w.p-1, 2)
        end
    end
    return F.catalogRevision..encode(record.updatedAt,6)..encode(class,1)..encode(#wishes,1)
        ..table.concat(gear)..table.concat(wishes)..(chat and record.tier or "")
end

local function validTier(data,className)
    local class = F.tierClasses[className]
    if not class or #data ~= 6 or data:find("[^0-6]") then return false end
    for i=1,6 do
        local code = tonumber(data:sub(i,i))
        if code ~= 6 and code > #class+1 then return false end
    end
    return true
end

local function unpackRecord(data)
    if #data < 85 or #data > 283 or data:sub(1,1) ~= F.catalogRevision
        or data:find("[^%w_%-]") then return end
    local n = decode(data,9,1)
    if #data==219+2*n or #data==213+2*n then n=n+64 end
    if n>96 then return end
    local record = {updatedAt=decode(data,2,6), class=classes[decode(data,8,1)], equip={}, wishlist={}}
    if #data == 91 + 2*n then
        record.tier = data:sub(-6)
        if not validTier(record.tier,record.class) then return end
    elseif #data ~= 85 + 2*n then return end
    if record.updatedAt < 1 or record.updatedAt > GetServerTime()+300 then return end
    for i=1,19 do record.equip[i] = decode(data,10+(i-1)*4,4) end
    for i=1,n do
        local value = decode(data,86+(i-1)*2,2)
        local id, p, off = F.catalog[math.floor(value/6)+1], value%3+1, value%6 >= 3
        if not id or record.wishlist[id] then return end
        local slot = F.slot(id, off)
        if (slot == "WEAPON_OFF") ~= off or #F.conflicts(record.wishlist, id, slot, p) > 0 then return end
        record.wishlist[id] = {slot=slot, p=p}
    end
    return record
end

-- Keep the standard snapshot readable by 0.1.x. Its companion S packet can
-- arrive before or after the chunks and must match the same sender/version.
local earlyTier, checkedTier = {}, {}
local function acceptTier(sender, version, tier)
    local current = F.db[sender]
    if not current or current.updatedAt < version then
        if version > GetServerTime()+300 then return end
        local pending = {version=version,tier=tier}
        earlyTier[sender] = pending
        C_Timer.After(30,function()
            if earlyTier[sender] == pending then earlyTier[sender] = nil end
        end)
    elseif current.updatedAt == version and not current.tier and validTier(tier,current.class) then
        current.tier = tier
        F.tierLoot[sender] = nil
        F.refresh()
    end
end

local function accept(sender, data)
    local record = unpackRecord(data)
    if not record then return false end
    local current = F.db[sender]
    if sender ~= F.name and (not current or current.updatedAt < record.updatedAt) then
        F.inspected[sender] = nil
        -- These formats have no received items; keep the ones already known.
        record.got = current and current.got
        F.db[sender] = record
        if record.tier then F.tierLoot[sender] = nil end
        local pending = earlyTier[sender]
        if pending and pending.version == record.updatedAt then
            acceptTier(sender,pending.version,pending.tier)
            earlyTier[sender] = nil
        end
        F.refresh()
    elseif sender ~= F.name and current and current.updatedAt == record.updatedAt and record.tier then
        acceptTier(sender,record.updatedAt,record.tier)
    end
    return true
end

local outgoing, partial, asked, replied, greeted = {}, {}, {}, {}, {}
local due, blockedUntil, serial = nil, 0, 0
function F.locked()
    local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat
    if kind and C_RestrictedActions and C_RestrictedActions.GetAddOnRestrictionState and Enum.AddOnRestrictionState then
        local state=C_RestrictedActions.GetAddOnRestrictionState(kind)
        if state and state~=Enum.AddOnRestrictionState.Inactive then return true end
    end
    return (not F.guild.live and IsInInstance()) or GetTime() < (F.guild.pausedUntil or 0) or (C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
        or GetTime() < blockedUntil
end

function F.announceSoon(delay)
    if F.guild.live then return end
    due = GetTime() + (delay or 0.6)
end

local function enqueue(channel, target, text)
    if #outgoing < 512 and #text <= 255 then
        outgoing[#outgoing+1] = {channel=channel, target=target, text=text, tries=0}
    end
end

function F.raidPacket(packet)
    if F.guild.live then
        if F.guild.raidReady then F.guild.raid("L:"..packet) end
        return
    end
    enqueue("RAID",nil,"L:"..packet)
end

local function snapshot(channel, target)
    local data = F.pack(F.me)
    serial = (serial + 1) % 10000
    local total = math.ceil(#data/150)
    for i=1,total do
        enqueue(channel,target, ("D:%d:%d:%d:"):format(serial,i,total)..data:sub((i-1)*150+1,i*150))
    end
    if F.me.tier then enqueue(channel,target,"S:"..F.me.updatedAt..":"..F.me.tier) end
end

local function announce()
    local function send(channel)
        if F.me.pendingSync then snapshot(channel) end
        enqueue(channel,nil,"VER:"..F.me.updatedAt)
    end
    if IsInGuild() then send("GUILD") end
    if IsInRaid() then send("RAID") end
    F.me.pendingSync = false
    due = nil
    F.refresh()
end

local wasLocked=false
local function pump()
    local now = GetTime()
    local locked = F.locked()
    -- Lockdown can change without a zone change or an outgoing packet.
    if wasLocked~=locked then
        wasLocked=locked
        F.refresh()
    end
    if locked then
        if #outgoing > 0 then
            outgoing = {}
            F.me.pendingSync = true
        end
        return
    end
    if (due and due <= now) or (not due and F.me.pendingSync) then announce() end
    local packet = outgoing[1]
    if not packet then return end
    local code = C_ChatInfo.SendAddonMessage(prefix, packet.text, packet.channel, packet.target)
    local result = Enum and Enum.SendAddonMessageResult
    if code == (result and result.Success or 0) then
        table.remove(outgoing,1)
    elseif code == (result and result.AddOnMessageLockdown or 11) then
        blockedUntil = now + 2
        outgoing = {}
        F.me.pendingSync = true
        F.refresh()
    else
        packet.tries = packet.tries+1
        if packet.tries >= 3 then
            table.remove(outgoing,1)
            if packet.channel ~= "WHISPER" then
                F.me.pendingSync = true
                F.announceSoon(10)
            end
        end
    end
end

local function allow(times, sender, seconds)
    local now = GetTime()
    if times[sender] and now - times[sender] < seconds then return false end
    times[sender] = now
    return true
end

function F.receive(tag, msg, channel, sender)
    if F.guild.live then
        if not F.readable(tag) or not F.readable(channel) then return end
        if tag==F.guild.prefix then return F.guild.receive(msg,channel,sender) end
        if (channel~="RAID" and channel~="INSTANCE_CHAT") or not F.readable(msg) or msg:sub(1,2)~="L:" then return end
        sender=F.guild.name(sender)
    end
    if not F.readable(tag) or not F.readable(msg) or not F.readable(sender)
        or tag ~= prefix or not sender or sender == F.name or F.locked() then return end
    if (channel=="RAID" or channel=="INSTANCE_CHAT") and msg:sub(1,2)=="L:" then F.Loot.receive(sender,msg:sub(3)) return end
    if channel ~= "GUILD" and channel ~= "RAID" and channel ~= "WHISPER" then return end
    local stamp, tier = msg:match("^S:(%d+):([0-6]+)$")
    if stamp and #tier == 6 then
        acceptTier(sender,tonumber(stamp),tier)
        return
    end
    if msg == "GET" and channel == "WHISPER" then
        if allow(replied,sender,2) then snapshot("WHISPER", sender) end
        return
    end
    local version = tonumber(msg:match("^VER:(%d+)$"))
    if version then
        local known = F.db[sender]
        -- A pre-upgrade cache or a lost companion packet can have an up-to-date
        -- wishlist but no tier data. Try once per version, including older peers.
        local missing = known and known.updatedAt == version and not known.tier and checkedTier[sender] ~= version
        if (not known or known.updatedAt < version or missing) and allow(asked,sender,3) then
            if missing then checkedTier[sender] = version end
            enqueue("WHISPER",sender,"GET")
        end
        -- A newcomer also needs to learn our version. Never echo a whisper.
        if channel ~= "WHISPER" and allow(greeted,sender,90) then
            enqueue("WHISPER",sender,"VER:"..F.me.updatedAt)
        end
        return
    end
    local seq, pos, total, data = msg:match("^D:(%d+):([12]):([12]):([%w_%-]+)$")
    if not seq or #data > 150 or pos > total then return end
    pos, total = tonumber(pos), tonumber(total)
    local key = sender..":"..channel..":"..seq
    local batch = partial[key]
    if not batch then
        batch = {total=total}
        partial[key] = batch
        C_Timer.After(20, function() if partial[key] == batch then partial[key] = nil end end)
    end
    if total ~= batch.total then return end
    batch[pos] = data
    if batch[1] and batch[total] then
        partial[key] = nil
        accept(sender, table.concat(batch,"",1,total))
    end
end

local preview = "[FWL: Wishlist + gear + Tier 1]"
local pendingShare

local function chatType(box)
    local channel
    if box.GetChatType then channel = box:GetChatType()
    elseif box.GetAttribute then channel = box:GetAttribute("chatType") end
    if F.readable(channel) then return channel end
end

function F.chatLockdown()
    return C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() and true or false
end

-- Manual sharing goes to group channels only; the guild syncs in the background.
local function canSend(channel,raid)
    if channel=="INSTANCE_CHAT" then return F.instanceGroup() end
    if channel=="RAID" then return IsInRaid() end
    return channel=="PARTY" and not raid and IsInGroup()
end

local function defaultChannel(raid)
    if F.instanceGroup() and not (raid and IsInRaid(LE_PARTY_CATEGORY_HOME)) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    if not raid and IsInGroup() then return "PARTY" end
end

local function cancelShare(_,box)
    if pendingShare and pendingShare.box == box then pendingShare = nil end
end

-- The client fires this after parsing chat commands and before reading the
-- outgoing text. Only expand our own, unchanged draft in a group channel.
local function prepareShare(_,box)
    if not pendingShare or pendingShare.box ~= box then return end
    local share = pendingShare
    pendingShare = nil
    local text = box:GetText()
    if not F.readable(text) or text ~= share.preview then return end
    local channel = chatType(box)
    if not share.raid and F.chatLockdown() then box:SetText("") return end
    if canSend(channel,share.raid) then
        if share.onCommit and share.onCommit()==false then
            box:SetText("")
            F.say("Voting cancelled. Check loot and raid leader status.")
            return
        end
        box:SetText(share.message)
    else
        box:SetText("")
        F.say("Share cancelled. Choose instance, raid or party chat.")
    end
end

local function draftMessage(message,label,raid,onCommit)
    local channel = defaultChannel(raid)
    if not channel then F.say("Join a raid or party to share in chat.") return end
    local util = ChatFrameUtil
    local active = util and util.GetActiveWindow and util.GetActiveWindow()
    local frame = active and active.chatFrame or ChatFrame1
    local box = util and util.ChooseBoxForSend and util.ChooseBoxForSend(frame)
        or active or frame.editBox or ChatFrame1EditBox
    if not box then F.say("Chat edit box unavailable.") return end
    for _,edit in ipairs({box,active}) do
        local draft = edit:GetText()
        if edit:IsShown() and (not F.readable(draft) or draft ~= "") then
            F.say("Finish your current chat draft first.")
            return
        end
    end
    local compact = EventRegistry and box.OnPreSendText
    local draft = compact and label or message
    if util and util.OpenChat then
        -- OpenChat writes its argument on the next frame.
        box = util.OpenChat(draft,frame) or box
    else
        box:Show()
        box:SetFocus()
        box:SetText(draft)
    end
    if chatType(box) ~= channel then
        if box.SetChatType then box:SetChatType(channel) else box:SetAttribute("chatType",channel) end
        if box.UpdateHeader then box:UpdateHeader() end
    end
    pendingShare = compact and {box=box,message=message,preview=label,raid=raid,onCommit=onCommit} or nil
    if not compact and onCommit then onCommit() end
end

function F.share()
    if F.chatLockdown() then return end
    local packed=F.pack(F.me,true)
    if #("!FWL:"..packed)<=255 then
        return draftMessage("!FWL:"..packed,F.T(preview),false)
    end
    -- Too many wishes for one message: drop the 19 equipment slots (76 characters).
    draftMessage("!FWL~v4~"..packed:sub(1,9)..packed:sub(86),F.T("[FWL: Wishlist + Tier 1]"),false)
end
function F.lootDraft(packet,label,onCommit)
    draftMessage("!FWL2:"..packet,"[FWL "..F.T("Raid Loot").." - "..F.T(label).."]",true,onCommit)
end

local linkType = (LinkTypes and LinkTypes.AddOn) or "addon"
local linkPrefix = linkType..":"..addon..":"
function F.importCompact(msg,sender)
    if msg:sub(1,8)~="!FWL~v4~" then return end
    local data=msg:sub(9)
    local record=unpackRecord(data:sub(1,9)..string.rep("0",76)..data:sub(10))
    if not record then return end
    if sender~=F.name then
        local old=F.db[sender]
        if not old or record.updatedAt>=old.updatedAt then
            record.equip=old and old.equip or {}
            record.got=old and old.got
            -- The chat format has no quest rewards. Keep the ones already known
            -- from the guild exchange for this same version of the wishlist.
            if old and old.updatedAt==record.updatedAt then
                for _,reward in ipairs(F.questRewards) do
                    local wish=old.wishlist[reward]
                    local head=F.partner(old.wishlist,reward)
                    if wish and (not head or record.wishlist[head]) then
                        record.wishlist[reward]=wish
                        if head then record.wishlist[head]=old.wishlist[head] end
                    end
                end
            end
            F.db[sender]=record
            F.refresh()
        end
    end
    return true
end
local function filter(_, event, msg, sender, ...)
    if not F.readable(msg) or not F.readable(sender) or not sender then return false end
    local name=F.guild.name(sender)
    if not name then return false end
    if msg:sub(1,6)=="!FWL2:" then
        if event and (event:find("PARTY",1,true)) then return false end
        F.Loot.receive(name,msg:sub(7))
        local data,label=F.Loot.chatLine(name,msg:sub(7))
        if not data then return true end
        return false,"|cff"..F.ThemeManager.text("chatLoot").."|H"..linkPrefix.."loot:"..data.."|h["..label.."]|h|r",sender,...
    end
    if msg:sub(1,5)=="!FWL:" then
        if not accept(name,msg:sub(6)) then return false end
    elseif not F.importCompact(msg,name) then return false end
    local link = "|cff"..F.ThemeManager.text("chatLink").."|H"..linkPrefix..name.."|h["..F.T("Updated Wishlist")..": "..name.."]|h|r"
    return false, link, sender, ...
end

local function click(link)
    if not F.readable(link) or type(link) ~= "string" or link:sub(1,#linkPrefix) ~= linkPrefix then return end
    local name = link:sub(#linkPrefix+1)
    -- No character name has a colon.
    if name:sub(1,5)=="loot:" then F.Loot.openLink(name:sub(6)) return end
    if F.db[name] then F.showCharacter(name) end
end

function F.startComms()
    local registered=C_ChatInfo.RegisterAddonMessagePrefix(prefix)
    F.guild.raidReady=registered==0 or registered==3
    if EventRegistry then
        EventRegistry:RegisterCallback("ChatFrame.OnEditBoxPreSendText",prepareShare,F)
        EventRegistry:RegisterCallback("ChatFrame.OnEditBoxHide",cancelShare,F)
        EventRegistry:RegisterCallback("ChatFrame.OnEditBoxFocusLost",cancelShare,F)
    end
    local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    add("CHAT_MSG_SYSTEM",function(_,_,msg) return F.guild.hidesLine(msg) end)
    if hooksecurefunc then
        local function wrote(_,kind,_,target)
            if F.readable(kind) and kind=="WHISPER" then F.guild.wroteByHand(target) end
        end
        if C_ChatInfo.SendChatMessage then hooksecurefunc(C_ChatInfo,"SendChatMessage",wrote) end
        if SendChatMessage then hooksecurefunc("SendChatMessage",wrote) end
        if C_PartyInfo and C_PartyInfo.InviteUnit then
            hooksecurefunc(C_PartyInfo,"InviteUnit",function(name) F.guild.wroteByHand(name) end)
        end
    end
    for _, event in ipairs({"CHAT_MSG_INSTANCE_CHAT","CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_RAID","CHAT_MSG_RAID_LEADER","CHAT_MSG_PARTY","CHAT_MSG_PARTY_LEADER"}) do
        add(event,filter)
    end
    if EventRegistry and LinkTypes and LinkTypes.AddOn then
        EventRegistry:RegisterCallback("SetItemRef", function(_,link) click(link) end, F)
    else
        hooksecurefunc("SetItemRef",click)
    end
    if not F.guild.live then C_Timer.NewTicker(0.25,pump) end
end
