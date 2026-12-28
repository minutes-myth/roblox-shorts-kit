--!nocheck
-- FilmKit: the one-clock director. Everything is a pure function of story time t, so any moment can be
-- checked in Edit with stage:apply(t). Camera travels: no teleport cuts inside a place; whips between places.
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local RSI = game.ReplicatedStorage.ShortsKit
local V, rad, sin, cos, pi = Vector3.new, math.rad, math.sin, math.cos, math.pi
local K = {}

local EASE = {sine = {"Sine", "InOut"}, io = {"Cubic", "InOut"}, out = {"Quad", "Out"}, accel = {"Quad", "In"},
	snap = {"Quint", "Out"}, back = {"Back", "Out"}, lin = {"Linear", "In"}, bounce = {"Bounce", "Out"}}
local function ease(x, name)
	local e = EASE[name or "sine"]
	return TS:GetValue(math.clamp(x, 0, 1), Enum.EasingStyle[e[1]], Enum.EasingDirection[e[2]])
end
K.ease = ease

-- ===== tracks: per-channel keyframes, "starting at t, tween to value over d" =====
local Track = {}; Track.__index = Track
local function newTrack(defaults) return setmetatable({d = defaults, segs = {}}, Track) end
function Track:val(name, t)
	local s = self.segs[name]
	if s then
		for i = #s, 1, -1 do
			local k = s[i]
			if t >= k.t0 then
				local ty = typeof(k.to)
				if (ty ~= "number" and ty ~= "Vector3") or k.d <= 0 or typeof(k.from) ~= ty then return k.to end
				return k.from + (k.to - k.from) * ease((t - k.t0) / k.d, k.e)
			end
		end
	end
	return self.d[name]
end
function Track:to(t, d, values, e)
	for name, v in values do
		local s = self.segs[name]; if not s then s = {}; self.segs[name] = s end
		if #s > 0 and t < s[#s].t0 - 1e-6 then error(("keys out of order: %s at %.2f"):format(name, t)) end
		table.insert(s, {t0 = t, d = d or 0, from = self:val(name, t), to = v, e = e})
	end
end

-- ===== places =====
-- A place is a spot where scenes happen: a CFrame at floor level whose front looks AWAY from the default camera.
-- Put a Part per place in workspace.World.Places (name = place name, bottom on the floor, front = the way the camera looks), or
-- give a video its own:  K.places = function() return {yard = CFrame.lookAt(at, at + dir)} end   before K.stage().
function K.places()
	local P = {white = CFrame.lookAt(V(36100, 0, 600), V(36100, 0, 601))}
	local W = workspace:FindFirstChild("World"); local f = W and W:FindFirstChild("Places")
	for _, p in f and f:GetChildren() or {} do
		if p:IsA("BasePart") then local l = p.CFrame.LookVector; local o = p.Position - V(0, p.Size.Y / 2, 0); P[p.Name] = CFrame.lookAt(o, o + V(l.X, 0, l.Z)) end
	end
	return P
end
-- place-local (x = screen right, y = height, d = away from the default camera) -> world
function K.world(B, v) return B:PointToWorldSpace(V(v.X, v.Y, -v.Z)) end

-- ===== faces. Three kinds: FaceControls (a dynamic head), a `Faces` folder of face heads swapped in one frame, or drawn faces (FaceKit) for everybody else =====
local PAIRED = {"EyeClosed", "BrowLowerer", "InnerBrowRaiser", "OuterBrowRaiser", "LipCornerPuller", "CheekRaiser", "LipCornerDown", "EyeUpperLidRaiser"}
local SINGLE = {"JawDrop", "Pucker"}
table.insert(PAIRED, "LowerLipDepressor")
local MOOD = {"cry", "pupil", "eyeDown"}   -- cheek tears, pupil size (+ small, - big), gaze drop
K.EMO = {
	rest = {LipCornerPuller = 0.15},
	sweet = {LipCornerPuller = 0.75, CheekRaiser = 0.35, InnerBrowRaiser = 0.2},
	happy = {LipCornerPuller = 0.9, CheekRaiser = 0.7, EyeClosed = 1, InnerBrowRaiser = 0.3},
	joy = {LipCornerPuller = 1, CheekRaiser = 0.75, EyeClosed = 1, JawDrop = 0.55, InnerBrowRaiser = 0.4},
	hungry = {LipCornerPuller = 0.7, EyeClosed = 0.5, BrowLowerer = 0.35, CheekRaiser = 0.3, OuterBrowRaiser = 0.3},
	focus = {LipCornerPuller = 0.25, EyeClosed = 0.3, BrowLowerer = 0.6},
	sparkle = {LipCornerPuller = 0.65, EyeUpperLidRaiser = 0.8, InnerBrowRaiser = 0.35, CheekRaiser = 0.3},
	gasp = {JawDrop = 0.6, InnerBrowRaiser = 0.8, pupil = 0.5},
	curious = {EyeUpperLidRaiser = 0.4, OuterBrowRaiser = 0.7, LipCornerPuller = 0.1, JawDrop = 0.08},
	confident = {LipCornerPuller = 0.85, EyeClosed = 0.2, OuterBrowRaiser = 0.55, BrowLowerer = 0.15, CheekRaiser = 0.4},
	soft = {LipCornerPuller = 0.45, EyeClosed = 0.3, InnerBrowRaiser = 0.25, CheekRaiser = 0.2},
	angry = {LipCornerDown = 0.9, CheekRaiser = 1, EyeClosed = 0.12, pupil = 0.5},
	yell = {JawDrop = 0.95, LipCornerDown = 0.5, CheekRaiser = 0.7, pupil = 0.6},
	effort = {EyeClosed = 1, BrowLowerer = 0.7, LipCornerPuller = 0.35, CheekRaiser = 0.6},
	shy = {LipCornerPuller = 0.3, InnerBrowRaiser = 0.7, EyeClosed = 0.3, CheekRaiser = 0.3},
	pout = {LipCornerDown = 0.45, InnerBrowRaiser = 0.55, BrowLowerer = 0.25, Pucker = 0.35},
	teacher = {LipCornerPuller = 0.7, EyeClosed = 0.3, OuterBrowRaiser = 0.45, CheekRaiser = 0.3},
	kiss = {Pucker = 1, EyeClosed = 1, InnerBrowRaiser = 0.2},
	tease = {LipCornerPuller = 0.85, CheekRaiser = 0.4, OuterBrowRaiser = 0.6},
	-- real feelings. Tools: how far the eyes close,
	-- her own brows (InnerBrowRaiser), pupil size, gaze and mouth. No artificial eyelids or eyebrows.
	sad = {InnerBrowRaiser = 1, LipCornerDown = 0.85, EyeClosed = 0.12, pupil = -0.6, eyeDown = 0.14},
	crying = {InnerBrowRaiser = 1, LipCornerDown = 1, JawDrop = 0.4, EyeClosed = 0.12, CheekRaiser = 0.4, pupil = -0.8, cry = 1},
	sobbing = {InnerBrowRaiser = 1, LipCornerDown = 1, JawDrop = 0.85, EyeClosed = 1, cry = 1},
	teary = {InnerBrowRaiser = 1, LipCornerDown = 0.45, EyeClosed = 0.12, pupil = -1, cry = 0.4},
	scared = {InnerBrowRaiser = 1, LipCornerDown = 0.7, JawDrop = 0.3, pupil = 1},
	worried = {InnerBrowRaiser = 0.9, LipCornerDown = 0.5, pupil = 0.4},
	shocked = {InnerBrowRaiser = 1, JawDrop = 0.95, pupil = 1},
	embarrassed = {InnerBrowRaiser = 0.9, LipCornerDown = 0.35, Pucker = 0.3, EyeClosed = 0.25, CheekRaiser = 0.4, eyeDown = 0.24},
	disappointed = {LipCornerDown = 0.6, EyeClosed = 0.5, eyeDown = 0.12},
	hurt = {InnerBrowRaiser = 1, LipCornerDown = 0.7, LowerLipDepressor = 0.3, EyeClosed = 0.15, pupil = 0.3},
	jealous = {LipCornerDown = 0.5, Pucker = 0.35, EyeClosed = 0.35, CheekRaiser = 0.6, pupil = 0.25},
	annoyed = {LipCornerDown = 0.4, EyeClosed = 0.52},
	serious = {LipCornerDown = 0.12, EyeClosed = 0.15, CheekRaiser = 0.3},
	disgust = {LipCornerDown = 0.9, LowerLipDepressor = 0.6, CheekRaiser = 1, EyeClosed = 0.3},
	tired = {LipCornerDown = 0.2, EyeClosed = 0.62, InnerBrowRaiser = 0.3},
}

