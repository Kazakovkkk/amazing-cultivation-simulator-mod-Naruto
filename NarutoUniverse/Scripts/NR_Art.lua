-- Shared rendering data for the FairyGUI overlay and optional Unity scene effects.
local A=GameMain:NewMod("NR_Art")
local function eyes() return GameMain:GetMod("NR_Iris") end
local function main() return GameMain:GetMod("NarutoUniverse") end
local palette={"967AFF","F45845","40D7B3","FFB545","4AB4FF","C66BFF"}
local ivory,gold,dim,red,ink="FAEDD9","E6B676","B8ABB0","FF6357","16131B"
local sin,cos,pi=math.sin,math.cos,math.pi
local width,height=736,566
local function short(s,max)
    local i=0
    for pos in tostring(s):gmatch("()[%z\1-\127\194-\244]") do
        i=i+1
        if i>max then return s:sub(1,pos-1).."…" end
    end
    return tostring(s)
end
local function drawEye(canvas,x,y,e,eternal)
    local function disk(cx,cy,r,c)
        canvas("disk",cx-r,cy-r,r*2,r*2,c)
    end
    local blind=not e or e.gone or e.sight<=0
    local accent=blind and "867887" or "F14136"
    disk(x,y,52,"4C3940")
    disk(x,y,50,"100F15")
    disk(x,y,45,blind and "564955" or "990F26")
    disk(x,y,40,accent)
    disk(x,y,34,"30141E")
    disk(x,y,32,accent)
    if not blind then
        local rotation=pi*(e.pattern%6)/12
        local count=3+math.floor((e.pattern-1)/6)
        for i=1,count do
            local angle=rotation+i*2*pi/count
            local dir=e.skill%2==0 and 1 or -1
            for j=0,6 do
                local t=angle+dir*j*(0.045+e.skill*0.009)
                local d=11+j*3.8
                disk(x+cos(t)*d,y+sin(t)*d,9-j*1.04,"170F17")
            end
            if eternal then
                local t=angle+pi/count
                disk(x+cos(t)*25,y+sin(t)*25,5,"170F17")
                disk(x+cos(t)*25,y+sin(t)*25,2,gold)
            end
        end
    end
    disk(x,y,14,blind and "605664" or "BF2628")
    disk(x,y,10,"140C15")
    if not blind then disk(x-5,y-6,2.4,ivory) end
