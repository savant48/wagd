"""Builds html/ from the texts below: python site/build.py (needs Pillow).

A new picture: put renders/<name>-<uk|en>.png next to this file (drawn at 2x); it is cropped by C and
saved to html/img. Without it the picture already in html/img stays.
"""
import re,html,os
from PIL import Image
os.chdir(os.path.dirname(os.path.abspath(__file__)))
os.makedirs('html/img',exist_ok=True)
C={'calendar':None,'browser':(328,74,2004,884),'demand':(328,74,2004,880),'rosters':(328,74,2004,984),'board':None,'card1':None,'votes':None,'history':(0,0,1653,830),
'bonus':None,'quick':None,'askSummon':None,'summon':None,'water':None,'lfg':(328,74,2004,628),'prof':(328,74,2004,850),'usury':(328,74,2004,526),'home':(328,74,2004,756),'settings':(328,74,2004,912)}
dim={}
for n,c in C.items():
  for l in('uk','en'):
    new=f'renders/{n}-{l}.png';out=f'html/img/{n}-{l}.webp'
    if os.path.exists(new):
      i=Image.open(new).convert('RGB')
      (i.crop(c) if c else i).save(out,quality=88,method=6)
    with Image.open(out) as i:dim[n,l]=i.size
T={}
T['uk']=dict(name='Українська',sub='Версія 1.4.41 · читати близько 5 хвилин',
lead=['Аддон для гільдії у WoW Forever. Він збирає в одне вікно те, що зазвичай розкидано по Discord, таблицях і чату: хто йде в рейд, кому яка річ потрібна, хто що отримав і хто вміє скрафтити.','Дані передаються прямо в грі між тими, у кого стоїть аддон. Сайт чи реєстрація не потрібні. Що більше людей його поставить, то більше він покаже.'],
nav=['З чого почати','Функції','Команди','Питання'],
open='Відкрити вікно: `/rmf`, **Shift+J** або кнопка біля мінікарти. Мову міняють у **Налаштування** (Settings).',
starts=[('Рейдер',['Клікни своє ім’я вгорі вікна й вибери роль.','У **Рейди & Вішліст** познач потрібні речі: P1, P2 або P3.','У **Календар** натисни **Підтвердити** або **Відхилити** на рейдах, куди тебе кличуть.','У рейді відповідай на картки луту, які з’являться самі.']),
('Рейд-лідер',['Попроси офіцера або ГМа зробити тебе рейд-лідером в аддоні.','**Ростери & Склад** → **Створити ростер**: дні, час, люди.','Там само **Створити подію**: гравці побачать її в календарі.','За годину до рейду з’явиться **Почати збір**. На рейді ввімкни Master Loot.']),
('Офіцер і ГМ',['Попроси гільдію поставити аддон.','**Налаштування** → **Додати рейд-лідера**.','Якщо в гільдії кілька складів, признач їх рангам: **Склади гільдії**.','Час від часу відкривай банк гільдії та його вкладки: так інші бачать, що в ньому.'])],
secs=[
('wish','Рейди й вішліст',['Увесь лут рейдів за босами, з пошуком і фільтрами. Вибери одного чи кількох босів, і їхній лут буде одним списком. Кнопки P1–P3 кажуть, наскільки річ тобі потрібна: **P1** найкраща, **P2** покращення, **P3** не відмовлюся або офспек.','**Попит** (Demand) показує, хто ще хоче цю річ і з яким пріоритетом.','**Персонаж** (My Character) і **Огляд гіру** (Gear Check): одяг і побажання, свої та согильдійців.','Стоїть Forever Leveling BiS? Вішліст можна заповнити з нього.'],'Чужі побажання видно лише від тих, хто має аддон.',['browser','demand','slot:Тут буде кадр із гри: «Персонаж»']),
('rosters','Ростери',['Основний склад і заміна, розкладені по TANK, HEAL, MDD, RDD. Гравця перетягують мишкою: у потрібну комірку або просто на **Основний склад**, тоді роль візьметься з його профілю.','**Усі 10 / 20 / 40** ставить усі ростери цього розміру поруч. Людей можна переносити між ними.','Вільні місця видно одразу. «2×» означає, що людина вже є у двох ростерах.'],'Дивитися може кожен, міняти: рейд-лідер свої ростери (або свого складу), офіцер і ГМ будь-які. У бою склад не змінюється.',['rosters']),
('calendar','Календар і збір на рейд',['Кожен рейд має час, склад і відповіді: хто підтвердив, хто відмовився, хто мовчить.','**Почати збір** (Start invites) запускає лідер. Хто підтвердив, отримує віконце й заходить у рейд одним кліком.','Після рейду подія зберігає, хто прийшов і хто що отримав.'],'Подію створює рейд-лідер, офіцер або ГМ. Відповісти й зайти одним кліком можна лише з аддоном. Після початку рейду відповіді закриті.',['calendar@']),
('loot','Лут',['Лідер запускає голосування, і рейдери бачать картку речі. Відповіді: **Потрібно** (Need), **Покращення** (Upgrade), **Офспек** (Offspec), **Пас** (Pass). Можна додати нотатку.','Need доступний на речі, які в тебе P1. Сумки, рецепти й маунти може «нідити» кожен.','Лідер бачить усі відповіді, пріоритети й одяг в одній таблиці, кидає рол і видає річ.','Після ролу відповіді закриті. Помилились? **Заново** (Restart) починає голосування за річ ще раз, поки її не видали.','Минулі рейди: подія в календарі → **Таблиця луту**.'],'Працює з Master Loot. Голосують ті, хто має аддон. Роздає Master Looter; якщо в нього немає аддона, лідер рейду.',['card1','votes','history']),
('bonus','Бонус до ролу',['Лідер може дати гравцю плюс або мінус до ролу, наприклад за заміну чи запізнення.','Бали не згорають і рахуються окремо в кожному ростері.','Плюс вмикаєш сам: галочка на картці речі, на одну річ за раз. Мінус спрацьовує сам на першому ж ролі, де ти можеш виграти.'],'Дає рейд-лідер у ростерах, якими керує, офіцер або ГМ у будь-яких. Гравець бачить лише свої бали: `/rmf roll`.',['bonus']),
('raid','У рейді: швидкі дії, summon, вода',['**Швидкі дії**: маленька панель, що сама з’являється в рейді. Лут, бонус, summon, вода, а для лідера й асистентів ще перевірка готовності та відлік пулу.','**Summon**: просиш призов кнопкою, варлок бачить чергу й кличе наступного.','**Вода й булки**: замовляєш до 6 стаків. Коли маг поруч, аддон сам кладе їх у трейд, лишається натиснути Trade.','Без аддона теж можна попросити: `123` або `sum` у рейд-чат для призову, `вода` чи `булки` у чат групи для мага.'],'Потрібен варлок або маг з аддоном, який погодився приймати запити. Гільдія не потрібна. Summon працює лише в рейді й поза інстансом, вода ще й у звичайній групі. На полях бою вимкнено.',['quick','askSummon','summon','water']),
('lfg','Пошук групи',['Гільдійні групи в данжі: які ролі потрібні, коли старт, хто вже йде.','Записатися можна наперед. Лідер тисне **Записати** (Accept), і місце за тобою без інвайту.','За 10 хвилин до старту прийде нагадування, а лідер кличе всіх однією кнопкою.'],'Лише для своєї гільдії й лише данжі на 5 людей. Вкладка поки з позначкою beta.',['lfg']),
('tools','Професії, банк, борги',['**Професії**: хто в гільдії вміє потрібний рецепт. Одразу можна написати майстру.','**Кошик**: що докупити для крафту. Біля аукціону кожен реагент шукається одним кліком.','**Банк**: що лежить у банку гільдії, без походу до нього.','**Лихварство** (Usury): хто кому винен золото. Аддон лише записує борг, гроші передаєте самі.'],'Видно професії тих, хто ними поділився. Банк показано таким, яким його востаннє бачив хтось з аддоном. Борги бачить уся гільдія.',['prof','usury']),
('rest','Гільдія, сповіщення, налаштування',['**Головна**: класи, ролі, професії гільдії та прогрес ростерів по босах.','Список гільдії показує ролі, альтів і нотатки. Праворуч можна відкрити чат гільдії.','Про збір, призов, групу чи воду нагадає значок біля мінікарти зі звуком. Звуки й гучність міняються.','У **Налаштування**: 8 тем і редактор кольорів, шрифт, розмір тексту, звуки. Зайві вкладки можна сховати.'],'',['home','settings','slot:Тут буде кадр із гри: значки біля мінікарти'])],
need='Що треба знати',
cmdh=('Команда','Що робить'),
cmds=[('/rmf','Відкрити або закрити головне вікно'),('/rmf loot','Лут поточного рейду. Поза рейдом не відкривається'),('/rmf roll','Бонус до ролу: лідеру видати, рейдеру подивитися свій'),('/rmf bar','Панель швидких дій'),('/rmf summon','Призов: запит або черга варлока'),('/rmf water','Вода й булки: замовлення або черга мага'),('/rmf settings','Налаштування'),('/rmf lootsettings','Які кнопки відповідей є в голосуванні (для РЛ)'),('/rmf guide','Коротка екскурсія вікном'),('/rmf errors','Журнал помилок, щоб надіслати автору')],
faq=[('Чи працює, якщо аддон лише в мене?','Частково: каталог луту, вішліст, свій персонаж. Решта потребує аддона в інших.'),
('Чому я не бачу нових даних?','У бою та в інстансі гра може не пропускати повідомлення аддонів. Вони надішлються самі після виходу.'),
('У когось стара версія. Це погано?','Обмін працює, але нове стара версія бачить не завжди. Перед рейдом краще оновитися всім.'),
('Я закрив панель у рейді. Як повернути?','`/rmf bar` або правий клік по кнопці біля мінікарти.'),
('Чому Need сірий?','Ця річ у тебе не позначена як P1.'),
('Чи роздає аддон лут сам?','Ні. Він рахує відповіді й ролі, а кому віддати, вирішує й натискає людина.'),
('Після оновлення щось не так?','Повністю перезапусти гру, а не лише `/reload`: нові файли гра бачить тільки так.'),
('Є ідея або помилка?','**Налаштування** → **Запропонувати функцію** (Request Feature).')],
note='Кадри намальовано поза грою з даних самого аддона, іконки предметів справжні. Гільдія й персонажі вигадані.',zoom='Натисни на картинку, щоб збільшити.',close='Закрити',
alt=dict(calendar='Календар рейдів і відповіді гравців',browser='Каталог рейдів із пріоритетами P1–P3',demand='Хто хоче предмет',rosters='Ростер на 10 людей',board='Три ростери поруч',card1='Картка голосування за річ',votes='Таблиця відповідей лідера',history='Хто що отримав за рейд',bonus='Вікно бонусів до ролу',quick='Швидкі дії',askSummon='Запит на призов',summon='Черга варлока',water='Замовлення води',lfg='Пошук групи',prof='Хто вміє рецепт',usury='Борги',home='Головна сторінка гільдії',settings='Налаштування'))
T['en']=dict(name='English',sub='Version 1.4.41 · about a 5-minute read',
lead=['A guild addon for WoW Forever. It puts in one window what usually lives across Discord, spreadsheets and chat: who is raiding, who needs which item, who got what and who can craft it.','Data travels inside the game between people who have the addon. No website or sign-up. The more people install it, the more it can show.'],
nav=['Getting started','Features','Commands','Questions'],
open='Open the window: `/rmf`, **Shift+J** or the minimap button. Change the language in **Settings**.',
starts=[('Raider',['Click your name at the top of the window and pick your role.','In **Raids & Wishlist** mark the items you want: P1, P2 or P3.','In **Calendar** press **Confirm** or **Decline** on raids you are invited to.','In the raid, answer the loot cards that pop up.']),
('Raid leader',['Ask an officer or the GM to make you a raid leader in the addon.','**Rosters & Members** → **Create roster**: days, time, people.','Press **Create event** there: players will see it in the calendar.','An hour before the raid **Start invites** appears. Use Master Loot in the raid.']),
('Officer and GM',['Ask the guild to install the addon.','**Settings** → **Add raid leader**.','Several raid teams in the guild? Assign them to ranks in **Guild teams**.','Open the guild bank and its tabs now and then: that is how others see what is in it.'])],
secs=[
('wish','Raids and wishlist',['All raid loot by boss, with search and filters. Pick one boss or several to see their loot in one list. P1–P3 say how much you want an item: **P1** the best one, **P2** an upgrade, **P3** would not say no, or off spec.','**Demand** shows who else wants the item and at what priority.','**My Character** and **Gear Check**: gear and wishes, yours and your guildmates’.','Using Forever Leveling BiS? You can fill the wishlist from it.'],'You see wishes only from people who have the addon.',['browser','demand','slot:In-game picture goes here: My Character']),
('rosters','Rosters',['Core team and bench, sorted into TANK, HEAL, MDD, RDD. Drag a player with the mouse into a cell, or just onto **Core team**: the role then comes from their profile.','**All 10s / 20s / 40s** puts every roster of that size side by side, and you can move people between them.','Free places are easy to see. “2×” means the player is already in two rosters.'],'Anyone can look. Raid leaders change their own rosters (or their team’s), officers and the GM change any. Nothing changes during combat.',['rosters']),
('calendar','Calendar and raid invites',['Every raid has a time, a team and answers: who confirmed, who declined, who has not replied.','The leader presses **Start invites**. Everyone who confirmed gets a small window and joins in one click.','After the raid the event keeps who came and who got what.'],'Raid leaders, officers and the GM create events. Answering and one-click joining need the addon. Answers close when the raid starts.',['calendar@']),
('loot','Loot',['The leader starts the vote and raiders see a card for the item. Answers: **Need**, **Upgrade**, **Offspec**, **Pass**, plus a note if you like.','Need is open for items you marked P1. Bags, recipes and mounts can be needed by anyone.','The leader sees all answers, priorities and gear in one table, rolls and gives the item.','Answers close after the roll. Made a mistake? **Restart** runs the vote for that item again, as long as it has not been given.','Past raids: calendar event → **Loot Table**.'],'Works with Master Loot. People with the addon vote. The Master Looter hands out loot, or the raid leader if the Master Looter has no addon.',['card1','votes','history']),
('bonus','Roll bonus',['A leader can give a player a plus or a minus to the roll, for example for filling in or being late.','Points do not expire and are counted separately in each roster.','You switch a plus on yourself: a tick on the item card, one item at a time. A minus applies by itself on the first roll you could win.'],'Raid leaders give points in rosters they manage, officers and the GM in any. A player sees only their own: `/rmf roll`.',['bonus']),
('raid','In the raid: quick panel, summons, water',['**Quick panel**: a small panel that appears by itself in a raid. Loot, bonus, summon, water, and for the leader and assistants a ready check and pull timer.','**Summon**: ask with a button, the warlock sees the queue and calls the next one.','**Water and food**: order up to 6 stacks. When the mage is near, the addon puts them in the trade; you both just press Trade.','People without the addon can ask too: `123` or `sum` in raid chat for a summon, `water` or `food` in group chat for the mage.'],'Needs a warlock or mage with the addon who agreed to take requests. No guild needed. Summon works only in a raid group outside instances, water also in a party. Off in battlegrounds.',['quick','askSummon','summon','water']),
('lfg','Looking for Group',['Guild dungeon groups: which roles are needed, when it starts, who is going.','Sign up ahead of time. The leader presses **Accept** and the place is yours, no invite yet.','A reminder comes 10 minutes before the start, and the leader invites everyone with one button.'],'Your own guild only, and 5-player dungeons only. The tab is still marked beta.',['lfg']),
('tools','Professions, bank, debts',['**Professions**: who in the guild can make a recipe, with a button to message them.','**Cart**: what to buy for a craft. At the auction house one click searches for a reagent.','**Bank**: what is in the guild bank, without going there.','**Usury**: who owes gold to whom. The addon only keeps the record; you hand over the money yourselves.'],'You see professions of people who shared them. The bank is shown as someone with the addon last saw it. The whole guild can see debts.',['prof','usury']),
('rest','Guild, alerts, settings',['**Home**: classes, roles, guild professions and how far each roster has got.','The guild list shows roles, alts and notes. Guild chat opens on the right.','An icon by the minimap, with a sound, tells you about raid invites, summons, groups and water. You can change the sounds and volume.','In **Settings**: 8 themes and a colour editor, font, text size, sounds. Tabs you do not need can be hidden.'],'',['home','settings','slot:In-game picture goes here: icons by the minimap'])],
need='Good to know',
cmdh=('Command','What it does'),
cmds=[('/rmf','Open or close the main window'),('/rmf loot','Loot of the current raid. Does not open outside a raid'),('/rmf roll','Roll bonus: leaders give it, raiders see their own'),('/rmf bar','Quick panel'),('/rmf summon','Summons: your request or the warlock’s queue'),('/rmf water','Water and food: your order or the mage’s queue'),('/rmf settings','Settings'),('/rmf lootsettings','Which answer buttons the vote has (raid leader)'),('/rmf guide','A short tour of the window'),('/rmf errors','Error log to send to the author')],
faq=[('Does it work if only I have it?','Partly: the loot catalogue, your wishlist and your own character. The rest needs other people with the addon.'),
('Why don’t I see new data?','In combat and in instances the game may hold back addon messages. They are sent by themselves once you leave.'),
('Someone has an older version. Is that bad?','Sharing still works, but an older version does not always show the new things. Before a raid it is best if everyone updates.'),
('I closed the panel in a raid. How do I get it back?','`/rmf bar` or right-click the minimap button.'),
('Why is Need greyed out?','You have not marked that item P1.'),
('Does the addon hand out loot by itself?','No. It counts answers and rolls; a person decides and presses the button.'),
('Something is off after an update?','Restart the game fully, not just `/reload`: that is the only way the game sees new files.'),
('Got an idea or found a bug?','**Settings** → **Request Feature**.')],
note='The pictures are drawn outside the game from the addon’s own data, with the game’s real item icons. The guild and characters are made up.',zoom='Tap a picture to enlarge it.',close='Close',
alt=dict(calendar='Raid calendar with player answers',browser='Raid browser with P1–P3 priorities',demand='Who wants an item',rosters='A 10-player roster',board='Three rosters side by side',card1='Loot vote card',votes='The leader’s table of answers',history='Who got what in a raid',bonus='Roll bonus window',quick='Quick panel',askSummon='Summon request',summon='The warlock’s queue',water='Water order',lfg='Looking for Group',prof='Who knows a recipe',usury='Debts',home='Guild home page',settings='Settings'))
def f(t):
  t=html.escape(t,quote=False);t=re.sub(r'\*\*(.+?)\*\*',r'<b>\1</b>',t);return re.sub(r'`(.+?)`',r'<code>\1</code>',t)
