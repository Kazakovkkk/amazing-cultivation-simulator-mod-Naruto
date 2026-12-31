-- Rinnegan progression belongs to the individual, never to the family record.
local R=GameMain:NewMod("NR_Rinne")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function elements() return GameMain:GetMod("NR_Elements") end
local function say(n,msg) iris():Say(n,msg) end
local function day() return DAY_SECOND or 600 end
local function atRest(n,p) return not p.active and not n.FightBody.IsFighting end

R.routes={"line","graft","peace"}
R.labels={line="Два наследия",graft="Пересадка Сенджу",peace="Мирный путь"}
R.days={line=100,graft=200,peace=250}
R.levels={
    {name="Пробуждение",xp=0,qi=12,copy=15,spell=10,shield=8,vision=25},
    {name="Стабилизация",xp=150,qi=15,copy=25,spell=15,shield=12,vision=35},
    {name="Познание",xp=400,qi=18,copy=35,spell=20,shield=16,vision=45},
    {name="Шесть путей",xp=800,qi=22,copy=45,spell=25,shield=20,vision=55},
    {name="Внешний путь",xp=1400,qi=25,copy=60,spell=30,shield=25,vision=65}
}
function R:State(p)
    if not p.rinne then
        p.rinne={stage=0,xp=0,load=0,lock=0,days={},recovery=0,tries=0}
    end
    return p.rinne
end
-- Only fill gaps in the saved copy. Do not assign powers, run combat or
-- create path records for carriers who have never opened the battle menu.
function R:Restore(r)
    r.days=r.days or {}
    for _,k in ipairs({"stage","xp","load","lock","recovery","tries"}) do r[k]=r[k] or 0 end
    if r.tensei then
        local t=r.tensei
        t.left=math.max(0,t.left or 0)
        t.weak=math.min(t.left,math.max(0,t.weak or 0))
    end
    if r.personal then
        for _,entry in ipairs({r.personal.first,r.personal.second}) do
            entry.xp,entry.cd=entry.xp or 0,entry.cd or 0
        end
    end
    if not r.paths then return end
    local P=GameMain:GetMod("NR_Paths")
    local s=P:State(r)
    if s.outer then s.outer.slots=s.outer.slots or {} end
    local b=s.spirit
    if b and (not P.skills[b.id] or not P.skills[b.id].upkeep or not b.time or b.time<=0
        or not b.delay or not b.power or not b.x or not b.y or not b.z) then
        s.spirit=nil
    end
end
function R:Native(n,p)
    local a=p and p.iris
    return a and a.eternal and not a.borrowed and p.path
        and iris():Sees(a.left) and iris():Sees(a.right)
        and a.left.owner==n.ID and a.right.owner==n.ID
        and n.LuaHelper:CheckFeature("NR_Eye_Mangekyo")
        and n.LuaHelper:CheckFeature("NR_Blood_Uchiha")
end
function R:Owner(n,p)
    local r=p and p.rinne
    local a=p and p.iris
    if r and r.implant then
        return r.stage>0 and a and a.ring and a.borrowed and not a[a.ring] and r.personal and r.personal.owner==r.implant
    end
    if r and r.donated then
        local eye=a and a[r.donated=="left" and "right" or "left"]
        return a and a.eternal and not a.borrowed and iris():Sees(eye) and eye.owner==n.ID
            and n.LuaHelper:CheckFeature("NR_Eye_Mangekyo") and n.LuaHelper:CheckFeature("NR_Blood_Uchiha")
    end
    return self:Native(n,p)
