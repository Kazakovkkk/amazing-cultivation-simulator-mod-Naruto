local C=GameMain:NewMod("NR_Clinic")
local function main() return GameMain:GetMod("NarutoUniverse") end
local function iris() return GameMain:GetMod("NR_Iris") end
local function say(n,s) iris():Say(n,s) end
local function free(n)
    return n and n.IsAlive and n.IsDisciple and n.Camp==g_emFightCamp.Player
        and n.FightBody and not n.FightBody.IsFighting and not GameMain:GetMod("NR_Family"):Minor(n.ID)
end
local function find(id) return id and ThingMgr:FindThingByID(id) end
local function record(id) return main().people[id] end
local function copy(t)
    local result={}
    for k,v in pairs(t) do result[k]=v end
    return result
end
local function blood(n) return n.LuaHelper:CheckFeature("NR_Blood_Uchiha") end
local function nativePair(a,id)
    return a and not a.eternal and a.left and a.right and not a.left.gone and not a.right.gone
        and a.left.owner==id and a.right.owner==id
end
local function chance(n,v)
    local function read(x,id)
        local score=25
        local tableOf=x.PropertyMgr.RelationData.m_mapRelationShips
        local levels={Brother=100,Parent=85,Child=85,BiaoBrother=60}
        for role,members in pairs(tableOf) do
            if levels[role] then
                for _,member in pairs(members) do
                    if (type(member)=="number" and member or member.ID)==id then
                        score=math.max(score,levels[role])
                    end
                end
            end
        end
        return score
    end
    local ok,a=pcall(read,n,v.ID)
    local other,b=pcall(read,v,n.ID)
    local role=GameMain:GetMod("NR_Family"):Role(n.ID,v.ID)
    local score=({Brother=100,Parent=85,Child=85,BiaoBrother=60})[role]
    return math.max(ok and a or 25,other and b or 25,score or 25)
end
local function skill(n)
    local ok,level=pcall(function()
        return n.LuaHelper:GetSkillLevel(CS.XiaWorld.g_emNpcSkillType.Medicine)
    end)
    return ok and tonumber(level) or 0
end
function C:Doctor(n)
    local m=main()
    if not free(n) or skill(n)<6 then return say(n,"Нужен врач вне боя с медициной от 6.") end
    if n.LingV<300 then return say(n,"Для глазной мази нужно 300 ци.") end
    n:AddLing(-300)
    m.doctor=n.ID
    m.salve=m.salve+1
    say(n,"Врач · "..iris():Name(n)..". Глазная мазь в запасе секты · "..m.salve)
end
function C:Treat(n,p)
    local m,a=main(),p.iris
    if not a or (a.pain or 0)<=0 then return say(n,"Сейчас боли нет. Зрение мазью не восстановить.") end
    if not free(n) or p.active then return say(n,"Закрой глаза и дождись конца боя.") end
    if m.salve<1 then return say(n,"Нужна глазная мазь. Shift + D открывает выбор врача.") end
    m.salve=m.salve-1
    a.pain=0
    iris():Refresh(n,p)
    say(n,"Мазь сняла жжение. Запас мази · "..m.salve)
end
local function open(n,id,job)
    local m=main()
    if m.clinic then
        return say(n,"Сначала заверши или отмени предыдущее решение о передаче глаз.")
    end
    job.dialog=id
    job.actor=n.ID
    m.clinic=job
    local ok,err=pcall(function() n.LuaHelper:TriggerStory(id) end)
    if not ok then
        m.clinic=nil
        print("[NarutoUniverse] clinic: "..tostring(err))
        say(n,"Не удалось открыть окно операции.")
    end
end
local function donorReady(n,p)
    return free(n) and blood(n) and p and p.path and p.iris and not p.iris.eternal
        and not p.iris.borrowed and not p.active
end
function C:Offer(target)
    local m=main()
    m.ringRequest=nil
    local donor=find(m.focus)
    local p=record(m.focus)
    if p and donor then iris():Ensure(donor,p) end
    if donor and target and p and p.rinne and p.rinne.stage>0 then
        return GameMain:GetMod("NR_Ring"):Offer(donor,p,target)
    end
    if not donorReady(donor,p) or not free(target) or donor.ID==target.ID then
        return say(target,"Выбери через Shift + I донора с собственным Мангекё. Выключи глаза. Выбери другого ученика вне боя.")
    end
    if p.iris.heir then
        return open(donor,"NR_Revoke",{from=donor.ID,to=p.iris.heir})
    end
    local job={from=donor.ID,to=target.ID,odds=chance(donor,target)}
    say(donor,"Передача · "..iris():Name(donor).." → "..iris():Name(target))
    open(donor,"NR_Donate",job)
