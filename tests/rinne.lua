return function(ctx,env)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local R,E,G=ctx.mods.NR_Rinne,ctx.mods.NR_Elements,ctx.mods.NR_SenjuGift
local key,days,choose,reset=env.key,env.days,env.choose,env.reset
local a,b,doctor=actors[1],actors[2],actors[5]
local function menu(target) key("RinneMenu",target) end
local function near(a,b) assert(math.abs(a-b)<0.00001,tostring(a).." vs "..tostring(b)) end
local function reload()
    env.reload()
    local p=m.people[1]
    return p,p.rinne
end
local function eternal(n)
    local p=env.grant(n)
    p.mastery=100
    key("Awaken",n)
    key("Doctor",doctor)
    key("Inherit",n)
    ctx.mods.NR_Clinic:Choice(n,"accept")
    assert(p.iris.eternal and not p.active and m.focus==n.ID)
    return p
end
local function prepare(n)
    local p=eternal(n)
    E:Select(n)
    p.iris.xp=160
    for _,k in ipairs(E.order) do p.elements.xp[k]=100 end
    for i,k in ipairs(E.order) do
        for j=i+1,5 do
            p.elements.first,p.elements.second=k,E.order[j]
            assert(E:Create(n,p,E:Pair(k,E.order[j])))
        end
    end
    return p
end
local function trial(label)
    menu()
    choose(label)
    choose("Принять")
end
local function activeOnly(i)
    for k=1,5 do assert((not not a.features["NR_Rinne_"..k])==(i==k)) end
    assert(not a.features.NR_Gaze_4)
    if i then assert(not a.features.NR_Gaze_5) end
end
reset()
menu()
assert(env.message():find("Вечного"))
local p=env.grant(a)
key("Awaken",a)
menu()
assert(not p.rinne)
reset()
p=prepare(a)
local original=p.iris
local save=m:OnSave()
save.senjuGifts=nil
m:OnLoad(save)
p=m.people[1]
assert(not p.rinne and not next(m.senjuGifts))
menu()
local r=p.rinne
assert(r.stage==0 and env.dialog().msg:find("250"))
choose("Закрыть")
p.iris.borrowed=true
assert(R:Gate(a,p,"peace"))
p.iris.borrowed=nil
p.iris.xp=159
assert(R:Gate(a,p,"peace"):find("Сусаноо"))
p.iris.xp=160
p.elements.xp.earth=99
assert(R:Gate(a,p,"peace"):find("Земля"))
p.elements.xp.earth=100
p.elements.known.wind_water=nil
assert(R:Gate(a,p,"peace"):find("Лёд"))
p.elements.known.wind_water=true
assert(not R:Gate(a,p,"peace"))
menu()
choose("Мирный путь")
days(20)
a.FightBody.IsFighting=true
days(5)
a.FightBody.IsFighting=false
key("Toggle")
tick(3)
key("Toggle")
near(r.days.peace,20)
menu()
choose("Остановить")
days(20)
p,r=reload()
near(r.days.peace,20)
menu()
choose("Продолжить")
days(229)
p,r=reload()
assert(not R:Ready(r,"peace") and not R:Challenge(a,p,"peace") and r.practice)
tick(599)
assert(not R:Ready(r,"peace"))
tick(1)
assert(R:Ready(r,"peace") and not r.practice and r.stage==0)
-- The setting can change without rewriting saved progress.
R.days.peace=260
assert(not R:Ready(r,"peace") and r.days.peace==250)
R.days.peace=250
local oldQi=a.LingV
a.LingV=599
trial("Испытание")
assert(not r.trial and a.LingV==599)
a.LingV=oldQi
trial("Испытание")
tick(10)
a.FightBody.IsFighting=true
tick(1)
a.FightBody.IsFighting=false
assert(not r.trial and r.days.peace==250 and a.LingV==oldQi-50)
trial("Испытание")
key("Toggle")
key("Toggle")
assert(not r.trial)
trial("Испытание")
tick(21)
p,r=reload()
assert(r.trial==21 and a.LingV==oldQi-160)
m:OnStep(39)
assert(r.stage==1 and r.selected and not p.active and a.LingV==oldQi-650)
assert(a.features.NR_Rinnegan and not r.trial and not R:Challenge(a,p,"peace"))
assert(not save.people.npc1.rinne and p.iris.legacy.skill==original.legacy.skill)
key("RinneCard")
assert(env.message():find("Пробуждение"))
write("0.5 migration, full peaceful path at 250 days, activity gates, interrupted trial, exact qi and loading mid-wave passed")

