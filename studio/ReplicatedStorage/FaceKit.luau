-- FaceKit: cartoony classic faces drawn from shapes into EditableImages (no uploads).
-- FK.apply(rig, expr, opts) puts the face on rig.Head ("face" Decal).  opts: teeth "gap"|"none"|"full", girl bool,
-- old bool (wrinkles, gray brows, drawn mustache), freckles bool, brow Color3, look {dx,dy}.
-- Expressions: grin happy smile hate sneaky shocked scream angry sad cry worried promise talk gummy sip chomp smug stare
local FK = {}
local AS = game:GetService("AssetService")
local N = 256
local sqrt, abs, max, min, cos, sin, atan2, pi, rad = math.sqrt, math.abs, math.max, math.min, math.cos, math.sin, math.atan2, math.pi, math.rad
local INK = Color3.fromRGB(38, 26, 38)
local MOUTH = Color3.fromRGB(120, 24, 48)
local TONGUE = Color3.fromRGB(255, 112, 140)
local GUM = Color3.fromRGB(255, 140, 165)
local TOOTH = Color3.fromRGB(255, 255, 250)
local BLUSH = Color3.fromRGB(255, 120, 150)
local TEAR = Color3.fromRGB(120, 200, 255)

local function rotp(dx, dy, r) if not r or r == 0 then return dx, dy end local c, s = cos(r), sin(r) return dx * c + dy * s, -dx * s + dy * c end
local SD = {}
function SD.ellipse(px, py, s)
	local dx, dy = rotp(px - s.x, py - s.y, s.rot)
	local k = sqrt((dx / s.rx) ^ 2 + (dy / s.ry) ^ 2)
	return (k - 1) * min(s.rx, s.ry)
end
function SD.rect(px, py, s)
	local dx, dy = rotp(px - s.x, py - s.y, s.rot)
	local r = s.r or 0
	local qx, qy = abs(dx) - s.w / 2 + r, abs(dy) - s.h / 2 + r
	local ox, oy = max(qx, 0), max(qy, 0)
	return sqrt(ox * ox + oy * oy) + min(max(qx, qy), 0) - r
end
function SD.arc(px, py, s) -- stroke along an elliptical arc (sy squash), angles a0..a1 (y down), width w
	local dx, dy = px - s.x, (py - s.y) / (s.sy or 1)
	local a = atan2(dy, dx)
	local a0, a1 = s.a0, s.a1
	local function inRange(t) while t < a0 do t += 2 * pi end return t <= a1 end
	local d
	if inRange(a) then d = abs(sqrt(dx * dx + dy * dy) - s.r)
	else
		local e0x, e0y = s.r * cos(a0), s.r * sin(a0)
		local e1x, e1y = s.r * cos(a1), s.r * sin(a1)
		d = min(sqrt((dx - e0x) ^ 2 + (dy - e0y) ^ 2), sqrt((dx - e1x) ^ 2 + (dy - e1y) ^ 2))
	end
	return d * min(1, (s.sy or 1)) - s.w / 2
end
local function bbox(s)
	local m = 3
	if s.t == "ellipse" then local r = max(s.rx, s.ry) return s.x - r - m, s.y - r - m, s.x + r + m, s.y + r + m end
	if s.t == "rect" then local r = sqrt(s.w * s.w + s.h * s.h) / 2 return s.x - r - m, s.y - r - m, s.x + r + m, s.y + r + m end
	local r = s.r + s.w
	local sy = s.sy or 1
	return s.x - r - m, s.y - r * sy - m, s.x + r + m, s.y + r * sy + m
end
FK.ZOOM = 1.22
local function cov(s, px, py)
	local d = SD[s.t](px, py, s)
	return min(1, max(0, 0.5 - d * FK.ZOOM / 1.2))
end

