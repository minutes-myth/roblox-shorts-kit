--!nocheck
-- LawnKit
-- A park, garden or field, made the way SnowFeet makes snow: one clean cartoon surface with soft light and dark patches, low mounds, little bumps, pebbles,
-- clover, a few flowers and fallen leaves. No blades. Everything that touches it sinks in and leaves a print in its own shape with a pushed-up rim.
-- Leaves are alive: a gust sweeps them along (o.gusts), a few always drift down from the trees, one that is stepped on lies flat in the print.
--   L.build()          once in Edit: cuts the leaf shapes (ReplicatedStorage.ShortsKit.LawnShapes)
--   L.smooth(true)     takes the grassy texture off the world's lawns (false puts it back when the video is done)
--   L.run(S, {place = "park", from = , to = , area = {x0, x1, d0, d1}, cuts = S.CUTS, sink = 0.12, animals = {fn(t) -> critter or nil},
--             flat = true (nobody steps on it: no prints, feet stay where they are), tol = how far the grass may lie above or below the place's floor (0.12),
--             gusts = {{t0, t1, fn(x, d) -> dirx, dird, strength}}, fall = {x0, x1, d0, d1, top}})      call AFTER BodyKit has baked
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local RSI = game.ReplicatedStorage.ShortsKit
local L = {}
L.LEAVES = {rgb(255, 190, 70), rgb(255, 150, 66), rgb(238, 104, 76), rgb(255, 214, 96), rgb(214, 226, 84), rgb(200, 122, 70)}
local WHITE = Color3.new(1, 1, 1)

function L.build()
	local old = RSI:FindFirstChild("LawnShapes"); if old then old:Destroy() end
	local f = Instance.new("Folder"); f.Name = "LawnShapes"
	local function blk(s, c) local p = Instance.new("Part"); p.Anchored = true; p.Size, p.CFrame = s, c; p.Parent = workspace; return p end
	-- a leaf = two halves folded along the rib, each a thin plate with its edge cut to an outline; tip at -z, stem at +z, about 1 long
	local OUT = {{{0, -0.56}, {0.13, -0.36}, {0.25, -0.1}, {0.27, 0.12}, {0.18, 0.32}, {0, 0.42}}, {{0, -0.46}, {0.2, -0.34}, {0.36, -0.08}, {0.35, 0.16}, {0.2, 0.34}, {0, 0.36}}}
	for k, out in OUT do
		local bits = {}
		for _, s in {-1, 1} do
			local plate = blk(V(0.42, 0.045, 1.2), CF(s * 0.21, 0, 0)); local cuts = {}
			for i = 1, #out - 1 do
				local a, b = V(out[i][1] * s, 0, out[i][2]), V(out[i + 1][1] * s, 0, out[i + 1][2]); local dir = (b - a).Unit; local n = V(-dir.Z, 0, dir.X); if n.X * s < 0 then n = -n end
				table.insert(cuts, blk(V(2, 1, 1), CFrame.fromMatrix((a + b) / 2 + n * 0.5, dir, V(0, 1, 0), dir:Cross(V(0, 1, 0)))))
			end
			local u = plate:SubtractAsync(cuts, Enum.CollisionFidelity.Box); plate:Destroy(); for _, c in cuts do c:Destroy() end
			u.CFrame = A(0, 0, s * (k == 1 and 0.36 or 0.24)) * u.CFrame; u.Parent = workspace; table.insert(bits, u)
		end
		table.insert(bits, blk(V(0.055, 0.06, 0.95), CF(0, 0.005, 0.06))); table.insert(bits, blk(V(0.05, 0.05, 0.26), CF(0, 0.03, 0.6) * A(-0.35, 0, 0)))
		local first = table.remove(bits, 1); local u = first:UnionAsync(bits, Enum.CollisionFidelity.Box); first:Destroy(); for _, b in bits do b:Destroy() end
		u.Name = "Leaf" .. k; u.UsePartColor = true; u.Anchored = true; u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow = false, false, false, false; u.Material = Enum.Material.SmoothPlastic
		u:SetAttribute("C", u.CFrame); u.Parent = f
	end
	f.Parent = RSI; return f
end

