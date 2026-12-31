-- The Pact grants one combat-only imprint. No donor personality, lineage
-- changes or transplantable item. The sect owns the reservation, the NPC
-- record owns learned techniques and fractional upkeep.
local K=GameMain:NewMod("NR_Karma")
local function get(k) return GameMain:GetMod(k) end
local function main() return get("NarutoUniverse") end
local function say(n,msg) if n and n.IsAlive then get("NR_Iris"):Say(n,msg) end end
local function fighter(n)
    return n and n.RaceDefName=="Human" and n.ViewPos and n.FightBody and not n.IsPuppet
        and not n.IsZombie and get("NR_Elements"):Eligible(n)
end
local function eye(n,p,side)
    if side~="left" and side~="right" then return false end
    local ok,healthy=pcall(function()
        local key=side=="left" and "LeftEye" or "RightEye"
        local body=n.PropertyMgr.BodyData
        local part=body:GetPart(key)
        return part and part.Integrity>0 and not body:PartIsBroken(key)
            and not (body.RemovedParts and body.RemovedParts:Contains(part))
    end)
    if not ok or not healthy then return false end
    local a=p and p.iris
    local r=p and p.rinne
    if a and a.ring==side then return false end
    -- A later native awakening keeps the imprint. Donor eyes cannot host it.
    if a and a[side] and (not p.karma or a[side].owner~=n.ID or not get("NR_Iris"):Sees(a[side])) then return false end
    if r and (r.donated==side or ((r.stage or 0)>0 and not r.implant and not p.karma)) then return false end
    return not n.LuaHelper:CheckFeature("NR_Vision_6")
end
function K:Available()
    local s=main().moon
    return s.phase=="pact" and s.pact and not s.vessel
end
function K:Candidate(n,side)
    if not self:Available() or not fighter(n) or n.FightBody.IsFighting then return false end
    local p=main().people[n.ID]
    local t=p and p.clan and p.clan.shrine
    if p and (p.karma or p.active or p.trial) or t and (t.awake or t.job) then return false end
    if main().clinic then return false end
    if side then return eye(n,p,side) end
    return eye(n,p,"left") or eye(n,p,"right")
end
function K:Bind(n,side)
    if not self:Candidate(n,side) then return "Условия изменились. Печать не наложена." end
    local m=main()
    local p=m:Recipient(n)
    p.karma={side=side,xp=0,active=false,drain=0,lock=0,smallCD=0,rodCD=0}
    m.moon.vessel,m.focus=n.ID,n.ID
    m.moon.history=(m.moon.history or "").."\nПустой сосуд · "..get("NR_Iris"):Name(n)..
        " · №"..n.ID.." · "..(side=="left" and "левый" or "правый").." Кокуган."
    say(n,"Боевая Карма принята. Выбери Кокуган на панели глаз.")
end
function K:Spokes(k) return math.min(8,2+2*math.floor(k.xp/25)) end
function K:Reason(n,p,action)
    local k=p and p.karma
    if not k or not n or main().moon.vessel~=n.ID or main().people[n.ID]~=p then return "Нужна боевая Карма." end
    if action=="KarmaEye" and k.active then return end
    if k.lock>0 then return "Истощение · "..math.ceil(k.lock).." с." end
    if p.active then return "Сначала отключи другой режим глаз." end
    if not fighter(n) or not eye(n,p,k.side) then return "Нужен целый свободный глаз на родной карте." end
    if action=="KarmaEye" then
        if n.LingV<12 then return "Нужно 12 ци на первую секунду." end
        return
    end
    if action=="KarmaRods" and k.xp<25 then return "Нужно 25% мастерства Кокугана." end
    if not k.active then return "Включи Кокуган." end
    if not n.FightBody.IsFighting then return "Техника доступна в бою." end
    local rods=action=="KarmaRods"
    local cd=rods and k.rodCD or k.smallCD
    if cd>0 then return "Откат · "..math.ceil(cd).." с." end
    if n.LingV<(rods and 220 or 160) then return "Недостаточно ци." end
