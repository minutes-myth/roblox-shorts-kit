-- SoundKit: every SFX is cut to the length of the effect it belongs to (hard rule: no sound after its VFX is gone),
-- characters may get small voice sounds (giggle, huh?, hmph) and walks/scuffles get very quiet foley ONLY where the shot needs it.
local SS = game:GetService("SoundService")
local K = {}
-- id, base volume, role. Volumes are deliberately low: voice bits ~0.35, foley ~0.12-0.2, impacts 0.5-0.65
K.LIB = {
	keys = {"9113849492", 0.55}, keysB = {"9116176803", 0.55}, cuffLock = {"128237566164610", 0.5}, cuffLockB = {"9116319901", 0.55},
	-- cat
	catAppear = {"125436502176411", 0.3}, catMew = {"112910579737497", 0.25}, catBell = {"82351730863287", 1.0},
	sparkle = {"135385970610304", 0.3}, poof = {"9113702955", 2.5},
	crackle  = {"90685318108666", 0.14}, zap = {"112638971195468", 0.26}, boing = {"108103397548503", 0.45},
	-- small voice bits (one per beat, never over a narrated line)
	giggle1  = {"9119956929", 0.62}, giggle2 = {"9119956786", 0.62}, giggle3 = {"9119956778", 0.62}, giggleLong = {"9119956783", 0.58},
	giggleSoft = {"75911451154950", 0.55}, giggleSoft2 = {"108250731594587", 0.55},
	huh      = {"128480718630024", 0.6}, huh2 = {"18548307445", 0.52}, eh = {"130778684436657", 0.52},
	grr      = {"129651078450963", 0.52}, hmph = {"135888905415570", 0.5},
	girlTiny = {"82499999506191", 0.62}, girlOw = {"113150106858147", 0.6}, girlGrunt = {"118343516650471", 0.55}, giggleShort = {"102803413681136", 0.6}, giggleShort2 = {"85771127793847", 0.6},
	smooch = {"98731981353244", 0.6}, rustle = {"85868056990261", 0.35}, gasp = {"117008841852907", 0.55},
	crack = {"9113542363", 0.55}, -- bone crack
	slap = {"9120641091", 0.7},
	-- impacts (Pro Sound Effects library on Roblox)
	lockerSlam = {"9126003609", 0.75}, bodyHit = {"9113526423", 0.8}, thudS = {"9113480917", 0.8}, thudL = {"9113480915", 0.8},
	smackS = {"9120498871", 0.7}, smackT = {"9120499109", 0.7}, clickPhone = {"9119727606", 0.6}, bagDrop = {"9113245457", 0.65},
	phoneClatter = {"9113589156", 0.6},

	-- a sprig popping into the world
	pop = {"109359226723492", 0.45},
	-- hands rubbing, a hand wiping skin, a face or a sleeve
	skinRub = {"9118746991", 2},
	-- a pen click, writing on paper (start at 1.45), a paper scroll unrolling
	penClick = {"8695999814", 0.6}, write = {"2472971444", 0.4}, unroll = {"9117231552", 0.6},
	-- a toy train toot, a snowball hit
	toyToot = {"9120223578", 0.4}, snowHit = {"9119310194", 0.6},
	-- ice freezing and cracking, one water drop, the town bell
	iceGrow = {"9125611419", 0.6}, iceHit = {"9125611419", 0.6}, drip = {"9120510269", 0.6}, townBell = {"9113804401", 0.6},
	-- sliding down a snowy hill, a boot in snow, an old truck driving off
	snowSlide = {"9114897643", 0.6}, snowStep = {"9125965296", 0.6}, truckGo = {"9112938032", 0.6},
	-- the beam's wavering hum, a grumpy cow
	beamHum = {"9125636618", 0.5}, moo = {"124453455193367", 0.6},
	-- a bite, a small splash, a car horn
	chomp = {"137096768206416", 0.6}, splash = {"9117947974", 0.55}, honk = {"9114661198", 0.4},
	-- a small splash, a big wave of water, a glass poured out
	splashS = {"9125702439", 0.6}, splashBig = {"9120585252", 0.6}, pour = {"9117865991", 0.6},
	-- a car driving past, a shopping cart rolling, a sliding door, crashing into a bush, brushing leaves, a big metal fork, crockery jumping, paper money, a fountain running (soft bed)
	carPass = {"9114240232", 0.6}, cartRoll = {"9120266328", 0.6}, slideDoor = {"9116578446", 0.5}, leaves = {"9114514958", 0.6}, leavesS = {"9114518577", 0.6},
	clang = {"9116521880", 0.6}, dishes = {"9125720574", 0.6}, paper = {"9113915747", 0.6}, stream = {"9119646409", 0.6},
}
-- LOUDNESS.
-- PEAK = true peak of each sound at kit volume (AudioAnalyzer.PeakLevel x LIB volume x 0.71), LEAD = seconds into the file where the hit is.
-- LEVEL = its peak right in front of the camera. K.level(name, gain, trim) -> volume for K.play; nothing ever passes K.CEIL.
K.CEIL = 0.22
K.LEAD = {carPass = 0.63, cartRoll = 4.3, slideDoor = 0.3, leaves = 1.12, leavesS = 0.6, clang = 0.18, dishes = 1.12, paper = 1.1, stream = 6, splashS = 0, splashBig = 0.1, pour = 0.3, slap = 0.01, beamHum = 0, moo = 1.0, crack = 0.08, lockerSlam = 0.4, boing = 0.03, chomp = 0.08, snowSlide = 2.5, snowStep = 0.85, truckGo = 5.0, skinRub = 0.5, pop = 0.06, thudS = 0.11, thudL = 0.08, bodyHit = 0.30, giggle1 = 0.28, giggle2 = 0.20, giggleLong = 0.08, sparkle = 0.05, smooch = 0.08, clickPhone = 0.22, penClick = 0.01, write = 0, unroll = 0, toyToot = 0.3, snowHit = 0.01, catBell = 0, rustle = 0.05, poof = 0.02, iceGrow = 0.25, iceHit = 0.47, drip = 0.07, townBell = 0.02, smackT = 0.10, keysB = 0.01, girlOw = 0.01, giggleSoft = 0.06, keys = 0.12, girlGrunt = 0.1, bagDrop = 0.4, giggleShort2 = 0.06, giggleShort = 0.01, catMew = 0.16, cuffLock = 0.23, huh2 = 0.2, girlTiny = 0.03, crackle = 0.0, giggle3 = 0.12, giggleSoft2 = 0.06, cuffLockB = 0.08, gasp = 0.06, huh = 0.08, grr = 0.06, zap = 0.01, splash = 0.03, phoneClatter = 0.03, honk = 0.03, smackS = 0.1, hmph = 0.33, catAppear = 0.14, eh = 0.08}
K.PEAK = {carPass = 0.108, cartRoll = 0.119, slideDoor = 0.355, leaves = 0.225, leavesS = 0.088, clang = 0.277, dishes = 0.245, paper = 0.082, stream = 0.145, splashS = 0.124, splashBig = 0.228, pour = 0.107, slap = 0.292, beamHum = 0.164, moo = 0.296, boing = 0.259, chomp = 0.402, crack = 0.24, lockerSlam = 0.104, snowSlide = 0.22, snowStep = 0.273, truckGo = 0.217, skinRub = 0.185, pop = 0.181, thudS = 0.288, thudL = 0.289, bodyHit = 0.368, giggle1 = 0.064, giggle2 = 0.096, giggleLong = 0.274, sparkle = 0.093, smooch = 0.205, clickPhone = 0.2, penClick = 0.284, write = 0.283, unroll = 0.21, toyToot = 0.12, snowHit = 0.28, catBell = 0.185, rustle = 0.05, poof = 0.22, iceGrow = 0.425, iceHit = 0.425, drip = 0.16, townBell = 0.153, smackT = 0.338, keysB = 0.044, girlOw = 0.071, giggleSoft = 0.144, keys = 0.074, girlGrunt = 0.059, bagDrop = 0.461, giggleShort2 = 0.028, giggleShort = 0.018, catMew = 0.171, cuffLock = 0.335, huh2 = 0.097, girlTiny = 0.118, crackle = 0.077, giggle3 = 0.112, giggleSoft2 = 0.144, cuffLockB = 0.138, gasp = 0.363, huh = 0.034, grr = 0.25, zap = 0.154, splash = 0.014, phoneClatter = 0.288, honk = 0.153, smackS = 0.359, hmph = 0.085, catAppear = 0.178, eh = 0.227}
K.LEVEL = {carPass = 0.13, cartRoll = 0.09, slideDoor = 0.09, leaves = 0.17, leavesS = 0.09, clang = 0.19, dishes = 0.14, paper = 0.09, stream = 0.045, splashS = 0.15, splashBig = 0.19, pour = 0.12, slap = 0.16, beamHum = 0.08, moo = 0.16, boing = 0.11, chomp = 0.13, crack = 0.17, lockerSlam = 0.21, snowSlide = 0.11, snowStep = 0.13, truckGo = 0.17, skinRub = 0.11, pop = 0.12, thudS = 0.17, thudL = 0.22, bodyHit = 0.21, giggle1 = 0.20, giggle2 = 0.20, giggleLong = 0.18, sparkle = 0.15, smooch = 0.16, clickPhone = 0.16, penClick = 0.12, write = 0.11, unroll = 0.14, toyToot = 0.12, snowHit = 0.18, catBell = 0.13, rustle = 0.11, poof = 0.14, iceGrow = 0.12, iceHit = 0.20, drip = 0.12, townBell = 0.20, smackT = 0.14, keysB = 0.1, girlOw = 0.2, giggleSoft = 0.18, keys = 0.1, girlGrunt = 0.18, bagDrop = 0.18, giggleShort2 = 0.18, giggleShort = 0.18, catMew = 0.15, cuffLock = 0.14, huh2 = 0.18, girlTiny = 0.17, crackle = 0.08, giggle3 = 0.2, giggleSoft2 = 0.18, cuffLockB = 0.14, gasp = 0.18, huh = 0.18, grr = 0.18, zap = 0.14, splash = 0.12, phoneClatter = 0.16, honk = 0.16, smackS = 0.15, hmph = 0.18, catAppear = 0.13, eh = 0.17}
function K.level(name, gain, trim)
	local lv, pk = K.LEVEL[name], K.PEAK[name]
	assert(lv and pk, "SoundKit: measure PEAK and set LEVEL for " .. name .. " first")
	return math.min(lv * gain * (trim or 1), K.CEIL) / pk
