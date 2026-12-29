local mod = GameMain:NewMod("NarutoUniverse")
local blood = "NR_Blood_Uchiha"
local eyes = {"NR_Eye_Sharingan_1", "NR_Eye_Sharingan_2", "NR_Eye_Sharingan_3"}
local gaze = {"NR_Gaze_1", "NR_Gaze_2", "NR_Gaze_3"}
local costs = {1, 2, 3}
local days = {2, 5, 8}
local battleTime = {100, 250, 400}
-- Only the three specific vanilla manuals below are eligible.
local spells = {
    {skill="DamageSkill_1", manual="FightSkillEsoterica_1", name="Удар ци", tier=2, level=1, key="Z", time=120},
    {skill="DamageSkill_2", manual="FightSkillEsoterica_2", name="Пламя", tier=2, level=4, key="X", time=180},
    {skill="DamageSkill_3", manual="FightSkillEsoterica_3", name="Золотая молния", tier=3, level=7, key="C", time=240}
}
local function log(s) print("[NarutoUniverse] " .. tostring(s)) end
local function valid(npc)
    return npc and npc.IsAlive and npc.IsDisciple and npc.Camp == g_emFightCamp.Player
end
local function tell(npc, message)
    log(message)
    npc.LuaHelper:AddMsg(message)
end
local function founder()
    return mod.founder and ThingMgr:FindThingByID(mod.founder)
end
local function tier(n)
    if not valid(n) or not n.LuaHelper:CheckFeature(blood) then return 0 end
    for i=3,1,-1 do
        if n.LuaHelper:CheckFeature(eyes[i]) then return i end
    end
    return 0
end
local function syncGaze(n, wanted)
    for i, id in ipairs(gaze) do
        if i ~= wanted and n.LuaHelper:CheckFeature(id) then n.PropertyMgr:RemoveFeature(id) end
    end
    if wanted > 0 and not n.LuaHelper:CheckFeature(gaze[wanted]) then
        n.PropertyMgr:AddFeature(gaze[wanted])
    end
    mod.active = wanted > 0 and n.LuaHelper:CheckFeature(gaze[wanted])
    if not mod.active then mod.duel = nil end
end

-- Preserve the original founder ID. Active bonuses are mirrored in the NPC's features.
-- No live NPC references, combat timers or callback objects in saves.
function mod:OnLoad(data)
    data = data or {}
    self.founder = data.founder
    self.active = data.active == true
    self.mastery = tonumber(data.mastery) or 0
    self.study = {}
    for i,s in ipairs(spells) do
        self.study[i] = tonumber(data[s.skill]) or 0
    end
    self.clean=true
    self.elapsed, self.duel, self.fault, self.retry = 0, nil, nil, {}
end
function mod:OnInit()
    self:OnLoad(nil)
    log("0.2.0 init")
end
function mod:OnSave()
    local data = {founder=self.founder, active=self.active, mastery=self.mastery}
    for i,s in ipairs(spells) do data[s.skill] = self.study[i] end
    return data
end
function mod:NeedSyncData() return true end
function mod:OnSyncSave() return self:OnSave() end
function mod:OnSyncLoad(data) if data then self:OnLoad(data) end end