end
function R:Factor(r) return r and r.implant and 3 or 1 end
function R:StrainCost(r,value,stage) return value*(1-0.06*((stage or r.stage)-1))*(r.implant and 2 or 1) end
function R:Gate(n,p,path)
    if not self.days[path] then return "Выбери путь." end
    if not self:Native(n,p) then return "Нужен собственный Вечный Мангекё." end
    local r=p.rinne
    if r and r.stage>0 then return "Риннеган уже пробуждён." end
    if r and r.recovery>0 then return "Восстановление · "..math.ceil(r.recovery/day()).." дн." end
    if path=="graft" then
        if not r or not r.graft then return "Нужна операция у врача." end
        return
    end
    if path=="line" then
        if not n.LuaHelper:CheckFeature("NR_Blood_Senju") then return "Нужна кровь Сенджу." end
        if n.LuaHelper:GetGLevel()<10 then return "Нужен Изначальный дух · ступень 10." end
    end
    if iris():Form(p.iris)<5 then return "Нужна совершенная форма Сусаноо." end
    local E,s=elements(),p.elements
    local required=path=="peace" and 100 or 70
    if not s then return "Открой пять стихий через Ctrl + E." end
    for _,k in ipairs(E.order) do
        if (s.xp[k] or 0)<required then return E.natures[k].name.." · нужно "..required.."%" end
    end
    if path=="peace" then
        for i,k in ipairs(E.order) do
            for j=i+1,#E.order do
                local id=E:Pair(k,E.order[j])
                if not s.known[id] then return "Создай технику «"..E.skills[id].name.."»." end
            end
        end
    end
end
function R:Ready(r,path)
    return path and self.days[path] and (r.days[path] or 0)+1e-8>=self.days[path]
end
function R:Progress(r,path)
    return string.format("%.1f / %d дн.",math.floor(((r.days[path] or 0)+1e-8)*10)/10,self.days[path])
end
function R:Start(n,p,path)
    local why=self:Gate(n,p,path)
    if why then return nil,why end
    if not atRest(n,p) then return nil,"Выйди из боя и закрой глаза через Shift + O." end
    local r=self:State(p)
    if r.trial then return nil,"Испытание уже идёт." end
    r.route=path
    r.practice=not self:Ready(r,path)
    return true,self.labels[path].." · "..self:Progress(r,path)..(r.practice and " · практика начата." or " · доступно испытание.")
end
function R:Challenge(n,p,path)
    local r=p.rinne
    if not r or r.trial or r.route~=path or not self:Ready(r,path) then return nil,"Проверь выбранный путь и срок." end
    local why=self:Gate(n,p,path)
    if why then return nil,why end
    if not atRest(n,p) then return nil,"Испытание требует покоя и закрытых глаз." end
    if n.LingV<600 then return nil,"Для испытания нужно 600 ци." end
    r.practice,r.trial=false,0
    return true,"Небесное испытание началось. Сохраняй покой 60 секунд."
end
function R:Interrupt(n,p)
    local r=p.rinne
    if r and r.trial then
        r.trial=nil
        say(n,"Испытание прервано. Дни пути сохранены. Повтори через Ctrl + M.")
    end
end
local function trialStep(n,p,r,dt)
    local path=r.route
    if not atRest(n,p) or R:Gate(n,p,path) or not R:Ready(r,path) then return R:Interrupt(n,p) end
    -- Three waves. A long step cannot skip a payment or spend beyond the trial.
    while dt>0 do
        local wave=math.floor(r.trial/20)+1
        local t=math.min(dt,20*wave-r.trial)
        local price=t*wave*5
        if n.LingV<price then return R:Interrupt(n,p) end
        n:AddLing(-price)
        r.trial,dt=r.trial+t,dt-t
        if r.trial==20*wave then
            GameMain:GetMod("NR_Art"):Flash(n,"rinne",1)
            if wave<3 then say(n,"Испытание · волна "..wave.." пройдена.") end
        end
        if r.trial>=60 then
            r.trial,r.stage,r.selected=nil,1,true
            r.practice=false
            GameMain:GetMod("NR_Personal"):Ensure(n,p)
            iris():History(p.iris,"Риннеган · "..R.labels[path])
            iris():Refresh(n,p)
            say(n,"Первый Риннеган пробуждён. Shift + O · открыть глаза. Ctrl + O · сменить режим.")
            return
        end
    end
