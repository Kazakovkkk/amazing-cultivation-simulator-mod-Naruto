return function(ctx,env,scene)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local key,choose=env.key,env.choose
local n,v,doc=actors[1],actors[2],actors[5]
local R,P,G=ctx.mods.NR_Rinne,ctx.mods.NR_Paths,ctx.mods.NR_Personal
local p,q,r
local function read()
    p,q=m.people[1],m.people[2]
    r=q and q.rinne
end
local function reload() env.reload() read() end
local function setup()
    scene(5)
    key("Toggle")
    n.FightBody.IsFighting,v.FightBody.IsFighting=false,false
    env.person(5,1)
    read()
    p.rinne.personal={owner=1,first={id="limbo",xp=95,cd=0},second={id="winter",xp=25,cd=31},revealed=true}
    key("Doctor",doc)
    assert(m.salve==1 and not p.active)
end
local function offer(part)
    key("Offer",v)
    choose(part or "Левый")
    local dialog=assert(env.dialog(),env.message())
    assert(dialog.msg:find("500") and dialog.msg:find("Лимбо"))
    return dialog.cb
end
local function install(part)
    local confirm=offer(part)
    choose("Пересадить")
    confirm(0)
    read()
    assert(q and r and r.implant==1 and r.stage==1 and q.iris.borrowed and m.focus==2)
    assert(m.salve==0 and v.LingV==39500 and v.features.NR_Bandage)
end
setup()
key("Offer",v)
choose("Отмена")
offer()
choose("Отмена")
local stale=offer()
reload()
stale(0)
assert(m.salve==1 and not p.iris.left.gone and not q)
local accept=offer()
doc.FightBody.IsFighting=true
accept(0)
assert(m.salve==1 and v.LingV==40000 and not p.iris.left.gone)
doc.FightBody.IsFighting=false
accept=offer()
v.LingV=499
accept(0)
assert(m.salve==1 and not p.iris.left.gone)
v.LingV=40000
accept=offer()
m.focus=2
accept(0)
assert(m.salve==1 and not p.iris.left.gone)
m.focus=1
install()
assert(p.rinne.donated=="left" and p.iris.left.gone and not p.iris.right.gone)
assert(R:Owner(n,p) and R:Owner(v,q) and not R:Native(n,p) and not R:Native(v,q))
assert(r.personal.owner==1 and r.personal.first.id=="limbo" and r.personal.first.xp==0)
assert(r.personal.second.id=="winter" and r.personal.second.cd==31)
assert(r.personal~=p.rinne.personal and not r.paths and not r.donated)
key("Offer",n)
assert(not m.ringRequest)
key("Awaken",n)
key("Offer",v)
assert(not m.ringRequest)
key("Toggle")
key("Armor")
assert(R:Active(p) and not (p.iris.armor and p.iris.armor>0))
key("Toggle")
key("Awaken",v)
reload()
key("Card")
key("RinneMenu")
assert(env.dialog().msg:find("ци ×3"))
choose("Закрыть")
key("Toggle")
assert(q.active and R:Active(q) and not v.features.NR_Bandage and v.features.NR_Rinne_1)
tick(1)
assert(v.LingV==39500-36 and math.abs(r.load-.16)<1e-6 and not q.fault)
v.FightBody.IsFighting=true
key("Path1")
assert(v.LingV==39500-36-720 and math.abs(r.load-20.16)<1e-6)
reload()
assert(q.active and r.paths.cd.push>0 and p.rinne.stage==5)
r.stage,r.xp,r.load=3,400,0
tick(1)
local before=v.LingV
key("PathPersonalFirst")
assert(before-v.LingV==1350 and r.personal.first.xp==5 and p.rinne.personal.first.xp==95)
assert(math.abs(r.load-18.3*2*.88)<1e-6)
tick(1)
assert(not r.personal.shadows and not q.fault)
key("Toggle")
local rest=v.LingV
tick(2)
assert(v.LingV==rest and v.features.NR_Bandage and not v.features.NR_Rinne_3)
key("Toggle")
v.LingV=1
tick(1)
assert(not q.active and v.features.NR_Bandage and v.effects.NR_RinneFaint and r.lock==10)
v.LingV=40000
key("Toggle")
assert(not q.active)
tick(10)
key("Toggle")
assert(q.active)
r.load=99.99
tick(1)
assert(not q.active and r.lock==DAY_SECOND and v.features.NR_Bandage)
key("Toggle")
assert(not q.active)
write("Single-eye transfer, confirmations, no redonation, separate mastery, payments, fainting and overload passed")
for _,eternal in ipairs({false,true}) do
    setup()
    q=env.grant(v)
    q.iris.eternal=eternal
    q.iris.left.skill=3
    local left=q.iris.left
    install("Правый")
    assert(q.iris.ring=="right" and q.iris.left==left and not q.iris.right and q.iris.displaced)
    key("Toggle")
    v.FightBody.IsFighting=true
    key("Both")
    assert(left.cd>0 and r.load==16)
    key("RinneSwitch")
    assert(q.active and not R:Active(q) and v.features.NR_Bandage)
    assert(v.features[eternal and "NR_Gaze_5" or "NR_Gaze_4"])
    key("RinneSwitch")
    assert(R:Active(q) and not v.features.NR_Bandage)
    if not eternal then
        key("RinneSwitch")
        left.sight=0
        ctx.mods.NR_Iris:Refresh(v,q)
        assert(not q.active and v.features.NR_Bandage)
        key("Toggle")
        assert(R:Active(q) and not v.features.NR_Bandage)
    end
