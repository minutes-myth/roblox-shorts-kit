-- StashKit.
-- Sets no current video uses live in the folder ServerStorage.ShortsKit.Stash instead of Workspace. Nothing is deleted.
--   K.put("Home.SisChargers") -> a nested story set (scene lists "SisChargers" in S.needs)
--   K.put("OldStreet")   -> World.OldStreet (or a Workspace child) moves into the stash
--   K.take("OldStreet")  -> back to where it came from (attribute StashedFrom)
--   K.ensure(scene)       -> takes every set the scene's shots name (sh.set) or its prop paths start with, plus S.needs.
--                            call it at Play, so a stashed set can never break a scene.
--   K.list()              -> names in the stash
-- Put the names of the sets you never want stashed in KEEP.
local K = {}
local KEEP = { Places = true }
local function folder()
	local it = game.ServerStorage.ShortsKit
	local f = it:FindFirstChild("Stash")
	if not f then f = Instance.new("Folder"); f.Name = "Stash"; f.Parent = it end
	return f
end
function K.put(name)
	assert(not KEEP[name], name .. " is the permanent world, never stashed")
	local fw = workspace:FindFirstChild("World")
	local o
	if name:find("%.") then -- nested story set, e.g. "Home.SisChargers" (stashed as "SisChargers"; list it in the scene's S.needs)
		o = fw
		for part in name:gmatch("[^%.]+") do o = o and o:FindFirstChild(part) end
	else
		o = (fw and fw:FindFirstChild(name)) or workspace:FindFirstChild(name)
	end
	if not o then return false end
	o:SetAttribute("StashedFrom", o.Parent:GetFullName())
	o.Parent = folder()
	return true
end
function K.take(name)
	local o = folder():FindFirstChild(name)
	if not o then return false end
	local from = o:GetAttribute("StashedFrom") or "Workspace.World"
	local parent = game
	for part in from:gmatch("[^%.]+") do parent = parent and parent:FindFirstChild(part) end
	o.Parent = parent or workspace.World
	return true
end
function K.ensure(S)
	local want, took = {}, {}
	for _, sh in ipairs(S.shots or {}) do
		if sh.set then want[sh.set] = true end
		for _, ev in ipairs(sh.props or {}) do
			local first = type(ev[2]) == "string" and ev[2]:match("^([^%.]+)")
			if first then want[first] = true end
		end
	end
	for _, n in ipairs(S.needs or {}) do want[n] = true end
	for n in pairs(want) do if K.take(n) then table.insert(took, n) end end
	return took
end
function K.list()
	local t = {}
	for _, c in ipairs(folder():GetChildren()) do table.insert(t, c.Name) end
	return t
end
return K
