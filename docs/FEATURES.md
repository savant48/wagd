# Карта функцій RaidManagerForever

[Початок](../AGENTS.md) · [Архітектура](ARCHITECTURE.md) · [Дані та протокол](DATA-AND-SYNC.md) · [Тести й реліз](TESTING.md)

Назви функцій у таблицях можна шукати через `rg -n -F 'назва' RaidManagerForever`. Стовпець UI веде до [UI.lua](../RaidManagerForever/UI.lua). У кожної вкладки своя `page.render` усередині відповідного конструктора.

## Сторінки сервера feature request-ів

Окремий сайт із теки [server/](../server/README.md); кнопки в аддоні для нього ще немає.

| Сторінка | Дії | Код |
| --- | --- | --- |
| `/?lang=uk\|en` | Заголовок, опис, до 10 скріншотів (вибір, перетягування, Ctrl+V), раз на 5 хвилин | `Pages/Index.cshtml.cs`, `wwwroot/app.js` |
| `/features`, `/features/{id}` | Публічний список, фільтр за статусом, пошук; без скріншотів | `Pages/Features/` |
| `/admin`, `/admin/requests/{id}` | Задати пароль (перший відвідувач), увійти, статус, скріншоти, видалення | `Pages/Admin/` |

## Гільдійні модулі

| Функція | Точка входу |
| --- | --- |
| Синхронізація, черги, права | [Sync.lua](../RaidManagerForever/Sync.lua) → `G.sync`, `G.receive`, `G.put`, `G.scan`, `allowed` |
| Склад, ролі, RSVP, архів рейду | [Live.lua](../RaidManagerForever/Live.lua) → `G.view`, `G.manage`, `G.raidLeaders`, `G.rsvp`, `G.finish`, `G.recordRun` |
| Теми (Settings → `Hybrid` / `Modern`) | [Theme.lua](../RaidManagerForever/Theme.lua) → `F.ThemeManager.apply`; `allowSwitch=false` ховає перемикач і лишає `hybrid` |
| Рецепти та вкладки банку | [Collection.lua](../RaidManagerForever/Collection.lua) → `G.trades`, `G.shareJobs`, `G.bankView` |

## Головне вікно

