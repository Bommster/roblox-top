-- Same first-contact inputs on a clear lane, with no armor or retaliation.
-- Measure pressure separately from survivability. This is not a PvP win rate.
local A=require("../src/Arena")
local Sim=require("../src/Simulation")
local function trial(class,distance,combo)
    local s=Sim.new()
    s:join(1,"Attacker",class,1)
    s:join(2,"Target","Gunslinger",1)
    while s.phase~="fight" do s:step(A.tick) end
    local a,b=s.people[1],s.people[2]
    a.x,a.z,b.x,b.z=-distance/2,0,distance/2,0
    b.max,b.hp=9999,9999
    if combo then
        assert(s:command(1,"skill",4))
        assert(s:command(1,"skill",2,2))
        assert(s:command(1,"skill",3,2))
    else
        s:command(1,"focus",2)
    end
    local damage,ttk,stunned=0,nil,0
    for step=1,360 do
        if combo and a.cd[3]>0 and not a.locked then s:command(1,"focus",2) end
        s:step(A.tick)
        if b.stun>s.time then stunned+=A.tick end
        if step==120 then damage=b.max-b.hp end
        if not ttk and b.max-b.hp>=160 then ttk=step*A.tick end
    end
    return damage,ttk,stunned
end
for _,class in A.classes do
    local dmg,elapsed=trial(class,4,false)
    print(string.format("%s · basics from 4 studs · 4s damage %d · time to 160 HP %.2f s",class,dmg,elapsed))
end
local combo,elapsed,stun=trial("Corsair",4,true)
print(string.format("Corsair · Flurry, Cross Rush, Gale Cut, basics · 4s damage %d · time to 160 HP %.2f s · stun %.2f s",combo,elapsed,stun))
local function practice(class)
    local s=Sim.new()
    s:join(1,"Stationary",class,1)
    local start
    for _=1,1200 do
        s:step(A.tick)
        local p=s.people[1]
        if p.hp<p.max and not start then start=s.time end
        if p.hp==0 then return s.time-start end
    end
    error("No contact")
end
print(string.format("Rook · first damage to knockout vs stationary Gunslinger %.2f s",practice("Gunslinger")))
