-- Rinne Tensei operates on the original NPC. Never instantiate a replacement,
-- restore a saved copy of the eyes, or treat a projection as a physical body.
local T=GameMain:NewMod("NR_Tensei")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function outer() return GameMain:GetMod("NR_Outer") end
local function eyes() return GameMain:GetMod("NR_Iris") end
local function family() return GameMain:GetMod("NR_Family") end
local function find(id) return ThingMgr:FindThingByID(id) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Ринне Тенсей") end
local function menu(...) return GameMain:GetMod("NR_PathBook").Menu(...) end
local function day() return DAY_SECOND or 600 end
local function time()
    return world and world.DayCount and world.DaySecond and world.DayCount+world.DaySecond/day()
end
local function log(s) print("[NarutoUniverse] tensei · "..tostring(s)) end
T.years,T.period,T.weak=50,365,30
function T:Status(r)
    local t=r and r.tensei
    if not t then return "Без отката" end
    local text="Откат "..math.ceil(t.left).." дн."
    if t.weak>0 then text=text.." · максимум ци −50% ещё "..math.ceil(t.weak).." дн." end
    return text
end
-- Count game days, including time away. A calendar jump and a long update
-- represent the same interval and must not both be subtracted.
function T:Tick(p,dt)
    local r=p.rinne
    local t=r.tensei
    local now=time()
    local span=math.max(dt/day(),now and t.date and now-t.date or 0)
    -- Keep fractional time already charged if the world clock advances in bursts.
    t.date=now and t.date and t.date+span or now
    t.left,t.weak=math.max(0,t.left-span),math.max(0,t.weak-span)
    if t.left<1e-7 then t.left=0 end
    if t.weak<1e-7 then t.weak=0 end
    local n=find(p.id)
    if n and n.IsAlive then
        eyes():Feature(n,"NR_TenseiFrail",t.weak>0)
        if t.left==0 then
            r.tensei=nil
            eyes():Say(n,"Ринне Тенсей снова доступен.")
        end
    end
end
local function checkCaster(n,p)
    local r=p and p.rinne
    if not n or not p or main().people[n.ID]~=p or main().focus~=n.ID
        or not GameMain:GetMod("NR_Elements"):Eligible(n) or not r or r.stage<5
        or not rinne():Owner(n,p) then return "Нужен выбранный взрослый носитель Риннегана V стадии." end
    if r.tensei then return T:Status(r) end
    if not rinne():Active(p) then return "Открой Риннеган через Shift + O." end
    if not n.ViewPos or not n.FightBody or n.FightBody.IsFighting then return "Выйди из боя на домашней карте." end
    if not n.AddMaxAge or not n.AddLing or not tonumber(n.MaxAge) or not tonumber(n.Age) then
        return "ACS не предоставила данные о продолжительности жизни."
    end
    if n.MaxAge-n.Age<=T.years then return "Нужно больше 50 оставшихся лет жизни." end
    if n.LingV<=0 then return "Запас ци пуст." end
end
local function corpse(v)
    return v and v.ID and v.ID>0 and not v.IsAlive and v.IsCorpse and v.Camp==g_emFightCamp.Player
        and v.IsDisciple and v.RaceDefName=="Human" and not v.IsPuppet and not v.IsZombie
end
local function reason(v)
    if not corpse(v) then return "На карте нет тела погибшего внутреннего ученика секты." end
    if v.InTomb or not v.ViewPos then return "Тело недоступно на карте или находится в могиле." end
    if outer():Linked(v.ID) then return "Сначала отключи и освободи тело у владельца Внешнего пути." end
    if not v.Resurrection then return "В этой версии ACS нет метода воскрешения." end
    local ok,allowed=pcall(function() return v:CanResurrection() end)
    if not ok or not allowed then return "Душа недоступна или ACS запретила возвращение." end
    if v.MaxAge and v.Age and v.MaxAge>0 and v.Age>=v.MaxAge then return "Срок жизни погибшего истёк." end
