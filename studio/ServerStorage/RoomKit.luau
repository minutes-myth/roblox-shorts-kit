--!nocheck
-- RoomKit: every inside in one look: layered walls, big soft checks, fat round furniture, lamps you can see.
-- A video builds only the rooms it needs, in its own theme.   local K = require(ss.RoomKit:Clone())
--   K.start("AmyRoom", K.THEMES.pink, CFrame.lookAt(at, at + V(0, 0, 1)))   K.shell(32, 28, {back = {...}, left = {...}})   K.bed(...) ...   K.done(parent)
-- Frame as in the films: x = screen right, y up, d = away from the camera (room middle = 0). yaw 0 = furniture faces the camera, 90 = faces right, -90 = faces left, 180 = faces away.
-- Openings per wall: {x, "window", w, h} or {x, "door", open = true, sign = "TEXT", w = 7.5 (a wide one, default 5: one person at a time)}; x runs left to right as you stand in the room and look at that wall.
-- Ready rooms: K.home("AmyHome", K.THEMES.pink, frame) = living room + kitchen, K.bedroom("AmyRoom", K.THEMES.pink, frame), then K.done(parent). Finished rooms live in ServerStorage.ShortsKit.Rooms; K.take(name) / K.put(name).
-- Light: ShaderLight mood "bulb", lamps = {place = K.LIGHT}. Hiding per shot: ReplicatedStorage RoomHide.
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, pi, sin, cos = math.rad, math.pi, math.sin, math.cos
local K = {H = 14}
local WHITE, CREAM, INK, SILVER, WOOD, WOOD2, LEAF, ROPE = rgb(248, 249, 252), rgb(255, 244, 226), rgb(52, 50, 72), rgb(196, 204, 220), rgb(220, 164, 110), rgb(176, 118, 76), rgb(92, 176, 98), rgb(236, 206, 150)
K.LIGHT = {V(3, 11.2, -3), V(1, 2, 4), color = rgb(255, 240, 214), bright = 2.4, range = 50, angle = 165}
-- wall, stripe, floor = the light base; dark = baseboard and door frame; a = main accent (rail), b, c = the other accents; motif = star | heart | paw
K.THEMES = {
	butter = {wall = rgb(255, 226, 164), stripe = rgb(255, 235, 188), floor = rgb(255, 214, 172), dark = rgb(48, 64, 120), a = rgb(62, 172, 172), b = rgb(250, 128, 92), c = rgb(110, 172, 236), motif = "star"},
	pink = {wall = rgb(255, 200, 216), stripe = rgb(255, 214, 226), floor = rgb(228, 214, 250), dark = rgb(140, 84, 150), a = rgb(168, 134, 230), b = rgb(250, 118, 150), c = rgb(255, 208, 96), motif = "heart"},
	mint = {wall = rgb(176, 230, 206), stripe = rgb(194, 238, 218), floor = rgb(196, 230, 214), dark = rgb(44, 96, 96), a = rgb(250, 128, 100), b = rgb(255, 208, 96), c = rgb(70, 160, 150), motif = "paw"},
	sky = {wall = rgb(170, 214, 246), stripe = rgb(188, 224, 250), floor = rgb(200, 222, 244), dark = rgb(48, 64, 120), a = rgb(255, 160, 80), b = rgb(250, 110, 110), c = rgb(90, 130, 220), motif = "star"},
}
local UP = A(0, 0, pi / 2)
local O, cur, T, W, D = CF(), nil, K.THEMES.butter, 0, 0
local function part(name, size, x, y, d, color, o)
	o = o or {}; local p = Instance.new("Part"); p.Name = name; p.Anchored = true; p.CanCollide, p.CanTouch, p.CanQuery = false, false, false; p.CastShadow = o.shadow or false; p.TopSurface, p.BottomSurface = 0, 0
	p.Size = size; p.CFrame = O * CF(x, y, -d) * (o.rot or CF()); p.Color = color; p.Material = o.mat or Enum.Material.SmoothPlastic; p.Transparency = o.tr or 0
	if o.shape == "cyl" then p.Shape = Enum.PartType.Cylinder elseif o.shape == "egg" then local s = Instance.new("SpecialMesh"); s.MeshType = Enum.MeshType.Sphere; s.Parent = p end
	p.Parent = cur; return p
