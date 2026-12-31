return function(ctx,env)
local m,actors,write=ctx.mod,ctx.actors,ctx.write
local F,M,C=ctx.mods.NR_Family,ctx.mods.NR_Moon,ctx.mods.NR_Clans
local key,choose=env.key,env.choose
local a=actors[1]
local function gate() key("MoonGate") end
local function start()
    env.reset()
    local p=env.grant(a)
    m.focus=1
    gate()
    assert(m.moon.phase=="trace" and env.dialog().msg:find("300"))
    return p
end
local function fork()
    start()
    choose("Изучить след")
    assert(a.LingV==39700 and m.moon.phase=="fork")
end
local function rescue()
    fork()
    choose("Дать убежище")
    choose("Подтвердить")
    choose("Спасти сосуд")
    choose("Разорвать связь")
    assert(m.moon.seals==1 and m.moon.phase=="saved" and a.LingV==39100)
end
env.reset()
gate()
assert(m.moon.phase=="quiet" and env.message():find("взрослый"))
assert(C:Found(a,"Hyuga"))
local p=m.people[1]
p.clan.xp.Hyuga=99
gate()
assert(m.moon.phase=="quiet" and env.message():find("100"))
p.clan.xp.Hyuga=100
a.FightBody.IsFighting=true
gate()
assert(m.moon.phase=="quiet")
a.FightBody.IsFighting=false
ctx.tick(11)
assert(m.moon.phase=="trace")
gate()
assert(env.dialog().msg:find("бесплатный"))
local stale=env.dialog().cb
env.reload()
stale(0)
assert(m.moon.phase=="trace")
gate()
choose("Изучить след")
assert(m.moon.phase=="fork" and a.LingV==40000)
choose("Запечатать")
env.days(20)
env.reload()
gate()
assert(m.moon.phase=="sealed" and not m.moon.left)
choose("Вернуться")
choose("Изгнать обоих")
choose("Отмена")
assert(m.moon.phase=="fork")
gate()
choose("Изгнать обоих")
choose("Подтвердить")
env.reload()
assert(m.moon.phase=="expelled" and m.moon.shard and m.moon.seals==0)
assert(M:Choose("refuge") and not m.moon.left)
fork()
choose("Договор")
choose("Подтвердить")
env.reload()
assert(m.moon.pact and not m.moon.shard and not m.moon.founder and m.moon.seals==0)
write("Moon gate, Hyuga mastery and free inspection, loaded choices, seal, expulsion and pact passed")
start()
a.LingV=299
choose("Изучить след")
assert(m.moon.phase=="trace" and a.LingV==299)
a.LingV=900
gate()
local inspect=env.dialog().cb
choose("Изучить след")
inspect(0)
assert(a.LingV==600 and m.moon.phase=="fork")
choose("Дать убежище")
world={DayCount=4,DaySecond=0}
choose("Подтвердить")
world.DayCount=13
env.days(9)
assert(m.moon.left==1)
env.reload()
gate()
choose("Спасти сосуд")
local old=env.dialog().cb
world.DayCount=14
env.days(1)
old(1)
assert(m.moon.phase=="demand" and m.moon.seals==0 and a.LingV==600)
gate()
choose("Спасти сосуд")
a.LingV=599
choose("Разорвать связь")
assert(m.moon.seals==0 and a.LingV==599)
a.LingV=600
gate()
choose("Спасти сосуд")
local once=env.dialog().cb
choose("Разорвать связь")
once(1)
assert(m.moon.phase=="saved" and m.moon.seals==1 and a.LingV==0 and M:Rescue(1))
env.reload()
assert(m.moon.seals==1 and not m.moon.left)
write("Moon gate one-time inspection, ten days, delayed choice, capped payment and unique seal passed")
for _,failure in ipairs({"factory","reject","after","delay","uncertain","registered"}) do
    rescue()
    choose("Хранительница")
    env.mode(failure)
    local repeatAction=env.dialog().cb
    choose("Принять в секту")
    repeatAction(1)
    env.mode(nil)
    env.reload()
    if failure=="uncertain" then
        assert(m.moon.phase=="arriving" and not m.moon.founder and env.births()==0)
        assert(M:Recruit(1,2) and M:ConfirmArrival() and env.births()==0)
    else
        if failure=="factory" or failure=="reject" then
            assert(m.moon.phase=="saved" and env.births()==0)
            assert(not M:Recruit(1,2))
        elseif failure=="delay" then
            assert(m.moon.phase=="arriving" and m.moon.candidate==101)
            env.arrive()
            gate()
            choose("Проверить прибытие")
        end
        assert(m.moon.founder==101 and actors[101].sex==2 and env.births()==1,failure)
        assert(M:Recruit(1,2) and env.births()==1)
    end
end
write("New adult arrival, pre-registered NPC, delayed ID, native failure, late error and repeat protection passed")
rescue()
choose("Хранитель")
choose("Принять в секту")
assert(actors[101].features.NR_MoonOrigin and F:Person(101).otsutsuki==100)
assert(not next(C:Blood(actors[101])) and not m.people[101])
assert(not C:Found(a,"Otsutsuki"))
assert(not F:Person(1))
local h=assert(F:Create(1,101))
assert(F:Origin(h)==50)
key("FamilyBook")
choose("Пополнение")
assert(env.dialog().msg:find("50%",1,true))
choose("Подтвердить")
assert(h.pending.otsutsuki==50 and h.pending.lines.Uchiha and not h.pending.lines.Otsutsuki)
local saved=m:OnSave()
h=env.reload()
assert(h.pending.otsutsuki==50 and m.moon.founder==101)
env.days(30)
local kid=F:Person(102)
assert(kid.otsutsuki==50 and kid.blood and actors[102].features.NR_MoonOrigin)
assert(not m.people[102] and not actors[102].features.NR_Eye_Mangekyo)
key("FamilyBook")
choose("Дети и наставления")
assert(env.dialog().msg:find("Ооцуцуки 50%",1,true))
gate()
choose("Род Ооцуцуки")
assert(env.dialog().msg:find("100%",1,true) and env.dialog().msg:find("50%",1,true))
env.days(255)
actors[102]:ChangeRank(2)
local other=env.person(7,kid.sex==1 and 2 or 1)
other.features.NR_Blood_Hyuga=true
local second=assert(F:Create(102,other.ID))
assert(F:Plan(second))
assert(second.pending.otsutsuki==25 and second.pending.lines.Uchiha and second.pending.lines.Hyuga)
F:Person(7).otsutsuki=50
assert(F:Origin(second)==50 and second.pending.otsutsuki==25)
F:Person(7).otsutsuki=100
assert(F:Origin(second)==75)
F:Person(7).otsutsuki=0
kid.otsutsuki=6.25
assert(F:Origin(second)==3.125 and F:Share(3.125)=="3,125%")
env.days(30)
assert(F:Person(103).otsutsuki==25)
ctx.events.died(nil,actors[101])
assert(F:Person(101).dead and F:Person(101).otsutsuki==100 and M:Recruit(1,1))
F:Revived(actors[101])
assert(not F:Person(101).dead and F:Person(101).otsutsuki==100)
saved.moon=nil
saved.family.homes.h1.pending.otsutsuki=nil
m:OnLoad(saved)
assert(m.moon.phase=="quiet" and m.moon.seals==0)
env.days(30)
assert(not F:Person(104).otsutsuki and not actors[104].features.NR_MoonOrigin)
write("Family origin, 100/75/50/25/3.125 percent, mixed lines, death and unchanged legacy pregnancy passed")
dofile("tests/heir.lua")(ctx,env,rescue)
env.reset()
end
