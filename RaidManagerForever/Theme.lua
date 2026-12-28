local _,F=...
-- One layout, many themes. This file owns every colour of the addon; UI modules only
-- name a variant or a colour role. Nothing here may move or resize a skinned frame.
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

-- Colours that do not depend on the built-in skin. A skin or a theme may override any of them.
local common={
    cardHoverGlow="99b3f2",resizeGrip="495977",resizeGripHot="f5d77f",shadeBg="030406",glyphMuted="94a3b8",
    checkBg="141926",checkBorder="333f5c",checkedBg="d4af37",checkedBorder="fff0b3",checkMark="0b0e16",
    noteShade="000000",teamWarn="fcd34d",itemName="c084fc",statText="52dbaa",pickerGlyph="f5d77f",
    roleTankText="7dd3fc",roleTankBg="0c2c43",roleTankBorder="22618a",
    roleHealText="6ee7b7",roleHealBg="0a3029",roleHealBorder="176451",
    roleMddText="fcd34d",roleMddBg="352310",roleMddBorder="885521",
    roleRddText="e8a9ff",roleRddBg="321738",roleRddBorder="74347d",
    roleOffBg="1c2637",roleOffBorder="394963",
    cls_WARRIOR="c79c6e",cls_MAGE="3fc7eb",cls_HUNTER="abd473",cls_ROGUE="fff569",cls_DRUID="ff7d0a",
    cls_PRIEST="ffffff",cls_PALADIN="f58cba",cls_WARLOCK="9898ff",cls_SHAMAN="3a78ff",
    ring_WARRIOR="b8743a",ring_MAGE="00c8ff",ring_HUNTER="8fd62a",ring_ROGUE="ffe800",ring_DRUID="ff7a00",
    ring_PRIEST="ffffff",ring_PALADIN="ff4fa3",ring_WARLOCK="8a4dff",ring_SHAMAN="1f6bff",
    -- Item names: the client's own quality colours.
    quality0="9d9d9d",quality1="ffffff",quality2="1eff00",quality3="0070dd",quality4="a335ee",quality5="ff8000",
    qualityBg_COMMON="141a25",qualityBorder_COMMON="475569",qualityBg_UNCOMMON="0d241c",qualityBorder_UNCOMMON="22824a",
    qualityBg_RARE="101f39",qualityBorder_RARE="295fac",qualityBg_EPIC="241636",qualityBorder_EPIC="8945c3",
    bankUncommon="4ade80",bankRare="60a5fa",bankEpic="c084fc",bankEmpty="334155",
    slotEmptyBg="0e131e",slotEmptyBorder="1b2233",whisperBg="1b1628",whisperBorder="734471",whisperText="ff91ff",
    guideBg="4a3818",guideBorder="ffd75e",guideAccent="ffd75e",alertRing="ffd100",tipNote="ffd673",
    wishP1Bg="2b2310",wishP1Border="8a6d24",wishP2Bg="10222f",wishP2Border="2f6480",wishP3Bg="11251a",wishP3Border="2f7048",
    gain="4ade80",negative="fb7185",favorite="fb7185",live="77e2cf",onlineDot="6ee7b7",offlineDot="475569",
    calWeekendText="ebcc87",calTodayText="d4af37",
    sourceWorn="77e2cf",sourceBag="a5bfff",sourceToken="ffd36b",sourceBank="d5aaff",sourceLoot="ffa576",
    answerNeed="77e2cf",answerOffspec="a5bfff",balanceDown="ff8f8f",
    progressDone="4fb88a",progressTodo="3b3228",chartUnknown="6b655c",
    chatGuild="40ff40",chatClub="7dd3fc",chatBoth="fbbf24",chatWarn="ffb020",
    chatPrefix="ffd57a",chatLoot="77e2cf",chatLink="ffcf65",warnText="f59e0b",
}
-- Roles that take another role's colour until someone sets their own. Order matters.
local follows={
    {"hoverWash","btnHoverBorder"},{"pressWash","textAccent"},
    {"onBg","cardSelectedBg"},{"onBorder","cardSelectedBorder"},{"onText","textAccent"},
    {"softBorder","btnHoverBorder"},{"softText","textAccent"},
    {"goodBg","successBg"},{"goodBorder","successBorder"},{"goodText","success"},
    {"subtabText","textSecondary"},{"subtabBorder","btnBorder"},{"subtabActiveText","textAccent"},
    {"p1OnBg","onBg"},{"p1OnBorder","onBorder"},{"p2OnBg","onBg"},{"p2OnBorder","onBorder"},
    {"p3OnBg","onBg"},{"p3OnBorder","onBorder"},
    {"myStaticBg","staticOwnBg"},{"myStaticBorder","staticOwnBorder"},
    {"calDayBg","cardBg"},{"calDayBorder","cardBorder"},{"calDayText","textPrimary"},
    {"calSelectedBg","cardSelectedBg"},{"calSelectedBorder","cardSelectedBorder"},
    {"calTodayBg","rowAltBg"},{"calTodayBorder","cardBorder"},{"calTodayBadge","windowBg"},
    {"calOutsideBg","insetBg"},{"calOutsideBorder","divider"},{"calOutsideText","textMuted"},
    {"event10Bg","roleHealBg"},{"event10Border","roleHealBorder"},{"event10Text","roleHealText"},
    {"event20Bg","roleTankBg"},{"event20Border","roleTankBorder"},{"event20Text","roleTankText"},
    {"event40Bg","roleMddBg"},{"event40Border","roleMddBorder"},{"event40Text","roleMddText"},
    {"bankCommon","textPrimary"},{"roleOffText","textSecondary"},
    {"answerUpgrade","textHeading"},{"answerPass","textSecondary"},
}
M.follows=follows

