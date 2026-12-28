-- Shared emotion effects (tools, reused by every video).
--   FX.hairUp(model, k)                       electrified / shocked hair: k 0..1, call every frame to grow or shrink
--   FX.tint(model, emotion, amount, seconds)  smooth pastel face-colour fade; emotion = blush | embarrassed | angry |
--                                             scared | sad | disgust, nil = back to skin
local M = {}

function M.hairUp(model, k)
	-- electrified hair: tapered spikes fan out of the hair (the hair mesh itself keeps its shape)
	local acc
	for _, c in model:GetChildren() do if c:IsA("Accessory") then acc = c break end end
	if acc then
		local h = acc.Handle
		local base = h:GetAttribute("BaseSize")
		if base then h.Size = base; local w = h:FindFirstChildWhichIsA("Weld"); if w then w.C0 = h:GetAttribute("BaseC0") end end
	end
	local f = model:FindFirstChild("Spikes")
	if k <= 0.02 then if f then f:Destroy() end return end
	local head = model.Head
	if not f then f = Instance.new("Folder"); f.Name = "Spikes"; f.Parent = model end
	local angles = {-78, -56, -37, -19, -3, 14, 31, 50, 73}
	for i, deg in angles do
		for row = 1, 2 do
			local a = math.rad(deg + (row - 1) * 9)
			local up = Vector3.new(math.sin(a), math.cos(a), (row == 1 and -0.22 or 0.3)).Unit
			local side = Vector3.zAxis - up * up.Z; side = side.Unit
			local L = 0.75 + (0.45 + ((i * 7 + row * 3) % 5) * 0.11) * k
			local wd = 0.34 * math.min(k * 3, 1)
			local frame = CFrame.fromMatrix(Vector3.new(0, 0.3, row == 1 and -0.08 or 0.2), side, up)
			for n = 1, 2 do
				local name = "S" .. i .. "_" .. row .. n
				local p = f:FindFirstChild(name)
				if not p then
					p = Instance.new("WedgePart"); p.Name = name; p.Color = Color3.fromRGB(16, 15, 18); p.Material = Enum.Material.SmoothPlastic
					p.CanCollide = false; p.CanQuery = false; p.Massless = true; p.CastShadow = false; p.Anchored = false
					local w = Instance.new("Weld"); w.Part0 = head; w.Part1 = p; w.Parent = p
					p.Parent = f
				end
				p.Size = Vector3.new(0.12, L, wd / 2)
				local z = (n == 1) and -wd / 4 or wd / 4
				local off = frame * CFrame.new(0, L / 2, z) * CFrame.Angles(0, n == 1 and 0 or math.pi, 0)
				p.Weld.C0 = off; p.CFrame = head.CFrame * off
			end
		end
	end
end

-- emotion skin colour: the whole face fades toward the feeling (works on every kind of head)
-- ONE pastel shade per emotion, one strength for everyone
M.TINT = {blush = Color3.fromRGB(255, 166, 184), embarrassed = Color3.fromRGB(255, 156, 148), angry = Color3.fromRGB(244, 128, 118),
	scared = Color3.fromRGB(188, 170, 228), sad = Color3.fromRGB(170, 196, 235), disgust = Color3.fromRGB(184, 216, 160)}
M.STRENGTH = 0.65
local tintRun = setmetatable({}, {__mode = "k"})
local function skinParts(model)
	local out = {}
	local d = model:FindFirstChild("DynHead"); if d then table.insert(out, d) end
	local f = model.Head:FindFirstChild("FaceHead"); if f then table.insert(out, f) end
	local fr = model:FindFirstChild("Faces")
	if fr then for _, p in fr:GetChildren() do if p:IsA("BasePart") then table.insert(out, p) end end end
	for _, p in out do if not p:GetAttribute("Skin") then p:SetAttribute("Skin", p.Color) end end
	return out
end
-- tint(model, "blush"|..|nil, amount 0..1, seconds)
function M.tint(model, emotion, amount, dur)
	local id = (tintRun[model] or 0) + 1; tintRun[model] = id
	local parts = skinParts(model)
	local from = {}
	for i, p in parts do from[i] = p.Color end
	local function set(a)
		for i, p in parts do
			local skin = p:GetAttribute("Skin")
			local goal = emotion and skin:Lerp(M.TINT[emotion], M.STRENGTH) or skin
			p.Color = from[i]:Lerp(goal, a)
		end
	end
	if not dur or dur <= 0 then set(1) return end
	task.spawn(function()
		local c = os.clock()
		repeat local a = math.min((os.clock() - c) / dur, 1); if tintRun[model] ~= id then return end set(a * a * (3 - 2 * a)); task.wait() until a >= 1
	end)
end

return M
