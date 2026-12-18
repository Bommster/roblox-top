-- Local solo test driver. The production simulation and Arena load before this function.
local function buildPractice(A,Sim)
    local s=Sim.new()
    local function pack(p)
        local a=if p then p else {x=-25,z=0,fx=1,fz=0,hp=0,max=1,kills=0,dead=0,
            moving=false,stun=0,mute=0,rage=0,hide=0,safe=0,slow=0,cd={0,0,0,0}}
        return table.concat({a.x,a.z,a.fx,a.fz,a.hp,a.max,a.kills,a.dead,if a.moving then 1 else 0,
            a.stun,a.mute,a.rage,a.hide,a.safe,a.slow,table.unpack(a.cd)},",")
    end
    local left=0
    return function(dt,action,x,z,motion,dx,dz)
        if action=="Corsair" or action=="Gunslinger" then
            s=Sim.new()
            s:join(1,"Vos",action,x)
            left=0
        elseif action=="lock" then s:command(1,"focus","nearest")
        elseif action=="release" then s:command(1,"focus",false)
        elseif action=="go" then s:command(1,"go",x,z)
        elseif action=="skill" then s:command(1,"skill",x) end
        if motion then s:command(1,"move",dx,dz) end
        left+=dt
        while left>=A.tick do s:step(A.tick);left-=A.tick end
        local events,zones={},{}
        for _,e in s.events do
            table.insert(events,table.concat({e.kind,e.actor,e.other,e.n,e.x,e.z,e.u,e.v},","))
        end
        table.clear(s.events)
        for _,a in s.zones do table.insert(zones,table.concat({a.x,a.z,a.expiry},",")) end
        local p=s.people[1]
        local q=s.people[0]
        local status="Elegí un objetivo"
        if p and p.locked and q and q.hp>0 then
            if not A.sight(p.x,p.z,q.x,q.z) then status="Cobertura"
            elseif A.dist(q.x-p.x,q.z-p.z)>A[p.class].range then status="Fuera de alcance"
            elseif p.hide>s.time then status="Sigilo"
            else status="Ataque automático" end
        end
        return s.phase,s.time,s.untilTime,pack(p),pack(q),table.concat(events,"|"),table.concat(zones,"|"),status,s.result
    end
end
return buildPractice(A,Sim)
