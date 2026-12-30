-- SetPostion is the spelling used by XiaWorld. Never move a Unity transform
-- directly. If grid data are incomplete we leave the NPC on its original tile.
local G=GameMain:NewMod("NR_Gravity")
local function freeCell(grid,x,y,ground)
    local key=grid:P2Key(x,y,false)
    if not grid:KeyVaild(key) then return end
    local pos=grid:Key2P(key)
    if pos[0]~=x or pos[1]~=y then return end -- reject wrapped coordinates
    local terrain=Map.Terrain:GetTerrain(key)
    if not terrain or terrain.IsWater~=false or terrain.DisplayName~=ground then return end
    local objects=Map.Things:GetThingsAtGrid(key)
    if objects and objects.Count~=0 then return end
    local list=ThingMgr.NpcList
    for i=0,list.Count-1 do
        local v=list[i]
        if v and v.Key==key then return end
    end
    return key
end
local function round(x) return x>=0 and math.floor(x+0.5) or math.ceil(x-0.5) end
local function shift(v,origin,steps,pull,stop)
    if not origin or not v.Key or not Map or not CS.XiaWorld then return false end
    local grid=CS.XiaWorld.GridMgr and CS.XiaWorld.GridMgr.Inst
    if not grid or not grid:KeyVaild(origin) or not grid:KeyVaild(v.Key) then return false end
    local start,center=grid:Key2P(v.Key),grid:Key2P(origin)
    local tile=Map.Terrain:GetTerrain(v.Key)
    if not tile or tile.IsWater~=false or not tile.DisplayName then return false end
    local x,y=start[0],start[1]
    local dx,dy=x-center[0],y-center[1]
    local length=math.max(math.abs(dx),math.abs(dy))
    if length==0 then return false end
    local direction=pull and -1 or 1
    local limit=pull and math.min(steps,length-stop) or steps
    local last,px,py=nil,x,y
    for i=1,limit do
        local u=x+round(direction*i*dx/length)
        local w=y+round(direction*i*dy/length)
        local key=freeCell(grid,u,w,tile.DisplayName)
        if not key then break end
        -- A diagonal step must not cut through the corner of a wall.
        if u~=px and w~=py and (not freeCell(grid,u,py,tile.DisplayName)
            or not freeCell(grid,px,w,tile.DisplayName)) then break end
        last,px,py=key,u,w
    end
    if not last then return false end
    v:SetPostion(last,true)
    return v.Key==last
end
function G:Move(v,origin,steps,pull,stop)
    local D=GameMain:GetMod("NR_Duel")
    if not D.Hostile(v) or D.Protected(v) then return false end
    local ok,moved=pcall(shift,v,origin,steps,pull,stop)
    if not ok and not self.warned then
        self.warned=true
        print("[NarutoUniverse] gravity grid unavailable · "..tostring(moved))
    end
    return ok and moved
end
