# Changelog

## 1.4.52
- Calendar: a guild raid that had no event, no raid leader and no officer in it is no longer lost. After the raid the players send what they recorded, and the event with its bosses and loot appears in the calendar by itself as soon as any raid leader, officer or the Guild Master comes online. They need not have been in that raid.
- The condition is the same: at least half of the raid is from the guild. Loot that two players recorded alike is shown to everybody at once; a record from one player waits until an officer presses Confirm loot record.
- It works when the players of the raid and the one who comes online have 1.4.52 or newer. Past raids are not brought back.

## 1.4.51
- Ordinary group loot: the game's own Need / Greed / Pass window shows that an item is on your wishlist. The window gets a frame in the colour of the priority (P1 yellow, P2 blue, P3 green), and the item icon says P1, P2 or P3. Works in any raid, with your guild or without; others do not need the addon.
- For an item you already have, P1–P3 is grey and there is no frame. The addon only shows this and never presses a button for you.
- Restart the game fully after the update: there is a new file.

## 1.4.50
- Quick panel: a button with a bug. When something goes wrong, press it and write a few words: the moment is marked in the debug log. The main window stays closed. What counts is when you pressed it, not when you finished writing.
- Settings: the Debug Log button next to Error Logs is active as soon as the log has any line, marked or not.
- Restart the game fully after the update: there is a new file.

## 1.4.49
- Raid Loot: no more empty panel lying over the window. It came up when the game cut the first opening short, most likely in combat, and the window stayed broken until /reload. In combat the window is now built in parts and opens by itself a moment later; if it is cut short all the same, the next click builds it again.
- The same goes for Roll bonus and for the raid's loot in the calendar. The quick panel and the small windows no longer leave empty frames behind.
- The import from Forever Leveling BiS is gone completely: no Import FLB button, no wishlist auto-sync and no numbers like +14.2 in Raid Browser. That addon does not give out a finished list of the best items, so the import could only guess.
- If auto-sync was on, it no longer runs and asks nothing. Wishes imported earlier stay: they are ordinary P1–P3 that you can change and remove.
- The raid loot line in chat now says what came ("[Raid Loot: vote, 3 items]") and can be clicked: it opens the cards you have not answered yet, or the loot table at that boss.
- Answers other players send by hand while the chat is closed to addons no longer fill the raid chat: the loot table has them.
- Share rolls with the chat open sends the rolls without a line in raid chat.
- Water and food: after a trade the order now always goes away, even when the game lags and reports the trade late or not at all. The addon also checks whether the stacks left the bags. A cancelled trade still takes nothing off. Only the mage needs the update.
- Settings: a mage chooses when the addon asks about water orders by itself: in any group, only in a raid, only with a guildmate in the group, only in a raid with guildmates, or never. A warlock chooses the same for summons. By default nothing changes. You can always start yourself: Water or Summon on the quick panel, `/rmf water`, `/rmf summon`.
- A click on somebody's wishlist in chat ("Updated Wishlist") or on a player in Demand now opens Gear Check with that player. My Character always shows your own character.
- Gear Check can show a player from outside the guild this way: they stay in the list until /reload. It also has the Export Wish List button now. The back arrow returns you to where you came from.
- Your own data can come back from the guild. After a login on another PC or a reinstall the addon finds the newest copy of your character among guild members and asks whether to import it: wishlist P1–P3, role, offspec, note, team choice, received items. You see whose copy it is and its date. Nothing changes without Import; after Not now the copy waits in Settings.
- A login on an empty or outdated PC no longer overwrites your wishlist in the guild. Because of that your own changes reach the guild a little later after a login, usually within 20–30 seconds.
- Raid Loot: `/rmf loot` now shows only the current raid and the bosses of this evening. Past raids are gone from it: they came from your own log, which could miss recipients and corrections. The history is in the calendar, as before; saved data is not deleted.
- Raid Loot: the open window follows to the next boss or raid by itself and closes when you leave the raid.
- Raid Loot: vote cards now open in combat too, so you can answer right away. If the game is blocking addon messages at that moment, the answer is kept and sent by itself as soon as the game allows it.
- Raid Loot: before rolling, the raid leader sees not only how many players have not answered, but also how many of them are in combat.
- Debug Log: the addon keeps a short record of what happened with loot, trades, water, summons, invites and sync. If something goes wrong, open `/rmf log` (or Settings → Debug Log), press Ctrl+C and send the text. `/rmf mark text` marks the moment.
- The log stays on your computer and is never sent anywhere. It has character names, but no chat and no notes. Turn it off in Settings: Keep a debug log.
- Restart the game completely after updating: there are new files.