key("Toggle")
activeOnly(1)
oldQi=a.LingV
tick(1)
near(oldQi-a.LingV,12)
near(r.xp,0.2)
key("Armor")
assert(p.iris.armor>0 and a.features.NR_Susanoo_5)
local armor,cd=p.iris.armor,p.iris.armorCD
key("RinneSwitch")
activeOnly(nil)
assert(a.features.NR_Gaze_5 and a.features.NR_Susanoo_5 and p.active)
key("RinneSwitch")
assert(p.iris.armor==armor and p.iris.armorCD==cd)
activeOnly(1)
key("Armor")
p.iris.left.skill=1
key("Left")
local loadBefore,cdBefore=r.load,p.iris.left.cd
assert(cdBefore>0 and p.iris.left.sight==100)
key("Left")
key("RinneSwitch")
key("RinneSwitch")
assert(p.iris.left.cd==cdBefore and r.load==loadBefore)
p,r=reload()
tick(1)
activeOnly(1)
assert(p.iris.left.cd==cdBefore-1 and p.iris.left.sight==100)
a.FightBody.IsFighting=true
r.xp=149
tick(1)
activeOnly(2)
assert(r.stage==2 and r.xp==150)
a.FightBody.IsFighting=false
r.load=40
oldQi=a.LingV
tick(1)
near(oldQi-a.LingV,15*1.15)
r.load=60
oldQi=a.LingV
a:AddLing(100)
tick(1)
near(a.LingV-oldQi,70-15*1.15)
r.load=79.99
tick(1)
assert(a.features.NR_RinneStrain)
key("RinneSwitch")
assert(not a.features.NR_RinneStrain and a.features.NR_Gaze_5)
key("RinneSwitch")
assert(a.features.NR_RinneStrain)
r.load=99.99
tick(1)
activeOnly(nil)
assert(not p.active and r.lock==600 and r.load==100 and not a.features.NR_RinneStrain)
key("RinneSwitch")
assert(not r.selected)
key("Toggle")
assert(p.active and a.features.NR_Gaze_5)
key("Toggle")
tick(599)
p,r=reload()
assert(r.lock==1)
key("RinneSwitch")
assert(not r.selected)
tick(1)
key("RinneSwitch")
assert(r.selected and not p.active)
near(r.load,0)
menu()
choose("Медитация")
days(50)
assert(r.stage==3 and r.meditate)
days(80)
assert(r.stage==4)
days(120)
assert(r.stage==5 and r.xp==1400 and not r.meditate)
key("Toggle")
activeOnly(5)
p.study[1]=1
tick(1)
near(p.study[1],1+100*1.6/(DAY_SECOND*2))
a.LingV=24
tick(1)
activeOnly(nil)
assert(not p.active and a.LingV==24 and p.iris.xp==160)
write("Five stages, exclusive passive effects, Susanoo, cooldown, copying, recovery, overload lock, meditation and qi depletion passed")

reset()
p=prepare(a)
a.level=10
assert(R:Gate(a,p,"line"))
a.features.NR_Blood_Senju=true
a.level=9
assert(R:Gate(a,p,"line"))
a.level=10
menu()
choose("Мирный путь")
days(10)
p.elements.xp.bolt=69
assert(R:Gate(a,p,"line"))
p.elements.xp.bolt=70
menu()
choose("Два наследия")
days(99)
p,r=reload()
assert(r.days.peace==10 and r.days.line==99 and not R:Ready(r,"line"))
days(1)
trial("Испытание")
tick(60)
assert(r.stage==1 and r.route=="line" and r.days.peace==10)
-- Two awakened parents never transfer the eye or its progress at birth.
local q=prepare(b)
q.rinne=R:State(q)
q.rinne.stage=5
env.create()
env.expect()
days(30)
local kid=actors[101]
assert(kid.features.NR_Blood_Uchiha and kid.features.NR_Blood_Senju and not kid.features.NR_Rinnegan)
assert(not m.people[101])
days(255)
kid:ChangeRank(2)
key("Awaken",kid)
assert(kid.features.NR_Eye_Sharingan_1 and not m.people[101].rinne)
write("Dual-line requirements, switching paths, 100 days and no innate Rinnegan from two holders passed")

