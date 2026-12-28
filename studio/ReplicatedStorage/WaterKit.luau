--!nocheck
-- WaterKit: every water looks like one street wave (W.wave): one smooth SOLID cartoon-blue skin that
-- flows, with white foam. Never loose balls ("those circles are not water"), never glass ("not too realistic").
--   Timed splashes, pours, drips, rings and the wave on a video's clock: WaterFx (it uses this kit).
--   W.wave(parent)                           THE approved wave, 14 wide, foam on its edge; w.pose(base CFrame, rise fn(i) 0..1.3, curl degrees)
--   W.waveAt(t, t0, o)                       its approved timing: returns rise fn, curl, up 0..1, fall 0..1, lay (multiply the base by it: tips the whole sheet over and drains it into the ground; bending or squashing it that far creased it)
--   W.look(part, alpha)                      the water material (smooth, solid, a little shine)
--   W.stream(parent, path, o)                a continuous running stream along path(u) 0..1 -> Vector3; s.pose(root CFrame, t)
--   W.surface(parent, R)                     a round pool surface with moving swells; f.pose(cf, t)
--   W.crown(parent, r, h, n)                 a splash crown (thin wall with fingers); c.pose(cf, u 0..1, k)
--   W.rings(parent, n)                       soft ripple rings; r.pose(i, cf, radius, alpha)
--   W.fountain(parent, c, topY, topR, poolY, poolR)   the whole thing; f.pose(t)
local RSI = game.ReplicatedStorage.ShortsKit
local Skin = require(RSI.SkinKit)
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local FAR = CF(36420, -90, 700)
local W = {FAR = FAR, WATER = rgb(112, 200, 250), DEEP = rgb(84, 182, 240), FOAM = rgb(236, 248, 255)}
local function c01(x) return math.clamp(x, 0, 1) end
function W.look(p, alpha, ref) p.Material = Enum.Material.SmoothPlastic; p.Transparency = alpha or 0; p.Reflectance = ref or 0.12; p.CastShadow = false; p.CanCollide, p.CanTouch, p.CanQuery = false, false, false; return p end
local function dup(s)   -- the same skin again without building it again
	local d = setmetatable({}, getmetatable(s)); for k, x in s do d[k] = x end
	d.part = s.part:Clone(); d.part.Parent = s.part.Parent; d.bones = {}; for n in s.bones do d.bones[n] = d.part:FindFirstChild(n) end; return d
end
W.dup = dup
local function frame(path, u) local p, q = path(u), path(u + 0.01); local d = q - p; if d.Magnitude < 1e-5 then d = V(0, -1, 0) end; d = d.Unit; return CFrame.lookAt(p, p + d, V(0, 0, 1)) end
-- a stream: swells sit one period apart along the path and travel exactly one period, so it runs for ever without a seam. The path stays in the XY plane
function W.stream(parent, path, o)
	o = o or {}; local K = o.K or 5; local r0, r1 = o.r0 or 0.24, o.r1 or 0.13; local U0, U1 = -1 / K, 1 + (o.tail or 0.6) / K
	local s = o.like
	if not s then
		local blobs, bones, foam = {}, {}, {}; local H = 1 / K / 4; local n = math.floor((U1 - U0) / H + 0.5)
		local function r(i) local u = c01(U0 + i * H); return (r0 + (r1 - r0) * u) * (1 + (o.swell or 0.2) * cos(i * pi / 2)) end
		for i = 0, n - 1 do local u = U0 + i * H; bones["s" .. i] = path(u); table.insert(blobs, {a = path(u), b = path(u + H), ra = r(i), rb = r(i + 1), bone = "s" .. i})
			if o.foam and i % 4 == 0 then local z = (i % 8 == 0 and 0.35 or -0.35) * r(i); for _, q in {{0, 0}, {0.5, 0.25}, {1, 0.1}} do table.insert(foam, {c = path(u + H * q[1]) + V(0, 0, z + q[2] * r(i)), r = V(2, 1, 0.42) * r(i)}) end end end
		s = Skin.build({name = "Stream", parent = parent, cell = o.cell or 0.085, soft = 0.12, weight = 0.16, base = o.color or W.WATER, blobs = blobs, bones = bones, paint = o.foam and {{color = W.FOAM, k = 0.05, blobs = foam}} or nil}); W.look(s.part, o.alpha); s.n, s.H, s.U0 = n, H, U0
	else s = dup(s) end
	s.part.CFrame = FAR
	local f, rest = {skin = s}, {}; for i = 0, s.n - 1 do rest[i] = frame(path, s.U0 + i * s.H):Inverse() end
	local w, ph = o.wob or 0.05, o.phase or 0
	function f.pose(root, t)
		if not root then if not f.off then f.off = true; s.part.CFrame = FAR end; return end
		f.off = false; local u0 = ((t * (o.speed or 1.4) + ph) % 1) / K; local D = {}
		for i = 0, s.n - 1 do local u = s.U0 + i * s.H + u0; local k = w * c01(u * 1.5)
			D["s" .. i] = root * CF(k * sin(t * 7 + u * 9 + ph * 6), 0, k * sin(t * 6.1 + u * 8 + ph * 9)) * frame(path, u) * rest[i] end
		s:deform(root, D)
	end
	return f
