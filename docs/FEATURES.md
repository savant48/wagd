# Карта функцій ForeverGuild Hub

[Початок](../AGENTS.md) · [Дані та протокол](DATA-AND-SYNC.md) · [Тести й реліз](TESTING.md)

Назви функцій у таблицях можна шукати через `rg -n -F 'назва' ForeverGuildHub`. Стовпець UI веде до [UI.lua](../ForeverGuildHub/UI.lua). У кожної вкладки своя `page.render` усередині відповідного конструктора.

## Гільдійні модулі 0.8.0

| Функція | Точка входу |
| --- | --- |
| Синхронізація, черги, права | [Sync.lua](../ForeverGuildHub/Sync.lua) → `G.sync`, `G.receive`, `G.put`, `G.scan`, `allowed` |
| Склад, ролі, RSVP, архів рейду | [Live.lua](../ForeverGuildHub/Live.lua) → `G.view`, `G.manage`, `G.rsvp`, `G.finish`, `G.recordRun` |
| Теми | [Theme.lua](../ForeverGuildHub/Theme.lua) → `F.ThemeManager:ApplyTheme` |
| Рецепти та вкладки банку | [Collection.lua](../ForeverGuildHub/Collection.lua) → `G.trades`, `G.shareJobs`, `G.bankView` |

## Головне вікно

| Екран | Точка входу |
| --- | --- |
| `/fgh`, навігація, гільд-чат і вибір ролей | [Hub.lua](../ForeverGuildHub/Hub.lua) → `F.hub.build`, `H.go`, `H.draw`, `drawChat`, `rolePicker` |
| Зміна ширини й висоти вікна, ширина чату | [Hub.lua](../ForeverGuildHub/Hub.lua) → `grip`, `track`, `layout`, `saveSize` |
| Прокрутка колесом, повзунок, перехід до картки | [Hub.lua](../ForeverGuildHub/Hub.lua) → `Surface:scroll`, `Surface:finish`, `Surface:scrollTo`, `Surface:reveal` |
| Шестерня внизу ліворуч, `/fgh settings` | `F.openSettings` → `H.builders[6]`, [Locale.lua](../ForeverGuildHub/Locale.lua) → `F.T`, `F.relabel` |
| Ростери, склад, календар, форми подій | [Guild.lua](../ForeverGuildHub/Guild.lua) → `H.builders[2]`, `H.builders[3]`, `eventModal`, `eventFields`, `eventDatePicker`, `participants`, `eventCard`, `rosterModal` |
| Календар → Raid ID або Таблиця луту | [Guild.lua](../ForeverGuildHub/Guild.lua) → `eventHistory`, `H.refreshCalendar` → `L.eventRun`, `L.openEvent` |
| Повідомлення майстру | [Trades.lua](../ForeverGuildHub/Trades.lua) → `H.whisper` → `ChatFrameUtil.ActivateChat` → `SetTellTarget` → `SetChatType("WHISPER")` → `UpdateHeader()` |
| Професії та банк | [Trades.lua](../ForeverGuildHub/Trades.lua) → `H.builders[4]`, `H.builders[5]`, `syncModal` |
| Шрифти та піктограми | [Media](../ForeverGuildHub/Media), `F.ui.font`, `H.symbol` |

[Samples.lua](../ForeverGuildHub/Samples.lua) містить приклади для перегляду макета. Перевірки ізоляції демонстраційних даних і локалізації є в `testGuildHub` у [smoke.lua](../tests/smoke.lua).

## Рейди та вішліст

My Character → Export Wish List відкриває CSV поточного переглянутого персонажа. У [UI.lua](../ForeverGuildHub/UI.lua) функція F.wishlistCSV формує рядки за пріоритетом, слотом та ID. Функція exportWishlist виділяє текст для Ctrl+C. Кожен предмет потрапляє в експорт один раз. Колонки Raid і Boss містять джерела з каталогу. У межах рейду боси розділені комами, між рейдами використовується крапка з комою.

