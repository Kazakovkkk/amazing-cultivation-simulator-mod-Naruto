-- Loaded by smoke.lua against the same minimal XiaWorld adapter.
return function(ctx)
local mod,mods,actors,events,keys,press,tick,write=ctx.mod,ctx.mods,ctx.actors,ctx.events,ctx.keys,ctx.press,ctx.tick,ctx.write
local E,A,D=mods.NR_Iris,mods.NR_Art,mods.NR_Duel
local n,other,enemy,boss=actors[1],actors[2],actors[3],actors[4]
local doctor={ID=5,features={},PropertyMgr={},LuaHelper={}}
actors[5]=doctor
local spare={ID=6,features={},PropertyMgr={},LuaHelper={}}
actors[6]=spare
world=nil
g_emNpcRaceType={Wisdom=1,Boss=2}
g_emElementKind={Jin=1,Huo=4}
CS.XiaWorld={g_emNpcSkillType={Medicine=6,FightSkill=8}}
local names={"Рэй Учиха","Хару","Налётчик","Страж","Лекарь","Наследник"}
local function setup(v,camp)
    v.Camp,v.IsAlive,v.IsDisciple=camp or 1,true,true
    v.features,v.known,v.effects={},{},{}
    v.ViewPos={x=v.ID,y=0,z=2}
    v.level,v.LingV,v.MaxLing,v.damage,v.story=9,40000,40000,0,nil
    v.FightBody={IsFighting=false}
    v.Race={RaceType=v==boss and 2 or 1}
    function v:GetName() return names[self.ID] end
    function v:AddLing(amount) self.LingV=self.LingV+amount assert(self.LingV>=0) end
    function v:ReduceLingDamage(amount,element,real,source)
        assert(amount>0 and element and real and source and self.Camp==2)
        self.damage=self.damage+amount
    end
    v.PropertyMgr={
        RelationData={m_mapRelationShips={}},
        AddFeature=function(_,f) assert(not v.features[f],f) v.features[f]=true end,
        RemoveFeature=function(_,f) assert(v.features[f],f) v.features[f]=nil end
    }
    v.LuaHelper={
        TriggerStory=function(_,id) v.story=id end,
        CheckFeature=function(_,f) return v.features[f] or false end,
        AddMsg=function(_,message) v.msg=message end,
        AddModifier=function(_,m) v.effects[m]=true return {} end,
        IsLearnedEsoteric=function(_,s) return v.known[s] or false end,
        GetGLevel=function() return v.level end,
        GetGElementKind=function() return 4 end,
        GetCharisma=function() return 6 end, GetPerception=function() return 9 end,
        GetPhysique=function() return 5 end, GetIntelligence=function() return 8 end,
        GetSkillLevel=function(_,key) return key==6 and (v==doctor and 12 or 4) or 8 end,
        ShowMsgBox=function(_,msg) v.box=msg end
    }
end
local function key(id,who)
    for k,obj in ipairs(keys) do
        if obj.ID=="NR_"..id then return press(k,who and who.ID) end
    end
    error(id)
end
local function grant(v,path)
    v.features.NR_Blood_Uchiha=true
    v.features.NR_Eye_Mangekyo=true
    local p=mod:Recipient(v)
    p.path=path or "peace"
    E:Ensure(v,p)
    return p,p.iris
end
local function reset()
    mod:OnLoad({founder=1})
    for _,v in ipairs(actors) do setup(v,(v==enemy or v==boss) and 2 or 1) end
    local p,a=grant(n)
    tick(1)
    return p,a
end
local function reload()
    local data=mod:OnSave()
    mod:OnLoad(data)
    return mod.people[1],mod.people[1].iris