## 1.4.48
- When somebody logs in, starts a sync and leaves at once, the chat of the player who was sending the data no longer fills with "No player named … is currently playing". The addon waits for a confirmation that the data arrived and soon stops without one: a few lines at most.
- Press Logout in the middle of a sync, and the addon tells the others that no more data is needed. Cancel the logout, and the sync starts again.
- The lines the addon still causes are not shown in chat. When you whisper or invite somebody who is not in the game yourself, the line appears as before.
- What has already arrived stays. The rest comes with the next login.
- Works best when both players have updated.

## 1.4.47
- My Character: GearScore is shown under the character, and the P1/P2/P3 totals moved down a little. It uses the same formula as GearScore Forever: the item level, quality and slot of each worn item; for a hunter the ranged weapon weighs more. The colour shows the level of the gear.
- Other players with the addon have a GearScore too, in My Character and Gear Check. If their gear is not known, there is no line.
- It is counted only when the gear changes.

## 1.4.46
- Looking for Group: when you are already in a group, its card says "You are in this group" instead of Want to join. Those already in a group get no icon about it.
- The leader no longer gets requests from people who are already in the group.
- The Join request window closes by itself once the request is gone, for example when the player was invited the usual way. Its buttons used to do nothing.

## 1.4.45
- Settings: the Request Feature button and its link are gone.

## 1.4.44
- The window header has back and forward arrows, as in a browser. When something took you to another page (for example, Alt+click in My Character opened Demand), the arrow returns you to where you were: the same tab, player, raid, bosses, filters, search and scrolling. The tooltip names the page.
- The side buttons of the mouse do the same while the cursor is over the addon window. Anywhere else they work as always. The switch is in Settings, beside the shortcut that opens the window.
- The main role is set by the talents one time: the addon looks for the tree with the most points and tells the guild. After that it never changes the role by itself, not even after a respec. Before, everyone who had not chosen a role was RDD, paladins and tanks too. A role chosen by hand stays; the By talents button in the role window reads the talents again. A Feral druid becomes MDD: a bear has to choose TANK.
- A player whose role is not known yet carries "?" instead of RDD.
- The guild name in the header is always whole and pushes the player to the right. In a narrow window the red emblem and the rank make room for it. The roster board does the same.

## 1.4.43
- Raid Loot: the raid leader chooses who rolls for an item. Roll still rolls for everybody. The new Players roll button announces the item in a raid warning, and players roll themselves: with the Roll button on the card or in the table, or with a plain `/roll`.
- Rolls from chat go straight into the table with their bonus. The first roll of 1–100 counts from everyone who answered Need, Upgrade or Offspec. The addon listens until the item is given, one item at a time.
- A bonus or penalty is spent when the player rolls. Who never rolls loses nothing. Restart cancels the rolls and returns the points.
- Players with an older version do not see the button, but their `/roll` counts.

## 1.4.42
- Raid Loot: when a boss drops two of the same item, the first recipient is no longer lost from the history. Recipients now tell the raid about their item, and merging two records keeps both. It works fully once both the recipient and whoever keeps the raid record have updated. A raid leader or an officer can fix what is already lost in Raid Loot → History.

## 1.4.41
- Raid Browser: bosses no longer have ticks. The lit buttons are the chosen ones.

## 1.4.40
- Raid Browser: bosses now have ticks. A click adds or removes a boss, so you can see the loot of several bosses together. All and Clear are above the boss list.
- The type and slot filters work on the shared list. Loot is grouped by boss; an item that several ticked bosses drop is listed once, with "Also: …".
- View bosses demand shows the demand for the loot of every ticked boss. Alt-click on a boss still opens the demand for that boss alone.
- The choice is remembered for each raid until you log out or `/reload`.

## 1.4.39
- Rosters: drop a player anywhere on Core team without aiming at a role. They go to TANK, HEAL, MDD or RDD by the role they chose in their profile. The same in the wide window: on the roster's name or on the free places.
- Wide window: the selected size at the top no longer reacts to clicks.

## 1.4.38
- The wide roster window no longer says that tanks or healers are missing: how many to take is up to the raid leader. "needs TANK", "Missing" at the top and the list of players who fit are gone. Free places are still shown.

