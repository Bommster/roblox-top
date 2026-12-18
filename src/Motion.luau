-- Original procedural combat choreography. World-space trails, joint angles and
-- timing are identical in Studio and in the offline renderer. No asset IDs.
local Motion={}
Motion.__index=Motion
local sin,cos,pi,abs=math.sin,math.cos,math.pi,math.abs
local function unit(x) return math.clamp(x,0,1) end
local function smooth(x) x=unit(x);return x*x*(3-2*x) end
local ice,foam,fire,gold,violet,white="4AEFFF","99FFE1","FF643A","FFCA4A","C98BFF","FFFBDD"
local tint={{foam,"59EAFF",ice,gold},{ice,violet,gold,fire}}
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
    local hue=if e.kind=="skill" then tint[if dual then 1 else 2][e.n] else (if dual then foam else gold)
    local v={kind=e.kind,actor=e.actor,other=e.other,x=e.x,z=e.z,u=e.u,v=e.v,dx=dx,dz=dz,
        t=t,n=e.n,dual=dual,color=hue,side=1}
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
function Motion:pose(id,t)
    local a=self.actions[id]
    local h=t-(self.hurt[id] or -1)
    local hit=if h>=0 then (1-unit(h/0.17))^2 else 0
    local twist,step,bob,rx,ry,rz,lx,ly,lz=0,0,0,0,0,0,0,0,0
    if a then
        local u=math.max(0,t-a.t)
        local skill=if a.kind=="skill" then a.n else 0
        local dual=a.dual
        if dual and (skill==1 or skill==4) then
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
        ring(x,0.89,z,5.92,fire,0.85,t,28,pi*2,0.22)
        for i=1,16 do
            local k=(t*1.8+i*0.382)%1
            local a=i*2.4
            local xx,zz=x+cos(a)*(i%4+2),z+sin(a)*(i%4+2)
            line(xx,0.8+k,zz,xx+0.48*sin(i+8*t),1.8+3.5*k,zz+0.25,0.89*(1-k)+0.06,if i%2==0 then fire else gold,1-k*k)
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
