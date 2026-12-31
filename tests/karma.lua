return function(ctx,env,scene,place)
local m,K,a=ctx.mod,ctx.mods.NR_Karma,ctx.actors
local n,h,v,boss=a[1],a[2],a[3],a[4]
local key,choose=env.key,env.choose
local function start()
    scene(1)
    m:OnLoad({})
    m.moon.phase="fork"
    assert(not ctx.mods.NR_Moon:Choose("pact"))
    n.features={}
    n.RaceDefName="Human"
    n.FightBody.IsFighting=false
    n.PropertyMgr.BodyData={GetPart=function() return {Integrity=1} end,PartIsBroken=function() return false end}
    function n.LuaHelper:GetAge() return 23 end
    for _,actor in ipairs(a) do
        function actor.LuaHelper:GetModifierStack(k) return actor.effects[k] and 1 or 0 end
    end
end
local function open()
    key("MoonGate")
    choose("Пустой сосуд")
    choose("№1")
    choose("Левый глаз")
end
start()
assert(K:Candidate(n,"left"))
function n.LuaHelper:GetAge() return 17 end
assert(not K:Candidate(n))
function n.LuaHelper:GetAge() return 23 end
n.PropertyMgr.BodyData.PartIsBroken=function(_,part) return part=="LeftEye" end
assert(not K:Candidate(n,"left") and K:Candidate(n,"right"))
n.PropertyMgr.BodyData.PartIsBroken=function() return false end
open()
choose("Отмена")
assert(not m.moon.vessel and not m.people[1])
open()
local cb=env.dialog().cb
m:OnLoad(m:OnSave())
cb(0)
assert(not m.moon.vessel)
open()
n.FightBody.IsFighting=true
choose("Принять Карму")
assert(not m.moon.vessel)
n.FightBody.IsFighting=false
open()
cb=env.dialog().cb
choose("Принять Карму")
cb(0)
local p=m.people[1]
local k=p.karma
assert(m.moon.vessel==1 and k.side=="left" and m.focus==1 and not K:Available())
assert(not p.iris and not p.clan and not p.rinne and n.LingV==40000)
assert(K:Bind(h,"right") and not ctx.mods.NR_Shrine:Pair(n,p))
ctx.write("Karma pact, adult and side checks, cancellation, stale confirmations and single binding passed")
local function reload()
    m:OnLoad(m:OnSave())
    p=m.people[1]
    k=p.karma
end
key("KarmaEye")
assert(k.active)
m:OnStep(.5)
key("KarmaEye")
m:OnStep(3)
reload()
assert(not k.active and k.drain==.5 and n.LingV==40000)
key("KarmaEye")
m:OnStep(.5)
assert(n.LingV==39988 and k.active)
key("KarmaSmall")
assert(k.xp==0)
n.FightBody.IsFighting=true
key("KarmaRods")
assert(v.damage==0)
local qi=n.LingV
local old=n.LuaHelper.AddModifier
n.LuaHelper.AddModifier=function() return nil end
key("KarmaSmall")
assert(k.xp==0 and k.smallCD==0 and n.LingV==qi)
n.LuaHelper.AddModifier=old
for i=1,5 do
    key("KarmaSmall")
    key("KarmaSmall")
    assert(k.xp==5*i and k.smallCD==18 and n.effects.NR_KarmaSmall)
    n.effects.NR_KarmaSmall=nil
    if i<5 then ctx.tick(18) end
end
assert(K:Spokes(k)==4 and n.LingV==qi-5*160-72*12)
reload()
assert(k.active and k.xp==25 and k.smallCD==18)
ctx.write("Kokugan fractional upkeep, cooldown, denied modifier, five combat shrinks and reload passed")
local function shoot() key("KarmaRods") end
qi=n.LingV
place(v,67,50)
shoot()
assert(k.rodCD==0 and n.LingV==qi)
place(v,66,50)
shoot()
shoot()
assert(k.rodCD==16 and n.LingV==qi-220 and k.xp==30 and v.effects.NR_KarmaPin)
assert(v.damage==ctx.mods.NR_Duel:PathPower(n)*1.35 and h.damage==0)
place(boss,51,50)
ctx.tick(16)
k.xp=95
shoot()
assert(boss.damage>0 and not boss.effects.NR_KarmaPin and k.xp==100 and K:Spokes(k)==8)
k.xp=50
assert(K:Spokes(k)==6)
n.PropertyMgr.BodyData.PartIsBroken=function() return true end
m:OnStep(.1)
assert(not k.active and k.xp==50)
key("KarmaEye")
assert(not k.active)
n.PropertyMgr.BodyData.PartIsBroken=function() return false end
p.active=true
key("KarmaEye")
assert(not k.active)
p.active=false
n.LingV=12
key("KarmaEye")
m:OnStep(2)
assert(not k.active and k.lock==11 and n.LingV==0)
reload()
n.LingV=100
key("KarmaEye")
assert(not k.active)
ctx.tick(11)
key("KarmaEye")
assert(k.active and n.LingV==100)
ctx.write("Kokugan hostile-only rods, boss protection, spokes, lost eye, exclusive mode and exhaustion passed")
start()
local m1=m:Recipient(n)
m1.clan={shrine={awake=true}}
assert(not K:Candidate(n))
m1.clan=nil
m1.iris={left={owner=88,sight=100}}
assert(not K:Candidate(n,"left") and K:Candidate(n,"right"))
m1.iris=nil
assert(not K:Bind(n,"right"))
key("KarmaEye")
n.FightBody.IsFighting=true
n.LingV=160
key("KarmaSmall")
assert(n.LingV==0 and not m1.karma.active and m1.karma.lock==12)
n.LingV=500
ctx.tick(12)
key("KarmaEye")
local location=n.ViewPos
n.ViewPos=nil
m:OnStep(.1)
assert(not m1.karma.active)
n.ViewPos=location
ctx.write("Karma paired Tenseigan, occupied donor side, last qi and map exit passed")
end