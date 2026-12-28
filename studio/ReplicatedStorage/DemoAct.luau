--!nocheck
-- DemoAct: the performance on top of the keyed choreography: small accents, each belongs to one moment. BodyKit makes the weight, the steps and the overlap.
return function(S)
	local M = S.M; local bo, mia = "BO", "MIA"
	local B = require(game.ReplicatedStorage.ShortsKit.BodyKit:Clone())(S, {
		sharp = {{bo, 2.0, 2.5}, {mia, 5.0, 5.4}, {bo, 7.3, 7.7}},   -- moments that may be sudden
	})
	B.add(bo, 2.62, {ht = 8}, 0.2, 0.3, 0.2)                          -- head to the side: is it really mine?
	B.osc(mia, 5.4, 6.1, 3, {ht = 4})                                 -- she shakes with anger
	B.osc(bo, 5.0, 6.8, 5, {ht = 1.5})
	B.add(bo, 7.0, {hp = 12}, 0.2, 0.2, 0.16)                         -- a look down at the cookie
	B.osc(mia, 9.0, 9.9, 2, {ht = 5, side = 0.05}); B.osc(bo, 9.1, 9.9, 2, {ht = 5})
	B.bake()
	return B
end
