--!nocheck
-- CritterKit: any four-legged cartoon animal, moving properly. The animal itself is a `spec` (CowKit is the example to copy).
--   local cow = CritterKit.new(spec, parent)
--   cow:pose(floorCF, k)              one pose. floorCF = the floor point under it, looking the way it faces.
--   cow:play(fn, t, t0, t1)           best: fn(t) -> floorCF, k. Adds what a real body does by itself: blinks, breathing, and ears, belly, tail and
--                                     collar tag that follow late and swing on after a stop. A pure function of story time (safe for half speed).
-- k (angles in degrees): headYaw, headPitch (+ = up), headTilt, neck (+ = down), glare 0..1, lid 0..1, smile 0..1, lookX, lookY (-1..1), pupil, jaw 0..1, chew -1..1, tongue 0..1,
--   ears (+ = droop, - = pricked), tail (lift), swish, pitch (+ = nose up), roll, hop (studs), squash 0..1 (knees bend), sit 0..1, blush 0..1, brow, sad 0..1,
--   fl, fr, bl, br = one leg swung (degrees, + = forward), feet = {fl = V(x, y, z)} = a hoof moved from its spot (z minus = forward),
--   gait = {phase = distance walked / CritterKit.cycle(kind), kind = "walk" | "trot" | "run", amount = 0..1}. Hooves that are not moved stay planted while the body moves.
-- After a pose: headCF, collarCF, bodyCF, tagSwing, feet[leg] = the point under a hoof.
local RSI = game.ReplicatedStorage.ShortsKit
local Skin = require(RSI.SkinKit:Clone())
local V, CF, rad, sin, cos, pi = Vector3.new, CFrame.new, math.rad, math.sin, math.cos, math.pi
local clamp, max, min, lerp = math.clamp, math.max, math.min, math.lerp
local function A(x, y, z) return CFrame.Angles(rad(x or 0), rad(y or 0), rad(z or 0)) end
local function about(D, p, r) return D * CF(p) * r * CF(-p) end   -- turn a joint around its own point
local function sm(x) x = clamp(x, 0, 1); return x * x * (3 - 2 * x) end
local C = {}; C.__index = C
local LEGS = {"fl", "fr", "bl", "br"}
local GAIT = {   -- when each hoof lifts, how much of the time it stands, studs per cycle, lift
	walk = {fl = 0.25, fr = 0.75, bl = 0, br = 0.5, stand = 0.66, cycle = 1.6, lift = 0.32, bob = 0.05, rock = 2, low = 0.14},
	trot = {fl = 0.5, fr = 0, bl = 0, br = 0.5, stand = 0.48, cycle = 2.4, lift = 0.45, bob = 0.14, rock = 3, low = 0.14},
	run = {fl = 0.52, fr = 0.64, bl = 0, br = 0.12, stand = 0.26, cycle = 4.4, lift = 0.6, bob = 0.34, rock = 11, low = 0.12},
}
function C.cycle(kind) return GAIT[kind or "walk"].cycle end

local function ball(m, name, size, color, mat)
	local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = 0, 0; p.Material = mat or Enum.Material.SmoothPlastic; p.Color = color; p.Size = size
	local e = Instance.new("SpecialMesh"); e.MeshType = Enum.MeshType.Sphere; e.Parent = p; p.Parent = m; return p
end

