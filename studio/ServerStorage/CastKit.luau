--!nocheck
-- CastKit: makes a character of the video and puts it in workspace.Cast. Edit mode only, needs the internet (the catalog).
--   local C = require(game.ServerStorage.ShortsKit.CastKit:Clone())
--   C.make("BO", {hair = {63690008}, shirt = 607785314, pants = 398633812, skin = Color3.fromRGB(255, 214, 184)})
-- hair / hats / face / back / neck / front / shoulder / waist = lists of catalog ids of CLASSIC accessories; shirt, pants, tshirt = classic clothes.
-- torso, leftArm, rightArm, leftLeg, rightLeg = ids of body parts.
-- skin = one colour, or {head =, torso =, arms =, legs =}. size = 1 for adults, about 0.7 for a child (the head keeps its size, so faces read).
-- Drawn faces (every character without a dynamic head): teeth = "full" | "gap" | "none", girl = true (lashes), old = true, freckles = true.
-- FACES FROM THE CATALOG: faces = {rest = 71078060190003, shocked = 86686107415296, ...}. A number = a catalog head, {picture = id} = a face picture on a
--   plain head. In a shot: bo:to(t, 0, {face = "shocked"}). `rest` is needed. Every face is a whole head on the same neck and only one is seen, so a
--   change happens on the exact frame. Such a character does not use the drawn faces.
-- ONE ANIMATED FACE: live = 88374809182803 (a dynamic head): it blinks, looks around and moves its mouth. Use bo:emo(t, "happy", 0.2) with the names in
--   FilmKit K.EMO, and bo:speak(words). A character has drawn faces, OR faces, OR live.
-- SEARCH: print(C.search("face", "shocked"))    print(C.search("hair", "messy brown", 20))      kinds: see C.KINDS. Look at a few in Studio before you choose.
-- The look is written down as code, so the character can always be made again exactly the same: keep one <Name>Cast module per video or one for your fixed cast.
local C = {}
local Players = game:GetService("Players")
local SLOT = {hair = "HairAccessory", hats = "HatAccessory", face = "FaceAccessory", neck = "NeckAccessory", shoulder = "ShouldersAccessory", front = "FrontAccessory", back = "BackAccessory", waist = "WaistAccessory"}
local BODY = {torso = "Torso", leftArm = "LeftArm", rightArm = "RightArm", leftLeg = "LeftLeg", rightLeg = "RightLeg"}
local function folder()
	local f = workspace:FindFirstChild("Cast")
	if not f then f = Instance.new("Folder"); f.Name = "Cast"; f.Parent = workspace end
	return f
end
local T = Enum.AvatarAssetType
C.KINDS = {face = T.DynamicHead, hair = T.HairAccessory, hat = T.Hat, glasses = T.FaceAccessory, neck = T.NeckAccessory, shoulder = T.ShoulderAccessory, front = T.FrontAccessory,
	back = T.BackAccessory, waist = T.WaistAccessory, shirt = T.Shirt, pants = T.Pants, tshirt = T.TShirt}
-- the avatar catalog: one line per find, "id  name  price"
function C.search(kind, words, n)
	local q = CatalogSearchParams.new(); q.SearchKeyword = words; q.IncludeOffSale = true; q.AssetTypes = {(assert(C.KINDS[kind], "CastKit: no kind " .. tostring(kind)))}
	local out = {}
	for i, v in game:GetService("AvatarEditorService"):SearchCatalogAsync(q):GetCurrentPage() do
		if i > (n or 12) then break end
		table.insert(out, string.format("%d  %s  %s", v.Id, v.Name, v.Price and v.Price .. " Robux" or "not for sale (works in a film)"))
	end
	return #out > 0 and table.concat(out, "\n") or "nothing found"
end
function C.describe(o)
	local d = Instance.new("HumanoidDescription")
	for k, prop in SLOT do if o[k] then d[prop] = table.concat(o[k], ",") end end
	for k, prop in BODY do if o[k] then d[prop] = o[k] end end
	if o.shirt then d.Shirt = o.shirt end
	if o.pants then d.Pants = o.pants end
	if o.tshirt then d.GraphicTShirt = o.tshirt end
	local s = o.skin or Color3.fromRGB(255, 214, 184)
	if typeof(s) == "Color3" then s = {head = s, torso = s, arms = s, legs = s} end
	d.HeadColor, d.TorsoColor = s.head, s.torso or s.head
	d.LeftArmColor, d.RightArmColor = s.arms or s.head, s.arms or s.head
	d.LeftLegColor, d.RightLegColor = s.legs or s.head, s.legs or s.head
	return d
