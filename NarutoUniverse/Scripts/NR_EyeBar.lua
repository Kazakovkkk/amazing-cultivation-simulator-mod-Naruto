-- Independent sibling of m_thinginfo. Never modify ACS's pooled spell buttons.
local B=GameMain:NewMod("NR_EyeBar")
local function get(k) return GameMain:GetMod(k) end
local function model() return get("NR_EyeActions") end
local function selected()
    local m=get("NarutoUniverse")
    if not m or not m.people or not CS.Wnd_GameMain or CS.Wnd_GameMain.HasInstance==false then return end
    local wnd=CS.Wnd_GameMain.Instance
    local host=wnd and wnd.UIInfo
    local panel=host and host.m_thinginfo
    local current=wnd and wnd.PanelThingInfo
    if not panel or not current or not panel.onStage or not panel.visible or not host.visible then return end
    local obj=current.thing
    if not obj or obj.ThingType~=CS.XiaWorld.g_emThingType.Npc then return end
    local n=ThingMgr:FindThingByID(obj.ID)
    if not n or not n.ViewPos or not n.FightBody or not get("NR_Elements"):Eligible(n) then return end
    return n,m.people[n.ID],host,panel
end
local function bounds(node,host)
    local V=CS.UnityEngine.Vector2
    local a=node:TransformPoint(V(0,0),host)
    local b=node:TransformPoint(V(node.width,node.height),host)
    return {x=a.x,y=a.y,w=b.x-a.x,h=b.y-a.y}
