-- All UI uses device-safe insets, logical pixels and responsive scale.
local HUD={}
local A=require(game:GetService("ReplicatedStorage"):WaitForChild("Arena"))
local col=Color3.fromHex
local navy,card,ink,soft,green,amber,red="0D1C29","192D3B","FFF2D7","AFBFCA","74E4C6","FFD080","FF846D"
local pos=UDim2.fromOffset
local function round(o,n)
    local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,n);c.Parent=o
end
local function panel(parent,x,y,w,h,color,r)
    local f=Instance.new("Frame")
    f.Position=pos(x,y);f.Size=pos(w,h);f.BorderSizePixel=0
    f.BackgroundColor3=col(color or navy);f.Parent=parent
    if r then round(f,r) end
    return f
end
local function text(p,x,y,w,h,s,size,color,font)
    local l=Instance.new("TextLabel")
    l.Text=s;l.TextSize=size;l.Font=font or Enum.Font.GothamMedium
    l.BackgroundTransparency=1;l.Position=pos(x,y);l.Size=pos(w,h)
    l.TextColor3=col(color or ink);l.TextXAlignment=Enum.TextXAlignment.Left
    l.TextTruncate=Enum.TextTruncate.AtEnd
    l.Parent=p
    return l
end
local function center(l)
    l.TextXAlignment=Enum.TextXAlignment.Center
    return l
end
local function button(p,x,y,w,h,s,fn)
    local b=Instance.new("TextButton")
    b.Size=pos(w,h);b.Position=pos(x,y)
    b.Text=s;b.TextColor3=col(ink);b.Font=Enum.Font.GothamBold;b.TextSize=16
    b.BackgroundColor3=col(card);b.BorderSizePixel=0
    round(b,9);b.Activated:Connect(fn);b.Parent=p
    return b
end
local function scale(p)
    local s=Instance.new("UIScale");s.Parent=p;return s
end
local function align(f,ax,ay,dx,dy)
    f.AnchorPoint=Vector2.new(ax,ay)
    f.Position=UDim2.new(ax,dx,ay,dy)
