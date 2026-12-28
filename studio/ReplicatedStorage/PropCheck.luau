--!nocheck
-- PropCheck: nobody walks, sits or falls THROUGH furniture, walls or props.
-- Edit mode, needs a built show S:   print(require(RS.ShortsKit.PropCheck:Clone())(S, {ignore = {"ATagM"}, max = 0.2, from = 0, to = S.LEN}))
-- Every body part of every actor, 15 times a second, against the world, the crowd and the props of the film. A line = who, which limb, what it goes into, when, how deep.
-- Outdoor sets with many parts: give the model the attribute Outdoors = true (its parts must have CanQuery on).
-- Held things, worn things, beams and hearts belong in `ignore` (part or model names). A floor or a lawn is never listed; soft contact up to `max` is fine.
return function(S, o)
	o = o or {}
	local RSI = game.ReplicatedStorage.ShortsKit
	local deep = require(RSI.HitCheck:Clone()).deep
	local LIMBS = {"Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Head"}
	local skip = {}; for _, n in o.ignore or {} do skip[n] = true end
	local world = {workspace.World}; for _, n in o.also or {} do local m = workspace:FindFirstChild(n); if m then table.insert(world, m) end end
	local pr = OverlapParams.new(); pr.FilterType = Enum.RaycastFilterType.Include; pr.FilterDescendantsInstances = world; pr.MaxParts = 60
	-- rooms are built with CanQuery off: without this their walls were not checked at all
	local was = {}; for _, m in workspace.World:GetChildren() do if not m:GetAttribute("Outdoors") then for _, p in m:GetDescendants() do if p:IsA("BasePart") and not p.CanQuery and p.Transparency < 0.6 then p.CanQuery = true; table.insert(was, p) end end end end
	local props = {}
	for _, p in S:propFolder():GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.6 then
			local ok, q = true, p; while q and q ~= S:propFolder() do if skip[q.Name] then ok = false end; q = q.Parent end
			if ok then table.insert(props, p) end
		end
	end
	local function title(p) local m = p:FindFirstAncestorWhichIsA("Model"); return (m and m.Name .. "." or "") .. p.Name end
	local runs, cur, hz = {}, {}, o.hz or 15
	for i = math.floor((o.from or 0) * hz), math.floor((o.to or S.LEN) * hz) - 1 do
		local t = i / hz; S:apply(t); if i % 20 == 0 then task.wait() end
		for n, a in S.actors do if a:v("on", t) ~= false then
			local root = a.m.Torso.Position
			local near = {}
			for _, p in props do if (p.Position - root).Magnitude < 5 + p.Size.Magnitude / 2 then table.insert(near, p) end end
			for _, ln in LIMBS do local l = a.m:FindFirstChild(ln); if l then
				local function hit(p)
					if p.Transparency > 0.6 or p.LocalTransparencyModifier > 0.6 or skip[p.Name] or p:IsDescendantOf(a.m) then return end
					local d = deep(l, p); if d <= (o.max or 0.2) then return end
					local key = n:sub(4) .. " " .. ln .. " in " .. title(p); local c = cur[key]
					if c and t - c[2] < 0.2 then c[2] = t; if d > c[3] then c[3] = d; c[5] = t end else c = {t, t, d, key, t}; cur[key] = c; table.insert(runs, c) end
				end
				for _, p in workspace:GetPartsInPart(l, pr) do if not (p.Size.X * p.Size.Z > 300 and p.Size.Y < 6) then hit(p) end end
				for _, p in near do hit(p) end
			end end
		end end
	end
	table.sort(runs, function(x, y) return x[1] < y[1] end)
	local out = {}; for _, r in runs do table.insert(out, string.format("%.2f-%.2f depth %.2f@%.2f %s", r[1], r[2], r[3], r[5], r[4])) end
	for _, p in was do p.CanQuery = false end
	-- walls and doors first: nobody ever goes through one; two people who do not fit a door go one after the other
	local w, rest = {}, {}; for _, l in out do if l:find("Wall") or l:find("Door") or l:find("Wain") then table.insert(w, "WALL " .. l) else table.insert(rest, l) end end; out = table.move(rest, 1, #rest, #w + 1, w)
	S:apply(0)
	return #out == 0 and "PROPS PASS" or "PROPS: " .. #out .. "\n" .. table.concat(out, "\n")
end