end
local function available(a,side)
    local E=iris()
    if not a then return false end
    if side=="both" then return E:Sees(a.left) and E:Sees(a.right) end
    return E:Sees(a[side])
end
local function transferSource(job)
    if job.dead then return main().vault[tostring(job.to)] end
    local p=record(job.from)
    if not donorReady(find(job.from),p) or p.iris.heir then return end
    return p.iris
end

-- Inheritance is personal. A deceased donor's eyes move into the save exactly once.
function C:Death(dead)
    local id=dead and dead.ID
    local pending=main().clinic
    if pending and (pending.to==id or pending.from==id) then main().clinic=nil end
    local donor=record(id)
    local a=donor and donor.iris
    if not a or not a.heir then return end
    local to=a.heir
    local slot=tostring(to)
    local vault=main().vault
    if vault[slot] or not nativePair(a,id) or not available(a,"both") then return end
    vault[slot]={from=id,to=to,odds=a.odds,left=copy(a.left),right=copy(a.right)}
    a.left.gone,a.right.gone,a.heir=true,true,nil
    local n=find(to)
    if n and n.IsAlive then say(n,"Печать наследства открылась. Получение пары глаз · Shift + H.") end
end
local function determine(job,n)
    local to=record(n.ID)
    if to and to.karma and (to.karma.active or job.side=="both" or job.side==to.karma.side) then
        return nil,"Отключи Кокуган. Сторона печати недоступна для операции."
    end
    if to then iris():Ensure(n,to) end
    local a=to and to.iris
    if not free(n) or (to and to.active) then return nil,"Получателю нужно выйти из боя и закрыть глаза." end
    if a and a.ring then
        local r=to.rinne
        if not job.ancestor and not job.dead and job.side~="both" and job.side~=a.ring
            and not a[job.side] and not r.tomoe and r.partner=="Обычный глаз"
            and available(transferSource(job),job.side) then return "graft" end
        return nil,"Риннеган уже пересажен. Мангекё можно добавить только на свободную обычную сторону."
    end
    if a and (a.eternal or a.heir or (a.attempt or 0)>0) then
        return nil,"Вечный глаз, действующее завещание или восстановление исключают операцию."
    end
    if job.ancestor then
        if not (to and to.path and blood(n) and nativePair(a,n.ID) and to.mastery>=100) then
            return nil,"Для наследства предка нужны кровь Учиха, собственная пара Мангекё и мастерство 100%."
        end
        return "eternal"
    end
    local src=transferSource(job)
    if not available(src,job.side) then return nil,"Донор или выбранные глаза недоступны." end
    if to and to.path then
        if job.side~="both" or not blood(n) or not nativePair(a,n.ID) then
            return nil,"Для слияния нужны два собственных Мангекё и полная пара другого носителя."
        end
        return "eternal"
    end
    if n.LuaHelper:CheckFeature("NR_Eye_Sharingan_1") or
       n.LuaHelper:CheckFeature("NR_Eye_Sharingan_2") or n.LuaHelper:CheckFeature("NR_Eye_Sharingan_3") then
        return nil,"Заверши собственный путь пробуждения перед слиянием."
    end
    if a and ((job.side~="right" and a.left) or (job.side~="left" and a.right)) then
        return nil,"Этот глаз уже пересажен. Можно занять только свободную сторону."
    end
    return "graft"
end
local function doctorReady(job)
    local m=main()
    local doctor=find(m.doctor)
    return m.salve>=1 and free(doctor) and doctor.ID~=job.from and doctor.ID~=job.to and skill(doctor)>=6
end
function C:Ready(job) return doctorReady(job) end
local sides={left="левый",right="правый",both="оба"}
local function prepare(job)
    local n=find(job.to)
    if not n then return end
    local mode,reason=determine(job,n)
    if not mode then return say(n,reason) end
    if not doctorReady(job) then return say(n,"Shift + D · назначь отдельного врача и приготовь мазь.") end
    job.mode=mode
    job.price=job.ancestor and 3000 or mode=="eternal" and 1000 or 500
    job.chance=mode=="eternal" and job.odds or 100
    if n.LingV<job.price then return say(n,"Получателю требуется ци · "..job.price) end
    local donor=job.ancestor and "Хранитель озера" or transferSource(job)[job.side=="right" and "right" or "left"].name
    job.summary=donor.." → "..iris():Name(n).." · "..sides[job.side].." · "..job.chance.."% · "..job.price.." ци"
    job.summary=job.summary..GameMain:GetMod("NR_Shrine"):Warning(main().people[n.ID])
    say(n,job.summary)
    open(n,mode=="eternal" and "NR_Fuse" or "NR_Graft",job)
