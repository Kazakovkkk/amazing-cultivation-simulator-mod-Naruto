-- The gate belongs to the sect. Only the recruited founder and descendants
-- have a share in the family book. No graft or clan feature grants ancestry.
local M=GameMain:NewMod("NR_Moon")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function family() return GameMain:GetMod("NR_Family") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function npc(id) return id and ThingMgr:FindThingByID(id) end
local function day() return DAY_SECOND or 600 end
M.altar,M.rescue,M.days=300,600,10
function M:Restore(data)
    local s=data or {phase="quiet",seals=0}
    self.check=0
    return s
end
local function record(s,phase,line)
    s.phase=phase
    s.history=(s.history and s.history.."\n" or "")..line
end
local function available(n)
    return n and n.RaceDefName=="Human" and n.ViewPos and n.FightBody and not n.FightBody.IsFighting
        and not n.IsPuppet and not n.IsZombie and GameMain:GetMod("NR_Elements"):Eligible(n)
end
-- A clan master and a trained observer may be different disciples. Prefer the
-- selected observer, otherwise choose by stable ID, never by table order.
function M:Witness()
    local m=main()
    local master,chosen,hyuga
    for id,p in pairs(m.people) do
        local n=npc(id)
        if available(n) then
            local xp=p.clan and p.clan.xp or {}
            local eye=n.LuaHelper:CheckFeature("NR_Eye_Mangekyo") and iris():Usable(p.iris)
            local trained=n.LuaHelper:CheckFeature("NR_Eye_Sharingan_3") and p.mastery>=100
            local white=n.LuaHelper:CheckFeature("NR_Blood_Hyuga")
            if white then hyuga=true end
            if (trained or eye) and n.LuaHelper:CheckFeature("NR_Blood_Uchiha") then master=true end
            for k,value in pairs(xp) do
                local line=GameMain:GetMod("NR_Clans").lines[k]
                if value>=100 and line and n.LuaHelper:CheckFeature(line.feature) then master=true end
            end
            if (white and (xp.Hyuga or 0)>=40) or trained or eye or (p.rinne and p.rinne.stage>0 and GameMain:GetMod("NR_Rinne"):Owner(n,p)) then
                if not chosen or id==m.focus or (chosen.ID~=m.focus and id<chosen.ID) then chosen=n end
            end
        end
    end
    if not chosen then return nil,"Нужен взрослый внутренний ученик вне боя с развитым додзюцу." end
    if not master and m.moon.phase=="quiet" then return nil,"Доведи мастерство одной школы до 100%." end
    return chosen,hyuga and 0 or self.altar
end
function M:Tick(s,dt,calendar)
    if s.phase=="quiet" then
        self.check=(self.check or 0)-dt
        if self.check>0 then return end
        self.check=10
        local n=self:Witness()
        if not n then return end
        record(s,"trace","На камне у ворот проступил лунный след.")
        iris():Say(n,"Ночью у ворот скопилась ци. Ctrl + F · изучить след.")
    elseif s.phase=="refuge" then
        local span=math.max(dt/day(),calendar and s.date and calendar-s.date or 0)
        s.date=calendar and s.date and s.date+span or calendar
        s.left=math.max(0,s.left-span)
        if s.left<1e-7 then
            s.left,s.date=nil,nil
            record(s,"demand","На десятый день Садовник потребовал выдать Хранителя.")
            local n=self:Witness()
            if n then iris():Say(n,"У лунных врат ждут ответа. Ctrl + F · требование Садовника.") end
        end
    end
end
local function pay(n,cost)
    if not available(n) then return "Ученик должен быть дома вне боя." end
    if n.LingV<cost then return "Недостаточно ци. Нужно "..cost.."." end
    if cost>0 then main():Spend(n,cost) end
end
function M:Inspect(id,price)
    local s=main().moon
    local n,cost=self:Witness()
    if s.phase~="trace" or not n or n.ID~=id or price~=cost then return "Условия осмотра изменились." end
    local why=pay(n,cost)
    if why then return why end
    record(s,"fork",iris():Name(n)..(cost==0 and " изучает след с помощью Хьюга." or " открывает врата у алтаря за 300 ци."))
    pcall(function() GameMain:GetMod("NR_Art"):Flash(n,"moon",1) end)
