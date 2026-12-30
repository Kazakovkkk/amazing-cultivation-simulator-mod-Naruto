-- A snapshot of progression, not a second skill tree. Read the actual gates
-- and upkeep formulas, and keep the overview independent of any target.
local U=GameMain:NewMod("NR_Six")
local keys={"Ctrl + Y","Ctrl + Y","Ctrl + U","Ctrl + U","Ctrl + I","Ctrl + N"}
local hints={"Притяжение и отталкивание","Оружие и защита","Память и душа","Поглощение ци","Призыв духа","Лечение вне боя"}
local stages={"I","II","III","IV","V"}
local function short(name)
    local i=0
    for pos in name:gmatch("()[%z\1-\127\194-\244]") do
        i=i+1
        if i>18 then return name:sub(1,pos-1).."…" end
    end
    return name
end
local function number(v)
    return (string.format("%.2f",v):gsub("0+$",""):gsub("[.,]$",""):gsub("%.",","))
end
function U:Read(n,p)
    local R=GameMain:GetMod("NR_Rinne")
    local P=GameMain:GetMod("NR_Paths")
    local O=GameMain:GetMod("NR_Outer")
    local r=p.rinne
    local s=r.paths or {}
    local cd=s.cd or {}
    local rows={}
    for i,k in ipairs(O.order) do
        local row={name=O.roles[k].name,key=keys[i],color=O.roles[k].color,xp=s[k] or 0,open=0,total=0}
        local nextSkill,waiting,soonest
        local function add(id,def,level,need)
            row.total=row.total+1
            if r.stage>=level and row.xp>=need then
                row.open=row.open+1
                local wait=cd[id] or 0
                if wait>0 and (not soonest or wait<soonest) then
                    waiting,soonest=def.name,wait
                end
            elseif not nextSkill or level<nextSkill.level or (level==nextSkill.level and need<nextSkill.need) then
                nextSkill={name=def.name,level=level,need=need}
            end
        end
        if k=="naraka" then
            local N=GameMain:GetMod("NR_Naraka")
            for _,id in ipairs(N.order) do add(id,N.treatments[id],N.stage,0) end
        else
            for _,id in ipairs(P.order) do
                local d=P.skills[id]
                if d.path==k then add(id,d,d.level,d.need) end
            end
        end
        if nextSkill then
            local gates={}
            if r.stage<nextSkill.level then gates[#gates+1]="Стадия "..stages[nextSkill.level] end
            if row.xp<nextSkill.need then gates[#gates+1]=nextSkill.need.."%" end
            row.note=(#gates==1 and row.xp<nextSkill.need and "Мастерство " or "")..table.concat(gates," + ")
            row.detail=k=="naraka" and "Лечение вне боя" or nextSkill.name
        else
            row.note,row.detail="Все приёмы открыты",hints[i]
            if (cd[k] or 0)>0 then
                row.note="Откат пути · "..math.ceil(cd[k]).." с"
            elseif k=="preta" then
                row.note="Резерв · "..math.floor(s.reserve or 0).."/"..GameMain:GetMod("NR_Souls").capacity
                if s.guard then row.detail="Защита · "..math.ceil(s.guard.time).." с" end
            elseif k=="human" and s.memory then
                row.note,row.detail="Память · "..math.ceil(s.memory.time).." с","Срок хранения знаний"
            elseif k=="animal" and s.spirit then
                row.note,row.detail=P.skills[s.spirit.id].name,"Осталось "..math.ceil(s.spirit.time).." с"
            elseif soonest then
                row.note,row.detail="Откат · "..math.ceil(soonest).." с",waiting
            end
        end
        rows[i]=row
    end
    local total,eye,bodies,animal=R:Budget(r)
    local active=R:Active(p)
    local status=active and "Открыт" or r.lock>0 and ("Блокировка · "..math.ceil(r.lock).." с") or "Выключен"
    local rate=active and number(total) or "0"
    local parts="Глаза "..number(eye).."   ·   Тела "..number(bodies).."   ·   Дух "..number(animal)
    local note=active and (n.LingV<total and "Мало ци на следующую секунду" or parts) or
        "При включении глаз · "..number(eye).." ци/с"
    local spent=r.tensei
    local ritual=r.stage<5 and "Внешний путь · стадия V" or "Ctrl + Z · Внешний путь"
    if spent then
        ritual="Откат "..math.ceil(spent.left).." дн."..(spent.weak>0 and (" · штраф "..math.ceil(spent.weak).." дн.") or "")
    end
    return {rows=rows,name=short(GameMain:GetMod("NR_Iris"):Name(n)),stage=stages[r.stage],
        load=math.floor(r.load),state=status,rate=rate.." ци/с",note=note,
        low=active and n.LingV<total,qi=math.floor(n.LingV),ritual=ritual,spent=spent~=nil}
end
function U:Report(d)
    local lines={d.name.." · "..d.stage.." · "..d.state.." · нагрузка "..d.load.."%",
        d.qi.." ци · "..d.rate.." · "..d.note}
    for _,v in ipairs(d.rows) do
        lines[#lines+1]=v.name.." · "..v.xp.."% · открыто "..v.open.."/"..v.total.." · "..v.note.." · "..v.detail.." · "..v.key
    end
    lines[#lines+1]=(d.spent and "Ринне Тенсей · " or "")..d.ritual
    return table.concat(lines,"\n")
end
function U:Layout(d,paint)
    local ink,fg,dim,gold="15121E","F7F1FF","C5BBCF","EBC38D"
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function disk(x,y,r,c) paint("disk",x-r,y-r,2*r,2*r,c) end
    local function text(x,y,w,sz,c,value) paint("text",x,y,w,sz+8,c,value,sz) end
    rect(0,0,856,558,ink)
    rect(0,0,5,80,"BE9AF9")
    text(24,12,270,13,gold,"РИННЕГАН    /    СТАДИЯ "..d.stage)
    text(23,32,280,28,fg,"Шесть путей")
    text(310,14,290,18,fg,d.name)
    text(310,41,300,14,dim,d.state.."   ·   "..d.qi.." ци")
    local tint=d.load>=80 and "FF8278" or d.load>=40 and gold or "78E0C9"
    text(626,15,212,15,tint,"Нагрузка    "..d.load.."%")
    rect(626,48,204,5,"483F5A")
    if d.load>0 then rect(626,48,2.04*d.load,5,tint) end
    for _,v in ipairs({40,60,80}) do rect(625+v*2.04,45,2,11,"EBDFF6") end
    rect(24,80,808,1,"463B56")
    for _,a in ipairs({{31,"ПУТЬ"},{218,"МАСТЕРСТВО"},{422,"ОТКРЫТО"},{532,"РАЗВИТИЕ"},{757,"КАРТА"}}) do
        text(a[1],91,math.min(175,850-a[1]),12,gold,a[2])
    end
    for i,row in ipairs(d.rows) do
        local y=116+(i-1)*56
        local bg=i%2==1 and "262035" or "1D1929"
        local c=row.color
        rect(24,y,808,54,bg)
        disk(53,y+27,15,c)
        disk(53,y+27,14,bg)
        disk(53,y+27,4,c)
        for j=1,6 do
            local a=j*math.pi/3
            disk(53+10*math.sin(a),y+27-10*math.cos(a),2,j<=i and c or "564C69")
        end
        text(81,y+14,130,18,fg,row.name)
        rect(218,y+25,115,5,"493F59")
        if row.xp>0 then rect(218,y+25,1.15*row.xp,5,c) end
        text(346,y+16,70,15,c,row.xp.."%")
        text(437,y+15,72,16,fg,row.open.." / "..row.total)
        text(532,y+5,219,14,row.open==row.total and c or fg,row.note)
        text(532,y+26,219,13,dim,row.detail)
        text(756,y+16,76,14,dim,row.key)
    end
    text(25,468,210,12,gold,"РАСХОД РИННЕГАНА")
    text(24,488,194,22,d.low and "FF8278" or fg,d.rate)
    text(206,491,345,14,d.low and "FF8278" or dim,d.note)
    text(563,468,277,12,gold,d.spent and "РИННЕ ТЕНСЕЙ" or "УПРАВЛЕНИЕ ТЕЛАМИ")
    text(563,491,277,14,fg,d.ritual)
    rect(0,526,856,32,"251F33")
    text(24,531,352,13,"CFAEFC","Ctrl + T   ·   Боевые пути")
    text(560,531,288,13,dim,"Нажми на карту, чтобы закрыть")
end
function U:Card(n,p)
    local d=self:Read(n,p)
    if not GameMain:GetMod("NR_Art"):Panel("six",856,558,function(paint) self:Layout(d,paint) end) then
        WorldLua:ShowMsgBox(self:Report(d),"Шесть путей")
    end
end
