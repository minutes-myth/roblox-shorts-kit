-- ShaderLight: the soft "shaders" look for every video and every time of day.
-- THE LIGHT IS THE SUN AND THE MOON. Their side is chosen with ClockTime (and GeographicLatitude) so they reach
-- the faces from the side. A street light (`lamps`) is an extra, only where the story's place really has one. Never a light on a
-- face, never a light that follows somebody.
-- One line in a video's Show, AFTER its own look hook:
--   S.light = require(RSI.ShaderLight:Clone())(S, {{0, "day"}, {27.7, "golden"}, {45.7, "dusk"}, {72.6, "night"}})
-- looks: {story time, mood or a table of changes on a mood: {mood = "day", ClockTime = 9}}.
-- lamps (optional): {yard = V(-20, 15, -14)}, one street light per place, in that place's own x, height, depth (minus = the camera's side). It is on in moods with `lamp`.
-- Rooms with no sun or moon: mood "bulb" + a lamp you can SEE on the ceiling: lamps = {ship = {V(from), V(aim), color = , bright = , range = , angle = }}.
--   The lamp is the source and makes the shadows; it is weaker than the sun. Rooms with big windows or a glass roof keep "indoor".
-- Outer space: mood "space": hard white sun from the side, blue light coming back from the planet, no haze.
-- S.light.off() puts the Lighting from before back.
-- ALWAYS ON: the place itself is saved with this look, ShaderLight.base() writes it (snow in town = "snowday", else "day").
-- A show that forgets its line still gets it: FilmKit switches it on by itself (opt out only with S.oldLight = true).
local Li = game:GetService("Lighting")
local V, rgb = Vector3.new, Color3.fromRGB
local M = {}
M.MOODS = {
	day = {ClockTime = 10.4, Brightness = 2.5, ExposureCompensation = -0.12, Ambient = rgb(128, 130, 142), OutdoorAmbient = rgb(146, 150, 166),
		ColorShift_Top = rgb(255, 222, 170), atmo = {Color = rgb(200, 228, 252), Decay = rgb(140, 194, 240), Density = 0.2, Haze = 0.4},
		cc = {Brightness = 0, Contrast = 0.08, Saturation = 0.16, TintColor = rgb(255, 253, 250)}, bloom = 0.18, rays = 0.06},
	morning = {ClockTime = 7.7, Brightness = 2.8, ExposureCompensation = -0.3, Ambient = rgb(116, 122, 150), OutdoorAmbient = rgb(130, 138, 170),
		ColorShift_Top = rgb(255, 206, 150), atmo = {Color = rgb(222, 226, 246), Decay = rgb(255, 206, 170), Density = 0.26, Haze = 1},
		cc = {Brightness = 0, Contrast = 0.08, Saturation = 0.14, TintColor = rgb(255, 250, 244)}, bloom = 0.22, rays = 0.08},
	golden = {ClockTime = 15.6, Brightness = 2.5, ExposureCompensation = -0.05, Ambient = rgb(140, 122, 126), OutdoorAmbient = rgb(156, 134, 138),
		ColorShift_Top = rgb(255, 196, 130), atmo = {Color = rgb(255, 214, 176), Decay = rgb(255, 170, 130), Density = 0.28, Haze = 1.4},
		cc = {Brightness = 0, Contrast = 0.08, Saturation = 0.14, TintColor = rgb(255, 246, 236)}, bloom = 0.24, rays = 0.1},
	sunset = {ClockTime = 16.75, Brightness = 3.4, ExposureCompensation = 0, Ambient = rgb(118, 98, 120), OutdoorAmbient = rgb(140, 114, 136),
		ColorShift_Top = rgb(255, 150, 90), atmo = {Color = rgb(255, 176, 130), Decay = rgb(255, 120, 110), Density = 0.32, Haze = 1.8},
		cc = {Brightness = 0, Contrast = 0.08, Saturation = 0.14, TintColor = rgb(255, 242, 232)}, bloom = 0.28, rays = 0.12},
	dusk = {ClockTime = 19.6, lamp = 0.3, Brightness = 5, ExposureCompensation = 0, Ambient = rgb(98, 92, 134), OutdoorAmbient = rgb(104, 98, 150),
		ColorShift_Top = rgb(200, 170, 255), atmo = {Color = rgb(116, 116, 186), Decay = rgb(150, 96, 160), Density = 0.3, Haze = 0.9},
		cc = {Brightness = 0, Contrast = 0.07, Saturation = 0.12, TintColor = rgb(255, 248, 250)}, bloom = 0.24, rays = 0},
	night = {ClockTime = 21.4, lamp = 0.4, Brightness = 8, ExposureCompensation = 0.2, Ambient = rgb(66, 78, 122), OutdoorAmbient = rgb(70, 86, 136),
		ColorShift_Top = rgb(190, 212, 255), atmo = {Color = rgb(80, 100, 160), Decay = rgb(44, 58, 116), Density = 0.3, Haze = 0.4},
		cc = {Brightness = 0, Contrast = 0.05, Saturation = 0.12, TintColor = rgb(250, 250, 255)}, bloom = 0.24, rays = 0},
	indoor = {ClockTime = 13.2, Brightness = 1.8, ExposureCompensation = -0.05, Ambient = rgb(150, 146, 148), OutdoorAmbient = rgb(130, 134, 146),
		ColorShift_Top = rgb(255, 232, 200), atmo = {Color = rgb(210, 226, 240), Decay = rgb(160, 190, 220), Density = 0.18, Haze = 0.15},
		cc = {Brightness = 0.01, Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 251, 246)}, bloom = 0.12, rays = 0},
}
-- a room lit by its own lamp: the sun stays outside
M.MOODS.bulb = table.clone(M.MOODS.indoor)
for k, v in {Brightness = 0.35, lamp = 1, ExposureCompensation = 0.05, Ambient = rgb(178, 174, 184), OutdoorAmbient = rgb(178, 174, 184), env = 0, bloom = 0.2} do M.MOODS.bulb[k] = v end
-- a room in the real world with windows by day: the sun shines on the street outside and falls in through the windows,
-- walls and ceiling keep it out of the room, the ceiling lamp lights the people
M.MOODS.window = table.clone(M.MOODS.day)
-- GeographicLatitude and ClockTime turn the sun so it falls in through the windows BEHIND the lens (rooms that look along +Z); another room: turn it until there is sun on the floor
for k, v in {ClockTime = 14.2, GeographicLatitude = -32, Brightness = 2.6, lamp = 1, ExposureCompensation = 0, Ambient = rgb(190, 188, 200), OutdoorAmbient = rgb(190, 188, 200), ColorShift_Top = rgb(255, 226, 184), env = 0, bloom = 0.2, rays = 0} do M.MOODS.window[k] = v end
-- open space: one hard sun, the glow of the planet as the fill, black where nothing shines
M.MOODS.space = {ClockTime = 9.2, Brightness = 3.4, ExposureCompensation = -0.05, Ambient = rgb(84, 96, 146), OutdoorAmbient = rgb(92, 108, 168),
	ColorShift_Top = rgb(255, 244, 226), atmo = {Color = rgb(60, 70, 130), Decay = rgb(30, 34, 80), Density = 0, Haze = 0},
	cc = {Brightness = 0, Contrast = 0.12, Saturation = 0.16, TintColor = rgb(250, 251, 255)}, bloom = 0.34, rays = 0}
