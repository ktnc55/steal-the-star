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

local player = Players.LocalPlayer

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

CameraController.Start()
Hud.Start()

Remotes.State.OnClientEvent:Connect(function(state)
	Hud.SetState(state)
end)

Remotes.Damage.OnClientEvent:Connect(function(hits)
	for _, hit in ipairs(hits) do
		Effects.DamageNumber(hit.Pos, hit.Amount, hit.Crit)
	end
end)

Remotes.SkillFx.OnClientEvent:Connect(function(info)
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
				if nearest and best > Config.AttackRange * 0.7 then
					local dir = math.sign(nearest.Position.X - root.Position.X)
					humanoid:MoveTo(Vector3.new(nearest.Position.X - dir * 3, root.Position.Y, root.Position.Z))
				elseif nearest then
					-- in Reichweite: stehen bleiben und zum Gegner schauen
					humanoid:MoveTo(root.Position)
					local dir = math.sign(nearest.Position.X - root.Position.X)
					if dir ~= 0 then
						root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(dir, 0, 0))
					end
				end
			end
		end
	end
end)
