--!nocheck
-- DemoSfx: the sounds of the demo film, one per action, on the frame it happens (see SfxKit).
return require(game.ReplicatedStorage.ShortsKit.SfxKit:Clone())({
	{2.18, "boing", "BO", 0.3, 1.2, 0.6}, {2.48, "thudS", "BO", 0.15, 1.1, 0.7},      -- the jump, the landing
	{3.14, "dishes", {"yard", 1.0, 2.8, 0.3}, 0.25, 1.3, 0.6},                         -- the cookie leaves the plate
	{5.20, "girlGrunt", "MIA", 0.35, 1.1, 1},                                          -- she points
	{5.24, "thudL", "MIA", 0.25, 1, 0.7}, {5.92, "thudS", "MIA", 0.12, 1.3, 0.5}, {6.52, "thudS", "MIA", 0.12, 1.4, 0.5},   -- a stamp with every jab
	{7.50, "crack", "BO", 0.2, 1.3, 0.8},                                              -- it breaks
	{8.42, "pop", "MIA", 0.15, 1.2, 0.7},                                              -- she takes her half
	{8.70, "sparkle", "MIA", 0.6, 1, 0.8},                                             -- hearts
	{9.12, "chomp", "MIA", 0.3, 1.1, 0.9}, {9.26, "chomp", "BO", 0.3, 0.9, 0.9},
})
