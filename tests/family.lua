-- Integration tests use the public hotkeys, live story callbacks and game time.
return function(ctx,setup,key,grant)
local m,actors,events,write=ctx.mod,ctx.actors,ctx.events,ctx.write
local F,H,E=ctx.mods.NR_Family,ctx.mods.NR_House,ctx.mods.NR_Iris
local picker,dialog,message,births,mode,delayed
local mother,father=actors[1],actors[2]
local function person(id,sex,age)
    local n=actors[id] or {ID=id}
    actors[id]=n
    setup(n,1)
    n.RaceDefName,n.Key,n.sex,n.Rank="Human",12,sex,2
    n.PropertyMgr.Age=age or 23
    function n:GetName() return "Ученик "..self.ID end
    function n.LuaHelper:GetSex() return n.sex end
    function n.LuaHelper:GetAge() return n.PropertyMgr.Age end
    function n.LuaHelper:UnLockGong(law) n.law=law end
    function n:ChangeRank(rank)
        self.Rank,self.IsDisciple=rank,rank==2
    end
    function n.PropertyMgr.RelationData:AddRelationShip(other,role)
        local link=self.m_mapRelationShips
        link[role]=link[role] or {}
        for _,v in ipairs(link[role]) do assert(v.ID~=other.ID,"duplicate "..role) end
        table.insert(link[role],other)
        -- Intentionally do not add reciprocal links. Test the saved family graph.
    end
    return n
end
local function reset()
    births,dialog,message,mode=0,nil,nil,nil
    world=nil
    person(1,2)
    person(2,1)
    person(5,1)
    person(6,2)
    m:OnLoad({})
end
local function reload()
    local state=m:OnSave()
    m:OnLoad(state)
    assert(state.family~=m.family)
    return F:House(1)
end
local function days(n)
    m:OnStep(n*DAY_SECOND)
    for _,p in pairs(m.people) do assert(not p.fault) end
end
local original=CS.Wnd_SelectNpc.Instance.Select
CS.Wnd_SelectNpc.Instance.Select=function(self,callback,rank,min,max,...)
    if min~=2 then return original(self,callback,rank,min,max,...) end
    assert(rank==2 and max==2)
    callback(picker)
end
function WorldLua:ShowMsgBox(s,title) message=s end
function WorldLua:ShowStoryBox(msg,title,options,cb)
    dialog={msg=msg,title=title,options=options,cb=cb}
end
local function selectChoice(part)
    local d=assert(dialog,"no dialog for "..part.." / "..tostring(message))
    dialog=nil
    for i,choice in ipairs(d.options) do
        if choice:find(part,1,true) then d.cb(i-1) return end
    end
    error("no "..part.." in "..d.title)
end
local X=CS.XiaWorld
Map={}
X.g_emNpcSex={Male=1,Female=2}
X.g_emNpcRank={Worker=1,Disciple=2}
X.NpcRandomMechine={RandomNpc=function(race,sex)
    assert(race=="Human" and (sex==1 or sex==2))
    if mode=="factory" then return nil end
    local n=person(101+births,sex,36)
    if mode=="registered" then n.Camp=0 else actors[n.ID]=nil end
    return n
end}
X.NpcMgr={Instance={AddNpc=function(_,n,pos,map,camp)
    assert(pos==12 and map==Map and camp==1)
    if mode=="registered" then assert(actors[n.ID]==n and n.Camp==0) n.Camp=camp end
    if mode=="reject" then n.ID=0 return false end
    if mode=="uncertain" then error("map loading") end
    births=births+1
    if mode=="delay" then delayed=n return end
    actors[n.ID]=n
    if mode=="after" then error("late failure after insert") end
end}}
local function pair(a,b)
    picker={Count=2,[0]=b.ID,[1]=a.ID}
    key("FamilyPair")
end
local function create()
    pair(mother,father)
    selectChoice("Записать")
    assert(dialog and m.family.count==1)
    return F:House(1)
end
local function expect()
    key("FamilyBook")
    selectChoice("Пополнение")
    selectChoice("Подтвердить")
end

