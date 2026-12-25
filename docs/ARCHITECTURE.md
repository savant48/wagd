# Архітектура ForeverGuild Hub

[Правила для агентів](../AGENTS.md) · [Карта функцій](FEATURES.md) · [Дані та протокол](DATA-AND-SYNC.md) · [Перевірка та реліз](TESTING.md)

Аддон призначено для WoW Forever. Поточну версію, Interface, SavedVariables і порядок завантаження визначає [ForeverGuildHub.toc](../ForeverGuildHub/ForeverGuildHub.toc). Усі Lua-файли з TOC отримують спільну приватну таблицю `F` через `...`. У таблиці нижче модулі наведено в порядку TOC.

| Модуль | Відповідальність |
| --- | --- |
| [Locale.lua](../ForeverGuildHub/Locale.lua) | Українські підписи, `F.T`, `F.caption`, оновлення підписів через `F.relabel` |
| [LootData.lua](../ForeverGuildHub/LootData.lua) | Рейди, боси, ID дропів, підказки слотів, токени та класові варіанти Tier 1 |
| [Catalog.lua](../ForeverGuildHub/Catalog.lua) | Англійські назви предметів, рівень і характеристики для браузера та експорту |
| [Samples.lua](../ForeverGuildHub/Samples.lua) | Приклади складу, подій, луту, професій і банку для демонстраційного UI |
| [Loot.lua](../ForeverGuildHub/Loot.lua) | `F.Loot`, історія КД, збір дропів, учасники, голосування, нотатки, рол і видача |
| [Core.lua](../ForeverGuildHub/Core.lua) | Вхід у гру, команди, міграція імен, склад групи, вішліст, Tier 1, інспекція і події отримання |
| [Comms.lua](../ForeverGuildHub/Comms.lua) | Маршрутизація addon-повідомлень, компактний обмін вішлістом і ручне надсилання через поле чату |
| [Developer.lua](../ForeverGuildHub_Dev/Developer.lua) | Окремий LoadOnDemand-аддон [ForeverGuildHub_Dev](../ForeverGuildHub_Dev/ForeverGuildHub_Dev.toc): панель `/fgh dev`, симуляція босів і відповідей, призначення луту. Дістає `F` з `_G.ForeverGuildHub` і реєструє `F.dev`; у релізному ZIP його немає |
| [FLBImport.lua](../ForeverGuildHub/FLBImport.lua) | Стоїть перед `UI.lua`. `F.flb`: опціональна інтеграція з Forever Leveling BiS (`## OptionalDeps`). Безпечний адаптер публічного API, побудова плану P1–P3, модалка прев'ю, пакетний запис і кеш бейджів апгрейду. `F.ui` та `F.hub` використовує лише під час виконання |
| [UI.lua](../ForeverGuildHub/UI.lua) | Головне вікно, Raid Browser, My Character, Demand, Set Priority, CSV та мінікарта. Тут створюється `F.ui` |
| [Hub.lua](../ForeverGuildHub/Hub.lua) | `F.hub`, оболонка, компонування, налаштування, чат, модалки, пули віджетів і прокрутка |
| [Sync.lua](../ForeverGuildHub/Sync.lua) | `F.guild`, гільдійний стан, сканування членства, права, вихідна черга та протокол FGH1 |
| [Live.lua](../ForeverGuildHub/Live.lua) | Проєкція гільдійних даних для UI, керування правами, RSVP, гільдчат і передача історії роздачі в календар |
| [Invites.lua](../ForeverGuildHub/Invites.lua) | `F.guild.invites`: автозбір рейду за подією. Маяк, черга інвайтів РЛа, миготливе віконце, whitelist-прийом, кнопки шапки й календаря |
| [Usury.lua](../ForeverGuildHub/Usury.lua) | `F.usury`: права домену `DEBTS`, стан боргу, підсумки, бейдж вкладки та весь UI «Лихварства» (`H.builders[6]`). Налаштування тепер `H.builders[7]` |
| [ErrorLog.lua](../ForeverGuildHub/ErrorLog.lua) | Стоїть першим у TOC і не залежить від інших модулів. `F.ErrorLog`, `F.captureError`, `F.showErrors`: ланцюжок `geterrorhandler`, журнал, звіт, аварійне вікно |
| [ErrorUI.lua](../ForeverGuildHub/ErrorUI.lua) | Рядок журналу в налаштуваннях, список помилок та експорт у стилі Хабу |
| [Theme.lua](../ForeverGuildHub/Theme.lua) | Стоїть перед `UI.lua`. `F.ThemeManager`: токени скінів `hybrid` (типовий) і `modern`, семантичні варіанти віджетів, скінери, переклад кольорів тексту. Єдине місце з кольорами фонів і рамок |
| [Collection.lua](../ForeverGuildHub/Collection.lua) | Збір рецептів, списки майстрів, знімки вкладок банку й перегляд гільдбанку |
| [Guild.lua](../ForeverGuildHub/Guild.lua) | Ростери, список членів гільдії, календар, форми подій та історія роздачі з календаря |
| [Trades.lua](../ForeverGuildHub/Trades.lua) | Інтерфейс професій, пошук рецептів і майстрів, демонстраційний банк |
| [LootUI.lua](../ForeverGuildHub/LootUI.lua) | Окреме вікно Raid Loot, картки відповідей і таблиця історії події |

