-- Deterministic authoritative match. The same code runs under Luau CLI in tests.
local A
if game then A=require(game:GetService("ReplicatedStorage").Arena) else A=require("./Arena") end
local Sim={}
Sim.__index=Sim
local function dist(a,b) return A.dist(a.x-b.x,a.z-b.z) end
local function bounded(n) return type(n)=="number" and n==n and math.abs(n)<=1000000000000 end
local function walkable(a,b)
    return A.sight(a.x,a.z,b.x,b.z,A.radius)
end

-- Visibility graph built once from the same footprints as the rendered cover.
local corners={}
for _,b in A.cover do
    for _,sx in {-1,1} do
        for _,sz in {-1,1} do
            local x=b[1]+sx*(b[3]/2+A.radius+0.25)
            local z=b[2]+sz*(b[4]/2+A.radius+0.25)
            if A.clear(x,z,A.radius) then table.insert(corners,{x=x,z=z,edges={}}) end
        end
    end
end
for _,a in corners do
    for _,b in corners do
        if a~=b and walkable(a,b) then a.edges[b]=dist(a,b) end
    end
end
local function path(a,b)
    if walkable(a,b) then return {b} end
    local costs,prev,open={},{},{}
    for _,p in corners do
        if walkable(a,p) then costs[p]=dist(a,p); open[p]=true end
    end
    while next(open) do
        local best,score=nil,math.huge
        for p in open do
            local f=costs[p]+dist(p,b)
            if f<score then score=f; best=p end
        end
        if walkable(best,b) then
            local points={b}
            while best do table.insert(points,1,best); best=prev[best] end
            return points
        end
        open[best]=nil
        for p,d in best.edges do
            if costs[best]+d<(costs[p] or math.huge) then
                costs[p]=costs[best]+d
                prev[p]=best
                open[p]=true
            end
        end
    end
    return {}
end

function Sim.new()
    return setmetatable({people={},phase="waiting",time=0,untilTime=0,round=0,
        events={},zones={},loot={},result="",practice=false,closed=false},Sim)
end
function Sim:emit(kind,a,b,n,point)
    table.insert(self.events,{kind=kind,actor=a.id,other=if b then b.id else a.id,n=n or 0,
        x=a.x,z=a.z,u=(point or b or a).x,v=(point or b or a).z})
end
function Sim:spawn(p)
    local best,space=A.spawns[1],-1
    for _,s in A.spawns do
        local nearest=math.huge
        for _,q in self.people do
            if p~=q and q.hp>0 then nearest=math.min(nearest,A.dist(q.x-s[1],q.z-s[2])) end
        end
        if nearest>space then space=nearest;best=s end
    end
    p.x,p.z=best[1],best[2]
    p.dx,p.dz,p.fx,p.fz=0,0,if p.x>0 then -1 else 1,0
    p.venom=nil
    p.powerCarry,p.armorCarry=0,0
    p.interrupted=0
    p.wind,p.shield,p.ward,p.danger,p.extract,p.missed,p.found=nil,0,0,0,nil,0,0
    p.max=A.spec(p).hp+A.items[p.item].hp+(p.mods.life or 0)
    p.hp,p.streak,p.target,p.dead=p.max,0,0,0
    p.locked=false
    p.aim,p.nextAim=nil,nil
    p.follow,p.pending,p.buffer,p.routeAt,p.second=false,nil,nil,0,nil
    p.attack,p.cast,p.brain=0,0,self.time+0.3
    p.hide,p.rage,p.slow,p.stun,p.mute=0,0,0,0,0
    p.safe=if self.phase=="fight" then self.time+2 else 0
    p.cd,p.path,p.moving={0,0,0,0},{},false
end
function Sim:add(id,name,class,item,gear)
    local p={id=id,name=name,class=class,item=item,mods=A.stats(class,gear),kills=0,deaths=0,hp=0,bag={}}
    self.people[id]=p
    self:spawn(p)
    return p
