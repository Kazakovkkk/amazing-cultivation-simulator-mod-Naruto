return function(ctx,env)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local E,F=ctx.mods.NR_Elements,ctx.mods.NR_Family
local key,days,choose,reload,reset=env.key,env.days,env.choose,env.reload,env.reset
local a,b,enemy,boss=actors[1],actors[2],actors[3],actors[4]
g_emElementKind={Jin=1,Mu=2,Shui=3,Huo=4,Tu=5}
local function open(n)
    key("ElementChoose",n)
    assert(m.focus==n.ID and env.dialog().title=="Пять стихий")
    return m.people[n.ID].elements
end
local function confirm(n)
    open(n)
    choose("Приёмы и синтез")
    choose("Синтез")
    return env.dialog().cb
end
local function fight()
    for _,v in ipairs({enemy,boss,actors[5],actors[6]}) do env.setup(v,2) end
    local list={Count=6}
    for _,v in ipairs({a,b,enemy,boss,actors[5],actors[6]}) do
        list[v.ID-1]=v
        v.FightBody.IsFighting=true
    end
    ThingMgr.NpcList=list
end
-- First use on a 0.4 save must not recreate an eye or a bloodline.
reset()
local prev=env.grant(a)
key("ClanChoose",b)
choose("Хьюга")
choose("Подтвердить")
choose("Закрыть")
m.people[2].clan.xp.Hyuga=51
local old=m:OnSave()
m:OnLoad(old)
assert(not m.people[1].elements and not m.people[2].elements)
local initial=open(a)
choose("Закрыть")
open(b)
choose("Закрыть")
reload()
assert(m.people[2].clan.xp.Hyuga==51 and m.people[1].iris.left.pattern==prev.iris.left.pattern)
assert(m.people[1].elements.innate==initial.innate and not old.people.npc1.elements)
reset()
a.PropertyMgr.Age=17
key("ElementChoose",a)
assert(not m.people[1] and env.message():find("18"))
a.PropertyMgr.Age=18
a.IsDisciple=false
key("ElementChoose",a)
assert(not m.people[1])
a.IsDisciple=true
local expected,best,second=E:Affinity(a)
local s=open(a)
assert(not m.founder and not m.people[1].clan and not m.people[1].iris)
assert(s.first==best and s.second==second and s.first~=s.second and s.xp[best]==20)
for _,k in ipairs(E.order) do assert(s.rate[k]==expected[k] and s.rate[k]>=80 and s.rate[k]<=135) end
a.LuaHelper.GetGElementKind=function() return "Shui" end
assert(E:Law(a)=="water")
choose("Тренировать")
local qi=a.LingV
tick(36)
assert(s.training and math.abs(s.xp[best]-20-s.rate[best]*0.01)<0.00001 and a.LingV==qi-36)
local save=m:OnSave()
m:OnLoad(save)
s=m.people[1].elements
assert(s.training and s.rate[best]==expected[best] and s.law=="fire")
local before=s.xp[best]
a.FightBody.IsFighting=true
tick(3)
assert(math.abs(s.xp[best]-before-s.rate[best]*0.01)<0.00001 and save.people.npc1.elements.xp[best]==before)
open(a)
choose("Основная стихия")
choose("поменять местами")
choose("Закрыть")
assert(not s.training and s.first==second and s.second==best)
key("ElementFirst")
assert(a.msg:find("20%%"))
s.rate[second]=100
open(a)
choose("Тренировать")
tick(60)
assert(s.xp[second]==20 and not E:Blocked(a,s,"first"))
tick(150)
assert(s.xp[second]==70 and E:StudyGate(s))
tick(91)
assert(s.xp[second]==100 and not s.training)
open(a)
choose("Вторая стихия")
choose("поменять местами")
choose("Тренировать")
a.LingV=1
tick(2)
assert(a.LingV==0 and not s.training)
a.LingV=3
local progress=s.xp[s.first]
open(a)
choose("Тренировать")
m:OnStep(20)
assert(s.xp[s.first]>progress and not s.training and a.LingV==0)
a.LingV=10000
a.FightBody.IsFighting=false
key("Status")
assert(a.msg:find("Ctrl + R",1,true))
ctx.mods.NR_Art.cardError=true -- intentional absence of FairyGUI in the mock
key("ElementCard")
assert(env.message():find("скорость"))
write("0.4 migration, standalone adult access, stable affinity, training rates, thresholds and insufficient qi passed")

