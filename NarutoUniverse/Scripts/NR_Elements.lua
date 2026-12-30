-- Five natures are an additional progression track. The native law and
-- bloodlines are inputs to affinity, never replaced by elemental practice.
local E=GameMain:NewMod("NR_Elements")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function family() return GameMain:GetMod("NR_Family") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function say(n,s) iris():Say(n,s) end
E.order={"fire","wind","bolt","earth","water"}
E.synthesisCost=300
E.basicAt,E.mixAt=20,70
-- Counter cycle is in display order. Jin and Mu are native damage channels.
E.natures={
    fire={name="Огонь",color="FF7960",channel="Huo",beats="wind",law=4},
    wind={name="Ветер",color="6BDAC1",channel="Mu",beats="bolt",law=2},
    bolt={name="Молния",color="BEA3FF",channel="Jin",beats="earth",law=1},
    earth={name="Земля",color="EABA70",channel="Tu",beats="water",law=5},
    water={name="Вода",color="71BEFF",channel="Shui",beats="fire",law=3}
}
-- Damage is expressed as a fraction of NR_Duel's capped power.
E.skills={
    fire={name="Огненная стрела",fx="fire",channel="Huo",qi=80,cd=24,range=28,hit=0.85,dot=0.11,
        text="Удар и горение ци на 6 с"},
    wind={name="Режущий вихрь",fx="wind",channel="Mu",qi=90,cd=26,range=22,hit=0.65,limit=3,
        text="До трёх целей в радиусе 22"},
    bolt={name="Белый разряд",fx="bolt",channel="Jin",qi=95,cd=27,range=25,hit=1.2,debuff="NR_Arc",
        text="Удар и ослабление щита на 6 с"},
    earth={name="Каменная стена",fx="earth",channel="Tu",qi=85,cd=32,selfBuff="NR_EarthWall",
        text="Свой щит +24%, скорость −8% на 12 с"},
    water={name="Прилив",fx="water",channel="Shui",qi=80,cd=24,range=26,hit=1.05,debuff="NR_Tide",
        text="Удар и замедление на 6 с"},
    fire_wind={name="Испепеление",fx="scorch",channel="Huo",qi=210,cd=62,range=26,hit=0.6,dot=0.15,limit=3,
        text="Огненный вихрь и горение ци у трёх целей"},
    fire_bolt={name="Плазма",fx="plasma",channel="Jin",qi=225,cd=66,range=26,hit=2.1,debuff="NR_Plasma",
        text="Мощный разряд и ослабление щита на 9 с"},
    fire_earth={name="Лава",fx="lava",channel="Huo",qi=240,cd=72,range=20,hit=0.9,dot=0.10,limit=3,debuff="NR_Lava",
        text="Горение и замедление до трёх врагов"},
    fire_water={name="Пар",fx="steam",channel="Shui",qi=195,cd=60,range=18,hit=1.1,limit=3,debuff="NR_Steam",
        text="Ослабить заклинания до трёх врагов на 8 с"},
    wind_bolt={name="Тайфун",fx="typhoon",channel="Mu",qi=220,cd=68,range=24,hit=1.15,limit=3,debuff="NR_Typhoon",
        text="До трёх ударов и запрет артефактов на 4 с"},
    wind_earth={name="Магнетизм",fx="magnet",channel="Jin",qi=210,cd=65,range=27,hit=1.5,debuff="NR_Magnet",
        text="Ослабить щит и запечатать артефакты на 7 с"},
    wind_water={name="Лёд",fx="ice",channel="Shui",qi=215,cd=64,range=23,hit=1,limit=3,debuff="NR_Ice",
        text="Удар и замедление до трёх врагов на 65%"},
    bolt_earth={name="Взрыв",fx="burst",channel="Tu",qi=235,cd=70,range=18,hit=1.7,limit=3,
        text="Ударная волна по трём ближайшим врагам"},
    bolt_water={name="Шторм",fx="storm",channel="Jin",qi=230,cd=72,range=28,hit=1.25,limit=3,drain=true,
        text="До трёх разрядов с дополнительной потерей ци"},
    earth_water={name="Древесный стиль",fx="timber",channel="Mu",qi=245,cd=75,range=22,hit=1.4,limit=2,selfBuff="NR_Timber",
        text="Удар по двум врагам и свой щит на 12 с"}
}
function E:Pair(a,b)
    if not self.natures[a] or not self.natures[b] or a==b then return end
    return self.skills[a.."_"..b] and a.."_"..b or b.."_"..a
