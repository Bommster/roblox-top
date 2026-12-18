-- Local solo test driver. The production simulation and Arena load before this function.
local function buildPractice(A,Sim)
    local s=Sim.new()
    local visuals=Motion.new()
    local function pose(id,t)
        return table.concat({visuals:pose(id,t)},",")
    end
    local function pack(p)
        local a=if p then p else {x=-25,z=0,fx=1,fz=0,hp=0,max=1,kills=0,dead=0,
            moving=false,stun=0,mute=0,rage=0,hide=0,safe=0,slow=0,cd={0,0,0,0}}
        return table.concat({a.x,a.z,a.fx,a.fz,a.hp,a.max,a.kills,a.dead,if a.moving then 1 else 0,
            a.stun,a.mute,a.rage,a.hide,a.safe,a.slow,table.unpack(a.cd)},",")
    end
    local left=0
    local wasHidden=false
    return function(dt,action,x,z)
        local message=""
        local gx,gz=0,0
        if action=="Corsair" or action=="Gunslinger" then
            s=Sim.new()
            visuals=Motion.new()
            s:join(1,"Vos",action,x)
            left=0;wasHidden=false
        elseif action=="attack" then s:command(1,"focus",0)
        elseif action=="release" then s:command(1,"focus",false)
        elseif action=="go" then
            local me=s.people[1]
            gx,gz=A.destination(x,z,me.x,me.z)
            s:command(1,"go",gx,gz)
        elseif action=="flask" then
            local ok,reason=s:command(1,"flask",x,z)
            if ok==false then message=reason end
        elseif action=="skill" then
            local ok,reason=s:command(1,"skill",x,if z==1 then 0 else nil)
            if ok==false then message=reason end
        end
        left+=dt
        while left>=A.tick do s:step(A.tick);left-=A.tick end
        local p,q=s.people[1],s.people[0]
        local hidden=q.hide>s.time
        if hidden and not wasHidden then
            visuals:clear(0)
            message="Rook entró en sigilo"
        end
        wasHidden=hidden
        local events,zones={},{}
        for _,e in s.events do
            if hidden and (e.actor==0 or e.other==0) then continue end
            local caster=s.people[e.actor]
            local lag=0
            if caster then
                lag=visuals:push(e,caster.class,s.time)
                if e.kind=="skill" and e.actor==1 then message=A[caster.class].skills[e.n].name end
                if e.kind=="reveal" and e.actor==1 then message="¡Sigilo revelado!" end
            end
            table.insert(events,table.concat({e.kind,e.actor,e.other,e.n,e.x,e.z,e.u,e.v,lag},","))
        end
        table.clear(s.events)
        for _,a in s.zones do table.insert(zones,table.concat({a.x,a.z,a.expiry},",")) end
        local target=if p.locked then q else nil
        local status=A.status(p,target,s.time)
        local strokes={}
        local time=s.time+left
        visuals:draw(time,if hidden then {p} else s.people,s.zones,function(x,y,z,u,v,w,width,color,alpha)
            if width>0.025 and alpha>0.035 then
                table.insert(strokes,string.format("%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%s,%.2f",x,y,z,u,v,w,width,color,alpha))
            end
        end)
        return s.phase,time,s.untilTime,pack(p),pack(if hidden then nil else q),table.concat(events,"|"),table.concat(zones,"|"),status,s.result,
            pose(1,time),pose(0,time),table.concat(strokes,"|"),message,p.pending or 0,p.locked,p.attack,p.buffer or 0,gx,gz,hidden,q.kills
    end
end
return buildPractice(A,Sim)
