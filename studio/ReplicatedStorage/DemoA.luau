--!nocheck
-- DemoA: the four shots of the demo film. Place `yard`: x = right in the picture, d = away from the camera. The plate is at x 1.0, height 2.76, d 0.3.
-- yaw 0 = faces the camera, 90 = faces right, -90 = faces left.
local V, CF, A, rad, sin = Vector3.new, CFrame.new, CFrame.Angles, math.rad, math.sin
return function(S)
	local M, K = S.M, S.K
	local bo, mia = M.a("BO"), M.a("MIA")
	local rgb = Color3.fromRGB
	-- ===== the prop: a cookie as wide as a hand, front = -Z =====
	local lib = game.ReplicatedStorage.ShortsKit.Props
	for _, n in {"DCookie", "DCookieBit"} do
		local was = lib:FindFirstChild(n); if was then was:Destroy() end
		local m = Instance.new("Model"); m.Name = n; m.WorldPivot = CF(); m.Parent = lib
		M.part(m, "Dough", V(0.22, 1, 1), CF() * A(0, rad(90), 0), rgb(222, 160, 92), "cyl")
		for i, q in {{-0.2, 0.2}, {0.22, 0.1}, {0, -0.22}, {-0.28, -0.1}, {0.1, 0.32}} do M.part(m, "Chip", V(0.17, 0.17, 0.3), CF(q[1], q[2], 0) * A(0, 0, i), rgb(92, 56, 40), "egg") end
	end
	local plate = CF(M.w("yard", 1.0, 2.87, 0.3)) * A(rad(90), 0, 0)
	local function hold(who, side) return function() return S:hand(who, side) * CF(0, -0.32, 0) * A(0, rad(90), 0) end end

	-- ===== 1. 0.00 the last cookie: he sees it and walks to the table =====
	M.stand(bo, 0, "yard", -5, -0.6, 90, {face = "happy", look = "ahead"})
	bo:to(0, 1.75, {x = -1.35}, "io"); bo:walk(0, 1.75)
	bo:to(1.75, 0, {face = "gummy"}); bo:to(1.7, 0.3, {hp = 12, yaw = 72}, "io")
	bo:to(2.05, 0.1, {drop = 0.12}, "io"); M.hop(bo, 2.16, 0.5)                                   -- a small jump for joy
	bo:to(2.16, 0.16, {drop = 0, rf = 60, lf = 60}, "out"); bo:to(2.34, 0.2, {rf = 0, lf = 0}, "io")
	S:prop("DCookie", 0, 3.16, function() return plate end)
	M.cam(0, 2.6, "yard", V(-1.4, 4.4, -14.5), V(-1.3, 3.2, 0), 44, V(-0.3, 4.2, -12.6), V(-0.1, 3.2, 0))

	-- ===== 2. 2.60 he takes it, and just as he opens his mouth she walks in =====
	M.stand(bo, 2.6, "yard", -1.35, -0.6, 70, {face = "smile", look = "ahead", hp = 10})
	bo:to(2.7, 0.4, {lean = 14}, "io"); bo:to(3.36, 0.36, {lean = 0, x = -2.2, d = -1}, "sine")      -- he leans in for it, and takes a step back
	M.reach(bo, 2.78, "r", function() return plate.Position + V(0, 0.2, 0) end, 0.36)             -- the hand really lands on the cookie at 3.14
	S:prop("DCookie", 3.16, 6.9, hold("BO", "r"))
	bo:to(3.2, 0, {face = "gummy", look = "cam"})
	bo:to(3.36, 0.2, {rw = 0}, "io"); bo:to(3.36, 0.36, {rf = 112, ro = -8, hp = 0}, "back"); bo:to(3.6, 0.36, {yaw = 20}, "io")
	bo:to(4.1, 0, {face = "chomp"})
	M.off(mia, 0); M.stand(mia, 2.6, "yard", 9.5, 1.6, -90, {face = "angry", look = "BO"})
	mia:to(3.3, 1.5, {x = 5.4}, "io"); mia:walk(3.3, 4.8, {girl = true})
	M.cam(2.6, 4.9, "yard", V(1.5, 4.7, -14.6), V(1.2, 3.4, 0), 46, V(1.9, 4.7, -14.2), V(1.6, 3.5, 0))

	-- ===== 3. 4.90 "Mine!": she points at him =====
	M.stand(mia, 4.9, "yard", 5.4, 1, -52, {face = "angry", look = "BO"})
	mia:to(5.0, 0.12, {rf = -18, drop = 0.08}, "io"); mia:to(5.14, 0.14, {rf = 96, drop = 0, lean = 7}, "back")   -- wind-up, then the arm snaps out
	mia:to(5.2, 0, {face = "scream"}); mia:to(5.74, 0.1, {rf = 74, drop = 0.08}, "io"); mia:to(5.88, 0.12, {rf = 100, drop = 0}, "back"); mia:to(6.3, 0.14, {rf = 76}, "io"); mia:to(6.48, 0.12, {rf = 98}, "back"); mia:to(6.2, 0, {face = "angry"});   -- and again, and again
	 S:shake(5.2, 0.24, 0.1)
	M.stand(bo, 4.9, "yard", -2.2, -1, 62, {face = "shocked", look = "MIA", rf = 100, ro = -8})
	M.cam(4.9, 6.9, "yard", V(1.6, 4.9, -10.4), V(4.6, 4.0, 1), 38, V(2.2, 4.8, -9.6), V(4.8, 4.1, 1))

	-- ===== 4. 6.90 he looks at the cookie, breaks it in two, and both are happy =====
	M.stand(bo, 6.9, "yard", 0.5, -3.2, 38, {face = "worried", look = "MIA", rf = 70, lf = 70, ro = -14, lo = -14})
	M.stand(mia, 6.9, "yard", 4.6, -3.2, -42, {face = "stare", look = "BO"})
	S:prop("DCookie", 6.9, 7.5, function() return CF((S:hand("BO", "r").Position + S:hand("BO", "l").Position) / 2) * S.P.yard.Rotation end)
	bo:to(7.36, 0.12, {drop = 0.08}, "io"); bo:to(7.5, 0.16, {drop = 0, ro = 8, lo = 8}, "back")     -- crack
	M.spray(7.5, function() return S:hand("BO", "r").Position end, 6, "Star", 3, 0.3)
	S:prop("DCookieBit", 7.5, 10, hold("BO", "r"), function() return 0.72 end)
	S:prop("DCookieBit", 7.5, 8.42, hold("BO", "l"), function() return 0.72 end)
	bo:to(7.7, 0, {face = "smile"}); bo:to(7.8, 0.4, {lf = 88, lo = -20, yaw = 46}, "back")                    -- half for her
	mia:to(7.9, 0, {face = "shocked"})
	M.reach(mia, 8.06, "r", function() return (hold("BO", "l"))().Position + V(0.1, 0.25, -0.8) end, 0.34)                -- her hand meets it at 8.40
	S:prop("DCookieBit", 8.42, 10, hold("MIA", "r"), function() return 0.72 end)
	mia:to(8.5, 0, {face = "gummy"}); mia:to(8.5, 0.16, {rw = 0}, "io"); mia:to(8.5, 0.4, {rf = 100, ro = -6, yaw = -30}, "back")
	bo:to(8.5, 0.24, {lf = 0, lo = 14}, "io"); bo:to(8.7, 0, {face = "happy"}); bo:to(8.6, 0.4, {rf = 100, yaw = 22}, "back")
	mia:to(9.1, 0, {face = "chomp"}); bo:to(9.24, 0, {face = "chomp"})
	M.hearts(8.7, 10, function() return (M.head("BO").Position + M.head("MIA").Position) / 2 + V(0, 1.4, 0) end, 3)
	M.cam(6.9, 10, "yard", V(2.5, 4.5, -16.2), V(2.5, 3.3, -3.2), 42, V(2.5, 4.5, -14.6), V(2.5, 3.4, -3.2))
end
