-- Fictional data from the UI reference. Never shared with the live Wishlist tables.
local _, F = ...
local S = {}
F.samples = S
-- "mine" is the local player's side of the debt.
S.debts = {
    {other="Kerchuk Stormblade", mine="borrower", state="PENDING", amount=500000, comment="Flasks", age=3600},
    {other="Drunk Wolf", mine="lender", state="ACTIVE", amount=2500000, comment="Epic mount", age=86400},
    {other="Lyra Dawnwhisper", mine="lender", state="SENT", amount=1204500, comment="BoE", age=172800},
    {other="Persetron Ironward", mine="borrower", state="SETTLED", amount=800000, comment="Repairs", age=345600},
}
S.people = {
    {name="Savant Moltenmind", classID="MAGE", spec="Frost / Arcane", main="RDD", off="HEAL", online=true, jobs={}},
    {name="Persetron Ironward", classID="WARRIOR", spec="Protection", main="TANK", off="MDD", online=true, jobs={{name="Blacksmithing", skill=300, recipes={"Lionheart Helm", "Bracers of Might", "Dark Iron Plate", "Elemental Sharpening Stone"}}}},
    {name="Kerchuk Stormblade", classID="WARRIOR", spec="Fury / Prot", main="TANK", off="MDD", online=true, jobs={{name="Blacksmithing", skill=300, recipes={"Lionheart Helm", "Dark Iron Gauntlets", "Elemental Sharpening Stone"}}, {name="Engineering", skill=300, recipes={"Goblin Sapper Charge", "Arcanite Dragonling", "Ultra-Flash Shadow Reflector"}}}},
    {name="Kvolt Shadowstep", classID="ROGUE", spec="Combat Swords", main="MDD", online=true, jobs={{name="Leatherworking", skill=300, recipes={"Devilsaur Gauntlets", "Devilsaur Leggings", "Shadowskin Spaulders"}}}},
    {name="Illuminat Beerserker", classID="WARLOCK", spec="DS / Ruin", main="RDD", online=true, jobs={{name="Tailoring", skill=300, recipes={"Bloodvine Vest", "Bloodvine Leggings", "Bloodvine Gloves", "Mooncloth Bag", "Robe of the Void"}}}},
    {name="Drunk Wolf", classID="SHAMAN", spec="Restoration", main="HEAL", off="RDD", online=true, jobs={{name="Alchemy", skill=300, recipes={"Flask of Supreme Power", "Flask of the Titans", "Greater Fire Protection Potion", "Elixir of the Mongoose"}}}},
    {name="Lyra Dawnwhisper", classID="PRIEST", spec="Holy / Disc", main="HEAL", off="RDD", online=true, jobs={{name="Enchanting", skill=300, recipes={"Enchant Weapon - Spell Power", "Enchant Weapon - Healing Power", "Enchant Gloves - Fire Power", "Enchant Chest - Greater Stats"}}}},
    {name="Vaelen Sunstrider", classID="MAGE", spec="Fire", main="RDD", online=true, jobs={{name="Enchanting", skill=300, recipes={"Enchant Weapon - Spell Power", "Enchant Weapon - Crusader", "Enchant Cloak - Greater Resistance"}}, {name="Alchemy", skill=300, recipes={"Flask of Supreme Power", "Greater Fire Protection Potion", "Major Mana Potion"}}}},
    {name="Thorgar Oakenshield", classID="DRUID", spec="Feral Bear", main="TANK", off="HEAL", online=false, jobs={{name="Leatherworking", skill=300, recipes={"Devilsaur Gauntlets", "Devilsaur Leggings", "Onyxia Scale Cloak"}}, {name="Alchemy", skill=300, recipes={"Flask of the Titans", "Elixir of the Mongoose"}}}},
    {name="Mirella Starweaver", classID="DRUID", spec="Restoration", main="HEAL", off="RDD", online=true, jobs={{name="Alchemy", skill=300, recipes={"Flask of Distilled Wisdom", "Greater Shadow Protection Potion", "Major Mana Potion"}}}},
    {name="Grommash Hellbrew", classID="HUNTER", spec="Marksmanship", main="RDD", online=true, jobs={}},
    {name="Aurelia Lightbringer", classID="PALADIN", spec="Holy", main="HEAL", off="TANK", online=false, jobs={{name="Blacksmithing", skill=300, recipes={"Lionheart Helm", "Bracers of Might"}}, {name="Enchanting", skill=295, recipes={"Enchant Weapon - Crusader", "Enchant Chest - Greater Stats"}}}},
    {name="Corvus Nightbane", classID="WARLOCK", spec="SM / Ruin", main="RDD", online=true, jobs={}},
    {name="Fenrir Frostfang", classID="ROGUE", spec="Daggers", main="MDD", online=true, jobs={}},
}
S.mine = {
    {name="Tailoring", skill=300, recipes={"Robe of the Archmage", "Bloodvine Vest", "Bloodvine Leggings", "Bloodvine Boots", "Bloodvine Gloves", "Mooncloth Bag"}},
    {name="Skinning", skill=300, recipes={"Dragonscale Skinning", "Devilsaur Hide"}},
}
S.groups = {
    {size=10, leader=2, core={2, 9, 6, 7, 1, 5, 11, 14, 13}, bench={8, 10, 4}},
    {size=10, leader=3, core={3, 10, 12, 8, 13, 4, 11}, bench={9, 14}},
    {size=10, leader=1, core={1, 2, 7, 5, 4}, bench={14, 11}},
    {size=20, leader=2, core={2, 3, 6, 7, 1, 4, 5, 8, 11}, bench={12, 10, 13}},
    {size=40, leader=2, core={2, 3, 9, 6, 7, 10, 12, 1, 4, 5, 8, 11, 13, 14}, bench={}},
}
S.events = {
    {day=23, time="20:00–23:00", raid="Barrow Deeps", group=1, size=10, lock="Raid ID #482910", sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=9, name="Thorgar Oakenshield", classID="DRUID", role="TANK", origin="CORE", status="Confirmed"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Confirmed"},
        {player=11, name="Grommash Hellbrew", classID="HUNTER", role="RDD", origin="CORE", status="Confirmed"},
        {player=14, name="Fenrir Frostfang", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=13, name="Corvus Nightbane", classID="WARLOCK", role="RDD", origin="CORE", status="Pending"},
        {player=8, name="Vaelen Sunstrider", classID="MAGE", role="RDD", origin="BENCH", status="Confirmed"}}},
    {day=24, time="20:30–23:30", raid="Barrow Deeps", group=2, size=10, sign={
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=10, name="Mirella Starweaver", classID="DRUID", role="HEAL", origin="CORE", status="Confirmed"},
        {player=12, name="Aurelia Lightbringer", classID="PALADIN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=8, name="Vaelen Sunstrider", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=13, name="Corvus Nightbane", classID="WARLOCK", role="RDD", origin="CORE", status="Pending"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=11, name="Grommash Hellbrew", classID="HUNTER", role="RDD", origin="BENCH", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="OUTSIDE", status="Confirmed"}}},
    {day=24, time="19:00–20:00", raid="Onyxia's Lair", note="Quick run", group=4, size=20, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Pending"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"}}},
    {day=24, time="17:30–18:45", raid="Karazhan Crypts", group=1, size=10, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Pending"}}},
    {day=24, time="21:30–23:30", raid="Ruins of AQ20", note="Evening run", group=4, size=20, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Pending"}}},
    {day=24, time="23:30–00:45", raid="Barrow Deeps", note="Late group", group=3, size=10, sign={
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=14, name="Fenrir Frostfang", classID="ROGUE", role="MDD", origin="BENCH", status="Pending"}}},
    {day=25, time="21:00–23:30", raid="Karazhan Crypts", group=3, size=10, sign={
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Pending"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Confirmed"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=14, name="Fenrir Frostfang", classID="ROGUE", role="MDD", origin="BENCH", status="Pending"}}},
    {day=26, time="19:30–22:30", raid="Zul'Gurub + AQ20", note="20-player", group=4, size=20, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Pending"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Confirmed"},
        {player=12, name="Aurelia Lightbringer", classID="PALADIN", role="HEAL", origin="BENCH", status="Pending"}}},
    {day=26, time="16:00–18:30", raid="Barrow Deeps", group=2, size=10, sign={
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=10, name="Mirella Starweaver", classID="DRUID", role="HEAL", origin="CORE", status="Confirmed"},
        {player=8, name="Vaelen Sunstrider", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"}}},
    {day=26, time="22:45–00:30", raid="Karazhan Crypts", group=3, size=10, sign={
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Pending"}}},
    {day=27, time="19:00–23:00", raid="Blackwing Lair + MC", note="Main 40", group=5, size=40, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"},
        {player=4, name="Kvolt Shadowstep", classID="ROGUE", role="MDD", origin="CORE", status="Confirmed"},
        {player=5, name="Illuminat Beerserker", classID="WARLOCK", role="RDD", origin="CORE", status="Confirmed"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Pending"},
        {player=8, name="Vaelen Sunstrider", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"}}},
    {day=27, time="14:00–16:00", raid="Barrow Deeps", note="Daytime 10", group=1, size=10, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Pending"}}},
    {day=27, time="16:30–18:30", raid="Zul'Gurub", note="Idols + Mounts", group=4, size=20, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=11, name="Grommash Hellbrew", classID="HUNTER", role="RDD", origin="CORE", status="Confirmed"}}},
    {day=27, time="23:15–00:30", raid="Onyxia's Lair", note="After main raid", group=5, size=40, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=3, name="Kerchuk Stormblade", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Confirmed"}}},
    {day=30, time="20:00–23:00", raid="Barrow Deeps", group=1, size=10, sign={
        {player=2, name="Persetron Ironward", classID="WARRIOR", role="TANK", origin="CORE", status="Confirmed"},
        {player=1, name="Savant Moltenmind", classID="MAGE", role="RDD", origin="CORE", status="Pending"},
        {player=6, name="Drunk Wolf", classID="SHAMAN", role="HEAL", origin="CORE", status="Pending"},
        {player=7, name="Lyra Dawnwhisper", classID="PRIEST", role="HEAL", origin="CORE", status="Pending"}}},
}
-- Actual attendance in the linked mock lockout differs from its signups.
S.lockouts={
    ["Raid ID #482910"]={
        {2,"TANK","Bosses 1–4"}, {9,"TANK","Bosses 1–4"}, {6,"HEAL","Bosses 1–4"},
        {7,"HEAL","Bosses 1–2 (replaced)"}, {10,"HEAL","Substitute (bosses 3–4)"},
        {1,"RDD","Bosses 1–4"}, {5,"RDD","Bosses 1–4"}, {11,"RDD","Bosses 1–4"},
        {14,"MDD","Bosses 1–3"}, {4,"MDD","Substitute (boss 4)"}, {13,"RDD","Bosses 1–4"}, {8,"RDD","Bosses 1–4"},
    },
}
-- One illustrative event snapshot. It stays outside the character's raidHistory.
do
    local event=S.events[1]
    local start=time({year=2026,month=12,day=event.day,hour=20,min=0})
    local run={raid=event.raid,started=start,lockID="482910",bosses={},demo=true}
    event.loot=run
    -- Item, recipient, second bidder, and equipped gear at the time of the drop.
    local encounters={
        {{279493,2,9,278205},{278666,11,14,278305}},
        {{278664,7,1,278202},{278659,5,8,278204}},
        {{278668,10,6,278221},{278669,11,2,278217}},
        {{278667,1,13,278226},{278927,2,9,278269,278311}},
    }
    for i,items in ipairs(encounters) do
        local b={name=F.raids[1].bosses[i].name,at=start+i*1800,players={},drops={}}
        run.bosses[i]=b
        for _,id in ipairs({2,9,6,i<=2 and 7 or 10,1,5,11,i<=3 and 14 or 4,13,8}) do
            local p=S.people[id]
            b.players[p.name]=p.classID
        end
        for j,item in ipairs(items) do
            local d={id=item[1],at=b.at+j*15,index=j,rows={},winner=S.people[item[2]].name,
                roller=S.people[2].name,rolled=b.at+60,started=b.at+15}
            b.drops[j]=d
            for name,class in pairs(b.players) do
                d.rows[name]={name=name,class=class,answer=4,gear={0,0}}
            end
            local winner,other=d.rows[d.winner],d.rows[S.people[item[3]].name]
            winner.answer,winner.p,winner.roll=1,1,98-i-j
            winner.gear={item[4],item[5] or 0}
            other.answer,other.p,other.roll=2,2,37+3*i+j
        end
    end
end
S.bank = {
    {
        [1] = {name="Black Lotus", count=14, quality="UNCOMMON", info="Flask reagent", icon=134202},
        [2] = {name="Flask of the Titans", count=15, quality="COMMON", info="+1200 Health for 2 hrs", icon=134842},
        [3] = {name="Flask of Supreme Power", count=20, quality="COMMON", info="+150 Spell Power for 2 hrs", icon=134821},
        [4] = {name="Flask of Distilled Wisdom", count=12, quality="COMMON", info="+2000 Mana for 2 hrs", icon=134877},
        [5] = {name="Greater Fire Protection Potion", count=20, quality="COMMON", info="Absorbs 1950–3250 Fire damage", icon=134804},
        [6] = {name="Greater Fire Protection Potion", count=20, quality="COMMON", info="Absorbs 1950–3250 Fire damage", icon=134804},
        [7] = {name="Greater Shadow Protection Potion", count=20, quality="COMMON", info="Absorbs 1950–3250 Shadow damage", icon=134803},
        [8] = {name="Elixir of the Mongoose", count=20, quality="COMMON", info="+25 Agility, +2% Crit", icon=134812},
        [9] = {name="Elixir of the Mongoose", count=15, quality="COMMON", info="+25 Agility, +2% Crit", icon=134812},
        [15] = {name="Major Mana Potion", count=20, quality="COMMON", info="Restores 1350–2250 Mana", icon=134856},
        [16] = {name="Major Mana Potion", count=20, quality="COMMON", info="Restores 1350–2250 Mana", icon=134856},
        [17] = {name="Dark Rune", count=20, quality="UNCOMMON", info="Restores 900–1500 Mana for Health", icon=136192},
        [18] = {name="Goblin Sapper Charge", count=20, quality="COMMON", info="AoE Fire damage", icon=132875},
        [19] = {name="Grilled Squid", count=40, quality="COMMON", info="+10 Agility for 10 min", icon=134297},
        [20] = {name="Nightfin Soup", count=40, quality="COMMON", info="+8 MP5 for 10 min", icon=134712},
    },
    {
        [1] = {name="Elementium Ingot", count=3, quality="EPIC", info="Raid material (BWL)", icon=133235},
        [2] = {name="Arcanite Bar", count=18, quality="UNCOMMON", info="Transmute / Blacksmithing", icon=133221},
        [3] = {name="Dark Iron Bar", count=20, quality="COMMON", info="Smelted in Blackrock Depths", icon=133233},
        [4] = {name="Fiery Core", count=14, quality="RARE", info="Molten Core material", icon=135805},
        [5] = {name="Lava Core", count=19, quality="RARE", info="Molten Core material", icon=134455},
        [6] = {name="Blood of the Mountain", count=4, quality="RARE", info="Rare mining reagent", icon=134084},
        [15] = {name="Mooncloth", count=20, quality="COMMON", info="Moonwell crafted", icon=132895},
        [16] = {name="Cured Rugged Hide", count=16, quality="COMMON", info="Leatherworking (300)", icon=134267},
        [17] = {name="Onyxia Scale", count=11, quality="UNCOMMON", info="Shadow Flame cloaks", icon=134153},
        [18] = {name="Bloodvine", count=22, quality="RARE", info="Zul'Gurub herb", icon=134195},
    },
    {
        [1] = {name="Nexus Crystal", count=17, quality="EPIC", info="Disenchanting epic gear", icon=132882},
        [2] = {name="Large Brilliant Shard", count=20, quality="RARE", info="Enchanting (275+)", icon=132874},
        [3] = {name="Large Brilliant Shard", count=18, quality="RARE", info="Enchanting (275+)", icon=132874},
        [4] = {name="Greater Eternal Essence", count=20, quality="UNCOMMON", info="Enchanting", icon=132864},
        [5] = {name="Illusion Dust", count=20, quality="COMMON", info="Enchanting", icon=132857},
        [6] = {name="Illusion Dust", count=20, quality="COMMON", info="Enchanting", icon=132857},
        [7] = {name="Righteous Orb", count=9, quality="UNCOMMON", info="Enchant: Crusader", icon=134928},
        [8] = {name="Golden Pearl", count=6, quality="UNCOMMON", info="Enchant: +30 Spell Power", icon=134123},
    },
    {
        [1] = {name="Arcanist Belt", count=1, quality="EPIC", info="BoE • Mage • Waist (ilvl 66)", icon=132494},
        [2] = {name="Arcanist Bindings", count=1, quality="EPIC", info="BoE • Mage • Wrists (ilvl 66)", icon=132608},
        [3] = {name="Wrath Bracers", count=1, quality="EPIC", info="BoE • Warrior • Wrists (ilvl 66)", icon=132604},
        [4] = {name="Libram of Focus", count=3, quality="RARE", info="Class libram", icon=133738},
        [5] = {name="Frozen Rune Ring", count=2, quality="RARE", info="BoE • +20 Frost Resistance", icon=133359},
    },
    {
        [1] = {name="Hourglass Sand", count=20, quality="UNCOMMON", info="Chromaggus Bronze Affliction", icon=133787},
        [2] = {name="Hourglass Sand", count=20, quality="UNCOMMON", info="Chromaggus Bronze Affliction", icon=133787},
        [3] = {name="Primal Hakkari Idol", count=4, quality="RARE", info="Zul'Gurub enchant", icon=134230},
        [4] = {name="Zulian Coin", count=85, quality="UNCOMMON", info="Zandalar Tribe reputation", icon=133789},
        [5] = {name="Bone Scarab", count=50, quality="UNCOMMON", info="Ruins of Ahn'Qiraj trophy", icon=134934},
    },
}
