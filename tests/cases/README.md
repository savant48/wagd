# Тест-кейси RaidManagerForever

Кейси й наскрізні флови для версії 1.3.1. Доповнюють [Перевірку та реліз](../../docs/TESTING.md), де є докладні ручні інструкції.

| Файл | Про що |
| --- | --- |
| [01-window-settings.md](01-window-settings.md) | Вікно, Home, Settings, команди, журнал помилок |
| [02-raids-wishlist.md](02-raids-wishlist.md) | Raid Browser, вішліст, Demand, Gear Check, FLB, Share in Chat |
| [03-guild.md](03-guild.md) | Ростери, календар, Start invites, професії, банк, Usury, чат |
| [04-loot.md](04-loot.md) | Raid Loot, голосування, рол, видача |
| [05-sync-compat.md](05-sync-compat.md) | Обмін, права, локдаун, сумісність версій |
| [06-lfg-notifications.md](06-lfg-notifications.md) | Looking for Group, значки сповіщень |
| [07-summon.md](07-summon.md) | Summon у рейді |
| [08-quick-panel.md](08-quick-panel.md) | Віконце швидких дій |
| [09-mage-food.md](09-mage-food.md) | Вода й булки в мага |
| [flows.md](flows.md) | 13 наскрізних флоів |
| [sandbox/](sandbox/) | Проєкт і сценарії для wow-sandbox |
| [raid-loot/](raid-loot/README.md) | Стенд із кількох клієнтів для луту рейду |

## Як читати кейс

**П** — пріоритет: P0 — перед кожним релізом, P1 — коли зачеплено цю частину, P2 — коли є час.

**Де** — чим перевіряється:

| Позначка | Значення |
| --- | --- |
| `SB:fl02-wishlist` | Є сценарій wow-sandbox, що проходить цей кейс або його основну частину |
| `SB` | Можна прогнати в симуляторі, але сценарію ще немає |
| `Lua:smoke/testDemand` | Тему покриває наявний Lua-тест: файл із [tests/](../) і функція в ньому, якщо вона є |
| `Стенд:rs10` | Перевіряє [стенд із кількох клієнтів](raid-loot/README.md) |
| `Гра` | Потрібен справжній клієнт. Якщо поруч є інші позначки, вони перевіряють лише частину |

Підписи в кейсах англійські; українські — у [Locale.lua](../../RaidManagerForever/Locale.lua).

## Lua-тести

```powershell
python tests/run.py
```

## wow-sandbox

Проганяй лише сценарії, які зачіпає зміна (`run <назва>`); увесь набір — перед релізом або коли змінено спільний код.

Плагін запускає справжній код аддона в симуляторі клієнта Forever. Один раз на комп'ютер його ставить `setup.sh` зі скіла `wow-sandbox:wow-sandbox` (git, bun, LuaJIT, cargo, node, python). У Claude Code досить попросити «прожени tests/cases/sandbox у сендбоксі». Вручну, у Git Bash (`$S` — шлях до `scripts/sandbox.sh` плагіна):

```bash
cd tests/cases/sandbox
bash "$S" test --jobs 3          # усі сценарії, до двох хвилин; кожна гра бере до 700 МБ пам'яті
bash "$S" run fl02-wishlist      # один сценарій
bash "$S" ui                     # що зараз на екрані
bash "$S" shot --scene fl10-loot-dev/table --out table.png   # картинка збереженої сцени
bash "$S" check RaidManagerForever   # глобальні змінні, заблоковані дії
bash "$S" daemon stop            # зупинити симулятор
```

**Очікуваний результат:** усі сценарії проходять. Сценарії `rl…` (лут рейду) фіксують наявну поведінку: хибна позначена в них `FINDING`, список — у [звіті](../../reports/raid-loot/README.md). На випущеній 1.3.1 падає `fl15-usury-empty` (баг 1 нижче).

Щоб `fl13-flb` узяв справжній Forever Leveling BiS, зупини симулятор і передай шлях до аддона:

```bash
RMF_FLB="D:/blizz/World of Warcraft/_forever_/Interface/AddOns/ForeverLevelingBiS" bash "$S" test fl13-flb
```

### Що підставлено

Симулятор не знає гільдії, рейду й прізвищ. [guild.lua](sandbox/sim/plugins/guild.lua) підміняє ці виклики гри: гільдія з чотирьох персонажів, я — `Test Hero`, ГМ. Він також додає кроки для сценаріїв: `openAddon`, `nav`, `fill`, `record` і `receive` (пакет від гільдійця), `sentPackets`, `lockdown`, `formRaid`, `setRank`, `noErrors`.

[raid.lua](sandbox/sim/plugins/raid.lua) додає рейд: `raidOf`, `setLeader`, `enterRaid`, `lockout`, `bossDies`, `openLoot`, `receivesLoot`, `lootChat`, `voteFrom`, `startFrom`, `raidEvent`.

Тому симулятор **не доводить**: реальні права й ліміти гри, інвайти, Master Looter, банк, професії, чат спільноти, обмін двох клієнтів. Картинки намальовані симулятором: білі крапки на кутах кнопок і `[Item 279493]` замість назв — його особливості, не баги аддона.

### Новий сценарій

Файл `sandbox/sim/scenarios/<назва>.lua`; перший рядок — що проходить і ID кейсів. Клікай за видимим текстом. Допиши `SB:<назва>` у кейс. `bash "$S" docs` показує всі кроки.

## Знайдене під час прогону

Версія 1.3.1, 26.12.2026.

1. **Виправлено після 1.3.1: порожній Usury нічого не писав.** «No debt records found.» малювався, а `list:rows` одразу очищав список; те саме після пошуку без збігів. Тепер напис іде після `list:rows`. Сценарій `fl15-usury-empty`, Lua — `testUsuryDemo`.
2. **Перевірити в грі: віконце «Raid assembly» під головним вікном.** На екрані 1366×768 головне вікно закриває більшу його частину: обидва мають шар `DIALOG`, віконце не піднімається ([Invites.lua:279](../../RaidManagerForever/Invites.lua#L279)). Клік по Join у симуляторі проходить. Сцена `fl14-invite-overlap/popup`.
3. **Незручність: Create roster без назви мовчить.** Форма не каже, чого бракує, хоча про хибний час пише в чат.
4. **Зіпсований пакет гільдійця пише помилку в журнал отримувача** ([Sync.lua:151](../../RaidManagerForever/Sync.lua#L151)). Дані цілі, але якщо майбутня версія змінить стиснення, у старих клієнтів заповниться журнал.
5. **Незручність: без гільдії Usury відкриває форму боргу**, у якій нікого вибрати.
