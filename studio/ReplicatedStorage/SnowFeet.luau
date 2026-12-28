--!nocheck
-- SnowFeet
-- Reusable for every snow video. Our own parts only, no particles.
--   1. everybody stands `sink` studs deep in the snow (S.PA = the places the actors use; props and cameras keep S.P)
--   2. every planted foot leaves a print in the exact shape and size of its sole (FootPrintShapes), with a rim of pushed-up snow; it stays until the shot ends
--   3. the plain sheet gets soft light and blue patches, low drifts and little clods
-- o.look = "sand": the same for a beach, in sand colours (prints, ripples, clods). Default: snow. Lawns: LawnKit. Dug-up ground: DigKit.
-- Call AFTER BodyKit has baked: require(RSI.SnowFeet:Clone())(S, {places = {yard = true}, sink = 0.2, area = {yard = {x0, x1, d0, d1}}, clear = fn})
local V, pi, rad, sin, cos = Vector3.new, math.pi, math.rad, math.sin, math.cos
local CF, A, rgb = CFrame.new, CFrame.Angles, Color3.fromRGB
local HZ = 120
-- shade and light patches, clods, and how a print is tinted (nil = as cut)
local LOOK = {
	snow = {shade = rgb(188, 205, 232), lit = rgb(238, 244, 254), clodA = rgb(214, 226, 246), clodB = rgb(244, 248, 255)},
	sand = {shade = rgb(219, 184, 126), lit = rgb(250, 230, 184), clodA = rgb(206, 166, 108), clodB = rgb(247, 224, 172), print = {deep = rgb(206, 172, 118), rim = rgb(247, 227, 173)}},
}
return function(S, o)
	local sink = o.sink or 0.2; local K = LOOK[o.look or "snow"]
	S.PA = {}
	for k, c in S.P do S.PA[k] = o.places[k] and c - V(0, type(o.places[k]) == "number" and o.places[k] or sink, 0) or c end
	local fold = Instance.new("Folder"); fold.Name = "SnowFeet"; fold.Parent = S:propFolder()
	local function egg(par, size, cf, col)
		local p = Instance.new("Part"); p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = 0, 0; p.Material = Enum.Material.SmoothPlastic; p.Size, p.CFrame, p.Color = size, cf, col
		local s = Instance.new("SpecialMesh"); s.MeshType = Enum.MeshType.Sphere; s.Parent = p; p.Parent = par; return p
	end

	-- ===== the surface: a film snow field is never one flat colour =====
	local ground = Instance.new("Model"); ground.Name = "Surface"; ground.Parent = fold
	local seed = 0
	for pl, q in o.area or {} do
		seed += 1
		local r, B = Random.new(seed * 7), S.P[pl]
		local function spot() return r:NextNumber(q[1], q[2]), r:NextNumber(q[3], q[4]) end
		local n = math.floor((q[2] - q[1]) * (q[4] - q[3]) / 13)
		for i = 1, n do   -- wind patches: thin, long, alternately in shade and in light
			local x, d = spot(); local blue = i % 5 < 3
			egg(ground, V(r:NextNumber(1.8, 4.6), r:NextNumber(0.05, 0.09), r:NextNumber(0.5, 1.3)), B * CF(x, -0.004, -d) * A(0, r:NextNumber(-0.35, 0.35), 0), blue and K.shade or K.lit)
		end
		for i = 1, math.floor(n * 0.7) do   -- clods, half sunk
			local x, d = spot(); local s = r:NextNumber(0.14, 0.4)
			egg(ground, V(s * 1.25, s * 0.8, s), B * CF(x, s * 0.12, -d) * A(0, r:NextNumber(0, 6), 0), i % 3 == 0 and K.clodA or K.clodB)
		end
	end

	-- ===== where each foot stands, for the whole film =====
	local list = {}
	for name, a in S.actors do
		local bk = a.baked
		if bk then
			local suit = a.m:FindFirstChild("Suit") or a.m:FindFirstChild("Shell")
			local k = a.m.Torso.Size.Y / 2
			for key in {r = 1, l = -1} do
				-- the print is the shape of the sole that made it: o.shoe[actor], else sneakers under a snowman, else the square R6 foot
				local kind = o.shoe and o.shoe[name] or suit and (key == "r" and "SneakerR" or "SneakerL") or "Box"
				local f, cur = bk.F[key], nil
				for i = 1, #f.x, 3 do
					local t = (i - 1) / HZ
					local pl = a:v("pl", t)
					local s = bk.segOf[i]
					local ok = o.places[pl] and a:v("on", t) and f.w[i] > 0.8 and f.h[i] < 0.07 and math.abs(bk.D.pitch[i]) < 12 and bk.D.y[i] - bk.base[s] < 0.12
					if cur and cur.s ~= s then cur = nil end
					if ok then
						if not cur or (f.x[i] - cur.x) ^ 2 + (f.z[i] - cur.z) ^ 2 > 0.02 or math.abs((f.a[i] - cur.a + 180) % 360 - 180) > 9 then
							local fresh = i > 1 and bk.segOf[math.max(i - 6, 1)] == s   -- pressed during the shot (it grows), or already there at the cut
							cur = {s = s, x = f.x[i], z = f.z[i], a = f.a[i], pl = pl, t0 = fresh and t or t - 0.2, t1 = bk.cuts[s + 1] or S.LEN + 1, kind = kind, k = k, who = name}
							table.insert(list, cur)
						end
					end
				end
			end
		end
	end
	-- a foot set down on an older print treads it out: only the newest one stays
	table.sort(list, function(p, q) return p.t0 < q.t0 end)
	for i, q in list do
		for j = i - 1, 1, -1 do
			local p = list[j]
			if p.pl == q.pl and p.t1 > q.t0 and p.s == q.s then
				local near = p.kind == q.kind and p.who == q.who and 0.8 or 0.6
				if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < (near * q.k) ^ 2 then p.t1 = q.t0 end
			end
		end
	end
	S.nests = list

	-- ===== the prints (cut by FootPrintShapes) =====
	local shapes = game.ReplicatedStorage.ShortsKit.FootPrints
	local pools = {}
	for _, m in shapes:GetChildren() do pools[m.Name] = {m = {}, used = {}} end
	S:hook(function(t)
		local cnt = {}; for k in pools do cnt[k] = 0 end
		for _, q in list do
			if t >= q.t0 and t < q.t1 and S.actors[q.who]:v("pl", t) == q.pl then
				local pool, used = pools[q.kind].m, pools[q.kind].used
				cnt[q.kind] += 1; local n = cnt[q.kind]
				local m = pool[n]; if not m then m = shapes[q.kind]:Clone(); if K.print then for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Color = p.Name == "Floor" and K.print.deep or K.print.rim end end end; m.Parent = fold; pool[n] = m end
				local u = math.clamp((t - q.t0) / 0.1, 0, 1)
				if used[n] ~= q or q.u ~= u then
					used[n] = q; q.u = u
					if math.abs(m:GetScale() - q.k) > 0.001 then m:ScaleTo(q.k) end
					-- the rim is squeezed up as the foot goes in; a hair of height per print so two rims never share a plane
					m:PivotTo(S.P[q.pl] * CF(q.x, -0.13 * (1 - u) + (n % 7) * 0.0015, q.z) * A(0, pi + rad(q.a), 0))
				end
			end
		end
		for k, c in cnt do local p = pools[k]; for i = c + 1, #p.m do if p.used[i] then p.used[i] = nil; p.m[i]:PivotTo(CF(36300, -90, 700)) end end end
	end)
end
