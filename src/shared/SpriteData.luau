--!nocheck
-- 2D-Pixel-Sprites der 7 Klassen.
-- Grafiken: LuizMelo (itch.io), Lizenz CC0. Umgefärbt und zusammengesetzt mit tools/build_sprites.py (liegt auf dem PC im Ordner AwakenedHunters).
--
-- >>> HIER DIE BILD-IDs EINTRAGEN (nach dem Hochladen in Roblox Studio) <<<
-- Beispiel: Class1 = 1234567890,   Solange 0 eingetragen ist, wird der normale Avatar gezeigt.
local ImageIds = {
	Class1 = 121095096071778, -- Novize-Jäger
	Class2 = 124151648995464, -- Klingenläufer
	Class3 = 88821570359347, -- Sturmjäger
	Class4 = 121884669141661, -- Schattenschnitter
	Class5 = 110512348272506, -- Flammenherrscher
	Class6 = 125846687204686, -- Sternenklinge
	Class7 = 92167364823982, -- Leerenkaiser
}

-- Reihenfolge der Animationen: Idle, Run, Attack1, Attack2, Hit
local function sheet(frameW, frameH, cols, anchorX, anchorY, bodyH, counts)
	local anims, start = {}, 0
	for i, name in ipairs({ "Idle", "Run", "Attack1", "Attack2", "Hit" }) do
		anims[name] = { Start = start, Count = counts[i] }
		start += counts[i]
	end
	return {
		FrameW = frameW,
		FrameH = frameH,
		Cols = cols,
		AnchorX = anchorX, -- Mitte der Figur im Bild (Pixel)
		AnchorY = anchorY, -- Füße im Bild (Pixel)
		StudsPerPixel = 6 / bodyH, -- Figur ist etwa 6 Studs hoch
		Anims = anims,
	}
end

local fantasyWarrior = { 10, 8, 7, 7, 3 }
local Sheets = {
	Class1 = sheet(118, 78, 8, 43, 76, 41, { 8, 8, 4, 4, 4 }),
	Class2 = sheet(119, 89, 8, 28.5, 86, 56, { 4, 8, 4, 4, 3 }),
	Class3 = sheet(119, 89, 8, 28.5, 86, 56, { 4, 8, 4, 4, 3 }),
	Class4 = sheet(136, 82, 7, 83.5, 79, 45, fantasyWarrior),
	Class5 = sheet(132, 73, 7, 30.5, 71, 52, { 8, 8, 6, 6, 4 }),
	Class6 = sheet(136, 82, 7, 83.5, 79, 45, fantasyWarrior),
	Class7 = sheet(127, 84, 8, 68, 82, 48, { 10, 8, 7, 9, 3 }), -- steht gebückt, daher bodyH etwas größer
}

---------------------------------------------------------------------
-- Mythische Helden: "Elementals" von chierit (chierit.itch.io), Lizenz CC BY 4.0, neu zusammengesetzt.
-- Tabelle und Bilder erzeugt mit tools/build_mythic_sprites.py. Bei 0 wird die normale Klasse gezeigt.
---------------------------------------------------------------------
local MythicImageIds = {
	Fire = 86619985911435, -- Mythic_Fire.png
	Crystal = 128599596127015, -- Mythic_Crystal.png
	Tide = 93033414663999, -- Mythic_Tide.png
}

