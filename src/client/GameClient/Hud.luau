--!nocheck
-- Komplette Benutzeroberfläche im Pixel-Stil, per Code gebaut (keine Assets nötig).
-- Alle Maße sind für einen 540 Punkte hohen Bildschirm gedacht und werden passend skaliert.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))
local SpriteData = require(Shared:WaitForChild("SpriteData"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local short = NumberFormat.Short

local Hud = {}

local state = nil -- letzter Zustand vom Server
local skillCooldownEnd = {} -- [skillId] = os.clock() Ende
local skillCooldownLen = {}

---------------------------------------------------------------------
-- Farben und Bausteine
---------------------------------------------------------------------
local FONT = Enum.Font.Arcade
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local BG = Color3.fromRGB(43, 32, 92) -- Fenster
local ROW = Color3.fromRGB(58, 46, 112) -- Zeilen und Karten
local DARK = Color3.fromRGB(26, 20, 58)
local LINE = Color3.fromRGB(96, 128, 224)
local GOLD = Color3.fromRGB(255, 184, 48)
local YELLOW = Color3.fromRGB(222, 178, 50)
local TITLE = Color3.fromRGB(255, 214, 80)
local MUTED = Color3.fromRGB(190, 184, 226)
local GRAY = Color3.fromRGB(98, 90, 128)
local BLUE = Color3.fromRGB(66, 140, 222)
local GREEN = Color3.fromRGB(72, 184, 90)
local RED = Color3.fromRGB(222, 64, 76)
local PURPLE = Color3.fromRGB(116, 78, 214)
local PINK = Color3.fromRGB(206, 52, 140)
local TEAL = Color3.fromRGB(18, 140, 120)
local ORANGE = Color3.fromRGB(220, 134, 50)

local uiScale = Instance.new("UIScale")

local function make(class, props, children)
	local inst = Instance.new(class)
	if class == "UIListLayout" or class == "UIGridLayout" then
		inst.SortOrder = Enum.SortOrder.LayoutOrder
	elseif class == "Frame" or class == "ImageLabel" or class == "TextButton" then
		inst.BorderSizePixel = 0
	end
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function stroke(color, thickness)
	return make("UIStroke", {
		Color = color or BLACK,
		Thickness = thickness or 2,
		LineJoinMode = Enum.LineJoinMode.Miter, -- eckig, passend zum Pixel-Stil
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function label(props)
	props.BackgroundTransparency = 1
	props.Font = FONT
	props.TextColor3 = props.TextColor3 or WHITE
	props.TextScaled = true
	local l = make("TextLabel", props)
	make("UIStroke", { Thickness = 1.5, Color = BLACK, Parent = l })
	return l
end

local function leftLabel(props)
	props.TextXAlignment = Enum.TextXAlignment.Left
	return label(props)
end

-- Fläche mit farbigem Rand und feiner heller Kante oben
local function box(props, color, thickness)
	props.BackgroundColor3 = props.BackgroundColor3 or ROW
	local f = make("Frame", props, { stroke(color or BLACK, thickness or 2) })
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.8,
		Parent = f,
	})
	return f
end

-- Knopf mit dunkler Unterkante. Liefert { Button, Label, SetText, SetColor }
local function button(props, text, color, onClick)
	props.Text = ""
	props.AutoButtonColor = true
	local b = make("TextButton", props, { stroke(BLACK, 2) })
	local shade = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.65,
		Parent = b,
	})
	make("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, Parent = b })
	local l = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -2),
		Size = UDim2.new(1, -10, 0.46, 0),
		Text = text or "",
		Parent = b,
	})
	local entry = { Button = b, Label = l, Shade = shade }
	function entry.SetText(t)
		l.Text = t
	end
	function entry.SetColor(c)
		b.BackgroundColor3 = c
	end
	entry.SetColor(color or BLUE)
	if onClick then
		b.MouseButton1Click:Connect(onClick)
	end
	return entry
end

local function bar(props, color, textHeight)
	props.BackgroundColor3 = DARK
	local bg = make("Frame", props, { stroke(BLACK, 2) })
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, Parent = bg })
	make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.3),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.75,
		Parent = fill,
	})
	local text = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -6, textHeight or 0.75, 0),
		Text = "",
		Parent = bg,
	})
	return fill, text
end

-- Scroll-Bereich, dessen Höhe dem Layout folgt
local function scroller(props, layout)
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.ScrollBarThickness = 6
	props.ScrollBarImageColor3 = GOLD
	props.CanvasSize = UDim2.new()
	local s = make("ScrollingFrame", props)
	make("UIPadding", { -- Platz für die Ränder
		PaddingLeft = UDim.new(0, 3),
		PaddingTop = UDim.new(0, 3),
		PaddingRight = UDim.new(0, 12),
		Parent = s,
	})
	layout.Parent = s
	local function fit()
		s.CanvasSize = UDim2.fromOffset(0, layout.AbsoluteContentSize.Y / uiScale.Scale + 10)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	fit()
	return s
end

local function list(padding)
	return make("UIListLayout", { Padding = UDim.new(0, padding or 6) })
end

-- Pixel-Icon aus dem Icon-Blatt
local function icon(props, name)
	props.BackgroundTransparency = 1
	props.ScaleType = Enum.ScaleType.Fit
	props.ResampleMode = Enum.ResamplerMode.Pixelated
	local image = make("ImageLabel", props)
	if name then
		SpriteData.SetIcon(image, name)
	end
	return image
end

-- Bild einer Klasse oder eines mythischen Helden (nur die Figur, ohne leeren Rand)
local function setPortrait(image, classIndex, heroKey)
	local sheet, url = SpriteData.GetMythic(heroKey)
	if not sheet then
		sheet, url = SpriteData.Get(classIndex)
	end
	if not sheet or image:GetAttribute("Url") == url then
		return
	end
	image:SetAttribute("Url", url)
	local x, y, w, h, anchorX, anchorY = SpriteData.Frame(sheet, "Idle", 0)
	local size = (heroKey and 7 or 6) / sheet.StudsPerPixel * 1.15
	local x0 = math.clamp(anchorX - size / 2, 0, math.max(w - size, 0))
	local y0 = math.clamp(anchorY - size, 0, h)
	image.Image = url
	image.ImageRectOffset = Vector2.new(x + x0, y + y0)
	image.ImageRectSize = Vector2.new(math.min(size, w - x0), anchorY - y0)
end

local function portrait(props, classIndex, heroKey)
	props.BackgroundTransparency = 1
	props.ScaleType = Enum.ScaleType.Fit
	props.ResampleMode = Enum.ResamplerMode.Pixelated
	local image = make("ImageLabel", props)
	if classIndex or heroKey then
		setPortrait(image, classIndex, heroKey)
	end
	return image
end

---------------------------------------------------------------------
-- Grundgerüst
---------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "HunterHud",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local root = make("Frame", { BackgroundTransparency = 1, Parent = gui }, { uiScale })