def pic(n,l,t,first=False):
  if n.startswith('slot:'):return '' # a place kept for a picture from the game
  n=n.rstrip('@');w,h=dim[n,l]
  return f'<button class="shot" style="max-width:{round(w/1.45)}px"><img src="img/{n}-{l}.webp" width="{w}" height="{h}" alt="{t["alt"][n]}"{"" if first else " loading=lazy"}></button>'
CF='https://www.curseforge.com/wow/addons/raidmanagerforever'
T['uk']['get']='Завантажити з CurseForge';T['en']['get']='Download from CurseForge'
def page(l,t):
  o=f'<div class="lang" lang="{l}" id="{l}"{"" if l=="uk" else " hidden"}>'
  o+=f'<header><div class="in hero"><div><h1>RaidManager<wbr>Forever</h1>'+''.join(f'<p>{f(p)}</p>' for p in t['lead'])+f'<p class="cf"><a href="{CF}" target="_blank" rel="noopener">{t["get"]}</a></p><p class="sub">{t["sub"]}</p></div>{pic("board",l,t,True)}</div></header>'
  ids=['start','features','commands','faq']
  o+='<nav><div class="in scroll">'+''.join(f'<a href="#{i}-{l}">{n}</a>' for i,n in zip(ids,t['nav']))+'</div></nav><main>'
  o+=f'<section class="in" id="start-{l}"><h2>{t["nav"][0]}</h2><p>{f(t["open"])}</p><div class="three">'+''.join(f'<div><h3>{r}</h3><ol>'+''.join(f'<li>{f(x)}</li>' for x in s)+'</ol></div>' for r,s in t['starts'])+'</div></section>'
  o+=f'<section class="in" id="features-{l}"><h2>{t["nav"][1]}</h2><p class="scroll jump">'+''.join(f'<a href="#{s[0]}-{l}">{s[1]}</a>' for s in t['secs'])+f'</p><p class="sub">{t["zoom"]} {t["note"]}</p></section>'
  for i,(k,h,ls,need,ps) in enumerate(t['secs']):
    ps=[p for p in ps if p!='board']if False else ps
    small=k in('bonus','raid')
    o+=f'<section class="feat{" small" if small else ""}" id="{k}-{l}"><div class="in"><div class="txt"><h3>{h}</h3><ul>'+''.join(f'<li>{f(x)}</li>' for x in ls)+'</ul>'+(f'<p class="need"><b>{t["need"]}.</b> {f(need)}</p>' if need else '')+f'</div><div class="pics">'+''.join(pic(p,l,t) for p in ps)+'</div></div></section>'
  o+=f'<section class="in" id="commands-{l}"><h2>{t["nav"][2]}</h2><table><thead><tr><th>{t["cmdh"][0]}<th>{t["cmdh"][1]}</thead><tbody>'+''.join(f'<tr><td><code>{a}</code><td>{f(b)}' for a,b in t['cmds'])+'</tbody></table></section>'
  o+=f'<section class="in" id="faq-{l}"><h2>{t["nav"][3]}</h2><dl>'+''.join(f'<div><dt>{f(a)}</dt><dd>{f(b)}</dd></div>' for a,b in t['faq'])+'</dl></section>'
  return o+'</main></div>'
css=open('style.css',encoding='utf-8').read();js=open('app.js',encoding='utf-8').read()
open('html/index.html','w',encoding='utf-8',newline='\n').write(f'''<!DOCTYPE html><html lang="uk"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>RaidManagerForever: огляд</title>
<meta name="description" content="RaidManagerForever: аддон для гільдії у WoW Forever. Ростери, календар, лут, вішліст.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;700&family=Philosopher:wght@700&display=swap"><style>{css}</style></head><body>
<div class="top"><div class="in"><button id="b-uk" data-l="uk" aria-pressed="true">Українська</button><button id="b-en" data-l="en" aria-pressed="false">English</button></div></div>
{page('uk',T['uk'])}{page('en',T['en'])}<dialog id="big"><button id="shut">✕</button><div class="scroll"><img alt=""></div></dialog><script>{js}</script></body></html>''')
