--!nocheck
-- LowTrees: THE look of every plant.
-- Low-poly layers: every crown and bush is stacked faceted layers with a slanted uneven edge, light on top, dark underneath. Every tree foot has roots that go INTO the ground.
-- The tall pine's layers are the measure. Edit only (CSG); made once per shape, then cloned.
--   L.new(kind, height?, variant?, pal?) -> Model {Trunk, Crown}, pivot = ground level.  L.KINDS; variant 0-2; pal = "pink" for blossom trees
--   L.bush(kind, variant, ground?) -> Model {Bush, Blossoms | PotBody}: Round, Hedge, Flower, Pot      L.daisy(variant, height)
-- SIZES beside a person (5 studs): street tree 19-25, yard 15-21, park 22-30, bush 2-3, daisies 2-2.6.
local V, CF, A, hex = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromHex
local K = require(game.ServerStorage.ShortsKit.CarveKit)
local pi, cos, sin = math.pi, math.cos, math.sin
local L = {KINDS = {"Round", "Tall", "Oak", "Birch", "PineTall", "PineWide"}, IS = {Round = 1, Tall = 1, Oak = 1, Birch = 1, PineTall = 1, PineWide = 1, CherryTree = 1, Daisy = 1, DaisyPatch = 1}}
-- dark, main, light
L.PAL = {leaf = {hex("2f7f3c"), hex("49a043"), hex("76c450")}, fresh = {hex("3f9440"), hex("62b545"), hex("93d455")}, oak = {hex("2b6e38"), hex("3f8c3e"), hex("62aa48")}, pine = {hex("1f6644"), hex("2f8652"), hex("4fa766")},
	bush = {hex("25663a"), hex("3b8a3e"), hex("6cb84c")}, pink = {hex("c9628f"), hex("f08db4"), hex("ffc0d6")}, palm = {hex("338845"), hex("56ad4a"), hex("92d357")}, snow = {hex("c4d6f2"), hex("e6eefb"), hex("fbfdff")},
	bark = {hex("5f3d2a"), hex("7b5238"), hex("94684a")}, birch = {hex("c9c6bd"), hex("e6e3da"), hex("f6f4ee")}, cane = {hex("80604a"), hex("987358"), hex("a98465")}, ring = {hex("5e4535"), hex("6f523f"), hex("7c5d48")}, nut = {hex("4a2f22"), hex("67432f"), hex("835a3f")},
	frond1 = {hex("2a6e3b"), hex("35853f"), hex("479a48")}, frond2 = {hex("37843f"), hex("49a043"), hex("68b84c")}, frond3 = {hex("479944"), hex("66b54a"), hex("8bcf57")}, pot = {hex("a86244"), hex("c47a56"), hex("d8916c")},
	rose = {hex("cf6f8d"), hex("ee94b0"), hex("fbc0d0")}, sun = {hex("d99a2b"), hex("f4c542"), hex("ffe07a")}, cream = {hex("cfc4a8"), hex("f4eee0"), hex("ffffff")}, sky = {hex("3f86c4"), hex("5fb0e6"), hex("a3d8f6")}}
-- five close steps from dark (below) to light (top), a little uneven so a crown looks leafy
local function tone(p, ny, r) local v = math.clamp(ny * 0.8 + 0.05 + r:NextNumber(-0.3, 0.3), -1, 1); v = math.round(v * 2) / 2; return v < 0 and p[2]:Lerp(p[1], -v) or p[2]:Lerp(p[3], v) end
local function knife(p, n, c) local k = K.knife(p, n); n = n.Unit; k.Size = V(40, 40, 40); k.CFrame = CFrame.lookAt(p + n * 20, p + n * 40, math.abs(n.Y) > 0.99 and V(1, 0, 0) or V(0, 1, 0)); k.Color = c; return k end
local function ray(g) return V(cos(g), 0, sin(g)) end

