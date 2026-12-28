--!nocheck
-- HitCheck: gates before anybody watches. Edit mode, needs a built show S.
--   local H = require(RSI.HitCheck:Clone())
--   H.silent("Demo", S)  -> every burst / puff / spray / shake in <Prefix>A..E with no sound within 0.12 s (must list nothing)
--   H.heads(S)            -> every arm or leg that goes into a head (own or the other's), with times and depth in studs
--   H.runs(S, list)       -> list from `shot_plan.py runs stories/<slug>`: where the narration says running or chasing, somebody must
--                            really RUN: a:walk(t0, t1, {run = true}) with the path keyed at 9 studs/s or more
-- A raised arm brushing its OWN hair is normal for blocky arms; a limb deep in the OTHER one's head is a real fault.
local H = {}
function H.silent(prefix, S)
	local RSI = game.ReplicatedStorage.ShortsKit
	local T, out = {}, {}
	for _, c in require(RSI[prefix .. "Sfx"]:Clone()).list(S) do table.insert(T, c.t) end
	for _, l in {"A", "B", "C", "D", "E"} do
		local mod = RSI:FindFirstChild(prefix .. l)
		if mod then
			for k, t in mod.Source:gmatch("[MS][%.:](%a+)%((%d+%.%d+),") do
				if k == "burst" or k == "puff" or k == "spray" or k == "shake" then
					t = tonumber(t); local best = 9
					for _, x in T do best = math.min(best, math.abs(x - t)) end
					if best > 0.12 then table.insert(out, string.format("%s %s %.2f has no sound", mod.Name, k, t)) end
				end
			end
		end
	end
	return #out == 0 and "SOUND PASS, " .. #T .. " cues" or table.concat(out, "\n")
end
function H.runs(S, list)
	local out = {}
	for _, q in list do
		local best, slow = nil, 0
		for _, g in S.body.gaits do
			if g.t0 < q[2] - 0.2 and g.t1 > q[1] + 0.2 then
				if g.hard and g.v >= 9 then best = g else slow = math.max(slow, g.v) end
			end
		end
		if not best then table.insert(out, string.format("%.2f-%.2f says running, but nobody runs (fastest %.1f studs/s; needs run = true and 9 or more)", q[1], q[2], slow)) end
	end
	return #out == 0 and "RUN PASS, " .. #list .. " running shots" or table.concat(out, "\n")
end
function H.heads(S, minDepth)
	minDepth = minDepth or 0.12
	local runs, cur = {}, {}
	for i = 0, math.floor(S.LEN * 10) - 1 do
		local t = i / 10
		S:apply(t); if i % 60 == 0 then task.wait() end
		for an, a in S.actors do for hn, h in S.actors do
			if a:v("on", t) ~= false and h:v("on", t) ~= false and a:v("pl", t) == h:v("pl", t) then
				for _, l in {"Left Arm", "Right Arm", "Left Leg", "Right Leg"} do
					local deep = 0
					for y = -1, 1, 0.25 do for _, x in {-0.4, 0, 0.4} do for _, z in {-0.4, 0, 0.4} do
						local p = h.m.Head.CFrame:PointToObjectSpace(a.m[l].CFrame * Vector3.new(x, y, z))
						deep = math.max(deep, math.min(0.58 - math.abs(p.X), 0.55 - math.abs(p.Y), 0.55 - math.abs(p.Z)))
					end end end
					if deep > minDepth then
						local key = an .. " " .. l .. " in " .. (an == hn and "own" or hn) .. " head"
						local c = cur[key]
						if c and t - c[2] < 0.15 then c[2] = t; c[3] = math.max(c[3], deep) else c = {t, t, deep, key}; cur[key] = c; table.insert(runs, c) end
					end
				end
			end
		end end
	end
	local out = {}
	for _, r in runs do table.insert(out, string.format("%.1f-%.1f depth %.2f %s", r[1], r[2], r[3], r[4])) end
	S:apply(0)
	return #out == 0 and "HEADS PASS" or table.concat(out, "\n")
end
-- H.limbs(S): limbs of two people must touch, never pass through each other.
local PARTS = {"Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}
local function deep(a, b)
	local A, B, ha, hb = a.CFrame, b.CFrame, a.Size / 2, b.Size / 2
	local d = B.Position - A.Position
	if d.Magnitude > ha.Magnitude + hb.Magnitude then return 0 end
	local ax, bx = {A.RightVector, A.UpVector, A.LookVector}, {B.RightVector, B.UpVector, B.LookVector}
	local best = 9
	local function test(n)
		if n.Magnitude < 1e-3 then return true end
		n = n.Unit
		local ra = math.abs(n:Dot(ax[1])) * ha.X + math.abs(n:Dot(ax[2])) * ha.Y + math.abs(n:Dot(ax[3])) * ha.Z
		local rb = math.abs(n:Dot(bx[1])) * hb.X + math.abs(n:Dot(bx[2])) * hb.Y + math.abs(n:Dot(bx[3])) * hb.Z
		local o = ra + rb - math.abs(d:Dot(n)); if o <= 0 then return false end
		best = math.min(best, o); return true
	end
	for i = 1, 3 do if not test(ax[i]) or not test(bx[i]) then return 0 end end
	for i = 1, 3 do for j = 1, 3 do if not test(ax[i]:Cross(bx[j])) then return 0 end end end
	return best
end
H.deep = deep
function H.limbs(S, max, t0, t1)
	max = max or 0.15
	local names, cur, runs = {}, {}, {}
	for n in S.actors do table.insert(names, n) end; table.sort(names)
	for i = math.floor((t0 or 0) * 10), math.floor((t1 or S.LEN) * 10) - 1 do
		local t = i / 10; S:apply(t); if i % 60 == 0 then task.wait() end
		for p = 1, #names do for q = p + 1, #names do
			local a, b = S.actors[names[p] ], S.actors[names[q] ]
			if a:v("on", t) ~= false and b:v("on", t) ~= false and a:v("pl", t) == b:v("pl", t) then
				for _, x in PARTS do for _, y in PARTS do
					local d = deep(a.m[x], b.m[y])
					if d > max then
						local key = names[p]:sub(4, 5) .. " " .. x .. " in " .. names[q]:sub(4, 5) .. " " .. y
						local c = cur[key]
						if c and t - c[2] < 0.15 then c[2] = t; c[3] = math.max(c[3], d) else c = {t, t, d, key}; cur[key] = c; table.insert(runs, c) end
					end
				end end
			end
		end end
	end
	local out = {}
	for _, r in runs do table.insert(out, string.format("%.1f-%.1f depth %.2f %s", r[1], r[2], r[3], r[4])) end
	S:apply(0)
	return #out == 0 and "LIMBS PASS" or "LIMBS FAIL " .. #out .. "\n" .. table.concat(out, "\n")
end
-- H.touch(S, {max = 0.08, air = {{t0, t1, "DAD", "l"}}}): a hand that is keyed to something REALLY touches it. For every stretch where a hand is aimed
-- (rw / lw over 0.97) it measures the gap from the hand's end to the nearest visible thing that is not himself: props, cloth (bones), furniture, floor, the other person.
-- FAIL lines: who, which hand, when, the worst gap in studs, the nearest thing. "arm too short" = the target is out of reach. Hands that point, wave or hang in
-- the air on purpose: look at the still, then put them in `air`. A static mesh is measured by its collision shape, so a hollow or curved one still needs a close still.
-- H.faces(S): every face the film asks for is on that actor (a missing one switched somebody's whole head off)
function H.faces(S)
	local out = {}
	for n, a in S.actors do local f = a.m:FindFirstChild("Faces"); if f or a.drawn then local seen = {}
		for i = 0, math.floor(S.LEN * 30) do local t = i / 30; local q = a:v("on", t) ~= false and a:v("face", t); if q and not seen[q] then seen[q] = true; if (f and not f:FindFirstChild(q)) or (a.drawn and q ~= "rest" and not require(game.ReplicatedStorage.ShortsKit.FaceKit).has(q)) then table.insert(out, string.format("%.2f %s has no face %s", t, n, q)) end end end
	end end
	return #out == 0 and "FACES PASS" or "FACES FAIL " .. #out .. "\n" .. table.concat(out, "\n")
end
-- H.soles(S): shoe soles that look straight into the lens (two flat black boxes in the picture). Turn the body so the legs show from the side.
function H.soles(S, o)
	o = o or {}; local out, open, c = {}, {}, workspace.CurrentCamera
	for i = 0, math.floor(S.LEN * 10) do local t = i / 10; S:apply(t); if i % 40 == 0 then task.wait() end
		for n, a in S.actors do local hit = false
			if a:v("on", t) ~= false then for _, l in {"Right Leg", "Left Leg"} do local p = a.m:FindFirstChild(l)
				if p and p.Transparency < 0.5 then local at = p.CFrame * Vector3.new(0, -p.Size.Y / 2, 0); local d = c.CFrame.Position - at; local v, on = c:WorldToViewportPoint(at)
					if on and v.Z < (o.near or 26) and -p.CFrame.UpVector:Dot(d.Unit) > (o.dot or 0.88) then hit = true end end end end
			if hit and not open[n] then open[n] = t elseif not hit and open[n] then if t - open[n] > 0.25 then table.insert(out, string.format("%.1f-%.1f %s", open[n], t, n)) end; open[n] = nil end end end
	return #out == 0 and "SOLES PASS" or "SOLES LOOK " .. #out .. "\n" .. table.concat(out, "\n")
end
function H.touch(S, o)
	o = o or {}; local max, V3 = o.max or 0.08, Vector3.new
	local PTS = {}; for _, x in {-0.5, 0, 0.5} do for _, z in {-0.5, 0, 0.5} do table.insert(PTS, V3(x, -1, z)); table.insert(PTS, V3(x, -0.6, z)) end end
	local pr = OverlapParams.new(); pr.MaxParts = 200; pr.FilterType = Enum.RaycastFilterType.Include; pr.FilterDescendantsInstances = {workspace.World}
	local runs, cur = {}, {}
	local function shown(p) return p:IsA("BasePart") and p.Transparency < 0.6 and p.LocalTransparencyModifier < 0.6 and p.Size.Magnitude > 0.05 end
	local function gapTo(p, pts)
		local bones = {}; for _, b in p:GetChildren() do if b:IsA("Bone") then table.insert(bones, b) end end
		local best = 99
		if #bones > 3 then   -- cloth: its bones are the real surface points; half their spacing is the cloth between them
			local pos = {}; for i, b in p:GetDescendants() do if b:IsA("Bone") then table.insert(pos, b.TransformedWorldCFrame.Position) end end
			local sp = 99; for i = 2, #pos do sp = math.min(sp, (pos[i] - pos[1]).Magnitude) end
			for _, q in pts do for _, b in pos do best = math.min(best, (q - b).Magnitude) end end
			return math.max(0, best - math.min(sp * 0.6, 0.45))
		end
		for _, q in pts do
			local l = p.CFrame:PointToObjectSpace(q); local h = p.Size / 2
			local d = V3(math.max(math.abs(l.X) - h.X, 0), math.max(math.abs(l.Y) - h.Y, 0), math.max(math.abs(l.Z) - h.Z, 0)).Magnitude
			if d < best and p:IsA("MeshPart") then local ok, c = pcall(p.GetClosestPointOnSurface, p, q); if ok and d > 0 then d = math.max(d, (c - q).Magnitude) end end
			best = math.min(best, d)
		end
		return best
	end
	for i = math.floor((o.from or 0) * 15), math.floor((o.to or S.LEN) * 15) - 1 do
		local t = i / 15; S:apply(t); if i % 20 == 0 then task.wait() end
		for n, a in S.actors do if a:v("on", t) ~= false then for _, s in {"r", "l"} do
			if (a:v(s .. "w", t) or 0) > 0.97 then
				local skip = false; for _, w in o.air or {} do if t >= w[1] and t <= w[2] and (not w[3] or w[3] == n) and (not w[4] or w[4] == s) then skip = true end end
				if not skip then
					local arm = a.m[s == "r" and "Right Arm" or "Left Arm"]; local pts = {}; for _, q in PTS do table.insert(pts, arm.CFrame * (q * V3(arm.Size.X, arm.Size.Y / 2, arm.Size.Z))) end
					local hand = pts[1]:Lerp(pts[#pts], 0.5); local best, what = 9, "nothing near"
					local big = a.m.Torso.Size.Y / 2; local reach = (a.gap and a.gap[s] or 0) - 1.58 * (big - 1); local short = reach > 0.12 * big   -- his own head counts only when the arm is long enough: a hand that falls short beside his face still hovers
					if not short then for _, q in pts do local l = a.m.Head.CFrame:PointToObjectSpace(q); local d = V3(math.max(math.abs(l.X) - 0.6, 0), math.max(math.abs(l.Y) - 0.6, 0), math.max(math.abs(l.Z) - 0.6, 0)).Magnitude; if d < best then best, what = d, "his own head" end end end
					local function try(p) if shown(p) and not p:IsDescendantOf(a.m) then local d = gapTo(p, pts); if d < best then best, what = d, p.Name end end end
					for _, p in S:propFolder():GetDescendants() do if p:IsA("BasePart") and (#p:GetChildren() > 3 or (p.Position - hand).Magnitude < p.Size.Magnitude / 2 + 2) then try(p) end end
					for m, b in S.actors do if m ~= n and b:v("on", t) ~= false and (b.m.Torso.Position - hand).Magnitude < 6 then for _, p in b.m:GetDescendants() do if p:IsA("BasePart") then try(p) end end end end
					if best > 0.01 then for _, p in workspace:GetPartBoundsInRadius(hand, 2, pr) do try(p) end end
					local key = n .. s; local c = cur[key]
					if not c or t - c[2] > 0.1 then c = {t, t, 0, what, t, 0, 0, n:gsub("^%a+_", "") .. (s == "r" and " right" or " left") .. " hand"}; cur[key] = c; table.insert(runs, c) end
					c[2] = t; c[6] += 1; if best > max then c[7] += 1 end; if best > c[3] then c[3], c[4], c[5] = best, what, t end
					if short then c.short = math.max(c.short or 0, reach) end
				end
			end
		end end end
	end
	table.sort(runs, function(x, y) return x[1] < y[1] end); local out = {}
	for _, c in runs do if c[7] > 1 then table.insert(out, string.format("%.2f-%.2f %s hovers %.2f@%.2f (%d%% of the time), nearest %s%s", c[1], c[2], c[8], c[3], c[5], c[7] / c[6] * 100, c[4], c.short and string.format(", arm too short by %.2f", c.short) or "")) end end
	S:apply(0); return #out == 0 and "TOUCH PASS, " .. #runs .. " holds" or "TOUCH FAIL " .. #out .. " of " .. #runs .. " holds\n" .. table.concat(out, "\n")
end
return H
