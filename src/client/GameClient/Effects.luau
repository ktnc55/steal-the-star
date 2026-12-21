--!nocheck
-- Schadenszahlen, Schlag-Effekte, Skill-Explosionen und Verwandlungs-Effekt.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local CameraController = require(script.Parent.CameraController)

local Effects = {}

local fxFolder = Instance.new("Folder")
fxFolder.Name = "ClientFx"
fxFolder.Parent = Workspace

local activeNumbers = 0
local MAX_NUMBERS = 45

local function anchorPart(pos)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = fxFolder
	return p
end

local function neon(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = fxFolder
	return p
end

---------------------------------------------------------------------
-- Schadenszahlen
---------------------------------------------------------------------
function Effects.DamageNumber(pos, amount, crit)
	if activeNumbers >= MAX_NUMBERS then
		return
	end
	activeNumbers += 1

	local jitter = Vector3.new((math.random() - 0.5) * 3, math.random() * 1.5, -3)
	local holder = anchorPart(pos + jitter)

	local gui = Instance.new("BillboardGui")
	gui.Size = crit and UDim2.fromOffset(240, 70) or UDim2.fromOffset(160, 44)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = holder
	gui.Parent = holder

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = NumberFormat.Short(amount)
	label.TextColor3 = crit and Color3.fromRGB(255, 70, 40) or Color3.fromRGB(255, 235, 120)
	label.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = crit and 3 or 2
	stroke.Color = crit and Color3.fromRGB(60, 0, 0) or Color3.fromRGB(70, 40, 0)
	stroke.Parent = label

	if crit then
		label.Size = UDim2.fromScale(0.4, 0.4)
		label.Position = UDim2.fromScale(0.3, 0.3)
		TweenService:Create(label, TweenInfo.new(0.12, Enum.EasingStyle.Back), {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0),
		}):Play()
	end

	TweenService:Create(holder, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = holder.CFrame + Vector3.new(0, 4, 0),
	}):Play()
	task.delay(0.5, function()
		TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	task.delay(0.95, function()
		holder:Destroy()
		activeNumbers -= 1
	end)
end

---------------------------------------------------------------------
-- Effekte
---------------------------------------------------------------------
local function slash(pos, dir)
	dir = dir ~= 0 and dir or 1
	local arc = neon({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 6, 6),
		Color = Color3.fromRGB(240, 250, 255),
		Transparency = 0.2,
		CFrame = CFrame.new(pos + Vector3.new(dir * 3, 0.5, -1)) * CFrame.Angles(0, math.pi / 2, 0),
	})
	TweenService:Create(arc, TweenInfo.new(0.15), {
		Size = Vector3.new(0.1, 8, 8),
		Transparency = 1,
	}):Play()
	Debris:AddItem(arc, 0.2)
end

local function burst(pos, radius, color, duration)
	local ball = neon({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1, 1, 1),
		Color = color,
		Transparency = 0.15,
		CFrame = CFrame.new(pos),
	})
	TweenService:Create(ball, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(radius * 2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ball, duration + 0.05)

	local ring = neon({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.3, 1, 1),
		Color = color,
		Transparency = 0.1,
		CFrame = CFrame.new(pos - Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
	})
	TweenService:Create(ring, TweenInfo.new(duration), {
		Size = Vector3.new(0.1, radius * 2.4, radius * 2.4),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)
end

local function columns(pos, radius, color, count, height)
	for _ = 1, count do
		local x = pos.X + (math.random() - 0.5) * radius * 2
		local col = neon({
			Size = Vector3.new(0.8, height, 0.8),
			Color = color,
			Transparency = 0.1,
			CFrame = CFrame.new(x, pos.Y + height / 2 - 3, pos.Z),
		})
		TweenService:Create(col, TweenInfo.new(0.35), {
			Size = Vector3.new(0.1, height, 0.1),
			Transparency = 1,
		}):Play()
		Debris:AddItem(col, 0.4)
	end
end

local SKILL_FX = {
	slash = function(pos, s)
		burst(pos, s.Radius * 0.6, s.Color, 0.25)
	end,
	whirl = function(pos, s)
		for i = 0, 2 do
			task.delay(i * 0.08, function()
				burst(pos, s.Radius * (0.6 + i * 0.2), s.Color, 0.35)
			end)
		end
	end,
	thunder = function(pos, s)
		columns(pos, s.Radius, s.Color, 7, 40)
		burst(pos, s.Radius * 0.7, s.Color, 0.3)
	end,
	rift = function(pos, s)
		burst(pos, s.Radius, s.Color, 0.6)
		burst(pos, s.Radius * 0.5, Color3.new(0, 0, 0), 0.5)
	end,
	inferno = function(pos, s)
		columns(pos, s.Radius, s.Color, 12, 18)
		burst(pos, s.Radius, s.Color, 0.5)
	end,
	starfall = function(pos, s)
		for i = 1, 8 do
			task.delay(i * 0.05, function()
				local p = pos + Vector3.new((math.random() - 0.5) * s.Radius * 2, 0, 0)
				columns(p, 1, s.Color, 1, 60)
				burst(p, 5, s.Color, 0.3)
			end)
		end
	end,
	void = function(pos, s)
		burst(pos, s.Radius, Color3.new(0.05, 0, 0.05), 0.9)
		burst(pos, s.Radius * 0.8, s.Color, 0.7)
		columns(pos, s.Radius, s.Color, 14, 70)
	end,
}

function Effects.Awaken(pos, classIndex)
	local class = Config.Classes[classIndex]
	local color = class and class.Aura or Color3.new(1, 1, 1)
	columns(pos, 3, color, 6, 120)
	burst(pos, 30, color, 1.2)
	CameraController.Shake(2.5, 0.8)
end

function Effects.Skill(info)
	if info.Id == "basic" then
		slash(info.Pos, info.Dir or 1)
		return
	end
	if info.Id == "death" then
		burst(info.Pos, (info.Size or 3) * 0.9, Color3.fromRGB(255, 255, 255), 0.25)
		return
	end
	if info.Id == "awaken" then
		Effects.Awaken(info.Pos, info.ClassIndex)
		return
	end
	local skill = Config.Skills[info.Id]
	local fx = SKILL_FX[info.Id]
	if skill and fx then
		fx(info.Pos, skill)
		CameraController.Shake(math.min(0.4 + skill.Mult / 200, 2), 0.25)
	end
end

return Effects
