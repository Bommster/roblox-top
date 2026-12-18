local r=require("@lune/roblox")
local fs=require("@lune/fs")
local place=r.deserializePlace(fs.readFile("build/port.rbxl"))
local camera=r.Instance.new("Camera")
camera.Name="Camera"
camera.CFrame=r.CFrame.lookAt(r.Vector3.new(0,95,72),r.Vector3.new(0,2,0))
camera.Focus=r.CFrame.new(0,2,0)
camera.FieldOfView=53
camera.Parent=place.Workspace
place.Workspace.CurrentCamera=camera
fs.writeFile("Roblox TOP.rbxl",r.serializePlace(place))
