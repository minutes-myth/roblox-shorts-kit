-- WarmShots: before a take (or a viewing), stop on every shot so faces, clothes and light finish loading.
-- Client: require(RS.ShortsKit.WarmShots:Clone())(S, starts [, holdPerShot, step]) -> summary. starts = shot start times.
-- Run it right before the take, with the recorder off; then S:apply(0), wait 1.5 s, start.
return function(S, starts, hold, step)
	local CP = game:GetService("ContentProvider")
	local stops = 0
	for i, a in starts do
		local b = starts[i + 1] or S.LEN
		S:apply(math.min(a + 0.05, b)); task.wait(hold or 0.6)
		for t = a + 0.2, b - 0.03, step or 0.2 do S:apply(t); task.wait(0.1); stops += 1 end
	end
	local t0 = os.clock()
	while CP.RequestQueueSize > 0 and os.clock() - t0 < 15 do task.wait(0.2) end
	S:apply(0); task.wait(1.5)
	return ("%d shots, %d stops, %d assets still loading"):format(#starts, stops, CP.RequestQueueSize)
end
