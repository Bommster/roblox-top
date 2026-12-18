-- Runs only in the offline place emitted by studio-market.build.luau.
-- Exercise the real UI callbacks on two clients, with the normal Command/Snapshot remotes.
local RS=game:GetService("ReplicatedStorage")
local ui=game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local A=require(RS:WaitForChild("Arena"))
local barrier=RS:WaitForChild("TradeTestStep")
local packet,p,id,peer
local done,step=0,0
local banner=Instance.new("ScreenGui")
banner.IgnoreGuiInset=true;banner.DisplayOrder=99;banner.Parent=ui
local status=Instance.new("TextLabel")
status.Size=UDim2.new(.7,0,0,30);status.Position=UDim2.new(.2,0,0,12)
status.BackgroundColor3=Color3.fromHex("153547")
status.TextColor3=Color3.fromHex("91FFD9")
status.Font=Enum.Font.GothamBold;status.TextSize=13;status.TextWrapped=true
status.Text="Esperando dos clientes de Studio";status.Parent=banner
RS:WaitForChild("Snapshot").OnClientEvent:Connect(function(s)
    if s then
        packet=s
        id=s.id
        p=s.profile or p
    end
end)
barrier.OnClientEvent:Connect(function(n) done=n end)
local function tell(s)
    status.Text="P"..tostring(id).."    /    "..s
    print("[TradeTest]",status.Text)
end
local function waitFor(desc,predicate,seconds)
    local t=os.clock()
    repeat
        if predicate() then return end
        task.wait(.04)
    until os.clock()-t>(seconds or 12)
    error("No llegó "..desc.." · "..(packet and packet.notice or "-"))
