-- Generates an editable static place model. No marketplace assets or plugins.
local R=require("@lune/roblox")
local fs=require("@lune/fs")
local A=require("./Arena")
local V,C,E=R.Vector3.new,R.CFrame,R.Enum
local rad=math.rad
local function group(parent,name)
    local ob=R.Instance.new("Model")
    ob.Name=name
    ob.Parent=parent
    return ob
end
local root=group(nil,"Harbor")
local town=group(root,"Cover")
local port=group(root,"Quay")
local sea=group(root,"Bay")
local function block(parent,name,x,y,z,w,h,d,hex,mat,rz,ry,rx)
    local p=R.Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.Size=V(w,h,d)
    p.CFrame=C.new(x,y,z)*C.Angles(0,rad(ry or 0),0)*C.Angles(rad(rx or 0),0,rad(rz or 0))
    p.Color=R.Color3.fromHex(hex)
    p.Material=E.Material[mat or "SmoothPlastic"]
    p.TopSurface=E.SurfaceType.Smooth
    p.BottomSurface=E.SurfaceType.Smooth
    p.Parent=parent
    return p
end
local function post(parent,x,y,z,h,d,color)
    local p=block(parent,"Post",x,y,z,h,d,d,color,"Wood",90)
    p.Shape=E.PartType.Cylinder
    return p
end
local function disc(parent,x,y,z,d,color)
    local p=post(parent,x,y,z,0.06,d,color)
    p.Material=E.Material.SmoothPlastic
    return p
end
local function ball(parent,x,y,z,w,h,d,color)
    local p=block(parent,"Orb",x,y,z,w,h,d,color)
    p.Shape=E.PartType.Ball
    return p
end
local dark="3d3440"
local timber="805139"
local sand="d6baa0"
local light="ffedc2"
local teal="1d767e"
local brass="efae4d"
local blue="265270"
local red="c74a3c"
local function floor(x,y,z,w,h,d,c,mat)
    return block(port,"Paving",x,y,z,w,h,d,c,mat)
end
math.randomseed(43)
block(sea,"Deep water",0,-3.2,0,520,2,480,"137e98")
block(sea,"Shallows",0,-2.11,0,182,0.15,146,"26abb6")
for i=1,320 do
    local x,z=math.random(-100,100),math.random(-85,85)
    if math.abs(x)>64 or math.abs(z)>46 then
        local p=block(sea,"Ripple",x,-1.97,z,math.random(7,55)/10,0.05,0.22,if i%4==0 then "8ddccb" else "54c5c5")
        p.CastShadow=false
    end
end
floor(0,-2,0,128,3.8,92,"77675e","Slate").CanCollide=true
floor(0,-0.1,0,128,0.18,92,"c0ac95","Cobblestone")
for i=-8,7 do
    for j=-6,5 do
        local x,z=i*8+4,j*8+4
        if math.abs(x)<22 and math.abs(z)<16 then continue end
        if math.abs(z)>44 then continue end
        floor(x,-0.025,z,7.91,0.05,7.91,({"c2b49f","c7b7a3","c4b6a3","c8b9a7"})[math.random(1,4)],"Sandstone")
    end
end
for _,sign in {-1,1} do
    floor(0,0.015,sign*7,126,0.03,0.45,light)
    floor(sign*7,0.015,0,0.45,0.03,90,light)
    for j=-7,7 do
        floor(j*8,0.05,sign*45.4,7.96,0.3,1.2,sand,"Slate")
        if j%2==0 then post(port,j*8,0.28,sign*46,2.7,1.3,timber) end
    end
    for j=-5,5 do
        floor(sign*63.4,0.04,j*8,1.2,0.3,7.96,sand,"Slate")
        if j%2==0 then post(port,sign*64,0.3,j*8,2.8,1.35,timber) end
    end
    for _,side in {-1,1} do
        local dock=group(sea,"Pier")
        local x=side*26
        for i=0,13 do
            block(dock,"Plank",x,-0.72,sign*(47+i*1.4),10,0.52,1.34,if i%2==0 then "b57c4c" else "a67046","Wood")
            if i%4==0 then
                for _,k in {-1,1} do
                    post(dock,x+k*4.8,-0.97,sign*(47+i*1.4),4,0.76,timber)
                end
            end
        end
    end