-- the world's lawns: clean like our snow sheet, instead of the grassy texture
function L.smooth(on)
	local n = 0
	for _, p in workspace.World:GetDescendants() do
		if p:IsA("BasePart") then
			if on and p.Material == Enum.Material.Grass and p.Size.X * p.Size.Z > 60 then p.Material = Enum.Material.SmoothPlastic; p:SetAttribute("Lawn", true); n += 1
			elseif not on and p:GetAttribute("Lawn") then p.Material = Enum.Material.Grass; p:SetAttribute("Lawn", nil); n += 1 end
		end
	end
	return n
end

-- one green for the whole world: the darker house gardens take the park's colour
function L.oneGreen(on)
	local n, green = 0, rgb(110, 196, 76)
	for _, p in workspace.World:GetDescendants() do
		if p:IsA("BasePart") then local old = p:GetAttribute("LawnColor")
			if on and not old and p:GetAttribute("Lawn") and p.Name ~= "Bush" and p.Color ~= green then p:SetAttribute("LawnColor", p.Color); p.Color = green; n += 1
			elseif not on and old then p.Color = old; p:SetAttribute("LawnColor", nil); n += 1 end
		end
	end
	return n
end

local function part(par, size, cf, col, egg)
	local p = Instance.new("Part"); p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = 0, 0; p.Material = Enum.Material.SmoothPlastic; p.Size, p.CFrame, p.Color = size, cf, col
	if egg then local s = Instance.new("SpecialMesh"); s.MeshType = Enum.MeshType.Sphere; s.Parent = p end
	p.Parent = par; return p