-- je Bild: x, y, Breite, Höhe, Mitte der Figur, Füße (Pixel)
local MythicSheets = {
	Fire = {
		StudsPerPixel = 0.1591,
		Anims = {
			Idle = { { 0, 0, 60, 44, 44, 44 }, { 62, 0, 60, 44, 44, 44 }, { 124, 0, 60, 44, 44, 44 }, { 186, 0, 60, 44, 44, 44 }, { 248, 0, 60, 44, 44, 44 }, { 310, 0, 60, 43, 44, 43 }, { 372, 0, 60, 43, 44, 43 }, { 434, 0, 60, 43, 44, 43 } },
			Run = { { 496, 0, 58, 44, 43, 44 }, { 556, 0, 62, 43, 42, 45 }, { 620, 0, 60, 44, 41, 44 }, { 682, 0, 57, 43, 42, 43 }, { 741, 0, 58, 44, 43, 44 }, { 801, 0, 58, 43, 43, 45 }, { 861, 0, 58, 44, 43, 44 }, { 921, 0, 58, 43, 43, 43 } },
			Attack1 = { { 0, 46, 51, 41, 35, 41 }, { 53, 46, 45, 43, 33, 43 }, { 100, 46, 41, 48, 25, 48 }, { 143, 46, 48, 60, 26, 60 }, { 193, 46, 94, 83, 26, 83 }, { 289, 46, 73, 81, 6, 81 }, { 364, 46, 72, 73, 6, 73 }, { 438, 46, 70, 38, 6, 38 }, { 510, 46, 57, 43, 14, 43 }, { 569, 46, 33, 44, 17, 44 }, { 604, 46, 60, 44, 44, 44 } },
			Attack2 = { { 666, 46, 58, 45, 42, 45 }, { 726, 46, 55, 68, 15, 68 }, { 783, 46, 75, 82, 15, 82 }, { 860, 46, 83, 89, 15, 89 }, { 0, 137, 99, 102, 15, 102 }, { 101, 137, 86, 92, 15, 92 }, { 189, 137, 91, 88, 15, 88 }, { 282, 137, 95, 91, 15, 91 }, { 379, 137, 83, 87, 29, 87 }, { 464, 137, 81, 93, 26, 93 }, { 547, 137, 93, 99, 38, 99 }, { 642, 137, 120, 91, 14, 90 }, { 764, 137, 118, 106, 12, 105 }, { 884, 137, 108, 105, 2, 105 }, { 0, 245, 115, 102, 11, 102 }, { 117, 245, 60, 44, 44, 44 } },
			Hit = { { 179, 245, 64, 42, 46, 42 }, { 245, 245, 65, 43, 48, 43 }, { 312, 245, 69, 46, 49, 46 }, { 383, 245, 72, 52, 49, 52 }, { 457, 245, 74, 54, 48, 54 }, { 533, 245, 60, 44, 44, 44 } },
		},
	},
	Crystal = {
		StudsPerPixel = 0.1795,
		Anims = {
			Idle = { { 0, 0, 43, 39, 16, 39 }, { 45, 0, 43, 39, 16, 39 }, { 90, 0, 43, 39, 16, 39 }, { 135, 0, 43, 38, 16, 38 }, { 180, 0, 43, 38, 16, 38 }, { 225, 0, 43, 38, 16, 38 }, { 270, 0, 43, 38, 16, 38 }, { 315, 0, 43, 38, 16, 38 } },
			Run = { { 360, 0, 40, 45, 12, 45 }, { 402, 0, 43, 44, 15, 46 }, { 447, 0, 39, 45, 11, 45 }, { 488, 0, 39, 44, 11, 44 }, { 529, 0, 45, 45, 17, 45 }, { 576, 0, 48, 46, 20, 46 }, { 626, 0, 45, 45, 17, 45 }, { 673, 0, 39, 44, 11, 44 } },
			Attack1 = { { 714, 0, 38, 46, 19, 46 }, { 754, 0, 37, 47, 22, 47 }, { 793, 0, 32, 50, 10, 50 }, { 827, 0, 67, 48, 27, 48 }, { 896, 0, 64, 41, 28, 41 }, { 0, 52, 67, 38, 28, 38 }, { 69, 52, 46, 38, 28, 38 } },
			Attack2 = { { 117, 52, 43, 39, 16, 39 }, { 162, 52, 47, 38, 32, 38 }, { 211, 52, 81, 92, 56, 92 }, { 294, 52, 88, 91, 59, 91 }, { 384, 52, 58, 71, 44, 71 }, { 444, 52, 42, 48, 28, 48 }, { 488, 52, 47, 40, 32, 40 }, { 537, 52, 78, 53, 16, 53 }, { 617, 52, 153, 83, 13, 83 }, { 772, 52, 155, 83, 13, 83 }, { 0, 146, 152, 74, 13, 74 }, { 154, 146, 152, 74, 13, 74 }, { 308, 146, 138, 52, 13, 52 }, { 448, 146, 132, 49, 13, 49 }, { 582, 146, 43, 39, 16, 39 } },
			Hit = { { 627, 146, 34, 41, 9, 41 }, { 663, 146, 34, 41, 9, 41 }, { 699, 146, 31, 41, 16, 41 }, { 732, 146, 32, 41, 17, 41 }, { 766, 146, 31, 41, 16, 41 }, { 799, 146, 38, 41, 16, 41 } },
		},
	},
	Tide = {
		StudsPerPixel = 0.1892,
		Anims = {
			Idle = { { 0, 0, 28, 37, 12, 37 }, { 30, 0, 32, 38, 16, 38 }, { 64, 0, 32, 38, 16, 38 }, { 98, 0, 32, 38, 16, 38 }, { 132, 0, 30, 38, 14, 38 }, { 164, 0, 33, 37, 14, 37 }, { 199, 0, 31, 37, 14, 37 }, { 232, 0, 29, 37, 13, 37 } },
			Run = { { 263, 0, 58, 39, 41, 39 }, { 323, 0, 63, 39, 38, 39 }, { 388, 0, 65, 39, 37, 39 }, { 455, 0, 65, 39, 34, 39 }, { 522, 0, 50, 39, 32, 39 }, { 574, 0, 53, 39, 31, 39 }, { 629, 0, 57, 39, 30, 39 }, { 688, 0, 75, 39, 45, 39 } },
			Attack1 = { { 765, 0, 37, 37, 8, 37 }, { 804, 0, 37, 36, 19, 36 }, { 843, 0, 61, 36, 4, 36 }, { 906, 0, 59, 36, 1, 36 }, { 967, 0, 32, 38, -5, 38 }, { 1001, 0, 23, 44, 5, 44 }, { 0, 46, 27, 37, 11, 37 } },
			Attack2 = { { 29, 46, 80, 37, 15, 37 }, { 111, 46, 93, 47, 25, 47 }, { 206, 46, 95, 74, 20, 74 }, { 303, 46, 108, 82, 30, 82 }, { 413, 46, 99, 88, 22, 88 }, { 514, 46, 98, 89, 21, 89 }, { 614, 46, 122, 37, 24, 37 }, { 738, 46, 123, 55, 24, 55 }, { 863, 46, 118, 55, 19, 55 }, { 0, 137, 109, 57, 10, 57 }, { 111, 137, 126, 52, 27, 52 }, { 239, 137, 129, 42, 29, 42 }, { 370, 137, 129, 42, 29, 42 }, { 501, 137, 129, 42, 29, 42 }, { 632, 137, 129, 42, 29, 42 }, { 763, 137, 115, 39, 12, 39 } },
			Hit = { { 880, 137, 30, 36, 14, 36 }, { 912, 137, 41, 40, 26, 40 }, { 955, 137, 45, 41, 27, 41 }, { 0, 196, 47, 44, 27, 44 }, { 49, 196, 48, 46, 27, 46 }, { 99, 196, 48, 47, 26, 47 }, { 149, 196, 27, 37, 11, 37 } },
		},
	},
}

