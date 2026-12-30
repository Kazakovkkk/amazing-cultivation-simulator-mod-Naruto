-- Persistent state for the eyes. No scene objects or timers from the UI are serialized.
local E = GameMain:NewMod("NR_Iris")
local function duel() return GameMain:GetMod("NR_Duel") end
local function art() return GameMain:GetMod("NR_Art") end

E.skills = {
    {name="Зеркало души",      rank="редкая",     price=100, cd=30, wear=0.5, self=true, text="Ответить на следующий удар"},
    {name="Цукуёми",           rank="эпическая",  price=170, cd=45, wear=1.5, text="Запретить техники на 8 с"},
    {name="Аматэрасу",         rank="эпическая",  price=160, cd=32, wear=1.0, text="Поджечь ци на 6 с"},
    {name="Кагуцути",          rank="редкая",     price=110, cd=26, wear=0.6, text="Усилить огонь или нанести удар"},
    {name="Пустота",           rank="легендарная",price=180, cd=50, wear=1.5, self=true, text="Усилить щит и скорость на 8 с"},
    {name="Разлом",            rank="эпическая",  price=145, cd=35, wear=1.0, text="Удар и ослабление щита"},
    {name="Поглощение ци",     rank="редкая",     price=60,  cd=35, wear=0.6, text="Отнять часть ци противника"},
    {name="Печать забвения",   rank="мифическая", price=260, cd=90, wear=2.5, text="Сковать приёмы и артефакты"}
}
E.unions = {"Чертог иллюзий","Доспехи чёрного пламени","Пространственная тюрьма","Обмен жизненной силы"}
E.forms = {"Рёбра","Скелет","Воин","Латы","Совершенная форма"}
E.colors = {"Индиго","Киноварь","Бирюза","Янтарь","Лазурь","Аметист"}
E.weapons = {"Клинок","Копьё","Лук","Щит"}
function E:Pair(a)
    local l,r = a.left,a.right
    if not l or not r or l.gone or r.gone or l.skill==r.skill then return nil end
    local i=math.ceil(l.skill/2)
    if i==math.ceil(r.skill/2) then return i end
end
function E:Feature(n,key,enable)
    local has=n.LuaHelper:CheckFeature(key)
    if enable and not has then n.PropertyMgr:AddFeature(key)
    elseif has and not enable then n.PropertyMgr:RemoveFeature(key) end
end
function E:Name(n)
    local ok,name=pcall(function() return n:GetName() end)
    if ok and name and name~="" then return tostring(name) end
    return "№"..n.ID
end
function E:Say(n,msg)
    print("[NarutoUniverse] "..msg)
    n.LuaHelper:AddMsg(msg)
end
function E:History(a,msg)
    a.history=(a.history and a.history.."\n" or "")..msg
end
-- Stable, local PRNG. Does not advance the game's global random stream.
function E:Rand(seed)
    return function(limit)
        seed=(seed*48271+17)%2147483647
        return math.floor(seed*limit/2147483647)+1
    end
end
local function stat(func,default)
    local ok,v=pcall(func)
    return ok and tonumber(v) or default