-- ===== actors =====
local DEF = {on = true, pl = "white", x = 0, y = 0, d = 0, yaw = 0, pitch = 0, bank = 0, lean = 0, roll = 0, twist = 0, drop = 0,
	hp = 0, hy = 0, ht = 0, rf = 0, ro = 0, rsp = 0, lf = 0, lo = 0, lsp = 0, rw = 0, lw = 0,
	rl = 0, ll = 0, rls = 0, lls = 0, rlift = 0, llift = 0, rfwd = 0, lfwd = 0, shock = 0, tint = 0, tintC = "blush",
	face = "rest", look = "ahead", drift = 1}
local Actor = {}; Actor.__index = Actor

local function newActor(model, name)
	local self = setmetatable({m = model, name = name, tr = newTrack(table.clone(DEF)), walks = {}, blinks = {}, words = {}, j = {}, seed = #name * 3.7}, Actor)
	for key, jn in {neck = "Neck", rs = "Right Shoulder", ls = "Left Shoulder", rh = "Right Hip", lh = "Left Hip", root = "RootJoint"} do
		local j   -- the Motor6D of that name (a dynamic head can carry an AnimationConstraint with the same name, seen after a restart)
		for _, d in model:GetDescendants() do if d:IsA("Motor6D") and d.Name == jn then j = d; break end end
		if not j:GetAttribute("Rest") then j:SetAttribute("Rest", j.C0) end
		j.Transform = CFrame.new()
		self.j[key] = j
	end
	for _, p in model:GetDescendants() do if p:IsA("BasePart") and p.Name == "HumanoidRootPart" then p.Anchored = true end end
	model.PrimaryPart = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart   -- the pose is set at the root (a model fresh from the catalog has the head as its pivot)
	self.fc = model:FindFirstChildWhichIsA("FaceControls", true)
	self.faces = model:FindFirstChild("Faces")
	self.dyn = model:FindFirstChild("DynHead")
	self.drawn = not self.fc and not self.faces   -- drawn faces
	return self
end
function Actor:to(t, d, v, e) self.tr:to(t, d, v, e) end
function Actor:v(name, t) return self.tr:val(name, t) end
function Actor:emo(t, name, d)
	if not self.fc then self.tr:to(t, 0, {face = name}); return end
	local E = assert(K.EMO[name], "no emotion " .. name)
	local v = {}
	for _, p in PAIRED do v["Left" .. p] = E[p] or 0; v["Right" .. p] = E[p] or 0 end
	for _, p in SINGLE do v[p] = E[p] or 0 end
	for _, p in MOOD do v[p] = E[p] or 0 end
	for k in v do if self.tr.d[k] == nil then self.tr.d[k] = 0 end end
	self.tr:to(t, d or 0.18, v)
end
function Actor:fcs(t, d, v) for k in v do if self.tr.d[k] == nil then self.tr.d[k] = 0 end end; self.tr:to(t, d, v) end
function Actor:blink(...) for _, t in {...} do table.insert(self.blinks, t) end end
-- mouth moves only on her own quoted words: list of {start, end}
function Actor:talk(list) for _, w in list do table.insert(self.words, w) end end
local VOWEL = {a = 0.5, o = 0.42, u = 0.3, e = 0.26, i = 0.22, y = 0.24}
local function mouthShape(w)
	local best = 0
	for c in w:gmatch("[aeiouy]") do best = math.max(best, VOWEL[c]) end
	local puck = 0
	if w:find("[ou]") and not w:find("ea") then puck = 0.3 end
	if w:find("^w") then puck = math.max(puck, 0.3) end
	local wide = (w:find("ee") or w:find("^be$") or w:find("ay$") or w == "i" or w:find("ea")) and 0.3 or 0
	return math.min(0.92, (0.12 + best * 0.62) * 1.9), puck, wide, w:find("^[bmp]") ~= nil
end
function Actor:speak(list)
	self.words, self.speech = {}, {}
	for _, w in list do
		local jaw, puck, wide, shut = mouthShape(w[1])
		table.insert(self.speech, {s = w[2], e = w[3], jaw = jaw, puck = puck, wide = wide, shut = shut})
	end
end
function Actor:autoBlink(t0, t1)
	local rng = Random.new(math.floor(self.seed * 100))
	local t = t0 + 0.8 + rng:NextNumber() * 1.2
	while t < t1 do
		local near = false
		for _, b in self.blinks do if math.abs(b - t) < 0.8 then near = true; break end end
		if not near then
			table.insert(self.blinks, t)
			if rng:NextNumber() < 0.22 then table.insert(self.blinks, t + 0.3) end
		end
		t += 2.4 + rng:NextNumber() * 2.0
	end
end
-- walk legs/arms from the distance actually travelled between t0 and t1 (feet do not slide)
function Actor:walk(t0, t1, o) table.insert(self.walks, {t0 = t0, t1 = t1, o = o or {}}) end

local function walkPose(phase, o)
	local girl = o.girl
	local sw = o.swing or (girl and 20 or 28)
	local lift = o.lift or (girl and 0.28 or 0.36)
	local armA = o.arms or (girl and 12 or 30)
	local u = phase % 1
	local out = {}
	local stPh = (u < 0.5) and u or (u - 0.5)
	local stA = sw - 2 * sw * (stPh / 0.5)
	out.bob = -2 + 2 * cos(rad(stA)) + 0.5 * sin(rad(math.abs(stA)))
	for _, leg in {{"r", 0}, {"l", 0.5}} do
		local ph = (u + leg[2]) % 1
		if ph < 0.5 then
			out[leg[1] .. "l"] = sw - 2 * sw * (ph / 0.5); out[leg[1] .. "lift"] = 0; out[leg[1] .. "fwd"] = 0
		else
			local q = (ph - 0.5) / 0.5
			local up = sin(pi * q)
			out[leg[1] .. "l"] = -sw + 2 * sw * q - (girl and 28 or 35) * up
			out[leg[1] .. "lift"] = lift * up; out[leg[1] .. "fwd"] = (girl and 0.35 or 0.45) * up
		end
	end
	out.rf = -armA * sin(2 * pi * u - 0.5)
	out.lf = armA * sin(2 * pi * u - 0.5)
	out.twist = (o.twist or (girl and 6 or 9)) * sin(2 * pi * u)
	return out
end

-- ===== LIFE LAYER. Opt-in: set K.LIFE = true before building a film. =====
-- Pure functions of story time, so any instant still checks in Edit. Never moves a foot or a contact point: only torso lean/roll,
-- head, free arms and hair. Events, not loops: leans come from real speed changes, weight shifts are random slow drifts.
K.LIFE = false
local function kernel(f, zeta, step, n)
	local wn = 2 * pi * f
	local wd = wn * math.sqrt(1 - zeta * zeta)
	local w, sum = {}, 0
	for i = 0, n - 1 do local s = i * step; local h = math.exp(-zeta * wn * s) * sin(wd * s); w[i] = h; sum += h end
	local delay = 0
	for i = 0, n - 1 do w[i] /= sum; delay += w[i] * i * step end
	return {w = w, step = step, n = n, delay = delay}   -- delay: mean lag, given back so the keyed moment (a slam, a touch) still lands on its time
end
local KARM = kernel(4.5, 0.45, 0.025, 12)   -- free arms trail the body, overshoot a little, settle
local KACC = kernel(2.6, 0.35, 0.035, 20)   -- body lean rings out after a start or a stop
-- start and end of the shot the actor is in: filters never read across a cut (that made heads twitch for 0.3 s after every cut)
local function shotSpan(self, t)
	local c0, c1 = 0, math.huge
	if self.baked then
		for _, c in self.baked.cuts do if c <= t + 1e-6 then c0 = c else c1 = c; break end end
	else
		for _, k in self.tr.segs.pl or {} do if k.t0 <= t + 1e-6 then c0 = k.t0 else c1 = k.t0; break end end
	end
	return c0, c1 - 1e-3
end
local function filt(self, name, t, KR)
	local s = 0
	local c0, c1 = shotSpan(self, t)
	for i = 0, KR.n - 1 do s += KR.w[i] * self:v(name, math.clamp(t + KR.delay - i * KR.step, c0, math.max(c0, c1))) end
	return s
end
local function hash1(n, seed) return (sin(n * 12.9898 + seed * 78.233) * 43758.5453) % 1 end
local function wander(t, seed, B, trn)   -- slow random drift in -1..1: a new target every B s, eased over trn s
	local k = math.floor(t / B)
	local off = hash1(k, seed) * (B - trn)
	local u = math.clamp((t - k * B - off) / trn, 0, 1); u = u * u * (3 - 2 * u)
	local a = (hash1(k - 1, seed + 1.7) - 0.5) * 2
	local b = (hash1(k, seed + 1.7) - 0.5) * 2
	return a + (b - a) * u
end
local function speedAt(self, t)   -- studs/s over the last 0.1 s, nil across a cut or a teleport
	if t - 0.1 < shotSpan(self, t) then return nil end
	local x1, d1, p1 = self:v("x", t), self:v("d", t), self:v("pl", t)
	local x0, d0, p0 = self:v("x", t - 0.1), self:v("d", t - 0.1), self:v("pl", t - 0.1)
	if p1 ~= p0 then return nil end
	local v = math.sqrt((x1 - x0) ^ 2 + (d1 - d0) ^ 2) / 0.1
	if v > 20 then return nil end
	return v
end
local function keyAge(self, t)   -- seconds since the actor was last (re)placed: shot starts ease the life layer in
	local age = 9
	for _, k in self.tr.segs.pl or {} do if k.t0 <= t then age = t - k.t0 else break end end
	return age
end
-- body: returns lean add (deg), roll add, twist add, and the shift roll/twist (so the head can stay level)
local function lifeBody(self, t)
	local amp = (self.fc and 0.7 or 1) * (K.LIFEAMP or 1)
	local v = speedAt(self, t)
	local still = v and math.clamp(1 - v / 0.6, 0, 1) or 0
	for _, w in self.walks do if t > w.t0 - 0.2 and t < w.t1 + 0.1 then still = 0 end end
	local ramp = math.clamp(keyAge(self, t) / 0.7, 0, 1); ramp = ramp * ramp * (3 - 2 * ramp)
	local acc = 0
	local c0 = shotSpan(self, t)
	for i = 0, KACC.n - 1 do
		local tt = t - i * KACC.step
		local fade = math.clamp((tt - c0 - 0.2) / 0.2, 0, 1); fade = fade * fade * (3 - 2 * fade)   -- comes in softly after a cut (switching on tap by tap buzzed the head)
		local v1, v0 = speedAt(self, tt), speedAt(self, tt - 0.1)
		if v1 and v0 then local q = (v1 - v0) / 0.1; acc += fade * KACC.w[i] * q / (1 + math.abs(q) / 14) end
	end
	acc *= math.clamp(1 - (math.abs(self:v("pitch", t)) - 10) / 30, 0, 1)   -- a lying or crawling body has no lean to ring
	local lean = math.clamp(acc * 0.45, -3.5, 3.5) * amp
	if K.MICRO then lean += 0.55 * sin(t * 2.3 + self.seed) * math.max(still, 0.35) end   -- breathing
	local sr = wander(t, self.seed, 3.3, 0.9) * still * ramp * amp * 0.9
	local st = wander(t, self.seed + 9, 4.1, 1.1) * still * ramp * amp * 1.1
	return lean, sr, st
end
-- limits with a round corner: a hard clamp stops a moving head dead
local function soft(x, L) return x / (1 + (math.abs(x) / L) ^ 3) ^ (1 / 3) end
local function softLimit(x, lim, knee)   -- free up to lim - knee, then bends to rest at lim
	local a = math.abs(x)
	if a <= lim - knee then return x end
	return math.sign(x) * (lim - knee + knee * (1 - math.exp(-(a - lim + knee) / knee)))
end
local function lifeHead(self, t, ch, sr, st)   -- returns pitch, tilt, yaw adds (deg)
	local tb = math.max(t - 0.1, (shotSpan(self, t)))
	local dp = -0.5 * soft(ch.lean - self:v("lean", tb), 12)    -- the head trails a fast torso lean
	local dtl = -0.5 * soft(ch.roll - self:v("roll", tb), 8) - 0.6 * sr   -- and stays level over a weight shift
	local dy = -0.4 * st
	if self._wk then dp += 1.0 * self._wk.k * sin(2 * pi * 2 * self._wk.ph) end       -- footfall nod
	for i, w in self.speech or {} do   -- a small nod and tilt on every spoken word
		local u = (t - w.s) / math.max(w.e - w.s, 0.05)
		if u > 0 and u < 1 then
			local e = sin(pi * u) ^ 2   -- starts and ends at rest: no tick between words
			local nk = K.MICRO and 2.2 or 1
			dp += 1.3 * e * nk; dtl += ((i % 2 == 0) and 0.7 or -0.7) * e * nk
		end
	end
	return dp, dtl, dy
end

function Actor:pose(t, P)
	local c = function(n) return self.tr:val(n, t) end
	local B = P[c("pl")]
	local m = self.m
	if not c("on") then
		m:PivotTo(CFrame.new(36200 + self.seed * 6, -40, 640))
		return
	end
	local ch = {}
	for _, n in {"x", "y", "d", "yaw", "pitch", "bank", "lean", "roll", "twist", "drop", "hp", "hy", "ht", "rf", "ro", "rsp", "lf", "lo", "lsp",
		"rl", "ll", "rls", "lls", "rlift", "llift", "rfwd", "lfwd", "rw", "lw"} do ch[n] = c(n) end
	local life = K.LIFE and not self.nolife
	self._wk = nil
	if life then   -- free arms trail the body (an arm that follows a target is solved from the world instead)
		if ch.rw < 0.001 then ch.rf, ch.ro = filt(self, "rf", t, KARM), filt(self, "ro", t, KARM) end
		if ch.lw < 0.001 then ch.lf, ch.lo = filt(self, "lf", t, KARM), filt(self, "lo", t, KARM) end
	end
	-- walking overlay
	for _, w in self.walks do
		if t > w.t0 and t < w.t1 then
			local x0, d0 = self:v("x", w.t0), self:v("d", w.t0)
			local dist = math.sqrt((ch.x - x0) ^ 2 + (ch.d - d0) ^ 2)
			local sw = w.o.swing or (w.o.girl and 20 or 28)
			local cycle = w.o.cycle or (8 * sin(rad(sw)))
			local wp = walkPose(dist / cycle + (w.o.phase or 0), w.o)
			local k = math.clamp(math.min((t - w.t0) / (w.o.fin or 0.14), (w.t1 - t) / (w.o.fout or 0.16)), 0, 1)
			k = k * k * (3 - 2 * k)
			self._wk = {k = k, ph = dist / cycle + (w.o.phase or 0)}
			ch.y += wp.bob * k
			for _, n in {"rl", "ll", "rlift", "llift", "rfwd", "lfwd"} do ch[n] = ch[n] * (1 - k) + wp[n] * k end
			if not w.o.keepR then ch.rf += wp.rf * k end
			if not w.o.keepL then ch.lf += wp.lf * k end
			ch.twist += wp.twist * k
		end
	end
	local j = self.j
	local drift = c("drift")
	local dp, dtl, dy = 0, 0, 0
	if life then
		local lean, sr, st = lifeBody(self, t)
		ch.lean += lean; ch.roll += sr; ch.twist += st
		dp, dtl, dy = lifeHead(self, t, ch, sr, st)
		self._life = {dp, dtl, dy}
		ch.hp, ch.ht, ch.hy = filt(self, "hp", t, KARM), filt(self, "ht", t, KARM), filt(self, "hy", t, KARM)
	else self._life = nil end
	local rootCF = B * CFrame.new(ch.x, 3 + ch.y - ch.drop, -ch.d) * CFrame.Angles(0, pi + rad(ch.yaw), 0)
		* CFrame.Angles(rad(ch.pitch), 0, rad(ch.bank))
	local torsoT = CFrame.new(0, -1, 0) * CFrame.Angles(-rad(ch.lean), rad(ch.twist), rad(ch.roll)) * CFrame.new(0, 1, 0)
	local rj = j.root
	rj.C0 = torsoT * rj.C1
	local torsoCF = rootCF * torsoT
	self._neck = {ch.hp, ch.ht + dtl, ch.hy, dp, dy}   -- aimHead blends from this pose
	j.neck.C0 = j.neck:GetAttribute("Rest") * CFrame.Angles(rad(ch.hp + dp + 0.6 * drift * sin(t * 1.9 + self.seed)),
		rad(ch.ht + dtl), rad(ch.hy + dy + 0.8 * drift * sin(t * 1.3 + self.seed * 2)))
	for _, a in {{"rs", "r", 1, ch.rf, ch.ro, ch.rsp, ch.rw}, {"ls", "l", -1, ch.lf, ch.lo, ch.lsp, ch.lw}} do
		local joint, side = j[a[1]], a[3]
		local rest = joint:GetAttribute("Rest")
		local cf = rest * CFrame.Angles(0, -side * rad(a[6]), 0) * CFrame.Angles(rad(-a[5]), 0, side * rad(a[4]))
		local target = self.tr:val(a[2], t)
		if a[7] > 0.001 and target then
			local world = type(target) == "function" and target() or K.world(B, target)
			local pivot = (torsoCF * rest).Position
			local from = V(0.5 * side, -1.5, 0).Unit
			local to = torsoCF:VectorToObjectSpace((world - pivot).Unit)
			local axis = from:Cross(to)
			local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1))) or CFrame.new()
			-- an arm pointing up has no natural roll: the shortest turn spins it round its own length with every small step (seen
			-- when two people carried something overhead). Above the shoulder its side keeps pointing along the shoulders.
			local up = math.clamp(to.Y / 0.5, 0, 1) * math.clamp((0.97 - math.abs(to.X)) / 0.15, 0, 1)
			for _, w in self.freeRoll or {} do if t >= w[1] and t < w[2] then up = 0 end end   -- a posed hug keeps the shortest turn: actor.freeRoll = {{t0, t1}}
			if up > 0 then
				local have = turn.RightVector; have = have - to * have:Dot(to)
				local want = V(1, 0, 0) - to * to.X
				if have.Magnitude > 1e-3 and want.Magnitude > 1e-3 then
					have, want = have.Unit, want.Unit
					turn = CFrame.fromAxisAngle(to, math.atan2(to:Dot(have:Cross(want)), have:Dot(want)) * up * up * (3 - 2 * up)) * turn
				end
			end
			cf = cf:Lerp(CFrame.new(rest.Position) * turn * rest.Rotation, a[7])
			self.gap = self.gap or {}; self.gap[a[2]] = (world - pivot).Magnitude - V(0.5, -1.5, 0).Magnitude
		end
		joint.C0 = cf
	end
	for _, l in {{"rh", 1, ch.rl, ch.rls, ch.rlift, ch.rfwd}, {"lh", -1, ch.ll, ch.lls, ch.llift, ch.lfwd}} do
		local joint, side = j[l[1]], l[2]
		local c0 = CFrame.new(0, l[5], -l[6]) * joint:GetAttribute("Rest") * CFrame.Angles(rad(-l[4]), 0, side * rad(l[3]))
		if life and l[3] > 30 then   -- seated: the torso hinges at the hips, the thighs stay level on the seat (no knees diving into the chair)
			local k = math.clamp((l[3] - 30) / 40, 0, 1)
			local Rt = CFrame.Angles(-rad(ch.lean), rad(ch.twist), rad(ch.roll))
			c0 = CFrame.new(c0.Position) * Rt:Inverse():Lerp(CFrame.new(), 1 - k) * c0.Rotation
		end
		joint.C0 = c0
	end
	m:PivotTo(rootCF)
