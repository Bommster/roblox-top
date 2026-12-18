-- Original procedural combat choreography. World-space trails, joint angles and
-- timing are identical in Studio and in the offline renderer. No asset IDs.
local Motion={}
Motion.__index=Motion
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local function unit(x) return math.clamp(x,0,1) end
local function smooth(x) x=unit(x);return x*x*(3-2*x) end
local ice,foam,fire,gold,violet,white="4AEFFF","99FFE1","FF643A","FFCA4A","C98BFF","FFFBDD"
local tint={Bow={gold,ice,"8BFF62",foam},Corsair={foam,"59EAFF",ice,gold},Gunslinger={ice,violet,gold,fire},
    Stormcaller={ice,violet,"A4B4FF",foam},Tidekeeper={"64FFC2","71CCFF",gold,foam}}
function Motion.new()
    return setmetatable({actions={},hurt={},traces={},hand={}},Motion)
end
function Motion:clear(id)
    self.actions[id]=nil
    self.hurt[id]=nil
    self.hand[id]=nil
    for i=#self.traces,1,-1 do
        local v=self.traces[i]
        if v.actor==id or v.other==id then table.remove(self.traces,i) end
    end
end
function Motion:push(e,class,t)
    local dx,dz=e.u-e.x,e.v-e.z
    local d=math.sqrt(dx*dx+dz*dz)
    if d<0.01 then dx,dz=0,-1 else dx,dz=dx/d,dz/d end
    local dual=class=="Corsair"
    local hue=if e.kind=="skill" then tint[class][e.n] else (if dual then foam elseif class=="Stormcaller" then violet else gold)
    local v={kind=e.kind,actor=e.actor,other=e.other,x=e.x,z=e.z,u=e.u,v=e.v,dx=dx,dz=dz,
        t=t,n=e.n,class=class,dual=dual,color=hue,side=1}
    if e.kind=="swing" or e.kind=="skill" then
        if e.kind=="swing" then
            v.side=-(self.hand[e.actor] or -1)
            self.hand[e.actor]=v.side
        end
        self.actions[e.actor]=v
    elseif e.kind=="hit" then
        -- Authoritative damage is already known. Show its flash on contact.
        local move=self.actions[e.actor]
        local lag=0.065
        if move and t-move.t<0.05 and move.other==e.other then
            if not dual then lag=if move.kind=="skill" and move.n==4 then 0.19 else 0.125
            elseif move.kind=="skill" and move.n==3 then lag=0.165 end
        end
        v.t=t+lag
        self.hurt[e.other]=v.t
    elseif e.kind=="kill" then
        v.t=self.hurt[e.other] or t
    end
    table.insert(self.traces,v)
    return v.t-t
end

