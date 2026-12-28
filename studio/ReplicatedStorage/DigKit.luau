--!nocheck
-- DigKit: dug-up ground with depth, for lawns and beaches. Our own cut shapes, no particles, tones from DepthKit.
-- at = CFrame on the ground, Y up. Everything goes into a new Model that is returned; the ground itself is not cut, the dark floor and the raised rim make the hole.
--   G.build()   once in Edit: cuts the clods and heaps (ReplicatedStorage.ShortsKit.DigShapes)
--   G.hole(parent, at, r, {ground = "lawn" | "sand", seed = n, open = true | false})   open = false: filled in again (somebody is buried in it: head, legs...)
--   G.pile(parent, at, r, {ground =, seed =})      the heap of dirt beside a hole
--   G.crumbs(parent, at, r0, r1, n, {ground =, seed =})      loose bits thrown around
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, cos, sin = math.pi, math.cos, math.sin
local RS = game.ReplicatedStorage.ShortsKit
local D = require(game:GetService("RunService"):IsRunning() and RS.DepthKit or RS.DepthKit:Clone())
local G = {}
G.SOIL = Color3.fromRGB(150, 100, 68)
G.SAND = Color3.fromRGB(243, 223, 166)   -- beach sand
G.TURF = Color3.fromRGB(110, 196, 76)    -- lawn
local function look(o) o = o or {}; local sand = o.ground == "sand"; return D.tones(sand and G.SAND or G.SOIL), sand, Random.new(o.seed or 1) end
local function model(parent, name, at) local m = Instance.new("Model"); m.Name = name; m.WorldPivot = at; m.Parent = parent; return m end

-- shapes are about 1 wide and stand on y = 0
function G.build()
	local old = RS:FindFirstChild("DigShapes"); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = "DigShapes"
	for i, q in {{6, 0.5, 0.26, 0.62}, {5, 0.5, 0.2, 0.7}, {7, 0.5, 0.32, 0.5}} do local u = D.frustum(q[1], q[2], q[3], q[4], i); u.Name = "Clod" .. i; u.Parent = f end
	for i, q in {{11, 0.5, 0.36, 0.16}, {10, 0.4, 0.24, 0.17}, {8, 0.28, 0.07, 0.17}} do local u = D.frustum(q[1], q[2], q[3], q[4], i * 0.9); u.Name = "Heap" .. i; u.Parent = f end
	f.Parent = RS; return #f:GetChildren()
end
local function put(m, kind, name, size, cf, color)   -- size = width, height factor
	local s = RS.DigShapes[kind]; local p = s:Clone(); p.Name = name; p.Size = s.Size * V(size.X, size.Y, size.Z); p.Color = color; p.CastShadow = true
	p.CFrame = cf * CF(0, p.Size.Y / 2, 0); p.Parent = m; return p
end

function G.crumbs(parent, at, r0, r1, n, o)
	local t, _, r = look(o); local m = model(parent, "Crumbs", at)
	for i = 1, n do local a, q, s = r:NextNumber(0, 2 * pi), r:NextNumber(r0, r1), r:NextNumber(0.14, 0.4)
		put(m, "Clod" .. (i % 3 + 1), "Crumb", V(s * 1.15, s, s), at * CF(cos(a) * q, -s * 0.12, sin(a) * q) * A(r:NextNumber(-0.3, 0.3), r:NextNumber(0, 6), 0), i % 3 == 0 and t.main2 or i % 3 == 1 and t.main or t.dark) end
	return m
end