end

local function setMeme(self, face)
	local found = self.faces:FindFirstChild(face) ~= nil
	-- a face this actor does not have must never leave him without a head: keep the last one and say so
	if not found and not self.m.Head:FindFirstChild("FaceHead") then self.noFace = self.noFace or {}; if not self.noFace[face] then self.noFace[face] = true; warn(self.m.Name .. " has no face " .. tostring(face)) end; return end
	for _, f in self.faces:GetChildren() do f.Transparency = (found and f.Name == face) and 0 or 1 end
	local base = self.m.Head:FindFirstChild("FaceHead")
	if base then base.Transparency = found and 1 or 0 end
end

function Actor:aimHead(t, stage)
	if not self.tr:val("on", t) then return end
	-- how much of each look target is in the pose now: every change of target eases over AIM seconds (one smooth curve, no steps)
	-- and starts fresh at a cut, so a shot never opens with a head still turning from the shot before
	local AIM = 0.36
	local cut = t - keyAge(self, t)
	if self.baked then for _, c in self.baked.cuts do if c <= t + 1e-4 then cut = c else break end end end
	local segs, W, total, later = self.tr.segs.look or {}, {}, 0, 0
	for i = #segs, 0, -1 do
		local k = segs[i]
		if i == 0 or k.t0 <= t + 1e-6 then
			local u = (i == 0 or k.t0 <= cut + 1e-4) and 1 or math.clamp((t - k.t0) / AIM, 0, 1)
			local c = u - sin(2 * pi * u) / (2 * pi)
			local l; if i == 0 then l = self.tr.d.look else l = k.to end
			local a = typeof(l) == "string" and stage.actors[l] or nil
			if c > later and a and a ~= self and a.tr:val("on", t) then W[a] = (W[a] or 0) + c - later; total += c - later end
			later = math.max(later, c)
			if c >= 1 then break end
		end
	end
	-- a fast spin carries the head along (its own keyed yaw leads the turn); the aim comes back as the body slows down
	local s0, s1 = shotSpan(self, t)
	local ta, tb = math.max(t - 0.12, s0), math.min(t + 0.12, math.max(s1, t))
	local spin = tb - ta > 0.02 and math.abs(self.tr:val("yaw", tb) - self.tr:val("yaw", ta)) / (tb - ta) or 0
	local free = math.clamp((spin - 60) / 300, 0, 1); free = 1 - free * free * (3 - 2 * free)
	if self.baked and self.baked.aim then free = self.baked.aim(t) end
	total *= free
	for a, w in W do W[a] = w * free end
	if total <= 1e-5 then return end
	local torso = self.m.Torso
	local hpos = torso.CFrame * V(0, 1.5, 0)
	local function aimYaw(dl)   -- someone behind: the head eases back to the front, it never flips from one shoulder to the other
		local ang = math.deg(math.atan2(dl.X, -dl.Z))
		local b = math.clamp((math.abs(ang) - 110) / 60, 0, 1)
		return -softLimit(ang, 72, 20) * (1 - b * b * (3 - 2 * b)), math.abs(ang)
	end
	local ys, ps = 0, 0
	for a, w in W do
		local dir = a.m.Head.Position - hpos
		if dir.Magnitude > 0.1 then
			local dl = torso.CFrame:VectorToObjectSpace(dir.Unit)
			ys += w * aimYaw(dl)
			ps += w * -math.clamp(math.deg(math.asin(math.clamp(dl.Y, -1, 1))), -25, 30)
		end
	end
	local drift = self.tr:val("drift", t)
	local lf = self._life or {0, 0, 0}
	local nk = self._neck
	local yAim = ys / total
	if K.LIFE then   -- faces must read (house style: "turn both heads a little to the lens"): the aimed head never turns its face further than `lim` from the camera
		local cdir = torso.CFrame:VectorToObjectSpace((stage:lens(t) - hpos).Unit)
		local yc, off = aimYaw(cdir)
		local lim = self.faces and 36 or 52
		local hold = math.clamp((off - 70) / 70, 0, 1); hold = 1 - hold * hold * (3 - 2 * hold)   -- a lens behind the actor does not pull the head round
		yAim += (yc + softLimit(yAim - yc, lim, 18) - yAim) * hold
	end
	local hy = nk[3] * (1 - 0.7 * total) + yAim * total + lf[3]
	local hp = nk[1] * (1 - 0.7 * total) + ps + lf[1]
	self.j.neck.C0 = self.j.neck:GetAttribute("Rest") * CFrame.Angles(rad(hp + 0.6 * drift * sin(t * 1.9 + self.seed)),
		rad(nk[2]), rad(hy + 0.8 * drift * sin(t * 1.3 + self.seed * 2)))
