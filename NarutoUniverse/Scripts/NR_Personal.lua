-- One lifetime draw per awakened carrier. No engine RNG, references or
-- callbacks in save data. The optional second skill has its own cooldown.
local G=GameMain:NewMod("NR_Personal")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function art() return GameMain:GetMod("NR_Art") end
local function say(n,msg) iris():Say(n,msg) end
G.order={"limbo","swap","portal","rewind","edict","tree","reveal","reflect","ashes","winter"}
G.skills={
    limbo={name="Лимбо",qi=450,cd=38,load=18,range=24,tint="CCA2FF"},
    swap={name="Аменотэдзикара",qi=320,cd=28,load=14,range=16,tint="AF9AFF"},
    portal={name="Пространственный разлом",qi=430,cd=36,load=18,range=22,tint="7ACFFF"},
    rewind={name="Обратное течение",qi=550,cd=95,load=26,tint="73ECDE"},
    edict={name="Небесная печать",qi=420,cd=55,load=20,range=18,tint="F8BE63"},
    tree={name="Божественное древо",qi=480,cd=65,load=20,tint="85E69C"},
    reveal={name="Всевидящее око",qi=240,cd=32,load=10,range=26,tint="C4EEFF"},
    reflect={name="Зеркало миров",qi=340,cd=48,load=16,tint="A3AFFF"},
    ashes={name="Пепельное измерение",qi=560,cd=68,load=25,range=22,tint="FF8055"},
    winter={name="Вечная зима",qi=520,cd=62,load=22,range=24,tint="95DDFF"}
}
local function stat(f,default,cap)
    local ok,v=pcall(f)
    return math.max(0,math.min(cap or 20,ok and tonumber(v) or default))
end
function G:Weights(n,p)
    local h=n.LuaHelper
    local blood=GameMain:GetMod("NR_Clans"):Blood(n)
    local e=p.elements or {}
    local xp=e.xp or {}
    local skill=stat(function() return h:GetSkillLevel(CS.XiaWorld.g_emNpcSkillType.FightSkill) end,0)
    local copy=0
    for _,v in ipairs(p.study or {}) do copy=copy+math.min(100,v) end
    local w={
        limbo=10+stat(function() return h:GetPhysique() end,5)+skill/2,
        swap=10+stat(function() return h:GetPerception() end,5)+stat(function() return h:GetProperty("MoveSpeed") end,1,10),
        portal=10+stat(function() return h:GetIntelligence() end,5)*1.5,
        rewind=10+stat(function() return h:GetLuck() end,5)*1.5,
        edict=blood.Uzumaki and 30 or 10,tree=blood.Senju and 30 or 10,reveal=blood.Hyuga and 30 or 10,
        reflect=10+copy/15,ashes=10+(xp.fire or 0)/5,
        winter=10+(xp.water or 0)/10+(e.known and e.known.wind_water and 10 or 0)
    }
    -- Only the parents' own gifts influence the draw. No borrowed skills,
    -- mastery or eye stages are copied to the child.
    local F=GameMain:GetMod("NR_Family")
    local member=F:Person(n.ID)
    local home=member and F:House(member.home)
    local seen={}
    local function parent(id)
        if not id or seen[id] then return end
        seen[id]=true
        local record=main().people[id]
        local g=record and record.rinne and record.rinne.personal
        if not g or g.owner~=id then return end
        for _,entry in ipairs({g.first,g.second}) do
            if w[entry.id] then w[entry.id]=w[entry.id]*1.5 end
        end
    end
    if home then parent(home.mother) parent(home.father) end
    for _,id in pairs(member and member.parents or {}) do parent(id) end
    return w
end
function G:Draw(n,p)
    local weights=self:Weights(n,p)
    local random=iris():Rand((n.ID*104729+38519)%2147483647)
    random(1000)
    local pair=random(100)<=2
    local function pick()
        local total=0
        for _,id in ipairs(G.order) do total=total+weights[id] end
        local roll=(random(1000000)-1)*total/1000000
        for _,id in ipairs(G.order) do
            if roll<weights[id] then
                weights[id]=0
                return {id=id,xp=0,cd=0}
            end
            roll=roll-weights[id]
        end
    end
    local first=pick()
    return {owner=n.ID,first=first,second=pair and pick() or nil}
