-- Minimal ACS adapter. Simulated seconds, not wall-clock seconds.
local mod, actors, pick, opened, errors = {}, {}, nil, 0, {}
local write = print
print = function(s)
    if s:find("eye bar ·",1,true) then write(s) end
    if s:match(": ") then errors[#errors+1] = s end
end
DAY_SECOND=600
local events={}
function events:RegisterEvent(e,fn,id)
    if e==42 and id=="NR_Sharingan" then assert(not self.fn) self.fn=fn
    elseif e==43 and id=="NR_Loss" then assert(not self.died) self.died=fn
    else error("unexpected subscription") end
end
function events:UnRegisterEvent(e,id)
    if e==42 and id=="NR_Sharingan" then self.fn=nil
    elseif e==43 and id=="NR_Loss" then self.died=nil
    else error("unexpected subscription") end
end
local mods={NarutoUniverse=mod,_Event=events}
GameMain = {
    NewMod=function(_,name) mods[name]=mods[name] or {} return mods[name] end,
    GetMod=function(_,name) return assert(mods[name],name) end
}
ThingMgr = {FindThingByID=function(_,id) return actors[id] end}
g_emNpcRank, g_emFightCamp, g_emEvent = {Disciple=2}, {Player=1,Enemy=2}, {FightBodyBeHit=42,NpcDeath=43}
XT = function(t) return t end
WorldLua = {GetSelectNpcCallback=function(_,f) return f end}
CS = {Wnd_SelectNpc={Instance={Select=function(_,fn,rank)
    assert(rank==2)
    opened=opened+1
    fn({[0]=pick,Count=pick and 1 or 0})
end}}}
for id=1,4 do
    local n = {ID=id, Camp=id>=3 and 2 or 1, IsDisciple=true, IsAlive=true, features={}, count=0,
        LingV=20000, FightBody={IsFighting=false}, known={}, level=1, learned=0}
    actors[id]=n
    function n:AddLing(amount) self.LingV=self.LingV+amount assert(self.LingV>=0) end
    n.PropertyMgr={
        AddFeature=function(_,f) assert(not n.features[f]) n.features[f]=true end,
        RemoveFeature=function(_,f) assert(n.features[f]) n.features[f]=nil end
    }
    n.LuaHelper={
        TriggerStory=function(_,id) n.story=id end,
        CheckFeature=function(_,f) return n.features[f] or false end,
        AddMsg=function(_,message) n.msg=message end,
        UnLockGong=function(_,law) n.law=law end,
        AddModifier=function(_,m) assert(m=="NR_FalseBeat") n.count=n.count+1 return {} end,
        IsLearnedEsoteric=function(_,s) return n.known[s] or false end,
        GetGLevel=function() return n.level end,
        LearnEsoteric=function(_,s,attainment)
            assert(attainment and not n.known[s])
            n.learned=n.learned+1 n.known[s]=true
        end
    }
end
dofile('NarutoUniverse/Scripts/NarutoUniverse.lua')
dofile('NarutoUniverse/Scripts/NR_Souls.lua')
for _,name in ipairs({"NR_Art","NR_Karma","NR_EyeActions","NR_EyeBar","NR_Lunar","NR_Shrine","NR_Heir","NR_Moon","NR_MoonBook","NR_Six","NR_Tensei","NR_Raid","NR_RaidBook","NR_Ring","NR_Personal","NR_PersonalBook","NR_PersonalFX","NR_Outer","NR_OuterBook","NR_Naraka","NR_Animals","NR_Duel","NR_Clinic","NR_Iris","NR_Family","NR_House","NR_Clans","NR_LawPlans","NR_Laws","NR_CrimsonFlow","NR_Scarlet","NR_ClanBook","NR_Elements","NR_ElementBook","NR_Rinne","NR_SenjuGift","NR_RinneBook","NR_Gravity","NR_Paths","NR_PathBook"}) do
    dofile('NarutoUniverse/Scripts/'..name..'.lua')
end
mod:OnInit()
mod:OnEnter()
local keys=mod:OnSetHotKey()
local registered={}
for _,entry in ipairs(keys) do
    assert(not registered[entry.ID] and not registered[entry.InitialKey1],entry.ID)
    registered[entry.ID],registered[entry.InitialKey1]=true,true
end
assert(registered["LeftControl+Z"] and registered["LeftControl+Q"] and registered["LeftControl+X"])
for i=9,12 do assert(registered["LeftShift+F"..i]) end
assert(registered["LeftAlt+Q"] and registered["LeftAlt+E"])
assert(#keys==80 and registered["LeftAlt+Z"] and registered["LeftAlt+X"] and registered["LeftAlt+C"] and registered["LeftAlt+G"] and registered["LeftAlt+T"] and registered["LeftAlt+R"] and registered["LeftControl+F"] and registered["LeftControl+W"] and registered["LeftControl+N"])
assert(registered["LeftControl+I"] and registered["LeftControl+D"])
for i=9,12 do assert(registered["LeftControl+F"..i]) end
assert(registered["LeftControl+U"])
for i=1,8 do assert(registered["LeftControl+F"..i] and registered["LeftShift+F"..i]) end
local function press(k,i)
    pick=i
    mod:OnHotKey(keys[k].ID,"down")
    assert(#errors==0,errors[1])
end
local function tick(t)
    for i=1,t do mod:OnStep(0.25) mod:OnStep(0.75) end
    for _,p in pairs(mod.people) do assert(not p.fault,errors[1]) end
    assert(#errors==0,errors[1])
end
local n,other,enemy=actors[1],actors[2],actors[3]
mod:OnHotKey(keys[1].ID,"stay")
assert(opened==0)
press(1,nil) press(1,3)
assert(not mod.founder)
press(1,1) press(1,1) press(1,2)
assert(mod.founder==1 and n.law=="NR_Ember" and not next(other.features))
press(2,2)
assert(not next(other.features))
press(2,1) press(2,1)
mod:OnLoad({founder=1}) -- v0.1
press(3,2)
assert(not mod.people[1].active and other.count==0 and mod.people[1].mastery==0)
press(4) press(5)
assert(n.features.NR_Gaze_1)
press(3,1) press(3,2)
assert(n.count==0 and other.count==1 and n.LingV==19975)
ThingMgr.NpcList={Count=2,[0]=n,[1]=other}
local stack=1
function other.LuaHelper:GetModifierStack(id) assert(id=="NR_FalseBeat") return stack end
press(5)
assert(n.msg:find("Ложный такт",1,true) and n.msg:find("техники заблокированы",1,true))
stack=0
press(5)
assert(not n.msg:find("Ложный такт",1,true) and n.LingV==19975)
ThingMgr.NpcList=nil
write("False Beat status follows the native stack and expires without another charge")
n.FightBody.IsFighting=true
events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_1"})
assert(mod.people[1].study[1]==0)
tick(100)
assert(n.features.NR_Eye_Sharingan_2 and not n.features.NR_Eye_Sharingan_1)
assert(n.features.NR_Gaze_2 and not n.features.NR_Gaze_1)
events.fn(nil,n,{[2]=other,[1]="DamageSkill_1"})
assert(not mod.people[1].duel)
events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_Gong4_1"})
press(6)
assert(mod.people[1].study[1]==0)
enemy.known.FightSkillEsoterica_1=true
press(6)
assert(mod.people[1].study[1]==1 and n.learned==0)
events.fn(nil,n,{[2]=enemy,[0]={Name="DamageSkill_2"}})
events.fn(nil,n,{[2]=enemy,[3]="DamageSkill_3"})
assert(mod.people[1].study[2]==1 and mod.people[1].study[3]==0)
tick(5)
local speed=(mod.people[1].study[1]-1)/5
local p=mod.people[1].study[1]
tick(5)
assert((mod.people[1].study[1]-p)/5>speed)
events.fn(nil,n,{[2]=actors[4]})
p=mod.people[1].study[1]
tick(16)
assert(mod.people[1].study[1]==p and not mod.people[1].duel)
local saved=mod:OnSave()
mod:OnLeave()
assert(not mod.founder and not events.fn and not events.died)
mod:OnLoad(saved) mod:OnEnter()
assert(mod.people[1].study[1]==p and mod.people[1].active and mod.founder==1)
press(4)
n.FightBody.IsFighting=false
local qi=n.LingV
tick(5)
assert(not n.features.NR_Gaze_2 and n.LingV==qi and mod.people[1].study[1]>p and (mod.people[1].study[1]-p)/5<speed)
tick(2000)
assert(n.known.FightSkillEsoterica_1 and n.learned==1 and mod.people[1].study[2]==100)
n.level=4
tick(31)
assert(n.learned==2 and n.known.FightSkillEsoterica_2)
press(4)
n.FightBody.IsFighting=true
tick(250)
assert(n.features.NR_Eye_Sharingan_3 and not n.features.NR_Gaze_2 and n.features.NR_Gaze_3)
n.level=7
for i=1,10 do
    events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_3"})
    tick(14)
end
assert(n.learned==3 and mod.people[1].study[3]==100)
mod:OnSyncLoad(mod:OnSyncSave())
tick(3)
assert(n.learned==3)
n.LingV=0.1
tick(1)
assert(not mod.people[1].active and not n.features.NR_Gaze_3 and n.LingV==0.1)
n.LingV=500
press(4)
n.features.NR_Blood_Uchiha=nil
tick(1)
assert(not mod.people[1].active and not n.features.NR_Gaze_3)
press(3,2)
assert(other.count==1)
mod:OnLoad(nil)
assert(not mod.founder and #errors==0,errors[1])
-- A second save with no combat. Training stops while the eye is off.
n.features={}
n.FightBody.IsFighting=false
n.LingV=20000
press(1,1) press(2,1) press(4)
tick(30)
local peace=mod.people[1].mastery
assert(peace>2 and peace<3)
press(4)
tick(90)
assert(peace==mod.people[1].mastery)
press(4)
tick(1171)
assert(n.features.NR_Gaze_2 and not n.features.NR_Gaze_1)
tick(3001)
assert(n.features.NR_Gaze_3 and not n.features.NR_Gaze_2)
assert(mod.people[1].study[1]==0 and mod.people[1].study[2]==0 and mod.people[1].study[3]==0)
-- The noncombat path never generates an unseen technique.
mod:OnLeave()
assert(not events.fn and not events.died and #errors==0,errors[1])
write("Lua mock checks passed")
-- Read and run the actual XML choice handlers with ACS-style "me".
local scenes={}
local xml=assert(io.open("NarutoUniverse/Settings/MapStories/NR_Mangekyo.xml"))
local storyData=xml:read("*a")
xml:close()
for story,body in storyData:gmatch('<Story Name="([^"]+)"[^>]*>(.-)</Story>') do
    scenes[story]={}
    for code in body:gmatch("<OKResult>(.-)</OKResult>") do
        local answer=assert(code:match('me.npcObj, "([a-z]+)"'))
        scenes[story][answer]=assert(load(code))
    end
end
local function choose(who,story,choice)
    assert(who.story==story, "expected "..story..", got "..tostring(who.story))
    who.story=nil
    me={npcObj=who}
    scenes[story][choice]()
    me=nil
    assert(#errors==0,errors[1])
end
local function three(who)
    who.features={NR_Blood_Uchiha=true,NR_Eye_Sharingan_3=true}
    who.known={}
    who.level=7
    who.LingV=20000
    who.FightBody.IsFighting=false
    who.PropertyMgr.RelationData={m_mapRelationShips={}}
    who.story=nil
end
local function loadThree()
    three(n)
    mod:OnLoad({founder=1,mastery=87,active=false,DamageSkill_1=45,DamageSkill_2=30})
    return mod.people[1]
end
mod:OnEnter()
local function shortcut(id)
    for k,key in ipairs(keys) do
        if key.ID==id then return press(k) end
    end
    error("missing key "..id)
end
local function start() shortcut("NR_Challenge") end
local function quiet() shortcut("NR_Quiet") end

-- 0.2.0 migration, focus switching, no issuing blood to unrelated disciples.
local first=loadThree()
assert(first.mastery==87 and first.study[1]==45 and first.study[2]==30)
press(2,2)
assert(not mod.people[2] and mod.focus==1)
n.PropertyMgr.RelationData.m_mapRelationShips.Brother={other}
press(2,2)
assert(mod.focus==2 and #mod.people[2].study==3 and mod.people[2].study[1]==0)
assert(other.features.NR_Blood_Uchiha and other.features.NR_Eye_Sharingan_1)
press(4)
tick(10)
assert(mod.people[2].mastery>0 and mod.people[2].active and not first.active)
press(2,1) press(4)
assert(mod.focus==1 and mod.people[2].active and first.active)
local independent=mod:OnSave()
tick(1)
assert(independent.people.npc1.mastery==87)
mod:OnSyncLoad(independent)
assert(mod.focus==1 and mod.people[2].active and mod.people[1].active)
n.FightBody.IsFighting=true
events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_3"})
assert(mod.people[1].study[3]==1 and mod.people[2].study[3]==0)
n.FightBody.IsFighting=false

-- The same loss counts differently for two independent carriers. Duplicates,
-- self-death, hostile rivals and multiple relations must not multiply trauma.
first=loadThree()
three(other)
press(2,2)
local second=mod.people[2]
local spouse,friend,unrelated={ID=21},{ID=22},{ID=23}
local bonds={Friend={spouse,friend},Spouse={spouse},PersonalEnemy={unrelated}}
n.PropertyMgr.RelationData.m_mapRelationShips=bonds
other.PropertyMgr.RelationData.m_mapRelationShips={PracticeMaster={spouse}}
tick(1)
events.died(nil,unrelated)
assert(first.trauma==0 and second.trauma==0)
n.PropertyMgr.RelationData.m_mapRelationShips={}
events.died(nil,spouse)
events.died(nil,spouse)
assert(first.trauma==80 and second.trauma==50)
mod:OnLoad(mod:OnSave())
events.died(nil,spouse)
first=mod.people[1]
assert(first.trauma==80)
n.PropertyMgr.RelationData.m_mapRelationShips={Friend={friend}}
events.died(nil,friend)
assert(first.trauma==100 and mod.people[2].trauma==50)
press(2,1)
start()
choose(n,"NR_Loss","leave")
assert(not first.path and first.trauma==100)
start()
choose(n,"NR_Loss","lake")
assert(not first.path and not n.story)
press(4)
start()
press(2,2)
choose(n,"NR_Loss","loss")
assert(first.path=="loss" and first.grief==7 and not first.active)
assert(n.features.NR_Eye_Mangekyo and n.features.NR_Grief and not n.features.NR_Eye_Sharingan_3)
assert(not n.features.NR_Gaze_3 and not mod.people[2].path)
tick(DAY_SECOND*3)
mod:OnLoad(mod:OnSave())
tick(DAY_SECOND*4-1)
assert(n.features.NR_Grief)
tick(1)
assert(not n.features.NR_Grief)
press(2,1)
local before=n.LingV
press(4)
tick(1)
assert(n.features.NR_Gaze_4 and n.LingV==before-5)
press(4)
assert(not n.features.NR_Gaze_4)

-- Breakthrough credit uses a high-water mark. No reward from repeated levels.
first=loadThree()
first.study={0,0,0}
n.level=5
tick(1)
n.level=6
tick(1)
assert(first.insight>=50 and first.insight<51)
n.level=5
tick(1)
n.level=6
tick(1)
assert(first.insight<51)
n.FightBody.IsFighting=true
events.fn(nil,n,{[2]=enemy})
tick(20)
n.FightBody.IsFighting=false
tick(1)
assert(first.insight>=80 and first.insight<81)
n.FightBody.IsFighting=true
events.fn(nil,n,{[2]=enemy})
tick(20)
n.FightBody.IsFighting=false
tick(1)
assert(first.insight<81)
first.study[1]=100
tick(1)
assert(first.insight>=90 and first.insight<91)
mod:OnLoad(mod:OnSave())
tick(1)
assert(mod.people[1].insight<91)

-- Long path without any death, calendar shortcuts, combat or manual credit.
first=loadThree()
first.study={0,0,0}
quiet()
tick(100*DAY_SECOND)
assert(first.age>=100 and math.abs(first.insight-500)<0.001)
start()
assert(n.story==nil)
mod:OnLoad(mod:OnSave())
first=mod.people[1]
assert(first.quiet and first.trauma==0)
tick(80*DAY_SECOND)
start()
assert(n.story==nil and first.age>=180 and first.insight<1000)
tick(20*DAY_SECOND)
assert(first.insight==1000 and not first.path)
n.level=6
start()
assert(not n.story)
n.level=7
start()
choose(n,"NR_Lake","pierce")
start()
assert(not n.story and first.rest>0)
tick(DAY_SECOND)
start()
choose(n,"NR_Lake","listen")
press(4)
assert(first.trial==nil and first.insight==1000)
press(4)
start()
choose(n,"NR_Lake","listen")
n.FightBody.IsFighting=true
tick(1)
assert(first.trial==nil)
n.FightBody.IsFighting=false
start()
choose(n,"NR_Lake","listen")
tick(DAY_SECOND/2)
mod:OnSyncLoad(mod:OnSyncSave())
first=mod.people[1]
start()
assert(n.story==nil and first.trial==DAY_SECOND/2)
tick(DAY_SECOND/2)
start()
choose(n,"NR_Reflection","reach")
assert(first.insight==1000 and not first.path)
tick(DAY_SECOND)
start()
choose(n,"NR_Lake","listen")
tick(DAY_SECOND)
start()
choose(n,"NR_Reflection","turn")
assert(first.path=="peace" and not first.active and first.grief==0)
assert(n.features.NR_Eye_Mangekyo and not n.features.NR_Grief)
mod:OnLoad(mod:OnSave())
start()
assert(not n.story and mod.people[1].path=="peace")
press(4)
tick(1)
assert(n.features.NR_Gaze_4)
mod:OnLeave()
assert(not events.fn and not events.died and #errors==0,errors[1])
write("0.2.1 migration, independent carriers, XML stories, grief and 200 peaceful days passed")

-- Exercise the quick-check console commands, overlapping paths and the calendar.
local guide=assert(io.open("README.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==3)
mod:OnEnter()
world={DayCount=20, DaySecond=10}
first=loadThree()
commands[1]()
assert(first.mastery==100)
commands[2]()
commands[3]()
tick(1)
start()
choose(n,"NR_Loss","lake")
choose(n,"NR_Lake","listen")
assert(first.trial==DAY_SECOND)
tick(DAY_SECOND)
start()
choose(n,"NR_Reflection","turn")
assert(first.path=="peace" and not n.features.NR_Grief)
first=loadThree()
commands[3]()
start()
choose(n,"NR_Loss","loss")
assert(first.grief==7)
world.DayCount=28
tick(1)
assert(first.grief==0 and not n.features.NR_Grief)
mod:OnLeave()
write("Console examples, overlapping paths and elapsed calendar time passed")
dofile('tests/release.lua')({mod=mod,mods=mods,actors=actors,events=events,keys=keys,press=press,tick=tick,write=write})