| Екран | Точка входу |
| --- | --- |
| `/rmf`, навігація, чат і вибір ролей | [Hub.lua](../RaidManagerForever/Hub.lua) → `F.hub.build`, `H.go`, `H.draw`, `drawChat`, `rolePicker` |
| Права панель чату | Згорнута за замовчуванням. Кнопка чату в шапці перемикає `H.chat` і ширину робочої області. Вміст малює [Chat.lua](../RaidManagerForever/Chat.lua): `F.chat.header`, `F.chat.draw`, `F.chat.lines`, `F.chat.send` |
| Історія чату | Переживає `/reload` і перезахід: `CHAT_MSG_GUILD` пишеться в SavedVariables, а пропущене добирається з клієнта (`F.chat.sync`: `C_Club.GetMessagesBefore`, раз за сесію `RequestMoreMessagesBefore`, подія `CLUB_MESSAGE_HISTORY_RECEIVED`). Старші дні показуються з датою |
| Чат спільноти | Лише коли `C_Club` увімкнений і персонаж є в ігровій (Character) спільноті: замість заголовка кнопки Guild / Community / Both (типово Guild), під ними вибраний канал (вікно вибору — `picker`). У Both рядки з мітками [G] / [C] за часом, а кнопка Send to над полем перемикає адресата по колу: гільдія, спільнота, обидва чати (спершу надсилається в спільноту; якщо гра відмовляє, не йде нікуди). Під час чат-lockdown над полем стоїть попередження, що чат не оновлюється (`watch`). Без гільдії доступний чат спільноти. Якщо гра не дозволяє надсилання, текст лишається в полі й з'являється повідомлення. Battle.net-спільноти не показуються |
| Зміна ширини й висоти вікна, ширина чату | [Hub.lua](../RaidManagerForever/Hub.lua) → `grip`, `track`, `layout`, `saveSize` |
| Прокрутка колесом, повзунок, перехід до картки | [Hub.lua](../RaidManagerForever/Hub.lua) → `Surface:scroll`, `Surface:finish`, `Surface:scrollTo`, `Surface:reveal` |
| Settings у навігації, `/rmf settings` | `F.openSettings` → `H.builders[7]`. Зверху вниз: Interface language, Appearance, UI Scale з Reset to 85%, Auto Sync, секція Forever Leveling BiS (лише з придатним FLB), таблиця Tabs, Response buttons (лише РЛ); Error Logs праворуч унизу над командами (на вузькій сторінці — під останньою секцією). Кожна галочка й підпис біля неї мають tooltip (`option`, `checkbox`, `hint`; тексти `tip_*` у [Locale.lua](../RaidManagerForever/Locale.lua)). Request Feature стоїть у правому верхньому куті, офіцерські кнопки Manage permissions і Add raid leader — ліворуч від неї. Заголовок із кнопками керування нерухомий, решта прокручується, коли не вміщається (`settingsPage`, `H.body.scrolls.settings`); повторне відкриття починає згори. Внизу сторінки перелік команд чату з `F.commands` у [Core.lua](../RaidManagerForever/Core.lua) (`commandList` у Hub.lua); рядок `dev` є лише з модулем Dev |
| Settings → Open window shortcut (під UI Scale): захоплення клавіші, Clear; зайнята грою клавіша потребує «Use it anyway». Типово Shift-J, якщо вільна; у бою не змінюється | `captureHotkey`, `F.hotkey`, `F.applyHotkey` у [Hub.lua](../RaidManagerForever/Hub.lua); `PLAYER_LOGIN`, `UPDATE_BINDINGS`, `PLAYER_REGEN_ENABLED` | Override binding (`SetOverrideBindingClick`): збережені бінди гри не змінюються |
| My Character: картка слота з одягнутим бажаним предметом тонується за пріоритетом (P1 золотий, P2 синій, P3 зелений; з кількох береться вищий). Сет-річ зараховує побажання її токена | `page.render` у [UI.lua](../RaidManagerForever/UI.lua) → `worn`, `best`; варіанти `wishP1`–`wishP3` у [Theme.lua](../RaidManagerForever/Theme.lua) | Напис P3 усюди зелений |
| My Character: замість побажаного Tier 1 токена в P1/P2/P3 показано річ із сету класу (тултип називає токен, Shift+клік лінкує річ; ПКМ і Alt+клік діють на токен). Для класів із кількома сетами: річ цього слота, що вже є (сумки чи екіпіровка), далі оцінка FLB (лише свій персонаж), далі сет, речей якого найбільше; якщо визначити нічим, лишається токен | `F.tierPiece` у `Core.lua`, `flb.piece`, `buildCharacter` |
| Request Feature у Settings | `requestFeature` у [Hub.lua](../RaidManagerForever/Hub.lua): модальне вікно з виділеним URL для копіювання; після Ctrl+C (на Mac також Cmd+C) без інших модифікаторів вікно закривається, коли гравець відпускає C (`OnKeyDown` запам’ятовує копіювання, `OnKeyUp` закриває); введений чи стертий текст відновлюється, Escape закриває вікно. Адреса сервера — константа `REQUEST_SERVER`; до неї додаються лише `v` (версія аддона) та `lang`. Аддон нічого не надсилає; посилання веде на `http://savantcloud.duckdns.org:8090` (HTTP без шифрування), сервер — у [server/](../server/) |
| Settings → Tabs: Show tab / Data exchange для Professions, Bank, Usury | `tabSettings`, `H.tabShown` у [Hub.lua](../RaidManagerForever/Hub.lua) → `G.shares`, `G.setShares` у [Sync.lua](../RaidManagerForever/Sync.lua). Прихована вкладка зникає з меню без дірок (разом із бейджем боргів), вибрана замінюється на Raids & Wishlist. Без обміну: у Professions статус Exchange off, у Bank неактивна Request data, в Usury рядок-попередження; власні дії доступні й відправляються пізніше. Правила — [Дані та протокол](DATA-AND-SYNC.md) |
| Settings → Add raid leader (лише ГМ і офіцери, живий режим) | `H.builders[7]` → `G.raidLeaders` | [Live.lua](../RaidManagerForever/Live.lua). Вікно з чинними РЛами (Remove) і пошуком по всьому гільдійному ростеру (Add), зокрема офлайн і без аддону. Якщо гільдійне вікно гри ховає офлайн-гравців, на час відкриття вмикається `SetGuildRosterShowOffline(true)`, після закриття повертається (`H.onClose`) |
| Назва гільдії та плашка персонажа в шапці | [Hub.lua](../RaidManagerForever/Hub.lua) → `H.title`, `H.draw`. Ширини за текстом, назву міряють на самому написі; без гільдії показується назва аддона. Назва не обрізається: у вузькому вікні довга лише зменшується |
| Ранг у шапці та список членів гільдії | `G.scan` → `rankName` → `H.guildRank`. Галочка Show players without the addon у `H.builders[2]` розширює правий список. Уже призначені Core і Bench відображаються окремо |
| Ростери, склад, календар, форми подій | [Guild.lua](../RaidManagerForever/Guild.lua) → `H.builders[2]`, `H.builders[3]`, `eventModal`, `eventFields`, `eventDatePicker`, `participants`, `eventCard`, `rosterModal` |
| Календар → Raid ID або Таблиця луту | [Guild.lua](../RaidManagerForever/Guild.lua) → `eventHistory`, `H.refreshCalendar` → `L.eventRun`, `L.openEvent` |
| Повідомлення майстру | [Trades.lua](../RaidManagerForever/Trades.lua) → `H.whisper` → `ChatFrameUtil.ActivateChat` → `SetTellTarget` → `SetChatType("WHISPER")` → `UpdateHeader()` |
| Професії | `H.builders[4]` → `G.trades`, `G.recipes`, `professionIndex`, `Surface:rows`. Відомі користувачі аддону з поточної гільдії, пошук за гравцем або рецептом, обране та публікація вибраних професій через `syncModal` (кнопка із шестернею). «Оновити професії» активна, лише коли є неопубліковані зміни (`G.shareState`, `G.updateJobs`). Наведення на рецепт показує стандартний тултіп предмета (для чарів — закляття), Shift+клік вставляє посилання в чат (`recipeButton`, `G.recipeID`) |
| Фільтри All types та All slots над списком рецептів (обидва режими), скидання «×» | `filterBar` у [Trades.lua](../RaidManagerForever/Trades.lua) → `F.recipes.info`, `match`, `facets`. У меню лише варіанти, які є в цих рецептах з урахуванням другого фільтра, з кількістю. Діють разом із пошуком; лічильники показують відфільтроване («3 / 18»). Зміна професії скидає фільтри, зміна гравця лишає. Рядок «Ще завантажується: N» — предмети, про які клієнт ще не відповів. Без даних про рецепти (демо) фільтрів немає. Фільтра за рівнем крафта немає: гра не дає потрібного рівня рецепта |
| Колір і порядок рецептів за рарністю результату (обидва режими) | `F.recipes.quality`, `paint`; назва кольором якості предмета, спершу найвища рарність, далі за назвою. Енчанти не мають предмета й лишаються звичайними; поки клієнт не віддав предмет, рецепт вважається звичайним і переїжджає після завантаження |
| Другий тултіп біля рецепта: реагенти (іконка, назва кольором якості, кількість) і скільки виходить | `F.recipes.hover`, `leave`, `spot` у [Recipes.lua](../RaidManagerForever/Recipes.lua). Тултіп предмета стоїть збоку від рядка, а не біля курсора; тултіп реагентів обходить його, тултіпи порівняння й назву та не виходить за екран. Без даних — «Гра не дала даних про реагенти» |
| Банк | `H.builders[5]` → `G.bankView` для живих даних. Request data, пошук за назвою або ID, 98 слотів, підказки й загальна сума золота. Вкладки банку горизонтальні в обох скінах |
| Шрифти та піктограми | [Media](../RaidManagerForever/Media), `F.ui.font`, `H.symbol` |

