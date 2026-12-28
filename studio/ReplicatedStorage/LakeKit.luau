--!nocheck
-- LakeKit: a lake or sea in the drawn water look (WaterKit), never Roblox water, whose edge is square blocks.
--   local L = require(RSI.LakeKit:Clone())(parent, frame)     frame: on the shoreline, +Z = out over the water, y = the sand
--   L.pose(t)  (nil = put away)     L.height(x, z, t) -> y of the water there (frame space), for boats and people who float     L.world(x, z, t) -> world Vector3 on the water
-- How: two swell sheets in our two blues slide along the beach; because their waves run at a slant, the crests roll toward the beach for ever, without a seam. Where one rises above
-- the other its colour shows, so the pattern always changes. The shoreline is a third sheet with a rounded white lip that washes up the sand and pulls back over wet sand. Foam curls ride the swells.
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local RSI = game.ReplicatedStorage.ShortsKit
local Skin, WK = require(game:GetService("RunService"):IsRunning() and RSI.SkinKit or RSI.SkinKit:Clone()), require(RSI.WaterKit)   -- in Edit an old SkinKit may still be cached
local LEVEL, W = 0.42, 160   -- water level over the sand; width of one shore piece (its curves repeat after W)
local LAY = {
	{color = WK.DEEP, y = 0, speed = -2.6, waves = {{0.17, 0.24, 0.50, 0, 1.5}, {0.06, 0.48, -0.36, 1.2, 1}}},
	{color = WK.WATER, y = -0.07, speed = 2.2, waves = {{0.15, -0.2, 0.40, 2, 1.7}, {0.07, -0.4, 0.86, 0.5, 1.2}}},
}
return function(parent, frame)   -- frame = CFrame, or {cf = CFrame} that may be changed while it runs (LakeLive)
	local spot = type(frame) == "table" and frame or {cf = frame}
	local L = {}; local k = 2 * pi / W; local put = {}
	local function keep(p) table.insert(put, p); return p end
	for _, q in LAY do q.period = 2 * pi / math.abs(q.waves[1][2]); q.skin = Skin.build({name = "Swell", parent = parent, base = q.color, sheet = {x0 = -90, x1 = 90, nx = 110, z0 = 7, z1 = 97, nz = 72, waves = q.waves}}); WK.look(q.skin.part, 0, 0.1) end
	local far = keep(Instance.new("Part")); far.Name = "Far"; far.Anchored = true; far.TopSurface, far.BottomSurface = 0, 0; far.Size = V(2048, 0.4, 640); far.Color = WK.DEEP; WK.look(far, 0, 0.1); far.Parent = parent
	-- the shoreline: rows from the lip outward
	local edge = {{1.7, k * 3, 0.4}, {0.9, k * 7, 2}, {0.35, k * 16, 1}}
	local function mix(q) local o = {}; for _, w in edge do table.insert(o, {w[1] * q, w[2], w[3]}) end; return o end
	local function inner(q, a, n, p) local o = mix(q); table.insert(o, {a, k * n, p}); return o end
	local F, B, B2 = WK.FOAM, WK.WATER, WK.DEEP
	local rows = {{z = 0, y = 0.0, wob = mix(1), color = F}, {z = 0.12, y = 0.2, wob = mix(1), color = F}, {z = 0.4, y = 0.34, wob = mix(1), color = F}, {z = 0.8, y = 0.38, wob = mix(1), color = F}, {z = 1.5, y = 0.36, wob = inner(1, 0.3, 21, 0), color = B}, {z = 2.4, y = 0.33, wob = mix(0.95), color = B},
		{z = 3.6, y = 0.36, wob = inner(0.8, 0.35, 11, 1), color = F}, {z = 4.1, y = 0.39, wob = inner(0.8, 0.2, 13, 3), color = B}, {z = 5.6, y = 0.36, wob = mix(0.6), color = B}, {z = 8, y = 0.36, wob = mix(0.3), color = B2}, {z = 11, y = 0.3, color = B2}, {z = 15, y = -0.1, color = B2}}
	local N = 20; local bones = {}; for i = 0, N do local x = -W / 2 + W * i / N; bones["f" .. i] = V(x, 0.2, 0); bones["m" .. i] = V(x, 0.3, 7) end
	local shore = Skin.build({name = "Shore", parent = parent, base = B, spread = 3.4, bones = bones, sheet = {x0 = -W / 2, x1 = W / 2, nx = 200, rows = rows}}); WK.look(shore.part, 0, 0.06)
	local wet = Skin.build({name = "Wet", parent = parent, base = rgb(222, 194, 140), sheet = {x0 = -W / 2, x1 = W / 2, nx = 120, rows = {{z = -2.6, y = 0.02, wob = mix(1)}, {z = -1, y = 0.035, wob = mix(1)}, {z = 6, y = 0.035}, {z = 14, y = 0.035}}}}); wet.part.Reflectance = 0.08
	local side = {}; for _, s in {-1, 1} do local w = keep(wet.part:Clone()); w.Parent = parent; local h = {part = shore.part:Clone(), center = shore.center, rest = shore.rest, bones = {}}; h.part.Parent = parent; for n in shore.bones do h.bones[n] = h.part:FindFirstChild(n) end; side[s] = {wet = w, shore = setmetatable(h, getmetatable(shore))} end
	-- foam curls
	local cb = {}; for i = 0, 8 do local a = (i / 8 - 0.5) * 1.7; table.insert(cb, {c = V(sin(a) * 2, 0, (1 - cos(a)) * 1.5), r = V(0.36, 0.09, 0.05 + 0.13 * cos(a * 1.8))}) end
	local curl = Skin.build({name = "Curl", parent = parent, cell = 0.07, soft = 0.1, base = F, blobs = cb}); WK.look(curl.part, 0, 0); local curls = {curl.part}; for i = 2, 22 do curls[i] = curl.part:Clone(); curls[i].Parent = parent end
	local function lay(q, x, z, t) local u = x - (q.speed * t) % q.period; local y = q.y; for _, w in q.waves do y += w[1] * (2 * ((sin(w[2] * u + w[3] * z + w[4]) + 1) / 2) ^ (w[5] or 1) - 1) end; return y end
	function L.height(x, z, t) return LEVEL + math.max(lay(LAY[1], x, z, t), lay(LAY[2], x, z, t)) end
	function L.world(x, z, t) return (spot.cf * CF(x, L.height(x, z, t), z)).Position end
	function L.tilt(x, z, t) local e = 1.6; return CFrame.fromMatrix(L.world(x, z, t), (L.world(x + e, z, t) - L.world(x - e, z, t)).Unit, (L.world(x, z + e, t) - L.world(x, z - e, t)):Cross(L.world(x + e, z, t) - L.world(x - e, z, t)).Unit) end
	function L.wash(x, t) return -1.5 * sin(t * 1.15 + x * k * 2) - 0.6 * sin(t * 1.9 - x * k * 3) end   -- how far the lip stands from its middle place (minus = up the sand)
	local off
	function L.pose(t)
		if not t then if not off then off = true; for _, q in LAY do q.skin.part.CFrame = WK.FAR end; shore.part.CFrame = WK.FAR; wet.part.CFrame = WK.FAR; for _, s in side do s.shore.part.CFrame = WK.FAR end; for _, p in put do p.CFrame = WK.FAR end; for _, p in curls do p.CFrame = WK.FAR end end; return end
		off = false; far.CFrame = spot.cf * CF(0, LEVEL - 0.47, 332)
		for _, q in LAY do q.skin:place(spot.cf * CF((q.speed * t) % q.period - q.period / 2 + q.period / 2, LEVEL + q.y, 0)) end
		local D = {}; for s = -1, 1 do local at = spot.cf * CF(s * W, 0, 0)
			for i = 0, N do local x = -W / 2 + W * i / N; local z = L.wash(x, t); D["f" .. i] = at * CF(0, 0, z); D["m" .. i] = at * CF(0, 0.05 * sin(t * 1.6 + x * k * 4), z * 0.12) end
			local h = s == 0 and shore or side[s].shore; h:deform(at, D); (s == 0 and wet.part or side[s].wet).CFrame = at * wet.center end
		for i, p in curls do local life = 5 + (i % 4); local w = t / life + i * 0.382; local u = w % 1; local n = math.floor(w); local x = ((i * 37.7 + n * 23.1) % 130) - 65; local z = 12 + ((i * 17.3 + n * 11.9) % 62) - u * 5
			local e = sin(pi * u); local c = L.tilt(x, z, t); local sz = curl.part:GetAttribute("S0") or curl.part.Size; if not curl.part:GetAttribute("S0") then curl.part:SetAttribute("S0", sz) end; local g = (0.5 + 0.5 * e) * (0.8 + (i % 3) * 0.3); p.Size = V(sz.X * g, sz.Y * (0.05 + e), sz.Z * g * (0.4 + 0.6 * e)); p.CFrame = c * CF(0, -0.03 + 0.05 * e, 0) end
	end
	L.pose(nil); return L
end
