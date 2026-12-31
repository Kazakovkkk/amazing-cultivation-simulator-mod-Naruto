-- The book uses ACS story choices. The optional pedigree uses the same
-- FairyGUI adapter as the eye card and has a plain-text fallback.
local H=GameMain:NewMod("NR_House")
local function family() return GameMain:GetMod("NR_Family") end
local function clans() return GameMain:GetMod("NR_Clans") end
local function art() return GameMain:GetMod("NR_Art") end
local function book() return GameMain:GetMod("NarutoUniverse").family end
local function find(id) return ThingMgr:FindThingByID(id) end
local function name(n) return GameMain:GetMod("NR_Iris"):Name(n) end
local function current() return family():House(book().focus) end
local function info(msg)
    WorldLua:ShowMsgBox(msg,"Семейная книга")
end
local function guarded(token,callback)
    local b=book()
    return function(value)
        if b~=book() or H.token~=token then return end
        H.token=nil
        local ok,err=pcall(callback,value)
        if not ok then
            print("[NarutoUniverse] family menu: "..tostring(err))
            info("Открой Shift + N заново. Подробности в журнале.")
        end
    end
end
local function menu(title,msg,items)
    local token={}
    H.token=token
    local labels={}
    for i,item in ipairs(items) do labels[i]=item[1] end
    WorldLua:ShowStoryBox(msg,title,labels,guarded(token,function(index)
        local entry=items[index+1] -- ACS returns zero-based choices
        if entry and entry[2] then entry[2]() end
    end))
end
local function member(p)
    return p.name..(p.dead and " †" or "")
end
local function lineage(p)
    return p and (p.otsutsuki or 0)>0 and (" · Ооцуцуки "..family():Share(p.otsutsuki)) or ""
end
local function couple(h)
    local F=family()
    local a,b=F:Person(h.mother),F:Person(h.father)
    return member(a)..lineage(a).."  ×  "..member(b)..lineage(b)
end
local function progress(h)
    local F=family()
    if h.pending then
        if h.pending.failed then return "Рождение приостановлено. Проверь журнал." end
        local days=math.ceil(h.pending.due-F:Day())
        return days>0 and ("До рождения · "..days.." сут.") or "Срок пришёл. Мать должна быть дома вне боя."
    end
    if h.loss then return "Запись о беременности закрыта после утраты матери." end
    if F:Person(h.mother).dead or F:Person(h.father).dead then return "Память семьи" end
    local left=math.ceil((h.again or 0)-F:Day())
    if left>0 then return "До следующего пополнения · "..left.." сут." end
    return "Семья может принять решение о ребёнке"
end
local function ageText(p)
    if p.dead then return "Память семьи" end
    if p.home and p.age<18 then return ({"Раннее детство","Детство","Юность"})[family():Stage(p.age)].." · "..p.age.." г." end
    return "Взрослый"
