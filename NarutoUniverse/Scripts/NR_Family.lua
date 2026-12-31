-- The book holds plain IDs, never live NPCs. Adult carriers are registered in
-- NarutoUniverse.people only when the player starts managing their eyes.
local F=GameMain:NewMod("NR_Family")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function clans() return GameMain:GetMod("NR_Clans") end
local function book() return main().family end
local function npc(id) return id and ThingMgr:FindThingByID(id) end
local function log(s) print("[NarutoUniverse] family · "..s) end
local blood="NR_Blood_Uchiha"
F.term,F.year,F.rest=30,15,30
F.lessons={
    {"NR_Home_Watch","Наблюдательность","+5% к обзору"},
    {"NR_Home_Step","Лёгкий шаг","+3% к скорости"},
    {"NR_Home_Guard","Стойкость","+4% к щиту"}
}
local function dayLength() return DAY_SECOND or 600 end
function F:Day() return book().seconds/dayLength() end
function F:Person(id) return id and book().members["p"..id] end
function F:House(i) return i and book().homes["h"..i] end
function F:Child(h,index) return self:Person(h.kids["k"..index]) end
function F:KnownBlood(n)
    local p=self:Person(n.ID)
    if p then clans():Record(n,p) end
end
function F:Minor(id)
    local p=self:Person(id)
    return p and p.home and p.age<18 or false
end
function F:Traits(id,weights)
    local p=self:Person(id)
    if not p or not p.gifts then return end
    for i,w in ipairs(weights) do
        if p.gifts["s"..i] then weights[i]=w*1.5 end
    end
end
function F:Share(value)
    if value>0 and value<0.0001 then return "<0,0001%" end
    return (string.format("%.4f",value):gsub("0+$",""):gsub("[.,]$",""):gsub("%.",",")).."%"
end
function F:Origin(h)
    local x,y=self:Person(h.mother),self:Person(h.father)
    return ((x.otsutsuki or 0)+(y.otsutsuki or 0))/2
end
function F:Label(p)
    if p and p.lines and (p.lines.Hyuga or p.lines.Uzumaki or p.lines.Senju) then
        return clans():Names(p.lines)
    end
    if p and p.otsutsuki and not p.blood then return "Без других линий" end
    if not p or not p.blood then return "Без крови клана" end
    return p.mixed and "Учиха · смешанная линия" or "Кровь Учиха"
end
function F:Stage(age)
    return age<6 and 1 or age<12 and 2 or age<18 and 3 or 4
end
local function sameParent(x,y)
    return x and y and (x.mother==y.mother or x.father==y.father)
end
function F:Role(id,other)
    if id==other then return end
    local x,y=self:Person(id),self:Person(other)
    if not x or not y then return end
    local a,b=self:House(x.home),self:House(y.home)
    if a and (a.mother==other or a.father==other) then return "Parent" end
    if b and (b.mother==id or b.father==id) then return "Child" end
    if sameParent(a,b) then return "Brother" end
    if x.union and x.union==y.union then return "Spouse" end
    if a and b then
        for _,first in ipairs({a.mother,a.father}) do
            for _,second in ipairs({b.mother,b.father}) do
                local l=self:House(self:Person(first).home)
                local r=self:House(self:Person(second).home)
                if sameParent(l,r) then return "BiaoBrother" end
            end
        end
    end
end
function F:Bonds(id,points,kin,target)
    if not self:Person(id) then return end
    for _,v in pairs(book().members) do
        local role=self:Role(id,v.id)
        if points[role] and (not kin or kin[role]) then
            local k=tostring(v.id)
            target[k]=math.max(target[k] or 0,points[role])
        end
    end
end

local function live(n)
    return n and n.IsAlive and n.Camp==g_emFightCamp.Player
end
local function free(n)
    return live(n) and n.FightBody and not n.FightBody.IsFighting
end
local function adult(n)
    if not free(n) or not n.IsDisciple or F:Minor(n.ID) then return false end
    local ok,ready=pcall(function()
        return n.RaceDefName=="Human" and n.LuaHelper:GetAge()>=18
    end)
    return ok and ready
