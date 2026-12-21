--!nocheck
-- Spiel-Konfiguration: alle Zahlen, Klassen, Skills, Waffen und Welten.
-- Hier kannst du das Balancing anpassen, ohne den restlichen Code anzufassen.

local Config = {}

---------------------------------------------------------------------
-- Allgemein
---------------------------------------------------------------------
Config.KillsPerStage = 10 -- normale Gegner bis der Boss kommt
Config.BossTime = 30 -- Sekunden, um den Boss zu besiegen
Config.MaxEnemiesAlive = 4
Config.EnemySpawnDelay = 0.6
Config.AttackRange = 8 -- Reichweite des Grundangriffs (Studs)
Config.HpRegenPerSecond = 0.02 -- 2 % der max. HP pro Sekunde
Config.StartGems = 300
Config.SummonCost1 = 50
Config.SummonCost10 = 450
Config.OfflineMaxSeconds = 8 * 3600
Config.MaxLevel = 300

-- Arena (jeder Spieler bekommt seine eigene Bahn)
Config.ArenaLength = 400
Config.ArenaBaseY = 50
Config.LaneSpacing = 120
Config.LaneStartZ = 1000

---------------------------------------------------------------------
-- Formeln
---------------------------------------------------------------------
function Config.ExpToNext(level)
	return 20 * 1.15 ^ (level - 1)
end

function Config.EnemyHp(stage)
	return 25 * 1.22 ^ (stage - 1)
end

function Config.EnemyAtk(stage)
	return 4 * 1.17 ^ (stage - 1)
end

function Config.GoldPerKill(stage)
	return 6 * 1.18 ^ (stage - 1)
end

function Config.ExpPerKill(stage)
	return 5 * 1.13 ^ (stage - 1)
end

function Config.BossGems(stage)
	return 10 + math.floor(stage / 5) * 2
end

---------------------------------------------------------------------
-- Upgrades (kosten Gold)
---------------------------------------------------------------------
Config.UpgradeOrder = { "Atk", "Hp", "CritChance", "CritDmg", "AtkSpeed" }

Config.Upgrades = {
	Atk = { Name = "Angriff", Icon = "⚔", BaseCost = 10, Growth = 1.11, Max = 100000 },
	Hp = { Name = "Leben", Icon = "❤", BaseCost = 10, Growth = 1.11, Max = 100000 },
	CritChance = { Name = "Krit-Chance", Icon = "🎯", BaseCost = 60, Growth = 1.3, Max = 140 },
	CritDmg = { Name = "Krit-Schaden", Icon = "💥", BaseCost = 60, Growth = 1.18, Max = 100000 },
	AtkSpeed = { Name = "Angriffstempo", Icon = "⏩", BaseCost = 120, Growth = 1.35, Max = 100 },
}

function Config.UpgradeCost(stat, level)
	local u = Config.Upgrades[stat]
	return math.floor(u.BaseCost * u.Growth ^ level)
end

---------------------------------------------------------------------
-- Skills (werden automatisch eingesetzt)
---------------------------------------------------------------------
Config.Skills = {
	slash = { Name = "Klingenhieb", Icon = "⚔", Cooldown = 4, Mult = 3, Radius = 9, Color = Color3.fromRGB(240, 240, 255) },
	whirl = { Name = "Wirbelsturm", Icon = "🌀", Cooldown = 7, Mult = 6, Radius = 14, Color = Color3.fromRGB(80, 230, 255) },
	thunder = { Name = "Donnerschlag", Icon = "⚡", Cooldown = 10, Mult = 15, Radius = 18, Color = Color3.fromRGB(255, 240, 80) },
	rift = { Name = "Schattenriss", Icon = "🌑", Cooldown = 14, Mult = 40, Radius = 22, Color = Color3.fromRGB(170, 70, 255) },
	inferno = { Name = "Inferno", Icon = "🔥", Cooldown = 18, Mult = 100, Radius = 26, Color = Color3.fromRGB(255, 120, 30) },
	starfall = { Name = "Sternenfall", Icon = "🌠", Cooldown = 22, Mult = 300, Radius = 30, Color = Color3.fromRGB(150, 200, 255) },
	void = { Name = "Leerenkollaps", Icon = "🕳", Cooldown = 30, Mult = 1000, Radius = 40, Color = Color3.fromRGB(200, 20, 60) },
}