end

function Actor:face(t, P, stage)
	if not self.tr:val("on", t) then return end
	local TINT = require(RSI.EmotionFX).TINT
	local amt, tc = self.tr:val("tint", t), TINT[self.tr:val("tintC", t)]
	local parts = self.skin
	if not parts then
		parts = {}
		if self.dyn then table.insert(parts, self.dyn) end
		if self.drawn and self.m:FindFirstChild("FaceHead") then table.insert(parts, self.m.FaceHead) end
		local f = self.m.Head:FindFirstChild("FaceHead"); if f then table.insert(parts, f) end
		if self.faces then for _, p in self.faces:GetChildren() do if p:IsA("BasePart") then table.insert(parts, p) end end end
		for _, p in parts do if not p:GetAttribute("Skin") then p:SetAttribute("Skin", p.Color) end end
		self.skin = parts
	end
	for _, p in parts do local skin = p:GetAttribute("Skin"); p.Color = skin:Lerp(tc, 0.65 * amt) end
	if self.faces then setMeme(self, self.tr:val("face", t)) end
	if self.drawn then
		local FK, name = require(RSI.FaceKit), self.tr:val("face", t)
		if name ~= self.shown then self.shown = name; if not FK.has(name) and name ~= "rest" then warn(self.m.Name .. ": FaceKit has no face " .. tostring(name)) end; FK.apply(self.m, name == "rest" and "smile" or name, FK.opts(self.m)); self.skin = nil end
	end
	if not self.fc then return end
	local blink = 0
	for _, b in self.blinks do
		local x = (t - b) / 0.2
		if x > 0 and x < 1 then blink = math.max(blink, sin(pi * x) ^ 2) end   -- lids start and land softly
	end
	-- every face control is the average of the keyed film over 0.12 s inside this shot: no change starts or stops at full speed,
	-- and a face keyed at a cut is already there on the first frame
	local f0, f1 = shotSpan(self, t)
	local function fval(p)
		local s = 0
		for k = -3, 3 do s += (4 - math.abs(k)) / 16 * (self.tr:val(p, math.clamp(t + 0.02 * k, f0 + 0.07, math.max(f0 + 0.07, f1))) or 0) end
		return s
	end
	local flap, puckS, wideS = 0, 0, 0
	for _, w in self.words do
		if t >= w[1] and t <= w[2] then flap = 0.34 * sin(pi * (t - w[1]) / math.max(w[2] - w[1], 0.05)) end
	end
	for _, w in self.speech or {} do
		local u = (t - (w.s - 0.04)) / (w.e - w.s + 0.07)
		if u > 0 and u < 1 then
			local env = math.clamp(math.min(u, 1 - u) / 0.4, 0, 1); env = env * env * (3 - 2 * env)
			if w.shut and u < 0.22 then env *= u / 0.22 end
			flap = math.max(flap, w.jaw * env); puckS = math.max(puckS, w.puck * env); wideS = math.max(wideS, w.wide * env)
		end
	end
	local frown = math.clamp(math.max(fval("LeftLipCornerDown"), fval("RightLipCornerDown")), 0, 1)
	for _, p in PAIRED do
		for _, s in {"Left", "Right"} do
			local v = fval(s .. p)
			if p == "EyeClosed" then v += (1 - math.clamp(v, 0, 1)) * blink end
			if p == "LipCornerPuller" then v = math.min(1, v + wideS * (1 - frown)) end   -- a sad or angry mouth never smiles while it talks
			self.fc[s .. p] = math.clamp(v, 0, 1)
		end
	end
	for _, p in SINGLE do
		local v = fval(p)
		if p == "JawDrop" then v = math.max(v, flap) end
		if p == "Pucker" then v = math.max(v, puckS) end
		self.fc[p] = math.clamp(v, 0, 1)
	end
	if K.MICRO then   -- brows, lids and lip corners never freeze; brows lift on stressed words (talking heads need more than a flapping jaw)
		local sd = self.seed
		local function nz(f, ph) return 0.5 + 0.5 * sin(t * f + sd * ph) * sin(t * f * 0.37 + sd * (ph + 1.3)) end
		local emp = 0
		for i, w in self.speech or {} do
			local u = (t - w.s) / math.max(w.e - w.s, 0.05)
			if u > -0.15 and u < 1.1 then emp = math.max(emp, sin(pi * math.clamp((u + 0.15) / 1.25, 0, 1)) * ((i % 2 == 0) and 1 or 0.55)) end
		end
		for si, s in {"Left", "Right"} do
			local k = (si == 1) and 1 or 1.15
			if frown > 0.3 and fval(s .. "InnerBrowRaiser") < 0.1 then k, emp = 0, 0 end   -- angry brows stay down
			self.fc[s .. "InnerBrowRaiser"] = math.clamp(self.fc[s .. "InnerBrowRaiser"] + 0.10 * nz(0.9, 3) * k + 0.22 * emp, 0, 1)
			self.fc[s .. "OuterBrowRaiser"] = math.clamp(self.fc[s .. "OuterBrowRaiser"] + 0.08 * nz(0.7, 5) + 0.18 * emp, 0, 1)
			self.fc[s .. "LipCornerPuller"] = math.clamp(self.fc[s .. "LipCornerPuller"] + 0.14 * (nz(0.5, 7) - 0.5) * (1 - frown), 0, 1)
			self.fc[s .. "LipCornerDown"] = math.clamp(self.fc[s .. "LipCornerDown"] - 0.22 * fval("cry") * (0.5 + 0.5 * sin(t * 19 + si)), 0, 1)   -- trembling lip
			self.fc[s .. "EyeUpperLidRaiser"] = math.clamp(self.fc[s .. "EyeUpperLidRaiser"] + 0.08 * nz(0.4, 9), 0, 1)
		end
	end
	-- mouth and eye actions on the word: a.beats = {{t0, t1, {JawDrop = 0.6, ...}}, ...}, eased over the emotion
	for _, b in self.beats or {} do
		if t > b[1] and t < b[2] then
			local r = math.min(0.14, (b[2] - b[1]) / 2)
			local e = math.clamp(math.min(t - b[1], b[2] - t) / r, 0, 1); e = e * e * (3 - 2 * e)
			for prop, v in b[3] do self.fc[prop] = self.fc[prop] + (v - self.fc[prop]) * e end
		end
	end
	if self.dyn and stage.eyes ~= false then
		require(RSI.FaceTears).get(self.m):set(fval("cry"), t)
		local shock, pupil, down = self.tr:val("shock", t), fval("pupil"), fval("eyeDown")
		if shock > 0 then pupil = math.max(shock, pupil) end   -- a scene's own shock wins
		local look = self.tr:val("look", t)
		local target
		if look == "cam" then target = workspace.CurrentCamera.CFrame.Position
		elseif look == "ahead" then target = self.m.Head.CFrame * V(0, 0, -10)
		elseif typeof(look) == "Vector3" then target = K.world(P[self.tr:val("pl", t)], look)
		elseif stage.actors[look] then target = stage.actors[look].m.Head.Position end
		if target then
			local function hash(n) return (sin(n * 12.9898 + self.seed * 7.31) * 43758.5453) % 1 end
			local w = t / 0.62 + self.seed
			local k = math.floor(w)
			local e = math.clamp((w - k) / 0.13, 0, 1); e = e * e * (3 - 2 * e)
			local jx = (hash(k - 1) + (hash(k) - hash(k - 1)) * e - 0.5) * 2
			local jy = (hash(k + 50) + (hash(k + 51) - hash(k + 50)) * e - 0.5) * 2
			local hd = self.m.Head.CFrame
			local dist = (target - hd.Position).Magnitude
			local calm = 1 - math.clamp(self.tr:val("shock", t) * 2, 0, 1)
			local sk = K.MICRO and 1.7 or 1
			target = target + (hd.RightVector * jx * 0.03 + hd.UpVector * jy * 0.015) * dist * calm * sk
			target -= hd.UpVector * down * dist
			local l = hd:PointToObjectSpace(target); local yaw, up = math.atan2(l.X, -l.Z) / 0.6, math.atan2(l.Y, math.sqrt(l.X ^ 2 + l.Z ^ 2)) / 0.45
			self.fc.EyesLookRight, self.fc.EyesLookLeft = math.clamp(yaw, 0, 1), math.clamp(-yaw, 0, 1)
			self.fc.EyesLookUp, self.fc.EyesLookDown = math.clamp(up, 0, 1), math.clamp(-up, 0, 1)
			for _, s in {"Left", "Right"} do self.fc[s .. "EyeUpperLidRaiser"] = math.max(self.fc[s .. "EyeUpperLidRaiser"], math.clamp(pupil, 0, 1)) end   -- shock = wide eyes
		end
	end
