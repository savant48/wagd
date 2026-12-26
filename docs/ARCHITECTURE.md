# Архітектура RaidManagerForever

[Правила для агентів](../AGENTS.md) · [Карта функцій](FEATURES.md) · [Дані та протокол](DATA-AND-SYNC.md) · [Перевірка та реліз](TESTING.md)

Аддон призначено для WoW Forever. Поточну версію, Interface, SavedVariables і порядок завантаження визначає [RaidManagerForever.toc](../RaidManagerForever/RaidManagerForever.toc). Усі Lua-файли з TOC отримують спільну приватну таблицю `F` через `...`. У таблиці нижче модулі наведено в порядку TOC.

| Модуль | Відповідальність |
| --- | --- |
| [Locale.lua](../RaidManagerForever/Locale.lua) | Українські підписи, `F.T`, `F.caption`, оновлення підписів через `F.relabel`. Ключ — англійський напис; де одне слово має два значення, один із них отримує власний ключ: «Back» — кнопка повернення («Назад»), `slot_back` — слот плаща (назви слотів лишаються англійськими: «Back»). До гравця інтерфейс звертається на «ви». Назву слота для екрана бери через `F.slotName(slot)` (у `text`/`button` передавай `F.slotKey(slot)`); `F.labels` не перекладається, його пише CSV-експорт |
| [LootData.lua](../RaidManagerForever/LootData.lua) | Рейди, боси, ID дропів, підказки слотів, токени та класові варіанти Tier 1; голови Оніксії та нагороди за квест (окремо від каталогу) |
| [Catalog.lua](../RaidManagerForever/Catalog.lua) | Англійські назви предметів, рівень і характеристики для браузера та експорту |
| [Samples.lua](../RaidManagerForever/Samples.lua) | Приклади складу, подій, луту, професій і банку для демонстраційного UI |
| [Loot.lua](../RaidManagerForever/Loot.lua) | `F.Loot`, історія КД, збір дропів, учасники, голосування, нотатки, рол і видача |
| [Core.lua](../RaidManagerForever/Core.lua) | Вхід у гру, команди, міграція імен, склад групи, вішліст, Tier 1, інспекція і події отримання |
| [Owned.lua](../RaidManagerForever/Owned.lua) | Одразу після `Core.lua`. `F.owned`: які трековані речі персонаж мав у сумках чи на собі (`F.me.got`), попередні позначки в інстансі, зняття після трейду, синхронізація після виходу з інста та правило галочки (`F.owned.has`). Власний фрейм подій |
| [Comms.lua](../RaidManagerForever/Comms.lua) | Маршрутизація addon-повідомлень, компактний обмін вішлістом і ручне надсилання через поле чату |
| [Developer.lua](../RaidManagerForever_Dev/Developer.lua) | Окремий LoadOnDemand-аддон [RaidManagerForever_Dev](../RaidManagerForever_Dev/RaidManagerForever_Dev.toc): панель `/rmf dev`, симуляція босів і відповідей, призначення луту. Дістає `F` з `_G.RaidManagerForever` і реєструє `F.dev`; у релізному ZIP його немає |
| [FLBImport.lua](../RaidManagerForever/FLBImport.lua) | Стоїть перед `UI.lua`. `F.flb`: опціональна інтеграція з Forever Leveling BiS (`## OptionalDeps`). Безпечний адаптер публічного API, побудова плану P1–P3, модалка прев'ю, пакетний запис і кеш бейджів апгрейду. `F.ui` та `F.hub` використовує лише під час виконання |
| [FLBSync.lua](../RaidManagerForever/FLBSync.lua) | Одразу після `FLBImport.lua`. `F.flbsync`: збережені налаштування імпорту, перевірка після зміни спорядження (пауза 3 с, не в бою), порівняння з вішлістом, значок і за кліком віконце підтвердження `RaidManagerForeverSyncPopup` |
| [UI.lua](../RaidManagerForever/UI.lua) | Головне вікно, Raid Browser, My Character, Demand, Set Priority, CSV та мінікарта (п’ята вкладка, Gear Check, — у `GearUI.lua`). Тут створюється `F.ui` |
| [Notify.lua](../RaidManagerForever/Notify.lua) | Одразу після `UI.lua`. `F.notify`: спільні значки сповіщень біля мінікарти. Власник щоразу віддає повний список ключів свого виду (`F.notify.set(kind,keys,info)`), модуль вирішує, чи блимати (новий ключ), що вже прочитано й де стоїть значок. Нічого не надсилає |
| [GearUI.lua](../RaidManagerForever/GearUI.lua) | Одразу після `Notify.lua`. `F.gear`: вкладка Gear Check, пошук гільдійців і модель; спорядження й побажання малює спільна з My Character `F.ui.paperDoll` (`options`: `name`, `draw`, `center`, `compact`). `F.ui` та `F.hub` використовує лише під час виконання |
| [Hub.lua](../RaidManagerForever/Hub.lua) | `F.hub`, оболонка, компонування, налаштування, чат, модалки, пули віджетів і прокрутка |
| [Sync.lua](../RaidManagerForever/Sync.lua) | `F.guild`, гільдійний стан, сканування членства, права, вихідна черга та протокол FGH1 |
| [Alts.lua](../RaidManagerForever/Alts.lua) | Перед `Live.lua`. Персонажі акаунта, мейн, поле `account` власного запису WISHLIST та групування альтів (`G.alts`) |
| [Live.lua](../RaidManagerForever/Live.lua) | Проєкція гільдійних даних для UI, керування правами, RSVP і передача історії роздачі в календар |
| [Chat.lua](../RaidManagerForever/Chat.lua) | Одразу після `Live.lua`. `F.chat`: права панель гільдії та ігрової спільноти, збереження історії в SavedVariables, злиття з історією клієнта (`C_Club`), перемикачі режиму, каналу й адресата, надсилання. Має власний фрейм подій `CLUB_*` |
| [Invites.lua](../RaidManagerForever/Invites.lua) | `F.guild.invites`: автозбір рейду за подією. Маяк і його повтор, черга інвайтів РЛа, миготливе віконце зі значком, whitelist-прийом, кнопки шапки й календаря |
| [Usury.lua](../RaidManagerForever/Usury.lua) | `F.usury`: права домену `DEBTS`, стан боргу, підсумки, бейдж вкладки та весь UI «Лихварства» (`H.builders[6]`). Налаштування тепер `H.builders[7]` |
| [LFG.lua](../RaidManagerForever/LFG.lua) | Після `Usury.lua`. `F.lfg` (`G.lfg`): гільдійний пошук групи — власне й чужі оголошення, склад з реальної групи, заявки, вкладка (`H.builders[8]`), ключі сповіщень (нові групи, заявки, відповіді), віконце `RaidManagerForeverLFGPopup` і зв’язок із пошуком груп гри. Власний фрейм подій; годинник — ланцюжок `C_Timer.After(1)`, який працює лише поки є оголошення чи заявки |
| [ErrorLog.lua](../RaidManagerForever/ErrorLog.lua) | Стоїть першим у TOC і не залежить від інших модулів. `F.ErrorLog`, `F.captureError`, `F.showErrors`: ланцюжок `geterrorhandler`, журнал, звіт, аварійне вікно |
| [ErrorUI.lua](../RaidManagerForever/ErrorUI.lua) | Рядок журналу в налаштуваннях, список помилок та експорт у стилі Хабу |
| [Theme.lua](../RaidManagerForever/Theme.lua) | Стоїть перед `UI.lua`. `F.ThemeManager`: токени скінів `hybrid` (типовий) і `modern`, семантичні варіанти віджетів, скінери, переклад кольорів тексту. Єдине місце з кольорами фонів і рамок |
| [Collection.lua](../RaidManagerForever/Collection.lua) | Збір рецептів, списки майстрів, знімки вкладок банку й перегляд гільдбанку |
| [Guild.lua](../RaidManagerForever/Guild.lua) | Ростери, список членів гільдії, календар, форми подій та історія роздачі з календаря |
| [Home.lua](../RaidManagerForever/Home.lua) | Одразу після `Guild.lua`. `F.home`: сторінка Home (`H.builders[9]`) — підрахунок статистики гільдії (`home.collect`), професії з даних гри (`home.gameProfessions`), кільцева діаграма класів і ряд прогресу ростерів. Нічого не зберігає й не надсилає |
| [Recipes.lua](../RaidManagerForever/Recipes.lua) | Стоїть перед `Trades.lua`. `F.recipes`: що гра знає про рецепт за ID (предмет, тип, слот, реагенти), відбір для фільтрів, тултіпи предмета й реагентів та їх розміщення |
| [Trades.lua](../RaidManagerForever/Trades.lua) | Інтерфейс професій, пошук рецептів і майстрів, демонстраційний банк |
| [LootUI.lua](../RaidManagerForever/LootUI.lua) | Окреме вікно Raid Loot, картки відповідей і таблиця історії події |