end
local function disc(name, r, h, x, y, d, color, o) o = o or {}; o.shape = "cyl"; o.rot = (o.rot or CF()) * UP; return part(name, V(h, r * 2, r * 2), x, y, d, color, o) end
local function egg(name, s, x, y, d, color, o) o = o or {}; o.shape = "egg"; return part(name, s, x, y, d, color, o) end
local function roll(name, r, len, x, y, d, color, deep) return part(name, V(len, r * 2, r * 2), x, y, d, color, {shape = "cyl", shadow = true, rot = deep and A(0, pi / 2, 0) or nil}) end   -- lying: along x, or deep = away from the camera
local function at(x, y, d, yaw, fn) local base = O; O = O * CF(x, y, -d) * A(0, rad(yaw or 0), 0); fn(); O = base end
local function soft(c, k) return c:Lerp(WHITE, k or 0.45) end
local SH = {shadow = true}
K.part, K.disc, K.egg, K.roll, K.at, K.soft = part, disc, egg, roll, at, soft
-- the theme's little sign, flat, facing the camera, about s wide
function K.motif(x, y, d, s, color, kind, tilt)
	kind = kind or T.motif; at(x, y, d, 0, function() O = O * A(0, 0, tilt or 0)
		if kind == "heart" then for _, k in {-1, 1} do egg("Motif", V(0.58, 0.95, 0.2) * s, k * 0.17 * s, 0, 0, color, {rot = A(0, 0, -k * 0.7)}) end
		elseif kind == "paw" then egg("Motif", V(0.6, 0.5, 0.2) * s, 0, -0.16 * s, 0, color); for i = -1, 1 do egg("Motif", V(0.24, 0.3, 0.2) * s, i * 0.28 * s, (0.24 - math.abs(i) * 0.08) * s, 0, color, {rot = A(0, 0, -i * 0.4)}) end
		else for i = 0, 4 do local a = i * 2 * pi / 5; egg("Motif", V(0.34, 0.62, 0.2) * s, -sin(a) * 0.22 * s, cos(a) * 0.22 * s, 0, color, {rot = A(0, 0, a)}) end end end)
end
function K.start(name, theme, frame) T = theme or T; O = frame or CF(); cur = Instance.new("Model"); cur.Name = name; cur:SetAttribute("Origin", O.Position); return cur end
-- older saved rooms still carry painted views behind their windows: K.realWindows(model) takes them out
function K.realWindows(m) local n = 0; for _, p in m:GetChildren() do if p:IsA("BasePart") and (p.Name == "Sky" or p.Name == "Cloud" or p.Name == "Hill" or p.Name == "Trunk" or p.Name == "Tree") then p:Destroy(); n += 1 end end; return n end
function K.done(parent) cur.Parent = parent; return cur end
function K.lib(name, x, y, d, h, yaw)   -- a small thing from PropLib (books, food, plants, toys), height h
	local lib = game.ServerStorage.ShortsKit:FindFirstChild("PropLib"); local src = lib and lib:FindFirstChild(name); if not src then return end
	local c = src:Clone(); for _, q in c:GetDescendants() do if q:IsA("LuaSourceContainer") then q:Destroy() elseif q:IsA("BasePart") then q.Anchored = true; q.CanCollide, q.CanTouch, q.CanQuery = false, false, false; q.CastShadow = false end end
	if not c:IsA("Model") then local m = Instance.new("Model"); c.Parent = m; c = m end
	local _, s = c:GetBoundingBox(); c:ScaleTo(c:GetScale() * h / s.Y); local b, s2 = c:GetBoundingBox(); local piv = b:ToObjectSpace(c:GetPivot())
	c:PivotTo(O * CF(x, y + s2.Y / 2, -d) * A(0, rad(yaw or 0), 0) * piv); c.Parent = cur; return c
end
-- ===== the room itself =====
local nth = 0
-- a window is an OPENING: the room stands in your real world and you see the real street, park or lake. No painted sky, hill or tree.
local function window(x, w, h, y)
	nth += 1; local y0, y1 = y - h / 2, y + h / 2; local k = nth * 0.04
	for _, s in {-1, 1} do part("WinSide", V(0.6, h + 1.2, 0.5), x + s * (w / 2 + 0.1), y, 0.02, WHITE, SH) end; part("WinTop", V(w + 1.6, 0.7, 0.62), x, y1 + 0.2, 0, WHITE, SH); part("Sill", V(w - 0.5, 0.5, 1.3), x, y0 - 0.15, -0.3, WHITE, SH)
	part("CrossV", V(0.32, h, 0.3), x, y, 0.3, WHITE); part("CrossH", V(w, 0.32, 0.28), x, y + h * 0.08, 0.3, WHITE)
	roll("Rod", 0.16, w + 3.4, x, y1 + 0.95, -0.62, T.dark); for _, s in {-1, 1} do egg("RodEnd", V(0.6, 0.6, 0.6), x + s * (w / 2 + 1.8), y1 + 0.95, -0.62, T.c)
		for i = 0, 2 do disc("Curtain", 0.36, h + 1.5, x + s * (w / 2 + 1.2 - i * 0.56), y1 + 0.7 - (h + 1.5) / 2, -0.62, i % 2 == 0 and T.a or soft(T.a, 0.3)) end; roll("Tie", 0.2, 1.9, x + s * (w / 2 + 0.64), y0 + h * 0.28, -0.84, T.c) end
	local n = math.floor((w + 3) / 0.95); for i = 0, n - 1 do egg("Valance", V(1.05, 1.1, 0.34), x - (w + 3) / 2 + (i + 0.5) * (w + 3) / n, y1 + 0.55, -0.98, i % 2 == 0 and WHITE or T.a) end
