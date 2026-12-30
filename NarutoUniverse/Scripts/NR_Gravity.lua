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
function G:RepelDisciple(v,caster)
    local D=GameMain:GetMod("NR_Duel")
    if not D.Hostile(caster) or not v or not v.IsAlive or v.Camp~=g_emFightCamp.Player
        or not v.IsDisciple or not v.FightBody.IsFighting or D.Protected(v) then return false end
    local ok,moved=pcall(shift,v,caster.Key,2,false,0)
    return ok and moved or false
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

-- SetPostion can silently reject a move. Check both endpoints and restore
-- the original keys if a swap fails partway through.
local function endpoint(grid,k,who,terrain)
    if not grid:KeyVaild(k) then return false end
    local tile=Map.Terrain:GetTerrain(k)
    if not tile or tile.IsWater~=false or tile.DisplayName~=terrain then return false end
    local objects=Map.Things:GetThingsAtGrid(k)
    if not objects then return false end
    for i=0,objects.Count-1 do
        if not objects[i] or objects[i].ID~=who.ID then return false end
    end
    local list=ThingMgr.NpcList
    for i=0,list.Count-1 do
        local v=list[i]
        if v and v.Key==k and v.ID~=who.ID then return false end
    end
    return true
end
local function blink(n,v,swap)
    local grid=CS.XiaWorld.GridMgr.Inst
    local a,b=n.Key,v.Key
    if not grid:KeyVaild(a) or not grid:KeyVaild(b) or a==b then return false end
    local terrain=Map.Terrain:GetTerrain(a).DisplayName
    if not terrain or not endpoint(grid,a,n,terrain) then return false end
    local dest=b
    if swap then
        if not endpoint(grid,b,v,terrain) then return false end
    else
        local pos=grid:Key2P(b)
        dest=nil
        for _,dir in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
            dest=freeCell(grid,pos[0]+dir[1],pos[1]+dir[2],terrain)
            if dest then break end
        end
        if not dest then return false end
    end
    local ok,done=pcall(function()
        n:SetPostion(dest,true)
        if n.Key~=dest then return false end
        if swap then v:SetPostion(a,true) end
        return n.Key==dest and v.Key==(swap and a or b)
    end)
    if ok and done then return true end
    if n.Key~=a then pcall(function() n:SetPostion(a,true) end) end
    if swap and v.Key~=b then pcall(function() v:SetPostion(b,true) end) end
    if n.Key~=a or (swap and v.Key~=b) then print("[NarutoUniverse] Blink rollback failed") end
    return false
end
function G:Blink(n,v,swap)
    local D=GameMain:GetMod("NR_Duel")
    if not D.Hostile(v) or (swap and D.Protected(v)) then return false end
    local ok,done=pcall(blink,n,v,swap)
    return ok and done
end