end
function R:Mode(p)
    local r=p and p.rinne
    return r and r.stage>0 and r.selected and r.lock<=0
end
function R:Active(p) return p.active and self:Mode(p) end
function R:Cost(r,stage,load)
    return self:Factor(r)*self.levels[stage or r.stage].qi*((load or r.load)>=40 and 115 or 100)/100
end
-- Forecast the next paid second without changing the carrier, skills or slots.
-- A summon awards mastery and adds strain before the first upkeep payment.
function R:Budget(r,summon,count)
    local outer=GameMain:GetMod("NR_Outer")
    local s=r.paths
    local level,load=r.stage,r.load
    if summon then
        load=load+self:StrainCost(r,summon.load)
        if math.abs(load-40)<1e-8 then load=40 end
        while self.levels[level+1] and r.xp+summon.xp+1e-8>=self.levels[level+1].xp do level=level+1 end
    end
    count=count or (s and s.outer and outer:Count(s.outer)) or 0
    local spirit=summon or (s and s.spirit and GameMain:GetMod("NR_Paths").skills[s.spirit.id])
    local eye=self:Cost(r,level,load)
    local bodies=outer.cost[count]*self:Factor(r)
    local animal=spirit and spirit.upkeep*self:Factor(r) or 0
    local limit=load+self:StrainCost(r,0.30,level)>=100-1e-8
    return eye+bodies+animal,eye,bodies,animal,limit
end
function R:Switch(n,p)
    local r=p.rinne
    if not r or r.stage<1 or not self:Owner(n,p) then return nil,"Сначала пробуди Риннеган через Ctrl + M." end
    if r.lock>0 then return nil,"Риннеган закрыт ещё "..math.ceil(r.lock).." с." end
    if r.implant and not (r.tomoe or (r.other and iris():Sees(p.iris[r.other]))) then
        r.selected=true
        return nil,"Риннеган · Shift + O управляет повязкой. Второго режима нет."
    end
    if p.active and not r.selected and n.LingV<self:Cost(r) then return nil,"Недостаточно ци для Риннегана." end
    r.selected=not r.selected
    if p.active then
        main():SetGaze(n,p,true)
        if p.active then GameMain:GetMod("NR_Art"):Flash(n,r.selected and "rinne" or "awake",1) end
    end
    return true,(r.selected and "Риннеган" or r.partner or "Вечный Мангекё")..(p.active and " · активен." or " · глаза закрыты.")
end
function R:Sync(n,p)
    local r=p.rinne
    if not r then return end
    local E=iris()
    local active=self:Active(p)
    E:Feature(n,"NR_Rinnegan",r.stage>0)
    for i=1,#self.levels do E:Feature(n,"NR_Rinne_"..i,active and r.stage==i) end
    E:Feature(n,"NR_RinneStrain",active and r.load>=80)
    E:Feature(n,"NR_RinneReject",r.recovery>0 and r.outcome=="reject")
    E:Feature(n,"NR_RinneWound",r.recovery>0 and r.outcome=="wound")
    if r.personal and not active then GameMain:GetMod("NR_Personal"):Stop(p) end
    if r.paths then GameMain:GetMod("NR_Paths"):Sync(n,p) end
