-- Who came, who did not, and when the raid leader is asked about it.
local E = dofile("tests/cases/raid-loot/lib-events.lua")
local L, R1, X, Y, Z = "Lena Leaderson", "Bohdan Ownerenko", "Petro Raiderchuk", "Olha Raiderova", "Taras Zelenko"
local RL = "Raid Leader"
local all = { L, X, Y, Z }
-- Every time a client opens the window by itself is noted down: c.asked = { {id, late} ... }.
local function watch(c)
    c.asked = {}
    c.F.guild.absent.show = function(id, late) table.insert(c.asked, { id = id, late = late and true or false }) end
end
local function statuses(c, id)
    local out = {}
    for _, e in ipairs(S.as(c, c.F.guild.view).events) do if e.id == id then for _, a in ipairs(e.sign) do out[a.name] = a.status end end end
    return out
end
-- X accepted and came, Y never answered and came, Z accepted and stayed home.
local function night(opts)
    opts = opts or {}
    local w = E.world({ people = { { L, 2, role = opts.role or RL }, { R1, 2, role = RL }, { X, 2 }, { Y, 2 }, { Z, 2 } } })
    local ev = S.eventBy(opts.owner and w[opts.owner] or w[L], "Night", { invites = all, from = 5, to = opts.to or 7200 }) -- answers close at the start
    for _, n in ipairs({ X, Z }) do S.as(w[n], w[n].F.guild.rsvp, { id = ev }, "Confirmed") end S.tick(5)
    for _, n in ipairs({ L, R1 }) do watch(w[n]) end
    local g = S.raid({ L, X, Y }, L) S.enter("The Barrow Deeps", nil, 3052)
    E.boss(w[L], 3491, "Chillhowl", 4711, X) S.tick(30)
    return w, ev, g
end
do
    local w, ev, g = night()
    local s = statuses(w.gm, ev)
    S.check("RS15-1", s[X] == "Confirmed" and s[Y] == "Showed up" and s[Z] == "Confirmed", "без відповіді, але на босі: Showed up; підтвердив і не був: поганий статус сам не ставиться")
    S.check("RS15-2", #w[L].asked == 0, "рейд триває: РЛа ні про що не питають")
    for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end S.tick(45)
    S.check("RS15-3", #w[L].asked == 1 and w[L].asked[1].id == ev and not w[L].asked[1].late and #w[R1].asked == 0, "група розійшлась: віконце лише в того, хто вів рейд (" .. #w[L].asked .. ")")
    S.tick(120)
    S.check("RS15-4", #w[L].asked == 1, "вдруге саме не вискакує")
    local names, open = S.as(w[L], w[L].F.guild.absent.list, ev)
    S.check("RS15-5", #names == 1 and names[1] == Z and open == 1, "у списку лише той, хто підтвердив і не був")
    S.as(w[L], w[L].F.guild.absent.mark, ev, Z, "No-show") S.tick(5)
    S.check("RS15-6", statuses(w.gm, ev)[Z] == "No-show" and statuses(w[X], ev)[Z] == "No-show", "Прогул видно всім")
    S.as(w[L], w[L].F.guild.absent.mark, ev, Z, "Agreed") S.tick(5)
    S.check("RS15-7", statuses(w.gm, ev)[Z] == "Agreed", "рішення можна змінити")
    S.as(w[X], w[X].F.guild.absent.mark, ev, Z, "No-show") S.tick(5)
    S.check("RS15-8", statuses(w.gm, ev)[Z] == "Agreed", "гравець без ролі нікого не позначить")
end
do -- the raid leader waits outside: only the event's own end closes the raid
    local w, ev, g = night({ to = 3600 })
    S.exit({ w[L] }) S.tick(1230)
    S.check("RS15-9", #w[L].asked == 0, "20 хв поза інстансом, але час івенту ще не минув: не питаємо")
    S.now = S.now + 2400 S.tick(45)
    S.check("RS15-10", #w[L].asked == 1, "час івенту минув: питаємо")
end
do -- Z comes for a later boss
    local w, ev, g = night()
    g.members[4] = Z w[Z].group = g S.changed(g) S.enter("The Barrow Deeps", { w[Z] }, 3052)
    E.boss(w[L], 3489, "Khalith the Dreadspinner", 4711, X, { 279496 }) S.tick(30)
    for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end S.tick(60)
    S.check("RS15-11", #w[L].asked == 0 and statuses(w.gm, ev)[Z] == "Confirmed", "прийшов на другого боса: питати немає про кого")
end
do -- the leader logs out inside and is back two days later
    local w, ev, g = night()
    S.logout(w[L]) for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end
    S.now = S.now + 600 S.reload(w[L]) watch(w[L]) S.tick(260)
    S.check("RS15-12", #w[L].asked == 0, "вийшов із гри й повернувся, коли час івенту ще не минув: не питаємо")
    S.logout(w[L]) S.now = S.now + 2 * 86400 S.reload(w[L]) watch(w[L]) S.tick(260)
    S.check("RS15-13", #w[L].asked == 1 and w[L].asked[1].late, "зайшов через два дні: віконце з назвою й датою рейду")
end
do -- a leader without a role: the owner of the event decides
    local w, ev, g = night({ role = "Raider", owner = R1, to = 3600 })
    for i = #g.members, 1, -1 do S.leave(g, g.members[i]) end S.tick(400)
    S.check("RS15-14", #w[L].asked == 0 and #w[R1].asked == 0, "рейд вів звичайний гравець: до кінця івенту власника не питають")
    S.now = S.now + 3600 S.tick(60)
    S.check("RS15-15", #w[R1].asked == 1 and w[R1].asked[1].late, "після кінця питають власника івенту")
end
