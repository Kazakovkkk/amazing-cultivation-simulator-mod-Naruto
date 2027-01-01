local mod = GameMain:NewMod("NarutoUniverse")
local function iris() return GameMain:GetMod("NR_Iris") end
local function clinic() return GameMain:GetMod("NR_Clinic") end
local function art() return GameMain:GetMod("NR_Art") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function family() return GameMain:GetMod("NR_Family") end
local function clans() return GameMain:GetMod("NR_Clans") end
local function clanUI() return GameMain:GetMod("NR_ClanBook") end
local function elements() return GameMain:GetMod("NR_Elements") end
local function elementUI() return GameMain:GetMod("NR_ElementBook") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function houseUI() return GameMain:GetMod("NR_House") end
local function snapshot(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do out[k]=snapshot(v) end
    return out
end
local blood = "NR_Blood_Uchiha"
local eyes = {"NR_Eye_Sharingan_1", "NR_Eye_Sharingan_2", "NR_Eye_Sharingan_3", "NR_Eye_Mangekyo"}
local gaze = {"NR_Gaze_1", "NR_Gaze_2", "NR_Gaze_3", "NR_Gaze_4"}
local costs = {1, 2, 3, 5}
local days = {2, 5, 8, 12}
local battleTime = {100, 250, 400, 600}
-- Only the three specific vanilla manuals below are eligible.
local spells = {
    {skill="DamageSkill_1", manual="FightSkillEsoterica_1", name="Удар ци", tier=2, level=1, key="Z", time=120},
    {skill="DamageSkill_2", manual="FightSkillEsoterica_2", name="Пламя", tier=2, level=4, key="X", time=180},
    {skill="DamageSkill_3", manual="FightSkillEsoterica_3", name="Золотая молния", tier=3, level=7, key="C", time=240}
}
function mod:CopyList() return spells end
-- Combat costs must never feed a Preta guard, even between two ticks.
function mod:Spend(n,amount)
    n:AddLing(-amount)
    local p=self.people[n.ID]
    if p and p.rinne and p.rinne.personal then GameMain:GetMod("NR_Personal"):Spent(n,p,amount) end
    if p and p.rinne and p.rinne.paths and p.rinne.paths.guard then p.pretaQi=n.LingV end
end
local function log(s) print("[NarutoUniverse] " .. tostring(s)) end
local function valid(npc)
    return npc and npc.IsAlive and npc.IsDisciple and npc.Camp == g_emFightCamp.Player and not family():Minor(npc.ID)
end
local function tell(npc, message)
    log(message)
    npc.LuaHelper:AddMsg(message)
end
local function selected()
    local id = mod.focus or mod.founder
    return id and ThingMgr:FindThingByID(id)
end
local function tier(n)
    if not valid(n) then return 0 end
    local p=mod.people[n.ID]
    if p and p.iris and p.iris.borrowed then return 4 end
    if not n.LuaHelper:CheckFeature(blood) then return 0 end
    for i=#eyes,1,-1 do
        if n.LuaHelper:CheckFeature(eyes[i]) then return i end
    end
    return 0
end
local function syncGaze(n, p, wanted)
    local E=iris()
    if wanted==4 then E:Ensure(n,p) end
    local a=p.iris
    if a and not E:Usable(a) then wanted=0 end
    local key=gaze[wanted]
    if a and wanted==4 then
        if rinne():Mode(p) and rinne():Owner(n,p) then key="NR_Rinne_"..p.rinne.stage
        elseif a.ring and p.rinne.tomoe then key=gaze[p.rinne.tomoe]
        elseif a.ring and not (p.rinne.other and E:Sees(a[p.rinne.other])) then key=nil
        elseif a.eternal then key="NR_Gaze_5"
        elseif a.outsider then key="NR_Gaze_Graft" end
    end
    local partner=key and a and a.ring and gaze[p.rinne.tomoe]
    for _,id in ipairs(gaze) do E:Feature(n,id,id==key or id==partner) end
    E:Feature(n,"NR_Gaze_5",key=="NR_Gaze_5")
    E:Feature(n,"NR_Gaze_Graft",key=="NR_Gaze_Graft")
    if p.rinne and p.rinne.stage>0 then
        if not rinne():Owner(n,p) then p.rinne.selected=false end
        for i=1,#rinne().levels do
            local id="NR_Rinne_"..i
            E:Feature(n,id,key==id)
        end
    end
    p.active = key~=nil and n.LuaHelper:CheckFeature(key)
    if a then E:Refresh(n,p) end
    if not p.active then p.duel = nil end
end

function mod:SetGaze(n,p,enabled)
    syncGaze(n,p,enabled and tier(n) or 0)
    p.lastQi=nil
end

-- Keep all persisted state per carrier. Dueling, live objects and open menus are transient.
local function bounded(value, max)
    return math.max(0, math.min(tonumber(value) or 0, max))
end
local function copyMap(map)
    local result = {}
    for id,value in pairs(map or {}) do result[tostring(id)] = value end
    return result
end
local function restore(id, data)
    data = data or {}
    local p = {
        karma=snapshot(data.karma), iris=snapshot(data.iris), clan=snapshot(data.clan), elements=snapshot(data.elements), rinne=snapshot(data.rinne),
        id=id, active=data.active==true, mastery=bounded(data.mastery,100),
        study={}, retry={}, clean=true, seen=copyMap(data.seen), bonds=copyMap(data.bonds),
        age=tonumber(data.age) or 0, lastDate=tonumber(data.lastDate),
        insight=bounded(data.insight,1000), trauma=bounded(data.trauma,100),
        highest=tonumber(data.highest), quiet=data.quiet==true,
        path=data.path, grief=tonumber(data.grief) or 0,
        trial=tonumber(data.trial), rest=tonumber(data.rest) or 0,
        nextDefense=tonumber(data.nextDefense) or 0, copies=copyMap(data.copies)
    }
    for i,s in ipairs(spells) do p.study[i] = bounded(data[s.skill],100) end
    local s=p.elements
    if s then s.xp,s.cd,s.known=s.xp or {},s.cd or {},s.known or {} end
    if p.rinne then rinne():Restore(p.rinne) end
    mod.people[id]=p
    return p
end
local function register(n)
    return mod.people[n.ID] or restore(n.ID)
end
function mod:Recipient(n)
    return register(n)
end
function mod:OnLoad(data)
    data=data or {}
    local raids=GameMain:GetMod("NR_Raid")
    raids:StopAll(self.raid)
    self.raid=raids:Restore(snapshot(data.raid))
    self.moon=GameMain:GetMod("NR_Moon"):Restore(snapshot(data.moon))
    self.moonRequest,self.moonWarn=nil,nil
    self.raidRequest=nil
    if self.people then art():Cleanup() end
    self.clinic=nil
    self.ringRequest=nil
    self.clanRequest=nil
    self.elementRequest=nil
    self.rinneRequest=nil
    self.pathRequest=nil
    self.remains,self.remainsIndex=snapshot(data.remains or {}),data.remainsIndex or 0
    self.senjuGifts=snapshot(data.senjuGifts or {})
    self.clanFounders=snapshot(data.clanFounders or {})
    self.family=snapshot(data.family or {members={},homes={},seconds=0,count=0,focus=1})
    self.family.refresh=true
    self.doctor,self.salve=data.doctor,tonumber(data.salve) or 0
    self.vault,self.burns=snapshot(data.vault or {}),snapshot(data.burns or {})
    self.people, self.elapsed = {}, (data.guardPhase or 0)%1
    self.founder=data.founder
    self.lawUnlocks=GameMain:GetMod("NR_Laws"):Restore(data.lawUnlocks,self.founder,self.clanFounders)
    self.crimson=GameMain:GetMod("NR_CrimsonFlow"):Restore(data.crimson)
    self.scarletWarn,self.crimsonWarn=nil,nil
    self.scarlet=GameMain:GetMod("NR_Scarlet"):Restore(data.scarlet)
    if data.people then
        for _,saved in pairs(data.people) do
            if saved.id then restore(saved.id,saved) end
        end
    elseif data.founder then
        restore(data.founder,data) -- 0.1 and 0.2.0 stored only the founder.
    end
    self.focus = self.people[data.focus] and data.focus or self.founder
    if data.people or data.founder then
        local count=0
        for _ in pairs(self.people) do count=count+1 end
        log("restored · founder="..tostring(self.founder).." · focus="..tostring(self.focus).." · people="..count)
    end
end
function mod:OnInit()
    -- ACS 1.268 loads the slot before MainManager.Run calls GameMain.Init.
    -- Only a fresh game needs initial data here. OnLeave clears the old slot.
    if not self.people then self:OnLoad(nil) end
    log("0.7.8 init")
end
function mod:OnSave()
    local result = {doctor=self.doctor,salve=self.salve,vault=snapshot(self.vault),burns=snapshot(self.burns),founder=self.founder, focus=self.focus, people={}}
    for _,p in pairs(self.people) do
        local t=p.clan and p.clan.shrine
        if t and t.mantle and t.mantle.guardian then result.guardPhase=self.elapsed break end
    end
    result.moon=snapshot(self.moon)
    result.raid=snapshot(self.raid)
    result.family=snapshot(self.family)
    result.clanFounders=snapshot(self.clanFounders)
    result.lawUnlocks=snapshot(self.lawUnlocks)
    result.crimson=snapshot(self.crimson)
    result.scarlet=snapshot(self.scarlet)
    result.remains,result.remainsIndex=snapshot(self.remains),self.remainsIndex
    result.senjuGifts=snapshot(self.senjuGifts)
    for id,p in pairs(self.people) do
        local saved = {
            karma=snapshot(p.karma), iris=snapshot(p.iris), clan=snapshot(p.clan), elements=snapshot(p.elements), rinne=snapshot(p.rinne),
            id=id, active=p.active, mastery=p.mastery, age=p.age, lastDate=p.lastDate,
            insight=p.insight, trauma=p.trauma, highest=p.highest, quiet=p.quiet,
            path=p.path, grief=p.grief, trial=p.trial, rest=p.rest, nextDefense=p.nextDefense,
            seen=copyMap(p.seen), bonds=copyMap(p.bonds), copies=copyMap(p.copies)
        }
        for i,s in ipairs(spells) do saved[s.skill]=p.study[i] end
        result.people["npc"..id]=saved
    end
    return result
end
function mod:NeedSyncData() return true end
function mod:OnSyncSave() return self:OnSave() end
function mod:OnSyncLoad(data) if data then self:OnLoad(data) end end

-- IDs in Settings/Npc/Relation/{Kinship,PracticeKinship}. Cache before death
-- because the relation graph may already be detached by the NpcDeath callback.
local kin = {Parent=true, Child=true, Brother=true}
local weights = {
    Spouse=80, Lover=80, Parent=70, Child=70, Brother=70,
    PracticeMaster=50, PracticeChild=50, Friend=40
}
local function relationships(n, familyOnly)
    local bonds={}
    local rel=n.PropertyMgr.RelationData
    if not rel or not rel.m_mapRelationShips then return nil end
    for kind,list in pairs(rel.m_mapRelationShips) do
        local points=weights[kind]
        if points and list and (not familyOnly or kin[kind]) then
            for _,other in pairs(list) do
                local id=type(other)=="number" and other or other.ID
                if id and id~=n.ID then
                    local key=tostring(id)
                    bonds[key]=math.max(bonds[key] or 0,points)
                end
            end
        end
    end
    return bonds
end
local function readBonds(n,familyOnly)
    local ok,result=pcall(relationships,n,familyOnly)
    if not ok and not mod.relationWarned then
        log("relations: "..tostring(result))
        mod.relationWarned=true
    end
    local bonds=ok and result or nil
    if family():Person(n.ID) then
        bonds=bonds or {}
        family():Bonds(n.ID,weights,familyOnly and kin or nil,bonds)
    end
    return bonds
end
local function directKin(n)
    if not mod.founder or mod.founder==n.ID then return false end
    local bonds=readBonds(n,true)
    if bonds and bonds[tostring(mod.founder)] then return true end
    local first=ThingMgr:FindThingByID(mod.founder)
    bonds=first and readBonds(first,true)
    return bonds and bonds[tostring(n.ID)]~=nil
end
local function updateBonds(n,p)
    local bonds=readBonds(n,false)
    p.bondsAvailable=bonds~=nil
    if bonds then p.bonds=bonds end
    p.sampleIn=10
end
local function onDeath(_,dead)
    if not dead or not dead.ID then return end
    if mod.scarlet and next(mod.scarlet) then
        local S=GameMain:GetMod("NR_Scarlet")
        local ok,err=pcall(S.Death,S,dead)
        if not ok then log("scarlet death: "..tostring(err)) end
    end
    local raids=GameMain:GetMod("NR_Raid")
    local good,why=pcall(raids.Death,raids,dead)
    if not good then raids:Warn(why) end
    GameMain:GetMod("NR_Outer"):Death(dead,true)
    local owner=mod.people[dead.ID]
    local t=owner and owner.clan and owner.clan.shrine
    if owner and owner.karma then owner.karma.active=false end
    if t and t.job then GameMain:GetMod("NR_Shrine"):Stop(nil,t,"Ученик погиб.") end
    if t and t.awake then
        local L=GameMain:GetMod("NR_Lunar")
        pcall(L.Drop,L,dead,owner)
    end
    family():Death(dead)
    clinic():Death(dead)
    local gifts=GameMain:GetMod("NR_SenjuGift")
    local saved,err=pcall(gifts.Death,gifts,dead)
    if not saved then log("Senju gift: "..tostring(err)) end
    local key=tostring(dead.ID)
    for id,p in pairs(mod.people) do
        if id~=dead.ID and not p.path and not p.seen[key] then
            local n=ThingMgr:FindThingByID(id)
            if tier(n)==3 then
                local now=readBonds(n,false)
                local points=math.max(p.bonds[key] or 0, (now and now[key]) or 0)
                if points>0 then
                    p.seen[key]=true
                    p.trauma=math.min(100,p.trauma+points)
                    tell(n,"[NAME] теряет близкого человека. Травма "..p.trauma.."/100."..
                        (p.trauma==100 and " Вне боя выбери носителя через Shift + I и нажми Shift + M." or ""))
                end
            end
        end
    end
end
local function handleDeath(...)
    local ok,err=pcall(onDeath,...)
    if not ok then log("NpcDeath: "..tostring(err)) end
end

-- Elapsed game seconds drive training. The calendar also counts days spent away
-- for the age of the eye and the duration of grief, never for trial progress.
local function calendar()
    if world and world.DayCount and world.DaySecond then
        return world.DayCount + world.DaySecond/(DAY_SECOND or 600)
    end
end
local function daysSince(p,dt)
    local now=calendar()
    local delta=dt/(DAY_SECOND or 600)
    local span=now and p.lastDate and now-p.lastDate
    p.lastDate=now
    if span and span>delta+0.01 then return span end
    return delta
end
local function fighting(n)
    return n.FightBody and n.FightBody.IsFighting
end
local function gold(n)
    -- Ordinary Dao disciples enter the Golden Core stages at level 7.
    if n.LuaHelper:GetGLevel()<7 then return false end
    if g_emGongKind and g_emGongKind.Dao~=nil and n.GongKind~=nil and n.GongKind~=g_emGongKind.Dao then
        return false
    end
    return true
end
local function ready(n,p)
    return gold(n) and p.age>=180 and p.insight>=1000
end
local function gain(n,p,value)
    if p.insight>=1000 then return end
    p.insight=math.min(1000,p.insight+value)
    if 1000-p.insight<0.000001 then
        p.insight=1000
        tell(n,"[NAME] достиг предела прозрения. Условия испытания можно проверить через Shift + P.")
    end
end
local function calmProgress(n,p)
    return string.format("Прозрение %d/1000 · три томоэ %d/180 дн. · ядро %s",
        math.floor(p.insight+0.000001),math.floor(p.age),gold(n) and "есть" or "нужно")
end
local function interrupted(n,p)
    if p.trial~=nil then
        p.trial=nil
        p.pending=nil
        tell(n,"Вода снова пошла рябью. Прозрение сохранилось. Начни испытание заново через Shift + M.")
    end
end
local function trackPath(n,p,dt)
    local day=DAY_SECOND or 600
    local level=n.LuaHelper:GetGLevel()
    p.age=p.age+daysSince(p,dt)
    if math.ceil(p.age)-p.age<0.000001 then p.age=math.ceil(p.age) end
    p.sampleIn=(p.sampleIn or 0)-dt
    if p.sampleIn<=0 then updateBonds(n,p) end
    if p.highest and level>p.highest then gain(n,p,50*(level-p.highest)) end
    p.highest=math.max(p.highest or level,level)
    p.rest=math.max(0,p.rest-dt)
    if fighting(n) or p.active then
        interrupted(n,p)
    else
        gain(n,p,(p.quiet and 5 or 2)*dt/day)
        if p.trial and p.trial>0 then
            p.trial=math.max(0,p.trial-dt)
            if p.trial==0 then tell(n,"На озере встаёт вторая луна. Вернись к испытанию через Shift + M.") end
        end
    end
    if fighting(n) then
        if p.defending then p.defending=p.defending+dt end
    elseif p.defending then
        if p.defending>=20 and p.age>=p.nextDefense then
            gain(n,p,30)
            p.nextDefense=p.age+10
        end
        p.defending=nil
    end
end

local function syncGrief(n,p)
    local has=n.LuaHelper:CheckFeature("NR_Grief")
    if p.grief>0 and not has then n.PropertyMgr:AddFeature("NR_Grief")
    elseif p.grief<=0 and has then n.PropertyMgr:RemoveFeature("NR_Grief") end
end
local function awakenMangekyo(n,p,path)
    if p.path or tier(n)~=3 then return end
    n.PropertyMgr:AddFeature(eyes[4])
    if not n.LuaHelper:CheckFeature(eyes[4]) then
        return tell(n,"Не удалось пробудить Мангекё. Проверьте NR_Clan.xml.")
    end
    p.path,p.quiet,p.trial,p.mastery,p.defending=path,false,nil,0,nil
    p.grief=path=="loss" and 7 or 0
    p.lastDate=calendar()
    p.bonds={}
    n.PropertyMgr:RemoveFeature(eyes[3])
    syncGaze(n,p,0)
    syncGrief(n,p)
    iris():Awaken(n,p)
    local ending=path=="loss" and "Пустая чашка остаётся на столе. Семь дней продлится эхо утраты."
        or "Ученик стоит на причале. На воде осталась одна луна."
    tell(n,ending.." [NAME] пробуждает Мангекё. Глаза выключены до Shift + O.")
end
local function openStory(n,p,id)
    p.pending=id
    local ok,err=pcall(function() n.LuaHelper:TriggerStory(id) end)
    if not ok then
        p.pending=nil
        log(id..": "..tostring(err))
        tell(n,"Не удалось открыть событие. Проверьте NR_Mangekyo.xml и журнал.")
    end
end
local function startLake(n,p)
    if not ready(n,p) then return tell(n,calmProgress(n,p)) end
    if p.active then return tell(n,"Перед испытанием выключи глаза через Shift + O.") end
    if p.rest>0 then return tell(n,"Озеро успокоится через "..math.ceil(p.rest).." игровых секунд.") end
    openStory(n,p,"NR_Lake")
end
function mod:Challenge(n,p)
    if tier(n)~=3 then return tell(n,"Для испытания нужны три томоэ. Shift + P показывает текущее состояние.") end
    if fighting(n) then return tell(n,"Вернись к испытанию после боя.") end
    if p.trial~=nil then
        if p.trial>0 then return tell(n,"До рассвета осталось "..math.ceil(p.trial).." игровых секунд.") end
        return openStory(n,p,"NR_Reflection")
    end
    if p.trauma>=100 then return openStory(n,p,"NR_Loss") end
    if not ready(n,p) then
        return tell(n,calmProgress(n,p).."\nShift + J ускоряет прозрение в покое. Другой путь — утрата, травма "..p.trauma.."/100.")
    end
    startLake(n,p)
end
function mod:Contemplate(n,p)
    if tier(n)==4 and p.path then
        local a=iris():Ensure(n,p)
        if a.ring or a.eternal or a.left.gone or a.right.gone or p.mastery>=100 then
            return tell(n,"Созерцание доступно для освоения собственной пары обычных Мангекё.")
        end
        p.quiet=not p.quiet
        return tell(n,p.quiet and "Созерцание включено. Мастерство растёт даже при слепоте, пока вне боя глаза закрыты."
            or "Созерцание выключено.")
    end
    if tier(n)~=3 then return tell(n,"Для созерцания нужны три томоэ.") end
    p.quiet=not p.quiet
    tell(n,p.quiet and "Созерцание включено. Вне боя с выключенными глазами приходит 5 прозрения в сутки."
        or "Созерцание выключено. В покое приходит 2 прозрения в сутки.")
end

-- MapStory answers belong to the NPC who opened the story, even after switching focus.
local prompts={
    loss="NR_Loss", lake="NR_Loss", listen="NR_Lake", pierce="NR_Lake",
    turn="NR_Reflection", reach="NR_Reflection"
}
function mod:Answer(n,choice)
    local p=n and self.people[n.ID]
    if not p or not p.pending or tier(n)~=3 then return end
    if choice=="leave" then p.pending=nil return end
    if prompts[choice]~=p.pending then return end
    p.pending=nil
    if fighting(n) then return interrupted(n,p) end
    if choice=="loss" or choice=="lake" then
        if p.trauma<100 or p.trial~=nil then return end
        if choice=="loss" then return awakenMangekyo(n,p,"loss") end
        return startLake(n,p)
    end
    if p.active or not ready(n,p) or p.rest>0 then return end
    if choice=="listen" and p.trial==nil then
        p.trial=DAY_SECOND or 600
        tell(n,"Сохрани покой на одни сутки. Не вступай в бой и не включай глаза. Затем нажми Shift + M.")
    elseif choice=="turn" and p.trial==0 then
        awakenMangekyo(n,p,"peace")
    elseif choice=="pierce" or choice=="reach" then
        p.trial=nil
        p.rest=DAY_SECOND or 600
        tell(n,"Отражение рассыпается. Через сутки можно повторить испытание. Прозрение сохранено.")
    end
end

local extraKeys={
    {"NR_Left","K","Левый глаз"},{"NR_Right","L","Правый глаз"},{"NR_Both","B","Совместная техника"},
    {"NR_Legacy","V","Глаз донора"},{"NR_Armor","S","Сусаноо"},{"NR_Card","Y","Летопись глаз"},
    {"NR_Doctor","D","Выбрать врача и приготовить мазь"},{"NR_Offer","T","Передача или завещание"},
    {"NR_Inherit","H","Получить наследство"},{"NR_Treat","R","Снять жжение мазью"}
}
function mod:OnSetHotKey()
    local keys = {
        {ID="NR_Found", Name="Учиха — основать клан", Type="Mod", InitialKey1="LeftShift+U", InitialKey2=""},
        {ID="NR_Awaken", Name="Учиха — выбрать или пробудить носителя", Type="Mod", InitialKey1="LeftShift+I", InitialKey2=""},
        {ID="NR_Train", Name="Учиха — учебное гендзюцу", Type="Mod", InitialKey1="LeftShift+G", InitialKey2=""},
        {ID="NR_Toggle", Name="Учиха — включить или выключить глаза", Type="Mod", InitialKey1="LeftShift+O", InitialKey2=""},
        {ID="NR_Status", Name="Учиха — прогресс носителя", Type="Mod", InitialKey1="LeftShift+P", InitialKey2=""}
    }
    for i,s in ipairs(spells) do
        keys[#keys+1] = {ID="NR_Observe"..i, Name="Замечено — "..s.name, Type="Mod", InitialKey1="LeftShift+"..s.key, InitialKey2=""}
    end
    keys[#keys+1]={ID="NR_Quiet", Name="Учиха — созерцание", Type="Mod", InitialKey1="LeftShift+J", InitialKey2=""}
    keys[#keys+1]={ID="NR_Challenge", Name="Учиха — путь к Мангекё", Type="Mod", InitialKey1="LeftShift+M", InitialKey2=""}
    for _,entry in ipairs(extraKeys) do
        keys[#keys+1]={ID=entry[1],Name="Учиха — "..entry[3],Type="Mod",InitialKey1="LeftShift+"..entry[2],InitialKey2=""}
    end
    for _,entry in ipairs({{"Pair","F","Создать семью"},{"Book","N","Семейная книга"},
        {"Next","E","Следующая семья"},{"Tree","Q","Родословная"}}) do
        keys[#keys+1]={ID="NR_Family"..entry[1],Name="Учиха — "..entry[3],Type="Mod",InitialKey1="LeftShift+"..entry[2],InitialKey2=""}
    end
    for _,entry in ipairs({{"Choose","LeftShift+W","Выбрать ученика или основать клан"},
        {"Card","LeftShift+A","Карта наследия"},{"Basic","LeftControl+K","Основной приём"},
        {"Advanced","LeftControl+L","Старший приём"},{"Mix","LeftControl+B","Сочетание кланов"}}) do
        keys[#keys+1]={ID="NR_Clan"..entry[1],Name="Кланы — "..entry[3],Type="Mod",InitialKey1=entry[2],InitialKey2=""}
    end
    for _,entry in ipairs({{"Choose","E","Выбор ученика и обучение"},{"Card","R","Круг стихий"},
        {"First","G","Основная стихия"},{"Second","H","Вторая стихия"},{"Mix","J","Совместная техника"}}) do
        keys[#keys+1]={ID="NR_Element"..entry[1],Name="Стихии — "..entry[3],Type="Mod",InitialKey1="LeftControl+"..entry[2],InitialKey2=""}
    end
    for _,entry in ipairs({{"Menu","M","Пути и испытание"},{"Switch","O","Сменить режим глаз"},{"Card","P","Карта пробуждения"}}) do
        keys[#keys+1]={ID="NR_Rinne"..entry[1],Name="Риннеган — "..entry[3],Type="Mod",InitialKey1="LeftControl+"..entry[2],InitialKey2=""}
    end
    local paths=GameMain:GetMod("NR_Paths")
    keys[#keys+1]={ID="NR_PathMenu",Name="Риннеган — боевые пути",Type="Mod",InitialKey1="LeftControl+T",InitialKey2=""}
    keys[#keys+1]={ID="NR_PathCard",Name="Риннеган — карта техник",Type="Mod",InitialKey1="LeftControl+Y",InitialKey2=""}
    for i,k in ipairs(paths.order) do
        keys[#keys+1]={ID="NR_Path"..i,Name="Риннеган — "..paths.skills[k].name,Type="Mod",InitialKey1=paths:Hotkey(i),InitialKey2=""}
    end
    keys[#keys+1]={ID="NR_PathSouls",Name="Риннеган — Человек и Прета",Type="Mod",InitialKey1="LeftControl+U",InitialKey2=""}
    keys[#keys+1]={ID="NR_PathAnimals",Name="Риннеган — карта призыва",Type="Mod",InitialKey1="LeftControl+I",InitialKey2=""}
    keys[#keys+1]={ID="NR_PathRecall",Name="Риннеган — отозвать духа",Type="Mod",InitialKey1="LeftControl+D",InitialKey2=""}
    keys[#keys+1]={ID="NR_PathNaraka",Name="Риннеган — Путь Нараки",Type="Mod",InitialKey1="LeftControl+N",InitialKey2=""}
    for _,entry in ipairs({{"Outer","Z","Управление телами"},{"Links","Q","Карта шести тел"},{"LinkToggle","X","Включить или отключить тела"}}) do
        keys[#keys+1]={ID="NR_Path"..entry[1],Name="Внешний путь — "..entry[3],Type="Mod",InitialKey1="LeftControl+"..entry[2],InitialKey2=""}
    end
    for i,entry in ipairs({{"First","Первая техника"},{"Second","Вторая техника"},{"Card","Карта личных техник"},{"Menu","Личные техники"}}) do
        keys[#keys+1]={ID="NR_PathPersonal"..entry[1],Name="Риннеган — "..entry[2],Type="Mod",InitialKey1="LeftShift+F"..(8+i),InitialKey2=""}
    end
    keys[#keys+1]={ID="NR_KarmaEye",Name="Кокуган — открыть или закрыть",Type="Mod",InitialKey1="LeftAlt+Z",InitialKey2=""}
    keys[#keys+1]={ID="NR_KarmaSmall",Name="Кокуган — Сукунахикона",Type="Mod",InitialKey1="LeftAlt+X",InitialKey2=""}
    keys[#keys+1]={ID="NR_KarmaRods",Name="Кокуган — чёрные стержни",Type="Mod",InitialKey1="LeftAlt+C",InitialKey2=""}
    keys[#keys+1]={ID="NR_MoonGate",Name="Ооцуцуки — Лунные врата",Type="Mod",InitialKey1="LeftControl+F",InitialKey2=""}
    keys[#keys+1]={ID="NR_RaidMenu",Name="Вражеские додзюцу — бой и шансы",Type="Mod",InitialKey1="LeftControl+W",InitialKey2=""}
    keys[#keys+1]={ID="NR_ClanCloak",Name="Тенсейган — лунный покров",Type="Mod",InitialKey1="LeftAlt+Q",InitialKey2=""}
    keys[#keys+1]={ID="NR_ClanWard",Name="Тенсейган — сферическая защита",Type="Mod",InitialKey1="LeftAlt+E",InitialKey2=""}
    keys[#keys+1]={ID="NR_ClanGuard",Name="Тенсейган — Лунный страж",Type="Mod",InitialKey1="LeftAlt+G",InitialKey2=""}
    keys[#keys+1]={ID="NR_ClanGold",Name="Тенсейган — Золотое колесо",Type="Mod",InitialKey1="LeftAlt+T",InitialKey2=""}
    keys[#keys+1]={ID="NR_ClanWheel",Name="Тенсейган — Серебряное колесо",Type="Mod",InitialKey1="LeftAlt+R",InitialKey2=""}
    return keys
end
function mod:Found(npc)
    if not valid(npc) then return end
    local C=clans()
    if self.founder==npc.ID then
        self.focus=npc.ID
        register(npc)
        return tell(npc,"Этот ученик уже основал клан Учиха. Первый закон повторно не открывается.")
    end
    local allowed,why=C:CanFound(npc,"Uchiha")
    if not allowed then return tell(npc,why) end
    local h=npc.LuaHelper
    if not h:CheckFeature(blood) then npc.PropertyMgr:AddFeature(blood) end
    if not h:CheckFeature(blood) then
        return tell(npc,"Не удалось добавить черту клана. Проверьте NR_Clan.xml.")
    end
    self.founder,self.focus=npc.ID,npc.ID
    GameMain:GetMod("NR_Laws"):OnFounded(npc,"Uchiha")
    family():KnownBlood(npc)
    register(npc)
    h:UnLockGong("NR_Ember")
    tell(npc,"[NAME] хранит печать Учиха. Проверьте Путь тлеющей печати при повышении внешнего ученика.\nЗаписано право секты на «Алое отражение» (подключение закона в разработке).")
end

function mod:Awaken(n)
    local prior=self.people[n.ID]
    if prior and prior.iris and prior.iris.borrowed then
        self.focus=n.ID
        return self:Status(n,prior)
    end
    if not n.LuaHelper:CheckFeature(blood) and not clans():HasNew(n) and directKin(n) then
        n.PropertyMgr:AddFeature(blood)
    end
    if not n.LuaHelper:CheckFeature(blood) then
        return tell(n,"Нужна кровь Учиха или прямое родство с основателем по записям секты.")
    end
    family():KnownBlood(n)
    local p=register(n)
    self.focus=n.ID
    if tier(n)>0 then return self:Status(n,p) end
    n.PropertyMgr:AddFeature(eyes[1])
    if tier(n)==1 then
        tell(n,"[NAME] пробуждает Шаринган. Левый Shift + O включает глаза, Shift + P показывает мастерство.")
    end
end

local function cost(k,p)
    if k==4 and rinne():Mode(p) then return rinne():Cost(p.rinne) end
    if k==4 and p.rinne and p.rinne.tomoe then return costs[p.rinne.tomoe]*(1-0.2*p.mastery/100) end
    return (k==4 and iris():Expense(p) or costs[k])*(1-0.2*p.mastery/100)
end
function mod:Toggle(n,p)
    if not p.active and p.karma and p.karma.active then return tell(n,"Сначала закрой Кокуган.") end
    local k=tier(n)
    if k==0 then return tell(n,"Сначала пробудите Шаринган через Shift + I.") end
    if k==4 and not iris():Usable(iris():Ensure(n,p)) then return tell(n,"Зрение недоступно.") end
    if not p.active and p.iris and p.iris.ring then
        local r=p.rinne
        if r.lock>0 then return tell(n,"Повязка · осталось "..math.ceil(r.lock).." с.") end
        if not (r.tomoe or (r.other and iris():Sees(p.iris[r.other]))) then r.selected=true end
    end
    if not p.active and n.LingV<cost(k,p) then return tell(n,"Недостаточно ци.") end
    syncGaze(n,p,p.active and 0 or k)
    p.lastQi=nil
    if p.active then
        rinne():Interrupt(n,p)
        interrupted(n,p)
        if k==4 then iris():Activation(n,p) else art():Flash(n,"awake",2) end
    end
    p.fault=nil
    if p.iris and p.iris.ring then
        return tell(n,rinne():Active(p) and "Повязка снята · Риннеган активен." or "Риннеган под повязкой.")
    end
    tell(n,p.active and "[NAME] активирует глаза. Началась тренировка." or "[NAME] отключает глаза.")
end
-- Query the native modifier rather than keeping a second duration timer.
local function addIllusions(lines)
    local list=ThingMgr.NpcList
    if not list then return end
    for i=0,list.Count-1 do
        local target=list[i]
        if target and target.IsAlive and target.LuaHelper and target.LuaHelper.GetModifierStack
            and target.LuaHelper:GetModifierStack("NR_FalseBeat")>0 then
            lines[#lines+1]="Ложный такт · "..iris():Name(target).." · техники заблокированы"
        end
    end
end
function mod:Status(n,p)
    local k=tier(n)
    local nature=p.elements and (elementUI():Practice(p.elements).." · Ctrl + R")
    if k==0 and p.clan then return tell(n,clanUI():Report(n,p)..(nature and ("\n"..nature) or "")) end
    if k==0 and nature then return tell(n,nature) end
    if k==0 then return tell(n,"Глаза ещё не пробуждены. Левый Shift + I.") end
    if k==4 then iris():Ensure(n,p) end
    local label=rinne():Mode(p) and "Риннеган" or p.rinne and p.rinne.partner or k==4 and "Мангекё" or ("Шаринган · "..k.." томоэ")
    local lines={string.format("[NAME] · %s · %s · мастерство %.1f%% · расход %.2f ци/с",
        label,p.active and "активен" or "выключен",p.mastery,p.active and cost(k,p) or 0)}
    addIllusions(lines)
    local member=family():Person(n.ID)
    if p.clan then lines[#lines+1]=clanUI():Practice(p.clan).." · Shift + A" end
    if nature then lines[#lines+1]=nature end
    if p.rinne then lines[#lines+1]=GameMain:GetMod("NR_RinneBook"):Status(p.rinne).." · Ctrl + P"
    elseif p.iris and p.iris.eternal then lines[#lines+1]="Пути Риннегана · Ctrl + M" end
    if member and member.home then
        lines[#lines+1]="Поколение "..member.gen.." · "..family():Label(member).." · семья №"..member.home
    end
    if k==3 then
        lines[#lines+1]=calmProgress(n,p)
        lines[#lines+1]=string.format("Травма %d/100 · созерцание %s · Shift + J",p.trauma,p.quiet and "вкл." or "выкл.")
        if p.trial~=nil then
            lines[#lines+1]=p.trial>0 and ("Тишина · осталось "..math.ceil(p.trial).." с") or "Вторая луна · Shift + M"
        elseif p.trauma>=100 or ready(n,p) then
            lines[#lines+1]="Путь пробуждения · Shift + M"
        end
        if not self.deaths or p.bondsAvailable==false then
            lines[#lines+1]="Сведения об утрате недоступны. Проверьте связи и журнал."
        else
            local count=0
            for id in pairs(p.bonds) do if not p.seen[id] then count=count+1 end end
            lines[#lines+1]="Распознано близких связей · "..count
        end
    elseif k==4 then
        if not rinne():Mode(p) then
            lines[#lines+1]=p.iris and p.iris.eternal and "Вечный Мангекё" or p.iris and p.iris.borrowed and "Пересадка" or p.path=="loss" and "Путь утраты" or "Путь просветления"
        end
        lines[#lines+1]=iris():Status(n,p)
        if p.quiet then lines[#lines+1]="Созерцание включено" end
        if p.grief>0 then lines[#lines+1]="Эхо утраты · осталось дней "..math.ceil(p.grief) end
    end
    for i,s in ipairs(spells) do
        if k>=s.tier then
            local progress=string.format("%.1f%%",p.study[i])
            if n.LuaHelper:IsLearnedEsoteric(s.manual) then progress="изучено"
            elseif p.study[i]>=100 then progress="нужна ступень "..s.level.." или повторная проверка" end
            lines[#lines+1]="Shift + "..s.key.." · "..s.name.." · "..progress
        end
    end
    if k>=2 then
        local d=p.duel
        if d then
            lines[#lines+1]=string.format("Наблюдение ×%.1f · осталось %d с до потери контакта",
                1+math.min(d.seconds/60,2),math.ceil(d.left))
        elseif not self.events then
            lines[#lines+1]="События боя недоступны. Проверьте журнал."
        elseif not fighting(n) then
            lines[#lines+1]="Вне боя продолжается осмысление замеченных техник."
        else
            lines[#lines+1]="Нет контакта. Дождитесь попадания противника."
        end
    end
    tell(n,table.concat(lines,"\n"))
end

function mod:Train(target)
    local n=selected()
    local k=tier(n)
    if k==0 or not self.people[n.ID].active then return tell(target,"Носителю нужен активный Шаринган.") end
    if target.ID==n.ID then return tell(target,"Выберите другого ученика.") end
    if n.LingV<25 then return tell(n,"Для тренировки нужно 25 ци.") end
    if target.LuaHelper:CheckFeature(blood) then
        local resistance=({0,10,25,35,55})[tier(target)+1]
        if resistance>0 and math.random(100)<=resistance then
            mod:Spend(n,25)
            return tell(target,"[NAME] распознаёт иллюзию.")
        end
    end
    if target.LuaHelper:AddModifier("NR_FalseBeat") then
        mod:Spend(n,25)
        pcall(function() art():Flash(target,"illusion",1) end)
        tell(target, "[NAME] попадает под действие гендзюцу «Ложный такт». Техники заблокированы на 15 с.")
    end
end

-- A hit identifies the opponent. Only an exact vanilla skill ID counts automatically.
-- Some ACS builds may omit it. In that case the player identifies the witnessed cast.
local function skillOf(objs)
    for _,index in ipairs({0,1,3,4}) do
        local ok, item=pcall(function() return objs[index] end)
        if ok and item~=nil then
            local name
            if type(item)=="string" then name=item
            elseif type(item)=="userdata" or type(item)=="table" then
                local found,value=pcall(function() return item.Name end)
                if found then name=value end
            end
            for i,s in ipairs(spells) do if name==s.skill then return i end end
        end
    end
end

local function copyTier(n,p)
    local r=p.rinne
    return (r and r.tomoe and not rinne():Mode(p)) and r.tomoe or tier(n)
end
local function observe(n,p,i,confirmed)
    local d,s=p.duel,spells[i]
    if not d or not p.active or copyTier(n,p)<s.tier or not n.FightBody.IsFighting then
        if confirmed then tell(n,"Нужны активные глаза нужной стадии и недавнее попадание врага в бою.") end
        return
    end
    if n.LuaHelper:IsLearnedEsoteric(s.manual) or p.study[i]>=100 then
        if confirmed then mod:Status(n,p) end
        return
    end
    if confirmed then
        local enemy=ThingMgr:FindThingByID(d.id)
        if not enemy or not enemy.IsAlive or enemy.Camp~=g_emFightCamp.Enemy or not enemy.LuaHelper
            or not enemy.LuaHelper:IsLearnedEsoteric(s.manual) then
            return tell(n,"У последнего противника не подтверждено знание техники «"..s.name.."».")
        end
    end
    if not d.seen[i] then
        d.seen[i]=true
        if p.study[i]==0 then p.study[i]=1 end
        tell(n,"Замечена техника «"..s.name.."». Наблюдение ускоряет изучение.")
    end
end
local function hit(_,victim,objs)
    local p=victim and mod.people[victim.ID]
    local enemy=objs and objs[2]
    if victim and victim.ID and mod.scarlet and mod.scarlet["p"..victim.ID] then
        local i=skillOf(objs)
        local mirror=p and p.active and p.iris and (p.iris.mirror or 0)>0 and tier(victim)==4
        GameMain:GetMod("NR_Scarlet"):Hit(victim,enemy,i and spells[i].skill,mirror)
    end
    if not p then return end
    local k=tier(victim)
    if k<2 then return end
    local i=skillOf(objs)
    if p.rinne and p.rinne.personal and p.rinne.personal.mirror then
        GameMain:GetMod("NR_Personal"):Hit(victim,p,enemy,i)
    end
    if p.rinne and p.rinne.paths and p.rinne.paths.guard then
        GameMain:GetMod("NR_Souls"):Hit(victim,p,enemy,i)
    end
    if not enemy or enemy.Camp~=g_emFightCamp.Enemy or not enemy.ID then return end
    if k==3 then
        p.defending=p.defending or 0
        interrupted(victim,p)
    end
    if not p.active then return end
    if k==4 then
        duel():Hit(victim,p,enemy)
        local s=p.rinne and p.rinne.paths
        if s and s.outer then GameMain:GetMod("NR_Outer"):Hit(s.outer) end
    end
    if not p.duel or p.duel.id~=enemy.ID then
        p.duel={id=enemy.ID, seen={}, seconds=0}
    end
    p.duel.left=15
    if i then
        observe(victim,p,i,false)
    elseif not mod.sampledHit then
        -- Log field types once so a build without skill IDs can be diagnosed.
        local sample={}
        for _,index in ipairs({0,1,2,3,4}) do
            local ok,value=pcall(function() return objs[index] end)
            if ok and value~=nil then
                local named,kind=pcall(function() return value:GetType().Name end)
                sample[#sample+1]=index.."="..(named and tostring(kind) or type(value))
            end
        end
        log("FightBodyBeHit ["..table.concat(sample,", ").."]")
        mod.sampledHit=true
    end
end
local function handleHit(...)
    local ok,err=pcall(hit,...)
    if not ok and not mod.hitWarned then mod.hitWarned=true log("hit: "..tostring(err)) end
end
local function subscribe(event,fn,id)
    local ok,result=pcall(function()
        local events=GameMain:GetMod("_Event")
        events:RegisterEvent(g_emEvent[event],fn,id)
        return events
    end)
    if ok then return result end
    log(event..": "..tostring(result))
end
function mod:OnEnter()
    self.events=self.events or subscribe("FightBodyBeHit",handleHit,"NR_Sharingan")
    self.deaths=self.deaths or subscribe("NpcDeath",handleDeath,"NR_Loss")
end
function mod:OnLeave()
    self.elementRequest=nil
    if self.events then
        pcall(function() self.events:UnRegisterEvent(g_emEvent.FightBodyBeHit,"NR_Sharingan") end)
        self.events=nil
    end
    if self.deaths then
        pcall(function() self.deaths:UnRegisterEvent(g_emEvent.NpcDeath,"NR_Loss") end)
        self.deaths=nil
    end
    self.hitWarned,self.sampledHit,self.relationWarned=nil,nil,nil
    self:OnLoad(nil)
end

local function complete(n,person,i)
    local s=spells[i]
    if n.LuaHelper:IsLearnedEsoteric(s.manual) then return true end
    if n.LuaHelper:GetGLevel()<s.level then return false end
    n.LuaHelper:LearnEsoteric(s.manual,true)
    if n.LuaHelper:IsLearnedEsoteric(s.manual) then
        if tier(n)==3 and not person.copies[s.skill] then
            person.copies[s.skill]=true
            gain(n,person,10)
        end
        tell(n,"[NAME] завершает изучение техники «"..s.name.."».")
        return true
    end
    return false
end

local function studyStep(n,person,k,dt,fighting)
    local d=person.duel
    if d then
        local enemy=ThingMgr:FindThingByID(d.id)
        if not fighting or not person.active or not enemy or not enemy.IsAlive or enemy.Camp~=g_emFightCamp.Enemy then
            person.duel,d=nil,nil
        else
            d.seconds=d.seconds+math.min(dt,d.left)
        end
    end
    for i,s in ipairs(spells) do
        local p=person.study[i]
        if p>0 and p<100 and k>=s.tier then
            local gain=0
            if d and d.seen[i] then
                gain=math.min(dt,d.left)*100/s.time*(1+math.min(d.seconds/60,2))
            elseif not fighting then
                gain=dt*100/((DAY_SECOND or 600)*(i+1))
            end
            local speed=k==4 and 1.15 or k==3 and 1.10 or 1.05
            if rinne():Active(person) then speed=1+rinne().levels[person.rinne.stage].copy/100 end
            p=math.min(100,p+gain*speed)
            person.study[i]=p
            if p==100 and n.LuaHelper:GetGLevel()<s.level then
                tell(n,"Техника «"..s.name.."» понята. Для освоения нужна ступень "..s.level..".")
            end
        end
        if p==100 and k>=s.tier and person.retry[i]~=false then
            person.retry[i]=(person.retry[i] or 0)-dt
            if person.retry[i]<=0 then
                person.retry[i]=30
                local ok,done=pcall(complete,n,person,i)
                if ok and done then person.retry[i]=false
                elseif not ok then log("learn: "..tostring(done)) person.retry[i]=false end
            end
        end
    end
    if d then
        d.left=d.left-dt
        if d.left<=0 then person.duel=nil end
    end
end

local function advance(n,p,k)
    n.PropertyMgr:AddFeature(eyes[k+1])
    if not n.LuaHelper:CheckFeature(eyes[k+1]) then error("Cannot unlock tier "..(k+1)) end
    n.PropertyMgr:RemoveFeature(eyes[k])
    p.mastery=0
    syncGaze(n,p,k+1)
    if k==2 then
        p.highest=n.LuaHelper:GetGLevel()
        p.lastDate=calendar()
        updateBonds(n,p)
        tell(n,"[NAME] пробуждает три томоэ. Shift + J включает созерцание, Shift + M открывает путь к Мангекё.")
    else
        tell(n,"[NAME] замечает ещё одну деталь в движении противника. Томоэ — "..(k+1)..".")
    end
end
local function step(p,dt)
    if p.rinne and p.rinne.tensei then GameMain:GetMod("NR_Tensei"):Tick(p,dt) end
    local n=ThingMgr:FindThingByID(p.id)
    if p.clan and p.clan.shrine then
        local S=GameMain:GetMod("NR_Shrine")
        local ok,err=pcall(S.Tick,S,n,p,dt)
        if not ok then
            local t=p.clan.shrine
            t.job=nil
            if t.mantle and t.mantle.active then
                local L=GameMain:GetMod("NR_Lunar")
                pcall(L.Drop,L,n,p)
            end
            if not t.warned then log("shrine · "..tostring(err)) t.warned=true end
        end
    end
    if not valid(n) then
        p.duel,p.defending=nil,nil
        p.lastQi=nil
        if p.rinne and p.rinne.personal then GameMain:GetMod("NR_Personal"):Stop(p) end
        if not n and p.rinne and p.rinne.paths then
            GameMain:GetMod("NR_Paths"):Stop(nil,p.rinne.paths)
            local links=p.rinne.paths.outer
            if links then GameMain:GetMod("NR_Outer"):Stop(nil,links) end
            art():EndSpirit(p.id)
            p.clean=true -- reconcile temporary features when the owner returns
        end
        if n and p.active then syncGaze(n,p,0) end
        art():EndArmor(p.id)
        return
    end
    local k=tier(n)
    if p.clan then clans():Tick(n,p,dt) end
    if p.elements then elements():Tick(n,p,dt) end
    if k==4 then iris():Ensure(n,p) end
    if p.grief>0 then
        p.grief=math.max(0,p.grief-daysSince(p,dt))
        if p.grief<0.000001 then
            p.grief=0
            tell(n,"[NAME] снова спокойно встречает утро. Эхо утраты рассеялось.")
        end
        syncGrief(n,p)
    elseif p.clean then syncGrief(n,p) end
    if k==0 then
        if p.active or p.clean then syncGaze(n,p,0) p.clean=false end
        return
    end
    if p.clean then syncGaze(n,p,p.active and k or 0) p.clean=false end
    local battle=fighting(n)
    if k==3 then trackPath(n,p,dt) end
    if k==4 and p.rinne then rinne():Tick(n,p,dt) end
    if k==4 and rinne():Active(p) then
        rinne():Upkeep(n,p,dt)
    elseif p.active then
        local amount=cost(k,p)*dt
        if n.LingV<amount then
            syncGaze(n,p,0)
            tell(n,"Недостаточно ци. Шаринган отключён.")
        else
            mod:Spend(n,amount)
            local period=battle and battleTime[k] or days[k]*(DAY_SECOND or 600)
            p.mastery=math.min(100,p.mastery+100*dt/period)
            if p.mastery>=100 and k<3 then advance(n,p,k) k=k+1 end
        end
    end
    if k==4 and p.iris then
        if p.rinne and p.rinne.stage>0 then GameMain:GetMod("NR_Personal"):Tick(n,p,dt) end
        if p.rinne and p.rinne.paths then GameMain:GetMod("NR_Paths"):Tick(n,p,dt) end
        if p.counter then duel():Counter(n,p) end
        iris():Update(n,p,dt)
    end
    if k>=2 then studyStep(n,p,copyTier(n,p),dt,battle) end
    p.lastQi=rinne():Active(p) and n.LingV or nil
    p.pretaQi=p.rinne and p.rinne.paths and p.rinne.paths.guard and p.lastQi or nil
end
local function advanceWorld(self,dt)
    if not dt or dt<=0 then return end
    for id,p in pairs(self.people) do
        local t=p.clan and p.clan.shrine
        local s=t and t.mantle
        if s and (s.golden or (s.goldCD or 0)>0) then
            local L=GameMain:GetMod("NR_Lunar")
            local ok,err=pcall(L.GoldFrame,L,ThingMgr:FindThingByID(id),p,s,dt)
            if not ok then
                L:CancelGold(p,s)
                log("gold: "..tostring(err))
            end
        end
        local g=p.rinne and p.rinne.personal
        if g and g.shadows then
            local personal=GameMain:GetMod("NR_Personal")
            local ok,err=pcall(personal.Frame,personal,ThingMgr:FindThingByID(id),p,dt)
            if not ok then g.shadows=nil log("limbo: "..tostring(err)) end
        end
    end
    self.elapsed=self.elapsed+dt
    -- Match the spell deadline tolerance. Ten 0.1 s updates may total
    -- 0.9999999999999999. Upkeep must still precede a hit at that instant.
    if self.elapsed<1-1e-7 then return end
    local seconds=math.floor(self.elapsed+1e-7)
    self.elapsed=math.max(0,self.elapsed-seconds)
    local raids=GameMain:GetMod("NR_Raid")
    local good,why=pcall(raids.Tick,raids,self.raid,seconds)
    if not good then raids:Warn(why) end
    if self.family.count>0 then family():Tick(seconds,calendar()) end
    if self.moon.trial then
        local H=GameMain:GetMod("NR_Heir")
        local ok,err=pcall(H.Tick,H,seconds)
        if not ok then
            log("heir · "..tostring(err))
            pcall(H.Stop,H,self.moon.trial,"Ошибка ACS. Проверь журнал.")
        end
    end
    if self.moon.phase=="quiet" or self.moon.phase=="refuge" then
        local moon=GameMain:GetMod("NR_Moon")
        local ok,err=pcall(moon.Tick,moon,self.moon,seconds,calendar())
        if not ok and not self.moonWarn then self.moonWarn=true log("moon · "..tostring(err)) end
    end
    if next(self.burns) then
        local ok,err=pcall(duel().StepBurns,duel(),seconds)
        if not ok then
            self.burns={}
            log("fire: "..tostring(err))
        end
    end
    for id,p in pairs(self.people) do
        if not p.fault then
            local ok,err=pcall(step,p,seconds)
            if not ok then
                p.fault=true
                log("step "..id..": "..tostring(err))
                pcall(function() syncGaze(ThingMgr:FindThingByID(id),p,0) end)
            end
        end
    end
end

function mod:OnStep(dt)
    if not dt or dt<=0 then return end
    if next(self.scarlet) then
        local S=GameMain:GetMod("NR_Scarlet")
        local ok,err=pcall(S.Tick,S,dt)
        if not ok and not self.scarletWarn then self.scarletWarn=true log("scarlet: "..tostring(err)) end
    end
    if self.moon.vessel then
        local K=GameMain:GetMod("NR_Karma")
        local ok,err=pcall(K.Frame,K,self,dt)
        if not ok then
            local owner=self.people[self.moon.vessel]
            if owner and owner.karma then owner.karma.active=false end
            if not self.karmaWarn then self.karmaWarn=true log("karma: "..tostring(err)) end
        end
    end
    local active
    for _,p in pairs(self.people) do
        local t=p.clan and p.clan.shrine
        local s=t and t.mantle
        if s then
            if (s.guardCD or 0)>0 then
                s.guardCD=s.guardCD-dt
                if s.guardCD<1e-7 then s.guardCD=0 end
            end
            if s.guardian then
                active=active or {}
                active[#active+1]={p=p,s=s}
            end
        end
    end
    local flow=GameMain:GetMod("NR_CrimsonFlow")
    local function stepFlow(span)
        local ok,err=pcall(flow.Tick,flow,span)
        if not ok then
            for _,state in pairs(self.crimson) do state.channel=nil end
            if not self.crimsonWarn then self.crimsonWarn=true log("crimson: "..tostring(err)) end
        end
    end
    if not active and not flow:NextDue() then
        advanceWorld(self,dt)
        stepFlow(dt)
        return
    end
    active=active or {}
    table.sort(active,function(a,b) return a.p.id<b.p.id end)
    local L=GameMain:GetMod("NR_Lunar")
    while dt>0 do
        local part=math.min(dt,flow:NextDue() or dt)
        for _,entry in ipairs(active) do
            local g=entry.s.guardian
            if g then part=math.min(part,math.max(1e-7,math.min(g.left,g.nextHit))) end
        end
        advanceWorld(self,part)
        stepFlow(part)
        for _,entry in ipairs(active) do
            local p,s=entry.p,entry.s
            if s.guardian then
                local ok,err=pcall(L.GuardFrame,L,ThingMgr:FindThingByID(p.id),p,s,part)
                if not ok then
                    L:EndGuard(p,s)
                    log("guardian: "..tostring(err))
                end
            end
        end
        dt=dt-part
    end
end

local shortcuts = {
    NR_Toggle=mod.Toggle, NR_Status=mod.Status,
    NR_Treat=function(_,n,p) clinic():Treat(n,p) end,
    NR_Quiet=mod.Contemplate, NR_Challenge=mod.Challenge
}
local actions = {
    NR_Found = {"Выберите основателя клана Учиха", mod.Found},
    NR_Awaken = {"Выбери носителя или кровного родственника основателя", mod.Awaken},
    NR_Train = {"Выберите второго ученика как цель иллюзии", mod.Train},
    NR_Doctor = {"Врач · медицина 6+ · мазь за 300 ци", function(_,n) clinic():Doctor(n) end},
    NR_Offer = {"Кому передать или завещать глаза?", function(_,n) clinic():Offer(n) end},
    NR_Inherit = {"Кто примет наследство?", function(_,n) clinic():Inherit(n) end}
}

for _,entry in ipairs(extraKeys) do
    local id=entry[1]
    if not actions[id] and not shortcuts[id] then
        shortcuts[id]=function(_,n,p) iris():Shortcut(id,n,p) end
    end
end
function mod:OnHotKey(id, state)
    if state~="down" then return end
    if type(id)~="string" then return end
    self.pathRequest=nil
    self.ringRequest=nil
    self.raidRequest=nil
    self.moonRequest=nil
    if id=="NR_KarmaEye" or id=="NR_KarmaSmall" or id=="NR_KarmaRods" then
        local n=self.focus and ThingMgr:FindThingByID(self.focus)
        if not n or not n.IsAlive or self.focus~=self.moon.vessel then
            return WorldLua:ShowMsgBox("Выбери носителя через Лунные врата или панель додзюцу.","Кокуган")
        end
        local K=GameMain:GetMod("NR_Karma")
        local ok,err=pcall(K.Use,K,n,self.people[n.ID],id:sub(4))
        if not ok then log("karma menu: "..tostring(err)) end
        return
    end
    if id=="NR_MoonGate" then
        local ui=GameMain:GetMod("NR_MoonBook")
        local ok,err=pcall(ui.Open,ui)
        if not ok then log("moon menu · "..tostring(err)) end
        return
    end
    if id=="NR_RaidMenu" then
        local book=GameMain:GetMod("NR_RaidBook")
        local ok,err=pcall(book.Open,book)
        if not ok then log("raid menu: "..tostring(err)) end
        return
    end
    if id:match("^NR_Path") then
        local ui=GameMain:GetMod("NR_PathBook")
        local ok,err=pcall(ui.Key,ui,id)
        if not ok then log("path menu: "..tostring(err)) end
        return
    end
    if id:match("^NR_Rinne") then
        local ui=GameMain:GetMod("NR_RinneBook")
        local ok,err=pcall(ui.Key,ui,id)
        if not ok then log("rinne menu: "..tostring(err)) end
        return
    end
    if id:match("^NR_Element") then
        local ok,err=pcall(elementUI().Key,elementUI(),id)
        if not ok then log("element menu: "..tostring(err)) end
        return
    end
    if id:match("^NR_Clan") then
        local ok,err=pcall(clanUI().Key,clanUI(),id)
        if not ok then log("clan menu: "..tostring(err)) end
        return
    end
    if id:match("^NR_Family") then
        local ok,err=pcall(houseUI().Key,houseUI(),id)
        if not ok then log("family menu: "..tostring(err)) end
        return
    end
    if id=="NR_Card" and art().panel then return art():Close() end
    local index=tonumber(id:match("^NR_Observe(%d+)$"))
    if shortcuts[id] or (index and spells[index]) then
        local ok,err=pcall(function()
            local n=selected()
            if not valid(n) then return log("Сначала выберите носителя на карте через Shift + I.") end
            local p=self.people[n.ID]
            if shortcuts[id] then shortcuts[id](self,n,p)
            else observe(n,p,index,true) end
        end)
        if not ok then log("hotkey: "..tostring(err)) end
        return
    end
    local action = actions[id]
    if not action then return end
    local ok, err = pcall(function()
        CS.Wnd_SelectNpc.Instance:Select(
            WorldLua:GetSelectNpcCallback(function(result)
                if result == nil or result.Count == 0 then return end
                local success, problem = pcall(function()
                    local npc = ThingMgr:FindThingByID(result[0])
                    if valid(npc) then action[2](self, npc)
                    elseif npc and family():Minor(npc.ID) then tell(npc,"Сначала дождись совершеннолетия в 18 лет.") end
                end)
                if not success then log(id .. " callback: " .. tostring(problem)) end
            end),
            g_emNpcRank.Disciple, 1, 1, nil, nil, XT(action[1]))
    end)
    if not ok then log(id .. " picker: " .. tostring(err)) end
end
