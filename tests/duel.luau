local A=require("../src/Arena")
local Sim=require("../src/Simulation")
local passed=0
local function check(name,fn)
    fn()
    print("PASS",name)
    passed+=1
end
local function run(s,seconds)
    for _=1,math.ceil(seconds/A.tick) do s:step(A.tick) end
end
local function duel()
    local s=Sim.new()
    s:join(1,"Alpha","Corsair",1)
    s:join(2,"Beta","Gunslinger",2)
    run(s,5.1)
    local a,b=s.people[1],s.people[2]
    a.x,a.z,b.x,b.z=-2,0,2,0
    return s,a,b
end
check("Valid selection, countdown, practice against opposite class",function()
    local s=Sim.new()
    assert(not s:join(1,"X","Admin",1) and not s:join(1,"X","Corsair",99))
    assert(s:join(1,"Solo","Gunslinger",1))
    assert(s.practice and s.people[0].class=="Corsair")
    run(s,4.8)
    assert(s.phase=="ready")
    -- Arrival depends on move speed and on which skill the bot casts first.
    for _=1,math.ceil(7/A.tick) do
        s:step(A.tick)
        if s.people[0].hide>s.time then break end
    end
    assert(s.people[0].hide>s.time,"Rook should try to approach in stealth")
    run(s,3)
    assert(s.phase=="fight" and s.people[1].hp<s.people[1].max)
end)
check("Second connection replaces bot, departure restores practice",function()
    local s,a,b=duel()
    assert(not s.practice and not s.people[0] and a.max==190 and b.max==135)
    s:remove(2);assert(s.practice and s.people[0] and s.phase=="fight")
    s:remove(1);assert(s.phase=="waiting" and not next(s.people))
end)
check("Obstacle blocks shots, abilities and movement",function()
    local s,a,b=duel()
    a.x,a.z,b.x,b.z=-19,-7,-6,-7
    s:command(2,"focus",1)
    assert(s:command(2,"skill",3,1))
    assert(b.pending==3 and b.cd[3]==0 and a.hp==a.max)
    s:command(2,"focus",false)
    assert(not b.pending and not b.follow)
    s:command(1,"go",-13,-7)
    run(s,1.2)
    assert(a.hp==a.max and a.x < -17.4)
end)
check("Manual navigation around warehouse",function()
    local s,a=duel()
    a.x,a.z=-52,-23
    s:command(1,"go",-19,-23)
    assert(#a.path>1)
    for _=1,130 do s:step(A.tick); assert(A.clear(a.x,a.z,A.radius)) end
    assert(math.abs(a.x+19)<0.1 and math.abs(a.z+23)<0.1)
end)
check("Auto attacks respect distance and selection",function()
    local s,a,b=duel()
    s:command(1,"focus",2)
    run(s,0.2);assert(b.hp==b.max-13)
    b.x=37
    run(s,1);assert(b.hp==b.max-13)
    s:command(1,"focus",false)
    b.x=2;run(s,1);assert(b.hp==b.max-13)
end)
check("Stealth breaks lock, targeted skill reveals attacker, cooldown",function()
    local s,a,b=duel()
    s:command(2,"focus",1)
    assert(s:command(1,"skill",1) and b.locked and a.wind)
    run(s,0.4);assert(not b.locked and a.hide>s.time and not s:command(2,"skill",3,1))
    assert(s:command(1,"skill",3,2) and a.hide==0)
    run(s,0.4);assert(not s:command(1,"skill",3,2))
end)
check("Stun and attack speed buff",function()
    local s,a,b=duel()
    assert(s:command(1,"skill",2,2));run(s,0.48)
    assert(not s:command(2,"skill",3,1) and b.stun>s.time)
    assert(s:command(1,"skill",4));run(s,0.56);assert(a.rage>s.time)
    run(s,0.7);assert(b.stun<=s.time)
end)
check("Slow, silence, Deadeye and persistent fire",function()
    local s,a,b=duel()
    assert(s:command(2,"skill",1,1));run(s,.45);assert(a.slow>s.time)
    run(s,0.3);assert(s:command(2,"skill",2,1));run(s,.5)
    assert(not s:command(1,"skill",4))
    run(s,0.3);assert(s:command(2,"skill",3,1))
    run(s,1);assert(s:command(2,"flask",a.x,a.z));run(s,.5)
    local hp=a.hp
    run(s,3.3);assert(#s.zones==0 and a.hp==hp-36)
end)
check("Death, protection, timer, results, two rematches",function()
    local s,a,b=duel()
    b.hp=1;s:command(1,"focus",2);run(s,0.1)
    assert(a.kills==1 and b.hp==0 and b.deaths==1)
    run(s,3.2);assert(b.hp==b.max and b.safe>s.time)
    s:hit(a,b,400);assert(b.hp==b.max)
    run(s,297);assert(s.phase=="results" and s.result=="Victoria · Alpha")
    assert(s:join(1,"Alpha","Gunslinger",2))
    assert(s:join(2,"Beta","Corsair",2))
    run(s,16);assert(s.phase=="fight" and s.people[1].kills==0 and s.people[2].deaths==0 and s.people[1].max==135)
    run(s,300);assert(s.result=="Empate")
    run(s,16);assert(s.phase=="results")
    assert(s:join(1,"Alpha","Gunslinger",1));run(s,6);assert(s.phase=="fight")
end)
check("Invalid input and removed WASD movement",function()
    local s,a=duel()
    for _,v in {0/0,math.huge,-math.huge,false,"3",{},-4,1.3,5} do
        s:command(1,"skill",v);s:command(1,"focus",v)
    end
    assert(not s:join(1,"Alpha","Gunslinger",2))
    s:command(1,"move",1,1)
    local x,z=a.x,a.z
    s:step(A.tick)
    assert(a.x==x and a.z==z)
    assert(a.class=="Corsair" and a.max==190)
end)
check("Select, close distance, cast once and continue to auto attack",function()
    for _,class in A.classes do
        local s=Sim.new()
        s:join(1,"Solo",class,1)
        local p=s.people[1]
        -- Keep the target visible for this continuous basic attack test.
        s.people[0].cd[1]=math.huge
        s:command(1,"focus",0)
        run(s,5.1)
        assert(s:command(1,"skill",3,0) and p.pending==3 and p.cd[3]==0)
        run(s,10)
        local basics,casts=0,0
        for _,e in s.events do
            if e.actor==1 and e.kind=="skill" then casts+=1 end
            if e.actor==1 and e.kind=="swing" then basics+=1 end
        end
        assert(basics>=2 and casts==1 and not p.pending)
    end
end)
check("Manual movement, release and cover prevent unwanted attacks",function()
    local s,a,b=duel()
    a.x,b.x=-40,40
    s:command(1,"focus",2)
    run(s,0.15)
    assert(a.x>-40 and a.follow)
    s:command(1,"go",-56,0);run(s,0.25)
    assert(not a.follow and a.x < -40)
    s:command(1,"skill",2,2)
    s:command(1,"focus",false)
    local x=a.x;run(s,1)
    assert(a.x==x and a.cd[2]==0 and not a.pending)
end)
check("Combo buffer, cross slash, empowered Gale Cut and cooldown feedback",function()
    local s,a,b=duel()
    assert(s:command(1,"skill",4))
    assert(s:command(1,"skill",2,2) and a.pending==2)
    run(s,1.15)
    assert(b.hp==b.max-20 and b.stun>s.time)
    assert(s:command(1,"skill",3,2))
    run(s,0.67)
    assert(b.hp==b.max-54)
    local ok,reason=s:command(1,"skill",3,2)
    assert(not ok and reason:find("recarga"))
end)
check("Two early inputs fire in order and cannot silently overwrite each other",function()
    local s,a,b=duel()
    a.x,b.x=-22,22
    assert(s:command(2,"skill",1,1))
    assert(s:command(2,"skill",2,1))
    assert(b.pending==1 and b.buffer==2)
    local ok,why=s:command(2,"skill",3,1)
    assert(ok==false and why:find("espera"))
    run(s,2.3)
    assert(a.slow>s.time and a.mute>s.time and not b.pending and not b.buffer)
    local order={}
    for _,e in s.events do if e.kind=="skill" then table.insert(order,e.n) end end
    assert(#order==2 and order[1]==1 and order[2]==2)
end)
check("No auto-aggro, no implicit nearest target or basic attack from a skill",function()
    local s,a,b=duel()
    run(s,1)
    assert(a.hp==a.max and b.hp==b.max)
    assert(not s:command(1,"focus","nearest"))
    assert(not s:command(1,"skill",3))
    assert(not s:command(1,"skill",3,1))
    assert(not s:command(1,"skill",3,42))
    assert(a.cd[3]==0 and not a.locked)
    assert(s:command(1,"skill",3,2))
    run(s,1.5)
    assert(b.hp==b.max-28 and not a.locked)
end)
check("Recovery triggers once per kill, never above max or on a nonlethal hit",function()
    for _,class in A.classes do
        local s,a,b=duel()
        a.class=class
        s:spawn(a)
        local recovery=A[class].recovery or 0
        assert(recovery>=0 and recovery<a.max/3)
        a.hp=50
        s:hit(a,b,b.max-1)
        assert(a.hp==50)
        s:hit(a,b,1)
        assert(a.hp==50+recovery and a.kills==1)
        s:hit(a,b,1)
        assert(a.hp==50+recovery and a.kills==1)
        run(s,5.3)
        a.hp=a.max-1
        s:hit(a,b,b.max)
        assert(a.hp==math.min(a.max,a.max-1+recovery) and a.kills==2)
    end
end)
check("Kiting cancels repeated attacks, never resets the cooldown",function()
    local s,a,b=duel()
    for n=1,3 do
        assert(s:command(2,"focus",1))
        local hp=a.max-14*n
        assert(a.hp==hp)
        s:command(2,"go",b.x+5,0)
        assert(not b.locked and not b.follow and not b.pending)
        run(s,0.16)
        s:command(2,"focus",1)
        assert(a.hp==hp,"spam bypassed the cooldown")
        s:command(2,"go",b.x+2,0)
        run(s,1.2)
        assert(a.hp==hp and b.x>2)
    end
end)
check("Stealth cancels attacks and a fresh attack click breaks stealth even at distance",function()
    local s,a,b=duel()
    b.x=24
    s:command(1,"focus",2)
    assert(s:command(1,"skill",1))
    s:command(1,"go",3,0);run(s,0.4)
    assert(a.hide>s.time and not a.locked)
    assert(not s:command(1,"skill",3))
    assert(a.hide>s.time and a.cd[3]==0)
    s:command(1,"focus",2)
    assert(a.hide==0 and a.follow and a.locked and a.target==2)
end)
check("A confirmed single cast can be canceled or completed without enabling basics",function()
    local s,a,b=duel()
    a.x,b.x=-35,35
    assert(s:command(1,"skill",3,2))
    run(s,0.3)
    assert(a.x>-35 and a.pending==3 and a.cd[3]==0)
    s:command(1,"go",-35,0)
    run(s,3)
    assert(a.cd[3]==0 and b.hp==b.max)
    assert(s:command(1,"skill",3,2));run(s,4)
    assert(b.hp==b.max-28 and not a.follow and not a.locked and not a.pending)
end)
check("The clicked actor wins over the nearest actor, hidden targets cancel queued orders",function()
    local s,a,b=duel()
    s:join(3,"Third","Corsair",1)
    local c=s.people[3]
    c.x,c.z,c.safe=18,0,0
    assert(s:command(1,"skill",3,3));run(s,.57)
    assert(c.hp==c.max-28 and b.hp==b.max)
    assert(s:command(1,"skill",2,3))
    assert(s:command(3,"skill",1))
    run(s,3)
    assert(not a.pending and a.cd[2]==0 and b.hp==b.max)
end)
check("Clicking a spell target breaks stealth while approaching, aiming alone never does",function()
    local s,a,b=duel()
    a.x,b.x=-30,30
    assert(s:command(1,"skill",1))
    run(s,0.5)
    assert(not s:command(1,"skill",3) and a.hide>s.time)
    assert(s:command(1,"skill",3,2) and a.hide==0 and a.pending==3)
    assert(a.cd[3]==0 and not a.locked)
end)
check("Free ground placement on an empty spot, exact range and cooldown",function()
    local s,a,b=duel()
    a.x,b.x=-33,0
    assert(not s:command(1,"flask",0,0))
    assert(not s:command(2,"skill",4,1),"An actor id is not a ground position")
    for _,point in {{26.001,0},{-13,-7},{math.huge,3},{0/0,0},{3,false},{"4",2},{2,{}},{nil,0}} do
        assert(not s:command(2,"flask",point[1],point[2]))
        assert(b.cd[4]==0 and #s.zones==0 and not b.pending and #b.path==0)
    end
    assert(s:command(2,"flask",26,0))
    assert(#s.zones==0 and b.wind);run(s,.5)
    assert(#s.zones==1 and s.zones[1].x==26 and b.cd[4]>s.time+11.9)
    assert(not s:command(2,"flask",0,0))
    run(s,3.1)
    assert(#s.zones==0 and a.hp==a.max and b.hp==b.max and b.x==0 and not b.locked)
end)
check("Fire immediately reveals hidden actors, ticks six times, never auto-targets",function()
    local s,a,b=duel()
    assert(s:command(1,"skill",1));run(s,.4);assert(not s:visible(b,a))
    assert(s:command(2,"flask",a.x,a.z))
    run(s,.5);assert(a.hide==0 and s:visible(b,a) and a.hp==a.max-8)
    assert(not b.locked and not b.follow and b.hp==b.max)
    run(s,3.05)
    assert(a.hp==a.max-44 and #s.zones==0)
    local n=0
    for _,evt in s.events do if evt.kind=="reveal" then n+=1 end end
    assert(n==1)
end)
check("Area edge, multiple victims, obstacles, entering flame and hiding between ticks",function()
    local s,a,b=duel()
    s:join(3,"Third","Corsair",1)
    local c=s.people[3]
    c.x,c.z,c.safe=6,0,0
    a.x=-6.01
    s:command(1,"skill",1);s:command(3,"skill",1)
    assert(s:command(2,"flask",0,0))
    run(s,.5);assert(a.hide>s.time and a.hp==a.max and c.hide==0 and c.hp==c.max-8)
    s:command(1,"go",-4,0);s:step(A.tick)
    assert(a.hide==0 and a.hp==a.max)
    run(s,0.55)
    assert(a.hp==a.max-6 and c.hp==c.max-14)
    local m,p,q=duel()
    assert(m:command(2,"flask",p.x,p.z))
    assert(m:command(1,"skill",1));run(m,.5)
    assert(p.hide==0)
    local r,d,f=duel()
    d.x,d.z,f.x,f.z=-13,-12,-18,-5
    d.hide=r.time+2
    assert(r:command(2,"flask",-16.1,-7.1))
    run(r,.5);assert(d.hp==d.max and d.hide>r.time)
end)
check("Stun, silence, scene bounds and a fire at the caster's feet",function()
    local s,a,b=duel()
    b.stun=s.time+1
    assert(not s:command(2,"flask",0,0))
    b.stun=0;b.mute=s.time+1
    assert(not s:command(2,"flask",0,0))
    b.mute=0;b.x=58
    assert(not s:command(2,"flask",65,0))
    assert(s:command(2,"flask",b.x,b.z))
    run(s,.5);assert(b.hp==b.max and #s.zones==1)
end)
check("All 16 casts expose the caster before the effect and show no early cooldown",function()
    for _,class in A.classes do
        for i,sk in A[class].skills do
            local s,p,q=duel()
            p.class=class
            p.hp=p.max-50
            local hp=p.hp
            if sk.ground then assert(s:command(1,"flask",q.x,q.z))
            else assert(s:command(1,"skill",i,if sk.range then q.id else nil)) end
            assert(p.wind and p.wind.i==i and sk.wind>=0.30 and sk.wind<=0.80)
            s:command(2,"focus",1)
            s:command(2,"focus",false)
            local x=p.x
            s:command(1,"go",-15,0)
            run(s,sk.wind-0.06)
            assert(p.hp==hp-14 and p.x==x and q.hp==q.max and p.wind and not p.locked)
            assert(p.cd[i]==0 and p.hide==0 and p.rage==0 and p.shield==0 and #s.zones==0)
            run(s,0.14)
            assert(not p.wind and p.cd[i]>s.time)
            if sk.damage or class=="Stormcaller" then assert(q.hp<q.max) end
            if class=="Tidekeeper" and i==1 then assert(p.hp==hp-14+32) end
            if class=="Tidekeeper" and i==2 then assert(p.shield==25) end
        end
    end
end)
check("Silence, stun, death, X, hiding and range prevent unfinished attacks",function()
    for _,mode in {"silence","stun","death","stop","stealth","range","cover"} do
        local s,p,q=duel()
        p.class="Stormcaller"
        assert(s:command(1,"skill",3,2))
        run(s,.1)
        if mode=="silence" then s:command(2,"skill",2,1)
        elseif mode=="stun" then q.class="Corsair";s:command(2,"skill",2,1)
        elseif mode=="death" then s:hit(q,p,300)
        elseif mode=="stop" then s:command(1,"focus",false)
        elseif mode=="stealth" then q.class="Corsair";s:command(2,"skill",1)
        elseif mode=="range" then q.x=43
        else p.x,p.z,q.x,q.z=-19,-7,-6,-7 end
        run(s,.88)
        assert(q.hp==q.max and not p.wind and p.cd[3]==0,mode)
    end
end)
check("Tidekeeper can heal or shield another player, with no attack lock",function()
    local s,a,b=duel()
    a.class="Tidekeeper"
    b.hp-=40
    assert(s:command(1,"skill",1,2));run(s,.8)
    assert(b.hp==b.max-6 and not a.locked)
    assert(s:command(1,"skill",2,2));run(s,.5)
    local hp=b.hp
    s:hit(a,b,20);assert(b.hp==hp and b.shield==5)
    s:hit(a,b,11);assert(b.hp==hp-6 and b.shield==0)
    run(s,4.1)
    s:hit(a,b,14);assert(b.hp==hp-20)
end)
check("Stormcaller gains a frozen combo and pushes without crossing walls",function()
    local s,a,b=duel()
    a.class="Stormcaller"
    s:command(1,"skill",1,2);run(s,.6)
    s:command(1,"skill",3,2);run(s,1)
    assert(b.hp==b.max-53)
    a.x,a.z,b.x,b.z=0,7,4,7
    s:command(1,"skill",4);run(s,.6)
    assert(b.hp==b.max-63 and b.x>4 and b.x<10 and A.clear(b.x,b.z,A.radius))
end)
check("Death drops carried loot, never equipped gear. Another player can recover it",function()
    local s,a,b=duel()
    a.x,b.x=0,20
    s:step(A.tick)
    assert(#a.bag==1 and a.bag[1]==6)
    s:hit(b,a,500)
    assert(#a.bag==0 and a.item==1)
    b.x=0;run(s,.2)
    assert(#b.bag==1 and b.bag[1]==6)
    run(s,3.1);assert(a.hp==190 and #a.bag==0)
end)
check("Portal is shared. Damage resets extraction. No duplicate rewards or auto-rematch",function()
    local s,a,b=duel()
    a.x,b.x=-40,35
    run(s,.1)
    assert(#a.bag==1 and not s.portal)
    s:command(1,"portal")
    local gate=s.portal
    s:command(2,"portal")
    assert(s.portal==gate)
    a.x,a.z=gate.x,gate.z
    run(s,1);assert(a.extract and not a.out)
    s:hit(b,a,1)
    run(s,1.3);assert(not a.out)
    run(s,.9);assert(a.out and #a.receipt.items==1 and a.receipt.won and s.phase=="fight")
    assert(not s:join(1,"Alpha","Corsair",1))
    b.x,b.z=gate.x,gate.z;run(s,2)
    assert(b.out and s.phase=="results")
    run(s,15);assert(s.phase=="results")
    assert(s:join(1,"Alpha","Stormcaller",3))
    assert(#s.loot==5 and not s.portal and not s.people[1].out)
end)
check("The normal portal opens in the last minute. Unextracted loot expires",function()
    local s,a,b=duel()
    a.x,b.x=0,20
    s.untilTime=s.time+61
    run(s,.4);assert(not s.portal and #a.bag==1)
    run(s,.8);assert(s.portal and A.clear(s.portal.x,s.portal.z,3.5))
    run(s,60)
    assert(not a.receipt.won and #a.receipt.items==0 and a.receipt.lost==1)
end)
check("Stored unlocks survive retries, duplicates, account reload and concurrent unlocks",function()
    local inventory=require("../src/Inventory")
    local profile=inventory.read(A,{owned={2,4,4,100},item=6,class="Stormcaller"})
    assert(profile.item==1 and #profile.owned==3)
    local p={receipt={won=true,items={3,3,6}}}
    assert(inventory.settle(profile,p) and not inventory.settle(profile,p))
    assert(#profile.owned==5)
    profile.item=6;profile.class="Tidekeeper"
    local saved=inventory.merge(A,profile,{owned={5}})
    local loaded=inventory.read(A,saved)
    assert(#loaded.owned==6 and loaded.item==6 and loaded.class=="Tidekeeper" and loaded.last.won)
end)
local function takeLives(s,killer,victim)
    assert(A.livesLeft(victim)==5)
    for death=1,5 do
        s:hit(killer,victim,999)
        assert(victim.hp==0 and A.livesLeft(victim)==5-death)
        s:hit(killer,victim,99)
        assert(victim.deaths==death and killer.kills==death)
        if death<5 then
            run(s,2.9);assert(not victim.out and victim.hp==0)
            run(s,.25);assert(victim.hp==victim.max and A.livesLeft(victim)==5-death)
            run(s,2.1)
        end
    end
    s:step(A.tick)
    assert(victim.out and victim.receipt.eliminated and not victim.receipt.won and victim.dead==0)
end
check("The fifth death ends the run, even for Rook. A new practice starts with five lives",function()
    for _,win in {true,false} do
        local s=Sim.new()
        s:join(1,"Test","Gunslinger",2)
        run(s,5.1)
        local p,bot=s.people[1],s.people[0]
        -- Disable bot decisions for this fixed series of five damage events.
        local spawn=s.spawn
        s.spawn=function(self,v) spawn(self,v);v.brain=math.huge end
        bot.brain=math.huge
        if win then
            takeLives(s,p,bot)
            assert(s.portal and s.phase=="fight" and not p.out)
            run(s,5);assert(bot.out and bot.hp==0 and bot.deaths==5)
            p.x,p.z=s.portal.x,s.portal.z
            run(s,1.6);assert(p.receipt.won)
        else
            takeLives(s,bot,p)
            assert(s.result=="Sin vidas" and not p.receipt.won)
        end
        assert(s.phase=="results" and s:join(1,"Test","Tidekeeper",1))
        for _,v in s.people do assert(A.livesLeft(v)==5 and not v.out and not v.receipt) end
    end
end)
check("Final death drops loot, prevents re-entry and leaves the survivor a real extraction",function()
    local s,p,q=duel()
    p.deaths=4;p.bag={6}
    p.x,q.x=-8,9
    s:hit(q,p,300);run(s,4)
    assert(p.out and p.hp==0 and p.item==1 and #p.bag==0 and p.receipt.lost==1)
    assert(#p.receipt.items==0 and s.phase=="fight" and s.portal and A.livesLeft(q)==5)
    assert(not s:command(1,"focus",2) and not s:command(1,"portal"))
    assert(not s:join(1,"Alpha","Corsair",1))
    s:remove(1)
    assert(not s.people[0] and not s:join(8,"New user","Stormcaller",1))
    q.x=-8;run(s,.2);assert(table.find(q.bag,6))
    q.x,q.z=s.portal.x,s.portal.z;run(s,1.6)
    assert(q.receipt.won and table.find(q.receipt.items,6))
    assert(s:join(1,"Alpha","Corsair",1) and s.people[1].deaths==0)
end)
check("A fifth death from a burn removes its victim's zones without skipping other burns",function()
    local s,a,b=duel()
    a.class="Gunslinger"
    s:command(1,"flask",a.x,a.z);s:command(2,"flask",a.x,a.z)
    run(s,.53);assert(#s.zones==2)
    a.hp=1;a.deaths=4
    run(s,.6)
    assert(a.out and #s.zones==1 and s.zones[1].owner==2 and s.portal)
    local hp=b.hp
    run(s,4)
    assert(a.hp==0 and b.hp==hp and #s.zones==0)
end)
check("An eliminated player cannot end a three-player round",function()
    local s,a,b=duel()
    s:join(3,"Gamma","Stormcaller",2)
    a.deaths=4
    s:hit(b,a,999);s:step(A.tick)
    assert(a.out and not s.portal and s.phase=="fight")
    b.deaths=4
    s:hit(s.people[3],b,999);s:step(A.tick)
    assert(b.out and s.portal and s.phase=="fight")
end)
check("Sun Lance checks the threshold at impact and never bypasses a shield",function()
    for _,hp in {70,71} do
        local s,a,b=duel()
        a.class="Tidekeeper";a.x,a.z,b.x,b.z=0,0,9,0
        b.max,b.hp,b.ward,b.shield=200,120,s.time+4,10
        assert(s:command(1,"skill",3,2))
        b.hp=hp;run(s,.65)
        assert(b.hp==hp+10-(if hp==70 then 44 else 24))
    end
end)
print(passed,"duel checks passed")
