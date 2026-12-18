-- Stable shared data. World coordinates are X/Z, water is outside the quay.
local A = {
    width=64, depth=46, radius=1.45, seconds=300, tick=1/30, readyTime=5, resultsTime=10,
    spawns={{-52,0},{52,0},{0,-39},{0,39},{-52,-37},{52,37},{-52,37},{52,-37}},
    -- center X, center Z, size X and size Z. These rectangles generate the map
    -- and are also used for collision, visibility and the bot's navigation grid.
    cover={
        {-34,-23,18,13,"house"},{34,23,18,13,"house"},
        {34,-23,18,13,"house"},{-34,23,18,13,"house"},
        {-13,-7,6,6,"cargo"},{13,7,6,6,"cargo"},
        {-14,19,7,4,"cargo"},{14,-19,7,4,"cargo"},
        {-49,12,6,4,"cargo"},{49,-12,6,4,"cargo"},
    },
    classes={"Corsair","Gunslinger"},
    items={
        {name="Iron Charm",bonus="+25 de vida",hp=25,speed=0},
        {name="Wind Charm",bonus="+2 de velocidad",hp=0,speed=2},
    },
    Corsair={
        weapon="Twin Sabers",hp=165,speed=18.5,range=6.2,delay=0.48,hit=14,
        skills={
            {name="Mist Veil",label="Sigilo",time=13,detail="Invisible 2,4 s. Clic en el rival rompe el sigilo."},
            {name="Cross Rush",label="Aturdir",time=8,range=7,damage=10,detail="Dos tajos que aturden durante 0,85 s."},
            {name="Gale Cut",label="Corte",time=5,range=24,damage=28,detail="Corte a distancia. Con Flurry causa más daño."},
            {name="Flurry",label="Furia",time=12,detail="Ataques más rápidos y más velocidad por 4 s."},
        }
    },
    Gunslinger={
        weapon="Flintlock",hp=135,speed=16,range=30,delay=0.82,hit=14,
        skills={
            {name="Chain Shot",label="Frenar",time=8,range=31,damage=10,detail="Reduce el movimiento un 48 % por 2 s."},
            {name="Powder Seal",label="Silencio",time=11,range=26,damage=9,detail="Silencia y debilita los básicos durante 1,6 s."},
            {name="Deadeye",label="Precisión",time=6,range=36,damage=29,detail="Disparo potente de largo alcance."},
            {name="Fire Flask",label="Fuego",ground=true,time=12,range=26,radius=6,duration=3,
                damage=8,burn=6,interval=0.5,detail="Al piso. Revela en radio 6 durante 3 s. Alcance 26."},
        }
    }
}
function A.dist(x,z)
    return math.sqrt(x*x + z*z)
end
function A.clear(x,z,r)
    if math.abs(x)>A.width-r or math.abs(z)>A.depth-r then return false end
    for _,b in A.cover do
        if math.abs(x-b[1])<b[3]/2+r and math.abs(z-b[2])<b[4]/2+r then return false end
    end
    return true
end
-- Measure the landing point, not the outer rim. A throw never orders a walk.
function A.flaskSpot(px,pz,x,z)
    local spell=A.Gunslinger.skills[4]
    if type(x)~="number" or type(z)~="number" or x~=x or z~=z then return false,"Posición inválida" end
    if A.dist(px-x,pz-z)>spell.range then return false,"Fuera de alcance" end
    if not A.clear(x,z,0) then return false,"Elegí piso libre" end
    return true
end
-- Segment vs rectangle. Inflate by the actor's radius for movement planning only.
function A.sight(x,z,u,v,padding)
    local dx,dz=u-x,v-z
    local pad=padding or 0
    for _,b in A.cover do
        local a,h=b[3]/2+pad,b[4]/2+pad
        local rx,rz=x-b[1],z-b[2]
        local lo,hi=0,1
        if math.abs(dx)<0.0001 then
            if math.abs(rx)>=a then continue end
        else
            local s,t=(-a-rx)/dx,(a-rx)/dx
            lo,hi=math.max(lo,math.min(s,t)),math.min(hi,math.max(s,t))
        end
        if math.abs(dz)<0.0001 then
            if math.abs(rz)>=h then continue end
        else
            local s,t=(-h-rz)/dz,(h-rz)/dz
            lo,hi=math.max(lo,math.min(s,t)),math.min(hi,math.max(s,t))
        end
        if lo<hi then return false end
    end
    return true
end
-- Snap a floor click to the quay or the near face of a blocked footprint.
function A.destination(x,z,px,pz)
    local r=A.radius+0.04
    x=math.clamp(x,-A.width+r,A.width-r)
    z=math.clamp(z,-A.depth+r,A.depth-r)
    for _,b in A.cover do
        local w,h=b[3]/2+r,b[4]/2+r
        if math.abs(x-b[1])<w and math.abs(z-b[2])<h then
            local dx,dz=px-b[1],pz-b[2]
            if math.abs(dx)/w>math.abs(dz)/h then x=b[1]+math.sign(dx)*w
            else z=b[2]+math.sign(dz)*h end
        end
    end
    return x,z
end
-- Attack and cast information is shared between both renderers.
function A.status(me,enemy,t)
    if me.stun>t then return "Aturdido" end
    if me.mute>t then return "Silencio · básicos debilitados" end
    if me.pending then
        local skills=A[me.class].skills
        if me.buffer then return skills[me.pending].name.." → "..skills[me.buffer].name end
        return skills[me.pending].name.." en espera"
    end
    if me.hide>t then return "Sigilo · clic en el rival para atacar" end
    if not enemy then return if me.moving then "En movimiento · sin ataque" else "Clic en el rival para atacar" end
    if enemy.safe>t then return "Objetivo protegido" end
    if not A.sight(me.x,me.z,enemy.x,enemy.z) then
        return if me.follow then "Rodeando cobertura" else "Cobertura"
    end
    if A.dist(me.x-enemy.x,me.z-enemy.z)>A[me.class].range then
        return if me.follow then "En persecución" else "Básico fuera de alcance"
    end
    return "Básicos activos"
end
return A