end
setup()
v.features.NR_Blood_Hyuga=true
ctx.mods.NR_Clans:Select(v)
m.focus=1
install()
key("Toggle")
key("Both")
assert(v.effects.NR_Byakugan and v.features.NR_Rinne_1 and q.clan.cd.basic>0)
setup()
v.features.NR_Blood_Uchiha=true
v.features.NR_Eye_Sharingan_2=true
install()
key("Toggle")
assert(v.features.NR_Gaze_2 and v.features.NR_Rinne_1)
key("RinneSwitch")
assert(v.features.NR_Gaze_2 and not v.features.NR_Rinne_1 and v.features.NR_Bandage)
key("Toggle")
assert(not v.features.NR_Gaze_2)
setup()
install()
local extra=env.person(6,1)
env.grant(extra)
key("Awaken",extra)
key("Doctor",doc)
local C=ctx.mods.NR_Clinic
key("Offer",v)
C:Choice(extra,"left")
assert(not m.clinic and not q.iris.left and m.salve==1)
key("Offer",v)
C:Choice(extra,"right")
C:Choice(v,"accept")
assert(q.iris.right and q.iris.right.owner==6 and r.other=="right" and r.implant==1)
assert(q.iris.ring=="left" and m.salve==0 and m.people[6].iris.right.gone)
reload()
assert(q.iris.right.owner==6 and r.personal.owner==1)
setup()
install()
r.stage,r.xp=5,1400
key("Toggle")
local O=ctx.mods.NR_Outer
local dead=actors[6]
dead.IsAlive,dead.IsCorpse=false,true
O:Death(dead)
local qi=v.LingV
assert(O:Bind(v,q,"deva",assert(m.remains["6"])))
assert(qi-v.LingV==1200 and math.abs(r.load-12.16)<1e-6)
assert(O:Toggle(v,q,"deva"))
qi=v.LingV
tick(1)
assert(qi-v.LingV==75+30)
v.FightBody.IsFighting=true
qi=v.LingV
key("Path17")
assert(qi-v.LingV==540 and r.paths.spirit)
qi=v.LingV
tick(1)
assert(qi-v.LingV==75+30+18)
write("Independent second donor, occupied socket protection, Outer Path and summon multipliers passed")
write("Right graft, Mangekyo and Eternal, Hyuga cast and Sharingan mode combinations passed")
end
