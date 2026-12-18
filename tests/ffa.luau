-- Rotate five seats including a duplicate class. Compare nearest vs wounded priorities.
local A=require("../src/Arena")
local Sim=require("../src/Simulation")
local B=require("./sparring")
local random,act,seat,dist=B.random,B.act,B.seat,A.dist

local args={...}
local start=tonumber(args[1]) or 1
for mode=1,2 do
 local counts={}
 for _,class in A.classes do counts[class]={n=0,k=0,d=0,zero=0,survive=0,first=0} end
 local total,finished=0,0
 for seed=start,start+14 do
 for extra=1,4 do
  local rng=random(seed*239487+extra*37109)
  local cls=table.clone(A.classes);table.insert(cls,A.classes[extra])
  for i=5,2,-1 do local k=1+math.floor(rng()*i);cls[i],cls[k]=cls[k],cls[i] end
  for offset=0,4 do
   total+=1
   local s=Sim.new()
   local bots={}
   local gear=(seed*4+extra)%6+1
   for i=1,5 do
    bots[i]=seat(seed*17302+i*803+extra*31)
    assert(s:join(i,"npc"..i,cls[(i+offset-1)%5+1],gear))
   end
   while s.phase=="ready" do s:step(A.tick) end
   local first=false
   for n=1,math.ceil(A.seconds/A.tick) do
    for i=1,5 do
     local p=s.people[i]
     local bot=bots[i]
     if p.hp>0 and not p.out and n>=bot.next then
      local target,score=nil,math.huge
      for j,q in s.people do
       if s:visible(p,q) and not q.out then
        local d=dist(p.x-q.x,p.z-q.z)
        local val=d+(if q.safe>s.time then 35 else 0)+(if not A.sight(p.x,p.z,q.x,q.z) then 12 else 0)
        if mode==2 and d<33 then val-=22*(1-q.hp/q.max) end
        if bot.prev==q.id then val-=4 end
        if val<score then target,score=q,val end
       end
      end
      if target then
       bot.prev=target.id
       act(s,p,target,bot,n)
      elseif bot.prev then act(s,p,s.people[bot.prev],bot,n) end
     end
    end
    s:step(A.tick)
    if not first then
     for _,e in s.events do
      if e.kind=="kill" then counts[s.people[e.actor].class].first+=1;first=true;break end
     end
    end
    table.clear(s.events)
    local remaining=0
    for _,p in s.people do if p.deaths<A.lives and not p.out then remaining+=1 end end
    if remaining<=1 then finished+=1;break end
    if s.phase=="results" then break end
   end
   for _,p in s.people do
    local r=counts[p.class];r.n+=1;r.k+=p.kills;r.d+=p.deaths
    if p.kills==0 then r.zero+=1 end
    if p.deaths<A.lives then r.survive+=1 end
   end
  end
 end end
 print("mode, total, finished",mode,total,finished)
 print("class n kills deaths noKill survive first avgKills K/D")
 for name,r in counts do print(name,r.n,r.k,r.d,r.zero,r.survive,r.first,r.k/r.n,r.k/r.d) end
end
