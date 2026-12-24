import React, { useState, useMemo, useRef, useEffect } from 'react';

// ============================================================================
// ДОВІДНИКИ КЛАСІВ, РОЛЕЙ, ЯКОСТІ ПРЕДМЕТІВ ТА СЛОТІВ (WoW: Forever / Classic)
// ============================================================================

const CLASS_COLORS = {
  WARRIOR: { hex: '#C79C6E', label: 'Warrior' },
  MAGE: { hex: '#3FC7EB', label: 'Mage' },
  ROGUE: { hex: '#FFF569', label: 'Rogue' },
  PRIEST: { hex: '#FFFFFF', label: 'Priest' },
  WARLOCK: { hex: '#8787ED', label: 'Warlock' },
  HUNTER: { hex: '#ABD473', label: 'Hunter' },
  DRUID: { hex: '#FF7D0A', label: 'Druid' },
  SHAMAN: { hex: '#0070DE', label: 'Shaman' },
  PALADIN: { hex: '#F58CBA', label: 'Paladin' }
};

const ROLE_META = {
  TANK: { label: 'TANK', color: '#7cc4ff', bg: '#102438', border: '#3e6e9c' },
  HEAL: { label: 'HEAL', color: '#4cff85', bg: '#0f2918', border: '#2f7a48' },
  MDD: { label: 'MDD', color: '#ffcf6b', bg: '#30200b', border: '#996a26' },
  RDD: { label: 'RDD', color: '#eb9cff', bg: '#2b1030', border: '#873d94' }
};

const QUALITY_COLORS = {
  COMMON: { hex: '#ffffff', border: '#9d9d9d', glow: 'rgba(255,255,255,0.2)' },
  UNCOMMON: { hex: '#1eff00', border: '#1eff00', glow: 'rgba(30,255,0,0.3)' },
  RARE: { hex: '#0070dd', border: '#0070dd', glow: 'rgba(0,112,221,0.38)' },
  EPIC: { hex: '#a335ee', border: '#a335ee', glow: 'rgba(163,53,238,0.42)' },
  LEGENDARY: { hex: '#ff8000', border: '#ff8000', glow: 'rgba(255,128,0,0.45)' }
};

const MULTI_CAPACITY_SLOTS = ['Finger', 'Trinket']; // По 2 слоти у P1, P2 та P3

const PAPERDOLL_LEFT_SLOTS = [
  { key: 'Head', label: 'Head', icon: 'helm' },
  { key: 'Neck', label: 'Neck', icon: 'neck' },
  { key: 'Shoulders', label: 'Shoulder', icon: 'shoulder' },
  { key: 'Back', label: 'Back', icon: 'cloak' },
  { key: 'Chest', label: 'Chest', icon: 'chest' },
  { key: 'Wrists', label: 'Wrist', icon: 'wrist' }
];

const PAPERDOLL_RIGHT_SLOTS = [
  { key: 'Hands', label: 'Hands', icon: 'hands' },
  { key: 'Waist', label: 'Waist', icon: 'waist' },
  { key: 'Legs', label: 'Legs', icon: 'legs' },
  { key: 'Feet', label: 'Feet', icon: 'feet' },
  { key: 'Finger', label: 'Finger', icon: 'ring' },
  { key: 'Trinket', label: 'Trinket', icon: 'trinket' }
];

const PAPERDOLL_WEAPON_SLOTS = [
  { key: 'Main Hand', label: 'Main Hand', icon: 'staff' },
  { key: 'Ranged', label: 'Ranged', icon: 'wand' }
];

const SAVANT_EQUIPPED = {
  Head: { name: 'Archmage Cowl', ilvl: 62, quality: 'RARE', stats: '+21 Int, +16 Sta, +24 Spell Power' },
  Neck: { name: 'Amulet of Arcane Spark', ilvl: 60, quality: 'RARE', stats: '+12 Int, +18 Spell Power' },
  Shoulders: { name: 'Pauldrons of Forgotten Runes', ilvl: 61, quality: 'RARE', stats: '+17 Int, +20 Spell Power' },
  Back: { name: 'Cloak of Consumption', ilvl: 68, quality: 'EPIC', stats: '+12 Int, +23 Spell Power, +1% Hit' },
  Chest: { name: 'Robe of the Fireheart', ilvl: 66, quality: 'EPIC', stats: '+24 Int, +36 Spell Power' },
  Wrists: { name: 'Arcanist Bindings', ilvl: 66, quality: 'EPIC', stats: '+15 Int, +12 Spell Power' },
  Hands: { name: 'Gloves of Spellflow', ilvl: 60, quality: 'RARE', stats: '+14 Int, +22 Spell Power' },
  Waist: { name: 'Manaweave Cord', ilvl: 61, quality: 'RARE', stats: '+15 Int, +18 Spell Power' },
  Legs: { name: 'Frostsky Leggings', ilvl: 62, quality: 'RARE', stats: '+20 Int, +26 Spell Power' },
  Feet: { name: 'Arcanist Boots', ilvl: 66, quality: 'EPIC', stats: '+14 Int, +18 Spell Power' },
  Finger: [
    { slotNum: 11, name: 'Band of Arcane Might', ilvl: 63, quality: 'EPIC', stats: '+14 Int, +22 Spell Power' },
    { slotNum: 12, name: 'Signet of the Frozen Eye', ilvl: 60, quality: 'RARE', stats: '+11 Int, +16 Spell Power' }
  ],
  Trinket: [
    { slotNum: 13, name: 'Eye of the Beast', ilvl: 60, quality: 'RARE', stats: 'Equip: +2% Spell Critical Strike' },
    { slotNum: 14, name: 'Talisman of Ephemeral Power', ilvl: 66, quality: 'EPIC', stats: 'Use: +175 Spell Power (15 sec)' }
  ],
  'Main Hand': { name: 'Staff of Dominion', ilvl: 68, quality: 'EPIC', stats: '+27 Int, +40 Spell Power, +1% Crit' },
  Ranged: { name: 'Wand of Sparkling Ash', ilvl: 61, quality: 'RARE', stats: '+9 Int, +14 Fire/Frost Spell Power' }
};

// ============================================================================
// ІГРОВІ ДАНІ (УСІ НАЗВИ РЕЙДІВ, БОСІВ, ПРЕДМЕТІВ ТА КРАФТІВ — АНГЛІЙСЬКОЮ)
// ============================================================================

const RAIDS_DATA = [
  {
    id: 'barrow-deeps',
    name: 'Barrow Deeps',
    size: '10',
    bosses: [
      {
        id: 'bd-b1',
        name: 'Overseer Mossstone',
        items: [
          { id: 'i-bd1', name: 'Ring of Awakened Slumber', slot: 'Finger', quality: 'EPIC', ilvl: 68, icon: 'ring', stats: '+18 Intellect, +24 Spell Power, +1% Crit' },
          { id: 'i-bd2', name: 'Stone of Deep Whispers', slot: 'Trinket', quality: 'EPIC', ilvl: 68, icon: 'trinket', stats: 'Use: Increases Spell Power by 140 for 15 sec.' },
          { id: 'i-bd3', name: 'Emerald Shadow Spaulders', slot: 'Shoulders', quality: 'EPIC', ilvl: 67, icon: 'shoulder', stats: '+21 Intellect, +29 Spell Power' }
        ]
      },
      {
        id: 'bd-b2',
        name: 'Archdruid Shadowgrove',
        items: [
          { id: 'i-bd4', name: 'Crown of the Sleeping Beast', slot: 'Head', quality: 'EPIC', ilvl: 70, icon: 'helm', stats: '+28 Intellect, +36 Spell Power, +1% Hit' },
          { id: 'i-bd5', name: 'Signet of Eternal Roots', slot: 'Finger', quality: 'EPIC', ilvl: 70, icon: 'ring', stats: '+15 Intellect, +28 Spell Power, +1% Hit' },
          { id: 'i-bd6', name: 'Shard of the Emerald Heart', slot: 'Trinket', quality: 'EPIC', ilvl: 70, icon: 'trinket', stats: 'Equip: +35 Spell Power, +1% Spell Crit.' }
        ]
      }
    ]
  },
  {
    id: 'karazhan-crypts',
    name: 'Karazhan Crypts',
    size: '10',
    bosses: [
      {
        id: 'kc-b1',
        name: 'Crypt Keeper Morgrave',
        items: [
          { id: 'i-kc1', name: 'Signet of the Forgotten Mage', slot: 'Finger', quality: 'EPIC', ilvl: 68, icon: 'ring', stats: '+14 Intellect, +26 Spell Power, +1% Crit' },
          { id: 'i-kc2', name: 'Lantern of Wandering Souls', slot: 'Trinket', quality: 'EPIC', ilvl: 68, icon: 'trinket', stats: 'Use: Reduces mana cost of spells by 15% for 20 sec.' },
          { id: 'i-kc3', name: 'Robes of the Grim Crypt', slot: 'Chest', quality: 'EPIC', ilvl: 69, icon: 'chest', stats: '+26 Intellect, +42 Spell Power' }
        ]
      }
    ]
  },
  {
    id: 'zul-gurub',
    name: "Zul'Gurub",
    size: '20',
    bosses: [
      {
        id: 'zg-b1',
        name: 'Hakkar the Soulflayer',
        items: [
          { id: 'i-zg1', name: 'Cloak of Consumption', slot: 'Back', quality: 'EPIC', ilvl: 68, icon: 'cloak', stats: '+12 Intellect, +23 Spell Power, +1% Hit' },
          { id: 'i-zg2', name: 'Band of the Blood God', slot: 'Finger', quality: 'EPIC', ilvl: 68, icon: 'ring', stats: '+12 Intellect, +22 Spell Power, +1% Hit' },
          { id: 'i-zg3', name: 'Zandalarian Hero Charm', slot: 'Trinket', quality: 'EPIC', ilvl: 68, icon: 'trinket', stats: 'Use: +204 Spell Power (decays per cast).' }
        ]
      }
    ]
  },
  {
    id: 'molten-core',
    name: 'Molten Core',
    size: '40',
    bosses: [
      {
        id: 'mc-b1',
        name: 'Ragnaros',
        items: [
          { id: 'i-mc1', name: 'Netherwind Crown', slot: 'Head', quality: 'EPIC', ilvl: 76, icon: 'helm', stats: '+30 Intellect, +35 Spell Power, +1% Crit' },
          { id: 'i-mc2', name: 'Choker of the Fire Lord', slot: 'Neck', quality: 'EPIC', ilvl: 78, icon: 'neck', stats: '+17 Intellect, +34 Spell Power' },
          { id: 'i-mc3', name: 'Band of Spell Power', slot: 'Finger', quality: 'EPIC', ilvl: 71, icon: 'ring', stats: 'Equip: +33 Spell Power.' }
        ]
      }
    ]
  },
  {
    id: 'bwl',
    name: 'Blackwing Lair',
    size: '40',
    bosses: [
      {
        id: 'bwl-b1',
        name: 'Nefarian',
        items: [
          { id: 'i-bwl1', name: "Neltharion's Tear", slot: 'Trinket', quality: 'EPIC', ilvl: 83, icon: 'trinket', stats: 'Equip: +44 Spell Power, +2% Spell Hit.' },
          { id: 'i-bwl2', name: 'Staff of the Shadow Flame', slot: 'Main Hand', quality: 'EPIC', ilvl: 81, icon: 'staff', stats: '+29 Intellect, +84 Spell Power, +2% Crit' },
          { id: 'i-bwl3', name: 'Netherwind Robes', slot: 'Chest', quality: 'EPIC', ilvl: 76, icon: 'chest', stats: '+28 Intellect, +44 Spell Power, +1% Crit' }
        ]
      }
    ]
  }
];

const SETS_DATA = [
  {
    id: 'set-mage-t1',
    name: 'Arcanist Regalia',
    tier: 'Tier 1',
    format: '40',
    bonuses: [
      '(3) Set: Reduces threat from spells by 15%.',
      '(5) Set: Increases spell damage and healing by up to 20.',
      '(8) Set: Chance on spell cast to restore 100 mana.'
    ],
    pieces: [
      { id: 'i-set-t1-hd', name: 'Arcanist Crown', slot: 'Head', quality: 'EPIC', ilvl: 66, icon: 'helm', source: 'Garr • Molten Core' },
      { id: 'i-set-t1-sh', name: 'Arcanist Mantle', slot: 'Shoulders', quality: 'EPIC', ilvl: 66, icon: 'shoulder', source: 'Baron Geddon • Molten Core' },
      { id: 'i-set-t1-ch', name: 'Arcanist Robes', slot: 'Chest', quality: 'EPIC', ilvl: 66, icon: 'chest', source: 'Lucifron • Molten Core' },
      { id: 'i-set-t1-wr', name: 'Arcanist Bindings', slot: 'Wrists', quality: 'EPIC', ilvl: 66, icon: 'wrist', source: 'Trash • Molten Core' },
      { id: 'i-set-t1-gl', name: 'Arcanist Gloves', slot: 'Hands', quality: 'EPIC', ilvl: 66, icon: 'hands', source: 'Magmadar • Molten Core' },
      { id: 'i-set-t1-wa', name: 'Arcanist Belt', slot: 'Waist', quality: 'EPIC', ilvl: 66, icon: 'waist', source: 'Trash • Molten Core' },
      { id: 'i-set-t1-lg', name: 'Arcanist Leggings', slot: 'Legs', quality: 'EPIC', ilvl: 66, icon: 'legs', source: 'Ragnaros • Molten Core' },
      { id: 'i-set-t1-ft', name: 'Arcanist Boots', slot: 'Feet', quality: 'EPIC', ilvl: 66, icon: 'feet', source: 'Gehennas • Molten Core' }
    ]
  },
  {
    id: 'set-mage-t2',
    name: 'Netherwind Regalia',
    tier: 'Tier 2',
    format: '40',
    bonuses: [
      '(3) Set: Reduces threat from spells by 15%.',
      '(5) Set: Increases radius of Arcane Intellect and Frost/Fire spells.',
      '(8) Set: Chance on Fireball cast to make next spell instant.'
    ],
    pieces: [
      { id: 'i-mc1', name: 'Netherwind Crown', slot: 'Head', quality: 'EPIC', ilvl: 76, icon: 'helm', source: 'Onyxia' },
      { id: 'i-set-t2-sh', name: 'Netherwind Mantle', slot: 'Shoulders', quality: 'EPIC', ilvl: 76, icon: 'shoulder', source: 'Chromaggus • Blackwing Lair' },
      { id: 'i-bwl3', name: 'Netherwind Robes', slot: 'Chest', quality: 'EPIC', ilvl: 76, icon: 'chest', source: 'Nefarian • Blackwing Lair' },
      { id: 'i-set-t2-gl', name: 'Netherwind Gloves', slot: 'Hands', quality: 'EPIC', ilvl: 76, icon: 'hands', source: 'Flamegor • Blackwing Lair' },
      { id: 'i-set-t2-lg', name: 'Netherwind Pants', slot: 'Legs', quality: 'EPIC', ilvl: 76, icon: 'legs', source: 'Ragnaros • Molten Core' }
    ]
  },
  {
    id: 'set-mage-bd10',
    name: 'Emerald Arcanist Vestments',
    tier: 'Barrow Deeps',
    format: '10',
    bonuses: [
      '(2) Set: Increases spell damage by up to 22 and Spell Hit by 1%.',
      '(3) Set: Spell critical strikes restore 3% of base mana.'
    ],
    pieces: [
      { id: 'i-bd4', name: 'Crown of the Sleeping Beast', slot: 'Head', quality: 'EPIC', ilvl: 70, icon: 'helm', source: 'Archdruid Shadowgrove • Barrow Deeps' },
      { id: 'i-bd3', name: 'Emerald Shadow Spaulders', slot: 'Shoulders', quality: 'EPIC', ilvl: 67, icon: 'shoulder', source: 'Overseer Mossstone • Barrow Deeps' },
      { id: 'i-bd5', name: 'Signet of Eternal Roots', slot: 'Finger', quality: 'EPIC', ilvl: 70, icon: 'ring', source: 'Archdruid Shadowgrove • Barrow Deeps' }
    ]
  }
];

const ALL_ITEMS_MAP = (() => {
  const m = {};
  RAIDS_DATA.forEach(r =>
    r.bosses.forEach(b =>
      b.items.forEach(it => {
        m[it.id] = { ...it, raidName: r.name, raidSize: r.size, bossName: b.name };
      })
    )
  );
  SETS_DATA.forEach(s =>
    s.pieces.forEach(p => {
      if (!m[p.id]) {
        m[p.id] = { ...p, raidName: s.tier, raidSize: s.format, bossName: p.source, stats: `Mage Class Set (${s.name})` };
      }
    })
  );
  return m;
})();

const INITIAL_MY_WISHLIST = {
  'i-bwl1': 'P1',
  'i-bd6': 'P1',
  'i-bwl2': 'P1',
  'i-mc1': 'P1',
  'i-bd5': 'P1',
  'i-mc3': 'P1',
  'i-bd4': 'P2',
  'i-zg2': 'P2',
  'i-kc1': 'P3'
};

const INITIAL_GUILD_MEMBERS = [
  { id: 'p1', name: 'Savant Moltenmind', class: 'MAGE', spec: 'Frost / Arcane', mainRole: 'RDD', offRole: 'HEAL', online: true },
  { id: 'p2', name: 'Persetron Ironward', class: 'WARRIOR', spec: 'Protection', mainRole: 'TANK', offRole: 'MDD', online: true },
  { id: 'p3', name: 'Kerchuk Stormblade', class: 'WARRIOR', spec: 'Fury / Prot', mainRole: 'TANK', offRole: 'MDD', online: true },
  { id: 'p4', name: 'Kvolt Shadowstep', class: 'ROGUE', spec: 'Combat Swords', mainRole: 'MDD', offRole: null, online: true },
  { id: 'p5', name: 'Illuminat Beerserker', class: 'WARLOCK', spec: 'DS / Ruin', mainRole: 'RDD', offRole: null, online: true },
  { id: 'p6', name: 'Drunk Wolf', class: 'SHAMAN', spec: 'Restoration', mainRole: 'HEAL', offRole: 'RDD', online: true },
  { id: 'p7', name: 'Lyra Dawnwhisper', class: 'PRIEST', spec: 'Holy / Disc', mainRole: 'HEAL', offRole: 'RDD', online: true },
  { id: 'p8', name: 'Vaelen Sunstrider', class: 'MAGE', spec: 'Fire', mainRole: 'RDD', offRole: null, online: true },
  { id: 'p9', name: 'Thorgar Oakenshield', class: 'DRUID', spec: 'Feral Bear', mainRole: 'TANK', offRole: 'HEAL', online: false },
  { id: 'p10', name: 'Mirella Starweaver', class: 'DRUID', spec: 'Restoration', mainRole: 'HEAL', offRole: 'RDD', online: true },
  { id: 'p11', name: 'Grommash Hellbrew', class: 'HUNTER', spec: 'Marksmanship', mainRole: 'RDD', offRole: null, online: true },
  { id: 'p12', name: 'Aurelia Lightbringer', class: 'PALADIN', spec: 'Holy', mainRole: 'HEAL', offRole: 'TANK', online: false },
  { id: 'p13', name: 'Corvus Nightbane', class: 'WARLOCK', spec: 'SM / Ruin', mainRole: 'RDD', offRole: null, online: true },
  { id: 'p14', name: 'Fenrir Frostfang', class: 'ROGUE', spec: 'Daggers', mainRole: 'MDD', offRole: null, online: true }
];

