local F=GameMain:NewMod("NR_PersonalFX")
local pi,cos,sin=math.pi,math.cos,math.sin
F.life={limbo=1.48,impact=.44,shock=0.85,swap=0.86,portal=1.3,rewind=1.9,edict=2.1,tree=2.4,
    reveal=1.6,mark=3,reflect=2.1,ashes=1.08,winter=1.9}
local function smooth(t,a,b)
    local f=math.max(0,math.min(1,(t-a)/(b-a)))
    return f*f*(3-2*f)
end
local function at(r,a,h) return {r*cos(a),h,r*sin(a)} end
local function ring(r,h,vertical,offset)
    local p={}
    for i=0,36 do
        local a=2*pi*i/36
        p[#p+1]=vertical and {r*cos(a),h+r*sin(a),offset or 0} or at(r,a,h)
    end
    return p
end
local function shadow(line)
    -- Facing +Z. Separate hands, scarf and trailing streaks move during the dash.
    line(ring(.65,.04),.037,"floor")
    line(ring(.22,1.81,true),.067)
    line({{-.2,1.83,.08},{0,1.8,.2},{.2,1.83,.08}},.085)
    line({{-.19,1.94,0},{-.05,2.17,-.05},{.13,2.1,-.12},{.16,1.96,0}},.07)
    for _,s in ipairs({-1,1}) do
        line({{0,1.61,.12},{s*.34,1.46,0},{s*.2,.93,.12},{s*.42,.36,-.18},
            {0,.49,-.13},{s*.18,.95,-.14},{s*.34,1.46,0}},.087)
        line({{s*.14,.83,0},{s*.21,.48,s*.26},{s*.34,.09,s*.43},{s*.34,.08,s*.43+.19}},.095)
        line({{s*.31,1.45,0},{s*.51,1.15,.12},{s*.33,1.31,.54}},.13,s==1 and "fist" or "back")
        line({{s*.23,1.58,0},{s*.3,1.48,-.62},{s*.18,1.6,-1.23},{s*.2,1.39,-1.68}},.06,"scarf")
    end
    line(ring(.27,.96),.08)
    for i=1,5 do
        local x=(i%2-.5)*.49
        line({{x,.24+i*.25,-.2},{x*.65,.24+i*.25,-.85-i*.13}},.04,"trail")
    end
end
function F:Shape(f,line)
    local id,tier=f.kind,f.rank
    if id=="limbo" then return shadow(line) end
    if id=="impact" then
        for i=1,10+tier do
            local a=2*pi*i/(10+tier)
            line({at(.32,a,1.3),at(.91,a+.08,1.05+i%3*.34),at(1.13+i%2*.5,a,1+i%3*.47)},.076)
        end
    elseif id=="swap" then
        for _,sign in ipairs({-1,1}) do
            local trail={}
            for i=0,24 do
                local a=sign*pi*i/24
                trail[#trail+1]=at(1.45,a,1.25+.84*sign*cos(a))
            end
            line(trail,.085,sign)
            line({at(1.02,sign*2.7,1.25-.84*sign),trail[25],at(1.88,sign*2.7,1.25-.84*sign)},.1,sign)
        end
        line(ring(1.29,.1),.05)
    elseif id=="portal" then
        for i=1,3 do line(ring(.68+i*.18,1.33,true),.052,i) end
        for i=1,8+tier do
            local a=i*2*pi/(8+tier)
            local p={}
            for j=0,6 do
                local r=1.02+j*.105
                p[#p+1]={cos(a+j*.06)*r,1.33+sin(a+j*.06)*r,j*.064}
            end
            line(p,.052)
        end
    elseif id=="rewind" then
        for i=1,2 do line(ring(1.05+i*.13,1.55,true),.056) end
        for i=1,12 do
            local a=i*pi/6
            local r=i%3==0 and .84 or 1
            line({{r*cos(a),1.55+r*sin(a),0},{1.15*cos(a),1.55+1.15*sin(a),0}},.055)
        end
        line({{-.45,1.9,0},{0,1.55,0},{.72,1.55,0}},.082,"hands")
    elseif id=="edict" then
        for i=1,3 do line(ring(1.08,.32+i*.49),.066) end
        for i=1,6 do
            local a=i*pi/3
            line({at(1.1,a,.2),at(1.1,a-.21,1.13),at(1.1,a,2.46),at(1.1,a+.21,1.13),at(1.1,a,.2)},.06,i)
        end
    elseif id=="tree" then
        for i=1,6+tier do
            local a=i*2*pi/(6+tier)
            line({at(1.82,a,.06),at(.78,a+.38,.16),at(.21,a,1.5),at(.29,a+.46,2.6),
                at(1.12,a,3.3),at(1.79,a+.31,3.72)},.084)
            line({at(1.12,a,3.3),at(1.03,a-.22,4.07),at(1.34,a,3.67)},.065)
            line({at(1.52,a,.02),at(1.52,a,.28)},.073,i)
        end
        line(ring(1.1,.12),.065)
    elseif id=="reveal" or id=="shock" then
        for i=0,2 do line(ring(1-i*.1,.14+.14*i),.07) end
        for i=1,10+tier do
            local a=2*pi*i/(10+tier)
            line({at(.52,a,.05),at(.85,a,.25),at(1,a,.12)},.056)
        end
    elseif id=="mark" then
        line({{-.89,2.7,0},{0,3.1,0},{.89,2.7,0},{0,2.3,0},{-.89,2.7,0}},.066)
        line(ring(.23,2.7,true),.096)
        line(ring(.83,.08),.05)
    elseif id=="reflect" then
        for i=1,6+tier do
            local a=2*pi*i/(6+tier)
            line({at(1.38,a,.2),at(1.55,a-.28,1.26),at(1.38,a,2.5),
                at(1.55,a+.28,1.26),at(1.38,a,.2)},.078,i)
        end
        line(ring(1.53,1.26),.05)
    elseif id=="ashes" then
        line(ring(1,.06),.05)
        for i=1,10+tier do
            local a=2*pi*i/(10+tier)
            line({at(.08,a,.05),at(.31,a+.18,.08),at(.46,a-.11,.14),at(.72,a+.04,.03),at(.95,a+.09,.07)},.06)
            local r=.3+.65*(i%4)/3
            line({at(r,a,.1),at(r,a+.07,.38)},.09,i)
        end
    elseif id=="winter" then
        for i=1,6+tier do
            local a=2*pi*i/(6+tier)
            line({at(.59,a,.02),at(1.08,a-.14,.75),at(1.35,a,1.8+i%3*.45),
                at(1.08,a+.14,.75),at(.59,a,.02)},.073)
            line({at(1.6,a,2.6),at(1.56,a+.03,2.71)},.086,i)
        end
        line(ring(1.12,.1),.059)
    end
end
local function dash(f,U)
    local target=ThingMgr:FindThingByID(f.target)
    local t=f.age
    local a,b=f.start,(target and target.IsAlive and target.ViewPos) or f.finish
    local angle=2*pi*(f.side-1)/f.count
    local dx,dz=b.x-a.x,b.z-a.z
    local heading=math.atan(dx,dz)
    local arc=angle+heading
    local u=smooth(t,.31,.98)
    local reach=smooth(t,.78,1)*(1-smooth(t,1.09,1.32))
    local vanish=1-smooth(t,1.05,1.48)
    local scale=smooth(t,0,.24)*vanish
    local rush=sin(pi*u)
    local x=a.x+dx*u-sin(arc)*(1.3+2.25*rush)
    local z=a.z+dz*u-cos(arc)*(1.3+2.25*rush)
    local root=f.root.transform
    root.position=U.Vector3(x,a.y+(b.y-a.y)*u+.27*rush+(1-vanish)*.6,z)
    root.localEulerAngles=U.Vector3(19*rush+7*reach,math.deg(math.atan(b.x-x,b.z-z)),0)
    root.localScale=U.Vector3(scale,scale*(1-.18*sin(pi*smooth(t,.14,.42))),scale)
    for _,joint in ipairs(f.joints) do
        local v,part=joint.transform,joint.side
        if part=="trail" then v.localScale=U.Vector3(rush,rush,2.3*rush)
        elseif part=="fist" then
            v.localScale=U.Vector3(1,1,1+reach)
            v.localPosition=U.Vector3(-.2*reach,0,.25*reach)
        elseif part=="back" then v.localEulerAngles=U.Vector3(-24*rush,0,0)
        elseif part=="scarf" then v.localScale=U.Vector3(1,1,1+1.1*rush)
        else v.localEulerAngles=U.Vector3(-19*rush-7*reach,0,0) end
    end
end
function F:Animate(f,n,U)
    if f.kind=="limbo" then return dash(f,U) end
    local t,k,root=f.age/f.life,f.kind,f.root.transform
    local wave=sin(pi*t)
    local w=math.min(1,6*t,6*(1-t))
    local h,yaw=w,0
    if not f.start then root.position=n.ViewPos end
    if k=="reveal" or k=="shock" then
        w=(k=="shock" and 6 or 26)*(1-(1-t)^2)
        h=wave
    elseif k=="impact" then w=.23+1.4*(1-(1-t)^3) h=1+.2*wave yaw=25*t
    elseif k=="tree" then h=smooth(t,0,.45)*(1-smooth(t,.82,1)) yaw=20*t
    elseif k=="ashes" then w=5+f.rank h=wave
    elseif k=="edict" then w=w*(2-wave) yaw=180*t
    elseif k=="winter" then h=wave*1.25 yaw=12*wave
    elseif k=="reflect" then yaw=-120*t
    elseif k=="portal" then yaw=180*t
    elseif k=="mark" then h=w*(1+.04*sin(t*pi*6)) end
    root.localScale=U.Vector3(w,h,w)
    root.localEulerAngles=U.Vector3(0,yaw,0)
    for _,j in ipairs(f.joints) do
        local v=j.transform
        if k=="rewind" then
            local a=-4*pi*t
            v.localEulerAngles=U.Vector3(0,0,math.deg(a))
            v.localPosition=U.Vector3(1.55*sin(a),1.55*(1-cos(a)),0)
        elseif k=="swap" or k=="portal" then
            v.localEulerAngles=U.Vector3(0,t*180*j.side,0)
        else
            local q=(t+j.side*.31)%1
            local y=k=="winter" and -2.55*q or k=="tree" and 4*q or k=="ashes" and 2*q or .16*sin(2*pi*q)
            v.localPosition=U.Vector3(0,y,0)
        end
    end
end
