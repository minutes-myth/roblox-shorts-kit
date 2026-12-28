--!nocheck
-- SnowKit: it snows everywhere outdoors, not over one house.
-- Flakes are born all through the air of a place (a volume, not a sheet high above it) and the air is filled on the frame a place is
-- first shown, so every outdoor shot opens with snow already falling near the camera, around the people and far behind them.
-- SnowKit(S, groups): group = {places = {name = true}, near = {{centre, size}, ...}, far = {{centre, size}, ...}} in world studs.
-- Snow never falls through a roof: groups.dry = {{x0, x1, z0, z1}, ...} = the roofed ground of every building a camera goes near
-- or into (world studs). Those areas, plus the distance a flake can drift, are cut out of every box. Gate: MotionCheck.snow(S). near = 1 flake per ~110 cubic studs, far = bigger, 1 per ~900,
-- drift = small fine flakes around people close to a wall, still under open sky.
local V = Vector3.new
return function(S, groups)
	local RSI = game.ReplicatedStorage.ShortsKit
	local f = S:propFolder()
	local old = f:FindFirstChild("SnowAir"); if old then old:Destroy() end
	local root = Instance.new("Folder"); root.Name = "SnowAir"; root.Parent = f
	local SPREAD, FAST = 5, 4.8
	-- the parts of a box that lie under open sky
	local function open(box, life)
		local m = FAST * math.sin(math.rad(SPREAD)) * life + 0.3
		local c, s = box[1], box[2]
		local list = {{c.X - s.X / 2, c.X + s.X / 2, c.Z - s.Z / 2, c.Z + s.Z / 2}}
		for _, d in groups.dry or {} do
			local a0, a1, b0, b1 = d[1] - m, d[2] + m, d[3] - m, d[4] + m
			local nxt = {}
			for _, q in list do
				if a0 >= q[2] or a1 <= q[1] or b0 >= q[4] or b1 <= q[3] then table.insert(nxt, q); continue end
				if q[1] < a0 then table.insert(nxt, {q[1], a0, q[3], q[4]}) end
				if q[2] > a1 then table.insert(nxt, {a1, q[2], q[3], q[4]}) end
				local l, r = math.max(q[1], a0), math.min(q[2], a1)
				if q[3] < b0 then table.insert(nxt, {l, r, q[3], b0}) end
				if q[4] > b1 then table.insert(nxt, {l, r, b1, q[4]}) end
			end
			list = nxt
		end
		local out = {}
		for _, q in list do
			if q[2] - q[1] > 0.5 and q[4] - q[3] > 0.5 then table.insert(out, {V((q[1] + q[2]) / 2, c.Y, (q[3] + q[4]) / 2), V(q[2] - q[1], s.Y, q[4] - q[3])}) end
		end
		return out
	end
	local function air(box, per, size, life)
		local p = Instance.new("Part"); p.Name = "Air"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false; p.Transparency = 1
		p.Size = box[2]; p.CFrame = CFrame.new(box[1]); p.Parent = root
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Shape = Enum.ParticleEmitterShape.Box; e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Bottom; e.SpreadAngle = Vector2.new(SPREAD, SPREAD)
		e.Speed = NumberRange.new(3.2, FAST); e.Lifetime = NumberRange.new(life * 0.5, life); e.RotSpeed = NumberRange.new(-40, 40); e.Rotation = NumberRange.new(0, 360)
		e.Color = ColorSequence.new(Color3.fromRGB(248, 251, 255)); e.LightInfluence = 0.2; e.LightEmission = 0.1
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size, size * 0.4), NumberSequenceKeypoint.new(1, size, size * 0.4)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 1)})
		local n = math.floor(box[2].X * box[2].Y * box[2].Z / per)
		e.Rate = n / (life * 0.75); e.Enabled = false; e.Parent = p
		return {e = e, n = n}
	end
	for _, g in ipairs(groups) do
		g.air = {}
		for _, b in g.near or {} do for _, o in open(b, 5) do table.insert(g.air, air(o, 110, 0.2, 5)) end end
		for _, b in g.drift or {} do for _, o in open(b, 4) do table.insert(g.air, air(o, 12, 0.17, 4)) end end
		for _, b in g.far or {} do for _, o in open(b, 6) do table.insert(g.air, air(o, 900, 0.62, 6)) end end
	end
	S:hook(function(t)
		local pl = S.cam:val("pl", t)
		for _, g in ipairs(groups) do
			local on = g.places[pl] == true
			if on ~= g.on then
				g.on = on
				for _, a in g.air do a.e.Enabled = on; if on then a.e:Emit(a.n) else a.e:Clear() end end
			end
		end
	end)
	S.snow = groups
	return groups
end
