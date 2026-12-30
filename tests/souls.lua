return function(ctx,env,scene,place)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local P=ctx.mods.NR_Paths
local a,ally,v,boss=actors[1],actors[2],actors[3],actors[4]
local key,choose=env.key,env.choose
local p,r,s
local function cast(i) key("Path"..(i+8)) end
local function setup(stage)
    scene(stage or 4)
    p=m.people[1]
    r=p.rinne
    s=P:State(r)
    v.Hp,v.MaxHp=100,100
    v.known.FightSkillEsoterica_2=true
    function a.LuaHelper:LearnEsoteric(id,attainment) assert(attainment) a.known[id]=true end
end
local function reload()
    env.reload()
    p=m.people[1]
    r=p.rinne
    s=r.paths
end
local function hit(amount,skill,target)
    a:AddLing(-amount)
    ctx.events.fn(nil,a,{[2]=target or v,[1]=skill})
    assert(not p.fault and not m.hitWarned)
end
setup(2)
s.human,s.preta,s.reserve=nil,nil,nil
s.deva,s.asura,s.cd.push=67,51,7
reload()
key("PathSouls")
assert(env.message():find("Чтение памяти") and env.message():find("Shift + F8",1,true))
assert(s.deva==67 and s.asura==51 and s.cd.push==7 and s.human==0 and s.preta==0 and s.reserve==0)
for i=1,8 do cast(i) end
assert(a.LingV==40000 and r.load==0 and not s.memory and not s.guard)
setup(3)
cast(2)
cast(4)
cast(8)
assert(not next(s.cd))
key("PathMenu")
choose("Путь Человека")
choose("Чтение памяти")
assert(a.msg:find("Пламя") and s.memory.id==3 and s.memory.time==25 and p.study[2]==0)
assert(s.human==6 and s.cd.human==4 and a.LingV==39860)
cast(3)
assert(v.damage==0)
tick(4)
cast(3)
assert(s.human==13 and v.damage>0 and v.effects.NR_SoulWound)
tick(4)
reload()
assert(s.memory.time==17 and s.memory.known.DamageSkill_2)
local qi=a.LingV
place(v,89,80)
cast(2)
place(v,54,50)
v.known.FightSkillEsoterica_2=nil
v.known.FightSkillEsoterica_1=true
cast(2)
assert(a.LingV==qi and s.memory and not s.cd.learn)
v.known.FightSkillEsoterica_2=true
cast(2)
assert(p.study[2]==30 and p.study[1]==0 and not s.memory and s.cd.learn==55)
a.FightBody.IsFighting=false
tick(2)
assert(p.study[2]>30 and not a.known.FightSkillEsoterica_2)
setup(3)
s.human=12
p.study[2]=88
a.level=3
cast(1)
tick(4)
cast(2)
tick(1)
assert(p.study[2]==100 and not a.known.FightSkillEsoterica_2)
a.level=4
tick(30)
assert(a.known.FightSkillEsoterica_2)
cast(1)
tick(25)
assert(not s.memory and not p.fault)
write("0.6.1 migration, mastery gate, memory expiry, target checks, partial study and manual level passed")

setup()
s.human=50
v.level,v.Hp,v.LingV=6,10,3999
local kills=0
function v.LuaHelper:Kill() kills=kills+1 self.killed=true v.IsAlive=false end
local function blocked()
    cast(4)
    assert(not env.dialog() and kills==0 and not next(s.cd) and a.LingV==40000)
end
blocked()
v.Hp,v.LingV=9,4000
blocked()
v.LingV,v.level=3999,7
blocked()
v.level,v.MaxHp=6,nil
blocked()
v.MaxHp,v.IsEliteEnemy=100,true
blocked()
v.IsEliteEnemy=false
place(boss,52,50)
boss.level,boss.Hp,boss.MaxHp,boss.LingV=1,1,100,0
blocked()
cast(1)
cast(6)
assert(not next(s.cd) and not s.memory)
cast(3)
assert(boss.damage>0 and not boss.effects.NR_SoulWound)
tick(4)
place(boss,82,88)
qi=a.LingV
cast(4)
assert(env.dialog().msg:find("Налётчик") and a.LingV==qi)
choose("Отмена")
cast(4)
local old=env.dialog().cb
reload()
old(1)
cast(4)
v.Hp=14
choose("Извлечь душу")
v.Hp=9
cast(4)
v.Camp=1
choose("Извлечь душу")
v.Camp=2
cast(4)
place(actors[5],51,50)
choose("Извлечь душу")
place(actors[5],95,90)
assert(kills==0 and v.IsAlive and a.LingV==qi and not s.cd.extract)
cast(4)
local once=env.dialog().cb
choose("Извлечь душу")
once(1)
assert(kills==1 and not v.IsAlive and s.cd.extract==150 and a.LingV==qi-math.ceil(720*0.943))
write("Strict execution thresholds, missing HP, elite, boss, cancel, stale and changed targets, single charge passed")