-- day over snow or other white ground: the same light, held back so the white keeps its shape
M.MOODS.snowday = table.clone(M.MOODS.day)
for k, v in {Brightness = 2, ExposureCompensation = -0.5, Ambient = rgb(118, 124, 146), OutdoorAmbient = rgb(130, 138, 164), ColorShift_Top = rgb(255, 214, 160)} do M.MOODS.snowday[k] = v end
M.MOODS.snowsunset = table.clone(M.MOODS.sunset)
for k, v in {Brightness = 2.5, ExposureCompensation = -0.35, Ambient = rgb(108, 104, 142), OutdoorAmbient = rgb(122, 118, 158), ColorShift_Top = rgb(255, 172, 112)} do M.MOODS.snowsunset[k] = v end
local PROPS = {"ClockTime", "Brightness", "ExposureCompensation", "Ambient", "OutdoorAmbient", "ColorShift_Top", "GeographicLatitude", "ShadowSoftness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "LightingStyle"}

local WARM = rgb(255, 206, 146)   -- an old street light
-- STRIPES ON SKIN: a shadow map has a fixed size, so a very wide lamp (165 degrees) stretches it until
-- every surface shadows itself in stripes. So one lamp = two lights in one place: a narrow one that makes the shadows (never wider than SHADOW_ANGLE)
-- and a wide one without shadows for the room. Aim the lamp at the people.
local SHADOW_ANGLE, KEY, WASH = 60, 0.55, 0.47
local function lamp(folder, name, from, to, o)
	o = type(o) == "table" and o or {}
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Transparency, p.Size = name, true, false, false, false, false, 1, V(0.4, 0.4, 0.4)
	p.CFrame = CFrame.lookAt(from, to)
	if o.glow then   -- a ROOM lamp: a bulb shines every way, half with shadows, half as fill
		-- the shadow half is a cone straight down (a bulb with shadows every way drew fine stripes on counters), the fill half has no shadows and lights walls and ceiling
		local q = Instance.new("Part"); q.Name = name .. "Cone"; q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow, q.Transparency, q.Size = true, false, false, false, false, 1, V(0.2, 0.2, 0.2); q.CFrame = CFrame.lookAt(from, from - V(0, 1, 0.001)); q.Parent = folder
		local s = Instance.new("SpotLight"); s.Name, s.Face, s.Angle, s.Range, s.Shadows, s.Color, s.Enabled, s.Parent = "Glow", Enum.NormalId.Front, o.cone or 105, 24, true, o.color or rgb(255, 247, 238), false, q
		local g = Instance.new("PointLight"); g.Name, g.Range, g.Shadows, g.Color, g.Enabled, g.Parent = "Fill", 45, false, o.color or rgb(255, 247, 238), false, p
		p.Parent = folder; return {{s, 0.55}, {g, 0.7}}
	end
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Color, l.Shadows, l.Enabled, l.Parent = Enum.NormalId.Front, o.angle or 100, o.range or 60, o.color or WARM, true, false, p
	local lights = {{l, 1}}
	if l.Angle > SHADOW_ANGLE then
		local w = l:Clone(); w.Name, w.Shadows, w.Parent = "Wash", false, p
		l.Angle, l.Range = SHADOW_ANGLE, math.min(l.Range, 40); lights = {{l, KEY}, {w, WASH}}
	end
	p.Parent = folder
	if o.fixture then   -- the lamp itself: "pendant" = shade on a cord, "disc" = a round ceiling lamp
		local function bit(name, shape, size, cf, color, mat)
			local b = Instance.new("Part"); b.Name, b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = name, true, false, false, false, false
			b.TopSurface, b.BottomSurface, b.Material, b.Color, b.Size, b.CFrame = 0, 0, mat or Enum.Material.SmoothPlastic, color, size, cf
			if shape == "egg" then local e = Instance.new("SpecialMesh"); e.MeshType = Enum.MeshType.Sphere; e.Parent = b elseif shape == "cyl" then b.Shape = Enum.PartType.Cylinder; b.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2) end
			b.Parent = folder; return b
		end
		local at, k, col = CFrame.new(from) * CFrame.new(0, 0.35, 0), o.size or 1, o.shade or rgb(250, 246, 240)
		if o.fixture == "disc" then
			bit("LampRim", "cyl", V(0.5, 4.4, 4.4) * k, at * CFrame.new(0, 0.2 * k, 0), col); bit("LampRim", "cyl", V(0.3, 5, 5) * k, at * CFrame.new(0, 0.42 * k, 0), rgb(170, 146, 232)); bit("LampGlow", "egg", V(3.7, 0.9, 3.7) * k, at, o.color or WARM, Enum.Material.Neon)
		else
			bit("LampCord", "cyl", V(6, 0.1, 0.1), at * CFrame.new(0, 3.4 * k, 0), rgb(90, 84, 96)); bit("LampCap", "egg", V(0.7, 0.5, 0.7) * k, at * CFrame.new(0, 0.95 * k, 0), rgb(90, 84, 96))
			for i = 0, 7 do bit("LampShade", "cyl", V(0.12, 0.7 + i * 0.26, 0.7 + i * 0.26) * k, at * CFrame.new(0, (0.84 - i * 0.1) * k, 0), col) end
			bit("LampBulb", "egg", V(0.9, 0.9, 0.9) * k, at * CFrame.new(0, 0.05 * k, 0), rgb(255, 240, 208), Enum.Material.Neon)
		end
	end
	return lights
