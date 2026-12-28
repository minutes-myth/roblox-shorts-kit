--!nocheck
-- ActKit: helpers on top of FilmKit, one per video: local M = require(RSI.ActKit:Clone())(S). Tools only; every act is keyed fresh in the video's own modules.
--   placing: M.a, M.stand, M.off, M.w, M.at, M.head, M.tors, M.hand, M.on      moving: M.hop, M.reach, M.free, M.tip, M.path, M.ride, M.arc, M.bounce
--   camera:  M.cam (one eased move), M.lens (follows a function of time)         things: M.wear, M.toss, S:prop
--   effects: M.burst, M.puff, M.spray, M.hearts, M.stars, M.steam, M.mist, M.flakes, M.bloom, M.frost, M.freeze, M.shatter, M.groove
local V, rad, pi, sin, cos = Vector3.new, math.rad, math.pi, math.sin, math.cos
local CF, A = CFrame.new, CFrame.Angles
local RSI = game.ReplicatedStorage.ShortsKit
local F = {}
-- neutral standing pose at time t: clears the sit, lean and arm targets of the shot before
function F.stand(a, t, extra)
	local f = {on = true, y = 0, yaw = 0, drop = 0, rl = 0, ll = 0, lean = 0, roll = 0, hp = 0, hy = 0, ht = 0, rf = 0, lf = 0, ro = 0, lo = 0,
		rsp = 0, lsp = 0, rw = 0, lw = 0, twist = 0, pitch = 0, bank = 0, tint = 0}
	for k, v in extra or {} do f[k] = v end
	a:to(t, 0, f)
end
local rgb = Color3.fromRGB
local INK, WHITE, ICE, PALE = rgb(58, 48, 50), rgb(247, 250, 255), rgb(150, 210, 255), rgb(206, 234, 255)
local IceM, Neon = Enum.Material.Ice, Enum.Material.Neon

local function part(m, name, size, cf, color, shape, mat, tr)
	local p = Instance.new(shape == "cw" and "CornerWedgePart" or "Part"); p.Name = name; p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false
	p.TopSurface, p.BottomSurface = 0, 0
	p.Size = size; p.CFrame = cf; p.Color = color; p.Material = mat or Enum.Material.SmoothPlastic; p.CastShadow = false; p.Transparency = tr or 0
	if shape == "ball" then p.Shape = Enum.PartType.Ball elseif shape == "cyl" then p.Shape = Enum.PartType.Cylinder
	elseif shape == "egg" then local s = Instance.new("SpecialMesh"); s.MeshType = Enum.MeshType.Sphere; s.Parent = p end
	p.Parent = m; return p
end
local function gui(p, face, w, h)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; g.CanvasSize = Vector2.new(w, h)
	g.LightInfluence = 1; g.Name = "G" .. face.Name; g.Parent = p; return g
end
local function label(g, text, x, y, w, h, color, size, font)
	local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Position = UDim2.fromOffset(x, y); l.Size = UDim2.fromOffset(w, h)
	l.Text = text; l.TextColor3 = color; l.Font = font or Enum.Font.FredokaOne; l.TextSize = size; l.Parent = g; return l