local function rescale()
	local size = gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local s = math.clamp(math.min(size.X / 960, size.Y / 540), 0.4, 2)
	uiScale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)

---------------------------------------------------------------------
-- Fenster: dunkler Hintergrund, Goldrahmen, Titelband
---------------------------------------------------------------------
local dim = make("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(10, 4, 24),
	BackgroundTransparency = 0.4,
	AutoButtonColor = false,
	Text = "",
	Visible = false,
	ZIndex = 9,
	Parent = root,
})

local panels = {}
local function openPanel(name)
	local any = false
	for n, p in pairs(panels) do
		local show = n == name and not p.Visible
		p.Visible = show
		any = any or show
	end
	dim.Visible = any
end
dim.MouseButton1Click:Connect(function()
	openPanel(nil)
end)

local function makeWindow(title, width, height, onClose)
	local p = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 12),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = BG,
		Active = true, -- Klicks nicht zum Hintergrund durchlassen
		Visible = false,
		ZIndex = 10,
		Parent = root,
	}, { stroke(GOLD, 4) })
	for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do -- goldene Ecken
		make("Frame", {
			AnchorPoint = Vector2.new(c[1], c[2]),
			Position = UDim2.new(c[1], c[1] == 0 and 6 or -6, c[2], c[2] == 0 and 6 or -6),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = TITLE,
			Parent = p,
		})
	end
	for _, side in ipairs({ -1, 1 }) do -- Enden des Titelbands
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, side * 162, 0, -14),
			Size = UDim2.fromOffset(28, 36),
			BackgroundColor3 = Color3.fromRGB(140, 100, 24),
			ZIndex = 2,
			Parent = p,
		}, { stroke(BLACK, 2) })
	end
	local ribbon = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -22),
		Size = UDim2.fromOffset(312, 38),
		BackgroundColor3 = YELLOW,
		ZIndex = 3,
		Parent = p,
	}, { stroke(BLACK, 2) })
	make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.75,
		Parent = ribbon,
	})
	label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -2),
		Size = UDim2.new(1, -20, 0, 20),
		Text = title,
		Parent = ribbon,
	})
	button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -4, 0, 4),
		Size = UDim2.fromOffset(38, 38),
		ZIndex = 4,
		Parent = p,
	}, "X", RED, onClose or function()
		openPanel(nil)
	end)
	return p
end

local function makePanel(name, title, width, height)
	local p = makeWindow(title, width or 700, height or 410)
	panels[name] = p
	return p
end

-- Reiter oben im Fenster. entries = { { Name, Text }, ... }, liefert Seiten je Name und select(Name)
local function makeTabs(panel, entries)
	local pages, buttons = {}, {}
	local function select(name)
		for n, page in pairs(pages) do
			page.Visible = n == name
			buttons[n].SetColor(n == name and YELLOW or GRAY)
			buttons[n].Label.TextColor3 = n == name and WHITE or MUTED
		end
	end
	for i, e in ipairs(entries) do
		buttons[e[1]] = button({
			Position = UDim2.new((i - 1) / #entries, i == 1 and 14 or 6, 0, 28),
			Size = UDim2.new(1 / #entries, (i == 1 or i == #entries) and -20 or -12, 0, 34),
			Parent = panel,
		}, e[2], GRAY, function()
			select(e[1])
		end)
		pages[e[1]] = make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(12, 72),
			Size = UDim2.new(1, -24, 1, -84),
			Parent = panel,
		})
	end
	select(entries[1][1])
	return pages, select
end

---------------------------------------------------------------------
-- Oben: Stage-Tafel, AUTO, Währungen
---------------------------------------------------------------------
local stageBox = box({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(310, 66),
	BackgroundColor3 = BG,
	Parent = root,
}, GOLD, 3)
local stageLabel = label({
	Position = UDim2.fromOffset(8, 7),
	Size = UDim2.new(1, -16, 0, 20),
	Text = "Stage 1-1",
	TextColor3 = TITLE,
	Parent = stageBox,
})
local bestLabel = leftLabel({
	Position = UDim2.fromOffset(10, 32),
	Size = UDim2.new(0.5, -10, 0, 10),
	Text = "",
	TextColor3 = MUTED,
	Parent = stageBox,
})
local powerLabel = label({
	Position = UDim2.new(0.5, 0, 0, 31),
	Size = UDim2.new(0.5, -10, 0, 12),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(255, 150, 50),
	Parent = stageBox,
})
local progressFill, progressText = bar({
	Position = UDim2.fromOffset(10, 47),
	Size = UDim2.new(1, -20, 0, 13),
	Parent = stageBox,
}, GREEN)

local autoOn = true
local autoButton
autoButton = button({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 86),
	Size = UDim2.fromOffset(120, 28),
	Parent = root,
}, "AUTO: AN", GREEN, function()
	autoOn = not autoOn
	autoButton.SetText(autoOn and "AUTO: AN" or "AUTO: AUS")
	autoButton.SetColor(autoOn and GREEN or GRAY)
end)

function Hud.IsAuto()
	return autoOn
end

local currency = box({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 12),
	Size = UDim2.fromOffset(250, 32),
	BackgroundColor3 = BG,
	Parent = root,
}, GOLD, 3)
local goldLabel = leftLabel({
	Position = UDim2.fromOffset(34, 9),
	Size = UDim2.fromOffset(80, 14),
	Text = "0",
	TextColor3 = TITLE,
	Parent = currency,
})
local gemLabel = leftLabel({
	Position = UDim2.fromOffset(146, 9),
	Size = UDim2.fromOffset(68, 14),
	Text = "0",
	TextColor3 = Color3.fromRGB(140, 225, 255),
	Parent = currency,
})

icon({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(24, 24), Parent = currency }, "Gold")
icon({ Position = UDim2.fromOffset(118, 4), Size = UDim2.fromOffset(24, 24), Parent = currency }, "Gem")

---------------------------------------------------------------------
-- Links: Menü-Kacheln, unten rechts: Beschwören
---------------------------------------------------------------------
local tiles = {}
local function tile(name, text, color, props, iconHeight)
	props.Parent = root
	local t = button(props, text, color, function()
		openPanel(name)
	end)
	t.Label.AnchorPoint = Vector2.new(0.5, 1)
	t.Label.Position = UDim2.new(0.5, 0, 1, -8)
	t.Label.Size = UDim2.new(1, -6, 0, (iconHeight or 0) > 50 and 15 or 10)
	icon({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 3),
		Size = UDim2.new(1, 0, 0, iconHeight or 36),
		Parent = t.Button,
	}, name)
	t.Dot = make("Frame", { -- roter Punkt: hier gibt es etwas zu tun
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -3, 0, 3),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromRGB(255, 70, 80),
		Visible = false,
		ZIndex = 3,
		Parent = t.Button,
	}, { stroke(BLACK, 2), make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
	tiles[name] = t
end

for i, e in ipairs({
	{ "Upgrade", "Upgrade", RED },
	{ "Heroes", "Helden", PURPLE },
	{ "Weapons", "Waffen", ORANGE },
	{ "Ranking", "Ränge", TEAL },
}) do
	tile(e[1], e[2], e[3], {
		Position = UDim2.fromOffset(14, 96 + (i - 1) * 70),
		Size = UDim2.fromOffset(66, 62),
	})
end
tile("Shop", "Geschäft", PINK, {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 14, 1, -14),
	Size = UDim2.fromOffset(66, 62),
})
tile("Summon", "Beschwören", YELLOW, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -14),
	Size = UDim2.fromOffset(126, 88),
}, 54)
tile("Missions", "Missionen", BLUE, {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -14, 1, -112),
	Size = UDim2.fromOffset(126, 70),
}, 42)

