-- Swap sides under each seed. Equal rarity and accessories; vary weapon families.
local A=require("../src/Arena")
local B=require("./sparring")
local args={...}
local n,start=tonumber(args[1]) or 120,tonumber(args[2]) or 91000
local wins,total={},{}
for i=1,8 do wins[i]=0;total[i]=0 end
local function gear(i)
    local class=A.kits[i][2]
    local g=A.loadout({},class)
    g.Weapon=7+(i-1)*6
    return g
end
for i=1,7 do
    for j=i+1,8 do
        local x,y=A.kits[i],A.kits[j]
        local a,b=gear(i),gear(j)
        local points=0
        for seed=start,start+n-1 do
            local first=B.play(x[2],y[2],seed,"duel",nil,nil,a,b)
            local second=B.play(y[2],x[2],seed,"duel",nil,nil,b,a)
            points+=1+(first-second)/2
        end
        if args[3] then print(x[1],y[1],math.round(points*50/n)) end
        wins[i]+=points;total[i]+=2*n
        wins[j]+=2*n-points;total[j]+=2*n
    end
end
for i=1,8 do print(A.kits[i][1],wins[i],total[i],math.round(1000*wins[i]/total[i])/10) end