end

-- Hair follow-through (life layer): a damped spring chases the head's world rotation, so hair lags a turn, overshoots and
-- settles, trails the walk and bounces on the steps. It is a small state machine: a jump in time (scrubbing) resets it to rest.
function Actor:hair(t)
	local head = self.m.Head
	if not self.hs then
		local parts = {}
		for _, acc in self.m:GetChildren() do
			local h = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
			local w = h and (h:FindFirstChild("AccessoryWeld") or h:FindFirstChildWhichIsA("Weld"))
			if w and w.Part1 == head and h.Size.Y > 1.3 and not acc.Name:lower():find("glasses") then
				if not w:GetAttribute("HairRest") then w:SetAttribute("HairRest", w.C1) end
				table.insert(parts, {w = w, amp = self.fc and 1 or 0.45})
			end
		end
		self.hs = {parts = parts}
	end
	local hs = self.hs
	if #hs.parts == 0 then return end
	local ax, ay, az = head.CFrame:ToEulerAnglesYXZ()
	local ang, pos = {ax, ay, az}, head.Position
	local dt = hs.t and (t - hs.t) or 0
	if not hs.t or dt <= 0 or dt > 0.2 then
		hs.H, hs.h, hs.v, hs.vel = {ax, ay, az}, {ax, ay, az}, {0, 0, 0}, V()
	else
		for i = 1, 3 do local d = ang[i] - hs.pr[i]; hs.H[i] += (d + pi) % (2 * pi) - pi end
		local n = math.max(1, math.ceil(dt / 0.0167)); local step = dt / n
		local w, z = 2 * pi * 2.3, 0.3
		for _ = 1, n do for i = 1, 3 do
			local a = w * w * (hs.H[i] - hs.h[i]) - 2 * z * w * hs.v[i]
			hs.v[i] += a * step; hs.h[i] += hs.v[i] * step
		end end
		hs.vel = hs.vel:Lerp((pos - hs.pos) / dt, 0.3)
	end
	hs.pr, hs.pos, hs.t = ang, pos, t
	local lim = rad(7)
	local rel = CFrame.Angles(math.clamp(hs.h[1] - hs.H[1], -lim, lim), math.clamp(hs.h[2] - hs.H[2], -lim, lim), math.clamp(hs.h[3] - hs.H[3], -lim, lim))
	local hr = head.CFrame.Rotation
	local loc = hr:Inverse() * rel * hr
	local vl = hr:VectorToObjectSpace(hs.vel)
	local px = math.clamp(vl.Z * 0.012, -0.09, 0.09) + (self._wk and 0.025 * self._wk.k * sin(2 * pi * 2 * self._wk.ph) or 0)
	local pz = math.clamp(-vl.X * 0.012, -0.09, 0.09)
	local tot = loc * CFrame.Angles(px, 0, pz)
	local P = CFrame.new(0, 0.55, 0)
	for _, p in hs.parts do
		p.w.C1 = P * CFrame.identity:Lerp(tot, p.amp) * P:Inverse() * p.w:GetAttribute("HairRest")
	end