const INITIAL_ROSTER_GROUPS = [
  {
    id: 'r10-persetron',
    name: '10-ка Персетрона',
    sizeCategory: 10,
    owner: 'Persetron Ironward',
    description: 'Ср / Пн 20:00–23:00 • Barrow Deeps + Karazhan Crypts',
    coreIds: ['p2', 'p9', 'p6', 'p7', 'p1', 'p5', 'p11', 'p14', 'p13'],
    benchIds: ['p8', 'p10', 'p4']
  },
  {
    id: 'r10-kerchuk',
    name: '10-ка Керчука',
    sizeCategory: 10,
    owner: 'Kerchuk Stormblade',
    description: 'Чт 20:30–23:30 • Швидкий фарм 10-ок',
    coreIds: ['p3', 'p10', 'p12', 'p8', 'p13', 'p4', 'p11'],
    benchIds: ['p9', 'p14']
  },
  {
    id: 'r10-savant',
    name: '10-ка Саванта',
    sizeCategory: 10,
    owner: 'Savant Moltenmind',
    description: 'Пт 21:00–23:30 • Karazhan Crypts',
    coreIds: ['p1', 'p2', 'p7', 'p5', 'p4'],
    benchIds: ['p14', 'p11']
  },
  {
    id: 'r20-zg',
    name: '20-ка ZG / AQ20',
    sizeCategory: 20,
    owner: 'Persetron Ironward',
    description: "Сб 19:30–22:30 • Zul'Gurub + AQ20",
    coreIds: ['p2', 'p3', 'p6', 'p7', 'p4', 'p5', 'p8', 'p11'],
    benchIds: ['p1', 'p12', 'p10', 'p13']
  },
  {
    id: 'r40-main',
    name: '40-ка Мейн (BWL + MC)',
    sizeCategory: 40,
    owner: 'Persetron Ironward',
    description: 'Нд 19:00–23:00 • Основний рейд гільдії',
    coreIds: ['p2', 'p3', 'p9', 'p6', 'p7', 'p10', 'p12', 'p1', 'p4', 'p5', 'p8', 'p11', 'p13', 'p14'],
    benchIds: []
  }
];

const INITIAL_CALENDAR_EVENTS = [
  {
    id: 'ev1',
    dateISO: '2026-12-23',
    time: '20:00–23:00',
    title: 'Barrow Deeps (10-ка Персетрона)',
    rosterId: 'r10-persetron',
    size: '10',
    rl: 'Persetron Ironward',
    cap: 10,
    raidLockoutId: 'Raid ID #482910',
    signups: [
      { playerId: 'p2', name: 'Persetron Ironward', class: 'WARRIOR', role: 'TANK', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p6', name: 'Drunk Wolf', class: 'SHAMAN', role: 'HEAL', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p1', name: 'Savant Moltenmind', class: 'MAGE', role: 'RDD', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p5', name: 'Illuminat Beerserker', class: 'WARLOCK', role: 'RDD', origin: 'CORE', status: 'Підтвердив' }
    ]
  },
  {
    id: 'ev2b',
    dateISO: '2026-12-24',
    time: '19:00–20:00',
    title: 'Karazhan Crypts (10-ка Персетрона)',
    rosterId: 'r10-persetron',
    size: '10',
    rl: 'Persetron Ironward',
    cap: 10,
    raidLockoutId: null,
    signups: [
      { playerId: 'p2', name: 'Persetron Ironward', class: 'WARRIOR', role: 'TANK', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p1', name: 'Savant Moltenmind', class: 'MAGE', role: 'RDD', origin: 'CORE', status: 'Очікується' },
      { playerId: 'p6', name: 'Drunk Wolf', class: 'SHAMAN', role: 'HEAL', origin: 'CORE', status: 'Підтвердив' }
    ]
  },
  {
    id: 'ev2',
    dateISO: '2026-12-24',
    time: '20:30–23:30',
    title: 'Barrow Deeps (10-ка Керчука)',
    rosterId: 'r10-kerchuk',
    size: '10',
    rl: 'Kerchuk Stormblade',
    cap: 10,
    raidLockoutId: null,
    signups: [
      { playerId: 'p3', name: 'Kerchuk Stormblade', class: 'WARRIOR', role: 'TANK', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p10', name: 'Mirella Starweaver', class: 'DRUID', role: 'HEAL', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p8', name: 'Vaelen Sunstrider', class: 'MAGE', role: 'RDD', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p5', name: 'Illuminat Beerserker', class: 'WARLOCK', role: 'RDD', origin: 'OUTSIDE', status: 'Підтвердив' }
    ]
  },
  {
    id: 'ev2c',
    dateISO: '2026-12-24',
    time: '21:45–23:30',
    title: "Zul'Gurub (20-ка)",
    rosterId: 'r20-zg',
    size: '20',
    rl: 'Persetron Ironward',
    cap: 20,
    raidLockoutId: null,
    signups: [
      { playerId: 'p2', name: 'Persetron Ironward', class: 'WARRIOR', role: 'TANK', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p1', name: 'Savant Moltenmind', class: 'MAGE', role: 'RDD', origin: 'BENCH', status: 'Очікується' }
    ]
  },
  {
    id: 'ev5',
    dateISO: '2026-12-27',
    time: '19:00–23:00',
    title: 'Blackwing Lair + MC (40-ка Мейн)',
    rosterId: 'r40-main',
    size: '40',
    rl: 'Persetron Ironward',
    cap: 40,
    raidLockoutId: null,
    signups: [
      { playerId: 'p2', name: 'Persetron Ironward', class: 'WARRIOR', role: 'TANK', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p1', name: 'Savant Moltenmind', class: 'MAGE', role: 'RDD', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p6', name: 'Drunk Wolf', class: 'SHAMAN', role: 'HEAL', origin: 'CORE', status: 'Підтвердив' }
    ]
  }
];

const UA_MONTHS = ['Січень', 'Лютий', 'Березень', 'Квітень', 'Травень', 'Червень', 'Липень', 'Серпень', 'Вересень', 'Жовтень', 'Листопад', 'Грудень'];
const UA_WEEKDAYS = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Нд'];

const ALL_PROFESSIONS_META = [
  { id: 'tailoring', name: 'Tailoring', type: 'CRAFT' },
  { id: 'enchanting', name: 'Enchanting', type: 'CRAFT' },
  { id: 'alchemy', name: 'Alchemy', type: 'CRAFT' },
  { id: 'blacksmithing', name: 'Blacksmithing', type: 'CRAFT' },
  { id: 'leatherworking', name: 'Leatherworking', type: 'CRAFT' },
  { id: 'engineering', name: 'Engineering', type: 'CRAFT' },
  { id: 'skinning', name: 'Skinning', type: 'GATHER' }
];

const MY_CHARACTER_PROFESSIONS = [
  {
    profId: 'tailoring',
    name: 'Tailoring',
    skill: 300,
    type: 'CRAFT',
    recipes: ['Robe of the Archmage', 'Bloodvine Vest', 'Bloodvine Leggings', 'Bloodvine Boots', 'Mooncloth Bag']
  },
  {
    profId: 'skinning',
    name: 'Skinning',
    skill: 300,
    type: 'GATHER',
    recipes: ['Dragonscale Skinning', 'Devilsaur Hide']
  }
];

const INITIAL_SHARED_PROFESSIONS_BY_PLAYER = {
  p2: [{ profId: 'blacksmithing', skill: 300, recipes: ['Lionheart Helm', 'Dark Iron Plate', 'Elemental Sharpening Stone'] }],
  p3: [{ profId: 'engineering', skill: 300, recipes: ['Goblin Sapper Charge', 'Arcanite Dragonling'] }],
  p4: [{ profId: 'leatherworking', skill: 300, recipes: ['Devilsaur Gauntlets', 'Devilsaur Leggings'] }],
  p5: [{ profId: 'tailoring', skill: 300, recipes: ['Bloodvine Vest', 'Bloodvine Leggings', 'Mooncloth Bag'] }],
  p6: [{ profId: 'alchemy', skill: 300, recipes: ['Flask of Supreme Power', 'Flask of the Titans', 'Greater Fire Protection Potion'] }],
  p7: [{ profId: 'enchanting', skill: 300, recipes: ['Enchant Weapon - Spell Power', 'Enchant Weapon - Healing Power', 'Enchant Chest - Greater Stats'] }],
  p8: [{ profId: 'enchanting', skill: 300, recipes: ['Enchant Weapon - Spell Power', 'Enchant Weapon - Crusader'] }]
};

const INITIAL_GUILD_BANK = {
  gold: { g: 4820, s: 45, c: 12 },
  lastSyncedBy: 'Persetron Ironward',
  lastSyncedAt: '18:20',
  tabs: [
    {
      id: 'btab-1',
      name: 'Consumables',
      icon: 'flask',
      items: [
        { slot: 0, name: 'Black Lotus', count: 14, quality: 'UNCOMMON', icon: 'herb', info: 'Flask reagent' },
        { slot: 1, name: 'Flask of the Titans', count: 15, quality: 'COMMON', icon: 'flask', info: 'Use: +1200 Max Health for 2 hrs.' },
        { slot: 2, name: 'Flask of Supreme Power', count: 20, quality: 'COMMON', icon: 'flask', info: 'Use: +150 Spell Power for 2 hrs.' },
        { slot: 3, name: 'Flask of Distilled Wisdom', count: 12, quality: 'COMMON', icon: 'flask', info: 'Use: +2000 Max Mana for 2 hrs.' },
        { slot: 7, name: 'Greater Fire Protection Potion', count: 20, quality: 'COMMON', icon: 'potion', info: 'Use: Absorbs 1950–3250 Fire damage.' },
        { slot: 8, name: 'Greater Shadow Protection Potion', count: 20, quality: 'COMMON', icon: 'potion', info: 'Use: Absorbs 1950–3250 Shadow damage.' },
        { slot: 14, name: 'Elixir of the Mongoose', count: 20, quality: 'COMMON', icon: 'potion', info: 'Use: +25 Agility, +2% Crit (1 hr).' },
        { slot: 15, name: 'Major Mana Potion', count: 20, quality: 'COMMON', icon: 'potion', info: 'Use: Restores 1350–2250 Mana.' },
        { slot: 28, name: 'Dark Rune', count: 20, quality: 'UNCOMMON', icon: 'crystal', info: 'Use: Restores 900–1500 Mana.' },
        { slot: 29, name: 'Goblin Sapper Charge', count: 20, quality: 'COMMON', icon: 'bomb', info: 'Use: Explodes dealing AoE Fire damage.' }
      ]
    },
    {
      id: 'btab-2',
      name: 'Materials',
      icon: 'ingot',
      items: [
        { slot: 0, name: 'Elementium Ingot', count: 3, quality: 'EPIC', icon: 'ingot', info: 'Blackwing Lair Raid Material' },
        { slot: 1, name: 'Arcanite Bar', count: 18, quality: 'UNCOMMON', icon: 'ingot', info: 'Transmuted Reagent' },
        { slot: 14, name: 'Fiery Core', count: 14, quality: 'RARE', icon: 'crystal', info: 'Molten Core Material' },
        { slot: 15, name: 'Lava Core', count: 19, quality: 'RARE', icon: 'crystal', info: 'Molten Core Material' },
        { slot: 28, name: 'Mooncloth', count: 20, quality: 'COMMON', icon: 'chest', info: 'Tailoring Reagent' },
        { slot: 29, name: 'Bloodvine', count: 22, quality: 'RARE', icon: 'herb', info: "Zul'Gurub Herbalism Reagent" }
      ]
    },
    {
      id: 'btab-3',
      name: 'Enchants',
      icon: 'crystal',
      items: [
        { slot: 0, name: 'Nexus Crystal', count: 17, quality: 'EPIC', icon: 'crystal', info: 'Disenchanted Epic Gear' },
        { slot: 1, name: 'Large Brilliant Shard', count: 20, quality: 'RARE', icon: 'crystal', info: 'Enchanting (275+)' },
        { slot: 14, name: 'Righteous Orb', count: 9, quality: 'UNCOMMON', icon: 'trinket', info: 'Enchant Weapon - Crusader' }
      ]
    },
    {
      id: 'btab-4',
      name: 'BoE Gear',
      icon: 'helm',
      items: [
        { slot: 0, name: 'Arcanist Belt', count: 1, quality: 'EPIC', icon: 'waist', info: 'Binds when equipped • Mage Waist (ilvl 66)' },
        { slot: 1, name: 'Arcanist Bindings', count: 1, quality: 'EPIC', icon: 'wrist', info: 'Binds when equipped • Mage Wrist (ilvl 66)' },
        { slot: 14, name: 'Wrath Bracers', count: 1, quality: 'EPIC', icon: 'wrist', info: 'Binds when equipped • Warrior Wrist (ilvl 66)' }
      ]
    },
    {
      id: 'btab-5',
      name: 'Trophies',
      icon: 'ring',
      items: [
        { slot: 0, name: 'Hourglass Sand', count: 20, quality: 'UNCOMMON', icon: 'trinket', info: 'Removes Bronze Affliction (Chromaggus)' },
        { slot: 1, name: 'Primal Hakkari Idol', count: 4, quality: 'RARE', icon: 'helm', info: "Zul'Gurub Head/Legs Enchant" }
      ]
    }
  ]
};

const INITIAL_CHAT_MESSAGES = [
  { id: 'm1', time: '19:42', author: 'Persetron Ironward', class: 'WARRIOR', text: 'Нагадую, о 20:30 збираємо 10-ку Керчука.' },
  {
    id: 'm2',
    time: '19:45',
    author: 'Vaelen Sunstrider',
    class: 'MAGE',
    text: '!FWL~v4~P1:i-mc1,i-bd4~P2:i-bwl1',
    fwlLink: {
      player: 'Vaelen Sunstrider',
      class: 'MAGE',
      items: [
        { id: 'i-mc1', tier: 'P1' },
        { id: 'i-bd4', tier: 'P1' },
        { id: 'i-bwl1', tier: 'P2' }
      ]
    }
  }
];

const NAV_TABS = [
  { id: 'raids', label: 'Рейди & Вішліст' },
  { id: 'rosters', label: 'Ростери & Склад' },
  { id: 'calendar', label: 'Календар' },
  { id: 'professions', label: 'Професії' },
  { id: 'bank', label: 'Банк' }
];

// ============================================================================
// АВТЕНТИЧНІ SVG-ІКОНКИ ПРЕДМЕТІВ У СТИЛІ WOW (БЕЗ ЕМОДЗІ)
// ============================================================================

function WoWItemIcon({ type = 'helm', size = 28 }) {
  const palette = {
    helm: { bg: '#261838', fg: '#d8b4fe', accent: '#f5c542' },
    neck: { bg: '#16293d', fg: '#7dd3fc', accent: '#f5c542' },
    shoulder: { bg: '#2c1f16', fg: '#e2b98d', accent: '#6ee7b7' },
    cloak: { bg: '#2e1218', fg: '#f87171', accent: '#fbbf24' },
    chest: { bg: '#1e1b3a', fg: '#a5b4fc', accent: '#facc15' },
    wrist: { bg: '#292118', fg: '#d6bc8b', accent: '#60a5fa' },
    hands: { bg: '#1e2720', fg: '#a7f3d0', accent: '#eab308' },
    waist: { bg: '#2d1c14', fg: '#fdba74', accent: '#fcd34d' },
    legs: { bg: '#1c2436', fg: '#93c5fd', accent: '#c084fc' },
    feet: { bg: '#241e19', fg: '#d6c3a5', accent: '#fbbf24' },
    ring: { bg: '#2b200e', fg: '#fde047', accent: '#38bdf8' },
    trinket: { bg: '#1d1233', fg: '#e879f9', accent: '#38bdf8' },
    staff: { bg: '#231433', fg: '#c084fc', accent: '#fb923c' },
    wand: { bg: '#122938', fg: '#67e8f9', accent: '#fde047' },
    flask: { bg: '#132a24', fg: '#34d399', accent: '#a7f3d0' },
    potion: { bg: '#301318', fg: '#fb7185', accent: '#fde047' },
    herb: { bg: '#102914', fg: '#4ade80', accent: '#bef264' },
    ingot: { bg: '#262422', fg: '#cbd5e1', accent: '#f59e0b' },
    crystal: { bg: '#241236', fg: '#d946ef', accent: '#67e8f9' },
    bomb: { bg: '#2b1810', fg: '#94a3b8', accent: '#f97316' }
  }[type] || { bg: '#211c16', fg: '#d6c7ac', accent: '#ffd100' };

  return (
    <svg width={size} height={size} viewBox="0 0 32 32" className="block shrink-0">
      <defs>
        <radialGradient id={`g-${type}`} cx="35%" cy="28%" r="75%">
          <stop offset="0%" stopColor={palette.fg} stopOpacity="0.32" />
          <stop offset="100%" stopColor={palette.bg} stopOpacity="1" />
        </radialGradient>
      </defs>
      <rect x="0" y="0" width="32" height="32" fill={`url(#g-${type})`} />
      {type === 'helm' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M7 22 C7 11 11 6 16 6 C21 6 25 11 25 22 L21 25 L19 19 L13 19 L11 25 Z" fill={palette.fg} />
          <path d="M16 6 L16 18" stroke={palette.accent} strokeWidth="2.2" />
          <circle cx="16" cy="11" r="2.2" fill={palette.accent} />
        </g>
      )}
      {type === 'ring' && (
        <g stroke="#000" strokeWidth="1.2">
          <circle cx="16" cy="18" r="8" fill="none" stroke={palette.fg} strokeWidth="4" />
          <polygon points="16,5 21,11 16,15 11,11" fill={palette.accent} />
        </g>
      )}
      {type === 'trinket' && (
        <g stroke="#000" strokeWidth="1.2">
          <polygon points="16,4 25,14 21,27 11,27 7,14" fill={palette.fg} />
          <polygon points="16,8 21,15 16,23 11,15" fill={palette.accent} />
        </g>
      )}
      {type === 'staff' && (
        <g stroke="#000" strokeWidth="1.1">
          <line x1="7" y1="26" x2="21" y2="11" stroke="#c79c6e" strokeWidth="3.5" strokeLinecap="round" />
          <circle cx="23" cy="9" r="5" fill={palette.accent} />
          <circle cx="23" cy="9" r="2.5" fill="#fff" opacity="0.85" />
        </g>
      )}
      {type === 'wand' && (
        <g stroke="#000" strokeWidth="1">
          <line x1="8" y1="25" x2="22" y2="11" stroke="#b5895a" strokeWidth="2.8" strokeLinecap="round" />
          <polygon points="24,5 25.5,8.5 29,10 25.5,11.5 24,15 22.5,11.5 19,10 22.5,8.5" fill={palette.accent} />
        </g>
      )}
      {type === 'chest' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M9 7 L13 9 L16 13 L19 9 L23 7 L26 13 L23 16 L24 26 L8 26 L9 16 L6 13 Z" fill={palette.fg} />
          <path d="M16 13 L16 26" stroke={palette.accent} strokeWidth="2" />
        </g>
      )}
      {type === 'shoulder' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M6 20 C6 11 11 7 18 7 C23 7 26 11 26 17 L21 24 L9 24 Z" fill={palette.fg} />
          <path d="M10 13 L22 13" stroke={palette.accent} strokeWidth="2.2" />
        </g>
      )}
      {type === 'cloak' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M11 6 L21 6 L25 25 L16 27 L7 25 Z" fill={palette.fg} />
          <circle cx="16" cy="9" r="2.5" fill={palette.accent} />
        </g>
      )}
      {type === 'neck' && (
        <g stroke="#000" strokeWidth="1.1">
          <path d="M8 9 C8 20 24 20 24 9" fill="none" stroke={palette.accent} strokeWidth="2.4" />
          <polygon points="16,16 21,21 16,27 11,21" fill={palette.fg} />
        </g>
      )}
      {(type === 'wrist' || type === 'waist') && (
        <g stroke="#000" strokeWidth="1.2">
          <rect x="6" y="11" width="20" height="10" rx="3" fill={palette.fg} />
          <rect x="13" y="10" width="6" height="12" rx="1" fill={palette.accent} />
        </g>
      )}
      {type === 'hands' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M10 25 L9 14 L12 8 L15 13 L17 7 L20 13 L23 9 L24 17 L21 25 Z" fill={palette.fg} />
        </g>
      )}
      {type === 'legs' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M9 6 L23 6 L25 26 L19 26 L16 15 L13 26 L7 26 Z" fill={palette.fg} />
        </g>
      )}
      {type === 'feet' && (
        <g stroke="#000" strokeWidth="1.2">
          <path d="M11 7 L19 7 L19 18 L26 21 L26 25 L10 25 Z" fill={palette.fg} />
        </g>
      )}
      {(type === 'flask' || type === 'potion') && (
        <g stroke="#000" strokeWidth="1.2">
          <rect x="13" y="5" width="6" height="4" fill="#c79c6e" />
          <path d="M13 9 L19 9 L25 21 C26 24 23 27 16 27 C9 27 6 24 7 21 Z" fill={palette.fg} />
          <ellipse cx="13" cy="19" rx="2.5" ry="4" fill="#fff" opacity="0.35" />
        </g>
      )}
      {type === 'herb' && (
        <g stroke="#000" strokeWidth="1.1">
          <path d="M16 26 C16 18 10 14 7 11 C13 10 16 13 16 17 C16 12 20 8 25 8 C23 14 20 17 16 21" fill={palette.fg} />
          <circle cx="16" cy="9" r="3.2" fill={palette.accent} />
        </g>
      )}
      {type === 'ingot' && (
        <g stroke="#000" strokeWidth="1.2">
          <polygon points="8,18 15,10 25,13 18,22" fill={palette.fg} />
          <polygon points="8,18 18,22 18,25 8,21" fill="#64748b" />
          <polygon points="18,22 25,13 25,16 18,25" fill={palette.accent} />
        </g>
      )}
      {type === 'crystal' && (
        <g stroke="#000" strokeWidth="1.1">
          <polygon points="16,4 23,13 19,27 13,27 9,13" fill={palette.fg} />
          <polygon points="16,4 19,14 16,27 13,14" fill={palette.accent} opacity="0.7" />
        </g>
      )}
      {type === 'bomb' && (
        <g stroke="#000" strokeWidth="1.2">
          <circle cx="15" cy="19" r="8" fill="#475569" />
          <path d="M19 12 C21 8 24 8 26 6" fill="none" stroke="#c79c6e" strokeWidth="2" />
          <circle cx="26" cy="6" r="2.5" fill={palette.accent} />
        </g>
      )}
      {/* Легкий бліковий кутик як у справжніх WoW іконок */}
      <rect x="0.5" y="0.5" width="31" height="31" fill="none" stroke="rgba(255,255,255,0.22)" strokeWidth="1" />
    </svg>
  );
}