-- a round leafy layer (radius 3), the pine's skirt made into a dome: faceted top, uneven rim, dark underneath
-- lite = 0 a crown's layer, 1 a small layer (bushes), 2 a tiny one (flower hearts, coconuts): fewer faces where nobody can see them
local caps = {}
local RINGS = {[0] = {{10, 34, 1}, {6, 58, 0.98}, {3, 80, 0.97}}, {{8, 34, 1}, {5, 62, 0.98}}, {{6, 38, 1}, {1, 90, 0.8}}}
local function cap(pal, s, lift, lite)
	local id = pal .. s .. lift .. lite; if caps[id] then return caps[id] end; local r, p, cuts = Random.new(s * 53 + 9), L.PAL[pal], {}
	for _, q in RINGS[lite] do local e = math.rad(q[2]); local a0 = r:NextNumber(0, 6)
		for i = 0, q[1] - 1 do local o = ray(a0 + i / q[1] * 2 * pi + r:NextNumber(-0.1, 0.1)); local n = o * cos(e) + V(0, sin(e), 0); local at = V(o.X * cos(e) * 3, sin(e) * 2.5, o.Z * cos(e) * 3) * q[3] * r:NextNumber(0.94, 1.04); table.insert(cuts, knife(at, V(n.X / 3, n.Y / 2.5, n.Z / 3), tone(p, sin(e) * 1.1 - 0.35 + lift, r))) end end
	local under = lite == 0 and 6 or lite == 1 and 5 or 0; if under == 0 then table.insert(cuts, knife(V(0, -0.2, 0), V(0, -1, 0), p[1])) end
	for i = 0, under - 1 do local o = ray(i / under * 2 * pi + s); table.insert(cuts, knife(V(0, -0.35, 0) + o * 1.9, V(0, -1, 0) + o * r:NextNumber(0.25, 0.6), p[1])) end
	local u = K.carve(K.box(V(8, 8, 8), CF(), p[2]), cuts); u.UsePartColor = false; caps[id] = u; return u
end
-- a layer set down at c: rad = its radius, tall = its height against that (1 = as made)
local function layer(t, pal, s, lift, c, rad, tall, turn, lite) local b = cap(pal, s % 3, lift, lite or 0); local z = V(rad, rad * (tall or 1), rad) / 3; local p = b:Clone(); p.Size = b.Size * z; p.CFrame = CF(c) * A(0, turn or 0, 0) * CF(b.Position * z); table.insert(t, p) end

-- variant 0 = as drawn; in the others the clumps move and grow a little. Every clump = three layers
local shape, tint = 0, nil
local function clumps(pal, first, list)
	pal = tint or pal; local t, r = {}, Random.new(first * 31 + shape * 7 + 1)
	for i, q in list do local c, rad = V(q[1], q[2], q[3]), q[4]; if shape > 0 then rad *= r:NextNumber(0.88, 1.14); if i > 1 then c += V(r:NextNumber(-1, 1), r:NextNumber(-0.9, 0.9), r:NextNumber(-1, 1)) end end
		for k, h in {{-0.34, 1, -0.2}, {0.1, 0.86, 0.05}, {0.5, 0.62, 0.4}} do layer(t, pal, i + k + first, h[3], c + V(0, rad * h[1], 0), rad * h[2], 1, (i * 2 + k) * 1.3) end end
	return t
end
-- a tapered, faceted trunk or branch from a to b
local function limb(t, a, b, ra, rb, pal, seed, n)
	n = n or 6; pal = L.PAL[pal]; local r = Random.new(seed); local h = (b - a).Magnitude; local w = math.max(ra, rb) * 2.6; local cuts = {}
	for i = 0, n - 1 do local o = ray(i / n * 2 * pi + r:NextNumber(-0.12, 0.12)); table.insert(cuts, knife(o * (ra + rb) / 2, o * h + V(0, ra - rb, 0), pal[r:NextInteger(1, 3)])) end
	local u = K.carve(K.box(V(w, h, w), CF(), pal[2]), cuts); u.UsePartColor = false
	local up = (b - a).Unit; local x = up:Cross(math.abs(up.Z) > 0.9 and V(1, 0, 0) or V(0, 0, 1)).Unit; u.CFrame = CFrame.fromMatrix((a + b) / 2, x, up, x:Cross(up)) * u.CFrame; table.insert(t, u)