end
function Actor:hairRest()
	for _, p in (self.hs and self.hs.parts or {}) do p.w.C1 = p.w:GetAttribute("HairRest") end
	self.hs = nil
end

-- ===== stage =====
local Stage = {}; Stage.__index = Stage
function K.stage()
	local S = setmetatable({actors = {}, order = {}, props = {}, events = {}, whips = {}, shakes = {}, hooks = {}, P = K.places()}, Stage)
	S.cam = newTrack({pl = "white", eye = V(0, 4.3, -10), at = V(0, 3.6, 0), fov = 40, roll = 0, orbit = 0, tone = 0, blur = 0})
	return S
end
function Stage:actor(name)
	local a = self.actors[name]
	if not a then
		a = newActor(assert(workspace.Cast:FindFirstChild(name), "no actor " .. name), name)
		a.tr.d.on = false
		self.actors[name] = a; table.insert(self.order, name)
	end
	return a
end
-- camera: tween the listed values starting at t over d
function Stage:c(t, d, v, e) self.cam:to(t, d, v, e) end
-- whip between places at time t: swing out, cut inside the blur, settle in (dir = 1 pans right)
function Stage:whip(t, dir) table.insert(self.whips, {t = t, dir = dir or 1}) end
function Stage:shake(t, d, amp) table.insert(self.shakes, {t = t, d = d, amp = amp}) end
function Stage:prop(name, t0, t1, fn, sfn) table.insert(self.props, {name = name, t0 = t0, t1 = t1, fn = fn, sfn = sfn}) end
function Stage:hook(fn) table.insert(self.hooks, fn) end
function Stage:ev(t, fn) table.insert(self.events, {t, fn}) end