end
function G:Ensure(n,p)
    local r=p.rinne
    if not r or r.stage<1 then return end
    if not r.personal then
        if not rinne():Owner(n,p) then return end
        r.personal=self:Draw(n,p)
    end
    local g=r.personal
    if r.stage>=3 and not g.revealed and p.iris then
        local names=self.skills[g.first.id].name
        if g.second then names=names.." и "..self.skills[g.second.id].name end
        g.revealed=true
        iris():History(p.iris,"Личная сила · "..names)
        say(n,"Риннеган · "..names.." · Shift + F11")
    end
    return g
end
function G:Rank(entry) return math.min(4,math.floor(entry.xp/25)) end
function G:Price(entry,r) return math.ceil(self.skills[entry.id].qi*(1000-entry.xp)/1000)*rinne():Factor(r) end
function G:StrainCost(p,entry)
    return GameMain:GetMod("NR_Paths"):StrainCost(p.rinne,self.skills[entry.id])
end
function G:Why(n,p,entry)
    local r=p.rinne
    if not r or r.stage<3 then return "Нужна III стадия" end
    if not entry then return "Нет второй техники" end
    if not rinne():Active(p) then return "Открой Риннеган" end
    if not n.FightBody.IsFighting then return "Только в бою" end
    if entry.cd>0 then return "Откат "..math.ceil(entry.cd).." с" end
    if n.LingV<self:Price(entry,r) then return "Мало ци" end
    if r.load+self:StrainCost(p,entry)>=100-1e-8 then return "Риск перегрузки" end
end
local function point(pos) return {x=pos.x,y=pos.y,z=pos.z} end
local function fx(n,id,rank,start,finish,target,side,count)
    local A=art()
    pcall(A.Personal,A,n,id,rank,start,finish,target,side,count)
end
local function modify(v,key)
    local ok,res=pcall(function() return v.LuaHelper:AddModifier(key) end)
    return ok and res~=false and res~=nil
