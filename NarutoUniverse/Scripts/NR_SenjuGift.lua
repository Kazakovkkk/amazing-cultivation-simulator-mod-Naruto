-- The Senju gift is separate from eye donation. One sample per donor.
local G=GameMain:NewMod("NR_SenjuGift")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function free(n)
    return GameMain:GetMod("NR_Elements"):Eligible(n) and not n.FightBody.IsFighting
end
local function stat(fn)
    local ok,v=pcall(fn)
    return ok and tonumber(v) or 0
end
G.cost=1000
G.outcomes={
    full={days=0,text="Полное приживление. Началась адаптация."},
    partial={days=10,text="Частичное приживление. Через 10 дней начнётся адаптация."},
    reject={days=5,text="Отторжение. Щит ослаблен на 10% на 5 дней."},
    wound={days=20,text="Повреждение меридианов. Щит и заклинания слабее на 20% в течение 20 дней."}
}
function G:Death(dead)
    local m=main()
    local key=tostring(dead.ID)
    if m.senjuGifts[key] or dead.Camp~=g_emFightCamp.Player or not dead.IsDisciple then return end
    local member=GameMain:GetMod("NR_Family"):Person(dead.ID)
    if member and member.home and member.age<18 then return end
    local ok,senju=pcall(function() return dead.LuaHelper:CheckFeature("NR_Blood_Senju") end)
    if not (ok and senju) and not (member and member.lines and member.lines.Senju) then return end
    local age=stat(function() return dead.LuaHelper:GetAge() end)
    if age<18 and not (member and (member.age or 0)>=18) then return end
    m.senjuGifts[key]={id=dead.ID,name=iris():Name(dead)}
end
function G:Stored()
    local first
    for _,gift in pairs(main().senjuGifts) do
        if not gift.used and (not first or gift.id<first.id) then first=gift end
    end
    return first
end
function G:Check(n,p,job)
    local m,r=main(),p.rinne
    if not free(n) or p.active or not rinne():Native(n,p) then return nil,"Нужен собственный Вечный Мангекё. Закрой глаза вне боя." end
    if r.stage>0 or r.trial or r.graft or r.recovery>0 then return nil,"Сейчас операция недоступна." end
    if m.clinic then return nil,"Сначала заверши решение о передаче глаз." end
    local doctor=find(m.doctor)
    local skill=stat(function() return doctor.LuaHelper:GetSkillLevel(CS.XiaWorld.g_emNpcSkillType.Medicine) end)
    if not free(doctor) or doctor.ID==n.ID or skill<6 or m.salve<1 then
        return nil,"Shift + D · нужен отдельный врач с медициной от 6 и мазь."
    end
    if n.LingV<self.cost then return nil,"Нужно "..self.cost.." ци." end
    if job then
        if not job.from or job.from==doctor.ID or job.from==n.ID or job.doctor~=doctor.ID then
            return nil,"Пациент, донор и врач должны быть разными. Проверь выбор врача."
        end
        local gift=m.senjuGifts[tostring(job.from)]
        if job.dead then
            if not gift or gift.used then return nil,"Материал уже использован." end
        else
            local donor=find(job.from)
            if gift or not free(donor) or not donor.LuaHelper:CheckFeature("NR_Blood_Senju") then
                return nil,"Нужен доступный взрослый донор Сенджу, который ещё не отдавал материал."
            end
        end
    end
    local con=stat(function() return n.LuaHelper:GetPhysique() end)
    local level=stat(function() return n.LuaHelper:GetGLevel() end)
    local bonus=math.max(-10,math.min(15,math.floor(skill-6+(con-5)+level-7)))
    -- Shift only the line between full acceptance and rejection.
    return 50+bonus
end
function G:Operate(n,p,job)
    local chance,reason=self:Check(n,p,job)
    if not chance then return nil,reason end
    if job.chance~=chance then return nil,"Шансы изменились. Проверь прогноз заново." end
    local m,r=main(),p.rinne
    local tries=r.tries+1
    local roll=iris():Rand(n.ID*371+job.from*137+tries*79313)(100)
    local kind=roll<=chance and "full" or roll<=chance+30 and "partial" or roll<=95 and "reject" or "wound"
    local outcome=self.outcomes[kind]
    n:AddLing(-self.cost)
    m.salve=m.salve-1
    m.senjuGifts[tostring(job.from)]={used=true}
    r.tries,r.outcome,r.recovery=tries,kind,outcome.days*(DAY_SECOND or 600)
    r.practice=false
    if kind=="full" or kind=="partial" then
        r.graft,r.route,r.practice=true,"graft",true
    end
    rinne():Sync(n,p)
    iris():History(p.iris,"Пересадка Сенджу · "..outcome.text)
    return true,outcome.text
end
