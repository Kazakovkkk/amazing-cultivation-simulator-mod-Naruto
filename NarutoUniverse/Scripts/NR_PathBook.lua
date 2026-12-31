local UI=GameMain:NewMod("NR_PathBook")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function paths() return GameMain:GetMod("NR_Paths") end
local function art() return GameMain:GetMod("NR_Art") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function info(msg) WorldLua:ShowMsgBox(msg,"Боевые пути") end
local function actor()
    local m=main()
    local n=m.focus and ThingMgr:FindThingByID(m.focus)
    local p=n and m.people[n.ID]
    if p and p.rinne and p.rinne.stage>0 and GameMain:GetMod("NR_Rinne"):Owner(n,p)
        and GameMain:GetMod("NR_Elements"):Eligible(n) then return n,p end
end
local function menu(n,p,title,msg,items)
    local m,token,id=main(),{},n.ID
    m.pathRequest=token
    local labels={}
    for i,entry in ipairs(items) do labels[i]=entry[1] end
    WorldLua:ShowStoryBox(msg,title,labels,function(index)
        if m.pathRequest~=token then return end
        m.pathRequest=nil
        local ok,err=pcall(function()
            local choice=items[index+1]
            if not choice or not choice[2] then return end
            local current,record=actor()
            if not current or current.ID~=id or record~=p then return info("Выбор ученика изменился.") end
            choice[2](current)
        end)
        if not ok then
            print("[NarutoUniverse] path choice: "..tostring(err))
            info("Открой боевые пути заново. Подробности в журнале.")
        end
    end)
end
-- Treatment and path actions share the same one-shot callback and focus checks.
UI.Menu=menu
function UI:Confirm(n,p,target,price)
    local id=target.ID
    menu(n,p,"Извлечение души",iris():Name(target).." · №"..id..
        "\n\nЦель погибнет. Это действие необратимо. Цена — "..price.." ци."..
        "\nЕсли цель сменится или восстановится, приём отменится.",{
        {"Отмена"},{"Извлечь душу",function(v) paths():Cast(v,p,"extract",id) end}})
end
local function status(n,p,k)
    local P,r=paths(),p.rinne
    local s=P:State(r)
    if s.spirit and s.spirit.id==k then return "Ещё "..s.spirit.time.." с" end
    if k=="body" and s.body then return "Ещё "..s.body.." с" end
    if s.guard and s.guard.id==k then return "Ещё "..s.guard.time.." с" end
    if type(s[k])=="table" and s[k].left then return "Осталось "..s[k].left end
    local why=P:Blocked(n,p,k)
    if why then return why end
    return (r.load+P:StrainCost(r,P.skills[k])>=100-1e-8) and "Перегрузка!" or "Готово"
end
local function costs(r,d)
    local P=paths()
    local reach=d.range and ("   /   радиус "..d.range) or "   /   на себя"
    if d.upkeep then
        return P:Cost(P:State(r),d).." ци + "..(d.upkeep*P:State(r).factor).." ци/с · "..d.duration.." с · откат "..d.cd.." с"
    end
    return P:Cost(P:State(r),d).." ци   /   "..d.cd.." с   /   +"..string.format("%.1f",P:StrainCost(r,d)).."%"..reach
end
local function header(n,r)
    return iris():Name(n).." · стадия "..r.stage.." · нагрузка "..math.floor(r.load).."%"
end
local function summary(s)
    local left=s.memory and ("Память "..s.memory.time.." с") or "Нет памяти"
    local charge=s.guard and ("   ·   Лимит "..math.floor(s.guard.budget)) or ""
    return left.."   ·   Резерв "..math.floor(s.reserve).."/"..GameMain:GetMod("NR_Souls").capacity..charge
end
local function pair(second)
    if second=="animal" then return {"animal"} end
    if second then return {"human","preta"} end
    return {"deva","asura"}