end
local function exhausted(n,k)
    k.active,k.lock,k.drain=false,12,0
    say(n,"Кокуган закрыт. Истощение на 12 с.")
end
function K:Frame(m,dt)
    local id=m.moon.vessel
    local p=id and m.people[id]
    local k=p and p.karma
    if not k then return end
    for _,field in ipairs({"smallCD","rodCD","lock"}) do
        if k[field]>0 then
            k[field]=k[field]-dt
            if k[field]<1e-7 then k[field]=0 end
        end
    end
    if not k.active then return end
    local n=ThingMgr:FindThingByID(id)
    if p.active or not fighter(n) or not eye(n,p,k.side) then
        k.active=false
        return say(n,"Кокуган прерван. Проверь носителя и выбранный глаз.")
    end
    local total=k.drain+dt
    local seconds=math.floor(total+1e-7)
    if seconds==0 then k.drain=total return end
    local paid=math.min(seconds,math.floor(n.LingV/12))
    if paid>0 then m:Spend(n,paid*12) end
    if paid<seconds or n.LingV<=0 then
        local stop=paid+(n.LingV>0 and 1 or 0)
        exhausted(n,k)
        k.lock=math.max(0,12-math.max(0,total-stop))
    else k.drain=math.max(0,total-seconds) end
end
local function flash(n,kind,a,b,spokes)
    pcall(function() get("NR_Art"):Flash(n,kind,spokes or 1,a,b) end)
end
local function buff(n,key)
    local ok,applied=pcall(function()
        local h=n.LuaHelper
        if h:GetModifierStack(key)>0 then return false end
        return h:AddModifier(key) and h:GetModifierStack(key)>0
    end)
    return ok and applied
end
local function firstEnemy(n)
    local all=ThingMgr.NpcList
    if not all then return end
    local a,best,dist=n.ViewPos,nil,16^2
    for i=0,all.Count-1 do
        local v=all[i]
        if get("NR_Duel").Hostile(v) and v.ViewPos then
            local d=(a.x-v.ViewPos.x)^2+(a.z-v.ViewPos.z)^2
            if d<dist or d==dist and (not best or v.ID<best.ID) then best,dist=v,d end
        end
    end
    return best
end
local function point(v)
    local a=v.ViewPos
    return {x=a.x,y=a.y,z=a.z}
end
function K:Use(n,p,action)
    local why=self:Reason(n,p,action)
    if why then return say(n,why) end
    local k=p.karma
    if action=="KarmaEye" then
        k.active=not k.active
        if k.active then flash(n,"karmaOpen",nil,nil,self:Spokes(k)) end
        return say(n,k.active and "Кокуган открыт · 12 ци/с." or "Кокуган закрыт.")
    end
    if action=="KarmaSmall" then
        if not buff(n,"NR_KarmaSmall") then return say(n,"Нет подтверждения эффекта. Ци сохранена.") end
        k.smallCD=18
        main():Spend(n,160)
        flash(n,"karmaSmall")
    elseif action=="KarmaRods" then
        local v=firstEnemy(n)
        if not v then return say(n,"В пределах 16 клеток нет сражающихся врагов.") end
        local a,b,D=point(n),point(v),get("NR_Duel")
        local slow=not D.Protected(v)
        -- One atomic volley, so a partially resisted attack can never bill three times.
        if not D:PathHit(v,1.35*D:PathPower(n),"Чёрные стержни") then
            return say(n,"Залп не достиг цели. Ци сохранена.")
        end
        k.rodCD=16
        main():Spend(n,220)
        if slow and D.Hostile(v) then buff(v,"NR_KarmaPin") end
        flash(n,"karmaRods",a,b)
    else return end
    k.xp=math.min(100,k.xp+5)
    say(n,"Кокуган · "..k.xp.."% · "..self:Spokes(k).." спиц"..(k.xp==25 and " · открыты стержни" or ""))
    if n.LingV<=0 then exhausted(n,k) end
    return true
end