## Сервер feature request-ів

Тека [server/](../server/README.md) — окрема програма на ASP.NET Core (.NET 10) з PostgreSQL у Docker Compose. Вона не входить у ZIP аддона, не бере участі в синхронізації й не читає SavedVariables. Аддон з нею не спілкується: WoW не виконує HTTP-запитів і може лише показати URL для копіювання.

| Частина | Відповідальність |
| --- | --- |
| [Program.cs](../server/src/RmfRequests/Program.cs) | Складання застосунку, зняті ліміти розміру, cookie адміна, міграції при старті, `/admin/files/{id}`, `/health` |
| [Pages/](../server/src/RmfRequests/Pages) | Razor Pages: форма `/`, `/thanks/{id}`, `/features`, `/admin` |
| [Services/](../server/src/RmfRequests/Services) | Ліміт раз на 5 хвилин (`Submissions`, `ClientKeys`), перевірка типу файлів (`Uploads`), пароль (`AdminAuth`), тексти uk/en (`Text`) |
| [Data/](../server/src/RmfRequests/Data) | Модель EF Core і міграції |

## Вхід і режими

`events.PLAYER_LOGIN` готує поточного персонажа й SavedVariables, збирає групу, викликає `F.Loot.init`, `F.guild.init`, `F.guild.bind` і `F.startComms`, реєструє команди та створює кнопку мінікарти. `/rmf` відкриває головне вікно, `/rmf settings` його налаштування, `/rmf loot` окрему таблицю роздачі, `/rmf lootsettings` сторінку Settings, де РЛ бачить кнопки відповідей, `/rmf dev` симулятор.

