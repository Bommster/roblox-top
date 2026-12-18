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
function Sim:emit(kind,a,b,n)
    table.insert(self.events,{kind=kind,actor=a.id,other=if b then b.id else 0,n=n or 0,
        x=a.x,z=a.z,u=if b then b.x else a.x,v=if b then b.z else a.z})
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
function Sim:remove(id)
    if not self.people[id] then return end
    self.people[id]=nil
    for i=#self.zones,1,-1 do if self.zones[i].owner==id then table.remove(self.zones,i) end end
    for _,p in self.people do if p.target==id then p.target=0;p.locked=false end end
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
        q.moving=false
        self:emit("kill",p,q)
        for _,a in self.people do
            if a.target==q.id then a.locked=false end
        end
    end
end
function Sim:skill(p,i)
    local t=self.time
    if self.phase~="fight" or p.hp<=0 or p.stun>t or p.mute>t or p.cast>t or p.cd[i]>t then return false end
    local skill=A[p.class].skills[i]
    local q=self:target(p)
    if skill.range then
        if not q then q=self:nearest(p) end
        if not q or q.safe>t or dist(p,q)>skill.range or not A.sight(p.x,p.z,q.x,q.z) then return false end
        p.target,p.locked=q.id,true
        p.fx,p.fz=q.x-p.x,q.z-p.z
    end
    p.cd[i],p.cast,p.safe=t+skill.time,t+0.24,0
    if skill.range then p.hide=0 end
    self:emit("skill",p,q,i)
    if p.class=="Corsair" then
        if i==1 then
            p.hide=t+2.4
            for _,a in self.people do if a.target==p.id then a.locked=false end end
        elseif i==2 then q.stun=t+0.85
        elseif i==4 then p.rage=t+4 end
    elseif i==1 then q.slow=t+2
    elseif i==2 then q.mute=t+1.6
    elseif i==4 then
        table.insert(self.zones,{x=q.x,z=q.z,owner=p.id,nextTick=t+0.5,expiry=t+3.05})
    end
    if skill.damage then self:hit(p,q,skill.damage) end
    return true
end
function Sim:command(id,op,x,z)
    local p=self.people[id]
    if not p or p.hp==0 or self.phase=="results" then return end
    if op=="move" and bounded(x) and bounded(z) then
        local len=math.max(1,A.dist(x,z))
        p.dx,p.dz=x/len,z/len
        p.path={}
        p.inputExpiry=self.time+0.6
    elseif op=="go" and bounded(x) and bounded(z) and A.clear(x,z,A.radius) then
        p.dx,p.dz=0,0
        p.path=path(p,{x=x,z=z})
    elseif op=="focus" then
        local q=if x=="nearest" then self:nearest(p) elseif bounded(x) then self.people[x] else nil
        p.locked=self:visible(p,q)
        if p.locked then p.target=q.id end
    elseif op=="skill" and bounded(x) and x>=1 and x<=4 and x%1==0 then
        return self:skill(p,x)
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
        if d<7 then
            if not self:skill(p,2) then self:skill(p,4) end
        elseif d<20 then self:skill(p,3) end
    elseif d<29 then
        if not self:skill(p,1) and d<22 then self:skill(p,3) end
    end
end
function Sim:advance(p,dt)
    local t=self.time
    p.moving=false
    if p.hp<=0 then
        if t>=p.dead then self:spawn(p);p.locked=false end
        return
    end
    if p.stun>t then return end
    if p.id==0 and p.brain<=t then self:think(p) end
    local dx,dz=p.dx,p.dz
    if p.id~=0 and t>(p.inputExpiry or 0) then dx,dz=0,0 end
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
        if A.clear(x,z,A.radius) then p.x,p.z=x,z
        elseif A.clear(x,p.z,A.radius) then p.x=x
        elseif A.clear(p.x,z,A.radius) then p.z=z end
        p.moving=true
        p.fx,p.fz=dx,dz
    end
    local q=self:target(p)
    if q and dist(p,q)<=base.range and A.sight(p.x,p.z,q.x,q.z) then
        p.fx,p.fz=q.x-p.x,q.z-p.z
        if t>=p.attack and t>=p.cast and t>=p.hide and q.safe<=t then
            p.safe=0
            p.streak=(p.streak+1)%4
            local crit=p.streak==0
            p.attack=t+base.delay*(if p.rage>t then 0.58 else 1)
            self:emit("swing",p,q,if crit then 1 else 0)
            self:hit(p,q,if crit then base.hit+7 else base.hit)
        end
    end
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
        if not owner or t>area.expiry then table.remove(self.zones,i)
        elseif t>=area.nextTick then
            area.nextTick+=0.5
            for _,p in self.people do
                if dist(p,area)<=6 and A.sight(p.x,p.z,area.x,area.z) then self:hit(owner,p,6) end
            end
        end
    end
    for _,p in self.people do self:advance(p,dt) end
end
return Sim