end
function E:Law(n)
    local ok,v=pcall(function() return n.LuaHelper:GetGElementKind() end)
    if not ok or not v then return end
    for _,k in ipairs(self.order) do
        local def=self.natures[k]
        if tonumber(v)==def.law or tostring(v)==def.channel then return k end
    end
end
function E:Match(k,enemy)
    if not enemy then return 1 end
    if self.natures[k].beats==enemy then return 1.2 end
    if self.natures[enemy].beats==k then return 0.85 end
    return 1
end
function E:Multiplier(state,slot,enemy)
    if slot=="mix" then
        return (self:Match(state.first,enemy)+self:Match(state.second,enemy))/2
    end
    return self:Match(state[slot],enemy)
end
local function stat(fn)
    local ok,v=pcall(fn)
    return math.min(10,math.max(0,ok and tonumber(v) or 5))
end
local function blood(n,key)
    local ok,v=pcall(function() return n.LuaHelper:CheckFeature("NR_Blood_"..key) end)
    return ok and v and 1 or 0
end
function E:Affinity(n)
    local h=n.LuaHelper
    local stats={
        fire=stat(function() return h:GetCharisma() end)+8*blood(n,"Uchiha"),
        wind=stat(function() return h:GetPerception() end)+8*blood(n,"Hyuga"),
        bolt=stat(function() return h:GetIntelligence() end),
        earth=stat(function() return h:GetPhysique() end)+8*blood(n,"Senju"),
        water=stat(function() return h:GetLuck() end)+8*blood(n,"Uzumaki")+4*blood(n,"Senju")
    }
    local law=self:Law(n)
    local person=family():Person(n.ID)
    local inherited=person and person.natures or {}
    local roll=iris():Rand(n.ID*6271+15413)
    local rate,best,second={}
    for _,k in ipairs(self.order) do
        local value=77+roll(26)+stats[k]+(k==law and 18 or 0)+(inherited[k] and 10 or 0)
        rate[k]=math.min(135,math.max(80,math.floor(value+0.5)))
        if not best or rate[k]>rate[best] then
            best,second=k,best
        elseif not second or rate[k]>rate[second] then second=k end
    end
    return rate,best,second,law
end
function E:Gift(n)
    local p=main().people[n.ID]
    if p and p.elements then return p.elements.innate end
    local _,best=self:Affinity(n)
    return best
end
function E:Eligible(n)
    if not n or not n.IsAlive or not n.IsDisciple or n.Camp~=g_emFightCamp.Player or family():Minor(n.ID) then return false end
    local ok,age=pcall(function() return n.LuaHelper:GetAge() end)
    return ok and tonumber(age) and tonumber(age)>=18
end
function E:Select(n)
    if not self:Eligible(n) then return end
    local m=main()
    local p=m:Recipient(n)
    if not p.elements then
        local rate,best,second,law=self:Affinity(n)
        p.elements={rate=rate,innate=best,first=best,second=second,law=law,
            xp={[best]=self.basicAt},cd={},known={}}
    end
    m.focus=n.ID
    return p
end
function E:Set(s,slot,k)
    if (slot~="first" and slot~="second") or not self.natures[k] or s[slot]==k then return end
    local other=slot=="first" and "second" or "first"
    local old=s.first
    if s[other]==k then s[other]=s[slot] end
    s[slot]=k
    if s.first~=old then s.training=false end
end
function E:Train(n,p)
    local s=p.elements
    if not s.training and (s.xp[s.first] or 0)>=100 then return say(n,"Основная стихия полностью освоена.") end
    if not s.training and n.LingV<1 then return say(n,"Для тренировки нужна ци.") end
    s.training=not s.training
    say(n,self.natures[s.first].name..(s.training and " · тренировка начата, расход 1 ци/с." or " · тренировка остановлена."))
