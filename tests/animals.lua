return function(ctx,env,scene,place)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local P,R=ctx.mods.NR_Paths,ctx.mods.NR_Rinne
local key,choose=env.key,env.choose
local a,ally,v,boss=actors[1],actors[2],actors[3],actors[4]
local p,r,s
local function read()
    p=m.people[1]
    r=p.rinne
    s=P:State(r)
end
local function setup(stage)
    scene(stage or 4)
    read()
end
local function reload() env.reload() read() end
local function summon(i) key("Path"..(16+i)) end
setup(3)
s.animal,s.reserve,s.cd.absorb,s.human=nil,415,22,55
reload()
key("PathAnimals")
assert(env.message():find("Стадия 4") and env.message():find("Ctrl + F12",1,true))
assert(s.reserve==415 and s.human==55 and s.cd.absorb==22 and s.animal==0)
for i=1,4 do summon(i) end
assert(not s.spirit and a.LingV==40000 and r.load==0)
setup()
summon(2) summon(4)
v.Camp=1
summon(1)
v.Camp=2
assert(not s.spirit and a.LingV==40000 and not next(s.cd))
key("PathMenu")
choose("Путь Животных")
choose("Гончая")
assert(s.spirit.id=="hound" and a.LingV==39820 and s.animal==6)
tick(2)
assert(s.spirit.x==53 and s.spirit.delay==1 and v.damage==0)
local saved=m:OnSave()
tick(1)
local hit=v.damage
assert(hit>0 and v.effects.NR_HoundBite and a.LingV==39820-3*(22+6))
assert(saved.people.npc1.rinne.paths.spirit.delay==1)
v.damage=0
m:OnLoad(saved)
read()
tick(1)
assert(v.damage==hit and s.spirit.delay==3 and s.spirit.time==15 and s.cd.hound==29)
local qi=a.LingV
summon(3)
assert(s.spirit.id=="hound" and a.LingV==qi and s.animal==6)
v.Camp=1
place(boss,55,50)
tick(3)
assert(v.damage==hit and boss.damage>0 and not boss.effects.NR_HoundBite and ally.damage==0)
place(boss,95,95)
place(actors[5],70,50)
tick(1)
assert(s.spirit.x>54 and s.spirit.x<70)
actors[5].IsAlive=false
tick(11)
assert(not s.spirit and actors[5].damage==0 and s.cd.hound==14)
write("0.6.2 migration, summon menu, stage and mastery gates, one spirit, delayed hit, retarget and expiry passed")
setup()
for i=4,7 do place(actors[i],54,i+47) end
s.animal=12
summon(2)
m:OnStep(4)
assert(s.spirit.time==12 and v.damage>0 and boss.damage>0 and actors[5].damage>0)
assert(actors[6].damage==0 and actors[7].damage==0 and ally.damage==0)
assert(a.LingV==40000-257-4*(22+9))
key("PathRecall")
assert(not s.spirit and s.cd.falcon==40)
setup()
s.animal=30
summon(4)
tick(5)
assert(v.moves==1 and v.ViewPos.x==57 and v.damage>0)
v.IsEliteEnemy=true
tick(5)
assert(v.moves==1)
v.Camp=1
place(boss,54,50)
tick(5)
assert(boss.damage>0 and boss.moves==0 and not s.spirit)
write("Falcon three-target limit, fast-forward costs, recall, rhino knockback and boss protection passed")
setup()
s.asura=30
key("Path8")
summon(3)
assert(a.features.NR_CrabShell and a.features.NR_MechBody)
a.features.NR_CrabShell=nil
reload()
tick(4)
assert(a.features.NR_CrabShell and v.damage>0 and s.spirit.time==16)
key("PathMenu")
choose("Путь Животных")
choose("Отозвать духа")
assert(not s.spirit and not a.features.NR_CrabShell and a.features.NR_MechBody)
assert(s.cd.crab==36 and s.animal==6)
summon(3)
assert(not s.spirit)
for _,reason in ipairs({"toggle","switch","exit","low","overload","expire","death"}) do
    setup()
    summon(3)
    assert(a.features.NR_CrabShell)
    if reason=="toggle" then key("Toggle")
    elseif reason=="switch" then key("RinneSwitch")
    elseif reason=="exit" then a.FightBody.IsFighting=false tick(1)
    elseif reason=="low" then a.LingV=27 tick(1) assert(a.LingV==5 and p.active)
    elseif reason=="overload" then R:Strain(a,p,0,150)
    elseif reason=="expire" then tick(20)
    else a.IsAlive=false tick(1) end
    assert(not s.spirit and not a.features.NR_CrabShell and not p.fault,reason)
end
write("Crab shield restored on load and removed on recall, switch, close, battle exit, low qi, overload, expiry and death passed")
-- Two owners have independent timers, fees and shields. A missing NPC can
-- still carry its old feature when it becomes available on the map again.
setup()
local other=env.grant(ally)
other.iris.eternal=true
local second=R:State(other)
second.stage,second.xp,second.selected=4,800,true
m:SetGaze(ally,other,true)
summon(3)
assert(P:Cast(ally,other,"crab"))
tick(1)
assert(a.features.NR_CrabShell and ally.features.NR_CrabShell)
actors[1]=nil
tick(1)
actors[1]=a
tick(1)
assert(not a.features.NR_CrabShell and not s.spirit and not p.fault)
assert(ally.features.NR_CrabShell and second.paths.spirit.time==17)
write("Independent spirits and shield cleanup on return to the map passed")
setup(1)
local guide=assert(io.open("docs/proverka/proverka_v_0.6.3.md"))
local shortcut=guide:read("*a"):match("```lua\n(.-)\n```")
guide:close()
local command=assert(load(assert(shortcut)))
assert(not pcall(command))
key("Toggle")
a.FightBody.IsFighting=false
s.reserve,s.cd.hound=150,9
command()
reload()
assert(r.stage==4 and r.xp==800 and s.animal==30 and s.reserve==150 and s.cd.hound==9)
key("Toggle")
a.FightBody.IsFighting=true
tick(9)
for i=17,20 do assert(not P:Blocked(a,p,P.order[i])) end
write("0.6.3 guide command, all four unlocks and retained reserve and cooldown passed")
end
