--!nocheck
-- BodyKit: body mechanics over a finished FilmKit film (tools only, every act is still keyed per video).
-- Why: a keyed `lean` tips the legs with the torso (a plank), and `back` / `out` eases start at full speed (a pop).
-- BodyKit bakes every pose channel once and adds what a real body does:
--   smooth acceleration, planted feet (leg IK + knee trick), real steps for every slide and turn, weight over the standing leg,
--   a crouch before and after every hop, hips -> chest -> arms -> head overlap, arms that swing with momentum, relaxed rest arms.
-- Use: local B = BodyKit(S, cfg); B.add / B.osc / B.face / B.look for the acting; B.bake() once at the end.
local V, rad, deg, pi, sin, cos, abs, clamp = Vector3.new, math.rad, math.deg, math.pi, math.sin, math.cos, math.abs, math.clamp
local HZ = 120
local CH = {"x", "y", "d", "yaw", "pitch", "bank", "lean", "roll", "twist", "drop", "hp", "hy", "ht", "rf", "ro", "lf", "lo", "rl", "ll", "rls", "lls", "rlift", "llift", "rfwd", "lfwd", "rw", "lw", "rsp", "lsp"}
-- full width of the smoothing window (s) and overlap: hips first, then chest, arms, head
local WIDTH = {x = 0.2, d = 0.2, y = 0.07, yaw = 0.24, pitch = 0.14, lean = 0.26, roll = 0.24, twist = 0.24, drop = 0.16, hp = 0.2, hy = 0.22, ht = 0.24,
	rf = 0.18, lf = 0.18, ro = 0.18, lo = 0.18, rl = 0.12, ll = 0.12, rlift = 0.12, llift = 0.12, rfwd = 0.12, lfwd = 0.12, rw = 0.12, lw = 0.12}
local LAG = {lean = 0.02, roll = 0.02, rf = 0.04, lf = 0.05, ro = 0.04, lo = 0.05, hp = 0.05, ht = 0.07}
local function smooth(u) u = clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function bump(t, c, w) local u = (t - c) / w; return abs(u) < 1 and (0.5 + 0.5 * cos(pi * u)) or 0 end