---------------------------------------------------------------------
-- Unten: Heldenkarte und Skills
---------------------------------------------------------------------
local bottom = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, -24, 1, -14),
	Size = UDim2.fromOffset(640, 78),
	BackgroundTransparency = 1,
	Parent = root,
})
local heroCard = box({ Size = UDim2.fromOffset(292, 78), BackgroundColor3 = BG, Parent = bottom }, LINE, 3)
local heroStroke = heroCard:FindFirstChildOfClass("UIStroke")
local heroFrame = make("Frame", {
	Position = UDim2.fromOffset(7, 7),
	Size = UDim2.fromOffset(64, 64),
	BackgroundColor3 = DARK,
	Parent = heroCard,
}, { stroke(BLACK, 2) })
local heroImage = portrait({ Size = UDim2.fromScale(1, 1), Parent = heroFrame })
local heroName = leftLabel({
	Position = UDim2.fromOffset(80, 9),
	Size = UDim2.fromOffset(140, 13),
	Text = "",
	Parent = heroCard,
})
local heroLevel = label({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 10),
	Size = UDim2.fromOffset(60, 11),
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = TITLE,
	Parent = heroCard,
})
local heroVip = label({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -2),
	Size = UDim2.new(1, -4, 0, 12),
	Text = "",
	TextColor3 = TITLE,
	Parent = heroFrame,
})
local hpFill, hpText = bar({
	Position = UDim2.fromOffset(80, 28),
	Size = UDim2.fromOffset(204, 20),
	Parent = heroCard,
}, GREEN, 0.6)
local expFill, expText = bar({
	Position = UDim2.fromOffset(80, 55),
	Size = UDim2.fromOffset(204, 14),
	Parent = heroCard,
}, BLUE, 0.65)

local skillSlots = {}
for i, cls in ipairs(Config.Classes) do
	local skill = Config.Skills[cls.Skill]
	local slot = box({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 304 + (i - 1) * 48, 1, 0),
		Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = BG,
		Parent = bottom,
	}, skill.Color, 2)
	local image = icon({ Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), Parent = slot }, cls.Skill)
	local cd = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.35,
		ZIndex = 4,
		Parent = slot,
	})
	local lock = label({
		Position = UDim2.fromScale(0.2, 0.2),
		Size = UDim2.fromScale(0.6, 0.6),
		Text = "🔒",
		ZIndex = 5,
		Parent = slot,
	})
	skillSlots[cls.Skill] = { Icon = image, Cooldown = cd, Lock = lock, ClassIndex = i }
end

---------------------------------------------------------------------
-- Upgrades
---------------------------------------------------------------------
local upgradePanel = makePanel("Upgrade", "Upgrades")
local upgradeContent = scroller({
	Position = UDim2.fromOffset(12, 28),
	Size = UDim2.new(1, -24, 1, -40),
	Parent = upgradePanel,
}, list(8))
local upgradeRows = {}
for i, stat in ipairs(Config.UpgradeOrder) do
	local u = Config.Upgrades[stat]
	local row = box({ LayoutOrder = i, Size = UDim2.new(1, 0, 0, 62), Parent = upgradeContent })
	icon({ Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(44, 44), Parent = row }, stat)
	leftLabel({ Position = UDim2.fromOffset(62, 11), Size = UDim2.new(0.6, -62, 0, 17), Text = u.Name, Parent = row })
	local value = leftLabel({
		Position = UDim2.fromOffset(62, 36),
		Size = UDim2.new(0.6, -62, 0, 13),
		Text = "",
		TextColor3 = Color3.fromRGB(140, 235, 160),
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0.3, 0, 0, 44),
		Parent = row,
	}, "", GREEN)
	-- gedrückt halten = mehrfach kaufen
	local holding = false
	buy.Button.MouseButton1Down:Connect(function()
		holding = true
		Remotes.Upgrade:FireServer(stat)
		task.delay(0.35, function()
			while holding do
				Remotes.Upgrade:FireServer(stat)
				task.wait(0.08)
			end
		end)
	end)
	local function release()
		holding = false
	end
	buy.Button.MouseButton1Up:Connect(release)
	buy.Button.MouseLeave:Connect(release)
	upgradeRows[stat] = { Value = value, Buy = buy }
end

---------------------------------------------------------------------
-- Helden: Klassen und mythische Helden
---------------------------------------------------------------------
local heroesPanel = makePanel("Heroes", "Helden")
local heroPages = makeTabs(heroesPanel, { { "Class", "Klassen" }, { "Mythic", "Mythisch" } })
local classContent = scroller({ Size = UDim2.fromScale(1, 1), Parent = heroPages.Class }, list(8))
local mythicContent = scroller({ Size = UDim2.fromScale(1, 1), Parent = heroPages.Mythic }, list(8))

local function heroRow(parent, order, color, classIndex, heroKey, name, kind, info)
	local row = box({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 76), Parent = parent }, color)
	portrait({ Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(74, 68), Parent = row }, classIndex, heroKey)
	leftLabel({ Position = UDim2.fromOffset(90, 9), Size = UDim2.new(0.7, -96, 0, 16), Text = name, Parent = row })
	leftLabel({ Position = UDim2.fromOffset(90, 32), Size = UDim2.fromOffset(120, 11), Text = kind, TextColor3 = color, Parent = row })
	leftLabel({
		Position = UDim2.fromOffset(90, 52),
		Size = UDim2.new(0.7, -96, 0, 12),
		Text = info,
		TextColor3 = MUTED,
		Parent = row,
	})
	local b = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(0.27, 0, 0, 44),
		Parent = row,
	}, "", BLUE)
	return row, b
end

local classRows = {}
for i, class in ipairs(Config.Classes) do
	local skill = Config.Skills[class.Skill]
	local row, b = heroRow(classContent, i, class.Aura or MUTED, i, nil, class.Name, "Klasse " .. i,
		string.format("ATK x%g · HP x%g · %s", class.AtkMult, class.HpMult, skill.Name))
	local fill, text = bar({ Position = UDim2.fromOffset(216, 30), Size = UDim2.new(0.7, -222, 0, 14), Parent = row }, PURPLE)
	b.Button.MouseButton1Click:Connect(function()
		if state and i == state.Data.Class + 1 then
			Remotes.Advance:FireServer()
		end
	end)
	classRows[i] = { Button = b, Fill = fill, Text = text }
