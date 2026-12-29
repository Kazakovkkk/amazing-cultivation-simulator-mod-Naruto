local UI=GameMain:NewMod("NR_ElementBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function elements() return GameMain:GetMod("NR_Elements") end
local function art() return GameMain:GetMod("NR_Art") end
local function name(n) return GameMain:GetMod("NR_Iris"):Name(n) end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Пять стихий") end
local slots={"first","second","mix"}
local keys={"Ctrl + G","Ctrl + H","Ctrl + J"}
local function xp(s,k) return math.floor(s.xp[k] or 0).."%" end
local function once(action)
    local m,token=main(),{}
    m.elementRequest=token
    return function(result)
        if m.elementRequest~=token then return end
        m.elementRequest=nil
        local ok,err=pcall(action,result)
        if not ok then
            print("[NarutoUniverse] elements: "..tostring(err))
            info("Не удалось выполнить действие. Проверь журнал и снова выбери ученика.")
        end
    end
end
local function menu(n,p,title,text,items)
    local labels,id={},n.ID
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(text,title,labels,once(function(index)
        local entry=items[index+1]
        local actor=find(id)
        if not entry or not entry[2] then return end
        if main().focus~=id or main().people[id]~=p or not elements():Eligible(actor) then
            return info("Ученик недоступен или выбор изменился. Открой Ctrl + E.")
        end
        entry[2](actor)
    end))
end
function UI:Practice(s)
    local E=elements()
    return E.natures[s.first].name.." "..xp(s,s.first).." + "..E.natures[s.second].name.." "..xp(s,s.second)..
        (s.training and " · тренировка, 1 ци/с" or " · без тренировки")
end
function UI:Report(n,p,full)
    local E,s=elements(),p.elements
    local lines={name(n).." · природная стихия — "..E.natures[s.innate].name,self:Practice(s)}
    if full then
        for _,k in ipairs(E.order) do
            lines[#lines+1]=E.natures[k].name.." · мастерство "..xp(s,k).." · скорость "..s.rate[k].."%"
        end
        lines[#lines+1]="Каждая стихия сильнее следующей, вода сильнее огня."
    end
    for i,slot in ipairs(slots) do
        local def=E.skills[E:Id(s,slot)]
        lines[#lines+1]=keys[i].." · "..def.name.." · "..E:Price(s,slot).." ци · "..(E:Blocked(n,s,slot) or "готово")
        if full then lines[#lines+1]=def.text.." · откат "..def.cd.." с" end
    end
    return table.concat(lines,"\n")
end
function UI:Pick(n,p,slot)
    local E,s,items=elements(),p.elements,{}
    local other=slot=="first" and s.second or s.first
    for _,key in ipairs(E.order) do
        local k=key
        if k~=s[slot] then
            local mix=E.skills[E:Pair(k,other) or E:Id(s,"mix")]
            local hint=k==other and "поменять местами" or mix.name
            items[#items+1]={E.natures[k].name.." "..xp(s,k).." · "..s.rate[k].."% · "..hint,function(actor)
                E:Set(s,slot,k)
                self:Open(actor,p)
            end}
        end
    end
    items[#items+1]={"Назад",function(actor) self:Open(actor,p) end}
    menu(n,p,slot=="first" and "Основная стихия" or "Вторая стихия",
        self:Practice(s).."\n\nМастерство · скорость обучения · результат синтеза\nСмена основной стихии останавливает тренировку.",items)
end
function UI:Confirm(n,p,id)
    local E,s=elements(),p.elements
    local skill=E.skills[id]
    local text=E.natures[s.first].name.." + "..E.natures[s.second].name.." · "..skill.name.."\n"..skill.text..
        "\n\nДля синтеза нужно по 70% мастерства и "..E.synthesisCost.." ци вне боя."..
        "\nУченик запомнит технику навсегда. Порядок стихий не важен."
    menu(n,p,"Синтез · "..skill.name,text,{{"Создать за "..E.synthesisCost.." ци",function(actor)
        local ok,why=E:Create(actor,p,id)
        if not ok then return info(why) end
        info("Освоена техника «"..skill.name.."». Для применения выбери эту пару и нажми Ctrl + J.")
    end},{"Отмена"}})
end
function UI:Skills(n,p)
    local E,s,items,lines=elements(),p.elements,{},{}
    for i,key in ipairs(slots) do
        local slot=key
        local id=E:Id(s,slot)
        local def=E.skills[id]
        lines[#lines+1]=def.name.." · "..def.text.."\n"..E:Price(s,slot).." ци · "..def.cd.." с · "..(E:Blocked(n,s,slot) or "готово")
        if slot=="mix" and not s.known[id] then
            items[i]={"Синтез · "..def.name,function(actor) self:Confirm(actor,p,id) end}
        else
            items[i]={keys[i].." · "..def.name,function(actor) E:Cast(actor,p,slot) end}
        end
    end
    items[#items+1]={"Назад",function(actor) self:Open(actor,p) end}
    menu(n,p,"Приёмы · "..name(n),table.concat(lines,"\n\n"),items)
end
function UI:Open(n,p)
    local s=p.elements
    local items={
        {s.training and "Остановить тренировку" or "Тренировать · "..elements().natures[s.first].name,function(actor) elements():Train(actor,p) end},
        {"Основная стихия",function(actor) self:Pick(actor,p,"first") end},
        {"Вторая стихия",function(actor) self:Pick(actor,p,"second") end},
        {"Приёмы и синтез",function(actor) self:Skills(actor,p) end},
        {"Закрыть"}
    }
    menu(n,p,"Пять стихий",self:Report(n,p).."\n\nТренируется основная стихия за 1 ци/с. Приём с 20%, синтез с 70% у обеих.\nCtrl + R · круг стихий",items)
end
local function short(s)
    local count=0
    for pos in s:gmatch("()[%z\1-\127\194-\244]") do
        count=count+1
        if count>20 then return s:sub(1,pos-1).."…" end
    end
    return s
end
function UI:Layout(n,p,paint)
    local E,s=elements(),p.elements
    local gold,fg,dim="E6B676","FAEDD9","BCADB4"
    local function rect(x,y,w,h,tint) paint("rect",x,y,w,h,tint) end
    local function disk(x,y,r,tint) paint("disk",x-r,y-r,2*r,2*r,tint) end
    local function text(x,y,w,size,tint,label) paint("text",x,y,w,size+10,tint,label,size) end
    local gift=E.natures[s.innate]
    rect(0,0,820,550,"16131B")
    rect(0,0,6,74,gift.color)
    text(24,14,350,13,gold,"ИСКУССТВА   /   ПЯТЬ СТИХИЙ")
    text(23,34,370,26,fg,short(name(n)))
    text(419,15,365,17,gift.color,"Природная стихия · "..gift.name)
    text(419,43,365,14,dim,s.training and ("Тренировка · "..E.natures[s.first].name.." · 1 ци/с") or "Тренировка выключена")
    rect(23,80,773,1,"463643")
    local cx,cy=210,260
    local function position(i,r)
        local a=(i-1)*math.pi*0.4
        return cx+r*math.sin(a),cy-r*math.cos(a)
    end
    for i,k in ipairs(E.order) do
        local x,y=position(i,135)
        local def=E.natures[k]
        local tint=def.color
        for j=0,5 do
            local a,b=position(i+0.38+j*0.045,135)
            disk(a,b+((i==2 or i==4) and 20 or 0),1+j*0.45,tint)
        end
        local picked=k==s.first or k==s.second
        if picked then disk(x,y,26,tint) disk(x,y,24,"16131B") end
        disk(x,y,20,picked and tint or "322B3B")
        local ink=picked and "191520" or tint
        local bg=picked and tint or "322B3B"
        if k=="fire" then
            disk(x,y+3,9,ink)
            for j=0,6 do disk(x+3-j,y-2*j,6-j*0.75,ink) end
            disk(x,y+7,4,bg)
        elseif k=="wind" then
            for j=-1,1 do
                rect(x-10,y+j*6,14-j*3,2,ink)
                disk(x+5-j*3,y+j*6-1,3,ink)
                disk(x+5-j*3,y+j*6-1,1,bg)
            end
        elseif k=="water" then
            for j=0,8 do disk(x,y+4-j*2,8-j*0.88,ink) end
            disk(x-3,y+5,2,bg)
        elseif k=="bolt" then
            for j=0,5 do
                rect(x+1-j,y-11+j*2,6,2,ink)
                rect(x-1-j,y+j*2,6,2,ink)
            end
            rect(x-5,y-1,10,2,ink)
        else
            for j=0,4 do rect(x-2-j*2,y-8+j*3,4+4*j,3,ink) end
            rect(x-11,y+9,22,2,ink)
        end
        text(x-46,y+29,109,15,tint,def.name.." "..xp(s,k))
        rect(x-46,y+53,92,3,"493F50")
        if (s.xp[k] or 0)>0 then rect(x-46,y+53,s.xp[k]*0.92,3,tint) end
        text(x-46,y+59,114,12,dim,"темп "..s.rate[k].."%")
    end
    text(151,242,134,13,gold,"ПО ЧАСОВОЙ")
    text(151,264,162,14,fg,"урон +20%")
    text(151,286,155,13,dim,"против −15%")
    text(25,462,373,13,dim,"Полоса · мастерство    /    Темп · скорость обучения")
    for i,slot in ipairs(slots) do
        local def=E.skills[E:Id(s,slot)]
        local reason=E:Blocked(n,s,slot)
        local y=98+(i-1)*130
        local tint=i==3 and gold or E.natures[s[slot]].color
        local label=i==3 and "СИНТЕЗ" or E.natures[s[slot]].name
        rect(419,y,377,119,"251F2B")
        rect(419,y,3,119,tint)
        text(436,y+8,236,14,tint,keys[i].."   /   "..label)
        text(436,y+30,346,19,fg,def.name)
        text(436,y+58,351,13,dim,def.text)
        text(436,y+86,148,13,tint,E:Price(s,slot).." ци   /   "..def.cd.." с")
        text(588,y+86,205,13,reason and dim or "58DDB1",reason or "Готово")
    end
    rect(0,497,820,53,"221C25")
    text(23,512,570,14,fg,"Ctrl + E   ·   Выбор стихий, тренировка и синтез")
    text(630,512,171,14,gold,"Ctrl + R   ·   Закрыть")
end
function UI:Card(n,p)
    if not art():Panel("elements",820,550,function(paint) self:Layout(n,p,paint) end) then
        info(self:Report(n,p,true))
    end
end
function UI:Key(id)
    local m,A,E=main(),art(),elements()
    local card=A.panelKind=="elements"
    if A.panel then A:Close() end
    m.elementRequest=nil
    if id=="NR_ElementCard" and card then return end
    if id=="NR_ElementChoose" then
        return CS.Wnd_SelectNpc.Instance:Select(WorldLua:GetSelectNpcCallback(once(function(result)
            if not result or result.Count~=1 then return end
            local n=find(result[0])
            local p=E:Select(n)
            if not p then return info("Нужен взрослый внутренний ученик от 18 лет.") end
            self:Open(n,p)
        end)),g_emNpcRank.Disciple,1,1,nil,nil,XT("Выбери взрослого ученика для изучения стихий"))
    end
    local n=find(m.focus)
    local p=n and m.people[n.ID]
    if not p or not p.elements or not E:Eligible(n) then return info("Сначала выбери ученика через Ctrl + E.") end
    if id=="NR_ElementCard" then return self:Card(n,p) end
    for i,slot in ipairs(slots) do
        if id=="NR_Element"..({"First","Second","Mix"})[i] then return E:Cast(n,p,slot) end
    end
end