end
local function door(x, q)
	local w, h = q.w or 5, 8.8; for _, s in {-1, 1} do part("DoorPost", V(0.8, h + 0.6, 1.1), x + s * (w / 2 + 0.2), (h + 0.6) / 2, 0.12, T.dark, SH) end; part("DoorTop", V(w + 1.4, 0.9, 1.2), x, h + 0.3, 0.1, T.dark, SH)
	local function leaf() part("DoorLeaf", V(w - 0.3, h - 0.3, 0.36), 0, h / 2 - 0.05, 0, T.b, SH); part("DoorPanel", V(w - 1.7, 2.9, 0.5), 0, 2.2, 0, soft(T.b, 0.2)); part("DoorPort", V(0.5, 2.3, 2.3), 0, 6.1, 0, rgb(170, 224, 250), {shape = "cyl", rot = A(0, pi / 2, 0)}); part("DoorPortRim", V(0.44, 2.9, 2.9), 0, 6.1, 0, WHITE, {shape = "cyl", rot = A(0, pi / 2, 0)}); for _, s in {-1, 1} do egg("Knob", V(0.5, 0.5, 0.5), w / 2 - 0.75, 4, s * 0.36, T.c) end end
	if q.open then at(x - w / 2 + 0.2, 0, -0.2, 82, function() O = O * CF(w / 2 - 0.1, 0, 0); leaf() end) else at(x, 0, 0.3, 0, leaf) end
	if q.sign then local p = part("DoorSign", V(4.6, 1.2, 0.24), x, h + 1.7, -0.14, WHITE); K.words(p, Enum.NormalId.Back, q.sign, T.b, 460, 120) end
	-- the hall behind it
	part("OutFloor", V(12, 0.4, 9), x, -0.25, 5.4, soft(T.floor, 0.3)); part("OutWall", V(12, 14, 0.5), x, 7, 9.8, soft(T.c, 0.5)); part("OutWain", V(12, 3.4, 0.2), x, 1.7, 9.5, WHITE); for _, s in {-1, 1} do part("OutSide", V(0.5, 14, 9), x + s * 6, 7, 5.4, soft(T.c, 0.6)) end; part("OutCeil", V(12, 0.4, 9), x, 14.1, 5.4, WHITE); at(x, 6.6, 9.4, 0, function() part("Frame", V(3.4, 3, 0.2), 0, 0, 0, T.dark); part("FrameIn", V(2.8, 2.4, 0.26), 0, 0, 0, CREAM); K.motif(0, 0, -0.18, 1.7, T.b) end)
end
function K.words(p, face, str, color, w, h)
	local g = Instance.new("SurfaceGui"); g.Face = face; g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; g.CanvasSize = Vector2.new(w, h); g.LightInfluence = 0.6; g.Parent = p
	local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Size = UDim2.fromScale(0.92, 0.84); l.Position = UDim2.fromScale(0.04, 0.08); l.Text = str; l.TextScaled = true; l.TextColor3 = color; l.Font = Enum.Font.FredokaOne; l.Parent = g
end
local function wall(len, cf, list)
	local base = O; O = O * cf; local H = K.H; local ops = {}
	for _, q in list or {} do if q[2] == "door" then table.insert(ops, {q[1] - (q.w or 5) / 2, q[1] + (q.w or 5) / 2, 0, 8.8, q}) else local w, h = q[3] or 6, q[4] or 5; table.insert(ops, {q[1] - w / 2, q[1] + w / 2, 7.8 - h / 2, 7.8 + h / 2, q}) end end
	table.sort(ops, function(a, b) return a[1] < b[1] end)
	local function fill(x0, x1, y0, y1)
		local w, x = x1 - x0, (x0 + x1) / 2; if w < 0.05 or y1 - y0 < 0.05 then return end
		part("Wall", V(w, y1 - y0, 0.8), x, (y0 + y1) / 2, 0.4, T.wall, SH)
		if y0 == 0 then part("Wain", V(w, 3.6, 0.16), x, 1.8, -0.06, WHITE); part("Rail", V(w, 0.34, 0.34), x, 3.72, -0.12, T.a); part("Base", V(w, 0.6, 0.3), x, 0.3, -0.12, T.dark)
			local n = math.max(1, math.floor(w / 3 + 0.5)); if w > 1.4 then for i = 0, n - 1 do part("Panel", V(w / n - 0.7, 2.3, 0.1), x0 + (i + 0.5) * w / n, 2.05, -0.17, rgb(230, 238, 246)) end end end
		local a, b = math.max(y0, 3.9), math.min(y1, H - 1); if b - a > 0.4 then local n = math.max(1, math.floor(w / 2)); for i = 0, n - 1 do part("Stripe", V(0.7, b - a, 0.06), x0 + (i + 0.5) * w / n, (a + b) / 2, -0.02, T.stripe) end end
	end
	local x = -len / 2; for _, q in ops do fill(x, q[1], 0, H); fill(q[1], q[2], 0, q[3]); fill(q[1], q[2], q[4], H); x = q[2]; if q[5][2] == "door" then door((q[1] + q[2]) / 2, q[5]) else window((q[1] + q[2]) / 2, q[2] - q[1], q[4] - q[3], 7.8) end end; fill(x, len / 2, 0, H)
	part("Crown", V(len, 0.6, 0.6), 0, H - 0.4, -0.24, WHITE); roll("RopeLine", 0.13, len, 0, H - 1.1, -0.12, T.c); O = base