end

---------------------------------------------------------------------
-- Shop: Karten in drei Reitern
---------------------------------------------------------------------
local shopPanel = makePanel("Shop", "Geschäft", 760, 420)
local shopPages, selectShopTab = makeTabs(shopPanel, {
	{ "hero", "Helden" },
	{ "pass", "Spielpässe" },
	{ "gems", "Edelsteine" },
})
local shopEntries = {}

local function clickEntry(kind, key)
	if kind == "hero" and state and state.Heroes[key] then
		Remotes.Hero:FireServer(key) -- schon gekauft: anlegen oder ablegen
	else
		Remotes.Buy:FireServer(kind, key)
	end
end

local function addShopButton(kind, key, b)
	b.Button.MouseButton1Click:Connect(function()
		clickEntry(kind, key)
	end)
	table.insert(shopEntries, { Kind = kind, Key = key, Buy = b })
end

local prices = {} -- [Art .. Schlüssel] = Preistext
local function loadPrice(kind, key, item)
	if item.Id == 0 then
		prices[kind .. key] = RunService:IsStudio() and "TEST gratis" or nil
		return
	end
	task.spawn(function() -- echten Preis von Roblox holen
		local infoType = kind == "gems" and Enum.InfoType.Product or Enum.InfoType.GamePass
		local ok, product = pcall(function()
			return MarketplaceService:GetProductInfo(item.Id, infoType)
		end)
		prices[kind .. key] = ok and product.PriceInRobux and ("R$ " .. product.PriceInRobux) or "Kaufen"
	end)
end

local CARD_COLORS = { hero = Color3.fromRGB(58, 18, 40), pass = ROW, gems = Color3.fromRGB(30, 44, 110) }

-- Karte: Bild oben, Name, Beschreibung, Knopf
local function shopCard(kind, key, item, index, border, picture, name, info, badge)
	local card = box({
		Position = UDim2.new((index - 1) / 3, 6, 0, 8),
		Size = UDim2.new(1 / 3, -12, 1, -34),
		BackgroundColor3 = CARD_COLORS[kind],
		Parent = shopPages[kind],
	}, border, 4)
	if kind == "hero" then
		portrait({ Position = UDim2.new(0.5, -62, 0, 26), Size = UDim2.fromOffset(124, 108), Parent = card }, nil, key)
	else
		icon({ Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 0, 90), Parent = card }, picture)
	end
	if badge then
		local tag = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 2),
			Size = UDim2.new(0.66, 0, 0, 20),
			BackgroundColor3 = DARK,
			Parent = card,
		}, { stroke(BLACK, 2) })
		label({ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Text = badge, TextColor3 = border, Parent = tag })
	end
	label({
		Position = UDim2.fromOffset(8, 140),
		Size = UDim2.new(1, -16, 0, 30),
		Text = name,
		TextWrapped = true,
		TextColor3 = TITLE,
		Parent = card,
	})
	local infoLabel = label({
		Position = UDim2.fromOffset(8, 176),
		Size = UDim2.new(1, -16, 1, -234),
		Text = info,
		TextWrapped = true,
		TextColor3 = WHITE,
		Parent = card,
	})
	make("UITextSizeConstraint", { MaxTextSize = 14, Parent = infoLabel })
	local b = button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 42),
		Parent = card,
	}, "...", GREEN)
	addShopButton(kind, key, b)
	loadPrice(kind, key, item)
end

local function footer(kind, text)
	label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 11),
		Text = text,
		TextColor3 = MUTED,
		Parent = shopPages[kind],
	})
end

for i, key in ipairs(Config.HeroOrder) do
	local hero = Config.Heroes[key]
	local info = string.gsub(hero.Info, " · ", "\n")
	shopCard("hero", key, hero, i, hero.Color, nil, hero.Name, info, "MYTHISCH")
	local _, b = heroRow(mythicContent, i, hero.Color, nil, key, hero.Name, "Mythisch", hero.Info)
	addShopButton("hero", key, b)
end
footer("hero", "Helden: chierit (CC BY 4.0, angepasst) · Klassen, Monster: LuizMelo (CC0)") -- Namensnennung ist Pflicht
for i, key in ipairs(Config.PassOrder) do
	local pass = Config.Passes[key]
	shopCard("pass", key, pass, i, LINE, "Pass" .. key, pass.Name, pass.Info, "FÜR IMMER")
end
footer("pass", "Einmal kaufen, für immer behalten")
for i, pack in ipairs(Config.GemPacks) do
	shopCard("gems", i, pack, i, i == #Config.GemPacks and GOLD or LINE, "Pack" .. i, pack.Name,
		pack.Gems .. " Edelsteine", i == #Config.GemPacks and "BESTER WERT" or nil)
end
button({ -- Chancen müssen vor dem Kauf sichtbar sein
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, 2),
	Size = UDim2.fromOffset(330, 22),
	Parent = shopPages.gems,
}, "Beschwörungs-Chancen anzeigen", BLUE, function()
	openPanel("Summon")
end)

button({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -4, 0.5, 0),
	Size = UDim2.fromOffset(26, 24),
	Parent = currency,
}, "+", GREEN, function()
	selectShopTab("gems")
	if not panels.Shop.Visible then
		openPanel("Shop")
	end
end)

local function refreshShop()
	for _, entry in ipairs(shopEntries) do
		local b, price = entry.Buy, prices[entry.Kind .. entry.Key]
		if entry.Kind == "hero" and state.Heroes[entry.Key] then
			local on = state.Hero == entry.Key
			b.SetText(on and "Ablegen" or "Anlegen")
			b.SetColor(on and RED or BLUE)
		elseif entry.Kind == "pass" and state.Passes[entry.Key] then
			b.SetText("✔ Aktiv")
			b.SetColor(GRAY)
		elseif (entry.Kind == "gems" or (entry.Kind == "pass" and entry.Key == "Gems")) and not state.GemsForSale then
			b.SetText("Hier gesperrt")
			b.SetColor(GRAY)
		else
			b.SetText(price or "Bald")
			b.SetColor(price and GREEN or GRAY)
		end
	end
end

---------------------------------------------------------------------
-- Beschwören
---------------------------------------------------------------------
local summonPanel = makePanel("Summon", "Beschwören", 720, 430)
local totalWeight = 0
for _, r in pairs(Config.Rarities) do
	totalWeight += r.Weight
end
for i, name in ipairs(Config.RarityOrder) do
	local r = Config.Rarities[name]
	local chip = box({
		Position = UDim2.new((i - 1) / 6, i == 1 and 14 or 6, 0, 30),
		Size = UDim2.new(1 / 6, (i == 1 or i == 6) and -20 or -12, 0, 40),
		BackgroundColor3 = DARK,
		Parent = summonPanel,
	}, r.Color)
	label({ Position = UDim2.fromOffset(4, 6), Size = UDim2.new(1, -8, 0, 11), Text = r.Name, TextColor3 = r.Color, Parent = chip })
	label({
		Position = UDim2.fromOffset(4, 22),
		Size = UDim2.new(1, -8, 0, 12),
		Text = string.format("%g%%", r.Weight / totalWeight * 100),
		Parent = chip,
	})