end
-- THE FOOT:
-- the trunk flares out in two steps, then long roots flow out of it, bend at a knee and run along the ground to a thin tip that dives in
local function roots(t, r, pal, seed, n, high)
	local q = Random.new(seed * 3 + 2)
	for i = 0, n - 1 do local g = i / n * 2 * pi + seed + q:NextNumber(-0.3, 0.3); local bend = g + q:NextNumber(-0.35, 0.35); local o, o2 = ray(g), ray(bend); local far, z = r * q:NextNumber(2.7, 3.5), q:NextNumber(0.85, 1.15)
		local start, knee = o * r * 0.72 + V(0, r * high * q:NextNumber(0.9, 1.2), 0), o * r * 1.75 + V(0, r * 0.2, 0); local tip = knee + o2 * (far - r * 1.75) - V(0, r * 0.42, 0)
		limb(t, start, knee, r * 0.5 * z, r * 0.31 * z, pal, seed + i + 20, 6); limb(t, knee - (tip - knee).Unit * r * 0.12, tip, r * 0.33 * z, r * 0.07, pal, seed + i + 40, 6) end
end
local function foot(t, r, pal, seed, n, reach)
	reach = reach or 1; limb(t, V(0, r * 0.75, 0), V(0, r * 1.9 * reach, 0), r * 1.26, r * 0.72, pal, seed, 7); limb(t, V(0, -0.7, 0), V(0, r * 0.8, 0), r * 1.75, r * 1.22, pal, seed, 7)
	roots(t, r, pal, seed, n or 5, 1.15)
end
-- one layer of a pine: wide at the bottom, uneven rim, dark underneath
local function skirt(t, y, h, rb, rt, seed)
	local pal, r, n, cuts = L.PAL.pine, Random.new(seed), 9, {}
	for i = 0, n - 1 do local o = ray(i / n * 2 * pi + seed * 0.7 + r:NextNumber(-0.12, 0.12)); table.insert(cuts, knife(o * (rb + rt) / 2 * r:NextNumber(0.93, 1.06) + V(0, h / 2, 0), o * h + V(0, rb - rt + r:NextNumber(-0.1, 0.1) * h, 0), pal[r:NextNumber() < 0.3 and 3 or 2])) end
	for i = 0, 4 do local o = ray(i / 5 * 2 * pi + seed); table.insert(cuts, knife(V(0, h * 0.16, 0) + o * rb * 0.55, V(0, -1, 0) + o * 0.32 * r:NextNumber(0.7, 1.2), pal[1])) end
	local u = K.carve(K.box(V(rb * 2.6, h, rb * 2.6), CF(0, h / 2, 0), pal[2]), cuts); u.UsePartColor = false; u.CFrame = CF(0, y, 0) * u.CFrame; table.insert(t, u)