end
function K.shell(w, d, walls, o)   -- w, d in steps of 4
	walls = walls or {}; o = o or {}; W, D = w, d; nth = 0
	part("FloorBase", V(w + 2, 0.5, d + 2), 0, -0.31, 0, WOOD, SH); for i = 0, w / 4 - 1 do for k = 0, d / 4 - 1 do part("Tile", V(4, 0.12, 4), -w / 2 + 2 + i * 4, -0.06, -d / 2 + 2 + k * 4, (i + k) % 2 == 0 and CREAM or T.floor) end end
	wall(w, CF(0, 0, -d / 2), walls.back); wall(w, CF(0, 0, d / 2) * A(0, pi, 0), walls.front); wall(d, CF(w / 2, 0, 0) * A(0, -pi / 2, 0), walls.right); wall(d, CF(-w / 2, 0, 0) * A(0, pi / 2, 0), walls.left)
	part("Ceiling", V(w + 2, 0.5, d + 2), 0, K.H + 0.25, 0, WHITE, SH); local n = math.floor(w / 8); for i = 0, n - 1 do part("Beam", V(0.7, 0.6, d), -w / 2 + (i + 0.5) * w / n, K.H - 0.3, 0, o.beam or WOOD) end
	for _, q in o.lamps or {{0, 0}} do K.lamp(q[1], q[2], q[3]) end
end
function K.lamp(x, d, r) r = r or 1.8; local y = 11.4
	disc("Cord", 0.07, K.H - y, x, y + (K.H - y) / 2, d, INK); disc("Cap", r * 0.36, 0.5, x, y + 0.75, d, T.c); egg("Shade", V(r * 2, r * 1.3, r * 2), x, y + 0.36, d, T.b); disc("ShadeRim", r * 1.02, 0.2, x, y, d, WHITE); egg("Bulb", V(r * 1.1, r * 0.9, r * 1.1), x, y - 0.22, d, rgb(255, 246, 214), {mat = Enum.Material.Neon})
end
-- ===== furniture: (x, d, yaw, colour, ...) =====
function K.chair(x, d, yaw, col, k) k = k or 1; col = col or T.a; at(x, 0, d, yaw, function()   -- seat top at 1.6 * k
	disc("Seat", 1.15 * k, 0.34 * k, 0, 1.43 * k, 0, col, {shadow = true}); for _, a in {-1, 1} do for _, b in {-1, 1} do disc("Leg", 0.14 * k, 1.3 * k, a * 0.7 * k, 0.65 * k, b * 0.7 * k, WOOD2) end end
	part("Back", V(2.2, 1.5, 0.26) * k, 0, 2.75 * k, 1.06 * k, col, SH); egg("BackTop", V(2.2, 0.8, 0.27) * k, 0, 3.5 * k, 1.06 * k, col); for _, s in {-1, 1} do K.motif(0, 2.8 * k, (1.06 + s * 0.12) * k, 0.8 * k, WHITE) end end) end
function K.table(x, d, r, h, col) r, h, col = r or 2.4, h or 2.9, col or T.b; at(x, 0, d, 0, function()
	disc("TableTop", r, 0.24, 0, h - 0.12, 0, WHITE, {shadow = true}); disc("TableRim", r + 0.05, 0.14, 0, h - 0.17, 0, col); disc("Cloth", r - 0.12, 0.6, 0, h - 0.5, 0, col); local n = math.floor(r * 8); for i = 0, n - 1 do local a = i / n * 2 * pi; egg("Scallop", V(0.62, 0.72, 0.16), cos(a) * (r - 0.06), h - 0.62, sin(a) * (r - 0.06), i % 2 == 0 and WHITE or col, {rot = A(0, a + pi / 2, 0)}) end
	disc("TableLeg", 0.34, h - 0.4, 0, (h - 0.4) / 2, 0, WOOD2); disc("TableFoot", r * 0.5, 0.24, 0, 0.13, 0, WOOD2) end) end
function K.pillow(x, y, d, col, tilt, s) s = s or 1.5; egg("Pillow", V(s, s, s * 0.5), x, y, d, col, {rot = A(-0.25, 0, tilt or 0)}); K.motif(x, y, d - s * 0.27, s * 0.5, WHITE, nil, tilt) end
function K.sofa(x, d, yaw, col, w) w, col = w or 8.4, col or T.a; at(x, 0, d, yaw, function()   -- seat top 1.8
	for _, s in {-1, 1} do for _, b in {-1.1, 1.1} do disc("Foot", 0.26, 0.4, s * (w / 2 - 0.7), 0.2, b, WOOD2) end end; part("SofaBase", V(w - 0.6, 0.8, 3.4), 0, 0.75, 0, col, SH)
	local n = w > 6 and 2 or 1; local cw = (w - 2.2) / n; for i = 0, n - 1 do local cx = -(w - 2.2) / 2 + (i + 0.5) * cw; part("Cushion", V(cw - 0.12, 0.66, 2.9), cx, 1.47, -0.2, soft(col, 0.28), SH); roll("CushionFront", 0.33, cw - 0.12, cx, 1.47, -1.65, soft(col, 0.28)); part("BackCushion", V(cw - 0.16, 1.7, 0.8), cx, 2.7, 0.95, soft(col, 0.16)); roll("BackCushionTop", 0.4, cw - 0.16, cx, 3.55, 0.95, soft(col, 0.16)) end
	part("SofaBack", V(w - 1.2, 2.9, 0.9), 0, 2.4, 1.55, col, SH); roll("SofaBackTop", 0.62, w - 1.2, 0, 3.9, 1.55, col); for _, s in {-1, 1} do part("Arm", V(1.1, 2, 3.5), s * (w / 2 - 0.55), 1.4, 0.05, col, SH); roll("ArmRoll", 0.72, 3.7, s * (w / 2 - 0.55), 2.5, 0.05, col, true); part("ArmEnd", V(0.1, 0.9, 0.9), s * (w / 2 - 0.55), 2.5, -1.82, WHITE, {shape = "cyl", rot = A(0, pi / 2, 0)}) end
	K.pillow(-w / 2 + 1.9, 2.55, 0.1, T.b, 0.25); K.pillow(w / 2 - 1.9, 2.55, 0.1, T.c, -0.3) end) end
