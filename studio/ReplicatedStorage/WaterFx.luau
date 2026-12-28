--!nocheck
-- WaterFx: water on a video's clock, for EVERY video.
--   in a video's Film module, after M = ActKit(S):   require(RSI.WaterFx:Clone())(S, M)      then, with pos = a function that returns a world Vector3:
--   M.wave(t0, t1, fn)                      the big street wave. fn(t) -> base CFrame, M.WK.waveAt(t, t0) (rise, curl, .., lay = multiply the base by it); falls toward the base's -Z
--   M.splash(t0, pos, n, power, size, seed) long drops flying in arcs + foam tufts; n >= 14 also stands up as a crown first
--   M.crown(t0, pos, size)                  a small crown splash round one point, with its ring
--   M.ring(t0, pos, radius, seconds)        soft foam rings running outward on the ground
--   M.drip(t0, t1, pos(i), every, floorY)   drops falling off something wet
--   M.pour(t0, t1, from, to) / M.pourArc(t0, t1, path(u))   water running from a glass, a jug, a bucket
--   M.hero(t0, t1, pos(t))                  one big smooth drop flying at something
--   props: WDrop, WFoam, WPuddle (S:prop("WPuddle", t0, t1, cf, scale)); a pool or fountain that runs all the time: WaterKit.fountain / surface / stream
-- Recipe: one solid cartoon-blue skin, white foam only on the edge and where it lands, never loose balls, never glass. Every splash wets something:
-- a ring or a puddle on the ground, drips off what got hit for the next seconds. Sounds: SoundKit splashS, splashBig, pour, drip.
local V, pi, sin, cos = Vector3.new, math.pi, math.sin, math.cos
local CF, A = CFrame.new, CFrame.Angles
local RSI = game.ReplicatedStorage.ShortsKit
local WATER, FOAM = Color3.fromRGB(112, 200, 250), Color3.fromRGB(226, 246, 255)
local function props()
	local lib = RSI.Props
	local function make(n, list) if lib:FindFirstChild(n) then return end; local m = Instance.new("Model"); m.Name = n; m.WorldPivot = CF()
		for _, q in list do local p = Instance.new("Part"); p.Anchored = true; p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false; p.TopSurface, p.BottomSurface = 0, 0; p.Material = Enum.Material.SmoothPlastic
			p.Size, p.CFrame, p.Color, p.Transparency, p.Reflectance = q[1], q[2], q[3], q[4] or 0, q[5] or 0; local s = Instance.new("SpecialMesh"); s.MeshType = Enum.MeshType.Sphere; s.Parent = p; p.Parent = m end; m.Parent = lib end
	make("WDrop", {{V(0.3, 0.3, 0.6), CF(), WATER, 0.04, 0.14}})
	local f = {}; for i, q in {{0, 0, 0, 0.46}, {0.24, -0.06, 0.08, 0.32}, {-0.22, -0.05, -0.1, 0.34}, {0.03, 0.12, 0.2, 0.28}} do f[i] = {V(q[4], q[4] * 0.86, q[4]), CF(q[1], q[2], q[3]), FOAM} end; make("WFoam", f)
	local u = {}; for i, q in {{0, 0, 3.0, 1.9}, {1.9, 0.4, 2.0, 1.4}, {-1.9, -0.3, 2.1, 1.3}, {0.6, 1.0, 1.8, 1.0}} do u[i] = {V(q[3] * 2, 0.08 + i * 0.012, q[4] * 2), CF(q[1], 0.02, q[2]), WATER, 0, 0.12} end
	u[5] = {V(2.4, 0.1, 0.5), CF(-0.6, 0.04, -0.7) * A(0, 0.2, 0), FOAM}; make("WPuddle", u)
