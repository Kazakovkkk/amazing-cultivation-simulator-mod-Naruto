local mod = GameMain:NewMod("NarutoUniverse")
local blood, eye = "NR_Blood_Uchiha", "NR_Eye_Sharingan_1"
local function log(s)
    print("[NarutoUniverse] " .. tostring(s))
end

function mod:OnInit()
    self.founder = nil
    log("init")
end

function mod:OnSave()
    return { founder = self.founder }
end

function mod:OnLoad(data)
    self.founder = data and data.founder or nil
end

function mod:OnLeave()
    self.founder = nil
end

function mod:OnSetHotKey()
    return {
        {ID="NR_Found", Name="Учиха — основать клан", Type="Mod", InitialKey1="LeftShift+U", InitialKey2=""},
        {ID="NR_Awaken", Name="Учиха — пробуждение", Type="Mod", InitialKey1="LeftShift+I", InitialKey2=""},
        {ID="NR_Train", Name="Учиха — учебное гендзюцу", Type="Mod", InitialKey1="LeftShift+G", InitialKey2=""}
    }
end

local function valid(npc)
    return npc and npc.IsAlive and npc.IsDisciple and npc.Camp == g_emFightCamp.Player
end

local function tell(npc, message)
    log(message)
    npc.LuaHelper:AddMsg(message)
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
    local h = npc.LuaHelper
    if self.founder ~= npc.ID or not h:CheckFeature(blood) then
        return tell(npc, "[NAME] не может пробудить глаз. В этой версии нужна кровь основателя Учиха.")
    end
    if h:CheckFeature(eye) then
        return tell(npc, "Шаринган уже пробуждён.")
    end
    npc.PropertyMgr:AddFeature(eye)
    if h:CheckFeature(eye) then
        tell(npc, "[NAME] замечает движение ещё до взмаха руки. Пробуждён Шаринган с одним томоэ.")
    else
        tell(npc, "Не удалось пробудить Шаринган. Проверьте NR_Clan.xml.")
    end
end

function mod:Train(target)
    local caster = self.founder and ThingMgr:FindThingByID(self.founder)
    if not valid(caster) or not caster.LuaHelper:CheckFeature(blood)
            or not caster.LuaHelper:CheckFeature(eye) then
        return tell(target, "Для тренировки нужен основатель на карте с кровью Учиха и пробуждённым Шаринганом.")
    end
    if target.ID == caster.ID then
        return tell(target, "Для тренировки выберите другого внутреннего ученика.")
    end
    local effect = target.LuaHelper:AddModifier("NR_FalseBeat")
    if effect then
        tell(target, "[NAME] попадает под действие гендзюцу «Ложный такт».")
    else
        tell(target, "Новый эффект не получен. Проверьте активные эффекты и журнал.")
    end
end

local actions = {
    NR_Found = {"Выберите основателя клана Учиха", mod.Found},
    NR_Awaken = {"Кто пробуждает Шаринган?", mod.Awaken},
    NR_Train = {"Выберите второго ученика как цель иллюзии", mod.Train}
}

function mod:OnHotKey(id, state)
    local action = actions[id]
    if state ~= "down" or not action then return end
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
