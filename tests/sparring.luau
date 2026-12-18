-- Scripted players for balance testing only. They issue normal clicks/skills.
-- Decisions consume the visible opponent, own cooldowns and map geometry.
local A=require("../src/Arena")
local Sim=require("../src/Simulation")
local B={}
local dist=A.dist
local function random(seed)
    local x=seed%2147483646+1
    for _=1,3 do x=x*48271%2147483647 end
    return function()
        x=x*48271%2147483647
        return x/2147483647
    end
end
local function seat(seed)
    local rng=random(seed)
    local style=math.floor(rng()*3)+1
    return {rng=rng,style=style,side=if rng()>.5 then 1 else -1,
        period=4+math.floor(rng()*5),next=math.floor(rng()*8),
        spacing=0.62+0.32*rng(),delay=0.2+0.65*rng(),kite=style~=1,
        shots=0,cycles=0,close=0,reveals=0}
end
-- Prefer a clean escape lane. Turn along a wall or crate instead of running into it.
local turns={0,.58,-.58,1.14,-1.14,1.64,-1.64,2.18,-2.18}
local function retreat(s,p,bot,x,z)
    local dx,dz=p.x-x,p.z-z
    local a=math.atan2(dz,dx)
    for _,turn in turns do
        local dir=a+bot.side*turn
        local u,v=p.x+math.cos(dir)*11,p.z+math.sin(dir)*11
        if A.clear(u,v,A.radius) and A.sight(p.x,p.z,u,v,A.radius) then
            s:command(p.id,"go",u,v)
            if bot.last then bot.fled=true end
            return
        end
    end
end

