local _,F=...
local G=F.guild

-- Which guild members are one player's characters. The account keeps its own list
-- in SavedVariables and every character publishes it in the optional field
-- `account` of its own WISHLIST record. Others believe a pair only when both
-- records name each other, so nobody can claim someone else's character.
local LIMIT=50
local account,claim

-- account.chars[name] is the guild key that character was last seen in, false once
-- it is in none, true while unknown.
function G.initAlts(root)
    account=type(root.account)=="table" and root.account or {}
    root.account=account
    account.chars=type(account.chars)=="table" and account.chars or {}
    -- Only this account's own logins write these tables, so they also name the
    -- characters played before alts were tracked.
    for _,store in ipairs({"tierBank","raidHistory","flbSync"}) do
        for name in pairs(type(root[store])=="table" and root[store] or {}) do
            if account.chars[name]==nil then account.chars[name]=true end
        end
    end
    -- Left by the Forever Leveling BiS import, which is gone; wishes it wrote stay.
    root.flbSync,root.flbBadges=nil,nil
    if account.chars[F.name]==nil then account.chars[F.name]=true end
    -- The first character is the main. `at` stays 0 until the player chooses, so a
    -- choice made anywhere beats this default.
    if type(account.main)~="string" then account.main,account.at=F.name,0 end
    account.at=tonumber(account.at) or 0
end

function G.trackAlts(complete)
    if not G.key then account.chars[F.name]=false return end
    for name,guild in pairs(account.chars) do
        if G.members[name] then account.chars[name]=G.key
        elseif complete and guild==G.key then account.chars[name]=false end
    end
end

function G.forgetAlt(name)
    if account.chars[name]==G.key then account.chars[name]=false end
end

-- This account's characters in the current guild. Offline ones missing from a
-- partial roster scan stay listed.
local function ownChars()
    local list,set={},{}
    for name,guild in pairs(account.chars) do
        if G.key and guild==G.key then list[#list+1]=name end
    end
    table.sort(list,function(a,b)
        local x,y=a==account.main or a==F.name,b==account.main or b==F.name
        if x~=y then return x end
        return a<b
    end)
    while #list>LIMIT do table.remove(list) end
    table.sort(list)
    for _,name in ipairs(list) do set[name]=true end
    return list,set
end

-- The field for this character's record. A lone character publishes nothing.
function G.accountLink()
    local list,set=ownChars()
    if #list<2 then return end
    return {main=set[account.main] and account.main or nil,at=account.at,chars=list}
end

function G.accountPublished(published)
    local mine=G.accountLink()
    if not mine or type(published)~="table" or type(published.chars)~="table" then return mine==published end
    return mine.main==published.main and mine.at==published.at
        and table.concat(mine.chars,"\n")==table.concat(published.chars,"\n")
end

-- The account's characters from an imported copy of our own record (Restore.lua): this PC
-- may never have seen them. Only names in this guild; the main unless one was chosen here.
function G.restoreAlts(published)
    local a=claim({account=published})
    if not a or not a.set[F.name] then return end
    for name in pairs(a.set) do
        if G.members[name] and not account.chars[name] then account.chars[name]=G.key end
    end
    if a.main and G.members[a.main] and (a.at>account.at or account.at==0) then account.main,account.at=a.main,a.at end
end

function G.mainName() return account.main end

function G.makeMain()
    account.main,account.at=F.name,math.max(GetServerTime(),account.at+1)
    G.profile("PROFILE_UPD")
    G.refresh()
end

-- A field written by another player: anything malformed is ignored.
function claim(record)
    local a=type(record)=="table" and record.account
    if type(a)~="table" or type(a.chars)~="table" then return end
    local set={}
    for i=1,LIMIT do
        local name=a.chars[i]
        if type(name)~="string" then break end
        set[name]=true
    end
    local at=type(a.at)=="number" and a.at>=0 and a.at<=GetServerTime()+300 and a.at or 0
    return {set=set,at=at,main=type(a.main)=="string" and set[a.main] and a.main or nil}
end

-- { main name = sorted names of the other characters } among current members.
function G.alts()
    local links={}
    for name,record in pairs(G.db.WISHLIST) do
        if G.members[name] then links[name]=claim(record) end
    end
    -- Our own account needs no proof, published or not.
    local own,mine=ownChars()
    if #own>1 then
        for _,name in ipairs(own) do
            if G.members[name] then
                local link=links[name] or {set={},at=-1}
                for other in pairs(mine) do link.set[other]=true end
                -- A main from another guild says nothing here: the records decide,
                -- as they do for everyone else.
                if mine[account.main] and account.at>=link.at then
                    link.at,link.main=account.at,account.main
                end
                links[name]=link
            end
        end
    end
    local result,seen={},{}
    for _,first in ipairs(G.sorted(links)) do
        if not seen[first] then
            seen[first]=true
            local group,inside,i={first},{[first]=true},1
            while group[i] do
                local a=group[i]
                for b in pairs(links[a].set) do
                    if not seen[b] and links[b] and links[b].set[a] then
                        seen[b],inside[b]=true,true
                        group[#group+1]=b
                    end
                end
                i=i+1
            end
            if #group>1 then
                table.sort(group)
                -- The newest choice whose character is here wins, the same for everyone.
                local main,at
                for _,name in ipairs(group) do
                    local link=links[name]
                    if link.main and inside[link.main]
                        and (not main or link.at>at or link.at==at and link.main<main) then
                        main,at=link.main,link.at
                    end
                end
                main=main or group[1]
                local others={}
                for _,name in ipairs(group) do
                    if name~=main then others[#others+1]=name end
                end
                result[main]=others
            end
        end
    end
    return result
end