function mod:OnSetHotKey()
    local keys = {
        {ID="NR_Found", Name="Учиха — основать клан", Type="Mod", InitialKey1="LeftShift+U", InitialKey2=""},
        {ID="NR_Awaken", Name="Учиха — пробуждение", Type="Mod", InitialKey1="LeftShift+I", InitialKey2=""},
        {ID="NR_Train", Name="Учиха — учебное гендзюцу", Type="Mod", InitialKey1="LeftShift+G", InitialKey2=""},
        {ID="NR_Toggle", Name="Учиха — включить или выключить глаза", Type="Mod", InitialKey1="LeftShift+O", InitialKey2=""},
        {ID="NR_Status", Name="Учиха — прогресс основателя", Type="Mod", InitialKey1="LeftShift+P", InitialKey2=""}
    }
    for i,s in ipairs(spells) do
        keys[#keys+1] = {ID="NR_Observe"..i, Name="Замечено — "..s.name, Type="Mod", InitialKey1="LeftShift+"..s.key, InitialKey2=""}
    end
    return keys
end
function mod:Found(npc)
    if self.founder and self.founder ~= npc.ID then
        return tell(npc, "У клана уже есть основатель. Второму ученику кровь Учиха не передаётся.")
    end
    local h = npc.LuaHelper
    if not h:CheckFeature(blood) then
        npc.PropertyMgr:AddFeature(blood)
    end
    if not h:CheckFeature(blood) then
        return tell(npc, "Не удалось добавить черту клана. Проверьте NR_Clan.xml.")
    end
    self.founder = npc.ID
    -- Repeating the same selection allows retrying a failed law unlock.
    h:UnLockGong("NR_Ember")
    tell(npc, "[NAME] хранит печать Учиха. Проверьте Путь тлеющей печати при повышении внешнего ученика.")
end

function mod:Awaken(npc)
    if self.founder ~= npc.ID or not npc.LuaHelper:CheckFeature(blood) then
        return tell(npc, "Пробуждение доступно только основателю с кровью Учиха.")
    end
    if tier(npc)>0 then return self:Status(npc) end
    npc.PropertyMgr:AddFeature(eyes[1])
    if tier(npc)==1 then
        tell(npc, "Пробуждён Шаринган. Левый Shift + O включает глаза, Shift + P показывает мастерство.")
    end
end

local function cost(k)
    return costs[k] * (1 - 0.2 * mod.mastery / 100)
end
function mod:Toggle(n)
    local k=tier(n)
    if k==0 then return tell(n, "Сначала пробудите Шаринган через Shift + I.") end
    if not self.active and n.LingV < cost(k) then return tell(n, "Недостаточно ци.") end
    syncGaze(n, self.active and 0 or k)
    self.fault=nil
    tell(n, self.active and "Шаринган активен. Началась тренировка." or "Шаринган отключён.")
end
function mod:Status(n)
    local k=tier(n)
    if k==0 then return tell(n,"Глаза ещё не пробуждены. Левый Shift + I.") end
    local lines={string.format("Шаринган · %d томоэ · %s · мастерство %.1f%% · расход %.2f ци/с",
        k,self.active and "активен" or "выключен",self.mastery,self.active and cost(k) or 0)}
    for i,s in ipairs(spells) do
        if k>=s.tier then
            local progress=string.format("%.1f%%",self.study[i])
            if n.LuaHelper:IsLearnedEsoteric(s.manual) then progress="изучено"
            elseif self.study[i]>=100 then progress="нужна ступень "..s.level.." или повторная проверка" end
            lines[#lines+1]="Shift + "..s.key.." · "..s.name.." · "..progress
        end
    end
    if k>=2 then
        local d=self.duel
        if d then
            lines[#lines+1]=string.format("Наблюдение ×%.1f · осталось %d с до потери контакта",
                1+math.min(d.seconds/60,2),math.ceil(d.left))
        elseif not self.events then
            lines[#lines+1]="События боя недоступны. Проверьте журнал."
        elseif not n.FightBody.IsFighting then
            lines[#lines+1]="Вне боя продолжается осмысление замеченных техник."
        else
            lines[#lines+1]="Нет контакта. Дождитесь попадания противника."
        end
    end
    tell(n,table.concat(lines,"\n"))
end

function mod:Train(target)
    local n=founder()
    local k=tier(n)
    if k==0 or not self.active then return tell(target,"Основателю нужен активный Шаринган.") end
    if target.ID==n.ID then return tell(target,"Выберите другого ученика.") end
    if n.LingV<25 then return tell(n,"Для тренировки нужно 25 ци.") end
    if target.LuaHelper:CheckFeature(blood) then
        local resistance=({0,10,25,35})[tier(target)+1]
        if resistance>0 and math.random(100)<=resistance then
            n:AddLing(-25)
            return tell(target,"[NAME] распознаёт иллюзию.")
        end
    end
    if target.LuaHelper:AddModifier("NR_FalseBeat") then
        n:AddLing(-25)
        tell(target, "[NAME] попадает под действие гендзюцу «Ложный такт».")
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

local function observe(n,i,confirmed)
    local d,s=mod.duel,spells[i]
    if not d or not mod.active or tier(n)<s.tier or not n.FightBody.IsFighting then
        if confirmed then tell(n,"Нужны активные глаза нужной стадии и недавнее попадание врага в бою.") end
        return
    end
    if n.LuaHelper:IsLearnedEsoteric(s.manual) or mod.study[i]>=100 then
        if confirmed then mod:Status(n) end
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
        if mod.study[i]==0 then mod.study[i]=1 end
        tell(n,"Замечена техника «"..s.name.."». Наблюдение ускоряет изучение.")
    end
end
local function hit(_,victim,objs)
    if not mod.active or not victim or victim.ID~=mod.founder or tier(victim)<2 then return end
    local enemy=objs and objs[2]
    if not enemy or enemy.Camp~=g_emFightCamp.Enemy or not enemy.ID then return end
    if not mod.duel or mod.duel.id~=enemy.ID then
        mod.duel={id=enemy.ID, seen={}, seconds=0}
    end
    mod.duel.left=15
    local i=skillOf(objs)
    if i then
        observe(victim,i,false)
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
function mod:OnEnter()
    if self.events then return end
    local ok,err=pcall(function()
        local events=GameMain:GetMod("_Event")
        events:RegisterEvent(g_emEvent.FightBodyBeHit,handleHit,"NR_Sharingan")
        self.events=events
    end)
    if not ok then log("FightBodyBeHit: "..tostring(err)) end
end
function mod:OnLeave()
    if self.events then
        pcall(function() self.events:UnRegisterEvent(g_emEvent.FightBodyBeHit,"NR_Sharingan") end)
        self.events=nil
    end
    self.hitWarned,self.sampledHit=nil,nil
    self:OnLoad(nil)
end

local function complete(n,i)
    local s=spells[i]
    if n.LuaHelper:IsLearnedEsoteric(s.manual) then return true end
    if n.LuaHelper:GetGLevel()<s.level then return false end
    n.LuaHelper:LearnEsoteric(s.manual,true)
    if n.LuaHelper:IsLearnedEsoteric(s.manual) then
        tell(n,"[NAME] завершает изучение техники «"..s.name.."».")
        return true
    end
    return false
end

local function studyStep(n,k,dt,fighting)
    local d=mod.duel
    if d then
        local enemy=ThingMgr:FindThingByID(d.id)
        if not fighting or not mod.active or not enemy or not enemy.IsAlive or enemy.Camp~=g_emFightCamp.Enemy then
            mod.duel,d=nil,nil
        else
            d.seconds=d.seconds+math.min(dt,d.left)
        end
    end
    for i,s in ipairs(spells) do
        local p=mod.study[i]
        if p>0 and p<100 and k>=s.tier then
            local gain=0
            if d and d.seen[i] then
                gain=math.min(dt,d.left)*100/s.time*(1+math.min(d.seconds/60,2))
            elseif not fighting then
                gain=dt*100/((DAY_SECOND or 600)*(i+1))
            end
            p=math.min(100,p+gain*(k==3 and 1.10 or 1.05))
            mod.study[i]=p
            if p==100 and n.LuaHelper:GetGLevel()<s.level then
                tell(n,"Техника «"..s.name.."» понята. Для освоения нужна ступень "..s.level..".")
            end
        end
        if p==100 and k>=s.tier and mod.retry[i]~=false then
            mod.retry[i]=(mod.retry[i] or 0)-dt
            if mod.retry[i]<=0 then
                mod.retry[i]=30
                local ok,done=pcall(complete,n,i)
                if ok and done then mod.retry[i]=false
                elseif not ok then log("learn: "..tostring(done)) mod.retry[i]=false end
            end
        end
    end
    if d then
        d.left=d.left-dt
        if d.left<=0 then mod.duel=nil end
    end
end

local function advance(n,k)
    n.PropertyMgr:AddFeature(eyes[k+1])
    if not n.LuaHelper:CheckFeature(eyes[k+1]) then error("Cannot unlock tier "..(k+1)) end
    n.PropertyMgr:RemoveFeature(eyes[k])
    mod.mastery=0
    syncGaze(n,k+1)
    tell(n,"[NAME] замечает ещё одну деталь в движении противника. Томоэ — "..(k+1)..".")
end
local function step(dt)
    local n=founder()
    if not valid(n) then
        mod.duel=nil
        if n and n.IsAlive and mod.active then syncGaze(n,0) end
        return
    end
    local k=tier(n)
    if k==0 then
        if mod.active or mod.clean then syncGaze(n,0) mod.clean=false end
        return
    end
    if mod.clean then syncGaze(n,mod.active and k or 0) mod.clean=false end
    local fighting=n.FightBody and n.FightBody.IsFighting
    if mod.active then
        local amount=cost(k)*dt
        if n.LingV<amount then
            syncGaze(n,0)
            tell(n,"Недостаточно ци. Шаринган отключён.")
        else
            n:AddLing(-amount)
            local period=fighting and battleTime[k] or days[k]*(DAY_SECOND or 600)
            mod.mastery=math.min(100,mod.mastery+100*dt/period)
            if mod.mastery>=100 and k<3 then advance(n,k) k=k+1 end
        end
    end
    if k>=2 then studyStep(n,k,dt,fighting) end
end
function mod:OnStep(dt)
    if not self.founder or self.fault or not dt or dt<=0 then return end
    self.elapsed=self.elapsed+dt
    if self.elapsed<1 then return end
    local seconds=math.floor(self.elapsed)
    self.elapsed=self.elapsed-seconds
    local ok,err=pcall(step,seconds)
    if not ok then
        self.fault=true
        log("step: "..tostring(err))
        pcall(function() syncGaze(founder(),0) end)
    end
end

local actions = {
    NR_Found = {"Выберите основателя клана Учиха", mod.Found},
    NR_Awaken = {"Кто пробуждает Шаринган?", mod.Awaken},
    NR_Train = {"Выберите второго ученика как цель иллюзии", mod.Train}
}

function mod:OnHotKey(id, state)
    if state~="down" then return end
    if type(id)~="string" then return end
    local index=tonumber(id:match("^NR_Observe(%d+)$"))
    if id=="NR_Toggle" or id=="NR_Status" or (index and spells[index]) then
        local ok,err=pcall(function()
            local n=founder()
            if not valid(n) then return log("Сначала выберите основателя на карте через Shift + U.") end
            if id=="NR_Toggle" then self:Toggle(n)
            elseif id=="NR_Status" then self:Status(n)
            else observe(n,index,true) end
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
                    if valid(npc) then action[2](self, npc) end
                end)
                if not success then log(id .. " callback: " .. tostring(problem)) end
            end),
            g_emNpcRank.Disciple, 1, 1, nil, nil, XT(action[1]))
    end)
    if not ok then log(id .. " picker: " .. tostring(err)) end
end
