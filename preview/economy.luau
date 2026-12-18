-- Two offline endpoints. Execute the same inventory checks and confirmation
-- state machine as the Roblox server. The host holds both until commit.
local function localMarket(A,I,create)
    local market=create(A,I,function()return true end)
    local users={}
    local function parse(id,encoded)
        local parts=encoded:split(";")
        local p=I.read(A,nil,tostring(id))
        p.gold=tonumber(parts[1])
        for _,v in parts[2]:split(",") do
            if v=="" then continue end
            local uid,def,worn=unpack(v:split(":"))
            if not A.items[tonumber(def)] then continue end
            table.insert(p.pack,{uid=uid,def=tonumber(def)})
            if worn=="1" then p.sets.Corsair[uid]=uid end
        end
        users[id]={id=id,name=tostring(id),profile=p}
    end
    local function result(u)
        local out={}
        for _,item in u.profile.pack do table.insert(out,item.uid..":"..item.def) end
        return u.profile.gold..";"..table.concat(out,",")
    end
    local function view(u,t)
        local tr=market.view(u,t)
        if not tr then return "" end
        local m=tr.mine
        return table.concat({tr.rev,if tr.open then 1 else 0,m.def or 0,m.gold,if m.locked then 1 else 0,if m.confirmed then 1 else 0,tr.expires},",")
    end
    return function(id,op,version,uid,gold,t,left,right)
        if op=="init" then
            parse(1,left);parse(2,right)
            market.handle(users[1],"invite",2,nil,users,t)
        else
            market.handle(users[id],op,version,{uid=uid,gold=gold},users,t)
        end
        return view(users[1],t),view(users[2],t),users[1].notice or "",result(users[1]),result(users[2])
    end
end