end
local summonResults = make("Frame", {
	Position = UDim2.fromOffset(14, 82),
	Size = UDim2.new(1, -28, 1, -154),
	BackgroundTransparency = 1,
	Parent = summonPanel,
}, {
	make("UIGridLayout", { CellSize = UDim2.new(0.2, -8, 0.5, -6), CellPadding = UDim2.fromOffset(10, 12) }),
})

local function weaponCard(id, order)
	local w = Config.Weapons[id]
	local r = Config.Rarities[w.Rarity]
	local card = box({
		LayoutOrder = order,
		BackgroundColor3 = r.Color:Lerp(DARK, 0.7),
		Visible = false,
		Parent = summonResults,
	}, r.Color, 3)
	icon({ Position = UDim2.fromScale(0, 0.06), Size = UDim2.fromScale(1, 0.46), Parent = card }, id)
	label({ Position = UDim2.new(0, 4, 0.54, 0), Size = UDim2.new(1, -8, 0.24, 0), Text = w.Name, TextWrapped = true, Parent = card })
	label({ Position = UDim2.new(0, 4, 0.82, 0), Size = UDim2.new(1, -8, 0.12, 0), Text = r.Name, TextColor3 = r.Color, Parent = card })
	return card
end

local function doSummon(count)
	local results, err = Remotes.Summon:InvokeServer(count)
	if not results then
		if err then -- ohne Text: nur zu schnell geklickt
			Hud.Notify(err, "bad")
		end
		return
	end
	for _, c in ipairs(summonResults:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i, id in ipairs(results) do
		local card = weaponCard(id, i)
		task.delay(i * 0.07, function()
			card.Visible = true
		end)
		local rarity = Config.Weapons[id].Rarity
		if rarity == "Legendary" or rarity == "Mythic" then
			Hud.Notify("WOW! " .. Config.Rarities[rarity].Name .. ": " .. Config.Weapons[id].Name .. "!", "awaken")
		end
	end
end
for i, e in ipairs({ { 1, Config.SummonCost1, BLUE }, { 10, Config.SummonCost10, YELLOW } }) do
	button({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new((i - 1) / 2, i == 1 and 14 or 6, 1, -14),
		Size = UDim2.new(0.5, -20, 0, 48),
		Parent = summonPanel,
	}, e[1] .. "x für " .. e[2] .. " Edelsteine", e[3], function()
		doSummon(e[1])
	end)
end

---------------------------------------------------------------------
-- Waffen: Raster links, Werte und Buffs der gewählten Waffe rechts
---------------------------------------------------------------------
local weaponPanel = makePanel("Weapons", "Waffen", 740, 420)
local weaponSummary = leftLabel({
	Position = UDim2.fromOffset(16, 28),
	Size = UDim2.new(0.56, -20, 0, 13),
	Text = "",
	TextColor3 = TITLE,
	Parent = weaponPanel,
})
local weaponGrid = scroller({
	Position = UDim2.fromOffset(12, 50),
	Size = UDim2.new(0.56, -16, 1, -62),
	Parent = weaponPanel,
}, make("UIGridLayout", { CellSize = UDim2.fromOffset(84, 84), CellPadding = UDim2.fromOffset(10, 10) }))
local weaponDetail = box({
	Position = UDim2.new(0.56, 6, 0, 30),
	Size = UDim2.new(0.44, -20, 1, -44),
	Parent = weaponPanel,
}, LINE, 3)
local detailFrame = make("Frame", {
	Position = UDim2.fromOffset(10, 10),
	Size = UDim2.fromOffset(74, 74),
	BackgroundColor3 = DARK,
	Parent = weaponDetail,
})
local detailStroke = stroke(BLACK, 3)
detailStroke.Parent = detailFrame
local detailIcon = icon({ Size = UDim2.fromScale(1, 1), Parent = detailFrame })
local detailName = leftLabel({
	Position = UDim2.fromOffset(96, 12),
	Size = UDim2.new(1, -106, 0, 32),
	Text = "",
	TextWrapped = true,
	Parent = weaponDetail,
})
local detailRarity = leftLabel({
	Position = UDim2.fromOffset(96, 58),
	Size = UDim2.new(1, -106, 0, 12),
	Text = "",
	Parent = weaponDetail,
})
local detailLines = {}
for i = 1, 7 do
	detailLines[i] = leftLabel({
		Position = UDim2.fromOffset(12, 76 + i * 20),
		Size = UDim2.new(1, -24, 0, 12),
		Text = "",
		Parent = weaponDetail,
	})
end
local detailPassive = leftLabel({
	Position = UDim2.fromOffset(12, 240),
	Size = UDim2.new(1, -24, 0, 13),
	Text = "",
	TextColor3 = ORANGE,
	Parent = weaponDetail,
})
local detailPassiveInfo = leftLabel({
	Position = UDim2.fromOffset(12, 260),
	Size = UDim2.new(1, -24, 0, 42),
	Text = "",
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Parent = weaponDetail,
})
local selectedWeapon = nil
local equipButton = button({
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 12, 1, -12),
	Size = UDim2.new(1, -24, 0, 46),
	Parent = weaponDetail,
}, "", BLUE, function()
	if selectedWeapon then
		Remotes.Equip:FireServer(selectedWeapon)
	end
end)

local rarityRank = {}
for i, name in ipairs(Config.RarityOrder) do
	rarityRank[name] = i
end
local sortedWeaponIds = {}
for id in pairs(Config.Weapons) do
	table.insert(sortedWeaponIds, id)
end
table.sort(sortedWeaponIds, function(a, b)
	local wa, wb = Config.Weapons[a], Config.Weapons[b]
	if wa.Rarity ~= wb.Rarity then
		return rarityRank[wa.Rarity] > rarityRank[wb.Rarity]
	end
	return wa.Equip > wb.Equip
end)

local function passiveText(passive)
	if passive.Type == "Heal" then
		return "Jeder Grundangriff heilt " .. passive.Value .. "% deiner Leben"
	end
	return passive.Chance .. "% Chance pro Angriff: trifft alle Gegner in der Nähe mit ATK x" .. passive.Value
end

