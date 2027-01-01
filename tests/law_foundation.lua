-- Isolated simulation of the approved-law entitlement and Crimson transfer
-- engine. The required native law/books are fixture records, not game XML.
-- Run: texlua tests/law_foundation.lua
local mods,actors={},{ }
GameMain={NewMod=function(_,name) mods[name]={} return mods[name] end,
          GetMod=function(_,name) return assert(mods[name],name) end}
ThingMgr={FindThingByID=function(_,id) return actors[id] end}
g_emFightCamp={Player=1,Enemy=2}
g_emNpcRank={Disciple=2}
g_emGongKind={Dao=1,Body=2}
DAY_SECOND=600
local dialog,selected
XT=function(s) return s end
CS={Wnd_SelectNpc={Instance={Select=function(_,fn) fn({[0]=selected,Count=1}) end}}}
WorldLua={GetSelectNpcCallback=function(_,f) return f end,
    ShowStoryBox=function(_,msg,title,items,cb) dialog={msg=msg,title=title,items=items,cb=cb} end,
    ShowMsgBox=function(_,msg,title) dialog={msg=msg,title=title} end}
for _,name in ipairs({"NarutoUniverse","NR_Art","NR_Iris","NR_Family","NR_Clans","NR_LawPlans","NR_Laws","NR_CrimsonFlow","NR_Scarlet",
    "NR_ClanBook","NR_Duel","NR_Raid","NR_Moon","NR_MoonBook","NR_Paths","NR_Rinne","NR_Outer","NR_Lunar","NR_Personal"}) do
    dofile("NarutoUniverse/Scripts/"..name..".lua")
end
local m,C,L,F,UI=mods.NarutoUniverse,mods.NR_Clans,mods.NR_Laws,mods.NR_CrimsonFlow,mods.NR_ClanBook
local function actor(id,qi,maximum)
    local n={ID=id,Camp=1,IsDisciple=true,IsAlive=true,IsBrokenNeck=false,IsPuppet=false,GongKind=1,age=25,
        LingV=qi or 1100,MaxLing=maximum or 2000,ViewPos={x=id,y=0,z=0},features={},books={},gong="NR_Ember",
        FightBody={IsFighting=false},unlocks=0}
    function n:AddLing(amount) self.LingV=math.min(self.MaxLing,self.LingV+amount) assert(self.LingV>=0) end
    function n:GetName() return "Ученик "..id end
    n.PropertyMgr={AddFeature=function(_,name) n.features[name]=true end,
        RemoveFeature=function(_,name) n.features[name]=nil end}
    n.LuaHelper={CheckFeature=function(_,name) return n.features[name]==true end,
        GetAge=function() return n.age end,GetGLevel=function() return 7 end,GetGongName=function() return n.gong end,
        IsLearnedEsoteric=function(_,name) return n.books[name]==true end,
        AddMsg=function(_,message) n.msg=message end,
        UnLockGong=function(_,name) assert(name=="NR_Ember") n.unlocks=n.unlocks+1 end}
    actors[id]=n
    return n
end
local function map(...)
    local list={Count=select("#",...)}
    for i,n in ipairs({...}) do list[i-1]=n end
    ThingMgr.NpcList=list
end
local function pick(n) selected=n.ID UI:Key("NR_ClanChoose") end
local function click(label)
    local box=assert(dialog,"no dialog for "..label)
    dialog=nil
    for i,text in ipairs(box.items or {}) do if text:find(label,1,true) then box.cb(i-1) return end end
    error("missing "..label)
