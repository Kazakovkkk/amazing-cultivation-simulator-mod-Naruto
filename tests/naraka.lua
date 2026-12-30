return function(ctx,env,scene,place)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local a,v=actors[1],actors[2]
local key,choose=env.key,env.choose
local P,N=ctx.mods.NR_Paths,ctx.mods.NR_Naraka
local p,r,s,body
local function read()
    p=m.people[1]
    r=p.rinne
    s=P:State(r)
end
local function part(name,title)
    return {def={Name=name,DisplayName=title},Damages={Count=0}}
end
local function injury(id,name)
    return {ID=id,def={Name=name,DisplayName=name},IsVaild=true}
end
local function patient()
    local arm=part("RightArm","Рука")
    local meridian=part("RenChannel","Канал")
    arm.Damages={Count=3,[0]=injury(1,"Fracture4"),injury(2,"LostSoul"),injury(3,"Poisoning1")}
    meridian.Damages={Count=1,[0]=injury(4,"MeridianRupture")}
    local b={DamageParts={Count=2,[0]=arm,meridian},RemovedParts={Count=0}}
    function b:GetDamage(id)
        for i=0,self.DamageParts.Count-1 do
            local list=self.DamageParts[i].Damages
            for j=0,list.Count-1 do if list[j].ID==id then return list[j],list,j end end
        end
    end
    function b:RemoveDamage(id)
        if self.fail then return end
        local d,list,j=self:GetDamage(id)
        assert(d and d.IsVaild)
        list.Count=list.Count-1
        list[j],list[list.Count]=list[list.Count],nil
    end
    function b:RevivePart(name)
        if self.fail then return end
        assert(name=="LeftHand")
        self.RemovedParts={Count=1,[0]=part("LeftEye","Глаз")}
    end
    return b
end
local function setup(stage)
    scene(stage or 4)
    a.FightBody.IsFighting,v.FightBody.IsFighting=false,false
    body=patient()
    v.PropertyMgr.BodyData=body
    a.PropertyMgr.BodyData=patient()
    read()
end
local function inspect()
    key("PathNaraka",v)
    choose("Выбрать ученика")
end
local function selectWound()
    inspect()
    choose("Fracture4")
end
setup(3)
s.naraka=nil
s.reserve,s.animal,s.cd.hound=351,48,13
env.reload()
read()
inspect()
assert(env.message():find("стадии IV") and s.naraka==0 and s.animal==48 and s.reserve==351 and s.cd.hound==13)
setup()
assert(#N:Options(v)==2)
key("PathMenu")
choose("Путь Нараки")
choose("Осмотреть себя")
choose("Fracture4")
choose("Отмена")
assert(a.PropertyMgr.BodyData:GetDamage(1) and a.LingV==40000)
selectWound()
local stale=env.dialog().cb
env.reload()
read()
stale(1)
assert(a.LingV==40000 and body:GetDamage(1))
selectWound()
body.fail=true
choose("Лечить")
assert(body:GetDamage(1) and a.LingV==40000 and not next(s.cd))
body.fail=false
selectWound()
local answer=env.dialog().cb
answer(1)
answer(1)
assert(not body:GetDamage(1) and body:GetDamage(2) and body:GetDamage(3))
assert(a.LingV==39680 and s.naraka==6 and s.cd.naraka==15 and s.cd.wound==45)
assert(math.abs(r.load-9.84)<0.0001)
inspect()
choose("MeridianRupture")
assert(env.message():find("15") and body:GetDamage(4))
env.reload()
read()
assert(s.naraka==6 and s.cd.wound==45)
tick(15)
inspect()
choose("MeridianRupture")
local qi=a.LingV
choose("Лечить")
assert(a.LingV==qi-497 and s.naraka==14 and s.cd.channel==80 and not body:GetDamage(4))
write("Naraka migration, self and ally selection, cancel, stale and repeated callbacks, specific injury, meridians and cooldowns passed")
for _,why in ipairs({"focus","range","enemy","combat","death","replaced","low","overload","switch","closed"}) do
    setup()
    selectWound()
    if why=="focus" then m.focus=2
    elseif why=="range" then place(v,70,50)
    elseif why=="enemy" then v.Camp=2
    elseif why=="combat" then v.FightBody.IsFighting=true
    elseif why=="death" then v.IsAlive=false
    elseif why=="replaced" then body:GetDamage(1).def.Name="Cut2"
    elseif why=="low" then a.LingV=319
    elseif why=="overload" then r.load=98
    elseif why=="switch" then r.selected=false
    else p.active=false end
    local before=a.LingV
    choose("Лечить")
    assert(body:GetDamage(1) and a.LingV==before and not next(s.cd) and s.naraka==0,why)
end
setup()
local hand=part("LeftHand","Кисть")
local finger=part("LeftThumb","Палец")
finger.Parent=hand
body.RemovedParts={Count=3,[0]=hand,finger,part("LeftEye","Глаз")}
assert(#N:Options(v)==3)
for _,fail in ipairs({true,false}) do
    body.fail=fail
    inspect()
    choose("Кисть")
    choose("Лечить")
    if fail then assert(a.LingV==40000 and not next(s.cd)) end
end
assert(a.LingV==38800 and s.cd.limb==240 and s.naraka==12)
assert(body.RemovedParts[0].def.Name=="LeftEye" and #N:Options(v)==2)
write("Last-second eligibility checks, limb verification, missing parent and protection of physical eyes passed")
setup()
local patientRecord=env.grant(v)
local eyes=patientRecord.iris
eyes.left.sight,eyes.right.sight=67,0
v.PropertyMgr.BodyData=nil
inspect()
choose("Левый глаз")
eyes.left.sight=66
choose("Лечить")
assert(a.LingV==40000 and not eyes.left.naraka)
inspect()
choose("Левый глаз")
choose("Лечить")
assert(eyes.left.sight==75 and eyes.left.naraka and eyes.right.sight==0 and a.LingV==39250)
env.reload()
eyes=m.people[v.ID].iris
eyes.left.sight=24
assert(eyes.left.naraka and #N:Options(v)==0)
eyes.right.sight,eyes.right.gone=55,true
assert(#N:Options(v)==0)
setup(1)
local guide=assert(io.open("docs/proverka/proverka_v_0.6.4.md"))
local shortcut=guide:read("*a"):match("```lua\n(.-)\n```")
guide:close()
local command=assert(load(assert(shortcut)))
assert(not pcall(command))
key("Toggle")
s.reserve,s.animal,s.cd.hound=412,66,8
command()
env.reload()
read()
assert(r.stage==4 and r.xp==800 and s.reserve==412 and s.animal==66 and s.cd.hound==8)
key("Toggle")
selectWound()
choose("Лечить")
assert(not body:GetDamage(1) and s.naraka==6)
write("0.6.4 guide command preserves prior mastery, reserve and cooldowns, treatment after reload passed")
write("Partial sight recovery, one treatment per eye, persistent blindness, transferred eyes and missing BodyData passed")
end
