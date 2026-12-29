return function(ctx,env)
local m,actors,tick,write=ctx.mod,ctx.actors,ctx.tick,ctx.write
local C,F=ctx.mods.NR_Clans,ctx.mods.NR_Family
local key,days,choose,reload,reset=env.key,env.days,env.choose,env.reload,env.reset
local a,b,enemy,boss=actors[1],actors[2],actors[3],actors[4]
local function found(n,display)
    key("ClanChoose",n)
    choose(display)
    choose("Подтвердить")
    choose("Закрыть")
    assert(m.focus==n.ID)
    return m.people[n.ID].clan
end
local function list(...)
    local members={Count=select("#",...)}
    for i,v in ipairs({...}) do members[i-1]=v end
    ThingMgr.NpcList=members
end
local function fighters()
    env.setup(enemy,2)
    env.setup(boss,2)
    enemy.FightBody.IsFighting=true
    boss.FightBody.IsFighting=true
    list(a,b,enemy,boss)
end
-- A legacy pregnancy has only the Uchiha boolean. A clan founded after
-- conception must not rewrite this child's blood.
reset()
key("Found",a)
local h=env.create()
env.expect()
local old=m:OnSave()
old.clanFounders=nil
old.family.homes.h1.pending.lines=nil
for _,member in pairs(old.family.members) do member.lines=nil end
m:OnLoad(old)
assert(not next(m.clanFounders) and m.founder==1)
found(b,"Хьюга")
days(30)
assert(actors[101].features.NR_Blood_Uchiha and not actors[101].features.NR_Blood_Hyuga)
days(30)
env.expect()
days(30)
assert(actors[102].features.NR_Blood_Uchiha and actors[102].features.NR_Blood_Hyuga)
assert(not actors[102].features.NR_Byakugan and not m.people[102])
assert(not old.family.homes.h1.pending.lines and not old.family.members.p2.lines)
write("0.3.0 pending birth, frozen heritage and later dual inheritance passed")

reset()
fighters()
key("ClanChoose",a)
choose("Хьюга")
local stale=env.dialog().cb
reload()
stale(0)
assert(not m.clanFounders.Hyuga)
key("ClanChoose",a)
choose("Хьюга")
choose("Отмена")
assert(not m.clanFounders.Hyuga)
key("ClanChoose",a)
choose("Хьюга")
a.FightBody.IsFighting=true
choose("Подтвердить")
assert(not m.clanFounders.Hyuga)
a.FightBody.IsFighting=false
local c=found(a,"Хьюга")
assert(c.school=="Hyuga" and not c.partner and a.features.NR_Blood_Hyuga)
assert(not C:Found(a,"Senju") and not C:Found(b,"Hyuga"))
key("Found",a)
assert(not m.founder and not a.features.NR_Blood_Uchiha)
local qi=a.LingV
key("ClanAdvanced")
key("ClanMix")
assert(a.LingV==qi)
local add=a.LuaHelper.AddModifier
a.LuaHelper.AddModifier=function() return false end
key("ClanBasic")
assert(a.LingV==qi and not c.cd.basic)
a.LuaHelper.AddModifier=add
local sightLoss="NR_Vision_6"
a.features[sightLoss]=true
key("ClanBasic")
assert(a.LingV==qi and not c.cd.basic)
a.features[sightLoss]=nil
key("ClanBasic")
assert(a.effects.NR_Byakugan and a.LingV==qi-70 and c.cd.basic==30)
key("ClanBasic")
assert(a.LingV==qi-70)
reload()
c=m.people[a.ID].clan
assert(c.cd.basic==30 and m.clanFounders.Hyuga==1)
key("ClanChoose",a)
choose("Тренироваться")
tick(60)
reload()
c=m.people[1].clan
assert(c.training and c.xp.Hyuga>1 and c.cd.basic==0)
a.LingV=0
tick(1)
assert(not c.training)
a.LingV=10000
key("ClanChoose",a)
choose("Тренироваться")
days(8)
assert(c.xp.Hyuga==100 and not c.training)
a.FightBody.IsFighting=true
qi=a.LingV
enemy.ViewPos.x=50
key("ClanAdvanced")
assert(a.LingV==qi and not boss.effects.NR_Palm)
enemy.ViewPos.x=4
key("ClanAdvanced")
assert(a.LingV==qi-107 and enemy.effects.NR_Palm and enemy.damage>0)
assert(not b.effects.NR_Palm)
a.FightBody.IsFighting=false
local uz=found(b,"Узумаки")
key("ClanChoose",b)
choose("Тренироваться")
b.FightBody.IsFighting=true
tick(159)
key("ClanAdvanced")
assert(not enemy.effects.NR_Chains)
tick(1)
assert(uz.xp.Uzumaki==40)
key("ClanAdvanced")
assert(enemy.effects.NR_Chains)
key("ClanBasic")
assert(not b.effects.NR_Sanctuary)
tick(4)
key("ClanChoose",b)
choose("Применить")
choose("Печать убежища")
assert(b.effects.NR_Sanctuary and not a.effects.NR_Sanctuary)
tick(236)
assert(not uz.training and uz.xp.Uzumaki==100)
b.FightBody.IsFighting=false
local s=found(actors[5],"Сенджу")
local extra=env.person(7,1)
list(a,b,actors[5],actors[6],extra,enemy,boss)
key("ClanBasic")
assert(actors[5].effects.NR_Grove and actors[6].effects.NR_Grove and extra.effects.NR_Grove)
assert(not a.effects.NR_Grove and not enemy.effects.NR_Grove)
s.xp.Senju=100
actors[5].FightBody.IsFighting=true
tick(4)
key("ClanAdvanced")
assert(enemy.effects.NR_Roots and not boss.effects.NR_Roots and boss.damage>0)
assert(not a.effects.NR_Roots)
write("Three founders, stale choices, costs, two training rates, target limits and six skills passed")