end
mod:OnEnter()
local p,a=reset()
-- Backwards compatibility for people that already had Mangekyo in 0.2.1
local old=mod:OnSave()
old.people.npc1.iris=nil
mod:OnLoad(old)
tick(1)
assert(mod.people[1].iris.left.skill==a.left.skill)
local original=a.left.pattern
p,a=reload()
assert(a.left.pattern==original and a.left.skill~=a.right.skill)
local possible={}
for i=10,520 do
    local test={ID=i}
    setup(test)
    local pair=E:Ensure(test,{path="loss"})
    assert(pair.left.skill~=pair.right.skill)
    possible[pair.left.skill]=true
end
for i=1,8 do assert(possible[i],"unreachable skill "..i) end
key("Toggle")
n.FightBody.IsFighting=true
enemy.FightBody.IsFighting=true
boss.FightBody.IsFighting=true
ThingMgr.NpcList={[0]=n,[1]=other,[2]=enemy,[3]=boss,Count=4}
assert(a.left.sight==99.9 and a.right.sight==99.9)
local function equip(id,side)
    local eye=a[side or "left"]
    eye.skill,eye.cd=id,0
end
local function cast(id)
    equip(id)
    local before=a.left.sight
    key("Left")
    assert(a.left.cd>0 and a.left.sight<before)
    local qi=n.LingV
    key("Left")
    assert(n.LingV==qi)
end
cast(1)
events.fn(nil,n,{[2]=enemy})
tick(1)
assert(enemy.damage>0 and a.mirror==0)
cast(2)
assert(enemy.effects.NR_Illusion)
cast(3)
local total=enemy.damage
tick(1)
assert(enemy.damage>total)
p,a=reload()
assert(a.left.cd>0 and mod.burns["3"].left==5)
cast(4)
cast(5)
assert(n.effects.NR_Void)
cast(6)
assert(enemy.effects.NR_Breach)
cast(7)
assert(enemy.LingV<40000)
cast(8)
assert(enemy.effects.NR_Silence)
for j=1,4 do
    equip(2*j-1)
    equip(2*j,"right")
    assert(E:Pair(a)==j)
    key("Both")
    assert(a.left.cd>=55 and a.right.cd>=55)
end
assert(enemy.effects.NR_Prison and enemy.effects.NR_Palace and n.effects.NR_FlameArmor)
equip(1)
equip(4,"right")
local previous=enemy.damage
key("Both")
assert(not E:Pair(a) and a.left.cd==55 and enemy.damage>previous)
enemy.FightBody.IsFighting=false
equip(2)
local before=n.LingV
key("Left")
assert(n.LingV==before and not boss.effects.NR_Illusion)
equip(6)
key("Left")
assert(boss.damage>0 and not boss.effects.NR_Breach)
boss.ViewPos.x=200
equip(6)
before=n.LingV
key("Left")
assert(n.LingV==before)
enemy.FightBody.IsFighting=true
-- Partial sight, blindness and shutdown. A blind carrier can still be treated.
a.left.sight=0.1
equip(2)
key("Left")
assert(a.left.sight==0 and a.right.sight>0 and p.active)
assert(n.features.NR_EyePain and n.features.NR_Vision_1)
equip(2)
before=n.LingV
key("Left")
assert(n.LingV==before)
a.right.sight=0.1
equip(6,"right")
key("Right")
assert(n.features.NR_Vision_6 and not p.active and not n.features.NR_Gaze_4)
p,a=reload()
key("Doctor",doctor)
key("Treat")
assert(mod.salve==1 and a.pain>0) -- combat interrupt
n.FightBody.IsFighting=false
key("Treat")
assert(mod.salve==0 and a.pain==0 and a.right.sight==0 and n.features.NR_Vision_6)
a.pain=30
E:Refresh(n,p)
tick(31)
key("Toggle")
assert(not p.active and not n.features.NR_EyePain and a.left.sight==0)
p.mastery=0
key("Quiet")
tick(600)
assert(p.quiet and math.abs(p.mastery-100/60)<0.00001)
p,a=reload()
assert(p.quiet)
mod:OnStep(59*DAY_SECOND)
assert(p.mastery==100 and not p.quiet and not p.active and a.left.sight==0)
write("8 skills, 4 combos, boss protection, cooldowns and loss of sight passed")