## Вхід і режими

`events.PLAYER_LOGIN` готує поточного персонажа й SavedVariables, збирає групу, викликає `F.Loot.init`, `F.guild.init`, `F.guild.bind` і `F.startComms`, реєструє команди та створює кнопку мінікарти. `/fgh` відкриває головне вікно, `/fgh settings` його налаштування, `/fgh loot` окрему таблицю роздачі, `/fgh lootsettings` сторінку Settings, де РЛ бачить кнопки відповідей, `/fgh dev` симулятор.

`F` містить живий стан персонажа й поточної групи. `F.guild` обслуговує гільдію. `F.samples` постачає приклади для демонстраційних екранів. `F.preview` належить окремому запуску симулятора з власними спорядженням, вішлістами та історією. `F.openTestView` відкриває симульований Demand і зберігає попередні фільтри й перегляд для повернення.

## Компонування та оновлення UI

- `H.draw` розкладає шапку, навігацію, основну область і правий чат. `H.redraw` перемальовує поточний розділ через `H.builders`. `F.refresh` відкладає й об’єднує оновлення вішлісту, Dev і Raid Loot. `G.refresh` оновлює гільдійний UI та ранг у шапці.
- `F.fitMain` застосовує масштаб до головного вікна й компенсує зміщення точки прив’язки. Settings зберігає локальний вибір кнопок 65–115% з кроком 5%. Доступний простір може обмежити застосований масштаб. Вікна Raid Loot беруть той самий `uiScale` (`arrange` у `LootUI.lua`) і зменшуються, щоб уміститися на екрані. Стан «усі з кешу / поточна група» для Demand і Set Priority веде `syncScope` в `UI.lua`.
- `F.resizeRaids` розтягує Raid Browser, My Character, Demand і Set Priority: x та ширини множаться на відношення до базової ширини 984. Текст біля іконки позначають `pin(frame,anchor)` у `UI.lua`, щоб відступ не ріс. Списки `list()` (крім `fixedHeight`) створюють додаткові рядки, коли росте висота, і ховають зайві, коли вона зменшується. Локальні `page.resize` керують фонами Raid Browser та сіткою My Character. Фони мають закінчуватися до нижніх кнопок. У My Character модель стоїть між двома колонками слотів, знизу є окремий ряд зброї та Other.
- Розкладка одна для всіх скінів: лівий сайдбар (разом із Settings), шапка, горизонтальні вкладки банку. UI-модулі передають лише назву варіанта (`U.style(frame,"panel")`, `s:button(...,"primary")`) і не перевіряють тему. `F.ThemeManager.apply` перефарбовує зареєстровані віджети без зміни геометрії.
- Рядки `list` у `UI.lua` та віджети `Surface` у `Hub.lua` перевикористовуються. Оновлюй ID, видимість, підсвічування й обробники при повторному заповненні. `Surface:rows` у професіях малює лише видиму частину списку.

Проєктні специфікації в `new_features/`, мокапи та `foreverguild_hub_v0_8_3.md` фіксують попередні вимоги. Для поточної поведінки звіряй цей довідник із Lua та тестами. `ForeverWishlist/` і `ForeverWishlistBack/` містять старі прототипи за межами активного TOC.
