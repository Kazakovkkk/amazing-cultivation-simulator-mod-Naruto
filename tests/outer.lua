return function(ctx,env,scene,place)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local key,choose=env.key,env.choose
local O,R,P=ctx.mods.NR_Outer,ctx.mods.NR_Rinne,ctx.mods.NR_Paths
local a,ally,v,boss=actors[1],actors[2],actors[3],actors[4]
local p,r,s,t
local function read()
    p=m.people[1]
    r=p.rinne
    s=P:State(r)
    t=O:State(p)
end
local function setup(stage)
    scene(stage or 5)
    read()
    a.FightBody.IsFighting=false
    for i=5,12 do actors[i].IsCorpse=false end
end
local function fallen(i)
    local dead=actors[i]
    dead.IsAlive,dead.IsCorpse,dead.level=false,true,i
    O:Death(dead)
    return m.remains[tostring(i)]
end
local function bind(k,i)
    assert(O:Bind(a,p,k,fallen(i)))
    assert(not actors[i].IsAlive and actors[i].IsCorpse)
end
local function reload()
    env.reload()
    read()
end
setup(4)
s.outer=nil
s.reserve,s.animal,s.cd.limb=235,31,42
reload()
key("PathOuter")
assert(env.message():find("V стадия") and s.reserve==235 and s.animal==31 and s.cd.limb==42)
assert(not O:Bind(a,p,"deva",fallen(5)) and a.LingV==40000)
setup()
O:Death(ally)
boss.IsAlive=false
O:Death(boss)
actors[6].IsEliteEnemy=true
assert(not fallen(6))
assert(not next(m.remains))
local dead=actors[5]
dead.IsAlive,dead.IsCorpse=false,true
ctx.events.died(nil,dead)
assert(m.remains["5"] and m.remains["5"].level==9)
local function first()
    key("PathMenu")
    choose("Внешний путь")
    choose("Назначить тела")
    choose("Дэва")
    choose("№5")
