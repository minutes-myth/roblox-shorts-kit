--!native
--!nocheck
-- SkinKit: one seamless cartoon skin from a list of soft blobs, with bones inside and markings painted on. For animals, creatures, toys.
--   local skin = SkinKit.build{cell = 0.09, soft = 0.2, base = color, blobs = {...}, cuts = {...}, paint = {...}, bones = {name = V(rest position)}, weight = 0.14}
--   blob  = {c = V, r = V or number, rot = CFrame?, bone = "name", k = blend?}            an egg
--         | {a = V, b = V, ra = n, rb = n, bone = "name", k = blend?}                     a limb: a rounded cone from a to b
--         | {torus = V, R = n, r2 = n, rot = CFrame?, bone = "name"}                      a ring (lies flat, axis Y)
--   cut   = a blob that is carved out (k = how soft the edge is), or {plane = V(normal), at = V}: everything on the normal's side goes
--   paint = {{color = Color3, blobs = {...}, k = 0.2}, ...}: skin inside those blobs gets the colour, with a clean edge. Later layers win.
-- returns {part = MeshPart, center = V, bones = {name = Bone}}. Everything is in the creature's rest space. Rebuilt by code each time (a generated
-- mesh is not saved with the place). skin:place(cf) for a rigid piece; skin:deform(rootCF, {bone = CFrame}) moves rest space to the world.
-- In Play the client has almost no memory for editable meshes, so there the server builds the skin (script ServerScriptService.SkinServer) and
-- freezes it into light mesh content; the client only clones the finished part. Nothing to do by hand.
local AS = game:GetService("AssetService")
local Run = game:GetService("RunService")
local V, CF = Vector3.new, CFrame.new
local sqrt, abs, floor, min, max, exp = math.sqrt, math.abs, math.floor, math.min, math.max, math.exp
local M = {}; M.__index = M

local function dist(b, p)
	if b.a then
		local pa = p - b.a; local h = pa:Dot(b.ba) / b.bb; h = h < 0 and 0 or h > 1 and 1 or h
		return (pa - b.ba * h).Magnitude - (b.ra + (b.rb - b.ra) * h)
	elseif b.plane then return -(p - b.at):Dot(b.plane)
	elseif b.torus then
		local q = b.inv and b.inv * p or p - b.torus
		local x = sqrt(q.X * q.X + q.Z * q.Z) - b.R; return sqrt(x * x + q.Y * q.Y) - b.r2
	end
	local q = b.inv and b.inv * p or p - b.c
	local r = b.r; local x, y, z = q.X / r.X, q.Y / r.Y, q.Z / r.Z
	local k0 = sqrt(x * x + y * y + z * z); if k0 < 1e-4 then return -min(r.X, r.Y, r.Z) end
	x, y, z = x / r.X, y / r.Y, z / r.Z
	return k0 * (k0 - 1) / sqrt(x * x + y * y + z * z)
end
local function prep(list)
	for _, b in list or {} do
		if b.a then b.ba = b.b - b.a; b.bb = max(b.ba:Dot(b.ba), 1e-6); b.rb = b.rb or b.ra
		elseif b.plane then b.plane = b.plane.Unit
		elseif b.torus then if b.rot then b.inv = (CF(b.torus) * b.rot):Inverse() end
		else if type(b.r) == "number" then b.r = V(b.r, b.r, b.r) end; if b.rot then b.inv = (CF(b.c) * b.rot):Inverse() end end
	end
	return list or {}
end
local function field(blobs, soft, p)
	local d = 1e9
	for _, b in blobs do
		local e = dist(b, p); local k = b.k or soft
		if e < d + k then
			if k > 0 and e > d - k then local h = (k - abs(d - e)) / k; d = min(d, e) - h * h * k * 0.25 elseif e < d then d = e end
		end
	end
	return d
end
M.field = field

