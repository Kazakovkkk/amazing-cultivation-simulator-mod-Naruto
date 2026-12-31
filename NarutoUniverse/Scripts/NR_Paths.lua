-- Persist only cooldowns, mastery, countdowns and plain coordinates.
local P=GameMain:NewMod("NR_Paths")
local function duel() return GameMain:GetMod("NR_Duel") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function art() return GameMain:GetMod("NR_Art") end
local function gravity() return GameMain:GetMod("NR_Gravity") end
local function souls() return GameMain:GetMod("NR_Souls") end
local function animals() return GameMain:GetMod("NR_Animals") end
P.order={"push","pull","orb","great","arms","salvo","cannon","body",
    "read","learn","rend","extract","absorb","drainQi","restoreQi","barrier",
    "hound","falcon","crab","rhino"}
P.names={deva="Дэва",asura="Асура",human="Человек",preta="Прета",animal="Путь Животных"}
function P:Hotkey(i,display)
    if i>16 then return (display and "Ctrl + F" or "LeftControl+F")..(i-8) end
    local mod=i<=8 and "Ctrl" or "Shift"
    local key="F"..((i-1)%8+1)
    if display then return mod.." + "..key end
    return (i<=8 and "LeftControl+" or "LeftShift+")..key
end
-- hit is per pulse. level is the Rinnegan stage, need is mastery in this path.
P.skills={
    push={path="deva",name="Шинра Тенсей",level=1,need=0,qi=240,cd=22,load=10,xp=6,
        range=14,limit=4,hit=1.15,shift=4,text="Оттолкнуть до 4 врагов на 4 клетки"},
    pull={path="deva",name="Баншо Тенин",level=1,need=0,qi=180,cd=18,load=8,xp=6,
        range=28,limit=1,hit=0.9,shift=6,text="Притянуть противника на 6 клеток"},
    orb={path="deva",name="Чибаку Тенсей",level=2,need=25,qi=460,cd=78,load=24,xp=10,
        range=26,limit=4,hit=0.32,radius=8,pulses=7,text="Сфера · 7 ударов по области за 7 с"},
    great={path="deva",name="Великий Шинра Тенсей",level=4,need=65,qi=950,cd=180,load=45,xp=14,
        range=32,limit=8,hit=2.8,shift=8,text="Большая волна · 8 врагов, 8 клеток"},
    arms={path="asura",name="Механические руки",level=2,need=0,qi=200,cd=36,load=10,xp=6,
        range=10,limit=1,hit=0.48,pulses=5,text="Ближний удар каждые 3 с · 5 раз"},
    salvo={path="asura",name="Ракетный залп",level=2,need=0,qi=260,cd=32,load=12,xp=7,
        range=26,limit=3,hit=0.48,pulses=3,text="Три залпа · до 3 целей в каждом"},
    cannon={path="asura",name="Энергетическая пушка",level=3,need=30,qi=400,cd=60,load=20,xp=10,
        range=36,limit=3,hit=2.45,text="Луч по линии · до 3 противников"},
    body={path="asura",name="Механическое тело",level=2,need=15,qi=320,cd=72,load=16,xp=8,
        duration=15,text="Щит +25%, скорость +10% на 15 с"},
    read={path="human",name="Чтение памяти",level=3,need=0,qi=140,cd=22,load=7,xp=6,
        range=16,duration=25,text="Раскрыть знания цели на 25 с"},
    learn={path="human",name="Перенять знания",level=3,need=12,qi=250,cd=55,load=14,xp=9,
        range=16,text="Изучить до 30% прочитанной техники"},
    rend={path="human",name="Надрыв души",level=3,need=0,qi=280,cd=30,load=13,xp=7,
        range=14,hit=1.35,text="Удар · сила заклинаний −15% на 8 с"},
    extract={path="human",name="Извлечение души",level=4,need=50,qi=720,cd=150,load=32,xp=12,
        range=5,text="Добить · разрыв 3 ступени, здоровье и ци <10%"},
    absorb={path="preta",name="Поглощение чар",level=3,need=0,qi=100,cd=36,load=8,xp=6,
        duration=15,rate=0.25,limit=600,text="15 с · в резерв до 25% потерь ци от чар"},
    drainQi={path="preta",name="Вытягивание ци",level=3,need=0,qi=120,cd=34,load=10,xp=7,
        range=12,limit=600,text="До 10% ци цели · 75% уходит в резерв"},
    restoreQi={path="preta",name="Возврат ци",level=3,need=6,qi=0,cd=28,load=8,xp=5,
        limit=600,text="Вернуть до 600 ци из своего резерва"},
    barrier={path="preta",name="Барьер поглощения",level=4,need=35,qi=260,cd=90,load=20,xp=10,
        duration=20,rate=0.35,limit=1200,text="20 с · сразу вернуть до 35% потерь от чар"},
    hound={path="animal",name="Гончая",level=4,need=0,qi=180,cd=32,load=9,xp=6,
        duration=18,upkeep=6,interval=3,range=24,speed=6,hit=0.28,tint="F4B479",text="Замедляет цель на 30% на 3 с"},
    falcon={path="animal",name="Сокол",level=4,need=12,qi=260,cd=44,load=13,xp=7,
        duration=16,upkeep=9,interval=4,range=30,speed=10,hit=0.26,tint="85DBFF",text="Бьёт до 3 врагов в радиусе 5"},
    crab={path="animal",name="Краб",level=4,need=0,qi=220,cd=40,load=11,xp=6,
        duration=20,upkeep=8,interval=4,range=10,speed=4,hit=0.18,tint="6DE1BF",text="Усиливает щит хозяина на 20%"},
    rhino={path="animal",name="Носорог",level=4,need=30,qi=380,cd=60,load=18,xp=9,
        duration=15,upkeep=12,interval=5,range=24,speed=8,hit=0.65,tint="C4A4FF",text="Отбрасывает цель до 3 клеток"}
}
function P:State(r)
    if not r.paths then r.paths={cd={},deva=0,asura=0} end
    local s=r.paths
    s.cd,s.deva,s.asura=s.cd or {},s.deva or 0,s.asura or 0
    s.factor=GameMain:GetMod("NR_Rinne"):Factor(r)
    s.human,s.preta,s.reserve=s.human or 0,s.preta or 0,s.reserve or 0
    s.animal,s.naraka=s.animal or 0,s.naraka or 0
    return s
