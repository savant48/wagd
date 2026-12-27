local _,F=...
-- One layout, several skins. This file owns every panel and button colour; UI modules
-- only name a variant. Nothing here may move or resize a skinned frame.
local M={widgets=setmetatable({},{__mode="k"}),fonts=setmetatable({},{__mode="k"}),
    theme="hybrid",default="hybrid",allowSwitch=true}
F.ThemeManager=M

local ROCK="Interface\\FrameGeneral\\UI-Background-Rock"
local themes={
    hybrid={
        windowBg="141210",windowBorder="8c6f3e",windowInnerBorder="090807",windowTopAccent="cfa856",
        windowTex=ROCK,windowTexAlpha=.22,windowAlpha=.96,textureTint="3a342e",
        sidebarBg="0e0c0b",sidebarBorder="4f3f27",sidebarTex=ROCK,sidebarTexAlpha=.12,sidebarAlpha=.98,
        headerBg="1a1714",headerBgTop="211d18",headerBgBottom="151210",headerBorder="6a5432",headerTexAlpha=0,
        panelBg="1b1815",panelBorder="3b3228",panelAlpha=.92,insetBg="110f0d",insetBorder="3e3429",
        cardBg="211d19",cardHoverBg="2b251f",cardSelectedBg="2d261b",cardBorder="3b3228",cardSelectedBorder="c8a04b",
        rowAltBg="1c1916",
        tabBg="0e0c0b",tabHoverBg="201b16",tabActiveBg="29221a",tabAccentBar="e3b852",tabText="b6a893",tabActiveText="f8efe0",
        subtabBg="1e1a16",subtabActiveBg="2d261b",subtabActiveLine="e3b852",
        btnBg="252019",btnBgTop="2c2620",btnBgBottom="1e1a16",btnHoverTop="383028",btnHoverBottom="27211c",
        btnPressedBg="181512",btnDisabledBg="181614",btnBorder="6b5638",btnHoverBorder="b8934a",
        btnText="efe6d5",btnDisabledText="6c6459",
        primaryTop="68251e",primaryBottom="471813",primaryHoverTop="7e2e25",primaryHoverBottom="591e18",
        primaryBorder="c99e44",primaryHoverBorder="ebc369",primaryText="fff4d9",
        dangerBg="4b1919",dangerHoverBg="632020",dangerBorder="9b3b3b",dangerText="f7c0b5",
        inputBg="110f0d",inputBorder="3e3429",inputFocusBorder="c8a04b",scrollTrack="110f0d",scrollThumb="6b5638",
        scrollThumbHover="b8934a",divider="3b3228",
        textPrimary="f0e8d8",textSecondary="b8aa95",textMuted="7d7365",textHeading="e4c16b",textAccent="e3b852",
        p1="fbbf24",p2="38bdf8",p3="4ade80",success="6ee7b7",warning="fbbf24",danger="fda4af",info="7dd3fc",
        staticOwnBg="142642",staticOwnBorder="3b6eb5",modalBorder="8c6f3e",
        successBg="142a20",successBorder="3f6b4a",popupBg="1d1a16",shadow=1,
    },
    modern={
        windowBg="0b0e16",windowBorder="293148",windowTexAlpha=0,windowAlpha=1,textureTint="ffffff",
        sidebarBg="0d111a",sidebarBorder="21283b",sidebarTexAlpha=0,sidebarAlpha=1,
        headerBg="10141f",headerBgTop="10141f",headerBgBottom="10141f",headerBorder="252d42",headerTexAlpha=0,
        panelBg="121621",panelBorder="262e42",panelAlpha=1,insetBg="0d111a",insetBorder="2b354f",
        cardBg="0e121b",cardHoverBg="161c2b",cardSelectedBg="221d12",cardBorder="242d42",cardSelectedBorder="d4af37",
        rowAltBg="101420",
        tabBg="0d111a",tabHoverBg="161c2b",tabActiveBg="241e12",tabAccentBar="d4af37",tabText="94a3b8",tabActiveText="f5d77f",
        subtabBg="121722",subtabActiveBg="262013",subtabActiveLine="d4af37",
        btnBg="121622",btnBgTop="121622",btnBgBottom="121622",btnHoverTop="1a2133",btnHoverBottom="1a2133",
        btnPressedBg="0d111a",btnDisabledBg="10131c",btnBorder="273047",btnHoverBorder="41506b",
        btnText="94a3b8",btnDisabledText="4b5568",
        primaryTop="d4af37",primaryBottom="d4af37",primaryHoverTop="e3c15a",primaryHoverBottom="e3c15a",
        primaryBorder="f8df8c",primaryHoverBorder="fff0b3",primaryText="100f09",
        dangerBg="351822",dangerHoverBg="4a2230",dangerBorder="763544",dangerText="fda4af",
        inputBg="0d111a",inputBorder="2b354f",inputFocusBorder="d4af37",scrollTrack="0b0e16",scrollThumb="41506b",
        scrollThumbHover="5a6c90",divider="252d42",
        textPrimary="e2e8f0",textSecondary="94a3b8",textMuted="687792",textHeading="f5d77f",textAccent="f5d77f",
        p1="fbbf24",p2="38bdf8",p3="4ade80",success="6ee7b7",warning="fbbf24",danger="fda4af",info="7dd3fc",
        staticOwnBg="142642",staticOwnBorder="3f73aa",modalBorder="876e33",
        successBg="0c3029",successBorder="166452",popupBg="141926",shadow=0,
    },
}
M.themes=themes