function K.rug(x, d, r, col) col = col or T.a; disc("Rug", r, 0.06, x, 0.05, d, WHITE); disc("RugIn", r - 0.5, 0.06, x, 0.08, d, col); disc("RugIn2", r - 1.1, 0.06, x, 0.11, d, soft(col, 0.55)); local n = math.floor(r * 3.6) * 2; for i = 0, n - 1 do local a = i / n * 2 * pi; disc("RugFringe", 0.52, 0.05, x + cos(a) * r, i % 2 == 0 and 0.035 or 0.03, d + sin(a) * r, i % 2 == 0 and col or soft(col, 0.6)) end end
function K.tv(x, d, yaw) at(x, 0, d, yaw, function() part("TvBench", V(7, 1.4, 1.9), 0, 1.1, 0, WHITE, SH); part("TvBenchTop", V(7.4, 0.3, 2.2), 0, 1.95, 0, WOOD, SH); for i = -1, 1 do part("Drawer", V(2, 0.95, 0.12), i * 2.2, 1.1, -1, ({T.a, T.c, T.b})[i + 2]); egg("DrawerKnob", V(0.26, 0.26, 0.26), i * 2.2, 1.1, -1.12, WHITE) end; for _, s in {-1, 1} do disc("BenchFoot", 0.24, 0.4, s * 2.9, 0.2, 0, WOOD2) end
	part("TvBody", V(5.4, 3.5, 0.9), 0, 4.1, 0.1, T.dark, SH); for _, s in {-1, 1} do disc("TvSide", 0.45, 3.5, s * 2.7, 4.1, 0.1, T.dark) end; part("Screen", V(4.8, 2.9, 0.1), 0, 4.15, -0.38, rgb(126, 204, 246)); part("ScreenGlint", V(0.5, 2.4, 0.04), -1.6, 4.2, -0.45, rgb(190, 232, 255), {rot = A(0, 0, -0.4)}); K.motif(0.5, 4.1, -0.46, 1.5, WHITE); for _, s in {-1, 1} do part("Antenna", V(0.12, 1.5, 0.12), s * 0.5, 6.5, 0.1, INK, {rot = A(0, 0, -s * 0.5)}); egg("AntennaBall", V(0.4, 0.4, 0.4), s * 0.86, 7.15, 0.1, T.b) end end) end