end

-- a new place has none of the effects yet
local function need()
	local function fx(class, name) if not Li:FindFirstChildOfClass(class) then local e = Instance.new(class); e.Name = name; e.Parent = Li end end
	fx("Atmosphere", "Atmosphere"); fx("BloomEffect", "Bloom"); fx("SunRaysEffect", "SunRays")
	if not Li:FindFirstChild("Look_CC") then local e = Instance.new("ColorCorrectionEffect"); e.Name = "Look_CC"; e.Parent = Li end
end
local function write(r)
	need()
	local cc, at = Li:FindFirstChild("Look_CC"), Li:FindFirstChildOfClass("Atmosphere")
	local bl, sr = Li:FindFirstChildOfClass("BloomEffect"), Li:FindFirstChildOfClass("SunRaysEffect")
	for _, k in PROPS do if r[k] ~= nil then Li[k] = r[k] end end; Li.GeographicLatitude = r.GeographicLatitude or 0
	Li.LightingStyle, Li.ShadowSoftness = Enum.LightingStyle.Realistic, 1
	Li.EnvironmentDiffuseScale, Li.EnvironmentSpecularScale = r.env or 0.6, 0.25   -- env = 0 in rooms: the sky light creeps in or out for 2 s after a cut (bright and cool, then dim and orange); Ambient = OutdoorAmbient for the same reason
	if cc then cc.Enabled = true; for k, v in r.cc do cc[k] = v end end
	if at then for k, v in r.atmo do at[k] = v end end
	if bl then bl.Intensity, bl.Size, bl.Threshold = r.bloom, 30, 1.8 end
	if sr then sr.Intensity = r.rays end
