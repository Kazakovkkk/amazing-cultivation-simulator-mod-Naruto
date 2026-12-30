local S=GameMain:NewMod("NR_Souls")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function flash(n,id)
    local A=GameMain:GetMod("NR_Art")
    pcall(A.Flash,A,n,id,1)
end
S.capacity=1200
local function knows(n,manual)
    local ok,known=pcall(function() return n.LuaHelper:IsLearnedEsoteric(manual) end)
    if ok then return known==true end
end
local function percent(value,max)
    if not value or not max or max<=0 then return "?" end
    return math.floor(100*value/max).."%"
end
local function read(s,v,def)
    local memory={id=v.ID,time=def.duration,known={}}
    local names={}
    for _,spell in ipairs(main():CopyList()) do
        if knows(v,spell.manual) then
            memory.known[spell.skill]=true
            names[#names+1]=spell.name
        end
    end
    local ok,stats=pcall(function()
        return " · ступень "..v.LuaHelper:GetGLevel().." · здоровье "..percent(v.Hp,v.MaxHp)
            .." · ци "..percent(v.LingV,v.MaxLing)
    end)
    s.memory=memory
    return 1," · "..iris():Name(v)..(ok and stats or "").." · "..
        (#names>0 and table.concat(names,", ") or "знакомых техник не обнаружено")
end
local function learn(n,p,s,def)
    local memory=s.memory
    local D=duel()
    for _,v in ipairs(D.Targets(n,p,def.range)) do
        if v.ID==memory.id and not D.Protected(v) then
            for i,spell in ipairs(main():CopyList()) do
                if memory.known[spell.skill] and p.study[i]<100 and knows(n,spell.manual)==false
                    and knows(v,spell.manual) then
                    p.study[i]=math.min(100,p.study[i]+30)
                    p.retry[i]=nil
                    s.memory=nil
                    flash(n,"learn")
                    return 1," · "..spell.name.." · "..math.floor(p.study[i]).."%"
                end
            end
            return nil,"В прочитанной памяти нет доступной новой техники."
        end
    end
    return nil,"Прочитанный противник должен оставаться рядом и участвовать в бою."
end

-- Refuse an execution if ACS cannot supply any of the required measurements.
function S:Victim(n,p,def,confirmed)
    local D=duel()
    local v=D.Targets(n,p,def.range)[1]
    if not v or not v.ID or D.Protected(v) or (confirmed and confirmed~=v.ID) then
        return nil,"Нужен тот же обычный противник в радиусе 5."
    end
    local ok,weak=pcall(function()
        local level=v.LuaHelper:GetGLevel()
        if not (level and v.Hp and v.MaxHp and v.LingV and v.MaxLing) then return nil end
        return v.IsEliteEnemy==false and level>=0 and n.LuaHelper:GetGLevel()>=level+3
            and v.Hp>0 and v.Hp*10<v.MaxHp and v.LingV>=0 and v.LingV*10<v.MaxLing
    end)
    if not ok or weak==nil then
        print("[NarutoUniverse] Human target stats "..tostring(weak))
        return nil,"Не удалось проверить здоровье, ци и ступень цели."
    end
    if not weak then
        return nil,"Цель должна быть слабее на 3 ступени. Здоровье и ци строго ниже 10%."
    end
    return v
end
local function extract(n,p,def,confirmed)
    if not confirmed then return nil,"Подтверди извлечение души." end
    local v,reason=S:Victim(n,p,def,confirmed)
    if not v then return nil,reason end
    local name=iris():Name(v)
    local ok,dead=pcall(function()
        v.LuaHelper:Kill()
        return v.IsAlive==false
    end)
    if not ok or not dead then
        print("[NarutoUniverse] Human Kill "..tostring(dead))
        return nil,"ACS не подтвердила гибель цели. Проверь журнал."
    end
    flash(n,"extract")
    return 1," · "..name
end

local function drain(v,s,def)
    local space=S.capacity-s.reserve
    local amount=math.floor(math.min(v.LingV*0.1,def.limit,math.ceil(space/0.75)))
    if amount<2 then return nil,"Недостаточно ци у цели или места в резерве." end
    local before=v.LingV
    local ok=pcall(function() v:AddLing(-amount) end)
    if not ok then return nil,"Вытягивание недоступно." end
    local gain=math.min(space,math.floor(math.min(amount,before-v.LingV)*0.75))
    if gain<=0 then return nil,"Противник устоял." end
    s.reserve=s.reserve+gain
    return 1," · в резерв +"..gain.." ци"
end
local function restore(n,s,def)
    local amount=math.min(s.reserve,def.limit,n.MaxLing-n.LingV)
    local before=n.LingV
    if amount>0 then n:AddLing(amount) end
    local gained=math.min(amount,n.LingV-before)
    if gained<=0 then return nil,"Нет места для возврата ци." end
    s.reserve=s.reserve-gained
    flash(n,"restoreQi")
    return 1," · возвращено "..math.floor(gained).." ци"
end
function S:Begin(n,p,s,id,def,confirmed)
    if id=="extract" then return extract(n,p,def,confirmed) end
    if id=="learn" then return learn(n,p,s,def) end
    if id=="restoreQi" then return restore(n,s,def) end
    if def.rate then
        if not main().events then return nil,"ACS не передаёт события попаданий." end
        s.guard={id=id,time=def.duration,budget=def.limit}
        flash(n,id)
        return 1," · "..def.duration.." с"
    end
    local D=duel()
    local v=D.Targets(n,p,def.range)[1]
    if not v then return nil,"Нет сражающихся врагов в радиусе "..def.range.."." end
    if id=="rend" then
        if not D:PathHit(v,D:PathPower(n)*def.hit,def.name) then return nil,"Удар не прошёл." end
        flash(v,id)
        local ok,result=pcall(function()
            if D.Hostile(v) and not D.Protected(v) then return v.LuaHelper:AddModifier("NR_SoulWound") end
        end)
        return 1,ok and result and " · надрыв на 8 с" or " · только урон"
    end
    if D.Protected(v) then return nil,"У этой цели есть защита." end
    local count,detail
    if id=="read" then count,detail=read(s,v,def)
    elseif id=="drainQi" then count,detail=drain(v,s,def) end
    if count then flash(v,id) end
    return count,detail
end
function S:Step(s,dt)
    for _,key in ipairs({"guard","memory"}) do
        local state=s[key]
        if state then
            state.time=state.time-dt
            if state.time<=0 then s[key]=nil end
        end
    end
end

-- ACS hit callbacks expose a skill ID on some builds. Only refund a measured
-- drop on a recognised event. Refresh the sample even on physical hits.
function S:Hit(n,p,enemy,i)
    local s=p.rinne and p.rinne.paths
    local guard=s and s.guard
    if not guard then return end
    local previous=p.pretaQi
    p.pretaQi=n.LingV
    if not previous or not i or not duel().Hostile(enemy) or not n.FightBody.IsFighting
        or not GameMain:GetMod("NR_Rinne"):Active(p) then return end
    local def=GameMain:GetMod("NR_Paths").skills[guard.id]
    local toReserve=guard.id=="absorb"
    local space=toReserve and (self.capacity-s.reserve) or ((n.MaxLing or n.LingV)-n.LingV)
    local amount=math.floor(math.min(300,guard.budget,space,(previous-n.LingV)*def.rate))
    if amount<=0 then
        if not guard.sampled then
            guard.sampled=true
            print("[NarutoUniverse] Preta "..main():CopyList()[i].skill..
                " · ци до "..previous.." · при попадании "..n.LingV)
        end
        return
    end
    if toReserve then s.reserve=s.reserve+amount
    else
        local before=n.LingV
        n:AddLing(amount)
        p.pretaQi=n.LingV
        amount=math.max(0,math.min(amount,n.LingV-before))
    end
    guard.budget=guard.budget-amount
    if guard.budget<=0 or (toReserve and s.reserve>=self.capacity) then s.guard=nil end
    flash(n,guard.id)
    iris():Say(n,(toReserve and "В резерв +" or "Барьер вернул ")..math.floor(amount).." ци")
end