end
-- one piece of a long leaf or petal, from a to b: a ridge along the middle, one side lighter, dark below. wa, wb = half widths, up = its upper side
local function blade(t, a, b, wa, wb, pal, up, fat)
	pal = L.PAL[pal]; fat = fat or 0.35; local h = (b - a).Magnitude; local y = (b - a).Unit; local x = y:Cross(up or V(0, 1, 0)); if x.Magnitude < 0.1 then x = y:Cross(V(1, 0, 0)) end; x = x.Unit; local z = x:Cross(y); local m = (wa + wb) / 2
	local cuts = {knife(V(0, 0, 0), V(0, 0, -1), pal[1])}
	for _, s in {-1, 1} do local side, ridge = V(s * wa, -h / 2, 0), V(0, -h / 2, wa * fat); local tip = V(s * wb, h / 2, 0); local n = (ridge - side):Cross(tip - side); if n.Z < 0 then n = -n end; if n.Magnitude < 1e-4 then side = V(0, -h / 2, 0); n = (ridge - V(s * m, 0, 0)):Cross(V(0, h, 0)); if n.Z < 0 then n = -n end end; table.insert(cuts, knife(tip, n, s < 0 and pal[3] or pal[2])) end
	local w = math.max(wa, wb); local u = K.carve(K.box(V(w * 2.2, h, w * fat * 2.4), CF(), pal[2]), cuts); u.UsePartColor = false; u.CFrame = CFrame.fromMatrix((a + b) / 2, x, y, z) * u.CFrame; table.insert(t, u)
end

local MAKE = {}
function MAKE.Round() local w = {}; limb(w, V(0, -0.5, 0), V(0, 7, 0), 1.25, 0.85, "bark", 1); foot(w, 1.22, "bark", 1); limb(w, V(0, 6.2, 0), V(-3.2, 11.5, 0.4), 0.8, 0.45, "bark", 2); limb(w, V(0, 6.2, 0), V(3, 11.8, -0.6), 0.8, 0.45, "bark", 3)
	return w, clumps("leaf", 0, {{0, 15.5, 0, 5.6}, {-4.6, 13, 1, 4}, {4.7, 13.6, -1, 4.2}, {0.6, 12.8, 4.2, 3.8}, {-0.6, 13, -4.4, 3.8}, {-2, 19, -0.6, 3.8}, {2.6, 18.4, 1.2, 3.6}}) end
function MAKE.Tall() local w = {}; limb(w, V(0, -0.5, 0), V(0, 12, 0), 1.1, 0.6, "bark", 4); foot(w, 1.1, "bark", 2)
	return w, clumps("fresh", 1, {{0, 11.5, 0, 4.2}, {-2.4, 14.5, 1, 3.8}, {2.4, 15.3, -0.8, 3.8}, {0.3, 18.5, 0.6, 4.2}, {-1.4, 21.8, -0.6, 3.3}, {1.2, 23.6, 0.4, 2.8}}) end
function MAKE.Oak() local w = {}; limb(w, V(0, -0.5, 0), V(0, 8, 0), 2.1, 1.4, "bark", 5, 7); foot(w, 2, "bark", 3, 6, 1.4); limb(w, V(0, 7, 0), V(-5, 12.5, 0), 1.1, 0.6, "bark", 12); limb(w, V(0, 7, 0), V(5, 13, 1), 1.1, 0.6, "bark", 13)
	return w, clumps("oak", 2, {{0, 17, 0, 7}, {-6.4, 14.5, 0.8, 4.9}, {6.4, 15, -0.6, 5}, {1, 14.2, 5.6, 4.7}, {-1, 14.4, -5.8, 4.7}, {-3.8, 20.6, 1.4, 4.6}, {3.8, 20.8, -1, 4.7}, {0, 23.4, 0.4, 4}}) end
function MAKE.Birch() local w = {}; limb(w, V(0, -0.5, 0), V(0.4, 17, 0), 0.95, 0.5, "birch", 14); foot(w, 0.92, "birch", 4)
	for i = 0, 5 do local g = i * 2.4 + 0.5; local y = 2.6 + i * 1.5; local r = 0.92 - 0.45 * y / 17; table.insert(w, K.box(V(1.15 - i * 0.07, 0.42, 0.5), CF(0.4 * y / 17 + cos(g) * r * 0.8, y, sin(g) * r * 0.8) * A(0, -g + pi / 2, 0), hex("4a4540"))) end
	return w, clumps("fresh", 2, {{0.4, 18.6, 0, 3.9}, {-2.8, 15.6, 0.8, 3.2}, {3.2, 16, -0.4, 3.2}, {0.6, 14.4, 2.6, 2.8}, {0, 14.8, -2.8, 2.8}, {1, 22, 0.2, 2.8}}) end
