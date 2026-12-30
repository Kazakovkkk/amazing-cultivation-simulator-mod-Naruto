-- One exclusive roll per hostile cultivator. Rates are tenths of a percent.
-- Saved state contains IDs and counters only. No player progression records.
local H=GameMain:NewMod("NR_Raid")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function art() return GameMain:GetMod("NR_Art") end
local function iris() return GameMain:GetMod("NR_Iris") end
H.order={"sharing","hyuga","mangekyo","eternal","rinne"}
H.types={
    sharing={name="Шаринган",rate=50,skill="Гендзюцу",cost=90,cd=24,range=18,fx="illusion",
        text="Замедление на 35% и ослабление заклинаний на 15% на 4 с."},
    hyuga={name="Бьякуган",rate=40,skill="Мягкий кулак",cost=120,cd=22,range=9,fx="sight",
        text="Потеря 5% текущей ци, максимум 300. Щит слабее на 15% на 5 с."},
    mangekyo={name="Мангекё",rate=15,skill="Аматэрасу",cost=220,cd=34,range=22,fx="fire",
        text="Три огненных удара за 3 с. Разрыв дистанции тушит огонь."},
    eternal={name="Вечный Мангекё",rate=5,skill="Сусаноо",cost=360,cd=55,range=26,fx="armor",
        text="Совершенная форма на 10 с. Щит +36%, поддержание 12 ци/с."},
    rinne={name="Риннеган",rate=1,skill="Шинра Тенсей",cost=420,cd=46,range=12,fx="push",
        text="Удар по трём ближайшим бойцам и отбрасывание до двух клеток."}
}
function H:Rates()
    local t={}
    for _,k in ipairs(self.order) do t[k]=self.types[k].rate end
    return t
end
function H:Total(t)
    local total=0
    for _,k in ipairs(self.order) do
        local v=t[k]
        if type(v)~="number" or v<0 or v>1000 or v%1~=0 then return end
        total=total+v
    end
    if total<=1000 then return total end
end
function H:Restore(saved)
    local s=saved or {}
    if not s.rates or not self:Total(s.rates) then s.rates=self:Rates() end
    s.seen=s.seen or {}
    s.enabled=s.enabled~=false
    self.warning=nil
    return s
end
function H:Pick(rates,roll)
    for _,k in ipairs(self.order) do
        if roll<=rates[k] then return k end
        roll=roll-rates[k]
    end
    return "none"
end
function H:Roll(id,seed)
    local rand=iris():Rand(((id%2147483647)*104729+seed)%2147483647)
    -- Mix neighbouring spawn IDs so a group of consecutive raiders
    -- has no fixed spacing between carriers.
    local a,b=rand(65521),rand(65519)
    return iris():Rand((a*b+seed)%2147483647)(1000)
end
local function adult(n)
    if n.RaceDefName~="Human" or n.IsPuppet or duel().Protected(n)
        or GameMain:GetMod("NR_Family"):Minor(n.ID) then return false end
    local ok,age=pcall(function() return n.LuaHelper:GetAge() end)
    return ok and (tonumber(age) or 0)>=18
end
function H:Eligible(n)
    return duel().Hostile(n) and n.ID and n.ID>0 and n.ViewPos and adult(n)
        and (tonumber(n.LuaHelper:GetGLevel()) or 0)>0
end
local function target(v)
    return v and v.IsAlive and v.Camp==g_emFightCamp.Player and v.IsDisciple
        and v.FightBody and v.FightBody.IsFighting and v.ViewPos and adult(v)
end
local function distance(n,v)
    local a,b=n.ViewPos,v.ViewPos
    return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2
end
local function find(id) return ThingMgr:FindThingByID(id) end
local function valid(n,v,radius)
    return target(v) and distance(n,v)<=radius*radius
