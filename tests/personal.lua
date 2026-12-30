return function(ctx,env,scene,place)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local a,ally,v,boss=actors[1],actors[2],actors[3],actors[4]
local key,choose=env.key,env.choose
local G,R,D=ctx.mods.NR_Personal,ctx.mods.NR_Rinne,ctx.mods.NR_Duel
local p,r,g
local function read()
    p=m.people[1]
    r=p.rinne
    g=r.personal
end
local function reload() env.reload() read() end
local function entry(id,xp) return {id=id,xp=xp or 0,cd=0} end
local function setup(id,xp,second)
    scene(3)
    read()
    for _,n in ipairs({a,ally,v,boss}) do
        n.Hp,n.MaxHp=100,100
        function n:AddHealth(delta) self.Hp=math.min(self.MaxHp,self.Hp+delta) end
    end
    if id then
        g={owner=a.ID,first=entry(id,xp),second=second and entry(second),revealed=true}
        r.personal=g
    end
end
local function cast() key("PathPersonalFirst") end
local function close(x,y) assert(math.abs(x-y)<0.0001,x.." vs "..y) end
setup()
r.stage=2
key("PathPersonalCard")
assert(env.message():find("III"))
cast()
assert(a.LingV==40000)
r.stage,r.xp=3,400
r.paths={reserve=159,animal=78,cd={crab=8},deva=0,asura=0}
reload()
tick(1)
read()
local first=g.first.id
assert(g.owner==1 and g.revealed and r.paths.reserve==159 and r.paths.cd.crab==7)
reload()
assert(g.first.id==first and p.iris.history:find(G.skills[first].name,1,true))
local seen,pairsCount={},0
for id=1,10000 do
    local carrier=setmetatable({ID=id},{__index=a})
    local test=G:Draw(carrier,p)
    seen[test.first.id]=true
    if test.second then
        pairsCount=pairsCount+1
        assert(test.first.id~=test.second.id)
    end
end
for _,id in ipairs(G.order) do assert(seen[id],id) end
assert(pairsCount>=190 and pairsCount<=210,pairsCount)
local base=G:Weights(a,p)
m.family.members.p1={home=1,parents={p2=2}}
m.family.homes.h1={mother=2,father=8}
m.people[2]={rinne={personal={owner=2,first=entry("limbo",100),second=entry("winter")}}}
local boosted=G:Weights(a,p)
assert(boosted.limbo==base.limbo*1.5 and boosted.winter==base.winter*1.5)
m.people[2].rinne.personal.owner=7
assert(G:Weights(a,p).limbo==base.limbo)
a.features.NR_Blood_Hyuga=true
p.elements={xp={fire=100,water=100},known={wind_water=true}}
local extra=G:Weights(a,p)
assert(extra.reveal>base.reveal and extra.winter>base.winter and extra.ashes>base.ashes)
write("0.6.5 migration, ten possible techniques, two distinct gifts in "..pairsCount.."/10000 draws, parent, clan and elemental weights passed")
for rank=0,4 do
    setup("limbo",rank*25,"winter")
    place(actors[5],55,50)
    key("PathPersonalMenu")
    choose("Лимбо")
    local b=g.shadows
    assert(b.count==math.min(rank+1,4) and g.first.xp==math.min(rank*25+5,100))
    local price=a.LingV
    cast()
    assert(price==a.LingV and g.first.cd==38)
    m:OnStep(.4)
    assert(v.damage==0)
    reload()
    m:OnStep(.59)
    assert(v.damage==0)
    m:OnStep(.01)
    close(v.damage,b.power*(b.count+(rank==4 and .85 or 0)))
    assert((actors[5].damage>0)==(rank==4))
    local damage=v.damage
    tick(1)
    assert(v.damage==damage and not g.shadows and g.second.xp==0)
    key("PathPersonalSecond")
    assert(g.second.xp==5 and g.second.cd==62 and v.effects.NR_DeepFreeze)
    assert(g.first.cd>0 and g.first.cd<38)
