--!nocheck
-- MotionCheck: the numbers behind "smooth, planted, and the paper behaves". Edit mode, no Play needed.
-- local C = require(RS.ShortsKit.MotionCheck:Clone()); print(C.all(S))      S = require(RS.ShortsKit.<Video>Show:Clone())()
-- C.body(S)  : limb jerk per body part, hands that miss their target (gap > 0.06), legs that left the hip (> 0.06)
-- C.paper(S) : how deep a held sheet goes into a body part (only the gripping hand may touch)
-- C.still(S) : sheet speed while the hand is still (under about 2 studs/s), and the worst sudden jerk (a normal shot is under 200)
-- C.smooth(S): heads and faces: no sudden speed change between two frames
-- C.at(S, t) : show one moment with its last frames, for a capture
local V = Vector3.new
local C = {}
function C.at(S, t) for k = 4, 0, -1 do S:apply(t - k / 60) end end
function C.body(S, t0, t1)
	local gaps, hips, stat, last, n = {}, {}, {}, {}, 0
	local function worst(m, k, v, t) if not m[k] or v > m[k][1] then m[k] = {v, t} end end
	for t = t0 or 0, t1 or S.LEN - 0.05, 1 / 30 do
		S:apply(t); n += 1; if n % 150 == 0 then task.wait() end
		for name, a in S.actors do
			if a.tr:val("on", t) then
				local short = name:gsub("^X%w_", "")
				for _, s in {"r", "l"} do
					if a.tr:val(s .. "w", t) > 0.97 and a.gap and a.gap[s] and a.gap[s] > 0.06 then worst(gaps, short .. " " .. s .. " " .. math.floor(t), a.gap[s], t) end
				end
				if a.baked then
					local T = a.m.Torso.CFrame
					local i = math.clamp(math.floor(t * 120 + 1.5), 1, #a.baked.segOf)
					for sd, k in {[1] = "Right Leg", [-1] = "Left Leg"} do
						if a.baked.F[sd == 1 and "r" or "l"].w[i] > 0.95 then
							local up = T.UpVector:Dot(T * V(sd * 0.5, -1, 0) - a.m[k].CFrame * V(0, 1, 0))
							if up > 0.06 then worst(hips, short .. " " .. math.floor(t), up, t) end
						end
					end
				end
				for _, p in {"Torso", "Head", "Right Arm", "Left Arm"} do
					local pos = a.m[p].CFrame * V(0, p:find("Arm") and -1 or 0.5, 0)
					local L = last[short .. p] or {}
					if L.p and t - L.t < 0.05 then
						local v = (pos - L.p) / (t - L.t)
						if L.v and v.Magnitude < 60 then stat[p] = stat[p] or {}; table.insert(stat[p], (v - L.v).Magnitude) end
						L.v = v
					end
					L.p, L.t = pos, t; last[short .. p] = L
				end
			end
		end
	end
	local out = {}
	for p, l in stat do table.sort(l); table.insert(out, string.format("%s jerk p50 %.2f p95 %.2f", p, l[math.ceil(#l / 2)], l[math.ceil(#l * 0.95)])) end
	for title, m in {["hand gaps"] = gaps, ["hip gaps"] = hips} do
		local l = {}; for k, v in m do table.insert(l, {v[2], string.format("%s %.2f@%.2f", k:gsub(" %d+$", ""), v[1], v[2])}) end
		table.sort(l, function(a, b) return a[1] < b[1] end)
		local s = {}; for _, x in l do table.insert(s, x[2]) end
		table.insert(out, title .. " " .. #s .. ": " .. table.concat(s, ", "))
	end
	return table.concat(out, "\n")
end
function C.paper(S)
	local out = {}
	for _, p in S.props do if p.list and p.strips then
		local worst = {}
		for t = p.t0 + 0.02, p.t1 - 0.02, 1 / 15 do
			S:apply(t)
			for n, a in S.actors do for _, k in {"Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg"} do
				local b = a.m[k]; local h = k == "Head" and V(0.55, 0.55, 0.55) or b.Size / 2
				for _, s in p.strips do for x = -1, 1, 0.25 do
					local l = b.CFrame:PointToObjectSpace(s.CFrame * V(x * s.Size.X / 2, 0, 0))
					local d = math.min(h.X - math.abs(l.X), h.Y - math.abs(l.Y), h.Z - math.abs(l.Z))
					local key = n:gsub("^X%w_", "") .. " " .. k
					if d > 0.03 and (not worst[key] or d > worst[key][1]) then worst[key] = {d, t} end
				end end
			end end
		end
		local s = {}; for k, w in worst do table.insert(s, string.format("%s %.2f@%.2f", k, w[1], w[2])) end
		table.insert(out, string.format("sheet %.2f-%.2f: %s", p.t0, p.t1, #s == 0 and "clean" or table.concat(s, ", ")))
	end end
	return table.concat(out, "\n")
end
function C.still(S)
	local out = {}
	for _, tr in S.paper and S.paper.tracks or {} do
		local w, at, E, j, jt = 0, 0, 0, 0, 0
		local n = tr.n
		for f = 2, #n - 1 do
			local t = (tr.f0 + f - 1) / 60
			E = math.max(E * 0.95, (n[f + 1][0] - n[f - 1][0]).Magnitude * 30)
			local rel = ((n[f + 1][14] - n[f + 1][0]) - (n[f - 1][14] - n[f - 1][0])).Magnitude * 30
			if E < 2 and rel > w then w, at = rel, t end
			local function ac(k) return (n[f + 1][k] - n[f][k] * 2 + n[f - 1][k]).Magnitude * 3600 end
			local top = ac(0)
			for k = 1, 14 do local v = ac(k) - top; if v > j then j, jt = v, t end end
		end
		table.insert(out, string.format("sheet %.2f: still-hand speed %.1f@%.2f, worst jerk %.0f@%.2f", tr.t0, w, at, j, jt))
	end
	return table.concat(out, "\n")
end
-- C.snow(S): no flake may be born under, or drift under, the roof of a building a camera goes near
function C.snow(S)
	local fw, out, n = workspace.World, {}, 0
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	local roofs = {}
	for _, m in S.roofs or fw:GetChildren() do table.insert(roofs, m) end
	rp.FilterDescendantsInstances = roofs
	for _, g in ipairs(S.snow or {}) do for _, a in g.air do
		local e, p = a.e, a.e.Parent
		local m = e.Speed.Max * math.sin(math.rad(e.SpreadAngle.X)) * e.Lifetime.Max
		local bad, at = 0, nil
		for x = p.Position.X - p.Size.X / 2 - m, p.Position.X + p.Size.X / 2 + m, 1 do for z = p.Position.Z - p.Size.Z / 2 - m, p.Position.Z + p.Size.Z / 2 + m, 1 do
			local h = workspace:Raycast(V(x, 90, z), V(0, -81, 0), rp)   -- only things above 9 studs are roofs
			local w = h and h.Instance:GetFullName() or ""
			if h and not (w:find("Tree") or w:find("FrontDoor") or w:find("Lamp")) then bad += 1; at = at or string.format("%.0f, %.0f %s", x, z, h.Instance:GetFullName():sub(-50)) end
		end end
		n += 1
		if bad > 0 then table.insert(out, string.format("box %s: %d spots under a roof, first %s", tostring(p.Position), bad, at)) end
		task.wait()
	end end
	for _, d in S.set and S.set:GetDescendants() or {} do if d:IsA("ParticleEmitter") and d.Enabled and d.Parent.Name:find("Snow") then table.insert(out, "old snow still on: " .. d:GetFullName()) end end
	return "SNOW " .. (#out == 0 and "PASS, " .. n .. " boxes, none under a roof" or "FAIL\n" .. table.concat(out, "\n"))
end
-- C.smooth(S): heads and faces never jerk.
-- A jerk = the turning speed of the head against the chest changes by more than HEAD deg/s from one frame (1/60 s) to the next, or a face
-- control changes speed by more than FACE per second. Cuts are skipped; real hits belong in S.hits = {{who, t0, t1}, ...}.
function C.smooth(S, HEAD, FACE)
	HEAD, FACE = HEAD or 200, FACE or 11   -- 200 = a well eased 60 degree turn in 0.17 s, the quickest that still reads as a turn
	local FP = {"JawDrop", "Pucker", "LeftEyeClosed", "RightEyeClosed", "LeftInnerBrowRaiser", "LeftOuterBrowRaiser", "LeftBrowLowerer", "LeftLipCornerPuller", "LeftLipCornerDown", "LeftEyeUpperLidRaiser", "LeftCheekRaiser"}
	local h, res = {}, {}
	local cuts = {}   -- a cut of either actor is a cut of the picture
	for _, a in S.actors do for _, c in a.baked and a.baked.cuts or {} do table.insert(cuts, c) end end
	local function wrap(d) return (d + 180) % 360 - 180 end
	for f = 0, math.floor(S.LEN * 60) - 1 do
		local t = f / 60
		S:apply(t); if f % 200 == 0 then task.wait() end
		for name, a in S.actors do
			local r = h[name]; if not r then r = {n = 0, seg = -1}; h[name] = r end
			local seg = -1
			if a.tr:val("on", t) then seg = 0; for _, c in cuts do if t >= c - 1e-4 then seg += 1 end end end
			local x, y, z = a.m.Torso.CFrame:ToObjectSpace(a.m.Head.CFrame):ToOrientation()
			local v = {yaw = math.deg(y), pitch = math.deg(x), tilt = math.deg(z)}
			if a.fc then for _, p in FP do v[p] = a.fc[p] end end
			if seg < 0 or seg ~= r.seg then r.n = 0 end
			r.seg = seg; r.n += 1
			for k, x1 in v do
				if r.n >= 3 then
					local ang = k == "yaw" or k == "pitch" or k == "tilt"
					local d1, d0 = x1 - r.b[k], r.b[k] - r.a[k]
					if ang then d1, d0 = wrap(d1), wrap(d0) end
					local j = math.abs(d1 - d0) * 60
					local hit = false
					for _, q in S.hits or {} do if q[1] == name and t >= q[2] and t <= q[3] then hit = true end end
					if j > (ang and HEAD or FACE) and not hit then
						local key = name:gsub("^X%w_", "") .. " " .. (ang and "head " or "face ") .. k
						local e = res[key]; if not e then e = {n = 0, w = {}}; res[key] = e end
						e.n += 1; table.insert(e.w, {j, t})
					end
				end
			end
			-- buzz: the angle goes back and forth on neighbouring frames (small, but the eye sees it as jitter)
			for _, k in {"yaw", "pitch", "tilt"} do
				local z = r[k] or {0, 0}; r[k] = z
				local d2 = r.n >= 3 and wrap(v[k] - r.b[k]) - wrap(r.b[k] - r.a[k]) or 0
				if d2 * z[1] < 0 and z[1] * z[2] < 0 and math.min(math.abs(d2), math.abs(z[1]), math.abs(z[2])) > 0.12 then
					local key = name:gsub("^X%w_", "") .. " head buzz " .. k
					local e = res[key]; if not e then e = {n = 0, w = {}}; res[key] = e end
					e.n += 1; table.insert(e.w, {math.abs(z[1]) * 60, t})
				end
				z[2], z[1] = z[1], d2
			end
			r.a, r.b = r.b, v
		end
	end
	local out, tot = {}, 0
	for k, e in res do
		tot += e.n; table.sort(e.w, function(p, q) return p[1] > q[1] end)
		local s = {}; for i = 1, math.min(6, #e.w) do table.insert(s, string.format("%.0f@%.2f", e.w[i][1], e.w[i][2])) end
		table.insert(out, string.format("%s: %d jerks, worst %s", k, e.n, table.concat(s, " ")))
	end
	table.sort(out)
	S:apply(0)
	return "SMOOTH " .. (tot == 0 and "PASS" or "FAIL, " .. tot .. " jerks\n" .. table.concat(out, "\n"))
end
-- ENTER gate. Inside a shot nobody in the picture may
-- switch on, jump, or come up out of the floor. Exception to judge by eye: somebody the story threw into something (a bush, a cart) climbing out of it.
function C.enter(S, cuts)
	local out, cam, last, open = {}, workspace.CurrentCamera, {}, {}
	local function seen(p) local q = cam.CFrame:PointToObjectSpace(p); local th = math.tan(math.rad(cam.FieldOfView) / 2); return q.Z < -0.5 and math.abs(q.Y) < -q.Z * th and math.abs(q.X) < -q.Z * th * 0.76 end
	for i, t0 in cuts do last = {}
		for t = t0 + 0.01, (cuts[i + 1] or S.LEN) - 0.02, 1 / 30 do S:apply(t)
			for name, a in S.actors do
				local on = a.tr:val("on", t); local p = a.m.Torso.Position; local l = last[name]; local why
				if on and (seen(p) or seen(a.m.Head.Position)) then
					if l and not l.on then why = "switched on inside the shot" elseif l and (p - l.p).Magnitude > 2 then why = "jumped" end
					local fl = (S.PA or S.P)[a:v("pl", t)].Position.Y; if p.Y < fl + 0.6 * a.m.Torso.Size.Y and math.abs(a:v("pitch", t)) < 30 then why = why or "under the floor" end
				end
				if why and open[name .. why] ~= i then open[name .. why] = i; table.insert(out, string.format("%.2f %s %s", t, name, why)) end
				last[name] = {on = on, p = p}
			end
		end
		task.wait()
	end
	S:apply(0); return #out == 0 and "ENTER PASS" or "ENTER FAIL " .. #out .. "\n" .. table.concat(out, "\n")
end
function C.all(S)
	local walk = require(game.ReplicatedStorage.ShortsKit.WalkCheck:Clone())(S)
	return "WALK " .. tostring(walk) .. "\n" .. C.body(S) .. "\n" .. C.paper(S) .. "\n" .. C.still(S) .. "\n" .. C.snow(S) .. "\n" .. C.smooth(S)
end
-- COLLAPSE gate. When a body travels (skips, hops, slides) with no
-- walk and no `cfg.free`, its feet stay planted where the shot began and the tool pulls the hips down to reach them: she sinks and tips.
-- Fix: give the move a walk/run, or list it in cfg.free until the last landing. Lists every stretch over 0.2 s where the feet pull > 0.3 studs.
function C.sink(S)
	local out = {}
	for name, q in S.SINK or {} do
		local a, st, mx = S.actors[name], nil, 0
		for i = 1, #q.need + 1 do
			local t = (i - 1) / q.hz
			local v = q.need[i] or 0
			if v > 0.3 and a:v("on", t) then st = st or t; mx = math.max(mx, v)
			elseif st then if t - st > 0.2 then table.insert(out, string.format("%s %.2f-%.2f pulled down %.2f", name, st, t, mx)) end; st, mx = nil, 0 end
		end
	end
	table.sort(out)
	return #out == 0 and "SINK PASS" or "SINK FAIL " .. #out .. "\n" .. table.concat(out, "\n")
end
-- LIFE. Per shot: how much of what the LENS SEES moves.
-- body = hands, feet, head and chest of the people in the picture, tail = a tail, face = expression or eye change, prop = held or keyed things.
-- C.life(S, cuts, {tails = {S.M.TH, ...}}): "still" = no body point and no fin over 0.35 studs/s; rests over 0.5 s are listed so a person can judge each: on purpose or forgotten?
function C.life(S, cuts, o)
	o = o or {}; local dt, rows, rests, tot = 1 / 15, {}, {}, {n = 0, still = 0, dead = 0, sp = {}}
	local cam = workspace.CurrentCamera
	local function seen(p) local q = cam.CFrame:PointToObjectSpace(p); local th = math.tan(math.rad(cam.FieldOfView) / 2); return q.Z < -0.5 and math.abs(q.Y) < -q.Z * th * 1.02 and math.abs(q.X) < -q.Z * th * 0.78 end
	for i, t0 in cuts do
		local t1 = cuts[i + 1] or S.LEN; local last, n, still, dead, sum, from, k = {}, 0, 0, 0, 0, nil, 0
		local by = {}
		for t = t0 + 0.02, t1 - 0.02, dt do
			S:apply(t); k += 1
			local now, top, topTail, face, prop = {}, 0, 0, false, 0
			local function pt(key, p) now[key] = p; local l = last[key]; if l and seen(p) then return (p - l).Magnitude / dt end; return 0 end
			for name, a in S.actors do if a.tr:val("on", t) then
				local tail; for _, T in o.tails or {} do if T.name == name and T.state(t) then tail = T end end
				local best = 0
				for _, q in {{"Torso", V(0, 0.8, 0)}, {"Head", V(0, 0.2, -0.6)}, {"Head", V(0, 0.8, 0)}, {"Right Arm", V(0, -0.9, 0)}, {"Left Arm", V(0, -0.9, 0)}, {"Right Leg", V(0, -0.9, 0)}, {"Left Leg", V(0, -0.9, 0)}} do
					if not (tail and q[1]:find("Leg")) then best = math.max(best, pt(name .. q[1] .. tostring(q[2]), a.m[q[1]].CFrame * q[2])) end end
				if tail then for _, sd in {"r", "l", "m"} do topTail = math.max(topTail, pt(name .. "fin" .. sd, tail.fin(sd))) end end
				by[name] = math.max(by[name] or 0, best); top = math.max(top, best)
				local f = tostring(a:v("face", t)); if a.fc then for _, p in {"JawDrop", "LeftEyeClosed", "LeftInnerBrowRaiser", "LeftLipCornerPuller", "LeftLipCornerDown", "Pucker"} do f ..= string.format("%.1f", a.fc[p]) end end
				now[name .. "face"] = f; if last[name .. "face"] and last[name .. "face"] ~= f then face = true end
			end end
			for j, p in S.props or {} do if p.fn and t >= p.t0 and t < p.t1 then local ok, c = pcall(p.fn, t); if ok and typeof(c) == "CFrame" then prop = math.max(prop, pt("prop" .. j, c.Position)) end end end
			if k > 1 then
				n += 1; local mv = math.max(top, topTail); sum += mv; table.insert(tot.sp, mv)
				local rest = mv < 0.35
				if rest then still += 1; if not face and prop < 0.35 then dead += 1 end; from = from or t - dt
				elseif from then if t - dt - from > 0.5 then table.insert(rests, string.format("%.1f-%.1f", from, t - dt)) end; from = nil end
			end
			last = now
		end
		if from and t1 - from > 0.5 then table.insert(rests, string.format("%.1f-%.1f", from, t1)) end
		tot.n += n; tot.still += still; tot.dead += dead
		local w = {}; for a, v in by do table.insert(w, string.format("%s %.1f", a:sub(4), v)) end; table.sort(w)
		table.insert(rows, string.format("%2d %5.2f %.2fs mean %5.1f still %3d%% dead %3d%%  %s", i, t0, t1 - t0, sum / math.max(n, 1), 100 * still / math.max(n, 1), 100 * dead / math.max(n, 1), table.concat(w, ", ")))
		task.wait()
	end
	table.sort(tot.sp); S:apply(0)
	return string.format("LIFE: still %.0f%%, dead %.0f%%, speed median %.2f, p75 %.2f\nrests: %s\n%s", 100 * tot.still / tot.n, 100 * tot.dead / tot.n, tot.sp[math.ceil(#tot.sp / 2)], tot.sp[math.ceil(#tot.sp * 0.75)], table.concat(rests, ", "), table.concat(rows, "\n"))
end
return C
