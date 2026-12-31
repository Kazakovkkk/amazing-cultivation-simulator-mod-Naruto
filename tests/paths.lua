return function(ctx,env)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local P,R,G=ctx.mods.NR_Paths,ctx.mods.NR_Rinne,ctx.mods.NR_Gravity
local key,choose=env.key,env.choose
local a,ally,enemy,boss=actors[1],actors[2],actors[3],actors[4]
local p,r,s
local function near(a,b) assert(math.abs(a-b)<0.00001,tostring(a).." vs "..tostring(b)) end
-- Native grid arrays and NPC lists are zero-based. P2Key is deliberately
-- permissive about out-of-bounds x; the movement code must catch row wrap.
local grid={}
function grid:P2Key(x,y,clamp) assert(clamp==false) return x+y*100 end
function grid:KeyVaild(k) return k>=0 and k<10000 end
function grid:Key2P(k) return {[0]=k%100,[1]=math.floor(k/100)} end
local function at(x,y) return x+y*100 end
local walls,water,changes
local function scene()
    walls,water,changes={},{},{}
    CS.XiaWorld.GridMgr={Inst=grid}
    Map={Terrain={GetTerrain=function(_,k)
        return {IsWater=water[k]==true,DisplayName=changes[k] and "Cliff" or "Soil"}
    end},Things={GetThingsAtGrid=function(_,k)
        return {Count=walls[k] and 1 or 0}
    end}}
end
local function place(n,x,y)
    n.Key,n.ViewPos=at(x,y),{x=x,y=0,z=y}
    function n:SetPostion(k,sync)
        assert(sync and grid:KeyVaild(k) and not walls[k] and not water[k])
        self.moves=(self.moves or 0)+1
        local pos=grid:Key2P(k)
        place(self,pos[0],pos[1])
    end
end
local function setup(stage)
    env.reset()
    scene()
    p=env.grant(a)
    p.iris.eternal,p.iris.xp=true,160
    r=R:State(p)
    r.stage,r.xp,r.selected,r.route=stage,R.levels[stage].xp,true,"peace"
    m.focus=1
    key("Toggle")
    assert(p.active and R:Active(p))
    local list={Count=12}
    for i=1,12 do
        if i>=3 then
            actors[i]=actors[i] or {ID=i}
            env.setup(actors[i],2)
        end
        local v=actors[i]
        v.FightBody.IsFighting=true
        v.moves,v.IsEliteEnemy=0,false
        place(v,50+i,88)
        list[i-1]=v
    end
    ThingMgr.NpcList=list
    place(a,50,50)
    place(ally,50,51)
    place(enemy,54,50)
    s=nil
end
local function reload()
    env.reload()
    p=m.people[1]
    r=p.rinne
    s=r.paths
end
local function cast(i) key("Path"..i) end
-- No path table in an old save. An unavailable or stale action is free.
setup(1)
local legacy=m:OnSave()
assert(not legacy.people.npc1.rinne.paths)
reload()
key("PathCard")
assert(env.message():find("Шинра Тенсей") and env.message():find("Стадия 2"))
s=r.paths
local qi=a.LingV
cast(5)
cast(3)
cast(4)
assert(qi==a.LingV and r.load==0 and not next(s.cd))
key("PathMenu")
choose("Путь Дэвы")
local stale=env.dialog().cb
reload()
stale(0)
assert(enemy.damage==0 and a.LingV==qi)
key("PathMenu")
choose("Путь Дэвы")
m.focus=2
choose("Шинра Тенсей")
m.focus=1
assert(enemy.damage==0 and a.LingV==qi)
key("RinneSwitch")
cast(1)
key("RinneSwitch")
key("Toggle")
cast(1)
key("Toggle")
a.FightBody.IsFighting=false
cast(1)
a.FightBody.IsFighting=true
place(enemy,90,90)
cast(1)
place(enemy,54,50)
a.LingV=239
cast(1)
assert(a.LingV==239 and enemy.damage==0 and not next(s.cd) and r.load==0)
a.LingV=qi
local original=enemy.ReduceLingDamage
enemy.ReduceLingDamage=function() return false end
cast(1)
assert(s.deva==0 and a.LingV==qi and not next(s.cd))
enemy.ReduceLingDamage=original
key("RinneMenu")
choose("Боевые пути")
choose("Путь Дэвы")
choose("Шинра Тенсей")
assert(enemy.damage>0 and enemy.Key==at(58,50) and enemy.moves==1)
assert(a.LingV==qi-240 and r.load==10 and r.xp==6 and s.deva==6 and s.cd.push==22 and s.cd.deva==5)
assert(not legacy.people.npc1.rinne.paths)
qi=a.LingV
cast(2)
assert(a.LingV==qi)
tick(4)
reload()
assert(s.cd.push==18 and s.cd.deva==1 and s.deva==6)
tick(1)
cast(2)
assert(enemy.Key==at(52,50) and s.deva==12 and s.cd.pull==18 and s.cd.push==17)
assert(ally.moves==0 and ally.damage==0 and not next(ally.effects))
write("0.6.0 migration, stale choices, hit validation, paid push/pull and shared five-second recovery passed")