local files=assert(io.open("NarutoUniverse/Settings/MapStories/NR_Clinic.xml"))
local scripts={}
for name,body in files:read("*a"):gmatch('<Story Name="([^"]+)"[^>]*>(.-)</Story>') do
    scripts[name]={}
    for code in body:gmatch("<OKResult>(.-)</OKResult>") do
        local answer=assert(code:match('me.npcObj, "([a-z]+)"'))
        scripts[name][answer]=assert(load(code))
    end
end
files:close()
local function answer(v,story,choice)
    story="NR_"..story
    assert(v.story==story,"expected "..story..", got "..tostring(v.story).." / "..tostring(v.msg))
    v.story=nil
    me={npcObj=v}
    scripts[story][choice]()
    me=nil
end
p,a=reset()
key("Doctor",other)
assert(mod.salve==0)
key("Doctor",doctor)
assert(mod.salve==1 and doctor.LingV==39700)
key("Offer",other)
key("Offer",spare)
assert(mod.clinic.to==other.ID)
answer(n,"Donate","left")
answer(other,"Graft","cancel")
assert(mod.salve==1 and not a.left.gone)
key("Offer",other)
answer(n,"Donate","left")
answer(other,"Graft","accept")
local b=mod.people[2].iris
assert(a.left.gone and not a.right.gone and b.left.owner==1 and b.right==nil)
assert(b.outsider and other.features.NR_Bandage and not other.features.NR_Blood_Uchiha)
key("Toggle")
assert(other.features.NR_Gaze_Graft and not other.features.NR_Bandage)
before=other.LingV
key("Right")
key("Both")
key("Armor")
assert(other.LingV==before and not other.features.NR_Susanoo_1)
tick(1)
assert(other.LingV==before-12.5)
key("Toggle")
assert(other.features.NR_Bandage)
key("Awaken",n)
key("Doctor",doctor)
key("Offer",spare)
answer(n,"Donate","left")
assert(not mod.clinic and not mod.people[6] and mod.salve==1)
grant(spare)
key("Awaken",spare)
key("Offer",other)
answer(spare,"Donate","right")
answer(other,"Graft","accept")
assert(b.left.owner==1 and b.right.owner==6)
key("Awaken",other)
assert(mod.focus==2 and not other.features.NR_Blood_Uchiha)
reload()
assert(mod.people[2].iris.right.owner==6)
-- Testament survives saving, can be revoked, and can be claimed only once.
p,a=reset()
local r,own=grant(other)
n.PropertyMgr.RelationData.m_mapRelationShips.Brother={other}
key("Offer",other)
answer(n,"Donate","will")
assert(a.heir==2)
key("Offer",other)
answer(n,"Revoke","revoke")
assert(not a.heir)
key("Offer",other)
answer(n,"Donate","will")
p,a=reload()
n.IsAlive=false
events.died(nil,n)
events.died(nil,n)
assert(mod.vault["2"] and mod.vault["2"].odds==100 and a.left.gone)
p,a=reload()
key("Doctor",doctor)
key("Inherit",other)
answer(other,"Fuse","accept")
own=mod.people[2].iris
assert(own.eternal and not mod.vault["2"] and own.legacy.owner==1 and own.left.sight==100)
key("Inherit",other)
assert(not mod.clinic)
-- Living sibling: no changes if conditions change mid-dialog.
p,a=reset()
r,own=grant(other)
other.PropertyMgr.RelationData.m_mapRelationShips.Brother={n}
key("Doctor",doctor)
key("Offer",other)
answer(n,"Donate","both")
doctor.IsAlive=false
answer(other,"Fuse","accept")
assert(not a.left.gone and not own.eternal and mod.salve==1)
doctor.IsAlive=true
key("Offer",other)
answer(n,"Donate","both")
answer(other,"Fuse","accept")
assert(a.left.gone and a.right.gone and n.features.NR_Vision_6)
assert(own.eternal and other.features.NR_Eternal)
-- Unrelated donors can be incompatible. The same saved attempt cannot be rerolled.
p,a=reset()
r,own=grant(other)
key("Doctor",doctor)
local snapshot=mod:OnSave()
for i=1,2 do
    if i==2 then
        mod:OnLoad(snapshot)
        other.LingV=40000
    end
    key("Offer",other)
    answer(n,"Donate","both")
    assert(mod.clinic.chance==25)
    answer(other,"Fuse","accept")
    own=mod.people[2].iris
    assert(not own.eternal and not mod.people[1].iris.left.gone and not mod.people[1].iris.right.gone)
    assert(own.attempt==DAY_SECOND and own.attempts==1 and mod.salve==0 and other.LingV==39000)
