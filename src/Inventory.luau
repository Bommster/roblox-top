-- Server-owned backpack. Starter gear is bound and never consumes space.
local I={}
local function touch(p)
    p.rev+=1
end
function I.grant(p,id)
    if #p.pack>=80 then return false end
    p.seq+=1
    local uid=p.owner.."."..p.seq
    table.insert(p.pack,{uid=uid,def=id})
    if id<=6 and not table.find(p.owned,id) then table.insert(p.owned,id) end
    return uid
end
function I.remove(p,index)
    local v=table.remove(p.pack,index)
    if v.def<=6 then
        for _,r in p.pack do if r.def==v.def then return v end end
        local k=table.find(p.owned,v.def)
        if k then table.remove(p.owned,k) end
    end
    return v
end
function I.read(A,data,owner)
    data=if type(data)=="table" then data else {}
    local p={version=2,owner=owner or data.owner or "local",pack={},sets={},owned={1,2},class="Corsair",item=1,
        gold=math.max(0,math.floor(tonumber(data.gold) or 120)),seq=tonumber(data.seq) or 0,
        rev=tonumber(data.rev) or 0,last=data.last}
    if type(data.pack)=="table" then
        for _,v in data.pack do
            if type(v)=="table" and type(v.uid)=="string" and v.uid:sub(1,1)~="@" and A.items[v.def] and not A.get(p,v.uid) then
                table.insert(p.pack,{uid=v.uid,def=v.def})
                if v.def<=6 and not table.find(p.owned,v.def) then table.insert(p.owned,v.def) end
            end
        end
    elseif type(data.owned)=="table" then
        for _,id in data.owned do
            if A.validGear("Corsair",id) and not table.find(p.owned,id) then I.grant(p,id) end
        end
    end
    for _,class in A.classes do
        p.sets[class]={}
        local old=type(data.sets)=="table" and data.sets[class]
        if type(old)=="table" then
            for _,slot in A.slots do
                local id=A.get(p,old[slot])
                local d=id and A.items[id]
                if d and d.slot==slot and (not d.class or d.class==class) then p.sets[class][slot]=old[slot] end
            end
        end
    end
    if A.validGear(data.class,data.item) and table.find(p.owned,data.item) then
        p.class=data.class
        I.accessory(A,p,data.class,data.item)
    end
    return p
end
function I.accessory(A,p,class,id)
    if not A.validGear(class,id) then return false end
    local _,current=A.equipped(p,class,"Accessory")
    local uid=if id<=2 then "@"..id else nil
    for _,v in p.pack do if v.def==id then uid=v.uid;if current==uid then break end end end
    if not uid then return false end
    p.class,p.item=class,id
    p.sets[class].Accessory=uid
    return true
end
function I.select(A,p,class,uid)
    if not table.find(A.classes,class) then return false end
    if uid~=nil then
        local id=A.get(p,uid)
        local d=id and A.items[id]
        if not d or (d.class and d.class~=class) then return false end
        p.sets[class][d.slot]=uid
    end
    p.class=class
    p.item=A.equipped(p,class,"Accessory")
    touch(p)
    return true
end
function I.settle(profile,p,A)
    local result=p.receipt
    if not result or p.settled then return false end
    p.settled=true
    profile.last=result
    result.gold=0
    if result.won then
        result.gold=20+math.min(10,result.kills or 0)*5+#result.items*8
        for _,id in result.items do
            if not I.grant(profile,id) then
                result.overflow=(result.overflow or 0)+1
                result.gold+=if A then A.sell(id) else 0
            end
        end
        profile.gold+=result.gold
    end
    touch(profile)
    return true
end
function I.merge(A,profile,old)
    local nextData=I.read(A,profile)
    -- Only v1 unlocks can be merged. A union of v2 backpacks would restore sold items.
    if old and not old.pack and type(old.owned)=="table" then
        for _,id in old.owned do
            if A.validGear("Corsair",id) and not table.find(nextData.owned,id) then I.grant(nextData,id) end
        end
    end
    return nextData
end
return I