end
function W.surface(parent, R, o)
	o = o or {}; local blobs, bones, at = {}, {}, {}; local step = R / 3.2; local k = 0
	for i = -4, 4 do for j = -4, 4 do local x, z = (i + (j % 2) * 0.5) * step, j * step * 0.87; if math.sqrt(x * x + z * z) < R * 0.82 then k += 1; at["p" .. k] = V(x, 0, z); bones["p" .. k] = V(x, 0, z); table.insert(blobs, {c = V(x, -0.2, z), r = V(step * 0.95, 0.5, step * 0.95), bone = "p" .. k}) end end end
	local s = Skin.build({name = "PoolSurface", parent = parent, cell = R / 15, soft = 0.7, weight = 0.5, base = o.color or W.DEEP, blobs = blobs, bones = bones, cuts = {{plane = V(0, 1, 0), at = V(0, 0.1, 0), k = 0.1}, {plane = V(0, -1, 0), at = V(0, -0.24, 0)}}})
	W.look(s.part, o.alpha or 0, 0.14); s.part.CFrame = FAR; local f = {skin = s}
	function f.pose(cf, t)
		if not cf then if not f.off then f.off = true; s.part.CFrame = FAR end; return end
		f.off = false; local D = {}; local amp = o.amp or 0.05
		for n, p in at do local d = p.Magnitude; local a = d * 2.1 - t * 6 + p.X * 0.6; local b = p.Z * 1.7 + t * 3.3; local tilt = amp * 2.4
			D[n] = cf * CF(p) * CF(0, amp * (sin(a) + 0.6 * sin(b)), 0) * A(tilt * cos(b), 0, -tilt * cos(a)) * CF(-p) end
		s:deform(cf, D)
	end
	return f
end
-- thin wall of water with fingers: jumps up, opens like a cup, sinks back
function W.crown(parent, r, h, n, o)
	o = o or {}; n = n or 11; local blobs, bones = {}, {}; local th = r * 0.13
	local tips = {}; local tall = function(i) return 0.7 + 0.3 * sin((i % n) * 2.4 + 1) end
	for i = 0, n - 1 do local a = i / n * 2 * pi; local d = V(cos(a), 0, sin(a)); local H = h * tall(i); local e = (i + 1) / n * 2 * pi; local d2 = V(cos(e), 0, sin(e)); local H2 = h * tall(i + 1)
		bones["a" .. i] = d * r; bones["b" .. i] = d * r + V(0, H * 0.5, 0); bones["c" .. i] = d * r + V(0, H, 0)
		table.insert(blobs, {a = d * r, b = d * r + V(0, H * 0.5, 0), ra = th * 1.3, rb = th, bone = "a" .. i}); table.insert(blobs, {a = d * r + V(0, H * 0.5, 0), b = d * r + V(0, H * 0.86, 0), ra = th, rb = th * 0.7, bone = "b" .. i}); table.insert(blobs, {c = d * r + V(0, H, 0), r = th * 1.15, bone = "c" .. i})
		table.insert(tips, {c = d * r + V(0, H, 0), r = V(th * 1.7, H * 0.26, th * 1.7)}); for q = 0, 3 do local y = q / 3; table.insert(blobs, {a = d * r + V(0, H * 0.5 * y, 0), b = d2 * r + V(0, H2 * 0.5 * y, 0), ra = th * (1.25 - 0.45 * y), bone = (q < 2 and "a" or "b") .. i}) end end
	local s = Skin.build({name = "Crown", parent = parent, cell = math.max(r * 0.075, 0.03), soft = th * 1.1, weight = r * 0.16, base = o.color or W.WATER, blobs = blobs, bones = bones, paint = {{color = W.FOAM, k = 0.04, blobs = tips}}}); W.look(s.part, o.alpha or 0); s.part.CFrame = FAR
	local f = {skin = s}
	function f.pose(cf, u, k)   -- k = how much wider and higher than built
		if not cf or u <= 0 or u >= 1 then if not f.off then f.off = true; s.part.CFrame = FAR end; return end
		f.off = false; k = k or 1; local D = {}; local up = sin(pi * math.min(1, u ^ 0.62)); local open = 0.45 + 0.9 * (1 - (1 - u) ^ 2); local lean = 0.25 + 0.9 * u
		for i = 0, n - 1 do local a = i / n * 2 * pi; local d = V(cos(a), 0, sin(a)); local H = h * tall(i)
			local function set(b, y, out) D[b .. i] = cf * CF(d * r * (open * k + out * lean) + V(0, y * H * k * up - 0.5 * th - th * 3 * c01((u - 0.7) / 0.3), 0)) * CFrame.fromAxisAngle(V(-sin(a), 0, cos(a)), -lean * 0.5 * (y > 0 and 1 or 0.3)) * CF(-(d * r + V(0, H * y, 0))) end
			set("a", 0, 0); set("b", 0.5, 0.18); set("c", 1, 0.5) end
		s:deform(cf, D); s.part.Transparency = c01((u - 0.72) / 0.28)
	end
	f.pose(nil, 0); return f
