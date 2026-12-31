-- The healer owns all costs and cooldowns. Treatments retain no engine
-- references in save data. Rebuild the diagnosis before accepting a choice.
local N=GameMain:NewMod("NR_Naraka")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function paths() return GameMain:GetMod("NR_Paths") end
local function rinne() return GameMain:GetMod("NR_Rinne") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function menu(...) return GameMain:GetMod("NR_PathBook").Menu(...) end
local function info(msg) WorldLua:ShowMsgBox(msg,"Путь Нараки") end
local function failure(err)
    print("[NarutoUniverse] Naraka "..tostring(err))
    info("Не удалось проверить лечение. Открой состояние пациента. Подробности в журнале.")
end
N.stage=4
N.order={"wound","channel","vision","limb"}
N.treatments={
    wound={path="naraka",name="Сращение тканей",qi=320,cd=45,load=12,xp=6},
    channel={path="naraka",name="Очищение меридианов",qi=500,cd=80,load=18,xp=8},
    vision={path="naraka",name="Свет зрачка",qi=750,cd=150,load=24,xp=9},
    limb={path="naraka",name="Возрождение плоти",qi=1200,cd=240,load=36,xp=12}
}
-- Only known injuries from Damages.xml and GongDamages.xml. Never erase
-- a whole part's damage list, story effects, soul damage or systemic illness.
local wounds={
    Fracture1=true,Fracture2=true,Fracture3=true,Fracture4=true,
    Cut1=true,Cut2=true,Cut3=true,Bruise1=true,Bruise2=true,Bruise3=true,
    Frostbite1=true,Frostbite2=true,Frostbite3=true,Scald1=true,Scald2=true,Scald3=true,
    Puncture=true,Wound=true,VisceralRupture=true,VisceralCut=true
}
local channels={MeridianBlocking=true,MeridianRupture=true,MeridianIncomplete=true,
    NeiQiWenLuan=true,LingSpillsInjury=true,LingSpillsInjury_Sp=true,ElixirFieldShock=true}
local limbs={}
for _,side in ipairs({"Left","Right"}) do
    for _,part in ipairs({"Arm","Scapula","Shoulder","Humerus","Postbrachium","RadiusAndUlna",
        "Forearm","Metacarpal","Hand","Thumb","ForeFinger","MiddleFinger","RingFinger",
        "LittleFinger","Leg","Thighbone","Thigh","Tibia","Crus","Metatarsus","Foot"}) do
        limbs[side..part]=true
    end
end
local function label(def)
    return def.DisplayName and def.DisplayName~="" and def.DisplayName or def.Name
end
local function eligible(n)
    return GameMain:GetMod("NR_Elements"):Eligible(n)