end
function P:Cost(s,def)
    return math.ceil(def.qi*(1-s[def.path]/1000)-0.000001)*(s.factor or 1)
end
function P:StrainCost(r,def)
    return GameMain:GetMod("NR_Rinne"):StrainCost(r,def.load)
end
function P:Blocked(n,p,id)
    local r,def=p.rinne,self.skills[id]
    if not def or not r or r.stage<1 then return "Нужен Риннеган" end
    local s=self:State(r)
    if r.stage<def.level then return "Стадия "..def.level end
    if s[def.path]<def.need then return "Освоить "..def.need.."%" end
    if def.path=="animal" and s.spirit then return "Уже призван дух" end
    local remaining=math.max(s.cd[id] or 0,s.cd[def.path] or 0)
    if remaining>0 then return "Откат "..math.ceil(remaining).." с" end
    if r.lock>0 then return "Перегрузка" end
    if not rinne():Mode(p) then return "Ctrl + O" end
    if not p.active then return "Shift + O" end
    if n.LingV<self:Cost(s,def) then return "Мало ци" end
    if not n.FightBody.IsFighting then return "Только в бою" end
    if def.duration and r.load+self:StrainCost(r,def)>=100-1e-8 then return "Перегрузка" end
    if def.upkeep then
        local upkeep,_,_,_,limit=rinne():Budget(r,def)
        if limit then return "Перегрузка через 1 с" end
        local need=self:Cost(s,def)+upkeep
        if n.LingV+1e-8<need then return "На старт "..math.ceil(need).." ци" end
    end
    if id=="learn" and not s.memory then return "Нужна память" end
    if id=="restoreQi" and s.reserve<=0 then return "Нет резерва" end
    if id=="restoreQi" and n.LingV>=(n.MaxLing or n.LingV) then return "Ци полна" end
    if (id=="absorb" or id=="drainQi") and s.reserve>=souls().capacity then return "Резерв полон" end
    if def.rate and s.guard then return "Есть защита" end