end
local function mastery(n,p,r,gain)
    r.xp=math.min(R.levels[#R.levels].xp,r.xp+gain)
    while R.levels[r.stage+1] and r.xp+1e-8>=R.levels[r.stage+1].xp do
        r.stage=r.stage+1
        r.xp=math.max(r.xp,R.levels[r.stage].xp)
        local name="Риннеган · "..R.levels[r.stage].name
        iris():History(p.iris,name)
        iris():Say(n,name)
        if p.active then main():SetGaze(n,p,true) end
        GameMain:GetMod("NR_Art"):Flash(n,"rinne",1)
        if r.stage==#R.levels then r.meditate=false end
    end
end
function R:Strain(n,p,gain,load)
    if not self:Active(p) then return end
    local r=p.rinne
    local old=r.load
    r.load=math.min(100,r.load+self:StrainCost(r,load))
    local nearest=math.floor(r.load+0.5)
    if math.abs(nearest-r.load)<1e-8 then r.load=nearest end
    mastery(n,p,r,gain)
    if r.load>=100-1e-8 then
        r.load,r.lock,r.selected=100,day(),false
        main():SetGaze(n,p,false)
        pcall(function() GameMain:GetMod("NR_Art"):Flash(n,"collapse",1) end)
        say(n,r.implant and "Перегрузка. Повязка наложена на сутки." or "Перегрузка. Риннеган закрыт на сутки. Вечный Мангекё доступен.")
    elseif old<80 and r.load>=80 then
        self:Sync(n,p)
        pcall(function() GameMain:GetMod("NR_Art"):Flash(n,"strain",1) end)
        say(n,"Перенапряжение · сила заклинаний и состояние разума снижены.")
    elseif old<60 and r.load>=60 then say(n,"Нагрузка · восстановление ци замедлено.")
    elseif old<40 and r.load>=40 then say(n,"Нагрузка · поддержание дороже на 15%.") end
end
-- Called instead of the usual Mangekyo upkeep. Integrate in game seconds
-- so the cost and stage thresholds are identical at different game speeds.
function R:Upkeep(n,p,dt)
    local r=p.rinne
    local battle=n.FightBody.IsFighting
    for i=1,dt do
        local price=self:Cost(r)
        if n.LingV<price then
            main():SetGaze(n,p,false)
            if r.implant then return GameMain:GetMod("NR_Ring"):Exhaust(n,p) end
            return say(n,"Недостаточно ци. Риннеган отключён.")
        end
        main():Spend(n,price)
        self:Strain(n,p,battle and 1 or 0.2,battle and 0.30 or 0.08)
        if not self:Active(p) then return end
        if r.paths and r.paths.outer then
            GameMain:GetMod("NR_Outer"):Tick(n,p,r.paths)
        end
        if r.paths and r.paths.spirit then
            GameMain:GetMod("NR_Animals"):Tick(n,p,r.paths)
        end
    end
end
function R:Tick(n,p,dt)
    local r=p.rinne
    if r.recovery>0 then
        local t=math.min(dt,r.recovery)
        r.recovery=r.recovery-t
        dt=dt-t
        if r.recovery>0 then return end
        self:Sync(n,p)
        say(n,r.graft and "Приживление завершено. Началась адаптация." or "Восстановление завершено.")
    end
    if r.stage==0 then
        if r.trial then return trialStep(n,p,r,dt) end
        local path=r.route
        if r.practice and atRest(n,p) and not self:Gate(n,p,path) then
            r.days[path]=math.min(self.days[path],(r.days[path] or 0)+dt/day())
            if self:Ready(r,path) then
                r.days[path]=self.days[path]
                r.practice=false
                say(n,"Путь завершён. Открой Ctrl + M и пройди испытание.")
            end
        end
        return
    end
    if r.lock>0 then
        r.lock=math.max(0,r.lock-dt)
        if r.lock==0 and r.implant then r.selected=true say(n,"Риннеган восстановлен. Shift + O · снять повязку.")
        elseif r.lock==0 then say(n,"Риннеган восстановлен. Ctrl + O · сменить режим.") end
    end
    if self:Active(p) and r.load>=60 and p.lastQi and n.LingV>p.lastQi then
        -- Only net gains observed between ticks count. Never reduce stored qi.
        n:AddLing(-(n.LingV-p.lastQi)*0.3)
    end
    if atRest(n,p) then
        r.load=math.max(0,r.load-dt*(r.meditate and 2 or 1)/6)
        if r.meditate and r.stage<#self.levels then mastery(n,p,r,dt*5/day()) end
        if r.stage==#self.levels and r.load==0 then r.meditate=false end
    end
end