## 1.4.37
- Rosters & Members: the All 10s, All 20s and All 40s buttons open a wide window with every roster of that size side by side.
- Drag players there between rosters, to the Bench and back, and from the Unassigned list into a roster. Drop a player on Unassigned to take them off the roster. Changes apply at once; events already created stay as they are.
- A red "needs TANK" shows who is missing. Click it for the players who fit: free ones, those already there in another role, and those in other rosters. A raid of 10 needs 2 tanks and 2 healers, 20 needs 2 and 5, 40 needs 4 and 10.
- "2×" marks a player who is in two rosters of the same size.
- Resize the window with the mouse; its size is saved separately. Escape or × goes back to Rosters & Members.

## 1.4.36
- The chat no longer fills with "No player named … is currently playing" when the person who assigned the raid leader roles is not in the game or has removed the addon. Now it is one line at most, and players without the addon are never written to.
- When a player leaves in the middle of a sync, the addon stops writing to them at once. After they return, an ordinary sync brings them everything.

## 1.4.35
- Rosters & Members: drag players with the mouse between TANK, HEAL, MDD and RDD, to the Bench and back, and from Guild members into the roster. Drag a player onto Guild members to take them off the roster.
- A player can stand in any Core cell, not only the one of their role. A new event takes the role from the roster; the player's profile stays the same.
- Core team shows how many players it has: "5 of 10". Core can be larger than the raid size; the heading then turns red.
- Players who leave the guild disappear from rosters by themselves.
- Rosters cannot be changed in combat: the buttons are greyed out.
- Older versions show the player in the cell of their profile role. They cannot add anyone to a full Core, or save Edit roster while there are more players than the raid size. Update the whole guild.

## 1.4.34
- Loot: the roll closes the answers, and everybody sees the ones it counted. If somebody has not answered yet, Roll says how many and asks for a second click.
- Loot: the Restart button opens the vote for an item again until it is given. Answers stay, spent bonuses and penalties return.
- Loot: items no longer land on the wrong boss when somebody did not see the kill.
- Loot: `/rmf loot` works only in a raid, past raids are in the calendar. A blue trash item outside the loot list gives only an icon.
- Water: the mage sees which water and food each player needs by level, and conjures it with its own button.
- Water: your own word in chat becomes an ordinary order you can cancel, and waits up to 10 minutes for a mage. Capital letters work too. Warriors and rogues order food by default.
- Water: an order no longer gets stuck when another trade opens right away. Water is off in battlegrounds, and the mage does not have to answer again afterwards.
- Raid assembly, summon and water windows lie over the main window.
- Quick panel: closed in one raid, it comes back in the next one and stays visible for other characters. It does not appear by itself in battlegrounds.
- After a Restart, players on an earlier version see the first rolls until the item is given. Their points and the recipient are right.

## 1.4.33
- Looking for Group: sign up ahead. The leader presses Accept and the place is held without an invite. Everyone sees who is signed up. Before the start, Invite all calls everybody at once.
- A player can leave the list and the leader can remove them. You are told when the group you signed up for changes or closes.
- Ten minutes before the start the leader and those signed up get a reminder.
- A listing no longer disappears when its leader logs back in before the start. A request waits for an answer as long as the listing is up.
- Players on an earlier version do not see who is signed up. If they are signed up themselves, they get a whisper.

## 1.4.31
- Quick panel: dragging it by a button no longer leaves the button lit.
- Greyed out buttons of the addon show no press.

## 1.4.30
- Quick panel: buttons that would do nothing right now are back in place, greyed out. Window and Options now come first.

## 1.4.29
- Roll bonus: the raid leader's switches moved from the /rmf roll window to the Bonus column of the loot table. The tick in the header turns off penalties for the whole raid; the tick in a row leaves a penalty out of one roll.
- A bonus a player chose to use can no longer be taken away by the raid leader.
- Points and penalties are only spent by those who can win the item: with the same answer, the lower priority (P3 against P2) now keeps them.
- Update the whole raid: if the client that rolls is on an older version, the old rules apply.

## 1.4.28
- Guild members: each player's card now has the colour of their class.
- An alt's card says whose it is ("Alt of …"). The main's card no longer lists alts; searching for the main's name shows the alts too.

## 1.4.27
- Fixed the "script ran too long" error when the window was first opened in combat (for example after /reload or a disconnect in a battleground). The window now appears a moment later.

## 1.4.26
- Quick panel: without a group it shows only Window and Options. Loot, Bonus and Water appear in a party, Summon in a raid.
- Fixed: collapse, expand and close on the quick panel sometimes ignored a click.