-- {background, border} token names plus optional gradient bottom, text and decorations.
local variants={
    window={"windowBg","windowBorder",alpha="windowAlpha",tex="window",inner="windowInnerBorder",accent="windowTopAccent"},
    -- The header and the sidebars lie on the window's own corners: same radius, those corners only.
    header={"headerBgTop","headerBorder",bottom="headerBgBottom",round=6,corners={TOPLEFT=true,TOPRIGHT=true}},
    sidebar={"sidebarBg","sidebarBorder",alpha="sidebarAlpha",tex="sidebar",round=6,corners={BOTTOMLEFT=true}},
    dock={"sidebarBg","sidebarBorder",alpha="sidebarAlpha",tex="sidebar",round=6,corners={BOTTOMRIGHT=true}},
    panel={"panelBg","panelBorder",alpha="panelAlpha"},
    popup={"popupBg","modalBorder"},
    modal={"popupBg","modalBorder",tex="window",inner="windowInnerBorder",accent="windowTopAccent"},
    inset={"insetBg","insetBorder"},
    input={"inputBg","inputBorder"},
    divider={"divider","divider"},
    card={"cardBg","cardBorder"},
    cardSelected={"cardSelectedBg","cardSelectedBorder"},
    cardAttention={"cardBg","cardSelectedBorder"},
    cardDim={"insetBg","divider"},
    rowAlt={"rowAltBg","cardBorder"},
    rowGuest={"cardSelectedBg","btnBorder"},
    myStatic={"staticOwnBg","staticOwnBorder"},
    myStaticSelected={"staticOwnBg","cardSelectedBorder"},
    badge={"btnBg","inputBorder"},
    badgeGold={"btnBg","btnHoverBorder"},
    badgeAccent={"windowBg","cardSelectedBorder"},
    scrollTrack={"scrollTrack","scrollTrack",thin=true},
    scrollThumb={"scrollThumb","scrollThumb",thin=true},
    shade={"windowBg","windowBg"},
    accentLine={"tabAccentBar","tabAccentBar"},
    chromeless={none=true},
    -- A round button: a disc of the edge colour under a smaller one of the fill.
    info={"btnBgTop","btnHoverBorder",text="textAccent",button=true,circle=true,round=99},

    plain={"btnBgTop","btnBorder",bottom="btnBgBottom",text="btnText",button=true},
    soft={"btnBgTop","btnHoverBorder",bottom="btnBgBottom",text="textAccent",button=true},
    dark={"cardBg","cardBorder",text="textPrimary",button=true},
    on={"cardSelectedBg","cardSelectedBorder",text="textAccent",button=true},
    primary={"primaryTop","primaryBorder",bottom="primaryBottom",text="primaryText",button=true,
        hover="primaryHoverBorder"},
    good={"successBg","successBorder",text="success",button=true},
    goodActive={"successBorder","success",text="textPrimary",button=true},
    bad={"dangerBg","dangerBorder",text="dangerText",button=true},
    badActive={"dangerBorder","danger",text="textPrimary",button=true},
    item={"cardBg","cardBorder",text="textSecondary",button=true},
    itemSelected={"cardSelectedBg","cardSelectedBorder",text="textAccent",button=true},
    itemMarked={"rowAltBg","btnHoverBorder",text="textPrimary",button=true},
    nav={none=true,text="tabText",button=true},
    link={none=true,text="textAccent",button=true},
    tab={"tabBg","tabBg",text="tabText",button=true},
    tabActive={"tabActiveBg","tabActiveBg",text="tabActiveText",button=true,bar=true},
    subtab={"subtabBg","btnBorder",text="textSecondary",button=true},
    subtabActive={"subtabActiveBg","btnBorder",text="textAccent",button=true,line=true},
}
-- Gameplay colours are the same in every skin.
for name,c in pairs({
    role_TANK={"0c2c43","22618a"},role_HEAL={"0a3029","176451"},role_MDD={"352310","885521"},
    role_RDD={"321738","74347d"},role_off={"1c2637","394963"},
    quality_COMMON={"141a25","475569"},quality_UNCOMMON={"0d241c","22824a"},
    quality_RARE={"101f39","295fac"},quality_EPIC={"241636","8945c3"},
    slotEmpty={"0e131e","1b2233"},whisper={"1b1628","734471"},
    check={"141926","333f5c"},checked={"d4af37","fff0b3"},
}) do variants[name]={fixed=c,button=true} end
-- A My Character card whose worn item is already wished, tinted by that priority.
-- The guide's card stands out from the window under it in every skin.
variants.guide={fixed={"4a3818","ffd75e"}}
for name,c in pairs({wishP1={"2b2310","8a6d24"},wishP2={"10222f","2f6480"},wishP3={"11251a","2f7048"}}) do
    variants[name]={fixed=c}
