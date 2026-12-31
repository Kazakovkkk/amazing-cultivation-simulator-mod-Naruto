-- Tenseigan combat state is saved under the awakened disciple, never the NPC
-- receiving the timed ward. Only ACS owns the duration of that modifier.
local L=GameMain:NewMod("NR_Lunar")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function shrine() return GameMain:GetMod("NR_Shrine") end
local function say(n,s) if n and n.IsAlive then iris():Say(n,s) end end
local function fighting(n) return n and n.FightBody and n.FightBody.IsFighting end
local ward="NR_LunarWard"
local prefix="NR_LunarCloak_"
function L:State(p)
    local t=p and p.clan and p.clan.shrine
    if not t or not t.awake then return end
    -- Migrate awakened 0.7.2 disciples once. Zero spheres is a valid save.
    if not t.mantle then
        t.mantle={orbs=3,regen=0,xp=0,training=0,heat=0,rest=0,cd=0,wardCD=0}
    end
    return t.mantle
end
function L:Limit(s) return math.min(9,3+2*math.floor(s.xp/25)) end
-- Reconcile saved features on the first tick and whenever the count changes.
-- Cache only the observed stage, never a live NPC or a modifier handle.
local function sync(n,p,s)
    if not n then p.lunarStage=nil return end
    local stage=s.active and s.orbs or -1
    if p.lunarStage==stage and (stage<0 or n.LuaHelper:CheckFeature(prefix..stage)) then return true end
    local e=iris()
    p.lunarStage=nil
    for i=0,9 do
        if stage~=i then
            local k=prefix..i
            if n.LuaHelper:CheckFeature(k) then
                e:Feature(n,k,false)
                if n.LuaHelper:CheckFeature(k) then return false end
            end
        end
    end
    if stage>=0 then
        e:Feature(n,prefix..stage,true)
        if not n.LuaHelper:CheckFeature(prefix..stage) then return false end
    end
    p.lunarStage=stage
    return true
end
function L:Drop(n,p,reason)
    local s=self:State(p)
    if not s then return end
    self:EndGuard(p,s)
    if s.golden then self:CancelGold(p,s) end
    local was=s.active
    if was then s.active=false s.cd=12 end
    sync(n,p,s)
    if was and reason then say(n,reason) end
end
local function valid(n,p)
    return main().people[n.ID]==p and n.ViewPos and not p.active
        and shrine():Ready(n,p) and n.LuaHelper:CheckFeature("NR_Tenseigan")
end
function L:Toggle(n,p)
    local s=self:State(p)
    if not s then return say(n,"Сначала пробуди Тенсейган через Shift + W.") end
    if s.active then return self:Drop(n,p,"Покров снят. Повторное включение через 12 с.") end
    if not valid(n,p) then return say(n,"Нужна родная пара Тенсейгана на домашней карте.") end
    if s.lock then return say(n,"Перегрузка. Снизь нагрузку до 40% вне боя.") end
    if s.cd>0 then return say(n,"Покров восстановится через "..s.cd.." с.") end
    if n.LingV<180 then return say(n,"Для включения нужно 180 ци.") end
    s.active=true
    local ok,enabled=pcall(sync,n,p,s)
    if not ok or not enabled then
        s.active=false
        pcall(sync,n,p,s)
        return say(n,"ACS не подтвердила бонус покрова.")
    end
    main():Spend(n,180)
    say(n,"Лунный покров · "..s.orbs.." сфер · 18 ци/с. Alt + Q · снять.")
end
-- Heat is stored in fifths of a point. This keeps 250 seconds exactly equal
-- to 100% across frame splits, accelerated time and serialized saves.
local function overload(n,p,s)
    s.heat,s.lock,s.rest=500,true,0
    L:Drop(n,p,"Перегрузка Тенсейгана. Снизь нагрузку до 40% вне боя.")
end
local function rest(s,dt)
    if s.heat==0 then return end
    local total=s.rest+dt
    s.heat=math.max(0,s.heat-5*math.floor(total/6))
    s.rest=s.heat==0 and 0 or total%6
    if s.heat<=200 then s.lock=false end