| Що бачить гравець | UI | Логіка та дані |
| --- | --- | --- |
| `/fgh`, кнопки вкладок, розміри, закриття | `F.toggle`, `build`, `selectTab` | [Core.lua](../ForeverGuildHub/Core.lua) → `SlashCmdList.FOREVERGUILDHUB` |
| Іконка біля мінікарти, перетягування | `F.createMinimapButton`, `position`, `drag` | `ForeverGuildHubDB.minimapAngle`. Якщо кнопку забрав MinimapButtonButton, він керує її розташуванням |
| Raid Browser, вибір рейду | `buildBrowser`, `selected`, `dropdown`, `picker` | [LootData.lua](../ForeverGuildHub/LootData.lua) → `F.raids`. Записи з `group=true` позначають додаткові списки луту |
| Пошук по всіх рейдах за назвою, ID або лінком | `buildBrowser` → `OnTextChanged`, `sources`, `order`, `results` | `indexNames`, `loadName`, `item` використовують англійські назви з клієнта або [Catalog.lua](../ForeverGuildHub/Catalog.lua). Один ID може мати кілька джерел |
| Клік на предмет, P1–P3, Clear, зміна руки, підтвердження заміни | `buildEditor`, `choose`, `dialog.redraw` | [Core.lua](../ForeverGuildHub/Core.lua) → `F.kind`, `F.slot`, `F.capacity`, `F.occupants`, `F.conflicts`, `F.assign` |
| My Character, модель, екіпіровка, ПКМ | `buildCharacter`, `change`, `F.showCharacter` | `F.slots` задає номери слотів. `viewed` визначає, чий запис показано |
| View boss demand, Shift-клік, результати пошуку | `buildBrowser` → `demand` → `F.showLoot` | Для луту боса Demand відкривається з вибраними рейдом і босом |
| Demand, рейд, бос, пошук предметів, список кандидатів | `buildLoot`, `searchItems`, `F.candidates` | Пошук за назвою або ID діє в межах вибраних рейду й боса. Current raid / Current group показує учасників зі збігом у wishlist, відсортованих за P1–P3 та ім’ям |
| Set Priority, Bank, фільтри токенів і слотів | `buildSets`, `tierLabel`, `page.filters` | [Core.lua](../ForeverGuildHub/Core.lua) → `F.scanTier`, `F.toggleBank`, `F.tierRow`, `F.tierRows` |
| Share in Chat, коротка чернетка, вибір каналу | `build` → `win.share` лише під час `F.locked()` | [Comms.lua](../ForeverGuildHub/Comms.lua) → `F.share`, `chatType`, `prepareShare`, `cancelShare`. На прийомі → `filter`, `click` |
| Dev, Test views, Exit test | [Developer.lua](../ForeverGuildHub/Developer.lua) → `F.toggleDeveloper`, `buildDeveloper`, `F.exitPreview` | Окремий фрейм `ForeverGuildHubDeveloper` у UIParent. Лише Test views явно відкриває `F.openTestView` |
| Kill boss, Random 3, Award loot, Undo award | `panel.start`, `panel.redraw` | [Developer.lua](../ForeverGuildHub/Developer.lua) → `setup`, `selectedItems`, `F.newPreview`, `sampleGear`, `award`. Kill boss викликає `L.simulate` |

## Окреме вікно Raid Loot

У [LootUI.lua](../ForeverGuildHub/LootUI.lua) шукай елементи вікна. У [Loot.lua](../ForeverGuildHub/Loot.lua) зберігаються дані. В обох модулях `L = F.Loot`.

| Дія | UI | Логіка |
| --- | --- | --- |
| Loot і `/fgh loot`, КД, бос, копія дропа | `L.open`, `choose`, `L.select`, `L.refresh` | `L.resolve`, `newBoss`, `collect`, `addDrop`, `L.rows` |
| Історія події | `L.openEvent`, `buildTableBody`, `paintTable`, `paintEvent` | `L.eventRun` звіряє рейд і КД. Вибір боса та дропа у вікні календаря зберігається окремо від `L.view` |
| Loot Table, Dismiss, розкладка | `L.offer`, `offerTable`, `arrange`, `L.showSurface` | Спочатку лише РЛ отримує запрошення. Dismiss закриває його. `L.open` створює таблицю на вимогу, `L.inspectActive` підтримує огляд у фоні |
| Вікна предметів, My answer, іконка Drop | `win.dropIcon`, `showCard`, `paintCard`, `L.prompt` | `L.canAnswer`, `L.vote`, `L.unusable`. Для Auto Pass вікно не створюється |
| Settings, `/fgh lootsettings` | `L.settings`, `paintSettings`, `arrange` | `L.canConfigure`, `L.toggleResponse`, `L.enabled`. Масштаб локальний. РЛ задає кнопки для наступних голосувань |
| Конверт, поле нотатки, NOTE і підказка | `envelope`, `showEditor`, `card.edit`, `row.letter` | `L.cleanNote`, `L.vote`, `record`, `votePackets`, `L.answerBatch`, `L.receive`. Нотатка належить рядку конкретної копії дропа |
| Roll, Give Loot, Confirm give | `win.roll`, `win.give`, `win.rows` | `L.live`, `L.leader`, `L.roll`, `L.candidate`, `L.give`, `L.received` |
| Start item, Start all, Send answers, Share rolls | `win.start`, `win.startAll`, `sync.send`, `win.shareRoll` | `L.canStart`, `L.start`, `publish`, `L.present`, `L.sendVotes`, `L.sendRoll`, `L.receive`. У Comms.lua шукай `F.lootDraft`, `prepareShare` |

