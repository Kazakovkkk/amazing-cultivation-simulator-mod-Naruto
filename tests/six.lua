return function(ctx,env,scene)
local m,a=ctx.mod,ctx.actors[1]
local U,R,P,O=ctx.mods.NR_Six,ctx.mods.NR_Rinne,ctx.mods.NR_Paths,ctx.mods.NR_Outer
local key,choose=env.key,env.choose
local p,r,s
local function start(stage)
    scene(stage)
    p=m.people[1]
    r=p.rinne
    s=P:State(r)
end
start(1)
r.paths=nil
key("RinneMenu")
choose("Карта шести путей")
assert(env.message():find("Чибаку Тенсей") and env.message():find("Стадия II + 25%",1,true))
assert(not r.paths and p.active and a.LingV==40000)
local d=U:Read(a,p)
assert(d.rows[1].open==2 and d.rows[2].open==0 and d.rows[6].open==0)
assert(d.rate=="12 ци/с")
key("Toggle")
assert(U:Read(a,p).rate=="0 ци/с")
start(5)
for _,k in ipairs(O.order) do s[k]=100 end
s.cd.naraka=8
s.cd.push=12
d=U:Read(a,p)
for _,row in ipairs(d.rows) do assert(row.open==4 and row.total==4) end
assert(d.rows[6].note=="Откат пути · 8 с" and d.rows[1].note=="Откат · 12 с" and d.rows[1].detail=="Шинра Тенсей")
r.tensei={weak=5.1,left=340.1}
assert(U:Report(U:Read(a,p)):find("341 дн. · штраф 6 дн.",1,true))
ctx.write("Six paths menu, gates, mastery, cooldown, ritual and zero-cost preview passed")
-- Exact boundary, with the jump to stage V and the +15% strain surcharge.
start(4)
r.xp,r.load=1394,32
local def=P.skills.crab
local nextCost=R:Budget(r,def)
assert(math.abs(nextCost-36.75)<1e-8)
a.LingV=256.74
key("Path19")
assert(not s.spirit and not s.cd.crab and s.animal==0 and r.xp==1394 and a.LingV==256.74)
a.LingV=256.75
key("Path19")
assert(s.spirit and r.stage==5 and a.LingV==36.75 and U:Read(a,p).rate=="36,75 ци/с")
ctx.tick(1)
assert(s.spirit and s.spirit.time==19 and a.LingV==0 and not p.fault)
start(4)
r.load=90.85
assert(P:Blocked(a,p,"crab"):find("Перегрузка") and not s.spirit)
start(5)
local t=O:State(p)
t.slots.human={id=-1,hp=100,on=true,delay=3,x=50,y=0,z=51}
a.LingV=262
key("Path19")
assert(not s.spirit and not s.cd.crab and a.LingV==262)
a.LingV=263
key("Path19")
assert(s.spirit and U:Read(a,p).rate=="43 ци/с")
assert(O:Toggle(a,p,"human"))
a.LingV=42
assert(not O:Toggle(a,p,"human") and not t.slots.human.on)
a.LingV=43
assert(O:Toggle(a,p,"human"))
ctx.tick(1)
assert(s.spirit and t.slots.human.on and a.LingV==0)
ctx.write("First-second budget including strain, stage increase, spirit and squad in either order passed")
start(5)
local old=m:OnSave()
local x=old.people.npc1.rinne
x.days,x.tries,x.recovery=nil,nil,nil
x.paths={deva=81,reserve=727,cd={orb=23},outer={},spirit={id="crab",time=0}}
x.personal={owner=1,first={id="limbo",xp=33}}
x.tensei={left=198,target=2}
m:OnLoad(old)
p=m.people[1]
r=p.rinne
s=r.paths
assert(r.days and r.tries==0 and r.recovery==0 and not s.spirit and s.outer.slots)
assert(r.tensei.weak==0 and r.tensei.left==198 and s.deva==81 and s.asura==0 and s.cd.orb==23)
assert(r.personal.first.xp==33 and r.personal.first.cd==0 and s.reserve==727)
assert(not x.days and not x.paths.outer.slots and x.paths.spirit and not x.personal.first.cd)
env.reload()
ctx.tick(1)
assert(m.people[1].rinne.paths.cd.orb==22 and not m.people[1].fault)
start(5)
local saved=m:OnSave()
local b=saved.people.npc1
b.rinne.implant,b.rinne.origin=5,"Donor"
b.rinne.personal={owner=5,first={id="limbo",cd=9,xp=15}}
b.iris.ring,b.iris.borrowed,b.iris.left="left",true,nil
b.rinne.paths.factor=1
m:OnLoad(saved)
p=m.people[1]
r=p.rinne
assert(r.paths.factor==3 and U:Read(a,p).rate=="75 ци/с")
a.LingV=758
key("Path19")
assert(not r.paths.spirit and a.LingV==758)
a.LingV=759
key("Path19")
assert(r.paths.spirit and U:Read(a,p).rate=="99 ци/с")
env.reload()
ctx.tick(1)
assert(a.LingV==0 and m.people[1].rinne.paths.spirit.time==19 and not m.people[1].fault)
ctx.write("Partial records, saved cooldowns, no mutation and restored implant multiplier passed")
start(5)
local art=ctx.mods.NR_Art
local flash,seen=art.Flash,{}
art.Flash=function(_,actor,kind)
    assert(actor==a)
    seen[#seen+1]=kind
end
r.load=79.9
R:Strain(a,p,0,1)
R:Strain(a,p,0,1)
assert(#seen==1 and seen[1]=="strain" and a.features.NR_RinneStrain)
R:Strain(a,p,0,30)
art.Flash=flash
assert(#seen==2 and seen[2]=="collapse" and not p.active and r.lock==DAY_SECOND)
assert(not a.features.NR_RinneStrain)
ctx.write("Single strain warning on crossing 80 percent and shutdown at 100 passed")
end
