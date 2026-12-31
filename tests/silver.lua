return function(ctx,env,scene,place,obstacles)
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
    s.xp,s.orbs=50,7
    key("ClanCloak")
    assert(s.active)
    return p,s,n.LingV
end
local p,s,qi=start()
local function open() key("ClanWheel") end
local function selfCast() open() choose("Вокруг себя") end
local function free()
    assert(n.LingV==qi and s.orbs==7 and (s.wheelCD or 0)==0 and v.moves==0)
end
s.xp=49
open()
free()
s.xp=50
open()
assert(env.dialog().msg:find("щит +8%",1,true))
choose("Отмена")
free()
open()
n.FightBody.IsFighting=false
choose("Вокруг себя")
n.FightBody.IsFighting=true
free()
open()
n.LingV=359
choose("Вокруг себя")
assert(n.LingV==359 and not s.wheelCD)
n.LingV=qi
open()
s.orbs=2
choose("Вокруг себя")
assert(s.orbs==2 and not s.wheelCD)
s.orbs=7
open()
s.heat=425
choose("Вокруг себя")
free()
s.heat=0
open()
h.Camp=2
choose("№2")
h.Camp=1
free()
open()
place(h,67,50)
choose("№2")
free()
open()
local stale=env.dialog().cb
env.reload()
stale(0)
assert(not L:State(m.people[1]).wheelCD and n.LingV==qi and v.moves==0)
ctx.write("Silver Wheel menu, preview, resource checks, camp, distance and stale callback passed")
p,s,qi=start()
place(h,63,50)
place(v,65,50)
place(boss,63,52)
place(actors[5],61,50)
place(actors[6],63,48)
place(actors[7],63,53)
place(actors[8],67,54)
place(actors[9],63,49)
actors[9].IsEliteEnemy=true
place(actors[10],64,50)
actors[10].FightBody.IsFighting=false
-- Clear the vertical lanes, but keep a nearby boss and elite.
place(boss,62,51)
place(actors[9],62,49)
open()
local twice=env.dialog().cb
choose("№2")
twice(1)
assert(v.moves==1 and v.ViewPos.x==70 and actors[5].ViewPos.x==56)
assert(actors[6].moves==1 and actors[7].moves==1 and actors[8].moves==0)
assert(n.moves==0 and h.moves==0 and boss.moves==0 and actors[9].moves==0 and actors[10].moves==0)
assert(s.orbs==4 and s.wheelCD==32 and s.xp==55 and s.heat==75 and n.LingV==qi-360)
assert(n.features.NR_LunarCloak_4 and not n.features.NR_LunarCloak_7)
env.reload()
p=m.people[1]
s=L:State(p)
ctx.tick(1)
open()
assert(s.wheelCD==31 and v.moves==1 and s.orbs==4 and s.regen==1)
m:OnStep(31)
assert(s.wheelCD==0 and s.orbs==7 and v.moves==1)
ctx.write("Silver Wheel four enemies, allied center, boss immunity, single payment, cooldown and reload passed")
p,s,qi=start()
local walls,water=obstacles()
walls[5055]=true
selfCast()
free()
walls[5055]=nil
water[5055]=true
selfCast()
free()
water[5055]=nil
place(v,59,50)
selfCast()
free()
place(v,58,50)
walls[5061]=true
s.heat=425
s.xp=100
selfCast()
assert(v.ViewPos.x==60 and v.moves==1 and s.lock and not s.active and s.xp==100 and s.orbs==4)
assert(s.heat==500 and s.wheelCD==32 and n.LingV==qi-360)
p,s,qi=start()
local fx=ctx.mods.NR_Art
local flash=fx.Flash
fx.Flash=function() error("simulated visual failure") end
selfCast()
fx.Flash=flash
assert(v.moves==1 and s.orbs==4 and n.LingV==qi-360)
ctx.write("Silver Wheel walls, water, partial displacement, range, overload and missing FX passed")
end