**Спільні елементи UI.** Розміщення задають `place`, `panel`, `text`, `button`. За іконки й підказки відповідають `icon`, `setIcon`, `tipTarget`. Прокрутка всіх таблиць реалізована в `list`. Рядки перевикористовуються, тому в `draw` оновлюй також порожні поля, видимість, ID і підсвічування. `F.refresh` об’єднує виклики в один `render` на наступному кадрі.

## Ігрові події

Реєстрація й диспетчер подій розташовані наприкінці [Core.lua](../ForeverGuildHub/Core.lua). Події чату для ручного обміну реєструє окремо `F.startComms`.

| Подія | Шлях виконання | Що перевірити |
| --- | --- | --- |
| `UNIT_NAME_UPDATE` | `F.unitName` → `roster` | Повне ім’я після завантаження даних групи |
| `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` | `F.unitName`, `F.migrateLocalName`, `roster`, `equipmentChanged`, `F.scanTier`, `F.announceSoon` | Ініціалізація БД, склад групи, перший обмін |
| `GROUP_ROSTER_UPDATE`, `ZONE_CHANGED_NEW_AREA` | `roster`, `F.queueInspect`, `F.announceSoon` залежно від події | Група, вхід у рейд або зміна зони |
| `PLAYER_EQUIPMENT_CHANGED`, `BAG_UPDATE_DELAYED` | `equipmentChanged` або `F.scanTier` → `F.changed` | Чи оновились `updatedAt` і `pendingSync` |
| `CHAT_MSG_ADDON` | `F.receive` → `accept` або `acceptTier` | Версія, порядок пакетів, блокування зв’язку |
| `BOSS_KILL`, успішний `ENCOUNTER_END` | `L.events` → `kill` → `newBoss` | Повторні події одного вбивства зливаються. `UPDATE_INSTANCE_INFO` оновлює ID КД |
| `LOOT_OPENED`, `START_LOOT_ROLL` | `opened` або `startRoll` → `collect` → `L.offer` | Локальний збір для РЛ. Інші клієнти отримують лише оголошені копії через пакет P. `LOOT_SLOT_CLEARED` і `LOOT_CLOSED` скидають зв’язки зі слотами |
| `CHAT_MSG_LOOT`, `ENCOUNTER_LOOT_RECEIVED` | `lootChat` або обробник події → `F.recordLoot` | Позначки Acquired і Loot. Ці події фіксують отримувача |
| `INSPECT_READY` | `F.queueInspect` → `inspectTick` → `inspectReady` | GUID, відстань, бій, відкрите вікно Inspect. Результат зберігається в `F.inspected` |

## Якщо результат неочікуваний

- **Список босів порожній.** Перевір `L.view`, `L.run`, `L.history` і `L.events`. Вікно показує зафіксовані вбивства. Список усіх можливих босів є в Raid Browser.
- **Кандидат є в БД, але його не видно.** У `F.candidates` звір точний ID, повне ім’я, `F.roster` і перемикач `all`. У симуляції також перевір `F.preview.empty`.
- **Тест і реальний лут відрізняються.** Kill boss створює `F.newPreview` і викликає `L.simulate`. Реальний шлях проходить через `LOOT_OPENED` і читає слоти клієнта. Обидва шляхи використовують `F.recordLoot` для позначення отриманих речей.
