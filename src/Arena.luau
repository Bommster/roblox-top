-- Stable shared data. World coordinates are X/Z, water is outside the quay.
local A = {
    width=64, depth=46, radius=1.45, seconds=300, tick=1/30, readyTime=5, resultsTime=10,
    lives=5,skillPad=14,keys={"Q","W","E","R"},
    -- Pixel art shared by both clients. The tip is the mouse hotspot.
    cursor={
        palette={n="081924",w="FFF8D6",g="FFC865",t="63FFE1",a="168E94",d="064C5E"},
        rows={
            "nn",
            "nwnn",
            "nwwwnn",
            "nwtwwwnn",
            ".nwttwwwnn",
            ".nwatttwwgnn",
            ".nwattatttggnn",
            "..nwatdaattgggn",
            "..nwattndnnnnn",
            "..nwatdnwn",
            "...nwadnggn",
            "...nwdn.nggn",
            "...ngdn..nggn",
            "....gn....nggn",
            "....n......nn",
        },
    },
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
    classes={"Corsair","Gunslinger","Stormcaller","Tidekeeper"},
    -- Gold, blue and purple chests. Each contains one permanent unlock.
    chests={{-40,0,3},{40,0,3},{0,-31,4},{0,31,5},{0,0,6}},
    exitSeconds=60,channel=1.5,
    items={
        {name="Iron Charm",bonus="+25 de vida",hp=25,speed=0},
        {name="Wind Charm",bonus="+2 de velocidad",hp=0,speed=2},
        {name="Gull Feather",bonus="+12 vida · +1 vel.",hp=12,speed=1,tier="Común",hue="FFCB73"},
        {name="Tide Pearl",bonus="+34 de vida",hp=34,speed=0,tier="Raro",hue="65CDFF"},
        {name="Squall Ring",bonus="+2,5 velocidad",hp=0,speed=2.5,tier="Raro",hue="65CDFF"},
        {name="Dusk Compass",bonus="+22 vida · +1,5 vel.",hp=22,speed=1.5,tier="Épico",hue="DA98FF"},
    },
    Corsair={
        weapon="Twin Sabers",recovery=30,hp=165,speed=18.5,range=6.2,delay=0.64,hit=13,
        skills={
            {name="Mist Veil",wind=0.33,label="Sigilo",time=13,detail="Invisible 2,4 s. Clic en el rival rompe el sigilo."},
            {name="Cross Rush",wind=0.4,label="Aturdir",time=8,range=7,damage=10,stun=0.6,detail="Dos tajos que aturden durante 0,6 s."},
            {name="Gale Cut",wind=0.53,label="Corte",time=5,range=32,damage=28,bonus=6,detail="28 de daño a 32 de alcance. Con Flurry suma 6."},
            {name="Flurry",wind=0.3,label="Furia",time=12,duration=3.5,cadence=0.84,haste=1.15,detail="Acelera básicos y movimiento durante 3,5 s."},
        }
    },
    Gunslinger={
        weapon="Flintlock",recovery=18,hp=135,speed=16,range=30,delay=0.79,hit=14,
        skills={
            {name="Chain Shot",wind=0.37,label="Frenar",time=8,range=31,damage=10,detail="Reduce el movimiento un 48 % por 2 s."},
            {name="Powder Seal",wind=0.43,label="Silencio",time=11,range=30,damage=9,detail="Silencia y debilita los básicos durante 1,6 s."},
            {name="Deadeye",wind=0.77,label="Precisión",time=6.5,range=36,damage=29,detail="Disparo potente de largo alcance."},
            {name="Fire Flask",wind=0.47,label="Fuego",ground=true,time=12,range=26,radius=6,duration=3,
                damage=8,burn=6,interval=0.5,detail="Al piso. Revela en radio 6 durante 3 s. Alcance 26."},
        }
    },
    Stormcaller={
        weapon="Storm Trident",recovery=18,hp=132,speed=16,range=24.7,delay=0.75,hit=16,
        skills={
            {name="Frost Wake",wind=0.40,label="Escarcha",time=7,range=29,damage=13,detail="Frena al rival durante 2,4 s."},
            {name="Static Bind",wind=0.47,label="Descarga",time=10,range=28,damage=11,detail="Aturde al rival durante 0,75 s."},
            {name="Skyfall",wind=0.80,label="Rayo",time=4.1,range=32,damage=32,detail="Rayo de 32 de daño. Suma 8 si el rival está lento."},
            {name="Cyclone",impact=10,wind=0.47,label="Ciclón",time=12,detail="Empuja e inflige 10 de daño en un radio de 12."},
        }
    },
    Tidekeeper={
        weapon="Sun Staff",recovery=20,hp=156,speed=18.5,range=24,delay=0.82,hit=13,
        skills={
            {name="Mending Tide",wind=0.6,label="Sanar",time=10,aid=26,detail="Cura 32. Shift + Q y clic cura 34 a otro."},
            {name="Reef Ward",wind=0.37,label="Escudo",time=12,aid=26,detail="Absorbe 25 de daño por 4 s. Shift + W y clic para darlo."},
            {name="Sun Lance",wind=0.53,label="Lanza",time=6,range=27.5,damage=24,detail="24 de daño, 44 con ≤35 % de vida. Frena 1,6 s."},
            {name="Fair Wind",wind=0.33,label="Viento",time=11,duration=3.5,cadence=0.80,haste=1.40,detail="Quita el freno y acelera movimiento y básicos 3,5 s."},
        }
    }
}
-- 0.9+  Numeric definitions are stable across saves. Copies use separate UIDs.
A.slots={"Weapon","Helmet","Armor","Gloves","Boots","Accessory"}
A.labels={Weapon="Arma",Helmet="Casco",Armor="Pechera",Gloves="Guantes",Boots="Botas",Accessory="Accesorio"}
A.tiers={"Común","Poco común","Raro","Épico","Legendario","Mítico"}
A.colors={"D6E4EA","6BE1A6","70BAFF","CA9BFF","FFAA51","FF6874"}
A.kits={
    {"Twin Sabers","Corsair"},{"Twin Daggers","Corsair"},
    {"Flintlock","Gunslinger"},{"Longbow","Gunslinger"},
    {"Storm Trident","Stormcaller"},{"Storm Staff","Stormcaller"},
    {"Sun Staff","Tidekeeper"},{"Sacred Staff","Tidekeeper"},
    {"Harbor Helm",nil,"Helmet"},{"Deck Coat",nil,"Armor"},
    {"Rigger Gloves",nil,"Gloves"},{"Tide Boots",nil,"Boots"},
}
A.starters={1,2}
A.defaults={}
A.prices={45,100,225,480,960,1900}
for id,item in A.items do
    item.slot="Accessory";item.rank=if id==6 then 4 elseif id==4 or id==5 then 3 else 1
    item.tier=A.tiers[item.rank];item.hue=item.hue or A.colors[item.rank]
