--!nocheck
-- PosterKit: every thumbnail is built the same way. Shorts = 9:16, 1080 x 1920 (docs/thumbnail.md).
-- Edit mode only, AFTER the show is posed with S:apply(t). Never call S:apply again afterwards (it brings the show's own light back).
--   local P = require(RSI.PosterKit:Clone())(S, {place = "lot", eye = V(0, 3.8, -10.4), at = V(0.1, 4.35, 0), fov = 68.4}); _G.Poster = P
--   P.feet({{actor.m, "Left Leg"}, ...})      the soles that stand on soft ground, pressed in with the rim round them
--   P.track({{x, d, yaw, "Box"}, ...})        the prints that brought them there
--   P.light("night" | "day", {headPart, ...}) the characters stand out; P.tidy({headPart, ...}) hides specks in front of faces
--   P.view(pitch, yaw, fov); P.depth(true, white) ... P.depth(false); P.restore() puts the place back
local V, rgb, CF, A, rad = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles, math.rad
local RSI, L = game.ReplicatedStorage.ShortsKit, game.Lighting
return function(S, o)
	local P, base = {}, S.P[o.place]
	local was = workspace:FindFirstChild("PosterLights"); if was then was:Destroy() end
	local fold = Instance.new("Folder"); fold.Name = "PosterLights"; fold.Parent = workspace
	local function at(v) return base * V(v.X, v.Y, v.Z) end
	-- the show writes depth as -Z: eye and at are given as the shot modules give them (z = -distance toward the lens)
	local function lens(v) return S.M.w(o.place, v.X, v.Y, v.Z) end
	local function put(kind, x, y, z, yaw, k)
		local c = RSI.FootPrints[kind]:Clone(); c.Name = "PosterPrint"; if k then c:ScaleTo(c:GetScale() * k) end
		c:PivotTo(base * CF(x, y, z) * A(0, yaw, 0)); c.Parent = fold
	end
	function P.track(list) for _, q in list do put(q[4] or "Box", q[1], 0.004, -q[2], rad(q[3]), 1) end end
	function P.feet(list)
		for _, q in list do
			local leg = q[1][q[2]]; local p = base:PointToObjectSpace(leg.CFrame * V(0, -leg.Size.Y / 2, 0)); local _, y = base:ToObjectSpace(leg.CFrame):ToOrientation()
			put("Box", p.X, p.Y + 0.28, p.Z, y, 1.02)
		end
	end
	-- little things on the ground: clods beside the prints (YClump), needles of the shaken tree (WNeedle)...: {{x, d, size}, ...}
	function P.scatter(name, list, lie)
		for i, q in list do local c = RSI.Props[name]:Clone(); c.Name = "PosterBit"; c:ScaleTo(c:GetScale() * q[3]); c:PivotTo(base * CF(q[1], lie and 0.06 or 0.02, -q[2]) * A(0, i * 2.4, 0) * A(lie and 1.57 or 0, 0, 0)); c.Parent = fold end
	end
	local function lamp(name, p, to, col, br, range, ang, sh)
		local a = Instance.new("Part"); a.Name = name; a.Anchored = true; a.CanCollide, a.CanQuery, a.CastShadow = false, false, false; a.Transparency = 1; a.Size = V(.2, .2, .2)
		a.CFrame = CFrame.lookAt(lens(p), to); local s = Instance.new("SpotLight"); s.Face = Enum.NormalId.Front
		s.Color, s.Brightness, s.Range, s.Angle, s.Shadows = col, br, range, ang, sh or false; s.Parent = a; a.Parent = fold
	end
	function P.light(mood, heads)
		local mid = V(); for _, h in heads do mid += h.Position / #heads end
		if mood == "night" then   -- the version that worked best
			L.ClockTime, L.Brightness, L.ShadowSoftness, L.ExposureCompensation = 0.6, 1, 1, 0.15
			L.Ambient, L.OutdoorAmbient, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = rgb(74, 82, 124), rgb(78, 90, 138), 0.5, 0.15
			L.itsLook_CC.Contrast, L.itsLook_CC.Saturation = 0.05, 0.16
			lamp("Key", V(-5, 7.5, -9), mid - V(0, 1, 0), rgb(255, 232, 212), 0.55, 30, 46)
			lamp("RimL", V(-5, 8.5, 4), mid, rgb(170, 210, 255), 3, 24, 70, true); lamp("RimR", V(5.5, 8, 4), mid, rgb(255, 190, 110), 3, 24, 70, true)
		else
			-- day: the sun alone, held back so skin and tail keep their colour and shading. Never a lamp on a face in daylight: it washed both of
			-- them out ("too bright which makes it hard to see them or their details"). o.expose = how much darker than the video
			L.ExposureCompensation += o.expose or -0.4; return
		end
		for i, h in heads do local x = base:PointToObjectSpace(h.Position).X; lamp("Face" .. i, V(x * 1.4, 5.4, -9), h.Position, rgb(255, 238, 226), 0.85, 24, 20) end
	end
	-- day, after P.light: low sun from the side and two lights BEHIND the two of them (warm left, cool right), so arms, hair and shoulders get a bright edge
	-- Never on the front of a face
	function P.edges(heads, k, clock, brighter)
		local mid = V(); for _, h in heads do mid += h.Position / #heads end; k = k or 6
		lamp("RimL", V(-7, 7, 5), mid - V(0, 1, 0), rgb(255, 214, 150), k, 26, 70, true); lamp("RimR", V(7, 8, 5), mid, rgb(150, 215, 255), k * 0.75, 26, 70, true)
		L.ClockTime = clock or 15.6; L.ExposureCompensation += brighter or 0.12
	end
	-- blurry clothes are a Studio glitch: take Shirt and Pants off and put them on again, then wait
	function P.clothes(models)
		for _, m in models do for _, c in {"Shirt", "Pants"} do local x = m:FindFirstChildOfClass(c); if x then local y = x:Clone(); x:Destroy(); task.wait(0.6); y.Parent = m end end end; task.wait(3)
	end
	local function hide(p) if p:IsA("SurfaceGui") then if p.Enabled then p.Enabled = false; p:SetAttribute("PosterG", true) end elseif p:IsA("BasePart") and p.Transparency < 1 then if p:GetAttribute("PosterT") == nil then p:SetAttribute("PosterT", p.Transparency) end; p.Transparency = 1 end end
	P.hide = hide
	function P.tidy(heads, names)   -- specks between the lens and the two of them, and props named in `names`
		local e, n = lens(o.eye), 0; local far = 0; for _, h in heads do far = math.max(far, (h.Position - e).Magnitude) end
		for _, p in S:propFolder():GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then
			local top = p; while top.Parent ~= S:propFolder() and top.Parent do top = top.Parent end
			local q = base:PointToObjectSpace(p.Position)
			if (names and (names[p.Name] or names[top.Name:gsub("_%d+$", "")])) or (top.Name == "SnowParts" or top.Name:lower():find("flake")) and q.Y > 0.5 and (p.Position - e).Magnitude < far + 1 then hide(p); n += 1 end
		end end
		return n
	end
	local cam = workspace.CurrentCamera
	function P.view(pitch, yaw, fov) cam.CFrame = CFrame.lookAt(lens(o.eye), lens(o.at)) * A(0, rad(yaw), 0) * A(rad(pitch), 0, 0); cam.FieldOfView = fov or o.fov; task.wait(1.5); return pitch .. " " .. yaw end
	local keep
	function P.depth(on, white)
		if on then
			if not keep then
				keep = {p = {}, off = {}}
				for _, k in {"Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "FogColor", "FogStart", "FogEnd"} do keep.p[k] = L[k] end
				for _, d in fold:GetDescendants() do if d:IsA("Light") then d.Enabled = false; table.insert(keep.off, d) end end
				for _, d in L:GetChildren() do if d:IsA("PostEffect") and d.Enabled then d.Enabled = false; table.insert(keep.off, d) end end
				-- sign text takes no fog: left on, `shade` drew edges and shadows round every letter
				for _, d in S:propFolder():GetDescendants() do if d:IsA("SurfaceGui") and d.Enabled then d.Enabled = false; table.insert(keep.off, d) end end
				keep.atm = L:FindFirstChildOfClass("Atmosphere"); if keep.atm then keep.atm.Parent = nil end
				L.Ambient, L.OutdoorAmbient, L.Brightness, L.ExposureCompensation, L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale, L.FogStart, L.FogEnd = Color3.new(), Color3.new(), 0, 0, 0, 0, 0, 40
			end
			L.FogColor = white and Color3.new(1, 1, 1) or Color3.new()
		elseif keep then
			for k, v in keep.p do L[k] = v end; for _, d in keep.off do d.Enabled = true end; if keep.atm then keep.atm.Parent = L end; keep = nil
		end
		task.wait(1.2); return on and (white and "white" or "black") or "lit"
	end
	-- the sharp picture, off the rotated monitor: start scripts/poster_shot.sh, then P.shoot(). Magenta card, lit, white fog, black fog
	function P.shoot(delay)
		task.spawn(function()
			-- a quarter wider: `poster_thumb.py frames` keeps the middle 80 %, so Studio's own view cube in the corner is never in the picture
			task.wait(delay or 24); P.view(0, 0, math.deg(2 * math.atan(1.25 * math.tan(rad(o.fov / 2)))))
			local g = Instance.new("ScreenGui"); g.Name = "PosterCard"; g.ScreenInsets = Enum.ScreenInsets.None; local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BorderSizePixel = 0; f.BackgroundColor3 = rgb(255, 0, 255); f.Parent = g; g.Parent = game.StarterGui
			task.wait(2); g:Destroy(); task.wait(4); P.depth(true, true); task.wait(2); P.depth(true, false); task.wait(2); P.depth(false)
		end)
	end
	-- the device every Shorts thumbnail is framed in ("Shorts 3x4" is for the video)
	function P.device(on)
		local D = game:GetService("StudioDeviceSimulatorService"); local name = "Shorts 9x16"
		if not table.find(D:GetDeviceListAsync(), name) then D:CreateDeviceAsync({Name = name, Width = 1920, Height = 1080, PixelDensity = 96, DeviceForm = Enum.DeviceForm.Tablet}) end
		D:SetDeviceAsync(on and name or "Shorts 3x4"); D:SetOrientationAsync(Enum.ScreenOrientation.Portrait); D:SetScalingModeAsync(Enum.DeviceSimulatorScalingMode.FitToWindow); task.wait(1)
		return D:GetDeviceAsync() .. " " .. tostring(cam.ViewportSize)
	end
	function P.restore()
		P.device(false)
		P.depth(false); fold:Destroy(); S:clean(); local n = 0
		for _, d in workspace:GetDescendants() do local t = d:GetAttribute("PosterT"); if t ~= nil then d.Transparency = t; d:SetAttribute("PosterT", nil); n += 1 end; if d:GetAttribute("PosterG") then d.Enabled = true; d:SetAttribute("PosterG", nil) end end
		return require(RSI.ShaderLight:Clone()).base(), n
	end
	return P
end