end
-- Roster columns are tinted by class: a dark fill under a brighter edge.
for class,hex in pairs({MAGE="3fc7eb",ROGUE="fff569",HUNTER="abd473",WARRIOR="c79c6e",DRUID="ff7d0a",
    PRIEST="ffffff",SHAMAN="3a78ff",PALADIN="f58cba",WARLOCK="9898ff"}) do
    local function shade(k)
        local r,g,b=tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255
        return ("%02x%02x%02x"):format(13+k*r,17+k*g,26+k*b)
    end
    variants["class_"..class]={fixed={shade(26),shade(74)}}
end
local marks={selected="textPrimary",found="textHeading"}

-- Modules write the modern text palette; a skin may translate it.
local textTokens={["e2e8f0"]="textPrimary",["cbd5e1"]="textSecondary",["94a3b8"]="textSecondary",
    ["a8b6cd"]="textSecondary",["abbaca"]="textSecondary",["687792"]="textMuted",["69788f"]="textMuted",
    ["f5d77f"]="textHeading",["ffd681"]="textHeading"}

function M.tokens() return themes[M.theme] end
function M.text(hex)
    local key=textTokens[hex]
    return key and themes[M.theme][key] or hex
end
-- The text colour a button variant asks for in the active skin.
function M.ink(variant)
    local v=variants[variant]
    return themes[M.theme][v and v.text or "textPrimary"]
end

local function rgb(hex) return F.ui.rgb(hex) end
-- Vertical gradient where the client supports it, flat colour otherwise.
local function paint(t,top,bottom,alpha)
    if t.graded then t:SetVertexColor(1,1,1,1) t.graded=nil end
    local r,g,b=rgb(top)
    if bottom~=top and t.SetGradient and CreateColor then
        local x,y,z=rgb(bottom)
        t:SetColorTexture(1,1,1,1)
        t:SetGradient("VERTICAL",CreateColor(x,y,z,alpha),CreateColor(r,g,b,alpha))
        t.graded=true
    else t:SetColorTexture(r,g,b,alpha) end
