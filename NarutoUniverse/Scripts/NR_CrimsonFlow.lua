-- Crimson Spring: actual Qi accounting and runtime state. No native law is
-- installed or unlocked by this module. Entry points reject a caller until
-- NR_Laws confirms its own blood, sect entitlement, Gong and learned books.
local F=GameMain:NewMod("NR_CrimsonFlow")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function laws() return GameMain:GetMod("NR_Laws") end
local function find(id) return ThingMgr:FindThingByID(id) end
local KEY="CrimsonSpring"
local EPS=1e-7
local rules={
    drop={book=1,range=8,percent=10,cap=300,ratio=8,cd=12,count=1},
    thread={book=8,range=12,percent=5,cap=250,ratio=8,cd=24,count=1,channel=true},
    deep={book=28,range=12,percent=25,cap=900,ratio=8,cd=45,count=1},
    split={book=29,range=12,percent=5,cap=250,ratio=9,cd=45,count=2,channel=true}
}
local function finite(x) return type(x)=="number" and x==x and math.abs(x)<math.huge end
local function clampint(x,limit)
    if not finite(x) then return 0 end
    return math.max(0,math.min(limit,math.floor(x)))
end
local function copy(t)
    local out={}
    for k,v in pairs(t) do out[k]=v end
    return out
end
-- All numbers are computed from the current measured reserves; integer
-- tenths avoid drift around 80% and 90% delivery. A single waste-free charge
-- funds the sum of both recipients, never a separate charge per branch.
function F:Calculate(qi,maxQi,reserve,percent,cap,ratio,measure,deficits,priority)
    if not finite(qi) or not finite(maxQi) or maxQi<=0 or (ratio~=8 and ratio~=9) then return 0,{} end
    local budget=math.max(0,math.floor(math.min(qi-math.ceil(maxQi*reserve/100),maxQi*percent/100,cap,measure or cap)))
    local room1=clampint(deficits[1],budget)
    local room2=clampint(deficits[2],budget)
    local delivered=math.min(math.floor(budget*ratio/10),room1+room2)
    if delivered<=0 then return 0,{0,0} end
    local first=priority==2 and math.floor(delivered/2) or math.ceil(delivered/2)
    local a,b=math.min(room1,first),math.min(room2,delivered-first)
    local extra=delivered-a-b
    local fill=math.min(extra,room1-a)
    a,b=a+fill,b+math.min(extra-fill,room2-b)
    return math.ceil((a+b)*10/ratio),{a,b}
end
local function has(n,index) return laws():MayUse(n,KEY,index)==true end
local function rule(n,kind)
    local def=rules[kind]
    if not def or not has(n,def.book) then return nil end
    local r=copy(def)
    if kind=="drop" then
        if has(n,15) then r.range=12 end
        if has(n,18) then r.percent,r.cap=15,450 end
        if has(n,20) then r.cd=9 end
    elseif kind=="thread" then
        if has(n,19) then r.ratio=9 end
        if has(n,21) then r.range=18 end
    end
    return r
end
local function present(n)
    -- Do not use stale Thing objects when the NPC has left the home map.
    if not n or not n.IsAlive or not n.IsDisciple or n.Camp~=g_emFightCamp.Player or n.IsPuppet then return false end
    if GameMain:GetMod("NR_Family"):Minor(n.ID) or GameMain:GetMod("NR_Outer"):Linked(n.ID) then return false end
    local list=ThingMgr.NpcList
    if not list then return false end
    for i=0,list.Count-1 do if list[i] and list[i].ID==n.ID then return true end end
    return false
end
local function compatible(n)
    if not present(n) then return false end
    -- These are documented ACS properties, but their behavior during actual
    -- tribulation must be tested in a separate game. Fail closed on missing
    -- data: every active breakthrough (not just Gold/Thunder) blocks transfer.
    local ok,result=pcall(function()
        return g_emGongKind and g_emGongKind.Dao~=nil and n.GongKind==g_emGongKind.Dao
            and n.IsBrokenNeck==false and n.LuaHelper:GetAge()>=18
            and finite(n.LingV) and finite(n.MaxLing) and n.MaxLing>0 and n.LingV>=0
    end)
    return ok and result==true