end
local function point(pos) return {x=pos.x,y=pos.y,z=pos.z} end
local function flash(n,id,start,finish)
    local A=art()
    pcall(A.Flash,A,n,id,1,start,finish)
end
local function control(v,key)
    if not duel().Hostile(v) or duel().Protected(v) then return false end
    local ok,result=pcall(function() return v.LuaHelper:AddModifier(key) end)
    return ok and result~=nil and result~=false
end
local function field(n,zone,def)
    local D=duel()
    local count=0
    local targets=D.Targets({ViewPos=zone.center},{},def.radius)
    for _,v in ipairs(targets) do
        if D:PathHit(v,zone.power,def.name) then
            count=count+1
            if D.Hostile(v) and not D.Protected(v) then
                gravity():Move(v,zone.key,1,true,1)
                control(v,"NR_GravityWell")
            end
            if count>=def.limit then break end
        end
    end
    flash(n,"orb",zone.center)
    return count
end
local function wave(n,id,def,targets,power)
    local D=duel()
    local count,moved,slowed=0,0,0
    local pull=id=="pull"
    local origin=point(n.ViewPos)
    for _,v in ipairs(targets) do
        if (not pull or not D.Protected(v)) and D:PathHit(v,power,def.name) then
            count=count+1
            if D.Hostile(v) and not D.Protected(v) then
                if gravity():Move(v,n.Key,def.shift,pull,2) then
                    moved=moved+1
                elseif control(v,"NR_GravityDrag") then slowed=slowed+1 end
            end
            if count>=def.limit then break end
        end
    end
    if count==0 then return nil,pull and "Нет доступной для притяжения цели." or "Удар не прошёл." end
    flash(n,id,origin)
    local detail=moved>0 and (" · перемещено "..moved) or ""
    if slowed>0 then detail=detail.." · замедление "..slowed end
    return count,detail
end
local function cannon(n,def,targets,power)
    local D,a=duel(),point(n.ViewPos)
    local b=point(targets[1].ViewPos)
    local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
    local length=math.sqrt(dx*dx+dy*dy+dz*dz)
    if length<0.001 then return nil,"Слишком близко для выстрела." end
    dx,dy,dz=dx/length,dy/length,dz/length
    local count=0
    for _,v in ipairs(targets) do
        local pos=v.ViewPos
        local x,y,z=pos.x-a.x,pos.y-a.y,pos.z-a.z
        local dot=x*dx+y*dy+z*dz
        local offset2=x*x+y*y+z*z-dot*dot
        if dot>0 and offset2<=1.5^2 and D:PathHit(v,power*(count==0 and 1 or 0.5),def.name) then
            count=count+1
            if count>=def.limit then break end
        end
    end
    if count>0 then
        flash(n,"cannon",a,{x=a.x+dx*def.range,y=a.y+dy*def.range,z=a.z+dz*def.range})
    end
    return count
end
local function burst(n,p,id,def,power,targets)
    local D,count=duel(),0
    for _,v in ipairs(targets or D.Targets(n,p,def.range)) do
        local pos=point(v.ViewPos)
        if D:PathHit(v,power,def.name) then
            count=count+1
            if id=="salvo" then flash(n,id,point(n.ViewPos),pos) else flash(n,id) end
            if count>=def.limit then break end
        end
    end
    return count
end
local function begin(n,p,s,id,def,confirmed)
    if def.path=="animal" then return animals():Begin(n,p,s,id,def) end
    if def.path=="human" or def.path=="preta" then
        return souls():Begin(n,p,s,id,def,confirmed)
    end
    if id=="body" then
        iris():Feature(n,"NR_MechBody",true)
        if not n.LuaHelper:CheckFeature("NR_MechBody") then return nil,"Усиление недоступно." end
        s.body=def.duration
        flash(n,id)
        return 1
    end
    local targets=duel().Targets(n,p,def.range)
    if not targets[1] then return nil,"Нет сражающихся врагов в радиусе "..def.range.."." end
    local power=duel():PathPower(n)*def.hit
    if def.shift then return wave(n,id,def,targets,power) end
    if id=="cannon" then return cannon(n,def,targets,power) end
    local state={left=def.pulses-1,power=power,delay=id=="arms" and 3 or 1}
    local count
    if id=="orb" then
        state.center=point(targets[1].ViewPos)
        state.key=targets[1].Key
        count=field(n,state,def)
    else
        count=burst(n,p,id,def,power,targets)
    end
    if count>0 then s[id]=state end
    return count