end
local function leaf(par, r, size, k, col)
	local src = RSI.LawnShapes["Leaf" .. k]; local c = src:GetAttribute("C"); local p = src:Clone(); p.Size = src.Size * size; p.Color = col or L.LEAVES[r:NextInteger(1, #L.LEAVES)]; p.Parent = par
	return p, CF(c.Position * size) * c.Rotation
end
-- is a point inside the 3:4 picture of any lens (with a margin)
local function seen(cams, w, m)
	for _, c in cams do
		local p = c[1]:PointToObjectSpace(w); local z = -p.Z
		if z > -1 then local h = math.tan(rad(c[2]) / 2) * math.max(z, 0) * 1.08 + (m or 1.2); if math.abs(p.Y) < h and math.abs(p.X) < h * 0.75 + 0.6 then return true end end
	end
	return false
end

function L.run(S, o)
	local O = S.P[o.place]
	if not o.flat then S.PA = S.PA or table.clone(S.P); S.PA[o.place] = O - V(0, o.sink or 0.12, 0) end
	local function here(t) return t >= o.from and t < o.to and S.cam:val("pl", t) == o.place end
	local function cutAfter(t) for _, c in o.cuts do if c > t + 0.001 then return c end end; return o.to end
	local cams = {}
	for t = o.from + 0.02, o.to - 0.02, 0.2 do if here(t) then S:apply(t); local c = workspace.CurrentCamera; table.insert(cams, {c.CFrame, c.FieldOfView}) end end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = {workspace.World}
	local function lawn(x, d)   -- the colour of the open lawn here, or nil
		local r = workspace:Raycast((O * CF(x, 60, -d)).Position, V(0, -80, 0), rp)
		if r and math.abs(r.Position.Y - O.Y) < (o.tol or 0.12) and (r.Instance:GetAttribute("Lawn") or r.Instance.Material == Enum.Material.Grass) then return r.Instance.Color, r.Position.Y - O.Y end
	end

	-- ===== what touches the ground, for the whole film: every foot, hand, back, head and hoof that is on it, until the cut =====
	local marks, live, shot = {}, {}, nil
	for t = o.from + 0.02, o.to - 0.02, 1 / 15 do
		if not o.flat and here(t) then
			S:apply(t); local c1 = cutAfter(t); local first = c1 ~= shot; if first then shot = c1; live = {} end
			local function press(id, x, d, yaw, hw, hd, kind)
				local l = live[id]
				if l and (l.x - x) ^ 2 + (l.d - d) ^ 2 < 0.05 and math.abs((l.yaw - yaw + 45) % 90 - 45) < 12 then return end
				l = {x = x, d = d, yaw = yaw, hw = hw, hd = hd, kind = kind or "Box", t0 = first and t - 0.3 or t, t1 = c1, r = math.sqrt(hw * hw + hd * hd)}; live[id] = l; table.insert(marks, l)
			end
			for n, a in S.actors do if a:v("on", t) and a:v("pl", t) == o.place then
				for _, pn in {"Left Leg", "Right Leg", "Left Arm", "Right Arm", "Torso", "Head"} do local p = a.m:FindFirstChild(pn); if p then
					local cf = O:ToObjectSpace(p.CFrame); local s = p.Size / 2; if pn == "Head" then s = V(0.6, 0.6, 0.6) end
					local rx, ry, rz = cf.RightVector, cf.UpVector, cf.LookVector
					local low = cf.Y - math.abs(rx.Y) * s.X - math.abs(ry.Y) * s.Y - math.abs(rz.Y) * s.Z
					if low < 0.05 then
						local ax = {{rx, s.X}, {ry, s.Y}, {rz, s.Z}}; table.sort(ax, function(p1, p2) return math.abs(p1[1].Y) < math.abs(p2[1].Y) end)
						local a1, a2, up = ax[1], ax[2], ax[3]; local c = V(cf.X, 0, cf.Z); local reach = a2[2]
						if math.abs(up[1].Y) < 0.93 then c += V(a2[1].X, 0, a2[1].Z) * (a2[1].Y > 0 and -1 or 1) * a2[2] * 0.6; reach *= 0.5 end   -- a tilted limb presses with its low end
						press(n .. pn, c.X, -c.Z, math.deg(math.atan2(-a1[1].Z, a1[1].X)), a1[2] * 1.04, reach * 1.04)
					end
				end end
			end end
			for i, fn in o.animals or {} do local c = fn(t); if c then for l, p in c.feet do local q = O:PointToObjectSpace(p); if q.Y < 0.06 then press("animal" .. i .. l, q.X, -q.Z, 0, 0.5, 0.5, "Trunk") end end end end
		end
	end
	-- a newer print treads out an older one under it
	for i, q in marks do for j = i - 1, 1, -1 do local p = marks[j]; if p.t1 == q.t1 and p.t1 > q.t0 and math.max(q.r, p.r) < 1 and (p.x - q.x) ^ 2 + (p.d - q.d) ^ 2 < 0.45 then p.t1 = q.t0; p.out = true end end end
	local function used(x, d, m) for _, q in marks do if (x - q.x) ^ 2 + (d - q.d) ^ 2 < (q.r + m) ^ 2 then return true end end; return false end

	-- ===== the surface =====
	local model = Instance.new("Model"); model.Name = "Lawn"; model.Parent = S:propFolder()
	local q = o.area; local r = Random.new(o.seed or 5); local leaves = {}
	local function whole(x, d, a, b) return lawn(x - a, d) and lawn(x + a, d) and lawn(x, d - b) and lawn(x, d + b) and lawn(x, d) end
	-- rings: {area, how big things are, how many per stud, details too?}
	local function ring(z, inner, k, dense, near)
		local n = math.floor((z[2] - z[1]) * (z[4] - z[3]) * dense)
		for i = 1, n do
			if i % 400 == 0 and game:GetService("RunService"):IsRunning() then task.wait() end
			local x, d = r:NextNumber(z[1], z[2]), r:NextNumber(z[3], z[4])
			if not (inner and x > inner[1] and x < inner[2] and d > inner[3] and d < inner[4]) and seen(cams, (O * CF(x, 0.2, -d)).Position, 1.5 * k) then
				local w, h = r:NextNumber(2.2, 5.6) * k, r:NextNumber(0.8, 1.9) * k; local base, dy = lawn(x, d); local kind = i % 20
				if base then
					local at = O * CF(x, dy, -d) * A(0, r:NextNumber(-0.4, 0.4), 0)
					if kind < 6 then   -- soft patches, in shade and in light, thin as paint
						if whole(x, d, w * 0.55, h * 0.6) then part(model, V(w, 0.07, h), at * CF(0, -0.012 + (i % 7) * 0.0016, 0), kind < 3 and base:Lerp(rgb(30, 110, 50), 0.16) or base:Lerp(rgb(206, 246, 140), 0.17), true) end
					elseif kind < 8 then   -- low mounds, only where nobody walks
						if whole(x, d, w * 0.5, h * 0.8) and not used(x, d, w * 0.5 + 0.5) then part(model, V(w * 0.9, 0.5 * k ^ 0.5, h * 1.3), at * CF(0, -0.04, 0), base:Lerp(rgb(236, 255, 150), 0.12), true) end
					elseif kind < 11 then   -- little bumps, half sunk
						if not used(x, d, 0.25) then local s = r:NextNumber(0.22, 0.5) * k; part(model, V(s * 1.3, s * 0.7, s), at * CF(0, s * 0.08, 0), base:Lerp(i % 2 == 0 and rgb(236, 255, 150) or rgb(30, 110, 50), 0.2), true) end
					elseif kind == 11 and near then   -- pebbles
						if not used(x, d, 0.25) then for j = 0, i % 3 do local s = r:NextNumber(0.14, 0.34); part(model, V(s * 1.3, s * 0.8, s), at * CF(j * 0.3 - 0.2, s * 0.15, j % 2 * 0.24), j % 2 == 0 and rgb(222, 214, 204) or rgb(190, 184, 188), true) end end
					elseif kind < 14 and near then   -- clover, close to the ground
						if not used(x, d, 0.3) then for j = 0, 2 do local a = j * 2.09; part(model, V(0.34, 0.07, 0.3), at * CF(cos(a) * 0.17, 0.09, sin(a) * 0.17) * A(sin(a) * 0.25, 0, -cos(a) * 0.25), rgb(64, 156, 74), true) end; part(model, V(0.08, 0.1, 0.08), at * CF(0, 0.06, 0), rgb(150, 214, 120), true) end
					elseif kind == 14 and near then   -- a small round flower
						if not used(x, d, 0.35) then local c = ({WHITE, rgb(255, 196, 220), rgb(255, 224, 110)})[i % 3 + 1]; part(model, V(0.08, 0.3, 0.08), at * CF(0, 0.13, 0), rgb(98, 172, 78)); for j = 0, 4 do local a = j * 1.257; part(model, V(0.24, 0.09, 0.24), at * CF(cos(a) * 0.16, 0.3, sin(a) * 0.16), c, true) end; part(model, V(0.18, 0.14, 0.18), at * CF(0, 0.33, 0), rgb(255, 190, 70), true) end
					else   -- fallen leaves, more of them in loose heaps
						if math.noise(x * 0.13, d * 0.13, 3.3) > -0.22 then
							local s = r:NextNumber(0.4, 0.68) * (near and 1 or k ^ 0.8); local p, off = leaf(model, r, s, r:NextInteger(1, 2)); local rot = A(0, r:NextNumber(0, 6.28), 0) * A(r:NextNumber(-0.16, 0.16), 0, r:NextNumber(-0.16, 0.16))
							local l = {p = p, off = off, x = x, d = d, y = 0.07 * s + 0.02 + dy, rot = rot, s = s, k = r:NextNumber(0.6, 1.3), key = 0}; p.CFrame = O * CF(x, l.y, -d) * rot * off; if near then table.insert(leaves, l) end
						end
					end
				end
			end
		end
	end
	local m = o.mid or 45; local z1, z2 = {q[1] - m, q[2] + m, q[3] - m, q[4] + m}, {q[1] - 320, q[2] + 320, q[3] - 320, q[4] + 320}
	ring(q, nil, 1, o.dense or 1.5, true); ring(z1, q, 1.8, 0.36, false); if o.far ~= false then ring(z2, z1, 5, 0.02, false) end

	-- leaves that keep drifting down from the trees
	local falling = {}
	if o.fall then for i = 1, 7 do local p, off = leaf(model, r, r:NextNumber(0.5, 0.75), i % 2 + 1); table.insert(falling, {p = p, off = off, x = r:NextNumber(o.fall[1], o.fall[2]), d = r:NextNumber(o.fall[3], o.fall[4]), t = i * 0.83, T = r:NextNumber(4.6, 6.2)}) end end

	-- ===== prints (FootPrintShapes) and moving leaves =====
	local who = {Box = {}, Trunk = {}}   -- which mark a print shows now
	local pool, base = {Box = {}, Trunk = {}}, lawn(0, (q[3] + q[4]) / 2) or rgb(110, 196, 76)
	local src = {}; for kind in pool do src[kind] = {}; for _, p in RSI.FootPrints[kind]:GetChildren() do src[kind][p.Name] = {p = p, c = RSI.FootPrints[kind].WorldPivot:ToObjectSpace(p.CFrame), s = p.Size} end end
	local HALF = {Box = 0.52, Trunk = 0.36}
	local function sm(u) u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
	S.lawn = {marks = marks, leaves = leaves, model = model}
	local was = false
	S:hook(function(t)
		local now = here(t); if not now and not was then return end; was = now
		local parts, cfs, c1 = {}, {}, cutAfter(t)
		local cnt = {Box = 0, Trunk = 0}; local onNow = {}
		for _, k in marks do
			if now and k.t0 - 0.04 <= t and t < k.t1 and (k.t1 == c1 or k.out) and k.t0 > (S.cutBefore and S.cutBefore(t) or -1) - 0.5 then
				cnt[k.kind] += 1; local n = cnt[k.kind]; local g = pool[k.kind][n]
				if not g then g = {}; for name, b in src[k.kind] do local p = b.p:Clone(); p.Color = name == "Rim" and base:Lerp(rgb(236, 255, 150), 0.24) or base:Lerp(rgb(40, 84, 30), 0.42); p.Parent = model; g[name] = p end; pool[k.kind][n] = g end
				local sx, sz = k.hw / HALF[k.kind], k.hd / HALF[k.kind]; local u = sm((t - k.t0 + 0.04) / 0.1)
				local at = O * CF(k.x, -0.14 * (1 - u) + (n % 7) * 0.0015, -k.d) * A(0, rad(k.yaw), 0)
				for name, p in g do local b = src[k.kind][name]; if who[k.kind][n] ~= k then p.Size = b.s * V(sx, 1, sz); if name == "Rim" then p.Color = base:Lerp(rgb(236, 255, 150), k.r > 1.1 and 0.07 or 0.24) end end; table.insert(parts, p); table.insert(cfs, at * CF(b.c.Position * V(sx, 1, sz)) * b.c.Rotation) end
				who[k.kind][n] = k; table.insert(onNow, k)
			end
		end
		for kind, c in cnt do for i = c + 1, #pool[kind] do for _, p in pool[kind][i] do table.insert(parts, p); table.insert(cfs, CF(36300, -90, 700)) end end end
		if now then
			local gust; for _, g in o.gusts or {} do if t >= g[1] and c1 >= g[1] and t < cutAfter(g[1]) + 0.001 then gust = g end end
			for i, l in leaves do
				local key, x, d, y, turn = 0, l.x, l.d, l.y, nil
				if gust then
					local gx, gd, w = gust[3](l.x, l.d); local u = math.clamp((t - gust[1] - l.k * 0.16) / (gust[2] - gust[1]), 0, 1)
					if u > 0 then local e = 1 - (1 - u) ^ 2; local far = w * l.k * e; x += gx * far - gd * sin(u * 5 + i) * 0.5 * w * 0.15; d += gd * far; y += math.abs(sin(u * pi * (1.5 + l.k))) * (1 - u) * w * 0.32 * l.k * (gust[4] and math.clamp((l.d - gust[4]) / 5, 0.12, 1) or 1); if gust[4] then d = math.max(d, math.min(l.d, gust[4])) end; turn = A(sin(u * 9 + i) * (1 - u) * 1.6, u * 7 * l.k, sin(u * 11 + i * 2) * (1 - u) * 1.6); key = u end
				end
				-- trodden flat into the print
				local flat = false
				if not turn then for _, k in onNow do local dx, dd = x - k.x, d - k.d; if dx * dx + dd * dd < k.r * k.r and t > k.t0 then flat = true; break end end; key = flat and -1 or 0 end
				if l.key ~= key then l.key = key; table.insert(parts, l.p); table.insert(cfs, O * CF(x, flat and 0.03 or y, -d) * (turn or CF()) * (flat and A(0, l.k * 5, 0) or l.rot) * l.off) end
			end
			for i, l in falling do
				local u = ((t + l.t) / l.T) % 1; local fall = math.min(u / 0.86, 1); local still = u > 0.86; local w = (1 - fall) * 0.5 + 0.5
				local sway = still and 0 or sin(fall * 13 + i); local y = o.fall[5] * (1 - fall) + 0.08
				table.insert(parts, l.p); table.insert(cfs, O * CF(l.x + fall * 2.4 + 0.7 * w * sin(fall * 13 + i), y, -l.d) * A(sway * 0.5, fall * 6 + i, cos(fall * 13 + i) * (still and 0 or 0.7)) * l.off)
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
	return S.lawn
end
return L