local function paint(shapes)
	local buf = buffer.create(N * N * 4)
	for _, s in ipairs(shapes) do
		local x0, y0, x1, y1 = bbox(s)
		if s.clip then
			local cx0, cy0, cx1, cy1 = bbox(s.clip)
			x0, y0, x1, y1 = max(x0, cx0), max(y0, cy0), min(x1, cx1), min(y1, cy1)
		end
		local Z = FK.ZOOM
		x0, y0, x1, y1 = 128 + (x0 - 128) * Z, 128 + (y0 - 128) * Z, 128 + (x1 - 128) * Z, 128 + (y1 - 128) * Z
		x0, y0 = max(0, math.floor(x0)), max(0, math.floor(y0))
		x1, y1 = min(N - 1, math.ceil(x1)), min(N - 1, math.ceil(y1))
		local cr, cg, cb = s.c.R * 255, s.c.G * 255, s.c.B * 255
		local alpha = s.a or 1
		for y = y0, y1 do
			for x = x0, x1 do
				local px, py = 128 + (x + 0.5 - 128) / Z, 128 + (y + 0.5 - 128) / Z
				local a = cov(s, px, py)
				if a > 0 and s.clip then a = min(a, cov(s.clip, px, py)) end
				if a > 0 and s.clip2 then a = min(a, cov(s.clip2, px, py)) end
				if a > 0 then
					a *= alpha
					local o = (y * N + x) * 4
					local da = buffer.readu8(buf, o + 3) / 255
					local oa = a + da * (1 - a)
					local function mix(i, c) return math.floor((c * a + buffer.readu8(buf, o + i) * da * (1 - a)) / oa + 0.5) end
					buffer.writeu8(buf, o, mix(0, cr)); buffer.writeu8(buf, o + 1, mix(1, cg)); buffer.writeu8(buf, o + 2, mix(2, cb))
					buffer.writeu8(buf, o + 3, math.floor(oa * 255 + 0.5))
				end
			end
		end
	end
	return buf
end

-- ---------- face parts ----------
local function E(x, y, rx, ry, c, rot, extra) local s = { t = "ellipse", x = x, y = y, rx = rx, ry = ry, c = c, rot = rot } if extra then for k, v in pairs(extra) do s[k] = v end end return s end
local function R(x, y, w, h, c, r, rot, extra) local s = { t = "rect", x = x, y = y, w = w, h = h, c = c, r = r, rot = rot } if extra then for k, v in pairs(extra) do s[k] = v end end return s end
local function A(x, y, r, a0, a1, w, c, sy) return { t = "arc", x = x, y = y, r = r, a0 = a0, a1 = a1, w = w, c = c, sy = sy } end
local EX, EY = 36, 104 -- eye offset from center, eye y

local function eyeOpen(L, o, sx, sy, pr, look)
	local cx = 128 + (L and -EX or EX)
	local rx, ry = 20 * sx, 26 * sy
	local dx, dy = (look and look[1] or 0) * 6, (look and look[2] or 0) * 6
	table.insert(L and o.L or o.R, true)
	local t = o.list
	table.insert(t, E(cx, EY, rx + 4, ry + 4, INK))
	table.insert(t, E(cx, EY, rx, ry, Color3.new(1, 1, 1)))
	table.insert(t, E(cx + dx, EY + 4 * sy + dy, 12 * pr, 15 * pr, INK))
	table.insert(t, E(cx + dx + 4 * pr, EY - 1 + dy, 4.5 * pr, 4.5 * pr, Color3.new(1, 1, 1)))
	if o.girl then -- lashes
		local sd = L and -1 or 1
		table.insert(t, R(cx + sd * (rx + 2), EY - ry * 0.55, 10, 4, INK, 2, sd * rad(-30)))
		table.insert(t, R(cx + sd * (rx - 4), EY - ry - 1, 9, 4, INK, 2, sd * rad(-55)))
	end