end
-- Brass compass inlay at the crossing
for i,d in {22,21.3,18.9,18.2,15.8} do disc(port,0,0.05+i*0.05,0,d,({dark,brass,light,teal,"347e82"})[i]) end
for i=0,15 do
    local a=i*math.pi/8
    local l=if i%4==0 then 5.2 elseif i%2==0 then 3.6 else 1.45
    block(port,"Compass",math.sin(a)*(8-l/2),0.34,math.cos(a)*(8-l/2),if i%2==0 then 0.92 else 0.4,0.06,l,if i==8 then red else light,nil,0,math.deg(a))
end
disc(port,0,0.38,0,6.4,brass)
disc(port,0,0.42,0,5.4,blue)
block(port,"Compass jewel",0,0.5,0,2.3,0.12,2.3,light,nil,0,45)
for i,s in A.spawns do
    disc(port,s[1],0.06,s[2],6.5,blue)
    disc(port,s[1],0.12,s[2],5.8,brass)
    disc(port,s[1],0.18,s[2],5.2,teal)
    block(port,"Anchor",s[1],0.24,s[2],0.32,0.04,3.2,light)
    block(port,"Anchor",s[1],0.24,s[2]-0.7,1.8,0.04,0.32,light)
    for _,k in {-1,1} do
        block(port,"Anchor",s[1]+k*0.75,0.24,s[2]+1,2,0.04,0.32,light,nil,0,k*32)
    end
end
local function crate(g,x,y,z,w)
    block(g,"Crate",x,y+w/2,z,w,w,w,"ad693b","Wood")
    for _,k in {-1,1} do
        for _,j in {-1,1} do
            block(g,"Trim",x+k*(w/2-0.16),y+w/2,z+j*(w/2-0.16),0.34,w+0.05,0.34,dark,"Wood")
        end
        block(g,"Cross",x,y+w+0.05,z,w*1.29,0.1,0.32,"ecc380","Wood",0,45*k)
        block(g,"Frame",x,y+w/2,z+k*w/2,w*1.25,0.28,0.14,"edb671","Wood",45)
        block(g,"Frame",x,y+w/2+k*(w/2-0.22),z,w+0.06,0.37,w+0.05,"d79557","Wood")
    end
end
for i,b in A.cover do
    local g=group(town,"Cover"..i)
    local x,z,w,d=b[1],b[2],b[3],b[4]
    if b[5]=="cargo" then
        block(g,"Base",x,0.2,z,w,0.4,d,dark,"Wood")
        for _,sgn in {-1,1} do
            crate(g,x+sgn*w/4,0.4,z-d/2+w/4,w/2-0.12)
        end
        if d>=6 then
            crate(g,x-1.5,0.4,z+1.5,2.9)
            post(g,x+1.5,2,z+1.45,3.3,2.8,timber)
            for j=0,1 do post(g,x+1.5,1+j*2,z+1.45,0.4,2.86,dark) end
            crate(g,x-1.35,3.34,z-0.9,2.4)
        end
        continue
    end
    local color=({red,red,blue,blue})[i]
    local roof=if color==red then "a53732" else "204365"
    local face=if z<0 then 1 else -1
    block(g,"Masonry",x,4,z,w,8,d,if i%2==0 then "f3cb88" else "ffdfae","Plaster")
    block(g,"Skirt",x,0.58,z,w+0.3,1.16,d+0.2,"746058","Brick")
    for _,k in {-1,1} do
        for _,l in {-1,1} do
            block(g,"Beam",x+k*8.72,4,z+l*6.3,0.69,8,0.64,timber,"Wood")
            local wx=x+k*5.8
            local wz=z+l*6.57
            block(g,"Shutter",wx,4,wz,3.4,3.5,0.25,teal,"Wood")
            block(g,"Glass",wx,4,wz+l*0.16,2.3,2.9,0.13,"ffbc5e","Neon")
            block(g,"Wood",wx,4,wz+l*0.3,0.2,3,0.12,dark)
            block(g,"Wood",wx,4,wz+l*0.3,2.5,0.2,0.12,dark)
            block(g,"Sill",wx,2.2,wz+l*0.23,3.7,0.4,0.74,timber)
        end
        local offset=z+k*3.25
        block(g,"Roof",x,9.25,offset,w+1.55,0.55,7.65,roof,"Slate",0,0,22*k)
        for j=-8,8 do
            block(g,"Tile",x+j*1.12,9.55,offset,1.045,0.25,7.64,color,"Slate",0,0,22*k)
        end
    end
    block(g,"Ridge",x,11,z,w+1.9,0.52,0.9,roof)
    block(g,"Door",x,2.8,z+face*6.61,4.75,5.6,0.35,dark,"Wood")
    block(g,"Door",x,2.55,z+face*6.85,3.95,5.1,0.24,timber,"Wood")
    ball(g,x+1.4,2.45,z+face*7.1,0.5,0.5,0.5,brass)
    for j=-3,3 do
        block(g,"Canvas",x+j,6,z+face*7.62,1,0.2,2.7,if j%2==0 then light else color,nil,0,0,face*17)
    end
    block(g,"Chimney",x-6.2,10,z-2.65,1.9,5.7,1.9,"ad7857","Brick")
    block(g,"Chimney top",x-6.2,12.95,z-2.65,2.3,0.63,2.3,sand)
