-- Scarlet Reflection combat core. This module does not publish an unguarded
-- native Gong or grant books. All actions require the real law and books.
local S=GameMain:NewMod("NR_Scarlet")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function laws() return GameMain:GetMod("NR_Laws") end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function has(n,index) return laws():MayUse(n,"ScarletReflection",index)==true end
local function key(id) return "p"..id end
local eps=1e-7
local actions={step={book=14,cost=40,cd=18,marks=1},answer={book=16,cost=100,cd=16,marks=2,window=true},
    feint={book=21,cost=80,cd=22,marks=2},spark={book=26,cost=220,cd=45,marks=3,window=true,top=true},
    circle={book=27,cost=180,cd=40,marks=3,window=true,top=true}}
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<math.huge end
local function fighting(n) return n and n.IsAlive and n.FightBody and n.FightBody.IsFighting end
local function near(n,v,range)
    local a,b=n.ViewPos,v.ViewPos
    if not a or not b then return false end
    local x,y,z=a.x-b.x,a.y-b.y,a.z-b.z
    return x*x+y*y+z*z<=range*range
end
local function onMap(n)
    local list=ThingMgr.NpcList
    if not list then return false end
    for i=0,list.Count-1 do if list[i] and list[i].ID==n.ID then return true end end
    return false
end
local function owner(n) return fighting(n) and has(n,1) and onMap(n) end
local function hostile(n,v)
    return v and v.ID~=n.ID and v.Camp==g_emFightCamp.Enemy and fighting(v) and onMap(v)
        and near(n,v,has(n,13) and 22 or 18)
end
local function ally(n,v)
    return v and v.ID~=n.ID and v.Camp==g_emFightCamp.Player and v.IsDisciple and v.IsAlive
        and not v.IsPuppet and onMap(v) and near(n,v,10)
        and not GameMain:GetMod("NR_Family"):Minor(v.ID) and not GameMain:GetMod("NR_Outer"):Linked(v.ID)
end
function S:State(n)
    local states=main().scarlet
    local k=key(n.ID)
    if not states[k] then states[k]={id=n.ID,marks=0,contact=0,window=0,interval=0,cd={}} end
    return states[k]
end
local function clear(s,target)
    s.marks,s.contact,s.window,s.interval,s.lastSkill=0,0,0,0,nil
    if target then s.target=nil end
end
function S:Sync(n,s)
    if not n then return end
    local E=GameMain:GetMod("NR_Iris")
    s.marks=math.min(s.marks,has(n,17) and 3 or 2)
    local wanted=owner(n) and has(n,7) and s.marks or 0
    if (s.feint or 0)>0 and owner(n) then wanted=4 end
    for i=1,4 do E:Feature(n,"NR_ScarletShield_"..i,wanted==i) end
