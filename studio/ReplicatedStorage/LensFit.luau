--!nocheck
-- LensFit: per shot, widens the lens just enough that every head in the shot sits inside the 3:4 frame. Call it last, after BodyKit has baked:
--   S.fitReport = require(RSI.LensFit:Clone())(S, {skip = {3.46, 7.3}, only = {[16.14] = {"BO"}}})
-- skip = shot starts that are framed by hand (a thing, a flight or a crowd fills the picture); only = the people who must be whole in that shot.
-- A line that says STILL CUT = the shot itself is wrong: move its camera back.
local ASPECT, RADIUS, MARGIN, MAXFOV = 1079 / 1420, 15, 0.10, 72
return function(S, o)
	o = o or {}; S.fovFit = nil
	local skip = {}; for _, t in o.skip or {} do skip[t] = true end
	local only = o.only or {}
	local cam, out, report = workspace.CurrentCamera, {}, {}
	for i, t0 in S.CUTS do
		local t1 = S.CUTS[i + 1] or S.LEN; local d = t1 - t0
		local ratio, worst = 1, 0
		if not skip[t0] then
			local who = only[t0]; if not who then who = {}; for n in S.actors do table.insert(who, n) end end
			for k = 0, 10 do
				local t = math.min(t0 + 0.28 + math.max(d - 0.4, 0) * k / 10, S.LEN - 0.05); S:apply(t)
				local cf, fov, at, need = cam.CFrame, cam.FieldOfView, cam.Focus.Position, 0
				for _, n in who do
					local a = S.actors[n]
					if a and a.tr:val("on", t) then
						local hp = a.m.Head.Position
						if (hp - at).Magnitude <= RADIUS then
							local p = cf:PointToObjectSpace(hp); local z = -p.Z; local th = math.tan(math.rad(fov) / 2)
							-- somebody completely outside the picture is not in this shot (a person who is still to walk in)
							local away = (math.abs(p.X) - 1.0) >= z * th * ASPECT or (math.abs(p.Y) - 0.9) >= z * th
							if z > 0.5 and not away then need = math.max(need, math.max((math.abs(p.Y) + 0.9) / z, (math.abs(p.X) + 0.8) / (z * ASPECT)) / (1 - MARGIN)) end
						end
					end
				end
				if need > 0 then
					local nf = math.deg(2 * math.atan(need)); ratio = math.max(ratio, nf / fov); worst = math.max(worst, nf)
					if fov * ratio > MAXFOV then ratio = MAXFOV / fov end
				end
			end
		end
		if ratio > 1.005 then
			table.insert(out, {t0, t1, ratio})
			table.insert(report, string.format("#%d %.2f: lens x%.2f (needs %.0f deg)%s", i, t0, ratio, worst, worst > MAXFOV and "  STILL CUT" or ""))
		end
	end
	S.fovFit = out
	return report
end