function MAKE.PineTall() local w, c = {}, {}; limb(w, V(0, -0.5, 0), V(0, 5, 0), 1.2, 1, "bark", 15); foot(w, 1.15, "bark", 5); for i = 0, 6 do local k = 1 - i / 7.6; skirt(c, 3.6 + i * 3.25 - i * i * 0.06, 4.6 - i * 0.12, 6.2 * k + 0.5, i == 6 and 0.05 or 2.3 * k, i + 1) end; return w, c end
function MAKE.PineWide() local w, c = {}, {}; limb(w, V(0, -0.5, 0), V(0, 4, 0), 1.4, 1.2, "bark", 16); foot(w, 1.35, "bark", 6); for i = 0, 5 do local k = 1 - i / 6.6; skirt(c, 2.9 + i * 3 - i * i * 0.06, 4.4 - i * 0.12, 7.4 * k + 0.5, i == 5 and 0.05 or 2.7 * k, i + 1) end; return w, c end
local cache = {}
-- PITFALL: a joined part keeps the Position and turn of its FIRST piece, not its real middle (a 25-stud pine measured 39). So: join once, measure where the shape really is
-- (a speck 500 studs away makes Size show the near corner), then join again with an upright speck in the true middle as first piece
local function whole(list, name, at, color, shadow)
	local function speck(p) return K.box(V(0.05, 0.05, 0.05), CF(p), color) end; table.insert(list, 1, speck(at)); local u = K.join(list); local size = u.Size; local far = V(500, 500, 500)
	local near = far + V(0.025, 0.025, 0.025) - K.join({speck(at), u:Clone(), speck(far)}).Size; u = K.finish(K.join({speck(near + size / 2), u}), name, true, 0); u.Reflectance = 0; u.CastShadow = shadow ~= false; u.RenderFidelity = Enum.RenderFidelity.Automatic; return u end
local function mid(list) return list[1].Position end
-- PALMS: thick at the foot, thinner all the way up, NO spreading roots, a full head (never a bald trunk end), coconuts tucked under it.
-- One smooth trunk with thin dark rings; the head is HEAD below.
-- Four shapes: 0 leaning, 1 straighter, 2 short and stout, 3 two trunks
local function nut(t, c, rad) local p = L.PAL.nut; local cuts = {}; for i = 0, 13 do local y = 1 - (i + 0.5) / 14 * 2; local o = ray(i * 2.39996) * math.sqrt(1 - y * y) + V(0, y, 0); table.insert(cuts, knife(c + o * rad, o, y > 0.4 and p[3] or y < -0.3 and p[1] or p[2])) end; local u = K.carve(K.box(V(3, 3, 3) * rad, CF(c), p[2]), cuts); u.UsePartColor = false; table.insert(t, u) end
-- a straight piece of trunk whose sides line up with the next piece (limb turns every piece at random, which looks like patchwork)
local SIDE = {2, 3, 3, 2, 2, 1, 1, 2}
local function stalk(t, a, b, ra, rb, pal)
	pal = L.PAL[pal]; local h = (b - a).Magnitude; local w = math.max(ra, rb) * 2.6; local cuts = {}
	for i = 0, 7 do local o = ray((i + 0.5) / 8 * 2 * pi); table.insert(cuts, knife(o * (ra + rb) / 2, o * h + V(0, ra - rb, 0), pal[SIDE[i + 1]])) end
	local u = K.carve(K.box(V(w, h, w), CF(), pal[2]), cuts); u.UsePartColor = false; local up = (b - a).Unit; local x = up:Cross(V(0, 0, 1)).Unit; u.CFrame = CFrame.fromMatrix((a + b) / 2, x, up, x:Cross(up)) * u.CFrame; table.insert(t, u)