-- Body twist, forward step, height, two shoulder rotations (degrees), then hit flash.
function Motion:pose(id,t,wind,class)
    local a=self.actions[id]
    local h=t-(self.hurt[id] or -1)
    local hit=if h>=0 then (1-unit(h/0.17))^2 else 0
    local twist,step,bob,rx,ry,rz,lx,ly,lz=0,0,0,0,0,0,0,0,0
    if wind then
        local k=unit((t-wind.start)/(wind.finish-wind.start))
        local stretch=smooth(k*1.6)
        local lift=sin(k*pi)
        local i=wind.i
        -- Anticipate the follow-through. Winding opposite the strike also
        -- makes a ranged attack legible from the overhead camera.
        if class=="Corsair" then
            local wide=i==4 or i==3
            twist=(if i==2 then -38 elseif i==3 then -18 else 8)*stretch
            rx,lx=(if wide then 35 else 14)*stretch,(if i==2 then -26 else 28)*stretch
            ry,ly=-58*stretch,(if i==2 then -15 else 58)*stretch
            rz,lz=26*stretch,-26*stretch
            bob=(if i==1 then -0.49 else -0.22)*stretch
        elseif class=="Bow" then
            twist=-32*stretch
            rx,ry,rz=(if i==4 then 41 else 8)*stretch,19*stretch,5*stretch
            lx,ly,lz=55*stretch,-50*stretch,-34*stretch
            bob=-.23*stretch
        elseif class=="Gunslinger" then
            local throw=i==4
            twist=(if throw then -40 else 16)*stretch
            rx,ry,rz=(if throw then 100 else 24*lift+4*stretch),10*stretch,(if throw then 32 else i*4)*stretch
            if throw then rx*=stretch end
            lx,ly,lz=(if throw then 51 else 22)*stretch,-29*stretch,-12*stretch
            bob=(if i==3 then -0.4 else -0.13)*stretch
        else
            local high=if i==3 then 84 elseif i==4 then 52 else 28
            rx,ry,rz=high*stretch,-16*stretch,(12+i*5)*stretch
            lx,ly,lz=(45+7*i)*stretch,20*stretch,-35*stretch
            twist,bob=(if class=="Stormcaller" then -27 else 16)*stretch,0.53*lift
        end
        step=-0.5*stretch
    elseif a then
        local u=math.max(0,t-a.t)
        local skill=if a.kind=="skill" then a.n else 0
        local dual=a.dual
        if a.class=="Tidekeeper" or a.class=="Stormcaller" then
            local strike=sin(pi*unit(u/0.37))
            local rest=1-smooth(u/0.41)
            twist,step,bob=29*strike,0.67*strike,0.16*strike
            rx,ry,rz=-29*strike+40*rest,35*strike,18*rest
            lx,ly,lz=46*rest,-24*strike,-12*strike
        elseif dual and (skill==1 or skill==4) then
            local wave=math.sin(pi*unit(u/0.44))
            rx,lx,rz,lz=30*wave,30*wave,54*wave,-54*wave
            ry,ly=-38*wave,38*wave
            bob=wave*(if skill==1 then -0.42 else 0.57)
        elseif dual then
            local double=skill==2
            local function slash(age)
                if age<0 then return 0,0,0 end
                local sweep=smooth((age-0.03)/0.125)
                local rest=1-smooth((age-0.16)/(if double then 0.16 else 0.22))
                local move=sin(pi*unit(age/0.285))
                return (-55+124*sweep)*rest,move,rest
            end
            local first,w,r=slash(u)
            local second,w2,r2=slash(u-0.16)
            local right=a.side==1 or skill==3
            if right then
                ry,rx,rz=first,16*r+7*w,19*r
            else ly,lx,lz=-first,16*r+7*w,-19*r end
            if double then ly,lx,lz=-second,16*r2+7*w2,-19*r2 end
            if skill==3 then ly,lx,lz=-first,16*r+7*w,-19*r end
            twist=(ry+ly)*0.33
            step=(if double then 1.18 else 0.92)*w+ (if double then 0.55*w2 else 0)
            bob=w*0.18
        elseif a.class=="Bow" then
            local aim=1-smooth(u/.4)
            twist=-28*aim
            rx,ry,rz=14*aim,17*aim,0
            lx,ly,lz=52*aim,(-48+65*sin(pi*unit(u/.26)))*aim,-35*aim
        else
            local kick=sin(pi*unit((u-0.035)/0.23))
            local aim=1-smooth((u-0.18)/0.24)
            local power=if skill==3 then 1.55 else 1
            rx,ry,rz=5*aim+25*kick*power,9*aim,6*aim
            lx,ly,lz=23*aim,-30*aim,-8*aim
            step,twist,bob=-0.56*kick*power,12*kick*power,0.13*kick
        end
    end
    return twist,step-0.32*hit,bob,rx,ry,rz,lx,ly,lz,hit
end