setup()
s.human=50
v.level,v.Hp,v.LingV=5,1,0
v.LuaHelper.Kill=function() return false end
cast(4)
choose("Извлечь душу")
assert(v.IsAlive and not s.cd.extract and a.LingV==40000)
local events=m.events
m.events=nil
cast(5)
m.events=events
assert(not s.guard and not s.cd.absorb and a.LingV==40000)
write("Unconfirmed Kill and unavailable combat events cancel without charging passed")

setup(3)
key("PathMenu")
choose("Путь Преты")
choose("Вытягивание ци")
assert(v.LingV==39400 and s.reserve==450 and a.LingV==39880 and s.preta==7)
cast(7)
assert(s.reserve==450)
tick(3)
reload()
a.LingV=a.MaxLing-70
cast(7)
assert(a.LingV==a.MaxLing and s.reserve==380 and s.cd.restoreQi==28)
tick(31)
s.reserve=1200
qi=a.LingV
cast(5)
cast(6)
assert(a.LingV==qi and v.LingV==39400 and s.reserve==1200)
a.LingV=38000
cast(7)
assert(s.reserve==600 and a.LingV==38600)
tick(3)
s.reserve=1197
cast(6)
assert(s.reserve==1200 and v.LingV==39396)
tick(34)
s.reserve=1199
cast(6)
assert(s.reserve==1200 and v.LingV==39394)
write("Preta menu, shared cooldown, drain conversion, reserve cap and no restoration overflow passed")

setup()
s.preta=35
cast(5)
assert(s.guard.id=="absorb" and s.guard.time==15 and s.reserve==0)
hit(0,"DamageSkill_1")
cast(1)
hit(0,"DamageSkill_2")
hit(400,nil)
hit(300,"UnknownSkill")
hit(100,"DamageSkill_1",ally)
hit(0,"DamageSkill_2")
assert(s.reserve==0)
hit(400,{Name="DamageSkill_2"})
assert(s.reserve==100 and s.guard.budget==500)
hit(3000,"DamageSkill_3")
assert(s.reserve==400 and s.guard.budget==200)
tick(3)
cast(8)
assert(not s.cd.barrier)
reload()
hit(800,"DamageSkill_1")
assert(s.reserve==400 and s.guard.time==12)
tick(1)
hit(850,"DamageSkill_1")
assert(s.reserve==600 and not s.guard)
cast(8)
qi=a.LingV
hit(400,"DamageSkill_1")
assert(a.LingV==qi-260 and s.reserve==600 and s.guard.budget==1060)
hit(200,nil)
hit(0,"DamageSkill_2")
assert(a.LingV==qi-460)
for j=1,4 do hit(1200,"DamageSkill_3") end
assert(not s.guard and a.LingV==qi-460-4800+1060)
write("Own costs, unrecognised hits, physical attacks, post-load baseline, guard exclusion and both refund caps passed")

setup()
s.preta=35
cast(8)
tick(20)
assert(not s.guard and s.cd.barrier==70)
cast(5)
cast(1)
hit(400,"DamageSkill_1")
key("RinneSwitch")
assert(not s.guard and not s.memory and s.reserve==100 and s.cd.absorb==36)
reload()
assert(s.reserve==100 and s.cd.absorb==36)
setup()
r.load=99
cast(1)
cast(5)
assert(not s.guard and not s.memory and not next(s.cd))
r.load=0
cast(1)
cast(5)
a.FightBody.IsFighting=false
tick(1)
assert(not s.guard and not s.memory and s.cd.read==21)
write("Barrier expiry, mode switch, overload, battle exit and persistent reserve passed")

local guide=assert(io.open("docs/proverka/proverka_v_0.6.2.md"))
local shortcut=guide:read("*a"):match("```lua\n(.-)\n```")
guide:close()
local command=assert(load(assert(shortcut)))
setup(1)
assert(not p.fault)
assert(not pcall(command)) -- shortcut refuses open eyes
key("Toggle")
a.FightBody.IsFighting=false
s.reserve,s.cd.absorb=450,17
command()
reload()
assert(s.human==50 and s.preta==35 and r.stage==4 and r.xp==800)
assert(s.reserve==450 and s.cd.absorb==17)
key("Toggle")
a.FightBody.IsFighting=true
tick(17)
for i=9,16 do
    local id=P.order[i]
    if id~="learn" then assert(not P:Blocked(a,p,id),id) end
end
cast(1)
tick(4)
assert(not P:Blocked(a,p,"learn"))
write("0.6.2 guide shortcut, saved cooldown and reserve, and all eight new keys passed")
end