end
function E:Step(n,p,dt)
    local s=p.elements
    for key,t in pairs(s.cd) do s.cd[key]=math.max(0,t-dt) end
    if not s.training then return end
    local key=s.first
    local xp=s.xp[key] or 0
    local period=n.FightBody.IsFighting and 300 or 6*(DAY_SECOND or 600)
    local speed=s.rate[key]/period
    local needed=math.min(dt,math.max(0,math.ceil((100-xp)/speed-0.000001)))
    local seconds=math.min(needed,math.max(0,math.floor(n.LingV)))
    if seconds==0 then
        s.training=false
        return say(n,"Тренировка стихий остановлена. Не хватает ци.")
    end
    main():Spend(n,seconds)
    local value=xp+seconds*speed
    for _,threshold in ipairs({self.basicAt,self.mixAt,100}) do
        if math.abs(threshold-value)<0.000001 then value=threshold end
    end
    s.xp[key]=math.min(100,value)
    if value>=100 then
        s.training=false
        say(n,self.natures[key].name.." · полное мастерство.")
    elseif xp<self.mixAt and value>=self.mixAt then
        say(n,self.natures[key].name.." · доступен синтез с другой освоенной стихией.")
    elseif xp<self.basicAt and value>=self.basicAt then
        say(n,"Освоена техника «"..self.skills[key].name.."».")
    end
    if seconds<needed then
        s.training=false
        say(n,"Тренировка стихий остановлена. Не хватает ци.")
    end
end
function E:Id(s,slot)
    if slot=="mix" then return self:Pair(s.first,s.second) end
    return s[slot]
end
function E:Price(s,slot)
    local id=self:Id(s,slot)
    local xp=slot=="mix" and math.min(s.xp[s.first] or 0,s.xp[s.second] or 0) or (s.xp[id] or 0)
    return math.ceil(self.skills[id].qi*(1-0.0015*xp)-0.000001)
end
function E:StudyGate(s)
    for _,key in ipairs({s.first,s.second}) do
        if (s.xp[key] or 0)<self.mixAt then return self.natures[key].name.." · нужно 70%" end
    end
end
function E:Create(n,p,expected)
    local s=p.elements
    local id=self:Id(s,"mix")
    if id~=expected or not self:Eligible(n) then return nil,"Выбор изменился." end
    if s.known[id] then return nil,"Эта техника уже создана." end
    if n.FightBody.IsFighting then return nil,"Синтез доступен вне боя." end
    local reason=self:StudyGate(s)
    if reason then return nil,reason end
    if n.LingV<self.synthesisCost then return nil,"Для синтеза нужно 300 ци." end
    main():Spend(n,self.synthesisCost)
    s.known[id]=true
    return true
end
function E:Blocked(n,s,slot)
    local id=self:Id(s,slot)
    if slot=="mix" then
        if not s.known[id] then return self:StudyGate(s) or "Требуется синтез" end
    elseif (s.xp[id] or 0)<self.basicAt then return "Нужно 20% мастерства" end
    local t=math.max(s.cd.lock or 0,s.cd[slot=="mix" and "mix" or id] or 0)
    if t>0 then return "Откат · "..math.ceil(t).." с" end
    if n.LingV<self:Price(s,slot) then return "Недостаточно ци" end
end
function E:Cast(n,p,slot)
    if not self:Eligible(n) or not p or not p.elements then return end
    local s=p.elements
    local reason=self:Blocked(n,s,slot)
    if reason then return say(n,reason) end
    local price=self:Price(s,slot)
    local key=self:Id(s,slot)
    local def=self.skills[key]
    local count,detail=GameMain:GetMod("NR_Duel"):ElementCast(n,p,slot,def)
    if not count then return say(n,detail) end
    main():Spend(n,price)
    s.cd[slot=="mix" and "mix" or key],s.cd.lock=def.cd,5
    say(n,def.name.." · целей "..count.." · −"..price.." ци"..(detail or ""))
    return true
end
