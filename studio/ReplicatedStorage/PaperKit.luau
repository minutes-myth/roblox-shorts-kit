--!nocheck
-- PaperKit: a held sheet of paper that behaves like paper.
-- The keyed prop pose is only the GRIP: everything below the hand hangs, swings late, bends, and rests on bodies.
-- The motion is simulated once per shot and stored, so any time can still be scrubbed and recorded at half speed.
-- local paper = PaperKit(S, {{t0 = shot start of the prop, grip = page height of the hand, keep = {{from, to, 0..1 stiffness}}, wind = n (0: it only moves when it is moved, then rests), live = true (it is thrown or
--   unrolled at the start, not already hanging), skip = {["XS_MOMO Right Arm"] = true} for an arm that writes on it,
--   front = true when hands touch the written side (the page gives way backwards)}, ...})
--   the prop needs a "Page" (W x H, front -Z with GFront, back GBack), "RollTop", "RollLow", "Knob"s; S:prop(...) marked .list = true
-- paper.point(t, y): the real place of page height y at time t (nil outside its shots)
local V = Vector3.new
local N, HZ, SUB = 14, 60, 4
local W, H = 2.1, 3.0
return function(S, specs)
	local P = {tracks = {}}
	local folder = S:propFolder()
	local old = folder:FindFirstChild("PaperSheet"); if old then old:Destroy() end
	local sheet = Instance.new("Model"); sheet.Name = "PaperSheet"
	local lists = {}
	S:apply(0)
	for _, p in S.props do if p.list then table.insert(lists, p) end end
	local src = lists[1].model
	local strips, texts = {}, {}
	for i = 1, N do
		local s = src.Page:Clone(); s.Name = "Strip" .. i; s.Transparency = 0
		for _, face in {"GFront", "GBack"} do
			local g = s:FindFirstChild(face)
			if g then
				local w, h = g.CanvasSize.X, g.CanvasSize.Y
				local f = Instance.new("Frame"); f.Name = "Clip"; f.BackgroundTransparency = 1; f.Size = UDim2.fromOffset(w, h); f.Position = UDim2.fromOffset(0, 2 - h / N * (i - 1))
				for _, c in g:GetChildren() do if c:IsA("GuiObject") then c.Parent = f end end
				f.Parent = g; g.CanvasSize = Vector2.new(w, h / N + 4); g.ClipsDescendants = true
				if face == "GFront" then texts[i] = f end
			end
		end
		s.Parent = sheet; strips[i] = s
	end
	local function copy(n, i) local k = 0; for _, c in src:GetChildren() do if c.Name == n then k += 1; if k == i then local x = c:Clone(); x.Parent = sheet; return x end end end end
	local rollT, rollL = copy("RollTop", 1), copy("RollLow", 1)
	local knobs = {copy("Knob", 1), copy("Knob", 2), copy("Knob", 3), copy("Knob", 4)}
	local cyl = src:GetPivot():ToObjectSpace(src.RollTop.CFrame).Rotation
	local base = {top = src.RollTop.Size / src:GetScale(), low = src.RollLow.Size / src:GetScale(), knob = src.Knob.Size / src:GetScale()}
	for _, p in lists do for _, d in p.model:GetDescendants() do if d:IsA("BasePart") then d.Transparency = 1; d.CastShadow = false elseif d:IsA("SurfaceGui") then d.Enabled = false end end end

	local function boxes(cf, o)
		local out = {}
		for name, a in S.actors do if a:v("on", S.now) ~= false then for _, k in {"Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"} do
			local b = a.m[k]
			if (b.Position - cf.Position).Magnitude < 3.4 and not (o.skip and o.skip[name .. " " .. k]) then table.insert(out, {cf = b.CFrame, h = k == "Head" and V(0.56, 0.56, 0.56) or b.Size / 2, arm = k:find("Arm") ~= nil, who = name, k = k}) end
		end end end
		return out
	end
	-- how far a page-wide row at c must move along n (the page normal) to leave a box
	local function clear(b, c, x, n, half, r)
		local need = 0
		local dn = b.cf:VectorToObjectSpace(n)
		for u = -1, 1, 0.25 do
			local l = b.cf:PointToObjectSpace(c + x * (half * u))
			local hx, hy, hz = b.h.X + r, b.h.Y + r, b.h.Z + r
			if math.abs(l.X) < hx and math.abs(l.Y) < hy and math.abs(l.Z) < hz then
				local e = math.huge
				for _, q in {{l.X, dn.X, hx}, {l.Y, dn.Y, hy}, {l.Z, dn.Z, hz}} do
					if math.abs(q[2]) > 1e-3 then e = math.min(e, ((q[2] > 0 and q[3] or -q[3]) - q[1]) / q[2]) end
				end
				need = math.max(need, e)
			end
		end
		return need
	end
	local function bake(p, o)
		local f0, f1 = math.floor(p.t0 * HZ), math.ceil(math.min(p.t1, S.LEN) * HZ)
		local s = p.sfn and p.sfn(p.t0) or 1
		local half, L = W * s / 2, H * s / N
		local ng = math.clamp(math.ceil((H / 2 - (o.grip or 1.2)) / H * N), 1, N)   -- rows 0..ng are carried by the hand
		local tr = {f0 = f0, s = s, t0 = p.t0, t1 = p.t1, n = {}, x = {}}
		local pos, prev, lift = {}, {}, 0
		-- the hand's needed distance first (smoothed), so the page never jumps when an arm comes near
		local frames = {}
		for f = f0, f1 do
			local t = math.clamp(f / HZ, p.t0 + 1e-3, p.t1 - 1e-3)
			S:apply(t)
			local cf = p.fn(t)
			local bx = boxes(cf, o)
			local z, sgn = cf.ZVector, 0
			local up, dn = 0, 0
			for _, b in bx do
				local side = (o.front or cf:PointToObjectSpace(b.arm and (b.cf * V(0, 0.8, 0)) or b.cf.Position).Z <= 0) and 1 or -1   -- away from the body
				for i = 0, ng do
					local e = clear(b, cf * V(0, (H / 2 - i * H / N) * s, 0), cf.XVector, z * side, half, 0.04)
					if e < 0.7 then if side > 0 then up = math.max(up, e) else dn = math.max(dn, e) end end
				end
			end
			table.insert(frames, {t = t, cf = cf, bx = bx, off = up >= dn and up or -dn})
			if #frames % 120 == 0 then task.wait() end
		end
		for i, fr in frames do
			local m = 0
			for j = math.max(1, i - 8), math.min(#frames, i + 8) do if math.abs(frames[j].off) > math.abs(m) then m = frames[j].off end end
			fr.m = m
		end
		for i, fr in frames do
			local sum, k = 0, 0
			for j = math.max(1, i - 8), math.min(#frames, i + 8) do sum += frames[j].m; k += 1 end
			fr.cf = fr.cf + fr.cf.ZVector * (sum / k)
		end
		-- the sheet as rows of angles in the plane square to its width: 0 = hanging straight down. Each row follows the row above it
		-- with a delay (a damped spring), gravity pulls it down and the hand's own speed throws it. Always damped, so it can never flap wildly.
		local x, u0, n0
		local function plane(cf) x = cf.XVector; u0 = V(0, 1, 0) - x * x.Y; u0 = u0.Magnitude > 0.05 and u0.Unit or cf.YVector; n0 = x:Cross(u0) end
		local last
		local function angle(cf)
			local y = cf.YVector; local a = math.atan2(y:Dot(n0), y:Dot(u0))
			if last then a += math.round((last - a) / (2 * math.pi)) * 2 * math.pi end
			last = a; return a
		end
		local a, w, pos, hold = {}, {}, {}, {}
		local gv, gp = V(0, 0, 0), nil
		local function lay(cf)
			pos[0] = cf * V(0, H / 2 * s, 0)
			for i = 1, N do pos[i] = pos[i - 1] - (u0 * math.cos(a[i]) + n0 * math.sin(a[i])) * L end
		end
		local function step(cf, fr, t, dt)
			plane(cf)
			local rig = angle(cf)
			local keep = 0
			for _, k in o.keep or {} do keep = math.max(keep, k[3] * math.clamp((t - k[1]) / 0.12 + 1, 0, 1) * math.clamp((k[2] - t) / 0.12 + 1, 0, 1)) end
			local g = cf * V(0, (H / 2 - ng * H / N) * s, 0)
			local v = gp and (g - gp) / dt or V(0, 0, 0); gp = g
			local acc = (v - gv) / dt; gv = gv + (v - gv) * math.min(1, dt * 30); acc = (acc * math.min(1, dt * 30)):Dot(n0)
			acc = math.clamp(acc, -60, 60)
			local span = math.max((N - ng) * L, 0.3)
			for i = 1, ng do a[i] = rig; w[i] = 0 end
			for i = ng + 1, N do
				local up = i > 1 and a[i - 1] or rig
				local f = 520 * (up - a[i]) - 26 / span * math.sin(a[i]) + acc / span * 0.5 * math.cos(a[i])
				f += (o.wind or 0) * (math.sin(t * 2.3 + i * 0.3) + 0.6 * math.sin(t * 3.9 + i * 0.5)) * 2.4
				if keep <= 0 or not hold[i] then hold[i] = a[i] end
				f += 900 * keep * (hold[i] - a[i])   -- firmer where it already hangs, never dragged somewhere else
				w[i] = (w[i] + f * dt) / (1 + (24 + 30 * keep) * dt)
				a[i] += w[i] * dt
				local most = o.bend or 0.075   -- paper is stiff: a few degrees between rows, so it curves and never folds or curls up
				if a[i] - up > most then a[i] = up + most; w[i] = math.min(w[i], 0) elseif up - a[i] > most then a[i] = up - most; w[i] = math.max(w[i], 0) end
			end
			for it = 1, 3 do   -- rest on bodies: the free part tilts away as one piece, no kink
				lay(cf)
				local z = cf.ZVector
				for i = ng + 1, N do
					for _, b in fr.bx do
						local side = (o.front or cf:PointToObjectSpace(b.arm and (b.cf * V(0, 0.8, 0)) or b.cf.Position).Z <= 0) and 1 or -1
						local m = z * side
						local e = clear(b, pos[i], x, m, half * (i == N and 1.15 or 1), i == N and 0.17 * s + 0.02 or 0.05)
						if e > 0 and e < 0.8 then
							local d = math.clamp(e / ((i - ng) * L), 0, 0.12)
							for j = ng + 1, N do
								local r = -u0 * math.sin(a[j]) + n0 * math.cos(a[j])
								local sg = -r:Dot(m) > 0 and 1 or -1
								a[j] += sg * d * 0.6; if w[j] * sg < 0 then w[j] *= 0.3 end
							end
							lay(cf)
						end
					end
				end
			end
			lay(cf)
		end
		plane(frames[1].cf)
		do local r = angle(frames[1].cf); for i = 1, N do a[i] = r; w[i] = 0 end end
		if not o.live then for k = 1, 180 do step(frames[1].cf, frames[1], frames[1].t, 1 / 120) end end   -- already hanging when the shot opens
		local rows = {}
		for i, fr in frames do
			local cf0 = frames[math.max(i - 1, 1)].cf
			for k = 1, SUB do step(cf0:Lerp(fr.cf, k / SUB), fr, fr.t, 1 / (HZ * SUB)) end
			rows[i] = table.clone(a)
		end
		do   -- paper moves only when it is moved: its speed limit follows how much the hand just moved, a still hand = a still sheet
			local E, cur = o.live and 7 or 0, table.clone(rows[1])
			for i, fr in frames do
				local p0 = frames[math.max(i - 1, 1)].cf
				local hv = (fr.cf.Position - p0.Position).Magnitude * HZ + math.acos(math.clamp(fr.cf.YVector:Dot(p0.YVector), -1, 1)) * HZ * 1.5
				E = math.max(E * math.exp(-1 / (HZ * 0.3)), math.min(hv, 9))
				local k = 1 - math.exp(-1 / (HZ * (0.03 + 0.15 * math.clamp(1 - E / 3, 0, 1))))
				local cap = math.min(0.25 + E, 9) / HZ
				for r = 1, N do
					cur[r] = r <= ng and rows[i][r] or cur[r] + math.clamp((rows[i][r] - cur[r]) * k, -cap, cap)
				end
				rows[i] = table.clone(cur)
			end
		end
		for i, fr in frames do   -- a last soft filter over 5 frames
			plane(fr.cf)
			for r = 1, N do
				local sum, k = 0, 0
				for j = math.max(1, i - 2), math.min(#rows, i + 2) do local q = 3 - math.abs(j - i); sum += rows[j][r] * q; k += q end
				a[r] = sum / k
			end
			lay(fr.cf)
			tr.n[i] = table.clone(pos); tr.n[i][0] = pos[0]; tr.x[i] = fr.cf.XVector
		end
		return tr
	end
	local raw = S.apply
	for _, p in lists do
		local o
		for _, c in specs do if math.abs(c.t0 - p.t0) < 0.02 then o = c end end
		table.insert(P.tracks, bake(p, o or {}))
	end
	local function at(tr, t)
		local u = math.clamp(t * HZ - tr.f0 + 1, 1, #tr.n); local i = math.floor(u); local j = math.min(i + 1, #tr.n)
		return i, j, u - i
	end
	local function find(t) for _, tr in P.tracks do if t >= tr.t0 and t < tr.t1 then return tr end end end
	function P.point(t, y)
		local tr = find(t); if not tr then return nil end
		local i, j, u = at(tr, t)
		local k = math.clamp((H / 2 - y) / H * N, 0, N); local a = math.min(math.floor(k), N - 1)
		local function q(n) return tr.n[i][n]:Lerp(tr.n[j][n], u) end
		return q(a):Lerp(q(a + 1), k - a)
	end
	local function show(t)
		local tr = find(t)
		if not tr then sheet.Parent = nil; return end
		local i, j, u = at(tr, t)
		local s, x = tr.s, tr.x[i]:Lerp(tr.x[j], u)
		local q = {}
		for n = 0, N do q[n] = tr.n[i][n]:Lerp(tr.n[j][n], u) end
		local frames = {}
		for n = 1, N do
			local up = (q[n - 1] - q[n]).Unit
			local r = (x - up * x:Dot(up)).Unit
			frames[n] = CFrame.fromMatrix((q[n - 1] + q[n]) / 2, r, up)
			strips[n].Size = V(W * s, H * s / N * (1 + 4 * N / 600), 0.03); strips[n].CFrame = frames[n]
		end
		local a = CFrame.new(q[0]) * frames[1].Rotation; local b = CFrame.new(q[N]) * frames[N].Rotation
		rollT.Size = base.top * s; rollT.CFrame = a * CFrame.new(0, 0.02 * s, 0.04 * s) * cyl
		rollL.Size = base.low * s; rollL.CFrame = b * CFrame.new(0, -0.04 * s, 0) * cyl
		for k, d in knobs do d.Size = base.knob * s; d.CFrame = (k <= 2 and a or b) * CFrame.new((k % 2 == 0 and 1.2 or -1.2) * s, 0, 0) * cyl end
		local from
		for _, p in lists do if t >= p.t0 and t < p.t1 then from = p.model.Page.GFront; p.strips = strips end end
		for _, f in texts do
			f.crime.MaxVisibleGraphemes = from.crime.MaxVisibleGraphemes; f.ten.MaxVisibleGraphemes = from.ten.MaxVisibleGraphemes
			f.under1.Size = from.under1.Size; f.under2.Size = from.under2.Size
		end
		sheet.Parent = folder
	end
	S.apply = function(self, t) raw(self, t); show(t) end
	S.paper = P
	return P
end