---------------------------------------------------------------------
-- Hintergründe (tools/build_backgrounds.py): ansimuz und "Background Clouds And Mountains Parallax", OpenGameArt, CC0
-- Icons (tools/build_icons.py): "496 pixel art icons" von 7Soul1, OpenGameArt, CC0
---------------------------------------------------------------------
local BackgroundImageId = 132621285212667 -- Backgrounds.png
local IconImageId = 87349972352637 -- Icons.png

local BackgroundLayers = { -- je Ebene: x, y, Breite, Höhe
	Grasland = { { 0, 0, 480, 204 }, { 512, 0, 384, 204 } },
	Lavahoehle = { { 0, 204, 512, 204 }, { 512, 204, 512, 204 } },
	Kerker = { { 0, 408, 512, 204 }, { 512, 408, 400, 204 } },
	Schattenreich = { { 0, 612, 384, 204 }, { 512, 612, 384, 204 } },
	Himmelsthron = { { 0, 816, 512, 204 }, { 512, 816, 400, 204 } },
}

local ICON_COLS, ICON_CELL = 14, 36
local IconOrder = {
	"Upgrade", "Heroes", "Weapons", "Ranking", "Shop", "Summon", "Missions", "Players", "Gold", "Gem", "Power", "Vip", "Atk", "Hp", "CritChance", "CritDmg", "AtkSpeed", "slash", "whirl", "thunder", "rift", "inferno", "starfall", "void", "PassGold", "PassExp", "PassGems", "Pack1", "Pack2", "Pack3", "Boss", "Kills", "rusty", "dagger", "spear", "steel", "axe", "silver", "frost", "ember", "storm", "bloodmoon", "thunderfang", "ghost", "dragon", "starbreaker", "hellfire", "voidfang", "eternity",
}

