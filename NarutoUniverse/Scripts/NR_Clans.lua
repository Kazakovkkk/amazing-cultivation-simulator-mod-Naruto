-- The NPC's features represent blood. Practice, chosen partner and timers live
-- on the carrier. Only a snapshot of the blood goes to the next generation.
local C=GameMain:NewMod("NR_Clans")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function family() return GameMain:GetMod("NR_Family") end
local function eyes() return GameMain:GetMod("NR_Iris") end
local function say(n,s) eyes():Say(n,s) end
C.order={"Uchiha","Hyuga","Uzumaki","Senju"}
C.lines={
    Uchiha={name="Учиха",color="FC6857",gift="Обзор +5%",feature="NR_Blood_Uchiha"},
    Hyuga={name="Хьюга",color="ACA6FF",gift="Обзор +4%",feature="NR_Blood_Hyuga",
        basic="sight",advanced="palm"},
    Uzumaki={name="Узумаки",color="F6B25A",gift="Запас ци +5%",feature="NR_Blood_Uzumaki",
        basic="ward",advanced="chains"},
    Senju={name="Сенджу",color="56D5AF",gift="Щит +4%",feature="NR_Blood_Senju",
        basic="grove",advanced="roots"}
}
C.skills={
    sight={name="Бьякуган",qi=70,cd=30,fx="sight",text="Усилить обзор и скорость на 16 с"},
    palm={name="Мягкий кулак",qi=125,cd=33,fx="sight",range=12,control=true,
        text="Удар вблизи и запрет навыков на 5 с"},
    ward={name="Печать убежища",qi=90,cd=36,fx="ward",text="Усилить щит и заклинания на 12 с"},
    chains={name="Цепи запечатывания",qi=145,cd=40,fx="chains",range=28,control=true,
        text="Сковать движение и артефакты на 8 с"},
    grove={name="Роща жизни",qi=115,cd=42,fx="grove",allies=true,text="Щит себе и двум союзникам на 12 с"},
    roots={name="Живые корни",qi=150,cd=38,fx="roots",range=20,area=true,
        text="Удар и замедление до трёх врагов"},
    UchihaHyuga={name="Алый меридиан",qi=240,cd=72,fx="rift",range=25,
        text="Пробить щит и ослабить его на 8 с"},
    UchihaUzumaki={name="Печать углей",qi=260,cd=80,fx="fire",range=28,control=true,
        text="Поджечь ци и запретить навыки на 6 с"},
    UchihaSenju={name="Пылающая роща",qi=280,cd=80,fx="fire",range=22,area=true,
        text="Поджечь ци до трёх врагов на 6 с"},
    HyugaUzumaki={name="Замок восьми врат",qi=250,cd=90,fx="chains",range=25,control=true,
        text="Запретить навыки и артефакты на 5 с"},
    HyugaSenju={name="Круг предвидения",qi=230,cd=75,fx="sight",allies=true,
        text="Щит и скорость для группы на 14 с"},
    UzumakiSenju={name="Лес цепей",qi=290,cd=90,fx="roots",range=22,area=true,control=true,
        text="Сковать до трёх врагов на 6 с"}
}
C.slots={"basic","advanced","pair"}
C.keys={"Ctrl + K","Ctrl + L","Ctrl + B"}

function C:Blood(n)
    local result={}
    for _,k in ipairs(self.order) do
        if n.LuaHelper:CheckFeature(self.lines[k].feature) then result[k]=true end
    end
    return result
end
function C:Record(n,member)
    member.lines=self:Blood(n)
    member.blood=member.lines.Uchiha==true