end
local function near(a,b,range)
    local x,z=a.ViewPos,b.ViewPos
    if not x or not z then return false end
    local dx,dz=x.x-z.x,x.z-z.z
    return dx*dx+dz*dz<=range*range
end
local function validTarget(n,v,range)
    return n and v and n.ID~=v.ID and compatible(v) and near(n,v,range)
end
local function key(id) return "p"..id end
local function busy(id)
    for _,state in pairs(main().crimson) do
        local c=state.channel
        if c then
            if state.id==id then return true end
            for _,target in ipairs(c.ids) do if target==id then return true end end
        end
    end
    return false
end
function F:State(n)
    local m=main()
    local k=key(n.ID)
    if not m.crimson[k] then m.crimson[k]={id=n.ID,cd={},reserve=30} end
    return m.crimson[k]
end
function F:Configure(n,reserve,measure,small)
    if not compatible(n) or not has(n,1) then return nil,"Нужна Первая капля." end
    local state=self:State(n)
    if state.channel then return nil,"Сначала завершите текущую нить." end
    if reserve~=30 and not (has(n,14) and (reserve==20 or reserve==50)) then return nil,"Этот резерв недоступен." end
    if measure~=nil and (not has(n,17) or not finite(measure) or measure<1 or measure~=math.floor(measure)) then
        return nil,"Недоступная мера расхода."
    end
    if small and not has(n,25) then return nil,"Нужна Малая мера." end
    state.reserve,state.measure,state.small=reserve,measure,small==true
    return true
end
local function terms(n,state,r,channel)
    local reserve=has(n,14) and state.reserve or 30
    local measure=has(n,17) and state.measure or nil
    local threshold=channel and state.small and has(n,25) and 80 or 100
    return reserve,measure,threshold
end
local function deficit(v,threshold)
    return v and math.max(0,math.floor(v.MaxLing*threshold/100-v.LingV)) or 0
end
function F:Portion(n,state,r,targets,priority)
    local reserve,measure,threshold=terms(n,state,r,r.channel)
    local before=n.LingV
    local amount,credits=self:Calculate(before,n.MaxLing,reserve,r.percent,r.cap,r.ratio,measure,
        {deficit(targets[1],threshold),deficit(targets[2],threshold)},priority)
    if amount<=0 then return 0,0,false end
    local ok=pcall(function() main():Spend(n,amount) end)
    local actual=math.max(0,before-n.LingV)
    if not ok or math.abs(actual-amount)>EPS then
        -- Never credit unconfirmed debit. In an engine failure an already
        -- debited amount is not refunded speculatively (which could duplicate it).
        return actual,0,true
    end
    local total,complete=0,true
    for i=1,2 do
        local v,credit=targets[i],credits[i] or 0
        if credit>0 then
            local old=v.LingV
            local success=pcall(function() v:AddLing(credit) end)
            local actual=math.max(0,v.LingV-old)
            total=total+actual
            if not success or math.abs(actual-credit)>EPS then complete=false end
            -- Positive Qi must not become a second source of time-rewind or
            -- Preta shield repayment. Existing shadow baselines follow actual Qi.
            local p=main().people[v.ID]
            if p and p.rinne and p.rinne.paths and p.rinne.paths.guard then p.pretaQi=v.LingV end
            if p and p.rinne and p.rinne.personal and p.rinne.personal.mirror then p.mirrorQi=v.LingV end
        end
    end
    return amount,total,not complete