function G.hole(parent, at, r, o)
	o = o or {}; local t, sand, rnd = look(o); local m = model(parent, "Hole", at)
	local deep = t.dark:Lerp(Color3.new(0.1, 0.05, 0.06), sand and 0.3 or 0.55)
	local function disc(name, q, y, h, c, z) D.part(m, name, V(h, q * 2, q * 2), at * CF(0, y, z or 0) * A(0, 0, pi / 2), c).Shape = Enum.PartType.Cylinder end
	if o.open == false then   -- loose ground patted flat: two low steps, darker at the foot
		put(m, "Heap1", "FillDark", V(r * 2.3, r * 0.9, r * 2.3), at, t.dark); put(m, "Heap1", "Fill", V(r * 2, r * 1.5, r * 2), at * A(0, 0.3, 0), t.main2)
	else disc("Wall", r * 1.05, 0.03, 0.06, t.dark); disc("Deep", r * 0.82, 0.05, 0.06, deep, r * 0.08) end
	-- the rim: a dark row outside and low, a lighter row over it, turned so the dark one shows in the gaps
	local n = math.max(10, math.floor(r * 8)); local wide, low = sand and 1.55 or 1, sand and 0.5 or 1   -- sand slumps: wide, low, soft heaps
	for i = 1, n do
		local a = i / n * 2 * pi; local s = r * rnd:NextNumber(0.46, 0.62)
		put(m, "Clod" .. (i % 3 + 1), "RimDark", V(s * 1.15 * wide, s * 0.7 * low, s * 1.15 * wide), at * CF(cos(a) * r * 1.2, -0.03, sin(a) * r * 1.2) * A(0, i * 1.7, 0), t.dark)
		local b = a + pi / n; local s2 = r * rnd:NextNumber(0.42, 0.6)
		put(m, "Clod" .. ((i + 1) % 3 + 1), "Rim", V(s2 * 1.1 * wide, s2 * rnd:NextNumber(0.85, 1.15) * low, s2 * 1.1 * wide), at * CF(cos(b) * r * 1.06, -0.02, sin(b) * r * 1.06) * A(rnd:NextNumber(-0.15, 0.15), i * 2.3, rnd:NextNumber(-0.15, 0.15)), i % 4 == 0 and t.light or i % 2 == 0 and t.main or t.main2)
	end
	if not sand then   -- torn turf: flaps of lawn folded outward, soil under them
		local g = D.tones(G.TURF); local k = math.floor(n * 0.6)
		for i = 1, k do local a = i / k * 2 * pi + rnd:NextNumber(-0.2, 0.2); local s = r * rnd:NextNumber(0.36, 0.5)
			local c = at * CF(cos(a) * r * 1.5, s * 0.16, sin(a) * r * 1.5) * A(0, -a, 0) * A(0, 0, rnd:NextNumber(0.2, 0.5)) * A(0, rnd:NextNumber(-0.5, 0.5), 0)
			put(m, "Clod3", "TurfSoil", V(s * 1.15, s * 0.5, s * 1.05), c * CF(0, -s * 0.2, 0), t.dark)
			put(m, "Clod3", "Turf", V(s * 1.3, s * 0.42, s * 1.2), c, i % 2 == 0 and g.main2 or g.dark:Lerp(g.main, 0.55)) end
	end
	G.crumbs(m, at, r * 1.5, r * 2.3, math.floor(r * 8), o)
	return m
end

function G.pile(parent, at, r, o)
	local t, _, rnd = look(o); local m = model(parent, "Pile", at)
	put(m, "Heap1", "FootDark", V(r * 2.35, r * 2.0, r * 2.2), at, t.dark); put(m, "Heap1", "Foot", V(r * 2.2, r * 2.4, r * 2.05), at * A(0, 0.29, 0), t.main2)
	put(m, "Heap2", "MidDark", V(r * 2.3, r * 2.4, r * 2.15), at * CF(0, r * 0.3, 0), t.dark); put(m, "Heap2", "Mid", V(r * 2.2, r * 2.5, r * 2.05), at * CF(0, r * 0.36, 0) * A(0, 0.31, 0), t.main)
	put(m, "Heap3", "Top", V(r * 2.2, r * 2.6, r * 2.1), at * CF(0, r * 0.74, 0), t.light)
	for i = 1, 12 do local a = i * 2.4; local h = i / 13; local q = r * (1.02 - h * 0.72); local s = r * rnd:NextNumber(0.2, 0.36)
		put(m, "Clod" .. (i % 3 + 1), "Clod", V(s * 1.15, s, s), at * CF(cos(a) * q, h * r * 0.86 - 0.05, sin(a) * q) * A(0.2, a, 0.2), i % 3 == 0 and t.light or i % 3 == 1 and t.main or t.main2) end
	G.crumbs(m, at, r * 1.15, r * 1.7, 9, o)
	return m
end
return G
