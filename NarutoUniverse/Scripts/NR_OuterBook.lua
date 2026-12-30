local UI=GameMain:NewMod("NR_OuterBook")
local function outer() return GameMain:GetMod("NR_Outer") end
local function menu(...) return GameMain:GetMod("NR_PathBook").Menu(...) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Внешний путь") end
local function reply(ok,msg) info(msg or (ok and "Готово." or "Связь недоступна.")) end
local function mode(t) return t.guard and "Охрана · радиус 10" or "Натиск · радиус 24" end
local function status(b)
    if not b then return "Свободно" end
    if b.hp<=0 then return "Разрушено" end
    return (b.on and "В строю" or "Отключено").." · "..b.hp.."%"
end
local function factor(p) return GameMain:GetMod("NR_Rinne"):Factor(p.rinne) end
local function summary(t,p)
    local O=outer()
    local count,total=O:Count(t)
    return mode(t).."   /   В строю "..count.." из "..total.."   /   "..(O.cost[count]*factor(p)).." ци/с"
end
local function name(b) return b.name.." · №"..b.id.." · ступень "..b.level end
local function short(text,limit)
    local count=0
    for pos in text:gmatch("()[%z\1-\127\194-\244]") do
        count=count+1
        if count>limit then return text:sub(1,pos-1).."…" end
    end
    return text
end
function UI:Toggle(n,p,k)
    reply(outer():Toggle(n,p,k))