function C.new(spec, parent)
	local m = Instance.new("Model"); m.Name = spec.name or "Critter"; m.Parent = parent
	local self = setmetatable({model = m, spec = spec, pieces = {}, eyes = {}, D = {}}, C)
	local bones = {body = spec.body, hips = spec.hips, chest = spec.chest, belly = spec.belly, neck = spec.neck, head = spec.head}
	for _, l in LEGS do local g = spec.legs[l]; bones[l .. "1"] = g[1]; bones[l .. "2"] = g[2] end
	local b = table.clone(spec.skin); b.bones = bones; b.parent = m; b.name = "Skin"; self.skin = Skin.build(b)
	if spec.tail then local n = {}; for i, p in spec.tail.points do if i < #spec.tail.points then n["t" .. i] = p end end
		local q = table.clone(spec.tail.skin); q.bones = n; q.parent = m; q.name = "Tail"; self.tail = Skin.build(q); self.tailN = #spec.tail.points - 1 end
	for _, p in spec.pieces do local q = table.clone(p); q.parent = m; table.insert(self.pieces, {skin = Skin.build(q), on = p.on, name = p.name, group = p.group}) end
	for i, e in spec.eyes do
		local r = e.r
		local y = {e = e, ball = ball(m, "Eye", V(r, r, r) * 2, e.white or Color3.new(1, 1, 1)), pupil = ball(m, "Pupil", V(r * 0.86, r * 1.12, r * 0.3), e.pupil), shine = ball(m, "Shine", V(r * 0.3, r * 0.34, r * 0.16), Color3.new(1, 1, 1), Enum.Material.Neon),
			shine2 = ball(m, "Shine", V(r * 0.15, r * 0.15, r * 0.1), Color3.new(1, 1, 1), Enum.Material.Neon)}
		for _, w in {1, -1} do   -- eyelids are half shells that roll over the ball, like real ones; the upper one has a dark lash line
			y[w == 1 and "up" or "low"] = Skin.build{parent = m, name = w == 1 and "LidUp" or "LidLow", shadow = false, cell = r * 0.11, soft = 0, base = e.lid, blobs = {{c = V(), r = r * 1.1}}, cuts = {{plane = V(0, -w, 0), at = V(0, 0, 0), k = 0.05}},
				paint = w == 1 and {{color = e.lash, k = 0, blobs = {{plane = V(0, -1, 0), at = V(0, r * 0.13, 0)}}}} or nil}
		end
		self.eyes[i] = y
	end
	for _, q in spec.blush or {} do table.insert(self.pieces, {part = ball(m, "Blush", q.size, q.color), at = q.at, on = "head", group = "blush"}) end
	return self
end

-- two bones from the hip to the hoof; the knee points along `pole`
local function leg(hip, foot, l1, l2, pole)
	local d = foot - hip; local L = clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.999); local u = d.Unit
	foot = hip + u * L
	local a = (l1 * l1 - l2 * l2 + L * L) / (2 * L); local h = math.sqrt(max(l1 * l1 - a * a, 0))
	local side = pole - u * pole:Dot(u); side = side.Magnitude > 1e-3 and side.Unit or V(0, 0, 1)
	return hip + u * a + side * h, foot
end
local function limb(from, to, right) local y = (from - to).Unit; local z = right:Cross(y).Unit; return CFrame.fromMatrix(from, y:Cross(z), y, z) end