local function fromServer(s)
	local send = table.clone(s); send.parent = nil
	local folder = game.ReplicatedStorage:WaitForChild("SkinCache", 20); local name, center, tris = folder.Bake:InvokeServer(send)
	local src = folder:WaitForChild(name, 20); for n in s.bones or {} do src:WaitForChild(n, 10) end
	local part = src:Clone(); part.Name = s.name or "Skin"
	local self = setmetatable({part = part, center = CF(center), bones = {}, rest = {}, tris = tris}, M)
	for n in s.bones or {} do local bn = part[n]; self.bones[n] = bn; self.rest[n] = bn.CFrame end
	part.Parent = s.parent; return self
end
-- s.sheet = one smooth sheet of water (LakeKit) instead of blobs: {xs = {..}, rows = {{z =, y =, wob = {{amp, k, phase}..}, color = Color3 (band up to the next row)}..} or z0, z1, nz,
--   waves = {{amp, kx, kz, phase, sharp}..}}, s.spread = how far a bone reaches. Bones are weighted by distance on the ground.
local function sheetBuild(s)
	local q = s.sheet; local rigid = not s.bones; if rigid then s = table.clone(s); s.bones = {Root = V(0, 0, 0)} end
	local rows = q.rows; if not rows then rows = {}; for j = 0, q.nz do rows[j + 1] = {z = q.z0 + (q.z1 - q.z0) * j / q.nz, y = 0} end end
	local nx = q.nx; local function X(i) return q.x0 + (q.x1 - q.x0) * i / nx end
	local function pos(i, j) local x, r = X(i), rows[j]; local z, y = r.z, r.y
		for _, w in r.wob or {} do z += w[1] * math.sin(w[2] * x + w[3]) end
		for _, w in q.waves or {} do y += w[1] * (2 * ((math.sin(w[2] * x + w[3] * z + w[4]) + 1) / 2) ^ (w[5] or 1) - 1) end
		return V(x, y, z) end
	local P, a, b = {}, V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for j = 1, #rows do P[j] = {}; for i = 0, nx do local p = pos(i, j); P[j][i] = p; a = a:Min(p); b = b:Max(p) end end
	local center = (a + b) / 2; local em = AS:CreateEditableMesh(); local ids, list = {}, {}
	for n in s.bones do table.insert(list, n) end; table.sort(list); for _, n in list do ids[n] = em:AddBone({Name = n, CFrame = CF(s.bones[n] - center), Virtual = false}) end
	local VI, NI, sp = {}, {}, 2 * (s.spread or 5) ^ 2
	for j = 1, #rows do VI[j], NI[j] = {}, {}; for i = 0, nx do local p = P[j][i]; local v = em:AddVertex(p - center); VI[j][i] = v
		local dx, dz = P[j][min(nx, i + 1)] - P[j][max(0, i - 1)], P[min(#rows, j + 1)][i] - P[max(1, j - 1)][i]; local n = dz:Cross(dx); NI[j][i] = em:AddNormal(n.Magnitude > 1e-6 and n.Unit or V(0, 1, 0))
		if rigid then em:SetVertexBones(v, {ids.Root}); em:SetVertexBoneWeights(v, {1}) else
			local r = {}; for _, n2 in list do local o = s.bones[n2]; local d = (o.X - p.X) ^ 2 + (o.Z - p.Z) ^ 2; table.insert(r, {n2, exp(-d / sp) + 1e-9}) end; table.sort(r, function(x, y) return x[2] > y[2] end)
			local sum, bi, bw = 0, {}, {}; for k = 1, min(4, #r) do sum += r[k][2] end; for k = 1, min(4, #r) do bi[k] = ids[r[k][1]]; bw[k] = r[k][2] / sum end; em:SetVertexBones(v, bi); em:SetVertexBoneWeights(v, bw) end end end
	local col = {}; local tn = 0; local function colour(c) local k = c:ToHex(); if not col[k] then col[k] = em:AddColor(c, 1) end; return col[k] end
	for j = 1, #rows - 1 do local k = colour(rows[j].color or s.base); for i = 0, nx - 1 do
		for _, t in {{{j, i}, {j + 1, i}, {j + 1, i + 1}}, {{j, i}, {j + 1, i + 1}, {j, i + 1}}} do local f = em:AddTriangle(VI[t[1][1]][t[1][2]], VI[t[2][1]][t[2][2]], VI[t[3][1]][t[3][2]]); em:SetFaceNormals(f, {NI[t[1][1]][t[1][2]], NI[t[2][1]][t[2][2]], NI[t[3][1]][t[3][2]]}); em:SetFaceColors(f, {k, k, k}); tn += 1 end end end
	local ok, res, solid = pcall(function() return AS:CreateDataModelContentAsync(Content.fromObject(em)) end); local frozen = ok and res == Enum.CreateContentResult.Success
	local part = AS:CreateMeshPartAsync(frozen and solid or Content.fromObject(em)); if frozen then em:Destroy() end
	part.Name = s.name or "Sheet"; part.Anchored = true; part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false; part.Material = Enum.Material.SmoothPlastic; part.Color = Color3.new(1, 1, 1)
	local self = setmetatable({part = part, center = CF(center), bones = {}, rest = {}, tris = tn, frozen = frozen}, M)
	for _, n in list do local bn = Instance.new("Bone"); bn.Name = n; bn.CFrame = CF(s.bones[n] - center); bn.Parent = part; self.bones[n] = bn; self.rest[n] = bn.CFrame end
	part.Parent = s.parent; return self
end
function M.build(s)
	if Run:IsRunning() and not Run:IsServer() then return fromServer(s) end
	if s.sheet then return sheetBuild(s) end
	-- a rigid piece gets one bone that never moves: in Play a baked mesh WITHOUT bones is placed right but not drawn (the cow lost her ears, horns and hooves)
	local rigid = not s.bones; if rigid then s = table.clone(s); s.bones = {Root = V(0, 0, 0)} end
	local blobs, cuts = prep(s.blobs), prep(s.cuts)
	local soft, c = s.soft or 0.2, s.cell or 0.09
	for _, l in s.paint or {} do prep(l.blobs) end
	local function sdf(p)
		local d = field(blobs, soft, p)
		for _, q in cuts do local e = -dist(q, p); local k = q.k or 0.02
			if e > d - k then if e < d + k then local h = (k - abs(d - e)) / k; d = max(d, e) + h * h * k * 0.25 else d = e end end
		end
		return d
	end
	local function grad(p)
		local e = c * 0.35
		return V(sdf(p + V(e, 0, 0)) - sdf(p - V(e, 0, 0)), sdf(p + V(0, e, 0)) - sdf(p - V(0, e, 0)), sdf(p + V(0, 0, e)) - sdf(p - V(0, 0, e)))
	end
	-- the box around everything
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, b in blobs do
		local pts = b.a and {{b.a, b.ra}, {b.b, b.rb}} or b.torus and {{b.torus, b.R + b.r2}} or {{b.c, b.rot and max(b.r.X, b.r.Y, b.r.Z) or b.r}}
		for _, q in pts do local r = type(q[2]) == "number" and V(q[2], q[2], q[2]) or q[2]; lo = lo:Min(q[1] - r); hi = hi:Max(q[1] + r) end
	end
	local pad = c * 2 + soft * 0.3; lo -= V(pad, pad, pad); hi += V(pad, pad, pad)
	local B = 4
	local nx, ny, nz = (floor((hi.X - lo.X) / c / B) + 1) * B, (floor((hi.Y - lo.Y) / c / B) + 1) * B, (floor((hi.Z - lo.Z) / c / B) + 1) * B
	local sx, sy = nx + 1, (nx + 1) * (ny + 1)
	local val, vert = {}, {}
	local function at(i, j, k) return lo + V(i * c, j * c, k * c) end
	local cells = {}
	-- only the blocks near the surface are looked at closely
	for K = 0, nz - 1, B do for J = 0, ny - 1, B do for I = 0, nx - 1, B do
		if abs(sdf(at(I + B / 2, J + B / 2, K + B / 2))) < c * B * 1.25 then
			for k = K, K + B do for j = J, J + B do for i = I, I + B do local id = i + j * sx + k * sy; if not val[id] then val[id] = sdf(at(i, j, k)) end end end end
			for k = K, K + B - 1 do for j = J, J + B - 1 do for i = I, I + B - 1 do table.insert(cells, V(i, j, k)) end end end
		end
	end end end
	local P, N = {}, {}
	local E = {{0, 1}, {2, 3}, {4, 5}, {6, 7}, {0, 2}, {1, 3}, {4, 6}, {5, 7}, {0, 4}, {1, 5}, {2, 6}, {3, 7}}
	for _, q in cells do
		local i, j, k = q.X, q.Y, q.Z; local id = i + j * sx + k * sy
		local v = {}
		local neg = 0
		for n = 0, 7 do local a = val[id + n % 2 + (n // 2 % 2) * sx + (n // 4) * sy]; v[n] = a; if a < 0 then neg += 1 end end
		if neg > 0 and neg < 8 then
			local sum, n = Vector3.zero, 0
			for _, e in E do local a, b = v[e[1]], v[e[2]]
				if (a < 0) ~= (b < 0) then local t = a / (a - b)
					sum += V(e[1] % 2, e[1] // 2 % 2, e[1] // 4) * (1 - t) + V(e[2] % 2, e[2] // 2 % 2, e[2] // 4) * t; n += 1 end
			end
			local p = at(i, j, k) + sum / n * c
			local g = grad(p)
			if not s.sharp then for _ = 1, 2 do local m2 = g.Magnitude; if m2 > 1e-5 then p -= g / m2 * math.clamp(sdf(p), -c * 0.5, c * 0.5) end end; g = grad(p) end
			table.insert(P, p); table.insert(N, g.Magnitude > 1e-6 and g.Unit or V(0, 1, 0)); vert[id] = #P
		end
	end
	-- triangles
	local T = {}
	local function quad(a, b, d, e, flip) if a and b and d and e then
		if flip then table.insert(T, {a, d, b}); table.insert(T, {a, e, d}) else table.insert(T, {a, b, d}); table.insert(T, {a, d, e}) end end end
	for _, q in cells do
		local id = q.X + q.Y * sx + q.Z * sy; local a = val[id] < 0
		if (val[id + 1] < 0) ~= a then quad(vert[id - sx - sy], vert[id - sy], vert[id], vert[id - sx], not a) end
		if (val[id + sx] < 0) ~= a then quad(vert[id - 1 - sy], vert[id - 1], vert[id], vert[id - sy], not a) end
		if (val[id + sy] < 0) ~= a then quad(vert[id - 1 - sx], vert[id - sx], vert[id], vert[id - 1], not a) end
	end
	-- the markings: every triangle is cut exactly along the edge of the paint
	local tris = {}
	for _, t in T do table.insert(tris, {t[1], t[2], t[3], 0}) end
	for li, layer in s.paint or {} do
		local f, mid, out = {}, {}, {}
		local function F(i) local x = f[i]; if not x then x = field(layer.blobs, layer.k or 0.2, P[i]); f[i] = x end; return x end
		local function cut(i, j)
			local key = i < j and i * 1e6 + j or j * 1e6 + i; local m = mid[key]; if m then return m end
			local a, b = F(i), F(j); local t = a / (a - b)
			table.insert(P, P[i]:Lerp(P[j], t)); table.insert(N, N[i]:Lerp(N[j], t).Unit); m = #P; f[m] = 0; mid[key] = m; return m
		end
		for _, t in tris do
			local ins = {F(t[1]) < 0, F(t[2]) < 0, F(t[3]) < 0}; local n = (ins[1] and 1 or 0) + (ins[2] and 1 or 0) + (ins[3] and 1 or 0)
			if n == 0 then table.insert(out, t) elseif n == 3 then t[4] = li; table.insert(out, t)
			else
				local o = 1; for i = 1, 3 do if ins[i] == (n == 1) then o = i end end   -- the corner that is alone
				local a, b, d = t[o], t[o % 3 + 1], t[(o + 1) % 3 + 1]; local ab, ad = cut(a, b), cut(a, d)
				local ca, cb = n == 1 and li or t[4], n == 1 and t[4] or li
				table.insert(out, {a, ab, ad, ca}); table.insert(out, {ab, b, d, cb}); table.insert(out, {ab, d, ad, cb})
			end
		end
		tris = out
	end
	local a, b = P[1], P[1]; for _, p in P do a = a:Min(p); b = b:Max(p) end
	local center = (a + b) / 2
	local em = AS:CreateEditableMesh()
	local ids, list = {}, {}
	if s.bones then
		for n, p in s.bones do table.insert(list, n) end; table.sort(list)
		for _, n in list do ids[n] = em:AddBone({Name = n, CFrame = CF(s.bones[n] - center), Virtual = false}) end
	end
	local VI, NI, w = {}, {}, s.weight or 0.14
	for i, p in P do
		VI[i] = em:AddVertex(p - center); NI[i] = em:AddNormal(N[i])
		if rigid then em:SetVertexBones(VI[i], {ids.Root}); em:SetVertexBoneWeights(VI[i], {1})
		elseif s.bones then
			local d, low = {}, 1e9
			for _, q in blobs do local e = dist(q, p); if e < (d[q.bone] or 1e9) then d[q.bone] = e end; low = min(low, e) end
			local r = {}
			for n, e in d do local x = exp(-(e - low) / w); if x > 0.02 then table.insert(r, {n, x}) end end
			table.sort(r, function(x, y) return x[2] == y[2] and x[1] < y[1] or x[2] > y[2] end)
			local sum = 0; for k = 1, min(4, #r) do sum += r[k][2] end
			local bi, bw = {}, {}; for k = 1, min(4, #r) do bi[k] = ids[r[k][1]]; bw[k] = r[k][2] / sum end
			em:SetVertexBones(VI[i], bi); em:SetVertexBoneWeights(VI[i], bw)
		end
	end
	local col = {[0] = em:AddColor(s.base or Color3.new(1, 1, 1), 1)}
	for li, l in s.paint or {} do col[li] = em:AddColor(l.color, 1) end
	for _, t in tris do
		if t[1] ~= t[2] and t[2] ~= t[3] and t[1] ~= t[3] then
			local f = em:AddTriangle(VI[t[1]], VI[t[2]], VI[t[3]]); em:SetFaceNormals(f, {NI[t[1]], NI[t[2]], NI[t[3]]}); local k = col[t[4]]; em:SetFaceColors(f, {k, k, k})
		end
	end
	local ok, res, solid = pcall(function() return AS:CreateDataModelContentAsync(Content.fromObject(em)) end)   -- frozen: a fraction of the memory
	local frozen = ok and res == Enum.CreateContentResult.Success
	local part = AS:CreateMeshPartAsync(frozen and solid or Content.fromObject(em)); if frozen then em:Destroy() end
	part.Name = s.name or "Skin"; part.Anchored = true; part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Material = Enum.Material.SmoothPlastic; part.Color = Color3.new(1, 1, 1); part.CastShadow = s.shadow ~= false
	local self = setmetatable({part = part, center = CF(center), bones = {}, rest = {}, tris = #tris, frozen = frozen}, M)
	for _, n in list do local bn = Instance.new("Bone"); bn.Name = n; bn.CFrame = CF(s.bones[n] - center); bn.Parent = part; self.bones[n] = bn; self.rest[n] = bn.CFrame end
	part.Parent = s.parent
	return self
end
function M:place(cf) self.part.CFrame = cf * self.center end
function M:deform(root, D)
	local at = root * self.center; self.part.CFrame = at; local inv = at:Inverse()
	for n, bn in self.bones do local r = self.rest[n]; bn.Transform = r:Inverse() * inv * (D[n] or root) * self.center * r end
end
return M
