-- The six links use ordinary saved records. No NPC is resurrected, removed,
-- recruited or passed to the game's work and cultivation AI.
local O=GameMain:NewMod("NR_Outer")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function art() return GameMain:GetMod("NR_Art") end
O.order={"deva","asura","human","preta","animal","naraka"}
O.cost={[0]=0,10,25,45,70,100,140}
O.roles={
    deva={name="Дэва",color="C5A3FF",period=6,hit=0.36,desc="Отталкивает на 2 клетки"},
    asura={name="Асура",color="FFB567",period=4,hit=0.25,desc="Залп по трём целям"},
    human={name="Человек",color="FF9AB4",period=8,hit=0.31,desc="Ослабляет заклинания на 15%"},
    preta={name="Прета",color="78E6D0",period=5,hit=0.16,desc="До 60 ци в резерв"},
    animal={name="Животные",color="97D7FF",period=3,hit=0.21,desc="Хватка · скорость −30%"},
    naraka={name="Нарака",color="EDA1F6",period=6,desc="Чинит союзное тело на 8%"}
}
function O:State(p)
    local s=GameMain:GetMod("NR_Paths"):State(p.rinne)
    if not s.outer then s.outer={slots={}} end
    return s.outer
end
function O:Count(t)
    local active,total,ready=0,0,0
    for _,k in ipairs(self.order) do
        local b=t.slots[k]
        if b then
            total=total+1
            if b.hp>0 then ready=ready+1 end
            if b.on and b.hp>0 then active=active+1 end
        end
    end
    return active,total,ready
end
local function linked(id)
    for _,p in pairs(main().people) do
        local t=p.rinne and p.rinne.paths and p.rinne.paths.outer
        if t then
            for _,b in pairs(t.slots) do if b.id==id then return true end end
        end
    end
end
function O:Linked(id) return linked(id) end
local function store(b)
    local m=main()
    local key=tostring(b.id)
    if m.remains[key] or linked(b.id) then return end
    m.remainsIndex=m.remainsIndex+1
    b.index=m.remainsIndex
    m.remains[key]=b
    local count,oldest=0,b
    for _,v in pairs(m.remains) do
        count=count+1
        if v.index<oldest.index then oldest=v end
    end
    if count>24 then m.remains[tostring(oldest.id)]=nil end
end
local function capture(v,event)
    -- Death may be dispatched before IsAlive is cleared. Recheck that the
    -- source is not alive when listing, binding, activating and paying upkeep.
    if (v.IsAlive and not event) or not v.ID or v.ID<=0 or v.IsPuppet or duel().Protected(v) then return end
    local level=tonumber(v.LuaHelper:GetGLevel())
    if not level or level<1 then return end
    store({id=v.ID,name=iris():Name(v),level=math.min(12,math.floor(level)),hp=100})
end
function O:Death(v,event)
    if event then
        local p=main().people[v.ID]
        local s=p and p.rinne and p.rinne.paths
        if s and s.outer then
            self:Stop(nil,s.outer)
            local released=s.outer.slots
            s.outer.slots={}
            for _,b in pairs(released) do if b.id>0 then store(b) end end
        end
    end
    local ok,err=pcall(capture,v,event)
    if not ok and not self.captureWarning then
        self.captureWarning=true
        print("[NarutoUniverse] Outer capture "..tostring(err))
    end
end
local function returned(id)
    if id<0 then return false end -- isolated practice records from the test guide
    local v=ThingMgr:FindThingByID(id)
    return v and v.IsAlive
