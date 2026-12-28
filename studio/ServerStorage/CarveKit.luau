--!nocheck
-- CarveKit: carves chunky, chamfered cartoon shapes in Studio (Edit only) and joins many pieces into one part, so a prop costs 1-4 parts.
--   box(size, cf, color, shape)            a plain SmoothPlastic part (not parented)
--   solid(min, max, planes, extraKnives, color)   a box cut by planes {{point, outward normal}, ...};  planesOf(min, max, chamfer) gives the chamfers
--   carve(part, {cutters})  join({parts})  finish(part, name, keepColours, smooth)   keepColours = every piece keeps its own colour
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local SP = Enum.Material.SmoothPlastic
local WHITE = rgb(250, 250, 252)
local GS = game:GetService("GeometryService")
local function box(size, cf, color, shape) local p = Instance.new("Part"); p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color or WHITE; p.Material = SP; p.TopSurface, p.BottomSurface = 0, 0; if shape then p.Shape = shape end; return p end
local CYL = Enum.PartType.Cylinder
local function finish(u, name, keep, smooth) u.Name = name; u.Anchored = true; u.CanCollide, u.CanTouch, u.CanQuery = false, false, false; u.Material = SP; if u:IsA("UnionOperation") then u.UsePartColor = not keep; u.SmoothingAngle = smooth or 0 end; return u end
-- a big block whose face lies on the plane (point p, outward normal n): what it covers is cut away
local function knife(p, n) n = n.Unit; return box(V(90, 90, 90), CFrame.lookAt(p + n * 45, p + n * 90, math.abs(n.Y) > 0.99 and V(1, 0, 0) or V(0, 1, 0)), WHITE) end
-- convex solid: a box cut by planes; ch = chamfer on its edges
local function planesOf(a, b, ch, skip)
	local t = {}; skip = skip or {}
	if ch and ch > 0 then
		for _, s in {-1, 1} do local x = s < 0 and a.X or b.X
			for _, q in {-1, 1} do local z, y = q < 0 and a.Z or b.Z, q < 0 and a.Y or b.Y
				table.insert(t, {V(x - s * ch, 0, z), V(s, 0, q)}); if not (skip.bottom and q < 0) then table.insert(t, {V(x - s * ch, y, 0), V(s, q, 0)}) end end end
		if not skip.ends then for _, q in {-1, 1} do for _, r in {-1, 1} do local z, y = q < 0 and a.Z or b.Z, r < 0 and a.Y or b.Y; if not (skip.bottom and r < 0) then table.insert(t, {V(0, y, z - q * ch), V(0, r, q)}) end end end end
	end
	return t
end
local function carve(base, cutters) if #cutters == 0 then return base end; local u = GS:SubtractAsync(base, cutters, {CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false}); return type(u) == "table" and u[1] or u end
local function solid(a, b, planes, extra, color)
	local k = extra or {}; for _, p in planes do table.insert(k, knife(p[1], p[2])) end; if color then for _, c in k do c.Color = color end end   -- cut faces take the knife's colour
	return carve(box(b - a, CF((a + b) / 2), color), k)
end
local function join(list) if #list == 1 then return list[1] end; local first = table.remove(list, 1); local u = GS:UnionAsync(first, list, {CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise, SplitApart = false}); return type(u) == "table" and u[1] or u end

local function ball(d, cf, color) return box(typeof(d) == "number" and V(d, d, d) or d, cf, color, Enum.PartType.Ball) end
local function post(r, h, cf, color) return box(V(h, r * 2, r * 2), cf * A(0, 0, math.pi / 2), color, CYL) end   -- upright cylinder, cf = its middle
local function words(p, face, str, color, px) local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = px or 40; g.LightInfluence = 1; g.Parent = p; local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(0.9, 0.84); l.Position = UDim2.fromScale(0.05, 0.08); l.Text = str; l.TextScaled = true; l.TextColor3 = color; l.Font = Enum.Font.FredokaOne; l.Parent = g; return g end
return {box = box, knife = knife, planesOf = planesOf, carve = carve, solid = solid, join = join, finish = finish, ball = ball, post = post, words = words, CYL = CYL}
