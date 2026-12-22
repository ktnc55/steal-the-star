--!nocheck
-- Seitliche 2D-Kamera (Sidescroller-Ansicht) und Bewegung nur nach links/rechts.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer

local CameraController = {}

local CAMERA_DISTANCE = 42
local CAMERA_HEIGHT = 8
local LOOK_HEIGHT = 5.5
local FOV = 38

local shakeUntil = 0
local shakeStrength = 0
local camX = nil
local facingDir = -1 -- -1 = auf dem Bildschirm rechts, 1 = links
local forcedUntil = 0

-- Blickrichtung setzen (z. B. Auto-Modus schaut zum Gegner)
function CameraController.SetFacing(dir, hold)
	if dir ~= 0 then
		facingDir = dir
		forcedUntil = os.clock() + (hold or 0.3)
	end
end

function CameraController.GetFacing()
	return facingDir
end

function CameraController.Shake(strength, duration)
	shakeStrength = math.max(shakeStrength, strength)
	shakeUntil = math.max(shakeUntil, os.clock() + duration)
end

function CameraController.Start()
	local camera = Workspace.CurrentCamera

	RunService:BindToRenderStep("HunterSideCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
		local laneZ = player:GetAttribute("LaneZ")
		local laneY = player:GetAttribute("LaneY")
		local length = player:GetAttribute("ArenaLength") or 400
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not laneZ or not root then
			return
		end

		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = FOV

		-- Spieler auf der Bahn halten (nur X-Achse + Springen)
		local pos = root.Position
		if math.abs(pos.Z - laneZ) > 0.05 then
			root.CFrame = CFrame.new(pos.X, pos.Y, laneZ) * root.CFrame.Rotation
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
		end

		-- Held schaut schräg zur Kamera (3/4-Ansicht), damit man das Gesicht sieht
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.AutoRotate = false
			local vx = root.AssemblyLinearVelocity.X
			if math.abs(vx) > 2 and os.clock() > forcedUntil then
				facingDir = vx > 0 and 1 or -1
			end
			local p = root.Position
			local targetCf = CFrame.lookAt(p, p + Vector3.new(facingDir, 0, -0.9))
			root.CFrame = root.CFrame:Lerp(targetCf, math.min(dt * 14, 1))
		end

		-- weich folgen
		local targetX = math.clamp(pos.X, 25, length - 25)
		camX = camX and (camX + (targetX - camX) * math.min(dt * 8, 1)) or targetX

		local offset = Vector3.zero
		if os.clock() < shakeUntil then
			offset = Vector3.new(
				(math.random() - 0.5) * shakeStrength,
				(math.random() - 0.5) * shakeStrength,
				0
			)
		else
			shakeStrength = 0
		end

		local eye = Vector3.new(camX, laneY + CAMERA_HEIGHT, laneZ - CAMERA_DISTANCE) + offset
		local look = Vector3.new(camX, laneY + LOOK_HEIGHT, laneZ) + offset
		camera.CFrame = CFrame.lookAt(eye, look)
	end)
end

return CameraController
