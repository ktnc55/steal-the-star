--!nocheck
-- 2D-Pixel-Sprites der 7 Klassen.
-- Grafiken: LuizMelo (itch.io), Lizenz CC0. Umgefärbt und zusammengesetzt mit tools/build_sprites.py (liegt auf dem PC im Ordner AwakenedHunters).
--
-- >>> HIER DIE BILD-IDs EINTRAGEN (nach dem Hochladen in Roblox Studio) <<<
-- Beispiel: Class1 = 1234567890,   Solange 0 eingetragen ist, wird der normale Avatar gezeigt.
local ImageIds = {
	Class1 = 0, -- Novize-Jäger
	Class2 = 0, -- Klingenläufer
	Class3 = 0, -- Sturmjäger
	Class4 = 0, -- Schattenschnitter
	Class5 = 0, -- Flammenherrscher
	Class6 = 0, -- Sternenklinge
	Class7 = 0, -- Leerenkaiser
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

local SpriteData = {}

-- Liefert (Sheet, Bild-Adresse) oder nil, wenn noch kein Bild eingetragen ist
function SpriteData.Get(classIndex)
	local key = "Class" .. classIndex
	local id = ImageIds[key]
	if not id or id == 0 then
		return nil
	end
	return Sheets[key], "rbxassetid://" .. tostring(id)
end

return SpriteData
