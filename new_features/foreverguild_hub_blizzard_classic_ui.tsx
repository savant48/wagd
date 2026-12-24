import React, { useState, useMemo, useRef, useEffect } from 'react';
import {
  Shield,
  Swords,
  Calendar as CalendarIcon,
  Hammer,
  MessageSquare,
  Crown,
  Users,
  Check,
  X,
  Plus,
  Minus,
  Search,
  ChevronLeft,
  ChevronRight,
  ChevronDown,
  AlertTriangle,
  Share2,
  Package,
  Hash,
  Eye,
  Heart,
  RefreshCw,
  Settings,
  Pause,
  Sparkles
} from 'lucide-react';

// ============================================================================
// ДОВІДНИКИ КЛАСІВ, РОЛЕЙ ТА СЛОТІВ (WoW: Forever / Classic)
// ============================================================================

const CLASS_COLORS = {
  WARRIOR: { text: 'text-[#C79C6E]', hex: '#C79C6E', label: 'Воїн' },
  MAGE: { text: 'text-[#3FC7EB]', hex: '#3FC7EB', label: 'Маг' },
  ROGUE: { text: 'text-[#FFF569]', hex: '#FFF569', label: 'Розбійник' },
  PRIEST: { text: 'text-[#FFFFFF]', hex: '#FFFFFF', label: 'Жрець' },
  WARLOCK: { text: 'text-[#8787ED]', hex: '#8787ED', label: 'Чорнокнижник' },
  HUNTER: { text: 'text-[#ABD473]', hex: '#ABD473', label: 'Мисливець' },
  DRUID: { text: 'text-[#FF7D0A]', hex: '#FF7D0A', label: 'Друїд' },
  SHAMAN: { text: 'text-[#0070DE]', hex: '#0070DE', label: 'Шаман' },
  PALADIN: { text: 'text-[#F58CBA]', hex: '#F58CBA', label: 'Паладин' }
};

const ROLE_META = {
  TANK: { label: 'TANK', color: 'text-sky-300', classicBg: 'bg-[#12263a] border-[#3d6f9e] text-[#7cc4ff]', modernBg: 'bg-sky-950/70 border-sky-500/40 text-sky-300' },
  HEAL: { label: 'HEAL', color: 'text-emerald-300', classicBg: 'bg-[#102b1b] border-[#2e7d4b] text-[#66f29b]', modernBg: 'bg-emerald-950/70 border-emerald-500/40 text-emerald-300' },
  MDD: { label: 'MDD', color: 'text-amber-300', classicBg: 'bg-[#33220d] border-[#9a6b28] text-[#ffd27a]', modernBg: 'bg-amber-950/70 border-amber-500/40 text-amber-300' },
  RDD: { label: 'RDD', color: 'text-fuchsia-300', classicBg: 'bg-[#2e1233] border-[#8b3e96] text-[#f2a3ff]', modernBg: 'bg-fuchsia-950/70 border-fuchsia-500/40 text-fuchsia-300' }
};

const QUALITY_STYLES = {
  COMMON: { text: 'text-white', border: 'border-[#9d9d9d]', glow: 'shadow-none' },
  UNCOMMON: { text: 'text-[#1eff00]', border: 'border-[#1eff00]/80', glow: 'shadow-[inset_0_0_6px_rgba(30,255,0,0.22)]' },
  RARE: { text: 'text-[#0070dd]', border: 'border-[#0070dd]/90', glow: 'shadow-[inset_0_0_6px_rgba(0,112,221,0.28)]' },
  EPIC: { text: 'text-[#a335ee]', border: 'border-[#a335ee]/90', glow: 'shadow-[inset_0_0_7px_rgba(163,53,238,0.3)]' },
  LEGENDARY: { text: 'text-[#ff8000]', border: 'border-[#ff8000]', glow: 'shadow-[inset_0_0_8px_rgba(255,128,0,0.35)]' }
};

const MULTI_CAPACITY_SLOTS = ['Кільце', 'Трінька']; // По 2 слоти у P1, P2 та P3

const PAPERDOLL_LEFT_SLOTS = [
  { key: 'Голова', label: 'Head', glyph: '👑' },
  { key: 'Шия', label: 'Neck', glyph: '📿' },
  { key: 'Плечі', label: 'Shoulders', glyph: '🛡️' },
  { key: 'Спина', label: 'Back', glyph: '🧥' },
  { key: 'Груди', label: 'Chest', glyph: '👘' },
  { key: 'Зап\'ястя', label: 'Wrists', glyph: '⌚' }
];

const PAPERDOLL_RIGHT_SLOTS = [
  { key: 'Кисті', label: 'Hands', glyph: '🧤' },
  { key: 'Пояс', label: 'Waist', glyph: '🎗️' },
  { key: 'Ноги', label: 'Legs', glyph: '👖' },
  { key: 'Ступні', label: 'Feet', glyph: '🥾' },
  { key: 'Кільце', label: 'Finger', glyph: '💍' },
  { key: 'Трінька', label: 'Trinket', glyph: '🔮' }
];

const PAPERDOLL_WEAPON_SLOTS = [
  { key: 'Зброя', label: 'Main Hand', glyph: '🪄' },
  { key: 'Ліва рука / Жезл', label: 'Ranged / Relic', glyph: '✨' }
];

const SAVANT_EQUIPPED = {
  'Голова': { name: 'Archmage Cowl', ilvl: 62, quality: 'RARE' },
  'Шия': { name: 'Amulet of Arcane Spark', ilvl: 60, quality: 'RARE' },
  'Плечі': { name: 'Pauldrons of Forgotten Runes', ilvl: 61, quality: 'RARE' },
  'Спина': { name: 'Cloak of Consumption', ilvl: 63, quality: 'EPIC' },
  'Груди': { name: 'Robe of the Fireheart', ilvl: 66, quality: 'EPIC' },
  'Зап\'ястя': { name: 'Arcanist Bracers', ilvl: 66, quality: 'EPIC' },
  'Кисті': { name: 'Gloves of Spellflow', ilvl: 60, quality: 'RARE' },
  'Пояс': { name: 'Manaweave Cord', ilvl: 61, quality: 'RARE' },
  'Ноги': { name: 'Frostsky Leggings', ilvl: 62, quality: 'RARE' },
  'Ступні': { name: 'Arcanist Boots', ilvl: 66, quality: 'EPIC' },
  'Кільце': [
    { slotNum: 11, name: 'Band of Arcane Might', ilvl: 63, quality: 'EPIC' },
    { slotNum: 12, name: 'Signet of the Frozen Eye', ilvl: 60, quality: 'RARE' }
  ],
  'Трінька': [
    { slotNum: 13, name: 'Eye of the Beast', ilvl: 60, quality: 'RARE' },
    { slotNum: 14, name: 'Talisman of Ephemeral Power', ilvl: 66, quality: 'EPIC' }
  ],
  'Зброя': { name: 'Staff of Dominion', ilvl: 68, quality: 'EPIC' },
  'Ліва рука / Жезл': { name: 'Wand of Sparkling Ash', ilvl: 61, quality: 'RARE' }
};

// ============================================================================
// ДАНІ РЕЙДІВ, СЕТІВ, РОСТЕРІВ, КАЛЕНДАРЯ, ПРОФЕСІЙ ТА БАНКУ (ОРИГ. НАЗВИ EN)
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
          { id: 'i-bd1', name: 'Ring of Awakened Slumber', slot: 'Кільце', quality: 'EPIC', ilvl: 68, glyph: '💍', stats: '+18 Int, +24 Spell Power, +1% Crit' },
          { id: 'i-bd2', name: 'Stone of Deep Whispers', slot: 'Трінька', quality: 'EPIC', ilvl: 68, glyph: '💎', stats: 'Use: +140 Spell Power for 15 sec' },
          { id: 'i-bd3', name: 'Emerald Shadow Spaulders', slot: 'Плечі', quality: 'EPIC', ilvl: 67, glyph: '🛡️', stats: '+21 Int, +29 Spell Power' }
        ]
      },
      {
        id: 'bd-b2',
        name: 'Archdruid Shadowgrove',
        items: [
          { id: 'i-bd4', name: 'Crown of the Sleeping Beast', slot: 'Голова', quality: 'EPIC', ilvl: 70, glyph: '👑', stats: '+28 Int, +36 Spell Power, +1% Hit' },
          { id: 'i-bd5', name: 'Signet of Eternal Roots', slot: 'Кільце', quality: 'EPIC', ilvl: 70, glyph: '💍', stats: '+15 Int, +28 Spell Power, +1% Hit' },
          { id: 'i-bd6', name: 'Shard of the Emerald Heart', slot: 'Трінька', quality: 'EPIC', ilvl: 70, glyph: '🔮', stats: 'Equip: +35 Spell Power, +1% Crit' }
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
          { id: 'i-kc1', name: 'Signet of the Forgotten Mage', slot: 'Кільце', quality: 'EPIC', ilvl: 68, glyph: '💍', stats: '+14 Int, +26 Spell Power, +1% Crit' },
          { id: 'i-kc2', name: 'Lantern of Wandering Souls', slot: 'Трінька', quality: 'EPIC', ilvl: 68, glyph: '🏮', stats: 'Use: -15% mana cost for 20 sec' },
          { id: 'i-kc3', name: 'Robes of the Grim Crypt', slot: 'Груди', quality: 'EPIC', ilvl: 69, glyph: '👘', stats: '+26 Int, +42 Spell Power' }
        ]
      }
    ]
  },
  {
    id: 'zul-gurub',
    name: 'Zul\'Gurub',
    size: '20',
    bosses: [
      {
        id: 'zg-b1',
        name: 'Hakkar the Soulflayer',
        items: [
          { id: 'i-zg1', name: 'Cloak of Consumption', slot: 'Спина', quality: 'EPIC', ilvl: 68, glyph: '🧥', stats: '+12 Int, +23 Spell Power, +1% Hit' },
          { id: 'i-zg2', name: 'Band of the Blood God', slot: 'Кільце', quality: 'EPIC', ilvl: 68, glyph: '💍', stats: '+12 Int, +22 Spell Power, +1% Hit' },
          { id: 'i-zg3', name: 'Zandalarian Hero Charm', slot: 'Трінька', quality: 'EPIC', ilvl: 68, glyph: '🧿', stats: 'Use: +204 Spell Power (decaying)' }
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
          { id: 'i-mc1', name: 'Netherwind Crown', slot: 'Голова', quality: 'EPIC', ilvl: 76, glyph: '👑', stats: '+30 Int, +35 Spell Power, +1% Crit' },
          { id: 'i-mc2', name: 'Choker of the Fire Lord', slot: 'Шия', quality: 'EPIC', ilvl: 78, glyph: '📿', stats: '+17 Int, +34 Spell Power' },
          { id: 'i-mc3', name: 'Band of Spell Power', slot: 'Кільце', quality: 'EPIC', ilvl: 71, glyph: '💍', stats: '+33 Spell Power' }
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
          { id: 'i-bwl1', name: 'Neltharion\'s Tear', slot: 'Трінька', quality: 'EPIC', ilvl: 83, glyph: '💧', stats: '+44 Spell Power, +2% Hit' },
          { id: 'i-bwl2', name: 'Staff of the Shadow Flame', slot: 'Зброя', quality: 'EPIC', ilvl: 81, glyph: '🪄', stats: '+29 Int, +84 Spell Power, +2% Crit' },
          { id: 'i-bwl3', name: 'Netherwind Robes', slot: 'Груди', quality: 'EPIC', ilvl: 76, glyph: '👘', stats: '+28 Int, +44 Spell Power, +1% Crit' }
        ]
      }
    ]
  }
];

const SETS_DATA = [
  {
    id: 'set-mage-t1',
    name: 'Arcanist Regalia',
    class: 'MAGE',
    tier: 'Tier 1',
    format: '40',
    bonuses: [
      '(3) Set: Reduces threat from spells by 15%.',
      '(5) Set: Increases spell damage and healing by up to 20.',
      '(8) Set: Chance on spell cast to restore 100 mana.'
    ],
    pieces: [
      { id: 'i-set-t1-hd', name: 'Arcanist Crown', slot: 'Голова', quality: 'EPIC', ilvl: 66, glyph: '👑', source: 'Garr • Molten Core' },
      { id: 'i-set-t1-sh', name: 'Arcanist Mantle', slot: 'Плечі', quality: 'EPIC', ilvl: 66, glyph: '🛡️', source: 'Baron Geddon • Molten Core' },
      { id: 'i-set-t1-ch', name: 'Arcanist Robes', slot: 'Груди', quality: 'EPIC', ilvl: 66, glyph: '👘', source: 'Lucifron • Molten Core' },
      { id: 'i-set-t1-wr', name: 'Arcanist Bindings', slot: 'Зап\'ястя', quality: 'EPIC', ilvl: 66, glyph: '⌚', source: 'Trash • Molten Core' },
      { id: 'i-set-t1-gl', name: 'Arcanist Gloves', slot: 'Кисті', quality: 'EPIC', ilvl: 66, glyph: '🧤', source: 'Magmadar • Molten Core' },
      { id: 'i-set-t1-wa', name: 'Arcanist Belt', slot: 'Пояс', quality: 'EPIC', ilvl: 66, glyph: '🎗️', source: 'Trash • Molten Core' },
      { id: 'i-set-t1-lg', name: 'Arcanist Leggings', slot: 'Ноги', quality: 'EPIC', ilvl: 66, glyph: '👖', source: 'Ragnaros • Molten Core' },
      { id: 'i-set-t1-ft', name: 'Arcanist Boots', slot: 'Ступні', quality: 'EPIC', ilvl: 66, glyph: '🥾', source: 'Gehennas • Molten Core' }
    ]
  },
  {
    id: 'set-mage-t2',
    name: 'Netherwind Regalia',
    class: 'MAGE',
    tier: 'Tier 2',
    format: '40',
    bonuses: [
      '(3) Set: Reduces threat from spells by 15%.',
      '(5) Set: Increases radius of Arcane Intellect and Frost/Fire spells.',
      '(8) Set: Chance on Fireball cast to make next spell instant.'
    ],
    pieces: [
      { id: 'i-mc1', name: 'Netherwind Crown', slot: 'Голова', quality: 'EPIC', ilvl: 76, glyph: '👑', source: 'Onyxia' },
      { id: 'i-set-t2-sh', name: 'Netherwind Mantle', slot: 'Плечі', quality: 'EPIC', ilvl: 76, glyph: '🛡️', source: 'Chromaggus • BWL' },
      { id: 'i-bwl3', name: 'Netherwind Robes', slot: 'Груди', quality: 'EPIC', ilvl: 76, glyph: '👘', source: 'Nefarian • BWL' },
      { id: 'i-set-t2-gl', name: 'Netherwind Gloves', slot: 'Кисті', quality: 'EPIC', ilvl: 76, glyph: '🧤', source: 'Flamegor • BWL' },
      { id: 'i-set-t2-lg', name: 'Netherwind Pants', slot: 'Ноги', quality: 'EPIC', ilvl: 76, glyph: '👖', source: 'Ragnaros • MC' }
    ]
  },
  {
    id: 'set-mage-bd10',
    name: 'Emerald Arcanist Vestments',
    class: 'MAGE',
    tier: 'Barrow Deeps 10',
    format: '10',
    bonuses: [
      '(2) Set: +22 Spell Power and +1% Hit.',
      '(3) Set: Critical strikes restore 3% of base mana.'
    ],
    pieces: [
      { id: 'i-bd4', name: 'Crown of the Sleeping Beast', slot: 'Голова', quality: 'EPIC', ilvl: 70, glyph: '👑', source: 'Archdruid Shadowgrove • Barrow Deeps' },
      { id: 'i-bd3', name: 'Emerald Shadow Spaulders', slot: 'Плечі', quality: 'EPIC', ilvl: 67, glyph: '🛡️', source: 'Overseer Mossstone • Barrow Deeps' },
      { id: 'i-bd5', name: 'Signet of Eternal Roots', slot: 'Кільце', quality: 'EPIC', ilvl: 70, glyph: '💍', source: 'Archdruid Shadowgrove • Barrow Deeps' }
    ]
  }
];

