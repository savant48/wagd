# Raid Loot, відповіді, рол, видача

[Як читати кейси](README.md)

`SB:fl10-loot-dev` працює на симуляції модуля Dev: перевіряє вікна й стани, але не справжній лут, Master Looter і чужі клієнти.

| ID | П | Де | Кроки й дані | Очікувано |
| --- | --- | --- | --- | --- |
| LOOT-01 | P1 | SB:fl11-share | `/rmf loot` без жодного вбивства | «No kills recorded yet…», «No recorded raids», кнопок видачі немає |
| LOOT-02 | P0 | SB:fl10-loot-dev · Lua:smoke/testRaidLoot | Random 3 → Kill boss → Loot Table | Бос, три дропи, кандидати з Wish; у симуляції напис SIMULATION |
| LOOT-03 | P0 | SB:fl10-loot-dev · Lua:smoke/testVoteGrid | Start item, Start all; Re-roll / Simulate votes | Лічильник відповідей росте, порядок: відповідь → P → рол → ім'я |
| LOOT-04 | P0 | SB:fl10-loot-dev · Lua:smoke | Award loot, Undo award | Отримане видно в списку, скасування повертає стан |
| LOOT-05 | P0 | SB:fl10-loot-dev · Lua:smoke | View as: Raider; предмет без побажання | Need неактивна з «Need requires a wishlist priority», решта працює |
| LOOT-06 | P0 | SB:fl10-loot-dev · Lua:smoke/testDeveloper | Exit test | Симуляція зникла, у мережу про лут нічого не пішло, справжня історія ціла |
| LOOT-07 | P1 | SB · Lua:smoke/testVoteGrid | 10+ дропів, 40 гравців, вузький екран; X і Dismiss | Картки в межах екрана, закрите можна відкрити через Loot Table |
| LOOT-08 | P2 | SB · Lua:smoke | Два однакові токени (+ Copy) | Окремі рядки дропа з окремими відповідями й отримувачами |
| LOOT-09 | P0 | Гра · Lua:smoke | Справжній бос, РЛ — Master Looter: Start item, відповіді двох клієнтів, Give Loot → Confirm give | Річ видано вибраному, запис з'явився після чату луту |
| LOOT-10 | P0 | Lua:smoke · Гра | Give Loot: без вибору; не Master Looter; вікно боса закрите; гравець поза зоною | «Select a player», «Requires Master Looter», «Open the boss loot», «Not a loot candidate» |
| LOOT-11 | P0 | Lua:smoke · Гра | Видача без підтвердження 8 с | «No loot receipt. Verify the recipient.», річ не позначена виданою |
| LOOT-12 | P0 | Гра · Lua:smoke | Lockdown під час роздачі | Чернетка `!FWL2:` у чаті, лічильник Send n/m, після Enter відповідь у РЛа |
| LOOT-13 | P1 | Lua:smoke | Start all, коли пакет понад 245 байт | «Too many drops. Start individual items.» |
| LOOT-14 | P1 | SB · Lua:smoke | Нотатка 150 байт кирилицею, `\|`, перенесення рядка | Обрізано по літері, коди не спрацьовують |
| LOOT-15 | P0 | Lua:smoke · Lua:live | Пакети: не з рейду, старші за 12 год, на 60+ с у майбутньому, ролі з іншим складом | Відкинуто мовчки |
| LOOT-16 | P1 | Гра · Lua:live | `/reload` РЛа посеред голосування | Відповіді й роли відновлено, повторно голосувати не треба |
| LOOT-17 | P1 | Гра · Lua:live | Finish Distribution, історія через Raid ID | Історія в гільдії однакова, повторне завершення її не дублює |
| LOOT-18 | P1 | Гра | Голова Оніксії в роздачі | Нагорода й «Head received» / «Reward owned» у Wish |
