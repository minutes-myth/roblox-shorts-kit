--!nocheck
-- Gates: every check of a finished film in one call (Edit mode). Fix what it lists, run it again, only then show the film to anybody.
--   print(require(game.ReplicatedStorage.ShortsKit.Gates:Clone())("Demo", {ignore = {"DCookie"}}))      ignore = props that are held or worn
-- It builds <Prefix>Show, runs the checks and puts the place back. keep = true leaves the show standing: _G.S.
return function(prefix, o)
	o = o or {}
	local RSI = game.ReplicatedStorage.ShortsKit
	local S = require(RSI[prefix .. "Show"]:Clone())()
	local out, bad = {}, 0
	local function run(name, fn)
		local ok, r = pcall(fn)
		if type(r) == "table" then
			local q = {}; for _, v in r do table.insert(q, type(v) == "table" and game:GetService("HttpService"):JSONEncode(v) or tostring(v)) end
			r = #q == 0 and "PASS" or table.concat(q, "\n   ")
		end
		if not ok then bad += 1; r = "ERROR " .. tostring(r) end
		table.insert(out, "== " .. name .. ": " .. tostring(r)); task.wait()
	end
	local H, C = require(RSI.HitCheck:Clone()), require(RSI.MotionCheck:Clone())
	run("lens", function() return S.fitReport or {} end)
	run("sounds on every hit", function() return H.silent(prefix, S) end)
	run("sound list", function() return #require(RSI[prefix .. "Sfx"]:Clone()).list(S) .. " cues" end)
	run("faces", function() return H.faces(S) end)
	run("limbs in heads", function() return H.heads(S) end)
	run("limbs in limbs", function() return H.limbs(S) end)
	run("hands touch", function() return H.touch(S) end)
	run("soles on the ground", function() return H.soles(S) end)
	run("bodies in things", function() return require(RSI.PropCheck:Clone())(S, {ignore = o.ignore, max = o.max or 0.2, from = 0, to = S.LEN}) end)
	run("walks and smoothness", function() return C.all(S) end)
	run("people enter the shot", function() return C.enter(S, S.CUTS) end)
	run("life", function() return C.life(S, S.CUTS) end)
	if o.keep then _G.S = S else S:clean() end
	return table.concat(out, "\n") .. (bad > 0 and "\n" .. bad .. " checks could not run" or "")
end