## 1.4.25
- Notifications now have sound: summon, raid assembly, group finder, water and food. Settings → notification sounds: an on/off switch, a sound for each event, Listen and a volume bar.
- The icons by the minimap are animated instead of blinking. Settings → Animation: rays with waves, or a jump with flashes.
- Restart the game fully after updating: there are new files.

## 1.4.24
- Water and food from a mage: order up to 6 stacks (one water by default), the mage sees a queue, and both get a button when they are close. When the trade opens the addon puts the stacks in; both players press Trade themselves.
- A Water tile on the quick panel in a party or a raid, and `/rmf water`.
- Without the addon: `water` or `food` in the group chat, or whispered to the mage.
- Restart the game fully after updating: there are new files.

## 1.4.23
- Quick panel: buttons that would do nothing right now are greyed out, and the tooltip says why. Outside a group these are Loot, Bonus and Summon.

## 1.4.22
- Settings → Text size: Small, Normal, Big. Changes the addon's own text only, on top of the UI scale, with no /reload.
- Professions → By player: a profession header folds its recipes, so the second profession is in view without a long scroll.

## 1.4.21
- Quick panel: the main window, Loot, roll bonus, Summon, settings, invites, and for the raid leader and assistants a ready check and a pull countdown.
- Three sizes: a grid, a strip and a small button. Drag it anywhere; its place and size are remembered; it hides in combat.
- Open it with `/rmf bar`, the button in the main window header, a right click on the minimap button, or let it appear in a raid (can be turned off in Settings).

## 1.4.20
- Raid Loot: the whole drop of a boss goes on everyone's record as soon as the Master Looter opens the corpse. No need to press Start all: nothing pops up, and `/rmf loot` shows the full list.
- If neither the Master Looter nor the raid leader has the addon, raiders who open the corpse record the list and pass it on.
- Items outside the catalog are now recorded from rare up, not only epic.
- For the list to arrive at once, whoever opens the corpse needs this version. Older versions keep working alongside it.

## 1.4.19
- Guild members: a large guild with “Show players without the addon” no longer freezes the game.

## 1.4.18
- Edit roster → “Transfer ownership”: the owner, an officer or the Guild Master hands a roster and its coming events to another raid leader. It replaces the “Raid Leader” list in that form.

## 1.4.17
- Rosters and events: if another officer changed the record while your window was open, Save no longer overwrites their changes. When both changed the same thing, the window opens again.
- Edit event no longer changes an invited player's saved role.
- Deleting a roster deletes its planned events; past ones stay in the calendar, marked “Roster deleted”.
- A deleted roster no longer comes back after a month.
- Confirm, Decline and Sign up close when the raid starts.
- Fixed a Lua error on the card of a deleted event; the roster form says why it cannot save.
- Roll bonus: taking points after a roll can no longer turn a balance into its opposite.
- A long roster name no longer runs past the member card. Other players' text with “|” is shown as written.

## 1.4.16
- Raid Loot: a repeated kill event, however late, no longer adds the boss a second time.
- Cyrillic in notes and comments no longer depends on the language settings of the computer.

## 1.4.15
- The roll bonus is now kept per roster and never expires. The raid's roster comes from the calendar event, or the raid leader picks it in `/rmf roll`.
- Players spend their points themselves: a “Use my bonus roll” box on the vote card, on one item. A penalty applies by itself.
- Points and penalties are taken only when your answer on the item is the highest one: Need, else Upgrade, else Offspec.
- The raid leader can switch the bonus off for the current raid, for everybody or for one player.
- Need is now only for items with P1 on your wish list.
- Bags, recipes and mounts: everybody can Need them. Epic and better ones can be voted on even when they are not in the catalog.
- Restart the game completely after updating. Everybody in the raid needs the update.

## 1.4.14
- Raid Browser: every stat of an item is listed, not just the first four. A long line wraps, and in a narrow window the rows grow taller.

## 1.4.13
- Raid Browser: the armour or weapon type is shown beside the slot.

## 1.4.12
- Theme editor (Settings → “Theme editor”): change the colours of buttons, hover and click, the P1–P3 priorities, classes, roles, item quality, the calendar, chat and the rest of the interface. Your own themes can be copied, renamed, deleted and sent to a friend as one line.
- Six new ready-made themes: Frost, Fel, Horde, Alliance, Arcane, High contrast. The theme is now picked from a list.
- Raid Browser: the whole row of a wished item is tinted with the colour of your priority.
- Raid Loot: drops somebody needs take the colour of the highest priority among those who do not have them yet.