end
local function buildProps()
	local lib = RSI:FindFirstChild("Props"); if not lib then lib = Instance.new("Folder"); lib.Name = "Props"; lib.Parent = RSI end
	local function model(name)
		local old = lib:FindFirstChild(name); if old then old:Destroy() end
		local m = Instance.new("Model"); m.Name = name; m.WorldPivot = CF(); m.Parent = lib; return m
	end
	local function cry(s, cf, h, w, col, tr)
		part(s, "C", V(w, h * 0.68, w), cf * CF(0, h * 0.34, 0), col, nil, IceM, tr)
		for k = 0, 3 do part(s, "T", V(w / 2, h * 0.32, w / 2), cf * A(0, k * pi / 2, 0) * CF(-w / 4, h * 0.84, w / 4), col:Lerp(WHITE, 0.4), "cw", IceM, tr) end
	end
	local s = model("YCry"); cry(s, CF(), 1, 0.34, ICE, 0.12); cry(s, CF(0.16, 0, 0.06) * A(0.1, 0.5, -0.4), 0.62, 0.22, PALE, 0.12); cry(s, CF(-0.14, 0, -0.05) * A(-0.12, 1, 0.42), 0.52, 0.2, PALE, 0.12)
	s = model("YCry1"); cry(s, CF(), 1, 0.3, PALE, 0.1)
	-- ice shells for every limb: pivot in the middle of the limb
	local function shell(name, w, h, d)
		s = model(name); part(s, "S", V(w, h, d), CF(), rgb(136, 204, 255), nil, Enum.Material.Glass, 0.42); part(s, "In", V(w * 0.94, h * 0.97, d * 0.94), CF(), rgb(170, 220, 255), nil, Enum.Material.Glass, 0.72)
		part(s, "Gl", V(w * 0.09, h * 0.62, 0.04), CF(-w * 0.32, h * 0.1, -d / 2 - 0.02) * A(0, 0, -0.16), WHITE, nil, nil, 0.25); part(s, "Gl", V(w * 0.05, h * 0.36, 0.04), CF(-w * 0.18, h * 0.16, -d / 2 - 0.02) * A(0, 0, -0.16), WHITE, nil, nil, 0.35)
	end
	shell("YShL", 1.24, 2.12, 1.24); shell("YShT", 2.22, 2.2, 1.3); shell("YShH", 1.62, 1.5, 1.6)
	s = model("YIcicle"); for i = 0, 3 do part(s, "I", V(0.24 - i * 0.05, 0.24, 0.24 - i * 0.05), CF(0, -0.12 - i * 0.2, 0) * A(0, i * 0.7, 0), i % 2 == 0 and ICE or PALE, nil, IceM, 0.08) end
	s = model("YCube"); part(s, "C", V(0.5, 0.5, 0.5), CF(), ICE, nil, Enum.Material.Glass, 0.35); part(s, "E", V(0.36, 0.36, 0.52), CF(), PALE, nil, IceM, 0.4); part(s, "G", V(0.06, 0.26, 0.02), CF(-0.14, 0.05, -0.27) * A(0, 0, -0.3), WHITE)
	-- a six-arm snowflake
	s = model("YFlake")
	for k = 0, 2 do local c = A(0, 0, k * pi / 3); part(s, "B", V(1, 0.09, 0.05), c * CF(0, 0, k * 0.008), WHITE); for _, q in {-1, 1} do for _, t in {-1, 1} do part(s, "B", V(0.24, 0.07, 0.05), c * CF(q * 0.3, 0, 0.02) * A(0, 0, t * q * 0.95) * CF(q * 0.1, 0, 0), rgb(214, 238, 255)) end end end
	part(s, "M", V(0.16, 0.16, 0.08), CF(), rgb(150, 210, 255), "egg")
	-- frost on the ground: a star of ice, radius 1
	s = model("YFrost")
	for k = 0, 11 do local l = k % 2 == 0 and 1 or 0.66; part(s, "R", V(0.2 - (k % 2) * 0.05, 0.03, l), A(0, k * pi / 6, 0) * CF(0, 0.004 * (k % 3), -l / 2), k % 2 == 0 and rgb(190, 228, 255) or rgb(222, 242, 255), nil, IceM, 0.15); part(s, "R", V(0.09, 0.03, 0.34), A(0, k * pi / 6, 0) * CF(0.08, 0.012, -l * 0.62) * A(0, -0.7, 0), WHITE, nil, IceM, 0.2) end
	part(s, "D", V(0.03, 1.2, 1.2), CF(0, 0.006, 0) * A(0, 0, pi / 2), rgb(206, 236, 255), "cyl", IceM, 0.25)
	s = model("YClump"); part(s, "C", V(1, 0.86, 0.94), CF(), WHITE, "egg"); part(s, "C", V(0.6, 0.56, 0.6), CF(0.32, 0.16, 0.1), rgb(232, 240, 252), "egg")
	s = model("YMist"); for i, q in {{0, 0, 0, 0.72}, {0.34, -0.06, 0.08, 0.5}, {-0.32, -0.05, -0.06, 0.54}, {0.1, 0.26, -0.08, 0.5}, {-0.12, -0.16, 0.26, 0.46}, {0.14, -0.18, -0.24, 0.44}} do part(s, "C", V(q[4], q[4] * 0.92, q[4]), CF(q[1], q[2], q[3]), i > 4 and rgb(214, 230, 250) or i == 1 and rgb(238, 245, 255) or WHITE, "egg") end
	s = model("YDrop"); part(s, "D", V(0.2, 0.26, 0.2), CF(), rgb(130, 200, 255), "egg", Enum.Material.Glass, 0.1); part(s, "T", V(0.1, 0.22, 0.1), CF(0, 0.14, 0), rgb(130, 200, 255), "egg", Enum.Material.Glass, 0.1); part(s, "G", V(0.05, 0.08, 0.04), CF(-0.05, 0.03, -0.09), WHITE, "egg")
	s = model("YPuddle"); for i, q in {{0, 0, 2.6, 2.2}, {0.9, 0.4, 1.5, 1.2}, {-0.95, -0.3, 1.4, 1.3}, {-0.4, 0.8, 1.2, 0.9}, {0.6, -0.8, 1.1, 0.8}} do part(s, "P", V(q[3], 0.08, q[4]), CF(q[1], 0.004 * i, q[2]), rgb(120, 192, 246), "egg", Enum.Material.Glass, 0.12) end; part(s, "G", V(0.9, 0.05, 0.12), CF(-0.5, 0.05, -0.6) * A(0, 0.3, 0), WHITE, "egg")
	-- a fat five-point star and a heart, flat, front = -Z, about 1 wide
	s = model("Star"); part(s, "M", V(0.44, 0.44, 0.16), CF(), rgb(255, 214, 80), "egg")
	for k = 0, 4 do local c = A(0, 0, k * 2 * pi / 5); part(s, "P", V(0.3, 0.3, 0.14), c * CF(0, 0.2, 0) * A(0, 0, pi / 4), rgb(255, 214, 80)); part(s, "P", V(0.17, 0.17, 0.12), c * CF(0, 0.37, 0) * A(0, 0, pi / 4), rgb(255, 232, 140)) end
	s = model("Heart"); for _, x in {-1, 1} do part(s, "H", V(0.56, 0.56, 0.22), CF(x * 0.2, 0.14, 0), rgb(255, 92, 128), "egg") end; part(s, "H", V(0.52, 0.52, 0.2), CF(0, -0.06, 0) * A(0, 0, pi / 4), rgb(255, 92, 128)); part(s, "G", V(0.14, 0.1, 0.06), CF(-0.26, 0.26, -0.1), WHITE, "egg")
	s = model("YConf"); part(s, "C", V(0.22, 0.13, 0.03), CF(), rgb(255, 214, 110)); s = model("YConf2"); part(s, "C", V(0.22, 0.13, 0.03), CF(), rgb(255, 120, 150)); s = model("YConf3"); part(s, "C", V(0.22, 0.13, 0.03), CF(), rgb(130, 200, 255))
	s = model("YTear"); part(s, "T", V(0.17, 0.2, 0.17), CF(), rgb(150, 214, 255), "egg", Enum.Material.Glass, 0.05); part(s, "T2", V(0.1, 0.18, 0.1), CF(0, 0.11, 0), rgb(196, 234, 255), "egg", Enum.Material.Glass, 0.05); part(s, "G", V(0.05, 0.07, 0.04), CF(-0.04, 0.03, -0.08), WHITE, "egg")
	-- a curved stroke "(" of sound beside the bell, 9 short bars on an arc
	s = model("YRing"); for k = -4, 4 do local a = k * 0.13; part(s, "R", V(0.2 - math.abs(k) * 0.025, 0.34, 0.12), CF(2.4 - cos(a) * 2.4, sin(a) * 2.4, 0) * A(0, 0, -a), rgb(255, 236, 170)) end
