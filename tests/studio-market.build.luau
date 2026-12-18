-- Lune builds a separate, unpublished QA place. Never included in the Rojo tree.
local r=require("@lune/roblox")
local fs=require("@lune/fs")
local place=r.deserializePlace(fs.readFile("Roblox TOP.rbxl"))
local gameScript=place.ServerScriptService.Game
local scripts=place.StarterPlayer.StarterPlayerScripts
local target="build/Comercio-local.rbxl"
local function replace(source,find,change)
    local first,last=source:find(find,1,true)
    assert(first,"QA anchor missing: "..find)
    return source:sub(1,first-1)..change..source:sub(last+1)
end
local guard='if not game:GetService("RunService"):IsStudio() then return end\n'
local code=replace(gameScript.Source,"if game.GameId~=0 then","if false then")
code=replace(code,'    users[player]=user','    user.profile.gold=2000\n    users[player]=user')
gameScript.Source=guard..code..[[
-- The barrier is for sequencing only. It never changes inventory or gameplay.
local barrier=RS:WaitForChild("TradeTestStep")
local steps={}
barrier.OnServerEvent:Connect(function(player,n)
    local u=users[player]
    steps[u.id]=n
    if steps[1]==n and steps[2]==n then
        barrier:FireAllClients(n)
        for _,v in users do
            local pieces={}
            for _,copy in v.profile.pack do table.insert(pieces,copy.uid.."="..copy.def) end
            print("[TradeTest] checkpoint",n,v.id,v.profile.gold,table.concat(pieces,","))
        end
    end
end)
]]
local signal=r.Instance.new("RemoteEvent")
signal.Name="TradeTestStep";signal.Parent=place.ReplicatedStorage
-- Expose the same callbacks as Activated only inside the local test fixture.
scripts.HUD.Source=replace(scripts.HUD.Source,"b.Activated:Connect(fn);b.Parent=p",[[
b.Activated:Connect(fn)
    local tap=Instance.new("BindableEvent")
    tap.Name="TestTap";tap.Event:Connect(fn);tap.Parent=b
    b.Parent=p]])
local driver=r.Instance.new("LocalScript")
driver.Name="TradeTest"
driver.Source=guard..fs.readFile("tests/studio-market.client.luau")
driver.Parent=scripts
place.Lighting.Technology=r.Enum.Technology.Voxel
fs.writeFile(target,r.serializePlace(place))
print("Studio test only",target)
