--!nocheck
-- Zeigt die Gegner als animierte 2D-Pixel-Sprites.
-- Der Server bewegt nur einen unsichtbaren Körper ("Body"), das Bild wird hier gezeichnet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SpriteData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpriteData"))

local player = Players.LocalPlayer
local EnemySprites = {}

local WALK_FPS = 10
local ATTACK_FPS = 9
local FLASH_TIME = 0.12
local FLASH_COLOR = Color3.fromRGB(255, 110, 110)

local tracked = {} -- [Model] = Anzeige

local function create(model, body)
	local isBoss = model:GetAttribute("Boss") == true
	local sheet, url = SpriteData.GetEnemy(model:GetAttribute("Theme"), isBoss, model:GetAttribute("Variant"))
	if not sheet then
		return nil
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "EnemySprite"
	gui.LightInfluence = 0
	gui.ClipsDescendants = false
	gui.Adornee = body

	local image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.Image = url
	image.Parent = gui
	gui.Parent = body

	local view = { Sheet = sheet, Gui = gui, Image = image, Body = body, Phase = math.random() * 10, FlashUntil = 0 }

	local health = body:FindFirstChild("HealthGui")
	if health then
		health.StudsOffset = Vector3.new(0, sheet.Height + sheet.Hover - body.Size.Y / 2 + 0.7, 0)
		-- kurz rot aufblitzen, wenn der Lebensbalken sinkt
		local fill = health:FindFirstChild("Fill", true)
		if fill then
			fill:GetPropertyChangedSignal("Size"):Connect(function()
				view.FlashUntil = os.clock() + FLASH_TIME
			end)
		end
	end
	return view
end

local function animate(view, heroX, now)
	local sheet, body = view.Sheet, view.Body
	local dx = heroX - body.Position.X
	local attacking = math.abs(dx) <= body.Size.X / 2 + 2
	local anim = attacking and sheet.Attack or sheet.Walk
	local index = math.floor(now * (attacking and ATTACK_FPS or WALK_FPS) + view.Phase) % #anim.Frames + 1
	local x, y = anim.Frames[index][1], anim.Frames[index][2]

	-- +X ist auf dem Bildschirm links, die Bilder schauen nach rechts
	local flip = dx > 0
	local w, h, s = anim.W, anim.H, sheet.StudsPerPixel
	if view.Anim ~= anim or view.Flip ~= flip then
		view.Anim, view.Flip = anim, flip
		view.Gui.Size = UDim2.fromScale(w * s, h * s)
		-- Figur über den Körper, Füße auf den Boden, etwas hinter dem Helden zeichnen
		view.Gui.StudsOffset = Vector3.new(
			(w / 2 - anim.AnchorX) * s * (flip and -1 or 1),
			(anim.AnchorY - h / 2) * s - body.Size.Y / 2 + sheet.Hover,
			-0.5
		)
	end
	if flip then
		view.Image.ImageRectOffset = Vector2.new(x + w, y)
		view.Image.ImageRectSize = Vector2.new(-w, h)
	else
		view.Image.ImageRectOffset = Vector2.new(x, y)
		view.Image.ImageRectSize = Vector2.new(w, h)
	end
	view.Image.ImageColor3 = now < view.FlashUntil and FLASH_COLOR or Color3.new(1, 1, 1)
end
local function update()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local arenas = Workspace:FindFirstChild("Arenas")
	local now = os.clock()

	for model in pairs(tracked) do
		if not model:IsDescendantOf(Workspace) then
			tracked[model] = nil
		end
	end
	if not arenas then
		return
	end
	for _, arena in ipairs(arenas:GetChildren()) do
		local enemies = arena:FindFirstChild("Enemies")
		for _, model in ipairs(enemies and enemies:GetChildren() or {}) do
			if model:GetAttribute("Sprite") then
				local body = model:FindFirstChild("Body")
				if body and not tracked[model] then
					tracked[model] = create(model, body)
				end
				if tracked[model] and root then
					animate(tracked[model], root.Position.X, now)
				end
			end
		end
	end
end

function EnemySprites.Start()
	RunService:BindToRenderStep("EnemySprites", Enum.RenderPriority.Last.Value, update)
end

return EnemySprites
