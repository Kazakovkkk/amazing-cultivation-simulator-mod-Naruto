-- Run from project root, optionally passing an SVG filename. Drives the same
-- geometry used by Unity and the same overlay primitives used by FairyGUI.
local mods={}
GameMain={}
function GameMain:NewMod(name) mods[name]={} return mods[name] end
function GameMain:GetMod(name) return mods[name] end
dofile('NarutoUniverse/Scripts/NR_Karma.lua')
dofile('NarutoUniverse/Scripts/NR_Iris.lua')
dofile('NarutoUniverse/Scripts/NR_Art.lua')
dofile('NarutoUniverse/Scripts/NR_Lunar.lua')
dofile('NarutoUniverse/Scripts/NR_Shrine.lua')
dofile('NarutoUniverse/Scripts/NR_Heir.lua')
dofile('NarutoUniverse/Scripts/NR_Moon.lua')
dofile('NarutoUniverse/Scripts/NR_MoonBook.lua')
dofile('NarutoUniverse/Scripts/NR_Family.lua')
dofile('NarutoUniverse/Scripts/NR_House.lua')
dofile('NarutoUniverse/Scripts/NR_Clans.lua')
dofile('NarutoUniverse/Scripts/NR_ClanBook.lua')
dofile('NarutoUniverse/Scripts/NR_Elements.lua')
dofile('NarutoUniverse/Scripts/NR_ElementBook.lua')
dofile('NarutoUniverse/Scripts/NR_Rinne.lua')
dofile('NarutoUniverse/Scripts/NR_Six.lua')
dofile('NarutoUniverse/Scripts/NR_Naraka.lua')
dofile('NarutoUniverse/Scripts/NR_RinneBook.lua')
dofile('NarutoUniverse/Scripts/NR_Gravity.lua')
dofile('NarutoUniverse/Scripts/NR_Paths.lua')
dofile('NarutoUniverse/Scripts/NR_Souls.lua')
dofile('NarutoUniverse/Scripts/NR_PathBook.lua')
dofile('NarutoUniverse/Scripts/NR_Duel.lua')
dofile('NarutoUniverse/Scripts/NR_Tensei.lua')
dofile('NarutoUniverse/Scripts/NR_Raid.lua')
dofile('NarutoUniverse/Scripts/NR_RaidBook.lua')
dofile('NarutoUniverse/Scripts/NR_Ring.lua')
dofile('NarutoUniverse/Scripts/NR_Personal.lua')
dofile('NarutoUniverse/Scripts/NR_PersonalBook.lua')
dofile('NarutoUniverse/Scripts/NR_PersonalFX.lua')
dofile('NarutoUniverse/Scripts/NR_Outer.lua')
dofile('NarutoUniverse/Scripts/NR_OuterBook.lua')
local E,A=mods.NR_Iris,mods.NR_Art
local out={}
local function add(line) out[#out+1]=line end
local function esc(s)
    return (s:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"))
end
add('<svg xmlns="http://www.w3.org/2000/svg" width="1472" height="1640" viewBox="0 0 736 820" font-family="DejaVu Sans"><rect width="736" height="820" fill="#141119"/>')
local function primitive(kind,x,y,w,h,hex,value,size)
    if kind=="rect" then
        add(string.format('<rect x="%g" y="%g" width="%g" height="%g" fill="#%s"/>',x,y,w,h,hex))
    elseif kind=="disk" then
        add(string.format('<circle cx="%g" cy="%g" r="%g" fill="#%s"/>',x+w/2,y+w/2,w/2,hex))
    else
        local limit=math.floor(w/size/0.55)
        local text=""
        local function emit()
            add(string.format('<text x="%g" y="%g" font-size="%d" fill="#%s">%s</text>',x,y+size,size,hex,esc(text)))
            text=""
            y=y+size*1.25
        end
        for word in value:gmatch("%S+") do
            if text~="" and utf8.len(text.." "..word)>limit then emit() end
            text=text..(text=="" and "" or " ")..word
        end
        emit()
    end
end
local n={ID=50,IsAlive=true,ViewPos={x=1,y=4,z=3},GetName=function() return "Рэй Учиха" end}
local a={eternal=true,color=3,weapon=1,xp=160,armorCD=0,
    left={name="Рэй Учиха",skill=3,sight=100,pattern=6,cd=18},
    right={name="Рэй Учиха",skill=4,sight=100,pattern=13,cd=0},
    legacy={name="Хару",skill=2,cd=0}, history="Пробуждение через просветление\nВечная форма · Хару"}
local p={iris=a,mastery=100,active=true}
A:Layout(n,p,primitive)
primitive("text",23,589,690,30,"E6B676","СУСАНОО    /    ПЯТЬ ФОРМ",14)
local last=0
for level=1,5 do
    local cx=72+(level-1)*147
    local scale=level==5 and 15 or level==1 and 32 or 23
    local count=0
    A:Geometry("guard",level,1,function(points,thickness)
        local coords={}
        for _,v in ipairs(points) do
            local x,y,z=table.unpack(v)
            coords[#coords+1]=string.format("%.2f,%.2f",cx+(x*0.94-z*0.34)*scale,741-(y*0.93+z*0.35+x*0.08)*scale)
        end
        add(string.format('<polyline points="%s" stroke="#55E7BC" stroke-opacity=".85" stroke-width="%g" fill="none" stroke-linejoin="round"/>',table.concat(coords," "),thickness*scale))
        count=count+1
    end)
    assert(count>last)
    last=count
    add(string.format('<text x="%d" y="790" font-size="12" fill="#FAEDD9" text-anchor="middle">%s</text>',cx,level==5 and "Совершенная" or E.forms[level]))
end
add('</svg>')
if arg[1] then local f=assert(io.open(arg[1],"w")) f:write(table.concat(out,"\n")) f:close() end

do
    local mixed={iris={left=a.left,ring="right",color=3,weapon=1,xp=0,armorCD=0,borrowed=true,
        history="Правый Риннеган от Хару · личная техника откроется на III стадии"},
        mastery=32,active=true,rinne={stage=1,selected=true,lock=0,implant=8,origin="Хару",partner="Мангекё"}}
    out={}
    add('<svg xmlns="http://www.w3.org/2000/svg" width="1472" height="1132" viewBox="0 0 736 566" font-family="DejaVu Sans">')
    A:Layout(n,mixed,primitive)
    add('</svg>')
    local card=table.concat(out,"\n")
    assert(card:find("Хару") and card:find("Риннеган") and card:find("Мангекё") and card:find("×3"))
    if arg[11] then local f=assert(io.open(arg[11],"w")) f:write(card) f:close() end
end

-- Check lifecycle through small substitutes for the rendering objects.
local destroyed,created,lines,children=0,0,0,0
local function new()
    created=created+1
    return {transform={SetParent=function() end},AddComponent=function()
        lines=lines+1
        return {SetPosition=function(self,i,point) assert(i>=0 and i<self.positionCount and point.x) end}
    end}
end
local function ui()
    return {textFormat={},onClick={Add=function() end}, SetXY=function() end,SetSize=function() end,
        SetScale=function() end,DrawRect=function() end,DrawEllipse=function() end,
        AddChild=function() children=children+1 end,Dispose=function(self) self.dead=true end}
end
local root=ui()
root.width,root.height=1366,768
CS={FairyGUI={GRoot={inst=root},GTextField=ui,GGraph=ui,GComponent=ui,AutoSizeType={None=0}},
    UnityEngine={Color=function(...) return {...} end, Vector3=function(x,y,z) return {x=x,y=y,z=z} end,
        Shader={Find=function() return true end},GameObject=new,Material=new,
        Object={Destroy=function() destroyed=destroyed+1 end}}}
typeof=function() end
ThingMgr={FindThingByID=function(_,id) assert(id==n.ID) return n end}
mods.NarutoUniverse={people={[n.ID]=p}}
local family={members={},homes={},seconds=0,count=3,focus=3}
mods.NarutoUniverse.family=family
local F,H=mods.NR_Family,mods.NR_House
for id,person in ipairs({"Мэйлин","Шэнь","Мин","Линь","Юэ","Янь","Аки","Жэнь","Лян"}) do
    local level=id<5 and 1 or id<7 and 2 or 3
    local m={id=id,name=person,blood=id==1 or id>=5 and id~=6,gen=level,mixed=id==5 or id>6}
    if m.blood then m.name=person.." Учиха" end
    if id>=5 then m.home=math.min(3,id-4) end
    if id>=7 then m.age=(id-7)*6+5 m.sex=id%2+1 end
    if id==8 then m.lesson=1 end
    if id==9 then m.lesson=2 end
    family.members["p"..id]=m
end
family.homes.h1={mother=1,father=2}
family.homes.h2={mother=3,father=4}
family.homes.h3={mother=5,father=6,id=3,count=3,page=1,kids={k1=9,k2=8,k3=7}}
for i,m in pairs(family.members) do
    m.lines={Uchiha=m.blood or nil,Hyuga=(m.id==3 or m.id==6 or m.id>=7) or nil}
end
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1560" height="1088" viewBox="0 0 780 544" font-family="DejaVu Sans">')
H:Layout(F:House(3),primitive)
add("</svg>")
do
    local prev=out
    local members=family.members
    members.p2.otsutsuki=100
    members.p5.otsutsuki=F:Origin(family.homes.h1)
    for i=7,9 do members["p"..i].otsutsuki=F:Origin(family.homes.h3) end
    out={}
    add('<svg xmlns="http://www.w3.org/2000/svg" width="1560" height="1088" viewBox="0 0 780 544" font-family="DejaVu Sans">')
    H:Layout(F:House(3),primitive)
    add("</svg>")
    local card=table.concat(out,"\n")
    for _,text in ipairs({"Ооцуцуки · 100%","Ооцуцуки 50% · Учиха","Ооцуцуки 25% · 2 клана"}) do
        assert(card:find(text,1,true),text)
    end
    if arg[14] then local f=assert(io.open(arg[14],"w")) f:write(card) f:close() end
    for _,v in pairs(members) do v.otsutsuki=nil end
    out=prev
end
if arg[2] then local f=assert(io.open(arg[2],"w")) f:write(table.concat(out,"\n")) f:close() end
H:Key("NR_FamilyTree")
assert(A.panel and A.panelKind=="family")
H:Key("NR_FamilyTree")
assert(not A.panel)
local B=mods.NR_ClanBook
n.LuaHelper={CheckFeature=function(_,f) return f=="NR_Blood_Hyuga" or f=="NR_Blood_Senju" or f=="NR_Blood_Uzumaki" end}
n.LingV=4000
p.clan={school="Hyuga",partner="Senju",training=false,xp={Hyuga=100,Senju=100,Uzumaki=46},cd={advanced=17}}
n.GetName=function() return "Лян" end
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1584" height="1064" viewBox="0 0 792 532" font-family="DejaVu Sans">')
B:Layout(n,p,primitive)
add("</svg>")
if arg[3] then local f=assert(io.open(arg[3],"w")) f:write(table.concat(out,"\n")) f:close() end
B:Card(n,p)
assert(A.panel and A.panelKind=="clans")
do
    p.clan.shrine={awake=true}
    local s=mods.NR_Lunar:State(p)
    s.xp,s.active,s.orbs,s.regen,s.heat,s.wardCD=75,true,6,4,270,11
    out={}
    add('<svg xmlns="http://www.w3.org/2000/svg" width="1584" height="1316" viewBox="0 0 792 658" font-family="DejaVu Sans">')
    B:Layout(n,p,primitive)
    add("</svg>")
    local preview=table.concat(out,"\n")
    assert(preview:find("Сферы 6/9") and preview:find("Нагрузка") and preview:find("Тенсейган") and preview:find("клинок"))
    if arg[15] then local f=assert(io.open(arg[15],"w")) f:write(preview,"\n") f:close() end
    B:Card(n,p)
    assert(A.panel and A.panelKind=="clans")
    p.clan.shrine=nil
end
local book=mods.NR_ElementBook
p.elements={first="wind",second="water",innate="wind",training=true,
    rate={fire=87,wind=125,bolt=90,earth=96,water=112},
    xp={fire=14,wind=92,bolt=0,earth=43,water=75},cd={water=12},known={wind_water=true}}
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1640" height="1100" viewBox="0 0 820 550" font-family="DejaVu Sans">')
book:Layout(n,p,primitive)
add("</svg>")
if arg[4] then local f=assert(io.open(arg[4],"w")) f:write(table.concat(out,"\n")) f:close() end
local old=A.panel
book:Card(n,p)
assert(old.dead and A.panel and A.panelKind=="elements")
book:Key("NR_ElementCard")
assert(not A.panel)
local rb,R=mods.NR_RinneBook,mods.NR_Rinne
local r=R:State(p)
r.route,r.stage,r.xp,r.load,r.selected="peace",3,560,47,true
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1600" height="1044" viewBox="0 0 800 522" font-family="DejaVu Sans">')
rb:Layout(n,p,primitive)
add("</svg>")
if arg[5] then local f=assert(io.open(arg[5],"w")) f:write(table.concat(out,"\n")) f:close() end
local pb,paths=mods.NR_PathBook,mods.NR_Paths
local practice=paths:State(r)
practice.deva,practice.asura,practice.cd.push=76,42,11
n.FightBody={IsFighting=true}
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1756" height="1248" viewBox="0 0 878 624" font-family="DejaVu Sans">')
pb:Layout(n,p,primitive)
add("</svg>")
if arg[6] then local f=assert(io.open(arg[6],"w")) f:write(table.concat(out,"\n")) f:close() end
pb:Card(n,p)
assert(A.panel and A.panelKind=="paths")
pb:Key("NR_PathCard")
assert(not A.panel)
practice.human,practice.preta,practice.reserve=58,44,450
practice.memory,practice.guard={time=18},{id="absorb",time=9,budget=370}
practice.cd.read,practice.cd.drainQi=15,19
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1756" height="1248" viewBox="0 0 878 624" font-family="DejaVu Sans">')
pb:Layout(n,p,primitive,true)
add("</svg>")
if arg[7] then local f=assert(io.open(arg[7],"w")) f:write(table.concat(out,"\n")) f:close() end
pb:Card(n,p,true)
assert(A.panel and A.panelKind=="souls")
pb:Key("NR_PathSouls")
assert(not A.panel)
r.stage,practice.animal,practice.cd.hound=4,24,8
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1684" height="1032" viewBox="0 0 842 516" font-family="DejaVu Sans">')
pb:AnimalLayout(n,p,primitive)
add("</svg>")
if arg[8] then local f=assert(io.open(arg[8],"w")) f:write(table.concat(out,"\n")) f:close() end
pb:AnimalCard(n,p)
assert(A.panel and A.panelKind=="animals")
pb:Key("NR_PathAnimals")
assert(not A.panel)
for _,id in ipairs({"hound","falcon","crab","rhino"}) do
    practice.spirit={id=id,x=4,y=1,z=2,yaw=30}
    A:OnStep(0.1)
    local f=A.spirits[n.ID]
    assert(not A.disabled and f.kind==id and #f.joints>=2)
    practice.spirit.x=9
    local prev=f.joints[1].transform.localEulerAngles
    A:OnStep(0.2)
    local cur=f.joints[1].transform.localEulerAngles
    assert(f.root.transform.position.x>4 and f.root.transform.position.x<9)
    assert(cur.x~=prev.x or cur.y~=prev.y or cur.z~=prev.z)
end
practice.spirit=nil
A:OnStep(0.1)
assert(not next(A.spirits))
local O,links=mods.NR_Outer,mods.NR_OuterBook
local t=O:State(p)
local names={"Линь","У Мин","Цзян","Хару","Синь","Мэйлин"}
r.stage=5
for i,k in ipairs(O.order) do
    t.slots[k]={id=i+77,name=names[i],level=5+i,on=true,hp=100-i*6,x=2*i,y=2,z=4,yaw=30,delay=1}
end
A:OnStep(0.25)
for i,k in ipairs(O.order) do
    local f=assert(A.links[77+i])
    assert(f.role==k and f.root.transform.position.x==2*i and #f.joints>=2)
    f.link.x=f.x+3
end
A:OnStep(0.2)
assert(A.links[78].root.transform.position.x>2 and not A.disabled)
t.slots.human.on=false
t.slots.human.hp=0
t.slots.preta.on=false
A:OnStep(0.1)
assert(not A.links[80] and not A.links[81] and A.links[82])
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1708" height="1096" viewBox="0 0 854 548" font-family="DejaVu Sans">')
links:Layout(n,p,primitive)
add("</svg>")
do
    local six=mods.NR_Six
    local saved=out
    practice.naraka,practice.spirit=32,{id="crab",time=15}
    local d=six:Read(n,p)
    assert(d.rate=="106,75 ци/с",d.rate)
    assert(#d.rows==6 and d.rows[5].note=="Мастерство 30%" and d.rows[6].open==4)
    out={}
    add('<svg xmlns="http://www.w3.org/2000/svg" width="1712" height="1116" viewBox="0 0 856 558" font-family="DejaVu Sans">')
    six:Layout(d,primitive)
    add("</svg>")
    local card=table.concat(out,"\n")
    if arg[13] then local f=assert(io.open(arg[13],"w")) f:write(card) f:close() end
    out=saved
    six:Card(n,p)
    assert(A.panel and A.panelKind=="six")
    A:Close()
    practice.naraka,practice.spirit=0,nil
end
if arg[9] then local f=assert(io.open(arg[9],"w")) f:write(table.concat(out,"\n")) f:close() end
links:Card(n,p)
assert(A.panel and A.panelKind=="links")
pb:Key("NR_PathLinks")
assert(not A.panel)
O:Stop(nil,t)
A:OnStep(0.1)
assert(not next(A.links))
for stage=1,5 do
    r.stage=stage
    rb:Card(n,p)
    assert(A.panel and A.panelKind=="rinne")
    rb:Key("NR_RinneCard")
    assert(not A.panel)
    A:Card(n,p)
    assert(A.panel and A.panelKind=="eyes")
    A:Close()
end
r.stage,r.selected=0,false
r.days.peace=145
rb:Card(n,p)
assert(A.panel and A.panelKind=="rinne")
A:Close()
children=0
A:Card(n,p)
assert(A.panel and children>85)
A:Close()
assert(not A.panel)
a.armor,a.form=18,5
for _,kind in ipairs({"fire","blades","void","seal","drain","illusion","mirror","rift","armor","awake","sight","chains","ward","grove","roots"}) do A:Flash(n,kind,3) end
A:OnStep(0.1)
assert(not A.disabled and #A.flashes==15 and lines>90 and A.guards[n.ID])
A:OnStep(2)
assert(#A.flashes==0)
for _,def in pairs(mods.NR_Elements.skills) do A:Flash(n,def.fx,3) end
A:OnStep(0.25)
assert(#A.flashes==15 and not A.disabled)
A:Flash(n,"rinne",1)
assert(#A.flashes==16 and not A.disabled)
A:OnStep(2)
assert(#A.flashes==0)
local from,to={x=1,y=4,z=3},{x=13,y=4,z=3}
for _,kind in ipairs(paths.order) do A:Flash(n,kind,1,from,to) end
A:OnStep(0.4)
assert(#A.flashes==16 and not A.disabled)
local rocket=A.flashes[6].root.transform
assert(rocket.position.x==7 and rocket.position.y>6 and A.flashes[7].root.transform.localScale.z==1)
assert(A.flashes[1].root.transform.localScale.x>3 and A.flashes[3].root.transform.position.x==from.x)
A:OnStep(1)
assert(#A.flashes==0)
local before=lines
do
    local book,H=mods.NR_RaidBook,mods.NR_Raid
    local state=H:Restore()
    mods.NarutoUniverse.raid=state
    out={}
    add('<svg xmlns="http://www.w3.org/2000/svg" width="1672" height="1052" viewBox="0 0 836 526" font-family="DejaVu Sans">')
    book:Layout(state,primitive)
    add('</svg>')
    local card=table.concat(out,"\n")
    for _,k in ipairs(H.order) do assert(card:find(H.types[k].name,1,true)) end
    assert(card:find("11,1%%") and card:find("0,1%%"))
    if arg[12] then local f=assert(io.open(arg[12],"w")) f:write(card) f:close() end
    book:Card()
    assert(A.panel and A.panelKind=="raid")
    A:Close()
    local original=ThingMgr.FindThingByID
    local foe={ID=201,IsAlive=true,Camp=2,ViewPos=n.ViewPos,FightBody={IsFighting=true}}
    g_emFightCamp={Player=1,Enemy=2}
    function ThingMgr:FindThingByID(id) if id==201 then return foe else return original(self,id) end end
    state.seen["201"]={id=201,kind="eternal",shell=10,guarding=true}
    A:OnStep(.1)
    assert(not A.disabled and A.guards[201] and lines>before)
    foe.Camp=1
    A:OnStep(.1)
    assert(not A.guards[201])
    state.seen={}
    ThingMgr.FindThingByID=original
end
before=lines
local G,bookG=mods.NR_Personal,mods.NR_PersonalBook
r.stage,r.selected=3,true
r.personal={owner=n.ID,first={id="limbo",xp=75,cd=0},second={id="winter",xp=45,cd=18},revealed=true}
out={}
add('<svg xmlns="http://www.w3.org/2000/svg" width="1680" height="928" viewBox="0 0 840 464" font-family="DejaVu Sans">')
bookG:Layout(n,p,r.personal,primitive)
add("</svg>")
if arg[10] then local f=assert(io.open(arg[10],"w")) f:write(table.concat(out,"\n")) f:close() end
bookG:Card(n,p)
assert(A.panel and A.panelKind=="personal")
pb:Key("NR_PathPersonalCard")
assert(not A.panel)
for _,id in ipairs(G.order) do
    if id=="limbo" then
        for i=1,4 do A:Personal(n,id,4,from,to,n.ID,i,4) end
    else A:Personal(n,id,4,from) end
end
A:Personal(n,"impact",4,from)
A:Personal(n,"shock",4,from)
A:Personal(n,"mark",4,from)
A:OnStep(0.35)
assert(not A.giftWarn and not A.disabled and #A.flashes==16 and lines>before+120)
local first=A.flashes[1].root.transform
local prev=first.position.z
A:OnStep(0.39)
assert(first.position.z~=prev and not A.giftWarn)
assert(first.position.x~=A.flashes[2].root.transform.position.x)
A:OnStep(3)
assert(#A.flashes==0 and not A.giftWarn)
r.stage,r.selected=0,false
print("Personal card, all ten techniques, moving shadows, marks and shockwave passed")
before=lines
A:Flash(n,"moon",1)
A:OnStep(0.25)
assert(lines>=before+13 and #A.flashes==1 and not A.disabled)
local gate=A.flashes[1].root.transform
local oldSize=gate.localScale.y
A:OnStep(1.0)
assert(gate.localScale.y>oldSize and gate.localEulerAngles.y>0)
A:OnStep(1.5)
assert(#A.flashes==0)
print("Moon gate, three generations of percentages and effect cleanup passed")
before=lines
A:Flash(n,"lunar",1)
A:OnStep(0.2)
assert(lines>=before+25 and #A.flashes==1 and not A.disabled)
local flower=A.flashes[1].root.transform
local bud=flower.localScale.y
A:OnStep(1.2)
assert(flower.localScale.y>bud and flower.localEulerAngles.y>0)
A:OnStep(2.1)
assert(#A.flashes==0)
print("Lunar shrine awakening rosette, rotation and disposal passed")
do
    local old=lines
    A:Flash(n,"silver",1,{x=3,y=1,z=9})
    A:OnStep(0.1)
    local tr=A.flashes[1].root.transform
    local size=tr.localScale.x
    assert(lines>=old+11 and tr.localEulerAngles.y<0)
    A:OnStep(0.65)
    assert(tr.localScale.x>size and tr.position.x==3 and tr.position.z==9)
    A:OnStep(0.9)
    assert(not A.disabled and #A.flashes==0)
    print("Silver Wheel expanding spirals, fixed center and cleanup passed")
    local a,b={x=3,y=0,z=5},{x=3,y=0,z=29}
    old=lines
    A:Flash(n,"goldAim",1,a,b,.5)
    A:OnStep(.125)
    local mark=A.flashes[1].root.transform
    assert(lines==old+7 and mark.localScale.x==1 and mark.localEulerAngles.y==0)
    assert(mark.position.x==3 and mark.position.z==5)
    A:ClearAim(a)
    assert(#A.flashes==0)
    A:Flash(n,"goldAim",1,a,b,.5)
    A:OnStep(.51)
    assert(#A.flashes==0)
    A:Flash(n,"goldBlade",1,a,b)
    A:OnStep(.05)
    local blade=A.flashes[1].root.transform
    assert(blade.localScale.x<1 and lines==old+25)
    A:OnStep(.2)
    assert(blade.localScale.x==1 and blade.localEulerAngles.y==0 and blade.position.z==5)
    A:OnStep(.5)
    assert(#A.flashes==0 and not A.disabled)
    print("Golden Wheel fixed warning, cancellation, blade growth and disposal passed")
    old=lines
    A:Flash(n,"karmaOpen",8)
    A:OnStep(.1)
    assert(lines==old+10)
    A:OnStep(.9)
    A:Flash(n,"karmaSmall",1)
    A:OnStep(.1)
    local shrink=A.flashes[1].root.transform
    local initial=shrink.localScale.x
    A:OnStep(1.6)
    assert(shrink.localScale.x<initial and shrink.localScale.x<.2)
    A:OnStep(1.22)
    assert(shrink.localScale.x>.5)
    A:OnStep(.15)
    old=lines
    A:Flash(n,"karmaRods",1,a,b)
    A:OnStep(.06)
    local volley=A.flashes[1].root.transform
    assert(lines==old+9 and volley.localScale.x<.25)
    A:OnStep(.35)
    assert(volley.position.z==b.z and volley.localScale.x==1)
    A:OnStep(.2)
    assert(#A.flashes==0 and not A.disabled)
    print("Kokugan eight spokes, shrinking contour, three growing rods and disposal passed")
end
do
    local old=p.clan
    local mantle={active=true,orbs=3}
    p.clan={shrine={awake=true,mantle=mantle}}
    A:OnStep(0.1)
    local f=assert(A.mantles[n.ID])
    assert(#f.joints==6 and f.count==3 and not A.mantleWarn)
    local pos=f.joints[1].transform.localPosition
    local first=created
    local orig=n.ViewPos
    n.ViewPos={x=17,y=2,z=8}
    A:OnStep(0.5)
    assert(f.root.transform.position.x==17 and f.joints[1].transform.localPosition.x~=pos.x)
    assert(created==first and f.joints[1].transform.localPosition.x==f.joints[2].transform.localPosition.x)
    for _,count in ipairs({1,0,9}) do
        local gone=destroyed
        mantle.orbs=count
        A:OnStep(0.1)
        assert(#A.mantles[n.ID].joints==2*count and destroyed==gone+2)
    end
    mantle.active=false
    A:OnStep(0.1)
    assert(not A.mantles[n.ID])
    A:Flash(n,"lunarWard",1)
    A:OnStep(5.8)
    assert(#A.flashes==1 and A.flashes[1].root.transform.position.x==17)
    A:OnStep(0.3)
    assert(#A.flashes==0 and not A.disabled)
    p.clan,n.ViewPos=old,orig
end
do
    local old,lookup,list,camps=p.clan,ThingMgr.FindThingByID,ThingMgr.NpcList,g_emFightCamp
    local ally={ID=70,IsAlive=true,ViewPos={x=6,y=0,z=3}}
    local foe={ID=71,IsAlive=true,Camp=2,ViewPos={x=9,y=0,z=3},FightBody={IsFighting=true}}
    g_emFightCamp={Player=1,Enemy=2}
    ThingMgr.NpcList={Count=2,[0]=ally,[1]=foe}
    function ThingMgr:FindThingByID(id)
        if id==70 then return ally end
        if id==71 then return foe end
        return lookup(self,id)
    end
    local g={allyId=70,left=14.9,nextHit=.9}
    local cloak={active=true,orbs=0,guardian=g}
    p.clan={shrine={awake=true,mantle=cloak}}
    A:OnStep(.1)
    local f=assert(A.sentinels[n.ID])
    local tr=f.root.transform
    assert(not A.sentinelWarn and #f.joints>=12 and tr.localScale.y<1)
    assert(math.abs(tr.position.x-4.4)<.001 and math.abs(tr.localEulerAngles.y-90)<.01)
    local arm
    for _,j in ipairs(f.joints) do if j.side==1 then arm=j.transform end end
    local angle=arm.localEulerAngles.x
    ally.ViewPos={x=9,y=0,z=1}
    g.left,g.nextHit=14.1,.1
    A:OnStep(.8)
    assert(tr.position.x==9 and tr.localEulerAngles.y==0 and tr.localScale.x==1)
    assert(arm.localEulerAngles.x<angle-45)
    A:GuardianHit(n,ally,foe)
    A:OnStep(.1)
    assert(#A.flashes==1 and A.flashes[1].kind=="moonImpact")
    if arg[16] then dofile("tests/guardian_preview.lua")(A,n,g,f,arg[16]) end
    g.left,g.nextHit=.2,1.2
    A:OnStep(.3)
    assert(tr.localScale.x<=.51 and #A.flashes==0)
    cloak.guardian=nil
    A:OnStep(.1)
    assert(not A.sentinels[n.ID] and A.mantles[n.ID] and not A.disabled)
    cloak.guardian=g
    A:OnStep(.1)
    assert(A.sentinels[n.ID])
    A:Cleanup()
    assert(not next(A.sentinels) and not next(A.mantles))
    p.clan,ThingMgr.FindThingByID,ThingMgr.NpcList,g_emFightCamp=old,lookup,list,camps
    print("Guardian model, direction, joints, attack, impact, expiry and cleanup passed")
end
print("Lunar mantle, moving sphere cores, rings, empty orbit and six-second ward cleanup passed")
before=lines
for _,kind in ipairs({"strain","collapse"}) do
    A:Flash(n,kind,1)
    A:OnStep(0.10)
    local tr=A.flashes[1].root.transform
    local size=tr.localScale.x
    A:OnStep(0.48)
    assert(#A.flashes==1 and lines>=before+18 and tr.localEulerAngles.y~=0)
    assert(kind=="strain" and tr.localScale.x>size or kind=="collapse" and tr.localScale.x<size)
    A:OnStep(0.62)
    assert(#A.flashes==0 and not A.disabled)
    before=lines
end
print("Strain warning and overload contraction, rotation and disposal passed")
A:Flash(n,"tensei",3)
A:OnStep(1.3)
assert(not A.disabled and #A.flashes==1 and lines>=before+19)
assert(A.flashes[1].root.transform.localScale.y>0)
A:OnStep(2)
assert(#A.flashes==0)
print("Rinne Tensei spiral, lifetime and cleanup passed")
before=lines
A:Flash(n,"naraka",1)
A:OnStep(0.5)
assert(not A.disabled and lines>=before+15 and #A.flashes==1)
local gate=A.flashes[1].root.transform
assert(gate.localScale.y>0 and gate.localEulerAngles.y==0)
A:OnStep(1.8)
assert(#A.flashes==1)
A:OnStep(0.6)
assert(#A.flashes==0)
print("Naraka gate geometry, animation and cleanup passed")
a.armor=0
A:OnStep(1)
A:Cleanup()
assert(not next(A.guards) and created==destroyed+lines)
CS.FairyGUI=nil
A.cardError=true -- intentional absence of FairyGUI in this test
local box=nil
n.LuaHelper.ShowMsgBox=function(_,msg) box=msg end
A:Card(n,p)
assert(not A.panel and box:find("Аматэрасу") and box:find("Хару") and box:find("Цукуёми"))
WorldLua={ShowMsgBox=function(_,msg) box=msg end}
H:Tree()
assert(not A.panel and box:find("Мэйлин") and box:find("Жэнь"))
B:Card(n,p)
assert(not A.panel and box:find("Хьюга") and box:find("Круг предвидения"))
book:Card(n,p)
assert(not A.panel and box:find("Лёд") and box:find("125%%") and box:find("Земля"))
rb:Card(n,p)
assert(not A.panel and box:find("Мирный путь") and box:find("250"))
r.stage,r.selected=3,true
pb:Card(n,p)
assert(not A.panel and box:find("Чибаку Тенсей") and box:find("Механическое тело"))
pb:Card(n,p,true)
assert(not A.panel and box:find("Чтение памяти") and box:find("Барьер поглощения") and box:find("450/1200"))
pb:AnimalCard(n,p)
assert(not A.panel and box:find("Гончая") and box:find("Носорог") and box:find("отозвать"))
links:Card(n,p)
assert(box:find("Линь") and box:find("Нарака") and box:find("Разрушено"))
bookG:Card(n,p)
assert(box:find("Лимбо") and box:find("Вечная зима"))
mods.NR_Six:Card(n,p)
assert(box:find("Нарака") and box:find("открыто") and box:find("Ctrl + Y",1,true))
print("Six Paths snapshot and text fallback passed")
mods.NR_RaidBook:Card()
assert(box:find("11,1%%") and box:find("Сусаноо"))
print("Raid reference, enemy armor, side change and fallback passed")
print("Six distinct projections, live movement, link removal, status card and text fallback passed")
print("Summon card, fallback text, four articulated spirits, interpolation and cleanup passed")
print("Both path panels, fallback, sixteen effects, missile trajectory and cleanup passed")
print("Rinnegan panel, both eye modes, fallback and ring FX passed")
print("Layout, all five silhouettes, scene updates and cleanup passed")