end
function L.new(kind, height, variant, pal)
	local v = kind:find("Pine") and 0 or (variant or 0) % 3; local id = kind .. v .. (pal or "")
	assert(L.IS[kind] and MAKE[kind], "LowTrees: no kind " .. tostring(kind))
	if not cache[id] then shape, tint = v, pal; local m = Instance.new("Model"); m.Name = kind; local w, c = MAKE[kind]()
		for name, list in {Trunk = w, Crown = c} do whole(list, name, mid(list), list[1].Color).Parent = m end; tint = nil
		m.PrimaryPart = nil; m.WorldPivot = CF(); m:SetAttribute("H", m.Crown.Position.Y + m.Crown.Size.Y / 2); cache[id] = m end
	local m = cache[id]:Clone(); if height then m:ScaleTo(height / m:GetAttribute("H")) end; m:SetAttribute("Ours", true); m:SetAttribute("Look", 5); return m
end

-- BUSHES: the crown's layers standing on the ground, the lowest one dark and pressed into it. {x, z, radius, height}
local BUSH = {
	Round = {{0, 0, 1.5, 2.75}, {-1.35, 0.3, 1.15, 1.8}, {1.4, -0.2, 1.2, 2.1}, {0.35, 1.05, 1.05, 1.5}, {-0.3, -1.1, 1.1, 1.6}},
	Hedge = {{-3.3, 0.1, 1.35, 2.5}, {-1.1, -0.1, 1.4, 2.95}, {1.05, 0.1, 1.35, 2.55}, {3.2, -0.05, 1.4, 2.8}, {-2.2, 0.65, 1, 1.6}, {0, 0.7, 1.05, 1.75}, {2.2, 0.65, 1, 1.55}, {-2.2, -0.65, 1, 1.6}, {0, -0.7, 1.05, 1.7}, {2.2, -0.65, 1, 1.75}},
	Pot = {{0, 0, 1.15, 1.9}, {-0.55, 0.3, 0.8, 1.15}, {0.6, -0.2, 0.8, 1.3}},
}
BUSH.Flower = BUSH.Round
-- a simple flower: six petals round a middle, looking along n
local function bloom(f, top, n, pal, z, i, heart)
	n = n.Unit; local sx = n:Cross(math.abs(n.Z) > 0.9 and V(1, 0, 0) or V(0, 0, 1)).Unit; local sz = sx:Cross(n)
	for k = 0, 5 do local a = k / 6 * 2 * pi + i; local d = sx * cos(a) + sz * sin(a); blade(f, top + d * 0.08 * z, top + (d * 0.62 + n * 0.05) * z, 0.12 * z, 0.24 * z, pal, n, 0.35) end
	layer(f, heart, i, 0.2, top + n * 0.05 * z, 0.21 * z, 1, i, 2)
