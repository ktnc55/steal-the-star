--!nocheck
-- Baut für jeden Spieler eine eigene seitliche Kampfbahn (wie ein 2D-Sidescroller)
-- und erstellt Gegner-Modelle.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local SpriteData = require(ReplicatedStorage.Shared:WaitForChild("SpriteData"))

local Arena = {}

-- Modelle aus Blender (optional). Fehlen sie, werden einfache Blöcke benutzt.
function Arena.RotationFix()
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return CFrame.Angles(0, math.rad(assets and assets:GetAttribute("RotationFixY") or 0), 0)
end

local function asset(kind, themeKey)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild(kind)
	return folder and folder:FindFirstChild(themeKey)
end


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
		Size = Vector3.new(L + 120, 6, 50),
		CFrame = CFrame.new(L / 2, y - 3, z + 13),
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
		Size = Vector3.new(L + 300, 160, 2),
		CFrame = CFrame.new(L / 2, y + 60, z + 40),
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
			CFrame = CFrame.new(x, y + h / 2, z + 34),
			CanCollide = false,
			CastShadow = false,
			Parent = model,
		})
		table.insert(themed.Hill, hill)
		-- zweite Stufe für den Treppen-/Pixel-Look
		local top = part({
			Name = "Hill",
			Size = Vector3.new(w * 0.55, h * 0.35, 4),
			CFrame = CFrame.new(x + rng:NextNumber(-2, 2), y + h + h * 0.175, z + 34),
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

	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = model

	model.Parent = arenasFolder

	local arena = {
		Slot = slot,
		Model = model,
		Enemies = enemies,
		Decor = decor,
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
		p.Transparency = SpriteData.GetBackground(t.Key) and 1 or 0
		p.Material = Enum.Material.SmoothPlastic
	end
	Arena.PlaceDecor(arena, t)
end

-- Bäume, Felsen, Kristalle ... im Hintergrund verteilen
function Arena.PlaceDecor(arena, theme)
	arena.Decor:ClearAllChildren()
	local set = asset("Decor", theme.Key)
	if not set then
		return
	end
	local templates = {}
	for _, d in ipairs(set:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(templates, d)
		end
	end
	if #templates == 0 then
		return
	end
	local rng = Random.new(arena.Slot * 31 + arena.ThemeIndex)
	local x = -30
	while x < arena.Length + 30 do
		local template = templates[rng:NextInteger(1, #templates)]
		local piece = template:Clone()
		local scale = rng:NextNumber(1.3, 2.1)
		piece.Size = template.Size * scale
		piece.Anchored = true
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		local zOff = rng:NextNumber(8, 26)
		piece.CFrame = CFrame.new(x, arena.Y + piece.Size.Y / 2, arena.Z + zOff)
			* CFrame.Angles(0, math.rad(rng:NextNumber(-35, 35)), 0)
		piece.Parent = arena.Decor
		x += rng:NextNumber(7, 16)
	end
end

function Arena.SpawnPosition(arena)
	-- Start am Ende mit großem X: das ist auf dem Bildschirm links, gelaufen wird nach rechts
	return CFrame.new(arena.Length - 12, arena.Y + 4, arena.Z) * CFrame.Angles(0, math.pi / 2, 0)
end

function Arena.Destroy(arena)
	usedSlots[arena.Slot] = nil
	arena.Model:Destroy()
end

---------------------------------------------------------------------
-- Gegner
---------------------------------------------------------------------
local function addHealthBar(body, size, isBoss)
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
end

function Arena.MakeEnemy(arena, themeIndex, isBoss)
	local t = Config.Themes[themeIndex]
	local size = isBoss and 7.5 or 3.2

	local model = Instance.new("Model")
	model.Name = isBoss and "Boss" or "Enemy"

	-- 2D-Sprite: nur ein unsichtbarer Körper, das Bild zeichnet EnemySprites auf dem Client
	local variants = SpriteData.EnemyVariants(t.Key, isBoss)
	if variants > 0 then
		local body = part({
			Name = "Body",
			Size = Vector3.new(size, size, size),
			Transparency = 1,
			CanCollide = false,
			CanTouch = false,
			CastShadow = false,
			Parent = model,
		})
		model.PrimaryPart = body
		model:SetAttribute("Sprite", true)
		model:SetAttribute("Theme", t.Key)
		model:SetAttribute("Boss", isBoss)
		model:SetAttribute("Variant", math.random(1, variants))
		addHealthBar(body, size, isBoss)
		return model, size
	end

	-- Blender-Modell benutzen, falls vorhanden
	local set = asset("Enemies", t.Key)
	local template = set and (set:FindFirstChild(isBoss and "Boss" or "Enemy", true) or set:FindFirstChild("Enemy", true))
	if template and template:IsA("BasePart") then
		local body = template:Clone()
		body.Name = "Body"
		body.Size = template.Size * (size / template.Size.Y)
		body.Anchored = true
		body.CanCollide = false
		body.CanTouch = false
		body.Parent = model
		model.PrimaryPart = body
		model:SetAttribute("Mesh", true)
		addHealthBar(body, size, isBoss)
		return model, size
	end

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
			CFrame = body.CFrame * CFrame.new(side * size * 0.3, size * 0.65, 0),
			CanCollide = false,
			Parent = model,
		})
		-- leuchtende Augen (zeigen Richtung -X, also zum Spieler)
		part({
			Name = "Eye",
			Size = Vector3.new(size * 0.18, size * 0.18, 0.2),
			Color = isBoss and Color3.fromRGB(255, 40, 40) or Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.Neon,
			CFrame = body.CFrame * CFrame.new(side * size * 0.22, size * 0.15, -size / 2 - 0.05),
			CanCollide = false,
			Parent = model,
		})
	end

	addHealthBar(body, size, isBoss)

	return model, size
end

return Arena