-- Synthesis has an explicit, one-use confirmation bound to actor, save and pair.
s.first,s.second="wind","water"
s.xp.wind,s.xp.water=70,69
qi=a.LingV
confirm(a)
choose("Создать")
assert(a.LingV==qi and not next(s.known) and env.message():find("70%%"))
s.xp.water=70
confirm(a)
choose("Отмена")
assert(a.LingV==qi and not next(s.known))
local stale=confirm(a)
reload()
stale(0)
s=m.people[1].elements
assert(a.LingV==qi and not next(s.known))
confirm(a)
m.focus=2
choose("Создать")
assert(a.LingV==qi and not next(s.known))
confirm(a)
s.second="fire"
choose("Создать")
assert(a.LingV==qi and not next(s.known))
s.second="water"
confirm(a)
a.FightBody.IsFighting=true
choose("Создать")
assert(a.LingV==qi and not next(s.known))
a.FightBody.IsFighting=false
a.LingV=299
confirm(a)
choose("Создать")
assert(a.LingV==299 and not next(s.known))
a.LingV=qi
local once=confirm(a)
choose("Создать")
once(0)
assert(a.LingV==qi-300 and s.known.wind_water)
E:Set(s,"first","water")
assert(E:Id(s,"mix")=="wind_water" and not E:Create(a,m.people[1],"wind_water") and a.LingV==qi-300)
key("ElementMix")
assert(a.LingV==qi-300 and not next(s.cd))
fight()
for i=3,6 do actors[i].ViewPos.x=50 end
key("ElementMix")
assert(a.LingV==qi-300 and not next(s.cd))
fight()
open(a)
choose("Приёмы и синтез")
choose("Лёд")
assert(enemy.effects.NR_Ice and not boss.effects.NR_Ice and boss.damage>0)
assert(actors[5].effects.NR_Ice and actors[6].damage==0 and b.damage==0)
qi=a.LingV
key("ElementFirst")
assert(a.LingV==qi)
tick(5)
key("ElementFirst")
assert(a.LingV<qi and s.cd.water==24)
E:Set(s,"first","wind")
reload()
s=m.people[1].elements
tick(5)
assert(E:Blocked(a,s,"second") and s.cd.water==19 and s.cd.mix==54 and s.known.wind_water)
s.second,s.xp.fire,s.known.fire_wind="fire",100,true
assert(E:Blocked(a,s,"mix"):find("54"))
write("Synthesis gates, stale confirmations, reversal, shared cooldown, card fallback and ice area targeting passed")

-- All five native channels, strengths and vulnerabilities. The cast path
-- must honor the law of each target in the same multi-target attack.
local total=0
for i,k in ipairs(E.order) do
    local nextKey=E.order[i%5+1]
    local prevKey=E.order[(i+3)%5+1]
    assert(E:Match(k,nextKey)==1.2 and E:Match(k,prevKey)==0.85 and E:Match(k,k)==1)
    assert(E:Match(k,nil)==1 and E:Match(k,E.order[(i+1)%5+1])==1)
    enemy.LuaHelper.GetGElementKind=function() return g_emElementKind[E.natures[k].channel] end
    assert(E:Law(enemy)==k)
    s.xp[k]=100
end
fight()
s.first,s.second,s.cd="wind","water",{}
enemy.LuaHelper.GetGElementKind=function() return 1 end
boss.LuaHelper.GetGElementKind=function() return 4 end
actors[5].LuaHelper.GetGElementKind=nil
key("ElementFirst")
local base=actors[5].damage
assert(base>0 and math.abs(enemy.damage/base-1.2)<0.00001 and math.abs(boss.damage/base-0.85)<0.00001)
assert(E:Multiplier(s,"mix","bolt")==1.1 and E:Multiplier(s,"mix",nil)==1)
local function cast(slot)
    local def=E.skills[E:Id(s,slot)]
    local cost=E:Price(s,slot)
    assert(cost==math.ceil(def.qi*0.85-0.000001))
    fight()
    a.effects,s.cd,m.burns={},{},{}
    local amount=a.LingV
    local oldDamage=enemy.ReduceLingDamage
    local channel
    function enemy:ReduceLingDamage(d,c,real,src)
        channel=c
        oldDamage(self,d,c,real,src)
    end
    key(slot=="mix" and "ElementMix" or "ElementFirst")
    assert(a.LingV==amount-cost and s.cd.lock==5 and s.cd[slot=="mix" and "mix" or s.first]==def.cd,def.name)
    if def.range then
        local count=0
        for i=3,6 do if actors[i].damage>0 then count=count+1 end end
        assert(channel==g_emElementKind[def.channel] and count==(def.limit or 1) and enemy.damage>0,def.name)
    else assert(not channel) end
    assert(b.damage==0 and not next(b.effects) and not next(boss.effects))
    if def.selfBuff then assert(a.effects[def.selfBuff]) end
    if def.debuff then assert(enemy.effects[def.debuff]) end
    if def.drain then assert(enemy.LingV<40000 and boss.LingV==40000) end
    if def.dot then
        local damage=enemy.damage
        assert(m.burns["3"].source==def.name)
        tick(6)
        assert(enemy.damage>damage and not next(m.burns))
    end
    total=total+1