end
local function eyeLid(L, o, lidY) -- open eye with a lid covering above lidY (half-closed / smug)
	local cx = 128 + (L and -EX or EX)
	local t = o.list
	local clip = R(cx, EY + 40 + lidY, 60, 80, INK)
	table.insert(t, E(cx, EY, 24, 30, INK, nil, { clip = clip }))
	table.insert(t, E(cx, EY, 20, 26, Color3.new(1, 1, 1), nil, { clip = clip }))
	table.insert(t, E(cx + (L and 3 or 3), EY + 8, 12, 14, INK, nil, { clip = clip }))
	table.insert(t, R(cx, EY + lidY, 50, 6, INK, 3))
end
local function eyeHappy(L, o) local cx = 128 + (L and -EX or EX) table.insert(o.list, A(cx, EY + 10, 18, -pi + 0.35, -0.35, 7, INK)) end
local function eyeSqueeze(L, o)
	local cx = 128 + (L and -EX or EX)
	local sd = L and 1 or -1
	table.insert(o.list, R(cx, EY - 8, 30, 7, INK, 3.5, sd * rad(25)))
	table.insert(o.list, R(cx, EY + 8, 30, 7, INK, 3.5, sd * rad(-25)))
end
local function brows(o, ang, y, thick)
	local c = o.brow or INK
	for _, L in ipairs({ true, false }) do
		local sd = L and -1 or 1
		local w = o.old and 40 or 34
		table.insert(o.list, R(128 + sd * EX, y, w, thick or (o.old and 11 or 8), c, 4, sd * rad(-ang)))
	end
end
local function blush(o, a) for _, sd in ipairs({ -1, 1 }) do table.insert(o.list, E(128 + sd * 62, 140, 16, 9, BLUSH, nil, { a = a or 0.45 })) end end
local function freckles(o) if not o.freckles then return end for _, sd in ipairs({ -1, 1 }) do for i, p in ipairs({ { 52, 132 }, { 60, 140 }, { 46, 142 } }) do table.insert(o.list, E(128 + sd * p[1], p[2], 2.6, 2.6, Color3.fromRGB(190, 110, 80), nil, { a = 0.8 })) end end end
local function wrinkles(o)
	if not o.old then return end
	for _, sd in ipairs({ -1, 1 }) do
		table.insert(o.list, A(128 + sd * (EX + 28), EY, 10, sd < 0 and 2.2 or -0.9, sd < 0 and 3.5 or 0.9, 3, INK))
		table.insert(o.list, A(128 + sd * EX, EY + 30, 14, 0.5, 2.6, 3, Color3.fromRGB(150, 110, 100)))
	end
	table.insert(o.list, A(128, 70, 40, -2.2, -0.9, 3, Color3.fromRGB(170, 120, 110)))
end
local function mustache(o, y)
	if not (o.old or o.stache) then return end
	local g = o.stacheColor or Color3.fromRGB(150, 150, 160)
	for _, sd in ipairs({ -1, 1 }) do
		table.insert(o.list, E(128 + sd * 22, y, 30, 13, INK, sd * rad(-14)))
		table.insert(o.list, E(128 + sd * 22, y, 27, 10, g, sd * rad(-14)))
		table.insert(o.list, E(128 + sd * 42, y + 6, 10, 7, g, sd * rad(-35)))
	end
