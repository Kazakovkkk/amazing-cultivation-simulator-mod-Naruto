-- Spirits are projections. Only numbers, the technique name and the current
-- position are saved. Resolve enemies again before each movement and hit.
local S=GameMain:NewMod("NR_Animals")
local function iris() return GameMain:GetMod("NR_Iris") end
local function duel() return GameMain:GetMod("NR_Duel") end
local function art() return GameMain:GetMod("NR_Art") end
local function paths() return GameMain:GetMod("NR_Paths") end

function S:Dismiss(n,s)
    local summoned=s.spirit
    s.spirit=nil
    if n then
        art():EndSpirit(n.ID)
        iris():Feature(n,"NR_CrabShell",false)
    end
    return summoned
end

function S:Recall(n,p)
    local old=self:Dismiss(n,paths():State(p.rinne))
    iris():Say(n,old and "Дух отозван." or "Нет призванного духа.")
end

function S:Begin(n,p,s,id,def)
    local pos=n.ViewPos
    if not pos then return nil,"Нет позиции на карте." end
    if id=="crab" then
        iris():Feature(n,"NR_CrabShell",true)
        if not n.LuaHelper:CheckFeature("NR_CrabShell") then return nil,"Щит недоступен." end
    elseif not duel().Targets(n,p,def.range)[1] then
        return nil,"Нет сражающихся врагов в радиусе "..def.range.."."
    end
    s.spirit={id=id,time=def.duration,delay=def.interval,x=pos.x,y=pos.y,z=pos.z,
        yaw=0,power=duel():PathPower(n)*def.hit}
    pcall(art().Flash,art(),n,"rinne",1)
    return 1," · поддержание "..(def.upkeep*(s.factor or 1)).." ци/с"
end

local function approach(b,dest,speed,stop)
    local dx,dy,dz=dest.x-b.x,dest.y-b.y,dest.z-b.z
    local dist=math.sqrt(dx*dx+dy*dy+dz*dz)
    if dist<0.001 then return true end
    if dx~=0 or dz~=0 then b.yaw=math.deg(math.atan(dx,dz)) end
    local step=math.min(speed,math.max(0,dist-stop))
    b.x,b.y,b.z=b.x+dx*step/dist,b.y+dy*step/dist,b.z+dz*step/dist
    return dist-step<=stop+0.001
end

local function hit(n,v,b,def)
    local D=duel()
    if not D:PathHit(v,b.power,def.name) then return end
    pcall(art().Flash,art(),v,"mirror",1)
    if not D.Hostile(v) or D.Protected(v) then return end
    if b.id=="hound" then
        pcall(function() v.LuaHelper:AddModifier("NR_HoundBite") end)
    elseif b.id=="rhino" then
        GameMain:GetMod("NR_Gravity"):Move(v,n.Key,3,false,0)
    end
end

-- Called once per paid second of Rinnegan upkeep, including fast-forward.
function S:Tick(n,p,s)
    local b=s.spirit
    local def=paths().skills[b.id]
    if not n.FightBody.IsFighting or not n.ViewPos or not def then return self:Dismiss(n,s) end
    local upkeep=def.upkeep*(s.factor or 1)
    if n.LingV<upkeep then
        self:Dismiss(n,s)
        return iris():Say(n,"Дух исчез. Недостаточно ци для поддержания.")
    end
    GameMain:GetMod("NarutoUniverse"):Spend(n,upkeep)
    b.time,b.delay=b.time-1,math.max(0,b.delay-1)
    local target=duel().Targets(n,p,def.range)[1]
    local guard=b.id=="crab"
    local dest=(guard or not target) and n.ViewPos or target.ViewPos
    local ready=approach(b,dest,def.speed,guard and 0 or 1)
    if target and ready and b.delay==0 then
        b.delay=def.interval
        if b.id=="falcon" then
            local group=duel().Targets(target,{duel={id=target.ID}},5)
            for i=1,math.min(3,#group) do hit(n,group[i],b,def) end
        else
            hit(n,target,b,def)
        end
    end
    if b.time<=0 then self:Dismiss(n,s) end
end
