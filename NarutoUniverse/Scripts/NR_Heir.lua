-- One trial at a time for the sect. Birth shares and the chosen school
-- live on the family member, never on a graft or in the clan training table.
local H=GameMain:NewMod("NR_Heir")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function family() return GameMain:GetMod("NR_Family") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function find(id) return ThingMgr:FindThingByID(id) end
H.schools={
    seal={name="Школа печатей",feature="NR_HeirSeal",gift="Эффективность щита +6%"},
    lunar={name="Лунная школа",feature="NR_HeirLunar",gift="Обзор +8%"}
}
H.order={"seal","lunar"}
H.gain=10
local function lunar(n,p)
    -- This is a preparatory school. Do not grant the Tenseigan or assume
    -- that a clan technique is proof of two physical eyes.
    local v=main().people[p.id]
    return p.lines and p.lines.Hyuga and n.LuaHelper:CheckFeature("NR_Blood_Hyuga")
        and not n.LuaHelper:CheckFeature("NR_Vision_6")
        and not (v and v.iris and (v.iris.ring or v.iris.borrowed))
end
function H:Describe(p)
    local r=p.rite
    if not r then return "" end
    return "При рождении "..family():Share(r.birth).." → после обряда "..family():Share(p.otsutsuki)..
        "\n"..self.schools[r.school].name.." · "..self.schools[r.school].gift
end
local function apply(n,school)
    for _,k in ipairs(H.order) do
        if k~=school then
            local old=H.schools[k].feature
            iris():Feature(n,old,false)
            if n.LuaHelper:CheckFeature(old) then return false end
        end
    end
    if not school then return true end
    local feature=H.schools[school].feature
    iris():Feature(n,feature,true)
    return n.LuaHelper:CheckFeature(feature)
end
function H:Sync(p)
    local n=find(p.id)
    if not n or not n.IsAlive or not p.rite then return end
    local school=p.rite.school
    if p.dead or n.Camp~=g_emFightCamp.Player or not n.IsDisciple or
        (school=="lunar" and not lunar(n,p)) then school=nil end
    return apply(n,school)
end
local function eligible(p,n)
    if not p or not p.home or (p.otsutsuki or 0)<=0 or p.id==main().moon.founder then
        return "Испытание доступно потомкам Ооцуцуки."
    end
    if p.dead then return "Ученик погиб." end
    if p.age<18 then return "Дождись совершеннолетия наследника." end
    if not n or not n.IsAlive or n.ID~=p.id or not n.ViewPos or n.RaceDefName~="Human"
        or n.IsPuppet or n.IsZombie or not GameMain:GetMod("NR_Elements"):Eligible(n) then
        return "Нужен взрослый внутренний ученик секты на домашней карте."
    end
    if not n.FightBody or n.FightBody.IsFighting then return "Ученик должен выйти из боя." end
    local v=main().people[p.id]
    if v and v.clan and v.clan.shrine and v.clan.shrine.job then return "Заверши обряд в святилище Хьюга." end
    if v and v.active then return "Закрой глаза через Shift + O." end
end
function H:Quote(id,school)
    local s=main().moon
    local p,n=family():Person(id),find(id)
    local why=eligible(p,n)
    if why then return nil,why end
    if s.phase~="joined" then return nil,"Сначала прими Хранителя в секту." end
    if not self.schools[school] then return nil,"Неизвестная школа." end
    if school=="lunar" and not lunar(n,p) then return nil,"Нужна линия Хьюга без пересадки и полной потери зрения." end
    if p.rite and p.rite.school==school then return nil,"Школа уже выбрана." end
    if not p.rite and s.seals<1 then return nil,"У секты нет свободной Лунной печати." end
    local before=p.otsutsuki
    return {id=id,school=school,previous=p.rite and p.rite.school,
        before=before,after=p.rite and before or math.min(100,before+self.gain),
        duration=p.rite and 30 or 60,rate=p.rite and 10 or 15}
end
function H:Begin(offer)
    local s=main().moon
    if s.trial then return "В секте уже идёт испытание." end
    local job,why=self:Quote(offer.id,offer.school)
    if not job then return why end
    if job.previous~=offer.previous or job.before~=offer.before or job.after~=offer.after then return "Условия изменились. Открой выбор заново." end
    if find(job.id).LingV<job.rate*job.duration then return "Недостаточно ци на весь обряд." end
    job.elapsed=0
    s.trial=job
end
function H:Progress(t)
    return family():Person(t.id).name.." · "..self.schools[t.school].name..
        "\n"..t.elapsed.." / "..t.duration.." с · израсходовано "..(t.elapsed*t.rate).." ци"
end
function H:Stop(t,reason)
    local s=main().moon
    if not t or s.trial~=t then return end
    s.trial=nil
    s.last="Обряд прерван. "..reason.." Израсходовано "..(t.elapsed*t.rate).." ци. Печать не списана."
    local n=find(t.id)
    if n and n.IsAlive then iris():Say(n,s.last) end
end
function H:Tick(dt)
    local s=main().moon
    local t=s.trial
    if not t then return end
    local job,why=self:Quote(t.id,t.school)
    if not job or job.before~=t.before or job.previous~=t.previous or job.after~=t.after then
        return self:Stop(t,why or "Условия изменились.")
    end
    local n,p=find(t.id),family():Person(t.id)
    local seconds=math.min(dt,t.duration-t.elapsed)
    local paid=math.min(seconds,math.floor(n.LingV/t.rate))
    if paid>0 then
        main():Spend(n,paid*t.rate)
        t.elapsed=t.elapsed+paid
    end
    if paid<seconds then return self:Stop(t,"Закончилась ци.") end
    if t.elapsed<t.duration then return end
    local ok,applied=pcall(apply,n,t.school)
    if not ok or not applied then
        pcall(apply,n,t.previous)
        return self:Stop(t,"ACS не подтвердила особенность школы.")
    end
    s.trial=nil
    if not t.previous then
        s.seals=s.seals-1
        p.rite={birth=t.before,school=t.school}
        p.otsutsuki=t.after
    else
        p.rite.school=t.school
    end
    s.last=p.name.." · "..self.schools[t.school].name.." · кровь Ооцуцуки "..family():Share(p.otsutsuki)
    if not t.previous then s.history=(s.history or "").."\n"..s.last end
    iris():Say(n,s.last)
    pcall(function() GameMain:GetMod("NR_Art"):Flash(n,"moon",1) end)
end