end
-- open D mouth with teeth state
local function mouthD(o, cy, rx, ry, tongueUp)
	local clipTop = R(128, cy + 60, 200, 120, INK)
	local t = o.list
	local outer = E(128, cy, rx + 5, ry + 5, INK, nil, { clip = R(128, cy + 60 - 5, 200, 120, INK) })
	table.insert(t, outer)
	local inner = E(128, cy, rx, ry, MOUTH)
	inner.clip = clipTop
	table.insert(t, inner)
	local m = E(128, cy, rx, ry, MOUTH)
	table.insert(t, E(128, cy + ry * 0.85, rx * 0.55, ry * 0.45, TONGUE, nil, { clip = m, clip2 = clipTop }))
	local teeth = o.teeth or "full"
	if teeth == "none" then
		table.insert(t, R(128, cy + 4, rx * 2, 9, GUM, 3, nil, { clip = m, clip2 = clipTop }))
	else
		table.insert(t, R(128, cy + 8, rx * 2, 16, TOOTH, 2, nil, { clip = m, clip2 = clipTop }))
		if teeth == "gap" then
			table.insert(t, R(128, cy + 9, 9, 18, MOUTH, 2, nil, { clip = m, clip2 = clipTop }))
		else
			for i = -3, 3 do table.insert(t, R(128 + i * 13, cy + 9, 1.5, 15, Color3.fromRGB(205, 205, 215), 0, nil, { clip = m, clip2 = clipTop })) end
		end
	end
	table.insert(t, R(128, cy + 1, rx * 2 + 8, 5, INK, 2.5))
end
local function mouthO(o, cy, rx, ry)
	local t = o.list
	table.insert(t, E(128, cy, rx + 5, ry + 5, INK))
	local m = E(128, cy, rx, ry, MOUTH)
	table.insert(t, m)
	table.insert(t, E(128, cy + ry * 0.6, rx * 0.6, ry * 0.4, TONGUE, nil, { clip = m }))
	if o.teeth == "none" then table.insert(t, R(128, cy - ry + 4, rx * 2, 8, GUM, 3, nil, { clip = m }))
	elseif rx > 18 then
		table.insert(t, R(128, cy - ry + 6, rx * 1.4, 10, TOOTH, 2, nil, { clip = m }))
		if o.teeth == "gap" then table.insert(t, R(128, cy - ry + 6, 7, 12, MOUTH, 2, nil, { clip = m })) end
	end
end
local function smileArc(o, cy, r, a, w) table.insert(o.list, A(128, cy - r, r, pi / 2 - a, pi / 2 + a, w or 7, INK)) end
local function frownArc(o, cy, r, a, w) table.insert(o.list, A(128, cy + r, r, -pi / 2 - a, -pi / 2 + a, w or 7, INK)) end

FK.EXPR = {}
local X = FK.EXPR
function X.grin(o) eyeOpen(true, o, 1, 1, 1, o.look); eyeOpen(false, o, 1, 1, 1, o.look); brows(o, 10, 62); blush(o); freckles(o); mustache(o, 150); mouthD(o, 156, 46, 40) wrinkles(o) end
function X.happy(o) eyeHappy(true, o); eyeHappy(false, o); brows(o, 8, 66); blush(o, 0.6); freckles(o); mustache(o, 150); mouthD(o, 158, 40, 32) wrinkles(o) end
function X.smile(o) eyeOpen(true, o, 1, 1, 1, o.look); eyeOpen(false, o, 1, 1, 1, o.look); brows(o, 6, 64); blush(o); freckles(o); mustache(o, 150); smileArc(o, 170, 34, 0.9) wrinkles(o) end
function X.hate(o) -- "bleh": one eye squeezed, tongue out, brows down
	eyeSqueeze(true, o); eyeOpen(false, o, 0.9, 0.8, 0.9, { 0.3, 0.2 }); brows(o, -18, 70); freckles(o)
	frownArc(o, 162, 30, 0.8, 7)
	table.insert(o.list, E(140, 172, 15, 17, INK)); table.insert(o.list, E(140, 172, 12, 14, TONGUE)); table.insert(o.list, R(140, 170, 2, 12, Color3.fromRGB(220, 80, 110), 1))
	table.insert(o.list, R(128, 160, 40, 6, INK, 3, rad(-6)))
end
function X.sneaky(o) eyeLid(true, o, -4); eyeLid(false, o, -4); brows(o, -14, 72); freckles(o); mustache(o, 150)
	table.insert(o.list, A(140, 140, 28, 0.6, 2.0, 7, INK)) end