[Samples.lua](../RaidManagerForever/Samples.lua) містить приклади для перегляду макета. Перевірки ізоляції демонстраційних даних і локалізації є в `testGuildHub` у [smoke.lua](../tests/smoke.lua).

## Рейди та вішліст

My Character → Export Wish List відкриває CSV поточного переглянутого персонажа. У [UI.lua](../RaidManagerForever/UI.lua) функція F.wishlistCSV формує рядки за пріоритетом, слотом та ID. Функція exportWishlist виділяє текст для Ctrl+C. Кожен предмет потрапляє в експорт один раз. Колонки Raid і Boss містять джерела з каталогу. У межах рейду боси розділені комами, між рейдами використовується крапка з комою.

| Що бачить гравець | UI | Логіка та дані |
| --- | --- | --- |
| `/rmf`, кнопки вкладок, розміри, закриття | `F.toggle`, `build`, `selectTab` | [Core.lua](../RaidManagerForever/Core.lua) → `SlashCmdList.RAIDMANAGERFOREVER` |
| Іконка біля мінікарти, перетягування | `F.createMinimapButton`, `position`, `drag` | `RaidManagerForeverDB.minimapAngle`. Якщо кнопку забрав MinimapButtonButton, він керує її розташуванням |
| Raid Browser, вибір рейду | `buildBrowser`, `selected`, `dropdown`, `picker` | [LootData.lua](../RaidManagerForever/LootData.lua) → `F.raids`. Записи з `group=true` позначають додаткові списки луту |
| Пошук по всіх рейдах за назвою, ID або лінком | `buildBrowser` → `OnTextChanged`, `sources`, `order`, `results` | `indexNames`, `loadName`, `item` використовують англійські назви з клієнта або [Catalog.lua](../RaidManagerForever/Catalog.lua). Один ID може мати кілька джерел |
| Tooltip предмета в рядку Raid Browser: лише над іконкою та назвою `[…]`, в одному місці справа поверх P1–P3. Інші tooltip предметів аддона — біля курсора (крім рецептів у Professions — збоку від рядка) | `tipTarget(b,zone)`, `tooltip` | `ANCHOR_NONE` / `ANCHOR_CURSOR_RIGHT` |
| P1–P3 у рядку предмета Raid Browser і результатів пошуку: ставить пріоритет, повторний клік по активному знімає, інший переносить. Зайняте місце відкриває редактор із вибором заміни; голова Оніксії завжди відкриває вибір нагороди (зняти — Clear) | `buildBrowser` → `quick`, `row.levels`; `edit(id,p)` | `F.assign` |
| Фільтри All types (Cloth–Plate) та All slots у Raid Browser, Reset filters | `filterItems`, `slotOptions`, `filterButton`, `filterMenu` | Тип — `classID`/`subClassID` з `C_Item.GetItemInfoInstant` (лише обладунок, без плащів і прикрас), слот — `F.kind`. One-hand входить у Main hand та Off hand. Предмет без даних клієнта запитується через `loadName` і повертається після завантаження. Фільтри діють разом із босом і пошуком, не зберігаються; View boss demand показує весь лут боса, View results demand — відфільтрований |
| Shift+клік по предмету в Raids & Wishlist (рядки, P1–P3, редактор, іконки My Character і Demand, клітинки й банк Set Priority): лінк у чат, закрите поле відкривається; нічого не надсилається | `linkItem`, `shiftLink`, `icon` | `C_Item.GetItemInfo` → `ChatFrameUtil.LinkItem`. Без готового лінка — повідомлення і нічого не вставляється |
| Клік на предмет, P1–P3, Clear, зміна руки, підтвердження заміни | `buildEditor`, `choose`, `dialog.redraw` | [Core.lua](../RaidManagerForever/Core.lua) → `F.kind`, `F.slot`, `F.capacity`, `F.occupants`, `F.conflicts`, `F.assign` |
| Голова Оніксії: P1–P3 → вибір нагороди (іконка, назва, стати, слот і зайнятість), заміна для слота нагороди та `OTHER`. ПКМ на нагороді відкриває той самий редактор | `buildEditor` → `tryPair`, `rewards` | `F.head`, `F.assignPair`, `F.partner` у [Core.lua](../RaidManagerForever/Core.lua). Правила — [Дані та протокол](DATA-AND-SYNC.md) |
| Нагорода й позначки «Head received» / «Reward owned» у Demand, Raid Loot (колонка Wish), картці Need, Raid Browser і tooltip «Linked with» | `buildLoot` → `row.reward`; `paintTable`, `paintCard` у [LootUI.lua](../RaidManagerForever/LootUI.lua); `tooltip` | `F.candidates`, `F.pairState`. Tooltip із рядком зв’язку — лише у вікнах аддона, не в сумках гри |
| My Character, модель, екіпіровка, ПКМ | `buildCharacter`, `change`, `F.showCharacter` | Модель між двома колонками Worn / P1–P3, зброя в нижньому ряду. ПКМ редагує власне побажання, Alt+клік відкриває Demand, Shift+клік — лінк у чат |
| View boss demand, Alt+клік по предмету чи босу, результати пошуку | `buildBrowser` → `demand`, `modified` → `F.showLoot` | Для луту боса Demand відкривається з вибраними рейдом і босом |
| Demand, рейд, бос, пошук предметів, список кандидатів | `buildLoot`, `searchItems`, `F.candidates` | Пошук за назвою або ID діє в межах вибраних рейду й боса. Кандидати зі збігом у wishlist відсортовані за P1–P3 та ім’ям |
| Gear Check (Огляд гіру): список гільдійців з аддоном (`G.usesAddon`) із давністю даних, пошук за частиною імені чи прізвища без урахування регістру; праворуч вужча копія My Character вибраного (Worn і P1–P3, підсумки, Shift- та Alt-клік; ПКМ редагує лише власне). Модель: ви, група, target, nameplate; інакше стандартне тіло тієї ж раси й статі з напівпрозорим підписом (`bodyOf`, GUID із ростера → `GetPlayerInfoByGUID` → `SetDisplayInfo`) | `R.build`, `page.render` у [GearUI.lua](../RaidManagerForever/GearUI.lua); сітка — `F.ui.paperDoll` (`buildCharacter` в UI.lua) | `F.gear.search`, `F.gear.record` ([деталі](DATA-AND-SYNC.md#огляд-гіру)) |
| All cached players / Current group / Current raid у Demand та Set Priority | `syncScope`, `render` | Поза рейдовою групою типово всі з кешу, у рейді лише його учасники. Вхід і вихід з рейду перемикають обидві вкладки, навіть відкриті; ручний вибір тримається до наступної зміни. Тестовий перегляд має власний стан |
| Import FLB (Raid Browser і власний My Character, верхній ряд; ширина за підписом, притиснута до правого краю сторінки, поруч із Share in Chat зсувається лівіше; `win.moveImport` в UI.lua) | `render` → `win.import` → `F.flb.open` | [FLBImport.lua](../RaidManagerForever/FLBImport.lua). Кнопки немає без `ForeverLevelingBiS_API`; з API старішим за v2 вона неактивна з підказкою |
| Прев'ю імпорту: Source, Spec, Raid, P1 / P1–P2 / P1–P3 (типово P1–P3), Fill empty / Replace all, Upgrades only (типово вимкнено), «Сет P1» (0 / 2 / 4 шматки, типово вимкнено); P1 автоматично лише для предметів, позначених як BiS у тултипі FLB, галочки, клік по P, Apply Import | `paint`, `restart`, `drawRow`, `drawMenu` | `F.flb.plan` → `F.flb.cycle` → `F.flb.apply`. Вішліст змінює лише Apply Import. Зміна фільтра скидає ручні правки. Replace all, який видаляє побажання, показує їх кількість і вимагає другого кліку |
| Чекбокс «Offer to sync after my gear changes» у прев’ю, «Auto-sync with FLB» у Settings; віконце зі списком змін, Sync / Not now | `F.flbsync.setEnabled`, `remember`, `check` → `plan` → `show` → `apply` | [FLBSync.lua](../RaidManagerForever/FLBSync.lua). Вимкнено типово. Не питає до першого ручного імпорту, у бою та коли вішліст не змінився б. Правила — [Дані та протокол](DATA-AND-SYNC.md) |
| Бейдж апгрейду `+14.2` у Raid Browser; Settings → Show FLB upgrade badges | `buildBrowser` → `row.gain`; `H.builders[7]` | `F.flb.badges`, `F.flb.upgrade` (основний спек), `F.flb.invalidate`. Чекбокс є лише з придатним FLB |
| Set Priority, Bank, фільтри токенів і слотів | `buildSets`, `tierLabel`, `page.filters` | [Core.lua](../RaidManagerForever/Core.lua) → `F.scanTier`, `F.toggleBank`, `F.tierRow`, `F.tierRows` |
| Share in Chat, коротка чернетка, вибір каналу | `render` → `win.share`: видима в будь-якій групі, неактивна під час chat lockdown | [Comms.lua](../RaidManagerForever/Comms.lua) → `F.share`, `defaultChannel`, `canSend`, `prepareShare`, `cancelShare`, `F.importCompact` |
| Start invites / Stop invites (шапка Хабу, картка календаря) | `I.header`, `I.card` → `I.start`, `I.stop`; `I.request`, `flush`, `step` | [Invites.lua](../RaidManagerForever/Invites.lua). Шапка: за 60 хв до старту й до кінця події. Картка: до події менше 2 год або вона сьогодні, і ще немає запису роздачі |
| Вкладка Usury (Лихварство), `+ Record debt` | `H.builders[6]`, `Y.open`, `Y.create` | [Usury.lua](../RaidManagerForever/Usury.lua). Кредитор створює й закриває борг, боржник підтверджує, відхиляє або позначає відправку. Бейдж `(N)` — записи, що чекають твоєї дії. Поза живим режимом показує `S.debts` з [Samples.lua](../RaidManagerForever/Samples.lua) |
| Error Logs (N) у Settings, `/rmf errors` | `H.errorRow`, `openList`, `export` → `E.report`; `F.showErrors` | [ErrorUI.lua](../RaidManagerForever/ErrorUI.lua), [ErrorLog.lua](../RaidManagerForever/ErrorLog.lua). Кнопка з поясненням про 30 днів стоїть праворуч унизу сторінки. Без помилок кнопка неактивна. Якщо Хаб не відкривається, `/rmf errors` показує звіт у простому вікні |
| Віконце «Збір на рейд», Join / Join raid | `paintPopup`, `joinable` → `I.join`, `G.events.PARTY_INVITE_REQUEST` | [Invites.lua](../RaidManagerForever/Invites.lua). Лише Confirmed, не РЛ і не в його групі. З чужої паті аддон не виходить |
| Dev, Test views, Exit test | [Core.lua](../RaidManagerForever/Core.lua) → `F.hasDevModule`, `F.toggleDeveloper` (завантажує модуль). [Developer.lua](../RaidManagerForever_Dev/Developer.lua) → `F.dev.toggle`, `buildDeveloper`, `F.dev.exit` | Кнопка Dev є лише коли модуль встановлений і ввімкнений. Без нього `/rmf dev` повідомляє, що модуля немає. Лише Test views явно відкриває `F.openTestView` |
| Kill boss, Random 3, + Copy, Award loot, Undo award | `panel.start`, `panel.redraw` | [Developer.lua](../RaidManagerForever_Dev/Developer.lua) → `setup`, `selectedItems`, `F.dev.newPreview`, `sampleGear`, `award`. Kill boss викликає `L.simulate`. + Copy додає ще одну копію останнього вибраного предмета (до 4). Власні картки в тесті беруть копію справжнього вішліста, інші рейдери вигадані |
| View as, Re-roll / Simulate votes, Start vote (RL), Roll (RL) | кнопки Dev-панелі | `asLeader`, `answerFor`, `F.dev.onPublish` → `L.recordSimVote`. View as перемикає `F.preview.asRaider`; дві кнопки RL видно лише у вигляді рейдера |

## Окреме вікно Raid Loot

У [LootUI.lua](../RaidManagerForever/LootUI.lua) шукай елементи вікна. У [Loot.lua](../RaidManagerForever/Loot.lua) зберігаються дані. В обох модулях `L = F.Loot`.

| Дія | UI | Логіка |
| --- | --- | --- |
| `/rmf loot`, КД, бос, копія дропа | `L.open`, `choose`, `L.select`, `L.refresh` | `L.resolve`, `newBoss`, `collect`, `addDrop`, `L.rows`. Таблиця сортує за відповіддю, потім P1–P3, ролом та ім’ям. Roll діє на відкритий у таблиці дроп, так само Roll (RL) у Dev |
| Історія події | `L.openEvent`, `buildTableBody`, `paintTable`, `paintEvent` | `L.eventRun` звіряє рейд і КД. Вибір боса та дропа у вікні календаря зберігається окремо від `L.view` |
| Loot Table, Dismiss, розкладка | `L.offer`, `offerTable`, `arrange`, `L.showSurface` | Спочатку лише РЛ отримує запрошення. Dismiss закриває його. `L.open` створює таблицю на вимогу, `L.inspectActive` підтримує огляд у фоні. Вікна луту стоять по центру екрана й зсуваються вправо лише тоді, коли інакше накрили б панель Developer |
| Вікна предметів, My answer, іконка Drop | `win.dropIcon`, `showCard`, `paintCard`, `L.prompt` | `L.canAnswer`, `L.vote`, `L.unusable`. Для Auto Pass вікно не створюється |
| Response buttons у Settings, `/rmf lootsettings`, Settings у вікні Raid Loot | `H.builders[7]` → `F.openSettings` | Секцію бачить лише РЛ (`L.canConfigure`): `L.toggleResponse`, `L.enabled` задають кнопки для наступних голосувань. Вікна луту масштабуються за `uiScale` і зменшуються, якщо не вміщаються (`arrange`). Якщо Settings відкрито з вікна луту, закриття головного вікна повертає таблицю |
| Кнопка нотатки (значок повідомлення), поле нотатки, NOTE і підказка | `noteButton`, `showEditor`, `card.edit`, `row.letter` | `L.cleanNote`, `L.vote`, `record`, `votePackets`, `L.answerBatch`, `L.receive`. Нотатка належить рядку конкретної копії дропа |
| Roll, Give Loot, Confirm give | `win.roll`, `win.give`, `win.rows` | `L.live`, `L.leader`, `L.roll`, `L.candidate`, `L.give`, `L.received` |
| Start item, Start all, Send answers, Share rolls | `win.start`, `win.startAll`, `sync.send`, `win.shareRoll` | `L.canStart`, `L.start`, `publish`, `L.present`, `L.sendVotes`, `L.sendRoll`, `L.receive`. У Comms.lua шукай `F.lootDraft`, `prepareShare` |

**Спільні елементи UI.** Розміщення задають `place`, `panel`, `text`, `button`. За іконки й підказки відповідають `icon`, `setIcon`, `tipTarget`. Підвкладки рейдів використовують `list`, екрани хаба використовують `Surface:scroll`. Рядки перевикористовуються, тому в `draw` оновлюй також порожні поля, видимість, ID і підсвічування. `F.refresh` об’єднує виклики в один `render` на наступному кадрі.

## Ігрові події

Реєстрація й диспетчер подій розташовані наприкінці [Core.lua](../RaidManagerForever/Core.lua). Події чату для ручного обміну реєструє окремо `F.startComms`.

| Подія | Шлях виконання | Що перевірити |
| --- | --- | --- |
| `UNIT_NAME_UPDATE` | `F.unitName` → `roster` | Повне ім’я після завантаження даних групи |
| `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` | `F.unitName`, `F.migrateLocalName`, `roster`, `equipmentChanged`, `F.scanTier`, `F.announceSoon` | Ініціалізація БД, склад групи, перший обмін |
| `GROUP_ROSTER_UPDATE`, `ZONE_CHANGED_NEW_AREA` | `roster`, `F.queueInspect`, `F.announceSoon` залежно від події | Група, вхід у рейд або зміна зони |
| `PLAYER_EQUIPMENT_CHANGED`, `BAG_UPDATE_DELAYED` | `equipmentChanged` або `F.scanTier` → `F.changed` | Чи оновились `updatedAt` і `pendingSync` |
| `GET_ITEM_INFO_RECEIVED`, `OnChanged` / `OnWishListChanged` від FLB | [FLBImport.lua](../RaidManagerForever/FLBImport.lua) → `refreshPreview`, `flb.invalidate`, `F.refresh` | Прев'ю перераховується з паузою 0,15 с, очікування предметів обмежене 2,5 с |
| `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_DISABLED` / `ENABLED` (увімкнена автосинхронізація) | [FLBSync.lua](../RaidManagerForever/FLBSync.lua) → `schedule`, `check` | Пауза 3 с після останньої зміни (10 с після входу), у бою віконце ховається |
| `CHAT_MSG_ADDON` | `F.receive` → `G.receive` для FGH1 або `L.receive` для луту FWL1 | Канал, склад, порядок частин, ревізія та права |
| `GUILD_ROSTER_UPDATE`, `PLAYER_GUILD_UPDATE`, `CHAT_MSG_SYSTEM` | `G.events` → `G.scan` або обробник виходу з гільдії | Ранг, зміна гільдії, збереження офлайн-членів при частковому скануванні |
| `CHAT_MSG_GUILD`, `CLUB_MESSAGE_ADDED` / `UPDATED`, `CLUB_MESSAGE_HISTORY_RECEIVED`, `CLUB_STREAMS_LOADED` та інші `CLUB_*` | [Chat.lua](../RaidManagerForever/Chat.lua) → `add`, `take`, `pull`, `channelsChanged` | Без дублів між живими й історичними рядками, секретні значення пропущені; `CLUB_STREAM_UNSUBSCRIBED` повертає підписку й перечитує кеш, `CLUB_STREAM_SUBSCRIBED` повторює запит історії, кожне перемальовування панелі перечитує кеш; після бою чи lockdown `PLAYER_REGEN_ENABLED` перечитує кеш клієнта |
| `TRADE_SKILL_SHOW`, `TRADE_SKILL_LIST_UPDATE`, `CRAFT_SHOW`, `SKILL_LINES_CHANGED` | `Collection.lua` → `scan` або `pruneJobs` | Локальні рецепти, вилучення забутої професії; нові рецепти опублікованих професій додаються самі (`G.shareLearned`) |
| `NEW_RECIPE_LEARNED`, `LEARNED_SPELL_IN_SKILL_LINE` | `Collection.lua` → `learned` | Вивчений рецепт потрапляє в кеш і опубліковану професію без відкриття вікна ([деталі](DATA-AND-SYNC.md#рецепти-автододавання-та-відправка)) |
| `GUILDBANKFRAME_OPENED`, `GUILDBANKBAGSLOTS_CHANGED`, `GUILDBANKFRAME_CLOSED` | `Collection.lua` → `begin`, `capture`, `finish` | Доступність вкладки, збереження відкритих вкладок і золота |
| `BOSS_KILL`, успішний `ENCOUNTER_END` | `L.events` → `kill` → `newBoss` | Повторні події одного вбивства зливаються. `UPDATE_INSTANCE_INFO` оновлює ID КД |
| `LOOT_OPENED`, `START_LOOT_ROLL` | `opened` або `startRoll` → `collect` → `L.offer` | Локальний збір для РЛ. Інші клієнти отримують лише оголошені копії через пакет P. `LOOT_SLOT_CLEARED` і `LOOT_CLOSED` скидають зв’язки зі слотами |
| `CHAT_MSG_LOOT`, `ENCOUNTER_LOOT_RECEIVED` | `lootChat` або обробник події → `F.recordLoot` | Позначки Acquired і Loot. Ці події фіксують отримувача |
| `INSPECT_READY` | `F.queueInspect` → `inspectTick` → `inspectReady` | GUID, відстань, бій, відкрите вікно Inspect. Результат зберігається в `F.inspected` |

## Якщо результат неочікуваний

- **Список босів порожній.** Перевір `L.view`, `L.run`, `L.history` і `L.events`. Вікно показує зафіксовані вбивства. Список усіх можливих босів є в Raid Browser.
- **Кандидат є в БД, але його не видно.** У `F.candidates` звір точний ID, повне ім’я, `F.roster` і перемикач `all`. У симуляції також перевір `F.preview.empty`.
- **Тест і реальний лут відрізняються.** Kill boss створює `F.newPreview` і викликає `L.simulate`. Реальний шлях проходить через `LOOT_OPENED` і читає слоти клієнта. Обидва шляхи використовують `F.recordLoot` для позначення отриманих речей.
