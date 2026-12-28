--!nocheck
-- SetupPlace: run once in a new place (Edit mode). Safe to run again: it makes what is missing and never touches your own sets or characters.
--   print(require(game.ServerStorage.ShortsKit.SetupPlace:Clone()).run())
-- Makes the folders every video uses, cuts the ground shapes, writes the light, makes the two portrait screens and the small demo film.
local M = {}
local function folder(parent, name, class)
	local f = parent:FindFirstChild(name)
	if not f then f = Instance.new(class or "Folder"); f.Name = name; f.Parent = parent end
	return f
end
-- the portrait screens: the 3:4 one IS the video frame, the 9:16 one is for thumbnails
function M.devices()
	local D = game:GetService("StudioDeviceSimulatorService"); local have = D:GetDeviceListAsync()
	for name, w in {["Shorts 3x4"] = 1440, ["Shorts 9x16"] = 1920} do
		if not table.find(have, name) then D:CreateDeviceAsync({Name = name, Width = w, Height = 1080, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Tablet}) end
	end
	D:SetDeviceAsync("Shorts 3x4"); D:SetOrientationAsync(Enum.ScreenOrientation.Portrait); D:SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.FitToWindow)
	return D:GetDeviceAsync()
end
function M.run(o)
	o = o or {}
	assert(not game:GetService("RunService"):IsRunning(), "SetupPlace: stop the game first, it works in Edit mode")
	local RS, SS, log = game.ReplicatedStorage.ShortsKit, game.ServerStorage.ShortsKit, {}
	folder(folder(workspace, "World"), "Places"); folder(workspace, "Cast"); folder(RS, "Props")
	for _, n in {"Stash", "Rooms", "PropLib"} do folder(SS, n) end
	for name, mod in {FootPrints = "FootPrintShapes", LawnShapes = "LawnKit", DigShapes = "DigKit"} do
		if o.again or not RS:FindFirstChild(name) then require(RS[mod]:Clone()).build(); table.insert(log, "cut " .. name) end
	end
	require(RS.ShaderLight:Clone()).base()
	game.StarterGui.ScreenOrientation = Enum.ScreenOrientation.Portrait   -- else Play opens in landscape
	game.Players.CharacterAutoLoads = false                              -- nobody spawns into the film
	pcall(function() workspace.StreamingEnabled = false end)
	if o.demo ~= false then
		local Demo = require(SS.DemoSet:Clone())
		if o.again or not workspace.World:FindFirstChild("DemoYard") then Demo.build(); table.insert(log, "built the demo yard") end
		if o.again or not workspace.Cast:FindFirstChild("BO") then
			local ok, err = pcall(Demo.cast); table.insert(log, ok and "made BO and MIA" or "NO CHARACTERS: " .. tostring(err))
		end
	end
	local ok, d = pcall(M.devices); table.insert(log, ok and "screen: " .. tostring(d) or "NO PORTRAIT SCREEN: " .. tostring(d))
	return table.concat(log, "\n")
end
-- take the demo out when you do not need it any more
function M.removeDemo()
	for _, n in {"BO", "MIA"} do local m = workspace.Cast:FindFirstChild(n); if m then m:Destroy() end end
	for _, p in {workspace.World:FindFirstChild("DemoYard"), workspace.World.Places:FindFirstChild("yard")} do p:Destroy() end
end
return M
