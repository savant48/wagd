# RaidManagerForever

**Guild raids, loot, professions and everyday guild tools in one window for WoW Forever.**

Who is raiding, who needs which item, who got what, who can craft it and what is in the bank: all in one place instead of Discord, spreadsheets and chat.

Open it with `/rmf`, **Shift+J** or the minimap button. The interface is in English and Ukrainian.

Guild features work between members who have the addon. They share data with each other in game, without any website or sign-up.

![Home: the guild at a glance](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/home-en.png)

**Home** shows the guild at a glance: classes, roles, professions at 300 and boss progress of each roster.

## ⚠️ In combat and in instances: do things between fights
- **Almost nothing works in combat.** The game does not allow it. Loot cards do open, but your answer may reach the leader only after the fight. The quick panel, summons and water are hidden, and rosters cannot be changed.
- **Some things do not update inside an instance.** The game may block addon messages there. New calendar answers, rosters, wishlists, professions and bank data then arrive after you leave. Summons do not work inside an instance.
- **Saved changes are not lost.** They wait in a queue and are sent by themselves. **Paused** at the top of the window means the game is blocking messages right now.

## Rosters and calendar
- **Rosters:** core team and bench by role, raid days, raid leader and boss progress. Drag players with the mouse.
- **Side by side:** open all 10, 20 or 40-player rosters together and move people between them. You can see who is already in two.
- **Calendar:** create events, confirm or decline, see who has not answered.
- **Raid invites:** the leader starts invites, confirmed players join in one click.
- **Forgot the event?** A raid with at least half of the players from the guild appears in the calendar by itself, with its bosses and loot.
- **Teams:** a guild rank can be its own team with its own rosters and events.
- **Attendance:** who came, and who confirmed but did not show up.

![A roster: core team, bench and guild members](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/rosters-en.png)

![Three rosters side by side](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/board-en.png)

![Raid calendar with player answers](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/calendar-en.png)

## Loot
Works with **Master Loot**.

- Raiders get a card for each item and answer **Need**, **Upgrade**, **Offspec** or **Pass**, with a note if they like.
- The leader sees all answers, wishes and what each player wears in one table.
- **Roll** rolls for everyone at once. **Players roll** lets people roll themselves, with a button or a plain `/roll`, and fills in the table.
- **Roll bonus** or penalty per player, counted separately in each roster.
- **History** by boss with recipients and rolls, linked to the calendar event. A wrong recipient can be corrected later.

The addon never gives out loot by itself: a person always decides.

![A loot card for a raider](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/card1-en.png)

![The leader sees every answer in one table](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/votes-en.png)

![Players roll themselves and the table fills in](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/callroll-en.png)

![Roll bonus per player](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/bonus-en.png)

![Loot history by boss](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/history-en.png)

## Wishlist and gear
- **Raid Browser:** loot of one boss or several in one list, with search and filters. Mark items P1, P2 or P3.
- **Demand:** who wants which item and how much.
- **Group loot:** the game's own Need / Greed / Pass window shows P1, P2 or P3 and a coloured frame on items from your wishlist. You still press the button yourself.
- **My Character** and **Gear Check:** your gear and your guildmates' gear with **GearScore** and wished items marked.
- **Set Priority:** Tier 1 progress of the raiders.
- Wishlist export to CSV.
- **Get your data back:** after a reinstall or on another PC the addon finds a copy of your wishlist with your guildmates and asks whether to import it.

![Raid Browser with priorities](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/browser-en.png)

![Who wants an item](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/demand-en.png)

![Your gear, wishes and GearScore](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/mychar-en.png)

## In the raid
- **Quick panel:** loot, bonus, summon and water at hand, plus ready check and pull timer for the leader and assistants. The bug button marks a problem in the event log, which stays on your computer.
- **Summon queue:** ask with a button, the warlock sees who is next.
- **Water and food:** order from a mage; the addon puts the stacks in the trade window. Mages and warlocks choose in Settings when they are asked.

People without the addon can ask in chat: `123` for a summon in a raid, `water` or `food` for the mage.

![Quick panel, summon queue and water order](https://raw.githubusercontent.com/savant48/wagd/a7e598d1ccf698496eb6e2ddac9cd5c305d5a4fe/curseforge/img/raidtools-en.png)

## Professions and shopping list
- Find a recipe by profession or by player and see **who can craft it**, who is online and which reagents it takes.
- Filter recipes by type and slot, mark favourite crafters and message them in one click.
- You choose which of your professions the guild sees.
- **Shopping list:** add recipes to the cart, set how many you want and see what is still missing from your bags. At the auction house one click searches for a reagent. It is a bundled module and can be turned off in the addon list.

![Professions: a recipe, its reagents and crafters](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/prof-en.png)

![Shopping list with everything you need to buy](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/shop-en.png)

## Guild Bank
See what is in the bank without going there: tabs, item search and gold. It is shown as a member with the addon last saw it.

![Guild Bank](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/bank-en.png)

## Looking for Group (beta)
Guild dungeon groups with roles, a start time and sign-up ahead of time. The leader sees requests and invites in one click.

![Looking for Group](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/lfg-en.png)

## Usury
A record of gold lent between guild members. The borrower confirms the debt, the lender confirms the money is back. You hand over the gold yourselves, and the whole guild can see the records.

![Usury: who owes gold to whom](https://raw.githubusercontent.com/savant48/wagd/85195ee67b71b864dc4ce01046338c741e9aa7f6/curseforge/img/usury-en.png)

## And also
- **Guild members:** roles, alts, notes, whisper and invite from one list.
- **Guild chat** panel inside the window.
- **Alerts** next to the minimap: raid invites, loot, summons, water, new groups. Some play a sound you can change or turn off.
- **8 themes** and a colour editor, window scale and text size.
- Optional tabs and data sharing can be switched off in Settings.

## Commands
| Command | What it does |
| --- | --- |
| `/rmf` | Main window |
| `/rmf loot` | Loot of the current raid |
| `/rmf roll` | Roll bonus: leaders give it, raiders see their own |
| `/rmf bar` | Quick panel |
| `/rmf summon` | Summon request or the warlock's queue |
| `/rmf water` | Water and food order or the mage's queue |
| `/rmf settings` | Settings |
| `/rmf lootsettings` | Answer buttons of the loot vote |
| `/rmf guide` | A short tour of the window |
| `/rmf errors` | Error log to send to the author |
| `/rmf log` | Event log: copy and send it when something went wrong |

## Getting started
1. Ask your guild to install the addon.
2. The guild master or an officer adds raid leaders in Settings.
3. A raid leader creates a roster and an event.
4. Everyone marks wished items, opens their professions once and presses **Sync professions**, so the guild can see their recipes.

*Pictures are drawn outside the game from the addon's own windows. The guild and characters are made up.*
