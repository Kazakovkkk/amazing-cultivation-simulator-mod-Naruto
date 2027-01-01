-- Sect knowledge is distinct from a disciple's own blood and from the native
-- ACS cultivation system. Until ACS law selection and every learning path are
-- gated, never call UnLockGong for the clan laws or grant their books.
local L=GameMain:NewMod("NR_Laws")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function clans() return GameMain:GetMod("NR_Clans") end
local function family() return GameMain:GetMod("NR_Family") end
L.order={"ScarletReflection","ThunderEdge","SilentMirror","AshForge",
    "NineCrossings","ThousandKnots","CrimsonSpring","TwoHearts",
    "HeavenlyMeridian","StillSky","PureSpring","LunarLegacy","EternalSpring"}
L.defs={
    ScarletReflection={clan="Uchiha",name="Алое отражение",element="Огонь",first=true},
    ThunderEdge={clan="Uchiha",name="Грозовая кромка",element="Металл",story="Клинок на перевале"},
    SilentMirror={clan="Uchiha",name="Безмолвное зеркало",element="Вода",story="Два отражения на переправе"},
    AshForge={clan="Uchiha",name="Пепельная кузница",element="Огонь",story="Последний заказ"},
    NineCrossings={clan="Uzumaki",name="Девять переправ",element="Вода",first=true},
    ThousandKnots={clan="Uzumaki",name="Тысяча узлов",element="Без стихии",story="Письмо без последнего знака"},
    CrimsonSpring={clan="Uzumaki",name="Багряный источник",element="Дерево",story="Колодец без дна"},
    TwoHearts={clan="Uzumaki",name="Согласие двух сердец",element="Земля",story="Стук по ту сторону"},
    HeavenlyMeridian={clan="Hyuga",name="Небесный меридиан",element="Металл",first=true},
    StillSky={clan="Hyuga",name="Неподвижное небо",element="Земля",story="Колокол на ветру"},
    PureSpring={clan="Hyuga",name="Чистый источник",element="Вода",story="Третий пациент"},
    LunarLegacy={clan="Hyuga",name="Лунное наследие",element="Без стихии",story="Погасший маяк"},
    EternalSpring={clan="Senju",name="Вечная весна",element="Дерево",first=true}
}
L.first={Uchiha="ScarletReflection",Uzumaki="NineCrossings",Hyuga="HeavenlyMeridian",Senju="EternalSpring"}

-- Derive the first entitlements from existing persistent founder records.
-- This also migrates legacy saves without looking at live NPCs, changing their
-- current cultivation, or requiring an old founder to still be alive.
function L:Restore(data,founder,founders)
    local state={}
    for clan,id in pairs(self.first) do
        local owner=clan=="Uchiha" and founder or clan~="Uchiha" and (founders or {})[clan]
        if type(owner)=="number" and owner>0 and owner==math.floor(owner) then state[id]=true end
    end
    -- Preserve exact previously recorded entitlements only. Advanced stories
    -- aren't implemented; no action in this build creates these entries.
    if type(data)=="table" then
        for id in pairs(self.defs) do if data[id]==true then state[id]=true end end
    end
    return state
end
function L:OnFounded(n,clan)
    local m=main()
    local id=self.first[clan]
    local owner=clan=="Uchiha" and m.founder or clan~="Uchiha" and m.clanFounders[clan]
    if not id or not n or owner~=n.ID or not n.LuaHelper:CheckFeature(clans().lines[clan].feature) then return false end
    if m.lawUnlocks[id] then return false end
    m.lawUnlocks[id]=true
    return true
