-- Build a view of one character. No synthetic keyboard input, costs, or spell copies.
local B=GameMain:NewMod("NR_EyeActions")
local function get(key) return GameMain:GetMod(key) end
local red,violet,white,jade="FF8074","C3A6FF","C5D2FF","6CE9D6"
local function page(list,title,tint,stat)
    local group={title=title,tint=tint,stat=stat or ""}
    list[#list+1]=group
    return function(id,label,icon,tip,reason,cd,on)
        local left=math.ceil(cd or 0)
        if left>0 and not (id=="ClanGuard" and on) then reason="Откат · "..left.." с" end
        group[#group+1]={id=id,label=label,icon=icon,tip=tip..(reason and ("\n"..reason) or ""),
            blocked=reason,cd=left,on=on}
    end
end
local function price(n,cost)
    if n.LingV<cost then return "Недостаточно ци" end
end
local function battle(n)
    if not n.FightBody or not n.FightBody.IsFighting then return "Только в бою" end
end
local function eyes(list,n,p)
    local E=get("NR_Iris")
    local a=p and p.iris
    local level=0
    for i=1,3 do if n.LuaHelper:CheckFeature("NR_Eye_Sharingan_"..i) then level=i end end
    if not a and level==0 and not n.LuaHelper:CheckFeature("NR_Blood_Uchiha") then return end
    local title=a and (a.ring and "Пересадка" or "Мангекё") or "Шаринган"
    local function sight(e) return e and not e.gone and math.ceil(e.sight).."%" or "—" end
    local stat=a and ("Л "..sight(a.left).."   П "..sight(a.right)) or ("Томоэ · "..level)
    local add=page(list,title,red,stat)
    if not a and level==0 then
        add("awaken","Пробудить","eye","Пробудить Шаринган у выбранного ученика")
        return
    end
    if not p then
        add("awaken","Выбрать","eye","Зарегистрировать носителя")
        return
    end
    local closed=not p.active and "Сначала открой глаза" or nil
    add("Toggle",p.active and "Закрыть" or "Открыть","eye","Открыть или закрыть глаза",nil,nil,p.active)
    if a then
        local function skill(key,id,label,icon)
            local e=a[key]
            if not e then return end
            local d=E.skills[e.skill]
            local qi=math.ceil(d.price*(a.outsider and 2.5 or 1))
            local why=closed or (not E:Sees(e) and "Глаз недоступен") or price(n,qi) or (not d.self and battle(n))
            add(id,label,icon,d.name.." · "..qi.." ци\n"..d.text,why,e.cd)
        end
        skill("left","Left","Левый","left")
        skill("right","Right","Правый","right")
        if a.ring then
            add("Both","Связка","pair","Техника второго глаза",closed)
        elseif a.left and a.right then
            local both=E:Sees(a.left) and E:Sees(a.right)
            local qi=math.ceil((E.skills[a.left.skill].price+E.skills[a.right.skill].price)*(a.outsider and 2.5 or 1))
            add("Both","Вместе","pair",(E.unions[E:Pair(a)] or "Двойная печать").." · "..qi.." ци",
                closed or (not both and "Нужны оба глаза") or price(n,qi) or battle(n),math.max(a.left.cd,a.right.cd))
            if not a.outsider then
                local up=(a.armor or 0)>0
                local cost,drain=get("NR_Duel"):ArmorPrice(a)
                local reason=closed or (not both and "Нужны оба глаза") or price(n,cost+drain)
                if up then reason=nil end
                add("Armor","Сусаноо","shield",up and "Развеять Сусаноо" or
                    ("Сусаноо · "..cost.." ци и "..drain.." ци/с"),reason,up and 0 or a.armorCD,up)
            end
        end
        if a.eternal then skill("legacy","Legacy","Наследие","star") end
        if #list[#list]<6 then add("Card","Летопись","book","Открыть летопись глаз") end
    else
        add("Status","Состояние","book","Мастерство и расход ци")
        add("Quiet","Созерц.","star","Созерцание для трёх томоэ",level<3 and "Нужны три томоэ")
        add("Challenge","Испыт.","pair","Выбор пути к Мангекё",level<3 and "Нужны три томоэ")
    end
end
local function clan(list,n,p)
    if not n.LuaHelper:CheckFeature("NR_Blood_Hyuga") then return end
    local C=get("NR_Clans")
    local c=p and p.clan
    local t=c and c.shrine
    local s=t and t.awake and t.mantle
    local stat=s and ("Сферы "..s.orbs.."/"..get("NR_Lunar"):Limit(s).."  ·  Нагр. "..math.floor(s.heat/5).."%") or
        ("Хьюга · "..math.floor(c and c.xp.Hyuga or 0).."%")
    local add=page(list,t and t.awake and "Тенсейган" or "Бьякуган",t and t.awake and jade or white,stat)
    if c and c.school=="Hyuga" then
        for i,k in ipairs(C.slots) do
            local def=C.skills[C:Technique(c,k)]
            if def then
                add("Clan"..({"Basic","Advanced","Mix"})[i],({"Бьякуган","Кулак","Связка"})[i],
                    ({"eye","palm","pair"})[i],def.name.." · "..C:Cost(c,k).." ци\n"..def.text,
                    C:Blocked(n,p,k) or (def.range and battle(n)),math.max(c.cd[k] or 0,c.cd.lock or 0))
            end
        end
    end
    if t and t.awake then
        local on=s and s.active
        local why
        if not on then
            why=not n.LuaHelper:CheckFeature("NR_Tenseigan") and "Нужны оба родных глаза" or
                s and s.lock and "Перегрузка" or price(n,180)
        end
        add("ClanCloak",on and "Снять" or "Покров","orbit",on and "Снять покров" or
            "Лунный покров · 180 ци и 18 ци/с",why,s and s.cd,on)
        local reason=not s or s.xp<25
        add("ClanWard","Защита","shield","Защита раненого ученика · 2 сферы и 180 ци\nЩит +40% на 6 с · радиус 16",
            reason and "Нужно 25% мастерства Тенсейгана" or not on and "Включи покров" or
            s.orbs<2 and "Не хватает сфер" or price(n,180),s and s.wardCD)
        add("ClanWheel","Вихрь","whirl","Серебряное колесо · 3 сферы и 360 ци\nВыбрать центр вихря · до 4 врагов",
            get("NR_Lunar"):WheelReason(n,s),s and s.wheelCD)
        add("ClanGold","Клинок","blade","Золотое колесо · 6 сфер и 650 ци\nУдар через 1 с · 24 × 3 клетки · до 5 врагов",
            get("NR_Lunar"):GoldReason(n,s),s and s.goldCD)
        local g=s and s.guardian
        local ally=g and ThingMgr:FindThingByID(g.allyId)
        local tip=ally and ("Лунный страж · "..get("NR_Iris"):Name(ally)) or
            "Лунный страж · 9 сфер и 900 ци\nОхрана союзника на 15 с · радиус удара 8"
        add("ClanGuard","Страж","sentinel",tip,get("NR_Lunar"):GuardReason(n,s),
            g and g.left or s and s.guardCD,g~=nil)
    end
    add("clan","Клан","book","Школа, святилище и тренировка Хьюга")
end
local short={"Толчок","Тяга","Сфера","Волна","Руки","Залп","Пушка","Тело","Память","Изучить","Разрыв",
    "Душа","Чары","Отток","Ци","Заслон","Гончая","Сокол","Краб","Носорог"}
local function paths(list,n,p)
    local R=get("NR_Rinne")
    if not p or not p.iris or not R:Owner(n,p) then return end
    local r=p.rinne
    if not r or r.stage<1 then
        page(list,"Риннеган",violet)("RinneMenu","Путь","rings","Пути пробуждения Риннегана")
        return
    end
    local stat="Нагрузка "..math.ceil(r.load).."%"
    local add=page(list,"Риннеган",violet,stat)
    local function toggle()
        add("Toggle",p.active and "Закрыть" or "Открыть","eye","Открыть или закрыть глаза",nil,nil,p.active)
        add("RinneSwitch","Режим","rings","Переключить режим Риннегана",nil,r.lock,R:Mode(p))
    end
    toggle()
    add("PathMenu","Пути","book","Все пути, включая Нараку и Внешний путь")
    add("RinneMenu","Развитие","star","Прогресс Риннегана и испытания")
    local G,g=get("NR_Personal"),r.personal
    for _,k in ipairs({"first","second"}) do
        local e=g and g[k]
        if e and r.stage>=3 then
            add("PathPersonal"..(k=="first" and "First" or "Second"),k=="first" and "Дар I" or "Дар II",
                k=="first" and "left" or "right",G.skills[e.id].name.." · "..G:Price(e,r).." ци",G:Why(n,p,e),e.cd)
        end
    end
    local P=get("NR_Paths")
    -- Blocked normalizes its path table. Inspect a copy so merely hovering
    -- over a character never initializes or writes to saved progression.
    local view=setmetatable({},{__index=p})
    view.rinne=setmetatable({paths={}},{__index=r})
    for k,v in pairs(r.paths or {}) do view.rinne.paths[k]=v end
    local s=P:State(view.rinne)
    local group
    for i,k in ipairs(P.order) do
        local d=P.skills[k]
        if d.level<=r.stage then
            if group~=d.path then
                group=d.path
                add=page(list,P.names[group],violet,stat)
                if group=="animal" then
                    add("PathRecall","Отозвать","back","Отозвать духа",not s.spirit and "Нет духа")
                else toggle() end
            end
            local why=P:Blocked(n,view,k)
            if why=="Shift + O" then why="Открой глаза" elseif why=="Ctrl + O" then why="Выбери режим Риннегана" end
            add("Path"..i,short[i],({"wave","pair","orbit","star"})[(i-1)%4+1],
                d.name.." · "..P:Cost(s,d).." ци\n"..d.text,why,math.max(s.cd[k] or 0,s.cd[group] or 0))
        end
    end
end
local function karma(list,n,p)
    local m,K=get("NarutoUniverse"),get("NR_Karma")
    if not m.moon or not m.moon.pact then return end
    local k=p and p.karma
    if not k or m.moon.vessel~=n.ID then
        if K:Available() then
            page(list,"Карма","FFCE65","Пустой сосуд")("MoonGate","Врата","sealK","Выбрать носителя боевой Кармы")
        end
        return
    end
    local side=k.side=="left" and "Л" or "П"
    local add=page(list,"Кокуган","FFCE65",side.." · "..k.xp.."%"..(k.active and " · 12 ци/с" or ""))
    add("KarmaEye",k.active and "Закрыть" or "Открыть","kokugan"..K:Spokes(k),
        "Кокуган · "..(k.side=="left" and "левый" or "правый").." глаз\n12 ци/с · "..K:Spokes(k).." спиц",
        K:Reason(n,p,"KarmaEye"),k.lock,k.active)
    add("KarmaSmall","Сжатие","shrink","Сукунахикона · 160 ци · 18 с\nСкорость +40% и щит +30% на 3 с",
        K:Reason(n,p,"KarmaSmall"),k.smallCD)
    add("KarmaRods","Стержни","pins","Чёрные стержни · 220 ци · 16 с\nБлижайший враг в 16 клетках · замедление на 4 с",
        K:Reason(n,p,"KarmaRods"),k.rodCD)
    add("MoonGate","Печать","sealK","Сведения о носителе и журнал Лунных врат")
end
function B:Pages(n,p)
    local list={}
    eyes(list,n,p)
    clan(list,n,p)
    paths(list,n,p)
    karma(list,n,p)
    return list
end
function B:Use(n,p,id,current)
    local m=get("NarutoUniverse")
    if id=="awaken" then
        local id,save=n.ID,m.people
        local token={}
        self.pending=token
        WorldLua:ShowStoryBox(get("NR_Iris"):Name(n).." · открыть первую ступень Шарингана?",
            "Пробуждение",{"Отмена","Пробудить"},function(choice)
                if token~=self.pending then return end
                self.pending=nil
                if choice~=1 or m.people~=save then return end
                local ok,v=pcall(current)
                if ok and v and v.ID==id and m.people[id]==p then m:Awaken(v) end
            end)
        return
    end
    if id=="MoonGate" then return m:OnHotKey("NR_MoonGate","down") end
    if id=="clan" then return get("NR_ClanBook"):Choose(n) end
    if not p or m.people[n.ID]~=p then return end
    m.focus=n.ID
    if id=="ClanGuard" then return get("NR_ClanBook"):Key("NR_ClanGuard",current) end
    m:OnHotKey("NR_"..id,"down")
end
