--!nocheck
-- DemoShow: the stage of the demo film "The last cookie" (10 s, 4 shots, 2 people). Copy the five Demo modules to start a new video.
--   Edit:  local S = require(game.ReplicatedStorage.ShortsKit.DemoShow:Clone())(); S:apply(4.2)      S:clean() puts the place back
--   Play (Client):  require(RS.ShortsKit.WatchShow:Clone())("Demo")   then W.go(epoch), or S:play(0, S.LEN)
-- One clock: every pose, prop, light and camera is a function of the story time t, so S:apply(t) shows any frame.
local RSI = game.ReplicatedStorage.ShortsKit
return function()
	local old = workspace.Cast:FindFirstChild("StillProps"); if old then old:Destroy() end
	local K = require(RSI.FilmKit:Clone())
	K.LIFE = true; K.MICRO = true; K.LIFEAMP = 0.5
	local S = K.stage()
	S.K = K; S.LEN = 10
	S.CUTS = {0, 2.6, 4.9, 6.9}                      -- the start of every shot, from the word times of the narration
	S.light = require(RSI.ShaderLight:Clone())(S, {{0, "day"}})
	S.M = require(RSI.ActKit:Clone())(S)
	for _, n in {"BO", "MIA"} do S:actor(n) end
	require(RSI.DemoA:Clone())(S)                    -- the choreography, shot by shot (longer films: DemoB, DemoC...)
	for _, a in S.actors do a:autoBlink(0, S.LEN) end
	S.body = require(RSI.DemoAct:Clone())(S)         -- the performance on top, then baked
	S.fitReport = require(RSI.LensFit:Clone())(S)
	return S
end
