local _, F = ...
-- Optional Forever Leveling BiS integration. Only the public global
-- ForeverLevelingBiS_API is used; nothing here reads that addon's internals.
-- F.ui and F.hub are created later in the TOC and are only used at run time.
local flb={}
F.flb=flb
local T=F.T

local CUTOFF=.65
-- Rings and trinkets offer few scored raid items, often far behind one with an
-- effect: P2 and P3 take every one of them.
local NO_CUTOFF={FINGER=true,TRINKET=true}
local LOAD_TIMEOUT,DEBOUNCE=2.5,.15
local SLOTS={"HEAD","NECK","SHOULDER","BACK","CHEST","WRIST","HANDS","WAIST","LEGS","FEET",
    "FINGER","TRINKET","WEAPON_MAIN","WEAPON_OFF","RANGED","OTHER"}
local SLOT_INDEX={}
for i,slot in ipairs(SLOTS) do SLOT_INDEX[slot]=i end
local SETUPS={twohand="Two-Hand",dualwield="Dual Wield",shield="Shield",held="Off-hand",onehand="One-hander"}
local QUALITY={epic="quality4",rare="quality3",uncommon="quality2",common="quality1"}
local TIER_COLORS={"p1","p2","p3"}

-- Adapter --------------------------------------------------------------------
function flb.api() return _G.ForeverLevelingBiS_API end

local function version()
    local api=flb.api()
    return type(api)=="table" and tonumber(api.version) or 1
end

function flb.available()
    local api=flb.api()
    return type(api)=="table" and version()>=2 and type(api.ScoreItem)=="function"
        and type(api.GetGain)=="function" and type(api.GetSpec)=="function"
end

function flb.supportsSpecLines()
    return flb.available() and version()>=4 and type(flb.api().GetSpecLines)=="function"
end

function flb.supportsWishLists()
    return flb.available() and version()>=6 and type(flb.api().GetWishLists)=="function"
end

local logged={}
-- Counts failed calls, so that auto-sync never mistakes an API error for "nothing to wish".
flb.failures=0
local function report(name,ok,...)
    if ok then return ... end
    flb.failures=flb.failures+1
    if not logged[name] then
        logged[name]=true
        local err=...
        if not F.readable(err) then err="<secret>" end
        if F.captureError then F.captureError("RaidManagerForever: FLB "..name..": "..tostring(err)) end
    end
end
local function safeCall(name,...)
    local api=flb.api()
    local fn=type(api)=="table" and api[name]
    if type(fn)~="function" then return end
    return report(name,pcall(fn,...))
end
flb.call=safeCall

local function number(v)
    if F.readable(v) and type(v)=="number" then return v end
end
local function str(v)
    if F.readable(v) and type(v)=="string" and v~="" then return v end
end
local function flag(v) return F.readable(v) and v==true end

local function threshold()
    local api=flb.api()
    return number(type(api)=="table" and api.UPGRADE_GAIN) or .05
end

local function score(id,offHand,line)
    local value,loading
    if version()>=4 then value,loading=safeCall("ScoreItem",id,offHand,line)
    else value,loading=safeCall("ScoreItem",id,offHand) end
    return number(value),flag(loading)
end

-- GetGain answers only for gear wearable now; `later` answers only for gear that
-- is not wearable yet. Below the cap both are needed, one after the other.
local function gain(id,line)
    local value,loading
    if version()>=4 then
        value,loading=safeCall("GetGain",id,line)
        local level=UnitLevel and number(UnitLevel("player"))
        if number(value)==nil and not flag(loading) and level and level<60 then
            value,loading=safeCall("GetGain",id,line,{later=true})
        end
    else value,loading=safeCall("GetGain",id) end
    return number(value),flag(loading)
end

-- Spec lines: 1 is the main spec, 2..4 are off-specs.
function flb.specLines()
    local lines={}
    if flb.supportsSpecLines() then
        local list=safeCall("GetSpecLines")
        for i,v in ipairs(type(list)=="table" and list or {}) do
            if type(v)=="table" then
                local spec=str(v.spec)
                lines[#lines+1]={line=number(v.line) or i,spec=spec,setup=str(v.setup),weights=str(v.weights),
                    label=str(v.label) or spec or "Spec "..i,icon=number(v.icon) or str(v.icon)}
            end
        end
    end
    if #lines==0 and flb.available() then
        local spec,setup=safeCall("GetSpec")
        lines[1]={line=1,spec=str(spec),setup=str(setup),label=str(spec) or "Spec"}
    end
    return lines
end