// ============================================================================
// НАТИВНІ ПОВТОРЮВАНІ WOW-ВІДЖЕТИ (UIPanelButton, UIDropDownMenu, UICheckButton)
// ============================================================================

function WoWButton({ children, onClick, disabled = false, active = false, size = 'md', className = '', title }) {
  const pad = size === 'xs' ? 'px-1.5 py-0.5 text-[10px]' : size === 'sm' ? 'px-2.5 py-1 text-[11px]' : 'px-3.5 py-1 text-[12px]';
  return (
    <button
      type="button"
      title={title}
      disabled={disabled}
      onClick={onClick}
      className={`wow-btn relative inline-flex items-center justify-center gap-1 font-bold tracking-wide transition-none select-none ${pad} ${
        disabled ? 'wow-btn-disabled cursor-not-allowed' : active ? 'wow-btn-active cursor-pointer' : 'cursor-pointer'
      } ${className}`}
    >
      {children}
    </button>
  );
}

function WoWDropdown({ label, options, value, onChange, widthClass = 'w-full' }) {
  const [open, setOpen] = useState(false);
  const ref = useRef(null);

  useEffect(() => {
    const close = e => {
      if (ref.current && !ref.current.contains(e.target)) setOpen(false);
    };
    document.addEventListener('mousedown', close);
    return () => document.removeEventListener('mousedown', close);
  }, []);

  const current = options.find(o => o.value === value) || options[0];

  return (
    <div ref={ref} className={`relative ${widthClass}`}>
      <button
        type="button"
        onClick={() => setOpen(v => !v)}
        className="wow-dropdown w-full h-[26px] pl-2.5 pr-7 text-left text-[12px] text-white flex items-center justify-between cursor-pointer"
      >
        <span className="truncate [text-shadow:1px_1px_0_#000]">{label || current?.label}</span>
        {/* Фірмова квадратна кнопка-стрілка UIDropDownMenu справа */}
        <span className="wow-dropdown-arrow absolute right-[1px] top-[1px] bottom-[1px] w-[22px] flex items-center justify-center">
          <svg width="10" height="8" viewBox="0 0 10 8">
            <path d="M1 1.5 L5 6.5 L9 1.5 Z" fill="#ffd100" stroke="#000" strokeWidth="1" />
          </svg>
        </span>
      </button>

      {open && (
        <div className="wow-tooltip absolute left-0 top-[28px] min-w-full z-50 py-1.5 px-1">
          {options.map(opt => {
            const selected = opt.value === value;
            return (
              <button
                key={opt.value}
                type="button"
                onClick={() => {
                  onChange(opt.value);
                  setOpen(false);
                }}
                className="w-full px-2 py-1 text-left text-[12px] flex items-center gap-1.5 hover:bg-[#2a4a7a]/70 text-white cursor-pointer rounded-[1px]"
              >
                <span className="w-3 text-[#ffd100] font-bold">{selected ? '✓' : ''}</span>
                <span className={selected ? 'text-[#ffd100]' : 'text-white'}>{opt.label}</span>
              </button>
            );
          })}
        </div>
      )}
    </div>
  );
}

function WoWCheckbox({ checked, onChange, label, sublabel }) {
  return (
    <button
      type="button"
      onClick={() => onChange(!checked)}
      className="flex items-start gap-2 text-left cursor-pointer group"
    >
      <span className="wow-checkbox relative w-[20px] h-[20px] shrink-0 mt-0.5 flex items-center justify-center">
        {checked && (
          <svg width="18" height="18" viewBox="0 0 20 20" className="absolute -top-0.5 -right-0.5 drop-shadow-[0_1px_1px_#000]">
            <path d="M3 10 L8 15 L18 4" fill="none" stroke="#ffd100" strokeWidth="3.2" strokeLinecap="round" strokeLinejoin="round" />
            <path d="M3 10 L8 15 L18 4" fill="none" stroke="#fff3a1" strokeWidth="1.2" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        )}
      </span>
      <span className="leading-tight">
        <span className="block text-[12px] text-[#ffd100] group-hover:text-white [text-shadow:1px_1px_0_#000] font-bold">
          {label}
        </span>
        {sublabel && <span className="block text-[10px] text-[#b8b0a0] mt-0.5">{sublabel}</span>}
      </span>
    </button>
  );
}

// ============================================================================
// ГОЛОВНИЙ КОМПОНЕНТ: АВТЕНТИЧНИЙ BLIZZARD WOW UI
// ============================================================================