end
-- Rounded corners. The client has no such primitive: a shape is flat pieces plus
-- a small texture in each corner, so a fill never overlaps itself and a gradient runs
-- through it unbroken. Radii are layout units, before the window scale.
local MEDIA="Interface\\AddOns\\RaidManagerForever\\Media\\Round\\"
-- TexCoords mirror the one top-left corner texture into the other three.
local corners={
    {"TOPLEFT",1,-1,0,1,0,1},{"TOPRIGHT",-1,-1,1,0,0,1},
    {"BOTTOMLEFT",1,1,0,1,1,0},{"BOTTOMRIGHT",-1,1,1,0,1,0},
}

function M.radius(w,h,thin)
    if M.square then return 0 end
    local small=math.min(w or 0,h or 0)
    local r
    if thin or small<=6 then r=math.floor(small/2)
    elseif w>=600 and h>=300 then r=6
    else r=math.floor(small/3) r=math.min(r,4) end
    return r<2 and 0 or math.min(r,6)
end

local Shape={}
Shape.__index=Shape
local function place(t,a,x,y,b,u,v)
    t:ClearAllPoints()
    t:SetPoint(a,t.host,a,x,y)
    if b then t:SetPoint(b,t.host,b,u,v) end
end
-- One vertical gradient over the whole shape: each piece gets its own slice of it,
-- "from" and "to" being the piece's edges measured down from the top.
local function shade(t,top,bottom,alpha,from,to,textured)
    if t.graded then t:SetVertexColor(1,1,1,1) t.graded=nil end
    local r,g,b=F.ui.rgb(top)
    if bottom~=top and t.SetGradient and CreateColor then
        local x,y,z=F.ui.rgb(bottom)
        local function mix(k) return CreateColor(r+(x-r)*k,g+(y-g)*k,b+(z-b)*k,alpha) end
        if not textured then t:SetColorTexture(1,1,1,1) end
        t:SetGradient("VERTICAL",mix(to),mix(from))
        t.graded=true
    elseif textured then t:SetVertexColor(r,g,b,alpha) t.graded=true
    else t:SetColorTexture(r,g,b,alpha) end
end
function Shape:paint()
    if not self.top then return end
    local host,r=self.host,self.r
    local h=(host:GetHeight() or 0)-2*self.inset
    local k=(r>0 and h>0) and r/h or 0
    local top,bottom,alpha=self.top,self.bottom,self.alpha
    -- Every skin call ends here: repeating the same colours costs the client a frame hitch.
    local key=top..bottom..":"..alpha..":"..k
    if key==self.painted then return end
    self.painted=key
    if self.ring then
        for _,t in ipairs(self.lines) do shade(t,top,top,alpha) end
        for _,t in ipairs(self.corner) do if t.round then shade(t,top,top,alpha,0,1,true) end end
        return
    end
    shade(self.mid,top,bottom,alpha,k,1-k)
    shade(self.cap,top,bottom,alpha,0,k)
    shade(self.foot,top,bottom,alpha,1-k,1)
    for i,t in ipairs(self.corner) do
        shade(t,top,bottom,alpha,i<3 and 0 or 1-k,i<3 and k or 1,t.round)
    end
end
function Shape:SetColorTexture(r,g,b,a)
    local hex=("%02x%02x%02x"):format(r*255+.5,g*255+.5,b*255+.5)
    self:color(hex,hex,a or 1)
end
function Shape:color(top,bottom,alpha)
    self.top,self.bottom,self.alpha=top,bottom,alpha
    self:paint()