-- Line numbers move when the player edits or swaps spec lines in FLB, so a
-- remembered line is found again by its spec, weights and weapon setup.
function flb.findLine(saved,lines)
    local same={}
    for _,v in ipairs(lines) do
        if v.spec==saved.spec then same[#same+1]=v end
    end
    for _,keys in ipairs({{"setup","weights"},{"weights"},{"setup"}}) do
        for _,v in ipairs(same) do
            local match=true
            for _,key in ipairs(keys) do match=match and v[key]==saved[key] end
            if match then return v end
        end
    end
    if #same==1 then return same[1] end
end

-- Tier tokens ----------------------------------------------------------------
local tokenSlot={}
for _,ids in pairs(F.tierTokens) do
    for i,id in ipairs(ids) do tokenSlot[id]=i end
end

local function playerClass()
    local _,class=UnitClass("player")
    return F.readable(class) and F.tierClasses[class] or nil
end

-- A token is rated as the best set piece this class can turn it into.
-- Returns the piece, its score, gain and whether anything is still loading.
local function equipLoc(id)
    local loc=select(4,C_Item.GetItemInfoInstant(id))
    return str(loc)
end

-- Best in slot -----------------------------------------------------------------
-- The public API does not give FLB's Best in slot list, so it is read off the
-- block FLB adds to item tooltips: the spec's row there carries a star. The
-- list counts every source, set bonuses and the player's FLB filters.
local bisCache={}

local function plainText(text)
    return (text:gsub("|T.-|t",""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$",""))
end

-- Whether FLB drew its block, and whether the row of this spec line has the star.
-- A one-hander with a list for each hand gets a standing line per hand, and the
-- star on the spec row speaks for one of them only. A standing names its hand on
-- the right: "#17 Main Hand" when ranked, the bare hand when it is Best in slot.
-- Gain lines name a hand too but carry numbers. Returns nil without both hands.
local function readHands(row)
    local labels={WEAPON_MAIN=plainText(INVTYPE_WEAPONMAINHAND or "Main Hand"),
        WEAPON_OFF=plainText(INVTYPE_WEAPONOFFHAND or "Off Hand")}
    local hands={}
    for i=row+1,GameTooltip:NumLines() do
        local left,right=_G["GameTooltipTextLeft"..i],_G["GameTooltipTextRight"..i]
        left,right=left and str(left:GetText()),right and str(right:GetText())
        left=left and plainText(left) or ""
        if left=="" then break end
        right=right and plainText(right)
        for slot,label in pairs(labels) do
            if right==label and not left:find("%d") then hands[slot]=true
            elseif right and right:match("^#%d+ (.+)$")==label then hands[slot]=false end
        end
    end
    if hands.WEAPON_MAIN~=nil and hands.WEAPON_OFF~=nil then return hands end
end

local function readTooltip(id,line)
    local label
    if line and line>1 then
        for _,v in ipairs(flb.specLines()) do
            if v.line==line then label=plainText(v.label) end
        end
    end
    GameTooltip:SetOwner(UIParent,"ANCHOR_NONE")
    GameTooltip:SetItemByID(id)
    local title,star,row=false,false,nil
    for i=1,GameTooltip:NumLines() do
        local region=_G["GameTooltipTextLeft"..i]
        local text=region and str(region:GetText())
        if text then
            if not title then title=text:find("Forever Leveling BiS",1,true)~=nil
            else
                -- FLB puts blank spacer lines around its rows.
                local words=plainText(text)
                if words~="" and (not label or words:find(label,1,true)) then
                    star,row=text:find("TipStar",1,true)~=nil,i
                    break
                end
            end
        end
    end
    local hands=row and readHands(row)
    GameTooltip:Hide()
    return title,star,hands
end

-- true or false, or nil while it cannot be told: the item is still loading, the
-- player is looking at a tooltip, or FLB shows no block (flb.unreadable).
local function isBis(id,line,pending)
    local key=(line or 1)..":"..id
    local known=bisCache[key]
    if known then return known.star,known.hands end
    local cached=C_Item.IsItemDataCachedByID
    if cached and not cached(id) or GameTooltip:IsShown() then pending[id]=true return end
    local title,star,hands=readTooltip(id,line)
    if not title then flb.unreadable=true return end
    -- Best in slot in either hand makes the piece preferred; a slot asks for its own.
    if hands then star=hands.WEAPON_MAIN or hands.WEAPON_OFF end
    bisCache[key]={star=star,hands=hands}
    return star,hands
end

-- With `check`, a Best in slot piece wins over a higher score, and the fourth
-- result says whether the chosen one is Best in slot.
local function rate(id,line,pending,check)
    local slot=tokenSlot[id]
    local queries={}
    if slot then
        local class=playerClass()
        if not class or F.tierTokens[class.family][slot]~=id then return end
        for _,variant in ipairs(class) do queries[#queries+1]=variant[slot] end
    else queries[1]=id end
    local best,bestScore,bestGain,bestBis,bestHands
    for _,query in ipairs(queries) do
        -- A weapon that only goes in the off hand is worth its off-hand score.
        local value,loadingScore=score(query,equipLoc(query)=="INVTYPE_WEAPONOFFHAND",line)
        local plus,loadingGain=gain(query,line)
        if loadingScore or loadingGain then pending[query]=true end
        if value and plus then
            local bis,hands=false,nil
            if check then bis,hands=isBis(query,line,pending) bis=bis or false end
            if not bestScore or bis and not bestBis or bis==bestBis and value>bestScore then
                best,bestScore,bestGain,bestBis,bestHands=query,value,plus,bis,hands
            end
        end
    end
    return best,bestScore,bestGain,bestBis,bestHands
end

local function bisIn(bis,hands,slot)
    if hands and (slot=="WEAPON_MAIN" or slot=="WEAPON_OFF") then return hands[slot] end
    return bis
end

-- True while FLB cannot rate the item yet.
function flb.loading(id,line)
    local pending={}
    rate(id,line,pending,true)
    return next(pending)~=nil
end

-- Catalog and wish lists ----------------------------------------------------
function flb.name(id)
    local data=F.englishItems[id]
    if data then return data[1] end
    if not GetLocale or GetLocale():match("^en") then
        local name=str((C_Item.GetItemInfo(id)))
        if name then return name end
    end
    return "Item #"..id
end

local function raidTag(name)
    local tag=""
    for word in name:gmatch("%S+") do tag=tag..word:sub(1,1) end
    return tag
end

local function sourceTag(id,only)
    -- Importing a reward brings its quest head along.
    if F.questReward[id] then return "OL / Head of Onyxia" end
    for _,raid in ipairs(F.raids) do
        if not only or raid==only then
            for _,boss in ipairs(raid.bosses) do
                for _,other in ipairs(boss.items) do
                    if other==id then return raidTag(raid.name).." / "..boss.name end
                end
            end
        end
    end
    return ""
end

local function poolIDs(raid)
    local ids,seen,quest={},{},not raid
    if raid then
        for _,boss in ipairs(raid.bosses) do
            for _,id in ipairs(boss.items) do
                if not seen[id] then seen[id]=true ids[#ids+1]=id end
                quest=quest or F.questHead[id]~=nil
            end
        end
    else
        for i,id in ipairs(F.catalog) do ids[i]=id end
    end
    -- The head's rewards count as loot of the raid that drops the head.
    if quest and F.head() then
        for _,id in ipairs(F.questRewards) do ids[#ids+1]=id end
    end
    return ids
end

-- A set piece saved in an FLB list stands for the token that drops in the raid.
local function catalogID(id)
    if F.wishable(id) then return id end
    local class=playerClass()
    for _,variant in ipairs(class or {}) do
        for i,piece in ipairs(variant) do
            local token=F.tierTokens[class.family][i]
            if piece==id and F.index[token] then return token end
        end
    end
end

local function listItems(list)
    local ids,seen,ignored={},{},0
    for _,entry in ipairs(type(list.items)=="table" and list.items or {}) do
        local raw=type(entry)=="table" and number(entry.id)
        if raw then
            local id=catalogID(raw)
            if not id then ignored=ignored+1
            elseif not seen[id] then seen[id]=true ids[#ids+1]=id end
        end
    end
    return ids,ignored
end

function flb.wishLists()
    local out={}
    if not flb.supportsWishLists() then return out end
    local lists=safeCall("GetWishLists")
    for i,list in ipairs(type(lists)=="table" and lists or {}) do
        if type(list)=="table" and type(list.items)=="table" and #list.items>0 then
            local ids,ignored=listItems(list)
            out[#out+1]={index=i,name=str(list.name) or "List "..i,ids=ids,ignored=ignored}
        end
    end
    return out
end

-- Planning ------------------------------------------------------------------
local function copy(list)
    local out={}
    for id,w in pairs(list) do out[id]={slot=w.slot,p=w.p,link=w.link} end
    return out
end

-- A reward is wished together with the head: one reward per character, the
-- same level for both, and never half of the pair.
local function fits(list,id,slot,p)
    if #F.conflicts(list,id,slot,p)>0 then return false end
    if not F.questReward[id] then return true end
    local head=F.head()
    if not head or F.hasReward(list) then return false end
    local wish=list[head]
    if wish then return wish.p==p end
    return #F.conflicts(list,head,"OTHER",p)==0
end
flb.fits=fits

-- Writes the wish and, for a reward, the head beside it.
local function put(list,id,slot,p)
    list[id]={slot=slot,p=p}
    if not F.questReward[id] then return end
    local head=F.head()
    list[id].link=head
    list[head]={slot=list[head] and list[head].slot or "OTHER",p=p,link=id}
    return head
end
flb.put=put

-- P2 is for upgrades: a piece that is not one (FLB's tooltip shows a loss,
-- set bonuses counted) waits for P3. Best in slot, rings and trinkets are exempt.
local function levelOK(c,slot,p)
    if p~=2 or c.bis or NO_CUTOFF[slot] then return true end
    return c.gain==nil or c.gain>=threshold()
end

-- Hands an item may take with this setup.
local function hands(id,kind,setup)
    if kind=="TWO" then
        if setup=="dualwield" or setup=="shield" or setup=="onehand" then return {} end
        return {"WEAPON_MAIN"}
    end
    if kind=="ONE" or kind=="WEAPON_MAIN" or kind=="WEAPON_OFF" then
        if setup=="twohand" then return {} end
        if kind=="WEAPON_MAIN" then return {"WEAPON_MAIN"} end
        if kind=="WEAPON_OFF" then
            if setup=="onehand" then return {} end
            local loc=equipLoc(id)
            if setup=="dualwield" and (loc=="INVTYPE_SHIELD" or loc=="INVTYPE_HOLDABLE") then return {} end
            return {"WEAPON_OFF"}
        end
        if setup=="dualwield" then return {"WEAPON_MAIN","WEAPON_OFF"} end
        return {"WEAPON_MAIN"}
    end
    return {F.slot(id)}
end

local function better(a,b)
    if a.score~=b.score then return a.score>b.score end
    if a.gain~=b.gain then return a.gain>b.gain end
    return a.id<b.id
end

local function scorePools(options,pending,waiting)
    local pools,top,tokens={},{},{}
    local minimum=threshold()
    for _,id in ipairs(poolIDs(options.raid)) do
        local kind=F.kind(id)
        local slots=hands(id,kind,options.setup)
        if #slots>0 then
            local loading={}
            local query,value,plus,bis,inHand=rate(id,options.line,loading,true)
            local off
            if query and kind=="ONE" and #slots==2 then
                local offLoading
                off,offLoading=score(query,true,options.line)
                if offLoading then loading[query]=true end
            end
            local wait=false
            for q in pairs(loading) do pending[q]=true wait=true end
            -- Unfinished items join the plan once loaded or after the timeout.
            if query and (not wait or not waiting) then
                if tokenSlot[id] then
                    tokens[#tokens+1]={id=id,query=query,score=value,gain=plus,slot=slots[1],group=slots[1],bis=bis}
                end
                for i,slot in ipairs(slots) do
                    local rating=value
                    if i==2 then rating=off end
                    if rating then
                        local group=kind=="TWO" and "TWO" or slot
                        top[group]=math.max(top[group] or 0,rating)
                        local wanted=rating>0
                        if options.upgrades then wanted=plus>=minimum end
                        -- A Best in slot piece stays wanted even when it is a loss
                        -- on its own (a set started one piece at a time), unless worn.
                        local slotBis=bisIn(bis,inHand,slot)
                        if slotBis then wanted=not (options.upgrades and plus==0) end
                        if wanted then
                            pools[group]=pools[group] or {}
                            table.insert(pools[group],{id=id,query=query,score=rating,gain=plus,slot=slot,group=group,bis=slotBis})
                        end
                    end
                end
            end
        end
    end
    -- The quest pays out once: only the best reward competes for a place.
    local best
    for _,pool in pairs(pools) do
        for _,c in ipairs(pool) do
            if F.questReward[c.id] and not (options.skip and options.skip[c.id])
                and (not best or c.gain>best.gain or c.gain==best.gain and better(c,best)) then best=c end
        end
    end
    for _,pool in pairs(pools) do
        for i=#pool,1,-1 do
            if F.questReward[pool[i].id] and pool[i]~=best then table.remove(pool,i) end
        end
        table.sort(pool,better)
    end
    return pools,top,tokens
end

-- A held setup compares the best staff with the best pair.
local function groupOrder(pools,setup,p)
    local function best(group) return pools[group] and pools[group][1] and pools[group][1].score or 0 end
    local twoFirst=best("TWO")>best("WEAPON_MAIN")+best("WEAPON_OFF")
    if setup=="held" and p==2 then twoFirst=not twoFirst end
    local order={}
    for _,slot in ipairs(SLOTS) do
        if slot=="WEAPON_MAIN" and twoFirst then order[#order+1]="TWO" end
        order[#order+1]=slot
        if slot=="WEAPON_OFF" and not twoFirst then order[#order+1]="TWO" end
    end
    return order
end

local function placeRow(rows,sim,used,c,p)
    used[c.id]=true
    local head=put(sim,c.id,c.slot,p)
    rows[#rows+1]={id=c.id,query=c.query,score=c.score,gain=c.gain,slot=c.slot,group=c.group,p=p,head=head}
end

-- The public API gives no Best in slot set and no set bonus values, so the
-- player says how many set pieces it takes. They are the class tokens that
-- give up the least against the best item of their slot.
local function setPicks(tokens,top,count)
    local order={}
    for _,c in ipairs(tokens) do order[#order+1]=c end
    table.sort(order,function(a,b)
        local x,y=top[a.group]-a.score,top[b.group]-b.score
        if x~=y then return x<y end
        return better(a,b)
    end)
    for i=#order,(count or 0)+1,-1 do order[i]=nil end
    return order
end

local function allocateScore(pools,top,base,options,overrides,picks)
    local sim,used,rows=copy(base),{},{}
    local fixed={}
    for id in pairs(overrides) do fixed[#fixed+1]=id end
    table.sort(fixed)
    for _,id in ipairs(fixed) do
        local o=overrides[id]
        for _,pool in ipairs({pools[o.group] or {},picks}) do
            for _,c in ipairs(pool) do
                if c.id==id and c.group==o.group and not used[id] and not sim[id]
                    and fits(sim,id,c.slot,o.p) then
                    placeRow(rows,sim,used,c,o.p)
                end
            end
        end
    end
    for _,c in ipairs(picks) do
        if not used[c.id] and not sim[c.id] and #F.conflicts(sim,c.id,c.slot,1)==0 then
            placeRow(rows,sim,used,c,1)
        end
    end
    for p=1,options.depth do
        for _,group in ipairs(groupOrder(pools,options.setup,p)) do
            for _,c in ipairs(pools[group] or {}) do
                if not used[c.id] and not sim[c.id]
                    and (p==1 and c.bis or p>1 and (NO_CUTOFF[group] or c.score>=top[group]*CUTOFF))
                    and levelOK(c,c.slot,p)
                    and fits(sim,c.id,c.slot,p) then
                    placeRow(rows,sim,used,c,p)
                end
            end
        end
    end
    return rows,used
end

-- The player's own list keeps its order and has no quality cutoff.
local function listEntries(ids,options,pending)
    local entries,paired={},false
    for _,id in ipairs(ids) do paired=paired or F.questReward[id] end
    local wanted={}
    for _,id in ipairs(ids) do
        -- A listed reward brings the head itself.
        if not (paired and F.questHead[id]) then wanted[#wanted+1]=id end
    end
    for _,id in ipairs(wanted) do
        local kind=F.kind(id)
        local slots={F.slot(id)}
        if kind=="ONE" and options.setup=="dualwield" then slots[2]="WEAPON_OFF" end
        local query,value,plus,bis,inHand=rate(id,options.line,pending,true)
        entries[#entries+1]={id=id,query=query or id,score=value,gain=plus,slots=slots,bis=bis,hands=inHand,
            group=kind=="TWO" and "TWO" or slots[1],order=#entries+1}
    end
    return entries
end

local function allocateList(entries,base,options,overrides)
    local sim,used,rows=copy(base),{},{}
    local function try(c,slot,p)
        if used[c.id] or sim[c.id] or not fits(sim,c.id,slot,p) then return end
        placeRow(rows,sim,used,{id=c.id,query=c.query,score=c.score,gain=c.gain,slot=slot,
            group=c.group},p)
        rows[#rows].order=c.order
    end
    for _,c in ipairs(entries) do
        local o=overrides[c.id]
        if o then try(c,o.slot,o.p) end
    end
    for _,c in ipairs(entries) do
        for p=1,options.depth do
            for _,slot in ipairs(c.slots) do
                if (p>1 or bisIn(c.bis,c.hands,slot)) and levelOK(c,slot,p) then try(c,slot,p) end
            end
        end
    end
    return rows,used
end

-- options: source ("score" or a wish list), line, setup, raid, depth, mode,
-- upgrades, set (pieces that take P1), overrides, waiting, base (wishes to plan
-- around, instead of what the mode implies). Never writes to the wishlist.
function flb.plan(options)
    local pending,overrides={},options.overrides or {}
    flb.unreadable=false
    local base=options.base or (options.mode=="replace" and {} or F.me.wishlist)
    local rows,used,ideal,top,tokens
    local ignored=0
    if options.source=="score" then
        local pools
        pools,top,tokens=scorePools(options,pending,options.waiting)
        local picks=setPicks(tokens,top,options.set)
        rows,used=allocateScore(pools,top,base,options,overrides,picks)
        if options.mode~="replace" then ideal=allocateScore(pools,top,{},options,{},picks) end
    else
        local list
        for _,v in ipairs(flb.wishLists()) do if v.index==options.source then list=v end end
        local entries=listEntries(list and list.ids or {},options,pending)
        ignored=list and list.ignored or 0
        top={}
        for _,c in ipairs(entries) do
            if c.score then top[c.group]=math.max(top[c.group] or 0,c.score) end
        end
        rows,used=allocateList(entries,base,options,overrides)
        if options.mode~="replace" then ideal=allocateList(entries,{},options,{}) end
        -- Items with no free place at the chosen depth are still reported.
        for _,c in ipairs(entries) do
            local listed=used[c.id]
            for _,row in ipairs(ideal or {}) do listed=listed or row.id==c.id end
            if not listed then
                local wish=base[c.id]
                rows[#rows+1]={id=c.id,query=c.query,score=c.score,gain=c.gain,group=c.group,
                    slot=wish and wish.slot or c.slots[1],p=wish and wish.p or nil,
                    status=wish and "exists" or "full",order=c.order}
            end
        end
    end
    -- Show what an empty list would have taken and why it is not imported.
    for _,row in ipairs(ideal or {}) do
        if not used[row.id] then
            used[row.id]=true
            local wish=F.me.wishlist[row.id]
            row.status=wish and "exists" or "full"
            row.slot,row.p=wish and wish.slot or row.slot,wish and wish.p or nil
            rows[#rows+1]=row
        end
    end
    -- Set tokens count for the set bonus, which an item score leaves out:
    -- show the ones this plan passes over and why.
    for _,row in ipairs(tokens or {}) do
        if not used[row.id] then
            local wish=F.me.wishlist[row.id]
            if wish then row.status,row.slot,row.p="exists",wish.slot,wish.p
            elseif options.upgrades and row.gain<threshold() then row.status="noupgrade"
            else row.status="below" end
            rows[#rows+1]=row
        end
    end
    for _,row in ipairs(rows) do
        row.top=top[row.group]
        row.source=sourceTag(row.id,options.raid)
    end
    table.sort(rows,function(a,b)
        if a.slot~=b.slot then return SLOT_INDEX[a.slot]<SLOT_INDEX[b.slot] end
        if (a.status~=nil)~=(b.status~=nil) then return b.status~=nil end
        if a.p~=b.p then return (a.p or 4)<(b.p or 4) end
        if a.order and b.order then return a.order<b.order end
        if a.score~=b.score then return (a.score or 0)>(b.score or 0) end
        return a.id<b.id
    end)
    return {rows=rows,pending=pending,ignored=ignored,noBis=flb.unreadable and next(bisCache)==nil}
end

-- Moves one preview row to the next level that can hold it, swapping if full.
function flb.cycle(rows,row,mode,overrides)
    if row.status then return end
    local sim=mode=="replace" and {} or copy(F.me.wishlist)
    local byID={}
    for _,r in ipairs(rows) do
        if not r.status then sim[r.id]={slot=r.slot,p=r.p} byID[r.id]=r end
    end
    for _,r in ipairs(rows) do
        if not r.status and r.head then sim[r.head]={slot="OTHER",p=r.p} end
    end
    -- The head of a reward row moves with it; a head already wished stays put.
    local function headFits(trial,r,p)
        if not r.head then return true end
        local fixed=mode~="replace" and F.me.wishlist[r.head]
        if fixed then return p==fixed.p end
        trial[r.head]=nil
        if #F.conflicts(trial,r.head,"OTHER",p)>0 then return false end
        trial[r.head]={slot="OTHER",p=p}
        return true
    end
    local old=row.p
    for step=1,2 do
        local p=(old-1+step)%3+1
        local trial=copy(sim)
        trial[row.id]=nil
        if row.head then trial[row.head]=nil end
        local moved,possible={},true
        while possible do
            local conflicts=F.conflicts(trial,row.id,row.slot,p)
            if #conflicts==0 then break end
            local victim
            for _,id in ipairs(conflicts) do
                local r=byID[id]
                if r and (not victim or (r.score or 0)<(victim.score or 0)) then victim=r end
            end
            if victim then trial[victim.id]=nil moved[#moved+1]=victim
            else possible=false end
        end
        if possible then
            trial[row.id]={slot=row.slot,p=p}
            possible=headFits(trial,row,p)
            for _,r in ipairs(possible and moved or {}) do
                if #F.conflicts(trial,r.id,r.slot,old)>0 or not headFits(trial,r,old) then possible=false break end
                trial[r.id]={slot=r.slot,p=old}
            end
        end
        if possible then
            row.p=p
            overrides[row.id]={p=p,slot=row.slot,group=row.group}
            for _,r in ipairs(moved) do
                r.p=old
                overrides[r.id]={p=old,slot=r.slot,group=r.group}
            end
            return true
        end
    end
    return false
end

-- One transaction: the wishlist changes in place and F.changed runs once.
-- Wishes that Replace all would drop: everything the preview does not write back.
function flb.removed(rows,unchecked)
    local keep,count={},0
    for _,row in ipairs(rows) do
        if not row.status and not unchecked[row.id] then
            keep[row.id]=true
            if row.head then keep[row.head]=true end
        end
    end
    for id in pairs(F.me.wishlist) do
        if not keep[id] then count=count+1 end
    end
    return count
end

function flb.apply(rows,mode,unchecked)
    local chosen={}
    for _,row in ipairs(rows) do
        if not row.status and not (unchecked and unchecked[row.id]) then chosen[#chosen+1]=row end
    end
    local written={}
    if #chosen==0 then return 0,written end
    table.sort(chosen,function(a,b)
        if a.p~=b.p then return a.p<b.p end
        return a.id<b.id
    end)
    local list=F.me.wishlist
    if mode=="replace" then
        for id in pairs(list) do list[id]=nil end
    end
    local count=0
    for _,row in ipairs(chosen) do
        if not list[row.id] and F.wishable(row.id) and row.slot==F.slot(row.id,row.slot=="WEAPON_OFF")
            and fits(list,row.id,row.slot,row.p) then
            local had=list[F.head() or 0]
            local head=put(list,row.id,row.slot,row.p)
            written[row.id]={slot=row.slot,p=row.p,link=head}
            -- A head the player wished by hand stays theirs.
            if head and not had then written[head]={slot="OTHER",p=row.p,link=row.id} end
            count=count+1
        end
    end
    if count>0 or mode=="replace" then F.changed() end
    return count,written
end

-- Raid Browser badges: the main-spec gain, cached until FLB reports a change.
local cache,badgeLoading={},{}
function flb.invalidate() cache,badgeLoading,bisCache={},{},{} end

local function request(id)
    if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
end

function flb.badges()
    return flb.available() and (not RaidManagerForeverDB or RaidManagerForeverDB.flbBadges~=false)
end

function flb.upgrade(id)
    local value=cache[id]
    if value==nil then
        local pending={}
        local _,_,plus=rate(id,1,pending)
        value=plus and plus>=threshold() and plus or false
        if next(pending) then
            for q in pairs(pending) do
                if not badgeLoading[q] then badgeLoading[q]=true request(q) end
            end
        else cache[id]=value end
    end
    return value or nil
end

-- The set piece FLB would take from this token, nil until it can tell.
function flb.piece(id)
    if not flb.available() or not tokenSlot[id] then return end
    local pending={}
    local best=rate(id,1,pending)
    if next(pending) then
        for q in pairs(pending) do request(q) end
        return
    end
    return best
end

-- Preview window ------------------------------------------------------------
local session
local paint

local function alive()
    local H=F.hub
    return session and H and H.modalID==session.modal and H.overlay.frame:IsShown()
        and F.mainVisible()
end

local function compute()
    if session.options.source~="score" then
        local found
        for _,v in ipairs(flb.wishLists()) do found=found or v.index==session.options.source end
        if not found then session.options.source="score" end
    end
    session.options.waiting=not session.timedOut
    -- A tooltip left open would keep Best in slot from being read.
    GameTooltip:Hide()
    local plan=flb.plan(session.options)
    session.plan=plan
    local count=0
    for id in pairs(plan.pending) do
        count=count+1
        if not session.seen[id] then
            session.seen[id]=true
            session.total=session.total+1
            request(id)
        end
    end
    session.left=count
    if count==0 then session.deadline,session.timedOut=nil,false
    elseif not session.deadline then
        local current=session
        session.wait=session.wait+1
        local wait=session.wait
        session.deadline=true
        C_Timer.After(LOAD_TIMEOUT,function()
            if session~=current or current.wait~=wait or current.left==0 or not alive() then return end
            current.timedOut=true
            compute()
            paint()
        end)
    end
end

-- Changing a filter rebuilds the plan and drops manual edits.
local function restart()
    local o=session.options
    o.overrides,session.unchecked={},{}
    session.wait=session.wait+1
    session.deadline,session.timedOut=nil,false
    session.seen,session.total={},0
    session.menu=nil
    session.scrollTop=true
    compute()
    paint()
end

local scheduled=false
local function refreshPreview()
    if scheduled or not session then return end
    scheduled=true
    C_Timer.After(DEBOUNCE,function()
        scheduled=false
        if not alive() then return end
        local old
        for _,v in ipairs(session.lines) do
            if v.line==session.options.line then old=v end
        end
        session.lines=flb.specLines()
        local current=old and flb.findLine(old,session.lines) or session.lines[1]
        if current then session.options.line,session.options.setup=current.line,current.setup end
        compute()
        paint()
    end)
end

local subscribed
local function subscribe()
    local api=flb.api()
    if type(api)~="table" or subscribed==api then return end
    subscribed=api
    safeCall("OnChanged",function()
        flb.invalidate()
        refreshPreview()
        F.score.changed()
        F.refresh()
    end)
    if version()>=6 then
        safeCall("OnWishListChanged",function()
            if session and session.options.source~="score" then refreshPreview() end
        end)
    end
end
flb.subscribe=subscribe

local events=CreateFrame("Frame")
pcall(events.RegisterEvent,events,"GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent",function(_,_,id)
    if not F.me or not F.readable(id) then return end
    if session and session.seen[id] then refreshPreview() end
    if badgeLoading[id] then
        badgeLoading[id]=nil
        F.refresh()
    end
end)

local function sourceLabel(source,lists)
    for _,list in ipairs(lists) do
        if list.index==source then return T("flb_src_list"):format(list.name.." ("..#list.ids..")") end
    end
    return T("flb_src_score")
end

local function specLabel(v)
    -- FLB's own labels already start with the spec icon.
    local icon=v.icon and not v.label:find("|T",1,true) and "|T"..v.icon..":14|t " or ""
    local setup=v.setup and SETUPS[v.setup]
    return icon..v.label..(setup and " · "..setup or "")
end

local function drawMenu(m,x,w,entries)
    local height=math.min(#entries*26+8,300)
    local menu=m:scroll("flbMenu",x,70,w,height)
    local level=m.frame:GetFrameLevel()+20
    menu.viewport:SetFrameLevel(level)
    menu.frame:SetFrameLevel(level+1)
    menu.rail:SetFrameLevel(level+2)
    menu:box(0,0,menu.w,math.max(height,#entries*26+8),"popup"):EnableMouse(true)
    for i,entry in ipairs(entries) do
        menu:button(4,4+(i-1)*26,menu.w-8,24,entry.label,entry.pick,
            entry.on and "on" or "plain",nil,true)
    end
    menu:finish(#entries*26+8,0)
end

local function drawRow(list,row,y)
    local U,H=F.ui,F.hub
    local o=session.options
    local checked=not row.status and not session.unchecked[row.id]
    local box=list:button(6,y+4,18,18,"",not row.status and function()
        session.unchecked[row.id]=checked or nil
        paint()
    end or nil,checked and {"checked","checkMark"} or {"check","e2e8f0"})
    if checked then H.symbol(box,15,1,1,16,"checkMark") end
    list:button(30,y+3,32,20,row.p and "P"..row.p or "—",not row.status and function()
        flb.cycle(session.plan.rows,row,o.mode,o.overrides)
        paint()
    end or nil,{"badge",TIER_COLORS[row.p] or H.muted},nil,false,11)
    local tip=row.query
    local pic=list:get("image",68,y+3,20,20)
    pic:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(tip) or 134400)
    pic:SetTexCoord(.07,.93,.07,.93)
    pic:SetVertexColor(1,1,1)
    F.ThemeManager.mask(list.frame,pic)
    local data=F.englishItems[row.id]
    local name=U.color(flb.name(row.id),row.status and H.muted or QUALITY[data and data[4]] or "itemName")
    local title=list:button(86,y+1,310,24,name,function() end,"nav",nil,true,12)
    F.hub.still(title)
    title.enter=function()
        GameTooltip:SetOwner(title,"ANCHOR_CURSOR_RIGHT")
        GameTooltip:SetItemByID(tip)
        GameTooltip:Show()
    end
    title:SetScript("OnLeave",function() GameTooltip:Hide() end)
    list:label(402,y+1,170,24,row.source,H.muted,11)
    if row.status then
        local text=T("flb_status_"..row.status)
        if row.status=="below" then text=text:format(T("flb_depth_p"..o.depth)) end
        list:label(576,y+1,128,24,text,H.muted,11,false,"RIGHT")
    elseif row.gain and row.gain>0 then
        list:label(576,y+1,82,24,("+%.1f"):format(row.gain),"gain",12,true,"RIGHT")
        if row.score and row.top and row.top>0 then
            list:label(662,y+1,42,24,("%d%%"):format(math.floor(row.score/row.top*100+.5)),H.muted,10,false,"RIGHT")
        end
    else
        local value=row.score and ("%d"):format(math.floor(row.score+.5)) or "—"
        list:label(576,y+1,128,24,T("flb_score"):format(value),H.muted,11,false,"RIGHT")
    end
end

paint=function()
    local H=F.hub
    local o,plan=session.options,session.plan
    local lists,lines=flb.wishLists(),session.lines
    local m=H.modal(760,480,T("flb_modal_title"))
    session.modal=H.modalID
    local function toggle(key)
        return function()
            session.menu=session.menu~=key and key or nil
            paint()
        end
    end
    local function set(key,value)
        return function()
            if o[key]==value then return end
            o[key]=value
            restart()
        end
    end
    local listMode=o.source~="score"

    local function dropdown(x,w,value,key)
        local b=m:button(x,44,w,24,value,toggle(key),"plain",nil,true)
        H.symbol(b,11,w-22,4,16,H.gold)
    end
    dropdown(18,262,sourceLabel(o.source,lists),"source")
    local current=lines[1]
    for _,v in ipairs(lines) do if v.line==o.line then current=v end end
    if flb.supportsSpecLines() then
        dropdown(286,250,specLabel(current),"spec")
    else m:badge(286,44,250,24,specLabel(current),H.white) end
    if not listMode then
        dropdown(542,200,o.raid and o.raid.name or T("flb_all_raids"),"raid")
    end

    local x=18
    for i,w in ipairs({48,60,84}) do
        m:button(x,74,w,24,T("flb_depth_p"..i),set("depth",i),o.depth==i and "on" or "plain")
        x=x+w+2
    end
    x=240
    for _,mode in ipairs({"fill","replace"}) do
        m:button(x,74,116,24,T("flb_mode_"..mode),set("mode",mode),o.mode==mode and "on" or "plain")
        x=x+118
    end
    if not listMode then
        local check=m:button(496,77,18,18,"",set("upgrades",not o.upgrades),
            o.upgrades and {"checked","checkMark"} or {"check","e2e8f0"})
        if o.upgrades then H.symbol(check,15,1,1,16,"checkMark") end
        m:button(520,74,128,24,T("flb_upgrades_only"),set("upgrades",not o.upgrades),"nav",nil,true)
        local pieces=o.set==0 and "—" or o.set
        m:button(650,74,92,24,T("flb_set_pieces"):format(pieces),set("set",(o.set+2)%6),
            o.set>0 and "on" or "plain",nil,true)
    end

    m:box(14,104,732,310,"inset")
    local preview=m:scroll("flbPreview",18,108,724,302)
    local auto=F.flbsync.enabled()
    local function toggleAuto()
        F.flbsync.setEnabled(not auto)
        paint()
    end
    local autoBox=m:button(18,421,18,18,"",toggleAuto,auto and {"checked","checkMark"} or {"check","e2e8f0"})
    if auto then H.symbol(autoBox,15,1,1,16,"checkMark") end
    m:button(42,418,520,24,T("flb_auto_long"),toggleAuto,"nav",nil,true)
    local loading=session.left>0 and not session.timedOut
        and T("flb_loading"):format(session.total-session.left,session.total)
    local y,slot=0,nil
    local counts,selected={0,0,0},0
    for _,row in ipairs(plan.rows) do
        if row.slot~=slot then
            slot=row.slot
            preview:label(6,y,300,20,F.slotName(slot),H.gold,11,true)
            y=y+20
        end
        drawRow(preview,row,y)
        y=y+26
        if not row.status and not session.unchecked[row.id] then
            counts[row.p]=counts[row.p]+1
            selected=selected+1
        end
    end
    if #plan.rows==0 then
        preview:label(0,130,preview.w,30,loading or T("flb_empty"),H.muted,12,false,"CENTER")
    end
    preview:finish(y,session.scrollTop and 0 or nil)
    session.scrollTop=false

    local summary=("P1: %d   P2: %d   P3: %d"):format(counts[1],counts[2],counts[3])
    if listMode and plan.ignored>0 then
        summary=summary.."     "..T("flb_non_raid_skipped"):format(plan.ignored)
    end
    m:label(18,447,300,24,summary,H.white,12,true)
    local removed=o.mode=="replace" and flb.removed(plan.rows,session.unchecked) or 0
    -- Any change to what would be written asks for the confirmation again.
    local signature
    if removed>0 then
        local ids={removed}
        for _,row in ipairs(plan.rows) do
            if not row.status and not session.unchecked[row.id] then ids[#ids+1]=row.id..":"..row.p end
        end
        signature=table.concat(ids," ")
    end
    local confirmed=signature and session.confirm==signature
    if loading then m:label(312,447,200,24,loading,H.muted,11)
    elseif plan.noBis then m:label(312,447,200,24,T("flb_no_bis"),"negative",11)
    elseif removed>0 then m:label(312,447,200,24,T("flb_removes"):format(removed),"negative",11) end
    m:button(516,447,96,24,T("Cancel"),H.close,"plain")
    local apply=m:button(618,447,124,24,confirmed and T("flb_replace_confirm"):format(removed) or T("flb_apply"),function()
        if signature and not confirmed then
            session.confirm=signature
            paint()
            return
        end
        local _,written=flb.apply(session.plan.rows,o.mode,session.unchecked)
        F.flbsync.remember(o,session.lines,session.plan.rows,session.unchecked,written)
        session=nil
        H.close()
        F.refresh()
    end,confirmed and "bad" or "primary")
    -- With auto-sync on, an import that adds nothing still records the settings.
    -- Best in slot unknown: nothing to import by.
    apply:SetEnabled(not plan.noBis and (selected>0 or auto and o.mode=="fill" and #plan.rows>0))

    local entries={}
    if session.menu=="source" then
        entries[1]={label=T("flb_src_score"),on=not listMode,pick=set("source","score")}
        for _,list in ipairs(lists) do
            entries[#entries+1]={label=sourceLabel(list.index,lists),on=o.source==list.index,
                pick=set("source",list.index)}
        end
        drawMenu(m,18,262,entries)
    elseif session.menu=="spec" then
        for _,v in ipairs(lines) do
            entries[#entries+1]={label=specLabel(v),on=o.line==v.line,pick=function()
                o.line,o.setup=v.line,v.setup
                restart()
            end}
        end
        drawMenu(m,286,250,entries)
    elseif session.menu=="raid" and not listMode then
        entries[1]={label=T("flb_all_raids"),on=not o.raid,pick=function() o.raid=nil restart() end}
        for _,raid in ipairs(F.raids) do
            entries[#entries+1]={label=raid.name,on=o.raid==raid,pick=set("raid",raid)}
        end
        drawMenu(m,542,200,entries)
    end
end

function flb.previewOpen() return alive() and true or false end

-- What a freshly opened preview starts with.
flb.defaults={depth=3,upgrades=false}

function flb.open()
    if not flb.available() or not F.me then return end
    subscribe()
    local lines=flb.specLines()
    session={lines=lines,wait=0,left=0,total=0,seen={},unchecked={},
        options={source="score",line=lines[1].line,setup=lines[1].setup,depth=flb.defaults.depth,mode="fill",
            upgrades=flb.defaults.upgrades,set=0,overrides={}}}
    restart()
end
