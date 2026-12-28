-- SkinServer: builds SkinKit skins for the client during Play (the client has almost no editable-mesh memory). Studio only.
if not game:GetService("RunService"):IsStudio() then return end
local RS = game.ReplicatedStorage
local folder = Instance.new("Folder"); folder.Name = "SkinCache"
local bake = Instance.new("RemoteFunction"); bake.Name = "Bake"; bake.Parent = folder
local n = 0
bake.OnServerInvoke = function(_, s)
	n += 1; local name = "Skin" .. n
	local skin = require(RS.ShortsKit.SkinKit).build(s)
	skin.part.Name = name; skin.part.Parent = folder
	return name, skin.center.Position, skin.tris
end
folder.Parent = RS
