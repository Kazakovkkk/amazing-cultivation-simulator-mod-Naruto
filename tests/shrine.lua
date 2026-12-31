return function(ctx,env,kid)
local m,S,C=ctx.mod,ctx.mods.NR_Shrine,ctx.mods.NR_Clans
local choose,tick=env.choose,ctx.tick
local function anatomy(n)
    local body={LeftEye={Integrity=1},RightEye={Integrity=1},RemovedParts={}}
    function body:GetPart(key) return self[key] end
    function body:PartIsBroken(key) return self[key].Integrity<=0 end
    function body.RemovedParts:Contains(part) return self.missing==part end
    n.PropertyMgr.BodyData=body
    return body
end
local function clock(day,hour) world={DayCount=day,DaySecond=hour*DAY_SECOND/24} end
local function shrine(n)
    env.key("ClanChoose",n)
    choose("Святилище Хьюга")
    return env.dialog()
end
local function begin(n,kind)
    shrine(n)
    choose(kind or "Медитация")
    local cb=env.dialog().cb
    choose("Начать обряд")
    return cb
end
-- Use the actual heir from the previous test. No second seal or invented ancestry.
local k=assert(C:Select(kid))
k.clan.xp.Hyuga=100
anatomy(kid)
kid.LingV=1200
clock(700,20)
begin(kid)
assert(k.clan.shrine.job.kind=="night")
assert(not ctx.mods.NR_Heir:Quote(kid.ID,"seal"))
tick(30)
assert(k.clan.shrine.path=="lunar" and k.clan.shrine.nights==1)
for day=701,702 do
    clock(day,20)
    begin(kid)
    tick(30)
end
assert(kid.features.NR_Tenseigan and kid.LingV==300 and m.moon.seals==0)
assert(ctx.mods.NR_Family:Person(kid.ID).otsutsuki==60)
ctx.write("Lunar school, actual descendant, no second seal, exclusive rituals passed")

env.reset()
local n=ctx.actors[1]
assert(C:Found(n,"Hyuga"))
local function who() return m.people[1] end
local function state() return who().clan.shrine end
local c=who().clan
c.xp.Hyuga=99
local b=anatomy(n)
assert(not S:Offer(n,who()))
c.xp.Hyuga=100
m.moon.phase="expelled"
clock(30,12)
local p=who()
n.PropertyMgr.BodyData=nil
assert(not S:Pair(n,p) and not S:Offer(n,p))
n.PropertyMgr.BodyData=b
for _,side in ipairs({"left","right"}) do
    local key=side=="left" and "LeftEye" or "RightEye"
    local part=b[key]
    b[key]=nil
    assert(not S:Pair(n,p))
    b[key]=part
    b.RemovedParts.missing=part
    assert(not S:Pair(n,p))
    b.RemovedParts.missing=nil
    part.Integrity=0
    assert(not S:Pair(n,p))
    part.Integrity=1
    p.iris={[side]={owner=30,sight=100},borrowed=true}
    assert(not S:Pair(n,p))
    p.iris={ring=side,borrowed=true}
    assert(not S:Pair(n,p))
    p.iris=nil
end
p.iris={left={owner=18,sight=100},right={owner=20,sight=100},borrowed=true}
local ok,desc=S:Pair(n,p)
assert(not ok and desc:find("18") and desc:find("20"))
p.iris=nil
n.features.NR_Vision_6=true
assert(not S:Pair(n,p))
n.features.NR_Vision_6=nil
assert(S:Pair(n,p))
ctx.write("Shrine anatomy, broken, missing and grafted sides, blindness and two donors passed")
shrine(n)
choose("Испытание Хамуры")
local stale=env.dialog().cb
env.reload()
stale(1)
assert(not state())
n.LingV=599
begin(n,"Испытание Хамуры")
assert(not state() and n.LingV==599)
n.LingV=1800
begin(n,"Испытание Хамуры")
tick(12)
shrine(n)
choose("Прервать обряд")
assert(not state().job and not state().path and n.LingV==1800)
local twice=begin(n,"Испытание Хамуры")
tick(59)
twice(1)
env.reload()
assert(state().job.elapsed==59)
tick(2)
assert(state().path=="hamura" and state().nights==0 and n.LingV==1200)
assert(not S:Offer(n,who()))
clock(30,19)
begin(n)
ctx.events.died(nil,n)
assert(not state().job and state().nights==0 and n.LingV==1200)
begin(n)
tick(8)
n.FightBody.IsFighting=true
tick(1)
n.FightBody.IsFighting=false
assert(not state().job and n.LingV==1200)
begin(n)
tick(30)
clock(31,1)
env.reload()
assert(not S:Offer(n,who()) and state().nights==1 and n.LingV==900)
clock(31,20)
begin(n)
clock(32,5.1)
tick(1)
assert(state().nights==1 and not state().job and n.LingV==900)
clock(32,21)
begin(n)
b.RightEye.Integrity=0
tick(1)
assert(not state().job and state().nights==1)
b.RightEye.Integrity=1
begin(n)
n.LingV=299
tick(30)
assert(not state().job and state().nights==1 and n.LingV==299)
n.LingV=900
begin(n)
tick(30)
assert(state().nights==2 and n.LingV==600)
clock(33,22)
local add=n.PropertyMgr.AddFeature
n.PropertyMgr.AddFeature=function() end
begin(n)
tick(30)
assert(state().nights==2 and not state().awake and n.LingV==600)
n.PropertyMgr.AddFeature=add
begin(n)
tick(29)
env.reload()
who().clan.cd.advanced=42
tick(1)
assert(state().awake and state().nights==3 and n.LingV==300 and n.features.NR_Tenseigan)
assert(who().clan.cd.advanced==41 and who().clan.xp.Hyuga==100)
assert(not S:Offer(n,who()) and not who().iris)
env.reload()
tick(1)
assert(n.LingV==300 and n.features.NR_Tenseigan)
b.LeftEye.Integrity=0
tick(1)
assert(not n.features.NR_Tenseigan and state().awake)
b.LeftEye.Integrity=1
tick(1)
assert(n.features.NR_Tenseigan and n.LingV==300)
assert(S:Warning(who()):find("Тенсейган"))
ctx.write("Shrine Hamura after expulsion, midnight, dawn, combat, qi, reload, cooldown and reactivation passed")
dofile("tests/lunar.lua")(ctx,env,n,b)
env.reset()
end
