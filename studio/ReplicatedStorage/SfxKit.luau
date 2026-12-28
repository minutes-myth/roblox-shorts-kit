--!nocheck
-- SfxKit: the sound cues of one video on the story clock. A video's own <Prefix>Sfx module is only its list:
--   return require(game.ReplicatedStorage.ShortsKit.SfxKit:Clone())({
--     {1.34, "thudS", "BO", 0.2, 1.1, 0.8},                -- his foot hits the table
--     {2.10, "slideDoor", {"yard", 4, 2, 6}, 0.4},         -- the gate behind them
--   })
-- One cue = {time, SoundKit name, source, seconds heard, pitch, trim, seconds into the file (else the sound's LEAD)}.
-- source = an actor (its head), or {place, x, y, d}. The time is the frame the action HAPPENS, one sound per action.
-- Loudness = the sound's own LEVEL x distance from the camera x trim, and never over SoundKit.CEIL. Not in the picture = quieter.
--   M.tape(S, part)   for the finished video: plays every sound of the film once on its own, for scripts/sfx_track.py (docs/recording.md)
--   M.list(S)    every cue with its volume, side and place (for the checks)      M.attach(S)    plays them with S:play
local Kit = require(game.ReplicatedStorage.ShortsKit.SoundKit:Clone())
local NEAR, FLOOR, UNSEEN = 8, 0.18, 0.65   -- full loudness up to 8 studs, then softer with distance, never under 18 %
local VOICE = {giggle = 0.4, girl = 0.4}    -- a voice bit stays readable in a wide shot
return function(cues)
	local M = {Kit = Kit, CUES = cues}
	local function gain(pos)
		local cam = workspace.CurrentCamera
		local g = math.clamp(NEAR / math.max((pos - cam.CFrame.Position).Magnitude, 0.1), FLOOR, 1)
		local p, v = cam:WorldToViewportPoint(pos), cam.ViewportSize
		if p.Z < 0 or p.X < 0 or p.Y < 0 or p.X > v.X or p.Y > v.Y then g *= UNSEEN end
		return g, p.Z > 0 and math.clamp((p.X / v.X * 2 - 1) * 0.4, -0.4, 0.4) or 0
	end
	function M.list(S)
		local out = {}
		for _, c in cues do
			local t, name, src = c[1], c[2], c[3]
			assert(Kit.LIB[name], "SfxKit: SoundKit has no sound " .. tostring(name))
			S:apply(math.min(t + 0.03, S.LEN - 0.02))
			local pos
			if type(src) == "table" then pos = S.K.world(S.P[src[1]], Vector3.new(src[2], src[3], src[4]))
			else pos = assert(S.actors[src], "SfxKit: no actor " .. tostring(src)).m.Head.Position end
			local g, pan = gain(pos)
			for k, least in VOICE do if name:sub(1, #k) == k then g = math.max(g, least) end end
			table.insert(out, {t = t, name = name, vol = Kit.level(name, g, c[6]), dur = c[4], pitch = c[5] or 1, at = c[7] or Kit.LEAD[name], gain = g, pan = pan})
		end
		table.sort(out, function(a, b) return a.t < b.t end)
		S:apply(0)
		return out
	end
	function M.attach(S)
		Kit.preload()
		for _, c in cues do Kit.warm(c[2]) end   -- long files need loaded copies
		local list = M.list(S)
		for _, c in list do table.insert(S.events, {c.t, function() Kit.play(c.name, {vol = c.vol, dur = c.dur, pitch = c.pitch, at = c.at}) end}) end
		return list
	end
	-- One tape = a smack (the sync mark), then the sounds one by one, at most ~26 s so one capture holds it. Returns the tape as JSON and
	-- starts playing `wait` seconds later (default 2). json.parts says how many tapes there are: capture each one.
	function M.tape(S, part, wait)
		local Http, SYNC, MAX = game:GetService("HttpService"), 1.5, 26
		Kit.preload()
		local cues, first, slot, names = M.list(S), {}, {}, {}
		for _, c in cues do first[c.name] = math.min(first[c.name] or 99, c.at) end
		for _, c in cues do
			if not slot[c.name] then table.insert(names, c.name); slot[c.name] = 0.75 end
			slot[c.name] = math.max(slot[c.name], c.at - first[c.name] + c.dur * c.pitch + 0.5)
		end
		local parts, len = {{}}, SYNC
		for _, n in names do
			if len + slot[n] > MAX and #parts[#parts] > 0 then table.insert(parts, {}); len = SYNC end
			table.insert(parts[#parts], n); len += slot[n]
		end
		local mine, order, list = parts[part or 1], {}, {}
		for _, n in mine do table.insert(order, {n, slot[n], Kit.PEAK[n]}); Kit.warm(n, 1) end
		for _, c in cues do if table.find(mine, c.name) then table.insert(list, {t = c.t, name = c.name, vol = c.vol, dur = c.dur, pitch = c.pitch, at = c.at, pan = c.pan}) end end
		task.delay(wait or 2, function()
			local t0 = os.clock(); Kit.play("smackT", {vol = 1, dur = 0.4, at = Kit.LEAD.smackT})
			local at = SYNC
			for _, n in mine do
				while os.clock() - t0 < at do task.wait() end
				Kit.play(n, {vol = 1, dur = slot[n] - 0.3, at = first[n]}); at += slot[n]
			end
		end)
		return Http:JSONEncode({seconds = S.LEN, ceil = Kit.CEIL, parts = #parts, order = order, cues = list})
	end
	return M
end
