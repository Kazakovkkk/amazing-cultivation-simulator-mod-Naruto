-- A donated Rinnegan occupies one physical slot. Its techniques have
-- independent timers and keep the original owner's ID for inheritance.
local T=GameMain:NewMod("NR_Ring")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function R() return GameMain:GetMod("NR_Rinne") end
local function E() return GameMain:GetMod("NR_Iris") end
local function get(id) return ThingMgr:FindThingByID(id) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Пересадка Риннегана") end
local function adult(n)
    return GameMain:GetMod("NR_Elements"):Eligible(n) and n.FightBody and not n.FightBody.IsFighting
end
local sides={left="левый",right="правый"}
local other={left="right",right="left"}
function T:Partner(n,p,side)
    local a=p and p.iris
    local second=a and a[other[side]]
    if E():Sees(second) then return a.eternal and "Вечный Мангекё" or "Мангекё",other[side] end
    for i=3,1,-1 do
        if n.LuaHelper:CheckFeature("NR_Eye_Sharingan_"..i) then return "Шаринган · "..i,nil,i end
    end
    if n.LuaHelper:CheckFeature("NR_Blood_Hyuga") then return "Бьякуган" end
    return "Обычный глаз"
end
local function check(job,side)
    local m=main()
    local n,v=get(job.from),get(job.to)
    local p,q=m.people[job.from],m.people[job.to]
    if m.clinic or not adult(n) or not adult(v) or job.from==job.to or m.focus~=job.from or p~=job.donor
        or q~=job.patient or p.active or (q and q.active) then
        return "Выбор изменился или ученики недоступны. Оба должны закрыть глаза вне боя."
    end
    if q and q.karma and (q.karma.active or q.karma.side==side) then
        return "Отключи Кокуган и выбери свободную сторону."
    end
    local r=p.rinne
    if not r or r.stage<1 or r.lock>0 or r.donated or r.implant or not R():Native(n,p)
        or p.iris.heir then return "Нужны два собственных глаза Риннегана без блокировки." end
    local a=q and q.iris
    local old=q and q.rinne
    if (old and (old.stage>0 or old.trial or old.recovery>0 or old.graft or old.practice or old.route))
        or (a and (a.heir or a.ring or (a.attempt or 0)>0)) or (q and q.trial) then
        return "У получателя уже есть путь Риннегана, обязательство или незавершённое лечение."
    end
    if not side then return end
    if not sides[side] then return "Выбери один глаз." end
    local eye=a and a[side]
    if eye and not eye.gone and eye.owner~=v.ID then return "Эту сторону уже занимает донорский глаз." end
    if not GameMain:GetMod("NR_Clinic"):Ready(job) or m.doctor~=job.doctor then
        return "Shift + D · нужен отдельный врач с медициной от 6 и глазная мазь."
    end
    if v.LingV<500 then return "Получателю нужно 500 ци." end
end
local function transplant(job,side)
    local m=main()
    local n,v=get(job.from),get(job.to)
    local p=job.donor
    local g=GameMain:GetMod("NR_Personal"):Ensure(n,p)
    local function gift(e) return e and {id=e.id,xp=0,cd=e.cd} end
    local personal={owner=n.ID,first=gift(g.first),second=gift(g.second)}
    local q=m:Recipient(v)
    local a=E():Ensure(v,q) or {xp=0,armorCD=0,color=3,weapon=1}
    local partner,key,tomoe=T:Partner(v,q,side)
    local name=E():Name(n)
    local receiver=E():Name(v)
    m:Spend(v,500)
    m.salve=m.salve-1
    p.iris[side].gone=true
    p.rinne.donated=side
    q.iris=a
    a.displaced,a[side]=a[side],nil
    a.ring,a.borrowed,a.outsider=side,true,not v.LuaHelper:CheckFeature("NR_Blood_Uchiha")
    q.quiet=false
    local r=R():State(q)
    r.stage,r.xp,r.selected=1,0,true
    r.implant,r.origin,r.personal=n.ID,name,personal
    r.partner,r.other,r.tomoe=partner,key,tomoe
    m.focus=v.ID
    E():History(p.iris,"Риннеган · "..sides[side].." глаз → "..receiver)
    E():History(a,"Риннеган · "..sides[side].." глаз от "..name.." · рядом "..partner)
    E():Refresh(n,p)
    E():Refresh(v,q)
    GameMain:GetMod("NR_Art"):Flash(v,"rinne",1)
    E():Say(v,"Пересадка завершена. Shift + O · снять повязку. Ctrl + M · развитие.")
