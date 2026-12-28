--!nocheck
-- DepthKit.
-- For EVERY model we build. Simple shapes, 3 or more tones of one colour as real layers.
--   D.tones(color)  -> {dark, main, main2, light}   dark = inside / underneath, main + main2 = neighbours in turn, light = top or edge
--   leafy things: ServerStorage.ShortsKit.LowTrees (stacked faceted layers, light on top, dark underneath). Never round balls.
--   D.frustum(sides, rBottom, rTop, height, turn) -> Union (Edit only)   a faceted skirt
--   D.tiers(parent, at, {{y, r, h}, ...}, color, capColor?)   (Edit only) stacked skirts like that tree; capColor = snow, icing...
--   D.check(root) -> text   one line per model that still reads flat ("FLAT ..."), or "PASS". A still in the 3x4 device decides, this only warns.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, cos, sin, clamp = math.pi, math.cos, math.sin, math.clamp
local SP = Enum.Material.SmoothPlastic
local D = {}

local function toward(h, goal, d) local x = (goal - h + 0.5) % 1 - 0.5; return (h + clamp(x, -d, d)) % 1 end
function D.tones(c)
	local h, s, v = c:ToHSV()
	if s < 0.12 and v > 0.8 then   -- white things shade to blue, never to grey
		return {dark = Color3.fromHSV(0.6, 0.2, v * 0.9), main = c, main2 = Color3.fromHSV(0.6, 0.07, v * 0.97), light = Color3.new(1, 1, 1)}
	end
	local warm = h < 0.18 or h > 0.9                -- warm colours shade to red, the others to blue; light goes toward yellow
	local s0 = s < 0.06 and s or nil                 -- greys stay grey
	return {
		dark = Color3.fromHSV(toward(h, warm and 0 or 0.62, 0.035), s0 or clamp(s * 1.12, 0, 1), v * (s < 0.45 and v > 0.85 and 0.8 or 0.64)),   -- pale things (sand, cream) shade softly
		main = c,
		main2 = Color3.fromHSV(h, s, v * 0.9),
		light = Color3.fromHSV(toward(h, 0.15, 0.02), s0 or s * 0.78, clamp(v * 1.2 + 0.04, 0, 1)),
	}
end

local function part(parent, name, size, cf, color, egg, shadow)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Material = SP; p.TopSurface, p.BottomSurface = 0, 0; p.Size, p.CFrame, p.Color = size, cf, color; p.CastShadow = shadow or false
	if egg then local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p end
	p.Parent = parent; return p
end
D.part = part

function D.frustum(n, rb, rt, h, turn)
	local tmp = Instance.new("Folder"); tmp.Name = "DepthKitTmp"; tmp.Parent = workspace
	local function block(size, cf) return part(tmp, "b", size, cf, Color3.new(1, 1, 1)) end
	local k = cos(pi / n); local base = block(V(rb * 2.2, h, rb * 2.2), CF(0, h / 2, 0)); local cut = {}; local w = rb * 3 + h
	for i = 0, n - 1 do
		local a = i / n * 2 * pi + turn; local out = V(cos(a), 0, sin(a)); local up = (out * h + V(0, (rb - rt) * k, 0)).Unit; local at = out * (rb * k)
		table.insert(cut, block(V(w, w, w), CFrame.lookAt(at + up * (w / 2), at + up * w)))
	end
	local ok, u = pcall(function() return base:SubtractAsync(cut) end); tmp:Destroy(); if not ok then error("DepthKit.frustum: " .. tostring(u)) end
	u.UsePartColor = true; u.SmoothingAngle = 0; u.Material = SP; u.Anchored = true; u.CanCollide, u.CanTouch, u.CanQuery = false, false, false
	return u
end

function D.tiers(parent, at, list, color, cap)
	local t, n = D.tones(color), 9; local st = pi / n; local c = cap and D.tones(cap)
	for k, q in list do
		local y, r, h = q[1], q[2], q[3]; local turn = k * 0.7; local tip = k == #list and 0.02 or r * 0.24
		local function add(name, u, dy, col, shadow) u.Name = name; u.CFrame = at * (u.CFrame + V(0, y + dy, 0)); u.Color = col; u.CastShadow = shadow or false; u.Parent = parent end
		add("Dark", D.frustum(n, r, tip, h, turn), 0, t.dark, true)
		add("Main", D.frustum(n, r * 0.985, tip, h, turn + st), h * 0.06, k % 2 == 0 and t.main or t.main2)
		local hs = h * 0.62; local r0 = r + (tip - r) * 0.36
		if c then
			add("CapDark", D.frustum(n, r0 * 1.06, tip * 1.25, hs, turn), h * 0.38, c.dark)
			add("Cap", D.frustum(n, r0 * 1.02 + r * 0.03, tip * 1.3 + r * 0.02, hs, turn + st), h * 0.4 + 0.02, c.main)
		else add("Light", D.frustum(n, r0 * 1.02, tip * 1.2, hs, turn), h * 0.4, t.light) end
	end
	return parent
end

-- flat = the colour that covers the most has no clearly darker or lighter tone of its own family beside it
local function lum(c) return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B end
local function kin(a, b) local h1, s1 = a:ToHSV(); local h2, s2 = b:ToHSV(); if s1 < 0.12 or s2 < 0.12 then return math.abs(s1 - s2) < 0.3 end; local d = math.abs(h1 - h2); return math.min(d, 1 - d) < 0.1 end
function D.flat(m)
	local list, unknown = {}, 0
	for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.9 then
		if p:IsA("MeshPart") and (p.TextureID ~= "" or p:FindFirstChildOfClass("SurfaceAppearance")) or p:IsA("UnionOperation") and not p.UsePartColor then unknown += 1
		else local s = p.Size; local w = s.X * s.Y + s.Y * s.Z + s.X * s.Z; local hit; for _, q in list do if math.abs(lum(q.c) - lum(p.Color)) < 0.02 and kin(q.c, p.Color) then hit = q end end
			if hit then hit.w += w else table.insert(list, {c = p.Color, w = w}) end end
	end end
	if #list == 0 then return nil, unknown end
	table.sort(list, function(a, b) return a.w > b.w end); local top, lo, hi, n = list[1], 1, 0, 0
	for _, q in list do if q.w > top.w * 0.04 and kin(q.c, top.c) then n += 1; lo = math.min(lo, lum(q.c)); hi = math.max(hi, lum(q.c)) end end
	return n < 3 or hi - lo < 0.1, unknown, n, hi - lo
end
function D.check(root)
	local out, n, look = {}, 0, 0; local list = root:IsA("Model") and {root} or {}
	if #list == 0 then for _, m in root:GetDescendants() do if m:IsA("Model") and not m:FindFirstAncestorWhichIsA("Model") and not m:FindFirstChildOfClass("Humanoid") then table.insert(list, m) end end end
	for _, m in list do local f, unknown, tones, spread = D.flat(m); n += 1
		if f == nil or (f and unknown > 0) then look += 1; table.insert(out, "LOOK " .. m.Name .. ": painted or textured pieces, judge it on a still")
		elseif f then table.insert(out, string.format("FLAT %s: %d tone(s), spread %.2f", m.Name, tones, spread)) end
	end
	if #out == 0 then return "PASS " .. n .. " model(s)" end
	return table.concat(out, "\n")
end
return D