-- Ready-made themes: a few seed colours spread over a built-in skin.
local function preset(base,c)
    return {base=base,colors={
        windowBg=c.window,windowBorder=c.edge,windowTopAccent=c.accent,windowInnerBorder=c.shadow,textureTint=c.tint,
        sidebarBg=c.side,sidebarBorder=c.line,headerBgTop=c.head,headerBgBottom=c.side,headerBorder=c.edge,
        panelBg=c.panel,panelBorder=c.line,insetBg=c.inset,inputBg=c.inset,inputBorder=c.line,divider=c.line,
        popupBg=c.panel,modalBorder=c.edge,cardBg=c.card,cardBorder=c.line,cardSelectedBg=c.picked,
        cardSelectedBorder=c.accent,rowAltBg=c.panel,cardHoverGlow=c.glow,
        tabBg=c.side,tabActiveBg=c.picked,tabAccentBar=c.accent,tabText=c.sub,tabActiveText=c.text,
        subtabBg=c.card,subtabActiveBg=c.picked,subtabActiveLine=c.accent,
        btnBgTop=c.btnTop,btnBgBottom=c.btnBottom,btnBorder=c.btnEdge,btnHoverBorder=c.hover,btnText=c.text,
        btnDisabledBg=c.inset,btnDisabledText=c.muted,
        primaryTop=c.mainTop,primaryBottom=c.mainBottom,primaryBorder=c.accent,primaryHoverBorder=c.bright,
        primaryText=c.mainText,
        scrollTrack=c.inset,scrollThumb=c.btnEdge,
        textPrimary=c.text,textSecondary=c.sub,textMuted=c.muted,textHeading=c.heading,textAccent=c.accent,
    }}