end
function Shape:layout()
    local f,i=self.host,self.inset
    local r=math.max(0,(f.round or 0)-i)
    if r<2 then r=0 end
    -- There is no ring texture above six; only a circle has a larger radius, and it draws none.
    if self.ring then r=math.min(r,6) end
    self.r=r
    local set=f.roundCorners
    local rounded={}
    for n,c in ipairs(corners) do rounded[n]=r>0 and (not set or set[c[1]]) and true or false end
    local tl,tr,bl,br=rounded[1],rounded[2],rounded[3],rounded[4]
    local w,h=(f:GetWidth() or 0)-2*i,(f:GetHeight() or 0)-2*i
    local shown=self.shown
    -- Anchors follow the frame by themselves: the pieces move only when one of these changes.
    local key=(shown and "s" or "h")..r..(tl and 1 or 0)..(tr and 1 or 0)..(bl and 1 or 0)..(br and 1 or 0)
        ..(w>2*r and "w" or "")..(h>2*r and "t" or "")
    if key==self.laid then return self:paint() end
    self.laid,self.painted=key,nil
    for n,c in ipairs(corners) do
        local t=self.corner[n]
        t.round=rounded[n]
        if t.round then
            t:SetTexture(MEDIA..(self.ring and "Rim"..r or "Fill"))
            t:SetTexCoord(c[4],c[5],c[6],c[7])
        end
        if r>0 then t:SetSize(r,r) place(t,c[1],c[2]*i,c[3]*i) end
        -- A square corner of a ring is covered by the two lines, which then run to it.
        t:SetShown(shown and r>0 and (t.round or not self.ring))
    end
    local function cut(on) return on and r or 0 end
    if self.ring then
        local top,bottom,left,right=self.lines[1],self.lines[2],self.lines[3],self.lines[4]
        place(top,"TOPLEFT",i+cut(tl),-i,"TOPRIGHT",-i-cut(tr),-i)
        place(bottom,"BOTTOMLEFT",i+cut(bl),i,"BOTTOMRIGHT",-i-cut(br),i)
        place(left,"TOPLEFT",i,-i-cut(tl),"BOTTOMLEFT",i,i+cut(bl))
        place(right,"TOPRIGHT",-i,-i-cut(tr),"BOTTOMRIGHT",-i,i+cut(br))
        top:SetHeight(1) bottom:SetHeight(1) left:SetWidth(1) right:SetWidth(1)
        for _,t in ipairs(self.lines) do t:SetShown(shown) end
    else
        place(self.mid,"TOPLEFT",i,-i-r,"BOTTOMRIGHT",-i,i+r)
        self.mid:SetShown(shown and (r==0 or h>2*r))
        if r>0 then
            place(self.cap,"TOPLEFT",i+r,-i,"TOPRIGHT",-i-r,-i)
            place(self.foot,"BOTTOMLEFT",i+r,i,"BOTTOMRIGHT",-i-r,i)
            self.cap:SetHeight(r) self.foot:SetHeight(r)
        end
        self.cap:SetShown(shown and r>0 and w>2*r)
        self.foot:SetShown(shown and r>0 and w>2*r)
    end
    self:paint()
end
function Shape:SetShown(shown)
    shown=shown and true or false
    if shown==self.shown then return end
    self.shown=shown
    self:layout()
end
function Shape:Show() self:SetShown(true) end
function Shape:Hide() self:SetShown(false) end
function Shape:IsShown() return self.shown end

-- Recompute the frame's radius from its size and lay every shape and strip out again.
function M.fit(f)
    f.round=M.radius(f:GetWidth(),f:GetHeight(),f.roundThin)
    if f.round>0 and f.roundFixed then f.round=math.min(f.roundFixed,math.floor(f:GetHeight()/2)) end
    for _,shape in ipairs(f.shapes or {}) do shape:layout() end
    local r=f.round
    if f.grain then
        -- Two units in clears a radius of six.
        local d=r>0 and 2 or 0
        f.grain:ClearAllPoints()
        f.grain:SetPoint("TOPLEFT",f,"TOPLEFT",d,-d)
        f.grain:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-d,d)
    end
    local function span(t,a,x,y,b,u,v)
        if not t then return end
        t:ClearAllPoints()
        t:SetPoint(a,f,a,x,y)
        t:SetPoint(b,f,b,u,v)
    end
    local side=math.max(1,math.ceil(r/2))
    span(f.accent,"TOPLEFT",side,-1,"TOPRIGHT",-side,-1)
    span(f.bar,"TOPLEFT",0,-r,"BOTTOMLEFT",0,r)
    span(f.underline,"BOTTOMLEFT",r,0,"BOTTOMRIGHT",-r,0)
end
local function watch(f)
    if f.shapes then return end
    f.shapes={}
    -- New media is unknown until the client restarts: everything stays square until then.
    if M.square==nil then
        local probe=f:CreateTexture(nil,"BACKGROUND")
        M.square=probe:SetTexture(MEDIA.."Fill")==false or probe:SetTexture(MEDIA.."Rim6")==false
        probe:Hide()
    end
    if f.HookScript then f:HookScript("OnSizeChanged",M.fit) end
