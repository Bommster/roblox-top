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
        events={},zones={},result="",practice=false},Sim)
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
    p.max=A[p.class].hp+A.items[p.item].hp
    p.hp,p.streak,p.target,p.dead=p.max,0,0,0
    p.locked=false
    p.aim,p.nextAim=nil,nil
    p.follow,p.pending,p.buffer,p.routeAt,p.second=false,nil,nil,0,nil
    p.attack,p.cast,p.brain=0,0,self.time+0.3
    p.hide,p.rage,p.slow,p.stun,p.mute=0,0,0,0,0
    p.safe=if self.phase=="fight" then self.time+2 else 0
    p.cd,p.path,p.moving={0,0,0,0},{},false
end
function Sim:add(id,name,class,item)
    local p={id=id,name=name,class=class,item=item,kills=0,deaths=0,hp=0}
    self.people[id]=p
    self:spawn(p)
    return p
end
function Sim:restart()
    self.round+=1
    self.phase="ready"
    self.untilTime=self.time+A.readyTime
    self.zones,self.events,self.result={},{},''
    for _,p in self.people do p.hp=0 end
    local order={}
    for id in self.people do table.insert(order,id) end
    table.sort(order,function(a,b) return a>b end)
    for i,id in order do
        local p=self.people[id]
        p.kills,p.deaths=0,0
        self:spawn(p)
        -- Start the first duel at opposite ends of the same clear lane.
        if i<=2 then
            p.x,p.z=A.spawns[i][1],A.spawns[i][2]
            p.fx=if p.x>0 then -1 else 1
        end
    end
end
function Sim:reconcile()
    local count,solo=0,nil
    for id,p in self.people do if id~=0 then count+=1;solo=p end end
    if count==0 then
        self.people={};self.phase="waiting";self.zones={};self.practice=false
        self.events={};self.result=""
    elseif count==1 then
        self.practice=true
        self.people[0]=nil
        self:add(0,"Rook · BOT",if solo.class=="Corsair" then "Gunslinger" else "Corsair",1)
        self:restart()
    elseif self.practice or self.phase=="waiting" then
        self.people[0]=nil
        self.practice=false
        self:restart()
    end
end
function Sim:join(id,name,class,item)
    if id==0 or (class~="Corsair" and class~="Gunslinger") or (item~=1 and item~=2) then return false end
    local p=self.people[id]
    if p and self.phase~="results" then return false end
    if p then
        p.class,p.item=class,item
        if self.practice then self.people[0].class=if class=="Corsair" then "Gunslinger" else "Corsair" end
        return true
    end
    self:add(id,name,class,item)
    self:reconcile()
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
function Sim:remove(id)
    if not self.people[id] then return end
    self.people[id]=nil
    for i=#self.zones,1,-1 do if self.zones[i].owner==id then table.remove(self.zones,i) end end
    dropTarget(self.people,id)
    self:reconcile()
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
    q.hp=math.max(0,q.hp-dmg)
    q.hide=0
    self:emit("hit",p,q,dmg)
    if q.hp==0 then
        p.kills+=1
        q.deaths+=1
        q.dead=self.time+3
        q.second=nil
        cancel(q)
        q.moving=false
        self:emit("kill",p,q)
        dropTarget(self.people,q.id)
    end
end
-- Fire is an area test, independent of target selection or enemy visibility.
local flask=A.Gunslinger.skills[4]
function Sim:firePulse(area,owner,damage)
    local t=self.time
    for _,victim in self.people do
        if victim==owner or victim.hp<=0 or victim.safe>t then continue end
        if not damage and victim.hide<=t then continue end
        if dist(victim,area)>flask.radius or not A.sight(area.x,area.z,victim.x,victim.z) then continue end
        if victim.hide>t then
            victim.hide=0
            self:emit("reveal",owner,victim)
        end
        if damage then self:hit(owner,victim,damage) end
    end
end
function Sim:throwFlask(p,x,z)
    local t=self.time
    if p.class~="Gunslinger" then return false,"Clase incorrecta" end
    if self.phase~="fight" then return false,"Esperá el inicio de la ronda" end
    if p.stun>t then return false,"Aturdido" end
    if p.mute>t then return false,"Silencio" end
    if p.cd[4]>t then return false,"Fire Flask · recarga "..string.format("%.1f s",p.cd[4]-t) end
    if p.cast>t then return false,"Terminá el ataque anterior" end
    local ok,reason=A.flaskSpot(p.x,p.z,x,z)
    if not ok then return false,reason end
    local zone={x=x,z=z,owner=p.id,radius=flask.radius,nextTick=t+flask.interval,expiry=t+flask.duration,remaining=flask.duration/flask.interval}
    if A.dist(x-p.x,z-p.z)>0.001 then p.fx,p.fz=x-p.x,z-p.z end
    p.cd[4],p.cast,p.safe=t+flask.time,t+0.24,0
    table.insert(self.zones,zone)
    self:emit("skill",p,nil,4,zone)
    self:firePulse(zone,p,flask.damage)
    return true,flask.name
