# RaidManagerForever: сервер feature request-ів

Маленький сайт, куди гравці надсилають ідеї зі скріншотами. ASP.NET Core (.NET 10), Razor Pages, PostgreSQL 18, Docker Compose. У ZIP аддона ця тека не входить.

| Адреса | Що там | Доступ |
| --- | --- | --- |
| `/` | Форма: заголовок 5–120, опис 20–5000, до 10 скріншотів PNG/JPEG/WebP | усі |
| `/features`, `/features/{номер}` | Усі запити, статуси, пошук; без скріншотів | усі |
| `/admin` | Список, скріншоти, зміна статусу, видалення | пароль |
| `/addon.zip` | Свіжа версія аддона з GitHub; кнопка **Завантажити аддон** у хедері всіх сторінок | усі |
| `/health` | `ok`, якщо доступна база | усі |

Мова сторінки: `?lang=uk` або `?lang=en`; параметр `v` (версія аддона) сервер ігнорує.

**Пароль адміна задає перший, хто відкриє `/admin`.** Зробіть це одразу після першого запуску.

## Архів аддона

Сервер бере гілку `master` публічного репозиторію [savant48/wagd](https://github.com/savant48/wagd) (тобто лише запушене) і віддає `RaidManagerForever-<версія з TOC>.zip`, готовий для `Interface/AddOns`. Склад як у `pack_curseforge.py`: TOC, файли з нього та рядки `"Media/…"` зі скрипта. Скрипт лише читається, не запускається; якщо зміниться спосіб, яким він задає файли поза TOC, онови [AddonPackage.cs](src/RmfRequests/Services/AddonPackage.cs).

GitHub перевіряється не частіше разу на хвилину, і лише коли хтось качає; новий коміт завантажується один раз. Коли GitHub недоступний або в коміті бракує файлу, віддається останній зібраний архів, а якщо його ще немає — відповідь 503. Інший репозиторій чи гілка: змінні `Addon__Repository` та `Addon__Branch` у `environment` сервісу `web`.

## Запуск

На домашньому сервері аддона: `http://savantcloud.duckdns.org:8090` (у локальній мережі також `http://192.168.50.181:8090`), файли в `/home/server/docker/rmf-requests`.

З нуля на будь-якій машині з Docker, з теки `server/`:

```powershell
Copy-Item .env.example .env   # і задайте POSTGRES_PASSWORD
docker compose up -d --build
```

## Оновлення на домашньому сервері

З кореня репозиторію (скрипт копіює джерела, перебудовує образ і чекає на healthcheck; `.env` і дані лишаються):

```powershell
powershell -ExecutionPolicy Bypass -File server/deploy.ps1
```

Міграції бази застосовуються під час старту. Нову міграцію створюють з `server/`:

```powershell
dotnet tool restore
dotnet ef migrations add Name --project src/RmfRequests -o Data/Migrations
```

## Налаштування (`.env`)

| Змінна | Типово | Що це |
| --- | --- | --- |
| `POSTGRES_PASSWORD` | обов'язкова | пароль бази; літери й цифри, без `;` і лапок. Зміна після першого запуску потребує `ALTER USER` у базі |
| `WEB_PORT` | `8090` | порт сайту на хості (у контейнері 8080) |
| `WEB_BIND` | `0.0.0.0` | адреса, на якій слухає сайт |
| `DB_PORT` | `5442` | порт PostgreSQL, лише на `127.0.0.1` (у контейнері 5432) |

## Дані

Named volumes: `rmf-requests_db-data` (база) та `rmf-requests_app-data` (`uploads/` зі скріншотами, `keys/` для cookie, `tmp/` для завантажень у процесі, `addon/` з кешем архіву аддона, його копіювати не треба). `docker compose down` їх лишає, `down -v` **видаляє**.

### Резервна копія

На сервері, у теці проєкту. Щоб база й файли відповідали одне одному, спочатку зупиніть сайт.

```bash
mkdir -p backup
docker compose stop web
docker compose exec -T db pg_dump -U rmf -d rmf --clean --if-exists > backup/db.sql
docker compose run --rm --no-deps -T --entrypoint tar web -C /data -czf - uploads keys > backup/files.tar.gz
docker compose start web
```

### Відновлення

```bash
docker compose up -d --wait db
docker compose stop web
docker compose exec -T db psql -U rmf -d rmf -v ON_ERROR_STOP=1 < backup/db.sql
docker compose run --rm --no-deps -T --entrypoint tar web -C /data -xzf - < backup/files.tar.gz
docker compose up -d --wait
```

### Скинути пароль адміна

```bash
docker compose exec db psql -U rmf -d rmf -c 'DELETE FROM "AdminSecrets";'
```

Наступний, хто відкриє `/admin`, задасть новий. Старі сесії адміна перестають діяти.

## Обмеження та захист

- Один запит на людину раз на 5 хвилин. Людина визначається за IP; якщо видно лише шлюз Docker або loopback, за cookie браузера (її можна скинути).
- Розмір файлів і запиту не обмежений: великі завантаження пишуться на диск, тож стежте за вільним місцем.
- Тип файлу визначається за вмістом, файли лежать під випадковими іменами поза `wwwroot` і віддаються лише адміну.
- З'єднання HTTP без шифрування: пароль адміна йде мережею відкрито. Це прийнятно лише в домашній мережі.

## Автоматична оцінка запитів

[agent.py](agent.py) раз на годину запускається cron-ом на домашньому сервері, працює й тоді, коли ПК вимкнений. На кожен новий запит (не більше трьох за запуск) він відкриває в tmux сесію Claude з Remote Control у plan mode: вона перевіряє дубль, оцінює запит і чекає відповіді в застосунку Claude. Якщо нового немає, скрипт мовчить.

Один раз на сервері: встановити Claude Code (`curl -fsSL https://claude.ai/install.sh | bash`), клонувати репозиторій у `~/WLForever`, запустити там `claude`, увійти через `/login`, підтвердити довіру теці й увімкнути push у `/config`. Потім `crontab -e`:

```text
17 * * * * cd $HOME/WLForever && python3 server/agent.py >>$HOME/rmf-agent.log 2>&1
```

Сесії працюють від користувача `server`, який має доступ до Docker, а текст запитів пишуть сторонні люди: підтверджуйте команди лише прочитавши їх. Після перезавантаження сервера відкрита tmux-сесія зникає; щоб запит узяли знову, видаліть `.work/requests/started/ID`.

## Адреса в аддоні

Кнопка **Request Feature** показує посилання з константи `REQUEST_SERVER` у [Hub.lua](../RaidManagerForever/Hub.lua): `http://savantcloud.duckdns.org:8090`.

## Доступ для гільдії з інтернету

Аддон веде на динамічний DNS `savantcloud.duckdns.org`, порт 8090. Проброс порту на роутері в репозиторії не налаштовується. Захист для відкритого доступу в коді ще не зроблено, потрібні:

1. reverse proxy з HTTPS перед портом 8090 чи тунель на кшталт Cloudflare Tunnel;
2. `WEB_BIND=127.0.0.1`, щоб повз proxy ніхто не заходив;
3. обробка `X-Forwarded-For` і `X-Forwarded-Proto` в `Program.cs` лише від довіреного proxy, інакше ліміт за IP стане спільним, а cookie не матиме `Secure`;
4. обмеження розміру запиту та захист входу в `/admin` від перебору;
5. пароль адміна, заданий **до** відкриття доступу.

Після переходу на HTTPS зміни адресу в `REQUEST_SERVER`.

## Тести

```powershell
dotnet test server
```

Типово вони працюють на SQLite і не потребують нічого, крім .NET 10 SDK. Щоб прогнати їх на PostgreSQL, задайте рядок підключення без `Database` (кожен тест створює й видаляє власну базу):

```powershell
$env:RMF_TEST_DB = 'Host=127.0.0.1;Port=5442;Username=rmf;Password=<пароль>'
dotnet test server
```