end
m:OnLoad({})
local a,b,c,d,e=actor(1),actor(2),actor(3),actor(4),actor(5)
map(a,b,c,d,e)
a.features.NR_Blood_Uzumaki=true
assert(not m.clanFounders.Uzumaki and not L:Entitlement(a,"NineCrossings"))
pick(a) click("Основать клан") click("Узумаки")
local stale=dialog.cb
m:OnLoad({})
stale(0)
assert(not m.clanFounders.Uzumaki and not m.lawUnlocks.NineCrossings)
pick(a) click("Основать клан") click("Узумаки") click("Отмена")
assert(not m.clanFounders.Uzumaki)
pick(a) click("Основать клан") click("Узумаки") click("Подтвердить")
assert(m.clanFounders.Uzumaki==a.ID and m.lawUnlocks.NineCrossings)
assert(a.gong=="NR_Ember" and a.unlocks==0 and not next(a.books))
assert(L:Entitlement(a,"NineCrossings") and not L:Entitlement(b,"NineCrossings"))
assert(not L:Entitlement(a,"ThousandKnots") and not C:Found(a,"Senju"))
b.features.NR_Blood_Uzumaki=true b.features.NR_Blood_Hyuga=true
assert(L:Entitlement(b,"NineCrossings"))
assert(C:Found(b,"Hyuga") and m.lawUnlocks.HeavenlyMeridian)
assert(not C:Found(b,"Senju"))
c.features.NR_Blood_Uchiha=true
c.age=17 m:Found(c) assert(not m.founder)
c.age=25 m:Found(c)
assert(m.founder==c.ID and m.lawUnlocks.ScarletReflection and c.unlocks==1)
m:Found(c) assert(c.unlocks==1)
assert(C:Found(d,"Senju") and m.lawUnlocks.EternalSpring)
assert(not L:Entitlement(e,"EternalSpring") and not L:Entitlement(a,"MillennialForest"))
-- Combined blood gives both entitlements, independent of the chosen blood
-- training school. No one receives techniques when the sect obtains knowledge.
assert(L:Entitlement(b,"HeavenlyMeridian") and L:Entitlement(b,"NineCrossings"))
local old=m:OnSave()
old.lawUnlocks=nil
m:OnLoad(old)
assert(m.lawUnlocks.NineCrossings and m.lawUnlocks.ScarletReflection and m.lawUnlocks.HeavenlyMeridian and m.lawUnlocks.EternalSpring)
assert(not m.lawUnlocks.CrimsonSpring)
print("Law foundations, innate/mixed entitlement, explicit choice, stale confirmation and legacy migration passed")
local count,stages,necks,books=0,0,0,0
for _,id in ipairs(L.order) do
    local p=assert(L:Plan(id))
    count=count+1 stages=stages+#p.stages books=books+#p.books
    for _,s in ipairs(p.stages) do necks=necks+#s.necks end
end
assert(count==13 and stages==67 and necks==165 and books==425)
print("All approved catalog stage, neck and tree counts passed")
local function grant(n,index)
    local p=L:Plan("CrimsonSpring")
    local node=p.books[index]
    for _,required in ipairs(node.after) do grant(n,required) end
    n.books[node.id]=true
end
-- Simulate native game state only for isolated execution of the transfer code.
-- This is intentionally not a way to unlock a law in a real game.
local function reset(branch)
    m:OnLoad({lawUnlocks={CrimsonSpring=true}})
    a,b,c,d,e=actor(1),actor(2,968,1000),actor(3,640,1000),actor(4),actor(5)
    map(a,b,c,d,e)
    a.features.NR_Blood_Uzumaki=true a.gong=L:NativeId("CrimsonSpring")
    grant(a,8)
    if branch==1 then grant(a,28) elseif branch==2 then grant(a,29) end
end
local function loadAgain()
    local saved=m:OnSave()
    m:OnLoad(saved)
    assert(m.crimson~=saved.crimson)
end
reset()
local ok,credit,spent=F:Begin(a,"drop",{b.ID})
assert(ok and credit==32 and spent==40 and a.LingV==1060 and b.LingV==1000)
assert(not F:Begin(a,"drop",{c.ID}))
assert(not F:Begin(b,"drop",{a.ID}))
assert(not F:Begin(a,"thread",{a.ID}))
reset(1) b.LingV=600
assert(F:Begin(a,"deep",{b.ID}) and a.LingV==600 and b.LingV==1000)
assert(not F:Begin(a,"drop",{c.ID}))
reset(2) b.LingV=910 c.LingV=640
assert(F:Begin(a,"split",{b.ID,c.ID}))
F:Tick(0.9)
assert(a.LingV==1100 and b.LingV==910)
F:Tick(0.1)
assert(a.LingV==1000 and b.LingV==955 and c.LingV==685)
F:Tick(1)
loadAgain() loadAgain()
assert(a.LingV==900 and b.LingV==1000 and c.LingV==730)
F:Tick(50)
assert(a.LingV==600 and c.LingV==1000 and not F:State(a).channel)
reset() b.LingV=500
assert(F:Begin(a,"thread",{b.ID}))
F:Tick(2)
assert(a.LingV==900 and b.LingV==660)
b.ViewPos.x=50 F:Tick(0.1) b.ViewPos.x=2
assert(not F:State(a).channel)
F:Tick(20) assert(a.LingV==900 and b.LingV==660)
reset() b.LingV=500
assert(F:Begin(a,"thread",{b.ID}))
assert(F:Cancel(a.ID))
F:Tick(1) assert(a.LingV==1100 and b.LingV==500 and not F:State(a).cd.thread)
-- 10/30/60 FPS and long ticks must produce the same six portions.
for _,fps in ipairs({1,10,30,60}) do
    reset() a.LingV=1500 b.LingV=100
    assert(F:Begin(a,"thread",{b.ID}))
    for i=1,9*fps do F:Tick(1/fps) end
    assert(a.LingV==900 and b.LingV==580 and not F:State(a).channel)