end
for k,kit in A.kits do
    for rank,tier in A.tiers do
        local slot=kit[3] or "Weapon"
        local n=rank-1
        local bonus=if slot=="Helmet" then "+"..(n*3).." vida"
            elseif slot=="Armor" then "+"..n.."% defensa"
            elseif slot=="Gloves" then "+"..n.."% velocidad de ataque"
            elseif slot=="Boots" then string.format("+%.1f velocidad",n*.2)
            else "+"..(n*3).."% daño"
        local id=#A.items+1
        A.items[id]={name=kit[1],class=kit[2],slot=slot,rank=rank,tier=tier,hue=A.colors[rank],bonus=bonus,kit=k}
        if rank==1 then
            table.insert(A.starters,id)
            if kit[2] and k%2==1 then A.defaults[kit[2]]=id
            elseif not kit[2] then A.defaults[slot]=id end
        end
    end
end
A.defaults.Accessory=1
A.capacity=80
function A.get(profile,uid)
    if type(uid)~="string" then return nil end
    if uid:sub(1,1)=="@" then
        local id=tonumber(uid:sub(2))
        if id and table.find(A.starters,id) then return id end
    else
        for i,v in profile.pack or {} do if v.uid==uid then return v.def,i end end
    end
    return nil
end
function A.equipped(profile,class,slot)
    local set=profile.sets and profile.sets[class]
    local uid=set and set[slot]
    local id=A.get(profile,uid)
    local def=id and A.items[id]
    if def and def.slot==slot and (not def.class or def.class==class) then return id,uid end
    id=if slot=="Weapon" then A.defaults[class] else A.defaults[slot]
    return id,"@"..id
end
function A.worn(profile,uid)
    for class,set in profile.sets or {} do
        for _,ref in set do if uid==ref then return class end end
    end
    return nil
end
function A.loadout(profile,class)
    local gear={}
    for _,slot in A.slots do gear[slot]=A.equipped(profile,class,slot) end
    return gear
end
function A.stats(class,gear)
    if not gear then return {} end
    local weapon=A.items[gear.Weapon]
    local function level(slot) return A.items[gear[slot]].rank-1 end
    return {weapon=weapon.name,rank=weapon.rank,hue=weapon.hue,
        power=math.min(.15,level("Weapon")*.03),life=level("Helmet")*3,armor=level("Armor")*.01,
        haste=level("Gloves")*.01,speed=level("Boots")*.2}
