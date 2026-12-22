--!nocheck
-- Waffe in der Hand und Aura (Verwandlung) am Charakter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local SkinData = require(Shared:WaitForChild("SkinData"))

local Visuals = {}

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

function Visuals.UpdateWeapon(character, weaponId)
	if not character then
		return
	end
	local old = character:FindFirstChild("HunterWeapon")
	if old then
		old:Destroy()
	end
	local w = Config.Weapons[weaponId]
	if not w then
		return
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if not hand then
		return
	end
	local rarity = Config.Rarities[w.Rarity]

	local model = Instance.new("Model")
	model.Name = "HunterWeapon"

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.35, 0.35, 1.2)
	handle.Color = Color3.fromRGB(50, 40, 35)
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = model

	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.15, 0.6, w.Length)
	blade.Color = rarity.Color
	blade.Material = (w.Rarity == "Common" or w.Rarity == "Uncommon") and Enum.Material.Metal or Enum.Material.Neon
	blade.CanCollide = false
	blade.Massless = true
	blade.Parent = model

	-- Klinge zeigt in Blickrichtung nach vorne/oben
	local handCF = hand.CFrame * CFrame.new(0, -hand.Size.Y / 2, 0) * CFrame.Angles(math.rad(-70), 0, 0)
	handle.CFrame = handCF
	blade.CFrame = handCF * CFrame.new(0, 0, -(0.6 + w.Length / 2))

	if w.Rarity == "Legendary" or w.Rarity == "Mythic" then
		local p = Instance.new("ParticleEmitter")
		p.Color = ColorSequence.new(rarity.Color)
		p.LightEmission = 1
		p.Size = NumberSequence.new(0.4, 0)
		p.Lifetime = NumberRange.new(0.3, 0.6)
		p.Rate = 25
		p.Speed = NumberRange.new(0.5, 1.5)
		p.Parent = blade
	end

	weld(hand, handle)
	weld(handle, blade)
	model.Parent = character
end

function Visuals.UpdateAura(character, classIndex, heroKey)
	if not character then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = root:FindFirstChild("HunterAura")
	if old then
		old:Destroy()
	end
	local oldLight = root:FindFirstChild("HunterLight")
	if oldLight then
		oldLight:Destroy()
	end
	local class = Config.Classes[classIndex]
	local hero = Config.Heroes[heroKey or ""]
	local color = hero and hero.Color or class and class.Aura
	if not color then
		return
	end
	if hero then
		classIndex = #Config.Classes -- mythische Helden leuchten immer am stärksten
	end

	local aura = Instance.new("ParticleEmitter")
	aura.Name = "HunterAura"
	aura.Color = ColorSequence.new(color)
	aura.LightEmission = 1
	aura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	aura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2 + classIndex * 0.2),
		NumberSequenceKeypoint.new(1, 0),
	})
	aura.Lifetime = NumberRange.new(0.4, 0.8)
	aura.Rate = 15 + classIndex * 10
	aura.Speed = NumberRange.new(2, 4)
	aura.SpreadAngle = Vector2.new(20, 20)
	aura.EmissionDirection = Enum.NormalId.Top
	aura.ZOffset = -2 -- hinter dem 2D-Sprite zeichnen, sonst verdeckt die Aura den Helden
	aura.Parent = root

	local light = Instance.new("PointLight")
	light.Name = "HunterLight"
	light.Color = color
	light.Range = 8 + classIndex
	light.Brightness = 2
	light.Parent = root
end

---------------------------------------------------------------------
-- Anime-Skins (aus Blender, liegen in ReplicatedStorage.Assets.Hunters)
---------------------------------------------------------------------
local function assetsFolder(name)
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild(name), assets
end

-- Sucht den Skin der Klasse; fehlt er, wird der nächstniedrigere genommen
local function findSkin(classIndex)
	local hunters = assetsFolder("Hunters")
	if not hunters then
		return nil
	end
	for i = classIndex, 1, -1 do
		local id = "Class" .. i
		local model = hunters:FindFirstChild(id)
		if model and SkinData[id] then
			return model, SkinData[id]
		end
	end
	return nil
end

function Visuals.HasSkins()
	local hunters = assetsFolder("Hunters")
	return hunters ~= nil and #hunters:GetChildren() > 0
end

-- Standard-R15-Körper erzwingen, damit die Skin-Teile genau passen
function Visuals.PrepareBody(humanoid)
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 or not Visuals.HasSkins() then
		return
	end
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale = 1
	desc.WidthScale = 1
	desc.DepthScale = 1
	desc.HeadScale = 1
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local ok, err = pcall(function()
		humanoid:ApplyDescription(desc)
	end)
	if not ok then
		warn("[Visuals] Körper konnte nicht angepasst werden: " .. tostring(err))
	end
end

function Visuals.ApplySkin(character, classIndex)
	if not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	local template, data = findSkin(classIndex)
	if not template then
		return
	end

	local old = character:FindFirstChild("HunterSkin")
	if old then
		old:Destroy()
	end

	-- Normale Avatar-Teile ausblenden
	for _, child in ipairs(character:GetChildren()) do
		if child:IsA("Accessory") or child:IsA("Shirt") or child:IsA("Pants") or child:IsA("ShirtGraphic") then
			child:Destroy()
		elseif child:IsA("BasePart") and data.Parts[child.Name] then
			child.Transparency = 1
			for _, d in ipairs(child:GetChildren()) do
				if d:IsA("Decal") then
					d:Destroy()
				end
			end
		end
	end

	local _, assets = assetsFolder("Hunters")
	local rotY = math.rad(assets:GetAttribute("RotationFixY") or 0)
	local rotFix = CFrame.Angles(0, rotY, 0)

	local folder = Instance.new("Folder")
	folder.Name = "HunterSkin"
	for partName, info in pairs(data.Parts) do
		local body = character:FindFirstChild(partName)
		local mesh = template:FindFirstChild(partName, true)
		if body and mesh and mesh:IsA("BasePart") then
			local piece = mesh:Clone()
			for _, c in ipairs(piece:GetChildren()) do
				if c:IsA("JointInstance") or c:IsA("WeldConstraint") then
					c:Destroy()
				end
			end
			piece.Name = partName .. "Skin"
			piece.Anchored = false
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			piece.Massless = true
			piece.CastShadow = true
			piece.Size = info.Size
			piece.CFrame = body.CFrame * CFrame.new(info.Offset) * rotFix
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = piece
			weld.Parent = piece
			piece.Parent = folder
		end
	end
	folder.Parent = character
end

return Visuals