end
local function heritage(p)
    local E=GameMain:GetMod("NR_Iris")
    local gifts={}
    for i,skill in ipairs(E.skills) do
        if p.gifts and p.gifts["s"..i] then gifts[#gifts+1]=skill.name end
    end
    return #gifts>0 and ("Склонности Мангекё · "..table.concat(gifts,", ")) or "Без склонности к конкретной технике Мангекё"
end
function H:Pair()
    local token={}
    self.token=token
    CS.Wnd_SelectNpc.Instance:Select(WorldLua:GetSelectNpcCallback(guarded(token,function(ids)
        if not ids or ids.Count~=2 then return end
        local F=family()
        local a,b=F:Check(find(ids[0]),find(ids[1]))
        if not a then return info(b) end
        local x,y=F:Person(a.ID),F:Person(b.ID)
        if x and y and x.union and x.union==y.union then
            book().focus=x.union
            return self:Open()
        end
        local first,second=a.ID,b.ID
        menu("Запись в семейную книгу",name(a).."  ×  "..name(b)..
            "\n\nПодтвердить брак и записать семью? Если ученики уже супруги, мод сохранит их союз. Решение о ребёнке принимается отдельно.",{
            {"Записать семью",function()
                local h,reason=F:Create(first,second)
                if h then self:Open() else info(reason) end
            end},{"Отмена"}})
    end)),g_emNpcRank.Disciple,2,2,nil,nil,XT("Выбери двух взрослых учеников для семейной книги"))
end
function H:Plan(h)
    local F=family()
    local a,b=find(h.mother),find(h.father)
    if not a or not b then return info("Оба родителя должны вернуться на карту.") end
    local C=clans()
    local lines=C:Names(C:Merge(C:Blood(a),C:Blood(b)))
    local share=F:Origin(h)
    if share>0 then
        local origin="Ооцуцуки · "..F:Share(share)
        lines=lines=="Без крови клана" and origin or lines.." / "..origin
    end
    menu("Ожидание ребёнка",couple(h).."\nНаследие · "..lines.."\n\nЧерез "..F.term.." суток в секте появится новый внешний ученик. Подготовь место для него. Каждый год до совершеннолетия займёт "..F.year.." суток. Ребёнок получит линии обоих родителей.",{
        {"Подтвердить",function()
            if F:Origin(h)~=share then return info("Происхождение родителей изменилось. Открой книгу заново.") end
            local ok,reason=F:Plan(h)
            if ok then info("Семья ждёт ребёнка. До рождения · "..F.term.." сут.\nShift + N · проверить срок") else info(reason) end
        end},{"Отмена"}})
end
function H:Lesson(p)
    local F=family()
    local choices={}
    for i,entry in ipairs(F.lessons) do
        local idx=i
        choices[i]={entry[2].." · "..entry[3],function()
            local ok,reason=F:Teach(p.id,idx)
            if not ok then return info(reason) end
            info(p.name.." · "..F.lessons[idx][2]..". Наставление останется во взрослой жизни.")
        end}
    end
    choices[#choices+1]={"Отложить"}
    menu("Семейное наставление",p.name.."\nВыбери один постоянный бонус. Повторно выбрать наставление нельзя.",choices)
end
function H:Details(h,index)
    local F=family()
    h.page=index
    local p=F:Child(h,index)
    local note=p.lesson and ("Наставление · "..F.lessons[p.lesson][2]) or p.age>=18 and "Обучение завершено" or "Наставление доступно от 6 до 17 лет"
    local title=member(p).."  ·  "..index.."/"..h.count
    local msg="Поколение "..p.gen.." · "..ageText(p).."\n"..F:Label(p)..lineage(p).."\n"..heritage(p).."\n"..note.."\nРодители · "..couple(h)
    if p.rite then msg=msg.."\n"..GameMain:GetMod("NR_Heir"):Describe(p) end
    if p.natures then
        local E,list=GameMain:GetMod("NR_Elements"),{}
        for _,k in ipairs(E.order) do
            if p.natures[k] then list[#list+1]=E.natures[k].name end
        end
        if #list>0 then msg=msg.."\nСклонности родителей · "..table.concat(list," / ") end
    end
    local items={}
    if not p.dead and p.age>=6 and p.age<18 and not p.lesson then
        items[#items+1]={"Наставление",function() self:Lesson(p) end}
    end
    if p.union then
        items[#items+1]={"Семья №"..p.union,function() book().focus=p.union self:Open() end}
    end
    if h.count>1 then items[#items+1]={"Дальше",function() self:Details(h,index%h.count+1) end} end
    items[#items+1]={"Назад",function() self:Open() end}
    items[#items+1]={"Закрыть"}
    menu(title,msg,items)
end
function H:Open()
    local h=current()
    if not h then return info("Shift + F · выбери двух взрослых внутренних учеников на домашней карте.") end
    local items={}
    if not h.pending and not family():Person(h.mother).dead and not family():Person(h.father).dead then
        items[#items+1]={"Пополнение",function() self:Plan(h) end}
    elseif h.pending and h.pending.failed then
        items[#items+1]={"Проверить рождение",function()
            local ok,reason=family():Retry(h)
            if not ok then info(reason) end
        end}
    end
    if h.count>0 then items[#items+1]={"Дети и наставления",function() self:Details(h,h.page) end} end
    items[#items+1]={"Родословная",function() self:Tree() end}
    items[#items+1]={"Закрыть"}
    menu("Семья №"..h.id.."  /  "..book().count,couple(h).."\n"..progress(h)..lineage(h.pending).."\nДетей · "..h.count..
        "\n\nShift + E · следующая семья\nShift + Q · родословная",items)
end

local function short(s,limit)
    local n=0
    for i in s:gmatch("()[%z\1-\127\194-\244]") do
        n=n+1
        if n>limit then return s:sub(1,i-1).."…" end
    end
    return s
end
local function grandparents(p)
    local F=family()
    local h=F:House(p.home)
    if h then return F:Person(h.mother),F:Person(h.father) end
    local list={}
    for _,id in pairs(p.parents or {}) do
        local n=find(id)
        list[#list+1]=F:Person(id) or {id=id,name=n and name(n) or "№"..id}
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    return list[1],list[2]
end
local function firstChild(h) return 1+3*math.floor((h.page-1)/3) end
function H:Layout(h,paint)
    local F=family()
    local gold,red,ivory,dim,line="E6B676","FC6857","FAEDD9","BCADB4","796052"
    local function rect(x,y,w,d,c) paint("rect",x,y,w,d,c) end
    local function label(x,y,w,size,c,s) paint("text",x,y,w,size+9,c,s,size) end
    local hasOrigin=false
    local function card(x,y,w,p,role,limit)
        rect(x,y,w,77,"27212C")
        local keys=clans():List(p and (p.lines or {Uchiha=p.blood}))
        if #keys==0 then rect(x,y,3,77,"68596A") end
        for i,k in ipairs(keys) do
            rect(x,y+(i-1)*77/#keys,4,77/#keys,clans().lines[k].color)
        end
        label(x+12,y+8,w-15,11,gold,role)
        label(x+12,y+26,w-16,15,ivory,p and short(member(p),limit) or "Нет записи")
        local note=p and (p.dead and "Память семьи" or F:Label(p))
        if #keys>2 and w<250 then note=#keys.." линии крови" end
        if p and p.blood==nil then note="Данные ACS" end
        local moon=p and (p.otsutsuki or 0)>0
        if moon then
            hasOrigin=true
            local share=F:Share(p.otsutsuki)
            rect(x+w-4,y,4,77,"92DEF0")
            if #keys>0 and w>=230 then
                note="Ооцуцуки "..share.." · "..(#keys==1 and clans().lines[keys[1]].name or #keys.." клана")
            else note="Ооцуцуки · "..share end
        end
        label(x+12,y+50,w-15,12,moon and "92DEF0" or dim,note or "—")
    end
    rect(0,0,780,544,"17141C")
    rect(0,0,6,69,red)
    label(24,16,480,12,gold,"СЕМЕЙНАЯ КНИГА    /    СЕМЬЯ №"..h.id)
    label(23,36,450,24,ivory,"Родословная")
    label(425,35,344,14,dim,progress(h))
    for j,id in ipairs({h.mother,h.father}) do
        local p=F:Person(id)
        local x=24+(j-1)*380
        local a,b=grandparents(p)
        card(x,86,170,a,p.home and "БАБУШКА" or "ПРЕДОК",14)
        card(x+182,86,170,b,p.home and "ДЕДУШКА" or "ПРЕДОК",14)
        rect(x+85,163,2,13,line)
        rect(x+267,163,2,13,line)
        rect(x+85,175,184,2,line)
        rect(x+175,175,2,20,line)
        card(x+43,195,268,p,(j==1 and "МАТЬ" or "ОТЕЦ").."    /    ПОКОЛЕНИЕ "..p.gen,22)
    end
    rect(335,231,112,2,line)
    paint("disk",384,226,12,12,red)
    rect(389,238,2,56,line)
    local start=firstChild(h)
    local count=math.min(3,h.count-start+1)
    if count>0 then
        local x=390-(count-1)*124
        rect(x,293,math.max(2,248*(count-1)),2,line)
        for i=0,count-1 do
            local p=F:Child(h,start+i)
            local cx=x+i*248
            rect(cx-1,294,2,24,line)
            card(cx-115,318,230,p,(p.sex==1 and "СЫН" or "ДОЧЬ").."    /    ПОКОЛЕНИЕ "..p.gen,18)
            label(cx-105,405,215,13,ivory,ageText(p))
            local note=p.lesson and F.lessons[p.lesson][2] or p.age<6 and "Наставление с 6 лет" or p.age<18 and "Выбери наставление" or "Обучение завершено"
            label(cx-105,427,215,12,dim,p.dead and "†" or note)
        end
    else
        label(269,339,300,17,ivory,h.pending and "Семья ждёт ребёнка" or "В этой семье пока нет детей")
    end
    label(26,465,728,12,dim,h.count>3 and ("Дети "..start.."–"..(start+count-1).." из "..h.count.." · Выбери другого ребёнка в семейной книге для смены страницы") or hasOrigin and "Голубая полоса справа · происхождение Ооцуцуки. Доля ребёнка равна среднему родителей." or "Цвета линий · Учиха — красный, Хьюга — сиреневый, Узумаки — золотой, Сенджу — зелёный.")
    rect(0,493,780,51,"241F29")
    label(23,509,532,14,ivory,"Shift + N   ·   Семейная книга       Shift + E   ·   Следующая семья")
    label(592,509,174,14,gold,"Shift + Q   ·   Закрыть")
end
function H:Tree()
    local h=current()
    if not h then return self:Open() end
    if art():Panel("family",780,544,function(paint) self:Layout(h,paint) end) then return end
    local F=family()
    local lines={couple(h),progress(h)..lineage(h.pending)}
    for _,id in ipairs({h.mother,h.father}) do
        local p=F:Person(id)
        local a,b=grandparents(p)
        lines[#lines+1]=member(p).." · родители · "..(a and member(a) or "—").." / "..(b and member(b) or "—")
    end
    local first=firstChild(h)
    for i=first,math.min(first+2,h.count) do
        local p=F:Child(h,i)
        lines[#lines+1]=member(p).." · "..ageText(p).." · "..F:Label(p)..lineage(p)
    end
    info(table.concat(lines,"\n"))
end
function H:Key(key)
    local A=art()
    local tree=A.panelKind=="family"
    if A.panel then A:Close() end
    self.token=nil
    if key=="NR_FamilyTree" then
        if not tree then self:Tree() end
    elseif key=="NR_FamilyPair" then self:Pair()
    else
        local b=book()
        if key=="NR_FamilyNext" and b.count>0 then
            b.focus=b.focus%b.count+1
            if tree then return self:Tree() end
        end
        self:Open()
    end
end
