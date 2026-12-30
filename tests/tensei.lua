return function(ctx,env,scene)
local T,F,O=ctx.mods.NR_Tensei,ctx.mods.NR_Family,ctx.mods.NR_Outer
local m,actors,key,choose=ctx.mod,ctx.actors,env.key,env.choose
local a,v=actors[1],actors[2]
local p,r,q,calls,job
local function reset(stage)
    scene(stage or 5)
    for i=1,12 do actors[i].FightBody.IsFighting=false end
    a.Age,a.MaxAge=23,173
    function a:AddMaxAge(delta) self.MaxAge=self.MaxAge+delta end
    v.IsZombie,v.IsPuppet,v.InTomb=false,false,false
    v.IsCorpse,v.IsDeath=false,false
    v.Age,v.MaxAge=25,90
    function v:CanResurrection() return not self.nosoul end
    calls=0
    function v:Resurrection()
        calls=calls+1
        self.IsAlive,self.IsCorpse,self.IsDeath=true,false,false
    end
    env.create()
    m.focus=1
    p=m.people[1]
    r=p.rinne
    q=env.grant(v)
    q.iris.heir=5
    v.IsAlive,v.IsCorpse,v.IsDeath=false,true,true
    ctx.events.died(nil,v)
    assert(F:Person(2).dead and m.remains["2"] and m.vault["5"])
    job={id=2,name=v:GetName()}
end
local function confirm()
    key("PathOuter")
    choose("Ринне Тенсей")
    choose("№2")
    assert(env.dialog().msg:find("50 лет") and env.dialog().msg:find("365"))
    return env.dialog().cb
end
local function free()
    assert(not r.tensei and not a.features.NR_TenseiFrail and a.LingV==40000 and a.MaxAge==173)
    assert(not v.IsAlive and F:Person(2).dead and m.vault["5"])
end
reset(4)
assert(not T:Perform(a,p,job))
free()
reset()
confirm()
choose("Отмена")
free()
for _,row in ipairs({{v,"InTomb",true},{v,"nosoul",true},{v,"IsPuppet",true},{v,"IsZombie",true},
    {v,"MaxAge",25},{v,"Camp",2},{v,"IsCorpse",false},{v,"RaceDefName","Other"},{v,"IsDisciple",false},
    {a,"MaxAge",73},{a,"LingV",0},{a.FightBody,"IsFighting",true},{p,"active",false},{m,"focus",2}}) do
    local obj,k,value=table.unpack(row)
    local old=obj[k]
    obj[k]=value
    assert(not T:Perform(a,p,job),k)
    obj[k]=old
    free()
end
confirm()
v.nosoul=true
choose("Воскресить")
assert(env.message():find("Душа"))
v.nosoul=nil
free()
confirm()
actors[2]=nil
choose("Воскресить")
actors[2]=v
free()
local b=env.grant(env.person(6,1))
ctx.mods.NR_Rinne:State(b)
local other=O:State(b)
other.slots.human={id=2,hp=100,on=false}
local ok,why=T:Perform(a,p,job)
assert(not ok and why:find("освободи"))
other.slots.human=nil
assert(calls==0)
local saved=v.Resurrection
v.Resurrection=function() end
assert(not T:Perform(a,p,job))
free()
v.Resurrection=function() error("blocked",0) end
assert(not T:Perform(a,p,job))
free()
v.Resurrection=saved
ctx.write("Rinne Tensei cancellation, stale target, soul, lifespan, linked body and native refusal passed")
local vault=m.vault["5"]
m.senjuGifts["2"]={id=2}
a.PropertyMgr.RelationData.m_mapRelationShips.Spouse=nil
v.PropertyMgr.RelationData.m_mapRelationShips.Spouse=nil
local squad=O:State(p)
squad.slots.deva={id=-1,hp=100,on=true}
O:Sync(a,squad)
assert(a.features.NR_LinkSight)
local again=confirm()
choose("Воскресить")
again(1)
assert(v.IsAlive and not v.IsCorpse and calls==1 and not F:Person(2).dead)
assert(m.people[2]==q and not q.active and q.iris.left.gone and q.iris.right.gone)
assert(m.vault["5"]==vault and not m.remains["2"] and not m.senjuGifts["2"])
assert(a.PropertyMgr.RelationData.m_mapRelationShips.Spouse[1]==v)
assert(v.PropertyMgr.RelationData.m_mapRelationShips.Spouse[1]==a)
assert(not p.active and a.LingV==0 and a.MaxAge==123 and a.features.NR_TenseiFrail)
assert(r.tensei.left==365 and r.tensei.weak==30)
assert(not squad.slots.deva.on and not a.features.NR_LinkSight)
key("PathOuter")
assert(env.dialog().msg:find("365 дн.") and env.dialog().msg:find("30 дн."))
choose("Закрыть")
env.days(29)
env.reload()
p=m.people[1]
r=p.rinne
assert(r.tensei.left==336 and r.tensei.weak==1 and a.features.NR_TenseiFrail)
assert(m.vault["5"].from==2 and m.people[2].iris.left.gone and not F:Person(2).dead)
env.days(1)
assert(not a.features.NR_TenseiFrail and r.tensei.left==335 and a.MaxAge==123)
env.days(334)
assert(r.tensei.left==1)
env.days(1)
assert(not r.tensei and calls==1 and a.MaxAge==123)
ctx.write("Rinne Tensei single return, family, inheritance, reload and 30/365 day timers passed")
reset()
m.senjuGifts["2"]={used=true}
a.PropertyMgr.RelationData.m_mapRelationShips.Spouse={actors[5]}
v.PropertyMgr.RelationData.m_mapRelationShips.Spouse=nil
world={DaySecond=0,DayCount=10}
assert(T:Perform(a,p,job))
assert(m.senjuGifts["2"].used and not v.PropertyMgr.RelationData.m_mapRelationShips.Spouse)
world.DayCount=30
T:Step(p,20*DAY_SECOND)
assert(r.tensei.weak==10)
actors[1]=nil
world.DayCount=41
T:Step(p,1)
actors[1]=a
T:Step(p,1)
assert(not a.features.NR_TenseiFrail and math.ceil(r.tensei.left)==334)
world=nil
ctx.write("Rinne Tensei calendar, absence, remarriage and consumed sample passed")
reset()
r.implant,r.origin,r.personal=5,"Donor",{owner=5,first={id="limbo",xp=1,cd=0}}
p.iris.left,p.iris.ring,p.iris.borrowed=nil,"left",true
world={DaySecond=0,DayCount=60}
confirm()
choose("Воскресить")
assert(calls==1 and not p.active and a.LingV==0 and a.MaxAge==123)
T:Step(p,1)
world.DaySecond=2
T:Step(p,1)
assert(math.abs((365-r.tensei.left)*DAY_SECOND-2)<1e-6)
world=nil
ctx.write("Rinne Tensei implanted eye, fixed cost and uneven calendar updates passed")
end