end
local function recharge(s,dt)
    local cap=L:Limit(s)
    if s.orbs>=cap then return end
    local total=s.regen+dt
    s.orbs=math.min(cap,s.orbs+math.floor(total/6))
    s.regen=s.orbs==cap and 0 or total%6
end
local function covered(v)
    return v.LuaHelper:GetModifierStack(ward)>0
end
local function wardEffect(p,v,s)
    p.wardShown=true
    pcall(function() GameMain:GetMod("NR_Art"):Flash(v,"lunarWard",1,nil,nil,s.wardLeft) end)
end
function L:Tick(n,p,dt,ready)
    local s=self:State(p)
    if not s then return end
    s.wardCD=math.max(0,s.wardCD-dt)
    if s.wheelCD then s.wheelCD=math.max(0,s.wheelCD-dt) end
    if s.wardLeft then
        s.wardLeft=s.wardLeft-dt
        if s.wardLeft<=0 then
            s.wardId,s.wardLeft,p.wardShown=nil,nil,nil
        elseif not p.wardShown then
            -- A reload may recreate the visual for the remaining time only.
            local v=ThingMgr:FindThingByID(s.wardId)
            if v and v.IsAlive and v.ViewPos and covered(v) then wardEffect(p,v,s) end
        end
    end
    if s.active and (not ready or not n.ViewPos or p.active) then
        self:Drop(n,p,"Лунный покров прерван.")
    end
    local battle=fighting(n)
    if s.active then
        local paid=math.min(dt,math.max(0,math.floor(n.LingV/18)))
        if battle then paid=math.min(paid,math.ceil((500-s.heat)/2)) end
        if paid>0 then main():Spend(n,paid*18) end
        dt=dt-paid
        -- Process at most ten training milestones. A newly unlocked slot
        -- starts empty and accumulates time only after the milestone.
        if battle then
            s.heat=s.heat+2*paid
            while paid>0 and s.xp<50 do
                local step=math.min(paid,10-s.training)
                recharge(s,step)
                paid=paid-step
                s.training=s.training+step
                if s.training==10 then
                    s.training=0
                    s.xp=s.xp+5
                    if s.xp==25 then say(n,"Открыта сферическая защита · Alt + E.") end
                end
            end
        end
        recharge(s,paid)
        if s.heat>=500 then overload(n,p,s)
        elseif dt>0 or n.LingV<=0 then self:Drop(n,p,"Для покрова закончилась ци.") end
    end
    s.cd=math.max(0,s.cd-dt)
    if not s.active and not battle and n and n.IsAlive then rest(s,dt) end
    if not sync(n,p,s) and s.active then self:Drop(n,p,"ACS не подтвердила бонус покрова.") end
end
function L:Target(n)
    local list=ThingMgr.NpcList
    if not list or not n.ViewPos then return end
    local a,best,dist=n.ViewPos,nil,16*16
    for i=0,list.Count-1 do
        local v=list[i]
        if v and v.ID~=n.ID and v.IsAlive and v.Camp==g_emFightCamp.Player and v.IsDisciple
            and v.ViewPos and v.Hp and v.MaxHp and v.Hp>0 and v.Hp<v.MaxHp then
            local b=v.ViewPos
            local d=(a.x-b.x)^2+(a.z-b.z)^2+(a.y-b.y)^2
            if d<=dist and (d<dist or not best or v.ID<best.ID) and not covered(v) then
                best,dist=v,d
            end
        end
    end
    return best
end
function L:Offer(n,p)
    local s=self:State(p)
    if not s or s.xp<25 then return nil,"Сферическая защита откроется при мастерстве 25%." end
    if not s.active or not valid(n,p) then return nil,"Нужен активный покров." end
    if s.wardCD>0 then return nil,"Защита восстановится через "..s.wardCD.." с." end
    if s.orbs<2 or n.LingV<180 then return nil,"Нужны 2 сферы и 180 ци." end
    local v=self:Target(n)
    if not v then return nil,"В радиусе 16 клеток нет раненых учеников без защиты." end
    return v