end
s.known={}
for i,k in ipairs(E.order) do
    s.first,s.second=k,E.order[i%5+1]
    cast("first")
    for j=i+1,5 do
        s.second=E.order[j]
        a.FightBody.IsFighting=false
        local id=E:Id(s,"mix")
        assert(id==E:Pair(s.second,k) and not s.known[id])
        assert(E:Create(a,m.people[1],id))
        cast("mix")
    end
end
assert(total==15)
reload()
s=m.people[1].elements
local count=0
for id in pairs(s.known) do assert(E.skills[id]) count=count+1 end
assert(count==10)
fight()
s.first,s.second,s.cd="bolt","earth",{}
enemy.IsEliteEnemy=true
key("ElementFirst")
assert(enemy.damage>0 and not enemy.effects.NR_Arc)
enemy.IsEliteEnemy=false
s.cd={}
a.FightBody.IsFighting=false
qi=a.LingV
a.LuaHelper.AddModifier=function() return false end
key("ElementSecond")
assert(a.LingV==qi and not s.cd.earth)
a.LuaHelper.AddModifier=function() return {} end
key("ElementSecond")
assert(a.LingV<qi and s.cd.earth)
fight()
s.first,s.cd="fire",{}
m.burns["3"]={power=9999,from=2,victim=3,left=6}
key("ElementFirst")
assert(m.burns["3"].power==9999 and m.burns["3"].from==2)
write("Five law matchups, per-target damage, five singles, ten mixes, all modifiers, boss exceptions and burn priority passed")

-- A parent's natural affinity is inherited once, even when both parents
-- share it. A trained technique or a deliberate slot choice is never a gift.
reset()
local mother=open(a)
choose("Закрыть")
local father=open(b)
choose("Закрыть")
mother.innate,father.innate="wind","water"
mother.first,mother.second="fire","earth"
mother.xp.fire,mother.xp.earth,mother.known.fire_earth=100,100,true
local h=env.create()
env.expect()
assert(h.pending.natures.wind and h.pending.natures.water and not h.pending.natures.fire)
mother.innate="bolt"
h=reload()
days(30)
local child=actors[101]
local c=F:Child(h,1)
assert(c.natures.wind and c.natures.water and not c.natures.bolt)
key("FamilyBook")
choose("Дети")
assert(env.dialog().msg:find("Ветер / Вода"))
choose("Закрыть")
child:ChangeRank(2)
key("ElementChoose",child)
assert(not m.people[101])
days(255)
local inclinations=c.natures
c.natures=nil
local regular=E:Affinity(child)
c.natures=inclinations
s=open(child)
choose("Закрыть")
assert(not next(s.known) and s.xp[s.innate]==20)
for _,k in ipairs(E.order) do
    assert(s.rate[k]==math.min(135,regular[k]+(inclinations[k] and 10 or 0)))
    assert((s.xp[k] or 0)==(s.innate==k and 20 or 0))
end
m.people[1].elements.innate="water"
env.expect()
local only=h.pending.natures
assert(next(only)=="water" and not next(only,"water"))
-- Preserve a pregnancy begun in 0.4, before nature data existed.
h.pending.natures=nil
h=reload()
days(30)
assert(not F:Child(h,2).natures)
write("Frozen parental affinity, matching parents, legacy pregnancy, family book and child access passed")

local guide=assert(io.open("docs/ELEMENTS.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==1)
reset()
s=open(a)
if s.first~="wind" then choose("Основная стихия") choose(E.natures.wind.name.." ") end
if s.second~="water" then choose("Вторая стихия") choose(E.natures.water.name.." ") end
choose("Тренировать")
assert(s.first=="wind" and s.second=="water" and s.training)
commands[1]()
assert(s.xp.wind==70 and s.xp.water==70 and not s.training and not next(s.known))
local start=a.LingV
confirm(a)
choose("Создать")
fight()
key("ElementMix")
assert(a.LingV==start-493 and enemy.effects.NR_Ice)
reload()
s=m.people[1].elements
assert(s.known.wind_water and s.cd.mix==64)
s.xp.water=94
commands[1]()
assert(s.xp.water==94 and s.cd.mix==64)
write("0.5.0 guide, slot selection, optional training shortcut, 493 qi and persisted 64s cooldown passed")
dofile("tests/rinne.lua")(ctx,env)
end