end
function O:Sources()
    local m=main()
    local available=0
    for key,b in pairs(m.remains) do
        if returned(b.id) then m.remains[key]=nil else available=available+1 end
    end
    local list=ThingMgr.NpcList
    if list then
        for i=0,list.Count-1 do
            if available>=24 then break end
            local v=list[i]
            if v and not v.IsAlive and v.IsCorpse and not m.remains[tostring(v.ID)] then
                self:Death(v)
                if m.remains[tostring(v.ID)] then available=available+1 end
            end
        end
    end
    local records={}
    for _,b in pairs(m.remains) do
        if not linked(b.id) then records[#records+1]=b end
    end
    table.sort(records,function(a,b) return a.index>b.index end)
    return records
end
local function effect(n,kind)
    pcall(art().Flash,art(),n,kind,1)
end
local function gate(n,p,rest)
    if not rinne():Owner(n,p) or p.rinne.stage<5 then return "Нужна V стадия Риннегана." end
    if not rinne():Active(p) then return "Выбери Риннеган и открой глаза." end
    if not n.ViewPos then return "Нужна домашняя карта." end
    if rest and n.FightBody.IsFighting then return "Сначала выйди из боя." end
end
local function rinneLoad(p,value) return GameMain:GetMod("NR_Paths"):StrainCost(p.rinne,{load=value}) end
function O:Bind(n,p,k,b)
    local why=gate(n,p,true)
    if why then return nil,why end
    local t=self:State(p)
    if not self.roles[k] or t.slots[k] or main().remains[tostring(b.id)]~=b or linked(b.id)
        or returned(b.id) or b.id==n.ID then return nil,"Источник или путь уже недоступен." end
    local price=400*rinne():Factor(p.rinne)
    if n.LingV<price or p.rinne.load+rinneLoad(p,8)>=100 then return nil,"Проверь нагрузку и запас ци." end
    main().remains[tostring(b.id)]=nil
    t.slots[k]=b
    b.on=false
    b.delay=math.max(b.delay or 0,self.roles[k].period)
    main():Spend(n,price)
    rinne():Strain(n,p,0,8)
    effect(n,"rinne")
    return true,b.name.." · "..self.roles[k].name.." · связь создана, управление выключено."
end
function O:Release(n,p,k,b)
    local why=gate(n,p,true)
    if why then return nil,why end
    local t=self:State(p)
    if t.slots[k]~=b or b.on then return nil,"Отключи тело перед разрывом связи." end
    t.slots[k]=nil
    if not returned(b.id) then store(b) end
    return true,"Связь разорвана. Ци за привязку не возвращается."
end
function O:Sync(n,t)
    if n then iris():Feature(n,"NR_LinkSight",self:Count(t)>0) end
end
local function rest(b)
    b.on,b.x,b.y,b.z,b.yaw=false,nil,nil,nil,nil
end
function O:Stop(n,t)
    for _,b in pairs(t.slots) do rest(b) end
    if n then self:Sync(n,t) end
end
function O:Toggle(n,p,k)
    local t=self:State(p)
    local count,_,ready=self:Count(t)
    local b=k and t.slots[k]
    if k and (not b or b.hp<=0) then return nil,"Сначала восстанови тело через Нараку." end
    if not k and count>0 then
        self:Stop(n,t)
        return true,"Все связи приостановлены."
    end
    if b and b.on then
        rest(b)
        self:Sync(n,t)
        return true,"Тело отключено."
    end
    local why=gate(n,p,false)
    if why then return nil,why end
    if ready==0 then return nil,"Нет исправных тел. Открой Ctrl + Z." end
    local total,_,price=rinne():Budget(p.rinne,nil,k and count+1 or ready)
    if n.LingV+1e-8<total then return nil,"На секунду управления нужно "..math.ceil(total).." ци с учётом глаз и духа." end
    for role,body in pairs(t.slots) do
        if (not k or role==k) and body.hp>0 and returned(body.id) then
            return nil,"Один из владельцев вернулся к жизни. Разорви связь."
        end
    end
    for role,body in pairs(t.slots) do
        if (not k or role==k) and body.hp>0 then
            local pos=n.ViewPos
            body.x,body.y,body.z,body.yaw,body.on=pos.x,pos.y,pos.z,0,true
        end
    end
    self:Sync(n,t)
    effect(n,"rinne")
    return true,"Управление · "..price.." ци/с сверх расхода глаз."
end
function O:Repair(n,p,k,b)
    local why=gate(n,p,true)
    if why then return nil,why end
    local s=p.rinne.paths
    if not s or not s.outer or s.outer.slots[k]~=b or b.hp>=100 or b.on then
        return nil,"Нужно отключённое повреждённое тело."
    end
    if (s.cd.naraka or 0)>0 then return nil,"Нарака · откат "..math.ceil(s.cd.naraka).." с" end
    local price=300*rinne():Factor(p.rinne)
    if n.LingV<price or p.rinne.load+rinneLoad(p,12)>=100 then return nil,"Проверь нагрузку и запас ци." end
    main():Spend(n,price)
    s.cd.naraka=15
    s.naraka=math.min(100,s.naraka+4)
    b.hp=100
    rinne():Strain(n,p,0,12)
    effect(n,"naraka")
    return true,b.name.." · тело восстановлено."
end
local function wear(b,amount)
    b.hp=math.max(0,b.hp-amount)
    if b.hp==0 then rest(b) end
end
function O:Hit(t)
    -- Rotate damage among active links. Do not trigger another hit event.
    for i=1,6 do
        local index=((t.last or 0)+i-1)%6+1
        local b=t.slots[self.order[index]]
        if b and b.on then
            t.last=index
            wear(b,5)
            if not b.on then t.dirty=true end
            return
        end
    end
end
local function advance(b,dest,angle)
    local x,y,z=dest.x+2.6*math.cos(angle),dest.y,dest.z+2.6*math.sin(angle)
    local dx,dy,dz=x-b.x,y-b.y,z-b.z
    local distance=math.sqrt(dx*dx+dy*dy+dz*dz)
    local step=math.min(1,7/math.max(0.001,distance))
    b.x,b.y,b.z=b.x+dx*step,b.y+dy*step,b.z+dz*step
    b.yaw=math.deg(math.atan(dest.x-b.x,dest.z-b.z))
    return distance<=9
end
local function strike(n,s,b,k,v,power)
    local D=duel()
    if not D.Hostile(v) or not D:PathHit(v,power,O.roles[k].name.." · Внешний путь") then return false end
    if D.Hostile(v) and not D.Protected(v) then
        if k=="deva" then GameMain:GetMod("NR_Gravity"):Move(v,n.Key,2,false,0)
        elseif k=="preta" then
            local cap=GameMain:GetMod("NR_Souls").capacity
            local before=v.LingV
            local drain=math.min(60,cap-s.reserve,math.floor(before*0.05))
            if drain>0 and pcall(function() v:AddLing(-drain) end) then
                s.reserve=s.reserve+math.max(0,math.min(drain,before-v.LingV))
            end
        elseif k=="human" or k=="animal" then
            local key=k=="human" and "NR_SoulWound" or "NR_HoundBite"
            pcall(function() v.LuaHelper:AddModifier(key) end)
        end
    end
    effect(v,({deva="push",asura="arms",human="rend",preta="drainQi",animal="mirror"})[k])
    return true
end
local function act(n,s,t,b,k,targets)
    if k=="naraka" then
        local worst
        for _,id in ipairs(O.order) do
            local other=t.slots[id]
            if other and other~=b and other.on and other.hp<(worst and worst.hp or 100) then worst=other end
        end
        if not worst then return false end
        worst.hp=math.min(100,worst.hp+8)
        effect(n,"restoreQi")
        return true
    end
    local power=duel():PathPower(n)*O.roles[k].hit*(0.6+b.level/30)
    local hit=false
    for i=1,math.min(#targets,k=="asura" and 3 or 1) do
        local v=targets[i]
        local pos=duel().Hostile(v) and v.ViewPos
        if pos and (pos.x-b.x)^2+(pos.y-b.y)^2+(pos.z-b.z)^2<=12^2 then
            if strike(n,s,b,k,v,power) then hit=true end
        end
    end
    return hit
end
function O:Tick(n,p,s)
    local t=s.outer
    local count=self:Count(t)
    if count==0 then
        if t.dirty then self:Sync(n,t) t.dirty=nil end
        return
    end
    if not n.ViewPos or p.rinne.stage<5 or not rinne():Owner(n,p) then return self:Stop(n,t) end
    for _,b in pairs(t.slots) do if b.on and returned(b.id) then rest(b) end end
    count=self:Count(t)
    if t.dirty or count==0 then self:Sync(n,t) t.dirty=nil end
    if count==0 then return end
    local price=self.cost[count]*rinne():Factor(p.rinne)
    if n.LingV<price then
        self:Stop(n,t)
        return iris():Say(n,"Слишком мало ци. Управление телами приостановлено.")
    end
    main():Spend(n,price)
    local targets={}
    if n.FightBody.IsFighting then
        targets=duel().Targets(n,p,t.guard and 10 or 24)
    end
    for i,k in ipairs(self.order) do
        local b=t.slots[k]
        if b and b.on then
            local target=targets[1]
            while target and not duel().Hostile(target) do
                table.remove(targets,1)
                target=targets[1]
            end
            local dest=target and not t.guard and k~="naraka" and target.ViewPos or n.ViewPos
            local near=advance(b,dest,i*math.pi/3)
            b.delay=math.max(0,b.delay-1)
            if near and target and b.delay==0 and act(n,s,t,b,k,targets) then
                b.delay=self.roles[k].period
                wear(b,4)
            end
        end
    end
    if self:Count(t)==0 then self:Sync(n,t) end
end