end
function W.rings(parent, n)
	local s = Skin.build({name = "RippleRing", parent = parent, cell = 0.05, soft = 0, base = W.FOAM, blobs = {{torus = V(0, 0, 0), R = 1, r2 = 0.055}}}); s.part.CastShadow = false
	local all = {s.part}; for i = 2, n do all[i] = s.part:Clone(); all[i].Parent = parent end; local size = s.part.Size; local r = {parts = all}
	function r.pose(i, cf, R, a) local p = all[i]; if not cf or a >= 1 then p.CFrame = FAR; return end; p.Size = V(size.X * R, size.Y * 0.5, size.Z * R); p.CFrame = cf; p.Transparency = a end
	for i = 1, n do all[i].CFrame = FAR end; return r
end
local function bead(parent, z) local p = Instance.new("Part"); p.Name = "Bead"; p.Anchored = true; p.TopSurface, p.BottomSurface = 0, 0; p.Size = V(0.13, 0.13, z or 0.3); p.Color = W.WATER; local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p; W.look(p, 0.04); p.CFrame = FAR; p.Parent = parent; return p end
W.bead = bead
-- a bell of falling water: ONE sheet of n tongues melted together (made like the street wave). Ripples run down it and slim foam streaks slide on it.
function W.bell(parent, path, o)
	local n, R, r0, r1 = o.n or 16, o.rows or 6, o.r0 or 0.4, o.r1 or 0.32; local blobs, bones = {}, {}
	local function rad(u) return r0 + (r1 - r0) * u end
	local function spin(i) return CFrame.Angles(0, (i + 0.5) / n * 2 * pi, 0) end
	for i = 0, n - 1 do local q = spin(i); for j = 0, R do local u = j / R; if i % 2 == 0 then bones["b" .. i .. "_" .. j] = CFrame.Angles(0, (i + 1) / n * 2 * pi, 0) * path(u) end; if j < R then local k = 0.92 + 0.1 * sin(i * 2.4); table.insert(blobs, {a = q * path(u), b = q * path(u + 1 / R), ra = rad(u) * k, rb = rad(u + 1 / R) * k, bone = "b" .. (i - i % 2) .. "_" .. j}) end end end   -- two tongues share a bone: a mesh with more than about 60 bones tears
	if o.core then for j = 1, R do local p = path(j / R); local q = path((j - 1) / R); bones["core" .. j] = V(0, p.Y, 0); table.insert(blobs, {c = V(0, p.Y - 0.1, 0), r = V(p.X, (q.Y - p.Y) * 0.9 + 0.1, p.X), bone = "core" .. j}) end end   -- filled inside: one skin, no holes
	local s = Skin.build({name = "WaterBell", parent = parent, cell = o.cell or 0.2, soft = o.soft or 0.6, weight = 0.4, base = W.WATER, blobs = blobs, bones = bones}); W.look(s.part, 0, 0.1); s.part.CFrame = FAR
	local M = o.streaks or 3; local st = {}; for k = 1, n * M do local p = bead(parent); p.Name = "Streak"; p.Color = k % 3 == 0 and rgb(190, 232, 255) or W.FOAM; p.Transparency = 0; p.Reflectance = 0; st[k] = p end
	local f = {}
	function f.pose(c, t)
		if not c then if not f.off then f.off = true; s.part.CFrame = FAR; for _, p in st do p.CFrame = FAR end end; return end
		f.off = false; local D = {}; local v = o.speed or 1.2; local amp = o.amp or 0.09
		local function wob(i, u) return amp * math.min(1, u * 2.2) * sin(u * 13 - t * v * 13 + i * 1.9) end
		for i = 0, n - 1, 2 do local q = spin(i + 0.5); for j = 0, R do D["b" .. i .. "_" .. j] = c * q * CF(wob(i, j / R), 0, 0) * q:Inverse() end end
		if o.core then for j = 1, R do D["core" .. j] = c end end; s:deform(c, D)
		for i = 0, n - 1 do for m = 1, M do
			local w = t * v * 0.85 + m / M + i * 0.382; local u = w % 1; local z = ((i * 7 + m * 5 + math.floor(w)) % 5 - 2) * 0.05; local e = sin(pi * u)
			local fr = frame(path, u); local p = st[i * M + m]; local r = rad(u) * 0.97 + wob(i - i % 2, u) + (o.out or 0.1); p.Size = V(0.12, (0.1 + 0.05 * (m % 2)) * (0.35 + e), (0.55 + 0.75 * u) * (0.3 + 0.8 * e)); p.CFrame = c * spin(i) * CF(0, 0, z) * fr * CF(fr.XVector.X < 0 and -r or r, 0, 0)
		end end
	end
	return f