local SpriteData = {}

-- Liefert (Ebenen, Bild-Adresse) oder nil
function SpriteData.GetBackground(themeKey)
	if BackgroundImageId == 0 then
		return nil
	end
	return BackgroundLayers[themeKey], "rbxassetid://" .. tostring(BackgroundImageId)
end

-- Setzt ein Icon auf ein ImageLabel
function SpriteData.SetIcon(image, name)
	local index = table.find(IconOrder, name)
	if not index or IconImageId == 0 then
		return
	end
	image.Image = "rbxassetid://" .. tostring(IconImageId)
	image.ImageRectOffset = Vector2.new((index - 1) % ICON_COLS * ICON_CELL, math.floor((index - 1) / ICON_COLS) * ICON_CELL)
	image.ImageRectSize = Vector2.new(ICON_CELL, ICON_CELL)
end

-- Liefert (Sheet, Bild-Adresse) oder nil
function SpriteData.GetMythic(heroKey)
	local id = MythicImageIds[heroKey or ""]
	if not id or id == 0 then
		return nil
	end
	return MythicSheets[heroKey], "rbxassetid://" .. tostring(id)
end

-- Ausschnitt eines Bildes: x, y, Breite, Höhe, Mitte, Füße
function SpriteData.Frame(sheet, anim, frame)
	local a = sheet.Anims[anim]
	if not a.Count then
		return table.unpack(a[frame + 1])
	end
	local index = a.Start + frame
	return (index % sheet.Cols) * sheet.FrameW, math.floor(index / sheet.Cols) * sheet.FrameH,
		sheet.FrameW, sheet.FrameH, sheet.AnchorX, sheet.AnchorY
end

-- Liefert (Sheet, Bild-Adresse) oder nil, wenn noch kein Bild eingetragen ist
function SpriteData.Get(classIndex)
	local key = "Class" .. classIndex
	local id = ImageIds[key]
	if not id or id == 0 then
		return nil
	end
	return Sheets[key], "rbxassetid://" .. tostring(id)
end

---------------------------------------------------------------------
-- Gegner: Monster und Zauberer von LuizMelo (itch.io), Lizenz CC0, pro Welt umgefärbt.
-- Tabelle und Bilder erzeugt mit tools/build_monster_sprites.py.
-- Bei 0 werden einfache Blöcke gezeigt.
---------------------------------------------------------------------
local EnemyImageIds = {
	Normal = 75974233998309, -- Monsters.png
	Boss = 70810287654631, -- Bosses.png
}

