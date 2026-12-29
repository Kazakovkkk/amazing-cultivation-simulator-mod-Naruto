-- Minimal stand-ins for the ACS callbacks, not a game engine.
local mod, actors, pick, opened, errors = {}, {}, nil, 0, {}
local write = print
print = function(s)
    if s:match("callback:") or s:match("picker:") then errors[#errors+1] = s end
end
GameMain = {NewMod=function(_,name) assert(name=="NarutoUniverse") return mod end}
ThingMgr = {FindThingByID=function(_,id) return actors[id] end}
g_emNpcRank, g_emFightCamp = {Disciple=2}, {Player=1}
XT = function(t) return t end
WorldLua = {GetSelectNpcCallback=function(_,f) return f end}
CS = {Wnd_SelectNpc={Instance={Select=function(_,fn,rank)
    assert(rank==2)
    opened=opened+1
    fn({[0]=pick,Count=pick and 1 or 0})
end}}}
for id=1,3 do
    local n = {ID=id, Camp=1, IsDisciple=true, IsAlive=true, features={}, count=0}
    actors[id]=n
    n.PropertyMgr={AddFeature=function(_,f) assert(not n.features[f]) n.features[f]=true end}
    n.LuaHelper={
        CheckFeature=function(_,f) return n.features[f] or false end,
        AddMsg=function(_,message) n.msg=message end,
        UnLockGong=function(_,law) n.law=law end,
        AddModifier=function(_,m) assert(m=="NR_FalseBeat") n.count=n.count+1 return {} end
    }
end
dofile('NarutoUniverse/Scripts/NarutoUniverse.lua')
mod:OnInit()
local keys=mod:OnSetHotKey()
local function press(k,i)
    pick=i
    mod:OnHotKey(keys[k].ID,"down")
    assert(#errors==0,errors[1])
end
mod:OnHotKey(keys[1].ID,"stay")
assert(opened==0)
press(1,nil)
actors[3].Camp=2
press(1,3)
assert(not mod.founder)
press(1,1)
press(1,1)
press(1,2)
assert(mod.founder==1 and actors[1].law=="NR_Ember" and not next(actors[2].features))
press(2,2)
assert(not next(actors[2].features))
press(3,2)
assert(actors[2].count==0)
press(2,1)
press(2,1)
local saved=mod:OnSave()
mod:OnLeave()
assert(not mod.founder)
mod:OnLoad(saved)
press(3,1)
press(3,2)
assert(actors[1].count==0 and actors[2].count==1)
actors[1].IsAlive=false
press(3,2)
actors[1].IsAlive=true
actors[1].features.NR_Blood_Uchiha=nil
press(3,2)
assert(actors[2].count==1)
mod:OnLoad(nil)
assert(not mod.founder)
write("Lua mock checks passed")