-- Two unrelated families. Test actual lineage transfer, not manually granted blood.
reset()
fighters()
key("Found",a)
found(b,"Хьюга")
found(actors[5],"Сенджу")
found(actors[6],"Узумаки")
local h1=assert(F:Create(1,2))
local h2=assert(F:Create(5,6))
assert(F:Plan(h1) and F:Plan(h2))
reload()
days(30)
local left=F:Child(F:House(1),1)
local right=F:Child(F:House(2),1)
local x,y=actors[left.id],actors[right.id]
assert(left.lines.Hyuga and left.lines.Uchiha and not left.lines.Senju)
assert(right.lines.Uzumaki and right.lines.Senju and not right.blood)
x:ChangeRank(2)
key("ClanChoose",x)
assert(not m.people[x.ID])
days(255)
x.sex,y.sex=2,1
y:ChangeRank(2)
local h3=assert(F:Create(x.ID,y.ID))
assert(F:Plan(h3))
days(30)
local ch=F:Child(h3,1)
local heir=actors[ch.id]
assert(#C:List(ch.lines)==4 and ch.gen==3)
assert(not m.people[ch.id] and not heir.features.NR_Eye_Sharingan_1)
days(255)
heir:ChangeRank(2)
key("ClanChoose",heir)
choose("Закрыть")
local p=m.people[ch.id]
c=p.clan
assert(not next(c.xp) and c.school=="Hyuga" and c.partner=="Uchiha")
key("Awaken",heir)
assert(heir.features.NR_Eye_Sharingan_1)
c.xp.Hyuga=100
key("Toggle")
key("ClanMix")
assert(not c.cd.pair)
key("Toggle")
heir.features.NR_Eye_Sharingan_1=nil
heir.features.NR_Eye_Sharingan_3=true
key("Toggle")
heir.FightBody.IsFighting=true
heir.ViewPos.x=2
list(heir,a,b,enemy,boss)
key("ClanMix")
assert(enemy.effects.NR_Meridian and c.cd.pair==72)
key("ClanChoose",heir)
choose("Выбор линий")
choose("Сменить вторую")
choose("Закрыть")
assert(c.partner=="Uzumaki")
reload()
p=m.people[heir.ID]
c=p.clan
assert(c.partner=="Uzumaki" and c.cd.pair==72)
tick(72)
assert(C:Blocked(heir,p,"pair"):find("Узумаки"))
c.xp.Uzumaki=100
key("ClanMix")
assert(enemy.effects.NR_EightGates and not boss.effects.NR_EightGates)
c.training=true
key("ClanChoose",heir)
choose("Выбор линий")
choose("Следующая школа")
choose("Закрыть")
assert(c.school=="Uzumaki" and not c.training and c.partner=="Uchiha")
qi=heir.LingV
key("ClanMix")
assert(heir.LingV==qi and c.cd.pair==90)
tick(90)
key("ClanMix")
assert(enemy.effects.NR_EmberSeal and m.burns["3"])
local before=enemy.damage
tick(90)
assert(enemy.damage>before and not next(m.burns))
assert(C:Rotate(heir,p,"school"))
assert(c.school=="Senju" and c.partner=="Uchiha")
c.xp.Senju=100
key("ClanMix")
assert(m.burns["3"] and m.burns["4"])
tick(80)
assert(C:Rotate(heir,p,"partner"))
key("ClanMix")
assert(heir.effects.NR_Foresight and a.effects.NR_Foresight and not enemy.effects.NR_Foresight)
tick(75)
assert(C:Rotate(heir,p,"partner"))
assert(c.partner=="Uzumaki")
key("ClanMix")
assert(enemy.effects.NR_ChainForest and not boss.effects.NR_ChainForest)
tick(90)
heir.FightBody.IsFighting=false
key("Toggle")
heir.features.NR_Eye_Sharingan_3=nil
env.grant(heir)
key("Toggle")
heir.FightBody.IsFighting=true
c.partner="Uchiha"
before=p.iris.left.sight
key("ClanMix")
assert(p.iris.left.sight<before)
tick(80)
p.iris.borrowed=true
assert(C:Blocked(heir,p,"pair"))
assert(F:Person(heir.ID).lines.Uchiha and #C:List(F:Person(heir.ID).lines)==4)
write("Four-line grandchild, independent mastery, shared cooldown, eye wear and six pair techniques passed")
local guide=assert(io.open("docs/CLANS.md"))
local commands={}
for code in guide:read("*a"):gmatch("```lua\n(.-)\n```") do
    commands[#commands+1]=assert(load(code))
end
guide:close()
assert(#commands==2)
reset()
fighters()
found(a,"Хьюга")
commands[1]()
assert(m.people[a.ID].clan.xp.Hyuga==40)
found(b,"Сенджу")
env.create()
env.expect()
days(30)
days(255)
local pupil=actors[101]
pupil:ChangeRank(2)
key("ClanChoose",pupil)
choose("Закрыть")
commands[2]()
key("ClanMix")
assert(not pupil.effects.NR_Foresight)
key("ClanChoose",pupil)
choose("Выбор линий")
choose("Следующая школа")
choose("Закрыть")
commands[2]()
key("ClanMix")
assert(pupil.effects.NR_Foresight)
reload()
local state=m.people[101].clan
assert(state.cd.pair==75 and state.xp.Hyuga==100 and state.xp.Senju==100)
write("0.4.0 guide, selected-school commands and cross-school cooldown after load passed")
dofile("tests/elements.lua")(ctx,env)
end
