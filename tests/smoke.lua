-- Minimal ACS adapter. Simulated seconds, not wall-clock seconds.
local mod, actors, pick, opened, errors = {}, {}, nil, 0, {}
local write = print
print = function(s)
    if s:match(": ") then errors[#errors+1] = s end
end
DAY_SECOND=600
local events={}
function events:RegisterEvent(e,fn,id)
    assert(e==42 and id=="NR_Sharingan" and not self.fn)
    self.fn=fn
end
function events:UnRegisterEvent(e,id) assert(e==42 and id=="NR_Sharingan") self.fn=nil end
GameMain = {
    NewMod=function(_,name) assert(name=="NarutoUniverse") return mod end,
    GetMod=function(_,name) assert(name=="_Event") return events end
}
ThingMgr = {FindThingByID=function(_,id) return actors[id] end}
g_emNpcRank, g_emFightCamp, g_emEvent = {Disciple=2}, {Player=1,Enemy=2}, {FightBodyBeHit=42}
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
mod:OnInit()
mod:OnEnter()
local keys=mod:OnSetHotKey()
local function press(k,i)
    pick=i
    mod:OnHotKey(keys[k].ID,"down")
    assert(#errors==0,errors[1])
end
local function tick(t)
    for i=1,t do mod:OnStep(0.25) mod:OnStep(0.75) end
    assert(not mod.fault and #errors==0,errors[1])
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
assert(not mod.active and other.count==0 and mod.mastery==0)
press(4) press(5)
assert(n.features.NR_Gaze_1)
press(3,1) press(3,2)
assert(n.count==0 and other.count==1 and n.LingV==19975)
n.FightBody.IsFighting=true
events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_1"})
assert(mod.study[1]==0)
tick(100)
assert(n.features.NR_Eye_Sharingan_2 and not n.features.NR_Eye_Sharingan_1)
assert(n.features.NR_Gaze_2 and not n.features.NR_Gaze_1)
events.fn(nil,n,{[2]=other,[1]="DamageSkill_1"})
assert(not mod.duel)
events.fn(nil,n,{[2]=enemy,[1]="DamageSkill_Gong4_1"})
press(6)
assert(mod.study[1]==0)
enemy.known.FightSkillEsoterica_1=true
press(6)
assert(mod.study[1]==1 and n.learned==0)
events.fn(nil,n,{[2]=enemy,[0]={Name="DamageSkill_2"}})
events.fn(nil,n,{[2]=enemy,[3]="DamageSkill_3"})
assert(mod.study[2]==1 and mod.study[3]==0)
tick(5)
local speed=(mod.study[1]-1)/5
local p=mod.study[1]
tick(5)
assert((mod.study[1]-p)/5>speed)
events.fn(nil,n,{[2]=actors[4]})
p=mod.study[1]
tick(16)
assert(mod.study[1]==p and not mod.duel)
local saved=mod:OnSave()
mod:OnLeave()
assert(not mod.founder and not events.fn)
mod:OnLoad(saved) mod:OnEnter()
assert(mod.study[1]==p and mod.active and mod.founder==1)
press(4)
n.FightBody.IsFighting=false
local qi=n.LingV
tick(5)
assert(not n.features.NR_Gaze_2 and n.LingV==qi and mod.study[1]>p and (mod.study[1]-p)/5<speed)
tick(2000)
assert(n.known.FightSkillEsoterica_1 and n.learned==1 and mod.study[2]==100)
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
assert(n.learned==3 and mod.study[3]==100)
mod:OnSyncLoad(mod:OnSyncSave())
tick(3)
assert(n.learned==3)
n.LingV=0.1
tick(1)
assert(not mod.active and not n.features.NR_Gaze_3 and n.LingV==0.1)
n.LingV=500
press(4)
n.features.NR_Blood_Uchiha=nil
tick(1)
assert(not mod.active and not n.features.NR_Gaze_3)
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
local peace=mod.mastery
assert(peace>2 and peace<3)
press(4)
tick(90)
assert(peace==mod.mastery)
press(4)
tick(1171)
assert(n.features.NR_Gaze_2 and not n.features.NR_Gaze_1)
tick(3001)
assert(n.features.NR_Gaze_3 and not n.features.NR_Gaze_2)
assert(mod.study[1]==0 and mod.study[2]==0 and mod.study[3]==0)
-- The noncombat path never generates an unseen technique.
mod:OnLeave()
assert(not events.fn and #errors==0,errors[1])
write("Lua mock checks passed")
