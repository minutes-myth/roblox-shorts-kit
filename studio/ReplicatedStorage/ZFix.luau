-- ZFix: finds and fixes z-fighting (coplanar, overlapping faces that point the same way) in a built set.
-- ZFix.scan(root) -> list of {a, b, axis, sign, area}; ZFix.fix(root) -> counts. Works on axis-aligned block parts.
local Z = {}
local EPS = 0.015
local function aligned(cf)
	-- returns world-axis mapping for each local axis if rotation is a multiple of 90 deg, else nil
	local r, u, l = cf.RightVector, cf.UpVector, -cf.LookVector
	local function ax(v)
		local x, y, z = math.abs(v.X), math.abs(v.Y), math.abs(v.Z)
		if x > 0.999 then return 1 elseif y > 0.999 then return 2 elseif z > 0.999 then return 3 end
	end
	local a, b, c = ax(r), ax(u), ax(l)
	if a and b and c then return a, b, c end
end
local function boxOf(p)
	if not p:IsA("Part") or p.Shape ~= Enum.PartType.Block then return nil end
	if p:FindFirstChildOfClass("SpecialMesh") then return nil end
	if p.Transparency >= 1 then return nil end
	local a, b, c = aligned(p.CFrame)
	if not a then return nil end
	local half = { 0, 0, 0 }
	half[a] = p.Size.X / 2; half[b] = p.Size.Y / 2; half[c] = p.Size.Z / 2
	local pos = p.Position
	local mn = { pos.X - half[1], pos.Y - half[2], pos.Z - half[3] }
	local mx = { pos.X + half[1], pos.Y + half[2], pos.Z + half[3] }
	return mn, mx
end
function Z.scan(root)
	local boxes = {}
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") then local mn, mx = boxOf(p); if mn then table.insert(boxes, { p = p, mn = mn, mx = mx }) end end
	end
	-- bucket faces by (axis, sign, plane)
	local buckets = {}
	for _, b in ipairs(boxes) do
		for axis = 1, 3 do
			for _, sign in ipairs({ -1, 1 }) do
				local plane = sign > 0 and b.mx[axis] or b.mn[axis]
				local key = axis .. ":" .. sign .. ":" .. math.floor(plane / 0.05 + 0.5)
				local bk = buckets[key]; if not bk then bk = {}; buckets[key] = bk end
				table.insert(bk, { b = b, plane = plane })
			end
		end
	end
	local hits, seen = {}, {}
	for key, list in pairs(buckets) do
		if #list > 1 then
			local axis = tonumber(key:sub(1, 1)); local sign = tonumber(key:match("^%d:(%-?%d)"))
			local o1, o2 = (axis % 3) + 1, ((axis + 1) % 3) + 1
			for i = 1, #list do for j = i + 1, #list do
				local A, B = list[i], list[j]
				if math.abs(A.plane - B.plane) < EPS and A.b.p ~= B.b.p then
					local w = math.min(A.b.mx[o1], B.b.mx[o1]) - math.max(A.b.mn[o1], B.b.mn[o1])
					local h = math.min(A.b.mx[o2], B.b.mx[o2]) - math.max(A.b.mn[o2], B.b.mn[o2])
					if w > 0.05 and h > 0.05 then
						local id = tostring(A.b.p:GetDebugId()) .. tostring(B.b.p:GetDebugId()) .. key
						if not seen[id] then seen[id] = true; table.insert(hits, { a = A.b, b = B.b, axis = axis, sign = sign, area = w * h }) end
					end
				end
			end end
		end
	end
	return hits
end
local function same(p, q) return (p.Position - q.Position).Magnitude < 0.01 and (p.Size - q.Size).Magnitude < 0.01 and p.Color == q.Color end
function Z.fix(root, nudge)
	nudge = nudge or 0.03
	local removed, moved = 0, 0
	for pass = 1, 4 do
		local hits = Z.scan(root)
		if #hits == 0 then break end
		local done = {}
		for _, h in ipairs(hits) do
			local p, q = h.a.p, h.b.p
			if p.Parent and q.Parent and not done[p] and not done[q] then
				if same(p, q) then q:Destroy(); removed += 1; done[p] = true
				else
					-- move the part with the smaller extent along this axis (the "decor" piece) out along the shared normal
					local ext = function(b) return b.mx[h.axis] - b.mn[h.axis] end
					local small = (ext(h.a) <= ext(h.b)) and p or q
					local off = Vector3.zero
					if h.axis == 1 then off = Vector3.new(h.sign * nudge, 0, 0) elseif h.axis == 2 then off = Vector3.new(0, h.sign * nudge, 0) else off = Vector3.new(0, 0, h.sign * nudge) end
					small.CFrame = small.CFrame + off
					moved += 1; done[small] = true
				end
			end
		end
	end
	return { removed = removed, moved = moved, left = #Z.scan(root) }
end
-- fix with several nudge sizes until nothing is left (a nudge can land a piece on another plane)
function Z.clean(root)
	local tot = { removed = 0, moved = 0, left = 0 }
	for _, n in ipairs({ 0.03, 0.047, 0.021, 0.063, 0.037 }) do
		local r = Z.fix(root, n)
		tot.removed += r.removed; tot.moved += r.moved; tot.left = r.left
		if r.left == 0 then break end
	end
	return tot
end
-- the clean to use on a finished set: a plain clean once sank a whole mall floor under the ground. Every part that moved or grew more than
-- maxMove goes back where it was, and big surfaces (floors, tiles, walls) are never touched: tiles lie only a hair above their slab. Returns pairs before, pairs left, parts put back. Look at a still of every room afterwards.
function Z.safe(set, maxMove)
	maxMove = maxMove or 0.06; local was, before, back = {}, #Z.scan(set), 0
	for _, p in set:GetDescendants() do if p:IsA("BasePart") then was[p] = {p.CFrame, p.Size} end end
	Z.clean(set)
	for p, q in was do local s = {q[2].X, q[2].Y, q[2].Z}; table.sort(s)
		if p.Parent and ((s[2] > 2 and (p.CFrame ~= q[1] or p.Size ~= q[2])) or (p.Position - q[1].Position).Magnitude > maxMove or (p.Size - q[2]).Magnitude > maxMove * 2) then p.CFrame, p.Size = q[1], q[2]; back += 1 end end
	return before, #Z.scan(set), back
end
return Z