local function act(s,p,q,bot,n)
    if p.hp==0 then bot.last,bot.fled=nil,false;return end
    if n<bot.next then return end
    local rng=bot.rng
    bot.next=n+bot.period+math.floor(3*rng())-1
    local t=s.time
    if p.wind or p.stun>t then return end
    local class=p.class
    local spec=A.spec(p)
    local skills=spec.skills
    local ready=p.mute<=t and p.cast<=t
    if not s:visible(p,q) then
        if q.hp==0 then
            bot.lost,bot.x,bot.z=nil,nil,nil
            if ready and class=="Tidekeeper" and p.hp<=p.max-32 and p.cd[1]<=t then s:command(p.id,"skill",1) end
            return
        end
        bot.lost=bot.lost or t
        -- Never read hidden coordinates or direction. Throw at the last known approach.
        if ready and class=="Gunslinger" and p.cd[4]<=t and t-bot.lost>=bot.delay then
            local dx,dz=(bot.x or p.x)-p.x,(bot.z or p.z)-p.z
            local r=math.max(1,dist(dx,dz))
            local lead=math.min(r,2+3*rng())
            if s:command(p.id,"flask",p.x+lead*dx/r,p.z+lead*dz/r) then return end
        end
        if ready and class=="Tidekeeper" and p.cd[2]<=t and t-bot.lost>=bot.delay then
            if s:command(p.id,"skill",2) then return end
        end
        if bot.kite and bot.x and (t==bot.lost or #p.path==0) then retreat(s,p,bot,bot.x,bot.z) end
        return
    end
    bot.x,bot.z,bot.lost=q.x,q.z,nil
    local d=dist(q.x-p.x,q.z-p.z)
    local clear=A.sight(p.x,p.z,q.x,q.z)
    local melee=class=="Corsair"
    if p.hide>t and (d>5.5 or not clear) then
        s:command(p.id,"go",q.x,q.z)
        return
    end
    local function cast(i)
        local spell=skills[i]
        if not ready or p.cd[i]>t then return false end
        if spell.range and (d>spell.range or q.safe>t or not clear) then return false end
        return s:command(p.id,"skill",i,if spell.range then q.id else nil)
    end
    local style=bot.style
    local function shoot()
        if clear and d<=spec.range and q.safe<=t and p.attack<=t and p.cast<=t then
            return s:command(p.id,"focus",q.id)
        end
        return false
    end
    local peril=false
    for _,fire in s.zones do
        if fire.owner~=p.id and dist(p.x-fire.x,p.z-fire.z)<fire.radius then peril=true end
    end
    if peril and bot.kite and not melee then
        retreat(s,p,bot,q.x,q.z)
        return
    end
    if melee then
        if d<=6.2 and shoot() then return end
        if d<=6.5 and cast(2) then return end
        if d>9 and d<=18+style*4 and clear and cast(1) then return end
        if d<=12+style*3 and cast(4) then return end
        if (d<=7 or d>=12 or q.wind) and cast(3) then return end
        if not p.locked then s:command(p.id,"focus",q.id) end
        return
    end
    -- Weave basics between skills. Preserve the option to run during the cooldown.
    if style~=2 and shoot() then return end
    -- Use the slow to make space. Running takes priority over a long wind-up
    -- at sword range, but never over the next shot or an interrupt.
    local function makeSpace()
        if bot.kite and q.class=="Corsair" and clear and d<spec.range*bot.spacing
            and p.attack>t and (q.slow>t or d<9) then
            retreat(s,p,bot,q.x,q.z)
            return true
        end
        return false
    end
    if spec==A.Bow then
        if cast(2) then return end
        if style==2 and shoot() then return end
        if d<=27 and ready and p.cd[4]<=t and clear and (d<11 or q.wind or style==1) then
            if s:command(p.id,"flask",q.x,q.z) then return end
        end
        if makeSpace() then return end
        if cast(3) or cast(1) then return end
    elseif class=="Gunslinger" then
        if (q.wind or d<13 or style==2) and cast(2) then return end
        if cast(1) then return end
        if style==2 and shoot() then return end
        if ready and p.cd[4]<=t and clear and d<=24 and (d<10 or q.wind or style==1) then
            local aim=if d<11 then .48 else 1
            if s:command(p.id,"flask",p.x+(q.x-p.x)*aim,p.z+(q.z-p.z)*aim) then return end
        end
        if makeSpace() then return end
        if d>13 and cast(3) then return end
        if cast(2) then return end
        if (d<9 or style==1) and cast(3) then return end
    elseif class=="Stormcaller" then
        if d<10 and cast(4) then return end
        if (q.wind or style==2) and cast(2) then return end
        if cast(1) then return end
        if style==2 and shoot() then return end
        if makeSpace() then return end
        if (q.slow>t or d>23) and cast(3) then return end
        if cast(2) or cast(3) then return end
    else
        if bot.kite and q.class=="Corsair" then
            if d<15 and cast(4) then return end
            if cast(3) then return end
            if d<18 and p.rage>t and p.attack>t and clear then
                retreat(s,p,bot,q.x,q.z)
                return
            end
            if makeSpace() then return end
        end
        if p.hp<=p.max-32 and cast(1) then return end
        if d<27 and (p.hp<p.max or style==2) and cast(2) then return end
        if (p.slow>t or d<23) and cast(4) then return end
        if cast(3) then return end
    end
    if shoot() then return end
    if bot.kite and clear and d<spec.range*bot.spacing and p.attack>t then
        retreat(s,p,bot,q.x,q.z)
    elseif not p.locked and (not clear or d>spec.range or not bot.kite) then
        s:command(p.id,"focus",q.id)
    end
end

local function start(s,seed,kind)
    local a,b=s.people[1],s.people[2] or s.people[0]
    if kind=="run" or kind=="rook" then return end
    local rng=random(seed)
    local lane=seed%5
    if lane==0 then return end -- actual spawns
    if lane==1 then
        local sign=if rng()>.5 then 1 else -1
        a.x,a.z=-52,sign*(17+rng()*19)
        b.x,b.z=8+rng()*33,-sign*(12+rng()*2)
    else
        local distance=if lane==2 then 6+9*rng() elseif lane==3 then 16+11*rng() else 28+14*rng()
        local center=(rng()-.5)*38
        local z=if rng()<.5 then 0 elseif rng()<.5 then -36 else 36
        a.x,a.z=center-distance/2,z
        b.x,b.z=center+distance/2,z
    end
    assert(A.clear(a.x,a.z,A.radius) and A.clear(b.x,b.z,A.radius))
end
function B.play(left,right,seed,kind,move,gear,leftGear,rightGear)
    local s=Sim.new()
    local item=gear or (seed%6+1)
    s:join(1,"A",left,item,leftGear)
    if kind~="rook" then s:join(2,"B",right,item,rightGear) end
    -- Skip only the countdown.
    while s.phase=="ready" do s:step(A.tick) end
    local a,b=s.people[1],s.people[2] or s.people[0]
    local u,v=seat(seed*113+901),seat(seed*271+73)
    if move~=nil then (if left=="Gunslinger" then u else v).kite=move end
    start(s,seed*11731+73,kind)
    local full=kind=="run"
    local horizon=if full then A.seconds else 45
    local ticks,elapsed=0,0
    for n=1,math.ceil(horizon/A.tick) do
        act(s,a,b,u,n)
        if kind~="rook" then act(s,b,a,v,n) end
        s:step(A.tick)
        elapsed=n*A.tick
        if a.hp>0 and b.hp>0 then
            ticks+=1
            if dist(a.x-b.x,a.z-b.z)<=A.Corsair.range then u.close+=1;v.close+=1 end
        end
        for _,e in s.events do
            local actor=if e.actor==1 then u else v
            if e.kind=="swing" then
                if actor.fled and dist(e.x-actor.last.x,e.z-actor.last.z)>=2 then actor.cycles+=1 end
                actor.shots+=1;actor.fled=false;actor.last=e
            elseif e.kind=="reveal" then actor.reveals+=1 end
        end
        table.clear(s.events)
        if full then
            if a.out or b.out or s.phase=="results" then break end
        elseif a.hp==0 or b.hp==0 then break end
    end
    local result
    if full then
        if a.receipt and a.receipt.won then result=1
        elseif b.receipt and b.receipt.won then result=-1
        else result=math.sign(b.deaths-a.deaths) end
    else
        result=if a.hp==0 and b.hp>0 then -1 elseif b.hp==0 and a.hp>0 then 1 else 0
    end
    u.close/=math.max(1,ticks);v.close=u.close
    return result,elapsed,u,v,a,b
end
B.seat,B.act,B.random=seat,act,random
return B