X.smug = X.sneaky
function X.shocked(o) eyeOpen(true, o, 1.2, 1.25, 0.6, o.look); eyeOpen(false, o, 1.2, 1.25, 0.6, o.look); brows(o, 18, 50); freckles(o); mustache(o, 150); mouthO(o, 170, 20, 26) wrinkles(o) end
function X.scream(o) eyeSqueeze(true, o); eyeSqueeze(false, o); brows(o, 22, 64, 9); freckles(o); mustache(o, 146); mouthO(o, 168, 34, 40) end
function X.angry(o) eyeOpen(true, o, 1, 0.8, 0.85, o.look); eyeOpen(false, o, 1, 0.8, 0.85, o.look); brows(o, -28, 76, 10); freckles(o); mustache(o, 150)
	table.insert(o.list, R(128, 166, 66, 26, INK, 8)); table.insert(o.list, R(128, 166, 58, 18, o.teeth == "none" and GUM or TOOTH, 5))
	if o.teeth ~= "none" then for i = -2, 2 do table.insert(o.list, R(128 + i * 11, 166, 1.5, 16, Color3.fromRGB(190, 190, 200), 0)) end table.insert(o.list, R(108, 166, 56, 1.5, Color3.fromRGB(190, 190, 200), 0)) end
	wrinkles(o) end
function X.sad(o) eyeOpen(true, o, 1, 0.9, 0.9, { 0, 0.4 }); eyeOpen(false, o, 1, 0.9, 0.9, { 0, 0.4 }); brows(o, 24, 64); freckles(o); mustache(o, 150); frownArc(o, 168, 30, 0.8) wrinkles(o) end
function X.cry(o) eyeSqueeze(true, o); eyeSqueeze(false, o); brows(o, 26, 66); freckles(o)
	for _, sd in ipairs({ -1, 1 }) do table.insert(o.list, R(128 + sd * EX, 160, 12, 70, TEAR, 6, nil, { a = 0.85 })) end
	mouthO(o, 172, 26, 18) end
function X.worried(o) eyeOpen(true, o, 1.05, 1.05, 0.75, o.look); eyeOpen(false, o, 1.05, 1.05, 0.75, o.look); brows(o, 22, 60); freckles(o); mustache(o, 150)
	table.insert(o.list, A(116, 168, 10, -pi, 0, 5, INK)); table.insert(o.list, A(136, 168, 10, 0, pi, 5, INK)); wrinkles(o) end
function X.promise(o) eyeOpen(true, o, 1.05, 1.05, 1.05, { 0, -0.3 }); eyeOpen(false, o, 1.05, 1.05, 1.05, { 0, -0.3 }); brows(o, 12, 58); blush(o, 0.55); freckles(o); smileArc(o, 168, 26, 0.8) end
function X.talk(o) eyeOpen(true, o, 1, 1, 1, o.look); eyeOpen(false, o, 1, 1, 1, o.look); brows(o, 4, 64); freckles(o); mustache(o, 150); mouthO(o, 168, 22, 14) wrinkles(o) end
function X.gummy(o) local s = o.teeth; o.teeth = "none"; X.grin(o); o.teeth = s end
function X.sip(o) eyeHappy(true, o); eyeHappy(false, o); brows(o, 6, 66); blush(o, 0.4); mustache(o, 150)
	table.insert(o.list, E(128, 170, 11, 10, INK)); table.insert(o.list, E(128, 170, 6, 5, MOUTH)); wrinkles(o) end
function X.chomp(o) local s = o.teeth; o.teeth = "full"; eyeHappy(true, o); eyeHappy(false, o); brows(o, 10, 62); blush(o); mustache(o, 146)
	table.insert(o.list, R(128, 168, 86, 34, INK, 10)); table.insert(o.list, R(128, 168, 78, 26, TOOTH, 7))
	for i = -3, 3 do table.insert(o.list, R(128 + i * 11, 168, 1.5, 24, Color3.fromRGB(190, 190, 200), 0)) end
	table.insert(o.list, R(128, 168, 78, 2, Color3.fromRGB(150, 150, 160), 0)); o.teeth = s; wrinkles(o) end
