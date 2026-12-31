return function(ctx,env,rescue)
local m,a,actors=ctx.mod,ctx.actors[1],ctx.actors
local H,F=ctx.mods.NR_Heir,ctx.mods.NR_Family
local choose,tick=env.choose,ctx.tick
local function gate() env.key("MoonGate") choose("Испытание наследника") end
local function trial(label)
    gate()
    choose("№102")
    choose(label or "Школа печатей")
    return env.dialog().cb
end
rescue()
choose("Хранитель")
choose("Принять в секту")
a.features.NR_Blood_Hyuga=true
assert(not H:Quote(101,"seal"))
local h=assert(F:Create(1,101))
assert(F:Plan(h))
env.days(30)
local kid=actors[102]
local function person() return F:Person(102) end
assert(person().otsutsuki==50 and person().lines.Hyuga and not H:Quote(102,"seal"))
env.days(255)
assert(person().age==18 and not H:Quote(102,"seal"))
kid:ChangeRank(2)
kid.LingV=899
local q=assert(H:Quote(102,"seal"))
assert(H:Begin(q) and not m.moon.trial)
kid.LingV=40000
kid.FightBody.IsFighting=true
assert(not H:Quote(102,"seal"))
kid.FightBody.IsFighting=false
kid.features.NR_Vision_6=true
assert(not H:Quote(102,"lunar") and H:Quote(102,"seal"))
kid.features.NR_Vision_6=nil
local b=env.person(7,kid.sex==1 and 2 or 1)
local second=assert(F:Create(102,b.ID))
assert(F:Plan(second) and second.pending.otsutsuki==25)
trial()
assert(env.dialog().msg:find("50% → 60%",1,true) and env.dialog().msg:find("25%",1,true))
choose("Отмена")
assert(not m.moon.trial and kid.LingV==40000)
local stale=trial()
env.reload()
stale(1)
assert(not m.moon.trial)
local twice=trial()
choose("Начать обряд")
twice(1)
assert(m.moon.trial and m.moon.trial.elapsed==0 and H:Begin(q))
tick(7)
assert(kid.LingV==39895)
gate()
choose("Прервать обряд")
assert(not m.moon.trial and m.moon.seals==1 and not person().rite)
assert(not H:Begin(q))
tick(1)
kid.FightBody.IsFighting=true
tick(1)
kid.FightBody.IsFighting=false
assert(not m.moon.trial and kid.LingV==39880)
assert(not H:Begin(q))
kid.LingV=35
m:OnStep(9)
assert(kid.LingV==5 and not m.moon.trial and m.moon.seals==1)
kid.LingV=900
assert(not H:Begin(q))
actors[102]=nil
tick(1)
actors[102]=kid
assert(not m.moon.trial and m.moon.seals==1)
ctx.write("Heir gates, preview, stale and repeated callbacks, interruption and spent qi passed")
local add=kid.PropertyMgr.AddFeature
kid.PropertyMgr.AddFeature=function() end
assert(not H:Begin(q))
m:OnStep(60)
assert(not person().rite and person().otsutsuki==50 and m.moon.seals==1 and not m.moon.trial)
kid.PropertyMgr.AddFeature=add
kid.LingV=900
trial()
choose("Начать обряд")
m:OnStep(59)
assert(m.moon.trial.elapsed==59 and kid.LingV==15 and m.moon.seals==1 and not person().rite)
env.reload()
gate()
assert(env.dialog().msg:find("59 / 60",1,true))
choose("Продолжить обряд")
m:OnStep(11)
local v=person()
assert(not m.moon.trial and m.moon.seals==0 and kid.LingV==0 and v.rite.school=="seal")
assert(kid.features.NR_HeirSeal and not kid.features.NR_HeirLunar)
assert(v.rite.birth==50 and v.otsutsuki==60 and not H:Quote(102,"seal"))
second=F:House(2)
assert(second.pending.otsutsuki==25 and F:Origin(second)==30)
assert(not second.pending.rite)
env.days(30)
assert(F:Person(103).otsutsuki==25 and not F:Person(103).rite)
env.days(30)
assert(F:Plan(second) and second.pending.otsutsuki==30 and not second.pending.rite)
ctx.write("Heir completion, reload at 59 seconds, one seal and frozen pregnancy passed")
kid.LingV=1300
kid.PropertyMgr.AddFeature=function(self,key)
    if key~="NR_HeirLunar" then return add(self,key) end
end
assert(not H:Begin(assert(H:Quote(102,"lunar"))))
m:OnStep(30)
assert(not m.moon.trial and kid.features.NR_HeirSeal and not kid.features.NR_HeirLunar)
assert(person().rite.school=="seal" and person().otsutsuki==60 and m.moon.seals==0)
kid.PropertyMgr.AddFeature=add
ctx.write("Heir failed feature assignment and restoration of previous school passed")
trial("Лунная школа")
choose("Начать обряд")
tick(29)
assert(kid.features.NR_HeirSeal and not kid.features.NR_HeirLunar)
env.reload()
tick(1)
assert(person().rite.school=="lunar" and kid.LingV==700 and m.moon.seals==0)
assert(not kid.features.NR_HeirSeal and kid.features.NR_HeirLunar)
assert(person().otsutsuki==60 and person().rite.birth==50 and H:Begin(q))
kid.features.NR_HeirLunar=nil
env.reload()
tick(1)
assert(kid.features.NR_HeirLunar)
kid.features.NR_Vision_6=true
tick(10)
assert(not kid.features.NR_HeirLunar and person().rite.school=="lunar")
kid.features.NR_Vision_6=nil
tick(10)
assert(kid.features.NR_HeirLunar)
m.moon.seals=1
local retry=assert(H:Quote(102,"seal"))
assert(not H:Begin(retry))
ctx.events.died(nil,kid)
assert(not m.moon.trial and m.moon.seals==1 and person().dead)
F:Revived(kid)
tick(1)
assert(person().rite.school=="lunar" and person().otsutsuki==60)
-- Synthetic near-cap descendant, ensuring precision is not rounded before the ritual.
local savedRite,savedShare=person().rite,person().otsutsuki
person().rite=nil
person().otsutsuki=96.875
assert(H:Quote(102,"seal").after==100)
person().otsutsuki=3.125
assert(H:Quote(102,"seal").after==13.125)
ctx.write("Heir retraining, exclusive features, death, recovery, fractional shares and cap passed")
person().rite,person().otsutsuki=savedRite,savedShare
m.moon.seals=0
dofile("tests/shrine.lua")(ctx,env,kid)
end