end
local bold=Enum.Font.GothamBold
local black=Enum.Font.GothamBlack
local keys=A.keys
function HUD.new(player,cmd,touch)
    local self={}
    local screen=Instance.new("ScreenGui")
    screen.Name="HarborHUD";screen.ResetOnSpawn=false;screen.DisplayOrder=6
    screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    screen.Parent=player:WaitForChild("PlayerGui")
    local root=panel(screen,0,0,1,1)
    root.Size=UDim2.fromScale(1,1);root.BackgroundTransparency=1
    local hud=panel(root,0,0,1,1)
    hud.BackgroundTransparency=1;hud.Size=root.Size;hud.Visible=false
    local top=panel(hud,0,0,596,69,navy,13)
    align(top,0.5,0,0,10)
    local topScale=scale(top)
    local hpBars={}
    for i,x in {16,370} do
        local name=text(top,x,7,144,20,"",14,if i==1 then green else red,bold)
        local value=text(top,x+142,7,68,20,"",13)
        value.TextXAlignment=Enum.TextXAlignment.Right
        local gutter=panel(top,x,31,210,8,"34485B",4)
        local fill=panel(gutter,0,0,210,8,if i==1 then green else red,4)
        local sub=text(top,x,44,148,18,"",12,soft)
        local lives=text(top,x+148,44,62,18,"",12,if i==1 then green else red,bold)
        lives.TextXAlignment=Enum.TextXAlignment.Right
        hpBars[i]={name=name,fill=fill,value=value,sub=sub,lives=lives}
    end
    local clock=center(text(top,230,6,136,32,"05:00",26,amber,black))
    local mode=center(text(top,228,38,140,24,"PRÁCTICA",12,soft,bold))
    local chart=panel(hud,0,0,144,108,navy,11)
    chart.Active=true
    local chartScale=scale(chart)
    local field=panel(chart,8,8,128,92,"2C4956",6)
    local pins={}
    for _,b in A.cover do
        panel(field,64+b[1]-b[3]/2,46+b[2]-b[4]/2,b[3],b[4],"68818A",2)
    end
    -- Draw only actors visible to this client. A concealed opponent has no pin.
    local chestPins={}
    local function updateChart(packet,me)
        local seen={}
        for _,v in chestPins do v.Visible=false end
        local function pin(i,x,z,hue,size)
            local dot=chestPins[i] or panel(field,0,0,size,size,hue,1)
            chestPins[i]=dot
            dot.Position=pos(64+x-size/2,46+z-size/2)
            dot.Rotation=45;dot.Visible=true
            dot.BackgroundColor3=col(hue)
        end
        for j,box in packet.loot or {} do pin(j,box.x,box.z,A.items[box.item].hue,5) end
        if packet.portal then pin(0,packet.portal.x,packet.portal.z,"FAFFFF",9) end
        for _,a in packet.actors do
            if a.hp<=0 then continue end
            local id=a.id
            seen[id]=true
            local pin=pins[id]
            if not pin then
                pin=panel(field,0,0,10,10,green,5)
                pin.AnchorPoint=Vector2.new(0.5,0.5)
                pin.BackgroundColor3=col(if id==me.id then green else red)
                pins[id]=pin
            end
            pin.Position=pos(a.x+64,a.z+46)
            pin.Size=if id==packet.target then pos(14,14) else pos(10,10)
        end
        for id,pin in pins do
            if not seen[id] then pin:Destroy();pins[id]=nil end
        end
    end
    local strip=panel(hud,0,0,501,83,navy,14)
    local stripScale=scale(strip)
    local meter=panel(strip,171,-6,160,4,"254463",2)
    local fill=panel(meter,0,0,160,4,green,2)
    local slots={}
    for i=1,4 do
        local b=button(strip,8+(i-1)*97,8,90,67,"",function()self:choose(i) end)
        local hot=center(text(b,0,7,90,24,keys[i],19,green,black))
        local name=center(text(b,0,34,90,23,"",13,ink,bold))
        slots[i]={b=b,hot=hot,name=name}
    end
    local lock=button(strip,397,8,96,67,if touch then "DETENER" else "X  /  PARAR",function()self:stop()end)
    lock.TextSize=13;lock.TextColor3=col(amber)
    local help=center(text(hud,0,0,720,28,"",14,ink,bold))
    help.TextStrokeTransparency=0.38
    align(help,0.5,1,0,-105)
    local banner=panel(hud,0,0,385,82,navy,12)
    local bannerScale=scale(banner)
    align(banner,0.5,0.5,0,-30)
    local headline=center(text(banner,8,9,369,37,"",24,amber,black))
    local note=center(text(banner,8,45,369,24,"",14,ink))
    local switch=button(banner,55,82,275,37,"Elegir equipo",function()self.open=true end)
    switch.Visible=false
    -- A non-interactive overlay in viewport coordinates, aligned to the mouse.
    local overlay=Instance.new("ScreenGui")
    overlay.IgnoreGuiInset=true;overlay.ResetOnSpawn=false;overlay.DisplayOrder=8
    overlay.Name="CombatPointer";overlay.Parent=screen.Parent
    local arrow=panel(overlay,0,0,30,30)
    arrow.BackgroundTransparency=1;arrow.Visible=false;arrow.Name="MoveCursor"
    for y,row in A.cursor.rows do
        local x=1
        while x<=#row do
            local token=row:sub(x,x)
            local last=x
            while row:sub(last+1,last+1)==token do last+=1 end
            local paint=A.cursor.palette[token]
            if paint then panel(arrow,(x-1)*2,(y-1)*2,2*(last-x+1),2,paint) end
            x=last+1
        end
    end
    local pointer=panel(overlay,0,0,36,36)
    pointer.BackgroundTransparency=1;pointer.Visible=false
    local tip=panel(pointer,-46,39,128,22,navy,7)
    local hint=center(text(tip,0,0,128,22,"",13,amber,bold))
    local cross={}
    for i=1,2 do
        local stroke=panel(pointer,15,1,6,34,navy,3)
        stroke.Rotation=if i==1 then 45 else -45
        cross[i]=panel(stroke,1,1,4,32,amber,2)
        local guard=panel(stroke,-4,23,14,4,red,2)
        guard.Name="Guard"
    end
    function self:ground()
        return self.armed and self.me and A[self.me.class].skills[self.armed].ground
    end
    function self:pointer(pt,over)
        local show=pt~=nil and (over or self.armed~=nil)
        pointer.Visible=show
        arrow.Visible=pt~=nil and not show
        if arrow.Visible then arrow.Position=pos(pt.X-1,pt.Y-1) end
        if not show then return arrow.Visible end
        pointer.Position=pos(pt.X-18,pt.Y-18)
        local aim=self.armed~=nil
        for _,bar in cross do
            bar.BackgroundColor3=col(if self:ground() and self.fireReason then red elseif aim then amber else ink)
            bar.Parent.Guard.Visible=not aim
        end
        hint.TextColor3=col(if self:ground() and self.fireReason then red elseif aim and over and not self:ground() then green elseif aim then amber else red)
        hint.Text=if aim then A[self.me.class].skills[self.armed].name else (if self.packet.target and self.packet.target~=-1 then "Atacando" else "Atacar")
        return true
    end
    local shade=panel(root,0,0,1,1,"061625")
    shade.Size=root.Size;shade.BackgroundTransparency=0.32
    local menu=panel(shade,0,0,692,524,navy,16)
    align(menu,0.5,0.5,0,0)
    local menuScale=scale(menu)
    text(menu,25,14,375,20,"MUELLE   /   5 MIN   ·   "..A.lives.." VIDAS",12,green,bold)
    local saved=text(menu,403,14,262,20,"",12,soft)
    saved.TextXAlignment=Enum.TextXAlignment.Right
    local summary=panel(menu,24,44,644,62,card,10)
    local title=text(summary,15,5,610,27,"Tu próxima incursión",19,ink,black)
    local haul=text(summary,15,32,615,23,"Recogé cofres y salí por el portal para guardar el botín.",13,soft)
    local chosen,token="Corsair",1
    local choices,gear={},{}
    local moveNames,descs={},{}
    local owned={1,2}
    local initialized=false
    local function selectStyle(b,active)
        b.BackgroundColor3=col(if active then green else card)
        b.TextColor3=col(if active then navy else ink)
    end
    local stat=text(menu,24,116,644,22,"",14,green,bold)
    local function refresh()
        local c=A[chosen]
        stat.Text=chosen.."   /   "..c.weapon.."     ·     "..(c.hp+A.items[token].hp).." vida    ·    "..(c.speed+A.items[token].speed).." velocidad"
            ..(if c.recovery then "    ·    +"..c.recovery.." vida por baja" else "")
        for i,b in choices do selectStyle(b,chosen==A.classes[i]) end
        for i,b in gear do
            local ok=table.find(owned,i)
            selectStyle(b,token==i)
            local item=A.items[i]
            b.Text=item.name.."\n"..(if ok then item.bonus else item.tier.."  ·  sin extraer")
            if not ok then b.TextColor3=col(soft);b.BackgroundColor3=col("132431")
            elseif token~=i and item.hue then b.TextColor3=col(item.hue) end
        end
        for i,sk in c.skills do
            moveNames[i].Text=keys[i].." / "..i.."   "..sk.name.."   ·   "..string.format("%.2f s",sk.wind)
            descs[i].Text=sk.detail
        end
    end
    for i,name in A.classes do
        choices[i]=button(menu,24+(i-1)*163,145,155,36,name,function()
            chosen=name;refresh()
        end)
        choices[i].TextSize=15
        moveNames[i]=text(menu,26,188+(i-1)*24,210,24,"",13,amber,bold)
        descs[i]=text(menu,237,188+(i-1)*24,437,24,"",13,soft)
    end
    text(menu,24,292,635,22,"INVENTARIO    /    EQUIPÁ UN ACCESORIO     ·     TU EQUIPO QUEDA PROTEGIDO",12,green,bold)
    for i in A.items do
        gear[i]=button(menu,24+((i-1)%3)*217,320+math.floor((i-1)/3)*53,210,47,"",function()
            if table.find(owned,i) then token=i;refresh() end
        end)
        gear[i].TextSize=13
    end
    local enter=button(menu,24,434,644,46,"Entrar al puerto",function()
        if self.packet and (self.packet.wait or self.packet.loading) then return end
        cmd:FireServer("join",chosen,token)
        self.open=false
    end)
    enter.BackgroundColor3=col(amber);enter.TextColor3=col(navy)
    local foot=center(text(menu,8,486,676,24,"",12,soft))
    refresh()
    local cargo=panel(hud,0,0,197,88,navy,10)
    local cargoScale=scale(cargo)
    local bagText=text(cargo,10,5,178,18,"",12,amber,bold)
    local cargoText=text(cargo,10,23,178,20,"",12,ink)
    local gate=button(cargo,8,47,181,33,"F1   /   Abrir portal",function() self:portal() end)
    gate.TextColor3=col(green);gate.TextSize=13
    function self:portal()
        if not self.live then return end
        self.armed=nil
        local portal=self.packet.portal
        if portal then cmd:FireServer("go",portal.x,portal.z)
        elseif self.packet.sandbox then cmd:FireServer("portal") end
    end
    local castBar=panel(strip,72,-43,357,8,"102739",3)
    local castFill=panel(castBar,0,0,1,8,amber,3)
    castBar.Visible=false
    local function resize()
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        topScale.Scale=math.clamp(math.min((w-14)/596,h/420),0.35,1.17)
        chartScale.Scale=math.clamp(math.min(w/950,h/610),0.56,1.1)
        align(chart,1,0,-10,if w>1060 then 10 else math.floor(69*topScale.Scale)+17)
        menuScale.Scale=math.clamp(math.min((w-16)/692,(h-18)/524),0.36,1.25)
        cargoScale.Scale=math.clamp(math.min(w/940,h/600),0.60,1)
        align(cargo,0,0,10,if w>1100 then 10 else math.floor(69*topScale.Scale)+17)
        bannerScale.Scale=math.min(1,math.max(0.45,(w-16)/385))
        local s=math.clamp(math.min((w-16)/501,h/365),0.43,1.12)
        stripScale.Scale=s
        align(strip,0.5,1,0,-14)
        help.Size=UDim2.fromOffset(math.min(720,w-10),28)
        help.TextSize=if w<600 then 12 else 14
        align(help,0.5,1,0,-math.floor(83*s)-16)
    end
    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    self.open=false
    local msg,msgEnd="",0
    function self:notify(s)
        msg=s;msgEnd=os.clock()+0.82
    end
    function self:menu() return shade.Visible end
    function self:choose(i,aid)
        if not self.live then return end
        if self.armed==i then self.armed=nil;return end
        local sk=A[self.me.class].skills[i]
        self.armed=nil
        if not sk.range and not (aid and sk.aid) then cmd:FireServer("skill",i);return end
        local left=(self.packet.cd[i] or 0)-self.time
        if left>(if sk.ground then 0 else 0.25) then self:notify(sk.name.." · recarga "..string.format("%.1f s",left))
        elseif self.me.stun>self.time+0.25 then self:notify("Aturdido")
        elseif self.me.mute>self.time+0.25 then self:notify("Silencio")
        else self.armed=i;msgEnd=0 end
    end
    function self:enemy(id)
        if not self.live then return end
        if self.armed then cmd:FireServer("skill",self.armed,id)
        else cmd:FireServer("focus",id) end
        self.armed=nil;msgEnd=0
    end
    function self:stop()
        self.armed=nil;msgEnd=0
        cmd:FireServer("focus",false)
    end
    function self:update(packet,me,enemy,now)
        local phase=packet.phase
        if phase~="results" then self.open=false end
        shade.Visible=me==nil or self.open or packet.docked==true
        hud.Visible=not shade.Visible
        self.live=hud.Visible and me.hp>0 and phase=="fight"
        self.me,self.packet,self.time=me,packet,now
        if not self.live then self.armed=nil end
        if shade.Visible then
            local profile=packet.profile
            if profile and not packet.loading then
                owned=profile.owned
                if not initialized then token,chosen=profile.item,profile.class;initialized=true end
                local last=profile.last
                if last then
                    title.Text=(if last.won then "Extracción completa" elseif last.eliminated then "Sin vidas" else "Tiempo agotado").."    ·    "..last.kills.." bajas    /    "..last.deaths.." caídas"
                    local names={}
                    for _,id in last.items do table.insert(names,A.items[id].name) end
                    haul.Text=if last.eliminated then "Perdiste tu última vida. Tu equipo sigue en el muelle." elseif not last.won then "Botín perdido al cierre  ·  "..last.lost elseif #names>0 then table.concat(names,"  ·  ") else "Volviste sin botín."
                end
                refresh()
            end
            saved.Text=packet.storage or ""
            enter.Text=if packet.loading then "Cargando inventario…" elseif packet.wait then "Esperando al resto  ·  "..math.max(0,math.ceil(packet.finish-now)).." s" else "Entrar al puerto"
            foot.Text="Practicá contra Rook (IA) o jugá contra otra persona. Habilidades con QWER o 1–4."
            return
        end
        -- The opponent's public lives remain visible in a duel, even when hidden.
        local rival,summary=enemy,nil
        if #packet.ranking==2 then
            for _,v in packet.ranking do if v.id~=me.id then summary=v end end
            for _,v in packet.actors do if v.id~=me.id then rival=v end end
        end
        local function health(idx,a,record)
            local f=hpBars[idx]
            local public=a or record
            local lives=public and A.livesLeft(public)
            f.name.Text=if public then public.name else "Sin objetivo"
            f.value.Text=if not public then "" elseif lives==0 then "Fuera" elseif public.out then "En muelle" elseif not a then "Sigilo" else tostring(a.hp).." / "..a.max
            f.fill.Size=UDim2.fromScale(if a then a.hp/a.max else 0,1)
            f.sub.Text=if public then public.class.." · "..public.kills.." bajas" else "Seleccioná un rival"
            f.lives.Text=if lives then lives.."/"..A.lives.." vidas" else ""
        end
        health(1,me)
        health(2,rival,summary)
        help.Visible=self.live
        strip.Visible=me.hp>0
        gate.Visible=me.hp>0
        local period=A.basicDelay(me,now)
        meter.Visible=(enemy~=nil or (packet.attack or 0)+0.28>now) and self.live
        fill.Size=UDim2.fromScale(math.clamp(1-((packet.attack or 0)-now)/period,0,1),1)
        updateChart(packet,me)
        local bag=packet.bag or {}
        bagText.Text="BOTÍN   /   "..#bag
        cargoText.Text=if #bag>0 then A.items[bag[#bag]].name else "Acercate a un cofre"
        gate.Text=if packet.portal then "Ir al portal" elseif packet.sandbox then "F1   /   Abrir portal" else "Portal en el último minuto"
        castBar.Visible=self.live and (me.wind~=nil or me.extract~=nil)
        if castBar.Visible then
            local k=if me.wind then (now-me.wind.start)/(me.wind.finish-me.wind.start) else 1-(me.extract-now)/A.channel
            castFill.Size=UDim2.fromScale(math.clamp(k,0,1),1)
        end
        local sec=math.max(0,math.ceil(packet.finish-now))
        clock.Text=string.format("%02d:%02d",math.floor(sec/60),sec%60)
        mode.Text=if packet.practice then "PRÁCTICA" else "PvP   /   "..#packet.ranking
        for i,sk in A[me.class].skills do
            local ui=slots[i]
            local left=math.max(0,(packet.cd[i] or 0)-now)
            ui.hot.Text=if self.armed==i then "×" elseif packet.buffer==i then "2°" elseif packet.pending==i then "…" elseif left>0 then string.format("%.1f",left) elseif touch then tostring(i) else keys[i]
            ui.hot.TextColor3=col(if left>0 or me.stun>now or me.mute>now then soft else green)
            local solar=me.class=="Tidekeeper" and i==3 and A.execute(rival) and left==0
            ui.name.Text=if solar then "☀  44" else sk.label
            ui.b.BackgroundColor3=col(if self.armed==i then "936325" elseif packet.pending==i or packet.buffer==i then "81551B" elseif left>0 then "122331" elseif solar then "985E14" else card)
        end
        banner.Visible=phase~="fight" or me.hp<=0
        switch.Visible=phase=="results"
        banner.Size=pos(385,if switch.Visible then 130 else 82)
        if phase=="ready" then
            headline.Text="En guardia   ·   "..sec
            note.Text=A.lives.." vidas por jugador. Salí con el botín a tiempo."
        elseif phase=="results" then
            headline.Text=packet.result
            note.Text=me.kills.." bajas   /   "..me.deaths.." caídas     ·     Revancha en "..sec.." s"
        elseif me.hp<=0 then
            headline.Text="Volvés en "..math.max(0,math.ceil(me.dead-now)).." s"
            note.Text=if A.livesLeft(me)==1 then "Última vida. Extraé el botín a tiempo." else "Te quedan "..A.livesLeft(me).." vidas. Conservás tu equipo."
        end
        me.pending=packet.pending;me.buffer=packet.buffer;me.follow=packet.follow
        local state=A.status(me,enemy,now)
        help.TextColor3=col(if self.armed then amber elseif enemy then red else green)
        if self:ground() then
            local sk=A[me.class].skills[4]
            local info=if touch and os.clock()<msgEnd then msg else self.fireReason
            help.Text=if info then info.." · máximo "..sk.range.." studs" else "Fuego · elegí el piso · alcance "..sk.range.." · radio "..sk.radius
            if info then help.TextColor3=col(red) end
        elseif self.armed then help.Text=A[me.class].skills[self.armed].name.." · elegí al rival"
        elseif me.wind or me.extract then help.Text=state;help.TextColor3=col(amber)
        elseif (me.interrupted or 0)>now then help.Text=state;help.TextColor3=col(red)
        elseif (me.missed or 0)>now then help.Text="Fuera de alcance o cobertura"
        elseif (packet.found or 0)>now and #bag>0 then help.Text="Recogiste "..A.items[bag[#bag]].name
        elseif enemy and self.hitAt and now-self.hitAt<0.22 then help.Text="¡Golpe!"
        elseif os.clock()<msgEnd then help.Text=msg
        elseif me.stun>now or me.mute>now or me.hide>now or me.pending then help.Text=state
        elseif summary and summary.out and not me.moving then help.Text=if A.livesLeft(summary)==0 then "Rival eliminado · salí por el portal" else "Tu rival ya extrajo · buscá el portal"
        elseif packet.practice and me.class=="Gunslinger" and #packet.actors==1 and #packet.ranking>1 then
            help.Text=if (packet.cd[4] or 0)>now then "Rook en sigilo" else "Rook en sigilo · R y tocá el piso para revelarlo"
        elseif not enemy then
            help.Text=if me.moving then state elseif touch then "Tocá el piso para correr o al rival para atacar" else "Clic en el piso para correr   /   Clic en el rival para atacar"
        else
            local d=A.dist(me.x-enemy.x,me.z-enemy.z)
            help.Text=state.."   ·   "..math.floor(d).." studs"..(if touch then "" else "    /    X suelta el objetivo")
        end
    end
    return self
end
return HUD
