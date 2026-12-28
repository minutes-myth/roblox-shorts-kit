--!nocheck
-- SnowParts: falling snow made of our own modelled flakes, no Roblox particles.
-- Every flake is a function of the story clock: same picture on every play, it drifts and spins, and it fills the air all round the lens,
-- so it snows over everything in every outdoor shot. SnowParts(S, {dry = {{x0, x1, z0, z1}, ...}, wind = V(..), near = n, far = n, stars = n})
-- dry = roofed ground (world studs): a flake over it is not shown.
local V, CF, A, pi = Vector3.new, CFrame.new, CFrame.Angles, math.pi
return function(S, o)
	o = o or {}
	local f = Instance.new("Folder"); f.Name = "SnowParts"; f.Parent = S:propFolder()
	local r = Random.new(11); local wind = o.wind or V(0.7, -3.1, 0.35)
	local parts, cfs, F = {}, {}, {}
	local HIDE = CF(36300, -90, 700)
	local function mk(size, shape, tr)
		local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false; p.TopSurface, p.BottomSurface = 0, 0
		p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(248, 251, 255); p.Size = size; p.Transparency = tr or 0; p.CFrame = HIDE; if shape then p.Shape = shape end; p.Parent = f
		table.insert(parts, p); cfs[#parts] = HIDE; return #parts
	end
	local function add(box, size, star)
		local q = {box = box, b = V(r:NextNumber() * box.X, r:NextNumber() * box.Y, r:NextNumber() * box.Z), v = wind * r:NextNumber(0.8, 1.35), ph = r:NextNumber(0, 6), sw = r:NextNumber(0.3, 0.9), sp = r:NextNumber(-1.6, 1.6), ids = {}, star = star}
		if star then for k = 0, 2 do table.insert(q.ids, mk(V(size, size * 0.13, size * 0.1))); table.insert(q.ids, mk(V(size * 0.36, size * 0.1, size * 0.1))) end else table.insert(q.ids, mk(V(size, size, size), Enum.PartType.Ball)) end
		table.insert(F, q)
	end
	local NEAR, FAR = V(26, 20, 26), V(120, 54, 120)
	for _ = 1, o.near or 150 do add(NEAR, r:NextNumber(0.07, 0.17)) end
	for _ = 1, o.stars or 16 do add(V(20, 16, 20), r:NextNumber(0.24, 0.4), true) end
	for _ = 1, o.far or 150 do add(FAR, r:NextNumber(0.32, 0.6)) end
	S:hook(function(t)
		local cam = workspace.CurrentCamera.CFrame; local eye, dir = cam.Position, cam.LookVector
		for _, q in F do
			local b = q.box
			local c = eye + V(dir.X, 0, dir.Z) * (b.X * 0.42)
			local w = q.b + q.v * (t + 20) + V(math.sin(t * q.sw + q.ph), 0, math.cos(t * q.sw * 0.8 + q.ph)) * 0.6
			local p = V(c.X - b.X / 2 + (w.X - c.X + b.X / 2) % b.X, c.Y - b.Y / 2 + (w.Y - c.Y + b.Y / 2) % b.Y, c.Z - b.Z / 2 + (w.Z - c.Z + b.Z / 2) % b.Z)
			local show = p.Y > 0.1 and (p - eye):Dot(dir) > (b.X > 60 and 20 or q.star and 5 or 3.6)
			if show then for _, d in o.dry or {} do if p.X > d[1] and p.X < d[2] and p.Z > d[3] and p.Z < d[4] then show = false; break end end end
			if not show then for _, i in q.ids do cfs[i] = HIDE end
			elseif q.star then
				local base = CF(p) * A(q.ph + t * q.sp * 0.4, q.ph * 2 + t * q.sp * 0.6, t * q.sp)
				for k = 0, 2 do local a = base * A(0, 0, k * pi / 3); cfs[q.ids[k * 2 + 1]] = a; cfs[q.ids[k * 2 + 2]] = a * CF(parts[q.ids[1]].Size.X * 0.33, 0, 0) * A(0, 0, pi / 2) end
			else cfs[q.ids[1]] = CF(p) end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end
