local U=GameMain:NewMod("NR_MoonBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function moon() return GameMain:GetMod("NR_Moon") end
local function family() return GameMain:GetMod("NR_Family") end
local function name(n) return GameMain:GetMod("NR_Iris"):Name(n) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Лунные врата") end
local function calendar()
    if world and world.DayCount and world.DaySecond then return world.DayCount+world.DaySecond/(DAY_SECOND or 600) end
end
local function menu(title,msg,items)
    local m,token=main(),{}
    local s,phase=m.moon,m.moon.phase
    m.moonRequest=token
    local labels={}
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(msg,title,labels,function(index)
        if m.moonRequest~=token or s~=m.moon then return end
        m.moonRequest=nil
        if phase~=s.phase then return info("Событие изменилось. Открой Ctrl + F заново.") end
        local entry=items[index+1]
        if not entry or not entry[2] then return end
        local ok,err=pcall(entry[2])
        if not ok then
            print("[NarutoUniverse] moon · "..tostring(err))
            return info("Проверь журнал Лунных врат через Ctrl + F.")
        end
    end)
end
local function refresh(why)
    if why then return info(why) end
    U:Open()
end
local choices={
    refuge={"Дать убежище","Через 10 дней Садовник потребует выдать беглеца. За 600 ци можно освободить сосуд, получить одну Лунную печать и пригласить Хранителя в секту. Другие сделки закроются."},
    expel={"Изгнать обоих","Врата закроются навсегда. У секты останется осколок печати. Хранитель не вступит в секту. Изучение осколка появится позднее."},
    pact={"Договор с Садовником","Садовник заберёт Хранителя и оставит чертёж боевой Кармы. Сменить решение нельзя. Откроется событие «Пустой сосуд» для одного ученика."}
}
function U:Decision(key)
    local choice=choices[key]
    menu(choice[1],choice[2],{{"Отмена"},{"Подтвердить",function() refresh(moon():Choose(key,calendar())) end}})
end
function U:Admission(n,sex)
    local id=n.ID
    local who=sex==1 and "мужчина" or "женщина"
    menu("Принять Хранителя","Возле ученика "..name(n).." появится новый взрослый персонаж ("..who.."). Кровь Ооцуцуки · 100%. Подготовь место в секте и сохрани игру в отдельный слот. Изменить выбор после приёма нельзя.",{
        {"Отмена"},{"Принять в секту",function() refresh(moon():Recruit(id,sex)) end}})
end
local function heirs() return GameMain:GetMod("NR_Heir") end
function U:ConfirmTrial(p,offer)
    local def=heirs().schools[offer.school]
    local cost=offer.duration*offer.rate
    local text=p.name.." · №"..p.id.."\n"..def.name.." · "..def.gift..
        "\nКровь Ооцуцуки · "..family():Share(offer.before).." → "..family():Share(offer.after)..
        "\n"..offer.duration.." с × "..offer.rate.." ци/с = "..cost.." ци."
    if offer.previous then
        text=text.."\nПредыдущая школа сменится после обучения. Повторного усиления крови и траты печати нет."
    else
        text=text.."\nПосле успеха уйдёт одна Лунная печать. Изменение крови постоянно и повлияет только на будущие зачатия."
        local h=family():House(p.union)
        if h and h.pending then text=text.."\nОжидаемый ребёнок сохранит "..family():Share(h.pending.otsutsuki or 0).."." end
    end
    text=text.."\nОставайся дома вне боя с закрытыми глазами. При срыве потраченная ци не возвращается."
    menu("Лунная печать · подтверждение",text,{{"Отмена"},{"Начать обряд",function()
        refresh(heirs():Begin(offer))
    end}})
end
function U:Schools(p)
    local H=heirs()
    local lines,items={},{}
    for _,k in ipairs(H.order) do
        local def=H.schools[k]
        local offer,why=H:Quote(p.id,k)
        lines[#lines+1]=def.name.." · "..def.gift..(why and ("\n"..why) or "")
        if offer then items[#items+1]={def.name,function() self:ConfirmTrial(p,offer) end} end
    end
    items[#items+1]={"Назад",function() self:Heirs(1) end}
    menu(p.name.." · "..family():Share(p.otsutsuki),table.concat(lines,"\n\n"),items)
end
function U:Heirs(first)
    local s=main().moon
    local H=heirs()
    local t=s.trial
    if t then
        return menu("Испытание наследника",H:Progress(t).."\nПри остановке печать останется в секте. Потраченная ци не вернётся.",{
            {"Продолжить обряд"},{"Прервать обряд",function() H:Stop(t,"По решению секты.") self:Open() end}})
    end
    local list,items={},{}
    for _,p in pairs(main().family.members) do
        if p.home and not p.dead and (p.otsutsuki or 0)>0 then list[#list+1]=p end
    end
    if #list==0 then return info("Наследников пока нет. Создай семью Хранителя через Shift + F.") end
    table.sort(list,function(a,b)
        if (a.age>=18)~=(b.age>=18) then return a.age>=18 end
        return a.id<b.id
    end)
    for i=first,math.min(first+3,#list) do
        local p=list[i]
        local label=p.name.." №"..p.id.." · "..family():Share(p.otsutsuki)
        if p.rite then label=label.." · "..H.schools[p.rite.school].name
        elseif p.age<18 then label=label.." · "..p.age.." г." end
        items[#items+1]={label,function() self:Schools(p) end}
    end
    if first>1 then items[#items+1]={"Назад",function() self:Heirs(first-4) end} end
    if first+3<#list then items[#items+1]={"Далее",function() self:Heirs(first+4) end} end
    items[#items+1]={"Закрыть"}
    menu("Испытание наследника","Выбери взрослого внутреннего ученика. Первое испытание усиливает кровь один раз. Смена школы требует обучения.\nЛунных печатей · "..s.seals,items)
end
function U:Lineage(first)
    local list={}
    for _,p in pairs(main().family.members) do
        if (p.otsutsuki or 0)>0 then list[#list+1]=p end
    end
    table.sort(list,function(a,b) return a.gen<b.gen or a.gen==b.gen and a.id<b.id end)
    local lines,items={},{}
    for i=first,math.min(first+5,#list) do
        local p=list[i]
        local state=p.dead and " †" or p.home and p.age<18 and (" · "..p.age.." г.") or ""
        lines[#lines+1]="Поколение "..p.gen.." · "..p.name.." №"..p.id..state.." · "..family():Share(p.otsutsuki)
        if p.home or p.union then
            local extra=p.rite and (" · от рождения "..family():Share(p.rite.birth).." · "..heirs().schools[p.rite.school].name) or ""
            lines[#lines+1]="    "..family():Label(p)..extra
        end
    end
    if first>1 then items[#items+1]={"Назад",function() self:Lineage(first-6) end} end
    if first+5<#list then items[#items+1]={"Далее",function() self:Lineage(first+6) end} end
    items[#items+1]={"К вратам",function() self:Open() end}
    items[#items+1]={"Закрыть"}
    menu("Род Ооцуцуки · "..#list,table.concat(lines,"\n"),items)
end
local function karma() return GameMain:GetMod("NR_Karma") end
function U:VesselSides(id)
    local K=karma()
    local n=ThingMgr:FindThingByID(id)
    if not K:Candidate(n) then return info("Выбор устарел. Ученик должен быть дома вне боя.") end
    local items={}
    local function side(k,label)
        if not K:Candidate(n,k) then return end
        items[#items+1]={label,function()
            local actor=ThingMgr:FindThingByID(id)
            if not K:Candidate(actor,k) then return info("Глаз недоступен. Печать сохранена.") end
            menu("Пустой сосуд · подтверждение",name(actor).." · №"..id.." · "..label..
                "\nСадовник оставил только боевую силу. Личность и родословная сохранятся. Печать одна на секту, навсегда закрепит сторону и исключит полную пару Тенсейгана. Передача через врача невозможна.",
                {{"Принять Карму",function()
                    local why=K:Bind(ThingMgr:FindThingByID(id),k)
                    if why then info(why) else info("Кокуган пробуждён. Выбери ученика и открой страницу глаза на панели додзюцу.") end
                end},{"Отмена"}})
        end}
    end
    side("left","Левый глаз")
    side("right","Правый глаз")
    items[#items+1]={"Отмена"}
    menu("Кокуган · "..name(n),"Выбери сторону для печати. Повреждённые или занятые глаза исключены.",items)
end
function U:Vessels(first)
    if not karma():Available() then return info("Нужен неиспользованный чертёж Садовника.") end
    local all,list,seen=ThingMgr.NpcList,{},{}
    for i=0,(all and all.Count or 0)-1 do
        local n=all[i]
        if n and not seen[n.ID] and karma():Candidate(n) then
            list[#list+1]=n.ID
            seen[n.ID]=true
        end
    end
    if #list==0 then return info("Нужен взрослый внутренний ученик-человек вне боя со свободным глазом. Отключи режимы глаз. Пробуждённый Тенсейган несовместим.") end
    table.sort(list)
    if first>#list then first=1 end
    local items={}
    for i=first,math.min(first+4,#list) do
        local id=list[i]
        local actor=ThingMgr:FindThingByID(id)
        if actor then items[#items+1]={name(actor).." · №"..id,function() self:VesselSides(id) end} end
    end
    if first>1 then items[#items+1]={"Назад",function() self:Vessels(first-5) end} end
    if first+4<#list then items[#items+1]={"Далее",function() self:Vessels(first+5) end} end
    items[#items+1]={"Отмена"}
    menu("Пустой сосуд · боевая Карма","На чертеже проявился узор пустого глаза. Исследование даст одному ученику Кокуган. Поддержание стоит 12 ци/с. Выбери носителя.",items)
end
function U:Open()
    local M,s=moon(),main().moon
    GameMain:GetMod("NR_Art"):Close()
    if s.phase=="quiet" then M.check=0 M:Tick(s,0,calendar()) end
    local n,price=M:Witness()
    local msg,items="",{}
    local function add(label,fn) items[#items+1]={label,fn} end
    if s.phase=="quiet" then
        return info("Сначала освой одну клановую школу на 100%. Нужен также взрослый внутренний ученик-человек вне боя с Бьякуганом от 40% мастерства Хьюга, тремя томоэ на 100%, Мангекё или Риннеганом. Мангекё родного Учиха засчитывается за освоенную школу.\n\n"..price)
    elseif s.phase=="trace" then
        msg="У камня близ ворот третий раз за ночь собралась ци. В отражении видны две луны. Одна гаснет, когда к ней подносят огонь."
        if n then
            local id=n.ID
            msg=msg.."\n\n"..name(n).." · "..(price==0 and "Хьюга видит след. Осмотр бесплатный." or "Хьюга нет рядом. Осмотр через алтарь стоит "..price.." ци.").."\nОсмотр не запускает отсчёт."
            add("Изучить след",function() refresh(M:Inspect(id,price)) end)
        else msg=msg.."\n"..price end
    elseif s.phase=="fork" then
        msg="В отражении открылись врата. Садовник несёт семя Древа. Для посадки ему нужен живой Ооцуцуки.\n\nХранитель просит убежища. Он признаётся, что оставил Карму на человеке за вратами. В случае его гибели этот человек потеряет себя."
        for _,k in ipairs({"refuge","expel","pact"}) do
            local option=k
            add(choices[k][1],function() self:Decision(option) end)
        end
        add("Запечатать до решения",function() refresh(M:Choose("seal")) end)
    elseif s.phase=="sealed" then
        msg="Печать удерживает разлом. Время на решение не ограничено."
        add("Вернуться к выбору",function() refresh(M:Choose("open")) end)
    elseif s.phase=="refuge" or s.phase=="demand" then
        msg=s.left and ("До требования Садовника · "..math.ceil(s.left).." дн. Спасти сосуд можно уже сейчас.") or
            "Садовник требует выдать Хранителя. Секта ещё может освободить сосуд. Принудительного боя не будет."
        if n then
            local id=n.ID
            add("Спасти сосуд",function()
                menu("Разорвать связь",name(n).." отдаст "..M.rescue.." ци. Человек за вратами освободится от Кармы, а Хранитель передаст секте одну Лунную печать. Приём в секту решается отдельно.",{
                    {"Отмена"},{"Разорвать связь",function() refresh(M:Rescue(id)) end}})
            end)
        else msg=msg.."\n"..price end
    elseif s.phase=="saved" then
        msg="Сосуд свободен. Хранитель добровольно отказался от перерождения. Для основания рода пригласи его в секту. Выбери облик пришельца."
        if n then
            add("Хранитель",function() self:Admission(n,1) end)
            add("Хранительница",function() self:Admission(n,2) end)
        else msg=msg.."\n"..price end
    elseif s.phase=="arriving" then
        msg="Врата открыты. Ждём появления пришельца в ACS. Повторный призыв заблокирован."
        add("Проверить прибытие",function() refresh(M:ConfirmArrival()) end)
    elseif s.phase=="joined" then
        local p=family():Person(s.founder)
        msg="Основатель · "..p.name.." №"..p.id.." · 100%"..(p.dead and " †" or "")..
            "\nДля семьи нужен ранг внутреннего ученика. Shift + F · выбрать пару. Родословная · Shift + Q."
        if s.trial then msg=msg.."\n\n"..heirs():Progress(s.trial)
        elseif s.last then msg=msg.."\n\n"..s.last end
        add("Испытание наследника",function() self:Heirs(1) end)
        add("Род Ооцуцуки",function() self:Lineage(1) end)
    elseif s.phase=="expelled" then msg="Врата закрыты. Осколок печати хранится в секте."
    else msg="Договор заключён. Чертёж боевой Кармы хранится в секте." end
    if s.phase=="pact" and s.pact then
        local owner=main().people[s.vessel]
        local k=owner and owner.karma
        if k then
            local actor=ThingMgr:FindThingByID(s.vessel)
            msg="Боевая Карма Садовника · "..(actor and name(actor) or "носитель").." №"..s.vessel..
                "\nКокуган · "..(k.side=="left" and "левый" or "правый").." · "..k.xp.."% · "..karma():Spokes(k).." спиц.\nЛичность сохранена. Распаковки нет."
            if actor and actor.IsAlive then
                add("Выбрать носителя",function() main().focus=s.vessel info("Alt + Z · глаз, Alt + X · уменьшение, Alt + C · стержни.") end)
            end
        elseif karma():Available() then
            add("Пустой сосуд · изучить чертёж",function() self:Vessels(1) end)
        end
    end
    if s.history then add("Журнал решений",function() info(s.history) end) end
    add("Закрыть")
    menu("Лунные врата · Ооцуцуки",msg.."\n\nЛунных печатей · "..s.seals,items)
end
