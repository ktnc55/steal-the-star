--!nocheck
-- Haupt-Clientskript: verbindet Server-Events mit Kamera, HUD und Effekten
-- und steuert den Auto-Modus (Held läuft selbst zum nächsten Gegner).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local StarterGui = game:GetService("StarterGui")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local CameraController = require(script.CameraController)
local Effects = require(script.Effects)
local Hud = require(script.Hud)
local SpriteController = require(script.SpriteController)
local EnemySprites = require(script.EnemySprites)
local Background = require(script.Background)

local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) -- verdeckt sonst die Menü-Knöpfe
end)

CameraController.Start()
Hud.Start()
SpriteController.Start()
EnemySprites.Start()
Background.Start()

local lastHp = nil

Remotes.State.OnClientEvent:Connect(function(state)
	Hud.SetState(state)
	Background.SetStage(state.Data.Stage)
	SpriteController.SetLook(state.Data.Class, state.Hero)
	if lastHp and state.HeroHp < lastHp then
		SpriteController.Play("Hit")
	end
	lastHp = state.HeroHp
end)

Remotes.Damage.OnClientEvent:Connect(function(hits)
	for _, hit in ipairs(hits) do
		Effects.DamageNumber(hit.Pos, hit.Amount, hit.Crit)
	end
end)

Remotes.SkillFx.OnClientEvent:Connect(function(info)
	if info.Id == "basic" then
		SpriteController.Play("Attack1")
		if not SpriteController.IsActive() then
			Effects.Skill(info) -- das Sprite hat schon einen eigenen Schlag-Effekt
		end
		return
	end
	if Config.Skills[info.Id] then
		SpriteController.Play("Attack2")
	end
	Effects.Skill(info)
	if info.Cooldown then
		Hud.SkillUsed(info.Id, info.Cooldown)
	end
end)

Remotes.Notify.OnClientEvent:Connect(function(text, kind)
	Hud.Notify(text, kind)
end)

-- Auto-Modus: zum nächsten Gegner laufen, wenn keiner in Reichweite ist
task.spawn(function()
	while true do
		task.wait(0.2)
		if Hud.IsAuto() then
			local char = player.Character
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local arena = Workspace:FindFirstChild("Arenas") and Workspace.Arenas:FindFirstChild(player.Name)
			local enemies = arena and arena:FindFirstChild("Enemies")
			if humanoid and root and enemies then
				local nearest, best = nil, math.huge
				for _, e in ipairs(enemies:GetChildren()) do
					local body = e.PrimaryPart or e:FindFirstChild("Body")
					if body then
						local dist = math.abs(body.Position.X - root.Position.X) - body.Size.X / 2
						if dist < best then
							nearest, best = body, dist
						end
					end
				end
				if nearest then
					local dir = math.sign(nearest.Position.X - root.Position.X)
					CameraController.SetFacing(dir, 0.4)
					if best > Config.AttackRange * 0.7 then
						humanoid:MoveTo(Vector3.new(nearest.Position.X - dir * 3, root.Position.Y, root.Position.Z))
					else
						-- in Reichweite: stehen bleiben
						humanoid:MoveTo(root.Position)
					end
				end
			end
		end
	end
end)