-- where the lens is for the actors: no shake, no whip, and averaged over 0.5 s of this camera shot, so a pan never shoves a head
function Stage:lens(t)
	local c0, c1 = 0, math.huge
	for _, n in {"eye", "pl"} do   -- a camera cut = an eye key without a tween, or a new place
		for _, k in self.cam.segs[n] or {} do if n == "pl" or k.d <= 0 then if k.t0 <= t + 1e-6 then c0 = math.max(c0, k.t0) else c1 = math.min(c1, k.t0 - 1e-3); break end end end
	end
	local sum, n = V(), 0
	for i = -5, 5 do
		local tt = math.clamp(t + 0.05 * i, c0, math.max(c0, c1))
		local B, w = self.P[self.cam:val("pl", tt)], 6 - math.abs(i)
		local eye, orbit = K.world(B, self.cam:val("eye", tt)), self.cam:val("orbit", tt)
		if orbit ~= 0 then local at = K.world(B, self.cam:val("at", tt)); eye = at + CFrame.Angles(0, rad(orbit), 0) * (eye - at) end
		sum += eye * w; n += w
	end
	return sum / n
end

function Stage:camera(t)
	local c = function(n) return self.cam:val(n, t) end
	local B = self.P[c("pl")]
	local at = K.world(B, c("at"))
	local eye = K.world(B, c("eye"))
	local orbit = c("orbit")
	if orbit ~= 0 then eye = at + CFrame.Angles(0, rad(orbit), 0) * (eye - at) end
	local cf = CFrame.lookAt(eye, at)
	local fov, blur = c("fov"), c("blur")
	for _, f in self.fovFit or {} do   -- LensFit: one fixed lens widening per shot so nobody is cut by the 3:4 frame
		if t >= f[1] and t < f[2] then fov = math.min(fov * f[3], 72) end
	end
	for _, w in self.whips do
		if t > w.t - 0.14 and t < w.t then
			local a = ease((t - (w.t - 0.14)) / 0.14, "accel")
			cf = CFrame.new(cf.Position) * CFrame.Angles(0, -w.dir * rad(62) * a, 0) * cf.Rotation; blur = math.max(blur, 26 * a)
		elseif t >= w.t and t < w.t + 0.2 then
			local a = 1 - ease((t - w.t) / 0.2, "snap")
			cf = CFrame.new(cf.Position) * CFrame.Angles(0, w.dir * rad(48) * a, 0) * cf.Rotation; blur = math.max(blur, 26 * a)
		end
	end
	for _, s in self.shakes do
		if t >= s.t and t < s.t + s.d then
			local k = s.amp * (1 - (t - s.t) / s.d) ^ 2
			cf = cf * CFrame.new(math.noise(t * 31, 1.5) * k * 2, math.noise(t * 37, 7.5) * k * 2, 0) * CFrame.Angles(0, 0, math.noise(t * 23, 3.5) * k * 0.12)
		end
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = cf * CFrame.Angles(0, 0, rad(c("roll")))
	cam.FieldOfView = fov
	cam.Focus = CFrame.new(at) -- detail and textures follow the subject, not the last view
	-- no blur on moves: whips and snaps stay sharp
	local tone = Lighting:FindFirstChild("FilmTone") or Instance.new("ColorCorrectionEffect")
	local k = c("tone")
	tone.Name, tone.Saturation, tone.TintColor, tone.Contrast, tone.Parent = "FilmTone", -0.5 * k, Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 240, 215), k), -0.04 * k, Lighting
	tone.Brightness = 0.12 * k
end

function Stage:propFolder()
	local lab = workspace.Cast
	local f = lab:FindFirstChild("StillProps")
	if not f then f = Instance.new("Folder"); f.Name = "StillProps"; f.Parent = lab end
	return f
end

function Stage:apply(t)
	-- the shader look is never forgotten: a show without S.light gets it here
	if not self.light and not self.oldLight then self.light = require(RSI.ShaderLight:Clone())(self) end
	self.now = t
	self:camera(t)
	local PA = self.PA or self.P   -- PA: where the bodies stand (SnowFeet lets them sink into the snow)
	for _, n in self.order do self.actors[n]:pose(t, PA) end
	for _, n in self.order do
		local a = self.actors[n]
		if a:v("rw", t) > 0 or a:v("lw", t) > 0 then a:pose(t, PA) end
	end
	for _, h in self.hooks do h(t) end
	local f = self:propFolder()
	for i, p in self.props do
		if not p.model or p.model.Parent ~= f then
			local key = p.name .. "_" .. i
			local old = f:FindFirstChild(key); if old then old:Destroy() end
			p.model = RSI.Props[p.name]:Clone(); p.model.Name = key; p.rot = p.model:GetPivot().Rotation; p.model.Parent = f; p.away = nil; p.scale = nil
		end
		if t >= p.t0 and t < p.t1 then
			p.away = nil
			if p.sfn then local s = math.max(p.sfn(t), 0.05); if not p.scale or math.abs(s - p.scale) > 0.002 * s then p.scale = s; p.model:ScaleTo(s) end end   -- resize only when it changes
			p.model:PivotTo(p.fn(t) * p.rot)
		elseif not p.away then p.away = true; p.model:PivotTo(CFrame.new(36200 + i * 4, -60, 700)) end   -- park a hidden prop once, not every frame (1,000 props cost 11 ms)
	end
	for _, n in self.order do self.actors[n]:aimHead(t, self) end
	if K.LIFE then for _, n in self.order do self.actors[n]:hair(t) end end
	for _, n in self.order do self.actors[n]:face(t, self.P, self) end
