--!nocheck
-- DemoSet: the yard and the two people of the demo film. An example of a <Prefix>Set module: a frame, a few helpers, and everything stands ON the ground.
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad = math.rad
local M = {}
local AT = CFrame.lookAt(V(0, 0, 0), V(0, 0, 1))   -- the place: floor level, front = the way the camera looks
function M.build()
	local W = workspace.World; local old = W:FindFirstChild("DemoYard"); if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = "DemoYard"; m:SetAttribute("Outdoors", true)
	-- x = right in the picture, y = up, d = away from the camera
	local function part(name, size, x, y, d, color, o)
		o = o or {}
		local p = Instance.new("Part"); p.Name, p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = name, true, false, false, o.shadow ~= false
		p.TopSurface, p.BottomSurface = 0, 0; p.Material = Enum.Material.SmoothPlastic; p.Color = color
		p.Size = size; p.CFrame = AT * CF(x, y, -d) * (o.rot or CF())
		if o.shape == "cyl" then p.Shape = Enum.PartType.Cylinder; p.CFrame *= A(0, 0, rad(90)) end
		p.Parent = m; return p
	end
	part("Lawn", V(160, 1, 120), 0, -0.5, 30, rgb(122, 200, 86)):SetAttribute("Lawn", true)
	part("Path", V(160, 0.12, 5), 0, 0, 9, rgb(236, 214, 176))
	-- a fence: posts, two rails, boards with a small gap
	for i = -9, 9 do part("Post", V(0.5, 4.2, 0.5), i * 6, 2.1, 14.4, rgb(232, 226, 214)) end
	for _, y in {1.2, 3.1} do part("Rail", V(112, 0.4, 0.24), 0, y, 14.1, rgb(232, 226, 214)) end
	for i = -46, 46 do part("Board", V(0.9, 3.6 + (i % 2) * 0.14, 0.18), i * 1.2, 1.95, 13.86, i % 2 == 0 and rgb(250, 246, 238) or rgb(242, 236, 226)) end
	-- the table: foot, column, top with a rim
	part("Foot", V(0.24, 1.7, 1.7), 1.7, 0.12, 0.6, rgb(120, 84, 62), {shape = "cyl"}); part("Column", V(2.3, 0.44, 0.44), 1.7, 1.3, 0.6, rgb(148, 104, 74), {shape = "cyl"})
	part("Top", V(0.26, 3, 3), 1.7, 2.55, 0.6, rgb(250, 128, 92), {shape = "cyl"}); part("Rim", V(0.16, 3.2, 3.2), 1.7, 2.46, 0.6, rgb(226, 100, 70), {shape = "cyl"})
	part("Plate", V(0.08, 1.3, 1.3), 1.0, 2.72, 0.3, rgb(248, 249, 252), {shape = "cyl"})
	m.Parent = W
	local L = require(game.ServerStorage.ShortsKit.LowTrees:Clone())
	for i, q in {{"Round", 17, -9, 20}, {"Birch", 20, 8, 22}, {"Oak", 21, 21, 25}, {"PineTall", 23, -22, 27}} do
		local t = L.new(q[1], q[2], i % 3); t:PivotTo(AT * CF(q[3], 0, -q[4]) * A(0, i * 1.3, 0)); t.Parent = m
	end
	for i, x in {-5.5, 3.2, 12.5, -14} do local b = L.bush(i % 2 == 0 and "Flower" or "Round", i % 3); b:PivotTo(AT * CF(x, 0, -12.2) * A(0, i, 0)); b.Parent = m end
	local pl = W.Places:FindFirstChild("yard") or Instance.new("Part")
	pl.Name, pl.Anchored, pl.CanCollide, pl.CanQuery, pl.Transparency, pl.Size = "yard", true, false, false, 1, V(2, 0.2, 2); pl.CFrame = AT * CF(0, 0.1, 0); pl.Parent = W.Places
	return m
end
function M.cast()
	local C = require(game.ServerStorage.ShortsKit.CastKit:Clone())
	C.make("BO", {hair = {63690008}, shirt = 607785314, pants = 398633812, skin = rgb(255, 214, 184), teeth = "gap", freckles = true})
	C.make("MIA", {hair = {451220849}, skin = {head = rgb(234, 184, 146), arms = rgb(234, 184, 146), torso = rgb(250, 200, 80), legs = rgb(84, 104, 190)}, girl = true})   -- plain colours work too
end
return M