end
function C:List(lines)
    local keys={}
    for _,k in ipairs(self.order) do
        if lines and lines[k] then keys[#keys+1]=k end
    end
    return keys
end
function C:Names(lines)
    local names={}
    for _,k in ipairs(self:List(lines)) do names[#names+1]=self.lines[k].name end
    return #names>0 and table.concat(names," / ") or "Без крови клана"
end
function C:Merge(x,y)
    local result={}
    for _,k in ipairs(self.order) do
        if x[k] or y[k] then result[k]=true end
    end
    return result
end
function C:HasNew(n)
    for i=2,#self.order do
        if n.LuaHelper:CheckFeature(self.lines[self.order[i]].feature) then return true end
    end
    return false
end

local function adult(n)
    if not n or not n.IsAlive or not n.IsDisciple or n.Camp~=g_emFightCamp.Player or family():Minor(n.ID) then return false end
    local ok,age=pcall(function() return n.LuaHelper:GetAge() end)
    return ok and age and age>=18
end
local function inBattle(n) return n.FightBody and n.FightBody.IsFighting end
function C:CanFound(n,school)
    local m=main()
    if not self.lines[school] then return nil,"Неизвестный клан." end
    if (school=="Uchiha" and m.founder) or (school~="Uchiha" and m.clanFounders[school]) then
        return nil,"У этой линии уже есть основатель."
    end
    if not n or not n.IsAlive or not n.IsDisciple or n.Camp~=g_emFightCamp.Player or family():Minor(n.ID) or inBattle(n) then
        return nil,"Нужен взрослый внутренний ученик вне боя."
    end
    local lines=self:Blood(n)
    local p=m.people[n.ID]
    -- Legacy no-blood Uchiha initiation already checked family age before
    -- opening the picker. Where the engine exposes age, check it here too.
    -- Existing carriers and all other clans require a positive adult check.
    local ok,age=pcall(function() return n.LuaHelper:GetAge() end)
    if (ok and age and age<18) or (not (ok and age) and (school~="Uchiha" or next(lines))) then
        return nil,"Сначала дождись совершеннолетия в 18 лет."
    end
    if m.founder==n.ID then return nil,"Этот ученик уже основал другой клан." end
    for _,id in pairs(m.clanFounders) do
        if id==n.ID then return nil,"Этот ученик уже основал другой клан." end
    end
    if not lines[school] and (next(lines) or (p and p.iris)) then
        return nil,"Нужна собственная кровь этой линии либо ученик без клановой крови и пересадки."
    end
    return true
end
function C:Found(n,school)
    local m=main()
    if school=="Uchiha" then return nil,"Для основания Учиха используй Shift + U." end
    local allowed,why=self:CanFound(n,school)
    if not allowed then return nil,why end
    local feature=self.lines[school].feature
    eyes():Feature(n,feature,true)
    if not n.LuaHelper:CheckFeature(feature) then return nil,"Проверь файл NR_Clans.xml." end
    m.clanFounders[school]=n.ID
    GameMain:GetMod("NR_Laws"):OnFounded(n,school)
    family():KnownBlood(n)
    self:Select(n)
    return true
end
local function choices(lines,except)
    local result={}
    for _,k in ipairs(C:List(lines)) do
        if k~=except then result[#result+1]=k end
    end
    return result
end
local function rotate(list,k)
    for i,x in ipairs(list) do
        if k==x then return list[i%#list+1] end
    end
    return list[1]
end
function C:Select(n)
    if not adult(n) or not self:HasNew(n) then return end
    local m=main()
    local p=m:Recipient(n)
    m.focus=n.ID
    local c=p.clan or {xp={},cd={}}
    p.clan=c
    local lines=self:Blood(n)
    if not lines[c.school] then c.school=choices(lines,"Uchiha")[1] end
    if not lines[c.partner] or c.partner==c.school then c.partner=choices(lines,c.school)[1] end
    return p
end
function C:Rotate(n,p,which)
    local c=p.clan
    local lines=self:Blood(n)
    if which=="school" then
        local list=choices(lines,"Uchiha")
        if #list<2 then return nil,"Других новых линий нет. Учиха развивают глаза через Shift + I." end
        c.school=rotate(list,c.school)
        c.training=false
        if c.school==c.partner then c.partner=choices(lines,c.school)[1] end
    else
        local list=choices(lines,c.school)
        if #list<2 then return nil,"Другой пары нет." end
        c.partner=rotate(list,c.partner)
    end
    return true
end

function C:Tick(n,p,dt)
    local c=p.clan
    for slot,t in pairs(c.cd) do c.cd[slot]=math.max(0,t-dt) end
    if not c.training then return end
    local school=c.school
    if not self.lines[school] or not n.LuaHelper:CheckFeature(self.lines[school].feature) then
        c.training=false
        return
    end
    local xp=c.xp[school] or 0
    local period=inBattle(n) and 400 or 8*(DAY_SECOND or 600)
    local seconds=math.min(dt,math.max(0,math.ceil((100-xp)*period/100-0.000001)))
    if n.LingV<seconds then
        c.training=false
        return say(n,"Тренировка клана приостановлена. Не хватает ци.")
    end
    main():Spend(n,seconds)
    local nextXp=math.min(100,xp+seconds*100/period)
    if math.abs(nextXp-40)<0.000001 then nextXp=40 end
    if nextXp>99.999999 then nextXp=100 end
    c.xp[school]=nextXp
    if nextXp==100 then
        c.training=false
        say(n,self.lines[school].name.." · полное мастерство. Shift + A · сочетания."..
            (school=="Hyuga" and "\nЗов Луны · Shift + W → Святилище Хьюга." or ""))
    elseif xp<40 and nextXp>=40 then
        say(n,"Открыта техника «"..self.skills[self.lines[school].advanced].name.."». Ctrl + L.")
    end
end
function C:Technique(c,slot)
    if slot=="pair" then
        if not c.partner then return end
        local a,b=c.school,c.partner
        return self.skills[a..b] and a..b or b..a
    end
    return self.lines[c.school][slot]
end
function C:Cost(c,slot)
    local id=self:Technique(c,slot)
    if not id then return 0 end
    local price=self.skills[id].qi
    if slot=="pair" then return price end
    return math.ceil(price*(1-0.15*(c.xp[c.school] or 0)/100))
end
function C:Blocked(n,p,slot)
    local c=p.clan
    local lines=self:Blood(n)
    if not lines[c.school] then return "Нет нужной крови" end
    local xp=c.xp[c.school] or 0
    if slot=="advanced" and xp<40 then return "Нужно 40% мастерства" end
    if slot=="pair" then
        if not c.partner or not lines[c.partner] then return "Нужны две линии крови" end
        if xp<100 then return self.lines[c.school].name.." · нужно 100%" end
        if c.partner=="Uchiha" then
            local natural=n.LuaHelper:CheckFeature("NR_Eye_Sharingan_3") or
                (p.path and p.iris and not p.iris.borrowed and eyes():Usable(p.iris))
            if not natural or not p.active then return "Открой свои 3 томоэ или Мангекё" end
        elseif (c.xp[c.partner] or 0)<100 then return self.lines[c.partner].name.." · нужно 100%" end
    end
    if (c.school=="Hyuga" or (slot=="pair" and c.partner=="Hyuga")) and
        n.LuaHelper:CheckFeature("NR_Vision_6") then return "Зрение утрачено" end
    local cd=math.max(c.cd[slot] or 0,c.cd.lock or 0)
    if cd>0 then return "Откат · "..math.ceil(cd).." с" end
    if n.LingV<self:Cost(c,slot) then return "Недостаточно ци" end
end
function C:Cast(n,p,slot)
    if not adult(n) or not p or not p.clan then return say(n,"Сначала выбери носителя через Shift + W.") end
    local c=p.clan
    local reason=self:Blocked(n,p,slot)
    if reason then return say(n,reason) end
    local id=self:Technique(c,slot)
    local def=self.skills[id]
    local price=self:Cost(c,slot)
    local count,fail=GameMain:GetMod("NR_Duel"):ClanCast(n,p,id,def)
    if not count then return say(n,fail) end
    main():Spend(n,price)
    c.cd[slot],c.cd.lock=def.cd,4
    if slot=="pair" and c.partner=="Uchiha" and p.iris then
        eyes():Wear(n,p,"left",0.6)
        eyes():Wear(n,p,"right",0.6)
        eyes():Refresh(n,p)
    end
    say(n,def.name.." · целей "..count.." · −"..price.." ци")
    return true
end