end
local function ready(n,p,v)
    if not eligible(n) or not rinne():Owner(n,p) or p.rinne.stage<N.stage then return "Нужен Риннеган стадии IV." end
    if not rinne():Active(p) then return "Выбери Риннеган через Ctrl + O и открой глаза через Shift + O." end
    if not eligible(v) then return "Выбери живого взрослого ученика своей секты." end
    if n.FightBody.IsFighting or v.FightBody.IsFighting then return "Оба ученика должны выйти из боя." end
    local a,b=n.ViewPos,v.ViewPos
    if not a or not b or (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2>12^2 then
        return "Подведи целителя к пациенту на расстояние до 12."
    end
end
local function removed(body)
    local result={}
    local list=body.RemovedParts
    for i=0,list.Count-1 do
        local part=list[i]
        result[part.def.Name]=part
    end
    return result
end
local function physical(body,out)
    local lost=removed(body)
    local list=body.DamageParts
    for i=0,list.Count-1 do
        local part=list[i]
        local partName=part.def.Name
        if not lost[partName] then
            local damages=part.Damages
            for j=0,damages.Count-1 do
                local d=damages[j]
                local name=d.def.Name
                local kind=wounds[name] and "wound" or channels[name] and "channel"
                if kind and d.IsVaild~=false and d.ID~=nil then
                    out[#out+1]={kind=kind,key=partName.."/"..name.."/"..d.ID,id=d.ID,
                        title=label(part.def).." · "..label(d.def)}
                end
            end
        end
    end
    for name,part in pairs(lost) do
        local parent=part.Parent
        if limbs[name] and not (parent and lost[parent.def.Name]) then
            out[#out+1]={kind="limb",key=name,title="Восстановить · "..label(part.def)}
        end
    end
end
function N:Options(v)
    local out={}
    local ok,available=pcall(function()
        local body=v.PropertyMgr.BodyData
        if not body or not body.DamageParts or not body.RemovedParts then return false end
        physical(body,out)
        return true
    end)
    if not ok then
        out={}
        if not self.warned then print("[NarutoUniverse] BodyData "..tostring(available)) self.warned=true end
    end
    local record=main().people[v.ID]
    local a=record and record.iris
    if a and not a.eternal then
        for _,side in ipairs({"left","right"}) do
            local eye=a[side]
            if eye and not eye.gone and eye.sight>0 and eye.sight<75 and not eye.naraka then
                local after=math.min(75,eye.sight+15)
                out[#out+1]={kind="vision",key=side,eye=eye,before=eye.sight,after=after,
                    title=(side=="left" and "Левый" or "Правый").." глаз · "..
                        string.format("%.1f → %.1f%%",eye.sight,after)}
            end
        end
    end
    table.sort(out,function(a,b) return a.kind..a.key<b.kind..b.key end)
    return out,ok and available
end
local function apply(v,item)
    if item.kind=="vision" then
        item.eye.sight,item.eye.naraka=item.after,true
        return true
    end
    local body=v.PropertyMgr.BodyData
    if item.kind=="limb" then
        body:RevivePart(item.key)
        return not removed(body)[item.key]
    end
    body:RemoveDamage(item.id)
    -- Avoid looking up a deleted dictionary key on versions that throw.
    local remaining={}
    physical(body,remaining)
    for _,other in ipairs(remaining) do
        if other.id==item.id then return false end
    end
    return true
end
local function quote(r,s,kind)
    local d=N.treatments[kind]
    local cd=math.max(s.cd.naraka or 0,s.cd[kind] or 0)
    local load=paths():StrainCost(r,d)
    return paths():Cost(s,d),load,math.ceil(cd)
end
function N:Treat(n,p,id,item,price)
    local v=ThingMgr:FindThingByID(id)
    local why=ready(n,p,v)
    if why then return info(why) end
    local r=p.rinne
    local s=paths():State(r)
    local cost,load,cd=quote(r,s,item.kind)
    if cost~=price or cd>0 or n.LingV<cost or r.load+load>=100-1e-8 then
        return info("Проверь цену, запас ци, откат и нагрузку. Лечение отменено.")
    end
    local match
    for _,current in ipairs(self:Options(v)) do
        if current.kind==item.kind and current.key==item.key and current.eye==item.eye
            and current.before==item.before then match=current break end
    end
    if not match then return info("Состояние пациента изменилось. Нужен новый осмотр.") end
    local ok,result=pcall(apply,v,match)
    if not ok then return failure(result) end
    if not result then return info("Игра не подтвердила лечение. Ци не списана.") end
    local d=self.treatments[item.kind]
    main():Spend(n,cost)
    s.cd.naraka,s.cd[item.kind]=15,d.cd
    s.naraka=math.min(100,s.naraka+d.xp)
    rinne():Strain(n,p,d.xp,d.load)
    if item.kind=="vision" then iris():Refresh(v,main().people[id]) end
    local art=GameMain:GetMod("NR_Art")
    pcall(art.Flash,art,v,"naraka",1)
    iris():Say(n,"Король Ада · "..iris():Name(v).." · "..item.title.." · −"..cost.." ци")
end
function N:Confirm(n,p,id,item)
    local v=ThingMgr:FindThingByID(id)
    local why=ready(n,p,v)
    if why then return info(why) end
    local r=p.rinne
    local cost,load,cd=quote(r,paths():State(r),item.kind)
    if cd>0 then return info("Откат · "..cd.." с") end
    if n.LingV<cost then return info("Нужно "..cost.." ци.") end
    if r.load+load>=100-1e-8 then return info("Слишком высокая нагрузка.") end
    local d=self.treatments[item.kind]
    local note=item.kind=="vision" and "\nЭто лечение доступно один раз для каждого глаза." or ""
    menu(n,p,"Король Ада · "..d.name,iris():Name(v).." · №"..id.."\n"..item.title..
        "\n\n"..cost.." ци · нагрузка +"..string.format("%.1f",load).."% · откат "..d.cd.." с"..note,{
        {"Отмена"},{"Лечить",function(actor) self:Treat(actor,p,id,item,cost) end}})
end
function N:Examine(n,p,id,page)
    local v=ThingMgr:FindThingByID(id)
    local why=ready(n,p,v)
    if why then return info(why) end
    local options,ok=self:Options(v)
    if #options==0 then return info(ok and "Подходящих травм нет." or "ACS не передала список травм.") end
    local buttons={}
    local start=page<=#options and page or 1
    for i=start,math.min(start+3,#options) do
        local item=options[i]
        buttons[#buttons+1]={item.title,function(actor) self:Confirm(actor,p,id,item) end}
    end
    if #options>4 then
        buttons[#buttons+1]={"Далее",function(actor) self:Examine(actor,p,id,start+4) end}
    end
    buttons[#buttons+1]={"Отмена"}
    menu(n,p,"Осмотр · "..iris():Name(v),"Выбери одну травму. Цена появится перед подтверждением."..
        (ok and "" or "\nДанные тела недоступны. Показано только зрение."),buttons)
end
function N:Pick(n,p)
    local m,token,id=main(),{},n.ID
    m.pathRequest=token
    CS.Wnd_SelectNpc.Instance:Select(WorldLua:GetSelectNpcCallback(function(result)
        if m.pathRequest~=token then return end
        m.pathRequest=nil
        if not result or result.Count==0 or m.focus~=id or m.people[id]~=p then return end
        local ok,err=pcall(self.Examine,self,ThingMgr:FindThingByID(id),p,result[0],1)
        if not ok then failure(err) end
    end),g_emNpcRank.Disciple,1,1,nil,nil,XT("Выбери пациента"))
end
function N:Open(n,p)
    local r=p.rinne
    local s=paths():State(r)
    local lines={"Стадия IV · вне боя · расстояние до 12","Освоено "..s.naraka.."% · "..math.floor(n.LingV)..
        " ци · нагрузка "..math.floor(r.load).."%",""}
    for _,kind in ipairs(N.order) do
        local cost,load,cd=quote(r,s,kind)
        local d=self.treatments[kind]
        lines[#lines+1]=d.name.." · "..cost.." ци · +"..string.format("%.1f",load).."% · "..
            (cd>0 and "осталось "..cd.." с" or "откат "..d.cd.." с")
    end
    menu(n,p,"Путь Нараки · Король Ада",table.concat(lines,"\n"),{
        {"Осмотреть себя",function(actor) self:Examine(actor,p,actor.ID,1) end},
        {"Выбрать ученика",function(actor) self:Pick(actor,p) end},
        {"Восстановить тело",function(actor) GameMain:GetMod("NR_OuterBook"):Repairs(actor,p) end},
        {"Закрыть"}})
end
