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
    s.xp,s.orbs=75,7
    key("ClanCloak")
    assert(s.active)
    return p,s,n.LingV
end
local p,s,qi=start()
local function open() key("ClanGold") end
local function launch()
    open()
    choose("№3")
    assert(s.golden and s.golden.left==1 and not s.goldCD and v.damage==0)
end
s.xp=74
open()
assert(not s.golden)
s.xp=75
open()
assert(env.dialog().msg:find("щит +2%",1,true))
choose("Отмена")
open()
s.orbs=5
choose("№3")
assert(not s.golden)
s.orbs=7
open()
n.LingV=649
choose("№3")
assert(not s.golden)
n.LingV=qi
open()
place(v,75,50)
choose("№3")
assert(not s.golden)
place(v,54,50)
open()
s.heat=375
choose("№3")
assert(not s.golden)
s.heat=0
open()
local stale=env.dialog().cb
env.reload()
stale(0)
assert(not L:State(m.people[1]).golden and n.LingV==qi)
ctx.write("Golden Wheel threshold, preview, stale menu, resource and range checks passed")

p,s,qi=start()
place(h,52,50)
place(boss,74,50)
place(actors[5],49,50)
place(actors[6],60,52)
place(actors[7],75,50)
place(actors[8],56,51)
actors[8].FightBody.IsFighting=false
place(actors[9],60,49)
ThingMgr.NpcList[12]=actors[9]
ThingMgr.NpcList.Count=13
launch()
local g=s.golden
open()
assert(s.golden==g)
m:OnStep(.375)
place(v,54,54)
place(n,50,53)
place(actors[10],55,50)
assert(s.golden.left==.625)
env.reload()
s=L:State(m.people[1])
m:OnStep(.624)
assert(s.golden and boss.damage==0 and s.orbs==7)
m:OnStep(.001)
local damage=ctx.mods.NR_Duel:PathPower(n)*3
assert(not s.golden and s.goldCD==60 and boss.damage==damage and boss.moves==0)
assert(h.damage==0 and v.damage==0 and actors[9].damage==damage and actors[10].damage==damage)
for i=5,8 do assert(actors[i].damage==0) end
assert(s.orbs==1 and s.xp==80 and s.heat==125 and n.LingV==qi-650)
assert(n.features.NR_LunarCloak_1 and not n.features.NR_LunarCloak_7)
env.reload()
s=L:State(m.people[1])
ctx.tick(59)
assert(s.goldCD==1 and s.orbs==9 and boss.damage==damage)
ctx.tick(1)
assert(s.goldCD==0 and s.xp==80)
ctx.write("Golden Wheel fixed corridor, boss, movement, timing, duplicate IDs, mid-cast reload and cooldown passed")
p,s,qi=start()
for i=4,10 do place(actors[i],51+i,50) end
open()
choose("Далее")
choose("Назад")
choose("№3")
ctx.tick(1)
for i=3,7 do assert(actors[i].damage==damage) end
for i=8,10 do assert(actors[i].damage==0) end
assert(s.heat==127 and n.LingV==qi-668 and s.xp==80 and s.orbs==1)
p,s,qi=start()
launch()
place(v,54,52)
ctx.tick(1)
assert(v.damage==0 and not s.golden and not s.goldCD and s.orbs==7 and n.LingV==qi-18)
launch()
key("ClanCloak")
assert(not s.golden and not s.active)
ctx.tick(1)
assert(v.damage==0 and s.orbs==7)
p,s,qi=start()
launch()
n.LingV=649
ctx.tick(1)
assert(v.damage==0 and not s.golden and s.orbs==7 and not s.goldCD)
p,s,qi=start()
launch()
n.features.NR_Tenseigan=nil
m:OnStep(.1)
assert(not s.golden and v.damage==0)
p,s,qi=start()
launch()
n.IsAlive=false
m:OnStep(.1)
assert(not s.golden and v.damage==0)
n.IsAlive=true
p,s,qi=start()
s.heat,s.xp=375,100
local A=ctx.mods.NR_Art
local old=A.Flash
A.Flash=function() error("No renderer") end
place(v,54,54)
place(boss,60,62)
launch()
m:OnStep(3)
A.Flash=old
assert(s.lock and not s.active and s.heat==500 and s.xp==100 and s.goldCD==58)
assert(v.damage==damage and boss.damage==damage and boss.moves==0)
ctx.write("Golden Wheel pagination, cap, miss, interruption, diagonal strike, overload and missing FX passed")
end