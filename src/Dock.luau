-- Lobby. Compact fixed pools avoid rebuilding widgets or rigs on each snapshot.
local function dock(menu,A,Look,cmd,panel,text,button,center)
    local navy,muted,gold,white,sea,card,dim="0C1C2B","ABBFCE","FFD182","FAF3E3","70E4C4","1C3548","12293B"
    local col=Color3.fromHex
    local bold,heavy=Enum.Font.GothamBold,Enum.Font.GothamBlack
    local function label(x,y,w,h,s,size,c,font)
        return text(menu,x,y,w,h,s,size,c,font or bold)
    end
    local function style(b,on)
        b.BackgroundColor3=col(if on then sea else card)
        b.TextColor3=col(if on then navy else white)
    end
    local p,pkt,selected,tab,page,filter,lastKey,rig
    tab,page,filter="Equipo",1,"Todo"
    local function send(...) cmd:FireServer(...) end
    label(24,12,175,33,"EL MUELLE",24,white,heavy)
    label(25,45,320,19,"VERSIÓN 0.13    /    5 VIDAS   ·   5 MIN",12,sea)
    local record=label(326,12,475,24,"Bienvenido a bordo",16,gold)
    local haul=label(326,37,475,25,"Extraé los cofres por el portal para conservar el botín.",13,muted)
    local money=label(815,12,201,24,"",18,gold,heavy)
    local save=label(810,38,206,21,"Cargando…",12,muted)
    money.TextXAlignment=Enum.TextXAlignment.Right;save.TextXAlignment=Enum.TextXAlignment.Right
    panel(menu,24,76,992,1,"305063")
    local classes,slots,skills={}, {}, {}
    for i,c in A.classes do
        classes[i]=button(menu,24+(i-1)*128,92,121,37,c,function()
            selected=nil;page=1;filter="Todo"
            send("equip",c)
        end)
        classes[i].TextSize=14
    end
    panel(menu,24,143,506,235,dim,12)
    local vp=Instance.new("ViewportFrame")
    vp.Size=UDim2.fromOffset(212,230);vp.Position=UDim2.fromOffset(171,144)
    vp.BackgroundTransparency=1;vp.Ambient=col("C3DAE3");vp.LightColor=col("FFEDD2")
    vp.LightDirection=Vector3.new(-1,-.7,1)
    vp.Parent=menu
    local camera=Instance.new("Camera")
    camera.FieldOfView=34;camera.Parent=vp;vp.CurrentCamera=camera
    local function avatar(class,mods)
        local key=class..mods.weapon..mods.rank
        if lastKey==key then return end
        if rig then rig.model:Destroy() end
        local a={id=998,class=class,mods=mods,name=class,hp=100,max=100,x=0,z=0,fx=0,fz=-1,hide=0,stun=0,mute=0,rage=0,safe=0,slow=0}
        rig=Look.new(a,true)
        Look.step(rig,a,false,0,0)
        rig.gui:Destroy();rig.mark:Destroy()
        rig.model.Parent=vp
        lastKey=key
    end
    for i,slot in A.slots do
        local x=if i<=3 then 35 else 379
        local y=156+(i-1)%3*72
        local b=button(menu,x,y,140,64,"",function()
            if not p or pkt.trade then return end
            tab="Equipo";filter=slot;page=1
            local _,uid=A.equipped(p,p.class,slot)
            selected=uid
        end)
        center(text(b,0,7,140,20,A.labels[slot],12,muted,bold))
        slots[slot]={b=b,name=center(text(b,3,28,134,24,"",14,white,bold))}
    end
    local stats=label(26,382,507,31,"",14,sea)
    for i,key in A.keys do
        local y=417+(i-1)*32
        local f=panel(menu,24,y,27,26,card,5)
        center(text(f,0,0,27,26,key,14,gold,heavy))
        skills[i]={label(58,y,124,25,"",13,white),label(181,y,350,25,"",12.5,muted,Enum.Font.GothamMedium)}
    end
    local tabs,rows={},{}
    local tradeAction,tradeUI,mode,confirm,offerUID
    mode="Comprar"
    for i,name in {"Equipo","Mercado","Comercio"} do
        local b=button(menu,554+(i-1)*156,92,150,37,name,function()
            if pkt and pkt.trade then return end
            tab=name;selected=nil;filter="Todo";page=1;confirm=nil
        end)
        b.TextSize=14;tabs[name]=b
    end
    local title=label(555,138,294,28,"",13,sea)
    local reset=button(menu,855,138,160,27,"Ver todo",function()
        if tab=="Mercado" then mode=if mode=="Comprar" then "Vender" else "Comprar" end
        filter="Todo";page=1;selected=nil;confirm=nil
    end)
    reset.TextSize=13
    local hint=label(555,168,461,22,"",12.5,muted)
    local list={}
    for i=1,6 do
        local b=button(menu,554,196+(i-1)*39,462,35,"",function()
            local entry=list[(page-1)*6+i]
            if entry then
                selected=entry.uid;confirm=nil
                if pkt.trade and pkt.trade.open then
                    offerUID=selected
                    send("offer",pkt.trade.rev,{uid=selected,gold=pkt.trade.mine.gold})
                end
            end
        end)
        local stripe=panel(b,6,5,4,25,white,2)
        local name=text(b,20,1,207,32,"",14,white,bold)
        local rank=text(b,226,1,107,32,"",12,white,bold)
        local value=text(b,333,1,117,32,"",12,muted,bold)
        value.TextXAlignment=Enum.TextXAlignment.Right
        rows[i]={b=b,name=name,rank=rank,value=value,stripe=stripe}
    end
    local prev=button(menu,554,434,46,28,"‹",function()page=math.max(1,page-1);selected=nil end)
    local pages=center(label(601,434,78,28,"",13,white))
    local nextB=button(menu,680,434,46,28,"›",function()page+=1;selected=nil end)
    local count=label(740,434,275,28,"",12,muted)
    count.TextXAlignment=Enum.TextXAlignment.Right
    local info=label(554,467,464,23,"",13,gold)
    local extra=label(554,490,464,21,"",12,muted)
    local action=button(menu,554,515,462,34,"",function()
        if (not selected and not pkt.trade) or not p then return end
        if tab=="Equipo" then send("equip",p.class,selected)
        elseif tradeAction then tradeAction(tab,selected) end
    end)
    action.TextSize=14
    panel(menu,24,561,992,1,"305063")
    local notice=label(24,569,490,24,"",14,white)
    local footer=label(24,595,494,22,"",12,muted)
    local practice=button(menu,529,575,191,43,"Práctica  /  1v1",function()
        if pkt and not pkt.wait and not pkt.queued and not pkt.loading and not pkt.trade then send("join") end
    end)
    local queue=button(menu,731,575,285,43,"Buscar partida",function()
        if pkt and not pkt.loading and not pkt.trade then send("queue") end
    end)
    queue.BackgroundColor3=col(gold);queue.TextColor3=col(navy)
    local function add(uid,id,caption)
        table.insert(list,{uid=uid,id=id,caption=caption})
    end
    local function backpack()
        local function item(uid,id)
            local d=A.items[id]
            if d.class and d.class~=p.class or filter~="Todo" and filter~=d.slot then return end
            local _,ref=A.equipped(p,p.class,d.slot)
            add(uid,id,if uid==ref then "En uso" else d.bonus)
        end
        for _,v in p.pack do item(v.uid,v.def) end
        for _,id in A.starters do item("@"..id,id) end
        title.Text="INVENTARIO    /    "..(A.labels[filter] or "Todo")
        hint.Text="Elegí una pieza del personaje para filtrar. El equipo queda protegido."
        reset.Text="Ver todo"
    end
    local cancel=button(menu,528,575,158,43,"Cancelar",function()send("cancel")end)
    local function coins(n)
        if pkt.trade then
            send("offer",pkt.trade.rev,{uid=offerUID or "",gold=math.clamp(pkt.trade.mine.gold+n,0,p.gold)})
        end
    end
    local minus=button(menu,698,575,90,43,"−5 oro",function()coins(-5)end)
    local plus=button(menu,796,575,90,43,"+5 oro",function()coins(5)end)
    local clear=button(menu,894,575,122,43,"Quitar pieza",function()offerUID="";selected="";coins(0)end)
    for _,b in {cancel,minus,plus,clear} do b.Visible=false;b.TextSize=14 end
    local function desc(offer)
        local d=offer.def and A.items[offer.def]
        return (if d then d.name.." · "..d.tier else "Sin pieza").." + "..offer.gold.." oro"
    end
    local function spare()
        for _,v in p.pack do
            if not A.worn(p,v.uid) then
                add(v.uid,v.def,if tab=="Mercado" then "+"..A.sell(v.def).." oro" else A.items[v.def].bonus)
            end
        end
    end
    tradeAction=function(section,uid)
        local tr=pkt.trade
        if tr then
            if not tr.open then
                if tr.incoming then send("accept",tr.rev) end
            elseif tr.mine.locked and tr.theirs.locked then send("confirm",tr.rev)
            else send("lock",tr.rev) end
        elseif section=="Comercio" then send("invite",uid)
        elseif confirm==uid then
            send(if mode=="Comprar" then "buy" else "sell",uid,p.rev)
            confirm=nil;selected=nil
        else confirm=uid end
    end
    tradeUI=function()
        local tr=pkt.trade
        cancel.Visible=tr~=nil
        for _,b in {minus,plus,clear} do b.Visible=tr~=nil and tr.open==true end
        if tr then
            if tab~="Comercio" or not tr.open then page=1;offerUID="";selected="" end
            tab="Comercio";reset.Visible=false
            title.Text="COMERCIO    /    "..tr.peer
            hint.Text=if tr.open then "Elegí una pieza libre. Cambiar la oferta reinicia las firmas." else "Invitación de comercio"
            count.Text=math.max(0,math.ceil(tr.expires-pkt.t)).." s restantes"
            if not tr.open then
                notice.Text=if tr.incoming then tr.peer.." quiere comerciar" else "Esperando a "..tr.peer
                footer.Text="Podés cancelar sin perder nada."
                action.Visible=tr.incoming;action.Text="Aceptar invitación";style(action,true)
                return
            end
            spare()
            info.Text="Entregás   ·   "..desc(tr.mine)
            extra.Text="Recibís   ·   "..desc(tr.theirs)
            notice.Text=if tr.theirs.confirmed then "Tu compañero confirmó" elseif tr.theirs.locked then "Tu compañero revisó su oferta" else "Revisá los objetos y el oro"
            footer.Text="La transferencia requiere las dos confirmaciones."
            local ready=tr.mine.locked and tr.theirs.locked
            action.Text=if ready then (if tr.mine.confirmed then "Esperando confirmación…" else "Confirmar intercambio") elseif tr.mine.locked then "Esperando revisión…" else "Marcar listo"
            action.Visible=true;style(action,not tr.mine.locked or (ready and not tr.mine.confirmed))
        elseif tab=="Mercado" then
            offerUID=""
            title.Text="MERCADO    /    "..mode
            reset.Visible=true;reset.Text=if mode=="Comprar" then "Ir a vender" else "Ir a comprar"
            if mode=="Comprar" then
                hint.Text="Armas de "..p.class.." y armadura universal. Oro del juego."
                for id,d in A.items do
                    if d.slot~="Accessory" and (not d.class or d.class==p.class) and (d.rank==2 or d.rank==3) then
                        add(id,id,A.price(id).." oro")
                    end
                end
            else
                hint.Text="Solo piezas sin equipar. El equipo inicial está protegido."
                spare()
            end
            for _,v in list do
                if selected==v.uid then
                    local d=A.items[v.id]
                    info.Text=d.name.." · "..d.tier.."   /   "..d.bonus
                    action.Text=(if confirm==selected then "Confirmar   ·   " else "")..mode.."   ·   "..v.caption
                    action.Visible=true;style(action,true)
                end
            end
        elseif tab=="Comercio" then
            offerUID=""
            title.Text="JUGADORES EN EL MUELLE"
            hint.Text=if not pkt.peers then "Comercio local disponible en Studio sin guardado en nube." else "Invitá a un jugador del mismo servidor que esté fuera de la cola."
            for _,v in pkt.peers or {} do
                table.insert(list,{uid=v.id,name=v.name,tier="Disponible",caption="Invitar",hue=sea})
                if selected==v.id then
                    action.Visible=true;style(action,true);action.Text="Invitar a "..v.name
                end
            end
            if #list==0 then
                info.Text="No hay otro jugador disponible."
                extra.Text="En Studio, iniciá Server & Clients con dos jugadores."
            end
        end
    end
    local function draw(packet,now)
        pkt=packet
        save.Text=packet.storage or ""
        if packet.loading or not packet.profile or not packet.profile.sets then return end
        p=packet.profile
        local c=p.class
        local gear=A.loadout(p,c)
        local mods=A.stats(c,gear)
        local spec=A.spec({class=c,mods=mods})
        local am=A.items[p.item]
        avatar(c,mods)
        local angle=-.38+math.sin(now*.7)*.19
        camera.CFrame=CFrame.lookAt(Vector3.new(-14*math.sin(angle),5,-14*math.cos(angle)),Vector3.new(0,3,0))
        money.Text=p.gold.."   ORO"
        local last=p.last
        if last then
            record.Text=(if last.won then "Extracción" elseif last.eliminated then "Sin vidas" else "Fin de partida").."    ·    "..last.kills.." bajas   /   +"..(last.gold or 0).." oro"
            local names={}
            for _,id in last.items do table.insert(names,A.items[id].name) end
            haul.Text=if last.overflow then last.overflow.." vendidos por falta de espacio" elseif #names>0 then table.concat(names," · ") elseif last.won then "Sin botín" else "Equipo protegido  ·  "..last.lost.." objetos perdidos"
        end
        for i,b in classes do style(b,A.classes[i]==c) end
        for slot,t in slots do
            local d=A.items[gear[slot]]
            t.name.Text=d.name;t.name.TextColor3=col(d.hue)
            t.b.BackgroundColor3=col(if filter==slot then "325369" else card)
        end
        stats.Text=string.format("%d vida   ·   %d daño   ·   %.1f vel.   ·   %d%% DEF   ·   +%d vida/baja",
            spec.hp+am.hp+mods.life,math.round(spec.hit*(1+mods.power)),spec.speed+am.speed+mods.speed,math.round(mods.armor*100),A[c].recovery)
        for i,sk in spec.skills do skills[i][1].Text=sk.name;skills[i][2].Text=sk.detail end
        notice.Text=packet.notice or (if packet.queued then "Buscando rivales   ·   "..packet.waiting.."/5" else "Todo listo para zarpar")
        footer.Text=if packet.queued then (if packet.arenaBusy then "Esperando el fin de la ronda actual" else "Podés equiparte. Se completa con IA en "..math.max(0,math.ceil(packet.queueEnd-now)).." s") elseif c=="Stormcaller" then "En rondas de 3 o más, cada baja da 18 de escudo por 7 s." else "QWER o 1–4 para habilidades   ·   Clic para moverte o atacar"
        queue.Text=if packet.queued then "Cancelar búsqueda" else "Buscar partida    "..(packet.waiting or 0).."/5"
        practice.Text=if packet.wait then "Partida en curso" elseif packet.arenaBusy then "Unirse al duelo" else "Práctica  /  1v1"
        practice.Visible=not packet.queued and not packet.trade and (packet.waiting or 0)==0
        queue.Visible=not packet.trade
        table.clear(list)
        reset.Visible=tab=="Equipo" and filter~="Todo"
        count.Text=#p.pack.." / "..A.capacity.." piezas de botín"
        info.Text="";extra.Text="";action.Visible=false
        if tradeUI then tradeUI() end
        if tab=="Equipo" then backpack() end
        for name,b in tabs do style(b,tab==name) end
        local maxPage=math.max(1,math.ceil(#list/6))
        page=math.clamp(page,1,maxPage)
        pages.Text=page.." / "..maxPage
        prev.Visible=page>1;nextB.Visible=page<maxPage
        for i,row in rows do
            local entry=list[(page-1)*6+i]
            row.b.Visible=entry~=nil
            if entry then
                local d=A.items[entry.id] or entry
                row.stripe.BackgroundColor3=col(d.hue)
                row.name.Text=d.name;row.rank.Text=d.tier;row.rank.TextColor3=col(d.hue)
                row.value.Text=entry.caption
                row.b.BackgroundColor3=col(if entry.uid==selected then "38566A" else card)
                if tab=="Equipo" and selected==entry.uid then
                    info.Text=d.name.."   ·   "..d.bonus.."    /    Actual "..A.items[gear[d.slot]].bonus
                    extra.Text=if d.slot=="Weapon" then (d.tip or "Arma de "..c) else A.labels[d.slot].."   ·   "..d.tier
                    action.Text=if entry.caption=="En uso" then "Equipado" else "Equipar"
                    action.Visible=true;style(action,entry.caption~="En uso")
                end
            end
        end
    end
    return draw
end
return dock
