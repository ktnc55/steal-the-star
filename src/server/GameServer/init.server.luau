--!nocheck
-- Haupt-Serverskript: Auto-Kampf, Stages, Bosse, Level, Upgrades, Beschwörung, Klassenaufstieg.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Stats = require(Shared:WaitForChild("Stats"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local DataService = require(script.DataService)
local Arena = require(script.Arena)
local Visuals = require(script.Visuals)
local Shop = require(script.Shop)
local Ranking = require(script.Ranking)

---------------------------------------------------------------------
-- Remotes
---------------------------------------------------------------------
local remotes = Instance.new("Folder")
remotes.Name = "Remotes"

local function remote(name, class)
	local r = Instance.new(class or "RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end

local StateEvent = remote("State")
local DamageEvent = remote("Damage")
local SkillFxEvent = remote("SkillFx")
local NotifyEvent = remote("Notify")
local UpgradeEvent = remote("Upgrade")
local EquipEvent = remote("Equip")
local AdvanceEvent = remote("Advance")
local BuyEvent = remote("Buy")
local HeroEvent = remote("Hero")
local CollectEvent = remote("Collect")
local MissionEvent = remote("Mission")
local PlayersFunction = remote("Players", "RemoteFunction")
local SummonFunction = remote("Summon", "RemoteFunction")
local RankingFunction = remote("Ranking", "RemoteFunction")
remotes.Parent = ReplicatedStorage

---------------------------------------------------------------------
-- Spielerzustand
---------------------------------------------------------------------
local sessions = {} -- [player] = session

local function notify(session, text, kind)
	NotifyEvent:FireClient(session.Player, text, kind or "info")
end

-- angelegter mythischer Held, aber nur wenn er wirklich gekauft ist
local function activeHero(session)
	local key = session.Data.Hero
	return session.Heroes[key] and key or nil
end

local function recompute(session)
	session.Stats = Stats.Compute(session.Data, activeHero(session))
	session.HeroHp = math.min(session.HeroHp or session.Stats.MaxHp, session.Stats.MaxHp)
	session.Dirty = true
end

-- Fortschritt der täglichen Missionen; an einem neuen Tag (UTC) beginnt alles von vorn
local function missions(session)
	local m = session.Data.Missions
	local today = math.floor(os.time() / 86400)
	if m.Day ~= today then
		m.Day, m.Progress, m.Claimed = today, {}, {}
	end
	return m
end

local function missionProgress(session, key, amount)
	local m = missions(session)
	m.Progress[key] = (m.Progress[key] or 0) + (amount or 1)
end

local function vipLevel(session)
	local owned = 0
	for _ in pairs(session.Passes) do
		owned += 1
	end
	for _ in pairs(session.Heroes) do
		owned += 1
	end
	return Config.VipLevel(owned)
end

local function sendState(session)
	local d = session.Data
	missions(session)
	StateEvent:FireClient(session.Player, {
		Data = d,
		Stats = session.Stats,
		HeroHp = session.HeroHp,
		Kills = session.Kills,
		BossActive = session.BossActive,
		BossTimeLeft = session.BossActive and math.max(session.BossEnd - os.clock(), 0) or 0,
		ExpNeeded = Config.ExpToNext(d.Level),
		Passes = session.Passes,
		Heroes = session.Heroes,
		Hero = activeHero(session),
		GemsForSale = session.GemsForSale,
		Vip = vipLevel(session),
		Offline = d.OfflineGold > 0 and {
			Gold = d.OfflineGold,
			Seconds = d.OfflineSeconds,
			PerHour = Config.GoldPerKill(d.Stage) * 1200 * Config.OfflineRate,
		} or nil,
	})
end

local function clearEnemies(session)
	for _, e in ipairs(session.Enemies) do
		if e.Model then
			e.Model:Destroy()
		end
	end
	session.Enemies = {}
end

local function getRoot(session)
	local char = session.Player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function spawnEnemy(session, isBoss)
	local root = getRoot(session)
	if not root then
		return
	end
	local arena = session.Arena
	local stage = session.Data.Stage
	local themeIndex = Config.ThemeIndex(stage)
	local model, size = Arena.MakeEnemy(arena, themeIndex, isBoss)

	-- rechts auf dem Bildschirm (= -X) spawnen; wenn dort kein Platz ist, auf der anderen Seite
	local px = root.Position.X
	local dir = (px > 70) and -1 or 1
	local x = px + dir * (isBoss and 30 or math.random(22, 45))
	x = math.clamp(x, 6, arena.Length - 6)
	local y = arena.Y + size / 2

	model:PivotTo(CFrame.lookAt(Vector3.new(x, y, arena.Z), Vector3.new(x - dir, y, arena.Z - 0.9)))
	model.Parent = arena.Enemies

	local hp = Config.EnemyHp(stage) * (isBoss and 15 or 1)
	table.insert(session.Enemies, {
		Model = model,
		Hp = hp,
		MaxHp = hp,
		Size = size,
		X = x,
		BaseY = y,
		Boss = isBoss,
		Speed = isBoss and 5 or math.random(6, 9),
		Phase = math.random() * 10,
		Mesh = model:GetAttribute("Mesh") == true,
		Sprite = model:GetAttribute("Sprite") == true,
	})
end

local function startBoss(session)
	clearEnemies(session)
	session.BossActive = true
	session.BossEnd = os.clock() + Config.BossTime
	spawnEnemy(session, true)
	notify(session, "⚠ BOSS ERSCHEINT! ⚠", "boss")
	session.Dirty = true
end

local function failStage(session, reason)
	clearEnemies(session)
	session.BossActive = false
	session.Kills = 0
	session.HeroHp = session.Stats.MaxHp
	notify(session, reason, "bad")
	session.Dirty = true
end

local function addExp(session, amount)
	local d = session.Data
	d.Exp += amount
	local leveled = false
	while d.Level < Config.MaxLevel and d.Exp >= Config.ExpToNext(d.Level) do
		d.Exp -= Config.ExpToNext(d.Level)
		d.Level += 1
		leveled = true
	end
	if leveled then
		recompute(session)
		session.HeroHp = session.Stats.MaxHp
		notify(session, "LEVEL UP! Lv. " .. d.Level, "level")
	end
end

local function onEnemyKilled(session, enemy)
	local d = session.Data
	local stage = d.Stage
	local mult = enemy.Boss and 10 or 1
	d.Gold += Config.GoldPerKill(stage) * mult * Shop.Mult(session, "Gold")
	addExp(session, Config.ExpPerKill(stage) * mult * Shop.Mult(session, "Exp"))

	missionProgress(session, enemy.Boss and "Bosses" or "Kills")
	if enemy.Boss then
		-- Edelsteine nur beim ersten Sieg über diesen Boss
		local gems = stage >= d.MaxStage and Config.BossGems(stage) * Shop.Mult(session, "Gems") or 0
		d.Gems += gems
		d.Stage += 1
		d.MaxStage = math.max(d.MaxStage, d.Stage)
		session.BossActive = false
		session.Kills = 0
		session.HeroHp = session.Stats.MaxHp
		Arena.ApplyTheme(session.Arena, Config.ThemeIndex(d.Stage))
		notify(session, "BOSS BESIEGT!" .. (gems > 0 and " +" .. gems .. " 💎" or "") .. "  →  Stage " .. Config.StageLabel(d.Stage), "win")
		if stage >= Config.FinalStage and not d.Finished then
			d.Finished = true
			notify(session, "🏆 SPIEL GESCHAFFT! Endboss besiegt! 🏆", "awaken")
		end
		clearEnemies(session)
	else
		session.Kills += 1
	end
	session.Dirty = true
end

local function damageEnemy(session, enemy, amount, crit, hits)
	if enemy.Boss then
		amount *= session.Stats.BossDmg
	end
	enemy.Hp -= amount
	table.insert(hits, {
		Pos = Vector3.new(enemy.X, enemy.BaseY + enemy.Size / 2, session.Arena.Z),
		Amount = amount,
		Crit = crit,
	})
	local fill = enemy.Model:FindFirstChild("Fill", true)
	if fill then
		fill.Size = UDim2.fromScale(math.clamp(enemy.Hp / enemy.MaxHp, 0, 1), 1)
	end
end

local function rollDamage(stats, mult)
	local dmg = stats.Atk * mult * (0.9 + math.random() * 0.2)
	local crit = math.random() < stats.CritChance
	if crit then
		dmg *= stats.CritDmg
	end
	return dmg, crit
end

-- Besonderer Effekt der ausgerüsteten Waffe bei einem Grundangriff
local function weaponPassive(session, px, hits)
	local stats = session.Stats
	local passive = stats.Passive
	if not passive or math.random() * 100 >= passive.Chance then
		return
	end
	if passive.Type == "Heal" then
		session.HeroHp = math.min(stats.MaxHp, session.HeroHp + stats.MaxHp * passive.Value / 100)
	else
		for _, e in ipairs(session.Enemies) do
			if math.abs(e.X - px) - e.Size / 2 <= Config.SplashRadius then
				local dmg, crit = rollDamage(stats, passive.Value)
				damageEnemy(session, e, dmg, crit, hits)
			end
		end
		SkillFxEvent:FireClient(session.Player, { Id = passive.Fx, Pos = getRoot(session).Position })
	end
end

---------------------------------------------------------------------
-- Kampf-Schleife
---------------------------------------------------------------------
local function tickSession(session, dt, now)
	local root = getRoot(session)
	if not root or not session.Stats then
		return
	end
	local stats = session.Stats
	local arena = session.Arena
	local px = root.Position.X

	-- Gegner nachspawnen
	if not session.BossActive then
		if session.Kills >= Config.KillsPerStage then
			startBoss(session)
		elseif #session.Enemies < Config.MaxEnemiesAlive and now >= session.NextSpawn then
			if session.Kills + #session.Enemies < Config.KillsPerStage then
				spawnEnemy(session, false)
			end
			session.NextSpawn = now + Config.EnemySpawnDelay
		end
	elseif now > session.BossEnd then
		failStage(session, "⏱ Zeit abgelaufen! Versuch es nochmal.")
		return
	end

	-- Gegner bewegen
	local touching = 0
	for _, e in ipairs(session.Enemies) do
		local dx = px - e.X
		local stopDist = e.Size / 2 + 1.5
		if math.abs(dx) > stopDist + 0.05 then -- kleiner Spielraum wegen Rundungsfehlern
			e.X += math.sign(dx) * math.min(e.Speed * dt, math.abs(dx) - stopDist)
		else
			touching += e.Boss and 5 or 1
		end
		-- Sprites hüpfen schon in ihrer Animation
		local bob = e.Sprite and 0 or math.abs(math.sin(now * 6 + e.Phase)) * 0.6
		local pos = Vector3.new(e.X, e.BaseY + bob, arena.Z)
		local look = Vector3.new(math.sign(dx) ~= 0 and math.sign(dx) or -1, 0, -0.9)
		local cf = CFrame.lookAt(pos, pos + look)
		if e.Mesh then
			cf *= Arena.RotationFix()
		end
		e.Model:PivotTo(cf)
	end

	local hits = {}

	-- Grundangriff
	if now >= session.NextAttack then
		local target, best = nil, math.huge
		for _, e in ipairs(session.Enemies) do
			local dist = math.abs(e.X - px) - e.Size / 2
			if dist <= stats.Range and dist < best then
				target, best = e, dist
			end
		end
		if target then
			local dmg, crit = rollDamage(stats, 1)
			damageEnemy(session, target, dmg, crit, hits)
			weaponPassive(session, px, hits)
			session.NextAttack = now + stats.AtkInterval
			SkillFxEvent:FireClient(session.Player, {
				Id = "basic",
				Pos = root.Position,
				Dir = math.sign(target.X - px),
			})
		end
	end

	-- Skills automatisch einsetzen
	for _, skillId in ipairs(Config.SkillsForClass(session.Data.Class)) do
		local skill = Config.Skills[skillId]
		if now >= (session.SkillReady[skillId] or 0) then
			local targets = {}
			for _, e in ipairs(session.Enemies) do
				if math.abs(e.X - px) - e.Size / 2 <= skill.Radius then
					table.insert(targets, e)
				end
			end
			if #targets > 0 then
				for _, e in ipairs(targets) do
					local dmg, crit = rollDamage(stats, skill.Mult * stats.SkillDmg)
					damageEnemy(session, e, dmg, crit, hits)
				end
				local cooldown = skill.Cooldown * stats.SkillCd
				session.SkillReady[skillId] = now + cooldown
				missionProgress(session, "Skills")
				SkillFxEvent:FireClient(session.Player, {
					Id = skillId,
					Pos = root.Position,
					Cooldown = cooldown,
				})
				break -- höchstens ein Skill pro Tick, sieht besser aus
			end
		end
	end

	if #hits > 0 then
		DamageEvent:FireClient(session.Player, hits)
	end

	-- Tote Gegner entfernen
	for i = #session.Enemies, 1, -1 do
		local e = session.Enemies[i]
		if e.Hp <= 0 then
			table.remove(session.Enemies, i)
			SkillFxEvent:FireClient(session.Player, {
				Id = "death",
				Pos = Vector3.new(e.X, e.BaseY, arena.Z),
				Size = e.Size,
			})
			e.Model:Destroy()
			onEnemyKilled(session, e)
			if e.Boss then
				return
			end
		end
	end

	-- Schaden an den Helden (einmal pro Sekunde)
	if touching > 0 and now >= session.NextHurt then
		session.NextHurt = now + 1
		session.HeroHp -= Config.EnemyAtk(session.Data.Stage) * touching
		session.Dirty = true
		if session.HeroHp <= 0 then
			local d = session.Data
			if session.Kills == 0 and not session.BossActive and d.Stage > 1 then
				-- viel zu schwer: eine Stage zurück, damit man nicht feststeckt
				d.Stage -= 1
				Arena.ApplyTheme(session.Arena, Config.ThemeIndex(d.Stage))
				failStage(session, "💀 Zu stark! Zurück zu Stage " .. Config.StageLabel(d.Stage))
			else
				failStage(session, "💀 Besiegt! Werde stärker und versuch es nochmal.")
			end
			return
		end
	end

	-- Regeneration
	if session.HeroHp < stats.MaxHp then
		session.HeroHp = math.min(stats.MaxHp, session.HeroHp + stats.MaxHp * Config.HpRegenPerSecond * dt)
	end
end

RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for _, session in pairs(sessions) do
		local ok, err = pcall(tickSession, session, dt, now)
		if not ok then
			warn("[GameServer] Fehler im Kampf: " .. tostring(err))
		end
		if now >= session.NextStateSend then
			session.NextStateSend = now + 0.25
			sendState(session)
		end
	end
end)

---------------------------------------------------------------------
-- Spieler-Aktionen
---------------------------------------------------------------------
local function rateLimited(session, key, seconds)
	local now = os.clock()
	if (session.Cooldowns[key] or 0) > now then
		return true
	end
	session.Cooldowns[key] = now + seconds
	return false
end

UpgradeEvent.OnServerEvent:Connect(function(player, stat)
	local session = sessions[player]
	if not session or type(stat) ~= "string" or not Config.Upgrades[stat] then
		return
	end
	if rateLimited(session, "upgrade", 0.05) then
		return
	end
	local d = session.Data
	local level = d.Upgrades[stat] or 0
	if level >= Config.Upgrades[stat].Max then
		return
	end
	local cost = Config.UpgradeCost(stat, level)
	if d.Gold < cost then
		return
	end
	d.Gold -= cost
	d.Upgrades[stat] = level + 1
	missionProgress(session, "Upgrades")
	local oldMax = session.Stats.MaxHp
	recompute(session)
	if stat == "Hp" then
		session.HeroHp += session.Stats.MaxHp - oldMax
	end
end)

local function rollWeapon()
	local total = 0
	for _, r in pairs(Config.Rarities) do
		total += r.Weight
	end
	local roll = math.random() * total
	local rarity = "Common"
	for _, name in ipairs(Config.RarityOrder) do
		roll -= Config.Rarities[name].Weight
		if roll <= 0 then
			rarity = name
			break
		end
	end
	local pool = {}
	for id, w in pairs(Config.Weapons) do
		if w.Rarity == rarity then
			table.insert(pool, id)
		end
	end
	table.sort(pool)
	return pool[math.random(1, #pool)]
end

local function weaponPower(id, copies)
	local w = Config.Weapons[id]
	return w and (w.Equip * Config.WeaponMult(copies)) or 0
end

SummonFunction.OnServerInvoke = function(player, count)
	local session = sessions[player]
	if not session or (count ~= 1 and count ~= 10) then
		return nil
	end
	if rateLimited(session, "summon", 0.3) then
		return nil
	end
	local d = session.Data
	local cost = count == 10 and Config.SummonCost10 or Config.SummonCost1
	if d.Gems < cost then
		return nil, "Nicht genug Edelsteine"
	end
	d.Gems -= cost
	local results = {}
	for _ = 1, count do
		local id = rollWeapon()
		d.Weapons[id] = (d.Weapons[id] or 0) + 1
		table.insert(results, id)
	end
	d.TotalSummons += count
	missionProgress(session, "Summons", count)

	-- automatisch die stärkste Waffe ausrüsten
	local bestId, bestPower = d.Equipped, weaponPower(d.Equipped, d.Weapons[d.Equipped] or 0)
	for id, copies in pairs(d.Weapons) do
		local p = weaponPower(id, copies)
		if p > bestPower then
			bestId, bestPower = id, p
		end
	end
	if bestId ~= d.Equipped then
		d.Equipped = bestId
		Visuals.UpdateWeapon(player.Character, bestId)
	end
	recompute(session)
	return results
end

EquipEvent.OnServerEvent:Connect(function(player, id)
	local session = sessions[player]
	if not session or type(id) ~= "string" or not Config.Weapons[id] then
		return
	end
	if (session.Data.Weapons[id] or 0) <= 0 then
		return
	end
	session.Data.Equipped = id
	Visuals.UpdateWeapon(player.Character, id)
	recompute(session)
end)

AdvanceEvent.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session then
		return
	end
	local d = session.Data
	local nextClass = Config.Classes[d.Class + 1]
	if not nextClass then
		return
	end
	if d.Level < nextClass.Level or d.Gold < nextClass.Cost then
		return
	end
	d.Gold -= nextClass.Cost
	d.Class += 1
	recompute(session)
	session.HeroHp = session.Stats.MaxHp
	Visuals.UpdateAura(player.Character, d.Class, activeHero(session))
	Visuals.ApplySkin(player.Character, d.Class)
	local root = getRoot(session)
	SkillFxEvent:FireClient(player, {
		Id = "awaken",
		Pos = root and root.Position or Vector3.zero,
		ClassIndex = d.Class,
	})
	notify(session, "KLASSENAUFSTIEG: " .. nextClass.Name .. "!", "awaken")
end)

CollectEvent.OnServerEvent:Connect(function(player)
	local session = sessions[player]
	if not session or session.Data.OfflineGold <= 0 then
		return
	end
	local d = session.Data
	local gold = d.OfflineGold
	d.Gold += gold
	d.OfflineGold, d.OfflineSeconds = 0, 0
	notify(session, "+" .. NumberFormat.Short(gold) .. " Gold", "good")
end)

---------------------------------------------------------------------
-- Shop
---------------------------------------------------------------------
Shop.Start(function(player)
	return sessions[player]
end, function(session, text)
	notify(session, "Danke! " .. text, "awaken")
end, function(session)
	-- Held gewechselt, gekauft oder beim Beitreten geladen
	local before = session.HeroHp / session.Stats.MaxHp
	recompute(session)
	session.HeroHp = before * session.Stats.MaxHp
	Visuals.UpdateAura(session.Player.Character, session.Data.Class, activeHero(session))
end)

-- Held anlegen; nochmal klicken legt ihn ab
HeroEvent.OnServerEvent:Connect(function(player, key)
	local session = sessions[player]
	if not session or type(key) ~= "string" or not session.Heroes[key] or rateLimited(session, "hero", 0.3) then
		return
	end
	session.Data.Hero = session.Data.Hero ~= key and key or ""
	Shop.HeroChanged(session)
end)

BuyEvent.OnServerEvent:Connect(function(player, kind, key)
	local session = sessions[player]
	if not session or type(kind) ~= "string" or (type(key) ~= "string" and type(key) ~= "number") then
		return
	end
	if not rateLimited(session, "buy", 0.5) then
		Shop.Buy(session, kind, key)
	end
end)

---------------------------------------------------------------------
-- Missionen einsammeln (index 1 bis n, "Bonus" = alle geschafft)
---------------------------------------------------------------------
MissionEvent.OnServerEvent:Connect(function(player, index)
	local session = sessions[player]
	if not session or rateLimited(session, "mission", 0.2) then
		return
	end
	local m = missions(session)
	local gems
	if index == "Bonus" then
		for _, mission in ipairs(Config.Missions) do
			if not m.Claimed[mission.Key] then
				return
			end
		end
		gems = Config.MissionBonus
	else
		local mission = type(index) == "number" and Config.Missions[index]
		if not mission or (m.Progress[mission.Key] or 0) < mission.Goal then
			return
		end
		index, gems = mission.Key, mission.Gems
	end
	if m.Claimed[index] then
		return
	end
	m.Claimed[index] = true
	session.Data.Gems += gems
	notify(session, "Mission geschafft: +" .. gems .. " Edelsteine", "good")
end)

---------------------------------------------------------------------
-- Spieler auf diesem Server
---------------------------------------------------------------------
PlayersFunction.OnServerInvoke = function(player)
	local session = sessions[player]
	if not session or rateLimited(session, "players", 0.5) then
		return nil
	end
	local result = {}
	for p, other in pairs(sessions) do
		table.insert(result, {
			Name = p.Name,
			Level = other.Data.Level,
			Power = other.Stats.Power,
			Class = other.Data.Class,
			Hero = activeHero(other),
			Vip = vipLevel(other),
			Me = p == player,
		})
	end
	table.sort(result, function(a, b)
		return a.Power > b.Power
	end)
	return result
end

---------------------------------------------------------------------
-- Rangliste
---------------------------------------------------------------------
Ranking.Start(function()
	return sessions
end)

RankingFunction.OnServerInvoke = function(player)
	local session = sessions[player]
	if not session or rateLimited(session, "ranking", 0.5) then
		return nil
	end
	return Ranking.Get(player)
end

---------------------------------------------------------------------
-- Beitreten / Verlassen
---------------------------------------------------------------------
local function setupCharacter(session, character)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not root or not humanoid then
		return
	end
	humanoid.WalkSpeed = 22
	humanoid.JumpPower = 55
	humanoid.UseJumpPower = true
	-- Die echte Lebensanzeige läuft über HeroHp, nicht über den Humanoid
	humanoid.MaxHealth = math.huge
	humanoid.Health = math.huge
	humanoid.BreakJointsOnDeath = false

	task.wait()
	Visuals.PrepareBody(humanoid)
	character:PivotTo(Arena.SpawnPosition(session.Arena))
	Visuals.ApplySkin(character, session.Data.Class)
	Visuals.UpdateWeapon(character, session.Data.Equipped)
	Visuals.UpdateAura(character, session.Data.Class, activeHero(session))
end

local function onPlayerAdded(player)
	local data, canSave = DataService.Load(player)
	if not player.Parent then
		return
	end

	local session = {
		Player = player,
		Data = data,
		CanSave = canSave,
		Arena = Arena.Create(player),
		Enemies = {},
		Kills = 0,
		BossActive = false,
		BossEnd = 0,
		NextSpawn = 0,
		NextAttack = 0,
		NextHurt = 0,
		NextStateSend = 0,
		SkillReady = {},
		Cooldowns = {},
		Passes = {}, -- [Schlüssel aus Config.Passes] = true
		Heroes = {}, -- [Schlüssel aus Config.Heroes] = true
		GemsForSale = false,
	}
	recompute(session)
	session.HeroHp = session.Stats.MaxHp
	Arena.ApplyTheme(session.Arena, Config.ThemeIndex(data.Stage))
	sessions[player] = session
	task.spawn(Shop.Load, session)

	-- Offline-Belohnung
	local away = math.min(os.time() - (data.LastOnline or os.time()), Config.OfflineMaxSeconds)
	if away > 60 then
		local gold = Config.GoldPerKill(data.Stage) * (away / 3) * Config.OfflineRate
		data.OfflineGold += gold -- wird im Fenster "Willkommen zurück" eingesammelt
		data.OfflineSeconds += away
	end

	if not canSave then
		task.delay(4, function()
			if sessions[player] then
				notify(session, "Hinweis: Speichern ist gerade nicht möglich.", "bad")
			end
		end)
	end

	player.CharacterAdded:Connect(function(character)
		setupCharacter(session, character)
	end)
	if player.Character then
		task.spawn(setupCharacter, session, player.Character)
	end
end

local function saveSession(session)
	DataService.Save(session.Player, session.Data, session.CanSave)
	Ranking.Submit(session)
end

local function onPlayerRemoving(player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	clearEnemies(session)
	Arena.Destroy(session.Arena)
	saveSession(session)
	Ranking.Forget(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

-- Automatisch speichern
task.spawn(function()
	while true do
		task.wait(60)
		for _, session in pairs(sessions) do
			task.spawn(saveSession, session)
		end
	end
end)

game:BindToClose(function()
	for _, session in pairs(sessions) do
		saveSession(session)
	end
end)