end
function M:Choose(option,calendar)
    local s=main().moon
    if s.phase=="sealed" and option=="open" then
        s.phase="fork"
        return
    end
    if s.phase~="fork" then return "Решение уже принято." end
    if option=="seal" then
        if not s.deferred then record(s,"sealed","Секта временно закрыла врата.") s.deferred=true end
        s.phase="sealed"
    elseif option=="refuge" then
        s.left,s.date=self.days,calendar
        record(s,"refuge","Секта дала Хранителю убежище. В другом мире остался его сосуд.")
    elseif option=="expel" then
        s.shard=true
        record(s,"expelled","Оба пришельца изгнаны. Секта сохранила осколок печати.")
    elseif option=="pact" then
        s.pact=true
        record(s,"pact","Садовник оставил секте чертёж боевой Кармы. Врата закрылись.")
    else return "Выбор недоступен." end
end
function M:Rescue(id)
    local s=main().moon
    if s.phase~="refuge" and s.phase~="demand" then return "Нет сосуда для спасения." end
    local n=self:Witness()
    if not n or n.ID~=id then return "Выбор ученика изменился." end
    local why=pay(n,self.rescue)
    if why then return why end
    s.left,s.date,s.seals=nil,nil,1
    record(s,"saved",iris():Name(n).." разрывает связь с сосудом. Секта получила Лунную печать.")
    pcall(function() GameMain:GetMod("NR_Art"):Flash(n,"moon",1) end)
end
local waiting="ACS ещё не подтвердила появление Хранителя. Повтори проверку через Ctrl + F. Второй персонаж не создаётся."
function M:ConfirmArrival()
    local m=main()
    local s=m.moon
    if s.phase~="arriving" or s.founder then return "Приём уже завершён." end
    local v=npc(s.candidate)
    if not v or not v.IsAlive or v.ID~=s.candidate or v.Camp~=g_emFightCamp.Player or not v.ViewPos or not v.Key or v.Key<0
        or v.RaceDefName~="Human" or family():Person(v.ID) or m.people[v.ID]
        or v.LuaHelper:GetSex()~=s.sex or (s.name and iris():Name(v)~=s.name) then return waiting end
    local id,name=v.ID,iris():Name(v)
    -- Bind the unique ID before any optional rank, feature or graphics call.
    s.founder,s.candidate,s.name=id,nil,nil
    m.family.members["p"..id]={id=id,name=name,gen=1,parents={},lines={},blood=false,otsutsuki=100}
    record(s,"joined","Хранитель · "..name.." №"..id..". Первая кровь Ооцуцуки · 100%.")
    if v.LuaHelper:GetAge()<18 then v.PropertyMgr.Age=24 end
    local worker=CS.XiaWorld.g_emNpcRank.Worker
    if not v.IsDisciple and v.Rank~=worker then v:ChangeRank(worker) end
    iris():Feature(v,"NR_MoonOrigin",true)
    pcall(function() GameMain:GetMod("NR_Art"):Flash(v,"moon",1) end)
end
function M:Recruit(id,sex)
    local m=main()
    local s=m.moon
    if s.phase~="saved" or s.founder or (sex~=1 and sex~=2) then return "Повторный приём недоступен." end
    local n=self:Witness()
    if not n or n.ID~=id or not Map or not n.Key or n.Key<0 then return "Верни выбранного ученика на домашнюю карту." end
    local X=CS.XiaWorld
    local manager=X.NpcMgr.Instance
    if not manager or not manager.AddNpc then return "В этой версии ACS приём недоступен." end
    local v=X.NpcRandomMechine.RandomNpc("Human",sex==1 and X.g_emNpcSex.Male or X.g_emNpcSex.Female)
    if not v then return "ACS не создала персонажа. Попробуй позже." end
    -- ACS calls AddEmptyNpcThing in RandomNpc. The new object can already
    -- resolve by ID before NpcMgr places it on the map and assigns its camp.
    if v.ID and v.ID>0 then
        local known=npc(v.ID)
        if (known and known~=v) or m.people[v.ID] or family():Person(v.ID) then return "Номер уже занят." end
    end
    s.phase,s.sex="arriving",sex
    local ok,result=pcall(function() return manager:AddNpc(v,n.Key,Map,g_emFightCamp.Player) end)
    if v.ID and v.ID>0 and not family():Person(v.ID) and not m.people[v.ID] and (not npc(v.ID) or npc(v.ID)==v) then
        s.candidate,s.name=v.ID,iris():Name(v)
        return self:ConfirmArrival()
    end
    if ok and result==false then
        s.phase,s.sex="saved",nil
        return "ACS отклонила приём. Проверь свободное место в секте."
    end
    return waiting
end