end
function A:Layout(n,p,canvas)
    local E=eyes()
    local a=p.iris
    local function label(x,y,w,h,size,color,text)
        canvas("text",x,y,w,h,color,text,size)
    end
    local function block(x,y,w,h,c) canvas("rect",x,y,w,h,c) end
    block(0,0,width,height,"332732")
    block(1,1,width-2,height-2,ink)
    block(0,0,6,74,red)
    label(26,15,440,20,13,gold,"УЧИХА    /    ЛЕТОПИСЬ ГЛАЗ")
    label(25,34,400,37,26,ivory,short(E:Name(n),22))
    local form=a.eternal and "Вечный Мангекё" or a.borrowed and "Пересадка" or "Мангекё"
    local purple=GameMain:GetMod("NR_Rinne"):Mode(p)
    if a.ring then form=p.rinne.partner end
    if purple then form="Риннеган · "..p.rinne.stage end
    label(443,21,278,28,19,ivory,form)
    label(443,48,277,19,13,dim,(p.active and "Глаза активны" or "Глаза закрыты").."   ·   "..math.floor(p.mastery).."% мастерства")
    for i,side in ipairs({"left","right"}) do
        local x=24+(i-1)*350
        local e=a[side]
        block(x,86,338,207,"241F29")
        block(x+12,86,46,2,gold)
        local implant=a.ring==side
        local partner=a.ring and not implant and not e and p.rinne.partner
        if implant or (purple and not a.ring and e and not e.gone and (p.rinne.donated or i<=p.rinne.stage)) then
            for ring=0,4 do
                local radius=52-10*ring
                canvas("disk",x+69-radius,161-radius,2*radius,2*radius,"21192F")
                if ring<4 then
                    radius=radius-2
                    canvas("disk",x+69-radius,161-radius,2*radius,2*radius,"BC99EF")
                end
            end
        else drawEye(canvas,x+69,161,e,a.eternal) end
        label(x+134,106,197,18,12,gold,i==1 and "ЛЕВЫЙ    /    SHIFT + K" or "ПРАВЫЙ    /    SHIFT + L")
        local def=e and E.skills[e.skill]
        local use=E:Sees(e)
        label(x+134,132,203,26,18,ivory,implant and "Риннеган" or partner or def and def.name or "Обычный глаз")
        label(x+134,162,200,22,13,dim,implant and "Ци ×3   /   нагрузка ×2" or partner and "Второй глаз" or not e and "Без додзюцу" or e.gone and "Передан" or not use and "Слепота" or def.rank.." · "..math.ceil(def.price*(a.outsider and 2.5 or 1)).." ци")
        label(x+134,184,197,39,13,ivory,implant and "Shift + O · повязка" or partner and "Shift + B · сочетание" or use and def.text or "Техника недоступна")
        local sight=e and (e.gone and 0 or e.sight) or 100
        label(x+16,224,184,20,14,ivory,string.format("Зрение   %.1f%%",sight))
        label(x+228,224,103,20,13,dim,use and (e.cd>0 and math.ceil(e.cd).." с" or "Готово") or "—")
        block(x+16,249,306,4,"51404C")
        if sight>0 then block(x+16,249,3.06*sight,4,sight<=25 and red or gold) end
        label(x+16,262,308,22,13,dim,implant and ("Донор · "..short(p.rinne.origin,20)) or e and ("Источник · "..short(e.name,22).."   /   "..e.pattern) or "Естественное зрение")
    end
    local tint=palette[a.color]
    local pair=E:Pair(a)
    label(26,308,330,21,13,gold,"СОЧЕТАНИЕ    /    SHIFT + B")
    local both=E:Sees(a.left) and E:Sees(a.right)
    label(26,332,340,26,18,ivory,a.ring and p.rinne.partner or both and (E.unions[pair] or "Двойная печать") or "Нужны два глаза")
    local legacy=a.legacy
    label(26,361,342,30,13,dim,legacy and ("Shift + V · "..E.skills[legacy.skill].name..(legacy.cd>0 and (" · "..math.ceil(legacy.cd).." с") or "")) or a.heir and ("Наследник · №"..a.heir) or a.ring and "Риннеган · пути через Ctrl + T" or "Применение расходует зрение")
    label(376,308,330,21,13,tint,"СУСАНОО    /    SHIFT + S")
    local formNow=(a.armor or 0)>0 and a.form or E:Form(a)
    label(376,332,330,26,18,ivory,(both and not a.outsider) and (E.forms[formNow].." · "..E.weapons[a.weapon]) or "Недоступно")
    local armorState=not both and "нужна пара" or a.outsider and "нужна кровь клана"
        or (a.armor or 0)>0 and ("осталось "..a.armor.." с") or a.armorCD>0 and ("откат "..a.armorCD.." с") or "готово"
    label(376,361,335,23,13,dim,E.colors[a.color].." · опыт "..math.floor(a.xp).."/160 · "..armorState)
    block(26,393,684,1,"463643")
    label(26,405,340,20,13,gold,"ПОСЛЕДНИЕ СОБЫТИЯ")
    local list={}
    for line in (a.history or ""):gmatch("[^\n]+") do list[#list+1]=line end
    for i=0,2 do
        if list[#list-i] then label(26,431+23*i,678,22,14,i==0 and ivory or dim,short(list[#list-i],68)) end
    end
    block(1,514,734,51,"221C25")
    label(25,530,484,22,14,ivory,"Shift + O   ·   "..((a.ring or a.outsider) and "Повязка" or "Глаза").."       Shift + P   ·   Прогресс")
    label(557,530,170,22,14,gold,"Shift + Y   ·   Закрыть")
end

local function color(code,alpha)
    return CS.UnityEngine.Color(tonumber(code:sub(1,2),16)/255,tonumber(code:sub(3,4),16)/255,tonumber(code:sub(5,6),16)/255,alpha or 1)
end
function A:Close()
    local panel=self.panel
    self.panel,self.panelKind=nil,nil
    if panel then pcall(function() panel:Dispose() end) end
end
function A:Panel(kind,width,height,layout)
    self:Close()
    local ok,err=pcall(function()
        local G=CS.FairyGUI
        local root=G.GRoot.inst
        local panel=G.GComponent()
        self.panel,self.panelKind=panel,kind
        panel:SetSize(width,height)
        local scale=math.min(1,(root.width-16)/width,(root.height-16)/height)
        panel:SetScale(scale,scale)
        panel:SetXY(math.floor((root.width-width*scale)/2),math.floor((root.height-height*scale)/2))
        layout(function(kind,x,y,w,h,hex,value,size)
            local node=kind=="text" and G.GTextField() or G.GGraph()
            node:SetXY(x,y)
            node:SetSize(w,h)
            if kind=="text" then
                node.autoSize=G.AutoSizeType.None
                local format=node.textFormat
                format.size=size
                format.color=color(hex)
                node.textFormat=format
                node.text=value
            else
                -- FairyGUI's older bindings take explicit dimensions.
                local c=color(hex)
                if kind=="rect" then
                    if not pcall(function() node:DrawRect(w,h,0,c,c) end) then node:DrawRect(0,c,c) end
                elseif not pcall(function() node:DrawEllipse(w,h,c) end)
                    and not pcall(function() node:DrawEllipse(w,h,0,c,c) end) then
                    node:DrawEllipse(0,c,c)
                end
            end
            panel:AddChild(node)
        end)
        root:AddChild(panel)
        pcall(function() panel.onClick:Add(function() self:Close() end) end)
    end)
    if not ok then
        self:Close()
        if not self.cardError then print("[NarutoUniverse] FairyGUI "..tostring(err)) self.cardError=true end
    end
    return ok
end
function A:Card(n,p)
    if self.panel then return self:Close() end
    if not self:Panel("eyes",width,height,function(canvas) self:Layout(n,p,canvas) end) then
        local a,E=p.iris,eyes()
        local lines={E:Name(n),E:Status(n,p)}
        for _,side in ipairs({"left","right"}) do
            local e=a[side]
            if E:Sees(e) then
                local def=E.skills[e.skill]
                lines[#lines+1]=def.name.." · "..e.name.." / "..e.pattern.." · "..math.ceil(def.price*(a.outsider and 2.5 or 1)).." ци"
            end
        end
        if E:Sees(a.left) and E:Sees(a.right) then
            lines[#lines+1]="Shift + B · "..(E.unions[E:Pair(a)] or "Двойная печать")
            if not a.outsider then
                lines[#lines+1]="Сусаноо · "..E.forms[E:Form(a)].." · "..E.weapons[a.weapon].." · "..math.floor(a.xp).."/160"
            end
        end
        if a.legacy then lines[#lines+1]="Shift + V · "..E.skills[a.legacy.skill].name.." · "..math.ceil(a.legacy.cd).." с" end
        local msg=table.concat(lines,"\n").."\n"..(a.history or "")
        if not pcall(function() n.LuaHelper:ShowMsgBox(msg,"Летопись глаз") end) then eyes():Say(n,msg) end
    end
end

-- Original line geometry. Coordinates are local to the caster and follow ViewPos.
-- No asset bundle, shaders on disk or external models are required.
local function arc(radius,y,start,span,segments,depth)
    local points={}
    for i=0,segments do
        local t=start+span*i/segments
        points[#points+1]={radius*cos(t),y,(depth or radius)*sin(t)}
    end
    return points
end
-- Faceted stone plates, a floating half-mask and articulated gauntlets.
-- Coordinates are local to the root, except arm sections relative to the joints.
local function sentinelShape(line)
    local moon,edge,rock="5DFFDF","DEFFF9","98ADBF"
    local function band(y,x,z,r,d,tint,joint,offset)
        local pts={}
        for i=0,8 do
            local a=(i+.5)*pi/4
            pts[i+1]={x+r*cos(a),y,z+d*sin(a)}
        end
        line(pts,offset or .075,joint,tint)
        return pts
    end
    local function plate(y1,y2,r1,r2,z,tint,joint)
        -- Inset courses of slate leave gaps between the floating plates.
        for i=1,3 do
            local t=(i-.5)/3
            local r=(r1+(r2-r1)*t)*.92
            band(y1+(y2-y1)*t,0,z,r,r*.65,({"354558","455C6C","586F7F"})[i],joint,(y2-y1)*.43)
        end
        local a=band(y1,0,z,r1,r1*.65,rock,joint)
        local b=band(y2,0,z,r2,r2*.65,tint,joint)
        local path={}
        for i=1,8 do
            path[#path+1]=a[i]
            path[#path+1]=b[i]
        end
        path[#path+1]=a[1]
        line(path,.033,joint,"738D9C")
    end
    plate(.48,1.52,.38,.72,0,moon)
    plate(1.64,2.77,.67,1.29,0,edge)
    plate(2.94,3.98,.49,.73,.02,moon)
    band(3.75,0,0,.81,.56,rock,nil,.13)
    line({{-.5,3.54,.35},{0,3.41,.57},{.5,3.54,.35}},.245,nil,"182C39")
    for _,k in ipairs({-1,1}) do
        line({{0,2.06,.77},{k*1.03,2.53,.47},{k*1.29,2.88,.18},{k*.7,2.73,.65},{0,2.37,.82}},.093,nil,moon)
        line({{k*.08,3.44,.48},{k*.48,3.56,.38},{k*.29,3.41,.46}},.076,nil,edge)
        line({{k*.18,3.12,.4},{k*.46,3.27,.36},{k*.74,3.9,.26},{k*.94,4.33,0},{k*.46,4.03,.22}},.072,nil,rock)
        plate(-.35,.19,.32,.54,0,edge,k)
        plate(-1.04,-.43,.22,.35,0,rock,k)
        plate(-1.02,-.06,.45,.32,0,moon,2*k)
        band(-.84,0,0,.49,.36,edge,2*k)
        line({{0,-.11,.26},{k*.21,-.51,.27},{0,-.87,.36},{-k*.21,-.51,.27},{0,-.11,.26}},.071,2*k,moon)
    end
    line({{0,2.65,.85},{.21,2.27,.91},{0,1.92,.76},{-.21,2.27,.91},{0,2.65,.85}},.115,nil,edge)
    line({{0,4.16,.52},{.12,3.91,.54},{0,3.68,.56},{-.12,3.91,.54},{0,4.16,.52}},.088,nil,edge)
    local crescent={}
    for i=0,36 do
        local angle=pi*(.78+1.44*i/36)
        crescent[i+1]={1.72*cos(angle),3.77+1.36*sin(angle),-.64}
    end
    line(crescent,.083,nil,moon)
    band(.12,0,0,.87,.87,moon,nil,.05)
end
function A:Geometry(kind,level,weapon,line,shot)
    if kind=="karmaOpen" then
        local count=shot.spokes or 2
        line(arc(1.34,.16,0,2*pi,48),.075)
        line(arc(.36,.16,0,2*pi,24),.09)
        for i=1,count do
            local a=i*2*pi/count
            line({{.34*cos(a),.16,.34*sin(a)},{1.34*cos(a),.16,1.34*sin(a)}},.14)
        end
        return
    elseif kind=="karmaSmall" then
        for i=0,3 do
            line(arc(1.12-.12*i,.14+.55*i,0,2*pi,40),.06)
        end
        for i=0,3 do
            local x,z=cos(i*pi/2),sin(i*pi/2)
            line({{x*1.52,1.4,z*1.52},{x*.61,.94,z*.61},{x*1.52,.62,z*1.52}},.074)
        end
        return
    elseif kind=="karmaRods" then
        local a,b=shot.start,shot.finish
        local dx,dz=b.x-a.x,b.z-a.z
        local length=math.sqrt(dx^2+dz^2)
        if length<.001 then dx,dz=1,0 else dx,dz=dx/length,dz/length end
        for i=-1,1 do
            local x,z=-dz*.34*i,dx*.34*i
            local y=.32*i
            local tip={x+.52*dx,y-.19,z+.52*dz}
            local tail={x-1.42*dx,y+.58,z-1.42*dz}
            line({tail,tip},.18,nil,true)
            line({tail,{tail[1]+.24*dx,tail[2]-.1,tail[3]+.24*dz}},.19)
            line({{x+.32*dx,y-.1,z+.32*dz},tip},.11)
        end
        return
    end
    if kind=="moonGuardian" then return sentinelShape(line) end
    if kind=="moonImpact" then
        local a,b=shot.start,shot.finish
        local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
        line({{0,2.2,0},{dx*.55,dy*.5+2.55,dz*.55},{dx,dy+.9,dz}},.102)
        for k=0,5 do
            local x,z=cos(k*pi/3),sin(k*pi/3)
            line({{dx,dy+.83,dz},{dx+.74*x,dy+1.54,dz+.74*z}},.058)
        end
        return
    end
    if shot and shot.personal then return GameMain:GetMod("NR_PersonalFX"):Shape(shot,line) end
    if kind=="goldAim" or kind=="goldBlade" then
        local a,b=shot.start,shot.finish
        local dx,dz=b.x-a.x,b.z-a.z
        local len=math.sqrt(dx*dx+dz*dz)
        if len<0.001 then return end
        dx,dz=dx/len,dz/len
        local function pt(t,h,w)
            return {t*dx-w*dz,h,t*dz+w*dx}
        end
        local width=GameMain:GetMod("NR_Lunar").gold.width
        if kind=="goldAim" then
            line({pt(0,.15,-width),pt(len,.15,-width),pt(len,.15,width),
                pt(0,.15,width),pt(0,.15,-width)},.066)
            for i=1,6 do
                local t=len*i/6
                line({pt(t-1,.24,-.75),pt(t,.24,0),pt(t-1,.24,.75)},.085)
            end
        else
            line({pt(0,1,0),pt(len,1,0)},.38)
            for side=-1,1,2 do
                line({pt(0,1,0),pt(1,1,side*1.35),pt(2.2,1,side*.8),
                    pt(len*.8,1,side*.45),pt(len,1,0)},.16)
                line({pt(.6,1,0),pt(1,1.3,side*width),pt(2.5,1.3,side*width)},.13)
                for j=1,3 do
                    local path={}
                    for i=0,48 do
                        local t=i/48
                        local r=sin(pi*t)
                        path[i+1]=pt(t*len,1+r*(.55*j+.35*sin(t*4*pi+j)),side*.44*j*r)
                    end
                    line(path,.055)
                end
            end
        end
        return
    end
    if kind=="silver" then
        for j=0,3 do
            local path={}
            for i=0,54 do
                local t=i/54
                local angle=j*pi/2+t*1.72*pi
                local r=0.85+7.15*t
                path[#path+1]={r*cos(angle),0.18+2.9*t*t+0.18*sin(3*pi*t),r*sin(angle)}
            end
            line(path,0.135)
            line(arc(7.92,0.14,j*pi/2+0.05,1.34,26),0.068)
        end
        for j=1,3 do line(arc(1.05+j*0.49,0.3*j,0,2*pi,36),0.057) end
        return
    end
    if kind=="mantle" then
        for i=0,5 do
            local a=i*pi/3
            line(arc(0.96,0.12,a,0.83,12),0.052)
            local path={}
            for j=0,16 do
                local t=j/16
                local r=0.76+0.18*sin(pi*t)-0.36*t*t
                path[#path+1]={r*cos(a+t),0.18+2.25*t,r*sin(a+t)}
            end
            line(path,0.037)
        end
        -- Local coils form dark cores with bright, tilted rings. The child
        -- transforms move every frame while the line meshes remain fixed.
        for i=1,shot.count do
            local core={}
            for j=0,60 do
                local t=pi*j/60
                core[#core+1]={0.145*sin(t)*cos(14*t),0.145*cos(t),0.145*sin(t)*sin(14*t)}
            end
            line(core,0.083,i,true)
            local rim=arc(0.213,0,0,2*pi,24)
            for _,pt in ipairs(rim) do pt[2],pt[3]=pt[3]*0.866,pt[3]*0.5 end
            line(rim,0.036,i)
        end
        return
    end
    if kind=="lunarWard" then
        for j=-1,1 do
            line(arc(j==0 and 1.24 or 1.06,1.3+j*0.66,0,pi*2,36),0.043)
        end
        for i=0,5 do
            local a=i*pi/3
            local path={}
            for j=0,20 do
                local u=j*pi/20
                path[#path+1]={1.24*cos(a)*sin(u),1.3-1.24*cos(u),1.24*sin(a)*sin(u)}
            end
            line(path,0.048)
        end
        return
    end
    if kind=="lunar" then
        -- A rising rosette with two broken orbital rings.
        for j=0,7 do
            local a=j*pi/4
            local petal={}
            for i=0,24 do
                local u=i*pi/12
                local r=0.33+0.65*(1-cos(u))
                local t=a+0.29*sin(u)
                petal[#petal+1]={r*cos(t),0.25+0.52*r+0.12*sin(2*u),r*sin(t)}
            end
            line(petal,0.055)
            line(arc(1.95,0.14,a+0.04,0.67,12),0.045)
            line(arc(1.28,1.58,a+0.25,0.47,12),0.035)
        end
        line(arc(0.29,0.42,0,2*pi,32),0.075)
        return
    end
    if kind=="moon" then
        for i=0,2 do line(arc(1.7-i*0.24,0.12+i*0.08,0,2*pi,48),0.045) end
        for j=0,1 do
            local path=arc(1.35-j*0.21,0,0,2*pi,64)
            for _,pt in ipairs(path) do pt[2],pt[3]=pt[3]+1.65,-0.48 end
            line(path,0.055)
        end
        for i=0,7 do
            local a=i*pi/4
            line({{1.35*cos(a),1.65+1.35*sin(a),-0.48},{1.57*cos(a),1.65+1.57*sin(a),-0.48}},0.08)
        end
        return
    end
    if kind=="strain" or kind=="collapse" then
        -- Six broken arcs open at high strain, then fold in at overload.
        for i=0,5 do
            local a=i*pi/3
            line(arc(1.46,0.09,a+0.07,0.9,12),0.065)
            line(arc(1.15,0.19,a+0.24,0.56,9),0.038)
            local u,v=cos(a),sin(a)
            if kind=="collapse" then
                line({{1.46*u,0.1,1.46*v},{1.08*u,1.26,1.08*v},{0.5*u,2.38,0.5*v}},0.06)
            else
                line({{1.46*u,0.09,1.46*v},{1.72*u,0.58,1.72*v}},0.085)
            end
        end
        return
    end
    if kind=="tensei" then
        for i=0,2 do line(arc(1.6-i*0.25,0.07+i*0.06,0,2*pi,48),0.05) end
        for i=0,7 do
            local a=i*pi/4
            local rise={}
            for j=0,24 do
                local u=j/24
                local r=1.1*(1-u)+0.25+0.25*sin(2*pi*u)
                local angle=a+pi*u
                rise[#rise+1]={r*cos(angle),0.13+3.1*u,r*sin(angle)}
            end
            line(rise,0.045)
            line(arc(0.65,2.95,a,pi/6,8),0.075)
        end
        return
    end
    if kind=="naraka" then
        -- A crowned gate with a double halo and suspended jaw over the patient.
        for i=0,2 do line(arc(1.7-i*0.21,0.07+i*0.08,0,2*pi,48),0.055) end
        for _,sign in ipairs({-1,1}) do
            local function path(points,w)
                for _,v in ipairs(points) do v[1]=v[1]*sign end
                line(points,w)
            end
            path({{1.5,0.2,-0.6},{1.5,2.4,-0.6},{1.14,3,-0.4},{0,3.54,-0.42}},0.12)
            path({{0,3.24,0},{0.5,2.89,0},{1.35,3.47,-0.16},{1.03,2.4,0},
                {1.23,1.9,0},{0.84,1.29,0.32},{0,1.03,0.44}},0.11)
            path({{0,2.6,0.18},{0.88,2.86,0},{0.66,2.3,0.24},{0,2.6,0.18}},0.075)
            path({{0.12,2.19,0.38},{0.85,2.4,0.16},{0.59,2.06,0.32},{0.12,2.19,0.38}},0.08)
            path({{0,1.71,0.56},{0.8,1.82,0.32},{0.49,1.33,0.46},{0.45,1.75,0.46}},0.08)
            path({{0.94,0.54,0},{1.93,1.45,-0.39},{1.78,1.97,-0.54},{2.1,2.57,-0.73}},0.065)
        end
        return
    end
    if shot and shot.link then return self:BodyShape(shot.role,line) end
    if shot and shot.spirit then return self:SpiritShape(kind,line) end
    if kind~="guard" then
        local count=kind=="fire" and 7 or kind=="illusion" and 5 or 3
        if kind=="push" or kind=="great" or kind=="pull" then
            local incoming=kind=="pull"
            for i=0,(kind=="great" and 4 or 2) do
                line(arc(1-0.09*i,0.12+0.32*i,0,2*pi,64),0.065+i*0.02)
            end
            for i=1,12 do
                local a=i*pi/6
                local function vertex(r,t,h) return {r*cos(t),h,r*sin(t)} end
                local tip=incoming and 0.53 or 1.1
                line({vertex(0.82,a-0.09,0.25),vertex(tip,a,0.62),vertex(0.82,a+0.09,0.25)},0.068)
            end
        elseif kind=="read" or kind=="learn" then
            -- Open arcs around a travelling point of light.
            for j=0,3 do
                local a=j*pi/2
                for k=0,2 do
                    line(arc(1.05+0.12*k,0.65+0.48*k,a,a+1.24,14),0.065)
                end
            end
            if kind=="learn" then
                for j=0,4 do line(arc(0.12+j*0.07,2.85-j*0.19,0,2*pi,6),0.078) end
            else
                line(arc(0.9,2.25,0,2*pi,48),0.095)
            end
        elseif kind=="rend" or kind=="extract" then
            for j=1,6 do
                local path={}
                for i=0,20 do
                    local t=i/20
                    local a=j*pi/3+(kind=="extract" and t*4 or 0.13*(i%2))
                    local r=kind=="extract" and (1.45-1.36*t) or 0.95+0.3*sin(i*1.6+j)
                    path[#path+1]={r*cos(a),0.1+3.1*t,r*sin(a)}
                end
                line(path,0.07)
            end
        elseif kind=="absorb" or kind=="drainQi" or kind=="restoreQi" then
            local gain=kind=="restoreQi"
            for j=1,(kind=="drainQi" and 3 or 6) do
                local path={}
                for i=0,36 do
                    local t=i/36
                    local a=j*pi*(kind=="drainQi" and 2 or 1)/3+5*t
                    local r=gain and (0.25+1.1*t) or (1.75-1.6*t)
                    local h=kind=="absorb" and (0.3+0.8*t) or 2.7*t
                    path[#path+1]={r*cos(a),h,r*sin(a)}
                end
                line(path,0.085)
            end
            if gain then line(arc(1.4,0.1,0,2*pi,48),0.1) end
        elseif kind=="barrier" then
            for j=0,5 do
                local a=j*pi/12
                line(arc(1.9*cos(a),0.16+2.7*sin(a),0,2*pi,12),0.065)
            end
            for j=1,12 do
                local path={}
                for i=0,6 do
                    local r=1.9*cos(i*pi/12)
                    path[#path+1]={r*cos(j*pi/6),0.16+2.7*sin(i*pi/12),r*sin(j*pi/6)}
                end
                line(path,0.044)
            end
        elseif kind=="orb" then
            line(arc(8,0.12,0,2*pi,64),0.06)
            for j=1,5 do
                local loop=arc(1.48,0,0,2*pi,44)
                for _,v in ipairs(loop) do
                    local c,s=cos(j*pi/5),sin(j*pi/5)
                    v[1],v[2],v[3]=v[1]*c,3+v[3],v[1]*s
                end
                line(loop,0.10)
            end
            for i=1,6 do
                local path={}
                for j=0,30 do
                    local a=i*pi/3+j*0.07
                    local radius=6-0.16*j
                    path[#path+1]={radius*cos(a),0.14+j*0.09,radius*sin(a)}
                end
                line(path,0.048)
            end
        elseif kind=="arms" then
            for _,side in ipairs({-1,1}) do
                for j=0,2 do
                    local h,z=0.8+j*0.58,j*0.55-0.65
                    local elbow={side*1.25,h+0.36,z}
                    local hand={side*(2.2-j*0.18),h,z-0.72}
                    line({{0,1.3,0},elbow,hand},0.16)
                    for i=-1,1 do
                        line({hand,{hand[1]+side*0.32,h+i*0.19,z-0.98},
                            {hand[1]+side*0.22,h+i*0.13,z-1.28}},0.085)
                    end
                end
            end
        elseif kind=="body" then
            for j=0,4 do line(arc(1.1-0.12*math.abs(j-2),0.18+j*0.56,0,2*pi,8),0.078) end
            for j=1,8 do
                local a=j*pi/4
                line({{0.86*cos(a),0.18,0.86*sin(a)},{1.1*cos(a),1.3,1.1*sin(a)},
                    {0.86*cos(a),2.42,0.86*sin(a)}},0.055)
            end
        elseif kind=="salvo" then
            for i=1,3 do
                local t=i*2*pi/3
                line({{0,0,0},{0.36*cos(t),0.4,0.36*sin(t)},{0,0.85,0}},0.105)
            end
            line(arc(0.35,0.4,0,2*pi,8),0.08)
        elseif kind=="cannon" then
            local a,b=shot.start,shot.finish
            local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
            local length=math.max(0.001,math.sqrt(dx*dx+dz*dz))
            line({{0,1,0},{dx,dy+1,dz}},0.24)
            for j=0,2 do
                local path={}
                for i=0,64 do
                    local t,angle=i/64,i*pi/8+j*2*pi/3
                    local offset=0.43*cos(angle)/length
                    path[#path+1]={dx*t+offset*dz,1+dy*t+0.43*sin(angle),dz*t-offset*dx}
                end
                line(path,0.048)
            end
        elseif kind=="rinne" then
            for i=1,5 do line(arc(i*0.31,0.12+0.07*i,0,2*pi,48),0.045) end
            for i=1,6 do
                local a=i*pi/3
                local path=arc(0.82,0,a,1.3,18)
                for j,v in ipairs(path) do v[2]=0.32+j*0.13 end
                line(path,0.047)
            end
        elseif kind=="ice" or kind=="earth" then
            for i=1,8 do
                local a=i*pi/4
                local points=arc(1.05,0.08,a-0.31,0.62,2)
                local h=kind=="ice" and 2.1+0.5*sin(3*a) or 1.55
                local top=arc(1.05,h,a-0.31,0.62,2)
                if kind=="ice" then
                    line({points[1],{0.56*cos(a),h,0.56*sin(a)},points[3],points[1]},0.064)
                else
                    line({points[1],top[1],top[3],points[3],points[1]},0.10)
                end
            end
        elseif kind=="bolt" or kind=="plasma" or kind=="storm" then
            for i=1,(kind=="storm" and 6 or 3) do
                local a=i*2*pi/3+i*0.21
                local path={}
                for j=0,8 do
                    local t=a+0.45*sin(j*4+i)
                    local r=0.25+j*0.11+0.19*cos(j*3)
                    path[#path+1]={r*cos(t),3.7-j*0.45,r*sin(t)}
                end
                line(path,kind=="plasma" and 0.13 or 0.065)
                line({path[4],{1.4*cos(a),1.6,1.4*sin(a)},path[7]},0.035)
            end
            if kind=="plasma" then line(arc(1,1,0,2*pi,32),0.11) end
        elseif kind=="water" or kind=="lava" or kind=="burst" then
            for i=1,4 do
                local points=arc(i*0.48,0.1,0,2*pi,48)
                for j,v in ipairs(points) do
                    if kind=="lava" then v[2]=v[2]+0.62*math.abs(sin(j*pi/6+i))^6
                    elseif kind=="water" then v[2]=v[2]+0.16*(5-i)*(1+sin(j*pi/8+i)) end
                end
                line(points,0.14-0.02*i)
            end
            if kind=="burst" then
                for i=1,9 do
                    local a=i*2*pi/9
                    line({{0,0.3,0},{2*cos(a),1.6,2*sin(a)}},0.065)
                end
            end
        elseif kind=="wind" or kind=="typhoon" or kind=="steam" or kind=="scorch" then
            local funnel=kind=="typhoon" or kind=="scorch"
            for i=1,(funnel and 5 or 3) do
                local points={}
                for j=0,36 do
                    local a=i*2.35+j*(funnel and 0.35 or 0.17)
                    local r=funnel and 0.3+0.034*j or 1.15
                    if kind=="steam" then r=0.55+0.32*cos(j*0.33) end
                    points[#points+1]={r*cos(a),j*(kind=="wind" and 0.04 or 0.075),r*sin(a)}
                end
                line(points,kind=="steam" and 0.12 or 0.066)
            end
            if kind=="scorch" then line(arc(1.65,0.15,0,2*pi,36),0.08) end
        elseif kind=="magnet" then
            for i=-1,1 do
                local loop=arc(1.1,0,0,2*pi,40,0.55)
                for _,v in ipairs(loop) do
                    v[1],v[2],v[3]=v[1]*cos(i*pi/3),1.1+v[3],v[1]*sin(i*pi/3)
                end
                line(loop,0.075)
            end
        elseif kind=="sight" then
            for i=1,3 do line(arc(0.55+i*0.35,0.12,0,2*pi,48),0.03) end
            for i=1,8 do
                local a=i*pi/4
                line({{0.65*cos(a),0.14,0.65*sin(a)},{1.6*cos(a),0.14,1.6*sin(a)}},0.055)
            end
        elseif kind=="ward" then
            for i=0,3 do
                line(arc(1.05,0.12+i*0.45,i*pi/8,2*pi,8),0.05)
            end
        elseif kind=="chains" then
            for j=0,2 do
                local points={}
                for i=0,48 do
                    local t=j*2*pi/3+i*0.18
                    local r=0.8+0.07*cos(i*pi/2)
                    points[#points+1]={r*cos(t),i*0.044,r*sin(t)}
                end
                line(points,0.062)
            end
        elseif kind=="roots" or kind=="grove" or kind=="timber" then
            for i=1,7 do
                local a=i*2*pi/7
                local points={}
                for j=0,9 do
                    local r=kind=="grove" and 1.18-0.09*j or 1.4-0.13*j
                    local t=a+sin(j*2.7)*0.13
                    local y=kind=="grove" and 0.28*j or 0.02*j*j
                    if kind=="timber" then
                        r,t,y=0.48+0.036*(j-4)^2,a+j*0.2,j*0.36
                    end
                    points[#points+1]={cos(t)*r,y,sin(t)*r}
                end
                line(points,0.085)
                line({points[5],{cos(a+0.45)*1.3,1.45,sin(a+0.45)*1.3}},0.04)
            end
        elseif kind=="fire" then
            for i=1,count do
                local points={}
                for j=0,9 do
                    local t=2*pi*i/count+j*0.23
                    local r=0.7-0.058*j+0.12*sin(j*2.7+i)
                    points[#points+1]={cos(t)*r,j*0.22,sin(t)*r}
                end
                line(points,0.10)
            end
        elseif kind=="blades" then
            for i=0,2 do
                local points=arc(1.3,0.7,2*pi*i/3,1.52,20)
                for j,v in ipairs(points) do v[2]=v[2]+(j-10)*0.075 end
                line(points,0.12)
            end
        elseif kind=="void" then
            for i=0,2 do
                local points=arc(1.15,0,0,2*pi,48)
                for _,v in ipairs(points) do
                    local c,s=cos(i*pi/3),sin(i*pi/3)
                    v[1],v[2],v[3]=v[1]*c-v[3]*s*0.3,1.1+v[3],v[1]*s+v[3]*c*0.3
                end
                line(points,0.046)
            end
        elseif kind=="seal" then
            line(arc(1.3,0.1,0,2*pi,48),0.045)
            for i=0,2 do line(arc(1.05,0.15+i*0.4,i*pi/4,2*pi,4),0.06) end
        elseif kind=="rift" then
            for i=-1,1 do
                local x=i*0.23
                line({{x-0.8,0.1,0},{x+0.12,1,0},{x-0.13,1.2,0},{x+0.8,2.4,0}},0.08)
            end
        elseif kind=="drain" then
            for i=1,3 do
                local points={}
                for j=0,30 do
                    local t=i*2*pi/3+j/5
                    local r=1.2-j*0.035
                    points[#points+1]={cos(t)*r,j*0.055,sin(t)*r}
                end
                line(points,0.052)
            end
        else
            line(arc(1.15,0.15,0,2*pi,48),0.045)
            line(arc(0.94,0.16,0,2*pi,48),0.022)
            for i=1,count do line(arc(0.65,0.45,i*2*pi/count,pi/count,10),0.12) end
            if kind=="mirror" then line(arc(1.25,1.4,0,2*pi,48),0.04) end
        end
        return
    end
    -- The ribs wrap around the NPC. Each later stage keeps the earlier silhouette.
    for i=1,4 do
        line(arc(0.88+i*0.12,i*0.36,-1.23,5.6,26,0.8),0.07)
    end
    line({{0,0,0.8},{0,1.8,0.8},{0,2.1,0.2}},0.12)
    if level<2 then return end
    for _,side in ipairs({-1,1}) do
        line({{0,1.8,0},{1.4*side,1.6,0},{1.7*side,0.85,-0.1},{1.3*side,1.1,-1.1}},0.12)
        line({{0,1.9,-0.2},{0.5*side,2.4,-0.25},{0.36*side,2.85,0},{0,3.0,0.1}},0.075)
        line({{0.1*side,2.33,-0.35},{0.38*side,2.45,-0.35}},0.07)
    end
    if level<3 then return end
    if weapon==1 then
        line({{1.35,0.85,-1.1},{1.88,2.4,-1.2},{2.5,4.0,-1.3},{2.1,2.35,-1.2},{1.35,0.85,-1.1}},0.09)
    elseif weapon==2 then
        line({{1.3,-0.1,-1},{1.3,4.3,-1},{1.1,3.65,-1},{1.5,3.65,-1},{1.3,4.3,-1}},0.085)
    elseif weapon==3 then
        line({{1.2,0,-1},{1.8,1.1,-1},{1.2,2.4,-1},{1.2,0,-1}},0.07)
    else
        line({{0,0,-1.4},{0.9,0.75,-1.4},{0.9,1.7,-1.4},{0,2,-1.4},{-0.9,1.7,-1.4},{-0.9,0.75,-1.4},{0,0,-1.4}},0.13)
    end
    if level<4 then return end
    for _,s in ipairs({-1,1}) do
        line({{0,1.8,-0.6},{1.85*s,2.1,0},{2.0*s,1.45,0},{0,1,-1}},0.13)
        line({{0,2.5,-0.45},{0.38*s,2.78,-0.4},{0.85*s,3.42,-0.2}},0.11)
        if level==5 then
            for j=1,4 do line({{s,1.5,0.5},{s*2.1,2.8,0.8},{s*(3.25+j*0.22),4.8-j*0.66,1.4},{s,1.3,0.65}},0.065) end
        end
    end
end
local function dispose(obj)
    if obj then pcall(function() CS.UnityEngine.Object.Destroy(obj) end) end
end
local function destroy(f)
    if not f then return end
    dispose(f.root)
    dispose(f.material)
end
local function create(f,n,hex,form,weapon)
    local U=CS.UnityEngine
    local shader=U.Shader.Find("Sprites/Default")
    if not shader then error("No shader") end
    f.root=U.GameObject("NR_"..f.kind)
    local pos=f.start
    f.root.transform.position=pos and U.Vector3(pos.x,pos.y,pos.z) or n.ViewPos
    f.material=U.Material(shader)
    local c=color(hex,0.78)
    A:Geometry(f.kind,form,weapon,function(points,thickness,joint,rod)
        local child=U.GameObject("NR_Line")
        child.transform:SetParent(f.root.transform,false)
        if joint then f.joints[#f.joints+1]={transform=child.transform,side=joint} end
        local line=child:AddComponent(typeof(U.LineRenderer))
        line.useWorldSpace=false
        line.sharedMaterial=f.material
        local tint=type(rod)=="string" and color(rod,.87) or rod and color("171322",1) or c
        line.startColor=tint
        line.endColor=tint
        line.startWidth=thickness
        line.endWidth=thickness*0.8
        line.positionCount=#points
        for i,v in ipairs(points) do line:SetPosition(i-1,U.Vector3(v[1],v[2],v[3])) end
    end,f)
end
local glow={
    fire="Effect/A/Prefabs/Beams/Impact/FireBeamImpact",
    illusion="Effect/A/Prefabs/Aura/SpinningAura/SpinningModular",
    mirror="Effect/A/Prefabs/Projectiles/Light/LightImpactNormal",
    rift="Effect/gsq/Prefab/long/fx_long002_fanshi_01",
    drain="Effect/A/Prefabs/Beams/Impact/WaterBeamImpact",
    armor="Effect/gsq/Prefab/Soul_Win",awake="Effect/gsq/Prefab/Soul_Win"
}
glow.blades,glow.void,glow.seal=glow.fire,glow.mirror,glow.illusion
glow.sight,glow.chains,glow.ward,glow.grove,glow.roots=glow.mirror,glow.rift,glow.illusion,glow.drain,glow.armor
glow.earth,glow.timber,glow.magnet=glow.armor,glow.grove,glow.rift
glow.wind,glow.typhoon,glow.bolt,glow.plasma=glow.mirror,glow.illusion,glow.mirror,glow.rift
glow.water,glow.ice,glow.storm,glow.steam=glow.drain,glow.drain,glow.mirror,glow.drain
glow.burst,glow.lava,glow.scorch=glow.fire,glow.fire,glow.fire
glow.moon=glow.mirror
glow.lunar=glow.mirror
glow.lunarWard=glow.mirror
glow.karmaOpen,glow.karmaSmall,glow.karmaRods=glow.mirror,glow.illusion,glow.mirror
glow.moonImpact=glow.mirror
glow.goldAim,glow.goldBlade=glow.mirror,glow.fire
glow.silver=glow.wind or glow.mirror
glow.strain,glow.collapse=glow.illusion,glow.drain
glow.tensei=glow.mirror
glow.rinne,glow.naraka=glow.illusion,glow.armor
glow.push,glow.pull,glow.orb,glow.great=glow.mirror,glow.rift,glow.illusion,glow.rift
glow.arms,glow.salvo,glow.cannon,glow.body=glow.armor,glow.fire,glow.mirror,glow.ward
glow.read,glow.learn,glow.rend,glow.extract=glow.illusion,glow.mirror,glow.rift,glow.seal
glow.absorb,glow.drainQi,glow.restoreQi,glow.barrier=glow.drain,glow.illusion,glow.grove,glow.mirror
local tints={fire="FB491D",illusion="FF265A",mirror="91E7FF",drain="32E5B8",awake="FF2838",
    push="C6ADFF",pull="838BFF",orb="B57AFF",great="EFE4FF",
    arms="FFAD55",salvo="FF6A37",cannon="FFDD84",body="FF956F",
    read="FFACD6",learn="FFD1C6",rend="FF537F",extract="FF779C",
    absorb="57E7CF",drainQi="38C5BE",restoreQi="88FBC4",barrier="8FEFFF",
    karmaOpen="FFCF56",karmaSmall="FFE590",karmaRods="FFC448",
    moonImpact="79FFEA",goldAim="FFB037",goldBlade="FFDF65",
    silver="D3F9FF",lunarWard="92FFFA",lunar="51FFED",moon="92DEF0",strain="FFAA59",collapse="FF5269",tensei="8DF6D0",naraka="DC94FF",rinne="BE8AFF",wind="73FBD8",bolt="C199FF",earth="DDAC66",water="43A8FF",scorch="FF8C32",
    plasma="FF709B",lava="FF520E",steam="DAF3FF",typhoon="51F8FD",magnet="D88AFF",
    ice="97F1FF",burst="FFC03C",storm="628DFF",timber="73CD64",
    blades="FFC664",void="9C82FF",seal="FF3869",rift="BC82FF",
    sight="B9B2FF",chains="F6B25A",ward="FFD280",grove="56D5AF",roots="96D76A"}
function A:Flash(n,kind,index,start,finish,life)
    local visible,pos=pcall(function() return n.ViewPos end)
    if not visible or not pos then return end
    pcall(function()
        local at=kind=="salvo" and finish or start
        WorldLua:PlayEffect(glow[kind],at and CS.UnityEngine.Vector3(at.x,at.y,at.z) or pos,1)
    end)
    if self.disabled or not CS.UnityEngine then return end
    self.flashes=self.flashes or {}
    if #self.flashes>=16 then return end
    local f={kind=kind,age=0,id=n.ID,start=start,finish=finish}
    if kind=="lunarWard" then f.life=life or 6 end
    if kind=="silver" then f.life=1.6 end
    if kind=="goldAim" then f.life=life or 1 end
    if kind=="goldBlade" then f.life=.72 end
    if kind=="moonImpact" then f.life=.24 end
    if kind=="karmaOpen" then f.spokes=index f.life=.88 end
    if kind=="karmaSmall" then f.life=3 end
    if kind=="karmaRods" then f.life=.52 end
    local ok,err=pcall(create,f,n,tints[kind] or palette[index])
    if not ok then
        destroy(f)
        self.disabled=true
        self:Cleanup()
        print("[NarutoUniverse] Unity FX "..tostring(err))
    else self.flashes[#self.flashes+1]=f end
end
function A:ClearAim(start)
    local list=self.flashes or {}
    for i=#list,1,-1 do
        if list[i].kind=="goldAim" and list[i].start==start then
            destroy(list[i])
            table.remove(list,i)
        end
    end
end
function A:EndArmor(id)
    if self.guards then destroy(self.guards[id]) self.guards[id]=nil end
end
function A:EndMantle(id)
    if self.mantles then destroy(self.mantles[id]) self.mantles[id]=nil end
end
local function mantle(A,id,n,count,dt)
    local f=A.mantles[id]
    local age=f and f.age or 0
    if not f or f.count~=count then
        A:EndMantle(id)
        f={kind="mantle",count=count,joints={}}
        A.mantles[id]=f
        create(f,n,"53F9E2")
    end
    local U=CS.UnityEngine
    age=age+dt
    f.age=age
    f.root.transform.position=n.ViewPos
    f.root.transform.localEulerAngles=U.Vector3(0,age*23,0)
    local scale=math.min(1,0.4+age*2.7)*(1+0.035*sin(age*4))
    f.root.transform.localScale=U.Vector3(scale,scale,scale)
    for _,joint in ipairs(f.joints) do
        local angle=2*pi*(joint.side-1)/count+age*1.52
        local r=1.48+0.07*sin(2*age+angle)
        joint.transform.localPosition=U.Vector3(r*cos(angle),1.4+0.5*sin(angle+age*0.6),r*sin(angle))
        joint.transform.localEulerAngles=U.Vector3(20*sin(angle),age*105,20*cos(angle))
    end
end
function A:EndGuardian(id)
    if self.sentinels then destroy(self.sentinels[id]) self.sentinels[id]=nil end
end
function A:GuardianHit(n,ally,v)
    local f=self.sentinels and self.sentinels[n.ID]
    local a,b=f and f.root.transform.position or ally.ViewPos,v.ViewPos
    self:Flash(n,"moonImpact",1,{x=a.x,y=a.y,z=a.z},{x=b.x,y=b.y,z=b.z})
end
local function sentinel(A,id,g,dt)
    local ally=ThingMgr:FindThingByID(g.allyId)
    if not ally or not ally.IsAlive or not ally.ViewPos then return A:EndGuardian(id) end
    A.sentinels=A.sentinels or {}
    local f=A.sentinels[id]
    if not f then
        f={kind="moonGuardian",joints={},dx=0,dz=1,aimWait=0}
        A.sentinels[id]=f
        create(f,ally,"6FFDE0")
    end
    local U=CS.UnityEngine
    local at=ally.ViewPos
    f.aimWait=f.aimWait-dt
    if f.aimWait<=0 then
        f.aimWait=.2
        f.target=GameMain:GetMod("NR_Lunar"):GuardTarget(ally)
    end
    local v=f.target and ThingMgr:FindThingByID(f.target)
    if v and v.ViewPos then
        local dx,dz=v.ViewPos.x-at.x,v.ViewPos.z-at.z
        local r=math.sqrt(dx*dx+dz*dz)
        if r>.01 then f.dx,f.dz=dx/r,dz/r end
    end
    local t=15-g.left
    local tr=f.root.transform
    tr.position=U.Vector3(at.x-1.6*f.dx,at.y+.1+.06*sin(3*t),at.z-1.6*f.dz)
    tr.localEulerAngles=U.Vector3(0,math.atan(f.dx,f.dz)*180/pi,0)
    local scale=math.min(1,.05+t/.3,g.left/.4)
    tr.localScale=U.Vector3(scale,scale,scale)
    local nextHit=g.nextHit
    local swing=math.max(0,math.min(1,(.47-nextHit)/.36))
    local recoil=math.max(0,1-(3-nextHit)/.36)
    local arm=(math.floor((t+nextHit-1)/3+.5)%2==0) and 1 or -1
    for _,joint in ipairs(f.joints) do
        local k=joint.side>0 and 1 or -1
        local lift=v and (k==arm and swing or recoil) or 0
        local shoulder=(18+5*sin(3*t+k)+72*lift)*pi/180
        local bend=44-36*lift
        local x,y,z=1.38*k,2.77,.02
        if math.abs(joint.side)==2 then
            y,z=y-1.09*cos(shoulder),z+1.09*sin(shoulder)
            shoulder=shoulder+bend*pi/180
        end
        joint.transform.localPosition=U.Vector3(x,y,z)
        joint.transform.localEulerAngles=U.Vector3(-shoulder*180/pi,0,0)
    end
end
function A:Cleanup()
    self:Close()
    for _,f in pairs(self.sentinels or {}) do destroy(f) end
    self.sentinels={}
    for _,f in pairs(self.mantles or {}) do destroy(f) end
    self.mantles={}
    for _,f in pairs(self.spirits or {}) do destroy(f) end
    self.spirits={}
    for _,f in pairs(self.links or {}) do destroy(f) end
    self.links={}
    for _,f in pairs(self.guards or {}) do destroy(f) end
    for _,f in ipairs(self.flashes or {}) do destroy(f) end
    self.guards,self.flashes={},{}
end
function A:Animate(dt)
    local U=CS.UnityEngine
    self:AnimateSpirits(dt)
    self:AnimateLinks(dt)
    self.guards=self.guards or {}
    self.mantles=self.mantles or {}
    local function guard(id,n,tint,form,weapon)
        if not n or not n.IsAlive or not n.ViewPos then return self:EndArmor(id) end
        local f=self.guards[id]
        if not f then
            f={kind="guard",age=0}
            self.guards[id]=f
            create(f,n,palette[tint],form,weapon)
        end
        f.age=f.age+dt
        f.root.transform.position=n.ViewPos
        local s=(0.8+form*0.14)*(1+0.026*sin(f.age*3))*math.min(1,0.3+f.age*2)
        f.root.transform.localScale=U.Vector3(s,s,s)
        f.root.transform.localEulerAngles=U.Vector3(0,12*sin(f.age*1.6),0)
    end
    for id,p in pairs(main().people) do
        local t=p.clan and p.clan.shrine
        local s=t and t.mantle
        if s and s.active and s.guardian and not self.sentinelWarn then
            local ok,err=pcall(sentinel,self,id,s.guardian,dt)
            if not ok then
                self:EndGuardian(id)
                self.sentinelWarn=true
                print("[NarutoUniverse] guardian FX "..tostring(err))
            end
        elseif self.sentinels and self.sentinels[id] then self:EndGuardian(id) end
        if s and s.active and not self.mantleWarn then
            local n=ThingMgr:FindThingByID(id)
            if n and n.IsAlive and n.ViewPos then
                local ok,err=pcall(mantle,self,id,n,s.orbs,dt)
                if not ok then
                    self:EndMantle(id)
                    self.mantleWarn=true
                    print("[NarutoUniverse] mantle FX "..tostring(err))
                end
            else self:EndMantle(id) end
        elseif self.mantles[id] then self:EndMantle(id) end
        local a=p.iris
        if a and (a.armor or 0)>0 and p.active then
            guard(id,ThingMgr:FindThingByID(id),a.color,a.form,a.weapon)
        elseif self.guards[id] then self:EndArmor(id) end
    end
    local raid=main().raid
    if raid and raid.enabled then
        for _,b in pairs(raid.seen) do
            if b.shell then
                local n=ThingMgr:FindThingByID(b.id)
                if GameMain:GetMod("NR_Duel").Hostile(n) then guard(b.id,n,2,5,1)
                else self:EndArmor(b.id) end
            end
        end
    end
    local list=self.flashes or {}
    for i=#list,1,-1 do
        local f=list[i]
        f.age=f.age+dt
        local n=ThingMgr:FindThingByID(f.id)
        local lifetime=f.life or (f.kind=="lunar" and 3.4 or f.kind=="moon" and 2.6 or f.kind=="tensei" and 3.2 or f.kind=="naraka" and 2.8 or 1.15)
        if not n or not n.IsAlive or f.age>=lifetime or (f.kind=="lunarWard" and not n.ViewPos) then
            destroy(f)
            table.remove(list,i)
        elseif f.personal then
            local fx=GameMain:GetMod("NR_PersonalFX")
            local ok,err=pcall(fx.Animate,fx,f,n,U)
            if not ok then
                destroy(f)
                table.remove(list,i)
                if not self.giftWarn then print("[NarutoUniverse] Personal FX "..tostring(err)) self.giftWarn=true end
            end
        else
            local s=0.25+1.15*sin(pi*f.age/1.15)
            if f.kind=="drain" then s=1.5-1.25*f.age
            elseif f.kind=="seal" then s=math.min(1,0.3+f.age*2) end
            if not f.start then f.root.transform.position=n.ViewPos end
            local sprout=f.kind=="grove" or f.kind=="roots" or f.kind=="timber" or f.kind=="earth" or f.kind=="ice"
            local spin=sprout and 15 or f.kind=="drain" and -240 or 240
            local radius=f.kind=="chains" and 1.8-f.age or sprout and 1 or s
            if f.kind=="typhoon" or f.kind=="wind" then spin=510 end
            if f.kind=="rinne" then spin=-110 radius=0.25+1.15*f.age end
            if f.kind=="burst" or f.kind=="water" then radius=0.25+f.age*1.35 end
            local phase=f.age/lifetime
            if f.kind=="karmaOpen" then
                spin,radius,s=90,.32+1.18*sin(pi*phase),1
            elseif f.kind=="karmaSmall" then
                radius=.16+.84*math.max(0,1-phase*4,(phase-.84)/.16)^2
                spin,s=-130,radius
            elseif f.kind=="karmaRods" then
                local a,b=f.start,f.finish
                local t=math.min(1,phase*1.34)^2
                f.root.transform.position=U.Vector3(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t+1.1+.71*(1-t),a.z+(b.z-a.z)*t)
                radius=.17+.83*t
                spin,s=0,radius
            elseif f.kind=="moonImpact" then
                spin,radius,s=0,1,1-.2*phase
            elseif f.kind=="goldAim" then
                spin,radius,s=0,1,1+.4*sin(phase*4*pi)
            elseif f.kind=="goldBlade" then
                spin,radius,s=0,math.min(1,.28+phase*6),.2+1.15*sin(phase*pi)
            elseif f.kind=="silver" then
                spin=-320
                radius=(1-(1-phase)^4)*math.min(1,6*(1-phase))
                s=math.min(1,phase*4)*(1-phase^3)
            elseif f.kind=="lunarWard" then
                spin=-57
                radius=math.min(1,phase*18,(1-phase)*9)*(1+0.04*sin(f.age*5))
                s=radius
            elseif f.kind=="lunar" then
                spin=98
                radius=math.min(1,phase*4,(1-phase)*3)*(1+0.08*sin(phase*pi*6))
                s=math.min(1,phase*2.7,(1-phase)*6)
            elseif f.kind=="moon" then
                spin=32
                radius=math.min(1,phase*5,(1-phase)*4)
                s=math.min(1,phase*3,(1-phase)*5)
            elseif f.kind=="strain" then
                spin=42
                radius=0.68+0.52*sin(phase*pi)+0.1*sin(phase*pi*5)
                s=0.35+0.9*sin(phase*pi)^2
            elseif f.kind=="collapse" then
                spin=-155
                radius=0.04+1.6*(1-phase)^2
                s=math.min(1,phase*6)*(1-phase^3)
            elseif f.kind=="tensei" then
                spin=60
                radius=math.min(1,phase*5,(1-phase)*4)
                s=math.min(1,phase*2.8,(1-phase)*4)
            elseif f.kind=="naraka" then
                spin=0
                radius=math.min(1,phase*6,(1-phase)*6)
                s=radius*(1+0.07*sin(phase*pi*4))
            end
            if f.kind=="push" or f.kind=="great" then
                radius=0.4+(f.kind=="great" and 31.6 or 13.6)*(1-(1-phase)^2)
                spin=18
            elseif f.kind=="pull" then radius=0.5+7*(1-phase)^2 spin=-65
            elseif f.kind=="orb" then radius=1 s=0.85+0.16*sin(pi*phase) spin=-175
            elseif f.kind=="arms" then spin=18 radius=0.72+0.5*sin(phase*pi) s=1
            elseif f.kind=="body" then spin=65 radius=0.9+0.15*sin(phase*pi) s=1
            elseif f.kind=="read" or f.kind=="learn" then
                spin=180 radius=f.kind=="read" and 1 or 1.6-phase s=0.55+0.6*phase
            elseif f.kind=="rend" then spin=-30 radius=0.4+phase*1.7 s=1
            elseif f.kind=="extract" then spin=230 radius=1.4-phase s=0.6+phase
            elseif f.kind=="absorb" or f.kind=="drainQi" then spin=-310 radius=1.45-phase s=1
            elseif f.kind=="restoreQi" then spin=200 radius=0.85 s=0.3+phase
            elseif f.kind=="barrier" then spin=40 radius=0.9+0.12*sin(phase*pi) s=1
            elseif f.kind=="cannon" then radius=1 s=1 spin=0
            elseif f.kind=="salvo" then
                local a,b=f.start,f.finish
                local t=math.min(1,f.age/0.8)
                f.root.transform.position=U.Vector3(a.x+(b.x-a.x)*t,a.y+(b.y-a.y)*t+0.6+10*t*(1-t),a.z+(b.z-a.z)*t)
                radius=0.65+math.max(0,f.age-0.8)*3
            end
            f.root.transform.localEulerAngles=U.Vector3(0,spin*f.age,0)
            f.root.transform.localScale=U.Vector3(radius,sprout and math.min(1,f.age*2) or s,radius)
        end
    end
end
function A:OnStep(dt)
    if not self.disabled and dt and dt>0 and CS.UnityEngine then
        local ok,err=pcall(self.Animate,self,dt)
        if not ok then
            self.disabled=true
            self:Cleanup()
            print("[NarutoUniverse] animation "..tostring(err))
        end
    end
end
function A:OnLeave() self:Cleanup() end

-- Outlines are built once per spirit. Wings, claws and legs pivot in local
-- space. No Unity references enter the character record.
function A:SpiritShape(kind,line)
    local bird,crab,heavy=kind=="falcon",kind=="crab",kind=="rhino"
    if crab then
        line(arc(0.82,0.65,0,2*pi,14,0.57),0.11)
        line(arc(0.56,0.96,0,2*pi,12,0.39),0.08)
        line(arc(1.62,0.06,0,2*pi,40),0.045)
        for _,s in ipairs({-1,1}) do
            for i=-1,1 do
                line({{s*0.52,0.64,i*0.3},{s*1.13,0.8,i*0.56},{s*1.45,0.07,i*0.9}},0.09)
            end
            line({{s*0.42,0.65,0.2},{s*1.12,0.87,0.76},{s*1.23,1.15,1.34},
                {s*0.92,1,1.04},{s*0.56,1.21,1.45},{s*0.7,0.85,0.79},{s*1.12,0.87,0.76}},0.11,s)
            line({{s*0.18,0.95,0.3},{s*0.24,1.19,0.52}},0.11)
        end
    elseif bird then
        for _,s in ipairs({-1,1}) do
            line({{0,0,0.61},{s*0.82,0.27,0.92},{s*2.15,0,-0.05},
                {s*1.12,0.08,-0.62},{s*0.12,0,-0.49}},0.08,s)
            for i=1,4 do
                line({{s*0.35,0.09,0.37},{s*(0.6+i*0.29),0.03,-1+i*0.19}},0.06,s)
            end
            line({{0,0,-1.34},{s*0.53,0,-1.58},{s*0.13,0,-0.62},{s*0.27,0,0.5},
                {0,0.34,0.9},{0,0.12,1.34},{0,-0.12,1.23},{s*0.23,-0.11,0.55},{0,-0.18,-0.68}},0.08)
        end
    else
        local width=heavy and 0.68 or 0.38
        for _,s in ipairs({-1,1}) do
            local x=s*width
            line({{0,1.3,-1.08},{x,1.42,-0.75},{x,1.56,0.64},{x*0.74,1.17,1.27},
                {0,0.9,1.84},{x*0.63,0.72,1.25},{x,0.66,0.45},{x,0.72,-0.85},{0,1.3,-1.08}},0.1)
            line({{x,1.5,0.56},{x*1.24,heavy and 1.82 or 2.19,0.69},{0,1.62,1.22},{0,0.9,1.84}},0.075)
            for _,z in ipairs({-1,1}) do
                line({{x,1.14,z*0.69},{x,0.52,z*0.85},{x,0.09,z*0.72},
                    {x,0.08,z*0.72+0.29},{x,0.52,z*0.85}},heavy and 0.17 or 0.09,s*z)
            end
        end
        if heavy then
            line({{0,1.32,1.37},{0,1.91,2.1},{0,0.98,1.73}},0.16)
            for _,z in ipairs({-0.58,0.44}) do
                line({{-width,0.7,z},{-width,1.5,z},{0,1.79,z},{width,1.5,z},{width,0.7,z}},0.115)
            end
        else
            line({{0,1.19,-0.91},{0,1.64,-1.6},{0,2.03,-1.95},{0,1.27,-1.69},{0,0.86,-0.84}},0.085)
        end
    end
end
function A:EndSpirit(id)
    if self.spirits then destroy(self.spirits[id]) self.spirits[id]=nil end
end
function A:AnimateSpirits(dt)
    local U=CS.UnityEngine
    self.spirits=self.spirits or {}
    for id,f in pairs(self.spirits) do
        local p=main().people[id]
        local s=p and p.rinne and p.rinne.paths
        if not s or s.spirit~=f.spirit or not p.active then self:EndSpirit(id) end
    end
    for id,p in pairs(main().people) do
        local s=p.rinne and p.rinne.paths
        local b=s and s.spirit
        if b and p.active then
            local n=ThingMgr:FindThingByID(id)
            if n and n.IsAlive and n.ViewPos then
                local f=self.spirits[id]
                if not f then
                    f={kind=b.id,spirit=b,joints={},age=0,x=b.x,y=b.y,z=b.z}
                    self.spirits[id]=f
                    create(f,n,GameMain:GetMod("NR_Paths").skills[b.id].tint)
                end
                f.age=f.age+dt
                local smooth=1-math.exp(-7*dt)
                for _,k in ipairs({"x","y","z"}) do f[k]=f[k]+(b[k]-f[k])*smooth end
                local bird,crab=b.id=="falcon",b.id=="crab"
                local wave=sin(f.age*(bird and 9 or crab and 4 or 7))
                local t=f.root.transform
                local height=bird and 2.1+0.18*wave or 0.14+0.08*wave
                t.position=U.Vector3(f.x,f.y+height,f.z)
                t.localEulerAngles=U.Vector3(0,b.yaw,0)
                local scale=math.min(1,f.age*4)*(b.id=="rhino" and 1.16 or 0.92)
                t.localScale=U.Vector3(scale,scale,scale)
                for _,j in ipairs(f.joints) do
                    local angle=j.side*wave
                    j.transform.localEulerAngles=U.Vector3((bird or crab) and 0 or angle*11,
                        crab and angle*12 or 0,bird and angle*32 or 0)
                end
            else self:EndSpirit(id) end
        end
    end
end

-- Six faceless guardians, with the role mark suspended above the shoulders.
function A:BodyShape(role,line)
    line(arc(0.8,0.06,0,2*pi,24),0.045)
    line(arc(0.36,1.56,0,2*pi,12,0.24),0.09)
    line(arc(0.25,1.91,0,2*pi,12,0.23),0.075)
    line(arc(0.23,1.04,0,2*pi,10,0.16),0.09)
    for _,s in ipairs({-1,1}) do
        line({{0,2.19,0},{s*0.21,2.07,0},{s*0.19,1.81,0.14},{0,1.67,0.16}},0.08)
        line({{0,1.64,0.12},{s*0.43,1.52,0},{s*0.21,1.04,0.12},
            {s*0.47,0.57,-0.19},{0,0.64,-0.14}},0.095)
        line({{s*0.39,1.5,0},{s*0.57,1.13,0.09},{s*0.36,1.16,0.46}},0.105,s)
        line({{s*0.16,0.94,0},{s*0.2,0.49,0.15},{s*0.3,0.1,-0.08},{s*0.32,0.09,0.22}},0.1)
        local rod={{s*0.13,1.07,-0.25},{s*0.59,2.12,-0.32}}
        line(rod,0.11)
        line(rod,0.07,nil,true)
    end
    if role=="deva" then
        for i=1,3 do line(arc(0.34+i*0.15,2.2+i*0.09,0,2*pi,26),0.045) end
    elseif role=="asura" then
        for _,s in ipairs({-1,1}) do
            for i=1,2 do line({{s*0.28,1.6,-0.09},{s*0.85,1.37+i*0.24,-0.12},{s*0.94,1.24+i*0.3,0.47}},0.13,s) end
        end
    elseif role=="human" then
        line({{0,2.21,0},{0.28,2.53,0},{0,2.88,0},{-0.28,2.53,0},{0,2.21,0}},0.08)
    elseif role=="preta" then
        for i=1,3 do line(arc(0.84,0.55+i*0.29,0,2*pi,20),0.048) end
    elseif role=="animal" then
        for _,s in ipairs({-1,1}) do
            line({{0,1.5,-0.24},{s*1.35,2.17,-0.37},{s*0.69,1.19,-0.28},{0,1.5,-0.24}},0.09,s)
        end
    else
        line({{-0.57,2.65,0},{-0.31,2.24,0},{0,2.66,0},{0.31,2.24,0},{0.57,2.65,0}},0.09)
    end
end
function A:AnimateLinks(dt)
    local U=CS.UnityEngine
    local O=GameMain:GetMod("NR_Outer")
    self.links=self.links or {}
    for id,f in pairs(self.links) do
        local p=main().people[f.owner]
        local s=p and p.rinne and p.rinne.paths
        if not s or not p.active or not s.outer or s.outer.slots[f.role]~=f.link or not f.link.on then
            destroy(f)
            self.links[id]=nil
        end
    end
    for id,p in pairs(main().people) do
        local s=p.rinne and p.rinne.paths
        if p.active and s and s.outer then
            for k,b in pairs(s.outer.slots) do
                if b.on and b.x then
                    local f=self.links[b.id]
                    if not f then
                        f={kind="link",role=k,link=b,owner=id,age=0,joints={},start=b,x=b.x,y=b.y,z=b.z}
                        self.links[b.id]=f
                        create(f,nil,O.roles[k].color)
                    end
                    local smooth=1-math.exp(-6*dt)
                    f.age=f.age+dt
                    f.x,f.y,f.z=f.x+(b.x-f.x)*smooth,f.y+(b.y-f.y)*smooth,f.z+(b.z-f.z)*smooth
                    local root=f.root.transform
                    local wave=sin(3*f.age+b.id)
                    root.position=U.Vector3(f.x,f.y+0.12+0.07*wave,f.z)
                    root.localEulerAngles=U.Vector3(0,b.yaw,0)
                    local scale=math.min(1,f.age*4)
                    root.localScale=U.Vector3(scale,scale,scale)
                    local casting=b.delay==O.roles[k].period
                    for _,j in ipairs(f.joints) do
                        j.transform.localEulerAngles=U.Vector3(casting and -14 or 3*wave,0,j.side*wave*4)
                    end
                end
            end
        end
    end
end

-- Personal effects use the same material lifecycle and scene budget as the paths.
function A:Personal(n,kind,rank,start,finish,target,side,count)
    local fx=GameMain:GetMod("NR_PersonalFX")
    self.flashes=self.flashes or {}
    if self.disabled or not CS.UnityEngine or self.giftWarn or #self.flashes>=16 then
        if not side or side==1 then
            pcall(function() WorldLua:PlayEffect(glow.rinne,n.ViewPos,1) end)
        end
        return
    end
    local def=GameMain:GetMod("NR_Personal").skills[kind]
    local f={kind=kind,id=n.ID,personal=true,age=0,rank=rank,life=fx.life[kind] or 1.5,
        start=start,finish=finish,target=target,side=side,count=count,joints={}}
    if target then
        local p=main().people[n.ID]
        local g=p and p.rinne and p.rinne.personal
        if g and g.shadows then f.age=1-g.shadows.left end
    end
    local ok,err=pcall(create,f,n,def and def.tint or "EBE3FF")
    if not ok then
        destroy(f)
        self.giftWarn=true
        print("[NarutoUniverse] Personal geometry "..tostring(err))
    else
        self.flashes[#self.flashes+1]=f
    end
end
