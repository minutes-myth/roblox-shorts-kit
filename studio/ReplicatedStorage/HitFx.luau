--!nocheck
-- HitFx: cartoon impacts for EVERY video, our own modelled pieces, never particles.
--   in a Film module, after M = ActKit(S):   require(RSI.HitFx:Clone())(S, M)
--   M.hit(t, pos, size, look, o)        a chunky impact star with a white core that snaps open exactly at t and is gone 0.24 s later, streaks shooting out of it.
--                                       pos = function -> world Vector3; size = its radius in studs (tap 0.4, slap 1, body hit 1.7, giant 4); look = "yellow" | "pink" | "blue" | "green"
--                                       front < 0 puts it BEHIND the body, so its rays burst out around it: use that for every big hit (the first try hid the giant tail and a face)
--                                       o = {streaks = 8, len = 0.24, front = studs toward the lens (so a body does not hide it)}
--   M.swoosh(t0, t1, point, width, o)   a smear behind something fast: point = function(t) -> world Vector3 of the fast thing at ANY time (a keyed path, not a live part). It is drawn from t0, and melts away 0.12 s after t1
-- Rules: one per real impact, on the contact frame, with ONE SoundKit sound and a small S:shake. Never over a face at the emotional beat.
local RSI = game.ReplicatedStorage.ShortsKit
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local FAR = CF(36420, -90, 700)
local rgb = Color3.fromRGB
local LOOK = {yellow = rgb(255, 204, 64), pink = rgb(255, 132, 190), blue = rgb(92, 186, 255), green = rgb(104, 214, 148)}
local WHITE = rgb(255, 252, 240)
return function(S, M)
	local K = S.K; local c01 = M.c01; local f = function() return S:propFolder() end
	local function star(name, color, long, short, n)
		local b = {{c = V(), r = V(short, short, 0.3)}}
		for i = 0, n - 1 do local a = i / n * 2 * pi; local l = i % 2 == 0 and long or long * 0.74; table.insert(b, {a = V(), b = V(cos(a) * l, sin(a) * l, 0), ra = 0.27, rb = 0.035, k = 0.05}) end
		local s = require(RSI.SkinKit).build({name = name, parent = f(), cell = 0.065, soft = 0.06, base = color, blobs = b})
		s.part.CastShadow = false; s.part.CFrame = FAR; return s.part, s.part.Size
	end
	local hits, pool, streaks, trails = {}, {}, {}, {}
	local core, coreSize
	local function piece(look)   -- one star of a colour that is not in use yet this frame
		pool[look] = pool[look] or {used = 0}; local q = pool[look]; q.used += 1
		if not q[q.used] then
			if not q[1] then local p, z = star("HitStar_" .. look, look == "core" and WHITE or LOOK[look], 1, look == "core" and 0.5 or 0.52, 12); q[1] = p; q.size = z
			else local p = q[1]:Clone(); p.Parent = f(); q[q.used] = p end
		end
		return q[q.used], q.size
	end
	local function streak(i) if not streaks[i] then local p = Instance.new("Part"); p.Name = "HitStreak"; p.Anchored = true; p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false; p.Material = Enum.Material.SmoothPlastic; local m = Instance.new("SpecialMesh"); m.MeshType = Enum.MeshType.Sphere; m.Parent = p; p.CFrame = FAR; p.Parent = f(); streaks[i] = p end; return streaks[i] end
	function M.hit(t, pos, size, look, o) o = o or {}; table.insert(hits, {t = t, pos = pos, size = size or 1, look = look or "yellow", len = o.len or 0.24, n = o.streaks or 8, front = o.front or 0.6}) end
	local busy
	S:hook(function(t)
		local any = false; for _, h in hits do if t >= h.t and t < h.t + h.len + 0.12 then any = true; break end end
		if not any and not busy then return end; busy = any
		for _, q in pool do q.used = 0 end; local k = 0
		local cam = workspace.CurrentCamera.CFrame
		for _, h in hits do local u = (t - h.t) / h.len
			if u >= 0 and t < h.t + h.len + 0.12 then
				local p = h.pos(); local away = (cam.Position - p).Unit; p += away * h.front
				local face = CFrame.lookAt(p, p + away, cam.UpVector)
				if u < 1 then
					local g = u < 0.22 and 0.55 + 0.6 * (u / 0.22) or 1.15 - 0.15 * c01((u - 0.22) / 0.2); g *= 1 - c01((u - 0.55) / 0.45) ^ 2
					local a, z = piece(h.look); local r = math.max(0.02, h.size * g); a.Size = V(z.X * r, z.Y * r, z.Z * r * 0.4); a.CFrame = face * A(0, 0, h.t * 7 + u * 0.25)
					local b, y = piece("core"); local c = math.max(0.02, h.size * g * 0.62); b.Size = V(y.X * c, y.Y * c, y.Z * c * 0.5); b.CFrame = face * CF(0, 0, -0.12 * h.size) * A(0, 0, h.t * 7 + 0.26 + u * 0.25)
				end
				local v = c01((t - h.t) / (h.len + 0.12))
				for i = 0, h.n - 1 do k += 1; local s = streak(k); local an = (i + 0.5) / h.n * 2 * pi + h.t * 5; local r = h.size * (0.95 + 1.0 * K.ease(v, "out")); local l = h.size * (i % 2 == 0 and 0.62 or 0.4) * (1 - v * v)
					s.Color = i % 2 == 0 and WHITE or LOOK[h.look]; s.Size = V(math.max(0.03, l), math.max(0.03, 0.13 * h.size ^ 0.7 * (1 - v)), 0.05); s.CFrame = face * CF(cos(an) * r, sin(an) * r, 0) * A(0, 0, an) end
			end
		end
		for _, q in pool do for i = q.used + 1, #q do q[i].CFrame = FAR end end
		for i = k + 1, #streaks do streaks[i].CFrame = FAR end
	end)
	function M.curve(q)   -- {{t, V}, ...} -> a smooth path through sampled places, for M.swoosh
		return function(t) local n = #q; if t <= q[1][1] then return q[1][2] end; if t >= q[n][1] then return q[n][2] end
			for i = 2, n do if t <= q[i][1] then local a, b, c, d = q[math.max(1, i - 2)][2], q[i - 1][2], q[i][2], q[math.min(n, i + 1)][2]; local u = (t - q[i - 1][1]) / (q[i][1] - q[i - 1][1])
				return ((b * 2) + (c - a) * u + (a * 2 - b * 5 + c * 4 - d) * u * u + (b * 3 - a - c * 3 + d) * u * u * u) * 0.5 end end end
	end
	-- the smear: one tapered skin with ten bones along the way the thing came
	local ropes = {}
	function M.swoosh(t0, t1, point, width, o) table.insert(trails, {t0, t1, point, width or 0.6, (o or {}).long or 0.16}) end
	S:hook(function(t)
		if #trails == 0 then return end
		for _, p in ropes do p.part.CFrame = FAR end
		local function make(w) local b, bn = {}, {}; for i = 0, 9 do bn["s" .. i] = V(0, -i * 0.5, 0) end
			for i = 0, 8 do table.insert(b, {a = V(0, -i * 0.5, 0), b = V(0, -(i + 1) * 0.5, 0), ra = w * (1 - i / 9.4), rb = w * (1 - (i + 1) / 9.4), bone = "s" .. i}) end
			local rope = require(RSI.SkinKit).build({name = "Swoosh", parent = f(), cell = math.max(0.09, w * 0.24), soft = 0.1, weight = 0.3, base = rgb(236, 248, 255), blobs = b, bones = bn}); rope.part.CastShadow = false; rope.part.Transparency = 0.35; return rope end
		for _, q in trails do if t >= q[1] + 0.03 and t < q[2] + 0.12 then
			local head, tail = math.min(t, q[2]), math.max(q[1], t - q[5]); if head - tail > 0.015 then local D = {}
				for i = 0, 9 do local s = head + (tail - head) * i / 9; local p, n = q[3](s), q[3](s - 0.012); local dn = (n - p).Magnitude > 1e-3 and (n - p).Unit or V(0, -1, 0); local x = dn:Cross(V(0.1, 0.9, 0.3)); x = x.Magnitude > 1e-3 and x.Unit or V(1, 0, 0)
					D["s" .. i] = CFrame.fromMatrix(p, x, -dn) * CF(0, i * 0.5, 0) end
				local w = q[4]; ropes[w] = ropes[w] or make(w); ropes[w]:deform(D.s0, D) end end end
	end)
end