reset()
-- Simulate 0.2.6. An adult's existing eyes must survive migration untouched.
local carrier,eyes=grant(mother)
local old=m:OnSave()
old.family=nil
m:OnLoad(old)
assert(m.family.count==0 and m.people[1].iris.left.skill==eyes.left.skill)
picker=nil
key("FamilyPair")
assert(not dialog)
father.PropertyMgr.Age=17
pair(mother,father)
assert(not dialog and message:find("18"))
father.PropertyMgr.Age=20
father.FightBody.IsFighting=true
assert(not F:Check(mother,father))
father.FightBody.IsFighting=false
local links=father.PropertyMgr.RelationData.m_mapRelationShips
links.Parent={mother}
assert(not F:Check(mother,father))
links.Parent=nil
links.Spouse={actors[6]}
assert(not F:Check(mother,father))
links.Spouse=nil
pair(mother,father)
selectChoice("Отмена")
assert(m.family.count==0)
pair(mother,father)
local stale=dialog.cb
reload()
stale(0)
assert(m.family.count==0)
pair(mother,father)
mother.FightBody.IsFighting=true
selectChoice("Записать")
assert(m.family.count==0)
mother.FightBody.IsFighting=false
local h=create()
assert(F:Role(1,2)=="Spouse")
assert(not F:Check(mother,actors[5]))
pair(mother,father)
assert(m.family.count==1)
selectChoice("Пополнение")
selectChoice("Отмена")
assert(not h.pending)
expect()
assert(h.pending and not F:Plan(h))
assert(h.pending.gifts["s"..eyes.left.skill] and h.pending.mixed and mother.features.NR_Expecting)
days(12)
h=reload()
days(17)
assert(births==0 and h.pending and h.count==0)
mother.FightBody.IsFighting=true
days(1)
assert(births==0)
actors[1]=nil
days(2)
actors[1]=mother
mother.FightBody.IsFighting=false
m:OnStep(10)
assert(births==1 and h.count==1 and not h.pending and not mother.features.NR_Expecting)
local child=actors[101]
local c=F:Child(h,1)
assert(c.blood and c.mixed and c.gen==2 and c.age==1 and child.PropertyMgr.Age==1)
assert(child.features.NR_MixedLine and child.features.NR_Blood_Uchiha and child.features.NR_Growing_1)
assert(not child.IsDisciple and not child.features.NR_Eye_Mangekyo and not m.people[101])
assert(#child.PropertyMgr.RelationData.m_mapRelationShips.Parent==2)
local w={1,1,1,1,1,1,1,1}
F:Traits(101,w)
assert(w[eyes.left.skill]==1.5 and w[eyes.right.skill]==1.5)
assert(not F:Plan(h))
child:ChangeRank(2)
key("Awaken",child)
assert(not child.features.NR_Eye_Sharingan_1 and not F:Teach(101,1))
h=reload()
days(74)
assert(F:Child(h,1).age==5 and births==1)
days(1)
assert(child.PropertyMgr.Age==6 and not child.features.NR_Growing_1 and child.features.NR_Growing_2)
key("FamilyBook")
selectChoice("Дети")
selectChoice("Наставление")
selectChoice("Наблюдательность")
assert(child.features.NR_Home_Watch and not F:Teach(101,2))
h=reload()
days(90)
assert(F:Child(h,1).age==12 and child.features.NR_Growing_3 and not child.features.NR_Growing_2)
days(90)
assert(not F:Minor(101) and child.PropertyMgr.Age==18 and not child.features.NR_Growing_3)
assert(child.features.NR_Home_Watch and not F:Teach(101,2))
key("Awaken",child)
assert(child.features.NR_Eye_Sharingan_1 and m.people[101].mastery==0)
local own=m.people[101]
child.features.NR_Eye_Sharingan_1=nil
child.features.NR_Eye_Sharingan_3=true
own.trauma=100
key("Challenge")
m:Answer(child,"loss")
assert(own.path=="loss" and own.iris.left.owner==101)
own.mastery=100
key("Doctor",actors[5])
key("Inherit",child)
ctx.mods.NR_Clinic:Choice(child,"accept")
assert(own.iris.eternal and own.iris.legacy and not own.iris.outsider)
write("Family UI, migration, mixed inheritance, stages, education and Eternal Mangekyo passed")

-- Native data may lose links. The family book must still protect kin and provide bonds.
expect()
days(30)
local sibling=actors[102]
assert(births==2 and F:Role(101,102)=="Brother" and F:Role(1,102)=="Child" and F:Role(102,1)=="Parent")
assert(sibling.PropertyMgr.RelationData.m_mapRelationShips.Brother[1]==child)
days(255)
sibling:ChangeRank(2)
sibling.sex=child.sex==1 and 2 or 1
sibling.PropertyMgr.RelationData.m_mapRelationShips={}
child.PropertyMgr.RelationData.m_mapRelationShips={}
assert(not F:Check(child,sibling))
local partner=child.sex==1 and actors[6] or actors[5]
local partner2=child.sex==1 and actors[5] or actors[6]
local branch=assert(F:Create(child.ID,partner.ID))
assert(branch.id==2 and branch.gen==3)
assert(F:Plan(branch))
days(30)
local grandchild=actors[103]
assert(F:Person(103).mixed and F:Person(103).gen==3 and grandchild.features.NR_Blood_Uchiha)
local third=assert(F:Create(sibling.ID,partner2.ID))
assert(F:Plan(third))
days(30)
assert(F:Role(103,104)=="BiaoBrother")
key("FamilyNext")
assert(m.family.focus==1)
selectChoice("Дети")
selectChoice("Дальше")
assert(h.page==1)
selectChoice("Семья №2")
assert(m.family.focus==2)
days(255)
for _,n in ipairs({grandchild,actors[104]}) do
    n:ChangeRank(2)
    n.PropertyMgr.RelationData.m_mapRelationShips={}
end
grandchild.sex,actors[104].sex=1,2
assert(not F:Check(grandchild,actors[104]))
grant(grandchild)
grant(actors[104])
key("Awaken",grandchild)
key("Offer",actors[104])
assert(m.clinic.odds==60)
ctx.mods.NR_Clinic:Choice(grandchild,"cancel")
-- Ensure an on-death notification uses the family graph even with no native parent record.
local g=m.people[103]
g.path,g.iris,g.trauma=nil,nil,0
grandchild.features.NR_Eye_Mangekyo=nil
grandchild.features.NR_Eye_Sharingan_3=true
child.IsAlive=false
events.died(nil,child)
events.died(nil,child)
assert(g.trauma==70 and F:Person(101).dead)
reload()
assert(F:Person(101).dead and F:Role(103,104)=="BiaoBrother")
write("Three generations, sibling and cousin links, family navigation, transplant odds and loss passed")

-- Families without a founder must work too. A transplanted eye alone carries no blood.
reset()
local p=m:Recipient(mother)
p.iris={borrowed=true,outsider=true}
h=create()
expect()
assert(not h.pending.blood and not next(h.pending.gifts))
m.people={}
world={DayCount=10,DaySecond=0}
m:OnStep(1)
h=reload()
world.DayCount=40
m:OnStep(1)
assert(births==1 and not actors[101].features.NR_Blood_Uchiha and not F:Person(101).mixed)
world=nil
-- Both parents with blood, father dies during pregnancy. Preserve his lineage.
reset()
grant(mother)
grant(father)
h=create()
expect()
father.IsAlive=false
events.died(nil,father)
assert(not F:Check(mother,actors[5]))
days(30)
assert(F:Person(101).blood and not F:Person(101).mixed and F:Role(101,2)=="Parent")
assert(F:Check(mother,actors[5]))
reset()
h=create()
expect()
actors[2]=nil
days(30)
assert(F:Person(101).unlinked.father==2)
actors[2]=father
reload()
days(1)
assert(not F:Person(101).unlinked and #actors[101].PropertyMgr.RelationData.m_mapRelationShips.Parent==2)
reset()
h=create()
expect()
mother.IsAlive=false
events.died(nil,mother)
days(30)
assert(births==0 and not h.pending and h.loss)
-- The factory can be retried. Never repeat an uncertain insertion.
for _,failure in ipairs({"factory","reject","after","uncertain","delay"}) do
    reset()
    h=create()
    expect()
    mode=failure
    local prior,reported=print,false
    print=function(msg)
        if msg:find("family · birth 1 · ",1,true) then reported=true else prior(msg) end
    end
    days(30)
    print=prior
    assert(reported==(failure~="after"))
    mode=nil
    h=reload()
    days(1)
    if failure=="uncertain" then
        assert(h.pending.failed and not F:Retry(h) and births==0)
    elseif failure=="delay" then
        assert(h.pending.failed and h.count==0 and births==1)
        actors[delayed.ID]=delayed
        assert(F:Retry(h) and h.count==1 and births==1)
    else
        if failure~="after" then assert(h.pending.failed and births==0) assert(F:Retry(h)) end
        assert(births==1 and not h.pending)
        reload()
        days(31)
        assert(births==1)
    end
end
write("Calendar, families without founder, donor exclusion, parent loss and single birth after errors passed")
local guide=assert(io.open("docs/FAMILY.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==3)
reset()
key("Found",mother)
h=create()
expect()
h=reload()
commands[1]()
ctx.tick(12)
assert(births==1 and F:Person(101).mixed)
commands[2]()
ctx.tick(12)
assert(F:Person(101).age==6)
assert(F:Teach(101,3))
reload()
commands[3]()
ctx.tick(12)
assert(actors[101].PropertyMgr.Age==18 and actors[101].features.NR_Home_Guard)
actors[101]:ChangeRank(2)
key("Awaken",actors[101])
assert(actors[101].features.NR_Eye_Sharingan_1)
write("0.3.0 guide commands from family creation to adult awakening passed")
dofile("tests/moon.lua")(ctx,{key=key,grant=grant,reset=reset,reload=reload,
    create=create,expect=expect,days=days,choose=selectChoice,person=person,
    mode=function(value) mode=value end, births=function() return births end,
    arrive=function() actors[delayed.ID]=delayed end,
    dialog=function() return dialog end, message=function() return message end})
dofile("tests/clans.lua")(ctx,{setup=setup,key=key,grant=grant,reset=reset,reload=reload,
    create=create,expect=expect,days=days,choose=selectChoice,person=person,
    dialog=function() return dialog end, message=function() return message end})
end