end
function L:Protect(n,p,expected)
    local v,why=self:Offer(n,p)
    if not v then return say(n,why) end
    if expected and expected~=v.ID then return say(n,"Цель изменилась. Выбери защиту заново.") end
    local ok,applied=pcall(function()
        local result=v.LuaHelper:AddModifier(ward)
        return result and covered(v)
    end)
    if not ok or not applied then return say(n,"Не удалось наложить защиту.") end
    local s=self:State(p)
    s.wardCD,s.orbs,s.xp=20,s.orbs-2,math.min(100,s.xp+5)
    if s.xp>=50 then s.training=0 end
    s.heat=s.heat+40
    main():Spend(n,180)
    if s.heat>=500 then overload(n,p,s)
    elseif n.LingV<=0 then self:Drop(n,p,"Для покрова закончилась ци.")
    elseif not sync(n,p,s) then self:Drop(n,p,"Покров прерван.") end
    s.wardId,s.wardLeft=v.ID,6
    wardEffect(p,v,s)
    say(n,iris():Name(v).." · щит +40% на 6 с. Осталось сфер · "..s.orbs)
end
-- Silver Wheel resolves once on the current grid. No callbacks or targets
-- are saved, so restoring the spinning effect cannot move a unit twice.
L.wheel={cost=360,orbs=3,heat=15,cd=32,range=16,radius=8,steps=5,limit=4}
function L:WheelReason(n,s)
    local d=self.wheel
    if not s or s.xp<50 then return "Нужно 50% мастерства Тенсейгана." end
    if not s.active then return "Включи Лунный покров." end
    if (s.wheelCD or 0)>0 then return "Откат вихря · "..s.wheelCD.." с." end
    if not fighting(n) then return "Вихрь доступен в бою." end
    if s.orbs<d.orbs or n.LingV<d.cost then return "Нужны 3 сферы и 360 ци." end
end
local function distance2(a,b)
    local x,y=a.ViewPos,b.ViewPos
    if not x or not y then return math.huge end
    return (x.x-y.x)^2+(x.z-y.z)^2
end
local function center(n,v)
    return v and v.IsAlive and v.Camp==g_emFightCamp.Player and v.IsDisciple and v.Key
        and v.ViewPos and distance2(n,v)<=L.wheel.range^2
