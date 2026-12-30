local UI=GameMain:NewMod("NR_RaidBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function raid() return GameMain:GetMod("NR_Raid") end
local function info(msg) WorldLua:ShowMsgBox(msg,"Вражеские додзюцу") end
local function pct(v)
    return math.floor(v/10)..(v%10==0 and "" or ","..(v%10)).."%"
end
local function menu(title,msg,items)
    local m,token=main(),{}
    m.raidRequest=token
    local labels={}
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(msg,title,labels,function(index)
        if m.raidRequest~=token then return end
        m.raidRequest=nil
        local row=items[index+1]
        if not row or not row[2] then return end
        local ok,err=pcall(row[2])
        if not ok then raid():Warn(err) info("Открой меню заново.") end
    end)
end
local function summary(s)
    local total=raid():Total(s.rates)
    return (s.enabled and "Включено" or "Отключено").."   ·   с додзюцу "..pct(total).."   ·   без глазных техник "..pct(1000-total)
end
local function who(id)
    local n=ThingMgr:FindThingByID(id)
    return n and GameMain:GetMod("NR_Iris"):Name(n) or "№"..id
end
local function roster(s)
    local rows={}
    if not s.enabled then return rows end
    for _,b in pairs(s.seen) do
        if b.kind~="none" and not b.away and raid():Eligible(ThingMgr:FindThingByID(b.id)) then
            local d=raid().types[b.kind]
            local status=b.shell and ("щит "..b.shell.." с")
                or b.fire and ("огонь · "..b.fire.." → "..who(b.mark))
                or b.wind and ("через "..b.wind.." с → "..who(b.mark))
                or b.cd>0 and ("откат "..b.cd.." с")
                or "ждёт цель или ци"
            rows[#rows+1]={id=b.id,text=who(b.id).." · "..d.name.."\n"..d.skill.." · "..status}
        end
    end
    table.sort(rows,function(x,y) return x.id<y.id end)
    return rows
end
function UI:Roster(first)
    local rows=roster(main().raid)
    first=first<=#rows and first or 1
    local lines,items={},{}
    for i=first,math.min(first+4,#rows) do lines[#lines+1]=rows[i].text end
    if first>1 then items[#items+1]={"Назад",function() self:Roster(first-5) end} end
    if #rows>=first+5 then items[#items+1]={"Далее",function() self:Roster(first+5) end} end
    items[#items+1]={"Обновить",function() self:Roster(first) end}
    items[#items+1]={"В меню",function() self:Open() end}
    items[#items+1]={"Закрыть"}
    menu("В бою · "..#rows,#rows>0 and table.concat(lines,"\n\n") or "Активных вражеских носителей нет.",items)
end
function UI:Adjust(k)
    local s,H=main().raid,raid()
    local total=H:Total(s.rates)
    local value=s.rates[k]
    local items={}
    local function option(title,v)
        if v~=value and v>=0 and total-value+v<=1000 then
            items[#items+1]={title,function()
                if H:Total(s.rates)-s.rates[k]+v<=1000 then s.rates[k]=v end
                self:Adjust(k)
            end}
        end
    end
    for _,delta in ipairs({1,-1,10,-10,100,-100}) do
        option((delta>0 and "+ " or "− ")..pct(math.abs(delta)),value+delta)
    end
    option("Обнулить",0)
    items[#items+1]={"К шансам",function() self:Settings() end}
    items[#items+1]={"Закрыть"}
    menu(H.types[k].name.." · "..pct(value),summary(s).."\nИзменения в процентных пунктах. Учитываются только при первом вступлении нового врага в бой.",items)
end
function UI:TestRates()
    local s,H=main().raid,raid()
    local items={}
    for _,kind in ipairs(H.order) do
        local k=kind
        items[#items+1]={H.types[k].name,function()
            menu("Только "..H.types[k].name.." · 100%","Все новые подходящие враги получат один и тот же приём. Текущие шансы этой партии будут заменены. Для проверки используй отдельное сохранение.",{
                {"Отмена",function() self:Settings() end},
                {"Установить 100%",function()
                    for _,id in ipairs(H.order) do s.rates[id]=id==k and 1000 or 0 end
                    self:Settings()
                end}
            })
        end}
    end
    items[#items+1]={"Назад",function() self:Settings() end}
    menu("Проверка на копии партии","Выбери один тип для следующих нападений. В меню шансов можно вернуться к исходным значениям мода.",items)
end
function UI:Settings()
    local s,H=main().raid,raid()
    local items={}
    for _,kind in ipairs(H.order) do
        local k=kind
        items[#items+1]={H.types[k].name.." · "..pct(s.rates[k]),function() self:Adjust(k) end}
    end
    items[#items+1]={"Проверка · один тип",function() self:TestRates() end}
    items[#items+1]={"По умолчанию",function() s.rates=H:Rates() self:Settings() end}
    items[#items+1]={"В меню",function() self:Open() end}
    menu("Шансы · эта партия",summary(s).."\nОдин враг получает максимум один тип. Сумма не может превышать 100%.",items)
end
function UI:Layout(s,paint)
    local H=raid()
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function disk(x,y,r,c) paint("disk",x-r,y-r,2*r,2*r,c) end
    local function label(x,y,w,size,c,t) paint("text",x,y,w,size+8,c,t,size) end
    local fg,dim,gold="FCF5EF","C9BFCA","EDC086"
    local colors={"FF7973","D7DAFF","F87A95","FFAF61","BBA2FF"}
    rect(0,0,836,526,"19161F")
    rect(0,0,5,72,"F47D6D")
    label(22,12,510,13,gold,"ОБОРОНА СЕКТЫ   /   ПАМЯТКА")
    label(21,32,570,25,fg,"Вражеские додзюцу")
    label(603,30,212,16,dim,s.enabled and "Всего   "..pct(H:Total(s.rates)) or "Отключено")
    for i,k in ipairs(H.order) do
        local y,d,c=78+(i-1)*80,H.types[k],colors[i]
        rect(20,y,796,74,"2A2431")
        disk(60,y+37,23,c)
        disk(60,y+37,21,"19161F")
        if k=="rinne" then
            for r=17,5,-4 do disk(60,y+37,r,c) disk(60,y+37,r-1,"19161F") end
        elseif k=="hyuga" then
            disk(60,y+37,16,c) disk(60,y+37,12,"A6A7D2")
        else
            local count=i==1 and 3 or i==3 and 5 or 6
            for j=1,count do
                local angle=2*math.pi*j/count-math.pi/2
                disk(60+14*math.cos(angle),y+37+14*math.sin(angle),i==1 and 3 or 5,c)
            end
        end
        disk(60,y+37,4,c)
        label(99,y+10,244,18,c,d.name)
        label(99,y+40,188,15,dim,pct(s.rates[k]).."   ·   радиус "..d.range)
        label(330,y+10,226,17,fg,d.skill)
        label(580,y+11,228,14,gold,d.cost.." ци   /   откат "..d.cd.." с")
        label(330,y+40,480,14,dim,d.text)
    end
    label(23,488,790,14,dim,"До удара 2 с. Выйди из радиуса, чтобы сорвать подготовку.    Ctrl + W   ·   Меню")
end
function UI:Card()
    local s,A=main().raid,GameMain:GetMod("NR_Art")
    if A:Panel("raid",836,526,function(paint) self:Layout(s,paint) end) then return end
    local lines={summary(s)}
    for _,k in ipairs(raid().order) do
        local d=raid().types[k]
        lines[#lines+1]=d.name.." · "..pct(s.rates[k]).." · "..d.skill.." · радиус "..d.range.."\n"..d.text
    end
    info(table.concat(lines,"\n\n"))
end
function UI:Open()
    local s,A=main().raid,GameMain:GetMod("NR_Art")
    if A.panel then A:Close() end
    menu("Вражеские додзюцу",summary(s).."\n\nВ бою учитываются взрослые культиваторы-люди. Боссы, элита и марионетки исключены. На подготовку приёма уходит 2 с.",{
        {"Вражеские носители · "..#roster(s),function() self:Roster(1) end},
        {"Памятка по техникам",function() self:Card() end},
        {"Изменить шансы",function() self:Settings() end},
        {s.enabled and "Отключить" or "Включить",function()
            s.enabled=not s.enabled
            if not s.enabled then raid():StopAll(s) end
            self:Open()
        end},
        {"Закрыть"}
    })
end