local weaponCells = {}
local function refreshWeapons()
	local d = state.Data
	weaponSummary.Text = "Besitz gesamt: ATK +" .. NumberFormat.Percent(state.Stats.OwnBonus)
	selectedWeapon = selectedWeapon or d.Equipped
	for id, cell in pairs(weaponCells) do
		local copies = d.Weapons[id] or 0
		cell.Icon.ImageTransparency = copies > 0 and 0 or 0.75
		cell.Level.Text = copies > 0 and "+" .. copies or ""
		cell.Check.Visible = d.Equipped == id
		cell.Stroke.Color = id == selectedWeapon and WHITE or cell.Color
	end

	local w = Config.Weapons[selectedWeapon]
	local r = Config.Rarities[w.Rarity]
	local copies = d.Weapons[selectedWeapon] or 0
	local mult = Config.WeaponMult(math.max(copies, 1))
	SpriteData.SetIcon(detailIcon, selectedWeapon)
	detailStroke.Color = r.Color
	detailName.Text = w.Name
	detailName.TextColor3 = r.Color
	detailRarity.Text = r.Name .. (copies > 0 and "  Lv. " .. copies or "")
	local lines = {
		"+" .. NumberFormat.Percent(w.Equip * mult) .. " ATK",
		"+" .. NumberFormat.Percent(w.Own * mult) .. " ATK durch Besitz",
	}
	for _, key in ipairs(Config.BuffOrder) do
		if w.Buffs[key] then
			table.insert(lines, "+" .. w.Buffs[key] .. "% " .. Config.BuffNames[key])
		end
	end
	for i, l in ipairs(detailLines) do
		l.Text = lines[i] or ""
		l.TextColor3 = i > 2 and Color3.fromRGB(130, 240, 150) or WHITE
	end
	detailPassive.Text = w.Passive and "PASSIV: " .. w.Passive.Name or ""
	detailPassiveInfo.Text = w.Passive and passiveText(w.Passive) or ""
	local equipped = d.Equipped == selectedWeapon
	equipButton.SetText(copies == 0 and "Noch nicht im Besitz" or equipped and "Angelegt" or "Anlegen")
	equipButton.SetColor((copies == 0 or equipped) and GRAY or BLUE)
end

for i, id in ipairs(sortedWeaponIds) do
	local color = Config.Rarities[Config.Weapons[id].Rarity].Color
	local cell = make("TextButton", {
		LayoutOrder = i,
		Text = "",
		BackgroundColor3 = color:Lerp(DARK, 0.75),
		Parent = weaponGrid,
	})
	local cellStroke = stroke(color, 3)
	cellStroke.Parent = cell
	local image = icon({ Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -16), Parent = cell }, id)
	local level = label({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -5),
		Size = UDim2.fromOffset(60, 12),
		Text = "",
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = cell,
	})
	local check = label({
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.fromOffset(18, 18),
		Text = "✔",
		TextColor3 = Color3.fromRGB(110, 255, 130),
		Visible = false,
		Parent = cell,
	})
	cell.MouseButton1Click:Connect(function()
		selectedWeapon = id
		refreshWeapons()
	end)
	weaponCells[id] = { Icon = image, Level = level, Check = check, Stroke = cellStroke, Color = color }
end

---------------------------------------------------------------------
-- Missionen
---------------------------------------------------------------------
local missionPanel = makePanel("Missions", "Missionen", 720, 430)
local missionTime = label({
	Position = UDim2.fromOffset(14, 26),
	Size = UDim2.new(1, -28, 0, 12),
	Text = "",
	TextColor3 = TITLE,
	Parent = missionPanel,
})
local RANK_COLORS = {
	Einfach = Color3.fromRGB(120, 230, 210),
	Mittel = Color3.fromRGB(170, 170, 255),
	Schwer = Color3.fromRGB(255, 130, 140),
	Bonus = TITLE,
}
local missionRows = {}
local function missionRow(index, key, picture, name, rank, goal, gems)
	local row = box({
		Position = UDim2.fromOffset(16, 46 + (#missionRows) * 62),
		Size = UDim2.new(1, -32, 0, 54),
		BackgroundColor3 = key == "Bonus" and Color3.fromRGB(96, 44, 70) or ROW,
		Parent = missionPanel,
	}, Color3.fromRGB(190, 140, 60))
	icon({ Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(40, 40), Parent = row }, picture)
	leftLabel({ Position = UDim2.fromOffset(58, 9), Size = UDim2.fromOffset(230, 15), Text = name, Parent = row })
	leftLabel({ Position = UDim2.fromOffset(58, 33), Size = UDim2.fromOffset(230, 11), Text = rank, TextColor3 = RANK_COLORS[rank], Parent = row })
	local fill, text = bar({ Position = UDim2.fromOffset(300, 18), Size = UDim2.fromOffset(150, 18), Parent = row }, Color3.fromRGB(80, 200, 160))
	icon({ Position = UDim2.fromOffset(464, 14), Size = UDim2.fromOffset(26, 26), Parent = row }, "Gem")
	leftLabel({ Position = UDim2.fromOffset(494, 19), Size = UDim2.fromOffset(56, 16), Text = "+" .. gems, TextColor3 = TITLE, Parent = row })
	local b = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(124, 40),
		Parent = row,
	}, "", BLUE, function()
		Remotes.Mission:FireServer(index)
	end)
	table.insert(missionRows, { Key = key, Goal = goal, Fill = fill, Text = text, Button = b })
end
for i, m in ipairs(Config.Missions) do
	missionRow(i, m.Key, m.Icon, m.Name, m.Rank, m.Goal, m.Gems)
end
missionRow("Bonus", "Bonus", "Shop", "Alle einsammeln", "Bonus", #Config.Missions, Config.MissionBonus)

local function refreshMissions()
	local m = state.Data.Missions
	local claimed, ready = 0, false
	for _, mission in ipairs(Config.Missions) do
		claimed += m.Claimed[mission.Key] and 1 or 0
	end
	for _, row in ipairs(missionRows) do
		local value = math.min(row.Key == "Bonus" and claimed or m.Progress[row.Key] or 0, row.Goal)
		row.Fill.Size = UDim2.fromScale(value / row.Goal, 1)
		row.Text.Text = value .. " / " .. row.Goal
		if m.Claimed[row.Key] then
			row.Button.SetText("✔ Erledigt")
			row.Button.SetColor(GRAY)
		elseif value >= row.Goal then
			ready = true
			row.Button.SetText("Einsammeln")
			row.Button.SetColor(GREEN)
		else
			row.Button.SetText("Offen")
			row.Button.SetColor(GRAY)
		end
	end
	tiles.Missions.Dot.Visible = ready
	local left = 86400 - os.time() % 86400
	missionTime.Text = string.format("Neue Missionen in %d Std. %02d Min.", math.floor(left / 3600), math.floor(left / 60) % 60)
end

---------------------------------------------------------------------
-- Rechts: Spieler auf diesem Server
---------------------------------------------------------------------
local playersButton = button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 54),
	Size = UDim2.fromOffset(170, 32),
	Parent = root,
}, "Spieler", PURPLE)
playersButton.Label.Position = UDim2.new(0.5, 0, 0.5, -2)
playersButton.Label.Size = UDim2.new(1, -80, 0, 13)
icon({ Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(26, 26), Parent = playersButton.Button }, "Players")
local countBox = box({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -6, 0.5, -2),
	Size = UDim2.fromOffset(32, 20),
	BackgroundColor3 = YELLOW,
	Parent = playersButton.Button,
})
local countLabel = label({ Position = UDim2.fromOffset(3, 4), Size = UDim2.new(1, -6, 1, -7), Text = "1", Parent = countBox })
local function updateCount()
	countLabel.Text = tostring(#Players:GetPlayers())
end
Players.PlayerAdded:Connect(updateCount)
Players.PlayerRemoving:Connect(function()
	task.defer(updateCount)
end)
updateCount()

local playersPanel = make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 94),
	Size = UDim2.new(0, 330, 1, -210),
	BackgroundColor3 = BG,
	Active = true,
	Visible = false,
	ZIndex = 8,
	Parent = root,
}, { stroke(GOLD, 4) })
local playersTitle = leftLabel({
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.new(1, -60, 0, 14),
	Text = "Auf diesem Server",
	TextColor3 = TITLE,
	Parent = playersPanel,
})
local playersList = scroller({
	Position = UDim2.fromOffset(10, 38),
	Size = UDim2.new(1, -16, 1, -48),
	Parent = playersPanel,
}, list(8))
button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(30, 30),
	ZIndex = 3,
	Parent = playersPanel,
}, "X", RED, function()
	playersPanel.Visible = false