---------------------------------------------------------------------
-- Klassen (Klassenaufstieg = Verwandlung)
---------------------------------------------------------------------
Config.Classes = {
	{ Name = "Novize-Jäger", Level = 1, Cost = 0, AtkMult = 1, HpMult = 1, Skill = "slash", Aura = nil },
	{ Name = "Klingenläufer", Level = 10, Cost = 1e3, AtkMult = 3, HpMult = 2, Skill = "whirl", Aura = Color3.fromRGB(80, 230, 255) },
	{ Name = "Sturmjäger", Level = 25, Cost = 3e4, AtkMult = 12, HpMult = 6, Skill = "thunder", Aura = Color3.fromRGB(255, 240, 80) },
	{ Name = "Schattenschnitter", Level = 45, Cost = 2e6, AtkMult = 60, HpMult = 25, Skill = "rift", Aura = Color3.fromRGB(170, 70, 255) },
	{ Name = "Flammenherrscher", Level = 70, Cost = 5e8, AtkMult = 400, HpMult = 120, Skill = "inferno", Aura = Color3.fromRGB(255, 120, 30) },
	{ Name = "Sternenklinge", Level = 100, Cost = 1e12, AtkMult = 4000, HpMult = 1000, Skill = "starfall", Aura = Color3.fromRGB(150, 200, 255) },
	{ Name = "Leerenkaiser", Level = 150, Cost = 1e17, AtkMult = 80000, HpMult = 15000, Skill = "void", Aura = Color3.fromRGB(200, 20, 60) },
}

-- Alle Skills, die eine Klasse (inkl. vorheriger Klassen) besitzt
function Config.SkillsForClass(classIndex)
	local list = {}
	for i = 1, classIndex do
		table.insert(list, Config.Classes[i].Skill)
	end
	return list
end

---------------------------------------------------------------------
-- Waffen (Beschwörung mit Edelsteinen)
---------------------------------------------------------------------
Config.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

Config.Rarities = {
	Common = { Name = "Gewöhnlich", Weight = 50, Color = Color3.fromRGB(170, 170, 170) },
	Uncommon = { Name = "Ungewöhnlich", Weight = 28, Color = Color3.fromRGB(90, 220, 90) },
	Rare = { Name = "Selten", Weight = 14, Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Name = "Episch", Weight = 6, Color = Color3.fromRGB(190, 80, 255) },
	Legendary = { Name = "Legendär", Weight = 1.8, Color = Color3.fromRGB(255, 200, 40) },
	Mythic = { Name = "Mythisch", Weight = 0.2, Color = Color3.fromRGB(255, 50, 70) },
}

-- Equip = ATK-Bonus in %, wenn ausgerüstet
-- Own   = ATK-Bonus in %, nur weil man die Waffe besitzt (zählt für alle Waffen)
Config.Weapons = {
	rusty = { Name = "Rostiges Schwert", Rarity = "Common", Equip = 20, Own = 2, Length = 3.5 },
	dagger = { Name = "Eisendolch", Rarity = "Common", Equip = 30, Own = 3, Length = 2.5 },
	spear = { Name = "Holzspeer", Rarity = "Common", Equip = 40, Own = 4, Length = 5 },
	steel = { Name = "Stahlklinge", Rarity = "Uncommon", Equip = 120, Own = 10, Length = 4 },
	axe = { Name = "Jägerbeil", Rarity = "Uncommon", Equip = 160, Own = 14, Length = 3.5 },
	silver = { Name = "Silberspeer", Rarity = "Uncommon", Equip = 200, Own = 18, Length = 5.5 },
	frost = { Name = "Frostzahn", Rarity = "Rare", Equip = 600, Own = 50, Length = 4.5 },
	ember = { Name = "Glutklinge", Rarity = "Rare", Equip = 800, Own = 65, Length = 4.5 },
	storm = { Name = "Sturmlanze", Rarity = "Rare", Equip = 1000, Own = 80, Length = 6 },
	bloodmoon = { Name = "Blutmond-Sense", Rarity = "Epic", Equip = 5000, Own = 300, Length = 6 },
	thunderfang = { Name = "Donnerfang", Rarity = "Epic", Equip = 7000, Own = 420, Length = 5 },
	ghost = { Name = "Geisterklinge", Rarity = "Epic", Equip = 9000, Own = 550, Length = 5.5 },
	dragon = { Name = "Drachenseele", Rarity = "Legendary", Equip = 60000, Own = 2500, Length = 6.5 },
	starbreaker = { Name = "Sternenbrecher", Rarity = "Legendary", Equip = 90000, Own = 3500, Length = 7 },
	hellfire = { Name = "Höllenfeuer-Katana", Rarity = "Legendary", Equip = 120000, Own = 5000, Length = 6 },
	voidfang = { Name = "Leerenfang", Rarity = "Mythic", Equip = 1000000, Own = 40000, Length = 8 },
	eternity = { Name = "Ewigkeitsklinge", Rarity = "Mythic", Equip = 1500000, Own = 60000, Length = 8.5 },
}