end
function W.fountain(parent, c, topY, topR, poolY, poolR)
	local drop = topY - poolY; local land = topR + (poolR - topR) * 0.42
	local function fall(u) return V(topR - 0.1 + (land - topR + 0.1) * math.sqrt(math.max(0, u)) * (1.25 - 0.25 * u), topY - 0.1 - (drop + 0.2) * u ^ 1.7, 0) end
	local function plume(u) local a = u * 2.75; return V(0.16 + 0.72 * (1 - cos(a)) * 0.62, topY - 0.3 + 2.15 * sin(math.min(a, pi)) * (u < 0.57 and 1 or 1) - 0.62 * u * u, 0) end
	local bell, jet = W.bell(parent, fall, {n = 16, rows = 6, r0 = 0.36, r1 = 0.42, soft = 0.5, core = true, out = 0.08, cell = 0.17, speed = 1.15}), W.bell(parent, plume, {n = 8, rows = 7, r0 = 0.28, r1 = 0.26, soft = 0.45, cell = 0.13, speed = 1.3, amp = 0.05, streaks = 2})
	local top, pool = W.surface(parent, topR * 0.95, {amp = 0.03}), W.surface(parent, poolR * 0.97, {amp = 0.05}); local rings = W.rings(parent, 5); local B = {}; for i = 1, 26 do B[i] = bead(parent, 0.22 + 0.08 * (i % 3)) end
	local fb, bn = {}, {}; local FN = 26; local fr = land + 0.42
	for i = 0, FN - 1 do local a = i / FN * 2 * pi; local r = fr + (i % 2) * 0.16; bn["f" .. i] = V(cos(a) * r, 0, sin(a) * r); fb[i + 1] = {c = bn["f" .. i], r = V(0.5, 0.34, 0.5) * (0.85 + 0.25 * sin(i * 2.4)), bone = "f" .. i} end
	local froth = Skin.build({name = "Froth", parent = parent, cell = 0.12, soft = 0.2, weight = 0.25, base = W.FOAM, blobs = fb, bones = bn}); W.look(froth.part, 0, 0)
	local f = {}
	function f.pose(t)
		if not t then if not f.off then f.off = true; bell.pose(nil); jet.pose(nil); top.pose(nil); pool.pose(nil); froth.part.CFrame = FAR; for i = 1, 5 do rings.pose(i, nil) end; for _, b in B do b.CFrame = FAR end end; return end
		f.off = false; local o = CF(c.X, 0, c.Z); bell.pose(o, t); jet.pose(o, t); top.pose(o * CF(0, topY - 0.06, 0), t); pool.pose(o * CF(0, poolY, 0), t)
		local D = {}; local at = o * CF(0, poolY + 0.1, 0); for n, p in bn do local i = tonumber(n:sub(2)); D[n] = at * CF(p.Unit * 0.12 * sin(t * 5 + i * 2.1) + V(0, 0.09 * sin(t * 8 + i * 1.7), 0)) end; froth:deform(at, D)
		for i = 1, 5 do local u = (t * 0.5 + i / 5) % 1; rings.pose(i, o * CF(0, poolY + 0.1 + 0.004 * i, 0), fr + 0.35 + (poolR - fr - 0.45) * u, 0.15 + 0.85 * u) end
		for i, b in B do local w = t * 1.9 + i * 0.382; local u = w % 1; local a = i * 2.4 + math.floor(w) * 1.3; local d = V(cos(a), 0, sin(a)); local h = 0.7 + 0.5 * ((i * 0.37) % 1); local p = o * (d * (fr + 0.2 + 0.75 * u) + V(0, poolY + 0.2 + 4 * h * u * (1 - u), 0)); b.CFrame = CFrame.lookAt(p, p + d * 0.75 + V(0, 4 * h * (1 - 2 * u), 0)) end
	end
	f.pose(nil); return f