end
return function(S, M)
	props(); local WK = require(RSI.WaterKit:Clone()); local K = S.K; local c01, lerp = M.c01, M.lerp; M.WK = WK
	-- ===== water =====
	-- the look of the street wave everywhere: smooth solid blue, foam rings and crowns in one piece (WaterKit)
	local crowns, ringsAt, CR, RG = {}, {}, nil, nil
	S:hook(function(t)
		if not CR then CR = {}; for i = 1, 2 do CR[i] = WK.crown(S:propFolder(), 0.8, 1.3, 11) end; RG = WK.rings(S:propFolder(), 6) end
		local i, k = 0, 0
		for _, q in crowns do if t >= q[1] and t < q[1] + q[4] and i < 2 then i += 1; CR[i].pose(CF(q[2]()) * A(0, q[1] * 7, 0), math.max(0.01, (t - q[1]) / q[4]), q[3] / 0.8) end end
		for n = i + 1, 2 do CR[n].pose(nil, 0) end
		for _, q in ringsAt do for w = 0, 1 do local u = (t - q[1] - 0.12 * w) / q[4]; if u > 0 and u < 1 and k < 6 then k += 1; RG.pose(k, CF(q[2]() + V(0, 0.07 + 0.01 * w, 0)), math.max(0.1, q[3] * K.ease(u, "out") * (1 - 0.3 * w)), 0.05 + 0.95 * u * u) end end end
		for n = k + 1, 6 do RG.pose(n, nil) end
	end)
	function M.ring(t0, pos, r, len) table.insert(ringsAt, {t0, pos, r, (len or 0.5) * 1.3}) end   -- foam rings running outward on the ground
	function M.splash(t0, pos, n, power, size, seed)   -- drops that fly in arcs, land and are gone; foam between them
		local r = Random.new(seed or math.floor(t0 * 100))
		for _ = 1, n do local v = V(r:NextNumber(-1, 1), r:NextNumber(0.7, 1.5), r:NextNumber(-1, 1)) * (power or 5); local z = (size or 0.5) * r:NextNumber(0.6, 1.4)
			S:prop("WDrop", t0, t0 + 0.75, function(t) local u = t - t0; local p = pos() + v * u + V(0, -14 * u * u, 0); return CFrame.lookAt(p, p + v + V(0, -28 * u + 0.01, 0)) end, function(t) local u = (t - t0) / 0.75; return math.max(0.05, z * (1 - u * u * u)) end) end
		if n >= 14 then table.insert(crowns, {t0, pos, math.min(2.2, 0.5 + power * 0.14), 0.62}) end   -- a big one stands up as a crown first
		M.spray(t0 + 0.02, pos, math.ceil(n * 0.4), "WFoam", power * 0.8, size * 0.8, (seed or 3) + 11)
	end
	function M.crown(t0, pos, size, n)   -- a small crown splash round one point
		table.insert(crowns, {t0, pos, size, 0.55}); M.splash(t0 + 0.03, pos, 8, 3.4, size * 0.7, math.floor(t0 * 50)); M.ring(t0 + 0.05, pos, size * 2.6, 0.5)
	end
	function M.drip(t0, t1, pos, every, floorY)   -- single drops falling off something wet
		local k, t = 0, t0
		while t < t1 - 0.15 do local st, i = t, k
			local p0; S:prop("WDrop", st, math.min(t1, st + 0.55), function(tt) local u = tt - st; if u < 0.03 or not p0 then p0 = pos(i) end; local q = p0 - V(0, 13 * u * u, 0); return CF(q.X, math.max(q.Y, floorY or -500), q.Z) * A(-pi / 2, 0, 0) end, function(tt) local u = tt - st; return math.max(0.05, (0.55 + 0.12 * sin(i * 3)) * math.min(1, u * 14) * (1 - c01((u - 0.42) / 0.13))) end)
			k += 1; t += (every or 0.16) * (0.8 + 0.4 * ((i * 0.618) % 1))
		end
	end
	-- one big drop, a single smooth skin, thick head first
	-- water that runs from one place to another (a glass tipped over, a jug flying): M.pour(t0, t1, from, to) falls straight; M.pourArc(t0, t1, path(u))
	local pours = {}
	local function run(t0, t1, fn) table.insert(pours, {t0, t1, fn}) end
	function M.pour(t0, t1, from, to) run(t0, t1, function(u) local a, b = from(), to(); return a:Lerp(b, u) + V(0, 0, 0) end) end
	function M.pourArc(t0, t1, path) run(t0, t1, path) end
	local rope
	S:hook(function(t)
		if #pours == 0 then return end
		if not rope then local b, bn = {}, {}; for i = 0, 9 do bn["r" .. i] = V(0, -i * 0.3, 0) end; for i = 0, 8 do table.insert(b, {a = V(0, -i * 0.3, 0), b = V(0, -(i + 1) * 0.3, 0), ra = 0.21 - 0.008 * i, rb = 0.202 - 0.008 * i, bone = "r" .. i}) end; rope = require(RSI.SkinKit).build({name = "Pour", parent = S:propFolder(), cell = 0.09, soft = 0.12, weight = 0.2, base = WK.WATER, blobs = b, bones = bn}); WK.look(rope.part, 0, 0.1) end
		for _, q in pours do if t >= q[1] and t < q[2] then local h, e = c01((t - q[1]) / 0.16), c01((t - q[2] + 0.16) / 0.16); local D = {}
			for i = 0, 9 do local u = math.max(e, h - (9 - i) / 9); local p, n = q[3](u), q[3](u + 0.02); local dn = (n - p).Magnitude > 1e-4 and (n - p).Unit or V(0, -1, 0); local x = dn:Cross(V(0.1, 0.05, 1)).Unit
				D["r" .. i] = CFrame.fromMatrix(p + V(0.03 * sin(t * 24 + i * 0.7), 0, 0.03 * cos(t * 21 + i * 0.8)), x, -dn) * CF(0, i * 0.3, 0) end
			rope:deform(D.r0, D); return end end
		rope.part.CFrame = WK.FAR
	end)
	local hero; M._heroes = {}
	function M.hero(t0, t1, pos) table.insert(M._heroes, {t0, t1, pos}) end
	S:hook(function(t)
		if #M._heroes == 0 then return end
		if not hero then hero = require(RSI.SkinKit).build({name = "HeroDrop", parent = S:propFolder(), cell = 0.05, soft = 0.14, base = WK.WATER, blobs = {{c = V(0, 0, 0), r = 0.42}, {a = V(0, 0, 0.1), b = V(0, 0, 0.62), ra = 0.38, rb = 0.2}, {a = V(0, 0, 0.62), b = V(0, 0, 1.25), ra = 0.2, rb = 0.04}}, paint = {{color = WK.FOAM, k = 0.02, blobs = {{c = V(-0.2, 0.3, -0.1), r = V(0.13, 0.2, 0.2)}, {c = V(0.2, 0.3, -0.1), r = V(0.13, 0.2, 0.2)}}}}}); WK.look(hero.part, 0, 0.14) end
		for _, q in M._heroes do if t >= q[1] and t < q[2] then local a, b = q[3](t - 0.02), q[3](t + 0.02); hero:place(CFrame.lookAt(q[3](t), q[3](t) + (b - a) + V(0, 1e-4, 0)) * A(0, 0, 0.25 * sin(t * 9))); return end end
		hero.part.CFrame = WK.FAR
	end)
	local wave; M._waves = {}
	function M.wave(t0, t1, fn) if not wave then wave = WK.wave(S:propFolder()) end; table.insert(M._waves, {t0, t1, fn}) end   -- fn(t) -> base CFrame, rise(i), curl
	S:hook(function(t) if not wave then return end; for _, w in M._waves do if t >= w[1] and t < w[2] then wave.pose(w[3](t)); return end end; wave.pose(nil) end)
	return WK
end
