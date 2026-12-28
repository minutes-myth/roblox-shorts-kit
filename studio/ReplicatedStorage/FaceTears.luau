-- Tear drops that run down the cheeks of a dynamic head (DynHead) while it cries. They never touch the eyes, lids or brows.
local M = {}; M.__index = M
local rad, sin, pi = math.rad, math.sin, math.pi

-- the front of the head: how far forward the skin is at (x, y), x = 0, 0.1 .. 0.5 (measured on the mesh, studs from its centre)
local ROWS = {{-0.45, {-0.548, -0.538, -0.509, -0.458, -0.374, -0.222}}, {-0.35, {-0.582, -0.573, -0.545, -0.496, -0.422, -0.293}},
	{-0.25, {-0.596, -0.587, -0.560, -0.512, -0.441, -0.323}}, {0.15, {-0.596, -0.590, -0.562, -0.519, -0.446, -0.323}},
	{0.25, {-0.596, -0.587, -0.560, -0.512, -0.441, -0.323}}, {0.35, {-0.582, -0.573, -0.545, -0.496, -0.422, -0.293}}}
local function skinZ(x, y)
	x = math.clamp(math.abs(x), 0, 0.499)
	local i = math.floor(x * 10) + 1; local f = x * 10 - (i - 1)
	local function at(r) return r[2][i] + (r[2][i + 1] - r[2][i]) * f end
	if y <= ROWS[1][1] then return at(ROWS[1]) end
	for n = 2, #ROWS do
		if y <= ROWS[n][1] then local a, b = ROWS[n - 1], ROWS[n]; return at(a) + (at(b) - at(a)) * (y - a[1]) / (b[1] - a[1]) end
	end
	return at(ROWS[#ROWS])
end
M.skinZ = skinZ

local function flat(self, name, size)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = name, size, 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.Material = Enum.Material.SmoothPlastic
	local w = Instance.new("Weld"); w.Part0, w.Part1, w.Parent = self.head, p, p
	p.CFrame = self.head.CFrame; p.Parent = self.folder
	return {part = p, weld = w}
end

function M.new(rig)
	local head = rig:FindFirstChild("DynHead")
	local old = rig:FindFirstChild("FaceTears"); if old then old:Destroy() end
	local folder = Instance.new("Folder"); folder.Name = "FaceTears"; folder.Parent = rig
	local self = setmetatable({rig = rig, head = head, folder = folder, side = {}}, M)
	for _, s in {1, -1} do
		local o = {drops = {}}
		for i = 1, 2 do
			local d = flat(self, "Tear", Vector3.new(0.07, 0.11, 0.035))
			local mesh = Instance.new("SpecialMesh"); mesh.MeshType = Enum.MeshType.Sphere; mesh.Parent = d.part
			d.part.Material, d.part.Color, d.part.Reflectance, d.part.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(176, 222, 255), 0.15, 1
			o.drops[i] = d
		end
		self.side[s] = o
	end
	self:set(0, 0)
	return self
end

function M:set(cry, t)
	for s, o in self.side do
		for i, d in o.drops do   -- a drop swells on the lash, runs down the cheek, drips off the jaw
			local ph = ((t or 0) / 1.5 + (i - 1) * 0.5 + (s == 1 and 0 or 0.27)) % 1
			local run = math.clamp((ph - 0.22) / 0.78, 0, 1); run = run ^ 1.6
			local x, dy = 0.27 + 0.03 * run + (i - 1) * 0.05, -0.27 - 0.27 * run
			local size = math.clamp(ph / 0.22, 0, 1) * math.clamp((1 - ph) / 0.1, 0, 1)
			local show = cry > 0.02 and size > 0.05
			d.part.Transparency = show and 1 - 0.85 * math.min(cry * 1.5, 1) or 1
			if show then
				local k = size * (0.7 + 0.3 * cry)
				d.part.Size = Vector3.new(0.065 * k, (0.085 + 0.05 * sin(pi * run)) * k, 0.03 * k)
				d.weld.C0 = CFrame.new(s * x, dy, skinZ(x, dy) - 0.006) * CFrame.Angles(0, rad(-s * 25), 0)
			end
		end
	end
end

local made = setmetatable({}, {__mode = "k"})
function M.get(rig)
	local f = made[rig]
	if not f or f.folder.Parent ~= rig then
		f = M.new(rig)
		made[rig] = f
	end
	return f
end
function M:destroy() self.folder:Destroy() end
return M
