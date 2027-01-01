local UI=GameMain:NewMod("NR_ClanBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function clans() return GameMain:GetMod("NR_Clans") end
local function laws() return GameMain:GetMod("NR_Laws") end
local function art() return GameMain:GetMod("NR_Art") end
local function name(n) return GameMain:GetMod("NR_Iris"):Name(n) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Наследие кланов") end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function usable(n)
    return n and n.IsAlive and n.IsDisciple and n.Camp==g_emFightCamp.Player
        and not GameMain:GetMod("NR_Family"):Minor(n.ID)
end
-- Keep delayed answers attached to the original NPC and the currently loaded save.
local function once(action)
    local m=main()
    local token={}
    m.clanRequest=token
    return function(value)
        if m.clanRequest~=token then return end
        m.clanRequest=nil
        local ok,err=pcall(action,value)
        if not ok then
            print("[NarutoUniverse] clans: "..tostring(err))
            info("Не удалось выполнить действие. Проверь журнал и заново выбери носителя.")
        end
    end
end
local function menu(n,title,msg,items)
    local labels,id={},n.ID
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(msg,title,labels,once(function(index)
        local entry=items[index+1]
        local actor=find(id)
        if entry and entry[2] and usable(actor) then entry[2](actor) end
    end))
end
function UI:Practice(c)
    local C=clans()
    return C.lines[c.school].name.." · "..math.floor(c.xp[c.school] or 0).."% · "..
        (c.training and "тренировка, 1 ци/с" or "тренировка выключена")
end
function UI:Report(n,p)
    local C,c=clans(),p.clan
    local text={name(n).." · "..C:Names(C:Blood(n)),self:Practice(c)}
    if c.partner then text[#text+1]="Вторая линия · "..C.lines[c.partner].name end
    for i,slot in ipairs(C.slots) do
        local skill=C.skills[C:Technique(c,slot)]
        if skill then
            text[#text+1]=C.keys[i].." · "..skill.name.." · "..C:Cost(c,slot).." ци · "..(C:Blocked(n,p,slot) or "готово")
        end
    end
    if c.shrine and c.shrine.awake then
        local s=GameMain:GetMod("NR_Lunar"):State(p)
        text[#text+1]="Тенсейган · "..s.xp.."% · сфер "..s.orbs.." · нагрузка "..string.format("%.1f",s.heat/5).."%"
    end
    return table.concat(text,"\n")
end
function UI:Laws(n)
    local L=laws()
    local items={}
    -- The catalog is only an information panel. Choosing an entry never
    -- changes the disciple's law, books, or current training school.
    for _,clan in ipairs(clans().order) do
        local c=clan
        items[#items+1]={clans().lines[c].name,function(actor)
            local choices={}
            for _,id in ipairs(L.order) do
                local key=id
                if L.defs[key].clan==c then
                    choices[#choices+1]={L.defs[key].name,function() info(L:Describe(key)) end}
                end
            end
            choices[#choices+1]={"Назад",function(v) self:Laws(v) end}
            choices[#choices+1]={"Закрыть"}
            menu(actor,"Законы · "..clans().lines[c].name,L:Report(actor),choices)
        end}
    end
    items[#items+1]={"Закрыть"}
    menu(n,"Каталог законов",L:Report(n),items)
end
function UI:Found(n)
    local C=clans()
    local items={}
    for i=2,#C.order do
        local k=C.order[i]
        local def=C.lines[k]
        if C:CanFound(n,k) then
            items[#items+1]={def.name.." · "..def.gift,function(actor)
                local text=name(actor).." · "..def.name.."\n"..def.gift.."\n"..
                    C.skills[def.basic].name.." / "..C.skills[def.advanced].name..
                    "\n\nНазначение основателя постоянно. Другие линии потомки получают в семье."
                menu(actor,"Основать клан",text,{{"Подтвердить",function(v)
                    local ok,reason=C:Found(v,k)
                    if ok then self:Open(v) else info(reason) end
                end},{"Отмена"}})
            end}
        end
    end
    items[#items+1]={"Законы культивации",function(actor) self:Laws(actor) end}
    items[#items+1]={"Отмена"}
    menu(n,"Основатель · "..name(n),"Выбери свободную роль основателя. При наличии крови можно основать только свою линию. Для основания Учиха используй Shift + U.",items)
end
function UI:Settings(n,p)
    local C,c=clans(),p.clan
    local items={}
    local function rotate(which)
        return function(actor)
            local ok,reason=C:Rotate(actor,p,which)
            if ok then self:Open(actor) else info(reason) end
        end
    end
    local lines=C:Blood(n)
    local count=#C:List(lines)
    if count-(lines.Uchiha and 1 or 0)>1 then
        items[#items+1]={"Следующая школа",rotate("school")}
    end
    if count>2 then items[#items+1]={"Сменить вторую линию",rotate("partner")} end
    items[#items+1]={"Карта наследия",function(actor) self:Card(actor,p) end}
    items[#items+1]={"Назад",function(actor) self:Open(actor) end}
    menu(n,"Выбор линий",self:Report(n,p).."\n\nСмена школы приостанавливает тренировку. Откаты сохраняются. Учиха развивают глаза через Shift + I.",items)
end
function UI:Wheel(n,p,first)
    local L=GameMain:GetMod("NR_Lunar")
    local s=L:State(p)
    local why=L:WheelReason(n,s)
    if why then return info(why) end
    if main().focus~=n.ID or main().people[n.ID]~=p then return info("Выбор ученика изменился.") end
    local warned=L:WheelBreaks(n,s)
    local list,items=L:Centers(n),{}
    first=first or 1
    if first>#list then first=1 end
    for i=first,math.min(first+4,#list) do
        local id=list[i].id
        local v=find(id)
        if v then
            local title=id==n.ID and "Вокруг себя" or name(v).." · №"..id
            items[#items+1]={title,function(actor) L:Wheel(actor,p,id,warned) end}
        end
    end
    if first>1 then items[#items+1]={"Назад",function(actor) self:Wheel(actor,p,first-5) end} end
    if first+4<#list then items[#items+1]={"Далее",function(actor) self:Wheel(actor,p,first+5) end} end
    items[#items+1]={"Отмена"}
    local left=s.orbs-L.wheel.orbs
    local after=warned and "После приёма покров распадётся." or
        "Останется сфер · "..left.." · щит +"..(2*left).."%."
    menu(n,"Серебряное колесо · центр вихря",name(n).." · 3 сферы и 360 ци · нагрузка +15 · откат 32 с.\n"..
        "Выбери себя или союзника в пределах 16 клеток. В радиусе 8 клеток вихрь оттолкнёт до четырёх врагов.\n"..after,items)
end
function UI:Gold(n,p,first)
    local L=GameMain:GetMod("NR_Lunar")
    local s=L:State(p)
    local why=L:GoldReason(n,s)
    if why then return info(why) end
    if main().focus~=n.ID or main().people[n.ID]~=p then return info("Выбор ученика изменился.") end
    local warned=L:GoldBreaks(n,s)
    local list,items=L:GoldTargets(n),{}
    if #list==0 then return info("В пределах 24 клеток нет сражающихся противников.") end
    first=first or 1
    if first>#list then first=1 end
    for i=first,math.min(first+4,#list) do
        local id=list[i].id
        local v=find(id)
        if v then
            local title=name(v).." · №"..id.." · "..math.ceil(math.sqrt(list[i].dist)).." кл."
            items[#items+1]={title,function(actor) L:Gold(actor,p,id,warned) end}
        end
    end
    if first>1 then items[#items+1]={"Назад",function(actor) self:Gold(actor,p,first-5) end} end
    if first+4<#list then items[#items+1]={"Далее",function(actor) self:Gold(actor,p,first+5) end} end
    items[#items+1]={"Отмена"}
    local left=s.orbs-L.gold.orbs
    local after="Останется сфер · "..left.." · щит +"..(2*left).."%."
    if warned then after=after.." Возможен распад покрова!" end
    menu(n,"Золотое колесо · направление удара",name(n).." · 6 сфер и 650 ци · нагрузка +25 · откат 60 с.\n"..
        "Через 1 с клинок ударит по полосе 24 × 3 клетки. До пяти врагов. Направление закрепится при выборе.\n"..
        after.." При промахе плата за удар не взимается.",items)
end
function UI:Guard(n,p,first,current)
    local L=GameMain:GetMod("NR_Lunar")
    local s=L:State(p)
    local why=L:GuardReason(n,s)
    if why then return info(why) end
    if main().focus~=n.ID or main().people[n.ID]~=p then return info("Выбор ученика изменился.") end
    local warned=L:GuardRisk(n,s)
    local list,items=L:GuardAllies(n),{}
    if #list==0 then return info("Нужен другой внутренний ученик в пределах 16 клеток.") end
    first=first or 1
    if first>#list then first=1 end
    for i=first,math.min(first+4,#list) do
        local entry=list[i]
        local id=entry.id
        local v=find(id)
        if v then
            local title=name(v).." · №"..id.." · "..math.ceil(math.sqrt(entry.dist)).." кл. · "..
                (entry.taken and "под охраной" or "врагов "..entry.count)
            items[#items+1]={title,function(actor)
                if current then
                    local selected,record=current()
                    if not selected or selected.ID~=actor.ID or record~=p then return info("Выбор ученика изменился.") end
                end
                L:Guard(actor,p,id,warned)
            end}
        end
    end
    if first>1 then items[#items+1]={"Назад",function(actor) self:Guard(actor,p,first-5,current) end} end
    if first+4<#list then items[#items+1]={"Далее",function(actor) self:Guard(actor,p,first+5,current) end} end
    items[#items+1]={"Отмена"}
    menu(n,"Лунный страж · кого охранять?",name(n).." · 900 ци · нагрузка +35 · откат 120 с.\n"..
        "9 → 0 сфер · щит +18% → +0%. Охрана 15 с, до пяти ударов по ближайшему врагу в радиусе 8 клеток."..
        (warned and "\nВнимание! Из-за нагрузки или нехватки ци покров может распасться." or ""),items)
end
function UI:Shrine(n,p)
    local S=GameMain:GetMod("NR_Shrine")
    local msg,offer=S:Report(n,p)
    local t=p.clan.shrine
    local items={}
    if t and t.awake then
        local L=GameMain:GetMod("NR_Lunar")
        local status,target=L:Report(n,p)
        msg=msg.."\n"..status
        local active=L:State(p).active or false
        items[1]={active and "Снять покров · Alt + Q" or "Включить покров · Alt + Q",function(actor)
            if (L:State(p).active or false)==active then L:Toggle(actor,p) end
            self:Shrine(actor,p)
        end}
        if target then
            local id=target.ID
            items[2]={"Сферическая защита · Alt + E",function(actor)
                L:Protect(actor,p,id)
                self:Shrine(actor,p)
            end}
        end
        if L:State(p).xp>=50 then
            items[#items+1]={"Серебряное колесо · Alt + R",function(actor) self:Wheel(actor,p) end}
        end
        if L:State(p).xp>=75 then
            items[#items+1]={"Золотое колесо · Alt + T",function(actor) self:Gold(actor,p) end}
        end
        if L:State(p).xp>=100 then
            items[#items+1]={"Лунный страж · Alt + G",function(actor) self:Guard(actor,p) end}
        end
    elseif t and t.job then
        local job=t.job
        items[1]={"Прервать обряд",function(actor)
            if t.job==job then S:Stop(actor,t,"Обряд остановлен.") end
            self:Shrine(actor,p)
        end}
    elseif offer then
        items[1]={offer.label,function(actor)
            local text=offer.kind=="trial" and
                "На воде дрожат два отражения луны. Удержи их вместе, чтобы получить след силы Хамуры." or
                "Свет проходит по меридианам к глазам. Закончи медитацию до рассвета."
            text=name(actor).." · "..offer.duration.." с · "..offer.price.." ци\n"..text..
                "\nОставайся дома вне боя. Ци списывается только при успехе. После третьей ночи Тенсейган даст +10% к обзору."
            menu(actor,offer.label,text,{{"Отмена"},{"Начать обряд",function(v)
                local why=S:Begin(v,p,offer)
                if why then return info(why) end
                self:Shrine(v,p)
            end}})
        end}
    end
    items[#items+1]={"К клану",function(actor) self:Open(actor) end}
    items[#items+1]={"Закрыть"}
    menu(n,"Зов Луны · святилище Хьюга",msg,items)
end
local crimsonNames={drop="Первая капля",thread="Багряная нить",deep="Из глубины",split="Два притока"}
function UI:CrimsonTargets(n,kind,first,page)
    local F=GameMain:GetMod("NR_CrimsonFlow")
    local list=F:Targets(n,kind,first)
    local items={}
    page=page or 1
    if page>#list then page=1 end
    for i=page,math.min(page+4,#list) do
        local v=list[i]
        local id=v.ID
        items[#items+1]={name(v).." · "..math.floor(v.LingV/v.MaxLing*100).."% ци",function(actor)
            if kind=="split" and not first then return self:CrimsonTargets(actor,kind,id) end
            local ids=first and {first,id} or {id}
            local preview,why=F:Preview(actor,kind,ids)
            if not preview then return info(why) end
            local text="Расход мастера за порцию: "..preview.cost.." ци. Резерв: "..preview.reserve..". Радиус: "..preview.range.."."
            for i,target in ipairs(ids) do text=text.."\n"..name(find(target)).." получит "..preview.receive[i].." ци." end
            if preview.channel then text=text.."\nПервая порция через 1 с, не более 6. Перед каждой расчёт повторяется." end
            menu(actor,"Подтвердить передачу",text,{{"Подтвердить",function(who)
                local now,reason=F:Preview(who,kind,ids)
                if not now then return info(reason) end
                if now.cost~=preview.cost or now.reserve~=preview.reserve or now.receive[1]~=preview.receive[1]
                    or now.receive[2]~=preview.receive[2] then
                    return info("Запас или цели изменились. Открой подтверждение заново.")
                end
                local ok,out,cost=F:Begin(who,kind,ids)
                if not ok then return info(out) end
                if out then info("Получено "..out.." ци при расходе "..cost..".") else self:Crimson(who) end
            end},{"Отмена"}})
        end}
    end
    if page>1 then items[#items+1]={"Предыдущие",function(actor) self:CrimsonTargets(actor,kind,first,page-5) end} end
    if page+4<#list then items[#items+1]={"Следующие",function(actor) self:CrimsonTargets(actor,kind,first,page+5) end} end
    items[#items+1]={"Назад",function(actor) self:Crimson(actor) end}
    menu(n,"Выбери "..(first and "второго союзника" or "союзника"),"Список ближайших допустимых целей по доле оставшейся ци.",items)
end
function UI:Crimson(n)
    local F=GameMain:GetMod("NR_CrimsonFlow")
    if not laws():MayUse(n,"CrimsonSpring",1) then return info("Нужен собственный закон и изученная Первая капля.") end
    local s=F:State(n)
    local items={}
    local text=string.format("Резерв %d%% · %g / %g ци",s.reserve,n.LingV,n.MaxLing)
    if s.channel then
        text=text.."\nПередано порций: "..s.channel.index.." из 6."
        items[#items+1]={"Оборвать нить",function(actor) F:Cancel(actor.ID) self:Crimson(actor) end}
    else
        for _,k in ipairs(F:Options(n)) do
            local kind=k
            local cd=math.max(s.cd[kind] or 0,s.lock or 0)
            items[#items+1]={crimsonNames[kind]..(cd>0 and " · откат "..math.ceil(cd).." с" or ""),function(actor)
                self:CrimsonTargets(actor,kind)
            end}
        end
        if laws():MayUse(n,"CrimsonSpring",14) then
            for _,value in ipairs({20,30,50}) do
                local reserve=value
                if reserve~=s.reserve then items[#items+1]={"Резерв "..reserve.."%",function(actor)
                    local ok,why=F:Configure(actor,reserve,s.measure,s.small)
                    if not ok then return info(why) end
                    self:Crimson(actor)
                end} end
            end
        end
        if laws():MayUse(n,"CrimsonSpring",25) then
            items[#items+1]={s.small and "Наполнять до 100%" or "Наполнять до 80%",function(actor)
                local ok,why=F:Configure(actor,s.reserve,s.measure,not s.small)
                if not ok then return info(why) end
                self:Crimson(actor)
            end}
        end
        if s.last then text=text.."\n"..s.last end
    end
    items[#items+1]={"Назад",function(actor) self:Open(actor) end}
    items[#items+1]={"Закрыть"}
    menu(n,"Багряный источник",text,items)
end
local scarletNames={step="Уйти с линии",answer="Алый ответ",feint="Ложный шаг",spark="Последняя искра",circle="Непогасший круг"}
function UI:ScarletTargets(n,allies,page)
    local S=GameMain:GetMod("NR_Scarlet")
    local list=S:Targets(n,allies)
    local items={}
    page=page or 1
    if page>#list then page=1 end
    for i=page,math.min(page+4,#list) do
        local id=list[i].ID
        items[#items+1]={name(list[i]).." · №"..id,function(actor)
            local title=allies and "Отдать защиту" or "Взять на заметку"
            local text=allies and "Потратить 3 отметки и 180 ци на защиту союзника?" or "Смена противника снимет накопленные отметки и окно ответа."
            menu(actor,title,text,{{"Подтвердить",function(who)
                local ok,why
                if allies then ok,why=S:Use(who,"circle",id) else ok,why=S:Select(who,id) end
                if not ok then return info(why) end
                self:Scarlet(who)
            end},{"Отмена"}})
        end}
    end
    if page>1 then items[#items+1]={"Предыдущие",function(actor) self:ScarletTargets(actor,allies,page-5) end} end
    if page+4<#list then items[#items+1]={"Следующие",function(actor) self:ScarletTargets(actor,allies,page+5) end} end
    items[#items+1]={"Назад",function(actor) self:Scarlet(actor) end}
    menu(n,"Алое отражение",allies and "Союзник в радиусе 10" or "Выбери сражающегося врага",items)
end
function UI:Scarlet(n)
    if not laws():MayUse(n,"ScarletReflection",1) then return info("Нужен собственный закон и Первый след.") end
    local S=GameMain:GetMod("NR_Scarlet")
    local s=S:State(n)
    local v=find(s.target)
    local text=string.format("Цель: %s · отметок %d · контакт %.1f с · окно %.1f с",v and name(v) or "нет",s.marks,s.contact,s.window)
    local items={{"Взять на заметку",function(actor) self:ScarletTargets(actor,false) end}}
    for _,k in ipairs({"step","answer","feint","spark","circle"}) do
        local id=k
        local def,why=S:Ready(n,id)
        if def then items[#items+1]={scarletNames[id].." · "..def.cost.." ци",function(actor)
            if id=="circle" then return self:ScarletTargets(actor,true) end
            menu(actor,scarletNames[id],"Цена "..def.cost.." ци. Отметки будут потрачены.",{{"Подтвердить",function(who)
                local ok,reason=S:Use(who,id)
                if not ok then return info(reason) end
                self:Scarlet(who)
            end},{"Отмена"}})
        end}
        else text=text.."\n"..scarletNames[id].." · "..why end
    end
    items[#items+1]={"Закрыть"}
    menu(n,"Алое отражение",text,items)
end
function UI:Open(n)
    local C=clans()
    local p=C:Select(n)
    if not p then return info("Нужен взрослый носитель нового клана.") end
    local c=p.clan
    local options={}
    if (c.xp[c.school] or 0)<100 then
        options[#options+1]={c.training and "Остановить тренировку" or "Тренироваться · 1 ци/с",function(actor)
            if not c.training and actor.LingV<1 then return info("Недостаточно ци.") end
            c.training=not c.training
            GameMain:GetMod("NR_Iris"):Say(actor,self:Practice(c))
        end}
    end
    if n.LuaHelper:CheckFeature("NR_Blood_Hyuga") then
        options[#options+1]={"Святилище Хьюга",function(actor) self:Shrine(actor,p) end}
    end
    options[#options+1]={"Выбор линий",function(actor) self:Settings(actor,p) end}
    options[#options+1]={"Применить приём",function(actor)
        local skills={}
        for _,k in ipairs(C.slots) do
            local slot=k
            local def=C.skills[C:Technique(c,slot)]
            if def then
                skills[#skills+1]={def.name,function(v) C:Cast(v,p,slot) end}
            end
        end
        skills[#skills+1]={"Отмена"}
        menu(actor,"Приёмы",self:Report(actor,p),skills)
    end}
    for i=2,#C.order do
        if C:CanFound(n,C.order[i]) then
            options[#options+1]={"Основать клан",function(actor) self:Found(actor) end}
            break
        end
    end
    if laws():MayUse(n,"ScarletReflection",1) then
        options[#options+1]={"Алое отражение",function(actor) self:Scarlet(actor) end}
    end
    if laws():MayUse(n,"CrimsonSpring",1) then
        options[#options+1]={"Багряный источник",function(actor) self:Crimson(actor) end}
    end
    options[#options+1]={"Законы культивации",function(actor) self:Laws(actor) end}
    options[#options+1]={"Закрыть"}
    menu(n,"Наследие кланов",self:Report(n,p).."\n\nShift + A · карта наследия",options)
end
function UI:Choose(n)
    local C=clans()
    if not usable(n) or n.LuaHelper:GetAge()<18 then return info("Нужен взрослый внутренний ученик от 18 лет.") end
    if C:HasNew(n) then return self:Open(n) end
    local p=main().people[n.ID]
    if n.LuaHelper:CheckFeature("NR_Blood_Uchiha") then
        local items={{"Законы культивации",function(actor) self:Laws(actor) end}}
        if laws():MayUse(n,"ScarletReflection",1) then items[#items+1]={"Алое отражение",function(actor) self:Scarlet(actor) end} end
        items[#items+1]={"Закрыть"}
        return menu(n,"Наследие Учиха","Управление глазами · Shift + I. Для основания Учиха используй Shift + U.",items)
    end
    if p and p.iris then return menu(n,"Наследие кланов","Пересадка не даёт права основать другой клан.",
        {{"Законы культивации",function(actor) self:Laws(actor) end},{"Закрыть"}}) end
    self:Found(n)
end

local function short(s,max)
    local count=0
    for pos in s:gmatch("()[%z\1-\127\194-\244]") do
        count=count+1
        if count>max then return s:sub(1,pos-1).."…" end
    end
    return s
end
local function emblem(paint,x,y,key,tint)
    local function dot(a,b,r,color) paint("disk",x+a-r,y+b-r,r*2,r*2,color or tint) end
    local function ring(r,color)
        dot(0,0,r,color)
        dot(0,0,r-2,"191520")
    end
    ring(23)
    if key=="Senju" then
        for i=-1,1 do
            dot(i*9,math.abs(i)*7-8,6)
            dot(i*9+2,math.abs(i)*7-6,4,"191520")
        end
        paint("rect",x-1,y-4,2,18,tint)
        for i=1,5 do dot(-i*1.5,9-i*1.4,1.3) dot(i*1.5,9-i*1.4,1.3) end
    elseif key=="Hyuga" then
        ring(12)
        dot(0,0,6)
        for i=1,8 do dot(17*math.sin(math.pi*i/4),17*math.cos(math.pi*i/4),1.7) end
    elseif key=="Uzumaki" then
        for i=0,64 do
            local a,r=i*0.18,i*0.23+1
            dot(r*math.cos(a),r*math.sin(a),1.9)
        end
    else
        dot(0,0,6)
        for i=1,3 do
            local a=math.pi*2*i/3
            dot(14*math.cos(a),14*math.sin(a),4)
        end
    end
end
function UI:Layout(n,p,paint)
    local C,c=clans(),p.clan
    local lines=C:Blood(n)
    local gold,fg,dim="E6B676","FAEDD9","BCADB4"
    local function rect(x,y,w,h,tint) paint("rect",x,y,w,h,tint) end
    local function text(x,y,w,size,tint,s) paint("text",x,y,w,size+10,tint,s,size) end
    local active=C.lines[c.school]
    local L=GameMain:GetMod("NR_Lunar")
    local s=L:State(p)
    local footer=s and 608 or 482
    rect(0,0,792,footer+50,"16131B")
    rect(0,0,6,74,active.color)
    text(24,16,370,12,gold,"КНИГА КЛАНОВ    /    НАСЛЕДИЕ")
    text(23,36,350,25,fg,short(name(n),19))
    text(408,18,360,17,active.color,"Школа · "..active.name)
    text(408,46,360,13,dim,c.training and "Идёт тренировка · 1 ци/с" or "Тренировка выключена")
    for i,k in ipairs(C.order) do
        local x=24+(i-1)*188
        local def=C.lines[k]
        local tint=lines[k] and def.color or "655D70"
        rect(x,89,180,118,"251F2B")
        if c.school==k or c.partner==k then rect(x,89,180,3,tint) end
        emblem(paint,x+33,127,k,tint)
        text(x+64,105,110,17,lines[k] and fg or dim,def.name)
        local label=not lines[k] and "нет крови" or k=="Uchiha" and "Shift + I" or math.floor(c.xp[k] or 0).."%"
        text(x+64,131,110,14,tint,label)
        text(x+12,161,160,12,dim,lines[k] and def.gift or "—")
        rect(x+12,187,156,3,"493F50")
        local v=k=="Uchiha" and (lines[k] and 100 or 0) or (c.xp[k] or 0)
        if v>0 then rect(x+12,187,1.56*v,3,tint) end
    end
    local pair=c.partner and (active.name.." + "..C.lines[c.partner].name) or "Одна линия"
    text(24,228,302,13,gold,"ПРИЁМЫ")
    text(497,226,272,15,fg,pair)
    for i,slot in ipairs(C.slots) do
        local y=255+(i-1)*71
        local def=C.skills[C:Technique(c,slot)]
        local reason=C:Blocked(n,p,slot)
        local tint=i==3 and gold or active.color
        rect(24,y,744,64,"231F29")
        rect(24,y,3,64,tint)
        text(38,y+20,103,14,tint,C.keys[i])
        text(141,y+9,335,17,fg,def and def.name or "Совместный приём")
        text(141,y+35,348,13,dim,def and def.text or "Доступен потомкам двух кланов")
        text(497,y+10,256,14,fg,def and (C:Cost(c,slot).." ци   /   "..def.cd.." с") or "—")
        text(497,y+35,260,12,reason and dim or "58DDB1",reason or "Готово")
    end
    if s then
        local cyan="78EBDE"
        local cap=L:Limit(s)
        local heat=s.heat>=400 and "FF926E" or cyan
        rect(24,472,744,120,"17262B")
        rect(24,472,3,120,cyan)
        text(38,482,220,16,cyan,"Тенсейган · "..s.xp.."%")
        text(38,512,225,13,fg,"Alt + Q · "..(s.active and "снять покров" or "покров"))
        local mode=s.lock and "Перегрузка до 40%" or s.active and "Скорость +15% · 18 ци/с" or
            s.cd>0 and ("Откат "..s.cd.." с") or "Включение · 180 ци"
        text(38,537,227,13,dim,mode)
        text(271,482,223,15,fg,"Сферы "..s.orbs.."/"..cap..(s.active and (" · щит +"..(2*s.orbs).."%") or ""))
        for j=1,9 do
            local x=272+(j-1)*23
            paint("disk",x,513,15,15,j<=s.orbs and cyan or j<=cap and "597D81" or "304149")
            if j<=cap then paint("disk",x+2,515,11,11,j<=s.orbs and "19232F" or "17262B") end
            if j<=s.orbs then paint("disk",x+4,516,4,4,"DCFFF7") end
        end
        local timer=s.orbs==cap and "Запас полон" or ("До сферы · "..(6-s.regen).." с"..(s.active and "" or " · пауза"))
        text(271,537,216,13,dim,timer)
        text(497,482,260,15,heat,"Нагрузка · "..string.format("%.1f",s.heat/5).."%")
        rect(497,509,246,4,"37494A")
        if s.heat>0 then rect(497,509,246*s.heat/500,4,heat) end
        local ward=s.xp<25 and "с 25%" or s.wardCD>0 and (s.wardCD.." с") or "2 сферы"
        text(497,517,264,13,fg,"Alt + E · защита · "..ward)
        local wheel=s.xp<50 and "с 50%" or (s.wheelCD or 0)>0 and (s.wheelCD.." с") or "3 сферы"
        text(497,534,264,13,fg,"Alt + R · вихрь · "..wheel)
        local blade=s.xp<75 and "с 75%" or s.golden and "прицел" or
            (s.goldCD or 0)>0 and (math.ceil(s.goldCD).." с") or "6 сфер"
        text(497,551,264,13,gold,"Alt + T · клинок · "..blade)
        local g=s.guardian
        local guard=s.xp<100 and "с 100%" or g and ("№"..g.allyId.." · "..math.ceil(g.left).." с") or
            (s.guardCD or 0)>0 and (math.ceil(s.guardCD).." с") or "9 сфер"
        text(497,568,264,13,cyan,"Alt + G · страж · "..guard)
    end
    rect(0,footer,792,50,"221C25")
    text(23,footer+15,551,14,fg,"Shift + W   ·   Выбрать ученика и настроить приёмы")
    text(595,footer+15,186,14,gold,"Shift + A   ·   Закрыть")
end
function UI:Card(n,p)
    local ok=art():Panel("clans",792,p.clan.shrine and p.clan.shrine.awake and 658 or 532,function(paint) self:Layout(n,p,paint) end)
    if not ok then info(self:Report(n,p)) end
end
function UI:Key(id,current)
    local m,A=main(),art()
    local card=A.panelKind=="clans"
    if A.panel then A:Close() end
    m.clanRequest=nil
    if id=="NR_ClanCard" and card then return end
    if id=="NR_ClanChoose" then
        return CS.Wnd_SelectNpc.Instance:Select(WorldLua:GetSelectNpcCallback(once(function(result)
            if not result or result.Count~=1 then return end
            local n=find(result[0])
            if n then self:Choose(n) end
        end)),g_emNpcRank.Disciple,1,1,nil,nil,XT("Выбери взрослого ученика для управления кланом"))
    end
    local n=find(m.focus)
    local p=n and m.people[n.ID]
    if not usable(n) or not p or not p.clan then return info("Сначала выбери носителя через Shift + W.") end
    if id=="NR_ClanCloak" then return GameMain:GetMod("NR_Lunar"):Toggle(n,p) end
    if id=="NR_ClanGuard" then return self:Guard(n,p,nil,current) end
    if id=="NR_ClanGold" then return self:Gold(n,p) end
    if id=="NR_ClanWheel" then return self:Wheel(n,p) end
    if id=="NR_ClanWard" then return GameMain:GetMod("NR_Lunar"):Protect(n,p) end
    if id=="NR_ClanCard" then return self:Card(n,p) end
    local slot=({NR_ClanBasic="basic",NR_ClanAdvanced="advanced",NR_ClanMix="pair"})[id]
    if slot then clans():Cast(n,p,slot) end
end
