--!nocheck
-- Zeigt den Helden als flaches 2D-Pixel-Sprite und spielt die Animationen ab.
-- Der normale 3D-Avatar wird dabei nur ausgeblendet (er macht weiter die Bewegung).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SpriteData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpriteData"))
local CameraController = require(script.Parent.CameraController)

local player = Players.LocalPlayer
local SpriteController = {}

local FPS = { Idle = 8, Run = 12 }
local ACTION_TIME = { Attack1 = 0.32, Attack2 = 0.45, Hit = 0.25 }
local PRIORITY = { Hit = 1, Attack1 = 2, Attack2 = 3 }

local gui, image
local classIndex = 1
local action, actionStart = nil, 0

local function ensureGui()
	if gui then
		return
	end
	gui = Instance.new("BillboardGui")
	gui.Name = "HeroSprite"
	gui.ResetOnSpawn = false
	gui.LightInfluence = 0
	gui.AlwaysOnTop = false
	gui.ClipsDescendants = false
	image = Instance.new("ImageLabel")
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated -- scharfe Pixel statt verschwommen
	image.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
end

function SpriteController.SetClass(index)
	classIndex = index
end

function SpriteController.IsActive()
	return SpriteData.Get(classIndex) ~= nil
end

-- name: "Attack1", "Attack2" oder "Hit"
function SpriteController.Play(name)
	local now = os.clock()
	local running = action and now - actionStart < ACTION_TIME[action]
	if running and PRIORITY[action] > PRIORITY[name] then
		return
	end
	action, actionStart = name, now
end

local function hideBody(character)
	for _, d in ipairs(character:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
		end
	end
end

local function update()
	local sheet, url = SpriteData.Get(classIndex)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not sheet or not root or not humanoid then
		if gui then
			gui.Enabled = false
		end
		return
	end
	ensureGui()
	gui.Enabled = true
	hideBody(character)

	-- aktuelles Bild der Animation bestimmen
	local now = os.clock()
	local name, frame
	if action then
		local t = (now - actionStart) / ACTION_TIME[action]
		if t < 1 then
			name = action
			frame = math.floor(t * sheet.Anims[name].Count)
		else
			action = nil
		end
	end
	if not name then
		name = math.abs(root.AssemblyLinearVelocity.X) > 2 and "Run" or "Idle"
		frame = math.floor(now * FPS[name]) % sheet.Anims[name].Count
	end

	local index = sheet.Anims[name].Start + frame
	local w, h = sheet.FrameW, sheet.FrameH
	local x = (index % sheet.Cols) * w
	local y = math.floor(index / sheet.Cols) * h

	-- Die Kamera schaut nach +Z, dadurch ist +X auf dem Bildschirm links.
	-- Die Bilder schauen nach rechts und werden für +X gespiegelt.
	local flip = CameraController.GetFacing() > 0
	if flip then
		image.ImageRectOffset = Vector2.new(x + w, y)
		image.ImageRectSize = Vector2.new(-w, h)
	else
		image.ImageRectOffset = Vector2.new(x, y)
		image.ImageRectSize = Vector2.new(w, h)
	end
	if image.Image ~= url then
		image.Image = url
	end

	-- Bild so verschieben, dass die Füße auf dem Boden stehen
	local s = sheet.StudsPerPixel
	local legs = humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or humanoid.HipHeight
	local feet = legs + root.Size.Y / 2
	local offsetX = (w / 2 - sheet.AnchorX) * s
	gui.Adornee = root
	gui.Size = UDim2.fromScale(w * s, h * s)
	gui.StudsOffset = Vector3.new(flip and -offsetX or offsetX, (sheet.AnchorY - h / 2) * s - feet, 0)
end

function SpriteController.Start()
	RunService:BindToRenderStep("HunterSprite", Enum.RenderPriority.Last.Value, update)
end

return SpriteController