end
local function nearby(n,list,radius)
    local result={}
    for _,v in ipairs(list) do
        if valid(n,v,radius) then result[#result+1]=v end
    end
    table.sort(result,function(a,b)
        local x,y=distance(n,a),distance(n,b)
        return x<y or (x==y and a.ID<b.ID)
    end)
    return result
end
local function notify(v,msg)
    pcall(function() v.LuaHelper:AddMsg(msg) end)
end
local function fx(v,kind)
    pcall(function() art():Flash(v,kind,1) end)
end
local function armor(n,on)
    iris():Feature(n,"NR_RaidArmor",on)
    return n.LuaHelper:CheckFeature("NR_RaidArmor")==on
end
local function stop(b,n)
    b.wind,b.mark,b.fire,b.shell=nil,nil,nil,nil
    if b.guarding then
        if n then
            local ok,removed=pcall(armor,n,false)
            if ok and removed then b.guarding=nil end
        end
        art():EndArmor(b.id)
    end
end
function H:StopAll(s)
    if not s then return end
    for _,b in pairs(s.seen) do
        if b.kind~="none" then
            local ok,n=pcall(find,b.id)
            stop(b,ok and n or nil)
        end
    end
end
function H:Death(n)
    local s=main().raid
    if not s then return end
    local key=tostring(n.ID)
    local b=s.seen[key]
    if b then stop(b,n) s.seen[key]=nil end
    for _,x in pairs(s.seen) do
        if x.mark==n.ID then stop(x,find(x.id)) end
    end
end
local function add(v,key)
    local res=v.LuaHelper:AddModifier(key)
    return res~=false and res~=nil
end
-- Do not loosen the player-side hostile filter in NR_Duel. Check faction
-- again before every pulse, including after a saved cast is resumed.
local function hit(n,v,scale,flame,name)
    if not duel().Hostile(n) or not target(v) then return false end
    local e=g_emElementKind or CS.XiaWorld.g_emElementKind
    local amount=math.min(duel():PathPower(n)*scale,(v.MaxLing or v.LingV)*(flame and .025 or .08))
    if amount<=0 then return false end
    return v:ReduceLingDamage(amount,flame and e.Huo or e.Jin,true,XT(name))~=false
end
local function cast(n,b,v,d,players)
    if b.kind=="sharing" then
        if not add(v,"NR_RaidIllusion") then return end
    elseif b.kind=="hyuga" then
        if not add(v,"NR_RaidPalm") then return end
        local loss=math.min(300,math.floor(math.max(0,v.LingV)*.05))
        if loss>0 then v:AddLing(-loss) end
    elseif b.kind=="mangekyo" then
        if not hit(n,v,.28,true,d.skill) then return end
        if valid(n,v,d.range) then b.fire,b.mark=2,v.ID end
    elseif b.kind=="eternal" then
        b.guarding=true
        if not armor(n,true) then return end
        b.shell=10
    else
        local count=0
        for _,ally in ipairs(nearby(n,players,d.range)) do
            if count>=3 then break end
            if hit(n,ally,.86,false,d.skill) then
                count=count+1
                if target(ally) then GameMain:GetMod("NR_Gravity"):RepelDisciple(ally,n) end
            end
        end
        if count==0 then return end
    end
    n:AddLing(-d.cost)
    b.cd=d.cd
    fx((b.kind=="rinne" or b.kind=="eternal") and n or v,d.fx)
end
local function fight(n,b,players,dt)
    local d=H.types[b.kind]
    if b.shell then
        local seconds=math.min(b.shell,dt)
        local paid=math.min(seconds,math.floor(math.max(n.LingV,0)/12))
        if paid>0 then n:AddLing(-paid*12) end
        b.shell=b.shell-paid
        if b.shell<=0 or paid<seconds then return stop(b,n) end
        if not armor(n,true) then stop(b,n) end
        return
    elseif b.fire then
        local v=find(b.mark)
        for i=1,math.min(dt,b.fire) do
            if not valid(n,v,d.range) or not hit(n,v,.28,true,d.skill) then return stop(b,n) end
            -- Damage may synchronously dispatch NpcDeath and cancel the effect.
            if not b.fire or not valid(n,v,d.range) then return stop(b,n) end
            fx(v,d.fx)
            b.fire=b.fire-1
        end
        if b.fire==0 then b.fire,b.mark=nil,nil end
        return
    elseif b.wind then
        local v=find(b.mark)
        if not valid(n,v,d.range) or n.LingV<d.cost then return stop(b,n) end
        b.wind=b.wind-dt
        if b.wind<=0 then
            b.wind,b.mark=nil,nil
            cast(n,b,v,d,players)
        end
        return
    end
    if b.cd>0 or n.LingV<d.cost then return end
    local v=nearby(n,players,d.range)[1]
    if not v then return end
    b.wind,b.mark=2,v.ID
    notify(v,iris():Name(n).." · "..d.name.." · "..d.skill.." через 2 с")
    fx(n,b.kind=="rinne" and "rinne" or b.kind=="hyuga" and "sight" or "awake")
end
local function enroll(n,s)
    if not H:Eligible(n) then return end
    if not s.seed then
        local day=world and tonumber(world.DayCount) or 0
        local sec=world and tonumber(world.DaySecond) or 0
        s.seed=(math.floor(day*86400+sec*100)+67421)%2147483647
    end
    local b={id=n.ID,kind=H:Pick(s.rates,H:Roll(n.ID,s.seed)),cd=0}
    s.seen[tostring(n.ID)]=b
end
function H:Warn(msg)
    if self.warning then return end
    self.warning=true
    print("[NarutoUniverse] raid: "..tostring(msg))
end
function H:Step(s,dt)
    local list=ThingMgr.NpcList
    if not list then return end
    local players,here={},{}
    if s.enabled then
        for i=0,list.Count-1 do
            local n=list[i]
            if n and n.IsAlive and n.ID then
                local key=tostring(n.ID)
                here[key]=n
                if n.Camp==g_emFightCamp.Enemy and not s.seen[key] then
                    local ok,err=pcall(enroll,n,s)
                    if not ok then self:Warn(err) end
                elseif n.Camp==g_emFightCamp.Player and n.IsDisciple and n.FightBody and n.FightBody.IsFighting then
                    players[#players+1]=n
                end
            end
        end
    end
    for key,b in pairs(s.seen) do
        b.cd=math.max(0,b.cd-dt)
        local n=here[key]
        if not s.enabled then
            if b.guarding then stop(b,find(b.id)) end
        elseif not n then
            if b.kind~="none" then stop(b,find(b.id)) end
            b.away=(b.away or 0)+dt
            if b.away>=120 and (not b.guarding or not find(b.id)) then s.seen[key]=nil end
        elseif b.kind~="none" then
            b.away=nil
            local ok,err=pcall(function()
                if not H:Eligible(n) then return stop(b,n) end
                fight(n,b,players,dt)
            end)
            if not ok then stop(b,n) self:Warn(err) end
        else b.away=nil end
    end
end