end
local function nativeLinks(n)
    local links={}
    local ok=pcall(function()
        local map=n.PropertyMgr.RelationData.m_mapRelationShips
        if not map then error("No relationship data") end
        for role,list in pairs(map) do
            local ids={}
            for _,v in pairs(list) do
                local id=type(v)=="number" and v or v.ID
                if id then ids[id]=true end
            end
            links[role]=ids
        end
    end)
    if ok then return links end
end
local function link(n,v,role)
    if not n or not v or not n.IsAlive or not v.IsAlive then return end
    local links=nativeLinks(n)
    if links and links[role] and links[role][v.ID] then return end
    local ok,result=pcall(function() return n.PropertyMgr.RelationData:AddRelationShip(v,role) end)
    if not ok or result==false then
        log("AddRelationShip "..role.." · "..tostring(result))
        return false
    end
    return true
end
local function availableSpouse(n,id)
    local links=nativeLinks(n)
    if not links then return false end
    for other in pairs(links.Spouse or {}) do if other~=id then return false end end
    return true
end
function F:Revived(n)
    local member=self:Person(n.ID)
    if not member then return end
    member.dead=nil
    book().refresh=true
    for _,other in pairs(book().members) do
        if not other.dead and other.id~=n.ID then
            local role=self:Role(n.ID,other.id)
            local v=role and npc(other.id)
            if v and v.IsAlive and (role~="Spouse" or
                (availableSpouse(n,v.ID) and availableSpouse(v,n.ID))) then
                link(n,v,role)
                link(v,n,self:Role(v.ID,n.ID))
            end
        end
    end
end
-- Walk recorded ancestors even if the corresponding NPC has died or left the map.
local function ancestors(id,out)
    if out[id] then return end
    out[id]=true
    local p=F:Person(id)
    local h=p and F:House(p.home)
    if h then
        ancestors(h.mother,out)
        ancestors(h.father,out)
    end
    if p and p.parents then
        for _,parent in pairs(p.parents) do ancestors(parent,out) end
    end
end
local function lineage(n,data)
    local ids={}
    ancestors(n.ID,ids)
    for id in pairs(data.Parent or {}) do ancestors(id,ids) end
    return ids
end
local relatives={"Parent","Child","Brother","BiaoBrother","GrandParent","GrandChild","Uncle","Nephew"}
local function conflict(n,v,data)
    local record=F:Person(n.ID)
    if record and record.union then
        local h=F:House(record.union)
        local spouse=F:Person(h.mother==n.ID and h.father or h.mother)
        if h.pending and h.mother==n.ID and spouse.id~=v.ID then
            return "Дождись рождения ребёнка перед записью нового брака."
        end
        if spouse.id~=v.ID and not spouse.dead then return "В книге уже есть супруг." end
    end
    for id in pairs(data.Spouse or {}) do
        local p=F:Person(id)
        if id~=v.ID and not (p and p.dead) then return "В ACS уже есть другой супруг." end
    end
    for _,role in ipairs(relatives) do
        if data[role] and data[role][v.ID] then return "Близкие родственники не могут создать пару." end
    end
    if not (data.Spouse and data.Spouse[v.ID]) and n.LuaHelper:CheckFeature("BanSpouse") then
        return "Черта ученика исключает брак."
    end
end
function F:Check(a,b)
    if not adult(a) or not adult(b) or a.ID==b.ID then
        return nil,"Выбери двух разных внутренних учеников от 18 лет вне боя. Подходит только раса «Человек»."
    end
    local x,y=a.LuaHelper:GetSex(),b.LuaHelper:GetSex()
    if x==1 and y==2 then a,b=b,a
    elseif x~=2 or y~=1 then return nil,"Для рождения нужны взрослая ученица и взрослый ученик." end
    local da,db=nativeLinks(a),nativeLinks(b)
    if not da or not db then return nil,"Не удалось проверить родство в ACS. Решение отложено." end
    local reason=conflict(a,b,da) or conflict(b,a,db)
    if reason then return nil,reason end
    local left,right=lineage(a,da),lineage(b,db)
    for id in pairs(left) do
        if right[id] then return nil,"В родословной есть общий предок. Выбери другую пару." end
    end
    return a,b,da,db