`F` містить живий стан персонажа й поточної групи. `F.guild` обслуговує гільдію. `F.samples` постачає приклади для демонстраційних екранів. `F.preview` належить окремому запуску симулятора з власними спорядженням, вішлістами та історією. `F.openTestView` відкриває симульований Demand і зберігає попередні фільтри й перегляд для повернення.

## Компонування та оновлення UI

- `H.draw` розкладає шапку, навігацію, основну область і правий чат. `H.redraw` перемальовує поточний розділ через `H.builders`. `F.refresh` відкладає й об’єднує оновлення вішлісту, Dev і Raid Loot. `G.refresh` оновлює гільдійний UI, ранг у шапці та відкрите вікно рейд-лідерів (`G.picker`). Вікно, яке тимчасово щось змінило, ставить `H.onClose`: його викликають `H.close` і наступний `H.modal`.
- Лівий сайдбар малює лише вкладки, для яких `H.tabShown` істинна; `H.go` і `H.draw` переводять із прихованої на Raids & Wishlist.
- `F.fitMain` застосовує масштаб до головного вікна й компенсує зміщення точки прив’язки. Settings зберігає локальний вибір кнопок 65–115% з кроком 5%. Доступний простір може обмежити застосований масштаб. Вікна Raid Loot беруть той самий `uiScale` (`arrange` у `LootUI.lua`) і зменшуються, щоб уміститися на екрані. Вміст вкладок Rosters & Members і Calendar (`H.body`) `H.draw` малює ще на 5% меншим; шапка, меню й чат лишаються в масштабі вікна. Стан «усі з кешу / поточна група» для Demand і Set Priority веде `syncScope` в `UI.lua`.
- `F.resizeRaids` розтягує Raid Browser, My Character, Demand і Set Priority: x та ширини множаться на відношення до базової ширини 984. Текст біля іконки позначають `pin(frame,anchor)` у `UI.lua`, щоб відступ не ріс. Списки `list()` (крім `fixedHeight`) створюють додаткові рядки, коли росте висота, і ховають зайві, коли вона зменшується. Локальні `page.resize` керують фонами Raid Browser та сіткою My Character. Фони мають закінчуватися до нижніх кнопок. У My Character модель стоїть між двома колонками слотів, знизу є окремий ряд зброї та Other.
- Розкладка одна для всіх скінів: лівий сайдбар (разом із Settings), шапка, горизонтальні вкладки банку. UI-модулі передають лише назву варіанта (`U.style(frame,"panel")`, `s:button(...,"primary")`) і не перевіряють тему. `F.ThemeManager.apply` перефарбовує зареєстровані віджети без зміни геометрії.
- Рядки `list` у `UI.lua` та віджети `Surface` у `Hub.lua` перевикористовуються. Оновлюй ID, видимість, підсвічування й обробники при повторному заповненні. `Surface:rows` у професіях малює лише видиму частину списку. `H.filter` лишає поля вводу показаними заради фокуса, а після малювання ховає ті, яких нова сторінка не взяла.
- Перемальовування (`F.refresh`, `F.resizeRaids`) проходить і по прихованих вкладках, а `IsMouseOver` у клієнті перевіряє лише координати. Тому `list()` оновлює tooltip тільки для рядка, який отримав `OnEnter` від гри (`tipTarget` ставить `hovered`). Не показуй tooltip із коду за самим `IsMouseOver`.