end
local function nearby(n,eligible)
    local list,seen,all={},{},ThingMgr.NpcList
    if not all then return list end
    for i=0,all.Count-1 do
        local v=all[i]
        if v and not seen[v.ID] and v.ID~=n.ID and eligible(n,v) then
            seen[v.ID]=true
            list[#list+1]={id=v.ID,dist=distance2(n,v)}
        end
    end
    table.sort(list,function(a,b)
        if a.dist==b.dist then return a.id<b.id end
        return a.dist<b.dist
    end)
    return list
end
function L:Centers(n)
    local list=nearby(n,center)
    table.insert(list,1,{id=n.ID,dist=0})
    return list
end
local function foe(origin,v)
    local D=GameMain:GetMod("NR_Duel")
    return v and D.Hostile(v) and not D.Protected(v) and v.Key and v.Key~=origin.Key
        and distance2(origin,v)<=L.wheel.radius^2
end
function L:WheelBreaks(n,s)
    return s.heat+5*self.wheel.heat>=500 or n.LingV<=self.wheel.cost
end
function L:Wheel(n,p,id,warned)
    if main().focus~=n.ID or not valid(n,p) then return say(n,"Выбор изменился или Тенсейган недоступен.") end
    local s,d=self:State(p),self.wheel
    local why=self:WheelReason(n,s)
    if why then return say(n,why) end
    if not warned and self:WheelBreaks(n,s) then
        return say(n,"Условия изменились. Вихрь снимет покров. Открой выбор заново.")
    end
    local origin=ThingMgr:FindThingByID(id)
    if not center(n,origin) then return say(n,"Союзник недоступен или слишком далеко.") end
    local G=GameMain:GetMod("NR_Gravity")
    local moved=0
    for _,target in ipairs(nearby(origin,foe)) do
        local v=ThingMgr:FindThingByID(target.id)
        if foe(origin,v) and G:Move(v,origin.Key,d.steps,false,0) then
            moved=moved+1
            if moved==d.limit then break end
        end
    end
    if moved==0 then return say(n,"Нет целей для отталкивания или путь закрыт. Ци и сферы сохранены.") end
    s.wheelCD,s.orbs,s.xp=d.cd,s.orbs-d.orbs,math.min(100,s.xp+5)
    s.heat=s.heat+d.heat*5
    main():Spend(n,d.cost)
    if s.heat>=500 then overload(n,p,s)
    elseif n.LingV<=0 then self:Drop(n,p,"Для покрова закончилась ци.")
    elseif not sync(n,p,s) then self:Drop(n,p,"Покров прерван.") end
    pcall(function()
        local x=origin.ViewPos
        GameMain:GetMod("NR_Art"):Flash(origin,"silver",1,{x=x.x,y=x.y,z=x.z})
    end)
    say(n,"Серебряное колесо · отброшено "..moved.." · осталось сфер "..s.orbs)
    return moved
end
-- Only coordinates and game time are saved, never NPCs or callbacks.
L.gold={cost=650,orbs=6,heat=25,cd=60,range=24,width=1.5,limit=5,hit=3}
function L:GoldReason(n,s)
    if not s or s.xp<75 then return "Нужно 75% мастерства Тенсейгана." end
    if not s.active then return "Включи Лунный покров." end
    if s.golden then return "Клинок уже нацелен." end
    if (s.goldCD or 0)>0 then return "Откат клинка · "..math.ceil(s.goldCD).." с." end
    if not fighting(n) then return "Клинок доступен в бою." end
    if s.orbs<self.gold.orbs or n.LingV<self.gold.cost then return "Нужны 6 сфер и 650 ци." end
end
local function aimable(n,v)
    if not GameMain:GetMod("NR_Duel").Hostile(v) then return false end
    local r=distance2(n,v)
    return r>0 and r<=L.gold.range^2
end
function L:GoldTargets(n) return nearby(n,aimable) end
function L:GoldBreaks(n,s)
    return s.heat+5*self.gold.heat+2>=500 or n.LingV<=self.gold.cost+18
end
local function goldFX(n,g,kind)
    pcall(function() GameMain:GetMod("NR_Art"):Flash(n,kind,1,g.start,g.finish,g.left) end)
end
function L:CancelGold(p,s)
    local g=s.golden
    s.golden,p.goldShown=nil,nil
    if g then pcall(function() GameMain:GetMod("NR_Art"):ClearAim(g.start) end) end
end
function L:Gold(n,p,id,warned)
    if main().focus~=n.ID or not valid(n,p) then return end
    local s=self:State(p)
    local why=self:GoldReason(n,s)
    if why then return say(n,why) end
    if not warned and self:GoldBreaks(n,s) then return say(n,"Есть риск потери покрова. Выбери цель заново.") end
    local v=ThingMgr:FindThingByID(id)
    if not aimable(n,v) then return say(n,"Противник недоступен или слишком далеко.") end
    local a,b=n.ViewPos,v.ViewPos
    local k=self.gold.range/math.sqrt(distance2(n,v))
    s.golden={left=1,start={x=a.x,y=a.y,z=a.z},warned=warned,
        finish={x=a.x+(b.x-a.x)*k,y=a.y,z=a.z+(b.z-a.z)*k}}
    p.goldShown=true
    goldFX(n,s.golden,"goldAim")
    say(n,"Золотое колесо · удар через 1 с по отмеченной линии.")
end
local function inBlade(g,v)
    if not GameMain:GetMod("NR_Duel").Hostile(v) or not v.ViewPos then return false end
    local a,b=g.start,g.finish
    local dx,dz=(b.x-a.x)/L.gold.range,(b.z-a.z)/L.gold.range
    local x,z=v.ViewPos.x-a.x,v.ViewPos.z-a.z
    local forward=x*dx+z*dz
    return forward>0 and forward<=L.gold.range+1e-6 and math.abs(x*dz-z*dx)<=L.gold.width+1e-6
end
function L:GoldFrame(n,p,s,dt)
    local g=s.golden
    if not g then
        s.goldCD=math.max(0,s.goldCD-dt)
        return
    end
    if not n or not n.IsAlive or n.Camp~=g_emFightCamp.Player or p.fault or not valid(n,p)
        or not s.active or not fighting(n) then return self:CancelGold(p,s) end
    if not p.goldShown then
        p.goldShown=true
        goldFX(n,g,"goldAim")
    end
    g.left=g.left-dt
    if g.left>1e-7 then return end
    self:CancelGold(p,s)
    local d,D=self.gold,GameMain:GetMod("NR_Duel")
    local why=self:GoldReason(n,s)
    if why then return say(n,why) end
    if not g.warned and (s.heat+d.heat*5>=500 or n.LingV<=d.cost) then
        return say(n,"Условия изменились. Клинок снял бы покров.")
    end
    goldFX(n,g,"goldBlade")
    local targets=nearby({ID=n.ID,ViewPos=g.start},function(_,v) return inBlade(g,v) end)
    local power,count=D:PathPower(n)*d.hit,0
    for _,target in ipairs(targets) do
        local v=ThingMgr:FindThingByID(target.id)
        if inBlade(g,v) and D:PathHit(v,power,"Золотое колесо") then
            count=count+1
            if count==d.limit then break end
        end
    end
    if count==0 then return say(n,"Клинок прошёл мимо. Плата за удар не взята.") end
    s.goldCD=math.max(0,d.cd+math.min(0,g.left))
    s.orbs,s.xp,s.heat=s.orbs-d.orbs,math.min(100,s.xp+5),s.heat+d.heat*5
    main():Spend(n,d.cost)
    if s.heat>=500 then overload(n,p,s)
    elseif n.LingV<=0 then self:Drop(n,p,"Для покрова закончилась ци.")
    elseif not sync(n,p,s) then self:Drop(n,p,"Покров прерван.") end
    say(n,"Золотое колесо · поражено "..count.." · осталось сфер "..s.orbs)
end
-- One owner, one protected disciple. Save IDs and timers, never Unity objects.
L.guard={cost=900,orbs=9,heat=175,range=16,radius=8,life=15,cd=120,hit=.7}
local function wardable(owner,v)
    return v and v.ID~=owner.ID and v.IsAlive and v.IsDisciple
        and v.Camp==g_emFightCamp.Player and v.ViewPos
end
local function claimed(id)
    for _,p in pairs(main().people) do
        local t=p.clan and p.clan.shrine
        local g=t and t.mantle and t.mantle.guardian
        if g and g.allyId==id then return true end
    end
    return false
end
local function threat(ally,v)
    return GameMain:GetMod("NR_Duel").Hostile(v) and distance2(ally,v)<=L.guard.radius^2
end
function L:GuardTarget(ally)
    local entry=nearby(ally,threat)[1]
    return entry and entry.id
end
function L:GuardAllies(n)
    local list=nearby(n,function(owner,v)
        return wardable(owner,v) and distance2(owner,v)<=L.guard.range^2
    end)
    for _,entry in ipairs(list) do
        local v=ThingMgr:FindThingByID(entry.id)
        entry.count=v and #nearby(v,threat) or 0
        entry.taken=claimed(entry.id)
    end
    return list
end
function L:GuardRisk(n,s)
    return s.heat>=295 or n.LingV<=self.guard.cost+18*self.guard.life
end
function L:GuardReason(n,s)
    if not s or s.xp<100 then return "Нужно 100% мастерства Тенсейгана." end
    if s.guardian then return "Охрана · №"..s.guardian.allyId.." · "..math.ceil(s.guardian.left).." с" end
    if (s.guardCD or 0)>0 then return "Откат стража · "..math.ceil(s.guardCD).." с." end
    if not s.active then return "Включи Лунный покров." end
    if s.golden then return "Дождись удара клинка." end
    if not fighting(n) then return "Страж доступен в бою." end
    if s.heat+self.guard.heat>=500 then return "Приём разрушит покров. Снизь нагрузку ниже 65%." end
    if s.orbs<self.guard.orbs or n.LingV<self.guard.cost+18 then return "Нужны 9 сфер и 918 ци с учётом покрова." end
end
local function guardTrace(p,s,event)
    local g=s.guardian
    print("[NarutoUniverse] Guardian "..event.." owner="..p.id.." ally="..g.allyId..
        " t="..string.format("%.2f",L.guard.life-g.left).." orbs="..s.orbs.." load="..(s.heat/5))
end
function L:EndGuard(p,s,reason)
    if not s.guardian then return end
    guardTrace(p,s,reason or "cloak-off")
    s.guardian=nil
    pcall(function() GameMain:GetMod("NR_Art"):EndGuardian(p.id) end)
end
function L:Guard(n,p,id,warned)
    if main().focus~=n.ID or not valid(n,p) then return end
    local s,d=self:State(p),self.guard
    local why=self:GuardReason(n,s)
    if why then return say(n,why) end
    local ally=ThingMgr:FindThingByID(id)
    if not wardable(n,ally) or distance2(n,ally)>d.range^2 then
        return say(n,"Ученик недоступен или дальше 16 клеток.")
    end
    if claimed(id) then return say(n,"Этого ученика уже охраняют.") end
    if not warned and self:GuardRisk(n,s) then return say(n,"Есть риск потери покрова. Повтори выбор.") end
    local target=nearby(ally,threat)[1]
    if not target then return say(n,"В радиусе 8 клеток от ученика нет сражающихся врагов.") end
    local before=s.orbs
    s.orbs=before-d.orbs
    local ok,applied=pcall(sync,n,p,s)
    if not ok or not applied then
        s.orbs=before
        pcall(sync,n,p,s)
        return say(n,"Нет подтверждения щита. Вызов отменён.")
    end
    s.guardian={allyId=id,left=d.life,nextHit=1}
    s.guardCD,s.heat,s.regen=d.cd,s.heat+d.heat,0
    main():Spend(n,d.cost)
    guardTrace(p,s,"start qi=-900")
    say(n,"Лунный страж · "..iris():Name(ally).." · 15 с. Свободных сфер нет.")
    return true
end
-- The main clock splits long updates at hit deadlines. The normal cloak
-- upkeep for that interval runs first and can interrupt this projection.
function L:GuardFrame(n,p,s,dt)
    local g=s.guardian
    if not g then return end
    local ally=ThingMgr:FindThingByID(g.allyId)
    if not n or not s.active or p.fault or not valid(n,p) or not wardable(n,ally) then
        return self:EndGuard(p,s,"unavailable")
    end
    g.left,g.nextHit=g.left-dt,g.nextHit-dt
    if g.left<=1e-7 then return self:EndGuard(p,s,"finished") end
    if g.nextHit>1e-7 then return end
    g.nextHit=g.nextHit+3
    local id=self:GuardTarget(ally)
    if not id then return guardTrace(p,s,"no-target") end
    local v=ThingMgr:FindThingByID(id)
    local D=GameMain:GetMod("NR_Duel")
    if threat(ally,v) and D:PathHit(v,D:PathPower(n)*self.guard.hit,"Лунный страж") then
        guardTrace(p,s,"hit target="..id)
        pcall(function() GameMain:GetMod("NR_Art"):GuardianHit(n,ally,v) end)
    end
end
function L:Report(n,p)
    local s=self:State(p)
    local cap=self:Limit(s)
    local mode=s.active and "включён · 18 ци/с" or (s.lock and "перегрузка до 40%" or
        (s.cd>0 and ("откат "..s.cd.." с") or "выключен · 180 ци"))
    local msg="Покров · "..mode.."\nМастерство "..s.xp.."% · нагрузка "..string.format("%.1f",s.heat/5).."%"..
        "\nСферы "..s.orbs.."/"..cap..(s.orbs<cap and (" · следующая через "..(6-s.regen).." с под покровом") or "")..
        "\nСкорость +15% · щит +"..(2*s.orbs).."% при активном покрове"
    if s.xp>=100 then msg=msg.."\nСтраж · "..(self:GuardReason(n,s) or "готов · 9 сфер и 900 ци") end
    local target,why=self:Offer(n,p)
    if target then
        msg=msg.."\n"..iris():Name(target).." · щит +40% на 6 с. Цена 180 ци и 2 сферы, нагрузка +8%."..
            (s.heat>=460 and " Покров распадётся!" or (" Останется сфер · "..(s.orbs-2).."."))
    else msg=msg.."\n"..why end
    return msg,target
end
