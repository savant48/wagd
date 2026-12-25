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
    header={"headerBgTop","headerBorder",bottom="headerBgBottom"},
    sidebar={"sidebarBg","sidebarBorder",alpha="sidebarAlpha",tex="sidebar"},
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
    scrollTrack={"scrollTrack","scrollTrack"},
    scrollThumb={"scrollThumb","scrollThumb"},
    shade={"windowBg","windowBg"},
    accentLine={"tabAccentBar","tabAccentBar"},
    chromeless={none=true},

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
for name,c in pairs({wishP1={"2b2310","8a6d24"},wishP2={"10222f","2f6480"},wishP3={"11251a","2f7048"}}) do
    variants[name]={fixed=c}
end
-- Roster columns are tinted by class: a dark fill under a brighter edge.
for class,hex in pairs({MAGE="3fc7eb",ROGUE="fff569",HUNTER="abd473",WARRIOR="c79c6e",DRUID="ff7d0a",
    PRIEST="ffffff",SHAMAN="489afc",PALADIN="f58cba",WARLOCK="9898ff"}) do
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
local sides={{"TOPLEFT","TOPRIGHT"},{"BOTTOMLEFT","BOTTOMRIGHT"},{"TOPLEFT","BOTTOMLEFT"},{"TOPRIGHT","BOTTOMRIGHT"}}
local function lines(f,layer,inset)
    local out={}
    for i,a in ipairs(sides) do
        local edge=f:CreateTexture(nil,layer)
        for j=1,2 do
            local x=a[j]:find("LEFT") and inset or -inset
            local y=a[j]:find("TOP") and -inset or inset
            edge:SetPoint(a[j],f,a[j],x,y)
        end
        if i<3 then edge:SetHeight(1) else edge:SetWidth(1) end
        out[i]=edge
    end
    return out
end
-- One-sided strip used for the window accent, the tab bar and the sub-tab line.
local function strip(f,key,layer,from,to,size,vertical,inset)
    local t=f[key]
    if not t then
        t=f:CreateTexture(nil,layer)
        t:SetPoint(from,f,from,inset,-inset)
        t:SetPoint(to,f,to,-inset,-inset)
        if vertical then t:SetWidth(size) else t:SetHeight(size) end
        f[key]=t
    end
    return t
end
local function set(list,shown) for _,t in ipairs(list or {}) do t:SetShown(shown) end end

function M.skin(f,variant,mark)
    variant=variant or f.variant or "panel"
    local v=variants[variant]
    if not v then variant,v="panel",variants.panel end
    M.widgets[f]=true
    f.variant,f.mark=variant,mark
    local t=themes[M.theme]
    if not f.bg then
        f.bg=f:CreateTexture(nil,"BACKGROUND")
        f.bg:SetAllPoints()
        f.edges=lines(f,"BORDER",0)
    end
    f.bg:SetShown(not v.none)
    set(f.edges,not v.none)
    local disabled=v.button and f.IsEnabled and f:IsEnabled()==false
    if not v.none then
        local top,edge,bottom
        if v.fixed then top,edge,bottom=v.fixed[1],v.fixed[2],v.fixed[1]
        else top,edge,bottom=t[v[1]],t[v[2]],t[v.bottom or v[1]] end
        if disabled then top,bottom=t.btnDisabledBg,t.btnDisabledBg end
        if mark then edge=t[marks[mark]] end
        paint(f.bg,top,bottom,v.alpha and t[v.alpha] or 1)
        for _,line in ipairs(f.edges) do paint(line,edge,edge,1) end
    end

    -- Decorations are created when a skin first needs them and hidden otherwise.
    local texture=v.tex and t[v.tex.."Tex"]
    if texture and not f.grain then
        f.grain=f:CreateTexture(nil,"BACKGROUND",nil,1)
        f.grain:SetAllPoints()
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
    if inner and not f.inner then f.inner=lines(f,"ARTWORK",1) end
    set(f.inner,inner and true or false)
    if inner then for _,line in ipairs(f.inner) do paint(line,inner,inner,1) end end

    local accent=v.accent and t[v.accent]
    if accent then strip(f,"accent","ARTWORK","TOPLEFT","TOPRIGHT",1,false,1) end
    if f.accent then
        f.accent:SetShown(accent and true or false)
        if accent then paint(f.accent,accent,accent,.55) end
    end
    if v.bar then strip(f,"bar","ARTWORK","TOPLEFT","BOTTOMLEFT",3,true,0) end
    if f.bar then
        f.bar:SetShown(v.bar or false)
        if v.bar then paint(f.bar,t.tabAccentBar,t.tabAccentBar,1) end
    end
    if v.line then strip(f,"underline","ARTWORK","BOTTOMLEFT","BOTTOMRIGHT",2,false,0) end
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
        local glows=not v.none and not disabled
        if glows and not f.glow then f.glow=lines(f,"HIGHLIGHT",0) end
        set(f.glow,glows)
        local edge=t[v.hover or "btnHoverBorder"]
        for _,line in ipairs(f.glow or {}) do paint(line,edge,edge,.8) end
    end
    if v.button and f.label then
        if disabled then f.label:SetTextColor(rgb(t.btnDisabledText))
        elseif f.label.tint then f.label:SetTextColor(rgb(M.text(f.label.tint))) end
    end
    if f.signed then
        local r,g,b=rgb(disabled and t.btnDisabledText or M.text(f.label.tint or "e2e8f0"))
        for _,line in ipairs(f.sign) do line:SetColorTexture(r,g,b,1) end
    end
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
end

function M.apply(theme)
    if not M.allowSwitch or theme==M.theme or not themes[theme] then return end
    M.theme=theme
    F.guild.settings.uiTheme=theme
    M.restyle()
    local H=F.hub
    if H.win then H.close() H.draw() end
    F.refresh()
end
