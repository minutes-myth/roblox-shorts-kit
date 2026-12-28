-- PropScan: quarantine check for Creator Store inserts (rule: scan every insert).
-- Insert into ServerStorage.ShortsKit.PropLib first (scripts there never run), then PropScan.clean(model).
-- Any script with loader/UI/network markers => the WHOLE model is deleted (store meshes from such uploads are not trusted).
-- Otherwise: scripts, sounds, prompts, joints, tools are stripped; parts anchored, non-colliding. Returns verdict, report.
local S = {}
S.MARKERS = { "require", "getfenv", "setfenv", "loadstring", "HttpService", "MarketplaceService", "TeleportService",
	"InsertService", "ScreenBuilder", "CoreGui", "Players", "PlayerGui", "fenv", "\\x" }

function S.clean(m)
	local hits, parts = {}, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then parts += 1 end
		if d:IsA("LuaSourceContainer") then
			for _, k in ipairs(S.MARKERS) do
				if string.find(d.Source, k, 1, true) or d.Name == k then table.insert(hits, d.Name .. ":" .. k) break end
			end
		end
	end
	if #hits > 0 then
		local name = m.Name
		m:Destroy()
		return "DELETED", name .. " deleted, suspicious scripts: " .. table.concat(hits, ", ")
	end
	local parent = m.Parent
	if not m:IsA("Model") then
		local nm = Instance.new("Model"); nm.Name = m.Name
		for _, d in ipairs(m:GetDescendants()) do if d:IsA("BasePart") then d.Parent = nm end end
		m:Destroy(); nm.Parent = parent; m = nm
	end
	for _, t in ipairs(m:GetDescendants()) do if t:IsA("Tool") then for _, c in ipairs(t:GetChildren()) do c.Parent = m end t:Destroy() end end
	local stripped = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ClickDetector") or d:IsA("ProximityPrompt")
			or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("TouchTransmitter") or d:IsA("BillboardGui") then
			d:Destroy(); stripped += 1
		end
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false end
	end
	local _, sz = m:GetBoundingBox()
	return "OK", string.format("%s ok: %d parts, %.1fx%.1fx%.1f, stripped %d", m.Name, parts, sz.X, sz.Y, sz.Z, stripped), m
end

return S