end
function C.make(name, o)
	assert(not game:GetService("RunService"):IsRunning(), "CastKit: Edit mode only")
	o = o or {}
	local m = Players:CreateHumanoidModelFromDescriptionAsync(C.describe(o), Enum.HumanoidRigType.R6)
	m.Name = name
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") then d:Destroy()
		elseif d:IsA("BasePart") then d.CanCollide, d.CanTouch = false, false end
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	h.DisplayDistanceType, h.HealthDisplayType, h.BreakJointsOnDeath = Enum.HumanoidDisplayDistanceType.None, Enum.HumanoidHealthDisplayType.AlwaysOff, false
	m.PrimaryPart = m.HumanoidRootPart; m.HumanoidRootPart.Anchored = true; m.HumanoidRootPart.Transparency = 1
	if o.size and o.size ~= 1 then
		local head = m.Head.Size
		m:ScaleTo(o.size)
		if o.keepHead ~= false then C.headSize(m, head) end
	end
	m:SetAttribute("FaceTeeth", o.teeth); m:SetAttribute("FaceGirl", o.girl); m:SetAttribute("FaceOld", o.old); m:SetAttribute("FaceFreckles", o.freckles)
	if o.faces then C.faces(m, o.faces) end
	if o.live then C.live(m, o.live) end
	local f = folder(); local old = f:FindFirstChild(name); if old then old:Destroy() end
	m:PivotTo(CFrame.new(36200 + #f:GetChildren() * 9, -40, 660)); m.Parent = f
	return m
end
-- a head from the catalog, as tall as `tall`. It is taken from an R15 body: on an R6 body Roblox turns it into a flat mesh with black skin.
local function catalogHead(id, tall)
	local d = Instance.new("HumanoidDescription"); d.Head = id
	local t = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	local p = t.Head; p.Parent = nil; t:Destroy()
	assert(p:IsA("MeshPart"), "asset " .. id .. " is not a catalog head")
	for _, c in p:GetChildren() do if c:IsA("JointInstance") or c:IsA("Decal") or c:IsA("Constraint") then c:Destroy() end end
	p.Size *= tall / p.Size.Y; return p
end
local function wear(m, p, name)
	p.Name, p.Color, p.Material = name, m.Head.Color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
	for _, d in m.Head:GetChildren() do if d:IsA("Decal") then d:Destroy() end end
	m.Head.Transparency = 1
	local w = Instance.new("Weld"); w.Name, w.Part0, w.Part1 = "FaceWeld", m.Head, p; w.Parent = p
end
function C.live(m, id)
	local p = catalogHead(id, m.Head.Size.Y)
	assert(p:FindFirstChildOfClass("FaceControls"), "asset " .. id .. " cannot move its face, use it in `faces`")
	local old = m:FindFirstChild("DynHead"); if old then old:Destroy() end
	wear(m, p, "DynHead"); p.Parent = m
end
-- one head per expression, welded to the real head; returns the names it could not load
function C.faces(m, list)
	assert(list.rest, "CastKit: faces needs a `rest` face")
	local head = m.Head; local f = m:FindFirstChild("Faces") or Instance.new("Folder"); f.Name = "Faces"; f.Parent = m
	local failed = {}
	for name, id in list do
		local ok, err = pcall(function()
			local p
			if type(id) == "number" then
				p = catalogHead(id, head.Size.Y)
				for _, c in p:GetDescendants() do if not (c:IsA("SurfaceAppearance") or c:IsA("WrapTarget")) then c:Destroy() end end
			else
				p = Instance.new("Part"); p.Size = head.Size; p.TopSurface, p.BottomSurface = 0, 0
				local mesh = head:FindFirstChildOfClass("SpecialMesh"); if mesh then mesh:Clone().Parent = p end
				local tex = "rbxassetid://" .. id.picture
				local d = Instance.new("Decal"); d.Name = "face"; d.Face = Enum.NormalId.Front; d.Texture = tex; d.Parent = p
			end
			wear(m, p, name); p.Transparency = name == "rest" and 0 or 1
			local old = f:FindFirstChild(name); if old then old:Destroy() end
			p.Parent = f
		end)
		if not ok then table.insert(failed, name .. ": " .. tostring(err)) end
	end
	if #failed > 0 then warn("CastKit: faces not loaded: " .. table.concat(failed, "; ")) end
	return failed
end
-- the body gets smaller, the head and what sits on it does not: the neck and the attachments move with it
function C.headSize(m, size)
	local head = m.Head; local k = size.Y / head.Size.Y
	head.Size = size
	for _, a in head:GetChildren() do if a:IsA("Attachment") then a.Position *= k end end
	local neck = m.Torso:FindFirstChild("Neck")
	if neck then neck.C1 = CFrame.new(neck.C1.Position * k) * neck.C1.Rotation end
	for _, acc in m:GetChildren() do
		local h = acc:IsA("Accessory") and acc:FindFirstChild("Handle"); local w = h and h:FindFirstChildWhichIsA("Weld")
		if w and w.Part1 == head then
			h.Size *= k; local mesh = h:FindFirstChildOfClass("SpecialMesh"); if mesh then mesh.Scale *= k end
			w.C0 = CFrame.new(w.C0.Position * k) * w.C0.Rotation; w.C1 = CFrame.new(w.C1.Position * k) * w.C1.Rotation
		end
	end
end
-- everybody next to each other in front of the editor camera, to look at them together; C.away() parks them again
function C.lineup(at)
	at = at or CFrame.new(0, 3, 0); local list = folder():GetChildren(); local i = 0
	for _, m in list do if m:IsA("Model") then m:PivotTo(at * CFrame.new((i - (#list - 1) / 2) * 5, 0, 0)); i += 1 end end
end
function C.away() local i = 0; for _, m in folder():GetChildren() do if m:IsA("Model") then m:PivotTo(CFrame.new(36200 + i * 9, -40, 660)); i += 1 end end end
return C
