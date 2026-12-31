return function(ctx,env,n,body)
local m,L=ctx.mod,ctx.mods.NR_Lunar
local key,tick,actors=env.key,ctx.tick,ctx.actors
local function person() return m.people[n.ID] end
local function state() return L:State(person()) end
local function cloak() key("ClanCloak") end
local function shield() key("ClanWard") end
local function stage(count)
    for i=0,9 do
        assert((n.features["NR_LunarCloak_"..i] or false)==(i==count),"wrong cloak feature "..i)
    end
end
local function menu()
    key("ClanChoose",n)
    env.choose("Святилище Хьюга")
    return env.dialog()
end
-- Migrate an awakened 0.7.2 save, with a stale bonus on the NPC.
person().clan.shrine.mantle=nil
n.features.NR_LunarCloak_7=true
env.reload()
tick(1)
stage(nil)
assert(state().orbs==3 and state().xp==0)
n.LingV=179
cloak()
assert(not state().active and n.LingV==179)
n.LingV=10000
local add=n.PropertyMgr.AddFeature
n.PropertyMgr.AddFeature=function() end
cloak()
n.PropertyMgr.AddFeature=add
assert(not state().active and n.LingV==10000)
menu()
env.choose("Включить покров")
assert(state().active and n.LingV==9820)
stage(3)
n.FightBody.IsFighting=true
shield()
assert(state().orbs==3 and state().wardCD==0)
tick(49)
assert(state().xp==20 and state().training==9)
env.reload()
tick(1)
assert(state().xp==25 and state().heat==100 and n.LingV==8920)
assert(L:Limit(state())==5 and state().orbs==3 and state().regen==0)
stage(3)
ctx.write("Lunar migration, stage cleanup, first 50 combat seconds and 1080 qi passed")

local ally,near,enemy=actors[2],actors[5],actors[3]
local oldList=ThingMgr.NpcList
local function position(v,d)
    v.ViewPos={x=n.ViewPos.x+d,y=n.ViewPos.y,z=n.ViewPos.z}
    v.Hp,v.MaxHp=50,100
    function v.LuaHelper:GetModifierStack(k) return v.effects[k] and 1 or 0 end
end
position(ally,17)
position(near,1)
near.Hp=100
enemy.Camp=2
local list={[0]=n,[1]=near,[2]=enemy,[3]=ally,Count=4}
ThingMgr.NpcList=list
shield()
assert(state().orbs==3 and state().wardCD==0 and n.LingV==8920)
position(ally,16)
position(near,2)
assert(L:Target(n)==near)
position(ally,2)
assert(L:Target(n)==ally)
assert(menu().msg:find(ally:GetName(),1,true))
position(near,1)
env.choose("Сферическая защита")
assert(n.LingV==8920 and state().orbs==3 and not near.effects.NR_LunarWard)
local original=near.LuaHelper.AddModifier
near.LuaHelper.AddModifier=function() return {} end
shield()
assert(state().wardCD==0 and n.LingV==8920)
near.LuaHelper.AddModifier=original
local calls=0
near.LuaHelper.AddModifier=function(self,k) calls=calls+1 return original(self,k) end
shield()
shield()
assert(calls==1 and near.effects.NR_LunarWard and not ally.effects.NR_LunarWard)
assert(state().orbs==1 and state().xp==30 and state().wardCD==20 and state().heat==140 and n.LingV==8740)
stage(1)
tick(5)
assert(state().regen==5)
env.reload()
assert(state().regen==5 and state().wardCD==15 and calls==1 and state().wardLeft==1 and state().wardId==near.ID)
tick(1)
assert(state().orbs==2 and state().regen==0 and state().wardCD==14 and calls==1 and not state().wardId)
stage(2)
assert(L:Target(n)==ally)
near.effects.NR_LunarWard=nil
tick(5)
cloak()
assert(not state().active and state().cd==12 and state().regen==5)
stage(nil)
cloak()
assert(not state().active)
tick(12)
cloak()
tick(1)
assert(state().active and state().orbs==3 and state().regen==0 and state().wardCD==0)
stage(3)
ctx.write("Lunar nearest injured target, stale menu, failed and duplicate casts, saved ward and partial regeneration passed")

n.LingV=40000
m:OnStep(100)
assert(state().xp==50 and L:Limit(state())==7 and state().orbs==7)
stage(7)
-- The prior combat left more than 70% strain. Rest before chaining wards.
n.FightBody.IsFighting=false
cloak()
m:OnStep(450)
assert(state().heat==0)
cloak()
-- Exercise five live casts, one per cooldown. ACS normally expires each
-- temporary ward on its own, so the test adapter clears it between casts.
for i=1,5 do
    shield()
    assert(state().xp==50+i*5)
    near.effects.NR_LunarWard=nil
    n.FightBody.IsFighting=false
    tick(20)
end
assert(L:Limit(state())==9 and state().orbs==8 and state().regen==2)
tick(4)
stage(9)
assert(state().orbs==9)
state().orbs=2
shield()
assert(state().orbs==0)
stage(0)
env.reload()
assert(state().orbs==0 and state().active)
m:OnStep(53)
assert(state().orbs==8 and state().regen==5)
tick(1)
stage(9)
assert(state().orbs==9 and state().regen==0)
ctx.write("Lunar passive cap, nine slots, empty save and 54-second refill passed")

n.FightBody.IsFighting=true
state().heat=498
tick(1)
assert(not state().active and state().lock and state().cd==12 and state().heat==500)
stage(nil)
tick(15)
assert(state().heat==500 and state().cd==0)
n.FightBody.IsFighting=false
m:OnStep(359)
cloak()
assert(not state().active and state().heat==205 and state().lock)
env.reload()
tick(1)
assert(state().heat==200 and not state().lock)
cloak()
state().heat=460
near.effects.NR_LunarWard=nil
shield()
assert(not state().active and state().lock and state().heat==500 and near.effects.NR_LunarWard)
stage(nil)
m:OnStep(600)
assert(state().heat==0 and not state().lock)
cloak()
body.RightEye.Integrity=0
tick(1)
assert(not state().active and not n.features.NR_Tenseigan)
stage(nil)
body.RightEye.Integrity=1
tick(12)
n.LingV=180+18*2+5
cloak()
m:OnStep(5)
assert(n.LingV==5 and not state().active and state().cd==9)
stage(nil)
tick(9)
n.LingV=2000
cloak()
actors[n.ID]=nil
tick(1)
assert(not state().active)
actors[n.ID]=n
tick(1)
stage(nil)
tick(12)
cloak()
ctx.events.died(nil,n)
assert(not state().active)
stage(nil)
-- Accelerated combat, including the exact threshold and overshoot.
n.FightBody.IsFighting=false
m:OnStep(600)
n.LingV=20000
n.FightBody.IsFighting=true
cloak()
m:OnStep(249)
assert(state().active and state().heat==498)
m:OnStep(8)
assert(not state().active and state().heat==500 and state().cd==5 and state().lock)
assert(n.LingV==20000-180-250*18)
n.FightBody.IsFighting=false
ThingMgr.NpcList=oldList
near.LuaHelper.AddModifier=original
ally.Hp,ally.MaxHp,near.Hp,near.MaxHp=nil,nil,nil,nil
ctx.write("Lunar overload, rest, eye loss, qi shortage, map departure and death passed")
end