end
local function near(a,b,range)
    return a and b and (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2<=range^2
end
local function has(g,key)
    return g.first.id==key or g.second and g.second.id==key
end
local function heal(v,amount)
    if amount<=0 then return 0 end
    local before=v.Hp
    local ok=pcall(function() v:AddHealth(amount) end)
    return ok and math.max(0,v.Hp-before) or 0
end
local function recharge(v,amount)
    if amount<=0 then return 0 end
    local before=v.LingV
    local ok=pcall(function() v:AddLing(amount) end)
    return ok and math.max(0,v.LingV-before) or 0
end
-- rolling snapshots are plain numeric records, adjusted for paid techniques
-- so rewinding cannot refund spells, active summons or eye maintenance.
function G:Spent(n,p,amount)
    local g=p.rinne.personal
    if g.mirror then p.mirrorQi=n.LingV end
    for _,frame in pairs(g.frames or {}) do frame.qi=math.max(0,frame.qi-amount) end
end
local function rewind(n,g,rank)
    local frame=g.frames and g.frames.old
    if not frame then return nil,"Нужно 3 секунды боя." end
    local recover=math.max(0,math.min(700+250*rank,frame.qi-n.LingV,(n.MaxLing or n.LingV)-n.LingV))
    local hp=0
    if frame.hp and n.Hp and n.MaxHp and n.Hp>0 then
        hp=math.max(0,math.min(frame.hp-n.Hp,n.MaxHp-n.Hp,n.MaxHp*(0.1+0.05*rank)))
    end
    local healed=heal(n,hp)
    local energy=recharge(n,recover)
    if healed+energy<=0 then return nil,"Восстанавливать нечего." end
    g.frames=nil
    fx(n,"rewind",rank)
    return true
end
local function tree(n,rank)
    local allies={}
    local list=ThingMgr.NpcList
    if not list then return nil,"Нет данных о союзниках." end
    for i=0,list.Count-1 do
        local v=list[i]
        if v and v.ID~=n.ID and v.IsAlive and v.Camp==g_emFightCamp.Player and v.IsDisciple
            and near(n.ViewPos,v.ViewPos,12+rank) then
            local hp=(v.Hp and v.MaxHp and v.Hp>0) and math.max(0,v.MaxHp-v.Hp) or 0
            local qi=math.max(0,(v.MaxLing or v.LingV)-v.LingV)
            if hp+qi>0 then allies[#allies+1]={v=v,hp=hp,qi=qi} end
        end
    end
    if #allies==0 then return nil,"Нет раненых или истощённых союзников рядом." end
    local ok,amount=pcall(function()
        local pool=Map.Ling
        local before=pool:GetLing(n.Key)
        local draw=math.min(20+rank*5,math.floor(before*0.1))
        if draw<1 then return 0 end
        pool:AddLing(n.Key,-draw)
        return math.max(0,math.min(draw,before-pool:GetLing(n.Key)))
    end)
    if not ok or amount<=0 then return nil,"Не удалось получить ци из клетки." end
    local count=0
    for i=1,math.min(#allies,2+rank) do
        local a=allies[i]
        local stored=recharge(a.v,math.min(a.qi,amount*6))
        local restored=heal(a.v,math.min(a.hp,(a.v.MaxHp or 0)*amount/400))
        if stored+restored>0 then
            count=count+1
            fx(a.v,"tree",rank)
        end
    end
    if count==0 then
        pcall(function() Map.Ling:AddLing(n.Key,amount) end)
        return nil,"Восстановление недоступно."
    end
    fx(n,"tree",rank)
    return true
end
local function pulse(n,zone)
    local D=duel()
    local count=0
    for _,v in ipairs(D.Targets({ViewPos=zone.center},{},zone.radius)) do
        if D:PathHit(v,zone.power,G.skills.ashes.name) then count=count+1 end
        if count>=5 then break end
    end
    fx(n,"ashes",zone.rank,zone.center)
    return count
end
local function startShadows(n,b)
    for i=1,b.count do fx(n,"limbo",b.rank,b.start,b.finish,b.target,i,b.count) end
end
function G:Frame(n,p,dt)
    local g=p.rinne.personal
    local b=g.shadows
    if not b then return end
    local D=duel()
    local v=ThingMgr:FindThingByID(b.target)
    if not n or not n.IsAlive or n.Camp~=g_emFightCamp.Player or not n.IsDisciple or not n.FightBody.IsFighting
        or not rinne():Owner(n,p) or not rinne():Active(p) or not D.Hostile(v) or not near(n.ViewPos,v.ViewPos,26) then
        g.shadows=nil
        return
    end
    if not p.shadowDrawn then
        startShadows(n,b)
        p.shadowDrawn=true
    end
    b.left=b.left-dt
    if b.left>0.000001 then return end
    g.shadows=nil
    local center=point(v.ViewPos)
    fx(n,"impact",b.rank,center)
    for i=1,b.count do
        if not D:PathHit(v,b.power,"Лимбо") then break end
    end
    if b.rank==4 then
        fx(n,"shock",4,center)
        for i,enemy in ipairs(D.Targets({ViewPos=center},{},6)) do
            if i>5 then break end
            D:PathHit(enemy,b.power*0.85,"Лимбо · резонанс")
        end
    end
end
local function begin(n,p,g,id,rank,d)
    local D=duel()
    if id=="rewind" then return rewind(n,g,rank) end
    if id=="tree" then return tree(n,rank) end
    if id=="reflect" then
        if not main().events then return nil,"Нет событий попадания." end
        g.mirror={left=10+rank,rate=0.25+rank*0.075,budget=600+rank*200}
        p.mirrorQi=n.LingV
        fx(n,id,rank)
        return true
    end
    local targets=D.Targets(n,p,d.range+(id=="swap" and 2*rank or 0))
    local v=targets[1]
    if not v then return nil,"Нет противника в радиусе техники." end
    local power=D:PathPower(n)
    local a,b=point(n.ViewPos),point(v.ViewPos)
    if id=="limbo" then
        g.shadows={count=math.min(4,rank+1),target=v.ID,power=power*0.73,left=1,start=a,finish=b,rank=rank}
        startShadows(n,g.shadows)
        p.shadowDrawn=true
        return true
    end
    if id=="swap" or id=="portal" then
        if id=="swap" and D.Protected(v) then return nil,"Эта цель защищена от обмена." end
        if not GameMain:GetMod("NR_Gravity"):Blink(n,v,id=="swap") then return nil,"Нет безопасной клетки." end
        fx(n,id,rank,a)
        fx(n,id,rank,point(n.ViewPos))
        if id=="portal" then D:PathHit(v,power*(1.15+rank*0.25),d.name) end
        return true
    end
    if id=="ashes" then
        local zone={center=b,left=3+rank,power=power*0.36,radius=5+rank,rank=rank}
        if pulse(n,zone)<1 then return nil,"Удар не прошёл." end
        g.zone=zone
        return true
    end
    if id=="reveal" then
        if not modify(n,"NR_TrueSight") then return nil,"Усиление недоступно." end
        fx(n,id,rank)
        for i,enemy in ipairs(targets) do
            if i>3+rank then break end
            if not D.Protected(enemy) then modify(enemy,"NR_Exposed") end
            fx(enemy,"mark",rank,point(enemy.ViewPos))
        end
        return true
    end
    local count=0
    for _,enemy in ipairs(targets) do
        if id=="edict" then
            if not D.Protected(enemy) and modify(enemy,"NR_HeavenSeal") then
                count=count+1
                fx(enemy,id,rank)
            end
        elseif id=="winter" and near(b,enemy.ViewPos,7) and D:PathHit(enemy,power*(0.8+0.1*rank),d.name) then
            if D.Hostile(enemy) and not D.Protected(enemy) then modify(enemy,"NR_DeepFreeze") end
            count=count+1
            fx(enemy,id,rank)
        end
        if count>=(id=="edict" and 1+rank or 3+rank) then break end
    end
    return count>0,"Нет доступных целей."
end
function G:Cast(n,p,slot)
    if not rinne():Owner(n,p) or not GameMain:GetMod("NR_Elements"):Eligible(n) then return end
    local g=self:Ensure(n,p)
    local entry=g and g[slot]
    local why=self:Why(n,p,entry)
    if why then return say(n,why) end
    local d=self.skills[entry.id]
    local price=self:Price(entry,p.rinne)
    local ok,err=begin(n,p,g,entry.id,self:Rank(entry),d)
    if not ok then return say(n,err or "Техника недоступна.") end
    main():Spend(n,price)
    entry.cd=d.cd
    entry.xp=math.min(100,entry.xp+5)
    rinne():Strain(n,p,5,d.load)
    say(n,d.name.." · −"..price.." ци · освоено "..entry.xp.."%")
    return true
end
function G:Hit(n,p,v,spell)
    local g=p.rinne.personal
    local m=g.mirror
    if not m then return end
    local prior=p.mirrorQi
    p.mirrorQi=n.LingV
    if not prior or not spell or not duel().Hostile(v) or not n.FightBody.IsFighting or not rinne():Active(p) then return end
    local amount=math.floor(math.min(m.budget,(prior-n.LingV)*m.rate))
    if amount<=0 then return end
    m.budget=m.budget-amount
    g.returns=g.returns or {}
    local key=tostring(v.ID)
    g.returns[key]=(g.returns[key] or 0)+amount
end
function G:Stop(p)
    local g=p.rinne.personal
    if g then g.shadows,g.zone,g.mirror,g.returns,g.frames=nil,nil,nil,nil,nil end
    p.mirrorQi,p.shadowDrawn=nil,nil
end
function G:Tick(n,p,dt)
    local g=self:Ensure(n,p)
    if not g then return end
    for _,entry in ipairs({g.first,g.second}) do entry.cd=math.max(0,entry.cd-dt) end
    if p.rinne.stage<3 then return end
    if not rinne():Active(p) or not n.FightBody.IsFighting then return self:Stop(p) end
    if g.returns then
        local queue=g.returns
        g.returns=nil
        for id,amount in pairs(queue) do
            local v=ThingMgr:FindThingByID(tonumber(id))
            if duel().Hostile(v) and duel():PathHit(v,amount,"Зеркало миров") then fx(v,"reflect",1) end
        end
    end
    if g.mirror then
        g.mirror.left=g.mirror.left-dt
        if g.mirror.left<=0 or g.mirror.budget<=0 then g.mirror=nil end
        p.mirrorQi=g.mirror and n.LingV or nil
    end
    if g.zone then
        for i=1,math.min(dt,g.zone.left) do pulse(n,g.zone) g.zone.left=g.zone.left-1 end
        if g.zone.left==0 then g.zone=nil end
    end
    if has(g,"rewind") then
        local f=g.frames or {}
        g.frames=f
        for i=1,math.min(4,dt) do f.old,f.older,f.mid,f.new=f.older,f.mid,f.new,{hp=n.Hp,qi=n.LingV} end
    end
end