## Заокруглення

Обов’язковий стиль для всіх екранів, зокрема нових. Малює `Theme.lua`: готового заокруглення в клієнті немає, тому фігура складається з плоских частин і дрібних текстур кутів із `Media/Round/` (`SetTextureSliceMargins` не використовується).

Радіуси в одиницях макета, до масштабу вікна (`ThemeManager.radius`):

| Елемент | Радіус |
| --- | --- |
| Кнопки, вкладки, поля, рядки, картки | 4, але не більше третини меншої сторони |
| Панелі й вікна від 600 × 300 | 6 |
| Тонкі (менша сторона до 6) і смуги прокрутки (`thin`) | половина меншої сторони |
| Іконки предметів | близько 3 (маска, десята частина сторони) |
| `header` | 6, лише верхні кути |
| `sidebar` / `dock` (панель чату) | 6, лише нижній лівий / нижній правий |

Радіус менший за 2 означає прямий кут, тому лінії-роздільники не змінюються.

- `ThemeManager.skin(frame,variant)` сам округлює фон, рамку, внутрішню рамку вікна, glow, смуги (accent, вкладка, підкреслення) і кам’яну текстуру та перераховує їх на `OnSizeChanged`. Набір кутів і фіксований радіус задаються у варіанті (`corners`, `round`).
- `ThemeManager.shape(frame,layer,inset,ring)` — для того, що не є варіантом: заливка чи рамка завтовшки 1 із `:SetColorTexture`, `:Show`, `:Hide`. Підсвітки hover/press/картки беруть `inset=1`, щоб не виходити за рамку.
- `ThemeManager.mask(owner,texture)` — іконка предмета. Без `CreateMaskTexture` іконка лишається квадратною.
- Поки клієнт не перезапущено після появи нових файлів у `Media/`, `ThemeManager.square` лишає всі кути прямими.
- Аварійне вікно помилок (`ErrorLog.lua`) навмисно не залежить від теми й лишається квадратним.

Проєктні специфікації в `new_features/`, мокапи та `foreverguild_hub_v0_8_3.md` фіксують попередні вимоги. Для поточної поведінки звіряй цей довідник із Lua та тестами. `ForeverWishlist/` і `ForeverWishlistBack/` містять старі прототипи за межами активного TOC.

Кнопки з одним знаком (`+`, `–`, `-`, `×`, `X`, `‹`, `›`) малюються лініями по центру (`F.ui.mark` в UI.lua), а не шрифтом; текст лишається на прихованому label. Колір задає `ThemeManager.skin`.