end
key("Doctor",doctor)
reload()
key("Offer",other)
answer(n,"Donate","both")
assert(not mod.clinic and mod.salve==1)
tick(DAY_SECOND)
key("Offer",other)
answer(n,"Donate","both")
assert(mod.clinic.chance==25)
answer(other,"Fuse","cancel")
assert(mod.salve==1 and other.LingV==39000)
-- Optional ancestor route after 100% mastery. Neither eye needs to be healthy.
p,a=reset()
key("Doctor",doctor)
key("Inherit",n)
assert(not mod.clinic)
p.mastery=100
a.left.sight,a.right.sight=0,0
key("Inherit",n)
answer(n,"Fuse","accept")
assert(a.eternal and a.legacy and not n.features.NR_Vision_6)
assert(a.left.skill~=a.legacy.skill and a.right.skill~=a.legacy.skill)
key("Toggle")
assert(n.features.NR_Gaze_5 and a.left.sight==100)
n.FightBody.IsFighting=true
enemy.FightBody.IsFighting=true
key("Legacy")
assert(a.legacy.cd>0)
write("Medical gates, mixed donors, living and posthumous fusion, ancestral route passed")

for i,xp in ipairs({0,15,45,90,160}) do
    a.xp=xp
    a.armorCD=0
    key("Armor")
    assert(a.form==i and n.features["NR_Susanoo_"..i])
    events.fn(nil,n,{[2]=enemy})
    local prior=enemy.damage
    tick(2)
    if i>=2 then assert(enemy.damage>prior) end
    assert(a.xp>=xp and a.left.sight==100 and a.right.sight==100)
    p,a=reload()
    tick(25)
    assert(a.armor==0 and not n.features["NR_Susanoo_"..i])
    key("Armor")
    assert(a.armor==0 and a.armorCD>0)
end
assert(E:Form({xp=160,eternal=false})==4)
a.armorCD=0
key("Armor")
n.LingV=1
tick(1)
assert(not p.active and a.armor==0 and not n.features.NR_Susanoo_5)
write("Five timed forms, sustained costs, attacks, cooldown and cleanup passed")
local guide=assert(io.open("docs/TESTING.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==5)
p,a=reset()
commands[1]()
commands[2]()
assert(p.mastery==100 and p.trauma==100)
commands[3]()
assert(a.left.skill==3 and a.right.skill==4)
commands[4]()
key("Toggle")
assert(a.left.sight==0 and a.right.sight==0 and not p.active)
key("Doctor",doctor)
key("Inherit",n)
answer(n,"Fuse","accept")
commands[5]()
key("Toggle")
key("Armor")
assert(a.armor>0 and a.form==5 and a.left.sight==100)
write("Quick guide commands, blindness on activation and peaceful recovery passed")
dofile("tests/family.lua")(ctx,setup,key,grant)
dofile("tests/eyebar.lua")(ctx,setup,grant)
mod:OnLeave()
end
