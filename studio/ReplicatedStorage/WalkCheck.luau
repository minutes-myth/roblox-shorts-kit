--!nocheck
-- WalkCheck: proves every walk of a finished film (Edit mode, after the show is built with BodyKit).
-- print(require(RS.ShortsKit.WalkCheck:Clone())(S))   S = the stage, S.body = the BodyKit
-- For each gait: does a planted foot stay on its spot, does the standing leg swing against the travel (never in reverse)?
-- PASS needs slide <= 0.3 studs/s on average, 0 wrong frames, no foot under the floor.
return function(S)
	local dt, out, bad = 1 / 60, {}, 0
	local function foot(a, k) local l = a.m[k]; return (l.CFrame * CFrame.new(0, -l.Size.Y / 2, 0)).Position end
	for _, g in S.body.gaits do
		local a = S.actors[g.name]
		local slide, n, wrong, low = 0, 0, 0, 9
		local p, o
		for t = g.t0 + 0.05, g.t1 - 0.05, dt do
			S:apply(t)
			local f, H = {foot(a, "Right Leg"), foot(a, "Left Leg")}, a.m.HumanoidRootPart.Position
			local y0 = (S.PA or S.P)[a:v("pl", t)].Position.Y + a:v("y", t) + 3 - 1.5 * a.m.Torso.Size.Y   -- a scaled body stands higher: 1.2 = y 0.6
			if a:v("on", t) == false then p, o = nil, nil; continue end   -- off the picture: nothing to judge
			if p then
				local v = (H - o) / dt; v = Vector3.new(v.X, 0, v.Z)
				for i = 1, 2 do
					local h = f[i].Y - y0
					low = math.min(low, h)
					if h < 0.09 and p[i].Y - y0 < 0.09 and v.Magnitude > 1 then
						local d = f[i] - p[i]
						slide += Vector3.new(d.X, 0, d.Z).Magnitude / dt; n += 1
						if ((f[i] - H) - (p[i] - o)):Dot(v) >= 0 then wrong += 1 end
					end
				end
			end
			p, o = f, H
		end
		local s = slide / math.max(n, 1)
		local ok = s <= 0.3 and wrong == 0 and low > -0.05
		if not ok then bad += 1 end
		table.insert(out, string.format("%s %s %s %.2f-%.2f: %.1f studs at %.1f/s, slide %.2f, wrong way %d, lowest foot %.2f", ok and "ok  " or "FAIL", g.name, g.kind, g.t0, g.t1, g.tot, g.v, s, wrong, low))
	end
	S:apply(0)
	return (bad == 0 and "PASS" or bad .. " FAILED") .. "\n" .. table.concat(out, "\n")
end