function C:pose(floorCF, k)
	k = k or {}; local sp, D = self.spec, self.D
	local F = floorCF
	local g = k.gait and GAIT[k.gait.kind or "walk"]; local amt = g and (k.gait.amount or 1) or 0; local ph = g and k.gait.phase or 0
	local sit, sq = k.sit or 0, k.squash or 0
	local bob = g and amt * (g.bob * (g == GAIT.run and max(0, sin((ph - 0.62) * 2 * pi)) or math.abs(sin(ph * 2 * pi)) - 0.5) - g.low) or 0
	local rock = g and amt * g.rock * sin((ph + 0.06) * 2 * pi) * (g == GAIT.walk and 0.6 or 1) or 0
	local sway = g and g ~= GAIT.run and amt * 2.6 * sin(ph * 2 * pi) or 0
	local root = F * CF(0, (k.hop or 0) - 0.42 * sq - 0.62 * sit + bob, 0)
	local pitch = (k.pitch or 0) + 30 * sit + rock
	local body = about(root, sp.body, A(pitch, 0, (k.roll or 0) + sway))
	D.body = body; D.hips = about(body, sp.hips, A(-6 * sit - rock * 0.5, 0, -sway * 0.8)); D.chest = about(body, sp.chest, A(-0.35 * pitch, (k.headYaw or 0) * 0.12, sway * 0.4))
	local bl = k.bellyLag or V(); D.belly = body * CF(bl.X, bl.Y + (k.breath or 0) * 0.035, bl.Z)
	D.neck = about(D.chest, sp.neck, A(-pitch * 0.35 - (k.neck or 0) * 0.55 + (k.headPitch or 0) * 0.35, (k.headYaw or 0) * 0.4, (k.headTilt or 0) * 0.3))
	D.head = about(D.neck, sp.head, A(-pitch * 0.3 - (k.neck or 0) * 0.45 + (k.headPitch or 0) * 0.65 - rock * 0.4, (k.headYaw or 0) * 0.52, (k.headTilt or 0) * 0.7))
	-- legs: a hoof has its own place in the world, the knee follows
	self.feet = {}
	local up, right = F.UpVector, F.RightVector
	for _, l in LEGS do
		local q = sp.legs[l]; local front = l:sub(1, 1) == "f"
		local base = D[front and "chest" or "hips"]
		local hip = base * q[1]
		local rest, l1, l2 = q[3], (q[2] - q[1]).Magnitude, (q[3] - q[2]).Magnitude
		local foot, lift = F * rest, 0
		if (k.hop or 0) > 0.001 or k.free then local hang = min(1, (k.hop or 1) * 2.5); foot = foot:Lerp(F.Rotation * (rest - q[1]) * 0.93 + hip, hang); lift = hang * 0.4 end
		if sit > 0 and not front then foot = F * (rest + V((rest.X > 0 and 0.22 or -0.22) * sit, 0, -0.85 * sit)) end
		if g then
			local u = (ph - g[l]) % 1; local z, y = 0, 0; local st = g.cycle * g.stand
			if u < 1 - g.stand then local w = u / (1 - g.stand); z = st * (0.5 - sm(w)); y = g.lift * sin(w * pi) else z = st * ((u - (1 - g.stand)) / g.stand - 0.5) end
			foot += (F.Rotation * V(0, y, z)) * amt; lift = max(lift, y / g.lift * amt * 0.9)
		end
		local a = k[l]
		if a and math.abs(a) > 0.5 then foot = foot:Lerp(hip + F.Rotation * A(a) * (rest - q[1]), min(1, math.abs(a) / 20)); lift = max(lift, min(1, math.abs(a) / 40)) end
		local o = k.feet and k.feet[l]; if o then foot += F.Rotation * o; lift = max(lift, clamp(o.Y * 1.4, 0, 1)) end
		local pole = F.LookVector * (front and 1 or -1) + right * (rest.X > 0 and 0.12 or -0.12)
		if sit > 0.3 and not front then pole = up + F.LookVector * 0.6 end
		local knee, ankle = leg(hip, foot, l1, l2, pole)
		D[l .. "1"] = limb(hip, knee, right) * limb(q[1], q[2], V(1, 0, 0)):Inverse()
		D[l .. "2"] = limb(knee, ankle, right) * limb(q[2], q[3], V(1, 0, 0)):Inverse()
		-- the hoof lies flat when it stands and hangs loose when it is up
		local flat = CF(ankle) * F.Rotation * CF(-q[3]); local loose = about(D[l .. "2"], q[3], A(front and -28 or 22))
		local pf, pl = flat * CF(q[3]), loose * CF(q[3]); D[l .. "3"] = pf:Lerp(pl, sm(lift)) * CF(-q[3]); self.feet[l] = D[l .. "3"] * V(q[3].X, 0, q[3].Z)
	end
	-- face
	local jaw = k.jaw or 0
	D.jaw = about(D.head * CF((k.chew or 0) * 0.1, -0.05 * math.abs(k.chew or 0) - 0.02 * jaw, 0), sp.jaw, A(-24 * jaw, 0, (k.chew or 0) * 4))
	D.tongue = D.jaw * CF(0, 0, -0.34 * (k.tongue or 0))
	local ears = (k.ears or 0); local el = k.earLag or 0
	for _, w in {1, -1} do local n = w == 1 and "earR" or "earL"; if sp[n] then D[n] = about(D.head, sp[n], A(el * 0.8, w * (-10 * max(0, -ears)), w * (-26 * ears - el * 0.6 + (k["ear" .. w] or 0)))) end end
	local gl, lid, smile = k.glare or 0, k.lid or 0, k.smile or 0
	for i, y in self.eyes do
		local e = y.e; local side = e.c.X > 0 and 1 or -1; local at = D.head * CF(e.c) * (e.rot or CF())
		y.ball.CFrame = at
		local pu = k.pupil or 1; y.pupil.Size = V(e.r * 0.86 * pu, e.r * 1.12 * pu, e.r * 0.3)
		local lk = at * A((k.lookY or 0) * 24, -(k.lookX or 0) * 26 + side * 7, 0)
		y.pupil.CFrame = lk * CF(0, 0, -e.r * 0.9); y.shine.CFrame = lk * A(15, -13, 0) * CF(0, 0, -e.r * 1.03); y.shine2.CFrame = lk * A(-14, 11, 0) * CF(0, 0, -e.r * 1.03)
		local close = max(lid, k.blink or 0)
		-- 62 = wide open, 6 = half, -34 = shut; an angry eye is cut by a slanting lid
		y.up:place(at * A(0, 0, side * (gl * 24) * (1 - (k.blink or 0))) * A(lerp(lerp(62, 20, gl), -34, close), 0, 0))
		y.low:place(at * A(0, 0, side * smile * 8) * A(-(lerp(lerp(lerp(66, 46, gl), 14, smile), 36, close)), 0, 0))
	end
	for _, w in {1, -1} do local n = w == 1 and "browR" or "browL"; if sp[n] then D[n] = about(D.head * CF(0, -0.2 * gl + 0.1 * (k.brow or 0), -0.05 * gl), sp[n], A(0, 0, w * (-6 + 30 * gl - 16 * (k.sad or 0)))) end end
	self.skin:deform(body, D)
	for _, p in self.pieces do
		if p.skin then p.skin:place(D[p.on]) else p.part.CFrame = D[p.on] * p.at; p.part.Transparency = 1 - 0.75 * (k.blush or 0) end
		if p.group == "collar" then p.skin.part.Transparency = k.collar == false and 1 or 0 end
	end
	if self.tail then
		local T, pts, at = {}, sp.tail.points, D.hips
		for i = 1, self.tailN do
			local f = (i - 1) / (self.tailN - 1)
			local lagS = k.tailAt and k.tailAt(f) or (k.swish or 0)
			at = about(at, pts[i], A((i <= 3 and (k.tail or 0) * 0.33 or 0) + (k.tailUp or 0) * (1 - f) * 0.4, 0, lagS * (0.25 + 0.55 * f))); T["t" .. i] = at
		end
		self.tail:deform(D.hips, T)
	end
	self.headCF, self.collarCF, self.bodyCF = D.head * CF(sp.head), D.neck * sp.collar, body * CF(sp.body)
	self.tagSwing = k.tagSwing or 0
