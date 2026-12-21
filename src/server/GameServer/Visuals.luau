--!nocheck
-- Waffe in der Hand und Aura (Verwandlung) am Charakter.

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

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

function Visuals.UpdateAura(character, classIndex)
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
	if not class or not class.Aura then
		return
	end

	local aura = Instance.new("ParticleEmitter")
	aura.Name = "HunterAura"
	aura.Color = ColorSequence.new(class.Aura)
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
	aura.Parent = root

	local light = Instance.new("PointLight")
	light.Name = "HunterLight"
	light.Color = class.Aura
	light.Range = 8 + classIndex
	light.Brightness = 2
	light.Parent = root
end

return Visuals
