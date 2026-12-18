-- All amounts are whole, earned coins. Only the two participants see offers.
-- No yielding between the final validation and both inventory updates.
return function(A,I,available)
    local M,serial={},0
    local function revision()
        serial+=1
        return serial
    end
    local function note(u,msg,t)
        u.notice=msg;u.noticeEnd=t+4
    end
    local function valid(p,uid,coins)
        if type(coins)~="number" or coins%1~=0 or coins<0 or coins>p.gold then return false end
        if uid=="" then return true end
        local _,index=A.get(p,uid)
        return index~=nil and not A.worn(p,uid)
    end
    local function peer(tr,u)
        return if tr.a==u then tr.b else tr.a
    end
    local function close(tr,t,why)
        for _,u in {tr.a,tr.b} do
            u.trade=nil
            note(u,why,t)
        end
    end
    function M.cancel(u,t)
        if u.trade then close(u.trade,t,"Intercambio cancelado") end
    end
    function M.view(u,t)
        local tr=u.trade
        if not tr then return nil end
        if t>=tr.expires then close(tr,t,"Oferta vencida");return nil end
        local other=peer(tr,u)
        local function offer(w)
            local o=tr[w]
            return {def=A.get(w.profile,o.uid),uid=if w==u then o.uid else nil,
                gold=o.gold,locked=o.locked,confirmed=o.confirmed}
        end
        return {peer=other.name,session=tr.session,rev=tr.rev,open=tr.open,incoming=tr.b==u,
            mine=offer(u),theirs=offer(other),expires=tr.expires}
    end
    local function commit(tr,t)
        local a,b=tr.a,tr.b
        local pa,pb=a.profile,b.profile
        for _,u in {a,b} do
            local o=tr[u]
            local other=peer(tr,u)
            if not available(u) or not valid(u.profile,o.uid,o.gold) or
                (o.uid~="" and (A.get(other.profile,o.uid) or
                (#other.profile.pack>=A.capacity and tr[other].uid==""))) then
                close(tr,t,"No se pudo validar el intercambio o falta espacio");return
            end
        end
        local function take(p,uid)
            local _,index=A.get(p,uid)
            if index then return I.remove(p,index) end
        end
        local x,y=take(pa,tr[a].uid),take(pb,tr[b].uid)
        local function receive(u,v)
            local p=u.profile
            if v then
                table.insert(p.pack,v)
                if v.def<=6 and not table.find(p.owned,v.def) then table.insert(p.owned,v.def) end
            end
            p.gold+=tr[peer(tr,u)].gold-tr[u].gold
            p.rev+=1;u.changed=true
        end
        receive(a,y);receive(b,x)
        close(tr,t,"Intercambio completado")
    end
    function M.handle(u,op,x,z,users,t)
        M.view(u,t)
        local tr=u.trade
        local p=u.profile
        if op=="cancel" then M.cancel(u,t);return end
        if not available(u) then note(u,"Volvé al muelle y salí de la cola",t);return end
        if not tr and op=="buy" then
            local d=if type(x)=="number" and x%1==0 then A.items[x] else nil
            if not d or d.slot=="Accessory" or d.rank<2 or d.rank>3 or z~=p.rev then return end
            local cost=A.price(x)
            if p.gold<cost then note(u,"Falta oro",t);return end
            if not I.grant(p,x) then note(u,"Inventario lleno",t);return end
            p.gold-=cost;p.rev+=1;u.changed=true
            note(u,d.name.."   ·   −"..cost.." oro",t)
        elseif not tr and op=="sell" then
            local id,i=A.get(p,x)
            if not i or z~=p.rev or not valid(p,x,0) then note(u,"Primero desequipá la pieza de todas las clases",t);return end
            I.remove(p,i);p.gold+=A.sell(id);p.rev+=1;u.changed=true
            note(u,"Venta   ·   +"..A.sell(id).." oro",t)
        elseif not tr and op=="invite" then
            -- Unpublished Studio servers keep both profiles in the same session.
            -- Never split a trade across independent persistent DataStore writes.
            if u.online then note(u,"Comercio disponible en la prueba local sin nube",t);return end
            for _,v in users do
                if v.id==x and v~=u and not v.online and not v.trade and available(v) then
                    local session=revision()
                    local pair={a=u,b=v,session=session,rev=session,expires=t+25}
                    for _,w in {u,v} do
                        pair[w]={uid="",gold=0}
                        w.trade=pair
                    end
                    return
                end
            end
            note(u,"Jugador no disponible",t)
        elseif tr and tr.open and op=="edit" and x==tr.session then
            -- Combine clicks against the current offer even before the next snapshot.
            -- Only edits use the session ID. Both approvals require the exact revision.
            local mine,theirs=tr[u],tr[peer(tr,u)]
            local uid,gold=mine.uid,mine.gold
            if z==5 or z==-5 then
                gold=math.clamp(gold+z,0,p.gold)
            elseif type(z)=="string" then
                uid=z
            else
                return
            end
            if not valid(p,uid,gold) then note(u,"Oferta inválida",t);return end
            if mine.uid==uid and mine.gold==gold then return end
            mine.uid,mine.gold=uid,gold
            mine.locked,theirs.locked,mine.confirmed,theirs.confirmed=false,false,false,false
            tr.rev=revision()
        elseif tr and x==tr.rev then
            if not tr.open then
                if op=="accept" and u==tr.b then tr.open=true;tr.rev=revision();tr.expires=t+90 end
                return
            end
            local mine,theirs=tr[u],tr[peer(tr,u)]
            if op=="lock" then
                if mine.uid=="" and theirs.uid=="" and mine.gold+theirs.gold==0 then note(u,"Agregá una pieza u oro",t);return end
                mine.locked=true
            elseif op=="confirm" and mine.locked and theirs.locked then
                mine.confirmed=true
                if theirs.confirmed then commit(tr,t) end
            end
        end
    end
    return M
end