end
function Sim:skill(p,i,q)
    local t=self.time
    if self.phase~="fight" or p.hp<=0 or p.stun>t or p.mute>t or p.cast>t or p.cd[i]>t then return false end
    local skill=A[p.class].skills[i]
    if skill.ground then return false end
    if skill.range then
        if not self:visible(p,q) or q.safe>t or dist(p,q)>skill.range or not A.sight(p.x,p.z,q.x,q.z) then return false end
        p.fx,p.fz=q.x-p.x,q.z-p.z
    end
    p.cd[i],p.cast,p.safe=t+skill.time,t+0.24,0
    if skill.range then p.hide=0 end
    self:emit("skill",p,q,i)
    if p.class=="Corsair" then
        if i==1 then
            p.hide=t+2.4
            if p.follow then p.path={} end
            p.follow,p.locked=false,false
            dropTarget(self.people,p.id)
        elseif i==2 then
            q.stun=t+0.85
            p.second={victim=q,t=t+0.16}
            p.cast=t+0.31
        elseif i==4 then p.rage=t+4 end
    elseif i==1 then q.slow=t+2
    elseif i==2 then q.mute=t+1.6
    end
    if skill.damage then
        local bonus=if p.class=="Corsair" and i==3 and p.rage>t then 9 else 0
        self:hit(p,q,skill.damage+bonus)
    end
    return true
end
-- A confirmed cast has its own target. Only explicit attack orders enable basics.
function Sim:request(p,i,id)
    local t=self.time
    local sk=A[p.class].skills[i]
    if sk.ground then return false,"Fire Flask necesita un punto en el piso" end
    if self.phase~="fight" then return false,"Esperá el inicio de la ronda" end
    if p.stun>t+0.25 then return false,"Aturdido · "..string.format("%.1f s",p.stun-t) end
    if p.mute>t+0.25 then return false,"Silencio · "..string.format("%.1f s",p.mute-t) end
    if p.cd[i]>t+0.25 then return false,sk.name.." · recarga "..string.format("%.1f s",p.cd[i]-t) end
    local q
    if sk.range then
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
    if not q then return end
    local range=if p.aim then A[p.class].skills[p.pending].range else A[p.class].range
    if dist(p,q)<=range-0.65 and A.sight(p.x,p.z,q.x,q.z) then
        p.path={}
        p.routeAt=0
    elseif self.time>=p.routeAt then
        p.routeAt=self.time+0.14
        p.path=path(p,{x=q.x,z=q.z})
    end
end

function Sim:basic(p)
    local t,base=self.time,A[p.class]
    local q=self:target(p)
    if not q or dist(p,q)>base.range or not A.sight(p.x,p.z,q.x,q.z) then return end
    p.fx,p.fz=q.x-p.x,q.z-p.z
    if self.phase~="fight" or p.stun>t or p.attack>t or p.cast>t or p.hide>t or q.safe>t then return end
    p.safe=0
    p.streak=(p.streak+1)%4
    local crit=p.streak==0
    p.attack=t+base.delay*(if p.rage>t then 0.58 else 1)
    self:emit("swing",p,q,if crit then 1 else 0)
    self:hit(p,q,base.hit+(if crit then 7 else 0)-(if p.mute>t then 4 else 0))
end

function Sim:command(id,op,x,z)
    local p=self.people[id]
    if not p or p.hp==0 or self.phase=="results" then return end
    if op=="flask" then return self:throwFlask(p,x,z)
    elseif op=="go" and bounded(x) and bounded(z) then
        cancel(p)
        x,z=A.destination(x,z,p.x,p.z)
        if A.clear(x,z,A.radius) then p.path=path(p,{x=x,z=z}) end
        return true
    elseif op=="focus" then
        if x==false then cancel(p);return true end
        local q=if bounded(x) then self.people[x] else nil
        if not self:visible(p,q) then return false,"Elegí un rival visible" end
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
    elseif d<29 then
        if not self:skill(p,1,q) and d<22 then self:skill(p,3,q) end
    end
end
function Sim:advance(p,dt)
    local t=self.time
    p.moving=false
    if p.hp<=0 then
        if t>=p.dead then self:spawn(p);p.locked=false end
        return
    end
    if p.second and t>=p.second.t then
        local q=p.second.victim
        p.second=nil
        if self.people[q.id]==q and self:visible(p,q) and dist(p,q)<9 and A.sight(p.x,p.z,q.x,q.z) then
            self:hit(p,q,10)
        end
    end
    if p.stun>t then return end
    if p.id~=0 then
        if p.follow or p.pending then self:pursue(p) end
    end
    if p.id==0 and p.brain<=t then self:think(p) end
    local dx,dz=p.dx,p.dz
    local base=A[p.class]
    local delta=(base.speed+A.items[p.item].speed)*dt*(if p.slow>t then 0.52 else 1)*(if p.rage>t then 1.22 else 1)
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
function Sim:step(dt)
    self.time+=dt
    if self.phase=="waiting" then return end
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
                p.moving=false
            end
            self.zones={}
        elseif self.phase=="results" then self:restart() end
    end
    if self.phase~="fight" then return end
    for i=#self.zones,1,-1 do
        local area=self.zones[i]
        local owner=self.people[area.owner]
        if not owner then table.remove(self.zones,i);continue end
        local burn=area.remaining>0 and t+1e-7>=area.nextTick
        if burn then
            area.nextTick+=flask.interval
            area.remaining-=1
        end
        self:firePulse(area,owner,if burn then flask.burn else nil)
        if t+1e-7>=area.expiry then table.remove(self.zones,i) end
    end
    for _,p in self.people do self:advance(p,dt) end
    -- Also catch entry and stealth on the same simulation tick, between burns.
    for _,zone in self.zones do self:firePulse(zone,self.people[zone.owner],nil) end
end
return Sim