end
-- Use the same coordinate system as the vanilla HUD, including its UI scale.
-- A full-screen or off-screen parent must not push the bar out of view.
function B:Place(host,panel,width,height)
    local spells=panel.m_magicbnts
    local commands=panel.m_cmdbnts
    local function usable(v)
        return v and v.visible and v.numChildren>0 and v.width>0 and v.height>0
    end
    local anchor=usable(spells) and (not panel.m_magicplane or panel.m_magicplane.visible) and spells or
        (usable(commands) and commands or panel)
    local a=bounds(anchor,host)
    local W,H=host.width,host.height
    local scale=math.min(1,(W-12)/width,(H-12)/height)
    local w,h=width*scale,height*scale
    local x=math.max(6,math.min(a.x,W-w-6))
    local y=math.max(6,math.min(a.y+a.h-h,H-h-6))
    local slots={{x,a.y-h-6},{a.x+a.w+6,y},{a.x-w-6,y},{x,a.y+a.h+6}}
    local reserved={a}
    if anchor~=panel then reserved[#reserved+1]=bounds(panel,host) end
    if anchor~=commands and usable(commands) then reserved[#reserved+1]=bounds(commands,host) end
    local best,chosen
    for i=1,4 do
        local at=slots[(i-1+(self.side or 0))%4+1]
        local px=math.max(6,math.min(at[1],W-w-6))
        local py=math.max(6,math.min(at[2],H-h-6))
        local score=math.abs(px-at[1])+math.abs(py-at[2])
        for j,r in ipairs(reserved) do
            local overlap=math.max(0,math.min(px+w,r.x+r.w)-math.max(px,r.x))*
                math.max(0,math.min(py+h,r.y+r.h)-math.max(py,r.y))
            score=score+overlap*(j==1 and 1000 or 1)
        end
        if not best or score<best then best=score chosen={px,py,scale} end
    end
    return chosen[1],chosen[2],chosen[3]
end
local function color(code)
    return CS.UnityEngine.Color(tonumber(code:sub(1,2),16)/255,tonumber(code:sub(3,4),16)/255,tonumber(code:sub(5,6),16)/255,1)
end
local function child(parent,v,x,y,w,h,touch)
    v:SetSize(w,h)
    v:SetXY(x,y)
    v.touchable=touch or false
    parent:AddChild(v)
    return v
end
local function shape(parent,x,y,w,h,hex,round)
    local v=child(parent,CS.FairyGUI.GGraph(),x,y,w,h)
    local c=color(hex)
    if round then
        if not pcall(function() v:DrawEllipse(w,h,c) end) and
            not pcall(function() v:DrawEllipse(w,h,0,c,c) end) then v:DrawEllipse(0,c,c) end
    elseif not pcall(function() v:DrawRect(w,h,0,c,c) end) then v:DrawRect(0,c,c) end
    return v
end
local function label(parent,x,y,w,h,size,hex,value,center)
    local G=CS.FairyGUI
    local v=child(parent,G.GTextField(),x,y,w,h)
    v.autoSize=G.AutoSizeType.None
    v.singleLine=true
    if center then v.align=G.AlignType.Center end
    local fmt=v.textFormat
    fmt.size,fmt.color=size,color(hex)
    v.textFormat=fmt
    v.text=value
    return v
end
local function button(parent,x,y,w,h,click)
    local box=child(parent,CS.FairyGUI.GComponent(),x,y,w,h,true)
    box.opaque=true
    box.onClick:Add(click)
    return box
end
local bg,ink,muted="15151F","FCF0D8","B6B6C9"
local function emblem(box,id,tint)
    local function oval(x,y,w,h,c) shape(box,x-w/2,y-h/2,w,h,c,true) end
    local function dot(x,y,r,c) oval(x,y,r*2,r*2,c) end
    local function ring(x,y,r) dot(x,y,r,tint) dot(x,y,r-2,bg) end
    local function spokes(count,r,offset)
        for i=1,count do
            local a=math.pi*2*i/count+offset
            dot(33+r*math.cos(a),18+r*math.sin(a),2.6,tint)
        end
    end
    local count=tonumber(id:match("^kokugan(%d)$"))
    if count then
        dot(33,17,14,tint) dot(33,17,12,"100D12")
        for i=1,count do
            local a=math.pi*2*i/count
            for r=4,11,2 do dot(33+r*math.cos(a),17+r*math.sin(a),1.25,tint) end
        end
        dot(33,17,4,tint) dot(33,17,2,bg)
    elseif id=="shrink" then
        ring(33,17,5)
        for k=-1,1,2 do
            shape(box,31+10*k,8,4,18,tint)
            shape(box,31+7*k,14,4,6,tint)
        end
    elseif id=="pins" then
        for i=-1,1 do
            local x=31+i*9
            shape(box,x,5+math.abs(i)*3,5,21,tint)
            shape(box,x+1,6+math.abs(i)*3,3,18,bg)
        end
    elseif id=="sealK" then
        ring(33,17,13) ring(33,17,8) spokes(4,8,.785)
        dot(33,17,3,ink)
    elseif id=="eye" or id=="left" or id=="right" then
        oval(33,18,34,19,tint) oval(33,18,29,14,bg)
        local x=id=="left" and 27 or id=="right" and 39 or 33
        dot(x,18,6,tint) dot(x,18,3,bg) dot(x-2,16,1.3,ink)
    elseif id=="shield" then
        for i=0,5 do shape(box,21+2*i,7+i*4,24-4*i,4,tint) end
        oval(33,16,12,10,bg) dot(33,16,3,ink)
    elseif id=="pair" then
        ring(26,18,10) ring(40,18,10) dot(33,18,3,ink)
    elseif id=="book" then
        for x=21,34,13 do
            shape(box,x,8,11,20,tint)
            for i=1,3 do shape(box,x+2,9+i*4,7,1,bg) end
        end
    elseif id=="palm" then
        dot(33,22,8,tint)
        for i=0,3 do shape(box,24+i*5,6+math.abs(i-1)*2,4,12,tint) end
        dot(33,22,3,bg)
    elseif id=="sentinel" then
        local stone="A4BCC9"
        shape(box,24,7,18,16,stone)
        shape(box,27,21,12,6,stone)
        for side=-1,1,2 do
            shape(box,30+side*13,12,6,9,stone)
            shape(box,29+side*5,13,8,6,bg)
            shape(box,31+side*5,15,4,2,tint)
        end
        dot(33,8,5,bg) dot(33,8,3,tint)
        shape(box,32,20,2,7,bg)
        shape(box,27,29,12,2,tint)
    elseif id=="blade" then
        local gold="FFCC58"
        shape(box,30,9,6,14,gold)
        shape(box,31,6,4,4,gold)
        shape(box,32,4,2,18,"FFF6C2")
        shape(box,23,22,20,3,gold)
        shape(box,31,25,4,6,gold)
        dot(33,24,2,bg)
        dot(33,31,2,ink)
    elseif id=="whirl" then
        for i=0,2 do
            local w=32-8*i
            oval(33+i,10+7*i,w,10,"CEF4FF")
            oval(33+i,10+7*i,w-5,6,bg)
        end
        dot(35,30,2,tint)
    elseif id=="wave" then
        for j=0,2 do oval(33,11+j*7,30-5*j,4,tint) end
    elseif id=="rings" then
        ring(33,18,14) ring(33,18,9) dot(33,18,4,tint)
    elseif id=="orbit" then
        ring(33,18,9) spokes(3,13,-1.57) dot(33,18,3,ink)
    else
        spokes(id=="back" and 4 or 6,11,0) ring(33,18,6)
    end
end
function B:Clear()
    local old=self.bar
    self.bar=nil
    model().pending=nil
    if old then pcall(function() old.root:Dispose() end) end
end
function B:ResetBar()
    self:Clear()
    self.id,self.page,self.retry,self.warned,self.stamp=nil,1,nil,nil,nil
end
function B:OnAfterLoad() self:ResetBar() end
function B:OnLeave() self:ResetBar() end
function B:Fail(err)
    self:Clear()
    if not self.warned then
        print("[NarutoUniverse] eye bar · "..tostring(err))
        self.warned=true
    end
    self.retry=CS.UnityEngine.Time.unscaledTime+2
end
function B:Click(bar,key)
    if self.bar~=bar or bar.root.isDisposed then return end
    local n,p,host=selected()
    if not n or n.ID~=bar.id or host~=bar.host or p~=bar.record or self.page~=bar.page or self.folded~=bar.folded then return self:Clear() end
    local pages=model():Pages(n,p)
    local group=pages[self.page]
    if not group or group.title~=bar.title then return self:Clear() end
    if key=="collapse" then self.folded=not self.folded
    elseif key=="move" then self.side=((self.side or 0)+1)%4
    elseif key=="prev" or key=="next" then self.page=(self.page-1+(key=="next" and 1 or -1))%#pages+1
    else
        local a=group[key]
        if not a or a.id~=bar.cells[key].id then return self:Clear() end
        if a.blocked then return end
        model():Use(n,p,a.id,selected)
    end
    self.stamp=nil
end
function B:Build(host,n,p,group,total)
    self:Clear()
    local root=CS.FairyGUI.GComponent()
    local width=self.folded and 118 or math.max(374,12+70*#group)
    local height=self.folded and 28 or 89
    local bar={root=root,id=n.ID,record=p,host=host,title=group.title,page=self.page,total=total,folded=self.folded,cells={}}
    self.bar=bar
    root:SetSize(width,height)
    root.opaque=true
    local function click(key)
        return function()
            local ok,err=pcall(self.Click,self,bar,key)
            if not ok then self:Fail(err) end
        end
    end
    shape(root,0,0,width,height,bg)
    shape(root,0,0,width,2,group.tint)
    local function control(x,w,text,key,tip)
        local box=button(root,x,3,w,24,click(key))
        label(box,0,1,w,21,14,ink,text,true)
        box.tooltips=tip
        return box
    end
    if self.folded then
        control(0,width,"Додзюцу  +","collapse","Развернуть техники глаз")
    else
        label(root,9,6,119,21,13,group.tint,group.title)
        if total>1 then
            control(width-131,24,"<","prev","Предыдущая страница")
            label(root,width-107,7,30,18,11,ink,self.page.."/"..total,true)
            control(width-77,24,">","next","Следующая страница")
        end
        control(width-52,25,"↔","move","Переместить панель к другой стороне")
        control(width-27,25,"–","collapse","Свернуть до кнопки «Додзюцу»")
        bar.stat=label(root,121,7,width-(total>1 and 254 or 177),18,11,muted,"")
        local start=(width-70*#group)/2
        for i,a in ipairs(group) do
            local box=button(root,start+2+(i-1)*70,28,66,55,click(i))
            shape(box,0,0,66,55,"282635")
            local highlight=shape(box,0,53,66,2,group.tint)
            emblem(box,a.icon,group.tint)
            local title=label(box,0,33,66,20,11,ink,a.label,true)
            local badge=shape(box,0,0,66,33,"232130")
            local seconds=label(box,0,5,66,25,16,ink,"",true)
            bar.cells[i]={box=box,id=a.id,icon=a.icon,highlight=highlight,title=title,badge=badge,seconds=seconds}
        end
    end
    host:AddChild(root)
    return bar
end
function B:Refresh()
    local n,p,host,panel=selected()
    if not n or host.width<120 or host.height<100 then return self:Clear() end
    if self.id~=n.ID then self.id,self.page=n.ID,1 end
    local pages=model():Pages(n,p)
    if #pages==0 then return self:Clear() end
    if self.page>#pages then self.page=1 end
    local group=pages[self.page]
    local b=self.bar
    if not b or b.id~=n.ID or b.record~=p or b.host~=host or b.root.isDisposed or b.title~=group.title or b.page~=self.page or
        (not self.folded and b.cells[1] and group[1] and b.cells[1].icon~=group[1].icon) or
        b.total~=#pages or b.folded~=self.folded or (not self.folded and #b.cells~=#group) then
        b=self:Build(host,n,p,group,#pages)
    end
    if not self.folded then
        if b.stat.text~=group.stat then b.stat.text=group.stat end
        for i,a in ipairs(group) do
            local c=b.cells[i]
            if c.id~=a.id then self:Clear() return end
            if c.tip~=a.tip then c.box.tooltips=a.tip c.tip=a.tip end
            c.box.alpha=a.blocked and (a.cd>0 and 0.84 or 0.46) or 1
            c.highlight.visible=a.on or false
            c.badge.visible=a.cd>0
            c.seconds.visible=a.cd>0
            if a.cd>0 then c.seconds.text=a.cd.." с" end
            if c.title.text~=a.label then c.title.text=a.label end
        end
    end
    local x,y,scale=self:Place(host,panel,b.root.width,b.root.height)
    b.root:SetScale(scale,scale)
    b.root:SetXY(x,y)
end
function B:OnRender()
    if not CS.UnityEngine or not CS.UnityEngine.Time then return self:Clear() end
    local now=CS.UnityEngine.Time.unscaledTime
    if (self.retry and now<self.retry) or (self.stamp and now>=self.stamp and now-self.stamp<0.12) then return end
    self.stamp=now
    local ok,err=pcall(self.Refresh,self)
    if not ok then self:Fail(err) end
end