end
function S:Targets(n,allies)
    local out,seen={},{}
    if not owner(n) then return out end
    local list=ThingMgr.NpcList
    for i=0,list.Count-1 do
        local v=list[i]
        if v and not seen[v.ID] and ((allies and ally(n,v)) or (not allies and hostile(n,v))) then
            seen[v.ID]=true out[#out+1]=v
        end
    end
    table.sort(out,function(a,b) return a.ID<b.ID end)
    return out
end
function S:Select(n,id)
    if not owner(n) or not hostile(n,find(id)) then return nil,"Нужен сражающийся противник в радиусе наблюдения." end
    local s=self:State(n)
    if s.target~=id then clear(s,true) s.target=id self:Sync(n,s) end
    return true
end
-- Called from the existing FightBodyBeHit dispatch before any dojutsu tier
-- filtering. It never deals damage inside the event, and unrelated attackers
-- cannot change the chosen target. The mirror-consumed event closes the window.
function S:Hit(n,enemy,skill,mirror)
    local s=n and main().scarlet[key(n.ID)]
    if not s or not enemy or enemy.ID~=s.target or not owner(n) or not hostile(n,enemy) then return end
    if mirror then
        s.window=0
        if s.marks>0 then s.contact=has(n,20) and 12 or 9 end
        return
    end
    s.contact=has(n,20) and 12 or 9
    local repeated=skill and s.lastSkill==skill
    s.lastSkill=skill
    if (s.interval or 0)>eps or (s.freeze or 0)>eps then return end
    s.interval=3
    s.marks=math.min(has(n,17) and 3 or 2,s.marks+1)
    s.window=(has(n,25) and repeated) and 5 or 3
    self:Sync(n,s)
end
local function fireHit(v,amount,name)
    local element=g_emElementKind or CS.XiaWorld.g_emElementKind
    local ok,result=pcall(function() return v:ReduceLingDamage(amount,element.Huo,true,XT(name)) end)
    return ok and result~=false
end
local function buff(n,id)
    local ok,result=pcall(function() return n.LuaHelper:AddModifier(id) end)
    return ok and result~=nil and result~=false
end
function S:Ready(n,kind)
    local def=actions[kind]
    local s=main().scarlet[key(n.ID)]
    if not def or not s or not owner(n) or not has(n,def.book) then return nil,"Приём не изучен или мастер вне боя." end
    if not hostile(n,find(s.target)) or s.contact<=eps or s.marks<def.marks then return nil,"Нет действующего контакта и отметок." end
    if def.window and s.window<=eps then return nil,"Окно ответа истекло." end
    if (s.cd[kind] or 0)>eps or (def.top and (s.cd.answer or 0)>eps) then return nil,"Приём на перезарядке." end
    if n.LingV<def.cost then return nil,"Недостаточно ци." end
    return def,s
end
function S:Use(n,kind,allyId)
    local def,s=self:Ready(n,kind)
    if not def then return nil,s end
    local mark=s.marks
    local success
    if kind=="step" then success=buff(n,"NR_ScarletStep")
    elseif kind=="feint" then
        -- The feature replaces, rather than stacks with, the mark shielding.
        local old=s.feint
        s.feint=4
        local ok=pcall(self.Sync,self,n,s)
        success=ok and n.LuaHelper:CheckFeature("NR_ScarletShield_4")
        if not success then s.feint=old pcall(self.Sync,self,n,s) end
    elseif kind=="circle" then
        local v=find(allyId)
        if not ally(n,v) then return nil,"Союзник ушёл или недоступен." end
        for _,state in pairs(main().scarlet) do
            if state.ward and state.ward.id==allyId and state.ward.left>eps then return nil,"Круг уже прикрывает этого ученика." end
        end
        success=buff(v,"NR_ScarletCircle")
        if success then s.ward={id=allyId,left=8} end
    else
        local multiplier=kind=="spark" and 2.6 or mark==2 and 1.1 or has(n,18) and 2 or 1.6
        local v=find(s.target)
        success=fireHit(v,GameMain:GetMod("NR_Duel"):PathPower(n)*multiplier,
            kind=="spark" and "Последняя искра" or "Алый ответ")
    end
    if not success then return nil,"ACS не подтвердил действие. Ци не списана." end
    main():Spend(n,def.cost)
    s.cd[kind],s.window=def.cd,0
    if kind=="feint" then s.marks=mark-2
    elseif kind=="answer" and mark==3 and has(n,19) then s.marks=1
    else s.marks=0 end
    if def.top then s.cd.answer=16 end
    if kind=="spark" then s.freeze=5 end
    self:Sync(n,s)
    return true
end
function S:Tick(dt)
    if not finite(dt) or dt<=0 then return end
    for _,s in pairs(main().scarlet) do
        local n=find(s.id)
        local v=s.target and find(s.target)
        for k,left in pairs(s.cd) do s.cd[k]=math.max(0,left-dt) end
        for _,k in ipairs({"contact","window","interval","freeze","feint","watchCD"}) do s[k]=math.max(0,(s[k] or 0)-dt) end
        if s.ward then s.ward.left=s.ward.left-dt if s.ward.left<=eps then s.ward=nil end end
        if not owner(n) or not hostile(n,v) then
            if not owner(n) then s.feint=0 end
            clear(s,true)
        elseif s.contact<=eps then clear(s,false) end
        if n then self:Sync(n,s) end
    end
end
-- A genuine NpcDeath notification is the only source of the watch reward.
-- The marked opponent may still report IsAlive during the native callback.
function S:Death(dead)
    if not dead or not dead.ID then return end
    for _,s in pairs(main().scarlet) do
        if s.target==dead.ID then
            local n=find(s.id)
            if owner(n) and s.marks==3 and s.contact>eps and has(n,24) and (s.watchCD or 0)<=eps then
                s.cd.step=math.max(0,(s.cd.step or 0)-6)
                s.watchCD=30
            end
            clear(s,true)
            if n then self:Sync(n,s) end
        end
    end
end
local function bounded(x,max)
    return finite(x) and math.max(0,math.min(max,x)) or 0
end
function S:Restore(data)
    local out={}
    if type(data)~="table" then return out end
    for _,s in pairs(data) do
        if type(s)=="table" and finite(s.id) and s.id>0 and s.id==math.floor(s.id) then
            local v={id=s.id,marks=math.floor(bounded(s.marks,3)),contact=bounded(s.contact,12),window=bounded(s.window,5),
                interval=bounded(s.interval,3),feint=bounded(s.feint,4),freeze=bounded(s.freeze,5),watchCD=bounded(s.watchCD,30),cd={}}
            if finite(s.target) and s.target>0 and s.target~=s.id then v.target=s.target end
            if type(s.lastSkill)=="string" then v.lastSkill=s.lastSkill end
            if not v.target or v.contact<=eps then clear(v,not v.target) end
            for k,def in pairs(actions) do if type(s.cd)=="table" then v.cd[k]=bounded(s.cd[k],def.cd) end end
            if type(s.ward)=="table" and finite(s.ward.id) and s.ward.id>0 and s.ward.id~=s.id and bounded(s.ward.left,8)>0 then
                v.ward={id=s.ward.id,left=bounded(s.ward.left,8)}
            end
            out[key(v.id)]=v
        end
    end
    return out
end
