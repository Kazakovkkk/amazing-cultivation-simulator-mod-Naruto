return function(ctx,env,scene,place)
local m,L,actors=ctx.mod,ctx.mods.NR_Lunar,ctx.actors
local n,h,v,boss=actors[1],actors[2],actors[3],actors[4]
local key,choose=env.key,env.choose
local function start()
    scene(1)
    m:OnLoad({})
    n.features={NR_Blood_Hyuga=true,NR_Tenseigan=true}
    n.PropertyMgr.BodyData={GetPart=function() return {Integrity=1} end,PartIsBroken=function() return false end}
    n.RaceDefName="Human"
    local p=assert(ctx.mods.NR_Clans:Select(n))
    p.clan.xp.Hyuga=100
    p.clan.shrine={awake=true,nights=3}
    local s=L:State(p)
    s.xp,s.orbs=100,9
    key("ClanCloak")
    assert(s.active)
    return p,s,n.LingV
end
local p,s,qi=start()
local function open() key("ClanGuard") end
local function launch()
    open()
    choose("№2")
    assert(s.guardian and s.guardian.allyId==2 and s.guardian.left==15)
    assert(s.guardCD==120 and s.orbs==0 and n.LingV==qi-900 and n.features.NR_LunarCloak_0)
end
local function reload()
    env.reload()
    p=m.people[1]
    s=L:State(p)
end
local function free()
    assert(s.orbs==9 and n.LingV==qi and not s.guardian and not s.guardCD)
end
s.xp=95
assert(L:GuardReason(n,s))
s.xp=100
s.heat=325
assert(L:GuardReason(n,s))
s.heat=0
n.LingV=917
assert(L:GuardReason(n,s))
n.LingV=918
assert(not L:GuardReason(n,s))
n.LingV=qi
s.orbs=8
assert(L:GuardReason(n,s))
s.orbs=9
open()
assert(env.dialog().msg:find("9 → 0",1,true))
choose("Отмена")
free()
open()
place(h,67,50)
choose("№2")
free()
place(h,66,50)
place(v,75,50)
open()
choose("№2")
free()
place(v,74,50)
open()
s.heat=295
choose("№2")
free()
s.heat=0
open()
local stale=env.dialog().cb
reload()
stale(0)
free()
open()
local again=env.dialog().cb
choose("№2")
again(0)
assert(n.LingV==qi-900 and s.guardian and s.heat==175)
ctx.write("Guardian threshold, stale menus, cancellation, duplicate click and 16/8 boundaries passed")
local hit=ctx.mods.NR_Duel:PathPower(n)*.7
local function hits(actor,count)
    assert(math.abs(actor.damage-hit*count)<.001,actor.damage.." expected "..hit*count)
end
p,s,qi=start()
launch()
m:OnStep(0)
assert(s.guardian.left==15 and s.guardCD==120)
m:OnStep(.99)
hits(v,0)
m:OnStep(.01)
hits(v,1)
m:OnStep(4)
hits(v,2)
assert(s.guardian.left==10 and s.guardian.nextHit==2 and s.guardCD==115)
reload()
reload()
assert(n.LingV==qi-990 and s.heat==185 and s.guardian.nextHit==2 and s.guardCD==115)
m:OnStep(1)
assert(s.orbs==1 and n.features.NR_LunarCloak_1)
hits(v,2)
m:OnStep(9)
hits(v,5)
hits(h,0)
assert(not s.guardian and s.guardCD==105 and s.orbs==2 and s.regen==3 and s.heat==205)
assert(n.LingV==qi-1170 and n.features.NR_LunarCloak_2)
reload()
m:OnStep(105)
hits(v,5)
assert(s.guardCD==0 and s.orbs==9 and not s.guardian)
ctx.write("Guardian five attacks, payment, orbit, pause, two reloads, cooldown and accelerated clock passed")
p,s,qi=start()
m:OnStep(.75)
launch()
m:OnStep(.25)
reload()
m:OnStep(.74)
hits(v,0)
m:OnStep(.01)
hits(v,1)
place(h,80,80)
m:OnStep(6)
hits(v,1)
place(boss,84,80)
place(actors[5],76,80)
m:OnStep(3)
hits(boss,1)
assert(boss.moves==0)
boss.Camp=1
m:OnStep(5)
hits(actors[5],1)
hits(boss,1)
assert(not s.guardian and s.guardCD==105)
p,s,qi=start()
s.heat=300
launch()
m:OnStep(15)
hits(v,4)
assert(s.lock and not s.active and not s.guardian and s.guardCD==105)
for _,fps in ipairs({10,30,60}) do
    p,s,qi=start()
    s.heat=300
    launch()
    for i=1,13*fps do m:OnStep(1/fps) end
    hits(v,4)
    assert(s.lock and not s.active and not s.guardian)
end
ctx.write("Guardian overload preempts fifth hit at 10, 30 and 60 steps per second")
p,s,qi=start()
launch()
key("ClanCloak")
assert(not s.active and not s.guardian and s.guardCD==120)
p,s,qi=start()
launch()
h.Camp=2
m:OnStep(.1)
assert(not s.guardian)
p,s,qi=start()
launch()
n.PropertyMgr.BodyData.PartIsBroken=function(_,part) return part=="LeftEye" end
m:OnStep(1)
assert(not s.guardian)
hits(v,0)
p,s,qi=start()
launch()
h.IsAlive=false
m:OnStep(1)
assert(not s.guardian)
hits(v,0)
p,s,qi=start()
n.LingV,qi=918,918
launch()
m:OnStep(1)
assert(not s.guardian and not s.active and n.LingV==0)
hits(v,0)
p,s,qi=start()
local fake={clan={shrine={mantle={guardian={allyId=h.ID}}}}}
m.people[50]=fake
open()
choose("№2")
free()
m.people[50]=nil
local A=ctx.mods.NR_Art
local old=A.GuardianHit
A.GuardianHit=function() error("FX unavailable") end
launch()
m:OnStep(16)
A.GuardianHit=old
hits(v,5)
assert(not s.guardian and s.guardCD==104)
ctx.write("Guardian moving ally, retarget, boss, skipped hits, overload, interruption, ownership and missing FX passed")
end