end
local function remember(n,data)
    local record=F:Person(n.ID) or {id=n.ID,gen=1}
    record.name=iris():Name(n)
    clans():Record(n,record)
    record.parents=record.parents or {}
    for id in pairs(data.Parent or {}) do record.parents["p"..id]=id end
    book().members["p"..n.ID]=record
    return record
end
function F:Create(first,second)
    local mother,father,dm,df=self:Check(npc(first),npc(second))
    if not mother then return nil,father end
    local b=book()
    local x,y=self:Person(mother.ID),self:Person(father.ID)
    if x and y and x.union and x.union==y.union then
        b.focus=x.union
        return self:House(x.union)
    end
    if not (df.Spouse and df.Spouse[mother.ID]) and not link(mother,father,"Spouse") then
        return nil,"ACS не подтвердила брак. Запись семьи не создана."
    end
    x,y=remember(mother,dm),remember(father,df)
    b.count=b.count+1
    local h={id=b.count,mother=x.id,father=y.id,gen=math.max(x.gen,y.gen)+1,
        kids={},count=0,page=1}
    x.union,y.union,b.focus=h.id,h.id,h.id
    b.homes["h"..h.id]=h
    return h
end

-- Snapshot blood and innate affinities at the start. Never copy a graft, a
-- donor's legacy ability, a pattern, a cooldown, or the parents' mastery.
local function heritage(h)
    local child={gifts={},blood=false,mixed=false,lines={},natures={}}
    local share=F:Origin(h)
    if share>0 then child.otsutsuki=share end
    local sources=0
    for _,id in ipairs({h.mother,h.father}) do
        local member=F:Person(id)
        clans():Record(npc(id),member)
        child.lines=clans():Merge(child.lines,member.lines)
        local gift=GameMain:GetMod("NR_Elements"):Gift(npc(id))
        child.natures[gift]=true
        if member.blood then
            sources=sources+1
            if member.mixed then child.mixed=true end
            local carrier=main().people[id]
            local a=carrier and carrier.iris
            if a and not a.borrowed and carrier.path then
                for _,eye in ipairs({a.left,a.right}) do
                    if eye.owner==id then child.gifts["s"..eye.skill]=true end
                end
            end
        end
    end
    child.blood=sources>0
    child.mixed=sources==1 or child.mixed
    return child
end
function F:Plan(h)
    if h.pending then return nil,"Семья уже ожидает ребёнка." end
    if (h.again or 0)>self:Day() then return nil,"После рождения семье нужен отдых." end
    local a,b=self:Person(h.mother),self:Person(h.father)
    if a.dead or b.dead or a.union~=h.id or b.union~=h.id then return nil,"Эта семья осталась в летописи." end
    local mother,other=self:Check(npc(h.mother),npc(h.father))
    if not mother then return nil,other end
    if mother.ID~=h.mother then return nil,"Состав пары изменился." end
    local child=heritage(h)
    child.due=self:Day()+self.term
    local random=iris():Rand(h.id*7411+mother.ID*53+h.father*71+(h.count+1)*19373)
    child.sex=random(2)
    h.pending=child
    iris():Feature(mother,"NR_Expecting",true)
    return true
end
function F:Death(dead)
    local member=self:Person(dead.ID)
    if not member or member.dead then return end
    member.dead=true
    local trial=main().moon.trial
    if trial and trial.id==dead.ID then
        local H=GameMain:GetMod("NR_Heir")
        pcall(H.Stop,H,trial,"Наследник погиб.")
    end
    local home=self:House(member.union)
    if home and home.mother==dead.ID and home.pending then
        home.pending=nil
        home.loss=true
    end
end