end
function UI:Sources(n,p,k,first)
    local O=outer()
    local sources=O:Sources()
    if #sources==0 then return info("Нет доступных тел. Нужен погибший культиватор со ступенью от 1. Боссы и элита исключены.") end
    local items={}
    if first>#sources then first=1 end
    for i=first,math.min(first+3,#sources) do
        local b=sources[i]
        items[#items+1]={name(b),function(v)
            menu(v,p,"Создать связь · "..O.roles[k].name,name(b).."\nПрочность "..b.hp.."% · "..(400*factor(p)).." ци · +"..(p.rinne.implant and "12,16" or "6,08").."% нагрузки."..
                "\nЭто проекция. Останки в мире сохранятся. Один источник доступен только одному носителю.",{
                {"Отмена"},{"Привязать",function(a) reply(O:Bind(a,p,k,b)) end}})
        end}
    end
    if #sources>4 then items[#items+1]={"Далее",function(v) self:Sources(v,p,k,first+4) end} end
    items[#items+1]={"Назад",function(v) self:Roles(v,p) end}
    menu(n,p,"Выбор тела · "..O.roles[k].name,"Ступень погибшего определяет силу тела. Привязка доступна вне боя.",items)
end
function UI:Repair(n,p,k,b)
    menu(n,p,"Путь Нараки",name(b).."\nПрочность "..b.hp.."% → 100% · "..(300*factor(p)).." ци · откат Нараки 15 с."..
        "\nТело должно быть отключено. Лечение доступно вне боя.",{
        {"Отмена"},{"Восстановить",function(v) reply(outer():Repair(v,p,k,b)) end}})
end
function UI:Repairs(n,p)
    local O=outer()
    local t=O:State(p)
    local items={}
    for _,key in ipairs(O.order) do
        local k,b=key,t.slots[key]
        if b and b.hp<100 and not b.on then
            items[#items+1]={O.roles[k].name.." · "..b.hp.."%",function(v) self:Repair(v,p,k,b) end}
        end
    end
    if #items==0 then return info("Нет отключённых повреждённых тел. Управление · Ctrl + Z.") end
    items[#items+1]={"Закрыть"}
    menu(n,p,"Восстановить тело","Выбери одно отключённое тело.",items)
end
function UI:Role(n,p,k)
    local O=outer()
    local t=O:State(p)
    local b=t.slots[k]
    if not b then return self:Sources(n,p,k,1) end
    local role=O.roles[k]
    local items={}
    if b.hp>0 then
        items[#items+1]={b.on and "Отключить" or "Включить",function(v) self:Toggle(v,p,k) end}
    end
    if not b.on then
        if b.hp<100 then items[#items+1]={"Починить",function(v) self:Repair(v,p,k,b) end} end
        items[#items+1]={"Разорвать связь",function(v)
            menu(v,p,"Освободить путь",name(b).."\nТело вернётся в список с текущей прочностью. Для новой привязки нужно "..(400*factor(p)).." ци.",{
                {"Отмена"},{"Освободить",function(a) reply(O:Release(a,p,k,b)) end}})
        end}
    end
    items[#items+1]={"Назад",function(v) self:Roles(v,p) end}
    menu(n,p,role.name,name(b).."\n"..status(b).."\n"..role.desc.." · интервал "..role.period.." с\n"..summary(t,p),items)
end
function UI:Roles(n,p)
    local O=outer()
    local t=O:State(p)
    local items={}
    for _,key in ipairs(O.order) do
        local k=key
        items[#items+1]={O.roles[k].name.." · "..status(t.slots[k]),function(v) self:Role(v,p,k) end}
    end
    items[#items+1]={"Назад",function(v) self:Open(v,p) end}
    menu(n,p,"Шесть тел",summary(t,p).."\nВыбери свободный путь для привязки или занятый для управления.",items)
end
function UI:Open(n,p)
    if p.rinne.stage<5 then return info("Для управления телами нужна V стадия Риннегана.") end
    local t=outer():State(p)
    local count=outer():Count(t)
    menu(n,p,"Внешний путь · шесть тел",summary(t,p).."\nРинне Тенсей · "..GameMain:GetMod("NR_Tensei"):Status(p.rinne).."\n\nСвязь стоит "..(400*factor(p)).." ци вне боя. Управление расходует ци даже в покое."..
        "\n1–6 тел · "..(p.rinne.implant and "30 / 75 / 135 / 210 / 300 / 420" or "10 / 25 / 45 / 70 / 100 / 140").." ци в секунду сверх стоимости глаз."..
        "\nCtrl + Q · карта. Ctrl + X · общий приказ.",{
        {"Назначить тела",function(v) self:Roles(v,p) end},
        {count>0 and "Отключить все" or "Включить исправные",function(v) self:Toggle(v,p) end},
        {t.guard and "Перейти в натиск" or "Перейти в охрану",function(v) t.guard=not t.guard self:Open(v,p) end},
        {"Восстановить через Нараку",function(v) self:Repairs(v,p) end},
        {"Ринне Тенсей",function(v) GameMain:GetMod("NR_Tensei"):Open(v,p) end},
        {"Карта шести тел",function(v) self:Card(v,p) end},
        {"Закрыть"}})
end
function UI:Layout(n,p,paint)
    local O=outer()
    local t=O:State(p)
    local fg,dim,gold="F7EDFF","C8BFD9","F1C380"
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function label(x,y,w,size,c,text) paint("text",x,y,w,size+9,c,text,size) end
    local function disk(x,y,r,c) paint("disk",x-r,y-r,2*r,2*r,c) end
    rect(0,0,854,548,"14111E")
    rect(0,0,5,80,"BE9CFF")
    label(22,12,370,13,gold,"ВНЕШНИЙ ПУТЬ   /   СТАДИЯ "..p.rinne.stage)
    label(21,33,320,26,fg,"Шесть тел")
    label(365,15,470,16,fg,summary(t,p))
    label(365,43,470,14,dim,"Запас "..math.floor(n.LingV).." ци   ·   нагрузка "..math.floor(p.rinne.load).."%")
    for i,k in ipairs(O.order) do
        local b,d=t.slots[k],O.roles[k]
        local x,y=21+(i-1)%2*413,84+math.floor((i-1)/2)*136
        local c,bg=d.color,b and b.on and "30283F" or "221E30"
        rect(x,y,399,124,bg)
        rect(x,y,3,124,c)
        for radius=17,5,-6 do disk(x+34,y+33,radius,c) disk(x+34,y+33,radius-1,bg) end
        for j=1,i do
            local a=j*2*math.pi/i-math.pi/2
            disk(x+34+11*math.cos(a),y+33+11*math.sin(a),2.6,c)
        end
        label(x+63,y+11,160,20,c,d.name)
        label(x+232,y+15,165,14,b and b.hp<=0 and "FF8585" or fg,status(b))
        label(x+63,y+41,320,14,fg,b and short(b.name,22).." · ступень "..b.level or "Выбери тело через Ctrl + Z")
        label(x+17,y+75,365,14,dim,d.desc.."   /   "..d.period.." с")
        rect(x+17,y+106,365,4,"514860")
        if b and b.hp>0 then rect(x+17,y+106,365*b.hp/100,4,c) end
    end
    rect(0,499,854,49,"272136")
    label(22,512,250,15,fg,"Ctrl + Z   ·   Управление")
    label(312,512,285,15,fg,"Ctrl + X   ·   Общий приказ")
    label(670,512,176,15,gold,"Ctrl + Q   ·   Закрыть")
end
function UI:Card(n,p)
    if not GameMain:GetMod("NR_Art"):Panel("links",854,548,function(paint) self:Layout(n,p,paint) end) then
        local O,t=outer(),outer():State(p)
        local lines={summary(t,p)}
        for _,k in ipairs(O.order) do
            local b=t.slots[k]
            lines[#lines+1]=O.roles[k].name.." · "..(b and name(b).." · " or "")..status(b)
        end
        lines[#lines+1]="Ctrl + Z · управление   /   Ctrl + X · общий приказ"
        info(table.concat(lines,"\n"))
    end
end