end)
playersButton.Button.MouseButton1Click:Connect(function()
	playersPanel.Visible = not playersPanel.Visible
end)

local VIP_COLORS = { ORANGE, Color3.fromRGB(110, 200, 255), Color3.fromRGB(255, 90, 200) }
local function showPlayers(result)
	for _, c in ipairs(playersList:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	playersTitle.Text = "Auf diesem Server (" .. #result .. ")"
	for i, entry in ipairs(result) do
		local vip = VIP_COLORS[entry.Vip]
		local row = box({
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundColor3 = vip and vip:Lerp(DARK, 0.75) or ROW,
			Parent = playersList,
		}, vip or (entry.Me and GOLD or BLACK), vip and 3 or 2)
		local frame = make("Frame", {
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.fromOffset(50, 50),
			BackgroundColor3 = DARK,
			Parent = row,
		}, { stroke(BLACK, 2) })
		portrait({ Size = UDim2.fromScale(1, 1), Parent = frame }, entry.Class, entry.Hero)
		local right = vip and -132 or -72
		leftLabel({ Position = UDim2.fromOffset(66, 11), Size = UDim2.new(1, right, 0, 14), Text = entry.Name, Parent = row })
		leftLabel({
			Position = UDim2.fromOffset(66, 38),
			Size = UDim2.new(1, right, 0, 12),
			Text = "Lv. " .. entry.Level .. "  Macht " .. short(entry.Power),
			TextColor3 = MUTED,
			Parent = row,
		})
		if vip then
			icon({ Position = UDim2.new(1, -52, 0, 4), Size = UDim2.fromOffset(40, 34), Parent = row }, "Vip")
			label({ Position = UDim2.new(1, -60, 0, 41), Size = UDim2.fromOffset(56, 14), Text = "VIP " .. entry.Vip, TextColor3 = vip:Lerp(WHITE, 0.4), Parent = row })
		end
	end
end

---------------------------------------------------------------------
-- Rangliste
---------------------------------------------------------------------
local rankingPanel = makePanel("Ranking", "Rangliste")
local rankingInfo = label({
	Position = UDim2.fromOffset(14, 28),
	Size = UDim2.new(1, -28, 0, 14),
	Text = "Lädt ...",
	TextColor3 = TITLE,
	Parent = rankingPanel,
})
local rankingContent = scroller({
	Position = UDim2.fromOffset(12, 50),
	Size = UDim2.new(1, -24, 1, -62),
	Parent = rankingPanel,
}, list(7))
local MEDALS = { "🥇", "🥈", "🥉" }

local function showRanking(result)
	for _, c in ipairs(rankingContent:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	rankingInfo.Text = result.Place and ("Dein Platz: " .. result.Place)
		or ("Du bist noch nicht in den Top " .. result.Size)
	for i, entry in ipairs(result.Top) do
		local row = box({
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = entry.Me and Color3.fromRGB(86, 66, 170) or ROW,
			Parent = rankingContent,
		}, entry.Me and GOLD or BLACK)
		for _, column in ipairs({
			{ 0.01, 0.1, MEDALS[i] or (i .. "."), Enum.TextXAlignment.Center },
			{ 0.13, 0.44, entry.Name, Enum.TextXAlignment.Left },
			{ 0.59, 0.22, "Stage " .. Config.StageLabel(entry.Stage), Enum.TextXAlignment.Left },
			{ 0.83, 0.15, "Lv. " .. entry.Level, Enum.TextXAlignment.Right },
		}) do
			label({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(column[1], 0.5),
				Size = UDim2.new(column[2], 0, 0, MEDALS[i] == column[3] and 24 or 14),
				Text = column[3],
				TextXAlignment = column[4],
				Parent = row,
			})
		end
	end
end

-- beim Öffnen laden und offen regelmäßig auffrischen
local function keepLoading(panel, remote, seconds, show)
	local current = 0 -- beendet alte Schleifen, wenn das Fenster neu geöffnet wird
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		current += 1
		local round = current
		while panel.Visible and round == current do
			local ok, result = pcall(function()
				return remote:InvokeServer()
			end)
			if ok and result and round == current then
				show(result)
			end
			task.wait(seconds)
		end
	end)
end
keepLoading(rankingPanel, Remotes.Ranking, 10, showRanking)
keepLoading(playersPanel, Remotes.Players, 5, showPlayers)

---------------------------------------------------------------------
-- Willkommen zurück (Offline-Belohnung)
---------------------------------------------------------------------
local offlineDone = false
local offlinePanel
local function collectOffline()
	offlineDone = true
	offlinePanel.Visible = false
	dim.Visible = false
	Remotes.Collect:FireServer()
end
offlinePanel = makeWindow("Willkommen zurück!", 480, 300, collectOffline)
local offlineText = label({
	Position = UDim2.fromOffset(24, 38),
	Size = UDim2.new(1, -48, 0, 44),
	Text = "",
	TextWrapped = true,
	Parent = offlinePanel,
})
local offlineGold = label({
	Position = UDim2.fromOffset(24, 100),
	Size = UDim2.new(1, -48, 0, 40),
	Text = "",
	TextColor3 = TITLE,
	Parent = offlinePanel,
})
local offlineInfo = label({
	Position = UDim2.fromOffset(24, 158),
	Size = UDim2.new(1, -48, 0, 40),
	Text = "",
	TextWrapped = true,
	TextColor3 = MUTED,
	Parent = offlinePanel,
})
button({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.fromOffset(220, 54),
	Parent = offlinePanel,
}, "🎁 Sammeln", GREEN, collectOffline)

local function refreshOffline()
	local offline = state.Offline
	if offlineDone or not offline or offlinePanel.Visible then
		return
	end
	openPanel(nil)
	local minutes = math.floor(offline.Seconds / 60)
	offlineText.Text = string.format("Während du weg warst, hat dein Held %d Std. %02d Min. weitergekämpft",
		math.floor(minutes / 60), minutes % 60)
	offlineGold.Text = "💰 +" .. short(offline.Gold)
	offlineInfo.Text = string.format("%s Gold pro Stunde, bis zu %d Stunden. Höhere Stages bringen mehr!",
		short(offline.PerHour), Config.OfflineMaxSeconds / 3600)
	offlinePanel.Visible = true
	dim.Visible = true
end

---------------------------------------------------------------------
-- Benachrichtigungen (große Schrift in der Mitte)
---------------------------------------------------------------------
local notifyHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	Position = UDim2.new(0.5, 0, 0, 124),
	Size = UDim2.new(0.62, 0, 0, 200),
	ZIndex = 20, -- vor den Menüs
	Parent = root,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local NOTIFY_COLORS = {
	info = WHITE,
	win = Color3.fromRGB(120, 255, 140),
	good = Color3.fromRGB(120, 255, 140),
	bad = Color3.fromRGB(255, 110, 110),
	boss = Color3.fromRGB(255, 60, 60),
	level = Color3.fromRGB(255, 220, 80),
	awaken = Color3.fromRGB(255, 170, 255),
}

-- Kampf-Meldungen stören nicht, solange ein Fenster offen ist
local FIGHT_KINDS = { boss = true, level = true, win = true }

function Hud.Notify(text, kind)
	if FIGHT_KINDS[kind] and dim.Visible then
		return
	end
	local big = kind == "boss" or kind == "awaken"
	local l = label({
		Size = UDim2.new(1, 0, 0, big and 30 or 18),
		Text = text,
		TextColor3 = NOTIFY_COLORS[kind] or NOTIFY_COLORS.info,
		Parent = notifyHolder,
	})
	task.delay(big and 2.5 or 1.8, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(l:FindFirstChildOfClass("UIStroke"), TweenInfo.new(0.4), { Transparency = 1 }):Play()
		task.wait(0.45)
		l:Destroy()
	end)
end

---------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------
local function refreshClasses(d)
	local ready = false
	for i, row in ipairs(classRows) do
		local class, b = Config.Classes[i], row.Button
		row.Fill.Size = UDim2.fromScale(math.min(d.Level / class.Level, 1), 1)
		row.Text.Text = "Lv. " .. math.min(d.Level, class.Level) .. " / " .. class.Level
		if i <= d.Class then
			b.SetText(i == d.Class and "Aktuell" or "✔")
			b.SetColor(GRAY)
		elseif i == d.Class + 1 then
			local ok = d.Level >= class.Level and d.Gold >= class.Cost
			ready = ok
			b.SetText(ok and "Aufsteigen" or "💰 " .. short(class.Cost))
			b.SetColor(ok and GREEN or GRAY)
		else
			b.SetText("🔒 " .. short(class.Cost))
			b.SetColor(GRAY)
		end
	end
	tiles.Heroes.Dot.Visible = ready
end

local function refresh()
	local d, s = state.Data, state.Stats
	local class = Config.Classes[d.Class]
	local hero = Config.Heroes[state.Hero or ""]

	goldLabel.Text = short(d.Gold)
	gemLabel.Text = short(d.Gems)

	stageLabel.Text = "Stage " .. Config.StageLabel(d.Stage) .. " · " .. Config.Themes[Config.ThemeIndex(d.Stage)].Name
	bestLabel.Text = "BESTE " .. Config.StageLabel(d.MaxStage)
	powerLabel.Text = "MACHT " .. short(s.Power)
	if state.BossActive then
		progressFill.BackgroundColor3 = RED
		progressFill.Size = UDim2.fromScale(state.BossTimeLeft / Config.BossTime, 1)
		progressText.Text = string.format("BOSS %.1fs", state.BossTimeLeft)
	else
		progressFill.BackgroundColor3 = GREEN
		progressFill.Size = UDim2.fromScale(math.min(state.Kills / Config.KillsPerStage, 1), 1)
		progressText.Text = "BOSS IN " .. math.max(Config.KillsPerStage - state.Kills, 0)
	end

	-- Heldenkarte
	setPortrait(heroImage, d.Class, state.Hero)
	heroName.Text = hero and hero.Name or class.Name
	heroName.TextColor3 = hero and hero.Color:Lerp(WHITE, 0.4) or WHITE
	heroStroke.Color = hero and hero.Color or LINE
	heroLevel.Text = "Lv. " .. d.Level
	heroVip.Text = state.Vip > 0 and "VIP " .. state.Vip or ""
	hpFill.Size = UDim2.fromScale(math.clamp(state.HeroHp / s.MaxHp, 0, 1), 1)
	hpText.Text = short(state.HeroHp) .. " / " .. short(s.MaxHp)
	local expPct = math.clamp(d.Exp / state.ExpNeeded, 0, 1)
	expFill.Size = UDim2.fromScale(expPct, 1)
	expText.Text = string.format("EXP %.1f%%", expPct * 100)

	for _, slot in pairs(skillSlots) do
		slot.Lock.Visible = d.Class < slot.ClassIndex
		slot.Icon.ImageTransparency = d.Class < slot.ClassIndex and 0.7 or 0
	end
	tiles.Summon.Dot.Visible = d.Gems >= Config.SummonCost10

	-- Upgrades
	local values = {
		Atk = "ATK " .. short(s.Atk),
		Hp = "HP " .. short(s.MaxHp),
		CritChance = string.format("%.1f%%", s.CritChance * 100),
		CritDmg = string.format("%d%%", math.floor(s.CritDmg * 100)),
		AtkSpeed = string.format("%.2f Angriffe/s", 1 / s.AtkInterval),
	}
	for stat, row in pairs(upgradeRows) do
		local lvl = d.Upgrades[stat] or 0
		row.Value.Text = "Lv. " .. lvl .. "   " .. values[stat]
		if lvl >= Config.Upgrades[stat].Max then
			row.Buy.SetText("MAX")
			row.Buy.SetColor(GRAY)
		else
			local cost = Config.UpgradeCost(stat, lvl)
			row.Buy.SetText("💰 " .. short(cost))
			row.Buy.SetColor(d.Gold >= cost and GREEN or GRAY)
		end
	end

	refreshWeapons()
	refreshMissions()
	refreshClasses(d)
	refreshShop()
	refreshOffline()
end

function Hud.SetState(newState)
	state = newState
	refresh()
end

function Hud.GetState()
	return state
end

function Hud.SkillUsed(skillId, cooldown)
	skillCooldownEnd[skillId] = os.clock() + cooldown
	skillCooldownLen[skillId] = cooldown
end

function Hud.Start()
	gui.Parent = player:WaitForChild("PlayerGui")
	rescale()
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for skillId, slot in pairs(skillSlots) do
			local endTime = skillCooldownEnd[skillId]
			local left = endTime and math.max(endTime - now, 0) / skillCooldownLen[skillId] or 0
			slot.Cooldown.Size = UDim2.fromScale(1, left)
		end
	end)
end

return Hud