local function donorFor(kind)
    reset()
    p=eternal(a)
    key("Doctor",doctor)
    r=R:State(p)
    local threshold=assert(G:Check(a,p))
    assert(threshold==58)
    for id=10,1000 do
        local roll=ctx.mods.NR_Iris:Rand(a.ID*371+id*137+79313)(100)
        local outcome=roll<=58 and "full" or roll<=88 and "partial" or roll<=95 and "reject" or "wound"
        if outcome==kind then
            local donor=env.person(id,1,25)
            donor.features.NR_Blood_Senju=true
            return donor
        end
    end
    error(kind)
end
local function live(v)
    menu(v)
    choose("Пересадка")
    choose("Выбрать донора")
end
local donor=donorFor("full")
oldQi=a.LingV
live(donor)
choose("Отмена")
assert(m.salve==1 and not r.graft and a.LingV==oldQi)
live(donor)
local stale=env.dialog().cb
p,r=reload()
stale(0)
assert(not r.graft and m.salve==1)
live(donor)
doctor.FightBody.IsFighting=true
choose("Подтвердить")
doctor.FightBody.IsFighting=false
assert(not r.graft and m.salve==1)
live(donor)
donor.features.NR_Blood_Senju=nil
choose("Подтвердить")
assert(not r.graft and m.salve==1)
donor.features.NR_Blood_Senju=true
live(donor)
local repeatAction=env.dialog().cb
choose("Подтвердить")
repeatAction(0)
assert(a.LingV==oldQi-G.cost and m.salve==0 and r.graft and r.practice)
assert(not a.features.NR_Blood_Senju and donor.features.NR_Blood_Senju and r.route=="graft")
assert(not p.elements and p.iris.xp==0)
days(199)
p,r=reload()
assert(not R:Ready(r,"graft") and m.senjuGifts[tostring(donor.ID)].used)
days(1)
trial("Испытание")
tick(60)
assert(r.stage==1 and r.days.graft==200)
donor.IsAlive=false
ctx.events.died(nil,donor)
assert(not G:Stored())
donor=donorFor("partial")
donor.IsAlive=false
ctx.events.died(nil,donor)
ctx.events.died(nil,donor)
p,r=reload()
assert(G:Stored().id==donor.ID)
menu()
choose("Пересадка")
choose("Дар ·")
choose("Подтвердить")
assert(r.recovery==10*DAY_SECOND and r.graft and not G:Stored())
days(13)
assert(r.recovery==0 and r.days.graft==3)
ctx.events.died(nil,donor)
assert(not G:Stored())
for _,result in ipairs({{"reject","NR_RinneReject",5},{"wound","NR_RinneWound",20}}) do
    donor=donorFor(result[1])
    live(donor)
    choose("Подтвердить")
    assert(r.outcome==result[1] and a.features[result[2]] and not r.graft)
    assert(not G:Check(a,p) and not r.practice and m.salve==0)
    p,r=reload()
    days(result[3]-1)
    assert(a.features[result[2]] and r.recovery==DAY_SECOND)
    days(1)
    assert(not a.features[result[2]] and r.recovery==0)
    key("Doctor",doctor)
    assert(not G:Check(a,p,{doctor=doctor.ID,from=donor.ID}))
end
write("Consented and posthumous Senju gifts, stale choices, four outcomes, one use per donor and 200 days passed")
local guide=assert(io.open("docs/RINNEGAN.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==3)
reset()
p=eternal(a)
commands[1]()
menu()
choose("Мирный путь")
commands[2]()
tick(9)
assert(not R:Ready(p.rinne,"peace"))
tick(1)
trial("Испытание")
tick(60)
key("Toggle")
key("RinneSwitch")
key("RinneSwitch")
commands[3]()
tick(2)
p,r=reload()
assert(r.lock==600 and r.stage==1 and not p.active)
days(1)
key("RinneSwitch")
key("Toggle")
activeOnly(1)
write("0.6.0 guide commands, ten-second practice, overload save and return from lock passed")
dofile("tests/paths.lua")(ctx,env)
end
