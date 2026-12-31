local D=GameMain:NewMod("NR_Duel")
local function eyes() return GameMain:GetMod("NR_Iris") end
local function main() return GameMain:GetMod("NarutoUniverse") end
local function art() return GameMain:GetMod("NR_Art") end
local function say(n,msg) eyes():Say(n,msg) end

local function hostile(v)
    return v and v.Camp==g_emFightCamp.Enemy and v.IsAlive and v.FightBody and v.FightBody.IsFighting
end
local function distance(n,v)
    local a,b=n.ViewPos,v.ViewPos
    if not a or not b then return math.huge end
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end
local function protected(v)
    if not v.Race or not g_emNpcRaceType then return true end
    return v.Race.RaceType~=g_emNpcRaceType.Wisdom or v.IsEliteEnemy==true
end
local function targets(n,p,radius)
    local list={}
    local current=p.duel and p.duel.id
    if current then
        local v=ThingMgr:FindThingByID(current)
        if hostile(v) and distance(n,v)<=radius then list[1]=v end
    end
    local npcs=ThingMgr.NpcList
    if npcs then
        for i=0,npcs.Count-1 do
            local v=npcs[i]
            if hostile(v) and v.ID~=current and distance(n,v)<=radius then list[#list+1]=v end
        end
    end
    table.sort(list,function(a,b)
        if a.ID==b.ID then return false end
        if a.ID==current then return true end
        if b.ID==current then return false end
        return distance(n,a)<distance(n,b)
    end)
    return list
end
local function power(n,a)
    local level=math.min(12,n.LuaHelper:GetGLevel())
    local budget=math.min(2500,math.sqrt(math.max(0,n.MaxLing or n.LingV))*2.5)
    return (35+budget+level*13)*(a.eternal and 1.2 or a.outsider and 0.75 or 1)
end
local function strike(v,amount,fire,wood,source)
    if not hostile(v) then return false end
    local element=g_emElementKind or CS.XiaWorld.g_emElementKind
    local kind=fire and element.Huo or wood and element.Mu or element.Jin
    local result=v:ReduceLingDamage(amount,kind,true,XT(source or (wood and "Живые корни" or "Додзюцу")))
    return true,result
end
-- The Paths share the same target priority, immunities and damage cap.
D.Targets,D.Hostile,D.Protected=targets,hostile,protected
function D:PathPower(n) return power(n,{}) end
function D:PathHit(v,amount,name)
    local ok,landed,result=pcall(strike,v,amount,false,false,name)
    if not ok and not self.pathWarned then
        self.pathWarned=true
        print("[NarutoUniverse] path hit "..tostring(landed))
    end
    return ok and landed and result~=false
end
local function buff(n,key)
    local result=n.LuaHelper:AddModifier(key)
    return result~=nil and result~=false
end
local function burn(v,n,damage,source)
    local burns,id=main().burns,tostring(v.ID)
    if source and burns[id] and burns[id].power>damage then return end
    burns[id]={victim=v.ID,from=n.ID,left=6,power=damage,source=source}
end
function D:StepBurns(dt)
    local burns=main().burns
    for id,b in pairs(burns) do
        local v=ThingMgr:FindThingByID(b.victim)
        if hostile(v) then
            local ok=pcall(strike,v,b.power*math.min(b.left,dt),true,false,b.source)
            if ok then art():Flash(v,"fire",2) else b.left=0 end
        else
            b.left=0
        end
        b.left=b.left-dt
        if b.left<=0 then burns[id]=nil end
    end
end

-- Counter damage is deferred. Never recurse into the engine's on-hit callback.
function D:Hit(n,p,enemy)
    local a=p.iris
    if not a or not p.active then return end
    if (a.mirror or 0)>0 then
        a.mirror=0
        p.counter=enemy.ID
        p.counterScale=a.mirrorScale
    end
    if (a.armor or 0)>0 and a.form>=2 and not p.revenge then
        p.revenge=enemy.ID
    end
end
function D:Counter(n,p)
    local id=p.counter
    local scale=p.counterScale or 1
    p.counter,p.counterScale=nil,nil
    local v=id and ThingMgr:FindThingByID(id)
    if hostile(v) and p.active and distance(n,v)<=36 then
        strike(v,power(n,p.iris)*1.6*scale,false)
        art():Flash(v,"mirror",p.iris.color)
    end
end
local function activate(n,p,id,v,scale)
    local a=p.iris
    local hit=power(n,a)*scale
    if id==1 then
        a.mirror,a.mirrorScale=12,scale
        return true
    elseif id==2 then
        return buff(v,"NR_Illusion")
    elseif id==3 then
        burn(v,n,hit*0.32)
        return true
    elseif id==4 then
        local b=main().burns[tostring(v.ID)]
        return strike(v,hit*(b and not b.source and b.from==n.ID and 2.2 or 1.1),true)
    elseif id==5 then
        return buff(n,"NR_Void")
    elseif id==6 then
        if not protected(v) then buff(v,"NR_Breach") end
        return strike(v,hit*1.35,false)
    elseif id==7 then
        local drain=math.min(math.max(0,v.LingV or 0)*0.08,hit)
        if drain<=0 then return false end
        v:AddLing(-drain)
        n:AddLing(drain*0.7)
        return true
    elseif id==8 then
        return buff(v,"NR_Silence")
    end
end
local function combo(n,p,pair,v)
    local a=p.iris
    local hit=power(n,a)
    if pair==1 then
        if not buff(v,"NR_Palace") then return false end
        a.mirror,a.mirrorScale=14,1
    elseif pair==2 then
        if not buff(n,"NR_FlameArmor") then return false end
        burn(v,n,hit*0.50)
    elseif pair==3 then
        if not buff(v,"NR_Prison") then return false end
        strike(v,hit*1.8,false)
    elseif pair==4 then
        if not buff(v,"NR_Silence") then return false end
        local value=math.min(math.max(v.LingV or 0,0)*0.12,hit*1.6)
        v:AddLing(-value)
        n:AddLing(value*0.8)
    else
        return strike(v,hit*2.15,false)
    end
    return true
end
local fx={"mirror","illusion","fire","blades","void","rift","drain","seal"}
function D:Cast(n,p,key)
    local E=eyes()
    local a=p.iris
    local both=key=="both"
    local legacy=key=="legacy"
    local slots=both and {"left","right"} or {key}
    if legacy and not a.eternal then return say(n,"Наследие доступно после вечного пробуждения.") end
    local price=0
    for _,side in ipairs(slots) do
        local eye=a[side]
        if not E:Sees(eye) then return say(n,"Этот глаз недоступен.") end
        if eye.cd>0 then return say(n,"Восстановление · "..math.ceil(eye.cd).." с.") end
        price=price+E.skills[eye.skill].price
    end
    local eye=a[slots[1]]
    local id=eye.skill
    local pair=both and E:Pair(a)
    local skill=E.skills[id]
    local name=both and (E.unions[pair] or "Двойная печать") or skill.name
    local control=(both and (pair==1 or pair==3 or pair==4)) or (not both and (id==2 or id==8))
    if a.outsider then price=math.ceil(price*2.5) end
    if n.LingV<price then return say(n,"Нужно ци · "..price) end
    local v=n
    if both or not skill.self then
        if not n.FightBody.IsFighting then return say(n,"Дождись начала боя.") end
        v=targets(n,p,32)[1]
        if not v then return say(n,"В радиусе 32 нет сражающихся противников.") end
        if control and protected(v) then return say(n,"Этот противник защищён от контроля.") end
    end
    local success
    if both then success=combo(n,p,pair,v)
    else success=activate(n,p,id,v,legacy and 0.7 or 1) end
    if not success then return say(n,"Приём не подействовал. Ци не списана.") end
    main():Spend(n,price)
    for _,side in ipairs(slots) do
        local e=a[side]
        local def=E.skills[e.skill]
        e.cd=math.max(both and 55 or 0,def.cd)*(legacy and 1.5 or 1)
        E:Wear(n,p,side,def.wear*(both and 1.2 or 1))
    end
    E:Refresh(n,p)
    art():Flash(v,both and (pair==2 and "fire" or "rift") or fx[id],a.color)
    GameMain:GetMod("NR_Rinne"):Strain(n,p,both and 18 or 8,both and 18 or 8)
    say(n,name.." · "..E:Name(v).." · −"..price.." ци")
end

local duration={12,15,18,22,25}
local price={80,130,200,300,450}
local upkeep={3,5,8,12,16}
local wear={0.5,0.8,1.3,2,3}
function D:ArmorPrice(a)
    local k=eyes():Form(a)
    return price[k],upkeep[k]
end
function D:Armor(n,p)
    local E,a=eyes(),p.iris
    if (a.armor or 0)>0 then
        a.armor=0
        E:Refresh(n,p)
        return say(n,"Сусаноо развеян.")
    end
    if not E:Sees(a.left) or not E:Sees(a.right) or a.outsider then
        return say(n,"Нужны два зрячих глаза и кровь Учиха.")
    end
    if a.armorCD>0 then return say(n,"Сусаноо восстанавливается ещё "..math.ceil(a.armorCD).." с.") end
    local k=E:Form(a)
    if n.LingV<price[k]+upkeep[k] then return say(n,"Недостаточно ци для Сусаноо.") end
    main():Spend(n,price[k])
    a.form,a.armor,a.armorCD,a.pulse=k,duration[k],duration[k]+45,0
    p.revenge=nil
    E:Wear(n,p,"left",wear[k])
    E:Wear(n,p,"right",wear[k])
    E:Refresh(n,p)
    if a.armor>0 then
        art():Flash(n,"armor",a.color)
        say(n,"Сусаноо · "..E.forms[k].." · "..duration[k].." с")
        GameMain:GetMod("NR_Rinne"):Strain(n,p,12,12)
    else say(n,"Зрение иссякло при призыве.") end
end
function D:ArmorTick(n,p,dt)
    local a=p.iris
    local k=a.form
    local t=math.min(dt,a.armor)
    if not p.active or n.LingV<t*upkeep[k] then a.armor=0 return end
    main():Spend(n,t*upkeep[k])
    a.armor=a.armor-t
    if not n.FightBody.IsFighting then return end
    a.xp=math.min(160,a.xp+t)
    a.pulse=math.max(0,(a.pulse or 0)-t)
    if k==1 or a.pulse>0 then return end
    local hit=power(n,a)
    if k==2 then
        local v=p.revenge and ThingMgr:FindThingByID(p.revenge)
        p.revenge=nil
        if hostile(v) and distance(n,v)<=32 then
            strike(v,hit*0.55,false)
            art():Flash(v,"mirror",a.color)
            a.pulse=3
        end
    else
        local range=({14,20,30,12})[a.weapon]
        local enemies=targets(n,p,range)
        local amount=math.min(#enemies,k==5 and 5 or 3)
        if amount<1 then return end
        for i=1,amount do
            local v=enemies[i]
            local scale=({1.15,1,0.85,0.75})[a.weapon]
            strike(v,hit*scale*(k-1)*0.25,false)
            art():Flash(v,"rift",a.color)
        end
        if a.weapon==4 then buff(n,"NR_Buckler") end
        a.pulse=4
    end
end

-- Clan techniques share the same target rules and damage budget as eye skills.
-- They do not inherit an Eternal or foreign eye's personal damage multiplier.
local function nearbyAllies(n)
    local list={n}
    local seen={[n.ID]=true}
    local npcs=ThingMgr.NpcList
    if npcs then
        for i=0,npcs.Count-1 do
            local v=npcs[i]
            if v and not seen[v.ID] and v.IsAlive and v.Camp==g_emFightCamp.Player
                and v.IsDisciple and distance(n,v)<=16 then
                list[#list+1]=v
                seen[v.ID]=true
            end
        end
    end
    table.sort(list,function(a,b)
        if a.ID==b.ID then return false end
        if a.ID==n.ID then return true end
        if b.ID==n.ID then return false end
        return distance(n,a)<distance(n,b)
    end)
    return list
end
local function clanEffect(n,v,id,hit)
    if id=="sight" then return buff(n,"NR_Byakugan") end
    if id=="ward" then return buff(n,"NR_Sanctuary") end
    if id=="grove" then return buff(v,"NR_Grove") end
    if id=="palm" then
        if not buff(v,"NR_Palm") then return false end
        strike(v,hit*1.1,false)
        return true
    end
    if id=="chains" then return buff(v,"NR_Chains") end
    if id=="roots" then
        if not protected(v) then buff(v,"NR_Roots") end
        return strike(v,hit*0.8,false,true)
    end
    if id=="UchihaHyuga" then
        if not protected(v) then buff(v,"NR_Meridian") end
        return strike(v,hit*1.65,false)
    end
    if id=="UchihaUzumaki" then
        if not buff(v,"NR_EmberSeal") then return false end
        burn(v,n,hit*0.38)
        return true
    end
    if id=="UchihaSenju" then
        burn(v,n,hit*0.23)
        return true
    end
    if id=="HyugaUzumaki" then return buff(v,"NR_EightGates") end
    if id=="HyugaSenju" then return buff(v,"NR_Foresight") end
    if id=="UzumakiSenju" then return buff(v,"NR_ChainForest") end
end
function D:ClanCast(n,p,id,def)
    local list
    if def.range then
        if not n.FightBody.IsFighting then return nil,"Дождись начала боя." end
        list=targets(n,p,def.range)
        if not list[1] then return nil,"Нет сражающихся врагов в радиусе "..def.range.."." end
    elseif def.allies then list=nearbyAllies(n)
    else list={n} end
    local count,eligible=0,0
    local max=(def.area or def.allies) and 3 or 1
    local hit=power(n,{})
    for _,v in ipairs(list) do
        if not (def.control and protected(v)) then
            eligible=eligible+1
            if clanEffect(n,v,id,hit) then
                count=count+1
                art():Flash(v,def.fx,3)
            end
            if eligible>=max then break end
        end
    end
    if eligible==0 then return nil,"Противники защищены от контроля." end
    if count==0 then return nil,"Приём не подействовал. Ци не списана." end
    return count
end

-- Each enemy has its own law. Secondary effects never convert a landed
-- attack into a free retry when a target dies or refuses a modifier.
local function afterHit(n,v,def,amount)
    if hostile(v) then
        if def.dot then burn(v,n,amount*def.dot,def.name) end
        if not protected(v) then
            if def.debuff then buff(v,def.debuff) end
            if def.drain then
                local loss=math.min(math.max(0,v.LingV or 0)*0.05,amount*0.4)
                if loss>0 then v:AddLing(-loss) end
            end
        end
    end
    art():Flash(v,def.fx,3)
end
function D:ElementCast(n,p,slot,def)
    if not def.range then
        if not buff(n,def.selfBuff) then return nil,"Не удалось усилить щит. Ци не списана." end
        pcall(art().Flash,art(),n,def.fx,3)
        return 1
    end
    if not n.FightBody.IsFighting then return nil,"Дождись начала боя." end
    local enemies=targets(n,p,def.range)
    if not enemies[1] then return nil,"Нет сражающихся врагов в радиусе "..def.range.."." end
    local E=GameMain:GetMod("NR_Elements")
    local enum=g_emElementKind or (CS.XiaWorld and CS.XiaWorld.g_emElementKind)
    local channel=enum and enum[def.channel]
    if not channel then return nil,"В игре недоступен канал урона "..def.channel.."." end
    local hit,count,detail=power(n,{}),0
    for _,v in ipairs(enemies) do
        if hostile(v) then
            local law=E:Law(v)
            local scale=E:Multiplier(p.elements,slot,law)
            local amount=hit*scale
            local ok,result=pcall(function() return v:ReduceLingDamage(amount*def.hit,channel,true,XT(def.name)) end)
            if ok and result~=false then
                count=count+1
                if count==1 then
                    detail=law and (" · "..E.natures[law].name.." ×"..string.format("%.3g",scale)) or " · нейтрально"
                end
                local done,err=pcall(afterHit,n,v,def,amount)
                if not done then print("[NarutoUniverse] element effect "..tostring(err)) end
                if count>=(def.limit or 1) then break end
            elseif not ok and not self.elementWarned then
                self.elementWarned=true
                print("[NarutoUniverse] "..def.name.." ("..def.channel..") "..tostring(result))
            end
        end
    end
    if count==0 then return nil,"Приём не подействовал. Ци не списана." end
    if def.selfBuff then pcall(buff,n,def.selfBuff) end
    return count,detail
end