end
local function generate(n,path)
    local h=n.LuaHelper
    local int=stat(function() return h:GetIntelligence() end,5)
    local per=stat(function() return h:GetPerception() end,5)
    local con=stat(function() return h:GetPhysique() end,5)
    local cha=stat(function() return h:GetCharisma() end,5)
    local element=stat(function() return h:GetGElementKind() end,0)
    local fight=stat(function() return h:GetSkillLevel(CS.XiaWorld.g_emNpcSkillType.FightSkill) end,0)
    local fire=element==4 and 18 or 0
    local sensitive=h:CheckFeature("Sensitive") and 12 or 0
    local optimistic=h:CheckFeature("Optimistic") and 12 or 0
    local weights={
        18+per+optimistic, 8+int+per+sensitive+(path=="loss" and 10 or 0),
        10+fire+fight/2+(path=="loss" and 8 or 0), 16+fire+con,
        4+per/2+(element==3 and 6 or 0), 10+fight/2+int+(element==1 and 8 or 0),
        20+con+(element==2 and 9 or 0), 2+cha/3+(path=="peace" and 3 or 0)
    }
    GameMain:GetMod("NR_Family"):Traits(n.ID,weights)
    local rand=E:Rand(7919*n.ID+137)
    local function pick()
        local total=0
        for _,w in ipairs(weights) do total=total+w end
        local roll=rand(100000)*total/100000
        for i,w in ipairs(weights) do
            roll=roll-w
            if roll<=0 and w>0 then return i end
        end
        return #weights
    end
    local l=pick()
    weights[l]=0
    local partner=l%2==1 and l+1 or l-1
    weights[partner]=weights[partner]*2.5
    local r=pick()
    local function eye(skill)
        return {owner=n.ID, name=E:Name(n), skill=skill, sight=100, cd=0,
            pattern=(rand(24)+skill*3-1)%24+1}
    end
    return {left=eye(l),right=eye(r),color=rand(6),weapon=rand(4),xp=0,armorCD=0,
        history=(path=="loss" and "Пробуждение через утрату" or "Пробуждение через просветление")}
end
function E:Ensure(n,p)
    if not p.iris and p.path then
        p.iris=generate(n,p.path)
    end
    return p.iris
end
function E:Awaken(n,p)
    local a=self:Ensure(n,p)
    self:Say(n,"Левый глаз — "..self.skills[a.left.skill].name..". Правый — "..self.skills[a.right.skill].name..". Shift + Y открывает карточку.")
    art():Flash(n,"awake",a.color)
end
function E:Sees(eye) return eye and not eye.gone and eye.sight>0 end
function E:Usable(a)
    return a and (a.ring~=nil or self:Sees(a.left) or self:Sees(a.right)) or false
end
function E:Form(a)
    if a.eternal and a.xp>=160 then return 5 end
    if a.xp>=90 then return 4 end
    if a.xp>=45 then return 3 end
    if a.xp>=15 then return 2 end
    return 1
end
local function remaining(eye)
    if not eye then return 100 end -- An unmodified natural eye.
    return eye.gone and 0 or eye.sight
end
function E:Refresh(n,p)
    local a=p.iris
    if not a then return end
    local l,r=remaining(a.left),remaining(a.right)
    local v=math.max(l,r)
    local stage=v<=0 and 6 or v<=10 and 5 or v<=25 and 4 or v<=50 and 3
        or v<=75 and 2 or math.min(l,r)<v and math.min(l,r)<=50 and 1 or 0
    for i=1,6 do self:Feature(n,"NR_Vision_"..i,stage==i) end
    local covered=a.ring and not GameMain:GetMod("NR_Rinne"):Active(p)
    self:Feature(n,"NR_Bandage",covered or (a.outsider and not p.active))
    self:Feature(n,"NR_Eternal",a.eternal)
    self:Feature(n,"NR_Transplant",a.borrowed)
    self:Feature(n,"NR_EyePain",(a.pain or 0)>0)
    local blindPartner=covered and p.rinne.other and not self:Sees(a[p.rinne.other])
    if not self:Usable(a) or not p.active or blindPartner then
        p.active=false
        p.duel=nil
        self:Feature(n,"NR_Gaze_4",false)
        self:Feature(n,"NR_Gaze_5",false)
        self:Feature(n,"NR_Gaze_Graft",false)
        if a.outsider then self:Feature(n,"NR_Bandage",true) end
    end
    if not p.active or not self:Sees(a.left) or not self:Sees(a.right) then
        a.armor=0
    end
    if not p.active then a.mirror=0 end
    for i=1,5 do self:Feature(n,"NR_Susanoo_"..i,(a.armor or 0)>0 and a.form==i) end
    if (a.armor or 0)<=0 then art():EndArmor(n.ID) end
    if p.rinne then GameMain:GetMod("NR_Rinne"):Sync(n,p) end