-- Each segment is a tapered trail sample or one spark. Renderers reuse meshes.
function Motion:draw(t,actors,zones,line)
    local function ring(x,y,z,r,color,alpha,rotation,count,span,width)
        local px,pz=x+r*cos(rotation),z+r*sin(rotation)
        for i=1,count do
            local a=rotation+span*i/count
            local xx,zz=x+r*cos(a),z+r*sin(a)
            line(px,y,pz,xx,y,zz,width,color,alpha)
            px,pz=xx,zz
        end
    end
    local function burst(x,y,z,k,size,color,n)
        if k<0 or k>=1 then return end
        for i=1,n do
            local a=i*2*pi/n+0.4
            local r=size*(0.74+0.26*sin(i*7))*(1-(1-k)^3)
            local dx,dz=cos(a)*r,sin(a)*r
            local dy=r*(0.15+0.56*cos(i*19))
            local back=0.22+0.78*k
            line(x+dx*back,y+dy*back,z+dz*back,x+dx,y+dy,z+dz,
                0.06+0.27*(1-k),if i%3==0 then white else color,1-k*k)
        end
    end
    local function slash(v,age,side)
        local k=age/0.29
        if k<0 or k>=1 then return end
        local q=unit(k*1.84)
        local prevX,prevY,prevZ
        for i=0,11 do
            local f=math.max(0,q-(1-i/11)*0.82*(1-k*k))
            local a=side*(1.28-2.6*f)
            local radius=5.4+sin(pi*f)*0.9
            local x=v.x+(v.dx*cos(a)-v.dz*sin(a))*radius
            local z=v.z+(v.dz*cos(a)+v.dx*sin(a))*radius
            local y=2.5+side*(1-2*f)*1.4
            if i>0 and abs(x-prevX)+abs(z-prevZ)>0.01 then
                local w=(0.08+0.68*sin(i*pi/12))*(1-k^2)
                line(prevX,prevY,prevZ,x,y,z,w,v.color,0.9*(1-k*k))
                line(prevX,prevY+0.14,prevZ,x,y+0.14,z,w*0.36,white,1-k*k)
            end
            prevX,prevY,prevZ=x,y,z
        end
    end
    for i=#self.traces,1,-1 do
        local v=self.traces[i]
        local age=t-v.t
        local x,z,u,b=v.x,v.z,v.u,v.v
        local hue=v.color
        local skill=if v.kind=="skill" then v.n else 0
        if age>0.65 then table.remove(self.traces,i)
        elseif age<0 then continue
        elseif v.kind=="hit" then
            burst(u,3,b,age/0.28,if v.n>=20 then 6.6 else 4.1,if v.n>=20 then gold else white,9)
        elseif v.kind=="reveal" then
            local k=unit(age/0.5)
            if k<1 then
                ring(u,1.2+k*5,b,3.4+0.8*k,white,1-k,t*4,18,pi*2,0.32)
                burst(u,3,b,k,7,gold,13)
            end
        elseif v.kind=="kill" then
            burst(u,2,b,age/0.5,9,fire,14)
        elseif v.class=="Bow" then
            local k=unit(age/.18)
            local xx,zz=x+(u-x)*k,z+(b-z)*k
            local h=3+math.sin(k*pi)*(if skill==4 then 11 else 1.7)
            if k<1 then
                line(xx-3*v.dx,h,zz-3*v.dz,xx,h,zz,.2,hue,1)
                line(xx,h,zz,xx+.65*v.dx,h,zz+.65*v.dz,.38,white,1)
            else burst(u,2,b,(age-.18)/.33,3,hue,7) end
        elseif v.class=="Stormcaller" or v.class=="Tidekeeper" then
            local k=unit(age/0.49)
            local heal=v.class=="Tidekeeper" and (skill==1 or skill==2)
            if skill==4 or heal then
                local r=if heal then 3.6 elseif v.class=="Stormcaller" then 12 else 6
                for j=0,2 do
                    ring(u,1+j*1.3+3*k,b,1+r*k,hue,1-k,t*6+j*2,16,pi*1.75,0.34)
                end
                if heal then
                    line(u-1,5+3*k,b,u+1,5+3*k,b,0.52,hue,1-k)
                    line(u,4+3*k,b,u,6+3*k,b,0.52,hue,1-k)
                    if v.other~=v.actor then line(x,3,z,u,3,b,0.24,foam,1-k) end
                end
                burst(u,2,b,k,6,hue,12)
            elseif v.class=="Stormcaller" and skill>=2 then
                local ox,oy,oz=u,2,b
                for j=1,7 do
                    local xx,yy,zz=u+sin(j*32+t*20)*1.25,2+j*2.2,b+cos(j*8+t*15)
                    line(ox,oy,oz,xx,yy,zz,0.71,hue,1-k)
                    line(ox,oy,oz,xx,yy,zz,0.22,white,1-k)
                    ox,oy,oz=xx,yy,zz
                end
                ring(u,1,b,2+3*k,hue,1-k,t,18,pi*2,0.3)
            else
                local f=unit(k*3)
                local tail=unit(k*3-0.65)
                if f>tail then
                    line(x+(u-x)*tail,3,z+(b-z)*tail,x+(u-x)*f,3,b+(b-z)*(f-1),if skill==0 then 0.34 else 0.8,hue,1-k)
                end
                burst(u,3,b,(k-0.25)*2,4,hue,8)
            end
        elseif v.dual then
            if skill==1 or skill==4 then
                local k=unit(age/0.43)
                if k<1 then
                    ring(x,0.95+k,z,1+6*k,hue,1-k,t,24,pi*2,0.36*(1-k)+0.08)
                    burst(x,2,z,k,6,hue,13)
                end
            elseif skill==3 then
                local k=unit(age/0.19)
                if k<1 then
                    local cx,cz=x+(u-x)*k,z+(b-z)*k
                    for j=0,1 do
                        local px,py,pz
                        for s=-6,6 do
                            local offset=s*0.73
                            local curve=1.1-s*s*0.088-j*1.2
                            local xx=cx-v.dz*offset+v.dx*curve
                            local zz=cz+v.dx*offset+v.dz*curve
                            local yy=3+offset*0.24
                            if px then line(px,py,pz,xx,yy,zz,(1.05-abs(s-0.5)/7)*(if j==0 then 0.9 else 0.38),if j==0 then ice else white,1-0.45*k) end
                            px,py,pz=xx,yy,zz
                        end
                    end
                end
            else
                slash(v,age,v.side)
                if skill==2 then slash(v,age-0.16,-1) end
            end
        else
            local k=unit((age-0.025)/(if skill==4 then 0.22 else 0.12))
            local mx,mz=x+v.dx*2.8-v.dz*0.95,z+v.dz*2.8+v.dx*0.95
            burst(mx,3.3,mz,age/0.16,if skill==3 then 4 else 2.5,hue,7)
            if k<1 then
                local h=if skill==4 then 4.8 else 0
                local tail=math.max(0,k-0.48)
                local x1,y1,z1=mx+(u-mx)*tail,3.1+h*sin(pi*tail),mz+(b-mz)*tail
                local x2,y2,z2=mx+(u-mx)*k,3.1+h*sin(pi*k),mz+(b-mz)*k
                local w=if skill==3 then 0.86 elseif skill==0 then 0.26 else 0.53
                if k>0 then
                    line(x1,y1,z1,x2,y2,z2,w,hue,0.96)
                    line(x1,y1+0.12,z1,x2,y2+0.12,z2,w*0.4,white,1)
                end
            end
            if skill==3 and age<0.38 then
                local r=2.8+1.3*age
                for j=0,3 do
                    local a=j*pi/2+age
                    ring(u,1,b,r,hue,1-age*2,a,4,1.07,0.25)
                    line(u+cos(a)*r,1,b+sin(a)*r,u+cos(a)*1.2,1,b+sin(a)*1.2,0.22,white,0.98)
                end
            end
        end
    end
    for _,p in actors do
        if p.hp<=0 then continue end
        local x,z=p.x,p.z
        if p.wind then
            local w=p.wind
            local k=unit((t-w.start)/(w.finish-w.start))
            local hue=tint[if p.mods and p.mods.weapon=="Longbow" then "Bow" else p.class][w.i]
            ring(x,0.87,z,3.45,"172B43",0.83,0,24,2*pi,0.32)
            if k>0 then ring(x,0.96,z,3.45,hue,1,-pi/2,24,k*2*pi,0.27) end
            for i=1,4 do
                local a=i*pi/2+k*3.4
                local r=4-2.9*k
                local y=1+3.7*k
                line(x+r*cos(a),y,z+r*sin(a),x+(r+0.7)*cos(a-0.32),y-0.59,z+(r+0.7)*sin(a-0.32),0.29,hue,0.96)
            end
        end
        if p.ward and p.ward>t and p.shield>0 then
            for j=1,4 do ring(x,2.6,z,3.25,ice,0.83,j*pi/2+t*2,5,1.2,0.6) end
        end
        if p.rage>t or p.hide>t then
            local c=if p.hide>t then foam else gold
            for i=0,2 do
                ring(x,1.2+0.35*sin(6*t+i),z,3.2+0.27*sin(7*t),c,0.87,t*6+i*2*pi/3,6,1.5,0.23)
                local a=t*4+i*2*pi/3
                local h=(t*2+i/3)%1
                local sx,sz=x+cos(a)*2.8,z+sin(a)*2.8
                line(sx,1+3*h,sz,sx,2.4+3*h,sz,0.22,c,1-h)
            end
        end
        if p.slow>t then
            ring(x,1.1,z,2.4,ice,0.98,t*3,12,pi*2,0.26)
            for i=1,6 do
                local a=i*pi/3+t
                local sx,sz=x+cos(a)*2.4,z+sin(a)*2.4
                line(sx,1,sz,sx,2,sz,0.29,ice,0.9)
            end
        end
        if p.mute>t then
            for _,s in {-1,1} do
                line(x-1.1,6.2,z-s,x+1.1,6.2,z+s,0.38,violet,1)
            end
            ring(x,6.2,z,1.85,violet,0.9,t*4,12,pi*2,0.17)
        elseif p.stun>t then
            for j=1,3 do ring(x,6.3,z,2.2,gold,1,j*2*pi/3+t*9,4,0.76,0.42) end
        end
    end
    for _,zone in zones do
        local x,z=zone.x,zone.z
        if zone.bow then
            ring(x,.9,z,7,foam,.8,t,28,pi*2,.23)
            for i=1,18 do
                local k=(i*.718+t*2.6)%1
                local xx,zz=x+cos(i*2.4)*(i%6+1),z+sin(i*2.4)*(i%6+1)
                local y=1+(1-k)*12
                line(xx,y+2.3,zz+.65,xx,y,zz,.16,foam,.94)
                line(xx,y,zz,xx,y-.48,zz-.12,.32,gold,.91)
            end
            continue
        end
        ring(x,0.89,z,5.92,fire,0.85,t,28,pi*2,0.22)
        for i=1,16 do
            local k=(t*1.8+i*0.382)%1
            local a=i*2.4
            local xx,zz=x+cos(a)*(i%4+2),z+sin(a)*(i%4+2)
            line(xx,0.8+k,zz,xx+0.48*sin(i+8*t),1.8+3.5*k,zz+0.25,0.89*(1-k)+0.06,if i%2==0 then fire else gold,1-k*k)
        end
    end