end
-- seven tongues of water that melt together: rows of bones, so the whole sheet can stand up and fall over
function W.wave(parent)
	local blobs, bones, H = {}, {}, {0, 1.35, 2.7, 3.9, 4.9}
	local tall = {0.72, 0.95, 0.84, 1.08, 0.9, 1.0, 0.7}
	for i = 1, 7 do local x = (i - 4) * 1.95; local k = tall[i]
		for j = 1, 5 do bones["b" .. i .. j] = V(x, H[j] * k, 0) end
		for j = 1, 4 do local r = ({1.35, 1.25, 1.1, 0.86, 0.6}); table.insert(blobs, {a = V(x, H[j] * k, 0), b = V(x, H[j + 1] * k, 0), ra = r[j], rb = r[j + 1], bone = "b" .. i .. j}) end
		table.insert(blobs, {c = V(x, H[5] * k + 0.1, 0), r = V(0.74, 0.62, 0.74), bone = "b" .. i .. "5"})
	end
	local foam = {}; for i = 1, 7 do table.insert(foam, {c = V((i - 4) * 1.95, H[5] * tall[i] + 0.25, 0), r = V(1.15, 0.75, 1.15)}) end
	local s = Skin.build({name = "WaterWave", parent = parent, cell = 0.26, soft = 0.9, weight = 0.7, base = W.WATER, blobs = blobs, bones = bones, paint = {{color = rgb(226, 246, 255), k = 0.15, blobs = foam}}})
	s.part.Reflectance = 0.12; s.part.Transparency = 0;   -- fully solid: at 0.06 its own layers showed through each other as dark cracks
	 s.part.CFrame = FAR; s.part.CastShadow = false   -- its own shadow drew a dark crack across it
	local w = {}
	function w.pose(base, rise, curl)
		if not base then if not w.off then w.off = true; s.part.CFrame = FAR end; return end
		w.off = false; local D = {}; local even = math.clamp((curl - 5) / 3, 0, 1)   -- while it folds all tongues become equally long, or neighbours shear past each other and the skin cracks
		for i = 1, 7 do local k = tall[i] + (0.92 - tall[i]) * even; local r = math.max(0.03, rise(i)); local f = base * CF((i - 4) * 1.95, -1.5 + 1.5 * math.min(1, r * 1.6), 0)
			for j = 1, 5 do if j > 1 then f = f * A(-math.rad(curl * (0.5 + 0.22 * j)), 0, 0) * CF(0, (H[j] - H[j - 1]) * k * r, 0) end; D["b" .. i .. j] = f end end
		s:deform(base, D)
	end
	w.pose(nil); return w
end

-- the timing that works: shoots up, hangs a blink, folds over, sinks. Curl stays under about 11: more creases the sheet, so the rest of the fall is a tip of the whole wave.
function W.waveAt(t, t0, o)
	o = o or {}; local function ez(x, p) x = c01(x); return p == "in" and x * x or 1 - (1 - x) * (1 - x) end
	local up, fall = ez((t - t0) / 0.26), ez((t - t0 - 0.24) / 0.32, "in"); local g = c01((t - t0 - 0.5) / 0.2); g = g * g * (3 - 2 * g)
	return function(i) return ((o.high or 1.22) + 0.1 * sin(i * 2 + t * 20)) * up * (1 - 0.12 * g) end, 5 + (o.curl or 5) * fall, up, fall, CF(0, -(o.sink or 3) * g, 0) * A(-math.rad(o.tip or 50) * fall, 0, 0)
end
return W