local function syncChild(p,n)
    local E=iris()
    if p.blood then E:Feature(n,blood,true) end
    if (p.otsutsuki or 0)>0 then E:Feature(n,"NR_MoonOrigin",true) end
    for k in pairs(p.lines or {}) do
        if k~="Uchiha" then E:Feature(n,clans().lines[k].feature,true) end
    end
    E:Feature(n,"NR_MixedLine",p.mixed)
    for i=1,3 do E:Feature(n,"NR_Growing_"..i,F:Stage(p.age)==i) end
    if p.lesson then E:Feature(n,F.lessons[p.lesson][1],true) end
end
local function adultAge(n)
    local ok,age=pcall(function() return n.LuaHelper:GetAge() end)
    if ok then return tonumber(age) end
end
local function grow(p)
    if p.dead then return end
    local n=npc(p.id)
    if not n then return end
    if not n.IsAlive then F:Death(n) return end
    if not live(n) then return end
    if p.newborn then
        -- Only set the initial age and rank once, before reading the generated adult's age.
        n.PropertyMgr.Age=1
        local worker=CS.XiaWorld.g_emNpcRank.Worker
        if n.Rank~=worker then n:ChangeRank(worker) end
        p.newborn=nil
    end
    -- If a relative was away on the birth date, link them on their return.
    -- The family graph remains available even when native links are absent.
    for k,target in pairs(p.unlinked or {}) do
        local other=F:Person(target)
        local v=npc(target)
        if other.dead or (v and link(n,v,F:Role(p.id,target))~=nil) then
            p.unlinked[k]=nil
        end
    end
    if p.unlinked and not next(p.unlinked) then p.unlinked=nil end
    local old=F:Stage(p.age)
    if p.age<18 then
        local natural=adultAge(n) or p.age
        local age=math.min(18,math.max(p.age,math.floor(natural),
            1+math.floor((F:Day()-p.born+0.000001)/F.year)))
        if age>natural then n.PropertyMgr.Age=age end
        p.age=age
    end
    syncChild(p,n)
    p.name=iris():Name(n)
    local stage=F:Stage(p.age)
    if stage~=old then
        local note=stage==4 and "Совершеннолетие. После повышения доступны Shift + I для Учиха и Shift + W для новых кланов."
            or stage==3 and "Юность. Наставление можно выбрать до совершеннолетия."
            or "Можно выбрать семейное наставление через Shift + N."
        iris():Say(n,p.name.." · "..note)
    end
end
function F:Teach(id,index)
    local p=self:Person(id)
    local n=npc(id)
    if not p or not p.home or p.dead or not free(n) then return nil,"Нужен ребёнок в секте вне боя." end
    if p.lesson then return nil,"Наставление уже выбрано." end
    if p.age<6 or p.age>=18 or not self.lessons[index] then return nil,"Наставление доступно от 6 до 17 лет." end
    local feature=self.lessons[index][1]
    iris():Feature(n,feature,true)
    if not n.LuaHelper:CheckFeature(feature) then return nil,"Проверь NR_Family.xml." end
    p.lesson=index
    return true
end
local function registerBaby(h,n)
    local p=h.pending
    local id=n.ID
    if not id or id<=0 or F:Person(id) then error("Missing or repeated child ID") end
    -- Commit identity before touching optional game features, relationships or UI.
    h.pending=nil
    h.again=F:Day()+F.rest
    h.count=h.count+1
    h.kids["k"..h.count]=id
    h.page=h.count
    p.home,p.id,p.gen=h.id,id,h.gen
    p.age,p.born,p.newborn=1,F:Day(),true
    p.name="№"..id
    p.failed,p.inserting,p.candidate,p.due=nil,nil,nil,nil
    book().members["p"..id]=p
    local mother=npc(h.mother)
    p.unlinked={mother=h.mother,father=h.father}
    for k,other in pairs(book().members) do
        if other.home and F:Role(id,other.id)=="Brother" then p.unlinked[k]=other.id end
    end
    if mother and mother.IsAlive then iris():Feature(mother,"NR_Expecting",false) end
    grow(p)
    iris():Say(n,"В семье №"..h.id.." "..(p.sex==1 and "родился сын" or "родилась дочь")..
        " · "..p.name..". "..F:Label(p)..". Shift + N · семейная книга.")
