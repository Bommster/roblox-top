-- Usage: luau --codegen -O2 tests/league.luau -a 120 10000 duel
local A=require("../src/Arena")
local B=require("./sparring")
local args={...}
local size,first,mode=tonumber(args[1]) or 120,tonumber(args[2]) or 10000,args[3] or "duel"
assert(size>0 and size%1==0 and first>=0 and first%1==0,"Use a positive sample size and a nonnegative integer seed")
assert(mode=="duel" or mode=="run" or mode=="kite","Choose duel, run, or kite")
print("mode left right strategy wins ties losses score% seconds basics cycles melee% reveals spawn/cover/near/mid/far")
local function duel(i,j,kind,move)
    local left,right=A.classes[i],A.classes[j]
    local wins,losses,ties,time,close,shots,cycles,reveals=0,0,0,0,0,0,0,0
    local lanes={{0,0},{0,0},{0,0},{0,0},{0,0}}
    local flip=if kind=="rook" then 0 else 1
    for seed=first,first+size-1 do
        for side=0,flip do
            local a,b=left,right
            if side==1 then a,b=b,a end
            local result,dt,u,v=B.play(a,b,seed,kind,move)
            if side==1 then result=-result;u,v=v,u end
            local lane=lanes[(seed*11731+73)%5+1]
            lane[1]+=(1+result)/2;lane[2]+=1
            if result==1 then wins+=1 elseif result==-1 then losses+=1 else ties+=1 end
            close+=u.close
            shots+=u.shots
            cycles+=u.cycles
            reveals+=u.reveals
            time+=dt
        end
    end
    local n=wins+ties+losses
    local detail={}
    if kind=="duel" then
        for _,l in lanes do table.insert(detail,math.round(100*l[1]/math.max(l[2],1))) end
    end
    print(string.format("%s %s %s %s %d %d %d %.2f %.2f %.2f %.2f %.2f %.2f %s",kind,left,right,
        if move==nil then "mixed" elseif move then "kite" else "hold",wins,ties,losses,100*(wins+ties/2)/n,time/n,shots/n,cycles/n,100*close/n,reveals/n,table.concat(detail,"/")))
end
if mode=="kite" then
    for _,kind in {"duel","rook"} do
        duel(2,1,kind,false)
        duel(2,1,kind,true)
    end
else
    for i=1,#A.classes do
        for j=i+1,#A.classes do duel(i,j,mode,nil) end
    end
end