end
function C:Inherit(target)
    local saved=main().vault[tostring(target.ID)]
    if saved then
        return prepare({dead=true,from=saved.from,to=target.ID,odds=saved.odds,side="both"})
    end
    prepare({ancestor=true,from=-1,to=target.ID,odds=100,side="both"})
end

local function operate(n,job)
    local m,E=main(),iris()
    local mode,reason=determine(job,n)
    if not mode or mode~=job.mode then return say(n,reason or "Условия изменились.") end
    if not doctorReady(job) or n.LingV<job.price then return say(n,"Проверь врача, мазь и запас ци.") end
    local src
    if job.ancestor then
        local rand=E:Rand(n.ID*7919+8302)
        local own=record(n.ID).iris
        local availableSkills={}
        for i=1,#E.skills do
            if i~=own.left.skill and i~=own.right.skill then availableSkills[#availableSkills+1]=i end
        end
        src={left={owner=-1,name="Хранитель озера",skill=availableSkills[rand(#availableSkills)],pattern=rand(24),cd=0,sight=100}}
    else src=transferSource(job) end
    local p=m:Recipient(n)
    local a=p.iris or {xp=0,armorCD=0,color=src.color or 3,weapon=1}
    m.salve=m.salve-1
    n:AddLing(-job.price)
    a.attempts=(a.attempts or 0)+1
    local roll=E:Rand(n.ID*371+job.from*137+a.attempts*79313)(100)
    if roll>job.chance then
        a.attempt=DAY_SECOND or 600
        E:History(a,"Неудачное слияние · "..job.summary)
        return say(n,"Несовместимость. Обе пары сохранены. Повтори через сутки с новой мазью.")
    end
    p.iris=a
    local sourceName
    for _,side in ipairs({"left","right"}) do
        if (job.side==side or job.side=="both") and src[side] then
            local eye=src[side]
            sourceName=eye.name
            if mode=="graft" then a[side]=copy(eye) end
            if not job.dead and not job.ancestor then eye.gone=true end
        end
    end
    if mode=="eternal" then
        a.eternal=true
        p.quiet=false
        a.left.sight,a.right.sight,a.pain=100,100,0
        local inherited=src.left
        if src.right and (inherited.skill==a.left.skill or inherited.skill==a.right.skill) then inherited=src.right end
        a.legacy=copy(inherited)
        a.legacy.gone=nil
        a.left.pattern=(a.left.pattern+inherited.pattern)%24+1
        a.right.pattern=(a.right.pattern+(src.right or inherited).pattern+6)%24+1
        E:History(a,"Вечная форма · "..sourceName)
    else
        if a.ring then
            p.rinne.partner,p.rinne.other="Мангекё",job.side
        end
        a.borrowed=true
        a.outsider=not blood(n)
        E:History(a,sides[job.side].." · от "..sourceName)
    end
    if job.dead then m.vault[tostring(n.ID)]=nil
    elseif not job.ancestor then
        local donor=find(job.from)
        E:History(src,"Передача · "..sides[job.side].." → "..E:Name(n))
        E:Refresh(donor,record(job.from))
    end
    m.focus=n.ID
    E:Refresh(n,p)
    GameMain:GetMod("NR_Art"):Flash(n,"awake",a.color)
    say(n,mode=="eternal" and "Пробуждён Вечный Мангекё. Shift + V · наследие донора." or "Пересадка завершена. Shift + O · открыть глаза.")
end
function C:Choice(n,command)
    local m=main()
    local job=m.clinic
    if not job or not n or n.ID~=job.actor then return end
    m.clinic=nil
    if command=="cancel" or not free(n) then return end
    if job.dialog=="NR_Revoke" and command=="revoke" then
        local p=record(n.ID)
        if p.iris.heir==job.to then
            p.iris.heir=nil
            iris():History(p.iris,"Завещание отозвано")
            say(n,"Завещание отозвано.")
        end
    elseif job.dialog=="NR_Donate" then
        if command=="will" then
            local a=transferSource(job)
            if not available(a,"both") or not free(find(job.to)) or m.vault[tostring(job.to)] then
                return say(n,"Нужны два зрячих глаза и доступный наследник.")
            end
            for _,p in pairs(m.people) do
                if p.iris and p.iris.heir==job.to then return say(n,"Наследник уже указан в другой печати.") end
            end
            a.heir,a.odds=job.to,job.odds
            iris():History(a,"Завещание · "..iris():Name(find(job.to)))
            return say(n,"Глаза завещаны. Повторный Shift + T позволит отозвать решение.")
        elseif sides[command] then
            job.side=command
            prepare(job)
        end
    elseif command=="accept" and (job.dialog=="NR_Graft" or job.dialog=="NR_Fuse") then
        operate(n,job)
    end
end
