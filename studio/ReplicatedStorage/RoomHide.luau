--!nocheck
-- RoomHide: Play only. A room is in the world only during the shots that see it.
--   in S.prepare of a video's Show:  require(RSI.RoomHide:Clone())(S, {{workspace.World.Kitchen, {{20.1, 41.3}}}, {workspace.World.Bedroom, {{41.3, 52}}}})
-- It is gone on the very frame its last shot ends (0.02 s more left a wall in the next shot for 1-3 frames). It is back EARLY seconds before its shot, so nothing pops in at the cut. Nothing is deleted.
-- ROOMS ONLY: taking a whole town out or back during a video froze the picture for 1.2 s (measured), one room about 10 ms. A big place (over BIG pieces)
-- is never switched during the show: with no spans ({}) it goes before the start, with spans it stays.
local BIG = 5000
return function(S, list, early)
	if not game:GetService("RunService"):IsRunning() then return "RoomHide: only in Play" end
	early = early or 0.25; local all, gone, stay = {}, 0, {}
	for _, q in list do assert(q[1], "RoomHide: a place in the list does not exist")
		if #q[2] == 0 then q[1].Parent = nil; gone += 1
		elseif #q[1]:GetDescendants() > BIG then table.insert(stay, q[1].Name)
		else table.insert(all, {m = q[1], home = q[1].Parent, spans = q[2], on = true}) end end
	S:hook(function(t) for _, q in all do local on = false; for _, s in q.spans do if t >= s[1] - early and t < s[2] then on = true; break end end
		if on ~= q.on then q.on = on; q.m.Parent = on and q.home or nil end end end)
	return string.format("RoomHide: %d rooms by shot, %d places gone for the whole video%s", #all, gone, #stay > 0 and ", too big to switch, left in: " .. table.concat(stay, ", ") or "")
end
