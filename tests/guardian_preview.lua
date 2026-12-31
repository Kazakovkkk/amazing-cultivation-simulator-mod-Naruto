-- Sample the game model and joint transforms through the mock Unity renderer.
return function(A,n,g,f,path)
    local frames,styles={},{}
    local function sample(t)
        g.left,g.nextHit=15-t,1-t
        while g.nextHit<=0 do g.nextHit=g.nextHit+3 end
        A:OnStep(.1)
        local arms={}
        for _,j in ipairs(f.joints) do arms[j.side]=j.transform end
        local k=0
        A:Geometry("moonGuardian",nil,nil,function(points,width,joint,tint)
            k=k+1
            local coords={}
            for _,pt in ipairs(points) do
                local x,y,z=pt[1],pt[2],pt[3]
                if joint then
                    local tr=arms[joint]
                    local a=math.rad(tr.localEulerAngles.x)
                    local pos=tr.localPosition
                    x,y,z=x+pos.x,y*math.cos(a)-z*math.sin(a)+pos.y,y*math.sin(a)+z*math.cos(a)+pos.z
                end
                local depth=z*.84-x*.54
                local sx,sy=320+90*(x*.84+z*.54),540-90*(.95*(y+f.root.transform.position.y)-.31*depth)
                assert(sx>10 and sx<630 and sy>48 and sy<590)
                coords[#coords+1]=string.format("%.1f,%.1f",sx,sy)
            end
            frames[k]=frames[k] or {}
            table.insert(frames[k],table.concat(coords," "))
            styles[k]=string.format('stroke="#%s" stroke-width="%.1f" opacity="%s"',tint,width*66,tint=="98ADBF" and ".68" or ".96")
        end,f)
    end
    for i=0,60 do sample(1.5+i/10) end
    local out=assert(io.open(path,"w"))
    out:write([[<svg xmlns="http://www.w3.org/2000/svg" width="640" height="650" viewBox="0 0 640 650">
<title>Лунный страж · предпросмотр двух ударов</title>
<defs><radialGradient id="night"><stop stop-color="#194148"/><stop offset="1" stop-color="#0D1420"/></radialGradient></defs>
<rect width="640" height="650" rx="18" fill="url(#night)"/>
<g font-family="Segoe UI, Arial" text-anchor="middle" fill="#CBFCEF">
<text x="320" y="46" font-size="24" letter-spacing="4">ЛУННЫЙ СТРАЖ</text>
<text x="320" y="615" font-size="15" fill="#9EB4C8">Тенсейган  ·  100% мастерства  /  9 сфер  /  15 секунд</text>
</g>
<ellipse cx="320" cy="535" rx="142" ry="38" fill="#071624" opacity=".8"/>
<g fill="none" stroke-linejoin="round" stroke-linecap="round">
]])
    for i,seq in ipairs(frames) do
        out:write('<polyline ',styles[i],' points="',seq[1],'">')
        if seq[1]~=seq[5] then
            out:write('<animate attributeName="points" dur="6s" repeatCount="indefinite" values="',table.concat(seq,";"),'"/>')
        end
        out:write('</polyline>\n')
    end
    out:write('</g></svg>\n')
    out:close()
end