end

function C:play(fn, t, t0, t1)
	t0 = t0 or -1e9; local function at(x) return fn(clamp(x, t0, (t1 or 1e9) - 0.001)) end
	local f, k = at(t); k = table.clone(k)
	-- how the body was moving a moment ago (never read across the cut)
	local dt = 0.05; local function pos(x) local c, q = at(x); return c.Position + V(0, q.hop or 0, 0), c, q end
	local p0 = pos(t); local p1 = pos(t - dt); local p2, _, q2 = pos(t - 2 * dt)
	local function soft(v, m) return v.Magnitude > 1e-4 and v.Unit * (m * math.tanh(v.Magnitude / m)) or v end
	local vel = (p0 - p2) / (2 * dt); local acc = (p0 - 2 * p1 + p2) / (dt * dt)
	local L = f.Rotation:Inverse(); local walk = k.gait and (k.gait.amount or 1) or 0; local ph = k.gait and k.gait.phase or 0
	if not k.bellyLag then k.bellyLag = soft(L * (vel * -0.012 - acc * 0.0012), 0.14) + V(0, 0.05 * walk * sin((ph * 2 + 0.2) * 2 * pi), 0) end
	local hy = (k.headYaw or 0) - (q2.headYaw or 0)
	k.earLag = 26 * math.tanh(((k.headPitch or 0) - (q2.headPitch or 0)) / 30 + vel.Y * 0.06)
	k.tagSwing = 34 * math.tanh((L * vel).X * -0.05 - hy * 0.03 - ((k.roll or 0) - (q2.roll or 0)) * 0.05) + 9 * walk * sin(ph * 2 * pi)
	k.tailUp = 60 * math.tanh(vel.Y * -0.03) + (k.gait and k.gait.kind == "run" and 46 or 0)
	-- the tail is a whip: each piece does what the root did a little earlier
	if not k.tailAt then k.tailAt = function(u) local _, q = at(t - u * 0.22); return q.swish or 0 end end
	k.breath = sin(t * 2.6)
	-- a blink every few seconds, sometimes two; ears flick on their own
	local n = math.floor(t / 2.7); local r = (n * 0.754877 + 0.31) % 1; local b0 = n * 2.7 + 0.4 + r * 1.9
	local function blink(u) return u > 0 and u < 0.2 and (u < 0.07 and sm(u / 0.07) or 1 - sm((u - 0.09) / 0.11)) or 0 end
	if k.blink == nil then k.blink = max(blink(t - b0), r > 0.6 and blink(t - b0 - 0.26) or 0) * (k.noBlink and 0 or 1) end
	local e = t - (n * 2.7 + r * 2.2); if e > 0 and e < 0.4 then k["ear" .. (n % 2 == 0 and 1 or -1)] = 24 * sin(e / 0.4 * 3 * pi) * (1 - e / 0.4) end
	self:pose(f, k)
end
function C:destroy() self.model:Destroy() end
return C