end
-- a world with snow on the ground carries the attribute Snow = true
local function snowy() local W = workspace:FindFirstChild("World"); return W ~= nil and W:GetAttribute("Snow") == true end
-- the look of the place itself, outside any show
function M.base(mood)
	mood = mood or (snowy() and "snowday" or "day")
	write(M.MOODS[mood]); return mood
end
-- looks for a show that did not ask for any: from the hours of its own old S.LOOKS, else the place's look all the way
function M.auto(S)
	local snow = snowy()
	local out = {}
	for _, l in S.LOOKS or {} do
		local c = l.clock
		local m = (c < 6 or c >= 20.5) and "night" or c < 9 and "morning" or c < 14.5 and (snow and "snowday" or "day") or c < 16.3 and "golden" or c < 17.5 and (snow and "snowsunset" or "sunset") or "dusk"
		table.insert(out, {l.t0, m})
	end
	if #out == 0 then out[1] = {0, snow and "snowday" or "day"} end
	return out
end
local function show(S, looks, lamps)
	need()
	local cc = Li:FindFirstChild("Look_CC")
	local at, bl, sr = Li:FindFirstChildOfClass("Atmosphere"), Li:FindFirstChildOfClass("BloomEffect"), Li:FindFirstChildOfClass("SunRaysEffect")
	local objs = {{Li, PROPS}, {cc, {"Brightness", "Contrast", "Saturation", "TintColor"}}, {at, {"Color", "Decay", "Density", "Haze"}}, {bl, {"Intensity", "Size", "Threshold"}}, {sr, {"Intensity"}}}
	local before = {}
	for _, o in objs do if o[1] then for _, k in o[2] do table.insert(before, {o[1], k, o[1][k]}) end end end
	local was = workspace:FindFirstChild("ShaderLights"); if was then was:Destroy() end
	local folder = Instance.new("Folder"); folder.Name = "ShaderLights"; folder.Archivable = false; folder.Parent = workspace
	local lit = {}
	for pl, at in lamps or {} do local B = S.P[pl]; local from, to = at, V(0, 2, 0); if type(at) == "table" then from, to = at[1], at[2] end; lit[pl] = lamp(folder, "StreetLight_" .. pl, S.K.world(B, from), S.K.world(B, to), at) end   -- {from, to} aims it
	local list = {}
	for i, k in looks do
		local o = type(k[2]) == "table" and k[2] or {mood = k[2]}
		local r = table.clone(assert(M.MOODS[o.mood], "ShaderLight: no mood " .. tostring(o.mood)))
		for a, v in o do r[a] = v end
		list[i] = {k[1], r}
	end
	local L = {looks = list, folder = folder, on = true}
	function L.set(r)
		write(r)
	end
	function L.off()
		L.on = false
		for _, b in before do b[1][b[2]] = b[3] end
		folder:Destroy()
	end
	S:hook(function(t)
		if not L.on then return end
		local r = list[1][2]
		for _, k in list do if t >= k[1] then r = k[2] end end
		if L.cur ~= r then
			L.cur = r; L.set(r)
		end
		local here = S.cam:val("pl", t)
		for pl, ls in lit do for _, q in ls do q[1].Enabled = pl == here and r.lamp ~= nil; q[1].Brightness = q[2] * (r.lamp or 0) * (type(lamps[pl]) == "table" and lamps[pl].bright or 1) end end
	end)
	return L
end

return setmetatable(M, {__call = function(_, S, looks, lamps) return show(S, looks or M.auto(S), lamps) end})