end
local function sync(s)
    step+=1
    tell(step.." · "..s.."   /   "..p.gold.." oro · "..#p.pack.." piezas")
    barrier:FireServer(step)
    waitFor("el otro cliente en "..step,function() return done>=step end,40)
end
local function find(key,rarity)
    local root=ui:FindFirstChild("HarborHUD")
    if not root then return end
    for _,b in root:GetDescendants() do
        if not b:IsA("TextButton") or not b.Visible or not b:FindFirstChild("TestTap") then continue end
        if b.Text:sub(1,#key)==key then return b end
        if b.Text~="" then continue end
        local match,rank=false,rarity==nil
        for _,v in b:GetChildren() do
            if v:IsA("TextLabel") then
                if v.Text==key then match=true end
                if v.Text==rarity then rank=true end
            end
        end
        if match and rank then return b end
    end
end
local function press(key,rank,times)
    local b
    waitFor(key,function() b=find(key,rank);return b end)
    for _=1,times or 1 do b.TestTap:Fire() end
    task.wait(.23)
end
local function buy(def)
    local d=A.items[def]
    local start=p.gold
    press(d.name,d.tier)
    press("Comprar")
    press("Confirmar")
    waitFor("compra de "..def,function()return p.gold==start-A.price(def) and p.pack[#p.pack].def==def end)
    return p.pack[#p.pack].uid
end
local function offer(def)
    press(A.items[def].name,A.items[def].tier)
    waitFor("objeto en oferta",function()return packet.trade and packet.trade.mine.def==def end)
end
local function ready()
    press("Marcar listo")
    waitFor("doble revisión",function()
        local t=packet.trade
        return t and t.mine.locked and t.theirs.locked
    end)
end
local function invite(who)
    if id==who then
        press("Comercio");press(peer);press("Invitar a ")
    else
        press("Aceptar invitación")
    end
    waitFor("oferta abierta",function()return packet.trade and packet.trade.open end)
end
local function complete(gold,def1,def2)
    ready()
    press("Confirmar intercambio")
    waitFor("cierre",function()return not packet.trade and p.gold==gold and #p.pack==2 end)
    local defs={}
    for _,v in p.pack do defs[v.def]=v.uid end
    assert(defs[def1] and defs[def2] and defs[def1]~=defs[def2],"piezas incorrectas")
    return defs
end
local function run()
    waitFor("dos jugadores",function()return p and packet.peers and #packet.peers==1 end,100)
    peer=packet.peers[1].name
    assert(id==1 or id==2)
    local first=id==1
    assert(p.gold==2000 and #p.pack==0)
    press("Mercado")
    local original=buy(if first then 8 else 57)
    local dagger=buy(if first then 15 else 14)
    assert(p.gold==1675)
    sync("Dos compras")
    invite(1)
    if first then offer(8) end
    sync("Espadas")
    if not first then
        offer(57)
        for n=1,3 do
            press("+5 oro")
            waitFor("oro",function()return packet.trade.mine.gold==n*5 end)
        end
    end
    sync("Casco + 15 de oro")
    local own,other=if first then 8 else 57,if first then 57 else 8
    waitFor("dos ofertas",function()return packet.trade.mine.def==own and packet.trade.theirs.def==other end)
    local result=complete(if first then 1690 else 1660,other,if first then 15 else 14)
    assert(not A.get(p,original))
    local received=result[other]
    sync("Primer intercambio")
    invite(2)
    if first then offer(15);press("+5 oro") end
    sync("Dagas raras + 5")
    if not first then offer(14) end
    sync("Dagas poco comunes")
    ready()
    if first then press("Confirmar intercambio") end
    waitFor("primera firma",function()
        return (if first then packet.trade.mine else packet.trade.theirs).confirmed
    end)
    sync("Una sola firma")
    if not first then press("+5 oro");press("+5 oro") end
    waitFor("invalidación de firmas",function()
        local t=packet.trade
        return t and not t.mine.locked and not t.theirs.locked and not t.mine.confirmed and not t.theirs.confirmed and
            (if first then t.theirs else t.mine).gold==10
    end)
    assert(A.get(p,dagger))
    sync("Cambio de oferta validado")
    local finalGold=if first then 1695 else 1655
    local incoming=if first then 14 else 15
    result=complete(finalGold,other,incoming)
    assert(not A.get(p,dagger) and result[other]==received)
    sync("Segundo intercambio")
    invite(1)
    if first then offer(57) end
    sync("Revisar cancelación")
    ready()
    if not first then press("Confirmar intercambio") end
    waitFor("firma antes de cancelar",function()return (if first then packet.trade.theirs else packet.trade.mine).confirmed end)
    sync("Cancelar después de una firma")
    if first then press("Cancelar") end
    waitFor("cancelación",function()return not packet.trade end)
    assert(p.gold==finalGold and A.get(p,received)==other and #p.pack==2)
    sync("Cancelación sin pérdidas")
    press("Equipo")
    press(A.items[other].name,A.items[other].tier)
    press("Equipar")
    waitFor("pieza equipada",function()return A.worn(p,received) end)
    sync("Equipo recibido en uso")
    invite(2)
    assert(not find(A.items[other].name,A.items[other].tier),"apareció una pieza equipada")
    sync("Edición simultánea")
    press("+5 oro",nil,2)
    waitFor("10 de oro de ambos",function()
        return packet.trade.mine.gold==10 and packet.trade.theirs.gold==10
    end)
    sync("10 de oro de cada lado")
    press("−5 oro",nil,3)
    waitFor("sin saldos negativos",function()
        return packet.trade.mine.gold==0 and packet.trade.theirs.gold==0
    end)
    sync("Ambas ofertas en cero")
    if first then
        -- Multiple clicks before the next snapshot must not silently lose gold increments.
        press("+5 oro",nil,5)
        task.wait(.6)
        tell("Ráfaga · esperado 25 · recibido "..packet.trade.mine.gold)
    end
    sync("Revisar los pulsos de oro")
    waitFor("25 de oro tras 5 pulsos",function()return (if first then packet.trade.mine else packet.trade.theirs).gold==25 end,4)
    ready()
    press("Confirmar intercambio")
    waitFor("pago",function()return not packet.trade and p.gold==(if first then 1670 else 1680) end)
    assert(#p.pack==2 and A.get(p,received)==other and A.worn(p,received))
    sync("Pago de oro")
    press("Mercado");press("Ir a vender")
    assert(not find(A.items[other].name,A.items[other].tier))
    press(A.items[incoming].name,A.items[incoming].tier)
    press("Vender");press("Confirmar")
    waitFor("reventa",function()return p.gold==(if first then 1710 else 1770) and #p.pack==1 end)
    assert(p.pack[1].uid==received and A.worn(p,received))
    press("Equipo")
    sync("Reventa")
    tell("PASS  ·  3 intercambios, 1 cancelación  ·  "..p.gold.." oro  ·  "..A.items[other].name)
end
local ok,err=pcall(run)
if not ok then
    status.BackgroundColor3=Color3.fromHex("812229")
    tell("FALLO  ·  "..tostring(err))
    warn("[TradeTest]",err)
end
