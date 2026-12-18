-- Local solo test driver. The production simulation and Arena load before this function.
local function buildPractice(A,Sim)
    local s=Sim.new()
    local function gear(encoded)
        if not encoded or encoded=="" then return nil end
        local out={}
        local ids=encoded:split(",")
        for i,slot in A.slots do out[slot]=tonumber(ids[i]) end
        return out
    end
    local function style(p) return if A.spec(p)==A.Bow then "Bow" else p.class end
    local views={}
    local function pose(visuals,id,t,p)
        return table.concat({visuals:pose(id,t,p.wind,style(p))},",")
    end
    local function pack(p)
        local a=if p then p else {x=-25,z=0,fx=1,fz=0,hp=0,max=1,kills=0,dead=0,
            moving=false,stun=0,mute=0,rage=0,hide=0,safe=0,slow=0,cd={0,0,0,0}}
        return table.concat({a.x,a.z,a.fx,a.fz,a.hp,a.max,a.kills,a.dead,if a.moving then 1 else 0,
            a.stun,a.mute,a.rage,a.hide,a.safe,a.slow,a.cd[1],a.cd[2],a.cd[3],a.cd[4],
            if a.wind then a.wind.i else 0,if a.wind then a.wind.start else 0,if a.wind then a.wind.finish else 0,
            if a.ward and a.ward>s.time then a.shield else 0,a.extract or 0,a.missed or 0,a.found or 0,a.interrupted or 0},",")
    end
    local left=0
    local wasHidden={}
    -- In local PvP player one owns the simulation. Filter each view before
    -- sending it to the other window, with local id 1 and opponent id 0.
    local guestMessage,guestX,guestZ
    return function(dt,action,x,z,id,rivalClass,rivalItem,remote,u,v,leftGear,rightGear)
        id=id or 1
        local message=""
        local gx,gz=0,0
        if id==1 and table.find(A.classes,action) then
            s=Sim.new()
            views={Motion.new(),Motion.new()}
            s:join(1,"Vos",action,x,gear(leftGear))
            if rivalClass and rivalClass~="" then s:join(2,"Rival",rivalClass,rivalItem,gear(rightGear)) end
            s:treasure()
            left=0;wasHidden={}
        end
        local function apply(who,op,a,b)
            local other=if s.practice then 0 else 3-who
            local me=s.people[who]
            if op=="attack" then s:command(who,"focus",other)
            elseif op=="release" then s:command(who,"focus",false)
            elseif op=="go" then
                local dx,dz=A.destination(a,b,me.x,me.z)
                s:command(who,"go",dx,dz)
                return "",dx,dz
            elseif op=="portal" then s:command(who,"portal")
            elseif op=="flask" or op=="skill" then
                local ok,reason=s:command(who,op,a,if op=="flask" then b elseif b==1 then other else nil)
                if ok==false then return reason,0,0 end
            end
            return "",0,0
        end
        local other=if s.practice then 0 else 3-id
        local p,q=s.people[id],s.people[other]
        if id==1 then
            message,gx,gz=apply(id,action,x,z)
            if not s.practice then guestMessage,guestX,guestZ=apply(2,remote,u,v) end
        else message,gx,gz=guestMessage,guestX,guestZ end
        left+=dt
        while left>=A.tick do s:step(A.tick);left-=A.tick end
        local visuals=views[id]
        local hidden=q.hide>s.time
        if hidden and not wasHidden[id] then
            visuals:clear(0)
            message=if s.practice then "Rook entró en sigilo" else "Rival en sigilo"
        end
        wasHidden[id]=hidden
        local events,zones={},{}
        for _,raw in s.events do
            local e=table.clone(raw)
            e.actor=if raw.actor==id then 1 else 0
            e.other=if raw.other==id then 1 else 0
            if hidden and (e.actor==0 or e.other==0) then continue end
            local caster=s.people[raw.actor]
            local lag=0
            if caster then
                lag=visuals:push(e,style(caster),s.time)
                if e.kind=="skill" and e.actor==1 then message=A.spec(caster).skills[e.n].name end
                if e.kind=="reveal" and e.actor==1 then message="¡Sigilo revelado!" end
            end
            table.insert(events,table.concat({e.kind,e.actor,e.other,e.n,e.x,e.z,e.u,e.v,lag},","))
        end
        -- Keep guest actions in the event buffer until the host has seen them.
        -- Both views must consume exactly the same event batch.
        if s.practice or id==2 then table.clear(s.events) end
        for _,a in s.zones do table.insert(zones,table.concat({a.x,a.z,a.expiry,a.radius,if a.bow then 1 else 0},",")) end
        local target=if p.locked then q else nil
        local status=A.status(p,target,s.time)
        local strokes={}
        local time=s.time+left
        visuals:draw(time,if hidden then {p} else s.people,s.zones,function(x,y,z,u,v,w,width,color,alpha)
            if width>0.025 and alpha>0.035 then
                table.insert(strokes,string.format("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%s,%.2f",x,y,z,u,v,w,width,color,alpha))
            end
        end)
        local loot={}
        for _,box in s.loot do table.insert(loot,table.concat({box.x,box.z,box.item},",")) end
        Motion.world(time,s.loot,s.portal,function(x,y,z,u,v,w,width,color,alpha)
            table.insert(strokes,string.format("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%s,%.2f",x,y,z,u,v,w,width,color,alpha))
        end)
        local result=p.receipt
        return s.phase,time,s.untilTime,pack(p),pack(if hidden then nil else q),table.concat(events,"|"),table.concat(zones,"|"),status,s.result,
            pose(visuals,1,time,p),pose(visuals,0,time,q),table.concat(strokes,"|"),message,p.pending or 0,p.locked,p.attack,p.buffer or 0,gx,gz,hidden,q.kills,
            table.concat(loot,"|"),if s.portal then s.portal.x..","..s.portal.z else "",table.concat(p.bag,","),
            if result then (if result.won then "won" elseif result.eliminated then "eliminated" else "lost") else "",if result then table.concat(result.items,",") else "",
            if result then result.lost else 0,p.deaths,q.out==true,A.livesLeft(p),A.livesLeft(q)
    end
end
return buildPractice(A,Sim),localMarket(A,I,create)