end
-- A rounded fill, or with "ring" a one unit outline, following the frame's corners.
function M.shape(f,layer,inset,ring)
    watch(f)
    local s=setmetatable({host=f,inset=inset or 0,ring=ring,shown=true,corner={}},Shape)
    local function piece()
        local t=f:CreateTexture(nil,layer)
        t.host=f
        return t
    end
    for n=1,4 do s.corner[n]=piece() end
    if ring then s.lines={piece(),piece(),piece(),piece()}
    else s.mid,s.cap,s.foot=piece(),piece(),piece() end
    f.shapes[#f.shapes+1]=s
    if not f.round then f.round=M.radius(f:GetWidth(),f:GetHeight(),f.roundThin) end
    s:layout()
    return s
end
-- Item icons get their corners from a mask; a client without masks keeps them square.
function M.mask(owner,icon)
    if icon.roundMask or not (owner.CreateMaskTexture and icon.AddMaskTexture) then return end
    local mask=owner:CreateMaskTexture()
    if mask:SetTexture(MEDIA.."Mask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")==false then return end
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
    icon.roundMask=mask
end

-- Frames on one level share draw layers, and the client gives no order between
-- their pieces: a card's fill could cover a row or a badge lying on it, whole or
-- in part. Sublevels put each nesting depth above the one it lies on.
function M.raise(f,depth)
    local sub=math.min(depth,3)*2
    f.sub=sub
    local function move(shape,layer)
        if not shape then return end
        for _,list in ipairs({shape.corner,shape.lines or {shape.mid,shape.cap,shape.foot}}) do
            for _,t in ipairs(list) do
                if t.SetDrawLayer then t:SetDrawLayer(layer,sub) end
            end
        end
    end
    move(f.bg,"BACKGROUND")
    move(f.edges,"BORDER")
    if f.grain and f.grain.SetDrawLayer then f.grain:SetDrawLayer("BACKGROUND",sub+1) end
end

-- One-sided strip used for the window accent, the tab bar and the sub-tab line.
local function strip(f,key,layer,size,vertical)
    if f[key] then return end
    local t=f:CreateTexture(nil,layer)
    if vertical then t:SetWidth(size) else t:SetHeight(size) end
    f[key]=t
end

function M.skin(f,variant,mark)
    variant=variant or f.variant or "panel"
    local v=variants[variant]
    if not v then variant,v="panel",variants.panel end
    M.widgets[f]=true
    f.variant,f.mark=variant,mark
    local t=themes[M.theme]
    f.roundThin,f.roundFixed,f.roundCorners=v.thin,v.round,v.corners
    watch(f)
    f.round=M.radius(f:GetWidth(),f:GetHeight(),v.thin)
    if f.round>0 and v.round then f.round=math.min(v.round,math.floor(f:GetHeight()/2)) end
    if not f.bg then
        f.bg=M.shape(f,"BACKGROUND")
        f.edges=M.shape(f,"BORDER",0,true)
    end
    f.bg:SetShown(not v.none)
    f.edges:SetShown(not v.none and not v.circle)
    if v.circle and not f.core then f.core=M.shape(f,"BORDER",1) end
    if f.core then f.core:SetShown(v.circle or false) end
    local disabled=v.button and f.IsEnabled and f:IsEnabled()==false
    if not v.none then
        local top,edge,bottom
        if v.fixed then top,edge,bottom=v.fixed[1],v.fixed[2],v.fixed[1]
        else top,edge,bottom=t[v[1]],t[v[2]],t[v.bottom or v[1]] end
        if disabled then top,bottom=t.btnDisabledBg,t.btnDisabledBg end
        if mark then edge=t[marks[mark]] end
        f.bg:color(top,bottom,v.alpha and t[v.alpha] or 1)
        f.edges:color(edge,edge,1)
        if v.circle then f.bg:color(edge,edge,1) f.core:color(top,bottom,1) end
    end

    -- Decorations are created when a skin first needs them and hidden otherwise.
    local texture=v.tex and t[v.tex.."Tex"]
    if texture and not f.grain then
        f.grain=f:CreateTexture(nil,"BACKGROUND",nil,(f.sub or 0)+1)
    end
    if f.grain then
        local ok=texture and f.grain:SetTexture(texture,"REPEAT","REPEAT")~=false
        f.grain:SetShown(ok and true or false)
        if ok then
            if f.grain.SetHorizTile then f.grain:SetHorizTile(true) f.grain:SetVertTile(true) end
            if f.grain.SetDesaturated then f.grain:SetDesaturated(true) end
            local r,g,b=rgb(t.textureTint)
            f.grain:SetVertexColor(r,g,b,t[v.tex.."TexAlpha"])
        end
    end
    local inner=v.inner and t[v.inner]
    if inner and not f.inner then f.inner=M.shape(f,"ARTWORK",1,true) end
    if f.inner then f.inner:SetShown(inner and true or false) end
    if inner then f.inner:color(inner,inner,1) end

    local accent=v.accent and t[v.accent]
    if accent then strip(f,"accent","ARTWORK",1) end
    if f.accent then
        f.accent:SetShown(accent and true or false)
        if accent then paint(f.accent,accent,accent,.55) end
    end
    if v.bar then strip(f,"bar","ARTWORK",3,true) end
    if f.bar then
        f.bar:SetShown(v.bar or false)
        if v.bar then paint(f.bar,t.tabAccentBar,t.tabAccentBar,1) end
    end
    if v.line then strip(f,"underline","ARTWORK",2) end
    if f.underline then
        f.underline:SetShown(v.line or false)
        if v.line then paint(f.underline,t.subtabActiveLine,t.subtabActiveLine,1) end
    end

    -- Hover and press are engine layers, so no frame script gets replaced.
    if f.hover then
        local r,g,b=rgb(t.btnHoverBorder)
        f.hover:SetColorTexture(r,g,b,.11)
        r,g,b=rgb(t.textAccent)
        f.press:SetColorTexture(r,g,b,.14)
        local glows=not v.none and not v.circle and not disabled
        if glows and not f.glow then f.glow=M.shape(f,"HIGHLIGHT",0,true) end
        if f.glow then
            f.glow:SetShown(glows and true or false)
            local edge=t[v.hover or "btnHoverBorder"]
            f.glow:color(edge,edge,.8)
        end
    end
    if v.button and f.label then
        if disabled then f.label:SetTextColor(rgb(t.btnDisabledText))
        elseif f.label.tint then f.label:SetTextColor(rgb(M.text(f.label.tint))) end
    end
    if f.signed then
        local r,g,b=rgb(disabled and t.btnDisabledText or M.text(f.label.tint or "e2e8f0"))
        for _,line in ipairs(f.sign) do line:SetColorTexture(r,g,b,1) end
    end
    M.fit(f)
end

-- Named entry points for the widget kinds.
function M.skinSubTab(b,on) M.skin(b,on and "subtabActive" or "subtab") end
function M.skinScroll(rail,thumb) M.skin(rail,"scrollTrack") M.skin(thumb,"scrollThumb") end

function M.restyle()
    for f in pairs(M.widgets) do M.skin(f,f.variant,f.mark) end
    for line,style in pairs(M.fonts) do
        F.ui.font(line,style[1],style[2],style[3])
        if line.tint then line:SetTextColor(rgb(M.text(line.tint))) end
    end
    -- Disabled buttons keep their own text colour.
    for f in pairs(M.widgets) do
        if f.label and f.IsEnabled and f:IsEnabled()==false then M.skin(f,f.variant,f.mark) end
    end
end

-- Saved values from the removed Blizzard theme become the default skin.
function M.load(settings,root)
    local theme=settings.uiTheme or root.theme
    if not themes[theme] then theme=M.default end
    settings.uiTheme=theme
    M.theme=M.allowSwitch and theme or M.default
    M.face=settings.font
    M.restyle()
end

function M.setFace(face)
    if face==(M.face or F.ui.faces[1].key) then return end
    M.face,F.guild.settings.font=face,face
    M.restyle()
    local H=F.hub
    if H.win then H.close() H.draw() end
    F.refresh()
    if F.shop then F.shop.refresh() end
end

function M.apply(theme)
    if not M.allowSwitch or theme==M.theme or not themes[theme] then return end
    M.theme=theme
    F.guild.settings.uiTheme=theme
    M.restyle()
    local H=F.hub
    if H.win then H.close() H.draw() end
    F.refresh()
    if F.shop then F.shop.refresh() end
end