end
local cache = {}
-- K.preload(): create every sound once and wait until it is LOADED (a fresh Sound is not loaded when :Play() is called, and a short
-- sound is destroyed before it ever starts: that made the intro silent)
function K.preload()
	local list = {}
	for name, e in K.LIB do
		if not cache[name] then
			local s = Instance.new("Sound"); s.Name = "SKC_" .. name; s.SoundId = "rbxassetid://" .. e[1]; s.Volume = 0; s.Parent = SS
			cache[name] = s
		end
		table.insert(list, cache[name])
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
	for _, s in cache do local t = 0; while not s.IsLoaded and t < 3 do task.wait(0.05); t += 0.05 end end
end
local live = {}
-- A long file (sled, truck) streams: a fresh Clone stays silent for seconds. Loaded copies wait here, K.play takes one.
local spare = {}
local function copy(name, base)
	local n = base:Clone(); n.Name = "SK_wait_" .. name; n.Volume = 0; n.Parent = SS
	return n
end
local function ready(name, base)
	if base.TimeLength <= 10 then return base:Clone() end
	spare[name] = spare[name] or {}
	for i, n in spare[name] do
		if n.IsLoaded then table.remove(spare[name], i); table.insert(spare[name], copy(name, base)); return n end
	end
	warn("SoundKit: no loaded copy of " .. name .. ", call K.warm first"); return base:Clone()