return function(S, cfg)
	local B = {steps = {}}
	cfg = cfg or {}
	S.hits = cfg.sharp   -- the only moments a head may jerk (MotionCheck.smooth)
	local LEN = S.LEN
	local N = math.floor(LEN * HZ) + 1
	local adds, oscs = {}, {}
	-- ===== acting layer: order-free accents on top of the keyed choreography =====
	-- a move with a small wind-up, an eased attack, a hold and a soft release
	function B.add(a, t, ch, inT, hold, outT, wind)
		table.insert(adds, {a = a, t = t, ch = ch, i = inT or 0.26, h = hold or 0.2, o = outT or 0.36, w = wind or 0.1})
	end
	-- a windowed swing (nods, sways, giggles, shivers); hz cycles per second
	function B.osc(a, t0, t1, hz, ch, phase) table.insert(oscs, {a = a, t0 = t0, t1 = t1, hz = hz, ch = ch, p = phase or 0}) end
	local function insertKey(a, name, t, v)   -- text channels only (face, look): any order
		local s = a.tr.segs[name]; if not s then s = {}; a.tr.segs[name] = s end
		local i = #s + 1
		while i > 1 and s[i - 1].t0 > t do i -= 1 end
		table.insert(s, i, {t0 = t, d = 0, from = v, to = v})
	end
	function B.face(a, t, name) insertKey(a, "face", t, name) end
	function B.look(a, t, l) insertKey(a, "look", t, l) end

	local function envelope(k, t)
		local u = t - k.t
		if u < -0.12 or u > k.i + k.h + k.o then return 0 end
		if u < 0 then return -k.w * bump(u, 0, 0.12) end
		if u < k.i then return smooth(u / k.i) - k.w * (1 - smooth(u / (k.i * 0.4))) end
		if u < k.i + k.h then return 1 end
		return 1 - smooth((u - k.i - k.h) / k.o)
	end
	local function swing(o, t)
		if t <= o.t0 or t >= o.t1 then return 0 end
		return sin(2 * pi * (o.hz * (t - o.t0) + o.p)) * smooth((t - o.t0) / 0.14) * smooth((o.t1 - t) / 0.18)
	end

	local function bakeActor(name, a)
		local girl = a.fc ~= nil
		local tr = a.tr
		local rawVal = getmetatable(tr).__index.val
		-- every walk is planned here from the real path (see "gait"): the old cycle is off, its keepR / keepL options stay
		local wopts = a.walks
		a.walks = {}
		-- cuts: the actor is placed again
		local cutSet, cuts = {}, {0}
		for _, n in {"pl", "x", "d", "yaw"} do
			for _, k in tr.segs[n] or {} do if (n == "pl" or k.d <= 0) and k.t0 > 0 and not cutSet[k.t0] then cutSet[k.t0] = true; table.insert(cuts, k.t0) end end
		end
		table.sort(cuts)
		local segOf = table.create(N, 1)
		do local s = 1; for i = 1, N do local t = (i - 1) / HZ; while cuts[s + 1] and t >= cuts[s + 1] - 1e-6 do s += 1 end; segOf[i] = s end end
		local lo, hi = {}, {}
		for i = 1, N do local s = segOf[i]; lo[s] = lo[s] or i; hi[s] = i end
		-- 1. sample the keyed film
		local D = {}
		for _, c in CH do local arr = table.create(N, 0); for i = 1, N do arr[i] = rawVal(tr, c, (i - 1) / HZ) or 0 end; D[c] = arr end
		-- 2. tilting the body is not acting: only physical moments (cfg.phys) keep their full lean, the rest becomes a weight shift
		local fwd, side = table.create(N, 0), table.create(N, 0)
		for i = 1, N do
			local t = (i - 1) / HZ
			local g = cfg.lean or 0.3
			for _, p in cfg.phys or {} do if p[1] == name then g = math.max(g, p[4] * smooth((t - p[2]) / 0.15 + 1) * smooth((p[3] - t) / 0.15 + 1)) end end
			local L = D.lean[i]
			local cut = L * (1 - g)
			D.lean[i] = L * g
			if abs(D.pitch[i]) < 8 and D.rl[i] < 60 then fwd[i] = clamp(cut * 0.013, -0.22, 0.22) end
			if cut > 0 and D.hp[i] < 0 then D.hp[i] += math.min(cut * 0.6, -D.hp[i]) elseif cut < 0 and D.hp[i] > 0 then D.hp[i] -= math.min(-cut * 0.6, D.hp[i]) end
		end
		-- 3. the acting
		for _, k in adds do if k.a == name then
			local s0 = segOf[clamp(math.floor(k.t * HZ) + 1, 1, N)]
			for i = math.max(lo[s0], math.floor((k.t - 0.12) * HZ)), math.min(hi[s0], math.ceil((k.t + k.i + k.h + k.o) * HZ) + 1) do
				local e = envelope(k, (i - 1) / HZ)
				for c, v in k.ch do if c == "fwd" then fwd[i] += v * e elseif c == "side" then side[i] += v * e else D[c][i] += v * e end end
			end
		end end
		for _, k in oscs do if k.a == name then
			for i = math.max(1, math.floor(k.t0 * HZ)), math.min(N, math.ceil(k.t1 * HZ) + 1) do
				local e = swing(k, (i - 1) / HZ)
				for c, v in k.ch do if c == "fwd" then fwd[i] += v * e elseif c == "side" then side[i] += v * e else D[c][i] += v * e end end
			end
		end end
		-- 4. smooth acceleration and overlap
		local function conv(src, width, lag)
			local h = math.max(1, math.floor(width * HZ / 2 + 0.5))
			local w, sum = {}, 0
			for k = -h, h do local v = 0.5 + 0.5 * cos(pi * k / (h + 1)); w[k] = v; sum += v end
			local L = math.floor((lag or 0) * HZ + 0.5)
			local out = table.create(N, 0)
			for i = 1, N do
				local a0, b0 = lo[segOf[i]], hi[segOf[i]]
				local s = 0
				for k = -h, h do s += w[k] * src[clamp(i + k - L, a0, b0)] end
				out[i] = s / sum
			end
			return out
		end
		local sharpW = table.create(N, 0)
		local anySharp = false
		for _, p in cfg.sharp or {} do if p[1] == name then anySharp = true; for i = math.floor(p[2] * HZ) + 1, math.min(N, math.floor(p[3] * HZ) + 1) do local t = (i - 1) / HZ; sharpW[i] = math.min(smooth((t - p[2]) / 0.06), smooth((p[3] - t) / 0.06)) end end end
		for c, w in WIDTH do
			local soft = conv(D[c], w, LAG[c])
			if anySharp then local hard = conv(D[c], 0.05, 0); for i = 1, N do if sharpW[i] > 0 then soft[i] += (hard[i] - soft[i]) * sharpW[i] end end end
			D[c] = soft
		end
		fwd, side = conv(fwd, 0.3, 0), conv(side, 0.3, 0)
		-- 5. who stands: per sample, per leg
		local base, stand, air = {}, table.create(N, false), {}
		for s = 1, #cuts do if lo[s] then base[s] = D.y[lo[s]]; if base[s] > 0 then for i = lo[s], hi[s] do base[s] = math.min(base[s], math.max(D.y[i], 0)) end end end end
		local free = {}
		for _, e in cfg.free or {} do if e[1] == name then table.insert(free, e) end end
		for i = 1, N do
			local s = segOf[i]
			stand[i] = abs(D.pitch[i]) < 8 and D.drop[i] < 0.95 and D.y[i] - base[s] < 0.8
			local t = (i - 1) / HZ
			for _, e in free do if t >= e[2] and t < e[3] then stand[i] = false end end
		end
		local function legOk(i, ang, lift) return stand[i] and abs(ang[i]) < 60 and lift[i] < 0.03 end
		-- hops: sink before the push, compress on the landing, arms help
		for s = 1, #cuts do if lo[s] then
			local i = lo[s]
			while i <= hi[s] do
				if stand[i] and D.y[i] - base[s] > 0.03 then
					local a0, top = i, 0
					while i <= hi[s] and D.y[i] - base[s] > 0.03 do top = math.max(top, D.y[i] - base[s]); i += 1 end
					local k = math.min(1, top / 0.4)
					local ta, tb = (a0 - 1) / HZ, (i - 1) / HZ
					for j = math.max(lo[s], a0 - 30), math.min(hi[s], i + 48) do
						local t = (j - 1) / HZ
						D.drop[j] += k * (0.26 * bump(t, ta - 0.06, 0.13) + 0.3 * bump(t, tb + 0.05, 0.13) - 0.05 * bump(t, tb + 0.24, 0.12))
						local arm = k * (-22 * bump(t, ta - 0.06, 0.14) + 16 * bump(t, ta + 0.1, 0.14) - 10 * bump(t, tb + 0.06, 0.14))
						D.rf[j] += arm * (1 - D.rw[j]); D.lf[j] += arm * (1 - D.lw[j])
						local out = k * 14 * bump(t, tb + 0.05, 0.2)
						D.ro[j] += out * (1 - D.rw[j]); D.lo[j] += out * (1 - D.lw[j])
					end
				else i += 1 end
			end
		end end
		-- gait: any longer travel becomes a walk or a run. Feet are planted in the WORLD and the phase only follows the path inside
		-- this shot, so legs can never play in reverse. Direction against the facing picks the step:
		--   forward  = long steps, knees up, opposite arm and leg     run = longer, higher, a short flight
		--   backward = short low careful steps, arms quiet and a bit out     sideways = step and close, feet never cross
		local gaitAt = {}
		B.gaits = B.gaits or {}
		for s = 1, #cuts do if lo[s] then
			local function sp(i) local p, q = math.max(lo[s], i - 3), math.min(hi[s], i + 3); if p == q then return 0 end; return math.sqrt((D.x[q] - D.x[p]) ^ 2 + (D.d[q] - D.d[p]) ^ 2) * HZ / (q - p) end
			local i = lo[s]
			while i <= hi[s] do
				if stand[i] and sp(i) > 0.8 then
					local p, q, gap = i, i, 0
					while i <= hi[s] and stand[i] and gap < 14 do if sp(i) > 0.8 then q = i; gap = 0 else gap += 1 end; i += 1 end
					local g = {a = p, b = q, s = {}, cut0 = p <= lo[s] + 3 and sp(p) > 2, cut1 = q >= hi[s] - 3 and sp(q) > 2}
					if g.cut0 then g.a = lo[s] end
					if g.cut1 then g.b = hi[s] else g.b = math.min(hi[s], q + 16) end
					local tot, f, sd = 0, 0, 0
					g.s[g.a] = 0
					for j = g.a + 1, g.b do
						local dx, dd = D.x[j] - D.x[j - 1], D.d[j] - D.d[j - 1]
						local y = rad(D.yaw[j])
						f += dx * sin(y) - dd * cos(y); sd += -dx * cos(y) - dd * sin(y)
						tot += math.sqrt(dx * dx + dd * dd); g.s[j] = tot
					end
					if tot >= 2.2 then   -- shorter moves are single planned steps (see 6)
						local v = tot / math.max((q - p) / HZ, 0.1)
						local m = math.max(math.abs(f) + math.abs(sd), 0.01)
						g.tot, g.v = tot, v
						g.fw, g.bk, g.sd = math.max(f, 0) / m, math.max(-f, 0) / m, math.abs(sd) / m
						g.run = smooth((v - 3) / 3) * smooth((g.fw - 0.3) / 0.4)
						-- a:walk(t0, t1, {run = true}): the story says RUN, so it must read as one: short fast strides, high
						-- knees, pumping arms, a real bounce. Key the path at 9 studs/s or more; HitCheck.runs fails a slow one.
						for _, w in wopts do if w.o.run and w.t0 < (g.b - 1) / HZ and w.t1 > (g.a - 1) / HZ and g.fw > 0.5 then g.hard = 1; g.run = 1 end end
						local hard = g.hard or 0
						local cw = clamp(1.7 + 0.4 * v, 2, 3.2); local cr = clamp(1.9 + 0.3 * v, 3.2, 5) * (1 - 0.14 * hard)
						g.C = g.fw * (cw + (cr - cw) * g.run) + g.bk * clamp(1.2 + 0.3 * v, 1.4, 2.6) + g.sd * clamp(0.9 + 0.28 * v, 1.2, 2.6)
						g.duty = 0.6 - 0.15 * g.run - 0.07 * hard
						g.lift = g.fw * ((girl and 0.26 or 0.32) + (girl and 0.32 or 0.36) * g.run + 0.34 * hard) + g.bk * 0.15 + g.sd * 0.18
						for _, w in wopts do if w.t0 < (g.b - 1) / HZ and w.t1 > (g.a - 1) / HZ then g.keepR, g.keepL = g.keepR or w.o.keepR, g.keepL or w.o.keepL end end
						g.kind = g.run > 0.5 and "run" or g.fw > 0.6 and "forward" or g.bk > 0.5 and "backward" or "sideways"
						g.name, g.t0, g.t1 = name, (g.a - 1) / HZ, (g.b - 1) / HZ
						table.insert(B.gaits, g)
						for j = g.a, g.b do gaitAt[j] = g; stand[j] = false
							for _, c in {"rl", "ll", "rls", "lls", "rlift", "llift", "rfwd", "lfwd"} do D[c][j] = 0 end end
					end
				else i += 1 end
			end
		end end
		local function bodyAt(g, arc)
			local over = 0
			if arc <= 0 then if g.cut0 then over = arc end; arc = 0 elseif arc >= g.tot then if g.cut1 then over = arc - g.tot end; arc = g.tot end
			local p, q = g.a, g.b
			while q - p > 1 do local m = (p + q) // 2; if g.s[m] <= arc then p = m else q = m end end
			local j = arc >= g.tot and g.b or p
			local x, z = D.x[j], -D.d[j]
			if over ~= 0 then
				local e = over < 0 and math.min(g.b, g.a + 12) or math.max(g.a, g.b - 12)
				local dx, dz = D.x[e] - D.x[j], -D.d[e] - z
				if over > 0 then dx, dz = -dx, -dz end
				local l = math.max(math.sqrt(dx * dx + dz * dz), 1e-3)
				x += dx / l * over; z += dz / l * over
			end
			return x, z, D.yaw[j]
		end
		local function plant(g, sd, arc)
			local x, z, yaw = bodyAt(g, arc)
			local y, sx = rad(yaw), sd * ((girl and 0.42 or 0.52) + 0.08 * g.sd)
			return x - cos(y) * sx, z + sin(y) * sx, yaw - sd * (girl and 1 or 6)
		end
		local gE, gPh = table.create(N, 0), table.create(N, 0)
		-- one foot of a gait at sample i: x, z, angle, height
		local function gaitFoot(g, i, sd, from)
			local ph = g.s[i] / g.C + g.duty / 2 + (sd == 1 and 0 or 0.5)
			local n = math.floor(ph); ph -= n
			local off = n - (sd == 1 and 0 or 0.5)
			local ax, az, aa = plant(g, sd, off * g.C)
			local first = from and n == from.n0
			if first then ax, az, aa = from[1], from[2], from[3] end   -- the first step leaves from where the foot stands
			if ph < g.duty then return ax, az, aa, 0, n end
			local q = (ph - g.duty) / (1 - g.duty)
			if first and from.q0 then q = clamp((q - from.q0) / (1 - from.q0), 0, 1) end
			local bx, bz, ba = plant(g, sd, (off + 1) * g.C)
			local e = smooth(q ^ (1 + 0.3 * g.run))
			local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
			return ax + (bx - ax) * e, az + (bz - az) * e, aa + (ba - aa) * e, g.lift * math.min(1, len / (g.C * 0.6)) * sin(pi * q ^ 0.85), n
		end
		-- 6. feet: planted until the body really leaves them, then one step at a time
		local F = {r = {}, l = {}}
		for _, k in {"r", "l"} do for _, c in {"x", "z", "a", "h", "w"} do F[k][c] = table.create(N, 0) end end
		local toe = girl and 2 or 9
		local spread = girl and 0.47 or 0.56
		local function home(i, key)
			local sd = key == "r" and 1 or -1
			local ang = D[key .. "l"][i]
			local f = clamp(2 * sin(rad(ang)) * 0.8, -0.85, 0.85) + sd * (girl and -0.1 or 0.07)
			local y = rad(D.yaw[i])
			local sx = sd * (spread * a.m.Torso.Size.Y / 2 + (D.drop[i] > 0.3 and 0.1 or 0))
			return D.x[i] - cos(y) * sx + sin(y) * f, -D.d[i] + sin(y) * sx + cos(y) * f, D.yaw[i] - sd * toe
		end
		local sway = table.create(N, 0)
		for s = 1, #cuts do if lo[s] then
			local st = {}
			local busy, lastStep, settled = nil, -99, 0
			for i = lo[s], hi[s] do
				local g = gaitAt[i]
				if g then
					local t = (i - 1) / HZ
					local e0 = g.cut0 and 1 or smooth((i - g.a) / 17)
					local e1 = g.cut1 and 1 or smooth((g.b - i) / 24)
					gE[i], gPh[i] = e0 * e1, g.s[i] / g.C + g.duty / 2
					for sd, k in {[1] = "r", [-1] = "l"} do
						local f = F[k]
						if i == g.a then
							g[k] = i > lo[s] and {f.x[i - 1], f.z[i - 1], f.a[i - 1]} or {plant(g, sd, 0)}
							local p0 = g.duty / 2 + (sd == 1 and 0 or 0.5)
							g[k].n = math.floor(p0)
							if not g.cut0 then g[k].n0 = g[k].n; p0 -= g[k].n; if p0 > g.duty then g[k].q0 = (p0 - g.duty) / (1 - g.duty) end end
						end
						local x, z, an, h, n = gaitFoot(g, i, sd, g[k])
						if n ~= g[k].n then g[k].n = n; table.insert(B.steps, {t = t, a = name, pl = rawVal(tr, "pl", t), x = x, d = -z, y = base[s], len = g.C / 2, run = g.run > 0.5}) end
						local hx, hz, ha = home(g.b, k)
						-- the closing step: a foot that still has to travel to its rest spot is picked up, never dragged
						if e1 < 1 then h = math.max(h, math.min(0.22, 0.6 * math.sqrt((hx - x) ^ 2 + (hz - z) ^ 2)) * sin(pi * e1) / math.max(e1, 0.05)) end
						f.x[i], f.z[i], f.a[i], f.h[i], f.w[i] = hx + (x - hx) * e1, hz + (z - hz) * e1, ha + (an - ha) * e1, h * e0 * e1, 1
					end
					st, busy, lastStep = {}, nil, i
					continue
				end
				local okR, okL = legOk(i, D.rl, D.rlift), legOk(i, D.ll, D.llift)
				local ok = {r = okR, l = okL}
				for _, k in {"r", "l"} do
					if ok[k] and not st[k] then local x, z, an = home(i, k); st[k] = {x = x, z = z, a = an} elseif not ok[k] then st[k] = nil; if busy == k then busy = nil end end
				end
				local v = 0
				if i > lo[s] + 6 then v = math.sqrt((D.x[i] - D.x[i - 6]) ^ 2 + (D.d[i] - D.d[i - 6]) ^ 2) * HZ / 6 end
				if busy then
					local q = st[busy]
					local u = (i - q.i0) / q.n
					if u >= 1 then
						q.x, q.z, q.a = q.tx, q.tz, q.ta; q.i0 = nil
						table.insert(B.steps, {t = (i - 1) / HZ, a = name, pl = rawVal(tr, "pl", (i - 1) / HZ), x = q.x, d = -q.z, y = base[s], len = q.len})
						lastStep = i; busy = nil
					end
				end
				if not busy and ok.r and ok.l and D.y[i] - base[s] < 0.03 then
					local best, bk = 1, nil
					for _, k in {"r", "l"} do
						local j = math.min(hi[s], i + 12)
						local x, z, an = home(j, k)
						local q = st[k]
						local e = math.sqrt((x - q.x) ^ 2 + (z - q.z) ^ 2) / 0.34 + abs(an - q.a) / 26
						if i - lastStep > 26 then e *= 2.4 end   -- standing again: the last foot closes up
						if q.last == nil or q.last < lastStep then e *= 1.25 end
						if e > best then best, bk = e, k end
					end
					if bk then
						local q = st[bk]
						local n = math.floor((v > 5 and 0.15 or v > 2.4 and 0.19 or 0.24) * HZ)
						local j = math.min(hi[s], i + n + 6)
						q.tx, q.tz, q.ta = home(j, bk); q.i0, q.n = i, n; q.sx, q.sz, q.sa = q.x, q.z, q.a
						q.len = math.sqrt((q.tx - q.x) ^ 2 + (q.tz - q.z) ^ 2)
						q.last = i + n; busy = bk
					end
				end
				for _, k in {"r", "l"} do
					local q, f = st[k], F[k]
					if q then
						f.w[i] = 1
						if q.i0 then
							local u = (i - q.i0) / q.n
							local e = smooth(u)
							f.x[i], f.z[i], f.a[i] = q.sx + (q.tx - q.sx) * e, q.sz + (q.tz - q.sz) * e, q.sa + (q.ta - q.sa) * e
							f.h[i] = (0.16 + math.min(q.len, 1) * 0.2) * sin(pi * u) ^ 0.8
							sway[i] = (k == "r" and -1 or 1) * sin(pi * u)
						else f.x[i], f.z[i], f.a[i] = q.x, q.z, q.a end
					else
						f.x[i], f.z[i], f.a[i] = home(i, k)
					end
				end
			end
		end end
		for _, k in {"r", "l"} do F[k].w = conv(F[k].w, 0.14, 0); F[k].h = conv(F[k].h, 0.05, 0) end
		sway = conv(sway, 0.26, 0)
		-- 7. weight, momentum, relaxed arms
		local vx, vz, vyaw = table.create(N, 0), table.create(N, 0), table.create(N, 0)
		for i = 2, N do if segOf[i] == segOf[i - 1] then vx[i], vz[i], vyaw[i] = (D.x[i] - D.x[i - 1]) * HZ, -(D.d[i] - D.d[i - 1]) * HZ, (D.yaw[i] - D.yaw[i - 1]) * HZ end end
		local seed = #name * 1.7
		local A = {f = 0, fv = 0, o = 0, ov = 0, y = 0, yv = 0}
		local w2, dz = (2 * pi * 1.9) ^ 2, 2 * 0.32 * 2 * pi * 1.9
		local hyLead, dip = table.create(N, 0), table.create(N, 0)
		local still = table.create(N, 0)
		for i = 1, N do still[i] = (F.r.w[i] > 0.98 and F.l.w[i] > 0.98 and abs(vx[i]) + abs(vz[i]) < 0.8 and abs(vyaw[i]) < 40) and 1 or 0 end
		still = conv(still, 0.7, 0)
		local calmA = table.create(N, 1)   -- quiet moments fade in and out (a hard switch made both bodies pop)
		for _, c in cfg.calm or {} do if c[1] == name then for i = 1, N do local t = (i - 1) / HZ; if t >= c[2] and t < c[3] then calmA[i] = 0.25 end end end end
		calmA = conv(calmA, 0.8, 0)
		for i = 1, N do
			local s = segOf[i]
			local t = (i - 1) / HZ
			local calm = calmA[i]
			local k0 = smooth((t - cuts[s]) / 0.5)
			local up = abs(D.pitch[i]) < 8 and 1 or 0
			-- weight wanders from leg to leg while standing
			local phase = (s * 0.618 + seed) % 1
			local idle = sin(2 * pi * (t / (girl and 3.1 or 3.7) + phase)); idle = idle * (1.5 - 0.5 * idle * idle)
			local g, ge = gaitAt[i], gE[i]
			local gs = 0
			if g then
				local ph = gPh[i]
				local over = cos(2 * pi * (ph - g.duty / 2))      -- +1 on the right leg, -1 on the left
				local c2 = cos(4 * pi * (ph - g.duty / 2))         -- +1 with a leg under the body, -1 with the legs apart
				gs = over * (girl and 0.1 or 0.07) * (1 - 0.45 * g.run) * ge
				D.drop[i] += ge * c2 * (-0.045 * (1 - g.run) + 0.12 * g.run + 0.07 * (g.hard or 0))
				local sw = cos(2 * pi * (ph - 0.05)) * ge           -- right leg in front
				local A1 = (girl and 20 or 28) * (1 + 0.45 * g.run + 0.75 * (g.hard or 0)) * g.fw + 8 * g.bk + 4 * g.sd
				local kr, kl = g.keepR and 0 or 1 - D.rw[i], g.keepL and 0 or 1 - D.lw[i]
				D.rf[i] -= A1 * sw * kr; D.lf[i] += A1 * sw * kl
				local out = ge * (12 * g.bk + 14 * g.sd + (girl and 7 or 4) * g.run)
				D.ro[i] += out * kr; D.lo[i] += out * kl
				local tw = (girl and 6 or 8) * cos(2 * pi * ph) * (g.fw + 0.4 * g.bk) * ge
				D.twist[i] -= tw; D.hy[i] -= 0.7 * tw                -- the chest counters the hips, the eyes stay on the way
				D.hp[i] += 1.6 * c2 * ge
			end
			local sh = clamp(sway[i] * 0.09 + side[i] + gs + idle * still[i] * k0 * calm * (girl and 0.085 or 0.065), -0.3, 0.3) * up
			local y = rad(D.yaw[i])
			local f = fwd[i] * up
			D.x[i] += -cos(y) * sh + sin(y) * f; D.d[i] -= sin(y) * sh + cos(y) * f
			local r = sh * (girl and 30 or 24)
			D.roll[i] += r; D.ht[i] -= 0.75 * r
			D.twist[i] += idle * still[i] * k0 * calm * 2.2
			-- the chest follows the arms
			local fr, fl = (1 - D.rw[i]), (1 - D.lw[i])
			local j = math.min(hi[s], i + 5)
			D.twist[i] += clamp(0.075 * (D.rf[j] * fr - D.lf[j] * fl), -9, 9) * up
			D.roll[i] += clamp(0.045 * (D.ro[j] * fr - D.lo[j] * fl), -4, 4) * up
			local j2, j1 = math.min(hi[s], i + 12), math.min(hi[s], i + 4)
			dip[i] = clamp((abs(D.rf[j2] - D.rf[j1]) * fr + abs(D.lf[j2] - D.lf[j1]) * fl) * 0.0016, 0, 0.13) * up
			-- the head starts a turn before the shoulders
			local jh = math.min(hi[s], i + 12)
			hyLead[i] = clamp(D.yaw[jh] - D.yaw[i], -40, 40) * 0.75 * up
			-- arms swing on with the momentum
			if i == lo[s] then A = {f = 0, fv = 0, o = 0, ov = 0, y = 0, yv = 0}
			else
				local af = (vx[i] - vx[i - 1]) * HZ * sin(y) + (vz[i] - vz[i - 1]) * HZ * cos(y)
				local as = -(vx[i] - vx[i - 1]) * HZ * cos(y) + (vz[i] - vz[i - 1]) * HZ * sin(y)
				local ay = (vyaw[i] - vyaw[i - 1]) * HZ
				if i == lo[s] + 1 then af, as, ay = 0, 0, 0 end
				af, as, ay = clamp(af, -60, 60), clamp(as, -60, 60), clamp(ay, -6000, 6000)
				local dt = 1 / HZ
				A.fv += (-w2 * A.f - dz * A.fv - 48 * af) * dt; A.f += A.fv * dt
				A.ov += (-w2 * A.o - dz * A.ov - 40 * as) * dt; A.o += A.ov * dt
				A.yv += (-w2 * A.y - dz * A.yv - 0.62 * ay) * dt; A.y += A.yv * dt
			end
			local flare = math.min(abs(vyaw[i]) * 0.03, 14)
			local nr, nl = sin(t * 1.7 + seed) * 2.2, sin(t * 1.43 + seed * 2) * 2.2
			local restR = 1 - clamp((abs(D.rf[i]) + abs(D.ro[i])) / 16, 0, 1)
			local restL = 1 - clamp((abs(D.lf[i]) + abs(D.lo[i])) / 16, 0, 1)
			local m = up
			D.rf[i] += fr * (clamp(A.f + A.y, -32, 32) * m + nr + restR * (girl and 5 or 6))
			D.lf[i] += fl * (clamp(A.f - A.y, -32, 32) * m + nl + restL * (girl and -4 or -5))
			D.ro[i] += fr * (clamp(A.o, -20, 20) * m + flare + restR * (girl and 5 or 7))
			D.lo[i] += fl * (clamp(-A.o, -20, 20) * m + flare + restL * (girl and 11 or 9))
		end
		dip = conv(dip, 0.2, 0); hyLead = conv(hyLead, 0.1, 0)
		for i = 1, N do D.hy[i] += hyLead[i]; D.drop[i] += dip[i] end
		-- 8. the hips sink as far as the planted feet need
		local Z = a.m.Torso.Size.Y / 2   -- body scale: a small grandma or a big man has shorter or longer legs
		local need = table.create(N, 0)
		for i = 1, N do
			local s = segOf[i]
			local wm = math.max(F.r.w[i], F.l.w[i])
			if wm > 0.02 then
				local T = CFrame.new(D.x[i], 3 + D.y[i] - D.drop[i], -D.d[i]) * CFrame.Angles(0, pi + rad(D.yaw[i]), 0)
					* CFrame.new(0, -Z, 0) * CFrame.Angles(-rad(D.lean[i]), rad(D.twist[i]), rad(D.roll[i]))
				local n = 0
				for sd, k in {[1] = "r", [-1] = "l"} do
					local f = F[k]
					if f.w[i] > 0.02 then
						local H = T * V(sd * 0.5 * Z, 0, 0)
						local h2 = math.min((H.X - f.x[i]) ^ 2 + (H.Z - f.z[i]) ^ 2, 2.6 * Z * Z)
						local floor = base[s] + 3 - 3 * Z + math.max(0, D.y[i] - base[s]) + f.h[i] * Z
						n = math.max(n, (H.Y - floor - math.sqrt(4 * Z * Z - h2)) * f.w[i])
					end
				end
				need[i] = clamp(n + 0.015, 0, 0.9)
			end
		end
		need = conv(need, 0.09, 0)
		for i = 1, N do D.drop[i] += need[i] end
		S.SINK = S.SINK or {}; S.SINK[name] = {need = need, hz = HZ}   -- MotionCheck.sink reads it

		-- ===== playback from the baked tables =====
		local function look(arr, t)
			local f = clamp(t * HZ, 0, N - 1.001)
			local i = math.floor(f) + 1
			local u = f - (i - 1)
			local s = segOf[i]
			if segOf[i + 1] ~= s then
				local c = cuts[segOf[i + 1]]
				return t >= c - 1e-6 and arr[i + 1] or arr[i]
			end
			return arr[i] + (arr[i + 1] - arr[i]) * u
		end
		tr.val = function(self, n, t) local arr = D[n]; if arr then return look(arr, t) end; return rawVal(self, n, t) end
		-- 1 = the head may aim at its look target, 0 = the body spins fast and carries the head (FilmKit aimHead)
		local aim = table.create(N, 1)
		for i = 1, N do aim[i] = 1 - smooth((abs(vyaw[i]) - 60) / 200) end
		aim = conv(aim, 0.6, 0)
		a.baked = {D = D, F = F, cuts = cuts, segOf = segOf, base = base, aim = function(t) return look(aim, t) end}
		local basePose = getmetatable(a).__index.pose
		a.pose = function(self, t, P)
			basePose(self, t, P)
			if not rawVal(tr, "on", t) then return end
			if abs(look(D.pitch, t)) > 12 then return end
			local wr, wl = look(F.r.w, t), look(F.l.w, t)
			local pl = P[rawVal(tr, "pl", t)]
			local torso = self.m.Torso.CFrame
			local Tl = pl:Inverse() * torso
			local si = segOf[clamp(math.floor(t * HZ + 1.0001), 1, N)]
			local y0 = base[si] + 3 - 3 * Z + math.max(0, look(D.y, t) - base[si])
			local Rt = (self.j.root.C0 * self.j.root.C1:Inverse()).Rotation
			for sd, k in {[1] = "r", [-1] = "l"} do
				local joint = self.j[k .. "h"]
				local f, w = F[k], k == "r" and wr or wl
				local c0 = joint.C0
				local ang = look(D[k .. "l"], t)
				if ang < 30 then   -- a leg hangs from the hip, it does not tilt with the chest
					c0 = CFrame.new(c0.Position) * Rt:Inverse() * c0.Rotation
				end
				if w > 0.001 then
					local H = Tl * V(sd * 0.5 * Z, -Z, 0)
					local lift = look(f.h, t) * Z
					local fy = y0 + lift
					local P0 = V(look(f.x, t), fy, look(f.z, t))
					local L = (H - P0).Magnitude
					local u = (H - P0).Unit
					local an = pi + rad(look(f.a, t))
					local lk = V(-sin(an), 0, -cos(an))
					local g = gaitAt[clamp(math.floor(t * HZ) + 1, 1, N)]
					local bend = clamp((2 - L / Z) * (g and 46 + 24 * g.run or 46), 0, g and 26 + 26 * g.run or 24)   -- knee trick: the top of the leg comes forward as the hips sink or the foot lifts
					u = (u * cos(rad(bend)) + lk * sin(rad(bend))).Unit
					local r = lk:Cross(u).Unit
					local z = r:Cross(u)
					local low = Z * (abs(r.Y) * 0.5 + abs(u.Y) + abs(z.Y) * 0.5)
					local c = P0 + u * Z; c = V(c.X, fy + low, c.Z)
					local leg = CFrame.fromMatrix(c, r, u)
					c0 = c0:Lerp(Tl:Inverse() * leg * joint.C1, w)
				end
				joint.C0 = c0
			end
		end
	end
	function B.bake()
		local t0 = os.clock()
		for n, a in S.actors do bakeActor(n, a) end
		table.sort(B.steps, function(p, q) return p.t < q.t end)
		B.time = os.clock() - t0
		return B
	end
	return B
end
