local UI=GameMain:NewMod("NR_RinneBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function gift() return GameMain:GetMod("NR_SenjuGift") end
local function art() return GameMain:GetMod("NR_Art") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Риннеган") end
local function eligible(n) return GameMain:GetMod("NR_Elements"):Eligible(n) end
local function reply(n,ok,msg)
    if ok then iris():Say(n,msg) else info(msg) end
end
-- Bind both story choices and delayed donor selection to the same patient.
local function once(n,p,fn)
    local m,token,id=main(),{},n.ID
    m.rinneRequest=token
    return function(value)
        if m.rinneRequest~=token then return end
        m.rinneRequest=nil
        local actor=find(id)
        if m.focus~=id or m.people[id]~=p or not eligible(actor) then
            return info("Ученик недоступен или выбор изменился.")
        end
        local ok,err=pcall(fn,actor,value)
        if not ok then
            print("[NarutoUniverse] rinne choice: "..tostring(err))
            info("Открой меню заново. Подробности в журнале.")
        end
    end
end
local function menu(n,p,title,msg,items)
    local labels={}
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(msg,title,labels,once(n,p,function(v,i)
        local entry=items[i+1]
        if entry and entry[2] then entry[2](v) end
    end))
end
function UI:Status(r)
    local R=rinne()
    if r.stage>0 then
        local extra=r.lock>0 and (" · запрет "..math.ceil(r.lock).." с") or r.meditate and " · медитация" or ""
        return "Риннеган "..r.stage.." · "..R.levels[r.stage].name.." · нагрузка "..math.floor(r.load).."%"..extra
    end
    if r.trial then return "Небесное испытание · "..r.trial.." / 60 с" end
    if r.recovery>0 then return "Восстановление · "..math.ceil(r.recovery/(DAY_SECOND or 600)).." дн." end
    if not r.route then return "Риннеган · путь не выбран" end
    local status=R:Ready(r,r.route) and "испытание доступно" or r.practice and "практика включена" or "пауза"
    return R.labels[r.route].." · "..R:Progress(r,r.route).." · "..status
end
local function mode(p)
    if p.rinne.implant and p.rinne.lock>0 then return "Риннеган под повязкой" end
    local text=rinne():Mode(p) and "Риннеган" or p.rinne.partner or "Вечный Мангекё"
    return text..(p.active and " · активен" or " · глаза закрыты")
end
local function pressure(r)
    if r.lock>0 then return "До восстановления · "..math.ceil(r.lock).." с" end
    if r.load>=80 then return "Перенапряжение · заклинания −15%" end
    if r.load>=60 then return "Восстановление ци −30%" end
    if r.load>=40 then return "Расход ци +15%" end
    return "Нагрузка в норме"
end
function UI:Report(n,p)
    local r,R=p.rinne,rinne()
    local lines={iris():Name(n).." · "..mode(p),self:Status(r)}
    if r.tensei then lines[#lines+1]="Ринне Тенсей · "..GameMain:GetMod("NR_Tensei"):Status(r) end
    if r.implant then
        lines[#lines+1]="Донор · "..r.origin.." · ци ×3, нагрузка ×2. Shift + O · повязка."
        lines[#lines+1]="Второй глаз · "..r.partner.." · Shift + B"
    elseif r.donated then lines[#lines+1]="Один глаз передан. Сусаноо недоступно." end
    if r.stage==0 then
        for _,k in ipairs(R.routes) do
            lines[#lines+1]=R.labels[k].." · "..R:Progress(r,k).." · "..(R:Gate(n,p,k) or "условия выполнены")
        end
        lines[#lines+1]="Практика идёт вне боя с закрытыми глазами. При смене пути пройденные дни сохраняются."
    else
        local d,nextLevel=R.levels[r.stage],R.levels[r.stage+1]
        lines[#lines+1]="Опыт "..math.floor(r.xp)..(nextLevel and (" / "..nextLevel.xp) or " · максимум")..
            " · Риннеган "..string.format("%.2f",R:Cost(r)).." ци/с"
        lines[#lines+1]="Заклинания +"..d.spell.."% · щит +"..d.shield.."% · обзор +"..d.vision.."% · копирование +"..d.copy.."%"
        lines[#lines+1]=pressure(r)
        lines[#lines+1]="При 100% Риннеган закрывается на сутки. Отдыхай вне боя с закрытыми глазами."
    end
    lines[#lines+1]="Ctrl + P · карта   /   Shift + O · открыть или закрыть глаза"
    return table.concat(lines,"\n")
end
function UI:ConfirmGift(n,p,from,dead,label)
    local G=gift()
    local job={from=from,dead=dead,doctor=main().doctor}
    local chance,reason=G:Check(n,p,job)
    if not chance then return info(reason) end
    job.chance=chance
    local text=label.." → "..iris():Name(n).."\nВрач · "..iris():Name(find(job.doctor))..
        "\nРасход · "..G.cost.." ци пациента, одна мазь и единственный образец донора."..
        "\n\nПолное приживление "..chance.."% · частичное 30% (+10 дней)"..
        "\nОтторжение "..(65-chance).."% · повреждение меридианов 5%"..
        "\nПри успехе начнётся адаптация · "..rinne().days.graft.." дн."
    menu(n,p,"Пересадка Сенджу",text,{{"Подтвердить операцию",function(v)
        local _,msg=G:Operate(v,p,job)
        info(msg)
    end},{"Отмена"}})
end
function UI:Clinic(n,p)
    local G=gift()
    local chance,why=G:Check(n,p)
    if not chance then return info(why) end
    local items={{"Выбрать донора",function(v)
        CS.Wnd_SelectNpc.Instance:Select(WorldLua:GetSelectNpcCallback(once(v,p,function(actor,result)
            if not result or result.Count~=1 then return end
            local donor=find(result[0])
            if not donor then return end
            self:ConfirmGift(actor,p,donor.ID,false,iris():Name(donor))
        end)),g_emNpcRank.Disciple,1,1,nil,nil,XT("Взрослый доброволец Сенджу"))
    end}}
    local stored=G:Stored()
    if stored then items[#items+1]={"Дар · "..stored.name,function(v) self:ConfirmGift(v,p,stored.id,true,stored.name) end} end
    items[#items+1]={"Отмена"}
    menu(n,p,"Дар Сенджу","Выбери добровольца или сохранённый дар погибшего ученика. Донор сохраняет глаза и кровь. Его материал можно использовать один раз.",items)
end
function UI:Route(n,p,path)
    local r,R=p.rinne,rinne()
    if path=="graft" and not r.graft then return self:Clinic(n,p) end
    local why=R:Gate(n,p,path)
    if why then return info(why) end
    if r.route==path and R:Ready(r,path) then
        return menu(n,p,"Небесное испытание",
            "Три волны по 20 секунд · 5, 10 и 15 ци/с. Всего 600 ци.\n\nСохраняй покой с закрытыми глазами. Бой, открытие глаз или нехватка ци прервут испытание. Пройденные дни сохранятся.",
            {{"Принять испытание",function(v) reply(v,R:Challenge(v,p,path)) end},{"Отложить"}})
    end
    if r.route==path and r.practice then
        r.practice=false
        return iris():Say(n,"Практика приостановлена. Дни сохранены.")
    end
    reply(n,R:Start(n,p,path))
end
function UI:Open(n,p)
    local r,R=p.rinne,rinne()
    local items={}
    if r.stage>0 then
        items[1]={"Сменить режим · Ctrl + O",function(v) reply(v,R:Switch(v,p)) end}
        if r.stage<#R.levels or r.load>0 or r.meditate then
            local label=r.stage<#R.levels and "Медитация · 5 опыта в день" or "Медитация · восстановление"
            items[2]={r.meditate and "Прекратить медитацию" or label,function(v)
                r.meditate=not r.meditate
                iris():Say(v,r.meditate and "Медитация включена. Закрой глаза вне боя." or "Медитация остановлена.")
            end}
        end
    elseif not r.trial then
        for _,k in ipairs(R.routes) do
            local path=k
            local prefix=""
            if r.route==path then prefix=R:Ready(r,path) and "Испытание · " or r.practice and "Остановить · " or "Продолжить · " end
            items[#items+1]={prefix..R.labels[path],function(v) self:Route(v,p,path) end}
        end
    end
    if r.stage>0 then
        items[#items+1]={"Карта шести путей",function(v) GameMain:GetMod("NR_Six"):Card(v,p) end}
        items[#items+1]={"Боевые пути · Ctrl + T",function() GameMain:GetMod("NR_PathBook"):Key("NR_PathMenu") end}
    end
    items[#items+1]={"Карта пробуждения",function(v) self:Card(v,p) end}
    items[#items+1]={"Закрыть"}
    menu(n,p,"Путь Риннегана",self:Report(n,p),items)
end
function UI:Key(id)
    local m,A=main(),art()
    local card=A.panelKind=="rinne"
    if A.panel then A:Close() end
    m.rinneRequest=nil
    if id=="NR_RinneCard" and card then return end
    local n=find(m.focus)
    local p=n and m.people[n.ID]
    if not p or not eligible(n) or not rinne():Owner(n,p) then
        return info("Выбери взрослого носителя Риннегана или собственного Вечного Мангекё через Shift + I.")
    end
    rinne():State(p)
    if id=="NR_RinneCard" then return self:Card(n,p) end
    if id=="NR_RinneSwitch" then return reply(n,rinne():Switch(n,p)) end
    self:Open(n,p)
end

local function shorten(s,max)
    local count=0
    for pos in s:gmatch("()[%z\1-\127\194-\244]") do
        count=count+1
        if count>max then return s:sub(1,pos-1).."…" end
    end
    return s
end
function UI:Layout(n,p,paint)
    local R,r=rinne(),p.rinne
    local lilac,dim,gold,fg="C4A5FF","BEB5CA","ECC080","F6EDFE"
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function text(x,y,w,size,c,s) paint("text",x,y,w,size+10,c,s,size) end
    local function disk(x,y,radius,c) paint("disk",x-radius,y-radius,2*radius,2*radius,c) end
    local function bar(x,y,w,v,c)
        rect(x,y,w,4,"483D55")
        if v>0 then rect(x,y,w*math.min(1,v),4,c) end
    end
    rect(0,0,800,522,"15121E")
    rect(0,0,5,75,lilac)
    text(24,14,350,13,gold,"ДОДЗЮЦУ    /    РИННЕГАН")
    text(23,34,342,25,fg,shorten(iris():Name(n),18))
    text(354,16,427,17,lilac,mode(p))
    text(354,44,427,13,dim,self:Status(r))
    rect(24,82,752,1,"463B56")
    local cx,cy=176,222
    local awake=r.stage>0
    local accent=awake and lilac or "937CA9"
    for i=0,4 do
        disk(cx,cy,104-16*i,awake and ("524269") or "392E48")
        disk(cx,cy,103-16*i,"191522")
    end
    for i=1,5 do
        local a=(i-1)*math.pi*2/5
        local x,y=cx+104*math.sin(a),cy-104*math.cos(a)
        disk(x,y,9,"171320")
        disk(x,y,6,i<=r.stage and gold or "615373")
        disk(x,y,3,i<=r.stage and "FFEDBC" or "1D1628")
    end
    disk(cx,cy,79,"0C0914")
    disk(cx,cy,76,accent)
    for i=1,4 do
        disk(cx,cy,74-13*i,"31243F")
        disk(cx,cy,72-13*i,accent)
    end
    disk(cx,cy,13,"181023")
    disk(cx-5,cy-5,3,"F6E8FF")
    local source=r.implant and ("От "..shorten(r.origin,14)) or r.route and R.labels[r.route] or "Выбор пути"
    text(26,352,290,13,gold,r.implant and "ПЕРЕСАДКА  /  ЦИ ×3  /  НАГРУЗКА ×2" or "ПУТЬ ПРОБУЖДЕНИЯ")
    text(25,373,290,21,fg,source)
    if awake then
        local d,nextLevel=R.levels[r.stage],R.levels[r.stage+1]
        local top=nextLevel and nextLevel.xp or d.xp
        text(25,410,282,14,dim,(r.stage==1 or r.implant or r.donated) and "Один глаз" or "Два глаза")
        text(25,434,290,14,lilac,r.meditate and "Медитация включена" or "Медитация выключена")
        rect(354,104,422,100,"251E33")
        text(370,114,245,13,gold,"СТАДИЯ "..r.stage.."   /   5")
        text(370,137,231,20,fg,d.name)
        text(608,139,168,15,lilac,math.floor(r.xp).." / "..top.." опыта")
        bar(370,181,390,r.xp/top,lilac)
        local tint=r.load>=80 and "FF826B" or r.load>=40 and gold or "7ADFCF"
        rect(354,216,422,104,"251E33")
        text(370,226,250,13,gold,"ДУХОВНАЯ НАГРУЗКА")
        text(700,225,78,15,tint,math.floor(r.load).."%")
        text(370,251,390,16,fg,pressure(r))
        bar(370,290,390,r.load/100,tint)
        for _,k in ipairs({40,60,80}) do rect(369+3.9*k,287,2,10,"EDE1F7") end
        text(354,341,422,13,gold,"БОНУСЫ РИННЕГАНА   /   "..string.format("%.2f",R:Cost(r)).." ЦИ/С")
        for i,stat in ipairs({{"Заклинания",d.spell},{"Щит",d.shield},{"Обзор",d.vision},{"Копирование",d.copy}}) do
            local x,y=354+(i-1)%2*214,371+math.floor((i-1)/2)*42
            rect(x,y,208,36,"241F31")
            text(x+10,y+6,137,14,dim,stat[1])
            text(x+147,y+6,60,14,lilac,"+"..stat[2].."%")
        end
    else
        text(25,410,290,14,dim,"Вне боя · с закрытыми глазами")
        text(25,434,291,14,lilac,"Испытание · 60 с · 600 ци")
        for i,k in ipairs(R.routes) do
            local y=105+(i-1)*121
            local on=r.route==k
            local tint=on and lilac or dim
            local why=R:Gate(n,p,k)
            rect(354,y,422,108,"251E33")
            rect(354,y,3,108,on and lilac or "51405D")
            text(370,y+12,240,18,fg,R.labels[k])
            text(620,y+15,152,14,tint,R:Progress(r,k))
            text(370,y+46,386,15,why and dim or "7ADFCF",why or (R:Ready(r,k) and "Можно пройти испытание" or "Условия выполнены"))
            bar(370,y+86,390,(r.days[k] or 0)/R.days[k],tint)
        end
    end
    rect(0,477,800,45,"211B2C")
    text(24,488,225,14,fg,"Ctrl + M   ·   Меню")
    text(260,488,285,14,lilac,"Ctrl + O   ·   Сменить режим")
    text(605,488,184,14,gold,"Ctrl + P   ·   Закрыть")
end
function UI:Card(n,p)
    if not art():Panel("rinne",800,522,function(paint) self:Layout(n,p,paint) end) then
        info(self:Report(n,p))
    end
end