end
function K.warm(name, count)
	local base = cache[name]; if not base or base.TimeLength <= 10 then return end
	spare[name] = spare[name] or {}
	while #spare[name] < (count or 4) do table.insert(spare[name], copy(name, base)) end
	for _, n in spare[name] do local t = os.clock(); while not n.IsLoaded and os.clock() - t < 8 do task.wait(0.05) end end
end
function K.stopAll() for s in live do if s.Parent then s:Destroy() end end; table.clear(live) end
-- K.play(name, {dur = seconds of the VFX/action it belongs to, vol = multiplier, pitch = 1, fade = 0.06, at = seconds into the file})
function K.play(name, o)
	o = o or {}
	local e = K.LIB[name]; if not e then warn("SoundKit: unknown "..name); return end
	local base = cache[name]; if not base then K.preload(); base = cache[name] end
	local s = ready(name, base); s.Name = "SK_"..name
	s.Volume = e[2] * (o.vol or 1); s.PlaybackSpeed = o.pitch or 1; s.Parent = SS; live[s] = true
	if o.at then s.TimePosition = o.at end
	s:Play()
	if o.at then s.TimePosition = o.at end
	local fade = o.fade or 0.06
	local whole = math.max(s.TimeLength, base.TimeLength)   -- a fresh copy says 0 until it is loaded
	local len = (whole > 0 and whole or (o.at or 0) + 1) - (o.at or 0)
	local life = len / s.PlaybackSpeed
	local cut = o.dur and math.min(o.dur, life) or life
	if o.dur and o.dur < life then   -- longer than its effect: fade out so it ends WITH the effect
		task.delay(math.max(0, cut - fade), function()
			if s.Parent then game:GetService("TweenService"):Create(s, TweenInfo.new(fade), {Volume = 0}):Play() end
		end)
	end
	task.delay(cut + 0.05, function() live[s] = nil; if s.Parent then s:Destroy() end end)
	return s
end
return K