end
function Motion.world(t,loot,portal,line)
    for _,box in loot do
        local x,z=box.x,box.z
        local hue=if box.hue then box.hue elseif box.item==6 then violet elseif box.item==3 then gold else ice
        line(x-1.55,1.43,z,x+1.55,1.43,z,1.98,"61362E",1)
        line(x-1.64,2.17,z,x+1.64,2.17,z,1.56,"AA582D",1)
        for _,sign in {-1,1} do
            local u=x+1.23*sign
            line(u,0.66,z+1.02,u,2.77,z+1.02,.31,gold,1)
            line(u,2.79,z+1.02,u,2.79,z-.91,.32,gold,1)
        end
        line(x-1.83,1.97,z+1.06,x+1.83,1.97,z+1.06,.17,gold,1)
        line(x,1.66,z+1.15,x,2.25,z+1.15,.55,hue,1)
        local y=4.25+0.26*sin(t*3+x)
        for _,s in {-1,1} do
            line(x,y+.9,z,x+s*.7,y,z,.28,hue,1)
            line(x+s*.7,y,z,x,y-.9,z,.28,hue,1)
        end
    end
    if not portal then return end
    local x,z=portal.x,portal.z
    for i=1,36 do
        local a=i*pi/18
        local b=a+pi/18
        line(x+3.5*cos(a),.83,z+3.5*sin(a),x+3.5*cos(b),.83,z+3.5*sin(b),.25,foam,1)
        local function point(k) return x+3*cos(k),4.58+3.8*sin(k),z-1.6*sin(k) end
        local u,v,w=point(a)
        local r,s,h=point(b)
        line(u,v,w,r,s,h,.53,if (i+math.floor(t*13))%8<2 then white else foam,1)
        line(u,v,w,x,4.58,z,.36,"1EBCBF",.28)
        if i%4==0 then
            local k=(t+i*.13)%1
            line(u,1+k*6,w,u,2+k*6,w,.18,white,1-k)
        end
    end
end
-- Preview markers show cast distance and the footprint, never enemy positions.
function Motion.guide(g,line)
    local function ringAt(x,z,r,color,n,dash,width)
        for j=1,n do
            local a,b=2*pi*(j-1)/n,2*pi*(j-dash)/n
            local x1,z1=x+r*cos(a),z+r*sin(a)
            local x2,z2=x+r*cos(b),z+r*sin(b)
            line(x1,0.82,z1,x2,0.82,z2,width+0.11,"15303F",0.68)
            line(x1,0.93,z1,x2,0.93,z2,width,color,0.96)
        end
    end
    ringAt(g.px,g.pz,g.range,foam,56,0.29,0.15)
    if not g.x then return end
    local hue=if g.valid then gold else fire
    ringAt(g.x,g.z,g.radius,hue,28,0,0.26)
    for j=0,3 do
        local x,z=cos(j*pi/2),sin(j*pi/2)
        line(g.x+x*0.42,1,g.z+z*0.42,g.x+x*1.8,1,g.z+z*1.8,0.23,hue,1)
    end
end
return Motion