end
local presets={
    frost=preset("hybrid",{window="0d131a",edge="4a7ea8",shadow="05090d",tint="27405a",side="0a1016",line="24384a",
        head="16232f",panel="121c26",inset="0a1118",card="162230",picked="1a3348",accent="7cd4f7",bright="c5ecff",
        glow="7cd4f7",sub="9db6c9",muted="66798a",text="e6f4ff",heading="a6e0fa",btnTop="1c2c3c",btnBottom="121d29",
        btnEdge="345a78",hover="6fb8e0",mainTop="1f5f8b",mainBottom="123c5c",mainText="eaf8ff"}),
    fel=preset("hybrid",{window="0e1209",edge="5d7f2c",shadow="060804",tint="2f4420",side="0a0d07",line="2c3a1c",
        head="192112",panel="141a0e",inset="0b0f07",card="1a2212",picked="2a3816",accent="a8e63a",bright="d8ff8a",
        glow="a8e63a",sub="aeba9a",muted="727c60",text="edf5df",heading="bdea6a",btnTop="222c17",btnBottom="161d0e",
        btnEdge="4c6428",hover="8cc234",mainTop="3f6b16",mainBottom="28460d",mainText="f1ffd9"}),
    crimson=preset("hybrid",{window="160c0c",edge="8f3b2f",shadow="0a0404",tint="4a2320",side="100808",line="432320",
        head="241211",panel="1c0f0f",inset="120909",card="231312",picked="3a1a14",accent="f08a4b",bright="ffbe8a",
        glow="f08a4b",sub="c3a69c",muted="87706a",text="f7e7e0",heading="f6a86a",btnTop="2e1918",btnBottom="1f100f",
        btnEdge="71352c",hover="d0643c",mainTop="8c2318",mainBottom="5c140e",mainText="fff0e6"}),
    alliance=preset("hybrid",{window="0b1020",edge="a98a3a",shadow="05070e",tint="27345c",side="080c18",line="28345a",
        head="141d38",panel="101830",inset="090e1c",card="152040",picked="23315c",accent="f2c14e",bright="ffe49a",
        glow="7ea2ff",sub="a9b6d6",muted="6d7896",text="eaf0ff",heading="ffd36b",btnTop="1b2a52",btnBottom="121c3a",
        btnEdge="3d5390",hover="c9a44a",mainTop="24479c",mainBottom="172e68",mainText="fff3cf"}),
    arcane=preset("modern",{window="100c1a",edge="4b3a78",shadow="080510",tint="ffffff",side="130f21",line="2e2450",
        head="18122b",panel="171128",inset="100c1d",card="1c1533",picked="2f2154",accent="b794ff",bright="ddcaff",
        glow="b794ff",sub="a99fc4",muted="746a92",text="efe9ff",heading="cdb3ff",btnTop="1f1739",btnBottom="1f1739",
        btnEdge="43346e",hover="8d6fd6",mainTop="8b5cf6",mainBottom="7a47ee",mainText="ffffff"}),
    contrast=preset("modern",{window="000000",edge="ffffff",shadow="000000",tint="ffffff",side="000000",line="8a8a8a",
        head="0a0a0a",panel="050505",inset="000000",card="0d0d0d",picked="33290a",accent="ffd800",bright="ffffff",
        glow="ffffff",sub="e6e6e6",muted="b0b0b0",text="ffffff",heading="ffe95c",btnTop="141414",btnBottom="141414",
        btnEdge="bdbdbd",hover="ffd800",mainTop="ffd800",mainBottom="ffd800",mainText="000000"}),
}
M.presets=presets
local order={"hybrid","modern","frost","fel","crimson","alliance","arcane","contrast"}

-- Account-wide themes of the player: {custom={[id]={name,base,colors}},seq=n}.
local store={custom={},seq=0}
local root
local function hexOf(value)
    return type(value)=="string" and value:match("^%x%x%x%x%x%x$") and value:lower() or nil
end
-- The built-in or ready-made theme an id stands on.
local function baseOf(id)
    local c=store.custom[id]
    if c then return c.base end
    return (themes[id] or presets[id]) and id or M.default