export default function App() {
  // Стани налаштувань та синхронізації (демо-контроли зверху)
  const [autoUpdate, setAutoUpdate] = useState(false);
  const [syncVisualState, setSyncVisualState] = useState('idle'); // idle | syncing | queued
  const [queueReason, setQueueReason] = useState('instance'); // combat | instance | both
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [manualSyncCooldown, setManualSyncCooldown] = useState(0);

  // Основна навігація
  const [activeNav, setActiveNav] = useState('raids'); // raids | rosters | calendar | professions | bank
  const [raidSubTab, setRaidSubTab] = useState('paperdoll'); // catalog | sets | paperdoll
  const [chatOpen, setChatOpen] = useState(true);
  const [toast, setToast] = useState(null);

  // Живий WoW GameTooltip
  const [tooltip, setTooltip] = useState(null); // { x, y, title, titleColor, lines: [{text, color}] }

  // Власна роль та офспек
  const [myMainRole, setMyMainRole] = useState('RDD');
  const [myOffRole, setMyOffRole] = useState('HEAL');
  const [roleDropdownOpen, setRoleDropdownOpen] = useState(false);

  // Вішліст / Рейди / Сети
  const [myWishlist, setMyWishlist] = useState(INITIAL_MY_WISHLIST);
  const [selectedRaidId, setSelectedRaidId] = useState('barrow-deeps');
  const [selectedBossId, setSelectedBossId] = useState('bd-b2');
  const [catalogSearch, setCatalogSearch] = useState('');
  const [selectedSetId, setSelectedSetId] = useState('set-mage-t1');
  const [slotConflict, setSlotConflict] = useState(null);

  // Ростери
  const [guildMembers, setGuildMembers] = useState(INITIAL_GUILD_MEMBERS);
  const [rosterGroups, setRosterGroups] = useState(INITIAL_ROSTER_GROUPS);
  const [activeRosterId, setActiveRosterId] = useState('r10-persetron');
  const [favoriteRosterIds, setFavoriteRosterIds] = useState(['r10-persetron']);
  const [guildSearch, setGuildSearch] = useState('');
  const [guildRoleFilter, setGuildRoleFilter] = useState('ALL');

  // Календар
  const [calendarEvents, setCalendarEvents] = useState(INITIAL_CALENDAR_EVENTS);
  const [calMonth, setCalMonth] = useState({ year: 2026, month: 11 });
  const [selectedCalDateISO, setSelectedCalDateISO] = useState('2026-12-24');
  const [selectedCalEventId, setSelectedCalEventId] = useState('ev2b');

  // Професії
  const [profViewMode, setProfViewMode] = useState('players');
  const [sharedProfsByPlayer, setSharedProfsByPlayer] = useState(INITIAL_SHARED_PROFESSIONS_BY_PLAYER);
  const [syncProfModalOpen, setSyncProfModalOpen] = useState(false);
  const [syncDraftSelection, setSyncDraftSelection] = useState(['tailoring']);
  const [favoriteProfPlayerIds, setFavoriteProfPlayerIds] = useState(['p7']);
  const [profPlayerSearch, setProfPlayerSearch] = useState('');
  const [selectedProfPlayerId, setSelectedProfPlayerId] = useState('p7');
  const [playerRecipeSearch, setPlayerRecipeSearch] = useState('');
  const [selectedProfCategoryId, setSelectedProfCategoryId] = useState('enchanting');
  const [profCraftSearch, setProfCraftSearch] = useState('');
  const [selectedCraftName, setSelectedCraftName] = useState('Enchant Weapon - Spell Power');

  // Гільдбанк
  const [guildBank] = useState(INITIAL_GUILD_BANK);
  const [activeBankTabId, setActiveBankTabId] = useState('btab-1');
  const [bankSearch, setBankSearch] = useState('');
  const [bankCooldown, setBankCooldown] = useState(0);

  // Чат
  const [chatMessages, setChatMessages] = useState(INITIAL_CHAT_MESSAGES);
  const [chatInput, setChatInput] = useState('');
  const [whisperTarget, setWhisperTarget] = useState(null);
  const [inspectedFwl, setInspectedFwl] = useState(null);
  const chatInputRef = useRef(null);

  const showToast = msg => {
    setToast(msg);
    setTimeout(() => setToast(prev => (prev === msg ? null : prev)), 3000);
  };

  useEffect(() => {
    if (manualSyncCooldown <= 0) return;
    const t = setInterval(() => setManualSyncCooldown(c => (c <= 1 ? 0 : c - 1)), 1000);
    return () => clearInterval(t);
  }, [manualSyncCooldown]);

  useEffect(() => {
    if (bankCooldown <= 0) return;
    const t = setInterval(() => setBankCooldown(c => (c <= 1 ? 0 : c - 1)), 1000);
    return () => clearInterval(t);
  }, [bankCooldown]);

  // Показ / приховування нативного GameTooltip
  const openItemTooltip = (e, item) => {
    if (!item) return;
    const q = QUALITY_COLORS[item.quality] || QUALITY_COLORS.COMMON;
    const lines = [];
    if (item.ilvl) lines.push({ text: `Item Level ${item.ilvl}`, color: '#ffd100' });
    if (item.slot) lines.push({ text: item.slot, color: '#ffffff' });
    if (item.stats) lines.push({ text: item.stats, color: '#1eff00' });
    if (item.info) lines.push({ text: item.info, color: '#1eff00' });
    if (item.count && item.count > 1) lines.push({ text: `Stack: ${item.count}`, color: '#c0b8a8' });
    if (item.bossName) lines.push({ text: `Source: ${item.bossName}`, color: '#9d9d9d' });
    setTooltip({
      x: Math.min(window.innerWidth - 290, e.clientX + 16),
      y: Math.min(window.innerHeight - 150, e.clientY + 14),
      title: item.name,
      titleColor: q.hex,
      lines
    });
  };

  const moveTooltip = e => {
    if (!tooltip) return;
    setTooltip(prev =>
      prev
        ? {
            ...prev,
            x: Math.min(window.innerWidth - 290, e.clientX + 16),
            y: Math.min(window.innerHeight - 150, e.clientY + 14)
          }
        : null
    );
  };

  const closeTooltip = () => setTooltip(null);

  // Логіка вішлісту (per-slot capacity: P1=1, P2=2, P3=3; Finger/Trinket=2/2)
  const getSlotUsage = (slot, tier) =>
    Object.entries(myWishlist)
      .filter(([id, t]) => t === tier && ALL_ITEMS_MAP[id]?.slot === slot)
      .map(([id]) => id);

  const getTierSlotCapacity = (slot, tier) => {
    if (MULTI_CAPACITY_SLOTS.includes(slot)) return 2;
    if (tier === 'P1') return 1;
    if (tier === 'P2') return 2;
    return 3;
  };

  const handleSetWishlistPriority = (itemId, tier) => {
    const item = ALL_ITEMS_MAP[itemId];
    if (!item) return;
    if (tier === null) {
      setMyWishlist(prev => {
        const next = { ...prev };
        delete next[itemId];
        return next;
      });
      setSlotConflict(null);
      return;
    }
    if (myWishlist[itemId] === tier) return;

    const maxCap = getTierSlotCapacity(item.slot, tier);
    const currentInSlot = getSlotUsage(item.slot, tier).filter(id => id !== itemId);
    if (currentInSlot.length >= maxCap) {
      if (maxCap === 1) {
        setSlotConflict({ newItemId: itemId, existingItemId: currentInSlot[0], tier, slot: item.slot });
      } else {
        showToast(`Ліміт слоту ${item.slot} (${maxCap}/${maxCap}) у ${tier} заповнено.`);
      }
      return;
    }
    setMyWishlist(prev => ({ ...prev, [itemId]: tier }));
    setSlotConflict(null);
    showToast(`[${item.name}] → ${tier}`);
  };

  const handleUpdateMyRole = (nextMain, nextOff) => {
    const cleanOff = nextOff === nextMain ? null : nextOff;
    setMyMainRole(nextMain);
    setMyOffRole(cleanOff);
    setGuildMembers(prev => prev.map(m => (m.id === 'p1' ? { ...m, mainRole: nextMain, offRole: cleanOff } : m)));
  };

  const handleTriggerManualSync = () => {
    if (manualSyncCooldown > 0) return;
    setManualSyncCooldown(12);
    setSyncVisualState('syncing');
    setTimeout(() => {
      setSyncVisualState('idle');
      showToast('Синхронізацію завершено (SYNC_CHECK)');
    }, 1700);
  };

  const handleShareWishlist = () => {
    const entries = Object.entries(myWishlist).map(([id, tier]) => ({ id, tier }));
    setChatMessages(prev => [
      ...prev,
      {
        id: 'm-' + Date.now(),
        time: new Date().toTimeString().slice(0, 5),
        author: 'Savant Moltenmind',
        class: 'MAGE',
        text: `!FWL~v4~(${entries.length})`,
        fwlLink: { player: 'Savant Moltenmind', class: 'MAGE', items: entries }
      }
    ]);
    setChatOpen(true);
    showToast('!FWL надіслано у /g');
  };

  const handleSendChat = e => {
    e.preventDefault();
    const txt = chatInput.trim();
    if (!txt) return;
    setChatMessages(prev => [
      ...prev,
      {
        id: 'm-' + Date.now(),
        time: new Date().toTimeString().slice(0, 5),
        author: 'Savant Moltenmind',
        class: 'MAGE',
        text: txt,
        whisperTo: whisperTarget?.name || null
      }
    ]);
    setChatInput('');
  };

  const handleWhisperPlayer = member => {
    setChatOpen(true);
    setWhisperTarget({ name: member.name, class: member.class });
    setTimeout(() => chatInputRef.current?.focus(), 30);
  };

  const handleAddToRoster = (pid, target) => {
    setRosterGroups(prev =>
      prev.map(r => {
        if (r.id !== activeRosterId) return r;
        const c = r.coreIds.filter(id => id !== pid);
        const b = r.benchIds.filter(id => id !== pid);
        return target === 'CORE' ? { ...r, coreIds: [...c, pid], benchIds: b } : { ...r, coreIds: c, benchIds: [...b, pid] };
      })
    );
  };

  const handleRemoveFromRoster = pid => {
    setRosterGroups(prev =>
      prev.map(r =>
        r.id === activeRosterId
          ? { ...r, coreIds: r.coreIds.filter(id => id !== pid), benchIds: r.benchIds.filter(id => id !== pid) }
          : r
      )
    );
  };

  // Похідні дані
  const currentRaid = RAIDS_DATA.find(r => r.id === selectedRaidId) || RAIDS_DATA[0];
  const currentBoss = currentRaid.bosses.find(b => b.id === selectedBossId) || currentRaid.bosses[0];
  const currentSet = SETS_DATA.find(s => s.id === selectedSetId) || SETS_DATA[0];
  const activeRoster = rosterGroups.find(r => r.id === activeRosterId) || rosterGroups[0];
  const getPlayerById = id => guildMembers.find(m => m.id === id);

  const globalCatalogSearchResults = useMemo(() => {
    const q = catalogSearch.trim().toLowerCase();
    if (!q) return [];
    const out = [];
    RAIDS_DATA.forEach(r =>
      r.bosses.forEach(b =>
        b.items.forEach(it => {
          if (it.name.toLowerCase().includes(q) || r.name.toLowerCase().includes(q) || b.name.toLowerCase().includes(q)) {
            out.push({ ...it, raidName: r.name, bossName: b.name });
          }
        })
      )
    );
    return out;
  }, [catalogSearch]);

  const filteredGuildMembers = useMemo(() => {
    const q = guildSearch.trim().toLowerCase();
    const list = guildMembers.filter(m => {
      const ok = !q || m.name.toLowerCase().includes(q) || m.spec.toLowerCase().includes(q);
      if (!ok) return false;
      if (guildRoleFilter === 'ALL') return true;
      return m.mainRole === guildRoleFilter || m.offRole === guildRoleFilter;
    });
    if (guildRoleFilter !== 'ALL') {
      return [...list].sort((a, b) => (a.mainRole === guildRoleFilter ? 0 : 1) - (b.mainRole === guildRoleFilter ? 0 : 1));
    }
    return list;
  }, [guildMembers, guildSearch, guildRoleFilter]);

  const calendarGridDays = useMemo(() => {
    const { year, month } = calMonth;
    const first = new Date(year, month, 1);
    const total = new Date(year, month + 1, 0).getDate();
    const offset = (first.getDay() + 6) % 7;
    const cells = [];
    for (let i = 0; i < offset; i++) cells.push(null);
    for (let d = 1; d <= total; d++) {
      cells.push({
        day: d,
        iso: `${year}-${String(month + 1).padStart(2, '0')}-${String(d).padStart(2, '0')}`
      });
    }
    while (cells.length % 7 !== 0) cells.push(null);
    return cells;
  }, [calMonth]);

  const selectedDayEvents = useMemo(
    () => calendarEvents.filter(e => e.dateISO === selectedCalDateISO),
    [calendarEvents, selectedCalDateISO]
  );

  const sortedProfPlayers = useMemo(() => {
    const q = profPlayerSearch.trim().toLowerCase();
    return guildMembers
      .filter(m => !q || m.name.toLowerCase().includes(q))
      .sort((a, b) => {
        const af = favoriteProfPlayerIds.includes(a.id) ? 1 : 0;
        const bf = favoriteProfPlayerIds.includes(b.id) ? 1 : 0;
        if (af !== bf) return bf - af;
        const as = (sharedProfsByPlayer[a.id]?.length || 0) > 0 ? 1 : 0;
        const bs = (sharedProfsByPlayer[b.id]?.length || 0) > 0 ? 1 : 0;
        if (as !== bs) return bs - as;
        return a.name.localeCompare(b.name);
      });
  }, [guildMembers, profPlayerSearch, favoriteProfPlayerIds, sharedProfsByPlayer]);

  const selectedProfPlayer = guildMembers.find(m => m.id === selectedProfPlayerId) || sortedProfPlayers[0];

  const recipesByProfession = useMemo(() => {
    const map = {};
    ALL_PROFESSIONS_META.forEach(pm => {
      map[pm.id] = {};
    });
    Object.entries(sharedProfsByPlayer).forEach(([pid, plist]) => {
      const m = getPlayerById(pid);
      if (!m) return;
      plist.forEach(pe => {
        pe.recipes.forEach(rn => {
          if (!map[pe.profId][rn]) map[pe.profId][rn] = [];
          map[pe.profId][rn].push({ ...m, skill: pe.skill });
        });
      });
    });
    return map;
  }, [sharedProfsByPlayer, guildMembers]);

  const activeCategoryRecipes = useMemo(() => {
    const q = profCraftSearch.trim().toLowerCase();
    return Object.keys(recipesByProfession[selectedProfCategoryId] || {})
      .filter(r => !q || r.toLowerCase().includes(q))
      .sort();
  }, [recipesByProfession, selectedProfCategoryId, profCraftSearch]);

  const activeRecipeName = activeCategoryRecipes.includes(selectedCraftName)
    ? selectedCraftName
    : activeCategoryRecipes[0] || null;

  const activeRecipeCrafters = useMemo(() => {
    if (!activeRecipeName) return [];
    return [...(recipesByProfession[selectedProfCategoryId]?.[activeRecipeName] || [])].sort(
      (a, b) => (a.online === b.online ? a.name.localeCompare(b.name) : a.online ? -1 : 1)
    );
  }, [recipesByProfession, selectedProfCategoryId, activeRecipeName]);

  const activeBankTab = guildBank.tabs.find(t => t.id === activeBankTabId) || guildBank.tabs[0];
  const activeBankSlotsMap = useMemo(() => {
    const m = {};
    (activeBankTab?.items || []).forEach(it => {
      m[it.slot] = it;
    });
    return m;
  }, [activeBankTab]);

  const queueTooltipText =
    queueReason === 'combat'
      ? 'Черга синхронізації на паузі, тому що ви в бою'
      : queueReason === 'instance'
      ? 'Черга синхронізації на паузі, тому що ви в інстансі'
      : 'Черга синхронізації на паузі, тому що ви в інстансі або в бою';

  return (
    <div className="min-h-screen w-full flex flex-col items-center justify-center p-2 sm:p-4 select-none wow-world-backdrop">
      {/* ==================== ВБУДОВАНІ АВТЕНТИЧНІ BLIZZARD WOW CSS-КЛАСИ ==================== */}
      <style>{`
        .wow-world-backdrop {
          font-family: "Trebuchet MS", "Arial Narrow", "Segoe UI", sans-serif;
          background:
            radial-gradient(ellipse at 50% 25%, rgba(28, 36, 46, 0.72) 0%, rgba(8, 10, 14, 0.96) 72%),
            #07080a;
          color: #e8dec8;
        }

        /* Головна металева рамка PortraitFrameTemplate */
        .wow-frame {
          background-color: #1a1714;
          background-image:
            radial-gradient(circle at 20% 20%, rgba(255,255,255,0.03) 0%, transparent 45%),
            repeating-linear-gradient(45deg, rgba(0,0,0,0.12) 0px, rgba(0,0,0,0.12) 2px, transparent 2px, transparent 6px),
            linear-gradient(180deg, #27231f 0%, #171411 100%);
          border: 3px solid #7d776b;
          box-shadow:
            0 0 0 1px #000,
            0 0 0 2px #3b3730,
            inset 0 1px 0 #c9c2b2,
            inset 1px 0 0 #a39b8b,
            inset 0 -1px 0 #26231e,
            inset -1px 0 0 #36322b,
            0 18px 46px rgba(0,0,0,0.94);
          border-radius: 4px;
        }

        /* Верхня металева балка заголовка TitleBg */
        .wow-titlebar {
          background: linear-gradient(180deg, #4b453c 0%, #302c26 48%, #211e1a 52%, #292520 100%);
          border-bottom: 2px solid #0d0c0a;
          box-shadow:
            inset 0 1px 0 rgba(255, 245, 220, 0.35),
            0 1px 0 rgba(190, 180, 160, 0.25);
        }

        /* Втиснута кам'яна панель InsetFrameTemplate */
        .wow-inset {
          background:
            linear-gradient(180deg, #100e0c 0%, #15120f 100%);
          border-top: 2px solid #080706;
          border-left: 2px solid #0a0908;
          border-right: 2px solid #595348;
          border-bottom: 2px solid #696256;
          box-shadow:
            inset 0 2px 10px rgba(0,0,0,0.92),
            0 0 0 1px #000;
          border-radius: 2px;
        }

        /* Металевий заголовок колонок WhoFrameColumnHeader / GuildFrameColumnHeader */
        .wow-col-header {
          background: linear-gradient(180deg, #464139 0%, #2c2823 50%, #1e1b18 52%, #26221e 100%);
          border-top: 1px solid #8a8275;
          border-bottom: 1px solid #000;
          box-shadow: inset 0 1px 0 rgba(255,255,255,0.2);
          color: #ffd100;
          text-shadow: 1px 1px 0 #000;
        }

        /* Фірмова червона глянцева кнопка Blizzard UIPanelButtonTemplate */
        .wow-btn {
          background: linear-gradient(180deg, #b8251e 0%, #87120d 48%, #610805 52%, #7d100c 100%);
          color: #ffd100;
          text-shadow: 1px 1px 0 #000;
          border-top: 1px solid #d4b886;
          border-left: 1px solid #a88e5e;
          border-right: 1px solid #6e5a38;
          border-bottom: 1px solid #4a3b22;
          box-shadow:
            0 0 0 1px #000,
            inset 0 1px 0 rgba(255, 200, 175, 0.45),
            inset 0 -1px 0 rgba(0, 0, 0, 0.55);
          border-radius: 3px;
        }
        .wow-btn:hover:not(:disabled) {
          background: linear-gradient(180deg, #d12e26 0%, #9e1711 48%, #750b07 52%, #941510 100%);
          color: #fff2a6;
          box-shadow:
            0 0 0 1px #000,
            inset 0 0 8px rgba(140, 190, 255, 0.35),
            inset 0 1px 0 rgba(255, 225, 200, 0.6);
        }
        .wow-btn:active:not(:disabled) {
          background: linear-gradient(180deg, #5e0906 0%, #7d110c 52%, #941711 100%);
          transform: translate(0.5px, 0.5px);
        }
        .wow-btn-active {
          background: linear-gradient(180deg, #d9352b 0%, #a31812 48%, #780c08 52%, #9c1711 100%);
          border-color: #ffe399;
          color: #ffffff;
          box-shadow:
            0 0 0 1px #000,
            0 0 6px rgba(255, 209, 0, 0.45),
            inset 0 1px 0 rgba(255, 230, 190, 0.65);
        }
        .wow-btn-disabled {
          background: linear-gradient(180deg, #4f4e4c 0%, #363534 50%, #292827 100%);
          color: #878580;
          border-color: #5c5a56;
          box-shadow: 0 0 0 1px #000;
        }

        /* Сіро-металева другорядна кнопка UIMenuButtonStretchTemplate */
        .wow-stone-btn {
          background: linear-gradient(180deg, #433e36 0%, #2d2924 50%, #1f1c18 52%, #292520 100%);
          color: #ffd100;
          text-shadow: 1px 1px 0 #000;
          border-top: 1px solid #8f8677;
          border-left: 1px solid #6e675b;
          border-right: 1px solid #3d3830;
          border-bottom: 1px solid #2b2721;
          box-shadow: 0 0 0 1px #000;
          border-radius: 2px;
        }
        .wow-stone-btn:hover {
          color: #fff;
          background: linear-gradient(180deg, #544e44 0%, #3a352e 50%, #292520 100%);
        }

        /* Нативний UIDropDownMenuTemplate */
        .wow-dropdown {
          background: linear-gradient(180deg, #060606 0%, #12110f 100%);
          border-top: 1px solid #2e2b26;
          border-left: 1px solid #3b3730;
          border-right: 1px solid #756e62;
          border-bottom: 1px solid #8a8274;
          box-shadow: inset 0 2px 4px rgba(0,0,0,0.95), 0 0 0 1px #000;
          border-radius: 2px;
        }
        .wow-dropdown-arrow {
          background: linear-gradient(180deg, #a6221b 0%, #730e0a 52%, #590805 100%);
          border-left: 1px solid #8f774d;
          box-shadow: inset 0 1px 0 rgba(255,210,180,0.45);
        }

        /* Нативне поле вводу InputBoxTemplate / SearchBoxTemplate */
        .wow-input {
          background: #060605;
          color: #ffffff;
          border-top: 1px solid #2b2824;
          border-left: 1px solid #36322c;
          border-right: 1px solid #7a7366;
          border-bottom: 1px solid #8f8778;
          box-shadow: inset 0 2px 5px rgba(0,0,0,0.95), 0 0 0 1px #000;
          border-radius: 2px;
        }
        .wow-input:focus {
          outline: none;
          border-color: #ffd100;
        }

        /* Нативний UICheckButtonTemplate */
        .wow-checkbox {
          background: radial-gradient(circle at 40% 40%, #1c1915 0%, #090807 100%);
          border-top: 1px solid #332e28;
          border-left: 1px solid #3d3830;
          border-right: 1px solid #8c8475;
          border-bottom: 1px solid #9e9585;
          box-shadow: inset 0 1px 4px rgba(0,0,0,0.95), 0 0 0 1px #000;
          border-radius: 2px;
        }

        /* Нативний квадратний слот ItemButtonTemplate / UI-Backpack-EmptySlot */
        .wow-slot {
          background: radial-gradient(circle at center, #1e1b18 0%, #0e0c0a 72%, #050404 100%);
          border-top: 1px solid #1a1815;
          border-left: 1px solid #24211d;
          border-right: 1px solid #6e675c;
          border-bottom: 1px solid #7d7669;
          box-shadow: inset 0 2px 6px rgba(0,0,0,0.95), 0 0 0 1px #000;
          border-radius: 2px;
        }

        /* Нативний GameTooltip */
        .wow-tooltip {
          background: rgba(7, 9, 15, 0.94);
          border: 2px solid #8b94a6;
          box-shadow:
            0 0 0 1px #000,
            inset 0 0 0 1px #272d3b,
            0 8px 24px rgba(0,0,0,0.95);
          border-radius: 3px;
        }

        /* Нижні трапецієподібні вкладки CharacterFrameTabButtonTemplate */
        .wow-bottom-tab {
          position: relative;
          background: linear-gradient(180deg, #211d19 0%, #141210 100%);
          color: #ffd100;
          text-shadow: 1px 1px 0 #000;
          border: 2px solid #6b655a;
          border-top: none;
          border-bottom-left-radius: 8px;
          border-bottom-right-radius: 8px;
          box-shadow: 0 3px 6px rgba(0,0,0,0.85), inset 0 -1px 0 rgba(255,255,255,0.12);
        }
        .wow-bottom-tab:hover {
          color: #ffffff;
          border-color: #a39b8c;
        }
        .wow-bottom-tab-active {
          background: linear-gradient(180deg, #1b1815 0%, #26221d 100%);
          color: #ffffff;
          border: 2px solid #b5ada0;
          border-top: none;
          padding-top: 9px;
          margin-top: -3px;
          z-index: 25;
          box-shadow: 0 5px 10px rgba(0,0,0,0.92), inset 0 -1px 0 rgba(255,230,170,0.28);
        }

        /* Верхні підвкладки PanelTopTabButtonTemplate */
        .wow-top-tab {
          background: linear-gradient(180deg, #2b2620 0%, #191613 100%);
          color: #ffd100;
          text-shadow: 1px 1px 0 #000;
          border: 2px solid #5c564c;
          border-bottom: none;
          border-top-left-radius: 6px;
          border-top-right-radius: 6px;
        }
        .wow-top-tab-active {
          background: linear-gradient(180deg, #423b32 0%, #1a1714 100%);
          color: #ffffff;
          border-color: #aba395;
          box-shadow: inset 0 1px 0 rgba(255,255,255,0.28);
        }

        /* Блізівський скролбар всередині списків */
        .wow-scroll::-webkit-scrollbar {
          width: 12px;
        }
        .wow-scroll::-webkit-scrollbar-track {
          background: #0a0908;
          border-left: 1px solid #3b362f;
        }
        .wow-scroll::-webkit-scrollbar-thumb {
          background: linear-gradient(90deg, #6e6556 0%, #4d463c 50%, #36312a 100%);
          border: 1px solid #9c917e;
          border-radius: 2px;
        }
      `}</style>

      {/* ==================== ПАНЕЛЬ ТЕСТУВАННЯ СТАНІВ (ПОЗА ВІКНОМ ГРИ) ==================== */}
      <div className="w-full max-w-[1300px] mb-3 px-3 py-1.5 rounded bg-black/70 border border-[#3a3630] flex flex-wrap items-center justify-between gap-2 text-[11px]">
        <div className="flex items-center gap-2 text-[#c9bfa8]">
          <span className="px-2 py-0.5 rounded bg-[#6b120d] border border-[#b5975c] text-[#ffd100] font-bold">
            Authentic Blizzard UI
          </span>
          <span>Нативні елементи WoW Classic (`PortraitFrame`, `UIPanelButton`, `UIDropDownMenu`, `GuildBankFrame`, `GameTooltip`)</span>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <span className="text-[#9d9586]">Статус Sync:</span>
          {[
            { id: 'idle', label: 'Idle' },
            { id: 'syncing', label: 'Syncing' },
            { id: 'queued', label: 'Queue (Lockdown)' }
          ].map(st => (
            <button
              key={st.id}
              onClick={() => setSyncVisualState(st.id)}
              className={`px-2 py-0.5 rounded border cursor-pointer ${
                syncVisualState === st.id
                  ? 'bg-[#6b120d] text-[#ffd100] border-[#d4b886] font-bold'
                  : 'bg-[#171512] text-[#a69e8e] border-[#3d3830] hover:text-white'
              }`}
            >
              {st.label}
            </button>
          ))}
        </div>
      </div>

      {/* ==================== ГОЛОВНЕ ІГРОВЕ ВІКНО WOW (PortraitFrameTemplate) ==================== */}
      <div className="w-full max-w-[1300px] relative">
        {/* КРУГЛИЙ ПОРТРЕТНИЙ МЕДАЛЬЙОН (PortraitFrameTemplate — виступає за верхній лівий кут) */}
        <div
          className="hidden sm:flex absolute -top-[14px] -left-[14px] w-[66px] h-[66px] rounded-full z-30 items-center justify-center"
          style={{
            background: 'radial-gradient(circle at 38% 30%, #2c5b8c 0%, #0e2238 65%, #060d17 100%)',
            border: '4px solid #9e9688',
            boxShadow:
              '0 0 0 2px #141210, 0 0 0 3px #4d473e, inset 0 2px 5px rgba(255,245,220,0.45), 0 6px 14px rgba(0,0,0,0.95)'
          }}
          title="Savant Moltenmind — ForeverGuild Hub"
        >
          {/* Герб Мага / Гільдії всередині портрета */}
          <svg width="42" height="42" viewBox="0 0 42 42">
            <circle cx="21" cy="21" r="18" fill="none" stroke="#ffd100" strokeOpacity="0.45" strokeWidth="1.2" />
            <path
              d="M21 6 L28 14 L25 32 L21 36 L17 32 L14 14 Z"
              fill="#3fc7eb"
              stroke="#000"
              strokeWidth="1.4"
            />
            <polygon points="21,10 24,18 21,25 18,18" fill="#ffd100" stroke="#000" strokeWidth="1" />
          </svg>
        </div>

        {/* КОРПУС ВІКНА WOW */}
        <div className="wow-frame flex flex-col overflow-visible relative">
          {/* -------------------- TITLEBAR (TitleBg) -------------------- */}
          <header className="wow-titlebar relative px-3 py-1.5 sm:pl-[62px] flex flex-wrap items-center justify-between gap-2 z-20">
            {/* Ліва частина: Заголовок + дропдаун персонажа з ролями (оф-роль у сірому квадратику) */}
            <div className="flex flex-wrap items-center gap-3">
              <span className="text-[14px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000] tracking-wide">
                ForeverGuild Hub
              </span>

              {/* Дропдаун Savant Moltenmind у стилі UIDropDownMenu зліва */}
              <div className="relative">
                <button
                  type="button"
                  onClick={() => setRoleDropdownOpen(v => !v)}
                  className="wow-dropdown h-[24px] pl-2 pr-7 flex items-center gap-1.5 text-[11px] cursor-pointer"
                >
                  <span className="font-bold [text-shadow:1px_1px_0_#000]" style={{ color: CLASS_COLORS.MAGE.hex }}>
                    Savant Moltenmind
                  </span>
                  <span
                    className="px-1 text-[9px] font-mono font-bold border rounded-[1px]"
                    style={{
                      color: ROLE_META[myMainRole].color,
                      backgroundColor: ROLE_META[myMainRole].bg,
                      borderColor: ROLE_META[myMainRole].border
                    }}
                  >
                    {myMainRole}
                  </span>
                  {myOffRole && (
                    <span className="px-1 text-[9px] font-mono font-bold border rounded-[1px] bg-[#2a2927] text-[#a8a49c] border-[#5c5952]">
                      {myOffRole}
                    </span>
                  )}
                  <span className="wow-dropdown-arrow absolute right-[1px] top-[1px] bottom-[1px] w-[20px] flex items-center justify-center">
                    <svg width="9" height="7" viewBox="0 0 10 8">
                      <path d="M1 1.5 L5 6.5 L9 1.5 Z" fill="#ffd100" stroke="#000" strokeWidth="1" />
                    </svg>
                  </span>
                </button>

                {roleDropdownOpen && (
                  <div className="wow-tooltip absolute left-0 top-[27px] w-60 p-2.5 z-50 space-y-2">
                    <div className="flex items-center justify-between border-b border-[#3a4152] pb-1">
                      <span className="text-[11px] font-bold text-[#ffd100]">Моя роль та офспек</span>
                      <button
                        type="button"
                        onClick={() => setRoleDropdownOpen(false)}
                        className="text-[#c0b8a8] hover:text-white text-xs font-bold cursor-pointer"
                      >
                        ✕
                      </button>
                    </div>
                    <div className="space-y-1">
                      <div className="text-[10px] text-[#b8b0a0]">Основна роль</div>
                      <div className="grid grid-cols-4 gap-1">
                        {Object.keys(ROLE_META).map(r => (
                          <WoWButton
                            key={r}
                            size="xs"
                            active={myMainRole === r}
                            onClick={() => handleUpdateMyRole(r, myOffRole)}
                          >
                            {r}
                          </WoWButton>
                        ))}
                      </div>
                    </div>
                    <div className="space-y-1">
                      <div className="text-[10px] text-[#b8b0a0]">Офспек</div>
                      <div className="grid grid-cols-5 gap-1">
                        <WoWButton size="xs" active={!myOffRole} onClick={() => handleUpdateMyRole(myMainRole, null)}>
                          —
                        </WoWButton>
                        {Object.keys(ROLE_META).map(r => (
                          <WoWButton
                            key={r}
                            size="xs"
                            disabled={r === myMainRole}
                            active={myOffRole === r}
                            onClick={() => handleUpdateMyRole(myMainRole, r)}
                          >
                            {r}
                          </WoWButton>
                        ))}
                      </div>
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Права частина шапки: Syncing / Queue + умовна кнопка Sync + Налаштування + Чат + Нативна кнопка Close X */}
            <div className="flex items-center gap-1.5">
              {/* Індикатор Syncing (спінер зі стрілочками) */}
              {syncVisualState === 'syncing' && (
                <div className="px-2 py-0.5 rounded-[2px] bg-[#0e2115] border border-[#2f8048] text-[#4cff85] text-[11px] font-bold flex items-center gap-1.5 [text-shadow:1px_1px_0_#000]">
                  <svg width="12" height="12" viewBox="0 0 24 24" className="animate-spin">
                    <path
                      d="M21 12a9 9 0 1 1-2.64-6.36M21 3v6h-6"
                      fill="none"
                      stroke="#4cff85"
                      strokeWidth="2.5"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                    />
                  </svg>
                  <span>Syncing</span>
                </div>
              )}

              {/* Індикатор Queue (пауза + нативний GameTooltip) */}
              {syncVisualState === 'queued' && (
                <div
                  onMouseEnter={e =>
                    setTooltip({
                      x: Math.min(window.innerWidth - 290, e.clientX - 180),
                      y: e.clientY + 18,
                      title: 'Синхронізація на паузі',
                      titleColor: '#ffd100',
                      lines: [{ text: queueTooltipText, color: '#ffffff' }]
                    })
                  }
                  onMouseLeave={closeTooltip}
                  className="px-2 py-0.5 rounded-[2px] bg-[#2e1e08] border border-[#b3862d] text-[#ffd100] text-[11px] font-bold flex items-center gap-1 cursor-help [text-shadow:1px_1px_0_#000]"
                >
                  <span>⏸</span>
                  <span>Queue</span>
                </div>
              )}

              {/* Умовна кнопка Sync (видима ТІЛЬКИ якщо Auto Update вимкнено) */}
              {!autoUpdate && (
                <WoWButton size="sm" disabled={manualSyncCooldown > 0} onClick={handleTriggerManualSync}>
                  {manualSyncCooldown > 0 ? `Sync (${manualSyncCooldown}s)` : 'Sync'}
                </WoWButton>
              )}

              <button
                type="button"
                onClick={() => setSettingsOpen(true)}
                className="wow-stone-btn h-[22px] px-2 text-[11px] font-bold cursor-pointer"
                title="Налаштування аддону"
              >
                ⚙
              </button>

              <button
                type="button"
                onClick={() => setChatOpen(v => !v)}
                className="wow-stone-btn h-[22px] px-2 text-[11px] font-bold cursor-pointer"
                title="Гільд-чат"
              >
                Чат
              </button>

              {/* Нативна кнопка закриття UIPanelCloseButton */}
              <button
                type="button"
                onClick={() => showToast('UIPanelCloseButton (ESC)')}
                className="wow-btn w-[22px] h-[22px] p-0 flex items-center justify-center text-[13px] leading-none cursor-pointer"
                title="Close (ESC)"
              >
                ✕
              </button>
            </div>
          </header>

          {/* -------------------- ТІЛО ВІКНА + ДОК ЧАТУ -------------------- */}
          <div className="flex min-h-[600px] max-h-[76vh]">
            <main className="flex-1 overflow-y-auto wow-scroll p-3">
              {/* ==================== ВКЛАДКА 1: РЕЙДИ & ВІШЛІСТ ==================== */}
              {activeNav === 'raids' && (
                <div className="space-y-2.5">
                  {/* Верхні блізівські підвкладки (PanelTopTabButtonTemplate) + !FWL */}
                  <div className="flex flex-wrap items-end justify-between gap-2 border-b-2 border-[#6b655a] px-1">
                    <div className="flex items-end gap-1 -mb-[2px]">
                      {[
                        { id: 'catalog', label: 'Каталог Рейдів' },
                        { id: 'sets', label: 'Сети' },
                        { id: 'paperdoll', label: 'PaperDoll' }
                      ].map(t => (
                        <button
                          key={t.id}
                          type="button"
                          onClick={() => setRaidSubTab(t.id)}
                          className={`px-3.5 py-1.5 text-[12px] font-bold cursor-pointer ${
                            raidSubTab === t.id ? 'wow-top-tab wow-top-tab-active pb-2' : 'wow-top-tab'
                          }`}
                        >
                          {t.label}
                        </button>
                      ))}
                    </div>

                    <div className="flex items-center gap-2 pb-1.5 text-[11px]">
                      <span className="text-[#c9bfa8] [text-shadow:1px_1px_0_#000]">
                        Finger P1: <strong className="text-[#ffd100]">{getSlotUsage('Finger', 'P1').length}/2</strong>
                      </span>
                      <span className="text-[#c9bfa8] [text-shadow:1px_1px_0_#000]">
                        Trinket P1: <strong className="text-[#ffd100]">{getSlotUsage('Trinket', 'P1').length}/2</strong>
                      </span>
                      <WoWButton size="sm" onClick={handleShareWishlist}>
                        Share !FWL
                      </WoWButton>
                    </div>
                  </div>

                  {/* Inline-конфлікт слоту */}
                  {slotConflict && (
                    <div className="wow-tooltip p-2.5 flex flex-wrap items-center justify-between gap-2 text-[12px]">
                      <div>
                        Замінити{' '}
                        <strong style={{ color: QUALITY_COLORS.EPIC.hex }}>
                          [{ALL_ITEMS_MAP[slotConflict.existingItemId]?.name}]
                        </strong>{' '}
                        на{' '}
                        <strong style={{ color: QUALITY_COLORS.EPIC.hex }}>
                          [{ALL_ITEMS_MAP[slotConflict.newItemId]?.name}]
                        </strong>{' '}
                        ({slotConflict.tier})?
                      </div>
                      <div className="flex gap-1.5">
                        <WoWButton
                          size="sm"
                          onClick={() => {
                            setMyWishlist(prev => {
                              const next = { ...prev };
                              delete next[slotConflict.existingItemId];
                              next[slotConflict.newItemId] = slotConflict.tier;
                              return next;
                            });
                            setSlotConflict(null);
                          }}
                        >
                          Замінити
                        </WoWButton>
                        <button
                          type="button"
                          onClick={() => setSlotConflict(null)}
                          className="wow-stone-btn px-2.5 py-1 text-[11px] font-bold cursor-pointer"
                        >
                          Скасувати
                        </button>
                      </div>
                    </div>
                  )}

                  {/* 1.1 PAPERDOLL (Справжній WoW CharacterFrame!) */}
                  {raidSubTab === 'paperdoll' && (
                    <div className="wow-inset p-3">
                      <div className="grid grid-cols-1 lg:grid-cols-12 gap-3 items-stretch">
                        {/* Ліва колонка: 6 класичних квадратних слотів CharacterFrame */}
                        <div className="lg:col-span-4 space-y-1.5">
                          {PAPERDOLL_LEFT_SLOTS.map(s => {
                            const eq = SAVANT_EQUIPPED[s.key];
                            const q = eq ? QUALITY_COLORS[eq.quality] : QUALITY_COLORS.COMMON;
                            const wishList = Object.entries(myWishlist)
                              .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                              .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));

                            return (
                              <div
                                key={s.key}
                                className="flex items-center gap-2 p-1 bg-[#12100e]/85 border border-[#38332b] rounded-[2px]"
                              >
                                <div
                                  onMouseEnter={e => eq && openItemTooltip(e, { ...eq, slot: s.label })}
                                  onMouseMove={moveTooltip}
                                  onMouseLeave={closeTooltip}
                                  className="wow-slot w-[38px] h-[38px] p-[2px] flex items-center justify-center shrink-0 cursor-pointer"
                                  style={{ borderColor: q.border, boxShadow: `inset 0 0 8px ${q.glow}, 0 0 0 1px #000` }}
                                >
                                  <WoWItemIcon type={s.icon} size={32} />
                                </div>
                                <div className="min-w-0 flex-1 leading-tight">
                                  <div className="flex justify-between items-center text-[11px]">
                                    <span className="font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">{s.label}</span>
                                    <span className="text-[10px] text-[#9e9688] truncate max-w-[140px]">
                                      {eq ? `${eq.name} (${eq.ilvl})` : 'Empty'}
                                    </span>
                                  </div>
                                  <div className="flex flex-wrap gap-1 mt-1">
                                    {wishList.length === 0 ? (
                                      <span className="text-[10px] text-[#666057]">—</span>
                                    ) : (
                                      wishList.map(({ item, tier }) => (
                                        <span
                                          key={item.id}
                                          onMouseEnter={e => openItemTooltip(e, item)}
                                          onMouseMove={moveTooltip}
                                          onMouseLeave={closeTooltip}
                                          className="px-1 py-0.2 bg-[#080706] border border-[#4d463b] text-[10px] cursor-help flex items-center gap-1"
                                        >
                                          <strong className="text-[#ffd100]">{tier}</strong>
                                          <span className="truncate max-w-[118px]" style={{ color: QUALITY_COLORS[item.quality].hex }}>
                                            {item.name}
                                          </span>
                                        </span>
                                      ))
                                    )}
                                  </div>
                                </div>
                              </div>
                            );
                          })}
                        </div>

                        {/* Центр: Камера персонажа (DressUpModel / Mage Arcane Backdrop) + Зброя знизу */}
                        <div className="lg:col-span-4 flex flex-col justify-between gap-2">
                          <div
                            className="flex-1 min-h-[265px] relative rounded-[2px] border-2 border-[#5c564b] flex flex-col items-center justify-between p-3 overflow-hidden"
                            style={{
                              background:
                                'radial-gradient(ellipse at 50% 35%, #2a3c61 0%, #151e33 52%, #090c14 100%)',
                              boxShadow: 'inset 0 0 28px rgba(0,0,0,0.92), 0 0 0 1px #000'
                            }}
                          >
                            {/* Ім'я та клас зверху як у CharacterFrame */}
                            <div className="text-center z-10">
                              <div className="text-[15px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                                Savant Moltenmind
                              </div>
                              <div className="text-[11px] text-white [text-shadow:1px_1px_0_#000]">
                                Level 60 <span style={{ color: CLASS_COLORS.MAGE.hex }}>Mage</span>
                              </div>
                            </div>

                            {/* Силует Мага на п'єдесталі (імітація 3D DressUpModel) */}
                            <svg width="118" height="145" viewBox="0 0 120 150" className="drop-shadow-[0_6px_12px_rgba(0,0,0,0.9)]">
                              <ellipse cx="60" cy="136" rx="40" ry="9" fill="#06080d" stroke="#5c6c8a" strokeWidth="1.2" />
                              <ellipse cx="60" cy="134" rx="30" ry="5" fill="#1b3152" opacity="0.65" />
                              {/* Посох */}
                              <line x1="94" y1="132" x2="88" y2="28" stroke="#c79c6e" strokeWidth="4" strokeLinecap="round" />
                              <circle cx="88" cy="24" r="9" fill="#3fc7eb" opacity="0.35" />
                              <circle cx="88" cy="24" r="4.5" fill="#e0f2fe" stroke="#3fc7eb" strokeWidth="1.5" />
                              {/* Мантія та плечі */}
                              <path d="M38 56 L82 56 L88 130 L32 130 Z" fill="#1e294a" stroke="#000" strokeWidth="1.5" />
                              <path d="M60 58 L60 130" stroke="#ffd100" strokeWidth="2.2" />
                              <path d="M30 48 C30 38 42 36 47 44 L44 60 L29 58 Z" fill="#6d28d9" stroke="#ffd100" strokeWidth="1.2" />
                              <path d="M90 48 C90 38 78 36 73 44 L76 60 L91 58 Z" fill="#6d28d9" stroke="#ffd100" strokeWidth="1.2" />
                              {/* Капюшон / Корона */}
                              <circle cx="60" cy="36" r="13" fill="#2e1065" stroke="#ffd100" strokeWidth="1.4" />
                              <circle cx="56" cy="36" r="1.8" fill="#7dd3fc" />
                              <circle cx="64" cy="36" r="1.8" fill="#7dd3fc" />
                            </svg>

                            {/* Стрілки оберту моделі ◄ ► + зведення лімітів слотів */}
                            <div className="w-full space-y-1.5 z-10">
                              <div className="flex items-center justify-center gap-2">
                                <button type="button" className="wow-stone-btn w-6 h-5 text-[10px] cursor-pointer">
                                  ◄
                                </button>
                                <button type="button" className="wow-stone-btn w-6 h-5 text-[10px] cursor-pointer">
                                  ►
                                </button>
                              </div>
                              <div className="grid grid-cols-3 gap-1 text-center text-[10px]">
                                {[
                                  { t: 'P1', sub: '1/sl • 2 R/T' },
                                  { t: 'P2', sub: '2/sl • 2 R/T' },
                                  { t: 'P3', sub: '3/sl • 2 R/T' }
                                ].map(({ t, sub }) => (
                                  <div key={t} className="bg-black/70 border border-[#4a443b] py-1 px-1">
                                    <div className="font-bold text-[#ffd100]">
                                      {t}: {Object.values(myWishlist).filter(v => v === t).length}
                                    </div>
                                    <div className="text-[9px] text-[#b8b0a0]">{sub}</div>
                                  </div>
                                ))}
                              </div>
                            </div>
                          </div>

                          {/* Нижні 2 слоти зброї точно під моделлю як у CharacterFrame */}
                          <div className="grid grid-cols-2 gap-1.5">
                            {PAPERDOLL_WEAPON_SLOTS.map(s => {
                              const eq = SAVANT_EQUIPPED[s.key];
                              const q = eq ? QUALITY_COLORS[eq.quality] : QUALITY_COLORS.COMMON;
                              const wishList = Object.entries(myWishlist)
                                .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                                .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));
                              return (
                                <div key={s.key} className="flex items-center gap-1.5 p-1 bg-[#12100e] border border-[#38332b]">
                                  <div
                                    onMouseEnter={e => eq && openItemTooltip(e, { ...eq, slot: s.label })}
                                    onMouseMove={moveTooltip}
                                    onMouseLeave={closeTooltip}
                                    className="wow-slot w-[36px] h-[36px] p-[2px] flex items-center justify-center shrink-0 cursor-pointer"
                                    style={{ borderColor: q.border }}
                                  >
                                    <WoWItemIcon type={s.icon} size={30} />
                                  </div>
                                  <div className="min-w-0 leading-tight">
                                    <div className="text-[10px] font-bold text-[#ffd100] truncate">{s.label}</div>
                                    {wishList.length > 0 ? (
                                      <div
                                        className="text-[9px] truncate"
                                        style={{ color: QUALITY_COLORS[wishList[0].item.quality].hex }}
                                      >
                                        {wishList[0].tier}: {wishList[0].item.name}
                                      </div>
                                    ) : (
                                      <div className="text-[9px] text-[#756e62]">—</div>
                                    )}
                                  </div>
                                </div>
                              );
                            })}
                          </div>
                        </div>

                        {/* Права колонка: 6 слотів (включно з Finger 2/2 і Trinket 2/2) */}
                        <div className="lg:col-span-4 space-y-1.5">
                          {PAPERDOLL_RIGHT_SLOTS.map(s => {
                            const eq = SAVANT_EQUIPPED[s.key];
                            const isMulti = MULTI_CAPACITY_SLOTS.includes(s.key);
                            const eqFirst = Array.isArray(eq) ? eq[0] : eq;
                            const q = eqFirst ? QUALITY_COLORS[eqFirst.quality] : QUALITY_COLORS.COMMON;
                            const wishList = Object.entries(myWishlist)
                              .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                              .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));

                            return (
                              <div
                                key={s.key}
                                className="flex items-center gap-2 p-1 bg-[#12100e]/85 border border-[#38332b] rounded-[2px]"
                              >
                                <div className="min-w-0 flex-1 text-right leading-tight">
                                  <div className="flex justify-between items-center text-[11px]">
                                    <span className="text-[10px] text-[#9e9688] truncate max-w-[140px]">
                                      {Array.isArray(eq)
                                        ? eq.map(e => `${e.slotNum}:${e.ilvl}`).join(' / ')
                                        : eq
                                        ? `${eq.name} (${eq.ilvl})`
                                        : 'Empty'}
                                    </span>
                                    <span className="font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                                      {s.label} {isMulti ? '(2/2)' : ''}
                                    </span>
                                  </div>
                                  <div className="flex flex-wrap justify-end gap-1 mt-1">
                                    {wishList.length === 0 ? (
                                      <span className="text-[10px] text-[#666057]">—</span>
                                    ) : (
                                      wishList.map(({ item, tier }) => (
                                        <span
                                          key={item.id}
                                          onMouseEnter={e => openItemTooltip(e, item)}
                                          onMouseMove={moveTooltip}
                                          onMouseLeave={closeTooltip}
                                          className="px-1 py-0.2 bg-[#080706] border border-[#4d463b] text-[10px] cursor-help flex items-center gap-1"
                                        >
                                          <strong className="text-[#ffd100]">{tier}</strong>
                                          <span className="truncate max-w-[118px]" style={{ color: QUALITY_COLORS[item.quality].hex }}>
                                            {item.name}
                                          </span>
                                        </span>
                                      ))
                                    )}
                                  </div>
                                </div>
                                <div
                                  onMouseEnter={e => eqFirst && openItemTooltip(e, { ...eqFirst, slot: s.label })}
                                  onMouseMove={moveTooltip}
                                  onMouseLeave={closeTooltip}
                                  className="wow-slot w-[38px] h-[38px] p-[2px] flex items-center justify-center shrink-0 cursor-pointer"
                                  style={{ borderColor: q.border, boxShadow: `inset 0 0 8px ${q.glow}, 0 0 0 1px #000` }}
                                >
                                  <WoWItemIcon type={s.icon} size={32} />
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>
                  )}

                  {/* 1.2 КАТАЛОГ РЕЙДІВ (Blizzard EncounterJournal) */}
                  {raidSubTab === 'catalog' && (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-2.5">
                      <div className="lg:col-span-4 wow-inset p-2 space-y-2">
                        <WoWDropdown
                          value={currentRaid.id}
                          options={RAIDS_DATA.map(r => ({ value: r.id, label: `${r.name} (${r.size})` }))}
                          onChange={val => {
                            const r = RAIDS_DATA.find(x => x.id === val);
                            if (r) {
                              setSelectedRaidId(r.id);
                              setSelectedBossId(r.bosses[0]?.id || '');
                            }
                          }}
                        />

                        <div className="space-y-1">
                          {currentRaid.bosses.map(boss => {
                            const active = currentBoss?.id === boss.id;
                            return (
                              <button
                                key={boss.id}
                                type="button"
                                onClick={() => setSelectedBossId(boss.id)}
                                className={`w-full px-2.5 py-2 text-left text-[12px] font-bold cursor-pointer border ${
                                  active
                                    ? 'bg-gradient-to-r from-[#4d3716] via-[#362710] to-[#1a150e] text-[#ffd100] border-[#c4a15e] [text-shadow:1px_1px_0_#000]'
                                    : 'bg-[#1a1714] text-[#d6ccb8] border-[#38332b] hover:border-[#7a7164]'
                                }`}
                              >
                                {boss.name}
                              </button>
                            );
                          })}
                        </div>
                      </div>

                      <div className="lg:col-span-8 wow-inset p-2.5 space-y-2">
                        <div className="flex flex-wrap items-center justify-between gap-2 pb-1.5 border-b border-[#3a352d]">
                          <div className="text-[13px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                            {catalogSearch.trim() ? `Search: "${catalogSearch.trim()}"` : `${currentRaid.name} — ${currentBoss?.name}`}
                          </div>
                          <div className="relative w-60">
                            <input
                              type="text"
                              value={catalogSearch}
                              onChange={e => setCatalogSearch(e.target.value)}
                              placeholder="Search item across all raids..."
                              className="wow-input w-full pl-2.5 pr-6 py-1 text-[11px]"
                            />
                            {catalogSearch && (
                              <button
                                type="button"
                                onClick={() => setCatalogSearch('')}
                                className="absolute right-1.5 top-1 text-[#a8a095] hover:text-white text-xs cursor-pointer"
                              >
                                ✕
                              </button>
                            )}
                          </div>
                        </div>

                        <div className="space-y-1.5">
                          {(catalogSearch.trim() ? globalCatalogSearchResults : currentBoss?.items || []).map(item => {
                            const currentTier = myWishlist[item.id] || null;
                            const q = QUALITY_COLORS[item.quality] || QUALITY_COLORS.EPIC;
                            return (
                              <div
                                key={item.id}
                                className="p-1.5 bg-[#171411] border border-[#3a352d] flex flex-wrap items-center justify-between gap-2"
                              >
                                <div className="flex items-center gap-2 min-w-0">
                                  <div
                                    onMouseEnter={e => openItemTooltip(e, item)}
                                    onMouseMove={moveTooltip}
                                    onMouseLeave={closeTooltip}
                                    className="wow-slot w-[36px] h-[36px] p-[2px] shrink-0 cursor-help"
                                    style={{ borderColor: q.border }}
                                  >
                                    <WoWItemIcon type={item.icon} size={30} />
                                  </div>
                                  <div className="min-w-0">
                                    <div className="text-[12px] font-bold [text-shadow:1px_1px_0_#000]" style={{ color: q.hex }}>
                                      [{item.name}] <span className="text-[10px] text-[#b0a899] font-normal">ilvl {item.ilvl}</span>
                                    </div>
                                    <div className="text-[11px] text-[#1eff00]">{item.stats}</div>
                                  </div>
                                </div>

                                <div className="flex items-center gap-1">
                                  {['P1', 'P2', 'P3'].map(tier => (
                                    <WoWButton
                                      key={tier}
                                      size="xs"
                                      active={currentTier === tier}
                                      onClick={() => handleSetWishlistPriority(item.id, tier)}
                                    >
                                      {tier}
                                    </WoWButton>
                                  ))}
                                  {currentTier && (
                                    <button
                                      type="button"
                                      onClick={() => handleSetWishlistPriority(item.id, null)}
                                      className="wow-stone-btn px-1.5 py-0.5 text-[10px] text-red-300 cursor-pointer"
                                    >
                                      ✕
                                    </button>
                                  )}
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>
                  )}

                  {/* 1.3 СЕТИ (Blizzard WardrobeSets — тільки Mage) */}
                  {raidSubTab === 'sets' && (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-2.5 items-start">
                      <div className="lg:col-span-4 wow-inset p-2 space-y-1">
                        <div className="wow-col-header px-2 py-1 text-[11px] font-bold">Mage Sets</div>
                        {SETS_DATA.map(s => {
                          const active = s.id === currentSet.id;
                          const cnt = s.pieces.filter(p => Boolean(myWishlist[p.id])).length;
                          return (
                            <button
                              key={s.id}
                              type="button"
                              onClick={() => setSelectedSetId(s.id)}
                              className={`w-full px-2.5 py-1.5 text-left cursor-pointer border ${
                                active
                                  ? 'bg-[#362812] border-[#c4a15e] text-[#ffd100]'
                                  : 'bg-[#171411] border-[#332e27] text-[#d6ccb8] hover:bg-[#211d18]'
                              }`}
                            >
                              <div className="flex justify-between text-[12px] font-bold [text-shadow:1px_1px_0_#000]">
                                <span>{s.name}</span>
                                <span className="text-[#1eff00]">
                                  {cnt}/{s.pieces.length}
                                </span>
                              </div>
                              <div className="text-[10px] text-[#9e9688]">
                                {s.tier} • {s.format}-man
                              </div>
                            </button>
                          );
                        })}
                      </div>

                      <div className="lg:col-span-8 wow-inset p-2.5 space-y-2">
                        <div className="flex justify-between items-center border-b border-[#3a352d] pb-1.5">
                          <div className="text-[13px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                            {currentSet.name}
                          </div>
                          <span className="text-[11px] text-[#1eff00] font-bold">
                            {currentSet.pieces.filter(p => Boolean(myWishlist[p.id])).length}/{currentSet.pieces.length}
                          </span>
                        </div>

                        <div className="p-2 bg-[#0a0908] border border-[#332e27] text-[11px] text-[#1eff00] space-y-0.5">
                          {currentSet.bonuses.map((b, i) => (
                            <div key={i}>{b}</div>
                          ))}
                        </div>

                        <div className="space-y-1">
                          {currentSet.pieces.map(piece => {
                            const tierVal = myWishlist[piece.id] || null;
                            const q = QUALITY_COLORS[piece.quality];
                            return (
                              <div
                                key={piece.id}
                                className="p-1.5 bg-[#171411] border border-[#332e27] flex flex-wrap items-center justify-between gap-2"
                              >
                                <div className="flex items-center gap-2">
                                  <div
                                    onMouseEnter={e => openItemTooltip(e, { ...piece, bossName: piece.source })}
                                    onMouseMove={moveTooltip}
                                    onMouseLeave={closeTooltip}
                                    className="wow-slot w-[32px] h-[32px] p-[1px] cursor-help"
                                    style={{ borderColor: q.border }}
                                  >
                                    <WoWItemIcon type={piece.icon} size={28} />
                                  </div>
                                  <div>
                                    <div className="text-[12px] font-bold [text-shadow:1px_1px_0_#000]" style={{ color: q.hex }}>
                                      [{piece.name}]
                                    </div>
                                    <div className="text-[10px] text-[#9e9688]">
                                      {piece.slot} • {piece.source}
                                    </div>
                                  </div>
                                </div>

                                <div className="flex items-center gap-1">
                                  {['P1', 'P2', 'P3'].map(t => (
                                    <WoWButton
                                      key={t}
                                      size="xs"
                                      active={tierVal === t}
                                      onClick={() => handleSetWishlistPriority(piece.id, t)}
                                    >
                                      {t}
                                    </WoWButton>
                                  ))}
                                  {tierVal && (
                                    <button
                                      type="button"
                                      onClick={() => handleSetWishlistPriority(piece.id, null)}
                                      className="wow-stone-btn px-1.5 py-0.5 text-[10px] text-red-300 cursor-pointer"
                                    >
                                      ✕
                                    </button>
                                  )}
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* ==================== ВКЛАДКА 2: РОСТЕРИ & СКЛАД (GuildFrame / RaidFrame) ==================== */}
              {activeNav === 'rosters' && (
                <div className="space-y-2.5">
                  {/* Верхній ряд статіків (Свої статіки — темно-синій сталевий фон!) */}
                  <div className="flex flex-wrap items-center gap-1.5">
                    {rosterGroups.map(r => {
                      const active = r.id === activeRoster.id;
                      const isMyStatic = r.coreIds.includes('p1') || r.benchIds.includes('p1');
                      const isFav = favoriteRosterIds.includes(r.id);

                      return (
                        <button
                          key={r.id}
                          type="button"
                          onClick={() => setActiveRosterId(r.id)}
                          className="px-2.5 py-1.5 text-left cursor-pointer rounded-[2px]"
                          style={{
                            background: isMyStatic
                              ? 'linear-gradient(180deg, #1b3863 0%, #102340 100%)'
                              : 'linear-gradient(180deg, #2b2620 0%, #181512 100%)',
                            border: active
                              ? '2px solid #ffd100'
                              : isMyStatic
                              ? '2px solid #4c82bd'
                              : '2px solid #595248',
                            boxShadow: '0 0 0 1px #000'
                          }}
                        >
                          <div className="flex items-center gap-1.5 text-[12px] font-bold [text-shadow:1px_1px_0_#000]">
                            {isFav && <span className="text-rose-400">♥</span>}
                            <span className={active ? 'text-[#ffd100]' : 'text-white'}>{r.name}</span>
                            <span className="px-1 text-[10px] bg-black/60 border border-[#6e665a] text-[#ffd100]">
                              {r.sizeCategory}
                            </span>
                          </div>
                          <div className="text-[10px] text-[#c7c0b2]">
                            У складі: {r.coreIds.length + r.benchIds.length}
                          </div>
                        </button>
                      );
                    })}
                  </div>

                  <div className="grid grid-cols-1 xl:grid-cols-12 gap-2.5 items-start">
                    {/* Ліва панель: Активний ростер */}
                    <div className="xl:col-span-7 wow-inset p-2.5 space-y-2.5">
                      <div className="flex flex-wrap items-start justify-between gap-2 pb-2 border-b border-[#3a352d]">
                        <div>
                          <div className="flex items-center gap-2">
                            <span className="text-[14px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                              {activeRoster.name}
                            </span>
                            <button
                              type="button"
                              onClick={() =>
                                setFavoriteRosterIds(prev =>
                                  prev.includes(activeRoster.id)
                                    ? prev.filter(id => id !== activeRoster.id)
                                    : [...prev, activeRoster.id]
                                )
                              }
                              className={`text-sm cursor-pointer ${
                                favoriteRosterIds.includes(activeRoster.id) ? 'text-rose-400' : 'text-[#756e62]'
                              }`}
                            >
                              ♥
                            </button>
                          </div>
                          <div className="text-[11px] text-[#c7bfb0]">
                            РЛ: <strong className="text-white">{activeRoster.owner}</strong> • {activeRoster.description}
                          </div>
                        </div>

                        <WoWButton size="sm" onClick={() => showToast('Відкрито створення події (EVENT_CREATE)')}>
                          Створити подію
                        </WoWButton>
                      </div>

                      {/* 4 RaidFrame групи */}
                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                        {['TANK', 'HEAL', 'MDD', 'RDD'].map(roleKey => {
                          const players = activeRoster.coreIds
                            .map(getPlayerById)
                            .filter(p => p && p.mainRole === roleKey);
                          return (
                            <div key={roleKey} className="bg-[#0d0c0a] border border-[#423d35]">
                              <div className="wow-col-header px-2 py-0.5 flex justify-between text-[11px] font-bold">
                                <span style={{ color: ROLE_META[roleKey].color }}>{roleKey}</span>
                                <span>{players.length}</span>
                              </div>
                              <div className="p-1.5 space-y-1">
                                {players.length === 0 ? (
                                  <div className="text-[11px] text-[#666057] italic">Порожньо</div>
                                ) : (
                                  players.map(p => (
                                    <div
                                      key={p.id}
                                      className="px-1.5 py-1 bg-[#181512] border border-[#36312a] flex items-center justify-between gap-1 text-[11px]"
                                    >
                                      <div className="flex items-center gap-1 min-w-0">
                                        <span
                                          className="font-bold truncate [text-shadow:1px_1px_0_#000]"
                                          style={{ color: CLASS_COLORS[p.class]?.hex }}
                                        >
                                          {p.name}
                                        </span>
                                        <span
                                          className="px-1 text-[9px] font-mono font-bold border"
                                          style={{
                                            color: ROLE_META[p.mainRole].color,
                                            backgroundColor: ROLE_META[p.mainRole].bg,
                                            borderColor: ROLE_META[p.mainRole].border
                                          }}
                                        >
                                          {p.mainRole}
                                        </span>
                                        {p.offRole && (
                                          <span className="px-1 text-[9px] font-mono font-bold bg-[#2a2927] text-[#a8a49c] border border-[#5c5952]">
                                            {p.offRole}
                                          </span>
                                        )}
                                      </div>
                                      <div className="flex items-center gap-1 shrink-0">
                                        <WoWButton size="xs" onClick={() => handleAddToRoster(p.id, 'BENCH')} title="У заміну">
                                          −
                                        </WoWButton>
                                        <button
                                          type="button"
                                          onClick={() => handleRemoveFromRoster(p.id)}
                                          className="text-[#8a8275] hover:text-red-400 text-[11px] px-0.5 cursor-pointer"
                                        >
                                          ✕
                                        </button>
                                      </div>
                                    </div>
                                  ))
                                )}
                              </div>
                            </div>
                          );
                        })}
                      </div>

                      {/* Заміна / Бенч */}
                      <div className="pt-1.5 border-t border-[#3a352d] space-y-1">
                        <div className="text-[11px] font-bold text-[#7cc4ff]">
                          Не записані / Заміна ({activeRoster.benchIds.length})
                        </div>
                        <div className="flex flex-wrap gap-1.5">
                          {activeRoster.benchIds.map(id => {
                            const p = getPlayerById(id);
                            if (!p) return null;
                            return (
                              <div
                                key={p.id}
                                className="px-2 py-0.5 bg-[#181512] border border-[#3d3830] flex items-center gap-1.5 text-[11px]"
                              >
                                <span className="font-bold" style={{ color: CLASS_COLORS[p.class]?.hex }}>
                                  {p.name}
                                </span>
                                {p.offRole && (
                                  <span className="px-1 text-[9px] font-mono bg-[#2a2927] text-[#a8a49c] border border-[#5c5952]">
                                    {p.offRole}
                                  </span>
                                )}
                                <WoWButton size="xs" onClick={() => handleAddToRoster(p.id, 'CORE')} title="В основу">
                                  +
                                </WoWButton>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>

                    {/* Права панель: GuildRoster таблиця */}
                    <div className="xl:col-span-5 wow-inset overflow-hidden">
                      <div className="p-2 space-y-1.5 border-b border-[#3a352d]">
                        <input
                          type="text"
                          value={guildSearch}
                          onChange={e => setGuildSearch(e.target.value)}
                          placeholder="Пошук гравця..."
                          className="wow-input w-full px-2 py-1 text-[11px]"
                        />
                        <div className="grid grid-cols-5 gap-1">
                          {['ALL', 'TANK', 'RDD', 'MDD', 'HEAL'].map(r => (
                            <WoWButton
                              key={r}
                              size="xs"
                              active={guildRoleFilter === r}
                              onClick={() => setGuildRoleFilter(r)}
                            >
                              {r === 'ALL' ? 'Всі' : r}
                            </WoWButton>
                          ))}
                        </div>
                      </div>

                      <div className="wow-col-header px-2 py-1 grid grid-cols-12 text-[10px] font-bold">
                        <span className="col-span-6">Гравець</span>
                        <span className="col-span-3">Роль</span>
                        <span className="col-span-3 text-right">Дія</span>
                      </div>

                      <div className="max-h-[370px] overflow-y-auto wow-scroll divide-y divide-[#24201c]">
                        {filteredGuildMembers.map((m, idx) => (
                          <div
                            key={m.id}
                            className={`px-2 py-1.5 grid grid-cols-12 items-center gap-1 text-[11px] hover:bg-[#263854]/60 ${
                              idx % 2 === 0 ? 'bg-[#12100e]' : 'bg-[#171411]'
                            }`}
                          >
                            <div className="col-span-6 flex items-center gap-1.5 min-w-0">
                              <span
                                className={`w-2 h-2 rounded-full shrink-0 ${
                                  m.online ? 'bg-[#1eff00]' : 'bg-[#5c564e]'
                                }`}
                              />
                              <span className="font-bold truncate [text-shadow:1px_1px_0_#000]" style={{ color: CLASS_COLORS[m.class]?.hex }}>
                                {m.name}
                              </span>
                            </div>
                            <div className="col-span-3 flex items-center gap-1">
                              <span
                                className="px-1 text-[9px] font-mono font-bold border"
                                style={{
                                  color: ROLE_META[m.mainRole].color,
                                  backgroundColor: ROLE_META[m.mainRole].bg,
                                  borderColor: ROLE_META[m.mainRole].border
                                }}
                              >
                                {m.mainRole}
                              </span>
                              {m.offRole && (
                                <span className="px-1 text-[9px] font-mono bg-[#2a2927] text-[#a8a49c] border border-[#5c5952]">
                                  {m.offRole}
                                </span>
                              )}
                            </div>
                            <div className="col-span-3 flex justify-end gap-1">
                              {!activeRoster.coreIds.includes(m.id) && (
                                <button
                                  type="button"
                                  onClick={() => handleAddToRoster(m.id, 'CORE')}
                                  className="wow-stone-btn px-1 py-0.2 text-[9px] cursor-pointer"
                                >
                                  +Осн
                                </button>
                              )}
                              {!activeRoster.benchIds.includes(m.id) && (
                                <button
                                  type="button"
                                  onClick={() => handleAddToRoster(m.id, 'BENCH')}
                                  className="wow-stone-btn px-1 py-0.2 text-[9px] cursor-pointer"
                                >
                                  +Зам
                                </button>
                              )}
                            </div>
                          </div>
                        ))}
                      </div>
                    </div>
                  </div>
                </div>
              )}

              {/* ==================== ВКЛАДКА 3: КАЛЕНДАР (Blizzard CalendarFrame) ==================== */}
              {activeNav === 'calendar' && (
                <div className="grid grid-cols-1 xl:grid-cols-12 gap-2.5 items-start">
                  <div className="xl:col-span-8 wow-inset overflow-hidden">
                    {/* Шапка місяця з круглими кнопками Blizzard Prev/Next */}
                    <div className="wow-col-header px-3 py-1.5 flex items-center justify-between">
                      <button
                        type="button"
                        onClick={() => setCalMonth(p => ({ year: p.year, month: (p.month + 11) % 12 }))}
                        className="wow-btn w-6 h-6 p-0 text-xs"
                      >
                        ◄
                      </button>
                      <span className="text-[14px] font-bold text-[#ffd100]">
                        {UA_MONTHS[calMonth.month]} {calMonth.year}
                      </span>
                      <button
                        type="button"
                        onClick={() => setCalMonth(p => ({ year: p.year, month: (p.month + 1) % 12 }))}
                        className="wow-btn w-6 h-6 p-0 text-xs"
                      >
                        ►
                      </button>
                    </div>

                    <div className="grid grid-cols-7 bg-[#24201b] border-b border-[#4d463c]">
                      {UA_WEEKDAYS.map(wd => (
                        <div key={wd} className="py-1 text-center text-[11px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                          {wd}
                        </div>
                      ))}
                    </div>

                    <div className="grid grid-cols-7">
                      {calendarGridDays.map((cell, idx) => {
                        if (!cell) {
                          return <div key={`e-${idx}`} className="h-[88px] bg-[#0b0a09] border-r border-b border-[#292520]" />;
                        }
                        const dayEvs = calendarEvents.filter(e => e.dateISO === cell.iso);
                        const isToday = cell.iso === '2026-12-24';
                        const isSelected = cell.iso === selectedCalDateISO;
                        return (
                          <div
                            key={cell.iso}
                            onClick={() => {
                              setSelectedCalDateISO(cell.iso);
                              setSelectedCalEventId(dayEvs[0]?.id || null);
                            }}
                            className="h-[88px] p-1 border-r border-b border-[#38332b] flex flex-col justify-between cursor-pointer"
                            style={{
                              background: isSelected
                                ? 'radial-gradient(circle at center, #382c16 0%, #1d170c 100%)'
                                : isToday
                                ? 'radial-gradient(circle at center, #1e2d45 0%, #121a29 100%)'
                                : 'linear-gradient(180deg, #1a1714 0%, #12100e 100%)',
                              boxShadow: isSelected ? 'inset 0 0 0 2px #ffd100' : 'inset 0 1px 0 rgba(255,255,255,0.06)'
                            }}
                          >
                            <div className="flex justify-between items-center text-[11px]">
                              <span className={`font-bold [text-shadow:1px_1px_0_#000] ${isToday ? 'text-[#ffd100]' : 'text-[#e8dec8]'}`}>
                                {cell.day}
                              </span>
                              {dayEvs.length > 0 && <span className="text-[10px] text-[#a8a095]">{dayEvs.length}</span>}
                            </div>
                            <div className="space-y-0.5 overflow-hidden">
                              {dayEvs.slice(0, 2).map(ev => (
                                <div
                                  key={ev.id}
                                  onClick={e => {
                                    e.stopPropagation();
                                    setSelectedCalDateISO(ev.dateISO);
                                    setSelectedCalEventId(ev.id);
                                  }}
                                  className="px-1 py-0.2 text-[10px] truncate border"
                                  style={{
                                    backgroundColor: ev.size === '40' ? '#36230d' : ev.size === '20' ? '#132840' : '#102b1a',
                                    borderColor: ev.size === '40' ? '#a6752d' : ev.size === '20' ? '#4074a8' : '#2e7d4b',
                                    color: ev.size === '40' ? '#ffd98a' : ev.size === '20' ? '#8acbff' : '#73f5a5'
                                  }}
                                >
                                  {ev.title}
                                </div>
                              ))}
                              {dayEvs.length > 2 && <div className="text-[10px] font-bold text-[#ffd100]">+{dayEvs.length - 2} ще</div>}
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  </div>

                  {/* Права панель: CalendarViewEventFrame */}
                  <div className="xl:col-span-4 wow-inset overflow-hidden max-h-[540px] flex flex-col">
                    <div className="wow-col-header px-2.5 py-1.5 text-[12px] font-bold">Події дня • {selectedCalDateISO}</div>
                    <div className="p-2 space-y-2 overflow-y-auto wow-scroll flex-1">
                      {selectedDayEvents.length === 0 ? (
                        <div className="py-10 text-center text-[11px] text-[#8a8275]">Подій немає</div>
                      ) : (
                        selectedDayEvents.map(ev => {
                          const myS = ev.signups.find(s => s.playerId === 'p1');
                          return (
                            <div
                              key={ev.id}
                              className={`p-2 bg-[#161310] border space-y-2 ${
                                selectedCalEventId === ev.id ? 'border-[#ffd100]' : 'border-[#3d3830]'
                              }`}
                            >
                              <div>
                                <div className="text-[12px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">{ev.title}</div>
                                <div className="text-[10px] text-[#b8b0a0]">
                                  {ev.time} • РЛ: <strong className="text-white">{ev.rl}</strong>
                                </div>
                              </div>
                              <div className="flex gap-1.5">
                                {myS ? (
                                  <>
                                    <WoWButton
                                      size="xs"
                                      active={myS.status === 'Підтвердив'}
                                      className="flex-1"
                                      onClick={() =>
                                        setCalendarEvents(prev =>
                                          prev.map(x =>
                                            x.id === ev.id
                                              ? {
                                                  ...x,
                                                  signups: x.signups.map(s =>
                                                    s.playerId === 'p1' ? { ...s, status: 'Підтвердив' } : s
                                                  )
                                                }
                                              : x
                                          )
                                        )
                                      }
                                    >
                                      Підтвердити
                                    </WoWButton>
                                    <button
                                      type="button"
                                      onClick={() =>
                                        setCalendarEvents(prev =>
                                          prev.map(x =>
                                            x.id === ev.id
                                              ? {
                                                  ...x,
                                                  signups: x.signups.map(s =>
                                                    s.playerId === 'p1' ? { ...s, status: 'Відмовився' } : s
                                                  )
                                                }
                                              : x
                                          )
                                        )
                                      }
                                      className="wow-stone-btn flex-1 py-0.5 text-[10px] font-bold cursor-pointer"
                                    >
                                      Відмовитись
                                    </button>
                                  </>
                                ) : (
                                  <WoWButton
                                    size="xs"
                                    className="w-full"
                                    onClick={() =>
                                      setCalendarEvents(prev =>
                                        prev.map(x =>
                                          x.id === ev.id
                                            ? {
                                                ...x,
                                                signups: [
                                                  ...x.signups,
                                                  {
                                                    playerId: 'p1',
                                                    name: 'Savant Moltenmind',
                                                    class: 'MAGE',
                                                    role: myMainRole,
                                                    origin: 'OUTSIDE',
                                                    status: 'Підтвердив'
                                                  }
                                                ]
                                              }
                                            : x
                                        )
                                      )
                                    }
                                  >
                                    Записатись
                                  </WoWButton>
                                )}
                              </div>
                              <div className="space-y-0.5">
                                {ev.signups.map(s => (
                                  <div key={s.playerId} className="px-1.5 py-0.5 bg-[#0e0c0a] border border-[#2b2722] flex justify-between text-[11px]">
                                    <span className="font-bold" style={{ color: CLASS_COLORS[s.class]?.hex }}>
                                      {s.name}
                                    </span>
                                    <span style={{ color: s.status === 'Підтвердив' ? '#1eff00' : '#ffd100' }}>
                                      {s.origin === 'OUTSIDE' ? 'Поза ростером' : s.status}
                                    </span>
                                  </div>
                                ))}
                              </div>
                            </div>
                          );
                        })
                      )}
                    </div>
                  </div>
                </div>
              )}

              {/* ==================== ВКЛАДКА 4: ПРОФЕСІЇ (Blizzard TradeSkillFrame) ==================== */}
              {activeNav === 'professions' && (
                <div className="space-y-2.5">
                  <div className="flex flex-wrap items-center justify-between gap-2 pb-1.5 border-b border-[#3d3830]">
                    <div className="flex gap-1">
                      <WoWButton size="sm" active={profViewMode === 'players'} onClick={() => setProfViewMode('players')}>
                        По гравцях
                      </WoWButton>
                      <WoWButton size="sm" active={profViewMode === 'professions'} onClick={() => setProfViewMode('professions')}>
                        По професіях
                      </WoWButton>
                    </div>

                    <WoWButton size="sm" onClick={() => setSyncProfModalOpen(true)}>
                      Sync професій
                    </WoWButton>
                  </div>

                  {profViewMode === 'players' ? (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-2.5 items-start">
                      <div className="lg:col-span-5 wow-inset overflow-hidden">
                        <div className="p-2 border-b border-[#3a352d]">
                          <input
                            type="text"
                            value={profPlayerSearch}
                            onChange={e => setProfPlayerSearch(e.target.value)}
                            placeholder="Пошук гравця..."
                            className="wow-input w-full px-2 py-1 text-[11px]"
                          />
                        </div>
                        <div className="max-h-[430px] overflow-y-auto wow-scroll divide-y divide-[#24201c]">
                          {sortedProfPlayers.map(m => {
                            const plist = sharedProfsByPlayer[m.id] || [];
                            const isFav = favoriteProfPlayerIds.includes(m.id);
                            return (
                              <div
                                key={m.id}
                                onClick={() => setSelectedProfPlayerId(m.id)}
                                className={`px-2 py-1.5 flex items-center justify-between gap-2 cursor-pointer ${
                                  selectedProfPlayer?.id === m.id ? 'bg-[#362812]' : 'hover:bg-[#221e19]'
                                } ${plist.length === 0 ? 'opacity-55' : ''}`}
                              >
                                <div className="min-w-0">
                                  <div className="flex items-center gap-1.5 text-[12px]">
                                    <span className={`w-1.5 h-1.5 rounded-full ${m.online ? 'bg-[#1eff00]' : 'bg-[#666057]'}`} />
                                    <span className="font-bold truncate [text-shadow:1px_1px_0_#000]" style={{ color: CLASS_COLORS[m.class]?.hex }}>
                                      {m.name}
                                    </span>
                                  </div>
                                  <div className="text-[10px] text-[#a8a095]">
                                    {plist.length > 0 ? plist.map(p => `${p.profId} (${p.skill})`).join(', ') : 'Не зашарено'}
                                  </div>
                                </div>
                                <div className="flex items-center gap-1.5 shrink-0">
                                  <button
                                    type="button"
                                    onClick={e => {
                                      e.stopPropagation();
                                      handleWhisperPlayer(m);
                                    }}
                                    className="wow-stone-btn px-1.5 py-0.2 text-[10px] text-[#ff80ff] cursor-pointer"
                                    title="Шепіт"
                                  >
                                    /w
                                  </button>
                                  <button
                                    type="button"
                                    onClick={e => {
                                      e.stopPropagation();
                                      setFavoriteProfPlayerIds(prev =>
                                        prev.includes(m.id) ? prev.filter(id => id !== m.id) : [...prev, m.id]
                                      );
                                    }}
                                    className={`text-sm cursor-pointer ${isFav ? 'text-rose-400' : 'text-[#756e62]'}`}
                                  >
                                    ♥
                                  </button>
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      <div className="lg:col-span-7 wow-inset p-2.5 space-y-2">
                        <div className="flex justify-between items-center border-b border-[#3a352d] pb-1.5">
                          <span className="text-[13px] font-bold [text-shadow:1px_1px_0_#000]" style={{ color: CLASS_COLORS[selectedProfPlayer?.class]?.hex }}>
                            {selectedProfPlayer?.name}
                          </span>
                          <WoWButton size="xs" onClick={() => handleWhisperPlayer(selectedProfPlayer)}>
                            Whisper (/w)
                          </WoWButton>
                        </div>
                        <input
                          type="text"
                          value={playerRecipeSearch}
                          onChange={e => setPlayerRecipeSearch(e.target.value)}
                          placeholder="Search recipes..."
                          className="wow-input w-full px-2 py-1 text-[11px]"
                        />
                        {(sharedProfsByPlayer[selectedProfPlayer?.id] || []).length === 0 ? (
                          <div className="py-10 text-center text-[11px] text-[#8a8275]">Професії не зашарено</div>
                        ) : (
                          (sharedProfsByPlayer[selectedProfPlayer?.id] || []).map(sp => (
                            <div key={sp.profId} className="bg-[#0d0c0a] border border-[#38332b]">
                              <div className="wow-col-header px-2 py-0.5 text-[11px] font-bold uppercase">
                                {sp.profId} ({sp.skill})
                              </div>
                              <div className="p-1.5 grid grid-cols-1 sm:grid-cols-2 gap-1 text-[11px]">
                                {sp.recipes
                                  .filter(r => r.toLowerCase().includes(playerRecipeSearch.trim().toLowerCase()))
                                  .map(r => (
                                    <div key={r} className="px-2 py-1 bg-[#171411] border border-[#302b24] text-[#ffd100]">
                                      {r}
                                    </div>
                                  ))}
                              </div>
                            </div>
                          ))
                        )}
                      </div>
                    </div>
                  ) : (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-2.5 items-start">
                      <div className="lg:col-span-3 wow-inset p-1.5 space-y-1">
                        {ALL_PROFESSIONS_META.map(pm => (
                          <WoWButton
                            key={pm.id}
                            size="sm"
                            active={selectedProfCategoryId === pm.id}
                            onClick={() => setSelectedProfCategoryId(pm.id)}
                            className="w-full justify-between"
                          >
                            <span>{pm.name}</span>
                            <span>{Object.keys(recipesByProfession[pm.id] || {}).length}</span>
                          </WoWButton>
                        ))}
                      </div>
                      <div className="lg:col-span-5 wow-inset p-2 space-y-1.5">
                        <input
                          type="text"
                          value={profCraftSearch}
                          onChange={e => setProfCraftSearch(e.target.value)}
                          placeholder="Search craft..."
                          className="wow-input w-full px-2 py-1 text-[11px]"
                        />
                        <div className="space-y-0.5">
                          {activeCategoryRecipes.map(r => (
                            <button
                              key={r}
                              type="button"
                              onClick={() => setSelectedCraftName(r)}
                              className={`w-full px-2 py-1 text-left text-[11px] flex justify-between cursor-pointer border ${
                                activeRecipeName === r
                                  ? 'bg-[#362812] border-[#c4a15e] text-[#ffd100] font-bold'
                                  : 'bg-[#171411] border-[#2e2923] text-[#e8dec8]'
                              }`}
                            >
                              <span className="truncate">{r}</span>
                              <span className="text-[#1eff00]">
                                {(recipesByProfession[selectedProfCategoryId]?.[r] || []).length}
                              </span>
                            </button>
                          ))}
                        </div>
                      </div>
                      <div className="lg:col-span-4 wow-inset overflow-hidden">
                        <div className="wow-col-header px-2 py-1 text-[11px] font-bold truncate">
                          {activeRecipeName || 'Crafters'}
                        </div>
                        <div className="p-1.5 space-y-1">
                          {activeRecipeCrafters.map(c => (
                            <div
                              key={c.id}
                              className="px-2 py-1 bg-[#171411] border border-[#332e27] flex items-center justify-between text-[11px]"
                            >
                              <div>
                                <div className="font-bold" style={{ color: CLASS_COLORS[c.class]?.hex }}>
                                  {c.name}
                                </div>
                                <div className="text-[10px] text-[#9e9688]">
                                  {c.online ? 'Online' : 'Offline'} • {c.skill}
                                </div>
                              </div>
                              <WoWButton size="xs" onClick={() => handleWhisperPlayer(c)}>
                                /w
                              </WoWButton>
                            </div>
                          ))}
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* ==================== ВКЛАДКА 5: БАНК (СПРАВЖНІЙ WOW GUILDBANKFRAME!) ==================== */}
              {activeNav === 'bank' && (
                <div className="space-y-2">
                  {/* Верхня смуга сховища */}
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="text-[13px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                      Guild Vault — {activeBankTab.name}{' '}
                      <span className="text-[11px] text-[#b8b0a0] font-normal">({activeBankTab.items.length}/98)</span>
                    </div>
                    <div className="flex flex-wrap items-center gap-2 text-[11px]">
                      <span className="text-[#b8b0a0]">
                        Оновлено: <strong className="text-white">{guildBank.lastSyncedBy}</strong> ({guildBank.lastSyncedAt})
                      </span>
                      <WoWButton
                        size="sm"
                        disabled={bankCooldown > 0}
                        onClick={() => {
                          setBankCooldown(12);
                          showToast('Немає гравців онлайн з актуальними даними');
                        }}
                      >
                        {bankCooldown > 0 ? `Запросити дані (${bankCooldown}s)` : 'Запросити дані'}
                      </WoWButton>
                    </div>
                  </div>

                  {/* Сховище (7 подвійних колонок × 7 рядків = 98 слотів, як у справжньому WoW!) + Праві закладки */}
                  <div className="flex items-start">
                    <div
                      className="flex-1 wow-inset p-2.5 space-y-2.5"
                      style={{
                        background:
                          'radial-gradient(ellipse at center, #221d17 0%, #14110d 75%, #0d0b09 100%)'
                      }}
                    >
                      {/* Справжня розкладка Blizzard GuildBankFrame: 7 стовпців по 2×7 слотів */}
                      <div className="grid grid-cols-2 sm:grid-cols-4 lg:grid-cols-7 gap-2">
                        {Array.from({ length: 7 }, (_, colGroup) => (
                          <div
                            key={colGroup}
                            className="p-1.5 bg-[#0c0a08]/90 border border-[#4a4236] rounded-[2px] grid grid-cols-2 gap-1"
                            style={{ boxShadow: 'inset 0 2px 6px rgba(0,0,0,0.9)' }}
                          >
                            {Array.from({ length: 14 }, (_, cellIdx) => {
                              const slotIdx = colGroup * 14 + cellIdx;
                              const it = activeBankSlotsMap[slotIdx];
                              const qStr = bankSearch.trim().toLowerCase();
                              const match = it && qStr && it.name.toLowerCase().includes(qStr);
                              const dim = qStr && (!it || !match);
                              const q = it ? QUALITY_COLORS[it.quality] || QUALITY_COLORS.COMMON : null;

                              return (
                                <button
                                  key={slotIdx}
                                  type="button"
                                  onMouseEnter={e => it && openItemTooltip(e, it)}
                                  onMouseMove={moveTooltip}
                                  onMouseLeave={closeTooltip}
                                  className={`wow-slot aspect-square relative flex items-center justify-center p-[2px] ${
                                    it ? 'cursor-pointer hover:brightness-125' : 'cursor-default'
                                  } ${dim ? 'opacity-25' : ''}`}
                                  style={
                                    it
                                      ? {
                                          borderColor: match ? '#ffd100' : q.border,
                                          boxShadow: match
                                            ? '0 0 8px #ffd100, inset 0 0 6px #ffd100'
                                            : `inset 0 0 6px ${q.glow}, 0 0 0 1px #000`
                                        }
                                      : undefined
                                  }
                                >
                                  {it && (
                                    <>
                                      <WoWItemIcon type={it.icon} size={28} />
                                      {it.count > 1 && (
                                        <span className="absolute bottom-0 right-0.5 text-[10px] font-bold text-white leading-none [text-shadow:1px_1px_0_#000,-1px_-1px_0_#000,1px_-1px_0_#000,-1px_1px_0_#000]">
                                          {it.count}
                                        </span>
                                      )}
                                    </>
                                  )}
                                </button>
                              );
                            })}
                          </div>
                        ))}
                      </div>

                      {/* Нижня смужка банку: Пошук + Нативний MoneyFrameTemplate */}
                      <div className="flex flex-wrap items-center justify-between gap-2 pt-1 border-t border-[#3a352d]">
                        <div className="relative w-60">
                          <input
                            type="text"
                            value={bankSearch}
                            onChange={e => setBankSearch(e.target.value)}
                            placeholder="Search guild vault..."
                            className="wow-input w-full px-2.5 py-1 text-[11px]"
                          />
                          {bankSearch && (
                            <button
                              type="button"
                              onClick={() => setBankSearch('')}
                              className="absolute right-1.5 top-1 text-[#a8a095] hover:text-white text-xs cursor-pointer"
                            >
                              ✕
                            </button>
                          )}
                        </div>

                        {/* Справжній Blizzard MoneyFrameTemplate */}
                        <div className="wow-input px-2.5 py-1 flex items-center gap-3 text-[12px] font-bold">
                          <span className="flex items-center gap-1 text-white [text-shadow:1px_1px_0_#000]">
                            {guildBank.gold.g}
                            <span
                              className="w-3 h-3 rounded-full inline-block border border-[#000]"
                              style={{ background: 'radial-gradient(circle at 30% 30%, #fff49e 0%, #e0a818 65%, #7a5404 100%)' }}
                            />
                          </span>
                          <span className="flex items-center gap-1 text-white [text-shadow:1px_1px_0_#000]">
                            {guildBank.gold.s}
                            <span
                              className="w-3 h-3 rounded-full inline-block border border-[#000]"
                              style={{ background: 'radial-gradient(circle at 30% 30%, #ffffff 0%, #b0bac5 65%, #4d555e 100%)' }}
                            />
                          </span>
                          <span className="flex items-center gap-1 text-white [text-shadow:1px_1px_0_#000]">
                            {guildBank.gold.c}
                            <span
                              className="w-3 h-3 rounded-full inline-block border border-[#000]"
                              style={{ background: 'radial-gradient(circle at 30% 30%, #f5ba8c 0%, #c46d2d 65%, #5c2b0a 100%)' }}
                            />
                          </span>
                        </div>
                      </div>
                    </div>

                    {/* СПРАВЖНІ БОКОВІ ЗАКЛАДКИ ГІЛЬДБАНКУ (GuildBankTab — справа від сховища) */}
                    <div className="flex flex-col gap-1.5 pt-3 -ml-[2px]">
                      {guildBank.tabs.map(tab => {
                        const active = tab.id === activeBankTab.id;
                        const qStr = bankSearch.trim().toLowerCase();
                        const matchCount = qStr ? tab.items.filter(i => i.name.toLowerCase().includes(qStr)).length : 0;
                        return (
                          <button
                            key={tab.id}
                            type="button"
                            onClick={() => setActiveBankTabId(tab.id)}
                            onMouseEnter={e =>
                              setTooltip({
                                x: Math.min(window.innerWidth - 220, e.clientX - 150),
                                y: e.clientY + 12,
                                title: tab.name,
                                titleColor: '#ffd100',
                                lines: [{ text: `${tab.items.length} / 98 slots used`, color: '#ffffff' }]
                              })
                            }
                            onMouseLeave={closeTooltip}
                            className="relative w-[42px] h-[42px] rounded-r-[5px] flex items-center justify-center cursor-pointer"
                            style={{
                              background: active
                                ? 'linear-gradient(180deg, #473927 0%, #261e14 100%)'
                                : 'linear-gradient(180deg, #2b251e 0%, #171410 100%)',
                              border: active ? '2px solid #ffd100' : '2px solid #6b6458',
                              borderLeft: 'none',
                              boxShadow: '2px 2px 6px rgba(0,0,0,0.85)'
                            }}
                          >
                            <div className="w-[30px] h-[30px] border border-black overflow-hidden">
                              <WoWItemIcon type={tab.icon} size={30} />
                            </div>
                            {matchCount > 0 && (
                              <span className="absolute -top-1 -right-1 px-1 bg-[#1eff00] text-black text-[9px] font-bold rounded-full border border-black">
                                {matchCount}
                              </span>
                            )}
                          </button>
                        );
                      })}
                    </div>
                  </div>
                </div>
              )}
            </main>

            {/* ПРАВИЙ ДОК: АВТЕНТИЧНИЙ WOW CHATFRAME */}
            {chatOpen && (
              <aside className="w-64 xl:w-72 bg-black/75 border-l-2 border-[#4d463c] flex flex-col shrink-0">
                <div className="wow-col-header px-2.5 py-1 flex items-center justify-between text-[11px] font-bold">
                  <span className="text-[#40ff40]">Guild</span>
                  <span className="text-[10px] text-[#b8b0a0]">/g</span>
                </div>
                <div className="flex-1 overflow-y-auto wow-scroll p-2 space-y-1 text-[12px] leading-snug">
                  {chatMessages.map(m => (
                    <div key={m.id} className="break-words [text-shadow:1px_1px_0_#000]">
                      <span className="text-[10px] text-[#8a8275] mr-1">[{m.time}]</span>
                      {m.whisperTo ? (
                        <>
                          <span className="text-[#ff80ff] font-bold mr-1">To [{m.whisperTo}]:</span>
                          <span className="text-[#ffb3ff]">{m.text}</span>
                        </>
                      ) : (
                        <>
                          <span className="font-bold mr-1" style={{ color: CLASS_COLORS[m.class]?.hex }}>
                            [{m.author}]:
                          </span>
                          {m.fwlLink ? (
                            <button
                              type="button"
                              onClick={() => setInspectedFwl(m.fwlLink)}
                              className="text-[#ffd100] underline cursor-pointer font-bold"
                            >
                              [Wishlist: {m.fwlLink.player}]
                            </button>
                          ) : (
                            <span className="text-[#40ff40]">{m.text}</span>
                          )}
                        </>
                      )}
                    </div>
                  ))}
                </div>
                {whisperTarget && (
                  <div className="px-2 py-0.5 bg-[#24122b] border-t border-[#ff80ff]/50 flex justify-between text-[11px] text-[#ff80ff]">
                    <span className="truncate">Tell {whisperTarget.name}:</span>
                    <button type="button" onClick={() => setWhisperTarget(null)} className="cursor-pointer">
                      ✕
                    </button>
                  </div>
                )}
                <form onSubmit={handleSendChat} className="p-1.5 border-t border-[#3a352d] flex gap-1">
                  <input
                    ref={chatInputRef}
                    type="text"
                    value={chatInput}
                    onChange={e => setChatInput(e.target.value)}
                    placeholder={whisperTarget ? `/w ${whisperTarget.name}` : '[Guild]:'}
                    className="wow-input flex-1 px-2 py-1 text-[11px]"
                  />
                  <WoWButton size="xs" onClick={handleSendChat}>
                    Send
                  </WoWButton>
                </form>
              </aside>
            )}
          </div>
        </div>

        {/* ==================== НИЖНІ ФОЛДЕР-ВКЛАДКИ CHARACTERFRAMETABBUTTONTEMPLATE ==================== */}
        <nav className="flex flex-wrap items-start gap-1 pl-4 -mt-[2px] relative z-20">
          {NAV_TABS.map(tab => {
            const active = activeNav === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => setActiveNav(tab.id)}
                className={`px-4 py-1.5 text-[12px] font-bold cursor-pointer ${
                  active ? 'wow-bottom-tab wow-bottom-tab-active' : 'wow-bottom-tab'
                }`}
              >
                {tab.label}
              </button>
            );
          })}
        </nav>
      </div>

      {/* ==================== ЖИВИЙ BLIZZARD GAMETOOLTIP ==================== */}
      {tooltip && (
        <div
          className="wow-tooltip fixed z-[100] pointer-events-none max-w-[280px] p-2.5 text-[12px] leading-snug"
          style={{ left: tooltip.x, top: tooltip.y }}
        >
          <div className="font-bold [text-shadow:1px_1px_0_#000]" style={{ color: tooltip.titleColor }}>
            {tooltip.title}
          </div>
          {tooltip.lines.map((line, i) => (
            <div key={i} className="text-[11px] mt-0.5 [text-shadow:1px_1px_0_#000]" style={{ color: line.color }}>
              {line.text}
            </div>
          ))}
        </div>
      )}

      {/* ==================== МОДАЛКА НАЛАШТУВАНЬ (InterfaceOptions / DialogBorder) ==================== */}
      {settingsOpen && (
        <div className="fixed inset-0 bg-black/70 flex items-center justify-center p-4 z-50">
          <div className="wow-frame w-full max-w-sm overflow-hidden">
            <div className="wow-titlebar px-3 py-1.5 flex items-center justify-between">
              <span className="text-[13px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">
                ForeverGuild Hub — Options
              </span>
              <button
                type="button"
                onClick={() => setSettingsOpen(false)}
                className="wow-btn w-[20px] h-[20px] p-0 text-[11px]"
              >
                ✕
              </button>
            </div>
            <div className="p-3.5 space-y-3">
              <WoWCheckbox
                checked={autoUpdate}
                onChange={setAutoUpdate}
                label="Auto Update"
                sublabel={autoUpdate ? 'Авто-опитування увімкнено (кнопка Sync прихована)' : 'Вимкнено (кнопка Sync у верхньому рядку)'}
              />

              {syncVisualState === 'queued' && (
                <div className="space-y-1 pt-2 border-t border-[#3a352d]">
                  <div className="text-[11px] text-[#ffd100] font-bold">Причина паузи (демо тултіпа)</div>
                  <div className="grid grid-cols-3 gap-1">
                    {[
                      { id: 'instance', label: 'Інстанс' },
                      { id: 'combat', label: 'Бій' },
                      { id: 'both', label: 'Обидва' }
                    ].map(r => (
                      <WoWButton key={r.id} size="xs" active={queueReason === r.id} onClick={() => setQueueReason(r.id)}>
                        {r.label}
                      </WoWButton>
                    ))}
                  </div>
                </div>
              )}

              <div className="flex justify-end pt-2 border-t border-[#3a352d]">
                <WoWButton size="sm" onClick={() => setSettingsOpen(false)}>
                  Okay
                </WoWButton>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* ==================== МОДАЛКА: SYNC ПРОФЕСІЙ ==================== */}
      {syncProfModalOpen && (
        <div className="fixed inset-0 bg-black/70 flex items-center justify-center p-4 z-50">
          <div className="wow-frame w-full max-w-sm overflow-hidden">
            <div className="wow-titlebar px-3 py-1.5 flex items-center justify-between">
              <span className="text-[13px] font-bold text-[#ffd100] [text-shadow:1px_1px_0_#000]">Sync професій</span>
              <button
                type="button"
                onClick={() => setSyncProfModalOpen(false)}
                className="wow-btn w-[20px] h-[20px] p-0 text-[11px]"
              >
                ✕
              </button>
            </div>
            <div className="p-3 space-y-2.5">
              {MY_CHARACTER_PROFESSIONS.map(p => (
                <WoWCheckbox
                  key={p.profId}
                  checked={syncDraftSelection.includes(p.profId)}
                  onChange={() =>
                    setSyncDraftSelection(prev =>
                      prev.includes(p.profId) ? prev.filter(x => x !== p.profId) : [...prev, p.profId]
                    )
                  }
                  label={`${p.name} (${p.skill})`}
                  sublabel={p.type === 'CRAFT' ? `Craft • ${p.recipes.length} recipes` : 'Gathering'}
                />
              ))}
              <div className="flex justify-end gap-1.5 pt-2 border-t border-[#3a352d]">
                <button
                  type="button"
                  onClick={() => setSyncProfModalOpen(false)}
                  className="wow-stone-btn px-3 py-1 text-[11px] font-bold cursor-pointer"
                >
                  Cancel
                </button>
                <WoWButton
                  size="sm"
                  onClick={() => {
                    const nextEntries = MY_CHARACTER_PROFESSIONS.filter(p => syncDraftSelection.includes(p.profId)).map(p => ({
                      profId: p.profId,
                      skill: p.skill,
                      recipes: p.recipes
                    }));
                    setSharedProfsByPlayer(prev => ({ ...prev, p1: nextEntries }));
                    setSyncProfModalOpen(false);
                    showToast('Професії синхронізовано');
                  }}
                >
                  Синхронізувати
                </WoWButton>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* ==================== МОДАЛКА: ІНСПЕКТ !FWL ==================== */}
      {inspectedFwl && (
        <div className="fixed inset-0 bg-black/70 flex items-center justify-center p-4 z-50">
          <div className="wow-tooltip w-full max-w-sm p-3 space-y-2">
            <div className="flex justify-between items-center border-b border-[#3a4152] pb-1.5">
              <span className="text-[12px] font-bold text-[#ffd100]">!FWL — {inspectedFwl.player}</span>
              <button
                type="button"
                onClick={() => setInspectedFwl(null)}
                className="text-[#c0b8a8] hover:text-white text-xs cursor-pointer"
              >
                ✕
              </button>
            </div>
            <div className="space-y-1 text-[12px]">
              {inspectedFwl.items.map(({ id, tier }) => {
                const it = ALL_ITEMS_MAP[id];
                return it ? (
                  <div key={id} className="flex justify-between">
                    <span style={{ color: QUALITY_COLORS[it.quality].hex }}>[{it.name}]</span>
                    <strong className="text-[#ffd100]">{tier}</strong>
                  </div>
                ) : null;
              })}
            </div>
          </div>
        </div>
      )}

      {/* TOAST */}
      {toast && (
        <div className="wow-tooltip fixed bottom-4 left-1/2 -translate-x-1/2 px-4 py-2 text-[12px] font-bold text-[#ffd100] z-50">
          {toast}
        </div>
      )}
    </div>
  );
}