end
function T:Sources()
    local m=main()
    local list,seen={},{}
    local function add(id)
        if not id or id<=0 or seen[id] then return end
        seen[id]=true
        local v=find(id)
        if corpse(v) then
            list[#list+1]={id=id,name=eyes():Name(v),why=reason(v)}
        end
    end
    local npcs=ThingMgr.NpcList
    if npcs then
        for i=0,npcs.Count-1 do
            local v=npcs[i]
            if corpse(v) then add(v.ID) end
        end
    end
    for _,b in pairs(m.remains) do add(b.id) end
    for _,b in pairs(m.family.members) do if b.dead then add(b.id) end end
    for id,p in pairs(m.people) do
        add(id)
        local t=p.rinne and p.rinne.paths and p.rinne.paths.outer
        if t then for _,b in pairs(t.slots) do add(b.id) end end
    end
    table.sort(list,function(a,b)
        if (not a.why)~=(not b.why) then return not a.why end
        return a.id<b.id
    end)
    return list
end
local function reconcile(v,by)
    local m,key=main(),tostring(v.ID)
    m.remains[key]=nil
    local gift=m.senjuGifts[key]
    if gift and not gift.used then m.senjuGifts[key]=nil end
    local q=m.people[v.ID]
    if q then
        q.active,q.clean,q.fault=false,true,nil
        q.duel,q.lastQi,q.pretaQi,q.mirrorQi,q.counter=nil,nil,nil,nil,nil
        if q.iris then
            q.iris.armor,q.iris.mirror=0,0
            eyes():History(q.iris,"Возвращение · "..by)
        end
    end
    family():Revived(v)
    if q then m:SetGaze(v,q,false) end
end
local function charge(n,p)
    -- Take the current reserve before applying the temporary maximum penalty.
    local amount=n.LingV
    local before=n.MaxAge
    local ok,err=pcall(n.AddMaxAge,n,-T.years)
    local years=before-n.MaxAge
    if not ok then log(err) end
    local paid,why=pcall(main().Spend,main(),n,amount)
    if not paid then log(why) end
    local closed,issue=pcall(main().SetGaze,main(),n,p,false)
    if not closed then log(issue) end
    local paths=p.rinne.paths
    if paths and paths.outer then
        local stopped,err=pcall(outer().Stop,outer(),n,paths.outer)
        if not stopped then log(err) end
    end
    local applied,problem=pcall(eyes().Feature,eyes(),n,"NR_TenseiFrail",true)
    if not applied then log(problem) end
    if not ok or not paid or not closed or not applied or math.abs(years-T.years)>.1 or n.LingV>.1
        or not n.LuaHelper:CheckFeature("NR_TenseiFrail") then
        log("check cost · years "..years.." · qi "..n.LingV)
        return "Проверь цену обряда в ACS. Списано лет · "..string.format("%.1f",years)..". Ци осталось · "..math.floor(n.LingV).."."
    end
    return "Израсходовано "..math.floor(amount).." ци и 50 лет жизни."
end
function T:Perform(n,p,job)
    local why=checkCaster(n,p)
    if why then return nil,why end
    local v=find(job.id)
    why=reason(v)
    if why then return nil,why end
    if job.name~=eyes():Name(v) or job.id==n.ID or v.ID~=job.id then return nil,"Цель изменилась." end
    local ok,err=pcall(function() v:Resurrection() end)
    if not ok then log(err) end
    -- The ACS method returns void. Success is the state transition, including
    -- the case where a downstream effect throws after the original NPC rose.
    if not v.IsAlive or v.IsCorpse or v.IsDeath or v.IsZombie or v.IsPuppet then
        return nil,"ACS не подтвердила возвращение. Цена не списана."
    end
    local r=p.rinne
    r.tensei={left=self.period,weak=self.weak,date=time(),target=job.id}
    local cost=charge(n,p)
    local restored,issue=pcall(reconcile,v,eyes():Name(n))
    if not restored then log(issue) end
    if v.Hp and v.Hp<=0 and v.RestHp then pcall(v.RestHp,v) end
    eyes():History(p.iris,"Ринне Тенсей · "..job.name.." · −50 лет")
    pcall(function()
        local A=GameMain:GetMod("NR_Art")
        A:Flash(n,"rinne",1)
        A:Flash(v,"tensei",3)
    end)
    local msg=job.name.." · возвращение в мир живых.\n"..cost.."\n"..self:Status(r)
    if not restored then msg=msg.."\nПроверь семейную книгу и журнал." end
    return true,msg
end
function T:Confirm(n,p,job)
    local why=checkCaster(n,p) or reason(find(job.id))
    if why then return info(why) end
    local text=eyes():Name(n).." → "..job.name.." · №"..job.id..
        "\nУйдёт вся ци на момент обряда. Сейчас "..math.floor(n.LingV).." ци."
        .."\nПредел жизни уменьшится на 50 лет. Останется около "..math.floor(n.MaxAge-n.Age-self.years).." лет."
        .."\nМаксимум ци −50% на 30 дней. Откат 365 дней. Глаза закроются, управление телами прекратится."
        .."\nПереданные глаза останутся у наследников. ACS может сбросить данные божественного артефакта."
        .."\nОбряд необратим."
    menu(n,p,"Ринне Тенсей · подтверждение",text,{
        {"Отмена"},{"Воскресить",function(a)
            local _,msg=self:Perform(a,p,job)
            info(msg)
        end}
    })
end
function T:Open(n,p,first)
    local why=checkCaster(n,p)
    if why then return info(why) end
    local list=self:Sources()
    if #list==0 then return info("Нужны останки погибшего внутреннего ученика-человека на карте. Одной записи о смерти недостаточно.") end
    if not first or first>#list then first=1 end
    local items={}
    for i=first,math.min(first+3,#list) do
        local job=list[i]
        items[#items+1]={job.name.." · №"..job.id..(job.why and " · недоступно" or ""),function(v) self:Confirm(v,p,job) end}
    end
    if first>1 then items[#items+1]={"Назад",function(v) self:Open(v,p,first-4) end} end
    if first+3<#list then items[#items+1]={"Далее",function(v) self:Open(v,p,first+4) end} end
    items[#items+1]={"Отмена"}
    menu(n,p,"Ринне Тенсей · выбор ученика","Выбери одно тело. Для недоступного ученика можно узнать причину. Цена списывается только после возвращения.",items)
end
