-- Tenseigan progress belongs to the clan record. Never manufacture an iris
-- record for a Hyuga or reset the timers of their existing techniques.
local S=GameMain:NewMod("NR_Shrine")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function has(n,k) return n.LuaHelper:CheckFeature(k) end
local gift="NR_Tenseigan"
local function physical(n,key)
    local body=n.PropertyMgr.BodyData
    local part=body:GetPart(key)
    if not part then return "нет части тела" end
    if body.RemovedParts and body.RemovedParts:Contains(part) then return "глаз утрачен" end
    if body:PartIsBroken(key) or part.Integrity<=0 then return "глаз повреждён" end
    return true
end
local function side(n,p,k,part)
    local ok,state=pcall(physical,n,part)
    if not ok then return "ACS не сообщила состояние" end
    if state~=true then return state end
    local a,r=p.iris,p.rinne
    local eye=a and a[k]
    if a and a.ring==k then return "донорский Риннеган" end
    if (eye and eye.gone) or (r and r.donated==k) then return "глаз отдан" end
    if eye and eye.owner~=n.ID then return "донорский глаз №"..tostring(eye.owner or "?") end
    if has(n,"NR_Vision_6") or (eye and not iris():Sees(eye)) then return "зрение утрачено" end
    if r and (r.stage or 0)>0 and not r.implant then return "Риннеган" end
    if eye or (not a and has(n,"NR_Eye_Mangekyo")) then return "Мангекё" end
    for i=1,3 do if has(n,"NR_Eye_Sharingan_"..i) then return "Шаринган" end end
    if (r and r.implant and not (a and a.ring)) or (a and a.borrowed and not (a.ring or a.left or a.right)) then
        return "неизвестная пересадка"
    end
    if not has(n,"NR_Blood_Hyuga") then return "нет линии Хьюга" end
    return "родной Бьякуган",true
end
function S:Pair(n,p)
    if p.karma then return false,"Боевая Карма занимает один глаз. Нужна родная пара." end
    local left,l=side(n,p,"left","LeftEye")
    local right,r=side(n,p,"right","RightEye")
    return l and r or false,"Левый · "..left.."\nПравый · "..right
end
-- ACS World.IsNight includes both endpoints. The evening and the following
-- early morning share one identifier, including across a save/load.
function S:Night()
    if not world or not world.DayCount or not world.DaySecond then return end
    local h=world.DaySecond*24/(DAY_SECOND or 600)
    if h>=19 then return world.DayCount end
    if h<=5 then return world.DayCount-1 end
end
local function lunar(n)
    local f=GameMain:GetMod("NR_Family"):Person(n.ID)
    return f and not f.dead and f.home and (f.otsutsuki or 0)>0 and f.lines and f.lines.Hyuga
        and f.rite and f.rite.school=="lunar"
end
local function ready(n,p)
    return n and n.ID==p.id and n.RaceDefName=="Human" and not n.IsPuppet and not n.IsZombie
        and GameMain:GetMod("NR_Elements"):Eligible(n) and (p.clan.xp.Hyuga or 0)>=100
end
function S:Ready(n,p)
    return ready(n,p) and self:Pair(n,p)
end
function S:Offer(n,p)
    if not ready(n,p) then return nil,"Нужен взрослый внутренний ученик с мастерством Хьюга 100%." end
    local t=p.clan.shrine or {nights=0}
    if not self:Pair(n,p) then return nil,"Нужны два родных зрячих Бьякугана." end
    if t.awake then return nil,"Тенсейган пробуждён. Обзор +10%." end
    if not n.ViewPos or not n.FightBody or n.FightBody.IsFighting or p.active then
        return nil,"Нужно быть дома вне боя с закрытыми глазами."
    end
    local trial=main().moon.trial
    if trial and trial.id==n.ID then return nil,"Сначала заверши обряд наследника." end
    if not t.path and not lunar(n) then
        return {kind="trial",label="Испытание Хамуры",duration=60,price=600}
    end
    local night=self:Night()
    if not night then return nil,"Начни медитацию ночью с 19 до 5 часов." end
    if t.last and night<=t.last then return nil,"Эта ночь уже зачтена. Дождись следующего вечера." end
    return {kind="night",night=night,label="Медитация · ночь "..(t.nights+1),duration=30,price=300}