end
function E:Wear(n,p,key,amount)
    local a=p.iris
    local eye=a[key]
    if a.eternal or not self:Sees(eye) then return end
    local before=eye.sight
    eye.sight=math.max(0,before-amount*(1-p.mastery*0.003))
    for _,limit in ipairs({75,50,25,10,0}) do
        if before>limit and eye.sight<=limit then
            self:Say(n,(key=="left" and "Левый" or "Правый").." глаз · "..(limit==0 and "зрение утрачено" or "зрение упало до "..limit.."% или ниже"))
        end
    end
    if eye.sight<=25 then a.pain=30 end
end
function E:Activation(n,p)
    local a=p.iris
    if not self:Usable(a) then return end
    self:Wear(n,p,"left",0.1)
    self:Wear(n,p,"right",0.1)
    self:Refresh(n,p)
    if p.active then art():Flash(n,GameMain:GetMod("NR_Rinne"):Active(p) and "rinne" or "awake",a.color) end
end
function E:Expense(p)
    local a=p.iris
    if not a then return 5 end
    if a.eternal then return 3 end
    local fatigue=math.min(remaining(a.left),remaining(a.right))<=75 and 1.1 or 1
    return 5*(a.outsider and 2.5 or 1)*fatigue
end
function E:Status(n,p)
    local a=self:Ensure(n,p)
    if not a then return "" end
    local function label(eye)
        if not eye then return "обычный" end
        if eye.gone then return "передан" end
        return string.format("%s · %.1f%% · %d с",E.skills[eye.skill].name,eye.sight,math.ceil(eye.cd))
    end
    if a.ring then
        local r=p.rinne
        return (a.ring=="left" and "Л" or "П").." · Риннеган от "..r.origin.." · ци ×3, нагрузка ×2\n"..
            (a.ring=="left" and "П" or "Л").." · "..r.partner.." · Shift + B"
    end
    return "Л · "..label(a.left).."\nП · "..label(a.right).."\nКарточка и история · Shift + Y"
end
function E:Update(n,p,dt)
    local a=p.iris
    if not a then return end
    -- Sealed eyes can still be mastered slowly, so blindness never blocks the peaceful path.
    if p.quiet and p.path then
        if a.ring or a.eternal or a.left.gone or a.right.gone or p.mastery>=100 then
            p.quiet=false
        elseif not p.active and not n.FightBody.IsFighting then
            p.mastery=math.min(100,p.mastery+100*dt/(60*(DAY_SECOND or 600)))
            if p.mastery>=99.999999 then
                p.mastery,p.quiet=100,false
                self:Say(n,"Созерцание завершено. Shift + H открывает наследство предка.")
            end
        end
    end
    local dirty=false
    for _,key in ipairs({"left","right","legacy"}) do
        local eye=a[key]
        if eye then eye.cd=math.max(0,eye.cd-dt) end
    end
    for _,key in ipairs({"pain","mirror","armorCD","attempt"}) do
        if (a[key] or 0)>0 then
            a[key]=math.max(0,a[key]-dt)
            if a[key]==0 then dirty=true end
        end
    end
    if (a.armor or 0)>0 then
        duel():ArmorTick(n,p,dt)
        if a.armor<=0 then dirty=true end
    end
    if dirty then self:Refresh(n,p) end
end
function E:Shortcut(id,n,p)
    local a=self:Ensure(n,p)
    if not a then return self:Say(n,"Для этого нужен Мангекё.") end
    if id=="NR_Card" then return art():Card(n,p) end
    if not p.active then return self:Say(n,"Сначала открой глаза через Shift + O.") end
    if id=="NR_Armor" then return duel():Armor(n,p) end
    local key=({NR_Left="left",NR_Right="right",NR_Both="both",NR_Legacy="legacy"})[id]
    if a.ring and key=="both" then return GameMain:GetMod("NR_Ring"):Combo(n,p) end
    if a.ring and key==a.ring then return GameMain:GetMod("NR_PathBook"):Key("NR_PathMenu") end
    if key then duel():Cast(n,p,key) end
end