end
local function deliver(h,mother)
    local p=h.pending
    if p.inserting then
        -- AddNpc may throw after inserting an NPC. Reconcile only the known ID.
        local old=npc(p.candidate)
        if old and live(old) and not F:Person(old.ID) then registerBaby(h,old) end
        return
    end
    local X=CS.XiaWorld
    local sex=p.sex==1 and X.g_emNpcSex.Male or X.g_emNpcSex.Female
    local manager=X.NpcMgr.Instance
    if not Map or not mother.Key or mother.Key<0 then return end
    if not manager or not manager.AddNpc then error("NpcMgr.AddNpc unavailable") end
    local baby=X.NpcRandomMechine.RandomNpc("Human",sex)
    if not baby then error("RandomNpc returned nil") end
    p.inserting=true
    local ok,result=pcall(function() return manager:AddNpc(baby,mother.Key,Map,g_emFightCamp.Player) end)
    local id=baby.ID
    if id and id>0 and not F:Person(id) then p.candidate=id end
    if not ok or result==false then
        if p.candidate and npc(id) and live(npc(id)) then return registerBaby(h,npc(id)) end
        if ok and result==false and not p.candidate then p.inserting=nil end
        error("AddNpc · "..tostring(result))
    end
    if not p.candidate then error("AddNpc did not assign a unique ID") end
    local added=npc(id)
    if not live(added) then error("AddNpc not yet confirmed on map") end
    registerBaby(h,added)
end
local function updateHome(h)
    local mother=npc(h.mother)
    for _,id in ipairs({h.mother,h.father}) do
        local n=npc(id)
        if n and not n.IsAlive then F:Death(n) end
    end
    if not live(mother) or F:Person(h.mother).union~=h.id then return end
    local p=h.pending
    iris():Feature(mother,"NR_Expecting",p~=nil)
    if not p or p.failed or F:Day()+0.000001<p.due or not free(mother) then return end
    local ok,err=pcall(deliver,h,mother)
    if not ok then
        log("birth "..h.id.." · "..tostring(err))
        if h.pending then
            p.failed=true
            iris():Say(mother,"Рождение приостановлено. Открой семейную книгу через Shift + N и проверь журнал.")
        end
    end
end
function F:Retry(h)
    local p=h.pending
    if not p or not p.failed then return end
    if p.inserting and not (p.candidate and npc(p.candidate)) then
        return nil,"ACS не подтвердила добавление. Повторный вызов заблокирован, чтобы не создать двойника. Проверь журнал."
    end
    p.failed=nil
    updateHome(h)
    return not h.pending,"Рождение ещё не завершено. Проверь мать на карте и журнал."
end
function F:Tick(dt,calendar)
    local b=book()
    if b.count==0 then return end
    local span=calendar and b.last and (calendar-b.last)*dayLength()
    b.last=calendar
    if span and span>dt+0.1 then dt=span end
    b.seconds=b.seconds+dt
    -- Refresh the map every ten simulation seconds, including when a parent returns.
    b.next=(b.next or 0)-dt
    if b.next>0 and not b.refresh then return end
    b.next,b.refresh=10,nil
    for _,h in pairs(b.homes) do
        local ok,err=pcall(updateHome,h)
        if not ok and not h.warned then log("house "..h.id.." · "..tostring(err)) h.warned=true end
    end
    for _,p in pairs(b.members) do
        if p.rite and not p.dead then
            local H=GameMain:GetMod("NR_Heir")
            local ok,err=pcall(H.Sync,H,p)
            if not ok and not p.warned then log("school "..p.id.." · "..tostring(err)) p.warned=true end
        end
        if p.home and not p.dead and (p.age<18 or not p.ready or p.unlinked) then
            local ok,err=pcall(grow,p)
            if ok and p.age>=18 then p.ready=true end
            if not ok and not p.warned then log("age "..p.id.." · "..tostring(err)) p.warned=true end
        end
    end
end
