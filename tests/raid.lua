return function(ctx,env,scene,place)
local H=ctx.mods.NR_Raid
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local key,choose=env.key,env.choose
local a,ally,n,boss=actors[1],actors[2],actors[3],actors[4]
local function menu() key("RaidMenu") end
local defaults=H:Rates()
assert(H:Total(defaults)==111)
local exact,sample={},{}
for i=1,1000 do
    local k=H:Pick(defaults,i)
    exact[k]=(exact[k] or 0)+1
end
assert(exact.none==889)
for i=1,100000 do
    local roll=H:Roll(i,67421)
    assert(roll>=1 and roll<=1000 and roll==H:Roll(i,67421))
    local k=H:Pick(defaults,roll)
    sample[k]=(sample[k] or 0)+1
end
local names={}
for _,k in ipairs(H.order) do
    assert(defaults[k]==exact[k])
    assert(math.abs(sample[k]-100*defaults[k])<6*math.sqrt(100*defaults[k]))
    names[#names+1]=k.."="..sample[k]
end
write("1000 exclusive buckets, deterministic 100000 encounters: "..table.concat(names,", "))
local function forced(kind)
    local rates=H:Rates()
    for _,k in ipairs(H.order) do rates[k]=kind==k and 1000 or 0 end
    return rates
end
local function damage(self,amount,element,real,source)
    assert(self.Camp==1 and self.IsAlive and self.FightBody.IsFighting and amount>0 and element and real and source)
    self.damage=self.damage+amount
end
local function setup(kind)
    scene(1)
    env.person(1,2)
    a.FightBody.IsFighting=true
    place(a,50,50)
    m:OnLoad({}) -- old save without any clan member, founder or family
    assert(m.raid.enabled and H:Total(m.raid.rates)==111 and not next(m.people))
    m.raid.rates=forced(kind)
    n.RaceDefName,n.IsPuppet="Human",false
    n.LuaHelper.GetAge=function() return 28 end
    n.IsDisciple=false
    a.ReduceLingDamage,ally.ReduceLingDamage=damage,damage
    a.IsPuppet,ally.IsPuppet=false,false
    a.IsEliteEnemy,ally.IsEliteEnemy=false,false
    for i=4,12 do actors[i].FightBody.IsFighting=false end
end
local function b() return assert(m.raid.seen["3"]) end
local function reload() env.reload() end
setup()
menu()
choose("Изменить шансы")
choose("По умолчанию")
choose("Риннеган")
local old=env.dialog().cb
choose("+ 0,1%")
assert(m.raid.rates.rinne==2)
old(0)
assert(m.raid.rates.rinne==2)
choose("К шансам")
choose("Шаринган")
choose("Обнулить")
assert(m.raid.rates.sharing==0)
choose("К шансам")
choose("В меню")
choose("Отключить")
assert(not m.raid.enabled)
tick(2)
assert(not next(m.raid.seen))
local stale=env.dialog().cb
reload()
stale(3)
assert(not m.raid.enabled and m.raid.rates.rinne==2)
menu()
choose("Включить")
assert(m.raid.enabled)
choose("Изменить шансы")
choose("Проверка · один тип")
choose("Вечный Мангекё")
choose("Отмена")
assert(m.raid.rates.rinne==2)
choose("Проверка · один тип")
choose("Риннеган")
choose("Установить 100%")
assert(H:Total(m.raid.rates)==1000 and m.raid.rates.rinne==1000)
choose("По умолчанию")
assert(H:Total(m.raid.rates)==111)
local bad=forced("sharing")
bad.rinne=1
assert(not H:Total(bad) and H:Total(H:Restore({rates=bad}).rates)==111)
setup()
tick(1)
assert(b().kind=="none")
m.raid.rates=forced("rinne")
reload()
tick(20)
assert(b().kind=="none" and not b().wind and not next(m.people))
write("Raid settings, reset, invalid totals, stale callbacks, zero rates and old saves without players passed")
setup("sharing")
n.IsPuppet=true
tick(1)
n.IsPuppet=false
n.IsEliteEnemy=true
tick(1)
n.IsEliteEnemy=false
n.RaceDefName="Wolf"
tick(1)
n.RaceDefName="Human"
n.LuaHelper.GetAge=function() return 17 end
tick(1)
n.LuaHelper.GetAge=function() return 21 end
n.level=0
tick(1)
n.level=2
n.FightBody.IsFighting=false
boss.FightBody.IsFighting=true
boss.RaceDefName="Human"
boss.LuaHelper.GetAge=function() return 24 end
tick(1)
assert(not next(m.raid.seen))
n.FightBody.IsFighting=true
tick(1)
assert(b().wind==2 and b().mark==1 and not m.raid.seen["4"] and not a.effects.NR_RaidIllusion)
menu()
choose("Вражеские носители")
assert(env.dialog().msg:find("Гендзюцу") and env.dialog().msg:find("через 2"))
choose("Закрыть")
place(a,90,90)
tick(2)
assert(not a.effects.NR_RaidIllusion and n.LingV==40000 and b().mark==2)
ally.Camp=0
tick(1)
assert(not b().wind and not ally.effects.NR_RaidIllusion)
place(a,50,50)
a.PropertyMgr.Age=16
tick(1)
assert(not b().wind)
a.PropertyMgr.Age=25
tick(2)
assert(b().wind==1)
reload()
tick(1)
assert(a.effects.NR_RaidIllusion and b().cd==24 and n.LingV==39910)
m.raid.rates=forced("hyuga")
reload()
tick(1)
assert(b().kind=="sharing" and b().cd==23 and not m.people[3])
write("Adult human cultivator filters, boss immunity, evasion, changed target camp, reload during preparation and cooldown passed")
setup("hyuga")
n.LingV=119
tick(4)
assert(not b().wind)
n.LingV=120
tick(3)
assert(a.effects.NR_RaidPalm and a.LingV==39700 and n.LingV==0 and b().cd==22)
setup("mangekyo")
tick(3)
local first=a.damage
assert(first>0 and b().fire==2 and n.LingV==39780)
reload()
m:OnStep(5)
assert(math.abs(a.damage-first*3)<.001 and not b().fire and b().cd==29)
setup("mangekyo")
tick(3)
n.Camp=1
tick(2)
assert(a.damage==first and not b().fire)
setup("mangekyo")
tick(3)
place(a,5,5)
tick(2)
assert(a.damage==first and not b().fire)
setup("mangekyo")
tick(3)
a.ReduceLingDamage=function(self,...)
    damage(self,...)
    self.IsAlive=false
    ctx.events.died(nil,self)
end
tick(2)
assert(a.damage==2*first and not b().fire)
write("Qi gate, gentle fist cap, three fire pulses on fast-forward, distance and faction cancellation passed")
setup("eternal")
tick(3)
assert(n.features.NR_RaidArmor and b().shell==10)
reload()
tick(1)
assert(n.features.NR_RaidArmor and b().shell==9)
m:OnStep(11)
assert(n.LingV==40000-360-120 and not n.features.NR_RaidArmor and not b().shell)
setup("eternal")
tick(3)
n.LingV=11
tick(1)
assert(not n.features.NR_RaidArmor and n.LingV==11)
setup("eternal")
tick(3)
menu()
choose("Отключить")
assert(not n.features.NR_RaidArmor and not b().shell and b().cd==55)
setup("eternal")
tick(3)
n.Camp=1
tick(1)
assert(not n.features.NR_RaidArmor and not b().shell)
setup("eternal")
tick(3)
n.IsAlive=false
ctx.events.died(nil,n)
assert(not n.features.NR_RaidArmor and not m.raid.seen["3"])
setup("eternal")
tick(3)
m:OnLeave()
assert(not n.features.NR_RaidArmor and not next(m.raid.seen))
m:OnEnter()
write("Perfect Susanoo, exact upkeep, shutdown, death, allegiance change and map exit passed")
setup("rinne")
a.moves,ally.moves=0,0
for i=5,6 do
    local extra=env.person(i,1)
    extra.FightBody.IsFighting=true
    extra.ReduceLingDamage=damage
    place(extra,54,50+i)
end
tick(3)
assert(n.LingV==39580 and b().cd==46)
assert(a.damage>0 and ally.damage>0 and actors[5].damage>0 and actors[6].damage==0)
assert(a.moves==1 and a.Key==5048 and n.Key==5054)
assert(not next(m.people) and not a.features.NR_Rinnegan)
tick(4)
assert(a.moves==1)
write("Enemy Deva wave, three-nearest cap, safe displacement and isolation from disciple progress passed")
end