-- Keep the endpoint on a continuous, empty strip of land. Check oblique
-- moves, map boundaries, immune units and unavailable bindings.
setup(4)
walls[at(57,50)]=true
assert(G:Move(enemy,a.Key,8,false,2) and enemy.Key==at(56,50))
assert(not G:Move(enemy,a.Key,8,false,2))
place(enemy,51,51)
walls[at(52,51)]=true
assert(not G:Move(enemy,a.Key,5,false,2))
place(enemy,54,50)
water[at(55,50)]=true
assert(not G:Move(enemy,a.Key,4,false,2))
water[at(55,50)]=nil
changes[at(55,50)]=true
assert(not G:Move(enemy,a.Key,4,false,2))
changes[at(55,50)]=nil
place(ally,55,50)
assert(not G:Move(enemy,a.Key,4,false,2))
place(enemy,99,50)
assert(not G:Move(enemy,a.Key,4,false,2) and enemy.Key==at(99,50))
place(enemy,50,50)
assert(not G:Move(enemy,a.Key,4,false,2))
place(enemy,54,50)
place(ally,50,51)
enemy.SetPostion=function() end
assert(not G:Move(enemy,a.Key,4,false,2))
CS.XiaWorld.GridMgr=nil
cast(1)
assert(enemy.damage>0 and enemy.effects.NR_GravityDrag and enemy.Key==at(54,50))
setup(4)
place(enemy,90,90)
place(boss,53,50)
qi=a.LingV
cast(2)
assert(qi==a.LingV and boss.damage==0 and boss.moves==0)
for i=5,12 do place(actors[i],49+i,50) end
actors[5].IsEliteEnemy=true
s=P:State(r)
s.deva=64
cast(4)
assert(not next(s.cd))
s.deva=65
cast(4)
local affected=0
for i=4,12 do if actors[i].damage>0 then affected=affected+1 end end
assert(affected==8 and boss.damage>0 and actors[5].damage>0 and not next(boss.effects))
assert(boss.moves==0 and actors[5].moves==0 and not next(actors[5].effects))
assert(s.cd.great==180 and s.cd.deva==20 and s.deva==79 and s.asura==0)
near(r.load,45*0.82)
assert(a.LingV==qi-math.ceil(950*0.935))
write("Boundary, wall, corner, water, occupancy, missing API, boss and elite protection, great wave cap passed")

-- A sphere stays at the original point even if its first victim leaves.
setup(2)
s=P:State(r)
s.deva=25
place(enemy,72,50)
place(boss,73,50)
place(actors[5],75,50)
place(actors[6],76,50)
place(actors[7],77,50)
cast(3)
local damage=enemy.damage
assert(damage>0 and s.orb.center.x==72 and s.orb.left==6 and enemy.effects.NR_GravityWell)
assert(boss.damage>0 and not boss.effects.NR_GravityWell and boss.moves==0)
assert(actors[5].Key==at(74,50) and actors[5].effects.NR_GravityWell and actors[7].damage==0)
-- The second pulse has room to pull one more cell toward the original center.
place(enemy,85,50)
place(boss,73,54)
place(actors[6],90,90)
tick(1)
assert(actors[5].Key==at(73,50))
reload()
assert(s.orb.center.x==72 and s.orb.left==5 and s.cd.orb==77)
actors[5].Camp=1
local prior=actors[5].damage
m:OnStep(5)
assert(not s.orb and actors[5].damage==prior and not p.fault)
near(enemy.damage,damage)
near(boss.damage,7*damage)
local final=boss.damage
tick(1)
near(boss.damage,final)
write("Fixed gravity center, seven pulses, protection, changing allegiances and mid-sphere load passed")

-- Separate locks: Asura can fire during Deva's downtime.
setup(2)
s=P:State(r)
cast(5)
local hit=enemy.damage
assert(hit>0 and s.arms.left==4 and s.cd.arms==36 and s.cd.asura==3)
assert(s.asura==6 and s.deva==0)
qi=a.LingV
cast(6)
assert(a.LingV==qi)
cast(2)
assert(s.cd.deva==5 and a.LingV==qi-180)
local starting=enemy.damage
tick(2)
near(enemy.damage,starting)
reload()
tick(1)
near(enemy.damage,starting+hit)
m:OnStep(9)
near(enemy.damage,starting+hit*4)
assert(not s.arms and not p.fault)
setup(2)
place(boss,55,50)
place(actors[5],56,50)
place(actors[6],57,50)
cast(6)
s=r.paths
hit=enemy.damage
assert(hit>0 and boss.damage>0 and actors[5].damage>0 and actors[6].damage==0)
assert(s.salvo.left==2 and s.asura==7)
tick(1)
reload()
enemy.IsAlive=false
tick(1)
assert(not s.salvo and not p.fault)
near(enemy.damage,hit*2)
near(actors[6].damage,hit)
near(boss.damage,hit*3)
write("Independent path locks, five arm strikes and three retargeting salvos passed")