-- Duplikate erhöhen das Waffenlevel: +50 % Effekt pro zusätzlicher Kopie
function Config.WeaponMult(copies)
	if not copies or copies <= 0 then
		return 0
	end
	return 1 + 0.5 * (copies - 1)
end

---------------------------------------------------------------------
-- Welten (wechseln alle 10 Stages)
---------------------------------------------------------------------
Config.Themes = {
	{
		Name = "Grasland",
		Key = "Grasland", -- Ordnername in ReplicatedStorage.Assets
		Ground = Color3.fromRGB(96, 170, 72),
		GroundMaterial = Enum.Material.Grass,
		Path = Color3.fromRGB(150, 110, 70),
		PathMaterial = Enum.Material.Ground,
		Sky = Color3.fromRGB(90, 160, 170),
		Hill = Color3.fromRGB(40, 100, 70),
		Enemy = Color3.fromRGB(220, 90, 90),
	},
	{
		Name = "Lavahöhle",
		Key = "Lavahoehle", -- Ordnername in ReplicatedStorage.Assets
		Ground = Color3.fromRGB(70, 30, 25),
		GroundMaterial = Enum.Material.Basalt,
		Path = Color3.fromRGB(255, 110, 30),
		PathMaterial = Enum.Material.Neon,
		Sky = Color3.fromRGB(200, 70, 25),
		Hill = Color3.fromRGB(110, 30, 20),
		Enemy = Color3.fromRGB(60, 60, 70),
	},
	{
		Name = "Kerker",
		Key = "Kerker", -- Ordnername in ReplicatedStorage.Assets
		Ground = Color3.fromRGB(60, 70, 100),
		GroundMaterial = Enum.Material.Slate,
		Path = Color3.fromRGB(85, 95, 135),
		PathMaterial = Enum.Material.Cobblestone,
		Sky = Color3.fromRGB(30, 40, 80),
		Hill = Color3.fromRGB(45, 55, 95),
		Enemy = Color3.fromRGB(160, 90, 210),
	},
	{
		Name = "Schattenreich",
		Key = "Schattenreich", -- Ordnername in ReplicatedStorage.Assets
		Ground = Color3.fromRGB(40, 20, 60),
		GroundMaterial = Enum.Material.Slate,
		Path = Color3.fromRGB(120, 40, 180),
		PathMaterial = Enum.Material.Neon,
		Sky = Color3.fromRGB(20, 10, 35),
		Hill = Color3.fromRGB(70, 30, 110),
		Enemy = Color3.fromRGB(230, 230, 240),
	},
	{
		Name = "Himmelsthron",
		Key = "Himmelsthron", -- Ordnername in ReplicatedStorage.Assets
		Ground = Color3.fromRGB(230, 220, 170),
		GroundMaterial = Enum.Material.Marble,
		Path = Color3.fromRGB(255, 230, 120),
		PathMaterial = Enum.Material.Neon,
		Sky = Color3.fromRGB(120, 170, 255),
		Hill = Color3.fromRGB(245, 245, 255),
		Enemy = Color3.fromRGB(255, 170, 50),
	},
}

function Config.ThemeIndex(stage)
	return (math.floor((stage - 1) / 10) % #Config.Themes) + 1
end

function Config.StageLabel(stage)
	local world = math.floor((stage - 1) / 10) + 1
	local sub = (stage - 1) % 10 + 1
	return string.format("%d-%d", world, sub)
end

return Config
