--!nocheck
-- WatchShow: everything before you watch or record, in one call (Client, during Play, about 8 s after it starts).
-- local W = require(RS.ShortsKit.WatchShow:Clone())("Demo")      builds DemoShow, warms faces, attaches DemoSfx, stops on every shot until it is loaded
-- then start scripts/play_at.sh stories/<slug>/voice.wav <epoch ms> in the background and call W.go(<epoch ms>) with the same number (about 14 s ahead)
return function(prefix)
	local RSI = game.ReplicatedStorage.ShortsKit
	local S = require(RSI[prefix .. "Show"]:Clone())()
	local cull = S.prepare and S.prepare()   -- a video's own lightening of the world
	S:warmFaces()
	require(RSI[prefix .. "Sfx"]:Clone()).attach(S)
	S:play(0, 3, 0)
	local starts = {}
	for _, t in S.CUTS do table.insert(starts, t) end
	local W = {S = S, report = tostring(require(RSI.WarmShots:Clone())(S, starts))}
	-- a silent run through the whole film: stars, water, cloth and other pieces made on first use are made NOW, not while it plays
	for t = 0, S.LEN - 0.05, 0.1 do S:apply(t); task.wait() end
	function W.go(epoch)
		S:apply(0)
		while DateTime.now().UnixTimestampMillis < epoch do task.wait() end
		local dt, slow = {}, {}
		local c = game:GetService("RunService").Heartbeat:Connect(function(d) table.insert(dt, d); if d > 0.05 then table.insert(slow, string.format("%.1f s: %.0f ms", S.now or 0, d * 1000)) end end)
		local e = os.clock(); S:play(0, S.LEN, 0); local len = os.clock() - e
		c:Disconnect(); S:apply(0)
		return string.format("played %.2f s, %.1f fps, stalls %d: %s", len, #dt / len, #slow, table.concat(slow, ", "))
	end
	return W
end
