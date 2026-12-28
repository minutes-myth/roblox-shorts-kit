--!nocheck
-- TakeKit: the film ready to be recorded, in one call (Client, during Play, about 8 s after it starts). The picture only: sound is laid under it later.
--   local T = require(RS.ShortsKit.TakeKit:Clone())("Demo"); _G.T = T         builds, warms every face and shot, hides the touch controls
--   start scripts/record_studio.sh in the background, wait ~19 s (the monitor turns), then:
--   T.go(0.5)                      a magenta card for 1 s, then the whole film at half speed (1 = full speed, for a PC that holds 60 fps)
--   T.go(0.5, {{6.9, 10}})         only these stretches again: each gets its own card, the first pose held 1.5 s and the last one 1 s
-- The card shows scripts/crop_take.py where the 3:4 picture is and when the take starts.
return function(prefix)
	local RSI, Gui = game.ReplicatedStorage.ShortsKit, game:GetService("GuiService")
	local S, T = require(RSI[prefix .. "Show"]:Clone())(), {}
	T.S = S
	if S.prepare then S.prepare() end
	local pg = game.Players.LocalPlayer.PlayerGui
	pcall(function() Gui.TouchControlsEnabled = false end)
	local touch = pg:FindFirstChild("TouchGui"); if touch then touch.Enabled = false end
	S:warmFaces()
	local starts = {}; for _, t in S.CUTS do table.insert(starts, t) end
	T.report = tostring(require(RSI.WarmShots:Clone())(S, starts))
	for t = 0, S.LEN - 0.05, 0.1 do S:apply(t); task.wait() end
	table.clear(S.events)
	local g = Instance.new("ScreenGui"); g.Name = "TakeCard"; g.IgnoreGuiInset = true; g.DisplayOrder = 1e6; g.ResetOnSpawn = false; g.Enabled = false
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BorderSizePixel = 0; f.BackgroundColor3 = Color3.new(1, 0, 1); f.Parent = g; g.Parent = pg
	S:apply(0)
	function T.go(speed, parts)
		speed = speed or 0.5
		for _, p in parts or {{0, S.LEN}} do
			S:apply(p[1]); g.Enabled = true; task.wait(1); g.Enabled = false
			S:play(p[1], p[2], parts and 1.5 or 0, speed)
			if parts then task.wait(1) end
		end
		return "take done"
	end
	return T
end
