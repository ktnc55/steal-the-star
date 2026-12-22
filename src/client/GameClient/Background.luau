--!nocheck
-- Pixel-Hintergrund hinter der Kampfbahn: zwei Ebenen, die sich unterschiedlich schnell bewegen (Parallax).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SpriteData = require(Shared:WaitForChild("SpriteData"))
local Config = require(Shared:WaitForChild("Config"))

local player = Players.LocalPlayer
local Background = {}

local WIDTH = 220 -- Studs, breiter als jeder Bildschirm
local PIXEL = 1 / 6 -- Studs pro Bildpixel, etwa so groß wie bei den Figuren
local DEPTH = 37 -- Abstand hinter der Kampfbahn
local SPEED = { 0.35, 0.8 } -- hintere und vordere Ebene (1 = bewegt sich wie die Welt)

local part, themeKey
local layers = {} -- { Images, Width }

local function build(key)
	local data, url = SpriteData.GetBackground(key)
	themeKey = key
	if part then
		part:Destroy()
		part = nil
	end
	layers = {}
	if not data then
		return
	end
	local height = data[1][4]
	part = Instance.new("Part")
	part.Name = "PixelBackground"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(WIDTH, height * PIXEL, 0.2)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front -- zeigt zur Kamera
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(WIDTH / PIXEL, height)
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Parent = part
	for i, layer in ipairs(data) do
		local x, y, w, h = table.unpack(layer)
		local images = {}
		for n = 0, math.ceil(WIDTH / PIXEL / w) do
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.BorderSizePixel = 0
			image.Size = UDim2.fromOffset(w, h)
			image.Image = url
			image.ImageRectOffset = Vector2.new(x, y)
			image.ImageRectSize = Vector2.new(w, h)
			image.ResampleMode = Enum.ResamplerMode.Pixelated
			image.ZIndex = i
			image.Parent = gui
			images[n] = image
		end
		layers[i] = { Images = images, Width = w }
	end
	part.Parent = Workspace
end

function Background.SetStage(stage)
	local key = Config.Themes[Config.ThemeIndex(stage)].Key
	if key ~= themeKey then
		build(key)
	end
end

function Background.Start()
	RunService:BindToRenderStep("PixelBackground", Enum.RenderPriority.Last.Value, function()
		local laneZ, laneY = player:GetAttribute("LaneZ"), player:GetAttribute("LaneY")
		if not part or not laneZ or not laneY then
			return
		end
		-- Die Wand folgt der Kamera, nur ihr Inhalt wird verschoben. +X ist auf dem Bildschirm links.
		local camX = Workspace.CurrentCamera.CFrame.Position.X
		part.CFrame = CFrame.new(camX, laneY - 1.5 + part.Size.Y / 2, laneZ + DEPTH)
		for i, layer in ipairs(layers) do
			local shift = math.floor(camX / PIXEL * SPEED[i]) % layer.Width - layer.Width
			for n, image in pairs(layer.Images) do
				image.Position = UDim2.fromOffset(shift + n * layer.Width, 0)
			end
		end
	end)
end

return Background