const ALL_ITEMS_MAP = (() => {
  const map = {};
  RAIDS_DATA.forEach(r => {
    r.bosses.forEach(b => {
      b.items.forEach(it => {
        map[it.id] = { ...it, raidName: r.name, raidSize: r.size, bossName: b.name };
      });
    });
  });
  SETS_DATA.forEach(s => {
    s.pieces.forEach(p => {
      if (!map[p.id]) {
        map[p.id] = { ...p, raidName: s.tier, raidSize: s.format, bossName: p.source };
      }
    });
  });
  return map;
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
    description: 'Сб 19:30–22:30 • Zul\'Gurub + AQ20',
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
      { playerId: 'p4', name: 'Kvolt Shadowstep', class: 'ROGUE', role: 'MDD', origin: 'CORE', status: 'Підтвердив' },
      { playerId: 'p5', name: 'Illuminat Beerserker', class: 'WARLOCK', role: 'RDD', origin: 'OUTSIDE', status: 'Підтвердив' }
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
    id: 'ev2c',
    dateISO: '2026-12-24',
    time: '21:45–23:30',
    title: 'Zul\'Gurub (20-ка)',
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
      short: 'I',
      glyph: '🧪',
      items: [
        { slot: 0, name: 'Black Lotus', count: 14, quality: 'UNCOMMON', glyph: '🌿', info: 'Flask reagent' },
        { slot: 1, name: 'Flask of the Titans', count: 15, quality: 'COMMON', glyph: '🧪', info: '+1200 Health for 2 hrs' },
        { slot: 2, name: 'Flask of Supreme Power', count: 20, quality: 'COMMON', glyph: '⚗️', info: '+150 Spell Power for 2 hrs' },
        { slot: 3, name: 'Flask of Distilled Wisdom', count: 12, quality: 'COMMON', glyph: '💧', info: '+2000 Mana for 2 hrs' },
        { slot: 4, name: 'Greater Fire Protection Potion', count: 20, quality: 'COMMON', glyph: '🔥', info: 'Absorbs 1950–3250 Fire damage' },
        { slot: 5, name: 'Greater Shadow Protection Potion', count: 20, quality: 'COMMON', glyph: '🌑', info: 'Absorbs 1950–3250 Shadow damage' },
        { slot: 6, name: 'Elixir of the Mongoose', count: 20, quality: 'COMMON', glyph: '⚡', info: '+25 Agility, +2% Crit' },
        { slot: 14, name: 'Major Mana Potion', count: 20, quality: 'COMMON', glyph: '🔷', info: 'Restores 1350–2250 Mana' },
        { slot: 15, name: 'Dark Rune', count: 20, quality: 'UNCOMMON', glyph: '🟣', info: 'Restores 900–1500 Mana' },
        { slot: 16, name: 'Goblin Sapper Charge', count: 20, quality: 'COMMON', glyph: '💣', info: 'AoE Fire damage' }
      ]
    },
    {
      id: 'btab-2',
      name: 'Materials',
      short: 'II',
      glyph: '💎',
      items: [
        { slot: 0, name: 'Elementium Ingot', count: 3, quality: 'EPIC', glyph: '💎', info: 'Raid material (BWL)' },
        { slot: 1, name: 'Arcanite Bar', count: 18, quality: 'UNCOMMON', glyph: '🪙', info: 'Transmute / Blacksmithing' },
        { slot: 2, name: 'Fiery Core', count: 14, quality: 'RARE', glyph: '☄️', info: 'Molten Core material' },
        { slot: 3, name: 'Lava Core', count: 19, quality: 'RARE', glyph: '🌋', info: 'Molten Core material' },
        { slot: 14, name: 'Mooncloth', count: 20, quality: 'COMMON', glyph: '🧵', info: 'Moonwell crafted' },
        { slot: 15, name: 'Bloodvine', count: 22, quality: 'RARE', glyph: '🌺', info: 'Zul\'Gurub herb' }
      ]
    },
    {
      id: 'btab-3',
      name: 'Enchants',
      short: 'III',
      glyph: '🔮',
      items: [
        { slot: 0, name: 'Nexus Crystal', count: 17, quality: 'EPIC', glyph: '🔮', info: 'Disenchanting epic gear' },
        { slot: 1, name: 'Large Brilliant Shard', count: 20, quality: 'RARE', glyph: '💠', info: 'Enchanting (275+)' },
        { slot: 2, name: 'Righteous Orb', count: 9, quality: 'UNCOMMON', glyph: '⚪', info: 'Enchant: Crusader' }
      ]
    },
    {
      id: 'btab-4',
      name: 'BoE Gear',
      short: 'IV',
      glyph: '🛡️',
      items: [
        { slot: 0, name: 'Arcanist Belt', count: 1, quality: 'EPIC', glyph: '🎗️', info: 'BoE • Mage • Waist (ilvl 66)' },
        { slot: 1, name: 'Arcanist Bindings', count: 1, quality: 'EPIC', glyph: '🧤', info: 'BoE • Mage • Wrists (ilvl 66)' },
        { slot: 2, name: 'Wrath Bracers', count: 1, quality: 'EPIC', glyph: '🛡️', info: 'BoE • Warrior • Wrists (ilvl 66)' }
      ]
    },
    {
      id: 'btab-5',
      name: 'Trophies',
      short: 'V',
      glyph: '🗿',
      items: [
        { slot: 0, name: 'Hourglass Sand', count: 20, quality: 'UNCOMMON', glyph: '⏳', info: 'Chromaggus' },
        { slot: 1, name: 'Primal Hakkari Idol', count: 4, quality: 'RARE', glyph: '🗿', info: 'Zul\'Gurub enchant' }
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

// ============================================================================
// ХЕЛПЕРИ СТИЛІВ (Blizzard Classic UI vs Modern UI)
// ============================================================================

const NAV_TABS = [
  { id: 'raids', label: 'Рейди & Вішліст', icon: Swords },
  { id: 'rosters', label: 'Ростери & Склад', icon: Users },
  { id: 'calendar', label: 'Календар', icon: CalendarIcon },
  { id: 'professions', label: 'Професії', icon: Hammer },
  { id: 'bank', label: 'Банк', icon: Package }
];

export default function App() {
  // Режим інтерфейсу (Classic Blizzard UI за замовчуванням!) + налаштування
  const [uiTheme, setUiTheme] = useState('classic'); // 'classic' | 'modern'
  const [autoUpdate, setAutoUpdate] = useState(false); // false щоб одразу показати кнопку Sync у шапці
  const [syncVisualState, setSyncVisualState] = useState('idle'); // 'idle' | 'syncing' | 'queued'
  const [queueReason, setQueueReason] = useState('instance'); // 'combat' | 'instance' | 'both'
  const [settingsOpen, setSettingsOpen] = useState(false);
  const [manualSyncCooldown, setManualSyncCooldown] = useState(0);

  // Навігація
  const [activeNav, setActiveNav] = useState('raids');
  const [raidSubTab, setRaidSubTab] = useState('paperdoll');
  const [chatOpen, setChatOpen] = useState(true);
  const [toast, setToast] = useState(null);

  // Роль поточного персонажа
  const [myMainRole, setMyMainRole] = useState('RDD');
  const [myOffRole, setMyOffRole] = useState('HEAL');
  const [rolePopoverOpen, setRolePopoverOpen] = useState(false);

  // Вішліст / Каталог / Сети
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

  // Банк
  const [guildBank, setGuildBank] = useState(INITIAL_GUILD_BANK);
  const [activeBankTabId, setActiveBankTabId] = useState('btab-1');
  const [bankSearch, setBankSearch] = useState('');
  const [selectedBankItem, setSelectedBankItem] = useState(INITIAL_GUILD_BANK.tabs[0].items[0]);
  const [bankCooldown, setBankCooldown] = useState(0);

  // Чат
  const [chatMessages, setChatMessages] = useState(INITIAL_CHAT_MESSAGES);
  const [chatInput, setChatInput] = useState('');
  const [whisperTarget, setWhisperTarget] = useState(null);
  const [inspectedFwl, setInspectedFwl] = useState(null);
  const chatInputRef = useRef(null);

  const isClassic = uiTheme === 'classic';

  const showToast = (message, tone = 'gold') => {
    setToast({ message, tone });
    setTimeout(() => {
      setToast(prev => (prev && prev.message === message ? null : prev));
    }, 3000);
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

  // Стильові класи, що перемикаються миттєво (Classic Blizzard vs Modern)
  const cls = {
    insetPane: isClassic
      ? 'rounded-[3px] bg-[#13100d] border-2 border-[#4d4030] shadow-[inset_0_2px_10px_rgba(0,0,0,0.88),0_1px_0_rgba(255,214,130,0.12)]'
      : 'rounded-md bg-[#121621] border border-[#262e42]',
    subRow: isClassic
      ? 'rounded-[2px] bg-[#1a1510] border border-[#3d3326] shadow-[inset_0_1px_0_rgba(255,220,150,0.06)]'
      : 'rounded bg-[#0e121b] border border-[#222a3e]',
    crimsonBtn: isClassic
      ? 'bg-gradient-to-b from-[#8f1b1b] via-[#660e0e] to-[#410707] hover:from-[#a82121] hover:to-[#540a0a] text-[#ffd100] border border-[#a88a54] shadow-[inset_0_1px_0_rgba(255,190,150,0.35),0_1px_3px_rgba(0,0,0,0.8)] [text-shadow:0_1px_1px_#000]'
      : 'bg-gradient-to-r from-[#d4af37] to-[#b58922] text-black border border-[#fff0b3] hover:brightness-110',
    secondaryBtn: isClassic
      ? 'bg-gradient-to-b from-[#332a20] to-[#1e1812] hover:from-[#423629] hover:to-[#282018] text-[#e8d7b7] border border-[#6e5c44] shadow-[inset_0_1px_0_rgba(255,220,160,0.15)]'
      : 'bg-[#171d2c] hover:bg-[#222a40] text-slate-200 border border-[#2d3752]',
    input: isClassic
      ? 'rounded-[2px] bg-[#090705] border border-[#5a4b38] text-[#f0e2c8] placeholder:text-[#7c6e58] shadow-[inset_0_2px_4px_rgba(0,0,0,0.9)] focus:outline-none focus:border-[#ffd100]'
      : 'rounded bg-[#0d111a] border border-[#2b354f] text-slate-200 placeholder:text-slate-500 focus:outline-none focus:border-[#d4af37]',
    headingGold: isClassic
      ? 'text-[#ffd100] [text-shadow:0_1px_2px_#000] font-bold tracking-wide'
      : 'text-[#f5d77f] font-bold',
    offRoleChip: isClassic
      ? 'text-[10px] font-mono px-1.5 rounded-[2px] border bg-[#262320] text-[#a8a095] border-[#544d44]'
      : 'text-[10px] font-mono px-1.5 rounded border bg-slate-800/80 text-slate-400 border-slate-600/50'
  };

  // ============================================================================
  // ЛОГІКА ВІШЛІСТУ (per-slot: P1=1, P2=2, P3=3; Кільця і Тріньки = 2/2)
  // ============================================================================

  const getSlotUsage = (slot, tier) =>
    Object.entries(myWishlist)
      .filter(([itemId, t]) => t === tier && ALL_ITEMS_MAP[itemId]?.slot === slot)
      .map(([itemId]) => itemId);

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
        showToast(`Ліміт слоту (${maxCap}/${maxCap}) у ${tier} заповнений.`, 'amber');
      }
      return;
    }
    setMyWishlist(prev => ({ ...prev, [itemId]: tier }));
    setSlotConflict(null);
    showToast(`${item.name} → ${tier}`, 'gold');
  };

  const handleTriggerManualSync = () => {
    if (manualSyncCooldown > 0) return;
    setManualSyncCooldown(12);
    setSyncVisualState('syncing');
    setTimeout(() => {
      setSyncVisualState('idle');
      showToast('Синхронізацію завершено (SYNC_CHECK)', 'green');
    }, 1800);
  };

  const handleUpdateMyRole = (nextMain, nextOff) => {
    const cleanOff = nextOff === nextMain ? null : nextOff;
    setMyMainRole(nextMain);
    setMyOffRole(cleanOff);
    setGuildMembers(prev =>
      prev.map(m => (m.id === 'p1' ? { ...m, mainRole: nextMain, offRole: cleanOff } : m))
    );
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
    showToast('!FWL надіслано у Гільд-чат', 'gold');
  };

  const handleSendChat = (e) => {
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

  const handleWhisperPlayer = (member) => {
    setChatOpen(true);
    setWhisperTarget({ name: member.name, class: member.class });
    setTimeout(() => chatInputRef.current?.focus(), 30);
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
          if (
            it.name.toLowerCase().includes(q) ||
            r.name.toLowerCase().includes(q) ||
            b.name.toLowerCase().includes(q)
          ) {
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
      const okText = !q || m.name.toLowerCase().includes(q) || m.spec.toLowerCase().includes(q);
      if (!okText) return false;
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

  // Перемикач вкладок (в Classic — нижні Blizzard-закладки; в Modern — ліва бокова панель)
  const handleAddToRoster = (pid, target) => {
    setRosterGroups(prev =>
      prev.map(r => {
        if (r.id !== activeRoster.id) return r;
        const c = r.coreIds.filter(id => id !== pid);
        const b = r.benchIds.filter(id => id !== pid);
        return target === 'CORE' ? { ...r, coreIds: [...c, pid], benchIds: b } : { ...r, coreIds: c, benchIds: [...b, pid] };
      })
    );
  };

  const handleRemoveFromRoster = pid => {
    setRosterGroups(prev =>
      prev.map(r =>
        r.id === activeRoster.id
          ? { ...r, coreIds: r.coreIds.filter(id => id !== pid), benchIds: r.benchIds.filter(id => id !== pid) }
          : r
      )
    );
  };

  return (
    <div
      className={`min-h-screen flex flex-col items-center justify-center p-2 sm:p-4 select-none transition-colors duration-300 ${
        isClassic
          ? 'bg-[radial-gradient(ellipse_at_top,#1f1a14_0%,#0c0a08_70%,#050403_100%)] text-[#e8d8bc]'
          : 'bg-[#070a10] text-slate-200'
      }`}
      style={{
        fontFamily: isClassic ? '"Trebuchet MS", "Georgia", serif' : 'ui-sans-serif, system-ui, sans-serif'
      }}
    >
      {/* ==================== ДЕМО-ПАНЕЛЬ ПЕРЕМИКАННЯ ТЕМИ ТА СТАТУСІВ ==================== */}
      <div className="w-full max-w-[1320px] mb-3 px-3 py-1.5 rounded bg-black/60 border border-[#3a3126] flex flex-wrap items-center justify-between gap-2 text-[11px]">
        <div className="flex items-center gap-2">
          <Sparkles className="w-3.5 h-3.5 text-[#ffd100]" />
          <span className="text-[#cbb998] font-sans">Режим оформлення:</span>
          <div className="flex items-center rounded overflow-hidden border border-[#5a4a35]">
            <button
              onClick={() => setUiTheme('classic')}
              className={`px-2.5 py-0.5 font-sans font-bold cursor-pointer transition ${
                isClassic ? 'bg-[#7d1717] text-[#ffd100]' : 'bg-[#171411] text-slate-400 hover:text-white'
              }`}
            >
              Blizzard Classic UI
            </button>
            <button
              onClick={() => setUiTheme('modern')}
              className={`px-2.5 py-0.5 font-sans font-bold cursor-pointer transition ${
                !isClassic ? 'bg-[#d4af37] text-black' : 'bg-[#171411] text-slate-400 hover:text-white'
              }`}
            >
              Modern UI
            </button>
          </div>
        </div>

        <div className="flex flex-wrap items-center gap-2 font-sans">
          <span className="text-slate-400">Статус Sync (прев'ю):</span>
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
                  ? 'bg-[#ffd100]/20 text-[#ffd100] border-[#ffd100]/60 font-bold'
                  : 'bg-[#151210] text-slate-400 border-[#362f26] hover:text-white'
              }`}
            >
              {st.label}
            </button>
          ))}
        </div>
      </div>

      {/* ==================== ГОЛОВНЕ ВІКНО АДДОНУ (PortraitFrameTemplate / Modern Frame) ==================== */}
      <div className="w-full max-w-[1320px] relative">
        {/* CLASSIC PORTRAIT MEDALLION (виступає поверх лівого верхнього кута як у WoW PortraitFrameTemplate) */}
        {isClassic && (
          <div
            className="hidden sm:flex absolute -top-3.5 -left-3.5 w-16 h-16 rounded-full z-30 items-center justify-center bg-[radial-gradient(circle_at_35%_30%,#38608a_0%,#142336_60%,#09101a_100%)] border-[3px] border-[#b89758] shadow-[0_0_0_2px_#261c10,0_4px_12px_rgba(0,0,0,0.9),inset_0_2px_6px_rgba(255,230,170,0.45)]"
            title="PortraitFrameTemplate — Герб Гільдії / Класу"
          >
            <Crown className="w-8 h-8 text-[#ffd100] drop-shadow-[0_2px_3px_rgba(0,0,0,0.95)]" />
          </div>
        )}

        {/* КОРПУС ВІКНА */}
        <div
          className={`flex flex-col overflow-hidden transition-all ${
            isClassic
              ? 'rounded-[5px] bg-[#1c1712] border-[3px] border-[#786548] shadow-[0_0_0_1px_#120e0a,0_16px_44px_rgba(0,0,0,0.92),inset_0_1px_0_rgba(255,226,162,0.35)]'
              : 'rounded-lg bg-[#0b0e16] border border-[#262e42] shadow-2xl'
          }`}
        >
          {/* -------------------- ШАПКА ВІКНА (TitleBg / Modern Header) -------------------- */}
          <header
            className={`relative px-3 py-2 flex flex-wrap items-center justify-between gap-2 shrink-0 z-20 ${
              isClassic
                ? 'sm:pl-16 bg-gradient-to-b from-[#332a20] via-[#241d16] to-[#19140f] border-b-2 border-[#5c4c37] shadow-[inset_0_1px_0_rgba(255,225,165,0.22)]'
                : 'h-12 bg-[#10141f] border-b border-[#252d42]'
            }`}
          >
            {/* Ліва частина: назва + дропдаун ролі Savant Moltenmind */}
            <div className="flex flex-wrap items-center gap-2.5">
              {!isClassic && (
                <div className="w-7 h-7 rounded bg-gradient-to-br from-[#d4af37] to-[#8a6614] flex items-center justify-center border border-[#f8e192]/60">
                  <Crown className="w-4 h-4 text-black" />
                </div>
              )}
              <span className={`text-sm ${cls.headingGold}`}>ForeverGuild Hub</span>

              {/* Дропдаун персонажа з ролями (зліва, оф-роль сірим квадратиком) */}
              <div className="relative">
                <button
                  onClick={() => setRolePopoverOpen(v => !v)}
                  className={`flex items-center gap-1.5 px-2.5 py-1 text-xs cursor-pointer transition ${
                    isClassic
                      ? 'rounded-[2px] bg-[#0e0b08] hover:bg-[#1a1510] border border-[#6e5c44] shadow-[inset_0_1px_3px_rgba(0,0,0,0.85)]'
                      : 'rounded bg-[#161c2b] hover:bg-[#1d2538] border border-[#2b354f]'
                  }`}
                >
                  <span className="font-bold text-[#3FC7EB]">Savant Moltenmind</span>
                  <span
                    className={`text-[10px] font-mono px-1.5 rounded-[2px] border ${
                      isClassic ? ROLE_META[myMainRole].classicBg : ROLE_META[myMainRole].modernBg
                    }`}
                  >
                    {myMainRole}
                  </span>
                  {myOffRole && <span className={cls.offRoleChip}>{myOffRole}</span>}
                  <ChevronDown className="w-3.5 h-3.5 text-[#b8a586]" />
                </button>

                {rolePopoverOpen && (
                  <div
                    className={`absolute left-0 top-9 w-64 p-3 z-50 space-y-2.5 shadow-2xl ${
                      isClassic
                        ? 'rounded-[4px] bg-[#1a1510] border-2 border-[#8c7654]'
                        : 'rounded-md bg-[#141926] border border-[#d4af37]/50'
                    }`}
                  >
                    <div className="flex items-center justify-between text-xs">
                      <span className={cls.headingGold}>Моя роль та офспек</span>
                      <button onClick={() => setRolePopoverOpen(false)} className="text-slate-400 hover:text-white cursor-pointer">
                        <X className="w-3.5 h-3.5" />
                      </button>
                    </div>
                    <div className="space-y-1">
                      <div className="text-[10px] uppercase text-[#a8987c]">Основна роль</div>
                      <div className="grid grid-cols-4 gap-1">
                        {Object.keys(ROLE_META).map(r => (
                          <button
                            key={r}
                            onClick={() => handleUpdateMyRole(r, myOffRole)}
                            className={`py-1 rounded-[2px] text-[10px] font-mono font-bold border cursor-pointer ${
                              myMainRole === r ? cls.crimsonBtn : cls.secondaryBtn
                            }`}
                          >
                            {r}
                          </button>
                        ))}
                      </div>
                    </div>
                    <div className="space-y-1">
                      <div className="text-[10px] uppercase text-[#a8987c]">Офспек</div>
                      <div className="grid grid-cols-5 gap-1">
                        <button
                          onClick={() => handleUpdateMyRole(myMainRole, null)}
                          className={`py-1 rounded-[2px] text-[10px] font-mono border cursor-pointer ${
                            !myOffRole ? cls.crimsonBtn : cls.secondaryBtn
                          }`}
                        >
                          —
                        </button>
                        {Object.keys(ROLE_META).map(r => (
                          <button
                            key={r}
                            disabled={r === myMainRole}
                            onClick={() => handleUpdateMyRole(myMainRole, r)}
                            className={`py-1 rounded-[2px] text-[10px] font-mono font-bold border cursor-pointer disabled:opacity-30 ${
                              myOffRole === r ? cls.crimsonBtn : cls.secondaryBtn
                            }`}
                          >
                            {r}
                          </button>
                        ))}
                      </div>
                    </div>
                  </div>
                )}
              </div>
            </div>

            {/* Права частина шапки: Індикатор Syncing / Queue + умовна кнопка Sync + Налаштування + Чат + Close X */}
            <div className="flex items-center gap-2">
              {/* Індикатор статусу синхронізації (прихований в IDLE!) */}
              {syncVisualState === 'syncing' && (
                <div
                  className={`flex items-center gap-1.5 px-2 py-1 text-[11px] font-mono ${
                    isClassic
                      ? 'rounded-[2px] bg-[#142219] border border-[#2f7d4b] text-[#66f29b]'
                      : 'rounded bg-emerald-950/70 border border-emerald-500/40 text-emerald-300'
                  }`}
                >
                  <RefreshCw className="w-3 h-3 animate-spin" />
                  <span>Syncing</span>
                </div>
              )}

              {syncVisualState === 'queued' && (
                <div
                  title={queueTooltipText}
                  className={`group relative flex items-center gap-1.5 px-2 py-1 text-[11px] font-mono cursor-help ${
                    isClassic
                      ? 'rounded-[2px] bg-[#2e200d] border border-[#a87c2d] text-[#ffd100]'
                      : 'rounded bg-amber-950/70 border border-amber-500/40 text-amber-300'
                  }`}
                >
                  <Pause className="w-3 h-3" />
                  <span>Queue</span>
                  {/* GameTooltip при наведенні */}
                  <div className="hidden group-hover:block absolute right-0 top-8 w-60 p-2 rounded-[3px] bg-[#080a10]/95 border-2 border-[#6a7a99] text-[#f0e6cc] font-sans text-[11px] shadow-2xl z-50 leading-snug">
                    <div className="font-bold text-[#ffd100] mb-0.5">Синхронізація на паузі</div>
                    <div>{queueTooltipText}</div>
                  </div>
                </div>
              )}

              {/* Умовна кнопка Sync (видима ТІЛЬКИ якщо Auto Update вимкнено) */}
              {!autoUpdate && (
                <button
                  onClick={handleTriggerManualSync}
                  disabled={manualSyncCooldown > 0}
                  className={`px-2.5 py-1 rounded-[2px] text-[11px] font-bold flex items-center gap-1 transition ${
                    manualSyncCooldown > 0
                      ? 'bg-[#1a1612] text-[#6e6456] border border-[#3a3126] cursor-not-allowed'
                      : `${cls.crimsonBtn} cursor-pointer`
                  }`}
                >
                  <RefreshCw className={`w-3 h-3 ${syncVisualState === 'syncing' ? 'animate-spin' : ''}`} />
                  <span>{manualSyncCooldown > 0 ? `Sync (${manualSyncCooldown}s)` : 'Sync'}</span>
                </button>
              )}

              {/* Налаштування (UI Theme + Auto Update) */}
              <button
                onClick={() => setSettingsOpen(true)}
                className={`p-1.5 rounded-[2px] cursor-pointer ${cls.secondaryBtn}`}
                title="Налаштування (UI Theme / Auto Update)"
              >
                <Settings className="w-3.5 h-3.5" />
              </button>

              {/* Гільд-чат */}
              <button
                onClick={() => setChatOpen(v => !v)}
                className={`p-1.5 rounded-[2px] cursor-pointer ${cls.secondaryBtn}`}
                title={chatOpen ? 'Згорнути Гільд-чат' : 'Розгорнути Гільд-чат'}
              >
                <MessageSquare className="w-3.5 h-3.5" />
              </button>

              {/* Нативна червона кнопка X закриття вікна в Classic UI */}
              {isClassic && (
                <button
                  onClick={() => showToast('У грі це закриває вікно (UIPanelCloseButton / ESC)', 'gold')}
                  className="w-6 h-6 rounded-[2px] bg-gradient-to-b from-[#a82222] to-[#570a0a] hover:brightness-125 border border-[#c4a265] text-[#ffd100] flex items-center justify-center shadow-[inset_0_1px_0_rgba(255,200,160,0.4)] cursor-pointer"
                  title="Закрити (ESC)"
                >
                  <X className="w-3.5 h-3.5 stroke-[2.8]" />
                </button>
              )}
            </div>
          </header>

          {/* -------------------- ОСНОВНИЙ КОНТЕНТ -------------------- */}
          <div className="flex min-h-[600px] max-h-[76vh]">
            {/* ЛІВА НАВІГАЦІЯ (ТІЛЬКИ В РЕЖИМІ MODERN UI) */}
            {!isClassic && (
              <aside className="w-16 md:w-48 bg-[#0d111a] border-r border-[#21283b] p-2 flex flex-col gap-1 shrink-0">
                {NAV_TABS.map(item => {
                  const Icon = item.icon;
                  const active = activeNav === item.id;
                  return (
                    <button
                      key={item.id}
                      onClick={() => setActiveNav(item.id)}
                      className={`w-full flex items-center gap-2 px-3 py-2.5 rounded-md text-left text-xs font-semibold transition cursor-pointer ${
                        active
                          ? 'bg-gradient-to-r from-[#272012] to-[#171c2b] text-[#f5d77f] border border-[#d4af37]/50'
                          : 'text-slate-400 hover:text-slate-200 hover:bg-[#141a28] border border-transparent'
                      }`}
                    >
                      <Icon className={`w-4 h-4 shrink-0 ${active ? 'text-[#f0c75e]' : 'text-slate-400'}`} />
                      <span className="hidden md:inline truncate">{item.label}</span>
                    </button>
                  );
                })}
              </aside>
            )}

            {/* ЦЕНТРАЛЬНА РОБОЧА ОБЛАСТЬ */}
            <main
              className={`flex-1 overflow-y-auto p-3.5 ${
                isClassic
                  ? 'bg-[radial-gradient(circle_at_top,#241e17_0%,#18130e_60%,#120e0a_100%)]'
                  : 'bg-[#0b0e16]'
              }`}
            >
              {/* ==================== ВКЛАДКА 1: РЕЙДИ & ВІШЛІСТ ==================== */}
              {activeNav === 'raids' && (
                <div className="space-y-3">
                  {/* Підвкладки + лічильники + !FWL */}
                  <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-[#3a3024]">
                    <div className="flex flex-wrap gap-1">
                      {[
                        { id: 'catalog', label: 'Каталог Рейдів' },
                        { id: 'sets', label: 'Сети' },
                        { id: 'paperdoll', label: 'PaperDoll' }
                      ].map(t => (
                        <button
                          key={t.id}
                          onClick={() => setRaidSubTab(t.id)}
                          className={`px-3 py-1.5 text-xs font-bold cursor-pointer transition ${
                            isClassic
                              ? raidSubTab === t.id
                                ? 'rounded-t-[3px] bg-gradient-to-b from-[#3d3224] to-[#1f1912] text-white border border-b-0 border-[#9c845b] [text-shadow:0_1px_1px_#000]'
                                : 'rounded-t-[3px] bg-[#16120e] text-[#c7b085] border border-[#4a3e2e] hover:text-[#ffd100]'
                              : raidSubTab === t.id
                              ? 'rounded bg-[#241e12] text-[#f5d77f] border border-[#d4af37]/70'
                              : 'rounded bg-[#121622] text-slate-400 border border-[#242c40]'
                          }`}
                        >
                          {t.label}
                        </button>
                      ))}
                    </div>

                    <div className="flex flex-wrap items-center gap-2 text-[11px] font-mono">
                      <span className={`px-2 py-0.5 ${cls.subRow}`}>
                        Finger P1: <strong className="text-[#ffd100]">{getSlotUsage('Кільце', 'P1').length}/2</strong>
                      </span>
                      <span className={`px-2 py-0.5 ${cls.subRow}`}>
                        Trinket P1: <strong className="text-[#ffd100]">{getSlotUsage('Трінька', 'P1').length}/2</strong>
                      </span>
                      <button
                        onClick={handleShareWishlist}
                        className={`px-2.5 py-1 rounded-[2px] text-xs font-sans font-bold flex items-center gap-1.5 cursor-pointer ${cls.crimsonBtn}`}
                      >
                        <Share2 className="w-3.5 h-3.5" />
                        <span>!FWL</span>
                      </button>
                    </div>
                  </div>

                  {/* Inline-конфлікт слоту */}
                  {slotConflict && (
                    <div className="p-2.5 rounded-[3px] bg-[#361f0a] border border-[#c98b2e] flex flex-wrap items-center justify-between gap-2 text-xs">
                      <div className="flex items-center gap-2 text-[#ffe1a8]">
                        <AlertTriangle className="w-4 h-4 text-[#ffd100] shrink-0" />
                        <span>
                          Замінити <strong className="text-[#a335ee]">{ALL_ITEMS_MAP[slotConflict.existingItemId]?.name}</strong> на{' '}
                          <strong className="text-[#a335ee]">{ALL_ITEMS_MAP[slotConflict.newItemId]?.name}</strong> ({slotConflict.tier})?
                        </span>
                      </div>
                      <div className="flex gap-1.5">
                        <button
                          onClick={() => {
                            setMyWishlist(prev => {
                              const next = { ...prev };
                              delete next[slotConflict.existingItemId];
                              next[slotConflict.newItemId] = slotConflict.tier;
                              return next;
                            });
                            setSlotConflict(null);
                          }}
                          className={`px-2.5 py-1 rounded-[2px] text-xs font-bold cursor-pointer ${cls.crimsonBtn}`}
                        >
                          Замінити
                        </button>
                        <button
                          onClick={() => setSlotConflict(null)}
                          className={`px-2.5 py-1 rounded-[2px] text-xs cursor-pointer ${cls.secondaryBtn}`}
                        >
                          Скасувати
                        </button>
                      </div>
                    </div>
                  )}

                  {/* 1.1 КАТАЛОГ РЕЙДІВ (EncounterJournal стиль) */}
                  {raidSubTab === 'catalog' && (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-3">
                      <div className={`lg:col-span-4 p-2.5 space-y-2.5 ${cls.insetPane}`}>
                        <select
                          value={currentRaid.id}
                          onChange={e => {
                            const r = RAIDS_DATA.find(x => x.id === e.target.value);
                            if (r) {
                              setSelectedRaidId(r.id);
                              setSelectedBossId(r.bosses[0]?.id || '');
                            }
                          }}
                          className={`w-full px-2.5 py-1.5 text-xs font-bold ${cls.input}`}
                        >
                          {RAIDS_DATA.map(r => (
                            <option key={r.id} value={r.id}>
                              {r.name} ({r.size})
                            </option>
                          ))}
                        </select>

                        <div className="space-y-1">
                          {currentRaid.bosses.map(boss => {
                            const active = currentBoss?.id === boss.id;
                            return (
                              <button
                                key={boss.id}
                                onClick={() => setSelectedBossId(boss.id)}
                                className={`w-full text-left px-2.5 py-2 text-xs cursor-pointer transition ${
                                  isClassic
                                    ? active
                                      ? 'rounded-[2px] bg-gradient-to-r from-[#4a371c] via-[#302414] to-[#1a1510] text-[#ffd100] font-bold border border-[#a88a54]'
                                      : 'rounded-[2px] bg-[#1a1510] text-[#d6c7ac] border border-[#352c22] hover:border-[#6e5c44]'
                                    : active
                                    ? 'rounded bg-[#262013] text-[#f5d77f] font-semibold border border-[#d4af37]/40'
                                    : 'rounded text-slate-400 hover:bg-[#1c2335]'
                                }`}
                              >
                                {boss.name}
                              </button>
                            );
                          })}
                        </div>
                      </div>

                      <div className={`lg:col-span-8 p-3 space-y-2.5 ${cls.insetPane}`}>
                        <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-[#3a3024]">
                          <div>
                            <div className="text-[11px] text-[#a3947a]">
                              {catalogSearch.trim() ? 'Global Raid Search' : `${currentRaid.name} (${currentRaid.size})`}
                            </div>
                            <div className={`text-sm ${cls.headingGold}`}>
                              {catalogSearch.trim() ? `«${catalogSearch.trim()}»` : currentBoss?.name}
                            </div>
                          </div>
                          <div className="relative w-60">
                            <Search className="w-3.5 h-3.5 text-[#9a8b72] absolute left-2.5 top-2" />
                            <input
                              type="text"
                              value={catalogSearch}
                              onChange={e => setCatalogSearch(e.target.value)}
                              placeholder="Search item across all raids..."
                              className={`w-full pl-8 pr-6 py-1 text-xs ${cls.input}`}
                            />
                            {catalogSearch && (
                              <button onClick={() => setCatalogSearch('')} className="absolute right-2 top-2 text-slate-400 cursor-pointer">
                                <X className="w-3.5 h-3.5" />
                              </button>
                            )}
                          </div>
                        </div>

                        <div className="space-y-2">
                          {(catalogSearch.trim() ? globalCatalogSearchResults : currentBoss?.items || []).map(item => {
                            const currentTier = myWishlist[item.id] || null;
                            const qStyle = QUALITY_STYLES[item.quality] || QUALITY_STYLES.EPIC;
                            return (
                              <div key={item.id} className={`p-2 flex flex-wrap items-center justify-between gap-2 ${cls.subRow}`}>
                                <div className="flex items-center gap-2.5 min-w-0">
                                  {/* Нативна 36x36 іконка предмета ItemButtonTemplate */}
                                  <div
                                    className={`w-9 h-9 rounded-[2px] bg-[#0b0907] border-2 ${qStyle.border} ${qStyle.glow} flex items-center justify-center text-lg shrink-0`}
                                  >
                                    {item.glyph}
                                  </div>
                                  <div className="min-w-0">
                                    <div className="flex flex-wrap items-center gap-1.5">
                                      <span className={`text-xs font-bold ${qStyle.text}`}>[{item.name}]</span>
                                      <span className="text-[10px] font-mono text-[#a3947a]">ilvl {item.ilvl}</span>
                                      {item.raidName && (
                                        <span className="text-[10px] text-[#a3947a]">
                                          • {item.raidName} ({item.bossName})
                                        </span>
                                      )}
                                    </div>
                                    <div className="text-[11px] text-[#1eff00]">{item.stats}</div>
                                  </div>
                                </div>

                                <div className="flex items-center gap-1">
                                  {['P1', 'P2', 'P3'].map(tier => (
                                    <button
                                      key={tier}
                                      onClick={() => handleSetWishlistPriority(item.id, tier)}
                                      className={`px-2 py-1 rounded-[2px] text-[11px] font-mono font-bold border cursor-pointer ${
                                        currentTier === tier ? cls.crimsonBtn : cls.secondaryBtn
                                      }`}
                                    >
                                      {tier}
                                    </button>
                                  ))}
                                  {currentTier && (
                                    <button
                                      onClick={() => handleSetWishlistPriority(item.id, null)}
                                      className="p-1 rounded-[2px] bg-[#3b1111] text-red-300 border border-red-500/40 cursor-pointer"
                                    >
                                      <X className="w-3.5 h-3.5" />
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

                  {/* 1.2 СЕТИ (Класові сети Mage — WardrobeSets стиль) */}
                  {raidSubTab === 'sets' && (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-3 items-start">
                      <div className={`lg:col-span-4 p-2.5 space-y-1.5 ${cls.insetPane}`}>
                        <div className={`text-[11px] uppercase px-1 ${cls.headingGold}`}>Mage Sets</div>
                        {SETS_DATA.map(s => {
                          const active = s.id === currentSet.id;
                          const cnt = s.pieces.filter(p => Boolean(myWishlist[p.id])).length;
                          return (
                            <button
                              key={s.id}
                              onClick={() => setSelectedSetId(s.id)}
                              className={`w-full px-2.5 py-2 text-left cursor-pointer transition ${
                                isClassic
                                  ? active
                                    ? 'rounded-[2px] bg-gradient-to-r from-[#4a371c] to-[#1f1912] border border-[#b89758] text-[#ffd100]'
                                    : 'rounded-[2px] bg-[#1a1510] border border-[#3a3024] text-[#d6c7ac] hover:border-[#6e5c44]'
                                  : active
                                  ? 'rounded bg-[#241e12] border border-[#d4af37] text-[#f5d77f]'
                                  : 'rounded bg-[#0e121b] border border-[#222a3e] text-slate-300'
                              }`}
                            >
                              <div className="flex justify-between text-xs font-bold">
                                <span>{s.name}</span>
                                <span className="font-mono text-[#1eff00]">{cnt}/{s.pieces.length}</span>
                              </div>
                              <div className="text-[10px] text-[#9e8e74]">{s.tier} • {s.format}-man</div>
                            </button>
                          );
                        })}
                      </div>

                      <div className={`lg:col-span-8 p-3.5 space-y-3 ${cls.insetPane}`}>
                        <div className="flex items-center justify-between border-b border-[#3a3024] pb-2">
                          <div>
                            <div className={`text-sm ${cls.headingGold}`}>{currentSet.name}</div>
                            <div className="text-[11px] text-[#9e8e74]">{currentSet.tier}</div>
                          </div>
                          <span className="text-xs font-mono text-[#1eff00]">
                            {currentSet.pieces.filter(p => Boolean(myWishlist[p.id])).length}/{currentSet.pieces.length}
                          </span>
                        </div>

                        <div className="p-2.5 rounded-[2px] bg-[#0c0a08] border border-[#362d22] space-y-0.5 text-[11px] text-[#1eff00]">
                          {currentSet.bonuses.map((b, idx) => (
                            <div key={idx}>{b}</div>
                          ))}
                        </div>

                        <div className="space-y-1.5">
                          {currentSet.pieces.map(piece => {
                            const tierVal = myWishlist[piece.id] || null;
                            const qStyle = QUALITY_STYLES[piece.quality];
                            return (
                              <div key={piece.id} className={`p-2 flex flex-wrap items-center justify-between gap-2 ${cls.subRow}`}>
                                <div className="flex items-center gap-2.5">
                                  <div className={`w-8 h-8 rounded-[2px] bg-[#0b0907] border-2 ${qStyle.border} flex items-center justify-center`}>
                                    {piece.glyph}
                                  </div>
                                  <div>
                                    <div className={`text-xs font-bold ${qStyle.text}`}>[{piece.name}]</div>
                                    <div className="text-[10px] text-[#9e8e74]">{piece.slot} • {piece.source}</div>
                                  </div>
                                </div>
                                <div className="flex items-center gap-1">
                                  {['P1', 'P2', 'P3'].map(t => (
                                    <button
                                      key={t}
                                      onClick={() => handleSetWishlistPriority(piece.id, t)}
                                      className={`px-2 py-0.5 rounded-[2px] text-[11px] font-mono font-bold border cursor-pointer ${
                                        tierVal === t ? cls.crimsonBtn : cls.secondaryBtn
                                      }`}
                                    >
                                      {t}
                                    </button>
                                  ))}
                                  {tierVal && (
                                    <button
                                      onClick={() => handleSetWishlistPriority(piece.id, null)}
                                      className="p-0.5 rounded-[2px] bg-[#3b1111] text-red-300 border border-red-500/40 cursor-pointer"
                                    >
                                      <X className="w-3.5 h-3.5" />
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

                  {/* 1.3 PAPERDOLL (Нативний CharacterFrame макет із втиснутими слотами) */}
                  {raidSubTab === 'paperdoll' && (
                    <div className={`p-3.5 space-y-3 ${cls.insetPane}`}>
                      <div className="grid grid-cols-1 lg:grid-cols-12 gap-3 items-stretch">
                        {/* Ліві 6 слотів */}
                        <div className="lg:col-span-4 space-y-1.5">
                          {PAPERDOLL_LEFT_SLOTS.map(s => {
                            const eq = SAVANT_EQUIPPED[s.key];
                            const qStyle = eq ? QUALITY_STYLES[eq.quality] : QUALITY_STYLES.COMMON;
                            const wishList = Object.entries(myWishlist)
                              .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                              .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));

                            return (
                              <div key={s.key} className={`p-2 flex items-start gap-2.5 ${cls.subRow}`}>
                                <div
                                  className={`w-9 h-9 rounded-[2px] bg-[#090705] border-2 ${qStyle.border} ${qStyle.glow} flex items-center justify-center text-base shrink-0`}
                                  title={eq ? `${eq.name} (ilvl ${eq.ilvl})` : s.label}
                                >
                                  {s.glyph}
                                </div>
                                <div className="min-w-0 flex-1 space-y-1">
                                  <div className="flex items-center justify-between gap-1 text-[11px]">
                                    <span className={cls.headingGold}>{s.label}</span>
                                    <span className="text-[10px] font-mono text-[#9e8e74] truncate">
                                      {eq ? `${eq.name} (${eq.ilvl})` : 'Empty'}
                                    </span>
                                  </div>
                                  <div className="flex flex-wrap gap-1">
                                    {wishList.length === 0 ? (
                                      <span className="text-[10px] text-[#665b4a]">—</span>
                                    ) : (
                                      wishList.map(({ item, tier }) => (
                                        <span
                                          key={item.id}
                                          className="text-[10px] px-1.5 py-0.2 rounded-[2px] bg-[#0d0b08] border border-[#544634] flex items-center gap-1"
                                        >
                                          <strong className="font-mono text-[#ffd100]">{tier}</strong>
                                          <span className={`truncate max-w-[130px] ${QUALITY_STYLES[item.quality].text}`}>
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

                        {/* Центр: П'єдестал персонажа + коректні per-slot ліміти */}
                        <div
                          className={`lg:col-span-4 p-4 flex flex-col justify-between items-center text-center gap-3 ${
                            isClassic
                              ? 'rounded-[3px] bg-[radial-gradient(circle_at_center,#282236_0%,#131019_65%,#0a080c_100%)] border-2 border-[#6e5c44] shadow-[inset_0_0_24px_rgba(0,0,0,0.92)]'
                              : 'rounded-md bg-gradient-to-b from-[#171e30] to-[#0c1019] border border-[#323e5c]'
                          }`}
                        >
                          <div className="space-y-2 pt-3">
                            <div className="w-24 h-24 mx-auto rounded-full bg-[radial-gradient(circle_at_35%_30%,#2a5378_0%,#0f1e2e_75%)] border-[3px] border-[#b89758] shadow-[0_0_20px_rgba(63,199,235,0.2)] flex items-center justify-center">
                              <Crown className="w-11 h-11 text-[#ffd100] drop-shadow-[0_2px_4px_#000]" />
                            </div>
                            <div>
                              <div className="text-base font-bold text-[#3FC7EB] [text-shadow:0_1px_2px_#000]">
                                Savant Moltenmind
                              </div>
                              <div className="text-xs text-[#cbb998]">Level 60 • Mage</div>
                            </div>
                          </div>

                          {/* Коректне зведення лімітів на слот (виправлено за AgentNotes) */}
                          <div className="w-full space-y-1.5 text-xs">
                            {[
                              { tier: 'P1', rule: '1 / slot • Ring/Trinket: 2' },
                              { tier: 'P2', rule: '2 / slot • Ring/Trinket: 2' },
                              { tier: 'P3', rule: '3 / slot • Ring/Trinket: 2' }
                            ].map(({ tier, rule }) => {
                              const totalInTier = Object.values(myWishlist).filter(t => t === tier).length;
                              return (
                                <div
                                  key={tier}
                                  className={`px-2.5 py-1.5 flex items-center justify-between font-mono ${cls.subRow}`}
                                >
                                  <span className="font-bold text-[#ffd100]">{tier}</span>
                                  <span className="text-[10px] text-[#cbb998]">{rule}</span>
                                  <span className="font-bold text-white">{totalInTier}</span>
                                </div>
                              );
                            })}
                          </div>
                        </div>

                        {/* Праві 6 слотів */}
                        <div className="lg:col-span-4 space-y-1.5">
                          {PAPERDOLL_RIGHT_SLOTS.map(s => {
                            const eq = SAVANT_EQUIPPED[s.key];
                            const isMulti = MULTI_CAPACITY_SLOTS.includes(s.key);
                            const eqQuality = Array.isArray(eq) ? eq[0]?.quality : eq?.quality;
                            const qStyle = QUALITY_STYLES[eqQuality || 'COMMON'];
                            const wishList = Object.entries(myWishlist)
                              .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                              .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));

                            return (
                              <div key={s.key} className={`p-2 flex items-start gap-2.5 ${cls.subRow}`}>
                                <div className="min-w-0 flex-1 space-y-1 text-right">
                                  <div className="flex items-center justify-between gap-1 text-[11px]">
                                    <span className="text-[10px] font-mono text-[#9e8e74] truncate">
                                      {Array.isArray(eq)
                                        ? eq.map(e => `${e.slotNum}:${e.ilvl}`).join(' / ')
                                        : eq
                                        ? `${eq.name} (${eq.ilvl})`
                                        : 'Empty'}
                                    </span>
                                    <span className={cls.headingGold}>
                                      {s.label} {isMulti ? '(2/2)' : ''}
                                    </span>
                                  </div>
                                  <div className="flex flex-wrap justify-end gap-1">
                                    {wishList.length === 0 ? (
                                      <span className="text-[10px] text-[#665b4a]">—</span>
                                    ) : (
                                      wishList.map(({ item, tier }) => (
                                        <span
                                          key={item.id}
                                          className="text-[10px] px-1.5 py-0.2 rounded-[2px] bg-[#0d0b08] border border-[#544634] flex items-center gap-1"
                                        >
                                          <strong className="font-mono text-[#ffd100]">{tier}</strong>
                                          <span className={`truncate max-w-[130px] ${QUALITY_STYLES[item.quality].text}`}>
                                            {item.name}
                                          </span>
                                        </span>
                                      ))
                                    )}
                                  </div>
                                </div>
                                <div
                                  className={`w-9 h-9 rounded-[2px] bg-[#090705] border-2 ${qStyle.border} ${qStyle.glow} flex items-center justify-center text-base shrink-0`}
                                >
                                  {s.glyph}
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      {/* Нижні 2 слоти зброї */}
                      <div className="grid grid-cols-1 md:grid-cols-2 gap-3 pt-2 border-t border-[#3a3024]">
                        {PAPERDOLL_WEAPON_SLOTS.map(s => {
                          const eq = SAVANT_EQUIPPED[s.key];
                          const qStyle = eq ? QUALITY_STYLES[eq.quality] : QUALITY_STYLES.COMMON;
                          const wishList = Object.entries(myWishlist)
                            .filter(([id]) => ALL_ITEMS_MAP[id]?.slot === s.key)
                            .map(([id, tier]) => ({ item: ALL_ITEMS_MAP[id], tier }));
                          return (
                            <div key={s.key} className={`p-2 flex items-center gap-2.5 ${cls.subRow}`}>
                              <div className={`w-9 h-9 rounded-[2px] bg-[#090705] border-2 ${qStyle.border} flex items-center justify-center shrink-0`}>
                                {s.glyph}
                              </div>
                              <div className="min-w-0 flex-1 space-y-1">
                                <div className="flex items-center justify-between text-xs">
                                  <span className={cls.headingGold}>{s.label}</span>
                                  <span className="text-[11px] font-mono text-[#9e8e74]">
                                    {eq ? `${eq.name} (${eq.ilvl})` : 'Empty'}
                                  </span>
                                </div>
                                <div className="flex flex-wrap gap-1">
                                  {wishList.length === 0 ? (
                                    <span className="text-[10px] text-[#665b4a]">—</span>
                                  ) : (
                                    wishList.map(({ item, tier }) => (
                                      <span key={item.id} className="text-[10px] px-1.5 py-0.2 rounded-[2px] bg-[#0d0b08] border border-[#544634] flex items-center gap-1">
                                        <strong className="font-mono text-[#ffd100]">{tier}</strong>
                                        <span className={QUALITY_STYLES[item.quality].text}>{item.name}</span>
                                      </span>
                                    ))
                                  )}
                                </div>
                              </div>
                            </div>
                          );
                        })}
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* ==================== ВКЛАДКА 2: РОСТЕРИ & СКЛАД ==================== */}
              {activeNav === 'rosters' && (
                <div className="space-y-3">
                  {/* Картки ростерів (Свої статіки підсвічені темно-синім!) */}
                  <div className="flex flex-wrap items-center gap-2">
                    {rosterGroups.map(r => {
                      const active = r.id === activeRoster.id;
                      const isMyStatic = r.coreIds.includes('p1') || r.benchIds.includes('p1');
                      const isFav = favoriteRosterIds.includes(r.id);

                      return (
                        <button
                          key={r.id}
                          onClick={() => setActiveRosterId(r.id)}
                          className={`px-3 py-2 text-left cursor-pointer transition border-2 ${
                            isClassic ? 'rounded-[3px]' : 'rounded-md'
                          } ${
                            isMyStatic
                              ? isClassic
                                ? 'bg-[#142642] text-[#e8f1ff]'
                                : 'bg-[#13223b] text-sky-100'
                              : isClassic
                              ? 'bg-[#1b1611] text-[#d6c7ac]'
                              : 'bg-[#121621] text-slate-300'
                          } ${
                            active
                              ? 'border-[#ffd100] shadow-[0_0_0_1px_rgba(255,209,0,0.35)]'
                              : isMyStatic
                              ? 'border-[#3f73aa] hover:border-[#6da4de]'
                              : 'border-[#4a3e2e] hover:border-[#786548]'
                          }`}
                        >
                          <div className="flex items-center gap-1.5">
                            {isFav && <Heart className="w-3 h-3 text-rose-400 fill-rose-400 shrink-0" />}
                            <span className={`text-xs font-bold ${active ? 'text-[#ffd100]' : ''}`}>{r.name}</span>
                            <span className="text-[10px] font-mono px-1 rounded-[2px] bg-black/40 text-[#ffd100] border border-[#6e5c44]">
                              {r.sizeCategory}
                            </span>
                          </div>
                          <div className="text-[10px] opacity-80 mt-0.5">
                            У складі: {r.coreIds.length + r.benchIds.length}
                          </div>
                        </button>
                      );
                    })}
                  </div>

                  <div className="grid grid-cols-1 xl:grid-cols-12 gap-3 items-start">
                    {/* Ліва панель: Активний ростер */}
                    <div className={`xl:col-span-7 p-3.5 space-y-3 ${cls.insetPane}`}>
                      <div className="flex flex-wrap items-start justify-between gap-2 pb-2.5 border-b border-[#3a3024]">
                        <div>
                          <div className="flex items-center gap-2">
                            <h2 className={`text-sm ${cls.headingGold}`}>{activeRoster.name}</h2>
                            <button
                              onClick={() =>
                                setFavoriteRosterIds(prev =>
                                  prev.includes(activeRoster.id)
                                    ? prev.filter(id => id !== activeRoster.id)
                                    : [...prev, activeRoster.id]
                                )
                              }
                              className="cursor-pointer"
                            >
                              <Heart
                                className={`w-4 h-4 ${
                                  favoriteRosterIds.includes(activeRoster.id)
                                    ? 'text-rose-400 fill-rose-400'
                                    : 'text-[#8c7e68]'
                                }`}
                              />
                            </button>
                          </div>
                          <div className="text-xs text-[#cbb998]">
                            РЛ: <strong className="text-white">{activeRoster.owner}</strong> • {activeRoster.description}
                          </div>
                        </div>

                        <button
                          onClick={() => showToast('Модалка створення події (EVENT_CREATE)', 'gold')}
                          className={`px-3 py-1.5 rounded-[2px] text-xs font-bold flex items-center gap-1.5 cursor-pointer ${cls.crimsonBtn}`}
                        >
                          <CalendarIcon className="w-3.5 h-3.5" />
                          <span>Створити подію</span>
                        </button>
                      </div>

                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                        {['TANK', 'HEAL', 'MDD', 'RDD'].map(roleKey => {
                          const players = activeRoster.coreIds
                            .map(getPlayerById)
                            .filter(p => p && p.mainRole === roleKey);
                          return (
                            <div key={roleKey} className={`p-2 space-y-1.5 ${cls.subRow}`}>
                              <div className="flex justify-between text-[11px] font-bold">
                                <span className={ROLE_META[roleKey].color}>{roleKey}</span>
                                <span className="font-mono text-[#9e8e74]">{players.length}</span>
                              </div>
                              {players.length === 0 ? (
                                <div className="text-[11px] text-[#665b4a] italic">Порожньо</div>
                              ) : (
                                players.map(p => (
                                  <div
                                    key={p.id}
                                    className="px-2 py-1 rounded-[2px] bg-[#0f0c09] border border-[#3a3024] flex items-center justify-between gap-1"
                                  >
                                    <div className="flex items-center gap-1.5 min-w-0">
                                      <span className={`text-xs font-bold truncate ${CLASS_COLORS[p.class]?.text}`}>
                                        {p.name}
                                      </span>
                                      <span
                                        className={`text-[9px] font-mono px-1 rounded-[2px] border ${
                                          isClassic ? ROLE_META[p.mainRole].classicBg : ROLE_META[p.mainRole].modernBg
                                        }`}
                                      >
                                        {p.mainRole}
                                      </span>
                                      {p.offRole && <span className={cls.offRoleChip}>{p.offRole}</span>}
                                    </div>
                                    <div className="flex items-center gap-1 shrink-0">
                                      <button
                                        onClick={() => handleAddToRoster(p.id, 'BENCH')}
                                        className="w-5 h-5 rounded-[2px] bg-[#521010] hover:bg-[#701616] border border-red-400/50 text-red-200 flex items-center justify-center cursor-pointer"
                                        title="У заміну"
                                      >
                                        <Minus className="w-3 h-3" />
                                      </button>
                                      <button
                                        onClick={() => handleRemoveFromRoster(p.id)}
                                        className="text-[#8c7e68] hover:text-red-400 cursor-pointer"
                                      >
                                        <X className="w-3 h-3" />
                                      </button>
                                    </div>
                                  </div>
                                ))
                              )}
                            </div>
                          );
                        })}
                      </div>

                      <div className="pt-2 border-t border-[#3a3024] space-y-1.5">
                        <div className="text-xs font-bold text-[#7cc4ff]">
                          Не записані / Заміна ({activeRoster.benchIds.length})
                        </div>
                        <div className="flex flex-wrap gap-1.5">
                          {activeRoster.benchIds.map(id => {
                            const p = getPlayerById(id);
                            if (!p) return null;
                            return (
                              <div key={p.id} className={`px-2 py-1 flex items-center gap-1.5 text-xs ${cls.subRow}`}>
                                <span className={`font-bold ${CLASS_COLORS[p.class]?.text}`}>{p.name}</span>
                                <span
                                  className={`text-[9px] font-mono px-1 rounded-[2px] border ${
                                    isClassic ? ROLE_META[p.mainRole].classicBg : ROLE_META[p.mainRole].modernBg
                                  }`}
                                >
                                  {p.mainRole}
                                </span>
                                {p.offRole && <span className={cls.offRoleChip}>{p.offRole}</span>}
                                <button
                                  onClick={() => handleAddToRoster(p.id, 'CORE')}
                                  className="w-5 h-5 rounded-[2px] bg-[#b58922] hover:brightness-110 text-black border border-[#fff0b3] flex items-center justify-center cursor-pointer"
                                  title="В основу"
                                >
                                  <Plus className="w-3 h-3" />
                                </button>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    </div>

                    {/* Права панель: Загальний склад гільдії */}
                    <div className={`xl:col-span-5 p-3 space-y-2.5 ${cls.insetPane}`}>
                      <div className={`text-xs uppercase ${cls.headingGold}`}>
                        Загальний склад гільдії ({filteredGuildMembers.length})
                      </div>

                      <div className="relative">
                        <Search className="w-3.5 h-3.5 text-[#9a8b72] absolute left-2.5 top-2" />
                        <input
                          type="text"
                          value={guildSearch}
                          onChange={e => setGuildSearch(e.target.value)}
                          placeholder="Пошук за ніком або спеком..."
                          className={`w-full pl-8 pr-3 py-1 text-xs ${cls.input}`}
                        />
                      </div>

                      <div className="grid grid-cols-5 gap-1">
                        {['ALL', 'TANK', 'RDD', 'MDD', 'HEAL'].map(r => (
                          <button
                            key={r}
                            onClick={() => setGuildRoleFilter(r)}
                            className={`py-1 rounded-[2px] text-[11px] font-mono font-bold border cursor-pointer ${
                              guildRoleFilter === r ? cls.crimsonBtn : cls.secondaryBtn
                            }`}
                          >
                            {r === 'ALL' ? 'Всі' : r}
                          </button>
                        ))}
                      </div>

                      <div className="space-y-1.5 max-h-[380px] overflow-y-auto pr-1">
                        {filteredGuildMembers.map(m => (
                          <div key={m.id} className={`p-2 space-y-1 ${cls.subRow}`}>
                            <div className="flex items-center justify-between gap-1.5">
                              <div className="flex items-center gap-1.5 min-w-0">
                                <span className={`w-1.5 h-1.5 rounded-full ${m.online ? 'bg-[#1eff00]' : 'bg-[#665b4a]'}`} />
                                <span className={`text-xs font-bold truncate ${CLASS_COLORS[m.class]?.text}`}>{m.name}</span>
                                <span
                                  className={`text-[9px] font-mono px-1 rounded-[2px] border ${
                                    isClassic ? ROLE_META[m.mainRole].classicBg : ROLE_META[m.mainRole].modernBg
                                  }`}
                                >
                                  {m.mainRole}
                                </span>
                                {m.offRole && <span className={cls.offRoleChip}>{m.offRole}</span>}
                              </div>
                              <div className="flex gap-1 shrink-0">
                                {!activeRoster.coreIds.includes(m.id) && (
                                  <button
                                    onClick={() => handleAddToRoster(m.id, 'CORE')}
                                    className={`px-1.5 py-0.5 rounded-[2px] text-[10px] cursor-pointer ${cls.secondaryBtn}`}
                                  >
                                    + Осн.
                                  </button>
                                )}
                                {!activeRoster.benchIds.includes(m.id) && (
                                  <button
                                    onClick={() => handleAddToRoster(m.id, 'BENCH')}
                                    className={`px-1.5 py-0.5 rounded-[2px] text-[10px] cursor-pointer ${cls.secondaryBtn}`}
                                  >
                                    + Зам.
                                  </button>
                                )}
                              </div>
                            </div>
                            <div className="text-[10px] text-[#9e8e74]">
                              {CLASS_COLORS[m.class]?.label} • {m.spec}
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
                <div className="space-y-3">
                  <div className={`p-2.5 flex items-center justify-between ${cls.insetPane}`}>
                    <div className="flex items-center gap-2">
                      <button
                        onClick={() => setCalMonth(p => ({ year: p.year, month: (p.month + 11) % 12 }))}
                        className={`p-1 rounded-[2px] cursor-pointer ${cls.secondaryBtn}`}
                      >
                        <ChevronLeft className="w-4 h-4" />
                      </button>
                      <span className={`text-sm min-w-[140px] text-center ${cls.headingGold}`}>
                        {UA_MONTHS[calMonth.month]} {calMonth.year}
                      </span>
                      <button
                        onClick={() => setCalMonth(p => ({ year: p.year, month: (p.month + 1) % 12 }))}
                        className={`p-1 rounded-[2px] cursor-pointer ${cls.secondaryBtn}`}
                      >
                        <ChevronRight className="w-4 h-4" />
                      </button>
                    </div>
                    <div className="flex gap-1.5 text-[10px] font-mono">
                      <span className="px-2 py-0.5 rounded-[2px] bg-[#102b1b] border border-[#2e7d4b] text-[#66f29b]">10-ка</span>
                      <span className="px-2 py-0.5 rounded-[2px] bg-[#12263a] border border-[#3d6f9e] text-[#7cc4ff]">20-ка</span>
                      <span className="px-2 py-0.5 rounded-[2px] bg-[#33220d] border border-[#9a6b28] text-[#ffd27a]">40-ка</span>
                    </div>
                  </div>

                  <div className="grid grid-cols-1 xl:grid-cols-12 gap-3 items-start">
                    <div className={`xl:col-span-8 overflow-hidden ${cls.insetPane}`}>
                      <div className="grid grid-cols-7 bg-[#241d15] border-b border-[#4a3e2e]">
                        {UA_WEEKDAYS.map(wd => (
                          <div key={wd} className="py-1.5 text-center text-[11px] font-bold text-[#ffd100]">
                            {wd}
                          </div>
                        ))}
                      </div>
                      <div className="grid grid-cols-7">
                        {calendarGridDays.map((cell, idx) => {
                          if (!cell) {
                            return <div key={`e-${idx}`} className="h-24 bg-[#0d0a08] border-b border-r border-[#2b231b]" />;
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
                              className={`h-24 p-1 border-b border-r border-[#332a20] flex flex-col justify-between cursor-pointer transition ${
                                isSelected
                                  ? 'bg-[#2a2114] ring-2 ring-inset ring-[#ffd100]'
                                  : isToday
                                  ? 'bg-[#1c2330]'
                                  : 'bg-[#14100c] hover:bg-[#1e1812]'
                              }`}
                            >
                              <div className="flex justify-between items-center">
                                <span
                                  className={`text-xs font-mono font-bold px-1 rounded-[2px] ${
                                    isToday ? 'bg-[#ffd100] text-black' : 'text-[#e8d8bc]'
                                  }`}
                                >
                                  {cell.day}
                                </span>
                                {dayEvs.length > 0 && <span className="text-[10px] font-mono text-[#9e8e74]">{dayEvs.length}</span>}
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
                                    className={`px-1 py-0.5 rounded-[2px] text-[10px] truncate border ${
                                      ev.size === '40'
                                        ? 'bg-[#33220d] border-[#9a6b28] text-[#ffd27a]'
                                        : ev.size === '20'
                                        ? 'bg-[#12263a] border-[#3d6f9e] text-[#7cc4ff]'
                                        : 'bg-[#102b1b] border-[#2e7d4b] text-[#66f29b]'
                                    }`}
                                  >
                                    {ev.title}
                                  </div>
                                ))}
                                {dayEvs.length > 2 && (
                                  <div className="text-[10px] font-mono font-bold text-[#ffd100]">+{dayEvs.length - 2} ще</div>
                                )}
                              </div>
                            </div>
                          );
                        })}
                      </div>
                    </div>

                    <div className={`xl:col-span-4 p-3 space-y-2.5 max-h-[560px] overflow-y-auto ${cls.insetPane}`}>
                      <div className={`text-xs border-b border-[#3a3024] pb-1.5 ${cls.headingGold}`}>
                        Події дня • {selectedCalDateISO}
                      </div>
                      {selectedDayEvents.length === 0 ? (
                        <div className="py-8 text-center text-xs text-[#7c6e58]">Подій немає</div>
                      ) : (
                        selectedDayEvents.map(ev => {
                          const myS = ev.signups.find(s => s.playerId === 'p1');
                          return (
                            <div
                              key={ev.id}
                              className={`p-2.5 space-y-2 ${cls.subRow} ${
                                selectedCalEventId === ev.id ? 'border-[#ffd100]' : ''
                              }`}
                            >
                              <div>
                                <div className={`text-xs ${cls.headingGold}`}>{ev.title}</div>
                                <div className="text-[11px] text-[#a3947a]">
                                  {ev.time} • РЛ: <strong className="text-white">{ev.rl}</strong>
                                </div>
                              </div>
                              <div className="flex gap-1.5">
                                {myS ? (
                                  <>
                                    <button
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
                                      className={`flex-1 py-1 rounded-[2px] text-[11px] font-bold cursor-pointer ${
                                        myS.status === 'Підтвердив' ? cls.crimsonBtn : cls.secondaryBtn
                                      }`}
                                    >
                                      Підтвердити
                                    </button>
                                    <button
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
                                      className={`flex-1 py-1 rounded-[2px] text-[11px] font-bold cursor-pointer ${cls.secondaryBtn}`}
                                    >
                                      Відмовитись
                                    </button>
                                  </>
                                ) : (
                                  <button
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
                                    className={`w-full py-1 rounded-[2px] text-[11px] font-bold cursor-pointer ${cls.crimsonBtn}`}
                                  >
                                    Записатись на подію
                                  </button>
                                )}
                              </div>
                              <div className="space-y-1">
                                {ev.signups.map(s => (
                                  <div
                                    key={s.playerId}
                                    className="px-2 py-1 rounded-[2px] bg-[#0e0b08] border border-[#332a20] flex justify-between text-[11px]"
                                  >
                                    <span className={`font-bold ${CLASS_COLORS[s.class]?.text}`}>{s.name}</span>
                                    <span className={s.status === 'Підтвердив' ? 'text-[#1eff00]' : 'text-[#ffd100]'}>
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
                <div className="space-y-3">
                  <div className="flex flex-wrap items-center justify-between gap-2 pb-2 border-b border-[#3a3024]">
                    <div className="flex gap-1">
                      <button
                        onClick={() => setProfViewMode('players')}
                        className={`px-3 py-1.5 rounded-[2px] text-xs font-bold cursor-pointer ${
                          profViewMode === 'players' ? cls.crimsonBtn : cls.secondaryBtn
                        }`}
                      >
                        По гравцях
                      </button>
                      <button
                        onClick={() => setProfViewMode('professions')}
                        className={`px-3 py-1.5 rounded-[2px] text-xs font-bold cursor-pointer ${
                          profViewMode === 'professions' ? cls.crimsonBtn : cls.secondaryBtn
                        }`}
                      >
                        По професіях
                      </button>
                    </div>

                    <button
                      onClick={() => setSyncProfModalOpen(true)}
                      className={`px-3 py-1.5 rounded-[2px] text-xs font-bold flex items-center gap-1.5 cursor-pointer ${cls.crimsonBtn}`}
                    >
                      <RefreshCw className="w-3.5 h-3.5" />
                      <span>Sync професій</span>
                    </button>
                  </div>

                  {profViewMode === 'players' ? (
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-3 items-start">
                      <div className={`lg:col-span-5 p-3 space-y-2 ${cls.insetPane}`}>
                        <input
                          type="text"
                          value={profPlayerSearch}
                          onChange={e => setProfPlayerSearch(e.target.value)}
                          placeholder="Пошук гравця..."
                          className={`w-full px-2.5 py-1 text-xs ${cls.input}`}
                        />
                        <div className="space-y-1.5 max-h-[430px] overflow-y-auto pr-1">
                          {sortedProfPlayers.map(m => {
                            const plist = sharedProfsByPlayer[m.id] || [];
                            const isFav = favoriteProfPlayerIds.includes(m.id);
                            return (
                              <div
                                key={m.id}
                                onClick={() => setSelectedProfPlayerId(m.id)}
                                className={`p-2 flex items-center justify-between gap-2 cursor-pointer ${cls.subRow} ${
                                  selectedProfPlayer?.id === m.id ? 'border-[#ffd100]' : ''
                                } ${plist.length === 0 ? 'opacity-60' : ''}`}
                              >
                                <div className="min-w-0">
                                  <div className="flex items-center gap-1.5">
                                    <span className={`w-1.5 h-1.5 rounded-full ${m.online ? 'bg-[#1eff00]' : 'bg-[#665b4a]'}`} />
                                    <span className={`text-xs font-bold truncate ${CLASS_COLORS[m.class]?.text}`}>{m.name}</span>
                                  </div>
                                  <div className="text-[10px] text-[#9e8e74]">
                                    {plist.length > 0
                                      ? plist.map(p => `${p.profId} (${p.skill})`).join(', ')
                                      : 'Не зашарено'}
                                  </div>
                                </div>
                                <div className="flex items-center gap-1">
                                  <button
                                    onClick={e => {
                                      e.stopPropagation();
                                      handleWhisperPlayer(m);
                                    }}
                                    className="p-1 text-[#ff80ff] hover:brightness-125 cursor-pointer"
                                    title="Шепіт"
                                  >
                                    <MessageSquare className="w-3.5 h-3.5" />
                                  </button>
                                  <button
                                    onClick={e => {
                                      e.stopPropagation();
                                      setFavoriteProfPlayerIds(prev =>
                                        prev.includes(m.id) ? prev.filter(id => id !== m.id) : [...prev, m.id]
                                      );
                                    }}
                                    className="p-1 cursor-pointer"
                                  >
                                    <Heart className={`w-3.5 h-3.5 ${isFav ? 'text-rose-400 fill-rose-400' : 'text-[#8c7e68]'}`} />
                                  </button>
                                </div>
                              </div>
                            );
                          })}
                        </div>
                      </div>

                      <div className={`lg:col-span-7 p-3.5 space-y-2.5 ${cls.insetPane}`}>
                        <div className="flex items-center justify-between border-b border-[#3a3024] pb-2">
                          <span className={`text-sm font-bold ${CLASS_COLORS[selectedProfPlayer?.class]?.text}`}>
                            {selectedProfPlayer?.name}
                          </span>
                          <button
                            onClick={() => handleWhisperPlayer(selectedProfPlayer)}
                            className={`px-2.5 py-1 rounded-[2px] text-xs text-[#ff80ff] flex items-center gap-1 cursor-pointer ${cls.secondaryBtn}`}
                          >
                            <MessageSquare className="w-3.5 h-3.5" />
                            <span>Шепіт</span>
                          </button>
                        </div>
                        <input
                          type="text"
                          value={playerRecipeSearch}
                          onChange={e => setPlayerRecipeSearch(e.target.value)}
                          placeholder="Search recipes..."
                          className={`w-full px-2.5 py-1 text-xs ${cls.input}`}
                        />
                        {(sharedProfsByPlayer[selectedProfPlayer?.id] || []).length === 0 ? (
                          <div className="py-10 text-center text-xs text-[#7c6e58]">Професії не зашарено</div>
                        ) : (
                          (sharedProfsByPlayer[selectedProfPlayer?.id] || []).map(sp => (
                            <div key={sp.profId} className={`p-2.5 space-y-1.5 ${cls.subRow}`}>
                              <div className={`text-xs uppercase ${cls.headingGold}`}>
                                {sp.profId} ({sp.skill})
                              </div>
                              <div className="grid grid-cols-1 sm:grid-cols-2 gap-1">
                                {sp.recipes
                                  .filter(r => r.toLowerCase().includes(playerRecipeSearch.trim().toLowerCase()))
                                  .map(r => (
                                    <div key={r} className="px-2 py-1 rounded-[2px] bg-[#0e0b08] border border-[#332a20] text-xs">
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
                    <div className="grid grid-cols-1 lg:grid-cols-12 gap-3 items-start">
                      <div className={`lg:col-span-3 p-2 space-y-1 ${cls.insetPane}`}>
                        {ALL_PROFESSIONS_META.map(pm => (
                          <button
                            key={pm.id}
                            onClick={() => setSelectedProfCategoryId(pm.id)}
                            className={`w-full px-2.5 py-1.5 rounded-[2px] text-left text-xs font-bold flex justify-between cursor-pointer ${
                              selectedProfCategoryId === pm.id ? cls.crimsonBtn : cls.secondaryBtn
                            }`}
                          >
                            <span>{pm.name}</span>
                            <span className="font-mono">{Object.keys(recipesByProfession[pm.id] || {}).length}</span>
                          </button>
                        ))}
                      </div>
                      <div className={`lg:col-span-5 p-3 space-y-2 ${cls.insetPane}`}>
                        <input
                          type="text"
                          value={profCraftSearch}
                          onChange={e => setProfCraftSearch(e.target.value)}
                          placeholder="Search craft..."
                          className={`w-full px-2.5 py-1 text-xs ${cls.input}`}
                        />
                        <div className="space-y-1">
                          {activeCategoryRecipes.map(r => (
                            <button
                              key={r}
                              onClick={() => setSelectedCraftName(r)}
                              className={`w-full px-2.5 py-1.5 text-left text-xs cursor-pointer flex justify-between ${cls.subRow} ${
                                activeRecipeName === r ? 'border-[#ffd100] text-[#ffd100] font-bold' : ''
                              }`}
                            >
                              <span className="truncate">{r}</span>
                              <span className="font-mono text-[#1eff00]">
                                {(recipesByProfession[selectedProfCategoryId]?.[r] || []).length}
                              </span>
                            </button>
                          ))}
                        </div>
                      </div>
                      <div className={`lg:col-span-4 p-3 space-y-2 ${cls.insetPane}`}>
                        <div className={`text-xs ${cls.headingGold}`}>{activeRecipeName || 'Оберіть крафт'}</div>
                        <div className="space-y-1.5">
                          {activeRecipeCrafters.map(c => (
                            <div key={c.id} className={`p-2 flex items-center justify-between ${cls.subRow}`}>
                              <div>
                                <div className={`text-xs font-bold ${CLASS_COLORS[c.class]?.text}`}>{c.name}</div>
                                <div className="text-[10px] text-[#9e8e74]">
                                  {c.online ? 'Онлайн' : 'Офлайн'} • {c.skill}
                                </div>
                              </div>
                              <button
                                onClick={() => handleWhisperPlayer(c)}
                                className="p-1.5 rounded-[2px] bg-[#24162b] border border-[#ff80ff]/50 text-[#ff80ff] cursor-pointer"
                              >
                                <MessageSquare className="w-3.5 h-3.5" />
                              </button>
                            </div>
                          ))}
                        </div>
                      </div>
                    </div>
                  )}
                </div>
              )}

              {/* ==================== ВКЛАДКА 5: БАНК (Справжній Blizzard GuildBankFrame) ==================== */}
              {activeNav === 'bank' && (
                <div className="space-y-3">
                  {/* Верхня смуга банку */}
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <div className="flex items-center gap-2">
                      <span className={`text-sm ${cls.headingGold}`}>Guild Vault — {activeBankTab.name}</span>
                      <span className="text-[11px] font-mono text-[#9e8e74]">{activeBankTab.items.length}/98</span>
                    </div>

                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-[11px] text-[#cbb998]">
                        Оновлено: <strong className="text-white">{guildBank.lastSyncedBy}</strong> ({guildBank.lastSyncedAt})
                      </span>
                      <button
                        onClick={() => {
                          if (bankCooldown > 0) return;
                          setBankCooldown(12);
                          showToast('Немає гравців онлайн з актуальними даними', 'amber');
                        }}
                        disabled={bankCooldown > 0}
                        className={`px-3 py-1 rounded-[2px] text-xs font-bold flex items-center gap-1.5 ${
                          bankCooldown > 0
                            ? 'bg-[#1a1612] text-[#6e6456] border border-[#3a3126] cursor-not-allowed'
                            : `${cls.crimsonBtn} cursor-pointer`
                        }`}
                      >
                        <RefreshCw className="w-3.5 h-3.5" />
                        <span>{bankCooldown > 0 ? `Запросити дані (${bankCooldown}s)` : 'Запросити дані'}</span>
                      </button>
                    </div>
                  </div>

                  {/* Сховище + вертикальні праві вкладки-ярлики (як у справжньому GuildBankFrame!) */}
                  <div className="flex items-start gap-0">
                    <div className={`flex-1 p-3 space-y-2.5 ${cls.insetPane}`}>
                      {/* Пошук + Нативний MoneyFrameTemplate із монетами */}
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div className="relative w-60">
                          <Search className="w-3.5 h-3.5 text-[#9a8b72] absolute left-2.5 top-2" />
                          <input
                            type="text"
                            value={bankSearch}
                            onChange={e => setBankSearch(e.target.value)}
                            placeholder="Search item..."
                            className={`w-full pl-8 pr-3 py-1 text-xs ${cls.input}`}
                          />
                        </div>

                        {/* Blizzard MoneyFrameTemplate */}
                        <div className="px-2.5 py-1 rounded-[2px] bg-[#0a0806] border border-[#544634] flex items-center gap-2.5 text-xs font-mono">
                          <span className="flex items-center gap-1 text-white font-bold">
                            {guildBank.gold.g}
                            <span className="w-3 h-3 rounded-full bg-gradient-to-br from-[#ffe97d] to-[#b58214] border border-[#fff2b2] inline-block" />
                          </span>
                          <span className="flex items-center gap-1 text-white">
                            {guildBank.gold.s}
                            <span className="w-3 h-3 rounded-full bg-gradient-to-br from-[#e2e8f0] to-[#7c8794] border border-white/80 inline-block" />
                          </span>
                          <span className="flex items-center gap-1 text-white">
                            {guildBank.gold.c}
                            <span className="w-3 h-3 rounded-full bg-gradient-to-br from-[#e09963] to-[#87481c] border border-[#f5c095] inline-block" />
                          </span>
                        </div>
                      </div>

                      {/* 98 втиснутих квадратних слотів (14x7) */}
                      <div className="grid grid-cols-7 sm:grid-cols-10 lg:grid-cols-[repeat(14,minmax(0,1fr))] gap-1 p-2 rounded-[2px] bg-[#090705] border border-[#3a3024]">
                        {Array.from({ length: 98 }, (_, idx) => {
                          const it = activeBankSlotsMap[idx];
                          const q = bankSearch.trim().toLowerCase();
                          const match = it && q && it.name.toLowerCase().includes(q);
                          const dim = q && (!it || !match);
                          const qStyle = it ? QUALITY_STYLES[it.quality] || QUALITY_STYLES.COMMON : null;

                          return (
                            <button
                              key={idx}
                              onClick={() => setSelectedBankItem(it || null)}
                              onMouseEnter={() => it && setSelectedBankItem(it)}
                              className={`aspect-square rounded-[2px] relative flex items-center justify-center border-2 transition ${
                                it
                                  ? `bg-[#14100c] ${qStyle.border} ${qStyle.glow} hover:brightness-125 cursor-pointer`
                                  : 'bg-[#120e0b] border-[#2e261d] shadow-[inset_0_2px_4px_rgba(0,0,0,0.85)] cursor-default'
                              } ${match ? 'ring-2 ring-[#ffd100]' : ''} ${dim ? 'opacity-25' : ''}`}
                              title={it ? `${it.name} x${it.count}` : `Slot ${idx + 1}`}
                            >
                              {it && (
                                <>
                                  <span className="text-base leading-none">{it.glyph}</span>
                                  {it.count > 1 && (
                                    <span className="absolute bottom-0 right-0.5 text-[10px] font-mono font-bold text-white [text-shadow:0_1px_2px_#000,1px_0_1px_#000,-1px_0_1px_#000]">
                                      {it.count}
                                    </span>
                                  )}
                                </>
                              )}
                            </button>
                          );
                        })}
                      </div>

                      {/* Нижній Blizzard GameTooltip блок */}
                      <div className="px-3 py-2 rounded-[3px] bg-[#080a10]/95 border-2 border-[#5c6d8c] flex flex-wrap items-center justify-between gap-2 text-xs">
                        {selectedBankItem ? (
                          <>
                            <div className="flex items-center gap-2">
                              <span className="text-base">{selectedBankItem.glyph}</span>
                              <span className={`font-bold ${QUALITY_STYLES[selectedBankItem.quality]?.text}`}>
                                [{selectedBankItem.name}]
                              </span>
                              <span className="font-mono text-[#cbb998]">×{selectedBankItem.count}</span>
                            </div>
                            <span className="text-[#1eff00]">{selectedBankItem.info}</span>
                          </>
                        ) : (
                          <span className="text-[#7c6e58]">Наведіть на предмет у слоті</span>
                        )}
                      </div>
                    </div>

                    {/* ВЕРТИКАЛЬНІ ПРАВІ ВКЛАДКИ ГІЛЬДБАНКУ (фірмовий стиль Blizzard GuildBankFrame) */}
                    <div className="flex flex-col gap-1.5 pt-3 -ml-[2px]">
                      {guildBank.tabs.map(tab => {
                        const active = tab.id === activeBankTab.id;
                        const q = bankSearch.trim().toLowerCase();
                        const matchCount = q ? tab.items.filter(i => i.name.toLowerCase().includes(q)).length : 0;
                        return (
                          <button
                            key={tab.id}
                            onClick={() => {
                              setActiveBankTabId(tab.id);
                              setSelectedBankItem(tab.items[0] || null);
                            }}
                            title={tab.name}
                            className={`relative w-11 h-11 rounded-r-[4px] border-2 border-l-0 flex flex-col items-center justify-center cursor-pointer transition ${
                              active
                                ? 'bg-[#2a2115] border-[#ffd100] text-[#ffd100] z-10 shadow-md'
                                : 'bg-[#17120e] border-[#4d4030] text-[#a3947a] hover:text-white'
                            }`}
                          >
                            <span className="text-sm leading-none">{tab.glyph}</span>
                            <span className="text-[9px] font-mono font-bold mt-0.5">{tab.short}</span>
                            {matchCount > 0 && (
                              <span className="absolute -top-1 -right-1 px-1 rounded-full bg-[#1eff00] text-black font-mono text-[9px] font-bold">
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

            {/* ПРАВИЙ ДОК: ГІЛЬД-ЧАТ (Blizzard ChatFrame стиль) */}
            {chatOpen && (
              <aside
                className={`w-64 xl:w-72 flex flex-col shrink-0 ${
                  isClassic
                    ? 'bg-[#0b0907]/95 border-l-2 border-[#4d4030]'
                    : 'bg-[#0d111a] border-l border-[#21283b]'
                }`}
              >
                <div className="px-3 py-2 border-b border-[#3a3024] flex items-center justify-between text-xs font-bold text-[#40ff40]">
                  <span>Guild Chat</span>
                  <span className="text-[10px] font-mono text-[#9e8e74]">/g</span>
                </div>
                <div className="flex-1 overflow-y-auto p-2.5 space-y-1.5 text-xs">
                  {chatMessages.map(m => (
                    <div key={m.id} className="leading-snug break-words">
                      <span className="text-[10px] font-mono text-[#7c6e58] mr-1">[{m.time}]</span>
                      {m.whisperTo ? (
                        <>
                          <span className="font-bold text-[#ff80ff] mr-1">[To {m.whisperTo}]:</span>
                          <span className="text-[#ffb3ff]">{m.text}</span>
                        </>
                      ) : (
                        <>
                          <span className={`font-bold mr-1 ${CLASS_COLORS[m.class]?.text}`}>[{m.author}]:</span>
                          {m.fwlLink ? (
                            <button
                              onClick={() => setInspectedFwl(m.fwlLink)}
                              className="text-[#ffd100] underline decoration-dotted cursor-pointer font-semibold"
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
                  <div className="px-2.5 py-1 bg-[#221429] border-t border-[#ff80ff]/40 flex justify-between text-[11px] text-[#ff80ff]">
                    <span className="truncate">/w {whisperTarget.name}</span>
                    <button onClick={() => setWhisperTarget(null)} className="cursor-pointer">
                      <X className="w-3.5 h-3.5" />
                    </button>
                  </div>
                )}
                <form onSubmit={handleSendChat} className="p-2 border-t border-[#3a3024] flex gap-1">
                  <input
                    ref={chatInputRef}
                    type="text"
                    value={chatInput}
                    onChange={e => setChatInput(e.target.value)}
                    placeholder={whisperTarget ? `/w ${whisperTarget.name}...` : '/g ...'}
                    className={`flex-1 px-2 py-1 text-xs ${cls.input}`}
                  />
                  <button type="submit" className={`px-2.5 py-1 rounded-[2px] text-xs font-bold cursor-pointer ${cls.crimsonBtn}`}>
                    OK
                  </button>
                </form>
              </aside>
            )}
          </div>
        </div>

        {/* ==================== НИЖНІ ФОЛДЕР-ВКЛАДКИ BLIZZARD (PanelTabButtonTemplate — ТІЛЬКИ В CLASSIC UI) ==================== */}
        {isClassic && (
          <nav className="flex flex-wrap items-start gap-1 pl-4 -mt-[3px] relative z-20">
            {NAV_TABS.map(tab => {
              const active = activeNav === tab.id;
              const Icon = tab.icon;
              return (
                <button
                  key={tab.id}
                  onClick={() => setActiveNav(tab.id)}
                  className={`px-4 py-2 rounded-b-[6px] border-2 border-t-0 text-xs font-bold flex items-center gap-1.5 cursor-pointer transition ${
                    active
                      ? 'bg-gradient-to-b from-[#241d15] to-[#1a1510] border-[#b89758] text-white -mt-[1px] pt-2.5 shadow-[0_4px_10px_rgba(0,0,0,0.8)] [text-shadow:0_1px_1px_#000]'
                      : 'bg-gradient-to-b from-[#17120e] to-[#0f0c09] border-[#544634] text-[#ffd100] hover:text-white hover:border-[#8c7654]'
                  }`}
                >
                  <Icon className="w-3.5 h-3.5" />
                  <span>{tab.label}</span>
                </button>
              );
            })}
          </nav>
        )}
      </div>

      {/* ==================== МОДАЛКА: НАЛАШТУВАННЯ (UI Theme + Auto Update) ==================== */}
      {settingsOpen && (
        <div className="fixed inset-0 bg-black/75 flex items-center justify-center p-4 z-50">
          <div
            className={`w-full max-w-sm p-4 space-y-3.5 shadow-2xl ${
              isClassic
                ? 'rounded-[5px] bg-[#1b1611] border-[3px] border-[#8c7654]'
                : 'rounded-md bg-[#121621] border border-[#d4af37]/60'
            }`}
          >
            <div className="flex items-center justify-between border-b border-[#3a3024] pb-2">
              <span className={`text-sm ${cls.headingGold}`}>Налаштування аддону</span>
              <button onClick={() => setSettingsOpen(false)} className="text-[#a3947a] hover:text-white cursor-pointer">
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="space-y-1.5 text-xs">
              <div className="text-[11px] uppercase text-[#a3947a]">Стиль інтерфейсу (локально)</div>
              <div className="grid grid-cols-2 gap-1.5">
                <button
                  onClick={() => setUiTheme('classic')}
                  className={`py-2 rounded-[2px] font-bold cursor-pointer ${isClassic ? cls.crimsonBtn : cls.secondaryBtn}`}
                >
                  Blizzard Classic
                </button>
                <button
                  onClick={() => setUiTheme('modern')}
                  className={`py-2 rounded-[2px] font-bold cursor-pointer ${!isClassic ? cls.crimsonBtn : cls.secondaryBtn}`}
                >
                  Modern UI
                </button>
              </div>
            </div>

            <button
              onClick={() => setAutoUpdate(v => !v)}
              className={`w-full p-2.5 flex items-center justify-between text-left cursor-pointer ${cls.subRow}`}
            >
              <div>
                <div className="text-xs font-bold text-white">Auto Update</div>
                <div className="text-[10px] text-[#9e8e74]">
                  {autoUpdate ? 'Авто-опитування увімкнено (кнопка Sync прихована)' : 'Вимкнено (кнопка Sync у шапці)'}
                </div>
              </div>
              <div
                className={`w-4 h-4 rounded-[2px] border flex items-center justify-center ${
                  autoUpdate ? 'bg-[#7d1717] border-[#ffd100] text-[#ffd100]' : 'bg-[#0b0907] border-[#5c4c37]'
                }`}
              >
                {autoUpdate && <Check className="w-3 h-3 stroke-[3]" />}
              </div>
            </button>

            {syncVisualState === 'queued' && (
              <div className="space-y-1 text-xs">
                <div className="text-[11px] uppercase text-[#a3947a]">Причина паузи (демо тултіпа)</div>
                <div className="grid grid-cols-3 gap-1">
                  {[
                    { id: 'instance', label: 'Інстанс' },
                    { id: 'combat', label: 'Бій' },
                    { id: 'both', label: 'Обидва' }
                  ].map(r => (
                    <button
                      key={r.id}
                      onClick={() => setQueueReason(r.id)}
                      className={`py-1 rounded-[2px] text-[11px] font-bold cursor-pointer ${
                        queueReason === r.id ? cls.crimsonBtn : cls.secondaryBtn
                      }`}
                    >
                      {r.label}
                    </button>
                  ))}
                </div>
              </div>
            )}

            <div className="flex justify-end pt-2 border-t border-[#3a3024]">
              <button onClick={() => setSettingsOpen(false)} className={`px-4 py-1.5 rounded-[2px] text-xs font-bold cursor-pointer ${cls.crimsonBtn}`}>
                Готово
              </button>
            </div>
          </div>
        </div>
      )}

      {/* ==================== МОДАЛКА: SYNC ПРОФЕСІЙ ==================== */}
      {syncProfModalOpen && (
        <div className="fixed inset-0 bg-black/75 flex items-center justify-center p-4 z-50">
          <div className={`w-full max-w-sm p-4 space-y-3 shadow-2xl ${isClassic ? 'rounded-[5px] bg-[#1b1611] border-[3px] border-[#8c7654]' : 'rounded-md bg-[#121621] border border-[#d4af37]/60'}`}>
            <div className="flex items-center justify-between border-b border-[#3a3024] pb-2">
              <span className={`text-sm ${cls.headingGold}`}>Sync професій</span>
              <button onClick={() => setSyncProfModalOpen(false)} className="text-[#a3947a] cursor-pointer">
                <X className="w-4 h-4" />
              </button>
            </div>
            <div className="space-y-1.5">
              {MY_CHARACTER_PROFESSIONS.map(p => {
                const checked = syncDraftSelection.includes(p.profId);
                return (
                  <button
                    key={p.profId}
                    onClick={() =>
                      setSyncDraftSelection(prev =>
                        prev.includes(p.profId) ? prev.filter(x => x !== p.profId) : [...prev, p.profId]
                      )
                    }
                    className={`w-full p-2.5 flex items-center justify-between text-left cursor-pointer ${cls.subRow} ${
                      checked ? 'border-[#ffd100]' : ''
                    }`}
                  >
                    <div className="flex items-center gap-2">
                      <div
                        className={`w-4 h-4 rounded-[2px] border flex items-center justify-center ${
                          checked ? 'bg-[#7d1717] border-[#ffd100] text-[#ffd100]' : 'bg-[#0b0907] border-[#5c4c37]'
                        }`}
                      >
                        {checked && <Check className="w-3 h-3 stroke-[3]" />}
                      </div>
                      <span className="text-xs font-bold text-white">
                        {p.name} ({p.skill})
                      </span>
                    </div>
                    <span className="text-[10px] text-[#a3947a]">{p.type === 'CRAFT' ? 'Крафт' : 'Збір'}</span>
                  </button>
                );
              })}
            </div>
            <div className="flex justify-end gap-2 pt-2 border-t border-[#3a3024]">
              <button onClick={() => setSyncProfModalOpen(false)} className={`px-3 py-1.5 rounded-[2px] text-xs cursor-pointer ${cls.secondaryBtn}`}>
                Скасувати
              </button>
              <button
                onClick={() => {
                  const nextEntries = MY_CHARACTER_PROFESSIONS.filter(p => syncDraftSelection.includes(p.profId)).map(p => ({
                    profId: p.profId,
                    skill: p.skill,
                    recipes: p.recipes
                  }));
                  setSharedProfsByPlayer(prev => ({ ...prev, p1: nextEntries }));
                  setSyncProfModalOpen(false);
                  showToast('Професії синхронізовано', 'green');
                }}
                className={`px-3.5 py-1.5 rounded-[2px] text-xs font-bold cursor-pointer ${cls.crimsonBtn}`}
              >
                Синхронізувати
              </button>
            </div>
          </div>
        </div>
      )}

      {/* ==================== МОДАЛКА: ІНСПЕКТ !FWL ==================== */}
      {inspectedFwl && (
        <div className="fixed inset-0 bg-black/75 flex items-center justify-center p-4 z-50">
          <div className="w-full max-w-sm rounded-[4px] bg-[#080a10] border-2 border-[#6a7a99] p-4 space-y-2.5 shadow-2xl">
            <div className="flex justify-between items-center border-b border-[#2e384d] pb-2 text-xs">
              <span className="font-bold text-[#ffd100]">!FWL — {inspectedFwl.player}</span>
              <button onClick={() => setInspectedFwl(null)} className="text-slate-400 cursor-pointer">
                <X className="w-4 h-4" />
              </button>
            </div>
            <div className="space-y-1 text-xs">
              {inspectedFwl.items.map(({ id, tier }) => {
                const it = ALL_ITEMS_MAP[id];
                return it ? (
                  <div key={id} className="flex justify-between">
                    <span className={QUALITY_STYLES[it.quality].text}>[{it.name}]</span>
                    <strong className="font-mono text-[#ffd100]">{tier}</strong>
                  </div>
                ) : null;
              })}
            </div>
          </div>
        </div>
      )}

      {/* TOAST */}
      {toast && (
        <div className="fixed bottom-4 left-1/2 -translate-x-1/2 px-4 py-2 rounded-[3px] bg-[#14100c]/95 border-2 border-[#b89758] text-[#ffd100] text-xs font-bold shadow-2xl z-50">
          {toast.message}
        </div>
      )}
    </div>
  );
}