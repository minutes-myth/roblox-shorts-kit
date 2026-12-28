--!nocheck
-- FootPrintShapes
-- Cuts one print per sole shape out of snow: a bevelled rim whose hole is the exact outline of the shoe, and a shaded floor.
-- Run build() in Edit once; the pieces are kept in ReplicatedStorage.ShortsKit.FootPrints and cloned by SnowFeet.
-- A new kind of shoe = one more outline here (x right, z back, toe at -z, measured from the middle of the leg's bottom).
local V, CF = Vector3.new, CFrame.new
local M = {RIM = 0.13, WIDE = 0.3}
local function rect(x0, x1, z0, z1, c, toe)   -- corners cut by c, the toe corners by `toe`
	toe = toe or c
	return {{x0 + toe, z0}, {x1 - toe, z0}, {x1, z0 + toe}, {x1, z1 - c}, {x1 - c, z1}, {x0 + c, z1}, {x0, z1 - c}, {x0, z0 + toe}}
end
M.OUT = {
	Box = rect(-0.52, 0.52, -0.52, 0.52, 0.05),              -- bare R6 foot
	SneakerR = rect(-0.25, 0.57, -2.03, -0.22, 0.1, 0.24),   -- snowman sneakers sit outside and ahead of the leg
	SneakerL = rect(-0.57, 0.25, -2.03, -0.22, 0.1, 0.24),
	-- marks that are not feet
	Seat = rect(-1.05, 1.05, -2.45, 0.55, 0.08),             -- somebody sitting: seat and both legs
	Twig = rect(-0.3, 0.3, -1.2, 0.05, 0.12, 0.2),           -- a small fallen branch
	Trunk = rect(-0.36, 0.36, -0.36, 0.36, 0.2),             -- a standing tree
	Scoop = rect(-0.55, 0.55, -0.45, 0.45, 0.26),            -- a handful of snow taken out
	Tree = {{-0.35, -6.3}, {0.35, -6.3}, {1.35, -0.5}, {1.05, 0.1}, {-1.05, 0.1}, {-1.35, -0.5}},   -- the lying tree, tip at -z
}
local function solid(out, y0, y1, slope)   -- a convex prism: a block with every edge planed off (slope = the bevel)
	local x0, x1, z0, z1 = 9, -9, 9, -9
	for _, p in out do x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2]) end
	local function block(size, cf) local p = Instance.new("Part"); p.Anchored = true; p.Material = Enum.Material.SmoothPlastic; p.Size, p.CFrame = size, cf; p.Parent = workspace; return p end
	local g = slope and M.WIDE + 0.05 or 0.05
	local b = block(V(x1 - x0 + g * 2, y1 - y0, z1 - z0 + g * 2), CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
	local cut = {}
	for i, p in out do
		local q = out[i % #out + 1]
		local a, c = V(p[1], 0, p[2]), V(q[1], 0, q[2])
		local n = (c - a).Unit:Cross(V(0, 1, 0)); local mid = (a + c) / 2
		if n:Dot(mid - V((x0 + x1) / 2, 0, (z0 + z1) / 2)) < 0 then n = -n end
		local at, up = mid, n
		if slope then at = mid + n * 0.035 + V(0, y1, 0); up = (n * (y1 - 0) + V(0, M.WIDE, 0)).Unit end
		table.insert(cut, block(V(8, 4, 8), CFrame.lookAt(at + up * 2, at + up * 3) * CFrame.Angles(math.pi / 2, 0, 0)))
	end
	local u = b:SubtractAsync(cut); b:Destroy(); for _, c in cut do c:Destroy() end
	return u
end
function M.build()
	local R = game.ReplicatedStorage.ShortsKit
	local old = R:FindFirstChild("FootPrints"); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = "FootPrints"
	for name, out in M.OUT do
		local rim, hole = solid(out, -0.1, M.RIM, true), solid(out, -0.3, 0.4)
		rim.Parent = workspace; hole.Parent = workspace
		local ring = rim:SubtractAsync({hole}); rim:Destroy(); hole:Destroy()
		local floor = solid(out, -0.06, 0.014)
		local m = Instance.new("Model"); m.Name = name; m.WorldPivot = CF()
		for n, p in {Rim = ring, Floor = floor} do
			p.Name = n; p.UsePartColor = true; p.Anchored = true; p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
			p.Material = Enum.Material.SmoothPlastic; p.Color = n == "Rim" and Color3.fromRGB(236, 242, 253) or Color3.fromRGB(158, 180, 218); p.Parent = m
		end
		m.Parent = f
	end
	f.Parent = R; return f
end
return M