-- The ray follows duel priority, not the closest distraction. Half damage
-- on either side of the main target, no hits behind or outside the tube.
setup(3)
s=P:State(r)
place(enemy,70,50)
place(boss,60,51)
place(actors[5],74,50)
place(actors[6],54,52)
place(actors[7],48,50)
place(actors[8],88,50)
p.duel={id=enemy.ID,left=15,seen={},seconds=0}
s.asura=29
cast(7)
assert(enemy.damage==0)
s.asura=30
cast(7)
assert(enemy.damage>0 and s.cd.cannon==60)
near(boss.damage,enemy.damage/2)
near(actors[5].damage,enemy.damage/2)
for i=6,8 do assert(actors[i].damage==0) end
assert(ally.damage==0)
-- The body is a single, removable feature and must not survive a mode switch.
setup(2)
s=P:State(r)
s.asura=15
cast(8)
assert(s.body==15 and a.features.NR_MechBody and s.cd.body==72)
qi=a.LingV
tick(1)
near(a.LingV,qi-15+5)
reload()
tick(13)
assert(s.body==1 and a.features.NR_MechBody)
tick(1)
assert(not s.body and not a.features.NR_MechBody)
assert(s.cd.body==57)
tick(57)
cast(8)
assert(s.body)
key("RinneSwitch")
assert(not s.body and not a.features.NR_MechBody and s.cd.body==72)
reload()
key("RinneSwitch")
assert(P:Blocked(a,p,"body") and not a.features.NR_MechBody)
tick(3)
cast(5)
assert(s.arms)
a.FightBody.IsFighting=false
tick(1)
assert(not s.arms and s.cd.arms==35)
write("Cannon ray, target priority, half damage, mechanical body expiry, recovery and switch cleanup passed")
setup(5)
s=P:State(r)
s.deva,s.asura=100,100
assert(P:Cost(s,P.skills.great)==855)
cast(5)
tick(3)
cast(8)
assert(s.body and s.arms)
r.load=97
cast(1)
assert(not p.active and r.lock==DAY_SECOND and s.cd.push==22 and not s.body and not s.arms)
assert(not a.features.NR_MechBody and s.deva==100 and s.asura==100)
reload()
tick(2)
assert(r.lock==598 and s.cd.push==20 and s.cd.body==70)
assert(not P:Cast(a,p,"push") and a.msg:find("Откат"))
write("Path mastery cap, price floor, forced shutdown, save and recovery passed")

local guide=assert(io.open("docs/PATHS.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==1)
setup(1)
key("Toggle")
a.FightBody.IsFighting=false
commands[1]()
reload()
assert(r.stage==4 and r.xp==800 and s.deva==65 and s.asura==30)
key("Toggle")
a.FightBody.IsFighting=true
for i=1,8 do assert(not P:Blocked(a,p,P.order[i])) end
-- Refuse a defensive transformation that would dispel itself instantly.
r.load=99
qi=a.LingV
cast(8)
assert(not s.body and not s.cd.body and a.LingV==qi and not a.features.NR_MechBody)
r.load=0
key("PathMenu")
choose("Путь Асуры")
choose("Механическое тело")
assert(a.features.NR_MechBody and s.body==15)
key("Toggle")
assert(not a.features.NR_MechBody and not s.body)
local saved=s.cd.body
commands[1]()
assert(s.cd.body==saved and s.asura==38)
write("0.6.1 guide shortcut, all eight unlocks, safe body activation, menu cast and no cooldown reset passed")
dofile("tests/souls.lua")(ctx,env,setup,place)
dofile("tests/animals.lua")(ctx,env,setup,place)
dofile("tests/naraka.lua")(ctx,env,setup,place)
dofile("tests/outer.lua")(ctx,env,setup,place)
dofile("tests/personal.lua")(ctx,env,setup,place)
dofile("tests/ring.lua")(ctx,env,setup)
dofile("tests/raid.lua")(ctx,env,setup,place)
dofile("tests/tensei.lua")(ctx,env,setup,place)
dofile("tests/six.lua")(ctx,env,setup,place)
dofile("tests/karma.lua")(ctx,env,setup,place)
dofile("tests/guardian.lua")(ctx,env,setup,place)
dofile("tests/golden.lua")(ctx,env,setup,place)
dofile("tests/silver.lua")(ctx,env,setup,place,function() return walls,water end)
end