end
local function variant(class,name,desc)
    local v=table.clone(A[class])
    v.weapon=name;v.skills={}
    for i,s in A[class].skills do v.skills[i]=table.clone(s) end
    for _,d in A.items do if d.name==name then d.tip=desc end end
    return v
end
A.Bow=variant("Gunslinger","Longbow","Más alcance, veneno y lluvia de flechas. Sin silencio.")
A.Bow.hit,A.Bow.range,A.Bow.delay=16,32,.875
A.Bow.skills={
    {name="Twin Arrow",wind=.4,time=7,range=34,damage=10,label="Doble",detail="Dos flechas de 10 con 0,2 s de intervalo."},
    {name="Frost Arrow",wind=.37,time=9,range=32,damage=11,label="Hielo",detail="11 de daño. Frena un 48 % por 2 s."},
    {name="Venom Shot",wind=.54,time=8,range=34,damage=8,label="Veneno",detail="8 de impacto y 5 por segundo durante 4 s."},
    {name="Arrow Rain",ground=true,wind=.74,time=13,range=32,radius=7,duration=2.5,interval=.5,damage=7,burn=5,
        label="Lluvia",detail="Al piso. Revela y daña por 2,5 s. Radio 7."}
}
local knives=variant("Corsair","Twin Daggers","Más rápidas y cortas. Alcance 5,6 y 0,47 s entre golpes.")
knives.hit,knives.range,knives.delay=10,5.6,.47
local storm=variant("Stormcaller","Storm Staff","Skyfall más potente y +1 de alcance básico. Básicos más débiles.")
storm.range,storm.hit=25.7,14
storm.skills[3].damage=40;storm.skills[3].detail="40 de daño. Suma 8 contra un rival lento."
local sacred=variant("Tidekeeper","Sacred Staff","Cura y escudo reforzados a cambio de 1 de daño básico.")
sacred.hit=12
sacred.skills[1].detail="Cura 37. Shift + Q y clic cura 39 a otro."
sacred.skills[2].detail="Escudo de 30 durante 4 s. Shift + W para darlo."
A.variants={Longbow=A.Bow,["Twin Daggers"]=knives,["Storm Staff"]=storm,["Sacred Staff"]=sacred}
function A.spec(p)
    return (p.mods and A.variants[p.mods.weapon]) or A[p.class]
end
function A.price(id)
    return A.prices[A.items[id].rank]
end
function A.sell(id)
    return math.floor(A.price(id)*.4)
end
function A.drop(roll,kit)
    local rank=if roll<=40 then 1 elseif roll<=70 then 2 elseif roll<=88 then 3 elseif roll<=97 then 4 else 5
    return 6+(kit-1)*6+rank
end
function A.execute(target)
    return target and target.hp>0 and target.hp*100<=target.max*35
end
function A.basicDelay(player,t)
    local class=A.spec(player)
    return class.delay/(1+(player.mods and player.mods.haste or 0))*(if player.rage>t then class.skills[4].cadence or 1 else 1)
end
function A.livesLeft(p)
    return math.max(0,A.lives-(p.deaths or 0))
end
function A.validGear(class,item)
    return table.find(A.classes,class)~=nil and type(item)=="number" and item==item and A.items[item]~=nil and A.items[item].slot=="Accessory"
end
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
function A.flaskSpot(px,pz,x,z,skill)
    local spell=skill or A.Gunslinger.skills[4]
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
    if me.out then return "En el puerto" end
    if me.extract then return string.format("Extrayendo · %.1f s",math.max(0,me.extract-t)) end
    if me.wind then return A.spec(me).skills[me.wind.i].name.." · preparando" end
    if (me.interrupted or 0)>t then return "Casteo interrumpido" end
    if me.stun>t then return "Aturdido" end
    if me.mute>t then return "Silencio · básicos debilitados" end
    if me.pending then
        local skills=A.spec(me).skills
        if me.buffer then return skills[me.pending].name.." → "..skills[me.buffer].name end
        return skills[me.pending].name.." en espera"
    end
    if me.hide>t then return "Sigilo · clic en el rival para atacar" end
    if not enemy then return if me.moving then "En movimiento · sin ataque" else "Clic en el rival para atacar" end
    if enemy.safe>t then return "Objetivo protegido" end
    if not A.sight(me.x,me.z,enemy.x,enemy.z) then
        return if me.follow then "Rodeando cobertura" else "Cobertura"
    end
    if A.dist(me.x-enemy.x,me.z-enemy.z)>A.spec(me).range then
        return if me.follow then "En persecución" else "Básico fuera de alcance"
    end
    return "Básicos activos"
end
return A