end
function S:Begin(n,p,offer)
    if main().people[n.ID]~=p or (p.clan.shrine and p.clan.shrine.job) then return "Выбор устарел." end
    local job,why=self:Offer(n,p)
    if not job then return why end
    if offer.kind~=job.kind or offer.night~=job.night then return "Условия изменились. Открой святилище заново." end
    if n.LingV<job.price then return "Не хватает ци. Нужно "..job.price.."." end
    local t=p.clan.shrine or {nights=0}
    job.elapsed=0
    t.job,t.note=job,nil
    p.clan.shrine=t
end
function S:Stop(n,t,reason)
    if not t.job then return end
    t.job=nil
    t.note=reason.." Ци не списана. Завершено ночей · "..t.nights.."/3."
    if n and n.IsAlive then iris():Say(n,t.note) end
end
local function activate(n)
    iris():Feature(n,gift,true)
    return has(n,gift)
end
function S:Tick(n,p,dt)
    local t=p.clan.shrine
    if t.awake then
        local ok=self:Ready(n,p)
        if n and n.IsAlive then
            iris():Feature(n,gift,ok or false)
            ok=ok and has(n,gift)
        end
        GameMain:GetMod("NR_Lunar"):Tick(n,p,dt,ok)
        return
    end
    local job=t.job
    if not job then return end
    local quote,why=self:Offer(n,p)
    if not quote or quote.kind~=job.kind or quote.night~=job.night then
        return self:Stop(n,t,why or "Время обряда истекло.")
    end
    job.elapsed=math.min(job.duration,job.elapsed+dt)
    if job.elapsed<job.duration then return end
    if n.LingV<job.price then return self:Stop(n,t,"Недостаточно ци.") end
    local final=job.kind=="night" and t.nights==2
    if final then
        local ok,applied=pcall(activate,n)
        if not ok or not applied then
            pcall(iris().Feature,iris(),n,gift,false)
            return self:Stop(n,t,"ACS не подтвердила пробуждение.")
        end
    end
    t.job=nil
    main():Spend(n,job.price)
    if job.kind=="trial" then
        t.path="hamura"
        t.note="Получен след силы Хамуры. Ночью вернись в святилище."
    else
        t.path=t.path or "lunar"
        t.last,t.nights=job.night,t.nights+1
        t.note="Завершено ночей · "..t.nights.."/3. Вернись следующим вечером."
        if final then
            t.awake=true
            t.note="Пробуждён Тенсейган. Обзор +10%."
        end
    end
    iris():Say(n,t.note)
    pcall(function() GameMain:GetMod("NR_Art"):Flash(n,final and "lunar" or "moon",1) end)
end
function S:Report(n,p)
    local t=p.clan.shrine or {nights=0}
    local pair,eyes=self:Pair(n,p)
    local path=t.path or (lunar(n) and "lunar")
    local msg=iris():Name(n).." · Хьюга "..math.floor(p.clan.xp.Hyuga or 0).."%\n"..eyes..
        "\n"..(path=="lunar" and "Лунная школа · испытание не требуется" or
        path=="hamura" and "След силы Хамуры" or "Путь Хамуры · пройди испытание").." · ночей "..t.nights.."/3"
    if t.awake then
        return msg.."\nТенсейган · "..(pair and has(n,gift) and "обзор +10%" or "сила недоступна, прогресс сохранён")
    end
    if t.job then return msg.."\n"..t.job.label.." · "..t.job.elapsed.." / "..t.job.duration.." с" end
    local job,why=self:Offer(n,p)
    if t.note and not job then msg=msg.."\n"..t.note end
    return msg.."\n"..(why or "Три разные ночи по 300 ци. Каждую медитацию начни отдельно."),job
end
function S:Warning(p)
    local t=p and p.clan and p.clan.shrine
    return t and "\nЗамена глаза прервёт обряд или отключит Тенсейган. Прогресс сохранится." or ""
end