end
first()
choose("Отмена")
assert(not next(t.slots) and a.LingV==40000)
first()
local stale=env.dialog().cb
reload()
stale(1)
assert(not next(t.slots) and a.LingV==40000)
first()
dead.IsAlive=true
choose("Привязать")
assert(not next(t.slots) and a.LingV==40000)
dead.IsAlive=false
first()
local cb=env.dialog().cb
cb(1) cb(1)
assert(a.LingV==39600 and t.slots.deva.id==5 and not t.slots.deva.on)
assert(#O:Sources()==0)
local other=env.grant(ally)
other.iris.eternal=true
local second=R:State(other)
second.stage,second.xp,second.selected=5,1400,true
ally.FightBody.IsFighting=false
m:SetGaze(ally,other,true)
assert(not O:Bind(ally,other,"human",t.slots.deva))
key("PathOuter")
choose("Назначить тела")
choose("Дэва")
choose("Включить")
assert(t.slots.deva.on and a.features.NR_LinkSight)
key("PathLinks")
assert(env.message():find("10 ци/с") and env.message():find("№5"))
key("PathLinkToggle")
assert(not t.slots.deva.on and not a.features.NR_LinkSight)
t.slots.deva.hp=51
key("PathOuter")
choose("Назначить тела")
choose("Дэва")
choose("Разорвать связь")
choose("Освободить")
assert(m.remains["5"].hp==51 and not t.slots.deva)
assert(O:Bind(ally,other,"human",m.remains["5"]))
assert(O:State(other).slots.human.hp==51)
write("Outer Path migration, actual death callback, stage, menu, stale and duplicate confirmations, exclusive binding and release passed")
for size,fee in ipairs({10,25,45,70,100,140}) do
    setup()
    for i=1,size do bind(O.order[i],i+4) end
    key("PathLinkToggle")
    assert(O:Count(t)==size and a.features.NR_LinkSight)
    local qi=a.LingV
    m:OnStep(3)
    assert(a.LingV==qi-3*(fee+25),size)
    reload()
    tick(1)
    assert(O:Count(t)==size and a.LingV==qi-4*(fee+25))
    a.LingV=25+fee-1
    tick(1)
    assert(O:Count(t)==0 and a.LingV==fee-1 and p.active and not a.features.NR_LinkSight)
end
write("All six upkeep tiers, accelerated time, saved active squad, insufficient qi and shared sight cleanup passed")
setup()
for i,k in ipairs(O.order) do bind(k,i+4) end
key("PathLinkToggle")
a.FightBody.IsFighting=true
place(actors[11],56,52)
place(actors[12],56,53)
place(boss,57,54)
tick(2)
assert(v.damage==0)
reload()
tick(1)
assert(v.damage>0 and v.effects.NR_HoundBite and t.slots.animal.hp==96)
local dmg=v.damage
tick(1)
assert(v.damage>dmg and actors[11].damage>0 and actors[12].damage>0 and boss.damage==0)
tick(1)
assert(s.reserve==60 and v.LingV==39940)
tick(1)
assert(v.moves==1 and t.slots.animal.hp==100 and t.slots.naraka.hp==96)
tick(2)
assert(v.effects.NR_SoulWound and ally.damage==0)
s.reserve=1197
tick(2)
assert(s.reserve==1200 and v.LingV==39937)
local before=v.damage
v.Camp=1
tick(6)
assert(v.damage==before and not boss.effects.NR_HoundBite and not boss.effects.NR_SoulWound and boss.moves==0)
key("RinneSwitch")
assert(O:Count(t)==0 and not a.features.NR_LinkSight)
write("Six distinct actions, save before a strike, capped drain, repair, changing camps, boss protection and mode switch passed")
setup()
bind("human",5)
key("PathLinkToggle")
key("PathOuter")
choose("Перейти в охрану")
assert(t.guard)
a.FightBody.IsFighting=true
place(v,68,50)
tick(9)
assert(v.damage==0)
key("PathOuter")
choose("Перейти в натиск")
tick(4)
assert(v.damage>0)
t.slots.human.hp=5
ctx.events.fn(nil,a,{[2]=v,[1]="DamageSkill_1"})
tick(1)
assert(t.slots.human.hp==0 and not t.slots.human.on and not a.features.NR_LinkSight)
a.FightBody.IsFighting=false
local qi=a.LingV
key("PathNaraka")
choose("Восстановить тело")
choose("Человек")
choose("Восстановить")
assert(t.slots.human.hp==100 and not t.slots.human.on and a.LingV==qi-300 and s.cd.naraka==15)
key("PathLinkToggle")
actors[5].IsAlive=true
tick(1)
assert(not t.slots.human.on and not a.features.NR_LinkSight)
actors[5].IsAlive=false
key("PathLinkToggle")
R:Strain(a,p,0,150)
assert(not t.slots.human.on and not a.features.NR_LinkSight)
write("Defend, advance, loss on hit, Naraka restoration, return to life and overload shutdown passed")
setup(1)
local guide=assert(io.open("docs/proverka/proverka_v_0.6.5.md"))
local shortcut=guide:read("*a"):match("```lua\n(.-)\n```")
guide:close()
local command=assert(load(assert(shortcut)))
assert(not pcall(command))
key("Toggle")
s.reserve,s.animal,s.cd.hound=412,66,8
command()
assert(not pcall(command))
reload()
assert(r.stage==5 and r.xp==1400 and s.reserve==412 and s.animal==66 and s.cd.hound==8)
key("Toggle")
key("PathLinkToggle")
local start=a.LingV
tick(3)
assert(O:Count(t)==6 and a.LingV==start-495)
actors[1]=nil
tick(1)
actors[1]=a
tick(1)
assert(O:Count(t)==0 and not a.features.NR_LinkSight and not p.fault)
setup()
local dead=actors[7]
dead.IsCorpse,dead.IsAlive=true,false
assert(#O:Sources()==1)
assert(#O:Sources()==1)
dead.IsAlive=true
assert(#O:Sources()==0)
for i=1,28 do
    local corpse={ID=100+i,IsAlive=false,Race=v.Race,LuaHelper=v.LuaHelper}
    O:Death(corpse)
end
assert(#O:Sources()==24 and not m.remains["104"] and m.remains["105"])
setup()
bind("asura",5)
key("PathLinkToggle")
a.IsAlive=false
ctx.events.died(nil,a)
tick(1)
assert(m.remains["5"] and not m.remains["5"].on and not next(t.slots) and not a.features.NR_LinkSight)
write("Dead owner releases bound records and stops upkeep passed")
write("0.6.5 training squad, 495 qi for 3 seconds, map exit, corpse discovery and bounded history passed")
end