end
function L:Entitlement(n,id)
    -- This is authorization, not the native law-selection API. Blood check is
    -- based on the actual inherited feature, not the chosen training school.
    local def=self.defs[id]
    if not def then return nil,"Неизвестный клановый закон." end
    if not main().lawUnlocks[id] then return nil,"Знание ещё не открыто секте." end
    if not n or not n.IsAlive or n.IsPuppet or n.Camp~=g_emFightCamp.Player or family():Minor(n.ID) then
        return nil,"Нужен живой взрослый ученик секты."
    end
    local ok,allowed=pcall(function()
        return n.LuaHelper:GetAge()>=18 and n.LuaHelper:CheckFeature(clans().lines[def.clan].feature)
    end)
    if not ok or not allowed then return nil,"Нужна собственная кровь клана и совершеннолетие." end
    return true
end
-- Stable identifiers for the future native bindings, distinct from the
-- currently playable open law NR_Ember. No guessed native APIs are called.
function L:NativeId(id)
    if self.defs[id] then return "NR_Law_"..id end
end
function L:Plan(id)
    return GameMain:GetMod("NR_LawPlans").laws[id]
end
-- The actual active law and known books are checked every use, independently
-- of sect entitlement. Future native hooks must make the same check before
-- allowing the game to change a Gong or teach a unique book. This is not a hook.
function L:MayUse(n,id,index)
    local allowed,why=self:Entitlement(n,id)
    if not allowed then return nil,why end
    local plan=self:Plan(id)
    local book=plan and plan.books[index]
    if not n.IsDisciple or not book or not book.unique then return nil,"Уникальная техника не найдена." end
    local ok,reason=pcall(function()
        local h=n.LuaHelper
        if h:GetGongName()~=self:NativeId(id) then return "Нужен собственный изучаемый закон." end
        if book.branch>0 then
            local other=3-book.branch
            if h:IsLearnedEsoteric(plan.books[plan.schools[other]].id) then return "Выбрана несовместимая школа." end
        end
        local checked={}
        local function learned(i)
            if checked[i] then return true end
            local b=plan.books[i]
            if not h:IsLearnedEsoteric(b.id) then return false end
            for _,pre in ipairs(b.after) do if not learned(pre) then return false end end
            checked[i]=true
            return true
        end
        if not learned(index) then return "Нужно изучить книгу и её предшественников." end
    end)
    if not ok then return nil,"ACS не подтверждает изученный закон и книгу." end
    if reason then return nil,reason end
    return true
end
function L:Describe(id)
    local def,plan=self.defs[id],self:Plan(id)
    if not def or not plan then return "Неизвестный закон." end
    local text={"Проект «"..def.name.."» · "..def.element,
        "Согласованный план, ещё не игровое дерево.",
        "Ступени: "..#plan.stages.." · книги: "..#plan.books}
    for i,stage in ipairs(plan.stages) do
        text[#text+1]=i..". "..stage.name.." · уровень "..stage.level.." · "..stage.value.." развития · преграды "..#stage.necks
    end
    text[#text+1]="Школы: "..plan.books[plan.schools[1]].name.." / "..plan.books[plan.schools[2]].name
    for _,book in ipairs(plan.books) do
        if book.unique then text[#text+1]=book.level.." · "..book.name.." — "..book.description end
    end
    return table.concat(text,"\n")
end
function L:Report(n)
    local lines={"Путь тлеющей печати · общий закон ACS, без требования крови.",
        "Клановые законы · подготовка доступа. Записи ниже не меняют культивацию и не дают техник."}
    local m=main()
    for _,id in ipairs(self.order) do
        local def=self.defs[id]
        local state
        if m.lawUnlocks[id] then
            state=self:Entitlement(n,id) and "право по крови есть" or "нет права у этого ученика"
            state="знание секты записано; "..state
        else
            state=def.first and "основание клана" or "сюжет «"..def.story.."»"
            state="закрыт · "..state
        end
        lines[#lines+1]=def.name.." · "..clans().lines[def.clan].name.." · "..def.element.." · "..state
    end
    lines[#lines+1]="Подключение выбора закона, прорывов и закрытых книг к ACS ещё не готово."
    return table.concat(lines,"\n")
end