## 1.4.11
- Professions, “By player”: a recipe cell no longer flashes on a click that does nothing.

## 1.4.10
- Raid Browser: several types and slots can be picked at once.
- Professions: reagents no longer pop up over every recipe — they are on the Add to Cart button and in the selected recipe’s column. Without the Shopping module “By player” works as before.

## 1.4.9
- Gear Check: bodies of the other sex are taken in the background as soon as such a player is around; the window does not have to be open.

## 1.4.8
- A guide on the first opening of the window: settings, your role and the tabs in a few words. Again with `/rmf guide` or “Show guide” in Settings.
- The “i” button on the raid pages explains what P1, P2 and P3 mean.
- New players see the addon in English; Ukrainian is in Settings.
- Gear Check: models of other races and sexes are shown correctly.

## 1.4.7
- Raid summon: raiders ask a warlock for a summon, warlocks see the queue (`/rmf summon`).

## 1.4.6
- Professions: the item tooltip opens only over the recipe name itself; reagents show over the whole cell.

## 1.4.5
- Loot history: "Equipped" keeps what was worn at the kill; the raid is inspected right after the boss.
- Attendance opens over the loot history; Escape comes back to it.

## 1.4.4
- Loot history: what cannot be clicked no longer looks like a button or a dropdown.

## 1.4.3
- A green tick on every wished item a player is already wearing: in Demand, Gear Check and other players' wishlists.

## 1.4.2
- Roll bonus: the raid leader adds or takes it in the `/rmf roll` window; it is added to the next Need roll.
- Event loot history: the whole raid as a list by boss with recipients and rolls; answers for an item are one click away.
- The boss and drop dropdowns highlight the current choice.

## 1.4.1
- Demand: the "Only my wishes" checkbox keeps only the items on your wishlist in the list; received ones are ticked.

## 1.4.0
- New Shopping module: a cart by each recipe, a shopping list with crafts and reagents in your bags, auction house search per reagent. Can be turned off in the addon list.
- Professions → By profession: reagents of the chosen recipe above its crafters.
- Raid loot reworked: a boss stays open until its items are given; the event is found by Raid ID or created; the recipient can be corrected.
- Distribution only under Master Loot; a vote missed on a loading screen or chat lockdown comes back.
- Attendance: whoever came without answering counts; the raid leader decides about those who confirmed and did not come.

## 1.3.2
- Guild teams: a guild rank as a team with its own rosters and events.
- Gear Check shows an approximate model of a player out of reach, in their gear.
- Fixed interface defects: Esc, cut-off texts, class-coloured names, empty Usury.
- Hover highlight only where there is something to click.

## 1.3.1
- While the game blocks addon messages, the header shows Queue or Paused and what is waiting to be sent.

## 1.3.0
- Rounded corners across the whole interface.
- Wishlist items the character has already received are ticked.
- The window opens and switches tabs without freezing.
- Fixed the fill of class rows and the Shaman colour.

## 1.2.1
- FLB import: Best in slot is read separately for Main Hand and Off Hand.

## 1.2.0
- Minimap icons for notifications: they blink for 5 s, left click opens, right click dismisses.
- Fixed missed raid invites and groups disappearing from Looking for Group.
- Join now gets you invited even if your Confirm hasn't reached the raid leader yet.

## 1.1.1
- Font choice in Settings (9 fonts).
- Centred symbols on small buttons, regular weight for names in rosters.

## 1.1.0
- New Home page with guild statistics.
- Guild Looking for Group (beta).
- Alts listed on the main character's card.
- Personal note, roster boss progress, online players shown first.

## 1.0.10
- Alt+click on a worn raid item opens its Demand.

## 1.0.9
- Tooltips and menus on player names: invite, whisper, copy name.
- Raid days and time in rosters, fixed forms, new Usury icon.

## 1.0.8
- Profession filters, rarity colours, reagent tooltip.

## 1.0.7
- Gear Check tab: other players' gear and wishes.

## 1.0.6
- My Character: cards are tinted by priority, tier tokens show your class set piece.
- FLB import marks Best in slot items as P1.

## 1.0.5
- Keyboard shortcut for the addon window.

## 1.0.4
- New recipes are published automatically, item tooltips follow the cursor.

## 1.0.3
- Community chat with saved history, fixed Ukrainian captions.

## 1.0.2
- Raid Browser: P1–P3 priorities and filters.
- Request Feature button, redesigned Settings page.

## 1.0.1
- Head of Onyxia can be wished together with its quest reward.
