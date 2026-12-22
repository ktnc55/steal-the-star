--!nocheck
-- Weltweite Rangliste: sortiert nach höchster Stage, bei Gleichstand nach Level.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Ranking = {}

local STORE_NAME = "AwakenedHunters_Rank_v1"
local TOP = 50 -- so viele Plätze anzeigen
local REFRESH = 60 -- Sekunden zwischen zwei Abfragen
local LEVEL_SPACE = 1000 -- Punkte = Stage * 1000 + Level (Level bleibt unter 1000)

local store = nil
pcall(function()
	store = DataStoreService:GetOrderedDataStore(STORE_NAME)
end)

local getSessions
local saved = {} -- [UserId] = Punkte aus dem Speicher (nur die besten TOP)
local names = {} -- [UserId] = Name
local sent = {} -- [UserId] = zuletzt gespeicherte Punkte

local function score(data)
	return data.MaxStage * LEVEL_SPACE + data.Level
end

local function nameOf(userId)
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if not ok then
			return "Spieler" -- nächstes Mal nochmal versuchen
		end
		names[userId] = name
	end
	return names[userId]
end

-- Punkte eines Spielers speichern (wartet auf Roblox)
function Ranking.Submit(session)
	local userId = session.Player.UserId
	local points = score(session.Data)
	if not store or not session.CanSave or sent[userId] == points then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(tostring(userId), points)
	end)
	if ok then
		sent[userId] = points
	else
		warn("[Ranking] Speichern fehlgeschlagen: " .. tostring(err))
	end
end

function Ranking.Forget(player)
	sent[player.UserId] = nil
end

local function fetch()
	local ok, result = pcall(function()
		return store:GetSortedAsync(false, TOP):GetCurrentPage()
	end)
	if not ok then
		warn("[Ranking] Laden fehlgeschlagen: " .. tostring(result))
		return
	end
	local fresh = {}
	for _, entry in ipairs(result) do
		local userId = tonumber(entry.key)
		nameOf(userId)
		fresh[userId] = entry.value
	end
	saved = fresh
end

-- Liste für einen Spieler: gespeicherte Plätze plus aktueller Stand aller Spieler auf diesem Server
function Ranking.Get(player)
	local points = table.clone(saved)
	for p, session in pairs(getSessions()) do
		points[p.UserId] = score(session.Data)
		names[p.UserId] = p.Name
	end
	local list = {}
	for userId, value in pairs(points) do
		table.insert(list, { UserId = userId, Points = value })
	end
	table.sort(list, function(a, b)
		if a.Points ~= b.Points then
			return a.Points > b.Points
		end
		return a.UserId < b.UserId
	end)
	local top, place = {}, nil
	for i, entry in ipairs(list) do
		if i > TOP then
			break
		end
		if entry.UserId == player.UserId then
			place = i
		end
		top[i] = {
			Name = names[entry.UserId] or "Spieler",
			Stage = math.floor(entry.Points / LEVEL_SPACE),
			Level = entry.Points % LEVEL_SPACE,
			Me = entry.UserId == player.UserId,
		}
	end
	return { Top = top, Place = place, Size = TOP }
end

function Ranking.Start(sessionsGetter)
	getSessions = sessionsGetter
	if not store then
		return
	end
	task.spawn(function()
		while true do
			fetch()
			task.wait(REFRESH)
		end
	end)
end

return Ranking
