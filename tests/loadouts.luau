local A=require("../src/Arena")
local S=require("../src/Simulation")
local I=require("../src/Inventory")
local function step(s,seconds)
    for _=1,math.ceil(seconds/A.tick) do s:step(A.tick) end
end
local p=I.read(A,{owned={1,2,4},item=4,class="Tidekeeper"},"u42")
assert(p.item==4 and #p.pack==1)
local defs={}
for id,d in A.items do
    if d.slot=="Weapon" then
        assert(not I.select(A,p,if d.class=="Corsair" then "Stormcaller" else "Corsair","@"..id))
        if d.rank==1 then defs[d.name]="@"..id end
    end
end
assert(I.select(A,p,"Stormcaller",defs["Storm Staff"]))
assert(I.select(A,p,"Gunslinger",defs.Longbow))
assert(not I.select(A,p,"Gunslinger","@26"))
local clone=I.read(A,p)
assert(A.items[A.loadout(clone,"Stormcaller").Weapon].name=="Storm Staff")
assert(A.equipped(clone,"Tidekeeper","Accessory")==4)
for i=1,4 do
    local s=S.new()
    s:join(1,"Archer","Gunslinger",1,A.loadout(p,"Gunslinger"))
    s:join(2,"Target","Corsair",1)
    step(s,5.1)
    local a,b=s.people[1],s.people[2]
    a.x,a.z,b.x,b.z=0,0,12,0
    assert(A.spec(a)==A.Bow)
    if i==4 then
        b.hide=s.time+3
        assert(not s:command(1,"flask",33,0))
        assert(s:command(1,"flask",12,0))
    else assert(s:command(1,"skill",i,2)) end
    step(s,.25);assert(b.hp==b.max)
    step(s,.55)
    if i==2 then assert(b.slow>s.time and b.mute==0) end
    if i==4 then assert(b.hide==0 and s.zones[1].bow) end
    step(s,4)
    assert(b.max-b.hp==({20,11,28,32})[i])
end
for _,c in A.classes do
    local s=S.new()
    for _,ref in defs do
        if not I.select(A,p,c,ref) then continue end
        local m=A.stats(c,A.loadout(p,c))
        assert(A.spec({class=c,mods=m}).weapon==m.weapon)
    end
    s:join(1,"Test",c,1,A.loadout(p,c));s:fill()
    step(s,25)
    assert(s.filled and not s.practice and s.people[-5])
end
do
    local s=S.new()
    s:join(1,"Mage","Stormcaller",1);s:fill();step(s,5.1)
    local caster=s.people[1]
    caster.hp=60
    s:hit(caster,s.people[-3],500)
    assert(caster.hp==78 and caster.shield==18 and caster.ward==s.time+7)
    s:hit(s.people[-2],caster,19)
    assert(caster.hp==77)
    s:remove(1)
    assert(s:join(2,"New player","Corsair",1))
end
for roll=1,100 do
    for k=1,#A.kits do
        local item=A.items[A.drop(roll,k)]
        assert(item.kit==k and item.rank<=5)
    end
end
print("PASS class loadouts, v1 migration, eight weapons, four bow skills, five-seat fill, drop tiers")