end
local function resolve(base,extra)
    local p={}
    local function add(t) for k,v in pairs(t) do p[k]=v end end
    add(common)
    local pre=presets[base]
    add(themes[pre and pre.base or base] or themes[M.default])
    if pre then add(pre.colors) end
    if extra then add(extra) end
    for _,f in ipairs(follows) do if p[f[1]]==nil then p[f[1]]=p[f[2]] end end
    return p
end
M.palette=resolve(M.default)
function M.isBuiltin(id) return themes[id]~=nil or presets[id]~=nil end
function M.exists(id) return M.isBuiltin(id) or store.custom[id]~=nil end
function M.custom() return store.custom[M.theme] end
-- Built-in first, then the player's own in the order they were made.
function M.list()
    local out,own={},{}
    for _,id in ipairs(order) do out[#out+1]={id=id} end
    for id,c in pairs(store.custom) do own[#own+1]={id=id,n=tonumber(id:match("%d+")) or 0,custom=true} end
    table.sort(own,function(a,b) return a.n<b.n end)
    for _,c in ipairs(own) do out[#out+1]=c end
    return out
end
function M.name(id)
    local c=store.custom[id]
    return c and c.name or F.T("theme_"..id)
end
-- A token's colour in the current theme without the player's own change to it.
function M.stock(token) return resolve(baseOf(M.theme))[token] end
function M.overridden(token)
    local c=M.custom()
    return c and c.colors[token]~=nil or false
end
local function rebuild()
    local c=M.custom()
    M.palette=resolve(baseOf(M.theme),c and c.colors)
end
-- "|" would start a colour code, ";" separates the parts of an exported theme.
local function cleanName(name)
    name=tostring(name or ""):gsub("[|;%z\1-\31\127]",""):match("^%s*(.-)%s*$")
    -- At most 32 bytes, never half a letter.
    if #name>32 then
        local cut=32
        while cut>0 and (name:byte(cut+1) or 0)>=128 and (name:byte(cut+1) or 0)<192 do cut=cut-1 end
        name=name:sub(1,cut)
    end
    return name~="" and name or nil
end
local function keep()
    if root then root.themes=store end
end
local function add(name,base,colors)
    store.seq=store.seq+1
    local id="custom"..store.seq
    store.custom[id]={name=name,base=base,colors=colors}
    keep()
    return id
end
-- A new theme of the player's own, copied from any existing one.
function M.create(from,name)
    local c=store.custom[from]
    local colors={}
    for k,v in pairs(c and c.colors or {}) do colors[k]=v end
    name=cleanName(name) or cleanName(M.name(from).." 2")
    return add(name,baseOf(from),colors)
end
function M.rename(id,name)
    local c,clean=store.custom[id],cleanName(name)
    if not (c and clean) then return false end
    c.name=clean
    return true
end
function M.delete(id)
    local c=store.custom[id]
    if not c then return false end
    store.custom[id]=nil
    if M.theme==id then M.apply(c.base) end
    return true
end
-- nil returns the role to the theme's base colour.
function M.setColor(token,hex)
    local c=M.custom()
    if not c then return false end
    c.colors[token]=hex and hexOf(hex) or nil
    rebuild()
    return true
end
function M.resetColors()
    local c=M.custom()
    if not c then return false end
    c.colors={}
    rebuild()
    return true
end
-- One line to paste to a friend: RMFT1;name;base;token=rrggbb,...
function M.export(id)
    local c=store.custom[id]
    local colors=c and c.colors or {}
    local keys,parts={},{}
    for k in pairs(colors) do keys[#keys+1]=k end
    table.sort(keys)
    for _,k in ipairs(keys) do parts[#parts+1]=k.."="..colors[k] end
    return "RMFT1;"..cleanName(M.name(id))..";"..baseOf(id)..";"..table.concat(parts,",")
end
-- Unknown roles and broken colours are skipped, so a line from another version still loads.
function M.import(line)
    local name,base,list=tostring(line or ""):match("^%s*RMFT1;([^;]*);([%a]+);([%w_=,]*)%s*$")
    name=name and cleanName(name)
    if not (name and (themes[base] or presets[base])) then return end
    local known,colors=resolve(base),{}
    for token,hex in list:gmatch("([%w_]+)=(%x+)") do
        if known[token] and hexOf(known[token]) then colors[token]=hexOf(hex) end
    end
    return add(name,base,colors)
end
-- Saved data is the player's: a broken entry is dropped from what is used, not fatal.
local function loadStore(saved)
    local out={custom={},seq=0}
    if type(saved)~="table" or type(saved.custom)~="table" then return out end
    out.seq=tonumber(saved.seq) or 0
    for id,c in pairs(saved.custom) do
        if type(id)=="string" and type(c)=="table" then
            local colors={}
            for k,v in pairs(type(c.colors)=="table" and c.colors or {}) do colors[k]=hexOf(v) end
            out.custom[id]={name=cleanName(c.name) or id,
                base=(themes[c.base] or presets[c.base]) and c.base or M.default,colors=colors}
            out.seq=math.max(out.seq,tonumber(id:match("%d+")) or 0)
        end
    end
    return out
end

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
    myStatic={"myStaticBg","myStaticBorder"},
    myStaticSelected={"myStaticBg","cardSelectedBorder"},
    badge={"btnBg","inputBorder"},
    badgeGold={"btnBg","btnHoverBorder"},
    badgeAccent={"windowBg","cardSelectedBorder"},
    scrollTrack={"scrollTrack","scrollTrack",thin=true},
    scrollThumb={"scrollThumb","scrollThumb",thin=true},
    shade={"windowBg","windowBg"},
    calDay={"calDayBg","calDayBorder",text="calDayText",button=true},
    calSelected={"calSelectedBg","calSelectedBorder"},
    calToday={"calTodayBg","calTodayBorder"},
    calOutside={"calOutsideBg","calOutsideBorder",text="calOutsideText",button=true},
    calBadge={"calTodayBadge","calSelectedBorder"},
    swatch={"windowBg","btnBorder"},
    dim={"shadeBg","shadeBg",alpha=.8},
    alert={"alertRing","alertRing"},
    -- The editor shows these states without the mouse.
    demoHover={"btnBgTop","btnHoverBorder",bottom="btnBgBottom",text="btnText",button=true},
    accentLine={"tabAccentBar","tabAccentBar"},
    chromeless={none=true},

    plain={"btnBgTop","btnBorder",bottom="btnBgBottom",text="btnText",button=true},
    soft={"btnBgTop","softBorder",bottom="btnBgBottom",text="softText",button=true},
    dark={"cardBg","cardBorder",text="textPrimary",button=true},
    on={"onBg","onBorder",text="onText",button=true},
    primary={"primaryTop","primaryBorder",bottom="primaryBottom",text="primaryText",button=true,
        hover="primaryHoverBorder"},
    good={"goodBg","goodBorder",text="goodText",button=true},
    goodActive={"goodBorder","goodText",text="textPrimary",button=true},
    bad={"dangerBg","dangerBorder",text="dangerText",button=true},
    badActive={"dangerBorder","danger",text="textPrimary",button=true},
    item={"cardBg","cardBorder",text="textSecondary",button=true},
    itemSelected={"cardSelectedBg","cardSelectedBorder",text="textAccent",button=true},
    nav={none=true,text="tabText",button=true},
    link={none=true,text="textAccent",button=true},
    tab={"tabBg","tabBg",text="tabText",button=true},
    tabActive={"tabActiveBg","tabActiveBg",text="tabActiveText",button=true,bar=true},
    subtab={"subtabBg","subtabBorder",text="subtabText",button=true},
    subtabActive={"subtabActiveBg","subtabBorder",text="subtabActiveText",button=true,line=true},
}
-- Roles, item quality and My Character cards: fill and edge tokens.
for name,c in pairs({
    role_TANK={"roleTankBg","roleTankBorder"},role_HEAL={"roleHealBg","roleHealBorder"},
    role_MDD={"roleMddBg","roleMddBorder"},role_RDD={"roleRddBg","roleRddBorder"},role_off={"roleOffBg","roleOffBorder"},
    quality_COMMON={"qualityBg_COMMON","qualityBorder_COMMON"},quality_UNCOMMON={"qualityBg_UNCOMMON","qualityBorder_UNCOMMON"},
    quality_RARE={"qualityBg_RARE","qualityBorder_RARE"},quality_EPIC={"qualityBg_EPIC","qualityBorder_EPIC"},
    slotEmpty={"slotEmptyBg","slotEmptyBorder"},whisper={"whisperBg","whisperBorder"},
    check={"checkBg","checkBorder"},checked={"checkedBg","checkedBorder"},
}) do c.button=true variants[name]=c end
-- Tinted by a wish priority: a My Character card whose worn item is wished, a
-- wished row of Raid Browser and a drop somebody needs in Raid Loot.
-- The guide's card stands out from the window under it in every skin.
variants.guide={"guideBg","guideBorder"}
for p=1,3 do
    variants["wishP"..p]={"wishP"..p.."Bg","wishP"..p.."Border",button=true}
    variants["prio"..p]={"p"..p.."OnBg","p"..p.."OnBorder",text="onText",button=true}
end
for _,size in ipairs({10,20,40}) do
    variants["event"..size]={"event"..size.."Bg","event"..size.."Border",button=true}
end
-- Roster and member cards are tinted by class: a dark fill under a brighter edge.
local function tinted(hex,k)
    local r,g,b=tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255
    return ("%02x%02x%02x"):format(13+k*r,17+k*g,26+k*b)
end
for _,class in ipairs({"MAGE","ROGUE","HUNTER","WARRIOR","DRUID","PRIEST","SHAMAN","PALADIN","WARLOCK"}) do
    variants["class_"..class]={class="cls_"..class}
    variants["class_"..class.."_dim"]={class="cls_"..class,fill=12,edge=36}
end
local marks={selected="textPrimary",found="textHeading"}

-- Modules write the modern text palette; a skin may translate it.
local textTokens={["e2e8f0"]="textPrimary",["cbd5e1"]="textSecondary",["94a3b8"]="textSecondary",
    ["a8b6cd"]="textSecondary",["abbaca"]="textSecondary",["687792"]="textMuted",["69788f"]="textMuted",
    ["f5d77f"]="textHeading",["ffd681"]="textHeading"}

function M.tokens() return M.palette end
-- A role name or a written colour to the colour of the current theme.
function M.text(hex)
    local p=M.palette
    if p[hex] then return p[hex] end
    local key=textTokens[hex]
    return key and p[key] or hex
end
-- The colour role of a button variant's text.
function M.ink(variant)
    local v=variants[variant]
    return v and v.text or "textPrimary"
end
-- Whether a role differs from what the game itself would show.
function M.changed(token) return M.palette[token]~=common[token] end
-- A client item link keeps its own colour unless the theme changes that quality.
local qualityOf={}
for n=0,5 do qualityOf[common["quality"..n]]="quality"..n end
function M.itemLink(link)
    if type(link)~="string" then return link end
    return (link:gsub("|cff(%x%x%x%x%x%x)",function(hex)
        local token=qualityOf[hex:lower()]
        if token and M.changed(token) then return "|cff"..M.palette[token] end
    end))
end
-- The hex of an item quality: the theme's when changed, else the client's.
function M.quality(n)
    local token="quality"..n
    if not M.palette[token] then return end
    if M.changed(token) then return M.palette[token] end
    local c=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[n]
    return c and c.hex and c.hex:sub(-6) or M.palette[token]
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
    local t=M.palette
    f.roundThin,f.roundFixed,f.roundCorners=v.thin,v.round,v.corners
    watch(f)
    f.round=M.radius(f:GetWidth(),f:GetHeight(),v.thin)
    if f.round>0 and v.round then f.round=math.min(v.round,math.floor(f:GetHeight()/2)) end
    if not f.bg then
        f.bg=M.shape(f,"BACKGROUND")
        f.edges=M.shape(f,"BORDER",0,true)
    end
    f.bg:SetShown(not v.none)
    f.edges:SetShown(not v.none)
    local disabled=v.button and f.IsEnabled and f:IsEnabled()==false
    if not v.none then
        local top,edge,bottom
        if v.class then
            local hex=t[v.class]
            top,edge=tinted(hex,v.fill or 26),tinted(hex,v.edge or 74)
            bottom=top
        else top,edge,bottom=t[v[1]],t[v[2]],t[v.bottom or v[1]] end
        if disabled then top,bottom=t.btnDisabledBg,t.btnDisabledBg end
        if mark then edge=t[marks[mark]] end
        local alpha=type(v.alpha)=="number" and v.alpha or v.alpha and t[v.alpha] or 1
        f.bg:color(top,bottom,alpha)
        f.edges:color(edge,edge,type(v.alpha)=="number" and 0 or 1)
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
        local r,g,b=rgb(t.hoverWash)
        f.hover:SetColorTexture(r,g,b,.11)
        r,g,b=rgb(t.pressWash)
        f.press:SetColorTexture(r,g,b,.14)
        local glows=not v.none and not disabled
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

-- Painted parts that are not skinned widgets repaint themselves here.
local hooks={}
function M.onRestyle(fn) hooks[#hooks+1]=fn end
function M.restyle(colorsOnly)
    for f in pairs(M.widgets) do M.skin(f,f.variant,f.mark) end
    for line,style in pairs(M.fonts) do
        -- Setting a font again costs a frame hitch; a colour drag needs none.
        if not colorsOnly then F.ui.font(line,style[1],style[2],style[3]) end
        if line.tint then line:SetTextColor(rgb(M.text(line.tint))) end
    end
    for _,fn in ipairs(hooks) do fn() end
    -- Disabled buttons keep their own text colour.
    for f in pairs(M.widgets) do
        if f.label and f.IsEnabled and f:IsEnabled()==false then M.skin(f,f.variant,f.mark) end
    end
end

-- Saved values from the removed Blizzard theme become the default skin.
function M.load(settings,saved)
    root=saved
    store=loadStore(saved.themes)
    local theme=settings.uiTheme or saved.theme
    if not M.exists(theme) then theme=M.default end
    settings.uiTheme=theme
    M.theme=M.allowSwitch and theme or M.default
    rebuild()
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

-- "small", "normal" or "big". Normal is not stored, so older data needs no change.
function M.setTextSize(size)
    local settings=F.guild.settings
    size=size~="normal" and size or nil
    if settings.textSize==size then return end
    settings.textSize=size
    M.restyle()
    local H=F.hub
    if H.win then H.close() H.draw() end
    F.refresh()
    if F.shop then F.shop.refresh() end
end

-- Repaints everything written with a colour, after the palette changed in place.
function M.repaint()
    M.restyle(true)
    local H=F.hub
    if H.win then H.draw() end
    F.refresh()
    if F.shop then F.shop.refresh() end
end

-- Chooses a theme and recolours the widgets; the pages are left as drawn.
function M.use(theme)
    if not M.allowSwitch or theme==M.theme or not M.exists(theme) then return end
    M.theme=theme
    F.guild.settings.uiTheme=theme
    rebuild()
    M.restyle(true)
    return true
end
function M.apply(theme)
    if not M.use(theme) then return end
    local H=F.hub
    if H.win then H.close() H.draw() end
    F.refresh()
    if F.shop then F.shop.refresh() end
end
