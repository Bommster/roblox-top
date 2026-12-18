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
local keys={"Q","E","R","F"}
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
        local sub=text(top,x,44,210,18,"",12,soft)
        hpBars[i]={name=name,fill=fill,value=value,sub=sub}
    end
    local clock=center(text(top,230,6,136,32,"05:00",26,amber,black))
    local mode=center(text(top,228,38,140,24,"PRÁCTICA",12,soft,bold))
    local chart=panel(hud,0,0,144,108,navy,11)
    local chartScale=scale(chart)
    local field=panel(chart,8,8,128,92,"2C4956",6)
    local pins={}
    for _,b in A.cover do
        panel(field,64+b[1]-b[3]/2,46+b[2]-b[4]/2,b[3],b[4],"68818A",2)
    end
    -- Draw only actors visible to this client. A concealed opponent has no pin.
    local function updateChart(packet,me)
        local seen={}
        for _,a in packet.actors do
            if a.hp<=0 then continue end
            local id=a.id
            seen[id]=true
            local pin=pins[id]
            if not pin then
                pin=button(field,0,0,10,10,"",function()
                    if id~=me.id then cmd:FireServer("focus",id) end
                end)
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
        local b=button(strip,8+(i-1)*97,8,90,67,"",function()cmd:FireServer("skill",i) end)
        local hot=center(text(b,0,7,90,24,keys[i],19,green,black))
        local name=center(text(b,0,34,90,23,"",13,ink,bold))
        slots[i]={b=b,hot=hot,name=name}
    end
    local lock=button(strip,397,8,96,67,"OBJETIVO",function()cmd:FireServer("focus","nearest")end)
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
    local joystick=panel(hud,0,0,106,106,navy,53)
    align(joystick,0,1,24,-22)
    joystick.Visible=touch;joystick.BackgroundTransparency=0.26
    local knob=panel(joystick,0,0,46,46,green,23)
    align(knob,0.5,0.5,0,0)
    self.stick=joystick;self.knob=knob
    local shade=panel(root,0,0,1,1,"061625")
    shade.Size=root.Size;shade.BackgroundTransparency=0.32
    local menu=panel(shade,0,0,630,430,navy,16)
    align(menu,0.5,0.5,0,0)
    local menuScale=scale(menu)
    text(menu,24,16,400,20,"PUERTO   /   ARENA PvP     ·     01",13,green,bold)
    text(menu,24,40,505,47,"Elegí tu clase",31,ink,black)
    local duration=text(menu,455,45,150,32,"5 MIN   /   RONDA",13,amber,bold)
    duration.TextXAlignment=Enum.TextXAlignment.Right
    local chosen,token="Corsair",1
    local choices,gear={},{}
    local moveNames,descs={},{}
    local function selectStyle(b,active)
        b.BackgroundColor3=col(if active then green else card)
        b.TextColor3=col(if active then navy else ink)
    end
    local function refresh()
        for i,b in choices do selectStyle(b,chosen==A.classes[i]) end
        for i,b in gear do selectStyle(b,token==i) end
        for i,sk in A[chosen].skills do
            moveNames[i].Text=keys[i].."    "..sk.name
            descs[i].Text=sk.detail
        end
    end
    for i,name in A.classes do
        choices[i]=button(menu,24+(i-1)*296,96,286,46,name.."   /   "..A[name].weapon,function()
            chosen=name;refresh()
        end)
    end
    for i=1,4 do
        moveNames[i]=text(menu,27,149+(i-1)*28,183,28,"",14,amber,bold)
        descs[i]=text(menu,206,149+(i-1)*28,404,28,"",14,soft)
    end
    text(menu,24,265,503,23,"ACCESORIO INICIAL",12,green,bold)
    for i,charm in A.items do
        gear[i]=button(menu,24+(i-1)*296,293,286,41,charm.name.."   /   "..charm.bonus,function()
            token=i;refresh()
        end)
        gear[i].TextSize=14
    end
    local enter=button(menu,24,349,582,49,"Entrar al puerto",function()
        cmd:FireServer("join",chosen,token)
        self.open=false
    end)
    enter.BackgroundColor3=col(amber);enter.TextColor3=col(navy)
    local foot=center(text(menu,8,400,614,24,"Con un jugador practicás contra Rook. Con dos empieza el PvP.",12,soft))
    refresh()
    local function resize()
        local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
        local portrait=h>w
        topScale.Scale=math.clamp(math.min((w-14)/596,h/420),0.35,1.17)
        chartScale.Scale=math.clamp(math.min(w/950,h/610),0.56,1.1)
        align(chart,1,0,-10,if w>1060 then 10 else math.floor(69*topScale.Scale)+17)
        menuScale.Scale=math.clamp(math.min((w-16)/630,(h-18)/430),0.36,1.25)
        bannerScale.Scale=math.min(1,math.max(0.45,(w-16)/385))
        local s=math.clamp(math.min((w-(if touch and not portrait then 165 else 16))/501,h/365),0.43,1.12)
        stripScale.Scale=s
        if touch then
            align(strip,1,1,-10,-12)
            align(joystick,0,1,19,if portrait then -109 else -18)
        else align(strip,0.5,1,0,-14) end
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
    function self:update(packet,me,enemy,now)
        local phase=packet.phase
        if phase~="results" then self.open=false end
        shade.Visible=me==nil or self.open
        hud.Visible=not shade.Visible
        if shade.Visible then
            enter.Text=if me then "Confirmar para la próxima ronda" else "Entrar al puerto"
            if me then foot.Text="Nueva ronda en "..math.max(0,math.ceil(packet.finish-now)).." s"
            else foot.Text="A solas practicás contra Rook. Con dos jugadores empieza el PvP." end
            return
        end
        local function health(idx,a)
            local f=hpBars[idx]
            f.name.Text=if a then a.name else "Sin objetivo"
            f.value.Text=if a then tostring(a.hp).." / "..a.max else ""
            f.fill.Size=UDim2.fromScale(if a then a.hp/a.max else 0,1)
            f.sub.Text=if a then a.class.."   ·   "..a.kills.." bajas" else "Seleccioná un rival"
        end
        health(1,me);health(2,enemy)
        local period=A[me.class].delay*(if me.rage>now then 0.58 else 1)
        meter.Visible=enemy~=nil and phase=="fight" and me.hp>0
        fill.Size=UDim2.fromScale(math.clamp(1-((packet.attack or 0)-now)/period,0,1),1)
        updateChart(packet,me)
        local sec=math.max(0,math.ceil(packet.finish-now))
        clock.Text=string.format("%02d:%02d",math.floor(sec/60),sec%60)
        mode.Text=if packet.practice then "PRÁCTICA" else "PvP   /   "..#packet.ranking
        for i,sk in A[me.class].skills do
            local ui=slots[i]
            local left=math.max(0,(packet.cd[i] or 0)-now)
            ui.hot.Text=if packet.buffer==i then "2°" elseif packet.pending==i then "…" elseif left>0 then string.format("%.1f",left) elseif touch then tostring(i) else keys[i]
            ui.hot.TextColor3=col(if left>0 or me.stun>now or me.mute>now then soft else green)
            ui.name.Text=sk.label
            ui.b.BackgroundColor3=col(if packet.pending==i or packet.buffer==i then "81551B" elseif left>0 then "122331" else card)
        end
        banner.Visible=phase~="fight" or me.hp<=0
        switch.Visible=phase=="results"
        banner.Size=pos(385,if switch.Visible then 130 else 82)
        if phase=="ready" then
            headline.Text="En guardia   ·   "..sec
            note.Text="Gana quien consiga más bajas en cinco minutos."
        elseif phase=="results" then
            headline.Text=packet.result
            note.Text=me.kills.." bajas   /   "..me.deaths.." caídas     ·     Revancha en "..sec.." s"
        elseif me.hp<=0 then
            headline.Text="Volvés en "..math.max(0,math.ceil(me.dead-now)).." s"
            note.Text="Conservás tu equipo."
        end
        me.pending=packet.pending;me.buffer=packet.buffer;me.follow=packet.follow
        local state=A.status(me,enemy,now)
        if os.clock()<msgEnd then help.Text=msg
        elseif me.stun>now or me.mute>now or me.hide>now or me.pending then help.Text=state
        elseif not enemy then
            help.Text=if touch then "Tocá a tu rival o pulsá OBJETIVO" else "T o clic en el rival para atacar y seguirlo   /   WASD para moverte"
        else
            local d=A.dist(me.x-enemy.x,me.z-enemy.z)
            help.Text=state.."   ·   "..math.floor(d).." studs"..(if touch then "" else "    /    X suelta el objetivo")
        end
    end
    return self
end
return HUD
