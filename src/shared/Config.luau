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
Config.OfflineRate = 0.15 -- Anteil vom normalen Gold, solange man weg ist
Config.MaxLevel = 300
Config.FinalStage = 100 -- Endboss (10-10), danach geht es endlos weiter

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

-- Spieltempo: ohne Käufe ca. 30 Stunden, mit Pässen und Edelsteinen ca. 6, mit mythischem Helden ca. 2-3 Stunden bis zum Endboss.
-- Nach Änderungen hier (oder bei Klassen, Waffen, Upgrades) mit tools/simulate_balance.py nachmessen!
-- Wachstum je Stage, ein Wert pro Welt (danach gilt der letzte)
local HP_GROWTH = { 1.645, 1.578, 1.513, 1.451, 1.391, 1.334, 1.279, 1.227, 1.176, 1.128 }
local ATK_GROWTH = { 1.306, 1.288, 1.269, 1.251, 1.233, 1.216, 1.199, 1.181, 1.165, 1.148 }

local function curve(base, growth)
	local values = { base }
	return function(stage)
		for s = #values + 1, stage do
			local world = math.min(math.floor((s - 2) / 10) + 1, #growth)
			values[s] = values[s - 1] * growth[world]
		end
		return values[stage]
	end
end

Config.EnemyHp = curve(25, HP_GROWTH)
Config.EnemyAtk = curve(4, ATK_GROWTH)

function Config.GoldPerKill(stage)
	return 6 * 1.15 ^ (stage - 1)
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
Config.UpgradePower = 1.06 -- ATK/HP-Faktor je Upgrade-Stufe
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
	{ Name = "Klingenläufer", Level = 12, Cost = 1e3, AtkMult = 2.5, HpMult = 2.5, Skill = "whirl", Aura = Color3.fromRGB(80, 230, 255) },
	{ Name = "Sturmjäger", Level = 27, Cost = 2e4, AtkMult = 6, HpMult = 6, Skill = "thunder", Aura = Color3.fromRGB(255, 240, 80) },
	{ Name = "Schattenschnitter", Level = 44, Cost = 2e5, AtkMult = 15, HpMult = 15, Skill = "rift", Aura = Color3.fromRGB(170, 70, 255) },
	{ Name = "Flammenherrscher", Level = 60, Cost = 2e6, AtkMult = 40, HpMult = 40, Skill = "inferno", Aura = Color3.fromRGB(255, 120, 30) },
	{ Name = "Sternenklinge", Level = 76, Cost = 2e7, AtkMult = 100, HpMult = 100, Skill = "starfall", Aura = Color3.fromRGB(150, 200, 255) },
	{ Name = "Leerenkaiser", Level = 92, Cost = 2e8, AtkMult = 250, HpMult = 250, Skill = "void", Aura = Color3.fromRGB(200, 20, 60) },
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
-- Buffs in %, Passive = besonderer Effekt bei Grundangriffen; beides zählt nur für die ausgerüstete Waffe
--   Heal: heilt Value % der max. HP   Splash: Chance %, trifft alle Gegner in der Nähe mit ATK x Value
Config.Weapons = {
	rusty = { Name = "Rostiges Schwert", Rarity = "Common", Equip = 10, Own = 1, Length = 3.5, Buffs = {} },
	dagger = { Name = "Eisendolch", Rarity = "Common", Equip = 15, Own = 1.5, Length = 2.5, Buffs = { Crit = 2 } },
	spear = { Name = "Holzspeer", Rarity = "Common", Equip = 20, Own = 2, Length = 5, Buffs = { Hp = 5 } },
	steel = { Name = "Stahlklinge", Rarity = "Uncommon", Equip = 35, Own = 3, Length = 4, Buffs = { Hp = 10 } },
	axe = { Name = "Jägerbeil", Rarity = "Uncommon", Equip = 45, Own = 4, Length = 3.5, Buffs = { CritDmg = 15 } },
	silver = { Name = "Silberspeer", Rarity = "Uncommon", Equip = 55, Own = 5, Length = 5.5, Buffs = { Boss = 8 } },
	frost = { Name = "Frostzahn", Rarity = "Rare", Equip = 80, Own = 7, Length = 4.5, Buffs = { Skill = 12, Hp = 10 } },
	ember = { Name = "Glutklinge", Rarity = "Rare", Equip = 95, Own = 8, Length = 4.5, Buffs = { CritDmg = 25, Crit = 3 } },
	storm = { Name = "Sturmlanze", Rarity = "Rare", Equip = 110, Own = 9, Length = 6, Buffs = { Skill = 15, Boss = 8 } },
	bloodmoon = { Name = "Blutmond-Sense", Rarity = "Epic", Equip = 160, Own = 14, Length = 6, Buffs = { Hp = 20, CritDmg = 25 },
		Passive = { Name = "Blutdurst", Type = "Heal", Chance = 100, Value = 1.5 },
	},
	thunderfang = { Name = "Donnerfang", Rarity = "Epic", Equip = 190, Own = 16, Length = 5, Buffs = { Crit = 6, Skill = 18 },
		Passive = { Name = "Kettenblitz", Type = "Splash", Chance = 20, Value = 2, Fx = "thunder" },
	},
	ghost = { Name = "Geisterklinge", Rarity = "Epic", Equip = 220, Own = 18, Length = 5.5, Buffs = { CritDmg = 35, Boss = 12 },
		Passive = { Name = "Seelenraub", Type = "Heal", Chance = 100, Value = 2 },
	},
	dragon = { Name = "Drachenseele", Rarity = "Legendary", Equip = 350, Own = 30, Length = 6.5, Buffs = { Skill = 30, Hp = 25, Boss = 15 },
		Passive = { Name = "Drachenatem", Type = "Splash", Chance = 25, Value = 3, Fx = "inferno" },
	},
	starbreaker = { Name = "Sternenbrecher", Rarity = "Legendary", Equip = 400, Own = 34, Length = 7, Buffs = { Boss = 35, CritDmg = 40, Hp = 20 },
		Passive = { Name = "Sternenregen", Type = "Splash", Chance = 25, Value = 3, Fx = "starfall" },
	},
	hellfire = { Name = "Höllenfeuer-Katana", Rarity = "Legendary", Equip = 450, Own = 38, Length = 6, Buffs = { Crit = 10, CritDmg = 60, Skill = 20 },
		Passive = { Name = "Höllenglut", Type = "Splash", Chance = 30, Value = 3, Fx = "inferno" },
	},
	voidfang = { Name = "Leerenfang", Rarity = "Mythic", Equip = 700, Own = 60, Length = 8, Buffs = { Skill = 50, Boss = 35, CritDmg = 50 },
		Passive = { Name = "Leerenriss", Type = "Splash", Chance = 35, Value = 4, Fx = "rift" },
	},
	eternity = { Name = "Ewigkeitsklinge", Rarity = "Mythic", Equip = 850, Own = 75, Length = 8.5, Buffs = { Crit = 15, CritDmg = 80, Boss = 40, Hp = 40 },
		Passive = { Name = "Ewige Klinge", Type = "Splash", Chance = 40, Value = 4, Fx = "starfall" },
	},
}

Config.BuffOrder = { "Crit", "CritDmg", "Skill", "Boss", "Hp" }
Config.BuffNames = {
	Crit = "Krit-Chance",
	CritDmg = "Krit-Schaden",
	Skill = "Skill-Schaden",
	Boss = "Schaden an Bossen",
	Hp = "Leben",
}
Config.SplashRadius = 16

-- Duplikate erhöhen das Waffenlevel: +50 % Effekt pro zusätzlicher Kopie
function Config.WeaponMult(copies)
	if not copies or copies <= 0 then
		return 0
	end
	return 1 + 0.5 * (copies - 1)
end

---------------------------------------------------------------------
-- Tägliche Missionen (neu um 0 Uhr UTC), Belohnung in Edelsteinen
---------------------------------------------------------------------
Config.Missions = {
	{ Key = "Kills", Name = "Besiege Gegner", Rank = "Einfach", Goal = 200, Gems = 15, Icon = "Kills" },
	{ Key = "Upgrades", Name = "Kaufe Upgrades", Rank = "Einfach", Goal = 30, Gems = 15, Icon = "Upgrade" },
	{ Key = "Bosses", Name = "Besiege Bosse", Rank = "Mittel", Goal = 10, Gems = 20, Icon = "Boss" },
	{ Key = "Summons", Name = "Beschwöre Waffen", Rank = "Mittel", Goal = 10, Gems = 20, Icon = "Summon" },
	{ Key = "Skills", Name = "Setze Skills ein", Rank = "Schwer", Goal = 500, Gems = 30, Icon = "thunder" },
}
Config.MissionBonus = 50 -- wenn alle Missionen eingesammelt sind

-- VIP-Stufe nach Anzahl gekaufter Pässe und Helden (nur Anzeige)
Config.VipSteps = { 1, 3, 6 }
function Config.VipLevel(owned)
	local level = 0
	for i, need in ipairs(Config.VipSteps) do
		if owned >= need then
			level = i
		end
	end
	return level
end

---------------------------------------------------------------------
-- Shop (Robux)
-- >>> HIER DIE IDs EINTRAGEN <<< (create.roblox.com > Awakened Hunters > Monetarisierung)
-- Bei Id = 0 kann man den Artikel nur in Roblox Studio testen (kostenlos), im echten Spiel steht "Bald".
-- Den Preis legst du auf der Roblox-Seite fest, "Vorschlag" ist nur eine Notiz.
---------------------------------------------------------------------
Config.PassOrder = { "Gold", "Exp", "Gems" }
Config.Passes = {
	Gold = { Id = 2130265198, Name = "2x Gold", Icon = "💰", Info = "Für immer doppeltes Gold", Mult = 2, Vorschlag = 199 },
	Exp = { Id = 2129434772, Name = "2x EXP", Icon = "⭐", Info = "Für immer doppelte Erfahrung", Mult = 2, Vorschlag = 199 },
	Gems = { Id = 2132538893, Name = "2x Edelsteine", Icon = "💎", Info = "Für immer doppelte Boss-Edelsteine", Mult = 2, Vorschlag = 299 },
}
-- Mythische Helden (Pässe): eigenes Aussehen und starker Buff, solange der Held angelegt ist.
-- Atk/Hp = Faktor, SkillCd = Faktor auf die Skill-Abklingzeit (0.5 = doppelt so oft)
Config.HeroOrder = { "Fire", "Crystal", "Tide" }
Config.Heroes = {
	Fire = { Id = 2131698848, Name = "Ignar, der Höllenritter", Info = "Angriff x3 · Leben x2", Atk = 3, Hp = 2, SkillCd = 1, Color = Color3.fromRGB(255, 90, 30), Vorschlag = 639 },
	Crystal = { Id = 2129657179, Name = "Korund, der Kristallkoloss", Info = "Angriff x2 · Leben x6", Atk = 2, Hp = 6, SkillCd = 1, Color = Color3.fromRGB(90, 230, 190), Vorschlag = 559 },
	Tide = { Id = 2132352787, Name = "Nerida, die Gezeitenkönigin", Info = "Angriff x2 · Leben x2 · Skills doppelt so oft", Atk = 2, Hp = 2, SkillCd = 0.5, Color = Color3.fromRGB(70, 140, 255), Vorschlag = 719 },
}
Config.GemPacks = {
	{ Id = 3750043329, Name = "Beutel", Gems = 500, Vorschlag = 99 },
	{ Id = 3750043524, Name = "Truhe", Gems = 1000, Vorschlag = 179 },
	{ Id = 3750043779, Name = "Drachenschatz", Gems = 2500, Vorschlag = 399 },
}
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
