--!nocheck
-- Speichern und Laden der Spielerdaten (DataStore).
-- In Roblox Studio: Game Settings > Security > "Enable Studio Access to API Services" einschalten.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))

local DataService = {}

local STORE_NAME = "AwakenedHunters_v1"
local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local function defaultData()
	local upgrades = {}
	for _, stat in ipairs(Config.UpgradeOrder) do
		upgrades[stat] = 0
	end
	return {
		Gold = 0,
		Gems = Config.StartGems,
		Level = 1,
		Exp = 0,
		Stage = 1,
		MaxStage = 1,
		Class = 1,
		Upgrades = upgrades,
		Weapons = { rusty = 1 },
		Equipped = "rusty",
		Hero = "", -- angelegter mythischer Held ("" = keiner)
		LastOnline = os.time(),
		OfflineGold = 0, -- noch nicht eingesammelte Offline-Belohnung
		OfflineSeconds = 0,
		TotalSummons = 0,
		Missions = { Day = 0, Progress = {}, Claimed = {} }, -- tägliche Missionen
		Finished = false, -- Endboss besiegt
		Receipts = {}, -- zuletzt gutgeschriebene Käufe
	}
end

-- Fehlende Felder (z. B. nach einem Update) mit Standardwerten auffüllen
local function reconcile(data, template)
	for key, value in pairs(template) do
		if data[key] == nil then
			data[key] = value
		elseif type(value) == "table" and type(data[key]) == "table" and key ~= "Weapons" then
			reconcile(data[key], value)
		end
	end
	return data
end

function DataService.Load(player)
	local key = "player_" .. player.UserId
	if not store then
		return defaultData(), false
	end
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			if type(result) == "table" then
				return reconcile(result, defaultData()), true
			end
			return defaultData(), true
		end
		warn("[DataService] Laden fehlgeschlagen (Versuch " .. attempt .. "): " .. tostring(result))
		local msg = string.lower(tostring(result))
		if string.find(msg, "api", 1, true) and string.find(msg, "studio", 1, true) then
			break -- in Studio ist der Speicher-Zugriff aus: nicht unnötig warten
		end
		task.wait(1.5 * attempt)
	end
	-- Laden ging schief: mit Standarddaten spielen, aber NICHT speichern,
	-- damit der alte Spielstand nicht überschrieben wird.
	return defaultData(), false
end

-- Liefert true, wenn wirklich gespeichert wurde
function DataService.Save(player, data, canSave)
	if not canSave or not store or not data then
		return false
	end
	data.LastOnline = os.time()
	local key = "player_" .. player.UserId
	local ok, err = pcall(function()
		store:SetAsync(key, data)
	end)
	if not ok then
		warn("[DataService] Speichern fehlgeschlagen: " .. tostring(err))
	end
	return ok
end

function DataService.IsStudio()
	return RunService:IsStudio()
end

return DataService
