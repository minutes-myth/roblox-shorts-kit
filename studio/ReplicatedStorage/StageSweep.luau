-- StageSweep: the checks to run on a FilmKit film before showing the film (bodies through bodies or the set, static faces).
-- local W = require(game.ReplicatedStorage.ShortsKit.StageSweep:Clone())
-- W.clips(S, t0, t1, castFolder, fps)  -> lines "A x B  depth  from-to"  (run in windows of ~25 s)
-- W.faces(S, shotStarts, length, names) -> per shot: what each face does (face swaps, or mouth and eye movement)
local W = {}
local Clip = require(game.ReplicatedStorage.ShortsKit.ClipCheck:Clone())
local BODY = {"Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg"}
local function box(part, name)
	local s = part.Size
	if name == "Head" then s = Vector3.new(1.2, 1.2, 1.2) end
	return part.CFrame, s / 2
end
local function pen(c1, h1, c2, h2)
	local A = {c1.XVector, c1.YVector, c1.ZVector}; local B = {c2.XVector, c2.YVector, c2.ZVector}
	local axes = {}
	for i = 1, 3 do table.insert(axes, A[i]); table.insert(axes, B[i]) end
	for i = 1, 3 do for j = 1, 3 do local x = A[i]:Cross(B[j]); if x.Magnitude > 1e-4 then table.insert(axes, x.Unit) end end end
	local d, best = c2.Position - c1.Position, 1e9
	local a, b = {h1.X, h1.Y, h1.Z}, {h2.X, h2.Y, h2.Z}
	for _, ax in axes do
		local r = 0
		for i = 1, 3 do r += a[i] * math.abs(A[i]:Dot(ax)) + b[i] * math.abs(B[i]:Dot(ax)) end
		local o = r - math.abs(d:Dot(ax))
		if o <= 0 then return 0 end
		best = math.min(best, o)
	end
	return best
end
W.pen = pen

local function live(S, t)
	local out = {}
	for _, n in S.order do
		local a = S.actors[n]
		if a:v("on", t) and a.m:FindFirstChild("Torso") and a.m.Torso.Position.Y > -20 then table.insert(out, {n, a.m}) end
	end
	return out
end

function W.clips(S, t0, t1, cast, fps, minSet, minBody)
	local worst = {}
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = {cast, S:propFolder()}
	local function note(key, depth, t)
		local w = worst[key]
		if not w then w = {depth, t, t}; worst[key] = w end
		if depth > w[1] then w[1] = depth end
		w[3] = t
	end
	for i = 0, math.floor((t1 - t0) * (fps or 10)) do
		local t = t0 + i / (fps or 10)
		S:apply(t)
		local l = live(S, t)
		for x = 1, #l do
			for y = x + 1, #l do
				for _, p in BODY do
					for _, q in BODY do
						local c1, h1 = box(l[x][2][p], p)
						local c2, h2 = box(l[y][2][q], q)
						local d = pen(c1, h1, c2, h2)
						if d > (minBody or 0.5) then note(l[x][1] .. " " .. p .. " x " .. l[y][1] .. " " .. q, d, t) end
					end
				end
			end
			for _, p in BODY do
				local part = l[x][2][p]
				for _, hit in workspace:GetPartsInPart(part, op) do
					if hit:IsA("BasePart") and hit.Transparency < 0.9 and not hit:IsA("Terrain") then
						local c1, h1 = box(part, p)
						local d = pen(c1, h1, hit.CFrame, hit.Size / 2)
						if d > (minSet or 0.45) then note(l[x][1] .. " " .. p .. " x set " .. (hit.Parent and hit.Parent.Name or "") .. "." .. hit.Name, d, t) end
					end
				end
			end
		end
	end
	local out = {}
	for k, w in worst do table.insert(out, string.format("%s  %.2f  %.2f-%.2f", k, w[1], w[2], w[3])) end
	table.sort(out)
	return out
end

local MOUTH = {"JawDrop", "LeftLipCornerPuller", "RightLipCornerPuller", "Pucker", "LeftLipStretcher", "Funneler"}
local EYES = {"LeftEyeClosed", "RightEyeClosed", "LeftCheekRaiser", "LeftEyeUpperLidRaiser", "LeftBrowLowerer", "LeftInnerBrowRaiser"}
function W.faces(S, starts, length, names)
	local out = {}
	for i, s in starts do
		local e = starts[i + 1] or length
		local line = {string.format("#%d %.2f", i, s)}
		for _, n in names do
			local a = S.actors[n]
			local memes, lo, hi, seen = {}, {}, {}, false
			local t = s + 0.03
			while t < e - 0.02 do
				if a:v("on", t) then
					seen = true
					if a.faces then
						local f = tostring(a:v("face", t))
						if memes[#memes] ~= f then table.insert(memes, f) end
					elseif a.fc then
						S:apply(t)
						for _, set in {MOUTH, EYES} do
							for _, p in set do
								local v = a.fc[p]
								lo[p] = math.min(lo[p] or v, v); hi[p] = math.max(hi[p] or v, v)
							end
						end
					end
				end
				t += 0.08
			end
			if seen then
				if a.faces then
					table.insert(line, n .. "=" .. table.concat(memes, ">"))
				else
					local function span(set) local m = 0; for _, p in set do if hi[p] then m = math.max(m, hi[p] - lo[p]) end end; return m end
					table.insert(line, string.format("%s mouth %.2f eyes %.2f", n, span(MOUTH), span(EYES)))
				end
			end
		end
		table.insert(out, table.concat(line, "  "))
	end
	return out
end
return W