end
reset() b.IsBrokenNeck=true
assert(not F:Begin(a,"drop",{b.ID}))
b.IsBrokenNeck=false b.GongKind=2
assert(not F:Begin(a,"drop",{b.ID}))
b.GongKind=1 a.gong="NR_Ember"
assert(not F:Begin(a,"drop",{b.ID}))
a.gong=L:NativeId("CrimsonSpring") a.features.NR_Blood_Uzumaki=nil
assert(not F:Begin(a,"drop",{b.ID}))
print("Crimson simulated native gate, exact reserve, split, cooldown, cancellation, reload and frame rates passed")

local S=mods.NR_Scarlet
g_emElementKind={Huo=4}
local function grantScarlet(n,index)
    local p=L:Plan("ScarletReflection")
    local node=p.books[index]
    for _,required in ipairs(node.after) do grantScarlet(n,required) end
    n.books[node.id]=true
end
local function scarlet(branch)
    m:OnLoad({lawUnlocks={ScarletReflection=true}})
    a,b,c,d,e=actor(1),actor(2),actor(3),actor(4),actor(5)
    map(a,b,c,d,e)
    a.features.NR_Blood_Uchiha=true a.gong=L:NativeId("ScarletReflection")
    a.FightBody.IsFighting,b.FightBody.IsFighting,d.FightBody.IsFighting=true,true,true
    b.Camp,d.Camp=2,2
    grantScarlet(a,branch==2 and 27 or 26)
    grantScarlet(a,21) grantScarlet(a,20)
    local function add(v,id) v.effect=id return {} end
    a.LuaHelper.AddModifier=function(_,id) return add(a,id) end
    c.LuaHelper.AddModifier=function(_,id) return add(c,id) end
    b.damage=0
    function b:ReduceLingDamage(value,element) assert(element==4) b.damage=b.damage+value return true end
    assert(S:Select(a,b.ID))
    return S:State(a)
end
local s=scarlet(1)
S:Hit(a,d,"DamageSkill_1") assert(s.marks==0)
S:Hit(a,b,"DamageSkill_1") assert(s.marks==1 and s.window==3 and a.features.NR_ScarletShield_1)
S:Tick(2.9) S:Hit(a,b,"DamageSkill_1") assert(s.marks==1)
S:Tick(0.1) S:Hit(a,b,"DamageSkill_1") assert(s.marks==2 and s.window==5 and a.features.NR_ScarletShield_2)
S:Hit(a,b,"DamageSkill_1",true) assert(s.marks==2 and s.window==0)
S:Tick(3) S:Hit(a,b,"DamageSkill_2") assert(s.marks==3 and s.window==3)
local damage=mods.NR_Duel:PathPower(a)
assert(S:Use(a,"spark"))
assert(s.marks==0 and a.LingV==880 and b.damage==damage*2.6 and s.cd.answer==16)
S:Tick(3) S:Hit(a,b,"DamageSkill_1") assert(s.marks==0)
S:Tick(2) S:Hit(a,b,"DamageSkill_1") assert(s.marks==1)
assert(S:Select(a,d.ID) and s.marks==0 and s.cd.spark>0)
s=scarlet(2)
for i=1,3 do S:Hit(a,b,"DamageSkill_1") if i<3 then S:Tick(3) end end
assert(S:Use(a,"answer") and s.marks==1 and a.LingV==1000 and a.features.NR_ScarletShield_1)
S:Tick(3) S:Hit(a,b,"DamageSkill_1") assert(s.marks==2)
S:Tick(3) S:Hit(a,b,"DamageSkill_1") assert(s.marks==3)
assert(S:Use(a,"feint") and s.marks==1 and a.features.NR_ScarletShield_4 and not a.features.NR_ScarletShield_1)
loadAgain() s=S:State(a)
S:Tick(4) assert(s.marks==1 and a.features.NR_ScarletShield_1 and not a.features.NR_ScarletShield_4)
S:Tick(20) assert(s.marks==0 and not a.features.NR_ScarletShield_1)
-- Actual picker + menu path and closed native gate.
s=scarlet(1)
pick(a) click("Алое отражение") click("Взять на заметку") click("Ученик 4") click("Подтвердить")
assert(s.target==d.ID and s.marks==0)
a.gong="NR_Ember"
assert(not S:Select(a,b.ID))
S:Tick(1) assert(not s.target)
print("Scarlet selected target, ranged hit, interval, mirror, shield replacement, school answers, saved state and UI passed")