-- Height = Höhe der Figur, Hover = Schwebehöhe (Studs). AnchorX/AnchorY = Mitte und Füße im Bild (Pixel).
local EnemySheets = {
	Normal = {
		{ World = "Grasland", StudsPerPixel = 0.1158, Height = 4.4, Hover = 0,
			Walk = { W = 38, H = 38, AnchorX = 17.5, AnchorY = 38, Frames = { { 0, 0 }, { 40, 0 }, { 80, 0 }, { 120, 0 }, { 160, 0 }, { 200, 0 }, { 240, 0 }, { 280, 0 } } },
			Attack = { W = 88, H = 46, AnchorX = 42.5, AnchorY = 46, Frames = { { 320, 0 }, { 410, 0 }, { 500, 0 }, { 590, 0 }, { 680, 0 } } } },
		{ World = "Grasland", StudsPerPixel = 0.1077, Height = 4.2, Hover = 0,
			Walk = { W = 26, H = 39, AnchorX = 12.5, AnchorY = 39, Frames = { { 770, 0 }, { 798, 0 }, { 826, 0 }, { 854, 0 }, { 882, 0 }, { 910, 0 }, { 938, 0 }, { 966, 0 } } },
			Attack = { W = 64, H = 45, AnchorX = 23.5, AnchorY = 45, Frames = { { 0, 48 }, { 66, 48 }, { 132, 48 }, { 198, 48 }, { 264, 48 } } } },
		{ World = "Lavahoehle", StudsPerPixel = 0.1128, Height = 4.4, Hover = 0,
			Walk = { W = 26, H = 39, AnchorX = 12.5, AnchorY = 39, Frames = { { 330, 48 }, { 358, 48 }, { 386, 48 }, { 414, 48 }, { 442, 48 }, { 470, 48 }, { 498, 48 }, { 526, 48 } } },
			Attack = { W = 64, H = 45, AnchorX = 23.5, AnchorY = 45, Frames = { { 554, 48 }, { 620, 48 }, { 686, 48 }, { 752, 48 }, { 818, 48 } } } },
		{ World = "Lavahoehle", StudsPerPixel = 0.1125, Height = 3.6, Hover = 1.2,
			Walk = { W = 42, H = 33, AnchorX = 21.5, AnchorY = 33, Frames = { { 884, 48 }, { 928, 48 }, { 972, 48 }, { 0, 95 }, { 44, 95 }, { 88, 95 }, { 132, 95 }, { 176, 95 } } },
			Attack = { W = 45, H = 30, AnchorX = 24.5, AnchorY = 31, Frames = { { 220, 95 }, { 267, 95 }, { 314, 95 }, { 361, 95 }, { 408, 95 } } } },
		{ World = "Kerker", StudsPerPixel = 0.1059, Height = 5.4, Hover = 0,
			Walk = { W = 45, H = 51, AnchorX = 22.5, AnchorY = 51, Frames = { { 455, 95 }, { 502, 95 }, { 549, 95 }, { 596, 95 } } },
			Attack = { W = 95, H = 57, AnchorX = 29.5, AnchorY = 57, Frames = { { 643, 95 }, { 740, 95 }, { 837, 95 }, { 0, 154 }, { 97, 154 } } } },
		{ World = "Kerker", StudsPerPixel = 0.1158, Height = 4.4, Hover = 0,
			Walk = { W = 38, H = 38, AnchorX = 17.5, AnchorY = 38, Frames = { { 194, 154 }, { 234, 154 }, { 274, 154 }, { 314, 154 }, { 354, 154 }, { 394, 154 }, { 434, 154 }, { 474, 154 } } },
			Attack = { W = 88, H = 46, AnchorX = 42.5, AnchorY = 46, Frames = { { 514, 154 }, { 604, 154 }, { 694, 154 }, { 784, 154 }, { 874, 154 } } } },
		{ World = "Schattenreich", StudsPerPixel = 0.1125, Height = 3.6, Hover = 1.2,
			Walk = { W = 42, H = 33, AnchorX = 21.5, AnchorY = 33, Frames = { { 964, 154 }, { 0, 213 }, { 44, 213 }, { 88, 213 }, { 132, 213 }, { 176, 213 }, { 220, 213 }, { 264, 213 } } },
			Attack = { W = 45, H = 30, AnchorX = 24.5, AnchorY = 31, Frames = { { 308, 213 }, { 355, 213 }, { 402, 213 }, { 449, 213 }, { 496, 213 } } } },
		{ World = "Schattenreich", StudsPerPixel = 0.1059, Height = 5.4, Hover = 0,
			Walk = { W = 45, H = 51, AnchorX = 22.5, AnchorY = 51, Frames = { { 543, 213 }, { 590, 213 }, { 637, 213 }, { 684, 213 } } },
			Attack = { W = 95, H = 57, AnchorX = 29.5, AnchorY = 57, Frames = { { 731, 213 }, { 828, 213 }, { 925, 213 }, { 0, 272 }, { 97, 272 } } } },
		{ World = "Himmelsthron", StudsPerPixel = 0.1059, Height = 5.4, Hover = 0,
			Walk = { W = 45, H = 51, AnchorX = 22.5, AnchorY = 51, Frames = { { 194, 272 }, { 241, 272 }, { 288, 272 }, { 335, 272 } } },
			Attack = { W = 95, H = 57, AnchorX = 29.5, AnchorY = 57, Frames = { { 382, 272 }, { 479, 272 }, { 576, 272 }, { 673, 272 }, { 770, 272 } } } },
		{ World = "Himmelsthron", StudsPerPixel = 0.1125, Height = 3.6, Hover = 1.2,
			Walk = { W = 42, H = 33, AnchorX = 21.5, AnchorY = 33, Frames = { { 867, 272 }, { 911, 272 }, { 955, 272 }, { 0, 331 }, { 44, 331 }, { 88, 331 }, { 132, 331 }, { 176, 331 } } },
			Attack = { W = 45, H = 30, AnchorX = 24.5, AnchorY = 31, Frames = { { 220, 331 }, { 267, 331 }, { 314, 331 }, { 361, 331 }, { 408, 331 } } } },
	},
	Boss = {
		{ World = "Grasland", StudsPerPixel = 0.2308, Height = 9, Hover = 0,
			Walk = { W = 26, H = 39, AnchorX = 12.5, AnchorY = 39, Frames = { { 0, 0 }, { 28, 0 }, { 56, 0 }, { 84, 0 }, { 112, 0 }, { 140, 0 }, { 168, 0 }, { 196, 0 } } },
			Attack = { W = 64, H = 45, AnchorX = 23.5, AnchorY = 45, Frames = { { 224, 0 }, { 290, 0 }, { 356, 0 }, { 422, 0 }, { 488, 0 } } } },
		{ World = "Lavahoehle", StudsPerPixel = 0.1462, Height = 9.5, Hover = 0,
			Walk = { W = 52, H = 68, AnchorX = 28, AnchorY = 68, Frames = { { 554, 0 }, { 608, 0 }, { 662, 0 }, { 716, 0 }, { 770, 0 }, { 824, 0 }, { 878, 0 }, { 932, 0 } } },
			Attack = { W = 81, H = 50, AnchorX = 15, AnchorY = 50, Frames = { { 0, 70 }, { 83, 70 }, { 166, 70 }, { 249, 70 }, { 332, 70 }, { 415, 70 }, { 498, 70 }, { 581, 70 } } } },
		{ World = "Kerker", StudsPerPixel = 0.1900, Height = 9.5, Hover = 0,
			Walk = { W = 41, H = 50, AnchorX = 22, AnchorY = 50, Frames = { { 664, 70 }, { 707, 70 }, { 750, 70 }, { 793, 70 }, { 836, 70 }, { 879, 70 }, { 922, 70 }, { 965, 70 } } },
			Attack = { W = 88, H = 65, AnchorX = 27, AnchorY = 65, Frames = { { 0, 122 }, { 90, 122 }, { 180, 122 }, { 270, 122 }, { 360, 122 }, { 450, 122 }, { 540, 122 }, { 630, 122 } } } },
		{ World = "Schattenreich", StudsPerPixel = 0.1557, Height = 9.5, Hover = 0,
			Walk = { W = 70, H = 68, AnchorX = 37.5, AnchorY = 68, Frames = { { 720, 122 }, { 792, 122 }, { 864, 122 }, { 936, 122 }, { 0, 192 }, { 72, 192 }, { 144, 192 }, { 216, 192 } } },
			Attack = { W = 162, H = 141, AnchorX = 52.5, AnchorY = 141, Frames = { { 288, 192 }, { 452, 192 }, { 616, 192 }, { 780, 192 }, { 0, 335 }, { 164, 335 }, { 328, 335 }, { 492, 335 } } } },
		{ World = "Himmelsthron", StudsPerPixel = 0.1900, Height = 9.5, Hover = 0,
			Walk = { W = 47, H = 53, AnchorX = 25.5, AnchorY = 53, Frames = { { 656, 335 }, { 705, 335 }, { 754, 335 }, { 803, 335 }, { 852, 335 }, { 901, 335 }, { 950, 335 }, { 0, 478 } } },
			Attack = { W = 93, H = 68, AnchorX = 19.5, AnchorY = 68, Frames = { { 49, 478 }, { 144, 478 }, { 239, 478 }, { 334, 478 } } } },
	},
}

local function enemyList(themeKey, isBoss)
	local list = {}
	for _, sheet in ipairs(EnemySheets[isBoss and "Boss" or "Normal"]) do
		if sheet.World == themeKey then
			table.insert(list, sheet)
		end
	end
	return list
end

-- Wie viele Gegnerarten es in dieser Welt gibt (0 = noch kein Bild eingetragen)
function SpriteData.EnemyVariants(themeKey, isBoss)
	if EnemyImageIds[isBoss and "Boss" or "Normal"] == 0 then
		return 0
	end
	return #enemyList(themeKey, isBoss)
end

-- Liefert (Sheet, Bild-Adresse) oder nil
function SpriteData.GetEnemy(themeKey, isBoss, variant)
	local id = EnemyImageIds[isBoss and "Boss" or "Normal"]
	local sheet = enemyList(themeKey, isBoss)[variant or 1]
	if id == 0 or not sheet then
		return nil
	end
	return sheet, "rbxassetid://" .. tostring(id)
end

return SpriteData
