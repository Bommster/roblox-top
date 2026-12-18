-- Permanent accessories are unlocks. Union on write makes retries idempotent.
local Inventory={}
function Inventory.read(A,data)
    local result={owned={1,2},class="Corsair",item=1}
    if type(data)~="table" then return result end
    for _,id in (if type(data.owned)=="table" then data.owned else {}) do
        if A.validGear("Corsair",id) and not table.find(result.owned,id) then table.insert(result.owned,id) end
    end
    table.sort(result.owned)
    if A.validGear(data.class,data.item) and table.find(result.owned,data.item) then
        result.class,result.item=data.class,data.item
    end
    result.last=data.last
    return result
end
function Inventory.settle(profile,p)
    local result=p.receipt
    if not result or p.settled then return false end
    p.settled=true
    profile.last=result
    if result.won then
        for _,id in result.items do
            if not table.find(profile.owned,id) then table.insert(profile.owned,id) end
        end
        table.sort(profile.owned)
    end
    return true
end
function Inventory.merge(A,profile,old)
    local nextData=Inventory.read(A,profile)
    for _,id in Inventory.read(A,old).owned do
        if not table.find(nextData.owned,id) then table.insert(nextData.owned,id) end
    end
    return nextData
end
return Inventory