end
function F:Options(n)
    local out={}
    if not compatible(n) then return out end
    for _,kind in ipairs({"drop","thread","deep","split"}) do
        if rule(n,kind) then out[#out+1]=kind end
    end
    return out
end
function F:Targets(n,kind,excluded)
    local out={}
    local r=compatible(n) and rule(n,kind)
    if not r then return out end
    local list=ThingMgr.NpcList
    local seen={}
    for i=0,list.Count-1 do
        local v=list[i]
        if v and not seen[v.ID] and v.ID~=excluded and validTarget(n,v,r.range) and not busy(v.ID) then
            seen[v.ID]=true
            out[#out+1]=v
        end
    end
    table.sort(out,function(a,b)
        local x,y=a.LingV/a.MaxLing,b.LingV/b.MaxLing
        return x==y and a.ID<b.ID or x<y
    end)
    return out
end
function F:Preview(n,kind,ids)
    if not compatible(n) then return nil,"Мастер недоступен." end
    local r=rule(n,kind)
    if not r or busy(n.ID) then return nil,"Приём не готов." end
    local s=main().crimson[key(n.ID)] or {reserve=30,cd={}}
    if (s.lock or 0)>0 or (s.cd[kind] or 0)>0 then return nil,"Приём на перезарядке." end
    if #ids~=r.count or (r.count==2 and ids[1]==ids[2]) then return nil,"Нужны разные цели." end
    local targets={}
    for i,id in ipairs(ids) do
        local v=find(id)
        if not validTarget(n,v,r.range) or busy(id) then return nil,"Цель недоступна." end
        targets[i]=v
    end
    local reserve,measure,threshold=terms(n,s,r,r.channel)
    local cost,receive=self:Calculate(n.LingV,n.MaxLing,reserve,r.percent,r.cap,r.ratio,measure,
        {deficit(targets[1],threshold),deficit(targets[2],threshold)},1)
    if cost==0 then return nil,"Нет целой порции выше резерва или места у цели." end
    return {cost=cost,receive=receive,reserve=math.ceil(n.MaxLing*reserve/100),
        channel=r.channel,count=r.channel and 6 or 1,range=r.range}
end
function F:Begin(n,kind,ids)
    if not compatible(n) then return nil,"Нужен взрослый культиватор ци на карте вне прорыва." end
    local r=rule(n,kind)
    if not r then return nil,"Закон или книга не подтверждены." end
    local s=self:State(n)
    if s.channel or busy(n.ID) or (s.lock or 0)>0 or (s.cd[kind] or 0)>0 then return nil,"Передача уже занята или ещё не готова." end
    if type(ids)~="table" or #ids~=r.count or (r.count==2 and ids[1]==ids[2]) then return nil,"Выбери разных учеников." end
    local destinations={}
    for i,id in ipairs(ids) do
        if not finite(id) or id<=0 or id~=math.floor(id) then return nil,"Некорректная цель." end
        local v=find(id)
        if not validTarget(n,v,r.range) or busy(id) then return nil,"Цель недоступна для передачи." end
        destinations[i]=v
    end
    if r.channel then
        s.channel={kind=kind,ids={ids[1],ids[2]},next=1,index=0}
        return true
    end
    local spent,received,fault=self:Portion(n,s,r,destinations,1)
    if spent>0 then s.cd[kind]=r.cd if kind=="deep" then s.lock=8 end end
    if fault then return nil,"ACS не подтвердил точный результат передачи." end
    if received<=0 then return nil,"Нет целой порции выше резерва или места у союзника." end
    return true,received,spent
end
function F:Cancel(id,reason)
    local s=main().crimson[key(id)]
    if not s or not s.channel then return false end
    s.channel=nil
    s.last=reason or "Нить оборвана."
    return true
end
local function reduce(s,dt)
    s.lock=math.max(0,(s.lock or 0)-dt)
    for k,left in pairs(s.cd) do s.cd[k]=math.max(0,left-dt) end
end
function F:Destinations(s)
    local c=s.channel
    local n=find(s.id)
    local r=compatible(n) and rule(n,c.kind)
    if not r then self:Cancel(s.id,"Мастер недоступен или утратил право на технику.") return end
    local destinations={}
    for i,id in ipairs(c.ids) do
        local v=find(id)
        if not (c.lost and c.lost[i]) and validTarget(n,v,r.range) then destinations[i]=v
        else c.lost=c.lost or {} c.lost[i]=true end
    end
    if not destinations[1] and not destinations[2] then
        self:Cancel(s.id,"Дистанция, смерть или недоступная цель.")
        return
    end
    return n,r,destinations
end
function F:Pulse(s)
    local n,r,destinations=self:Destinations(s)
    if not n then return end
    local c=s.channel
    local total=0
    local originallyMissing=deficit(destinations[1],100)>0
    local paid,received,fault=self:Portion(n,s,r,destinations,c.index%2+1)
    total=total+received
    c.index=c.index+1
    if paid>0 and not c.paid then c.paid=true s.cd[c.kind]=r.cd end
    if fault then return self:Cancel(s.id,"ACS не подтвердил точный результат передачи.") end
    local _,_,threshold=terms(n,s,r,true)
    local complete=deficit(destinations[1],threshold)==0 and deficit(destinations[2],threshold)==0
    if c.kind=="thread" and originallyMissing and threshold==100 and total>0 and complete
        and c.index<=2 and has(n,26) then s.cd.thread=math.max(0,s.cd.thread-4) end
    if complete then return self:Cancel(s.id,"Цели наполнены.") end
    if c.index>=6 then return self:Cancel(s.id,"Шесть порций завершены.") end
    if total<=0 then return self:Cancel(s.id,"Достигнут резерв или нет целой порции.") end
    c.next=1
end
function F:NextDue()
    local nextDue
    for _,s in pairs(main().crimson) do
        if s.channel then nextDue=math.min(nextDue or 1,math.max(EPS,s.channel.next)) end
    end
    return nextDue
end
function F:Tick(dt)
    if not finite(dt) or dt<=0 then return end
    for _,s in pairs(main().crimson) do
        local left=dt
        if s.channel then self:Destinations(s) end
        while s.channel and left>0 do
            local c=s.channel
            if c.next>left+EPS then
                c.next=c.next-left
                reduce(s,left)
                left=0
            else
                local part=math.min(left,c.next)
                reduce(s,part)
                left=math.max(0,left-part)
                self:Pulse(s)
            end
        end
        if left>0 then reduce(s,left) end
    end
end
-- The save contains plain data only. Discard invalid timers/participants
-- rather than replaying an uncertain charge on an old or malformed save.
function F:Restore(data)
    local restored={}
    if type(data)~="table" then return restored end
    for _,s in pairs(data) do
        if type(s)=="table" and finite(s.id) and s.id>0 and s.id==math.floor(s.id) then
            local v={id=s.id,cd={},reserve=(s.reserve==20 or s.reserve==50) and s.reserve or 30,
                measure=finite(s.measure) and s.measure>=1 and math.floor(s.measure) or nil,small=s.small==true,
                lock=finite(s.lock) and math.max(0,math.min(8,s.lock)) or 0,last=type(s.last)=="string" and s.last or nil}
            if type(s.cd)=="table" then
                for kind,r in pairs(rules) do
                    if finite(s.cd[kind]) then v.cd[kind]=math.max(0,math.min(r.cd,s.cd[kind])) end
                end
            end
            local c=s.channel
            local r=type(c)=="table" and rules[c.kind]
            if r and r.channel and type(c.ids)=="table" and #c.ids==r.count
                and finite(c.index) and c.index>=0 and c.index<6 and c.index==math.floor(c.index)
                and finite(c.next) and c.next>0 and c.next<=1 and ((c.index==0 and not c.paid) or (c.index>0 and c.paid==true)) then
                local validIds=true
                for _,id in ipairs(c.ids) do if not finite(id) or id<=0 or id~=math.floor(id) or id==s.id then validIds=false end end
                validIds=validIds and (r.count~=2 or c.ids[1]~=c.ids[2])
                if validIds then
                    v.channel={kind=c.kind,ids={c.ids[1],c.ids[2]},index=c.index,next=c.next,paid=c.paid==true}
                    if type(c.lost)=="table" then v.channel.lost={c.lost[1]==true,c.lost[2]==true} end
                end
            end
            restored[key(v.id)]=v
        end
    end
    -- No overlapping links can exist in normal play. If a malformed save
    -- contains several links sharing a participant, discard all the conflicts.
    local counts={}
    local function count(id) counts[id]=(counts[id] or 0)+1 end
    for _,s in pairs(restored) do if s.channel then count(s.id) for _,id in ipairs(s.channel.ids) do count(id) end end end
    for _,s in pairs(restored) do
        local c=s.channel
        if c then
            local conflict=counts[s.id]>1
            for _,id in ipairs(c.ids) do if counts[id]>1 then conflict=true end end
            if conflict then s.channel=nil end
        end
    end
    return restored
end