end
function L.bush(kind, v, ground)
	local id = "bush" .. kind .. v .. (ground == "snow" and "snow" or ""); if cache[id] then return cache[id]:Clone() end
	local body, rest, r = {}, {}, Random.new(v * 17 + #kind); local y0 = kind == "Pot" and 1.6 or 0; local domes = {}
	for i, q in BUSH[kind] do local k = v == 0 and 1 or r:NextNumber(0.9, 1.12); local c, rad, h = V(q[1] * (v == 1 and -1 or 1), y0, q[2]), q[3] * (v == 0 and 1 or r:NextNumber(0.94, 1.06)), q[4] * k; table.insert(domes, {c, rad, h})
		-- layer height as made = 0.83 of its radius; the lowest layer's rim goes 0.15 into the ground
		for n, z in {{-0.02, 1, 0.56, -0.9}, {0.33, 0.8, 0.54, -0.1}, {0.64, 0.52, 0.38, 0.45}} do layer(body, n == 3 and ground == "snow" and "snow" or "bush", i + n + v, z[4], c + V(0, z[1] * h - (n == 1 and 0.12 or 0), 0), rad * z[2], z[3] * h / (rad * z[2]) / 0.83 * 0.92, i * 2 + n * 1.3, 1) end end
	if kind == "Pot" then limb(rest, V(0, 0, 0), V(0, 1.35, 0), 0.72, 1, "pot", 3, 9); limb(rest, V(0, 1.25, 0), V(0, 1.75, 0), 1.18, 1.18, "pot", 5, 9) end
	if kind == "Flower" then local pal = ({"rose", "sun", "cream"})[v + 1]   -- a few round blossoms, two layers each
		for i, q in {{1, 0.3, 0.7}, {1, 3.4, 0.7}, {2, 2.6, 0.5}, {2, 4.4, 0.7}, {3, 0.2, 0.55}, {3, 5.3, 0.75}, {4, 1.4, 0.5}, {5, 4.9, 0.5}} do local d = domes[q[1]]; local e = q[3]; local o = ray(q[2]) * math.sqrt(1 - e * e); local p = d[1] + V(o.X * d[2] * 0.95, e * d[3] * 0.98, o.Z * d[2] * 0.95); bloom(rest, p + (o + V(0, 0.8, 0)).Unit * 0.12, o + V(0, 0.8, 0), pal, 0.8, i, pal == "sun" and "bark" or "sun") end end
	local m = Instance.new("Model"); m.Name = kind; whole(body, "Bush", domes[1][1] + V(0, 0.4, 0), L.PAL.bush[2]).Parent = m
	if #rest > 0 then whole(rest, kind == "Pot" and "PotBody" or "Blossoms", kind == "Pot" and V(0, 0.7, 0) or mid(rest), rest[1].Color, kind == "Pot").Parent = m end
	m.PrimaryPart = nil; m.WorldPivot = CF(); m:SetAttribute("Len", m.Bush.Size.X); m:SetAttribute("Look", 5); cache[id] = m; return m:Clone()
end
-- garden flowers, knee to waist high: three stems out of one tuft, big simple blooms. variant: 0 yellow, 1 blue, 2 pink
function L.daisy(variant, height)
	local v = (variant or 0) % 3; local id = "Daisy" .. v
	if not cache[id] then local g, f, r = {}, {}, Random.new(v + 3); local pal = ({"sun", "sky", "rose"})[v + 1]
		for i = 0, 5 do local o = ray(i / 6 * 2 * pi + v); local a = o * 0.1 + V(0, -0.25, 0); local b = o * 0.75 + V(0, 0.55, 0); blade(g, a, b, 0.14, 0.3, "bush", V(0, 1, 0), 0.4); blade(g, b - (b - a).Unit * 0.05, o * 1.35 + V(0, 0.28, 0), 0.3, 0.02, "bush", V(0, 1, 0), 0.4) end
		for i, q in {{0.2, 2.45, 0.1}, {2.3, 1.75, 0.5}, {4.3, 2.05, 0.45}} do local o = ray(q[1] + v * 0.8); local top = o * q[3] * 1.5 + V(0, q[2], 0); limb(g, V(0, -0.3, 0) + o * 0.1, top, 0.1, 0.08, "bush", i, 5) bloom(f, top, V(0, 1, 0) + o * 0.45, pal, 1, i, v == 0 and "bark" or "sun") end
		local m = Instance.new("Model"); m.Name = "Daisy"; whole(g, "Leaves", V(0, 0.1, 0), L.PAL.bush[2]).Parent = m; whole(f, "Blooms", mid(f), f[1].Color).Parent = m; m.PrimaryPart = nil; m.WorldPivot = CF(); m:SetAttribute("H", 2.6); cache[id] = m end
	local m = cache[id]:Clone(); if height then m:ScaleTo(height / 2.6) end; m:SetAttribute("Ours", true); m:SetAttribute("Look", 5); return m
end
return L
