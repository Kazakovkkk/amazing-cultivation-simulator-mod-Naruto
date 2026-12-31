local UI=GameMain:NewMod("NR_PersonalBook")
local function gifts() return GameMain:GetMod("NR_Personal") end
local function info(msg) WorldLua:ShowMsgBox(msg,"Личные техники Риннегана") end
local function detail(id,r)
    local text={
        limbo="Двойники · "..math.min(4,1+r)..(r==4 and " · ударная волна" or " · рывок за 1 с"),
        swap="Обмен местами · радиус "..(16+2*r),
        portal="Рывок к цели · удар ×"..string.format("%.2f",1.15+.25*r),
        rewind="3 с назад · до "..(10+5*r).."% здоровья и "..(700+250*r).." ци",
        edict="Блок техник на 5 с · целей до "..(1+r),
        tree="До "..(2+r).." союзников · радиус "..(12+r).." · ци из клетки",
        reveal="Обзор +60% · слабые места до "..(3+r).." целей",
        reflect="Отражение "..string.format("%.1f",25+r*7.5).."% потерь ци · "..(10+r).." с",
        ashes="Огненная зона · радиус "..(5+r).." · ударов "..(4+r),
        winter="Скорость −90% на 6 с · целей до "..(3+r)
    }
    return text[id]
end
local function price(p,e)
    local G=gifts()
    return G:Price(e,p.rinne).." ци   /   "..G.skills[e.id].cd.." с   /   +"..string.format("%.1f",G:StrainCost(p,e)).."% нагрузки"
end
local function state(n,p)
    local g=gifts():Ensure(n,p)
    if not g or p.rinne.stage<3 then info("Техника откроется на III стадии Риннегана.") return end
    return g
end
function UI:Report(n,p,g)
    local G=gifts()
    local lines={"Личный дар · по 5% мастерства за применение"}
    for i,e in ipairs({g.first,g.second}) do
        lines[#lines+1]="Shift + F"..(8+i).." · "..G.skills[e.id].name.." · "..e.xp.."%"
        lines[#lines+1]=detail(e.id,G:Rank(e))
        lines[#lines+1]=price(p,e).." · "..(G:Why(n,p,e) or "Готово")
    end
    return table.concat(lines,"\n")
end
function UI:Open(n,p)
    local g=state(n,p)
    if not g then return end
    local items={}
    local G=gifts()
    for i,e in ipairs({g.first,g.second}) do
        local slot=i==1 and "first" or "second"
        items[i]={G.skills[e.id].name,function(v) G:Cast(v,p,slot) end}
    end
    items[#items+1]={"Карта · Shift + F11",function(v) self:Card(v,p) end}
    items[#items+1]={"Закрыть"}
    GameMain:GetMod("NR_PathBook").Menu(n,p,"Личные техники",self:Report(n,p,g),items)
end
function UI:Layout(n,p,g,paint)
    local G=gifts()
    local function rect(x,y,w,h,c) paint("rect",x,y,w,h,c) end
    local function disk(x,y,r,c) paint("disk",x-r,y-r,2*r,2*r,c) end
    local function label(x,y,w,size,c,text) paint("text",x,y,w,size+9,c,text,size) end
    local fg,dim,gold="F9F2FF","CCC4DF","F7C886"
    rect(0,0,840,464,"15121F")
    rect(0,0,5,74,"C3A4FF")
    label(22,12,380,13,gold,"РИННЕГАН    /    СТАДИЯ "..p.rinne.stage)
    label(21,32,418,25,fg,"Личные техники")
    label(490,28,338,16,dim,math.floor(n.LingV).." ци    ·    нагрузка "..math.floor(p.rinne.load).."%")
    for i,e in ipairs({g.first,g.second}) do
        local d,r=G.skills[e.id],G:Rank(e)
        local y=84+(i-1)*164
        local c,bg=d.tint,"262136"
        rect(21,y,798,152,bg)
        rect(21,y,4,152,c)
        for radius=37,5,-8 do disk(85,y+69,radius,c) disk(85,y+69,radius-1,bg) end
        for j=0,r do
            local angle=2*math.pi*j/(r+1)-math.pi/2
            disk(85+21*math.cos(angle),y+69+21*math.sin(angle),4,c)
        end
        label(51,y+114,90,13,c,"Shift + F"..(8+i))
        label(146,y+10,475,21,c,d.name)
        label(625,y+15,183,14,fg,G:Why(n,p,e) or "Готово")
        label(146,y+44,570,16,fg,detail(e.id,r))
        label(146,y+72,440,14,dim,price(p,e))
        label(625,y+72,182,14,c,"Освоено "..e.xp.."%")
        rect(146,y+104,640,5,"50475F")
        if e.xp>0 then rect(146,y+104,6.4*e.xp,5,c) end
        for j=0,4 do
            local x=146+j*160
            disk(x,y+106,4,j<=r and c or "887B9D")
            label(x-7,y+116,47,12,j<=r and c or dim,(j*25).."%")
        end
    end
    if not g.second then
        local e=g.first
        label(29,264,700,14,gold,"РАЗВИТИЕ ТЕХНИКИ")
        label(29,293,780,17,fg,"При 100%   ·   "..detail(e.id,4))
        label(29,333,780,15,dim,"Каждое успешное применение даёт 5% мастерства. Новая форма каждые 25%.")
        label(29,361,780,15,dim,"Второй дар выпадает при пробуждении с вероятностью 2%.")
    end
    rect(0,414,840,50,"2C243B")
    label(23,428,316,15,fg,"Shift + F9 / F10   ·   Применить")
    label(351,428,259,15,dim,"Shift + F12   ·   Меню")
    label(631,428,200,15,gold,"Shift + F11   ·   Закрыть")
end
function UI:Card(n,p)
    local g=state(n,p)
    if not g then return end
    if not GameMain:GetMod("NR_Art"):Panel("personal",840,464,function(paint) self:Layout(n,p,g,paint) end) then
        info(self:Report(n,p,g))
    end
end