function K.books(x, y, d, w, seed) local r = Random.new(seed or 1); local c = {T.a, T.b, T.c, T.dark, WHITE, LEAF}; local q = -w / 2; while q < w / 2 - 0.35 do local t, h = r:NextNumber(0.26, 0.44), r:NextNumber(1.05, 1.6); part("Book", V(t - 0.03, h, 1), x + q + t / 2, y + h / 2, d, c[r:NextInteger(1, #c)]); q += t end end
function K.shelf(x, d, yaw, col, w, h) w, h, col = w or 6, h or 8, col or T.c; at(x, 0, d, yaw, function() part("ShelfBack", V(w, h, 0.3), 0, h / 2, 0.75, soft(col, 0.4), SH); for _, s in {-1, 1} do part("ShelfSide", V(0.45, h, 1.7), s * (w / 2 - 0.2), h / 2, 0, col, SH) end; part("ShelfTop", V(w + 0.6, 0.5, 2), 0, h + 0.2, 0, WHITE, SH)
	local n = math.floor(h / 2.2); for i = 0, n - 1 do local y = 0.25 + i * (h / n); part("ShelfBoard", V(w - 0.6, 0.3, 1.6), 0, y, 0, WHITE); if i % 2 == 0 then K.books(-w * 0.13, y + 0.15, 0.1, w * 0.56, i + 3); egg("Ball", V(1, 1, 1), w * 0.3, y + 0.65, -0.1, T.b) else K.books(w * 0.17, y + 0.15, 0.1, w * 0.5, i + 9); disc("Vase", 0.42, 0.8, -w * 0.27, y + 0.55, 0, T.a); for k = -1, 1 do egg("Leaf", V(0.34, 0.95, 0.2), -w * 0.27 + k * 0.25, y + 1.25, 0, LEAF, {rot = A(0, 0, -k * 0.5)}) end end end end) end
function K.picture(x, y, d, yaw, w, h, col, kind) at(x, y, d, yaw, function() part("Frame", V(w, h, 0.24), 0, 0, 0, col or T.dark, SH); part("FrameIn", V(w - 0.6, h - 0.6, 0.3), 0, 0, 0, CREAM); K.motif(0, 0, -0.2, math.min(w, h) * 0.55, T.b, kind) end) end
function K.bunting(x0, x1, y, d) local n = math.floor((x1 - x0) / 1.5); for i = 0, n do local t = i / n; local yy = y - sin(t * pi) * 1.1; local x = x0 + (x1 - x0) * t; egg("BuntingBall", V(0.7, 0.8, 0.3), x, yy - 0.3, d, ({T.a, WHITE, T.b, T.c})[i % 4 + 1]); if i < n then local t2 = (i + 1) / n; local x2, y2 = x0 + (x1 - x0) * t2, y - sin(t2 * pi) * 1.1; local v = V(x2 - x, y2 - yy, 0); part("BuntingLine", V(v.Magnitude, 0.08, 0.08), (x + x2) / 2, (yy + y2) / 2, d, T.dark, {rot = A(0, 0, math.atan2(v.Y, v.X))}) end end end
function K.kitchen(x, d, yaw, w) w = w or 16; at(x, 0, d, yaw, function()   -- counter top 3.7; stove left, sink right
	part("Counter", V(w, 3.4, 2.4), 0, 1.7, 0, WHITE, SH); part("CounterKick", V(w - 0.3, 0.5, 2.5), 0, 0.25, 0, T.dark); part("CounterTop", V(w + 0.6, 0.36, 2.9), 0, 3.58, -0.1, WOOD, SH); local n = math.floor(w / 2.6); local cw = w / n; for i = 0, n - 1 do local cx = -w / 2 + (i + 0.5) * cw; local c = ({T.c, T.b, T.a})[i % 3 + 1]; part("Cupboard", V(cw - 0.35, 2.4, 0.14), cx, 1.85, -1.24, c); K.motif(cx, 1.85, -1.33, 1, WHITE) end
	local sx = -w / 2 + 3.4; part("Stove", V(4.6, 3.5, 2.7), sx, 1.76, -0.12, SILVER, SH); part("OvenDoor", V(3.6, 1.9, 0.14), sx, 1.4, -1.5, T.dark); part("OvenGlass", V(2.6, 1.1, 0.2), sx, 1.4, -1.52, rgb(255, 196, 110)); roll("OvenGrip", 0.13, 3.2, sx, 2.6, -1.66, WHITE); for i = -1, 1 do part("StoveKnob", V(0.2, 0.42, 0.42), sx + i, 3.15, -1.5, T.b, {shape = "cyl", rot = A(0, pi / 2, 0)}) end; part("StoveTop", V(4.8, 0.3, 2.9), sx, 3.66, -0.12, INK)
	for i, q in {{-1.15, T.b}, {1.15, T.c}} do disc("Pot", 0.95, 1.2, sx + q[1], 4.4, 0, q[2], {shadow = true}); disc("PotLid", 1.02, 0.18, sx + q[1], 5.08, 0, WHITE); egg("PotKnob", V(0.36, 0.32, 0.36), sx + q[1], 5.3, 0, INK); for _, s in {-1, 1} do egg("PotEar", V(0.44, 0.22, 0.36), sx + q[1] + s * 1.02, 4.7, 0, INK) end end
	part("Hood", V(4.4, 1.7, 2), sx, 10.5, 0.2, SILVER, SH); part("HoodLip", V(5.2, 0.5, 2.5), sx, 9.5, 0, T.a, SH); part("HoodPipe", V(1.8, 2.6, 1.4), sx, 12.6, 0.4, SILVER)
	local kx = w / 2 - 4; part("Sink", V(3.2, 0.1, 1.7), kx, 3.8, -0.1, SILVER); part("SinkIn", V(2.7, 0.12, 1.3), kx, 3.81, -0.1, rgb(150, 160, 184)); disc("Tap", 0.16, 1.3, kx, 4.4, 0.9, T.c); roll("TapArm", 0.16, 1, kx, 5.05, 0.45, T.c, true); egg("TapTop", V(0.5, 0.5, 0.5), kx, 5.1, 0.9, T.c) end) end
function K.fridge(x, d, yaw, col) col = col or T.b; at(x, 0, d, yaw, function() part("Fridge", V(3.8, 7.4, 2.8), 0, 3.95, 0, col, SH); for _, s in {-1, 1} do disc("FridgeSide", 0.4, 7.4, s * 1.85, 3.95, -1.05, col) end; roll("FridgeTop", 0.5, 3.8, 0, 7.6, -0.9, col); part("FridgeGap", V(3.9, 0.14, 0.1), 0, 5.1, -1.45, T.dark); for _, y in {3.9, 6.2} do disc("FridgeGrip", 0.15, 1.2, 1.35, y, -1.6, WHITE) end; part("Note", V(0.9, 0.9, 0.06), -0.7, 6.3, -1.46, T.c, {rot = A(0, 0, 0.1)}); K.motif(-0.7, 3.6, -1.46, 1, WHITE); for _, s in {-1, 1} do disc("FridgeFoot", 0.24, 0.3, s * 1.4, 0.15, -0.8, INK) end end) end
function K.bed(x, d, yaw, col, w, l) w, l, col = w or 7, l or 9, col or T.b; at(x, 0, d, yaw, function()   -- lying height 2.5; head at the back
	for _, s in {-1, 1} do for _, b in {-1, 1} do disc("BedFoot", 0.34, 0.6, s * (w / 2 - 0.5), 0.3, b * (l / 2 - 0.5), WOOD2) end end; part("BedFrame", V(w, 0.8, l), 0, 0.9, 0, WHITE, SH); part("Mattress", V(w - 0.4, 1.1, l - 0.5), 0, 1.85, 0, CREAM, SH)
	part("Blanket", V(w - 0.1, 0.9, l * 0.62), 0, 2.02, -l * 0.17, col, SH); roll("BlanketFold", 0.36, w - 0.1, 0, 2.36, l * 0.14, WHITE); roll("BlanketEnd", 0.45, w - 0.1, 0, 2.02, -l * 0.48, col); for _, s in {-1, 1} do local n = math.floor(l * 0.62 / 0.9); for i = 0, n - 1 do egg("Frill", V(0.2, 0.9, 0.95), s * (w / 2 - 0.02), 1.5, -l * 0.48 + (i + 0.5) * l * 0.62 / n, i % 2 == 0 and WHITE or col) end end
	for i = 0, 2 do for k = 0, 2 do if (i + k) % 2 == 0 then egg("Dot", V(0.8, 0.08, 0.8), (i - 1) * w * 0.28, 2.47, -l * 0.4 + k * l * 0.2, WHITE) end end end
	part("Headboard", V(w + 0.6, 3.4, 0.7), 0, 2.6, l / 2 + 0.2, T.a, SH); egg("HeadboardTop", V(w + 0.6, 3.2, 0.72), 0, 4.3, l / 2 + 0.2, T.a); K.motif(0, 4.3, l / 2 - 0.2, 1.8, WHITE); for _, s in {-1, 1} do disc("BedPost", 0.36, 4.6, s * (w / 2 + 0.3), 2.3, l / 2 + 0.2, WHITE, {shadow = true}); egg("PostBall", V(1, 1, 1), s * (w / 2 + 0.3), 4.9, l / 2 + 0.2, T.c)
		egg("BedPillow", V(w * 0.42, 1, 1.9), s * w * 0.22, 2.75, l * 0.33, WHITE, {rot = A(-0.3, 0, 0)}) end end) end
function K.nightstand(x, d, yaw, col) col = col or T.c; at(x, 0, d, yaw, function() part("Stand", V(2.2, 2.1, 1.9), 0, 1.3, 0, WHITE, SH); part("StandTop", V(2.6, 0.3, 2.2), 0, 2.45, 0, col, SH); part("StandDrawer", V(1.7, 0.8, 0.12), 0, 1.6, -0.98, col); egg("StandKnob", V(0.26, 0.26, 0.26), 0, 1.6, -1.1, WHITE); for _, s in {-1, 1} do disc("StandFoot", 0.2, 0.3, s * 0.8, 0.15, -0.6, WOOD2) end; disc("LampFoot", 0.5, 0.16, 0, 2.68, 0, WHITE); disc("LampStem", 0.13, 1, 0, 3.2, 0, WHITE); egg("LampShade", V(1.7, 1.3, 1.7), 0, 4, 0, T.b); disc("LampRim", 0.82, 0.14, 0, 3.75, 0, WHITE) end) end
function K.desk(x, d, yaw, col) col = col or T.a; at(x, 0, d, yaw, function() part("DeskTop", V(7, 0.36, 2.8), 0, 3, 0, WHITE, SH); roll("DeskEdge", 0.2, 7, 0, 3, -1.4, col); part("DeskDrawers", V(2, 2.5, 2.3), 2.3, 1.5, 0.1, col, SH); for i = 0, 2 do part("DeskDrawer", V(1.6, 0.62, 0.12), 2.3, 0.75 + i * 0.78, -1.1, soft(col, 0.5)); egg("DeskKnob", V(0.22, 0.22, 0.22), 2.3, 0.75 + i * 0.78, -1.2, WHITE) end; for _, b in {-0.9, 0.9} do disc("DeskLeg", 0.24, 2.8, -3, 1.4, b, WOOD2) end
	part("Laptop", V(1.9, 0.12, 1.3), -0.6, 3.25, -0.2, SILVER); part("LaptopLid", V(1.9, 1.3, 0.12), -0.6, 3.9, 0.55, SILVER, {rot = A(-0.2, 0, 0)}); part("LaptopScreen", V(1.65, 1.05, 0.05), -0.6, 3.9, 0.47, rgb(150, 214, 250), {rot = A(-0.2, 0, 0)}); disc("PenCup", 0.34, 0.7, 1.4, 3.53, 0.5, T.b); for i = -1, 1 do part("Pen", V(0.1, 0.8, 0.1), 1.4 + i * 0.13, 4.1, 0.5, ({T.c, LEAF, T.dark})[i + 2], {rot = A(0, 0, -i * 0.2)}) end; K.books(2.5, 3.18, 0.4, 1.2, 5) end) end
function K.wardrobe(x, d, yaw, col) col = col or T.a; at(x, 0, d, yaw, function() part("Wardrobe", V(6, 8.6, 2.5), 0, 4.7, 0, WHITE, SH); part("WardrobeTop", V(6.6, 0.6, 3), 0, 9.2, 0, col, SH); for _, s in {-1, 1} do part("WardrobeDoor", V(2.7, 7.6, 0.2), s * 1.42, 4.8, -1.3, soft(col, 0.25)); part("WardrobePanel", V(1.9, 2.6, 0.12), s * 1.42, 2.9, -1.42, soft(col, 0.6)); K.motif(s * 1.42, 6.6, -1.45, 1.3, WHITE); disc("WardrobeGrip", 0.14, 1.2, s * 0.32, 4.8, -1.5, T.c); disc("WardrobeFoot", 0.3, 0.45, s * 2.5, 0.22, -0.7, WOOD2) end end) end
function K.beanbag(x, d, yaw, col) col = col or T.c; at(x, 0, d, yaw, function() egg("Bag", V(4.2, 2.2, 4), 0, 1, 0, col, {shadow = true}); egg("BagBack", V(3.6, 3, 2), 0, 2, 1, soft(col, 0.12), {shadow = true, rot = A(-0.3, 0, 0)}); egg("BagSeat", V(2.8, 0.7, 2.4), 0, 1.85, -0.5, soft(col, 0.3)); egg("BagKnot", V(0.6, 0.6, 0.6), 0, 3.5, 1.35, T.b) end) end
function K.plant(x, d, h, col) disc("PlantPot", 1, 1.6, x, 0.8, d, col or T.b, {shadow = true}); disc("PlantRim", 1.12, 0.36, x, 1.6, d, WHITE); h = h or 4.4; for i = 0, 6 do local a = i / 7 * 2 * pi; local r = i % 2 == 0 and 0.75 or 0.4; egg("PlantLeaf", V(0.9, (h - 1.6) * (i % 2 == 0 and 0.85 or 1.1), 0.5), x + cos(a) * r, 1.6 + (h - 1.6) * 0.42, d + sin(a) * r, i % 2 == 0 and LEAF or LEAF:Lerp(WHITE, 0.2), {shadow = true, rot = A(0, a, 0) * A(0, 0, -0.35)}) end end
-- ===== ready rooms =====
function K.home(name, theme, frame)   -- living room (left) and kitchen (right), 44 x 32
	K.start(name, theme, frame); K.shell(44, 32, {back = {{-12, "window", 7, 5}, {15.2, "window", 4, 4}}, left = {{7, "window", 6, 5}}, right = {{0, "door", open = true}}, front = {{12, "window", 7, 5}, {-13, "window", 6, 5}}}, {lamps = {{-11, 2, 2}, {9, 1, 2}, {-1, -9, 1.7}}})
	K.rug(-12, 5, 6); K.sofa(-12, 12.4, 0); K.table(-12, 5, 2, 1.9, T.b); K.lib("HOME_fruitbowl", -12, 1.9, 5, 0.8); K.tv(0, -13.6, 180); K.shelf(-20.6, -3, 90); K.plant(-19.6, 13.6); K.plant(-19.8, -13.6, 5, T.a); K.nightstand(-5.4, 13.4)
	K.kitchen(9.4, 14.2, 0, 17); K.fridge(20, 14.1, 0); K.table(9, 1, 2.6, 2.9, T.a); K.chair(5.2, 1, 90, T.b); K.chair(12.8, 1, -90, T.c); K.lib("BAKERY_cupcake", 8.4, 2.9, 0.6, 0.7); K.lib("SUSHI_a", 9.9, 2.9, 1.4, 0.22)
	K.picture(-1.6, 8.4, 15.7, 0, 3, 3.4); K.picture(-21.7, 9.8, -3, 90, 3.6, 2, T.a); K.bunting(14, 21.4, 12.2, -15.5); K.picture(21.7, 7.6, 10.4, -90, 3, 3.4, T.b); K.picture(21.7, 7.6, -9, -90, 4, 3, T.a); K.plant(20, -13.6); return cur
end
function K.bedroom(name, theme, frame)   -- 32 x 28: bed at the back wall, desk right, wardrobe left
	K.start(name, theme, frame); K.shell(32, 28, {back = {{8.4, "window", 7, 5}}, left = {{-8, "door", open = false}}, right = {{5, "window", 6, 5}}, front = {{0, "window", 7, 5}}}, {lamps = {{0, 0, 2}}, beam = WHITE})
	K.rug(3.6, 0, 5.4); K.bed(-5, 8.8, 0); K.nightstand(0.6, 12.4); K.desk(8.4, 12.2, 0); K.chair(7.2, 9, 180, T.b); K.wardrobe(-14.5, 1.6, 90); K.shelf(14.9, 6.6, -90, T.c, 5, 6.6); K.plant(14, 12); K.sofa(13.6, -5, -90, T.a, 5.6)
	K.picture(-5, 9.6, 13.7, 0, 3.4, 3, T.dark); K.bunting(-15.4, 3, 12.4, 13.4); K.picture(-15.7, 7.4, 9.6, 90, 3, 3.4, T.b); K.beanbag(-12, -10.2, 50); K.plant(13.8, -12); return cur
end
local function store() local s = game.ServerStorage.ShortsKit; local f = s:FindFirstChild("Rooms"); if not f then f = Instance.new("Folder"); f.Name = "Rooms"; f.Parent = s end; return f end
function K.take(name) local m = store():FindFirstChild(name); if m then m.Parent = workspace.World end; return m or workspace.World:FindFirstChild(name) end
function K.put(name) local m = workspace.World:FindFirstChild(name); if m then m.Parent = store() end; return m end
return K