end

-- hand end of an arm in the world
function Stage:hand(name, side, off)
	local arm = self.actors[name].m[side == "l" and "Left Arm" or "Right Arm"]
	return arm.CFrame * CFrame.new(0, -1, 0) * (off or CFrame.new())
end

-- Clothes rustle cues. Scans the finished film:
-- head >= 13 % of the frame height = close; a limb moving >= 3 studs/s starts a rustle, peak >= 5 keeps it.
-- Returns {{time, strength 0..1, who}}, at most one per 0.75 s, repeating every 1.1 s while the movement goes on.
function Stage:rustles(length)
	local cam = workspace.CurrentCamera
	local prev, cues, last, burst = {}, {}, -9, nil
	local STEP = 1 / 15
	local function close()
		if burst and burst.peak >= 5 then
			local t = burst.t0
			repeat
				if t - last >= 0.75 then table.insert(cues, {t, math.clamp(burst.peak / 30, 0, 1), burst.who}); last = t end
				t += 1.1
			until t > burst.t1 - 0.5
		end
		burst = nil
	end
	for i = 0, math.floor(length / STEP) do
		local t = i * STEP
		self:apply(t)
		local speed, who = 0, ""
		for name, a in self.actors do
			local m = a.m
			local v = cam:WorldToViewportPoint(m.Head.Position)
			local nx, ny = v.X / cam.ViewportSize.X, v.Y / cam.ViewportSize.Y
			local head = 1.2 / (2 * math.max(v.Z, 0.1) * math.tan(math.rad(cam.FieldOfView) / 2))
			local cur, move = {root = m.HumanoidRootPart.Position}, 0
			local p = prev[name]
			for _, n in {"Left Arm", "Right Arm", "Left Leg", "Right Leg", "Torso"} do
				cur[n] = (m[n].CFrame * CFrame.new(0, n == "Torso" and 0.4 or -1, 0)).Position
				if p then move = math.max(move, (cur[n] - p[n]).Magnitude / STEP) end
			end
			if p and (cur.root - p.root).Magnitude > 2 then move = 0 end   -- a whip to another place, not a movement
			prev[name] = cur
			if v.Z > 0 and nx > -0.05 and nx < 1.05 and ny > -0.1 and ny < 1.1 and head >= 0.13 and move > speed then speed, who = move, name end
		end
		if speed >= 3 then
			if not burst then burst = {t0 = t, peak = 0} end
			burst.t1 = t
			if speed > burst.peak then burst.peak, burst.who = speed, who end
		else
			close()
		end
	end
	close()
	return cues
end

-- Every meme-face swap of the film, in time order. Returns
-- {t, who, face, x, y, h}: screen position and head height (fractions) just after the swap, when the head is in frame.
function Stage:faceSwaps()
	local cam = workspace.CurrentCamera
	local swaps = {}
	for who, a in self.actors do
		local last = "rest"
		for _, k in a.faces and a.tr.segs.face or {} do
			if k.to ~= last then table.insert(swaps, {t = k.t0, who = who, face = k.to}); last = k.to end
		end
	end
	table.sort(swaps, function(x, y) return x.t < y.t end)
	for _, s in swaps do
		self:apply(s.t + 0.05)
		local head = self.actors[s.who].m.Head
		local v = cam:WorldToViewportPoint(head.Position)
		s.x, s.y = v.X / cam.ViewportSize.X, v.Y / cam.ViewportSize.Y
		s.h = 1.2 / (2 * math.max(v.Z, 0.1) * math.tan(math.rad(cam.FieldOfView) / 2))
		s.seen = v.Z > 0 and s.x > 0.05 and s.x < 0.95 and s.y > 0.05 and s.y < 0.95 and s.h > 0.07
			and head.CFrame.LookVector:Dot((cam.CFrame.Position - head.Position).Unit) > 0.3
	end
	return swaps
end

-- Run right before a take: show every face at its real framing once, so Studio has loaded its full-size texture.
-- A face first loaded while recording stays soft for a second or more (seen in a real take).
function Stage:warmFaces(hold)
	for _, s in self:faceSwaps() do
		if s.seen then self:apply(s.t + 0.05); task.wait(hold or 0.5) end
	end
end

function Stage:clean()
	if self.light then self.light.off(); self.light = nil end
	local lab = workspace.Cast
	local f = lab:FindFirstChild("StillProps"); if f then f:Destroy() end
	for _, n in {"FilmBlur", "FilmTone"} do local e = Lighting:FindFirstChild(n); if e then e:Destroy() end end
end

-- play on the story clock from `from` to `to` (sfx/fx events fire once)
-- speed 0.5 = record at half speed (heavy scenes), then speed the picture back up 2x: every output frame is a new one.
-- The sound is mixed offline; set running particle emitters' TimeScale to the same speed for the take.
function Stage:play(from, to, card, speed)
	speed = speed or 1
	table.sort(self.events, function(a, b) return a[1] < b[1] end)
	self:apply(from)
	task.wait(card or 0)
	local ei = 1
	while ei <= #self.events and self.events[ei][1] < from do ei += 1 end
	local t0 = os.clock()
	local frames = 0
	while true do
		local t = from + (os.clock() - t0) * speed
		if t >= to then break end
		self:apply(t); frames += 1
		while ei <= #self.events and self.events[ei][1] <= t do self.events[ei][2](t); ei += 1 end
		game:GetService("RunService").Heartbeat:Wait()
	end
	return frames / math.max(to - from, 0.01)
end

-- numeric framing check: head height on screen (fraction of frame) and whether it is inside the frame
function Stage:framing(t, names)
	self:apply(t)
	local cam, out = workspace.CurrentCamera, {}
	local size = cam.ViewportSize
	for _, n in names or self.order do
		local a = self.actors[n]
		if a.tr:val("on", t) then
			local head = a.m.Head.Position
			local top = cam:WorldToViewportPoint(head + V(0, 0.62, 0))
			local bot = cam:WorldToViewportPoint(head - V(0, 0.62, 0))
			local mid = cam:WorldToViewportPoint(head)
			if mid.Z > 0 then
				local x, y = mid.X / size.X, mid.Y / size.Y
				table.insert(out, ("%s h=%.0f%% x=%.2f y=%.2f%s"):format(n, math.abs(bot.Y - top.Y) / size.Y * 100, x, y,
					(x < 0 or x > 1 or y < 0 or y > 1) and " OUT" or ""))
			end
		end
	end
	return table.concat(out, " | ")
end
return K