end
function P:Cast(n,p,id,confirmed)
    local R=rinne()
    if not R:Owner(n,p) or not GameMain:GetMod("NR_Elements"):Eligible(n) then return end
    local why=self:Blocked(n,p,id)
    if why then return iris():Say(n,why) end
    local r,def=p.rinne,self.skills[id]
    local s=self:State(r)
    local price=self:Cost(s,def)
    if id=="extract" and not confirmed then
        local v,reason=souls():Victim(n,p,def)
        if not v then return iris():Say(n,reason) end
        return GameMain:GetMod("NR_PathBook"):Confirm(n,p,v,price)
    end
    local count,detail=begin(n,p,s,id,def,confirmed)
    if not count or count<1 then return iris():Say(n,detail or "Приём не подействовал. Ци не списана.") end
    if price>0 then GameMain:GetMod("NarutoUniverse"):Spend(n,price) end
    s.cd[id]=def.cd
    s.cd[def.path]=id=="great" and 20 or def.path=="deva" and 5 or def.path=="human" and 4 or 3
    s[def.path]=math.min(100,s[def.path]+def.xp)
    local fee=price>0 and (" · −"..price.." ци") or ""
    local result=def.path=="animal" and (" · "..def.duration.." с") or (" · целей "..count)
    iris():Say(n,def.name..result..fee..(detail or ""))
    R:Strain(n,p,def.xp,def.load)
    return true
end
function P:Stop(n,s)
    animals():Dismiss(n,s)
    s.arms,s.body,s.orb,s.salvo=nil,nil,nil,nil
    s.guard,s.memory=nil,nil
    if n then iris():Feature(n,"NR_MechBody",false) end
end
function P:Sync(n,p)
    local s=p.rinne and p.rinne.paths
    if not s then return end
    if s.outer then
        local O=GameMain:GetMod("NR_Outer")
        if not rinne():Active(p) or p.rinne.stage<5 then O:Stop(n,s.outer)
        else O:Sync(n,s.outer) end
    end
    if not rinne():Active(p) or not n.FightBody.IsFighting then return self:Stop(n,s) end
    iris():Feature(n,"NR_CrabShell",s.spirit and s.spirit.id=="crab" or false)
    iris():Feature(n,"NR_MechBody",(s.body or 0)>0)
end
function P:Tick(n,p,dt)
    local s=p.rinne.paths
    if not s then return end
    for id,t in pairs(s.cd) do s.cd[id]=math.max(0,t-dt) end
    if not (s.spirit or s.body or s.orb or s.salvo or s.arms or s.guard or s.memory) then return end
    if not rinne():Active(p) or not n.FightBody.IsFighting then return self:Stop(n,s) end
    if s.guard or s.memory then souls():Tick(s,dt) end
    if s.body then
        local span=math.min(s.body,dt)
        local recovered=math.min(5*span,math.max(0,(n.MaxLing or n.LingV)-n.LingV))
        if recovered>0 then n:AddLing(recovered) end
        s.body=s.body-span
        if s.body<=0 then
            s.body=nil
            iris():Feature(n,"NR_MechBody",false)
        elseif math.floor((s.body+span)/3)~=math.floor(s.body/3) then flash(n,"body") end
    end
    for _,id in ipairs({"orb","salvo","arms"}) do
        local action=s[id]
        if action then
            action.delay=action.delay-dt
            while action.delay<=0 and action.left>0 do
                action.left=action.left-1
                action.delay=action.delay+(id=="arms" and 3 or 1)
                if id=="orb" then field(n,action,self.skills[id])
                else burst(n,p,id,self.skills[id],action.power) end
            end
            if action.left==0 then s[id]=nil end
        end
    end
end