end

return function(S)
	buildProps()
	local M = {F = F, part = part, DOLLY = 1}
	local K = S.K
	function M.a(n) return S:actor(n) end
	function M.head(n) return S.actors[n].m.Head end
	function M.tors(n) return S.actors[n].m.Torso end
	function M.w(pl, x, y, d) return K.world(S.P[pl], V(x, y, d)) end
	function M.stand(a, t, pl, x, d, yaw, o)
		local f = {pl = pl, x = x, d = d, yaw = yaw or 0, look = "cam", shock = 0, rls = 0, lls = 0, rlift = 0, llift = 0, rfwd = 0, lfwd = 0}
		for k, v in o or {} do f[k] = v end
		F.stand(a, t, f)
	end
	function M.off(a, t) a:to(t, 0, {on = false}) end
	function M.hop(a, t, h, base) base = base or 0; a:to(t, 0.16, {y = base + h}, "out"); a:to(t + 0.17, 0.15, {y = base}, "accel") end
	function M.reach(a, t, side, fn, d) a:to(t, 0, {[side] = fn}); a:to(t, d or 0.14, {[side .. "w"] = 1}, "io") end
	function M.free(a, t, side, d) a:to(t, d or 0.14, {[side .. "w"] = 0}, "io") end
	local function c01(x) return math.clamp(x, 0, 1) end
	local function lerp(a, b, u) return a + (b - a) * u end
	function M.cam(t0, t1, pl, eye, at, fov, eye2, at2, cut, e)
		cut = cut or 0
		local function far(e, a) return a + (e - a) * (M.DOLLY or 1) end   -- DOLLY 1.3 = every keyed lens stands a third farther back
		eye2 = far(eye2 or eye, at2 or at); eye = far(eye, at)
		S:c(t0, cut, {pl = pl, eye = eye, at = at, fov = fov, roll = 0, tone = 0}, "snap")
		S:c(t0 + cut + 0.01, t1 - t0 - cut - 0.02, {eye = eye2 or eye, at = at2 or at}, e or "sine")
	end
	function M.arc(t, t0, t1, a, b, h) local u = c01((t - t0) / (t1 - t0)); return a:Lerp(b, u) + V(0, 4 * h * u * (1 - u), 0), u end
	function M.bounce(t, t1, h) local w = t - t1; if w <= 0 then return 0 end; local d = 0.26; for _ = 1, 3 do if w < d then return h * 4 * (w / d) * (1 - w / d) end; w -= d; d *= 0.62; h *= 0.3 end; return 0 end
	M.lerp, M.c01 = lerp, c01
	local function face(p, roll) return CFrame.lookAt(p, workspace.CurrentCamera.CFrame.Position) * A(0, 0, roll or 0) end
	M.faceCam = face
	-- a stiff body tips over its heels like a plank: pitch 0 -> to (90 = on the back), gravity curve, the heels stay where they are
	function M.tip(a, t0, t1, x0, d0, yaw, to, e)
		local N = 8; local s = to < 0 and -1 or 1
		for i = 1, N do
			local th = to * K.ease(i / N, e or "accel"); local r = math.abs(rad(th)); local q = 3 * sin(r) * s
			a:to(t0 + (t1 - t0) * (i - 1) / N, (t1 - t0) / N, {pitch = th, y = 3 * cos(r) - 3 + 0.66 * sin(r), x = x0 - sin(rad(yaw)) * q, d = d0 + cos(rad(yaw)) * q}, "lin")
		end
		return x0 - sin(rad(yaw)) * 3 * s, d0 + cos(rad(yaw)) * 3 * s
	end

	function M.at(pl, x, y, d, yaw) return S.P[pl] * CF(x, y, -d) * A(0, pi + rad(yaw or 0), 0) end
	function M.hand(n, side) return function() return S:hand(n, side).Position end end
	function M.on(n, partName, v) return function() return S.actors[n].m[partName].CFrame * v end end
	-- a curve through {{t, value, ease?}, ...}; e = ease for all
	local function sm(u) u = c01(u); return u * u * (3 - 2 * u) end
	M.sm = sm
	function M.path(q, e) return function(t) if t <= q[1][1] then return q[1][2] end; for i = 2, #q do if t <= q[i][1] then local u = (t - q[i - 1][1]) / (q[i][1] - q[i - 1][1]); return lerp(q[i - 1][2], q[i][2], q[i][3] and K.ease(u, q[i][3]) or e and K.ease(u, e) or sm(u)) end end; return q[#q][2] end end
	-- keys an actor along fn(t) -> {channel = value}
	function M.ride(a, t0, t1, fn, h0) local n = math.ceil((t1 - t0) / (h0 or 0.04)); local h = (t1 - t0) / n; a:to(t0, 0, fn(t0)); for i = 1, n do a:to(t0 + h * (i - 1), h, fn(t0 + h * i), "lin") end end
	-- a camera that follows functions of time: eye(t), at(t) in place coordinates
	function M.lens(t0, t1, pl, eye, at, fov)
		S:c(t0, 0, {pl = pl, eye = eye(t0), at = at(t0), fov = fov, roll = 0, tone = 0}, "snap")
		local n = math.ceil((t1 - t0) / 0.08); local h = (t1 - t0 - 0.01) / n
		for i = 1, n do local t = t0 + h * i; S:c(t0 + 0.005 + h * (i - 1), h, {eye = eye(t), at = at(t)}, "lin") end
	end
	-- a prop fixed to a body part
	function M.wear(prop, t0, t1, n, partName, cf, sfn) S:prop(prop, t0, t1, function() return S.actors[n].m[partName].CFrame * (type(cf) == "function" and cf(S.now) or cf or CF()) end, sfn) end
	-- a thing thrown in an arc from a to b, h high, tumbling
	function M.toss(prop, t0, t1, a, b, h, spin, size, seed) local r = Random.new(seed or math.floor(t0 * 97)); local s1, s2 = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
		S:prop(prop, t0, t1, function(t) local p = M.arc(t, t0, t1, a, b, h); local u = t - t0; return CF(p) * A(s1 * (spin or 8) * u, s2 * 3 * u, (spin or 8) * u * s2) end, size and function() return size end) end

	-- ===== effects =====
	function M.burst(t0, pos, n, spread, size, kind, len)
		len = len or 0.5
		for k = 0, n - 1 do
			local a = k * 2 * pi / n + 0.4
			S:prop(kind or "Star", t0, t0 + len, function(t)
				local u = (t - t0) / len; local r = (spread or 1.4) * (0.3 + 0.7 * K.ease(u, "out")); local cam = workspace.CurrentCamera.CFrame
				return face(pos() + (cam.RightVector * cos(a) + cam.UpVector * sin(a)) * r, a + u * 3)
			end, function(t) local u = (t - t0) / len; return math.max(0.05, (size or 0.7) * math.min(1, u * 8) * (1 - u * u)) end)
		end
	end
	-- cold air rolling out along the ground (or anywhere) in two layers
	function M.mist(t0, pos, n, reach, size, len, rise)
		len = len or 1.1
		for k = 0, n - 1 do
			local a = k * 2 * pi / n + (k % 2) * 0.3; local r1 = (reach or 2.4) * (k % 2 == 0 and 1 or 0.62)
			S:prop("YMist", t0, t0 + len, function(t) local u = (t - t0) / len; local e = K.ease(u, "out"); return CF(pos() + V(cos(a) * r1 * e, 0.25 + (rise or 0.5) * e * (k % 2 == 0 and 0.6 or 1.4), sin(a) * r1 * e)) end,
				function(t) local u = (t - t0) / len; return math.max(0.05, (size or 1) * (k % 2 == 0 and 1 or 0.75) * sin(pi * math.min(1, 0.12 + u * 0.88)) ^ 0.7) end)
		end
	end
	function M.puff(t0, pos, n, scale, kind, reach, len)
		len = len or 0.65
		for k = 0, n - 1 do
			local a = k * 2 * pi / n; local up = (k % 3 == 0) and 1.5 or 0.55
			S:prop(kind or "YClump", t0, t0 + len, function(t)
				local u = (t - t0) / len; local e = K.ease(u, "out")
				return CF(pos() + V(cos(a) * (reach or 1.7) * e, 0.2 + up * e - 0.5 * u * u, sin(a) * (reach or 1.7) * e)) * A(0, a, u * 2)
			end, function(t) local u = (t - t0) / len; return math.max(0.05, (scale or 1) * (1 - u * u) * math.min(1, u * 9)) end)
		end
	end
	function M.spray(t0, pos, n, kind, power, size, seed)
		local r = Random.new(seed or math.floor(t0 * 100))
		for k = 1, n do
			local v = V(r:NextNumber(-1, 1), r:NextNumber(0.7, 1.5), r:NextNumber(-1, 1)) * (power or 5); local s = (size or 0.5) * r:NextNumber(0.6, 1.3)
			S:prop(kind or "YClump", t0, t0 + 0.75, function(t) local u = t - t0; return CF(pos() + v * u + V(0, -14 * u * u, 0)) * A(u * 6, k, 0) end,
				function(t) local u = (t - t0) / 0.75; return math.max(0.05, s * (1 - u * u * u)) end)
		end
	end
	-- big snowflakes spinning out and floating on
	function M.flakes(t0, pos, n, spread, size, len, seed)
		len = len or 1; local r = Random.new(seed or math.floor(t0 * 90))
		for k = 0, n - 1 do
			local a, rr, q, sp = k * 2 * pi / n + r:NextNumber(-0.3, 0.3), (spread or 2) * r:NextNumber(0.65, 1.15), (size or 0.5) * r:NextNumber(0.6, 1.25), r:NextNumber(-4, 4)
			S:prop("YFlake", t0, t0 + len, function(t) local u = (t - t0) / len; local e = K.ease(u, "snap"); local cam = workspace.CurrentCamera.CFrame
				return face(pos() + (cam.RightVector * cos(a) + cam.UpVector * sin(a)) * rr * e - V(0, 0.8 * u * u, 0), a + sp * u) end,
				function(t) local u = (t - t0) / len; return math.max(0.05, q * math.min(1, u * 10) * (1 - u ^ 4)) end)
		end
	end
	-- ice blooms out of the ground: rings of crystals leaning outward, each ring later and taller. ring = {{radius, n, height, delay}, ...}
	function M.bloom(t0, tEnd, pos, ring, seed)
		local r = Random.new(seed or 7)
		for _, q in ring do for k = 0, q[2] - 1 do
			local a = k / q[2] * 2 * pi + q[1]; local h, st = q[3] * r:NextNumber(0.7, 1.2), t0 + q[4] + 0.1 * (k % 3) / 3
			local tilt, spin = 0.32 + 0.1 * q[1], r:NextNumber(0, 6)
			S:prop(k % 2 == 0 and "YCry" or "YCry1", st, tEnd, function() return CF(pos() + V(cos(a) * q[1], -0.1, sin(a) * q[1])) * A(0, -a, 0) * A(0, 0, -tilt) * A(0, spin, 0) end,
				function(t) return math.max(0.05, h * K.ease((t - st) / 0.2, "back") * c01((tEnd - t) / 0.2)) end)
		end end
	end
	function M.frost(t0, tEnd, pos, size, d) S:prop("YFrost", t0, tEnd, function() return CF(pos()) end, function(t) return math.max(0.05, size * K.ease((t - t0) / (d or 0.4), "out") * c01((tEnd - t) / 0.3)) end) end
	-- THE FREEZE: shells climb legs -> body -> arms -> head between t0 and t1, crystals break out of them, icicles hang from the arms
	local LIMB = {{"Left Leg", "YShL", 0}, {"Right Leg", "YShL", 0.1}, {"Torso", "YShT", 0.36}, {"Left Arm", "YShL", 0.55}, {"Right Arm", "YShL", 0.62}, {"Head", "YShH", 1}}
	local SPIKE = {{1, -0.55, -0.6, 0.1, 0.6}, {2, 0.55, -0.5, 0, 0.7}, {1, -0.4, 0.3, -0.4, 0.45}, {3, -0.8, 0.9, 0, 0.9}, {3, 0.85, 0.85, 0.1, 0.8}, {3, 0.5, -0.6, -0.6, 0.55}, {3, -0.5, -0.3, -0.62, 0.5}, {4, -0.5, 0.5, 0, 0.8}, {4, -0.4, -0.5, 0.1, 0.55}, {5, 0.5, 0.45, 0, 0.75}, {5, 0.4, -0.55, 0, 0.6}, {6, -0.62, 0.55, 0.1, 0.65}, {6, 0.62, 0.6, 0.1, 0.8}, {6, 0.05, 0.72, 0.2, 0.9}}
	function M.freeze(name, t0, t1, tEnd, o)
		o = o or {}; local L, has = t1 - t0, o.limbs
		for i, q in LIMB do
			if not has or has[i] then
				local st = t0 + (L - 0.12) * q[3]
				S:prop(q[2], st, tEnd, function() return S.actors[name].m[q[1]].CFrame * CF(0, q[1] == "Head" and 0.02 or 0, 0) end, function(t) return math.max(0.05, 1.0 * (0.55 + 0.45 * K.ease((t - st) / 0.16, "back"))) end)
			end
		end
		for k, p in SPIKE do
			if not has or has[p[1]] then
				local q = LIMB[p[1]]; local st = t0 + (L - 0.12) * q[3] + 0.05 + 0.02 * (k % 4)
				local at = V(p[2], p[3], p[4]); local dir = (at + V(0, 0.35, 0)).Unit
				local base = CFrame.fromMatrix(at * 0.92, dir:Cross(V(0.1, 0.2, 1)).Unit, dir)
				S:prop(k % 2 == 0 and "YCry" or "YCry1", st, tEnd, function() return S.actors[name].m[q[1]].CFrame * base end, function(t) return math.max(0.05, p[5] * K.ease((t - st) / 0.18, "back")) end)
			end
		end
		if not o.noIcicle then for _, n in {4, 5} do for j = -1, 1 do local st = t1 - 0.1 + 0.05 * (j + 1)
			S:prop("YIcicle", st, tEnd, function() local c = S.actors[name].m[LIMB[n][1]].CFrame; local p = c * V(0, j * 0.62, 0); return CF(p - V(0, 0.5, 0)) end, function(t) return math.max(0.05, (0.8 + 0.25 * j) * K.ease((t - st) / 0.2, "back")) end) end end end
	end
	-- the ice breaks off: chips and cubes fly, the light catches them
	function M.shatter(t0, pos, n, power, seed)
		M.spray(t0, pos, n or 16, "YCube", power or 6, 0.75, seed); M.spray(t0 + 0.01, pos, math.floor((n or 16) * 0.6), "YCry1", (power or 6) * 1.1, 0.7, (seed or 3) + 5); M.flakes(t0, pos, 7, 2.6, 0.5, 0.8)
	end
	function M.hearts(t0, t1, pos, n)
		for k = 0, (n or 3) - 1 do
			local start = t0 + k * 0.28
			S:prop("Heart", start, math.min(t1, start + 1.2), function(t)
				local u = (t - start) / 1.2; local cam = workspace.CurrentCamera.CFrame
				return face(pos() + cam.RightVector * (sin(u * 6 + k * 2) * 0.2 + ((k % 3) - 1) * 0.6) + cam.UpVector * (u * 1.2), sin(u * 5 + k) * 0.2)
			end, function(t) local u = (t - start) / 1.2; return math.max(0.05, 0.75 * math.min(1, u * 6) * (1 - u * u * u)) end)
		end
	end
	-- steam: soft balls rising and spreading
	function M.steam(t0, t1, pos, size, every)
		local k = 0; local t = t0
		while t < t1 - 0.2 do
			local st, i = t, k
			S:prop("YMist", st, math.min(t1, st + 0.9), function(tt) local u = (tt - st) / 0.9; return CF(pos() + V(sin(i * 2.2 + u * 3) * 0.16 * (1 + u), u * 1.2, cos(i * 1.7) * 0.1)) end, function(tt) local u = (tt - st) / 0.9; return math.max(0.05, (size or 0.4) * (0.35 + u * 0.9) * (1 - u ^ 3)) end)
			k += 1; t += every or 0.18
		end
	end
	function M.stars(name, t0, t1, up) for k = 0, 3 do S:prop("Star", t0, t1, function(t) local a = (t - t0) * 6 + k * pi / 2; return face(M.head(name).Position + V(1.25 * cos(a), (up or 1.3) + 0.12 * sin(a * 2), 1.25 * sin(a)), a * 0.5) end, function() return 0.5 end) end end
	function M.board(pl, pos, yaw, tilt, roll) return CF(pos) * S.P[pl].Rotation * A(0, pi + rad(yaw or 0), 0) * A(rad(tilt or 0), 0, rad(roll or 0)) end
	-- a groove pressed into the snow that grows behind something
	function M.groove(t0, t1, from, to, w)
		local p = part(nil, "Groove", V(w, 0.05, 1), CF(), rgb(176, 200, 234)); local l, r = part(nil, "Lip", V(1, 0.34, 0.34), CF(), rgb(232, 240, 252), "cyl"), part(nil, "Lip", V(1, 0.34, 0.34), CF(), rgb(232, 240, 252), "cyl")
		S:hook(function(t)
			if t < t0 or t >= t1 then p.Parent, l.Parent, r.Parent = nil, nil, nil; return end
			local a, b = from(), to(); local n = (b - a).Magnitude; if n < 0.05 then return end
			local c = CFrame.lookAt((a + b) / 2, b); p.Size = V(w, 0.05, n); p.CFrame = c; l.Size = V(n, 0.34, 0.34); r.Size = l.Size; l.CFrame = c * CF(-w / 2 - 0.05, -0.05, 0) * A(0, pi / 2, 0); r.CFrame = c * CF(w / 2 + 0.05, -0.05, 0) * A(0, pi / 2, 0)
			local f = S:propFolder(); p.Parent, l.Parent, r.Parent = f, f, f
		end)
	end

	-- face heads are shown at almost full transparency 1.6 s before they are needed, so they are sharp on their frame
	S:hook(function(t)
		for _, a in S.actors do
			if a.faces then
				for _, k in a.tr.segs.face or {} do
					if k.t0 > t and k.t0 - t < 1.6 then local f = a.faces:FindFirstChild(k.to); if f and f.Transparency == 1 then f.Transparency = 0.985 end end
				end
			end
		end
	end)
	return M
end
