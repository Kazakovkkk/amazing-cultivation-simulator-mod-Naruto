return function(ctx,setup,grant)
local B,m=ctx.mods.NR_EyeBar,ctx.mod
local n,h,e=ctx.actors[1],ctx.actors[2],ctx.actors[3]
local oldCS=CS
local oldList=ThingMgr.NpcList
local A=ctx.mods.NR_Art
local disabled=A.disabled
A.disabled=true
local function obj()
    local o={children={},textFormat={},onClick={},visible=true,onStage=true}
    function o.onClick:Add(cb) self.cb=cb end
    function o:AddChild(v) self.children[#self.children+1]=v v.parent=self end
    function o:SetXY(x,y) self.x,self.y=x,y end
    function o:SetSize(w,h) self.width,self.height=w,h end
    function o:SetScale(x,y) self.scale=x end
    function o:DrawRect(w,h,_,c) self.kind,self.color="rect",c end
    function o:DrawEllipse(w,h,c) self.kind,self.color="ellipse",c end
    function o:Dispose() self.isDisposed=true end
    function o:TransformPoint(pt,host) return {x=self.x+pt.x,y=self.y+pt.y} end
    return o
end
local host,panel,magic,cmd=obj(),obj(),obj(),obj()
host:SetSize(1366,768)
panel:SetXY(12,633)
panel:SetSize(430,135)
magic:SetXY(450,688)
magic:SetSize(390,72)
magic.numChildren=6
cmd:SetXY(450,625)
cmd:SetSize(390,54)
cmd.numChildren=0
panel.m_magicbnts,panel.m_cmdbnts,panel.m_magicplane=magic,cmd,{visible=true}
host.m_thinginfo=panel
local current={thing=n}
local time={unscaledTime=1}
CS={XiaWorld={g_emThingType={Npc=2}},Wnd_GameMain={HasInstance=true,Instance={UIInfo=host,PanelThingInfo=current}},
    UnityEngine={Time=time,Vector2=function(x,y) return {x=x,y=y} end,
        Color=function(r,g,b) return string.format("#%02X%02X%02X",math.floor(255*r+.5),math.floor(255*g+.5),math.floor(255*b+.5)) end},
    FairyGUI={GComponent=obj,GGraph=obj,GTextField=obj,AutoSizeType={None=0},AlignType={Center=1}}}
local function render()
    time.unscaledTime=time.unscaledTime+0.14
    B:OnRender()
    assert(not B.warned,"panel error")
    return B.bar
end
local function find(id)
    for _,v in ipairs(B.bar.cells) do if v.id==id then return v.box end end
    error(id)
end
local function click(id)
    local box=find(id)
    box.onClick.cb()
    render()
end
local function control(tip)
    for _,v in ipairs(B.bar.root.children) do
        if v.tooltips and v.tooltips:find(tip,1,true) then v.onClick.cb() return render() end
    end
    error(tip)
end
local svg={'<svg xmlns="http://www.w3.org/2000/svg" width="1320" height="856" viewBox="0 0 660 428" font-family="Arial">','<rect x="0" y="0" width="660" height="428" fill="#34333D"/>'}
local function capture(y)
    if not eyePreview then return end
    local function draw(v,x,y,alpha)
        if not v.visible then return end
        alpha=alpha*(v.alpha or 1)
        if v.kind=="rect" then
            table.insert(svg,string.format('<rect x="%g" y="%g" width="%g" height="%g" fill="%s" opacity="%g"/>',x,y,v.width,v.height,v.color,alpha))
        elseif v.kind=="ellipse" then
            table.insert(svg,string.format('<ellipse cx="%g" cy="%g" rx="%g" ry="%g" fill="%s" opacity="%g"/>',x+v.width/2,y+v.height/2,v.width/2,v.height/2,v.color,alpha))
        elseif v.text then
            local s=v.textFormat.size
            table.insert(svg,string.format('<text x="%g" y="%g" font-size="%d" fill="%s" text-anchor="%s" opacity="%g">%s</text>',
                x+(v.align and v.width/2 or 2),y+s+1,s,v.textFormat.color,v.align and "middle" or "start",alpha,
                v.text:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")))
        end
        for _,c in ipairs(v.children) do draw(c,x+c.x,y+c.y,alpha) end
    end
    draw(B.bar.root,(660-B.bar.root.width)/2,y,1)
end
m:OnLoad({})
for _,v in ipairs({n,h,e}) do
    setup(v,v==e and 2 or 1)
    v.ThingType,v.RaceDefName=2,"Human"
    function v.LuaHelper:GetAge() return 30 end
end
assert(not render())
-- A delayed confirmation is valid only for the same selected character.
local oldStory=WorldLua.ShowStoryBox
local answer
function WorldLua:ShowStoryBox(msg,title,options,cb) answer=cb end
n.features.NR_Blood_Uchiha=true
render()
click("awaken")
current.thing=h
answer(1)
current.thing=n
answer(1)
assert(not n.features.NR_Eye_Sharingan_1 and not m.focus)
click("awaken")
answer(0)
assert(not n.features.NR_Eye_Sharingan_1)
click("awaken")
answer(1)
assert(n.features.NR_Eye_Sharingan_1 and m.focus==n.ID)
render()
click("Toggle")
assert(m.people[n.ID].active)
click("Toggle")
assert(not m.people[n.ID].active)
ctx.write("Eye bar: delayed awakening, cancellation, single confirmation and Sharingan toggle passed")
WorldLua.ShowStoryBox=oldStory
m:OnLoad({})
n.features={}
local p,a=grant(n)
a.left.skill,a.right.skill=1,2
local bar=render()
assert(bar and bar.root.parent==host and bar.root.y+bar.root.height<=magic.y)
assert(m.focus==nil and not p.active)
local stale=find("Toggle").onClick.cb
current.thing=h
stale()
assert(not p.active and not m.focus and not render())
current.thing=n
render()
click("Toggle")
assert(m.focus==1 and p.active)
n.FightBody.IsFighting=true
render()
capture(12)
local before=n.LingV
click("Left")
assert(a.left.cd==30 and n.LingV==before-100 and B.bar.cells[2].seconds.text=="30 с")
click("Left")
assert(n.LingV==before-100)
click("Armor")
assert(a.armor>0)
click("Armor")
assert(a.armor==0)
assert(control("Свернуть").root.height==28)
assert(control("Развернуть").root.height==89)
local first=B.bar.root.x
control("Переместить")
assert(B.bar.root.x~=first)
B.side=nil
panel.m_magicplane.visible=false
cmd.numChildren=3
render()
assert(B.bar.root.y+B.bar.root.height<=cmd.y)
cmd.numChildren=0
host:SetSize(360,500)
panel:SetXY(0,365)
render()
local root=B.bar.root
assert(root.x>=0 and root.x+root.width*root.scale<=360 and root.y+root.height*root.scale<=500)
host:SetSize(1366,768)
panel:SetXY(12,633)
panel.m_magicplane.visible=true
current.thing=nil
assert(not render() and root.isDisposed)
current.thing=e
assert(not render())
current.thing={ThingType=4,ID=1}
assert(not render())
current.thing=n
panel.visible=false
assert(not render())
panel.visible=true
a.eternal=true
local r=ctx.mods.NR_Rinne:State(p)
r.stage,r.selected=5,true
render()
assert(r.paths==nil)
control("Следующая")
assert(B.bar.title=="Риннеган")
control("Следующая")
assert(B.bar.title=="Дэва" and r.paths==nil)
local s=ctx.mods.NR_Paths:State(r)
s.deva=100
s.cd.pull=11
render()
capture(117)
local beforehp=n.LingV
click("Path2")
assert(beforehp==n.LingV)
ThingMgr.NpcList={[0]=n,[1]=e,Count=2}
e.FightBody.IsFighting=true
click("Path1")
assert(n.LingV<beforehp and s.cd.push>0 and e.damage>0)
for i=1,4 do control("Следующая") end
assert(B.bar.title=="Путь Животных")
control("Следующая")
assert(B.bar.title=="Мангекё")
ctx.write("Eye bar: current actor, hidden and multiple selection, stale click, cast, cooldown, pages and resize passed")
current.thing=h
h.features.NR_Blood_Hyuga=true
render()
assert(m.people[h.ID]==nil)
click("clan")
local q=assert(m.people[h.ID])
q.clan.xp.Hyuga=100
h.PropertyMgr.BodyData={GetPart=function() return {Integrity=1} end,PartIsBroken=function() return false end}
q.clan.shrine={awake=true,nights=3}
h.features.NR_Tenseigan=true
local cloak=ctx.mods.NR_Lunar:State(q)
cloak.xp,cloak.orbs,cloak.heat=75,6,205
render()
click("ClanCloak")
assert(cloak.active and h.features.NR_LunarCloak_6)
h.FightBody.IsFighting=true
render()
assert(find("ClanGuard").tooltips:find("100%",1,true))
local previous,choice,cancel=WorldLua.ShowStoryBox
function WorldLua:ShowStoryBox(msg,title,options,cb)
    assert(title:find("Серебряное колесо",1,true))
    choice,cancel=cb,#options-1
    assert(options[#options]=="Отмена")
end
click("ClanWheel")
assert(choice)
choice(cancel)
choice=nil
function WorldLua:ShowStoryBox(msg,title,options,cb)
    assert(title:find("Золотое колесо",1,true))
    assert(msg:find("щит +0%",1,true) and options[1]:find("№3",1,true))
    choice,cancel=cb,#options-1
end
click("ClanGold")
assert(choice)
choice(cancel)
assert(not cloak.golden and not cloak.goldCD)
WorldLua.ShowStoryBox=previous
assert(cloak.orbs==6 and not cloak.wheelCD)
click("ClanBasic")
assert(h.effects.NR_Byakugan and q.clan.cd.basic==30)
n.Hp,n.MaxHp=30,100
function n.LuaHelper:GetModifierStack(k) return n.effects[k] and 1 or 0 end
click("ClanWard")
assert(cloak.orbs==4 and n.effects.NR_LunarWard)
cloak.xp,cloak.orbs,cloak.heat=100,9,180
render()
capture(222)
choice=nil
function WorldLua:ShowStoryBox(msg,title,options,cb)
    assert(title:find("Лунный страж",1,true) and options[1]:find("№1",1,true))
    choice=cb
end
click("ClanGuard")
assert(choice)
current.thing=n
choice(0)
assert(not cloak.guardian and not cloak.guardCD and cloak.orbs==9)
current.thing=h
render()
click("ClanGuard")
choice(0)
WorldLua.ShowStoryBox=previous
render()
assert(cloak.guardian and cloak.guardian.allyId==1 and cloak.orbs==0)
assert(find("ClanGuard").tooltips:find("15 с",1,true))
ctx.write("Guardian eye bar selection, active timer and tooltip passed")
local after=find("ClanCloak").onClick.cb
local old=B.bar.root
m:OnLoad(m:OnSave())
B:OnAfterLoad()
after()
assert(m.people[h.ID].clan.shrine.mantle.active and old.isDisposed)
render()
m:OnLoad({moon={phase="pact",pact=true,seals=0}})
h.features={}
h.FightBody.IsFighting=false
current.thing=h
render()
assert(B.bar.title=="Карма" and find("MoonGate"))
local cb
function WorldLua:ShowStoryBox(msg,title,options,call) cb=call end
click("MoonGate")
assert(cb)
WorldLua.ShowStoryBox=previous
assert(not ctx.mods.NR_Karma:Bind(h,"right"))
h.FightBody.IsFighting=true
function h.LuaHelper:GetModifierStack(key) return self==h.LuaHelper and h.effects[key] and 1 or 0 end
render()
assert(B.bar.title=="Кокуган")
click("KarmaEye")
local k=m.people[h.ID].karma
assert(k.active and find("KarmaRods").tooltips:find("25%",1,true))
k.xp=20
click("KarmaSmall")
assert(k.xp==25 and B.bar.cells[1].icon=="kokugan4")
capture(327)
click("KarmaRods")
assert(k.rodCD==16 and k.xp==30)
click("KarmaEye")
assert(not k.active)
ctx.write("Kokugan mouse controls, changing spokes and cooldown passed")
B:OnLeave()
assert(not B.bar)
assert(panel.m_magicbnts==magic and magic.numChildren==6 and magic.visible and #magic.children==0)
assert(not B.warned)
if eyePreview then
    local f=assert(io.open(eyePreview,"w"))
    f:write(table.concat(svg,"\n"),"\n</svg>\n")
    f:close()
end
ctx.write("Eye bar: Hyuga selection, cloak, ward, independent native list and save cleanup passed")
CS,ThingMgr.NpcList,A.disabled=oldCS,oldList,disabled
end
