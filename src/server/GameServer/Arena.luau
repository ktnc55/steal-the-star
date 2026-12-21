--!nocheck
-- Baut für jeden Spieler eine eigene seitliche Kampfbahn (wie ein 2D-Sidescroller)
-- und erstellt Gegner-Modelle.

local Workspace = game:GetService("Workspace")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local Arena = {}

local arenasFolder = Workspace:FindFirstChild("Arenas") or Instance.new("Folder")
arenasFolder.Name = "Arenas"
arenasFolder.Parent = Workspace

local usedSlots = {}

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

function Arena.Create(player)
	local slot = 0
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true

	local L = Config.ArenaLength
	local y = Config.ArenaBaseY
	local z = Config.LaneStartZ + slot * Config.LaneSpacing

	local model = Instance.new("Model")
	model.Name = player.Name

	local themed = { Ground = {}, Path = {}, Sky = {}, Hill = {} }

	-- Boden
	local ground = part({
		Name = "Ground",
		Size = Vector3.new(L, 6, 24),
		CFrame = CFrame.new(L / 2, y - 3, z),
		Parent = model,
	})
	table.insert(themed.Ground, ground)

	-- Weg vorne (z. B. Erdweg / Lavastreifen)
	local path = part({
		Name = "Path",
		Size = Vector3.new(L, 1, 5),
		CFrame = CFrame.new(L / 2, y - 0.45, z - 8),
		CanCollide = false,
		Parent = model,
	})
	table.insert(themed.Path, path)

	-- Hintergrundwand (Himmel)
	local sky = part({
		Name = "Sky",
		Size = Vector3.new(L + 200, 140, 2),
		CFrame = CFrame.new(L / 2, y + 60, z + 22),
		CanCollide = false,
		CastShadow = false,
		Parent = model,
	})
	table.insert(themed.Sky, sky)

	-- Pixelige Hügel / Felsen im Hintergrund
	local rng = Random.new(slot + 7)
	local x = -60
	while x < L + 60 do
		local w = rng:NextNumber(8, 22)
		local h = rng:NextNumber(6, 30)
		local hill = part({
			Name = "Hill",
			Size = Vector3.new(w, h, 4),
			CFrame = CFrame.new(x, y + h / 2, z + 17),
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
		table.insert(themed.Hill, hill)
		-- zweite Stufe für den Treppen-/Pixel-Look
		local top = part({
			Name = "Hill",
			Size = Vector3.new(w * 0.55, h * 0.35, 4),
			CFrame = CFrame.new(x + rng:NextNumber(-2, 2), y + h + h * 0.175, z + 17),
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
		table.insert(themed.Hill, top)
		x += w * rng:NextNumber(0.6, 1.0)
	end

	-- Unsichtbare Wände links/rechts und hinten/vorne
	for _, wx in ipairs({ -1, L + 1 }) do
		part({
			Name = "Wall",
			Size = Vector3.new(2, 80, 24),
			CFrame = CFrame.new(wx, y + 40, z),
			Transparency = 1,
			Parent = model,
		})
	end

	local enemies = Instance.new("Folder")
	enemies.Name = "Enemies"
	enemies.Parent = model

	model.Parent = arenasFolder

	local arena = {
		Slot = slot,
		Model = model,
		Enemies = enemies,
		Themed = themed,
		Z = z,
		Y = y,
		Length = L,
		ThemeIndex = 0,
	}

	player:SetAttribute("LaneZ", z)
	player:SetAttribute("LaneY", y)
	player:SetAttribute("ArenaLength", L)

	return arena
end

function Arena.ApplyTheme(arena, themeIndex)
	if arena.ThemeIndex == themeIndex then
		return
	end
	arena.ThemeIndex = themeIndex
	local t = Config.Themes[themeIndex]
	for _, p in ipairs(arena.Themed.Ground) do
		p.Color = t.Ground
		p.Material = t.GroundMaterial
	end
	for _, p in ipairs(arena.Themed.Path) do
		p.Color = t.Path
		p.Material = t.PathMaterial
	end
	for _, p in ipairs(arena.Themed.Sky) do
		p.Color = t.Sky
		p.Material = Enum.Material.SmoothPlastic
	end
	for _, p in ipairs(arena.Themed.Hill) do
		p.Color = t.Hill
		p.Material = Enum.Material.SmoothPlastic
	end
end

function Arena.SpawnPosition(arena)
	return CFrame.new(12, arena.Y + 4, arena.Z) * CFrame.Angles(0, -math.pi / 2, 0)
end

function Arena.Destroy(arena)
	usedSlots[arena.Slot] = nil
	arena.Model:Destroy()
end

---------------------------------------------------------------------
-- Gegner
---------------------------------------------------------------------
function Arena.MakeEnemy(arena, themeIndex, isBoss)
	local t = Config.Themes[themeIndex]
	local size = isBoss and 7 or 3

	local model = Instance.new("Model")
	model.Name = isBoss and "Boss" or "Enemy"

	local body = part({
		Name = "Body",
		Size = Vector3.new(size, size, size),
		Color = t.Enemy,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = model,
	})
	model.PrimaryPart = body

	-- Hörner / Ohren für den Monster-Look
	for _, side in ipairs({ -1, 1 }) do
		part({
			Name = "Horn",
			Size = Vector3.new(size * 0.2, size * 0.4, size * 0.2),
			Color = t.Enemy:Lerp(Color3.new(0, 0, 0), 0.4),
			CFrame = body.CFrame * CFrame.new(0, size * 0.65, side * size * 0.3),
			CanCollide = false,
			Parent = model,
		})
		-- leuchtende Augen (zeigen Richtung -X, also zum Spieler)
		part({
			Name = "Eye",
			Size = Vector3.new(0.2, size * 0.18, size * 0.18),
			Color = isBoss and Color3.fromRGB(255, 40, 40) or Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Neon,
			CFrame = body.CFrame * CFrame.new(-size / 2 - 0.05, size * 0.15, side * size * 0.22),
			CanCollide = false,
			Parent = model,
		})
	end

	-- Lebensbalken
	local gui = Instance.new("BillboardGui")
	gui.Name = "HealthGui"
	gui.Size = UDim2.new(isBoss and 8 or 4, 0, isBoss and 0.8 or 0.45, 0)
	gui.StudsOffset = Vector3.new(0, size / 2 + 1.2, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = body
	gui.Parent = body

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	bg.BorderSizePixel = 0
	bg.Parent = gui

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = isBoss and Color3.fromRGB(255, 60, 60) or Color3.fromRGB(230, 50, 50)
	fill.BorderSizePixel = 0
	fill.Parent = bg

	if isBoss then
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1.6, 0)
		label.Position = UDim2.new(0, 0, -1.8, 0)
		label.BackgroundTransparency = 1
		label.Text = "BOSS"
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = Color3.fromRGB(255, 80, 80)
		label.TextStrokeTransparency = 0
		label.Parent = gui
	end

	return model, size
end

return Arena