end
setup("limbo")
cast()
v.Camp=1
tick(1)
assert(v.damage==0 and not g.shadows)
setup("limbo")
cast()
key("RinneSwitch")
tick(1)
assert(v.damage==0 and not g.shadows)
write("Limbo thresholds, exact hit timing, save mid-dash, shockwave, independent secondary slot and cancelled strikes passed")
setup("limbo")
cast()
p.iris.left.owner=9
tick(1)
assert(v.damage==0 and not g.shadows)
setup("swap")
local oldA,oldV=a.Key,v.Key
cast()
assert(a.Key==oldV and v.Key==oldA and g.first.xp==5)
setup("swap")
v.SetPostion=function() error("blocked") end
cast()
assert(a.Key==oldA and v.Key==oldV and a.LingV==40000 and r.load==0 and g.first.xp==0)
setup("swap")
v.IsEliteEnemy=true
cast()
assert(a.Key==oldA and v.Key==oldV and a.LingV==40000)
setup("portal")
Map.Things.GetThingsAtGrid=function() return {Count=1} end
cast()
assert(a.Key==oldA and v.damage==0 and a.LingV==40000)
Map.Things.GetThingsAtGrid=function() return {Count=0} end
cast()
assert(a.ViewPos.x==55 and v.Key==oldV and v.damage>0)
write("Safe swap, rollback, protected enemies, blocked map and portal attack passed")
setup("rewind",100)
cast()
assert(g.first.xp==100 and g.first.cd==0)
tick(1)
a.Hp=90
tick(2)
assert(not g.frames.old)
tick(1)
assert(g.frames.old.hp==100 and g.frames.older.hp==90)
a.Hp=100
m:Spend(a,1200)
cast()
assert(g.first.cd==0)
a:AddLing(-2400)
a.Hp=35
reload()
local before=a.LingV
cast()
assert(a.LingV==before+1700-495 and a.Hp==65 and not g.frames and g.first.cd==95)
setup("tree")
local ambient=260
Map.Ling={GetLing=function() return ambient end,AddLing=function(_,k,amount) assert(k==a.Key) ambient=ambient+amount end}
cast()
assert(ambient==260 and a.LingV==40000)
ally.LingV,ally.Hp=3000,66
v.LingV=280
cast()
assert(ambient==240 and ally.LingV==3120 and ally.Hp==71 and v.LingV==280)
write("Rewind health and qi caps, no refund of paid skills, ambient tree energy and ally-only regeneration passed")
setup("edict")
place(boss,51,50)
cast()
assert(not boss.effects.NR_HeavenSeal and v.effects.NR_HeavenSeal)
setup("reveal")
place(boss,52,50)
v.IsHide=true
cast()
assert(v.effects.NR_Exposed and a.effects.NR_TrueSight and not boss.effects.NR_Exposed and v.IsHide)
setup("winter")
place(boss,53,50)
cast()
assert(v.effects.NR_DeepFreeze and boss.damage>0 and not boss.effects.NR_DeepFreeze)
setup("reflect")
cast()
local function hit(amount,name)
    a:AddLing(-amount)
    ctx.events.fn(nil,a,{[2]=v,[1]=name})
end
m:Spend(a,1000)
hit(0,"DamageSkill_1")
hit(400,"Unrecognised")
assert(not g.returns)
hit(600,"DamageSkill_2")
assert(v.damage==0 and g.returns["3"]==150)
reload()
tick(1)
assert(v.damage==150 and not g.returns)
hit(4000,"DamageSkill_1")
tick(1)
assert(v.damage==600 and not g.mirror)
write("Heaven seal, sight markers, winter immunity, measured spell reflection, deferred hit and budget cap passed")
setup("ashes")
cast()
local single=v.damage
assert(single>0 and g.zone.left==3)
place(v,80,50)
place(actors[5],53,50)
tick(1)
reload()
tick(2)
close(actors[5].damage,3*single)
assert(v.damage==single and not g.zone)
setup("ashes",100)
cast()
assert(g.zone.left==7)
a.FightBody.IsFighting=false
tick(1)
assert(not g.zone and v.damage==single)
setup("edict")
r.load=99
cast()
assert(a.LingV==40000 and g.first.cd==0 and not v.effects.NR_HeavenSeal)
write("Fixed ash field, enemy replacement, remaining pulses, battle exit and overload gate passed")
local guide=assert(io.open("docs/proverka/proverka_v_0.6.6.1.md"))
local shortcut=guide:read("*a"):gsub("\r",""):match("```lua\n(.-)\n```")
guide:close()
local command=assert(load(assert(shortcut)))
setup("edict")
r.stage,r.xp=1,0
assert(not pcall(command))
key("Toggle")
a.FightBody.IsFighting=false
command()
reload()
assert(r.stage==3 and r.xp==400 and g.first.id=="limbo" and g.second.id=="winter" and g.owner==1)
key("Toggle")
a.FightBody.IsFighting=true
cast()
tick(1)
assert(v.damage>0 and g.first.xp==100 and g.second.xp==100)
write("Personal skill checklist shortcut, save, reload and cast passed")
end