function X.stare(o) eyeOpen(true, o, 1.1, 1.1, 0.5, o.look); eyeOpen(false, o, 1.1, 1.1, 0.5, o.look); brows(o, 0, 62); freckles(o); mustache(o, 150); table.insert(o.list, R(128, 168, 30, 6, INK, 3)); wrinkles(o) end

function FK.has(expr) return X[expr] ~= nil end
FK._cache = FK._cache or {}
function FK.image(expr, opts)
	opts = opts or {}
	local key = expr .. "|" .. tostring(opts.stache) .. (opts.stacheColor and opts.stacheColor:ToHex() or "") .. "|" .. (opts.teeth or "full") .. "|" .. tostring(opts.girl) .. tostring(opts.old) .. tostring(opts.freckles) .. "|" .. (opts.look and (opts.look[1] .. "," .. opts.look[2]) or "") .. (opts.brow and opts.brow:ToHex() or "")
	if FK._cache[key] then return FK._cache[key] end
	local o = { list = {}, L = {}, R = {}, teeth = opts.teeth, girl = opts.girl, old = opts.old, freckles = opts.freckles, brow = opts.brow, look = opts.look, stache = opts.stache, stacheColor = opts.stacheColor }
	if o.old and not o.brow then o.brow = Color3.fromRGB(170, 170, 178) end
	;(X[expr] or X.smile)(o)
	local img = AS:CreateEditableImage({ Size = Vector2.new(N, N) })
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), paint(o.list))
	FK._cache[key] = img
	return img
end
-- A Humanoid hides EditableImage decals on the part named "Head", so the face goes on a welded look-alike "FaceHead"
-- and the real Head is made invisible (accessories still attach to the real Head).
function FK.faceHead(rig)
	local fh = rig:FindFirstChild("FaceHead")
	if fh then return fh end
	local head = rig:FindFirstChild("Head")
	fh = Instance.new("Part"); fh.Name = "FaceHead"
	fh.Size = head.Size; fh.Color = head.Color; fh.Material = head.Material
	fh.TopSurface = Enum.SurfaceType.Smooth; fh.BottomSurface = Enum.SurfaceType.Smooth
	fh.CanCollide = false; fh.CanQuery = false; fh.CanTouch = false; fh.Massless = true; fh.Anchored = false
	fh.CFrame = head.CFrame
	local hm = head:FindFirstChildOfClass("SpecialMesh")
	if hm then hm:Clone().Parent = fh end
	local w = Instance.new("WeldConstraint"); w.Part0 = head; w.Part1 = fh; w.Parent = fh
	for _, d in ipairs(head:GetChildren()) do if d:IsA("Decal") then d:Destroy() end end
	head.Transparency = 1
	fh.Parent = rig
	return fh
end
function FK.apply(rig, expr, opts)
	local head = FK.faceHead(rig)
	local d = head:FindFirstChild("face")
	if not d then d = Instance.new("Decal"); d.Name = "face"; d.Face = Enum.NormalId.Front; d.Parent = head end
	d.Texture = ""
	d.TextureContent = Content.fromObject(FK.image(expr, opts or FK.opts(rig)))
	rig:SetAttribute("Face", expr)
end
-- per-rig face options stored as attributes: FaceTeeth, FaceGirl, FaceOld, FaceFreckles
function FK.opts(rig)
	return { teeth = rig:GetAttribute("FaceTeeth") or "full", girl = rig:GetAttribute("FaceGirl"), old = rig:GetAttribute("FaceOld"), freckles = rig:GetAttribute("FaceFreckles") }
end
return FK