end
function Sim:restart()
    self.round+=1
    self.closed=false
    self.portal,self.loot=nil,{}
    for _,site in A.chests do table.insert(self.loot,{x=site[1],z=site[2],item=site[3]}) end
    self.phase="ready"
    self.filled=false
    self.untilTime=self.time+A.readyTime
    self.zones,self.events,self.result={},{},''
    for _,p in self.people do p.hp=0 end
    local order={}
    for id in self.people do table.insert(order,id) end
    self.groupRound=#order>=3
    table.sort(order,function(a,b) return a>b end)
    for i,id in order do
        local p=self.people[id]
        p.kills,p.deaths,p.out,p.receipt,p.settled=0,0,nil,nil,nil
        self:spawn(p)
        -- Start the first duel at opposite ends of the same clear lane.
        if i<=2 then
            p.x,p.z=A.spawns[i][1],A.spawns[i][2]
            p.fx=if p.x>0 then -1 else 1
        end
    end
end
-- Additional chests roll once per round on the authoritative host.
function Sim:treasure()
    if self.treasureRound==self.round then return end
    self.treasureRound=self.round
    for _,site in {{-30,-9},{30,9},{-15,31},{15,-31},{-5,12},{5,-12}} do
        local item=A.drop(math.random(100),math.random(#A.kits))
        table.insert(self.loot,{x=site[1],z=site[2],item=item,hue=A.items[item].hue})
    end
end
function Sim:reconcile()
    local count,solo=0,nil
    for id,p in self.people do if id>0 then count+=1;solo=p end end
    if count==0 then
        self.people={};self.phase="waiting";self.zones={};self.practice=false;self.filled=false
        self.events={};self.result="";self.closed=false;self.portal=nil;self.loot={}
    elseif self.phase=="results" or self.closed or self.filled then return
    elseif count==1 then
        self.practice=true
        self.people[0]=nil
        self:add(0,"Rook · BOT",if solo.class=="Corsair" then "Gunslinger" else "Corsair",1)
        if self.phase~="fight" then self:restart() end
    elseif self.practice or self.phase=="waiting" then
        self.people[0]=nil
        self.practice=false
        for _,p in self.people do
            if p.target==0 then p.locked,p.follow=false,false end
            if p.aim==0 then p.pending,p.aim,p.buffer,p.nextAim=nil,nil,nil,nil end
        end
        self:restart()
        -- A practice-to-duel transition keeps carried loot and removes its source.
        for _,p in self.people do
            for _,item in p.bag do
                for j,box in self.loot do
                    if box.item==item then table.remove(self.loot,j);break end
                end
            end
        end
    end
end
function Sim:join(id,name,class,item,gear)
    if self.filled and self.phase~="results" then return false end
    if id==0 or not A.validGear(class,item) then return false end
    if self.phase=="results" then
        self.people={};self.phase="waiting";self.filled=false;self.practice=false;self.closed=false
    end
    if self.people[id] or self.closed then return false end
    self:add(id,name,class,item,gear)
    self:reconcile()
    local count=0
    for _ in self.people do count+=1 end
    self.groupRound=count>=3
    return true
end
local function cancel(p)
    p.locked,p.follow,p.target=false,false,0
    p.pending,p.buffer,p.aim,p.nextAim=nil,nil,nil,nil
    p.routeAt,p.dx,p.dz,p.path=0,0,0,{}
end
local function dropTarget(people,id)
    for _,p in people do
        if (p.locked and p.target==id) or p.aim==id or p.nextAim==id then cancel(p) end
    end
end
-- Fill only queued rounds. Bots use negative IDs and never receive inventory.
function Sim:fill()
    self.people[0]=nil
    local n=0
    for _ in self.people do n+=1 end
    for i=n+1,5 do
        local class=A.classes[(self.round+i-2)%#A.classes+1]
        self:add(-i,({"Kai","Reef","Mar","Sol","Ash"})[i].." · IA",class,1)
    end
    self.practice=false
    self:restart()
    self.filled=true
    self:treasure()
end
-- A portal belongs to the match. The test shortcut uses a nearby open tile.
function Sim:openPortal(p)
    if self.phase~="fight" then return false,"Esperá el inicio de la ronda" end
    if self.portal then return true end
    local x,z=0,10
    if p then
        x,z=p.x,p.z
        for j=0,7 do
            local a=math.pi*j/4
            local reach=if math.abs(p.x)>45 then 20 else 10
            local u,v=p.x+reach*math.cos(a),p.z+reach*math.sin(a)
            local clear=A.clear(u,v,3)
            for _,box in self.loot do
                if A.dist(u-box.x,v-box.z)<7 then clear=false;break end
            end
            if clear and A.sight(p.x,p.z,u,v,A.radius) then x,z=u,v;break end
        end
    end
    self.portal={x=x,z=z}
    return true
end
function Sim:bank(p,success)
    local eliminated=A.livesLeft(p)==0
    if p.out or (p.id<=0 and not eliminated) then return end
    self.closed=true
    p.receipt={won=success,eliminated=eliminated,items=if success then table.clone(p.bag) else {},kills=p.kills,
        lost=if success then 0 else #p.bag,deaths=p.deaths}
    p.out,p.hp,p.wind,p.extract,p.moving=true,0,nil,nil,false
    p.second,p.dead,p.hide=nil,0,0
    p.bag={}
    cancel(p)
    dropTarget(self.people,p.id)
    -- A lethal burn can resolve while the zone list is being iterated.
    -- The step removes abandoned zones after all damage has resolved.
end
function Sim:collect(p)
    if p.id<=0 or p.hp<=0 then return end
    for i=#self.loot,1,-1 do
        local box=self.loot[i]
        if dist(p,box)<=3.5 and A.sight(p.x,p.z,box.x,box.z) then
            table.insert(p.bag,box.item)
            table.remove(self.loot,i)
            p.found=self.time+1.4
        end
    end
    if self.portal and dist(p,self.portal)<=3.5 and not p.moving and not p.wind and not p.locked
        and p.stun<=self.time and p.danger<=self.time then
        p.extract=p.extract or self.time+A.channel
        if self.time>=p.extract then self:bank(p,true) end
    else p.extract=nil end
end
function Sim:remove(id)
    if not self.people[id] then return end
    local p=self.people[id]
    for _,item in p.bag do table.insert(self.loot,{x=p.x,z=p.z,item=item}) end
    self.people[id]=nil
    for i=#self.zones,1,-1 do if self.zones[i].owner==id then table.remove(self.zones,i) end end
    dropTarget(self.people,id)
    self:reconcile()
    self:checkEnd()
end
function Sim:visible(p,q)
    return q~=nil and q~=p and q.hp>0 and q.hide<=self.time
end
function Sim:nearest(p)
    local best,d=nil,math.huge
    for _,q in self.people do
        if self:visible(p,q) and dist(p,q)<d then d=dist(p,q);best=q end
    end
    return best
end
function Sim:target(p)
    if p.locked and self:visible(p,self.people[p.target]) then return self.people[p.target] end
    p.locked=false
    return nil
end
function Sim:hit(p,q,dmg)
    if q.hp<=0 or q.safe>self.time or p==q then return end
    -- Carry fractions so small bonuses still affect short, repeated attacks.
    local outgoing=dmg*(1+(p.mods.power or 0))+p.powerCarry
    local impact=math.round(outgoing)
    p.powerCarry=outgoing-impact
    local incoming=impact*(1-(q.mods.armor or 0))+q.armorCarry
    dmg=math.max(1,math.round(incoming))
    q.armorCarry=incoming-dmg
    q.danger,q.extract=self.time+0.55,nil
    if q.ward>self.time then
        local absorbed=math.min(q.shield,dmg)
        q.shield-=absorbed
        dmg-=absorbed
        if dmg<=0 then return end
    end
    q.hp=math.max(0,q.hp-dmg)
    q.hide=0
    self:emit("hit",p,q,dmg)
    if q.hp==0 then
        p.kills+=1
        -- Award on a lethal hit only, without reviving a dead damage source.
        local recovery=A.spec(p).recovery
        if recovery and p.hp>0 then p.hp=math.min(p.max,p.hp+recovery) end
        -- Stormcaller gets short protection against a third party in group rounds.
        if p.class=="Stormcaller" and p.hp>0 and self.groupRound then
            p.shield=math.max(if p.ward>self.time then p.shield else 0,18)
            p.ward=self.time+7
        end
        q.deaths+=1
        q.dead=self.time+3
        q.second,q.wind=nil,nil
        for _,item in q.bag do table.insert(self.loot,{x=q.x,z=q.z,item=item}) end
        self:emit("kill",p,q)
        if A.livesLeft(q)==0 then
            self:bank(q,false)
        else
            q.bag={}
            cancel(q)
            q.moving=false
            dropTarget(self.people,q.id)
        end
    end
end
-- Fire is an area test, independent of target selection or enemy visibility.
function Sim:firePulse(area,owner,damage)
    local t=self.time
    for _,victim in self.people do
        if victim==owner or victim.hp<=0 or victim.safe>t then continue end
        if not damage and victim.hide<=t then continue end
        if dist(victim,area)>area.radius or not A.sight(area.x,area.z,victim.x,victim.z) then continue end
        if victim.hide>t then
            victim.hide=0
            self:emit("reveal",owner,victim)
        end
        if damage then self:hit(owner,victim,damage) end
    end
end
-- The wind-up is real simulation time. Inputs can queue, but attacks and
-- movement cannot slip through the cast. Basic damage does not cancel it.
local function interrupt(p,t)
    if p.wind then
        if t then p.interrupted=t+0.85 end
        p.wind=nil
        p.cast=0
        p.pending,p.buffer,p.aim,p.nextAim=nil,nil,nil,nil
    end
end
function Sim:begin(p,i,q,x,z)
    local t=self.time
    local sk=A.spec(p).skills[i]
    p.interrupted,p.missed=0,0
    p.wind={i=i,start=t,finish=t+sk.wind,id=if q then q.id else nil,x=x,z=z}
    p.cast,p.safe,p.moving=p.wind.finish,0,false
    if q or x then p.hide=0 end
    return true,sk.name
end
function Sim:throwFlask(p,x,z)
    local t=self.time
    if p.class~="Gunslinger" then return false,"Clase incorrecta" end
    if self.phase~="fight" then return false,"Esperá el inicio de la ronda" end
    if p.stun>t then return false,"Aturdido" end
    if p.mute>t then return false,"Silencio" end
    if p.cd[4]>t then return false,A.spec(p).skills[4].name.." · recarga "..string.format("%.1f s",p.cd[4]-t) end
    if p.wind or p.cast>t then return false,"Terminá el ataque anterior" end
    local ok,reason=A.flaskSpot(p.x,p.z,x,z,A.spec(p).skills[4])
    if not ok then return false,reason end
    if A.dist(x-p.x,z-p.z)>0.001 then p.fx,p.fz=x-p.x,z-p.z end
    return self:begin(p,4,nil,x,z)
end
function Sim:skill(p,i,q)
    local t=self.time
    if self.phase~="fight" or p.hp<=0 or p.stun>t or p.mute>t or p.wind or p.cast>t or p.cd[i]>t then return false end
    local skill=A.spec(p).skills[i]
    if skill.ground then return false end
    if skill.range or (skill.aid and q) then
        if not self:visible(p,q) or q.safe>t or dist(p,q)>(skill.range or skill.aid) or not A.sight(p.x,p.z,q.x,q.z) then return false end
        p.fx,p.fz=q.x-p.x,q.z-p.z
    end
    return self:begin(p,i,q)
end
function Sim:release(p)
    local t,w=self.time,p.wind
    local i,q=w.i,self.people[w.id]
    local skill=A.spec(p).skills[i]
    p.wind=nil
    -- A small margin avoids breaking contact on a single network tick.
    if w.id then
        if not self:visible(p,q) or q.safe>t or dist(p,q)>(skill.range or skill.aid)+2 or not A.sight(p.x,p.z,q.x,q.z) then
            p.missed=t+0.7
            return
        end
        p.fx,p.fz=q.x-p.x,q.z-p.z
    end
    p.cd[i],p.cast=t+skill.time,t+0.12
    if skill.ground then
        local zone={x=w.x,z=w.z,owner=p.id,radius=skill.radius,nextTick=t+skill.interval,
            bow=A.spec(p)==A.Bow,interval=skill.interval,burn=skill.burn,
            expiry=t+skill.duration,remaining=skill.duration/skill.interval}
        table.insert(self.zones,zone)
        self:emit("skill",p,nil,i,zone)
        self:firePulse(zone,p,skill.damage)
        return
    end
    self:emit("skill",p,q,i)
    local bonus=0
    if p.class=="Corsair" then
        if i==1 then
            p.hide=t+2.4
            if p.follow then p.path={} end
            p.follow,p.locked=false,false
            dropTarget(self.people,p.id)
        elseif i==2 then
            q.stun=t+skill.stun
            interrupt(q,t)
            p.second={victim=q,t=t+0.16}
            p.cast=t+0.24
        elseif i==3 and p.rage>t then bonus=skill.bonus
        elseif i==4 then p.rage=t+skill.duration end
    elseif A.spec(p)==A.Bow then
        if i==1 then p.second={victim=q,t=t+.2,bow=true};p.cast=t+.27
        elseif i==2 then q.slow=t+2
        elseif i==3 then q.venom={owner=p.id,next=t+1,left=4} end
    elseif p.class=="Gunslinger" then
        if i==1 then q.slow=t+2
        elseif i==2 then q.mute=t+1.6;interrupt(q,t) end
    elseif p.class=="Stormcaller" then
        if i==1 then q.slow=t+2.4
        elseif i==2 then q.stun=t+0.75;interrupt(q,t)
        elseif i==3 and q.slow>t then bonus=8
        elseif i==4 then
            for _,v in self.people do
                if not self:visible(p,v) or v.safe>t or dist(p,v)>12 or not A.sight(p.x,p.z,v.x,v.z) then continue end
                local d=math.max(0.1,dist(p,v))
                local dx,dz=(v.x-p.x)/d,(v.z-p.z)/d
                for _=1,9 do
                    if not A.clear(v.x+dx,v.z+dz,A.radius) then break end
                    v.x+=dx;v.z+=dz
                end
                interrupt(v,t)
                self:hit(p,v,skill.impact)
            end
        end
    elseif p.class=="Tidekeeper" then
        local ally=q or p
        local aid=if p.mods.weapon=="Sacred Staff" then 5 else 0
        if i==1 then ally.hp=math.min(ally.max,ally.hp+aid+(if ally==p then 32 else 34))
        elseif i==2 then ally.ward=t+4;ally.shield=25+aid
        elseif i==3 then
            q.slow=t+1.6
            if A.execute(q) then bonus=20 end
        elseif i==4 then p.slow=0;p.rage=t+skill.duration end
    end
    if skill.damage then self:hit(p,q,skill.damage+bonus) end
end
-- A confirmed cast has its own target. Only explicit attack orders enable basics.
function Sim:request(p,i,id)
    local t=self.time
    local sk=A.spec(p).skills[i]
    if p.wind and p.wind.i==i then return false,"Ya estás preparando "..sk.name end
    if sk.ground then return false,sk.name.." necesita un punto en el piso" end
    if self.phase~="fight" then return false,"Esperá el inicio de la ronda" end
    if p.stun>t+0.25 then return false,"Aturdido · "..string.format("%.1f s",p.stun-t) end
    if p.mute>t+0.25 then return false,"Silencio · "..string.format("%.1f s",p.mute-t) end
    if p.cd[i]>t+0.25 then return false,sk.name.." · recarga "..string.format("%.1f s",p.cd[i]-t) end
    local q
    if sk.range or (sk.aid and id~=nil) then
        q=if bounded(id) then self.people[id] else nil
        if not self:visible(p,q) then return false,"Elegí un rival visible" end
    else id=nil end
    if p.pending then
        if i==p.pending or i==p.buffer then return false,"Habilidad en espera" end
        if p.buffer then return false,"Dos habilidades en espera · X cancela" end
        if q then p.hide=0 end
        p.buffer,p.nextAim=i,id
        return true,nil
    end
    if q then
        if sk.aid then p.locked,p.follow=false,false end
        p.hide=0
        if p.target~=id then p.locked,p.follow=false,false end
        p.path,p.routeAt={},0
    end
    if self:skill(p,i,q) then return true,sk.name end
    p.pending,p.aim,p.expires=i,id,t+7
    return true,nil
end

function Sim:pursue(p)
    local i=p.pending
    if i then
        local q=self.people[p.aim]
        if (p.aim and not self:visible(p,q)) or self.time>=p.expires then cancel(p);return end
        if self:skill(p,i,q) then
            if q then p.path={} end
            local nextSkill,nextAim=p.buffer,p.nextAim
            p.pending,p.aim,p.buffer,p.nextAim=nil,nil,nil,nil
            if nextSkill then self:request(p,nextSkill,nextAim) end
        end
    end
    local q=if p.aim then self.people[p.aim] elseif p.follow then self:target(p) else nil
    if not q or p.wind then return end
    local sk=A.spec(p).skills[p.pending]
    local range=if p.aim then sk.range or sk.aid else A.spec(p).range
    if dist(p,q)<=range-0.65 and A.sight(p.x,p.z,q.x,q.z) then
        p.path={}
        p.routeAt=0
    elseif self.time>=p.routeAt then
        p.routeAt=self.time+0.14
        p.path=path(p,{x=q.x,z=q.z})
    end
end

function Sim:basic(p)
    local t,base=self.time,A.spec(p)
    local q=self:target(p)
    if p.wind or not q or dist(p,q)>base.range or not A.sight(p.x,p.z,q.x,q.z) then return end
    p.fx,p.fz=q.x-p.x,q.z-p.z
    if self.phase~="fight" or p.stun>t or p.attack>t or p.cast>t or p.hide>t or q.safe>t then return end
    p.safe=0
    p.streak=(p.streak+1)%4
    local crit=p.streak==0
    p.attack=t+A.basicDelay(p,t)
    self:emit("swing",p,q,if crit then 1 else 0)
    self:hit(p,q,base.hit+(if crit then 7 else 0)-(if p.mute>t then 4 else 0))
end

function Sim:command(id,op,x,z)
    local p=self.people[id]
    if not p or p.hp==0 or self.phase=="results" then return end
    if op=="portal" then return self:openPortal(p)
    elseif op=="flask" then return self:throwFlask(p,x,z)
    elseif op=="go" and bounded(x) and bounded(z) then
        cancel(p)
        x,z=A.destination(x,z,p.x,p.z)
        if A.clear(x,z,A.radius) then p.path=path(p,{x=x,z=z}) end
        return true
    elseif op=="focus" then
        if x==false then interrupt(p);cancel(p);return true end
        local q=if bounded(x) then self.people[x] else nil
        if not self:visible(p,q) then return false,"Elegí un rival visible" end
        if p.class=="Corsair" and p.wind and p.wind.i==1 then interrupt(p) end
        cancel(p)
        p.hide,p.locked,p.follow,p.target=0,true,true,q.id
        -- An in-range click can land before a second click to retreat on the same tick.
        self:basic(p)
        return true
    elseif op=="skill" and bounded(x) and x>=1 and x<=4 and x%1==0 then
        return self:request(p,x,z)
    end
    return nil
end
function Sim:think(p)
    local q=self:nearest(p)
    local t=self.time
    p.brain=t+0.34
    p.dx,p.dz,p.path=0,0,{}
    if not q then return end
    p.locked,p.target=true,q.id
    local d=dist(p,q)
    local close=p.class=="Corsair"
    if d>(if close then 4.5 else 23) or not A.sight(p.x,p.z,q.x,q.z) then
        p.path=path(p,{x=q.x,z=q.z})
    elseif not close and d<11 and p.slow<=t then
        local m=math.max(1,d)
        p.dx,p.dz=(p.x-q.x)/m*0.58,(p.z-q.z)/m*0.58
    end
    if close then
        -- Practice the counter in solo play. Approach while hidden, without
        -- swinging or casting a second attack that would reveal the bot early.
        if p.hide>t then return end
        if d<17 and d>6 and p.cd[1]<=t and self:skill(p,1) then return end
        if d<7 then
            if not self:skill(p,2,q) then self:skill(p,4) end
        elseif d<20 then self:skill(p,3,q) end
    elseif p.class=="Tidekeeper" then
        if p.hp<=p.max-32 and self:skill(p,1) then return end
        if d<24 and p.hp<p.max and self:skill(p,2) then return end
        if not self:skill(p,3,q) and d<19 then self:skill(p,4) end
    elseif p.class=="Stormcaller" then
        if d<10 and self:skill(p,4) then return end
        if not self:skill(p,1,q) and not self:skill(p,3,q) then self:skill(p,2,q) end
    elseif d<29 then
        if not self:skill(p,1,q) and d<22 then self:skill(p,3,q) end
    end
end
function Sim:advance(p,dt)
    local t=self.time
    p.moving=false
    if p.out then return end
    if p.hp<=0 then
        if t>=p.dead then self:spawn(p);p.locked=false end
        return
    end
    if p.venom and t>=p.venom.next then
        local v=p.venom
        v.next+=1;v.left-=1
        local archer=self.people[v.owner]
        if not archer or archer.out or v.left==0 then p.venom=nil end
        if archer and not archer.out then
            self:hit(archer,p,5)
            if p.hp<=0 then return end
        end
    end
    if p.second and t>=p.second.t then
        local q,bow=p.second.victim,p.second.bow
        p.second=nil
        if self.people[q.id]==q and self:visible(p,q) and dist(p,q)<(if bow then 36 else 9) and A.sight(p.x,p.z,q.x,q.z) then
            if bow then self:emit("swing",p,q,0) end
            self:hit(p,q,10)
        end
    end
    if p.wind then
        if p.stun>t or p.mute>t then interrupt(p,t)
        elseif t+1e-7>=p.wind.finish then self:release(p)
        else return end
    end
    if p.stun>t then return end
    if p.id>0 then
        if p.follow or p.pending then self:pursue(p) end
    end
    if p.id<=0 and p.brain<=t then self:think(p) end
    if p.wind then return end
    local dx,dz=p.dx,p.dz
    local base=A.spec(p)
    local delta=(base.speed+A.items[p.item].speed+(p.mods.speed or 0))*dt*(if p.slow>t then 0.52 else 1)*(if p.rage>t then base.skills[4].haste or 1 else 1)
    if #p.path>0 then
        local goal=p.path[1]
        dx,dz=goal.x-p.x,goal.z-p.z
        local len=A.dist(dx,dz)
        if len<=delta then table.remove(p.path,1) end
        dx,dz=dx/math.max(len,delta),dz/math.max(len,delta)
    end
    if dx~=0 or dz~=0 then
        local x,z=p.x+dx*delta,p.z+dz*delta
        -- Keep the two weapon rigs from occupying the same point during a chase.
        for _,other in self.people do
            if self:visible(p,other) and other.safe<=t then
                local len=A.dist(x-other.x,z-other.z)
                if len<3.55 and len>0.001 and len<dist(p,other) then
                    local sep=math.min(3.55,dist(p,other))/len
                    x,z=other.x+(x-other.x)*sep,other.z+(z-other.z)*sep
                end
            end
        end
        if A.clear(x,z,A.radius) then p.x,p.z=x,z
        elseif A.clear(x,p.z,A.radius) then p.x=x
        elseif A.clear(p.x,z,A.radius) then p.z=z end
        p.moving=true
        p.fx,p.fz=dx,dz
    end
    self:basic(p)
end
function Sim:checkEnd()
    if self.phase~="fight" then return end
    local humans,remaining,extracted=0,0,false
    for _,p in self.people do
        if not p.out then
            remaining+=1
            if p.id>0 then humans+=1 end
        elseif p.receipt and p.receipt.won then extracted=true end
    end
    if humans>0 then
        -- The last survivor can bank their loot without waiting four minutes.
        if remaining==1 and self.closed and not self.portal then self:openPortal() end
        return
    end
    self.phase="results"
    self.result=if extracted then "Extracción completa" else "Sin vidas"
    self.zones={}
end
function Sim:step(dt)
    self.time+=dt
    if self.phase=="waiting" or self.phase=="results" then return end
    local t=self.time
    if t>=self.untilTime then
        if self.phase=="ready" then
            self.phase="fight";self.untilTime=t+A.seconds
        elseif self.phase=="fight" then
            self.phase="results";self.untilTime=t+A.resultsTime
            local top=-1
            for _,p in self.people do
                if p.kills>top then top=p.kills;self.result="Victoria · "..p.name
                elseif p.kills==top then self.result="Empate" end
                self:bank(p,false)
                p.moving=false
            end
            self.zones={}
        end
    end
    if self.phase~="fight" then return end
    if not self.portal and self.untilTime-t<=A.exitSeconds then self:openPortal() end
    for i=#self.zones,1,-1 do
        local area=self.zones[i]
        local owner=self.people[area.owner]
        if not owner or owner.out then table.remove(self.zones,i);continue end
        local burn=area.remaining>0 and t+1e-7>=area.nextTick
        if burn then
            area.nextTick+=area.interval
            area.remaining-=1
        end
        self:firePulse(area,owner,if burn then area.burn else nil)
        if t+1e-7>=area.expiry then table.remove(self.zones,i) end
    end
    for _,p in self.people do self:advance(p,dt) end
    -- Also catch entry and stealth on the same simulation tick, between burns.
    for _,zone in self.zones do
        local owner=self.people[zone.owner]
        if not owner.out then self:firePulse(zone,owner,nil) end
    end
    for _,p in self.people do self:collect(p) end
    if self.closed then
        for i=#self.zones,1,-1 do
            if self.people[self.zones[i].owner].out then table.remove(self.zones,i) end
        end
    end
    self:checkEnd()
end
return Sim