end
function UI:Report(n,p,which,second)
    local P,r=paths(),p.rinne
    local s=P:State(r)
    local lines={header(n,r)}
    if which=="animal" then
        second="animal"
        lines[#lines+1]="Ctrl + D · отозвать духа"
    elseif second then lines[#lines+1]=summary(s) end
    for _,path in ipairs(pair(second)) do
        if not which or which==path then
            lines[#lines+1]=P.names[path].." · освоено "..s[path].."%"
            for i,k in ipairs(P.order) do
                local d=P.skills[k]
                if d.path==path then
                    lines[#lines+1]=P:Hotkey(i,true).." · "..d.name.." · "..status(n,p,k)
                    lines[#lines+1]=costs(r,d).." · "..d.text
                end
            end
        end
    end
    return table.concat(lines,"\n")
end
function UI:Skills(n,p,path)
    local P,items=paths(),{}
    for i,k in ipairs(P.order) do
        local id=k
        local def=P.skills[id]
        if def.path==path then
            items[#items+1]={P:Hotkey(i,true).." · "..def.name,function(v) P:Cast(v,p,id) end}
        end
    end
    if path=="animal" and p.rinne.paths.spirit then
        items[#items+1]={"Отозвать духа",function(v) GameMain:GetMod("NR_Animals"):Recall(v,p) end}
    end
    items[#items+1]={"Назад",function(v) self:Open(v,p) end}
    menu(n,p,P.names[path].." · приёмы",self:Report(n,p,path,path=="human" or path=="preta"),items)
end
function UI:Open(n,p)
    local r=p.rinne
    local s=paths():State(r)
    menu(n,p,"Боевые пути",header(n,r)..
        "\n\nНарака лечит вне боя. Ctrl + Z · Внешний путь. Ctrl + O меняет режим, Shift + O открывает глаза."..
        "\nКаждый успешный приём развивает свой путь и увеличивает нагрузку. При 100% глаза закроются на сутки."..
        "\nCtrl + Y · Дэва и Асура. Ctrl + U · Человек и Прета. Ctrl + I · Призыв. Ctrl + M · Карта шести путей.\n"..summary(s),{
        {"Путь Дэвы · "..s.deva.."%",function(v) self:Skills(v,p,"deva") end},
        {"Путь Асуры · "..s.asura.."%",function(v) self:Skills(v,p,"asura") end},
        {"Путь Человека · "..s.human.."%",function(v) self:Skills(v,p,"human") end},
        {"Путь Преты · "..s.preta.."%",function(v) self:Skills(v,p,"preta") end},
        {"Путь Животных · "..s.animal.."%",function(v) self:Skills(v,p,"animal") end},
        {"Путь Нараки · "..s.naraka.."%",function(v) GameMain:GetMod("NR_Naraka"):Open(v,p) end},
        {"Личные техники · Shift + F12",function(v) GameMain:GetMod("NR_PersonalBook"):Open(v,p) end},
        {"Внешний путь",function(v) GameMain:GetMod("NR_OuterBook"):Open(v,p) end},
        {"Закрыть"}})
end
local function short(s)
    local count=0
    for pos in s:gmatch("()[%z\1-\127\194-\244]") do
        count=count+1
        if count>18 then return s:sub(1,pos-1).."…" end
    end
    return s
end
function UI:Layout(n,p,paint,second)
    local P,r=paths(),p.rinne
    local s=P:State(r)
    local fg,dim,gold="F7EDFF","C6BDCE","EDBD7D"
    local function rect(x,y,w,h,tint) paint("rect",x,y,w,h,tint) end
    local function disk(x,y,a,tint) paint("disk",x-a,y-a,2*a,2*a,tint) end
    local function label(x,y,w,size,tint,value) paint("text",x,y,w,size+9,tint,value,size) end
    local function bar(x,y,w,value,color)
        rect(x,y,w,4,"514860")
        if value>0 then rect(x,y,w*value/100,4,color) end
    end
    rect(0,0,878,624,"15121E")
    rect(0,0,5,74,"C3A4FF")
    label(22,12,421,13,gold,second and summary(s) or "РИННЕГАН    /    БОЕВЫЕ ПУТИ")
    label(21,32,390,25,fg,short(iris():Name(n)))
    label(449,14,205,15,fg,"Стадия "..r.stage.."   ·   "..math.floor(n.LingV).." ци")
    label(680,14,178,15,dim,"Нагрузка "..math.floor(r.load).."%")
    bar(449,47,405,r.load,r.load>=80 and "FF846B" or "BC9CEF")
    for _,k in ipairs({40,60,80}) do rect(448+k*4.05,44,2,10,"E6DDF0") end
    for col,path in ipairs(pair(second)) do
        local x=22+426*(col-1)
        local tint=col==1 and "C4A5FF" or "FFAA68"
        local bg=col==1 and "261F37" or "30232A"
        if second then
            tint=col==1 and "FF9FBD" or "77E4D7"
            bg=col==1 and "372236" or "183436"
        end
        rect(x,77,406,64,bg)
        local cx,cy=x+31,108
        if second then
            for j=0,5 do
                local a=j*math.pi/3
                local dx,dy=cx+12*math.cos(a),cy+12*math.sin(a)
                disk(dx,dy,9,tint)
                disk(dx,dy,7,bg)
            end
            if col==2 then disk(cx,cy,14,bg) disk(cx,cy,10,tint) disk(cx,cy,8,bg) end
            disk(cx,cy,4,fg)
        elseif col==1 then
            for j=0,2 do disk(cx,cy,20-j*6,tint) disk(cx,cy,18-j*6,bg) end
            disk(cx,cy,3,fg)
        else
            for j=1,8 do
                local a=j*math.pi/4
                rect(cx+16*math.cos(a)-3,cy+16*math.sin(a)-3,6,6,tint)
            end
            for j=0,1 do disk(cx,cy,15-j*8,tint) disk(cx,cy,12-j*8,bg) end
        end
        local title=col==1 and "Путь Дэвы" or "Путь Асуры"
        if second then title=col==1 and "Путь Человека" or "Путь Преты" end
        label(x+63,85,195,19,tint,title)
        label(x+255,89,145,13,fg,"Освоено "..s[path].."%")
        bar(x+64,123,321,s[path],tint)
        for j=1,4 do
            local i=(col-1)*4+j
            local k=P.order[second and i+8 or i]
            local def=P.skills[k]
            local st=status(n,p,k)
            local y=149+(j-1)*106
            rect(x,y,406,98,"211C2B")
            rect(x,y,3,98,tint)
            rect(x+15,y+12,36,24,bg)
            label(x+24,y+12,31,15,tint,"F"..i)
            label(x+60,y+10,224,17,fg,def.name)
            local color=st=="Готово" and "7ADFCF" or st=="Перегрузка!" and "FF8067" or gold
            label(x+287,y+13,115,13,color,st)
            label(x+16,y+40,385,14,dim,def.text)
            label(x+16,y+67,385,13,tint,costs(r,def))
        end
    end
    rect(0,577,878,47,"221C2C")
    label(22,589,260,14,fg,(second and "Shift" or "Ctrl").." + F1–F8   ·   Применить")
    label(320,589,340,14,dim,"Ctrl + T   ·   Выбрать через меню")
    label(693,589,179,14,gold,(second and "Ctrl + U" or "Ctrl + Y").."   ·   Закрыть")
end
function UI:Card(n,p,second)
    if not art():Panel(second and "souls" or "paths",878,624,function(paint) self:Layout(n,p,paint,second) end) then
        info(self:Report(n,p,nil,second))
    end
end
function UI:Key(id)
    local m,A=main(),art()
    local card=A.panelKind
    if A.panel then A:Close() end
    m.pathRequest,m.rinneRequest=nil,nil
    if (id=="NR_PathCard" and card=="paths") or (id=="NR_PathSouls" and card=="souls") then return end
    if id=="NR_PathPersonalCard" and card=="personal" then return end
    if id=="NR_PathLinks" and card=="links" then return end
    if id=="NR_PathAnimals" and card=="animals" then return end
    local n,p=actor()
    if not p then return info("Выбери через Shift + I ученика с пробуждённым Риннеганом.") end
    if id:match("^NR_PathPersonal") then
        if id=="NR_PathPersonalMenu" then return GameMain:GetMod("NR_PersonalBook"):Open(n,p) end
        if id=="NR_PathPersonalCard" then return GameMain:GetMod("NR_PersonalBook"):Card(n,p) end
        if id=="NR_PathPersonalFirst" or id=="NR_PathPersonalSecond" then
            return GameMain:GetMod("NR_Personal"):Cast(n,p,id=="NR_PathPersonalFirst" and "first" or "second")
        end
        return
    end
    if id=="NR_PathCard" then return self:Card(n,p) end
    if id=="NR_PathSouls" then return self:Card(n,p,true) end
    if id=="NR_PathAnimals" then return self:AnimalCard(n,p) end
    if id=="NR_PathRecall" then return GameMain:GetMod("NR_Animals"):Recall(n,p) end
    if id=="NR_PathOuter" then return GameMain:GetMod("NR_OuterBook"):Open(n,p) end
    if id=="NR_PathLinks" then return GameMain:GetMod("NR_OuterBook"):Card(n,p) end
    if id=="NR_PathLinkToggle" then return GameMain:GetMod("NR_OuterBook"):Toggle(n,p) end
    if id=="NR_PathNaraka" then return GameMain:GetMod("NR_Naraka"):Open(n,p) end
    if id=="NR_PathMenu" then return self:Open(n,p) end
    local i=tonumber(id:match("^NR_Path(%d+)$"))
    if i and paths().order[i] then return paths():Cast(n,p,paths().order[i]) end
end

-- Small monochrome seals use the same primitives in FairyGUI and the preview.
local seals={
    hound={"#.........#","##.......##","###..#..###","###########",".#########.",".#..###..#.","..##.#.##..","...#####...","...#...#...","....###....",".....#....."},
    falcon={"#.........#","##.......##","###.....###","####.#.####",".#########.","..#######..",".##.###.##.","....###....","...##.##...","..##...##.."},
    crab={"#.#.....#.#","###.....###","##.#...#.##",".#########.","..#######..","##.#####.##","..#######..","##.#####.##","#.#.....#.#","..#.....#.."},
    rhino={".....#.....","#....#....#","##..###..##","###########",".####.####.",".#..#.#..#.","..##...##..","..#######..","..#.###.#..","...#####..."}
}
function UI:AnimalLayout(n,p,paint)
    local P,r=paths(),p.rinne
    local s=P:State(r)
    local fg,dim,gold="F8F3FF","C5BCD8","F3C786"
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function label(x,y,w,size,c,t) paint("text",x,y,w,size+9,c,t,size) end
    rect(0,0,842,516,"15121F")
    rect(0,0,5,75,"C8A6FF")
    label(24,13,390,13,gold,"РИННЕГАН    /    СТАДИЯ "..r.stage.."    /    ПРИЗЫВ")
    label(22,33,332,26,fg,"Путь Животных")
    label(395,16,215,16,fg,short(iris():Name(n)))
    label(395,42,270,14,dim,math.floor(n.LingV).." ци   ·   нагрузка "..math.floor(r.load).."%")
    label(660,18,159,15,"D6BCFF","Освоено "..s.animal.."%")
    rect(660,50,157,4,"514860")
    if s.animal>0 then rect(660,50,157*s.animal/100,4,"BF9AFF") end
    for i=17,20 do
        local k=P.order[i]
        local d=P.skills[k]
        local x,y=22+(i-17)%2*406,85+math.floor((i-17)/2)*172
        local active=s.spirit and s.spirit.id==k
        local c=d.tint
        rect(x,y,392,158,active and "312B43" or "231F31")
        rect(x,y,3,158,c)
        for row,line in ipairs(seals[k]) do
            for start,run in line:gmatch("()(#+)") do
                rect(x+15+(start-1)*3,y+15+(row-1)*3,#run*3,3,c)
            end
        end
        label(x+61,y+16,172,21,c,d.name)
        label(x+286,y+19,100,15,fg,P:Hotkey(i,true))
        label(x+16,y+56,368,16,fg,d.text)
        label(x+16,y+83,370,14,dim,costs(r,d))
        rect(x+16,y+111,359,1,"453D56")
        label(x+16,y+121,176,14,dim,"Удар каждые "..d.interval.." с")
        local st=status(n,p,k)
        label(x+214,y+121,170,14,active and c or st=="Готово" and "7ADFCF" or gold,st)
    end
    label(23,431,795,14,dim,"На старт нужны ци за призыв и на 1 с содержания глаз, тел и духа. После боя дух исчезает.")
    rect(0,467,842,49,"292237")
    label(23,480,230,15,fg,"Ctrl + T   ·   Меню")
    label(295,480,280,15,fg,"Ctrl + D   ·   Отозвать духа")
    label(662,480,175,15,gold,"Ctrl + I   ·   Закрыть")
end
function UI:AnimalCard(n,p)
    if not art():Panel("animals",842,516,function(paint) self:AnimalLayout(n,p,paint) end) then
        info(self:Report(n,p,"animal"))
    end
end