end
-- Each click consumes a unique transient token. A save/load, changing
-- selection or opening another offer invalidates the previous callback.
local function ask(title,body,items,fn)
    local m=main()
    local token={}
    m.ringRequest=token
    WorldLua:ShowStoryBox(body,title,items,function(index)
        if m.ringRequest~=token then return end
        m.ringRequest=nil
        if index>=0 and index<#items-1 then fn(index) end
    end)
end
function T:Offer(n,p,v)
    local m=main()
    if m.clinic then return info("Сначала заверши предыдущую операцию.") end
    local job={from=n.ID,to=v.ID,donor=p,patient=m.people[v.ID],doctor=m.doctor}
    local why=check(job)
    if why then return info(why) end
    if job.patient then E():Ensure(v,job.patient) end
    local g=GameMain:GetMod("NR_Personal"):Ensure(n,p)
    local skills=GameMain:GetMod("NR_Personal").skills
    local names=skills[g.first.id].name..(g.second and " и "..skills[g.second.id].name or "")
    local who=E():Name(n).." → "..E():Name(v)
    ask("Передача одного Риннегана",who.."\nВыбери сторону. Донор навсегда потеряет этот глаз и Сусаноо. Второй глаз останется у него.",
        {"Левый глаз","Правый глаз","Отмена"},function(index)
        local side=index==0 and "left" or "right"
        local reason=check(job,side)
        if reason then return info(reason) end
        local a=job.patient and job.patient.iris
        local old=a and a[side]
        local loss=old and not old.gone and ("«"..E().skills[old.skill].name.."»") or "прежний глаз"
        local partner=T:Partner(v,job.patient,side)
        local msg=who.." · "..sides[side].." глаз\nПолучатель навсегда заменит "..loss..". Второй глаз · "..partner..
            "\nДонор теряет один глаз и Сусаноо. Стадия получателя · I. Дар с III стадии · "..names..
            "\nРасход ци ×3, нагрузка ×2. При истощении возможен обморок. Shift + O · повязка."..
            "\nЦена · 500 ци и одна мазь. Операция необратима."
        msg=msg..GameMain:GetMod("NR_Shrine"):Warning(job.patient)
        ask("Подтверждение пересадки",msg,{"Пересадить","Отмена"},function()
            local err=check(job,side)
            if err then return info(err) end
            if (a and a[side])~=old or T:Partner(v,job.patient,side)~=partner or p.rinne.personal~=g then
                return info("Условия изменились. Повтори выбор.")
            end
            transplant(job,side)
        end)
    end)
end
function T:Combo(n,p)
    local r=p.rinne
    if not R():Active(p) then return E():Say(n,"Открой Риннеган.") end
    if r.other and E():Sees(p.iris[r.other]) then
        return GameMain:GetMod("NR_Duel"):Cast(n,p,r.other)
    end
    if r.tomoe then
        return E():Say(n,"Шаринган · его бонусы уже действуют вместе с Риннеганом.")
    end
    if p.clan and p.clan.school=="Hyuga" then
        return GameMain:GetMod("NR_Clans"):Cast(n,p,"basic")
    end
    E():Say(n,r.partner=="Бьякуган" and "Выбери школу Хьюга через Shift + W." or "У второго глаза нет доступной техники.")
end
function T:Exhaust(n,p)
    local r=p.rinne
    r.lock=math.max(r.lock,10)
    r.selected=true
    local ok,res=pcall(function() return n.LuaHelper:AddModifier("NR_RinneFaint") end)
    E():Say(n,ok and res and "Истощение · обморок на 10 с. Повязка наложена." or "Истощение · повязка на 10 с.")
end
