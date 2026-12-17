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
        weapon="Twin Sabers",hp=165,speed=18.5,range=6.2,delay=0.62,hit=14,
        skills={
            {name="Mist Veil",label="Sigilo",time=13,detail="Invisible 2,4 s. El primer golpe rompe el sigilo."},
            {name="Hilt Bash",label="Aturdir",time=8,range=7,damage=15,detail="Golpe cercano que aturde durante 0,85 s."},
            {name="Gale Cut",label="Corte",time=5,range=24,damage=28,detail="Lanza un corte de viento a distancia."},
            {name="Flurry",label="Furia",time=12,detail="Ataques más rápidos y más velocidad por 4 s."},
        }
    },
    Gunslinger={
        weapon="Flintlock",hp=135,speed=16,range=30,delay=1.03,hit=14,
        skills={
            {name="Chain Shot",label="Frenar",time=8,range=31,damage=10,detail="Reduce el movimiento un 48 % por 2 s."},
            {name="Powder Seal",label="Silencio",time=11,range=26,damage=9,detail="Interrumpe el uso de habilidades por 1,6 s."},
            {name="Deadeye",label="Precisión",time=6,range=36,damage=29,detail="Disparo potente de largo alcance."},
            {name="Fire Flask",label="Fuego",time=12,range=26,damage=8,detail="Deja fuego en el suelo por 3 s. Salí del círculo."},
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
return A
