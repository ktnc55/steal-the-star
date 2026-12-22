--!nocheck
-- Robux-Shop: Gamepässe (dauerhafte Boni) und Edelsteinpakete (Entwicklerprodukte).
-- IDs und Texte stehen in Config.Passes und Config.GemPacks.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local DataService = require(script.Parent.DataService)

local Shop = {}

local MAX_RECEIPTS = 50 -- so viele Kaufbelege merken, damit kein Kauf doppelt gutgeschrieben wird

local getSession, onGranted, onHero

-- Bonus-Faktor eines Passes (1 = nicht gekauft)
function Shop.Mult(session, passKey)
	return session.Passes[passKey] and Config.Passes[passKey].Mult or 1
end

-- Pässe und Länder-Regeln laden (wartet auf Roblox, daher per task.spawn aufrufen)
function Shop.Load(session)
	local player = session.Player
	-- In manchen Ländern sind bezahlte Zufallsinhalte verboten: dort keine Edelsteine verkaufen.
	-- Klappt die Abfrage nicht, bleibt der Verkauf sicherheitshalber gesperrt.
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	session.GemsForSale = ok and policy.ArePaidRandomItemsRestricted == false

	for key, pass in pairs(Config.Passes) do
		if pass.Id ~= 0 then
			local success, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
			end)
			if success and owned then
				session.Passes[key] = true
			end
		end
	end
	for key, hero in pairs(Config.Heroes) do
		if hero.Id ~= 0 then
			local success, owned = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, hero.Id)
			end)
			if success and owned then
				session.Heroes[key] = true
			end
		end
	end
	session.Dirty = true
	onHero(session)
end

local function giveGems(session, pack)
	session.Data.Gems += pack.Gems
	session.Dirty = true
	onGranted(session, "+" .. pack.Gems .. " 💎  " .. pack.Name)
end

local function givePass(session, key)
	if not session.Passes[key] then
		session.Passes[key] = true
		session.Dirty = true
		onGranted(session, Config.Passes[key].Name .. " ist aktiv!")
	end
end

-- Gekaufter Held wird gleich angelegt
local function giveHero(session, key)
	if not session.Heroes[key] then
		session.Heroes[key] = true
		session.Data.Hero = key
		onHero(session)
		onGranted(session, Config.Heroes[key].Name .. " kämpft für dich!")
	end
end

-- Spieler hat im Shop auf Kaufen geklickt
function Shop.Buy(session, kind, key)
	local isPass = kind == "pass"
	local item
	if isPass then
		item = Config.Passes[key]
	elseif kind == "gems" then
		item = Config.GemPacks[key]
	elseif kind == "hero" then
		item = Config.Heroes[key]
	end
	if not item or (isPass and session.Passes[key]) or (kind == "hero" and session.Heroes[key]) then
		return
	end
	if (kind == "gems" or (isPass and key == "Gems")) and not session.GemsForSale then
		return
	end
	if item.Id == 0 then
		-- Noch keine ID eingetragen: nur in Studio kostenlos testen
		if RunService:IsStudio() then
			if isPass then
				givePass(session, key)
			elseif kind == "hero" then
				giveHero(session, key)
			else
				giveGems(session, item)
			end
		end
		return
	end
	if isPass or kind == "hero" then
		MarketplaceService:PromptGamePassPurchase(session.Player, item.Id)
	else
		MarketplaceService:PromptProductPurchase(session.Player, item.Id)
	end
end

local function processReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local session = player and getSession(player)
	if not session or not session.CanSave then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox versucht es später nochmal
	end
	local receipts = session.Data.Receipts
	if not table.find(receipts, receipt.PurchaseId) then
		local pack
		for _, p in ipairs(Config.GemPacks) do
			if p.Id == receipt.ProductId then
				pack = p
			end
		end
		if not pack then
			warn("[Shop] Unbekanntes Produkt: " .. tostring(receipt.ProductId))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		table.insert(receipts, receipt.PurchaseId)
		if #receipts > MAX_RECEIPTS then
			table.remove(receipts, 1)
		end
		giveGems(session, pack)
	end
	-- Erst bestätigen, wenn der Kauf wirklich gespeichert ist
	if DataService.Save(player, session.Data, session.CanSave) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Shop.Start(sessionGetter, grantedCallback, heroCallback)
	getSession, onGranted, onHero = sessionGetter, grantedCallback, heroCallback
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local session = getSession(player)
		if not purchased or not session then
			return
		end
		for key, pass in pairs(Config.Passes) do
			if pass.Id == passId then
				givePass(session, key)
			end
		end
		for key, hero in pairs(Config.Heroes) do
			if hero.Id == passId then
				giveHero(session, key)
			end
		end
	end)
end

function Shop.HeroChanged(session)
	onHero(session)
end

return Shop