end
for _,side in {-1,1} do
    local s=group(sea,"Sloop")
    local x=side*77
    block(s,"Hull",x,-1,0,13,3.5,38,timber,"Wood")
    block(s,"Deck",x,0.95,0,11,0.58,37,"dfaa64","WoodPlanks")
    for _,k in {-1,1} do
        block(s,"Gunwale",x+k*5.9,1.24,0,0.7,1.34,37,dark)
        block(s,"Bow",x,0,k*19,10,2,7,timber,nil,0,45)
        for j=-1,1 do block(s,"Cannon",x+k*6,1.82,j*6,5,1.44,1.44,dark,"Metal").Shape=E.PartType.Cylinder end
    end
    post(s,x,9.5,0,23,0.9,timber)
    block(s,"Yard",x,16,0,17,0.5,0.5,dark)
    for k=-4,4 do block(s,"Sail",x+k*1.7,11,0.6-math.abs(k)*0.2,1.71,9.6,0.29,if k%2==0 then light else red) end
    block(s,"Pennant",x+2.5,19.5,0,5,2.3,0.22,blue)
    for _,k in {-1,1} do
        local a,b=side*60,k*46
        post(sea,a,5,b,10,0.82,timber)
        block(sea,"Banner",a+2*side,8,b,4,3.5,0.24,if side==1 then red else teal)
        ball(sea,a,10.4,b,1,1,1,brass)
    end
end
-- Palms, tied ropes, pennants and dock lanterns sit beyond the play bounds.
for _,s in {-1,1} do
    for _,x in {-54,-40,-11,11,40,54} do
        local g=group(sea,"Palm")
        local z=s*(if math.abs(x)==11 then 50 else 48)
        local y=if math.abs(x)==54 then 12 else 9.4
        local lean=if x>0 then 1 else -1
        block(g,"Breakwater",x,-1,z,6,2.8,5.9,"998878","Slate",0,15)
        for j=0,6 do
            local f=j/7
            post(g,x+lean*f,(j+0.5)*y/7,z,y/7+.12,1.5-f*0.6,if j%2==1 then timber else "9c6941")
        end
        for j=0,6 do
            local angle=j*360/7+x
            local c,sn=math.cos(rad(angle)),math.sin(rad(angle))
            local tint=({"368459","3a9e57","76be5b","55ae47"})[j%4+1]
            block(g,"Frond",x+lean+c*1.52,y+0.36,z-sn*1.52,3.8,0.56,1.84,tint,"SmoothPlastic",20,angle)
            block(g,"Frond",x+lean+c*4.1,y+0.2,z-sn*4.1,3.1,0.43,1.46,tint,"SmoothPlastic",-32,angle)
        end
        for j=-1,1 do ball(g,x+lean+j*0.69,y-0.72,z-0.6,1,1.14,1,"70422e") end
    end
    for j=-2,2 do
        local x=j*16
        post(port,x,1.87,s*46,4.5,0.58,timber)
        block(port,"Lamp",x,4.42,s*46,1.1,1.47,1.1,"ffbf4b","Neon")
        block(port,"Lamp cap",x,5.18,s*46,1.5,0.34,1.5,blue)
        for _,y in {0.62,1.11} do post(port,x,y,s*46,0.18,1.45,light) end
        if j<2 then
            for k=1,2 do
                block(port,"Line",x+4+(k-1)*8,3.06,s*46,8.23,0.11,0.13,dark,nil,if k==1 then -10 else 10)
            end
            for k=1,7 do
                block(port,"Bunting",x+k*2,1.82+math.abs(k-4)*0.36,s*46,1.32,1.32,0.12,({red,teal,brass,light})[k%4+1],nil,45)
            end
        end
    end
end
if not fs.isDir("build") then fs.writeDir("build") end
fs.writeFile("build/Harbor.rbxmx",R.serializeModel({root},true))
print("Harbor",#root:GetDescendants(),"objects")
