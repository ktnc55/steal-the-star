--!nocheck
-- Komplette Benutzeroberfläche, per Code gebaut (keine Assets nötig).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local NumberFormat = require(Shared:WaitForChild("NumberFormat"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local short = NumberFormat.Short

local Hud = {}

local state = nil -- letzter Zustand vom Server
local skillCooldownEnd = {} -- [skillId] = os.clock() Ende
local skillCooldownLen = {}

---------------------------------------------------------------------
-- Hilfsfunktionen
---------------------------------------------------------------------
local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(20, 22, 40)
local PANEL = Color3.fromRGB(28, 32, 60)
local ACCENT = Color3.fromRGB(80, 200, 255)

local function make(class, props, children)
	local inst = Instance.new(class)
	if class == "UIListLayout" then
		inst.SortOrder = Enum.SortOrder.LayoutOrder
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

local function corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function stroke(color, thickness)
	return make("UIStroke", {
		Color = color or Color3.fromRGB(0, 0, 0),
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextScaled = props.TextScaled ~= false
	local l = make("TextLabel", props)
	make("UIStroke", { Thickness = 1.5, Color = Color3.new(0, 0, 0), Parent = l })
	return l
end

local function button(props)
	props.Font = props.Font or FONT
	props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
	props.TextScaled = true
	props.AutoButtonColor = true
	props.BackgroundColor3 = props.BackgroundColor3 or ACCENT
	local b = make("TextButton", props, { corner(8), stroke(Color3.fromRGB(0, 0, 0), 2) })
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		PaddingTop = UDim.new(0, 3),
		PaddingBottom = UDim.new(0, 3),
		Parent = b,
	})
	return b
end

local function bar(parent, props, color)
	local bg = make("Frame", {
		BackgroundColor3 = Color3.fromRGB(15, 15, 25),
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner(6), stroke(Color3.new(0, 0, 0), 2) })
	for k, v in pairs(props) do
		bg[k] = v
	end
	local fill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Parent = bg,
	}, { corner(6) })
	local text = label({
		Size = UDim2.fromScale(1, 1),
		ZIndex = 3,
		Text = "",
		Parent = bg,
	})
	return bg, fill, text
end

---------------------------------------------------------------------
-- Aufbau
---------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "HunterHud",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- Oben links: Gold / Edelsteine
local currency = make("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 12, 0, 46),
	Size = UDim2.new(0.28, 0, 0, 64),
	Parent = gui,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 4) }),
})
local goldLabel = label({
	Size = UDim2.new(1, 0, 0, 30),
	Text = "💰 0",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(255, 220, 80),
	Parent = currency,
})
local gemLabel = label({
	Size = UDim2.new(1, 0, 0, 26),
	Text = "💎 0",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(120, 220, 255),
	Parent = currency,
})

-- Oben Mitte: Stage + Fortschritt
local stageLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 44),
	Size = UDim2.new(0.4, 0, 0, 30),
	Text = "Stage 1-1",
	Parent = gui,
})
local _, progressFill, progressText = bar(gui, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 78),
	Size = UDim2.new(0.34, 0, 0, 20),
}, Color3.fromRGB(90, 220, 120))

-- Unten links: Level, EXP, HP
local heroBox = make("Frame", {
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.25,
	Position = UDim2.new(0, 10, 1, -96),
	Size = UDim2.new(0.27, 0, 0, 86),
	Parent = gui,
}, { corner(10), stroke(ACCENT, 2) })
local classLabel = label({
	Position = UDim2.new(0, 8, 0, 4),
	Size = UDim2.new(1, -16, 0, 22),
	Text = "Lv. 1  Novize-Jäger",
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = heroBox,
})
local _, hpFill, hpText = bar(heroBox, {
	Position = UDim2.new(0, 8, 0, 30),
	Size = UDim2.new(1, -16, 0, 22),
}, Color3.fromRGB(230, 60, 70))
local _, expFill, expText = bar(heroBox, {
	Position = UDim2.new(0, 8, 0, 58),
	Size = UDim2.new(1, -16, 0, 18),
}, Color3.fromRGB(255, 200, 60))

-- Unten Mitte: Skill-Leiste
local skillBar = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundTransparency = 1,
	Position = UDim2.new(0.57, 0, 1, -12),
	Size = UDim2.new(0.38, 0, 0, 58),
	Parent = gui,
}, {
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	}),
})
local skillSlots = {}
for i, cls in ipairs(Config.Classes) do
	local skill = Config.Skills[cls.Skill]
	local slot = make("Frame", {
		Name = cls.Skill,
		LayoutOrder = i,
		BackgroundColor3 = DARK,
		Size = UDim2.fromOffset(52, 52),
		Parent = skillBar,
	}, { corner(10), stroke(skill.Color, 2) })
	local icon = label({
		Size = UDim2.fromScale(1, 1),
		Text = skill.Icon,
		Parent = slot,
	})
	local cd = make("Frame", {
		Name = "Cooldown",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = slot,
	}, { corner(10) })
	local lock = label({
		Size = UDim2.fromScale(1, 1),
		Text = "🔒",
		ZIndex = 5,
		Parent = slot,
	})
	skillSlots[cls.Skill] = { Frame = slot, Icon = icon, Cooldown = cd, Lock = lock, ClassIndex = i }
end

-- Rechts: Menü-Knöpfe
local menu = make("Frame", {
	AnchorPoint = Vector2.new(1, 0.5),
	BackgroundTransparency = 1,
	Position = UDim2.new(1, -10, 0.5, 0),
	Size = UDim2.new(0, 130, 0, 300),
	Parent = gui,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Center }),
})

local panels = {}
local function openPanel(name)
	for n, p in pairs(panels) do
		p.Visible = (n == name) and not p.Visible
	end
end

local menuButtons = {}
for i, entry in ipairs({
	{ "Upgrade", "⬆ Upgrade", Color3.fromRGB(80, 200, 120) },
	{ "Summon", "✨ Beschwören", Color3.fromRGB(190, 90, 255) },
	{ "Weapons", "🗡 Waffen", Color3.fromRGB(255, 170, 50) },
	{ "Class", "👑 Klasse", Color3.fromRGB(255, 80, 100) },
}) do
	local b = button({
		LayoutOrder = i,
		Size = UDim2.new(1, 0, 0, 46),
		Text = entry[2],
		BackgroundColor3 = entry[3],
		Parent = menu,
	})
	b.MouseButton1Click:Connect(function()
		openPanel(entry[1])
	end)
	menuButtons[entry[1]] = b
end

local autoOn = true
local autoButton = button({
	LayoutOrder = 10,
	Size = UDim2.new(1, 0, 0, 40),
	Text = "AUTO: AN",
	BackgroundColor3 = Color3.fromRGB(60, 160, 255),
	Parent = menu,
})
autoButton.MouseButton1Click:Connect(function()
	autoOn = not autoOn
	autoButton.Text = autoOn and "AUTO: AN" or "AUTO: AUS"
	autoButton.BackgroundColor3 = autoOn and Color3.fromRGB(60, 160, 255) or Color3.fromRGB(90, 90, 110)
end)

function Hud.IsAuto()
	return autoOn
end

---------------------------------------------------------------------
-- Panels
---------------------------------------------------------------------
local function makePanel(name, title)
	local p = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.47, 0.52),
		Size = UDim2.fromScale(0.5, 0.62),
		BackgroundColor3 = PANEL,
		Visible = false,
		ZIndex = 10,
		Parent = gui,
	}, { corner(14), stroke(ACCENT, 3), make("UISizeConstraint", { MaxSize = Vector2.new(620, 520) }) })
	label({
		Position = UDim2.new(0, 14, 0, 8),
		Size = UDim2.new(1, -70, 0, 34),
		Text = title,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 11,
		Parent = p,
	})
	local close = button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(36, 36),
		Text = "X",
		BackgroundColor3 = Color3.fromRGB(220, 60, 60),
		ZIndex = 11,
		Parent = p,
	})
	close.MouseButton1Click:Connect(function()
		p.Visible = false
	end)
	local content = make("ScrollingFrame", {
		Name = "Content",
		Position = UDim2.new(0, 10, 0, 52),
		Size = UDim2.new(1, -20, 1, -62),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ZIndex = 11,
		Parent = p,
	})
	panels[name] = p
	return p, content
end

-- Upgrade-Panel
local _, upgradeContent = makePanel("Upgrade", "⬆ Upgrades (Gold)")
make("UIListLayout", { Padding = UDim.new(0, 6), Parent = upgradeContent })
local upgradeRows = {}
for i, stat in ipairs(Config.UpgradeOrder) do
	local u = Config.Upgrades[stat]
	local row = make("Frame", {
		LayoutOrder = i,
		Size = UDim2.new(1, -8, 0, 58),
		BackgroundColor3 = DARK,
		ZIndex = 12,
		Parent = upgradeContent,
	}, { corner(10) })
	local title = label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(0.6, 0, 0, 26),
		Text = u.Icon .. " " .. u.Name,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = row,
	})
	local value = label({
		Position = UDim2.new(0, 10, 0, 32),
		Size = UDim2.new(0.6, 0, 0, 20),
		Text = "",
		TextColor3 = Color3.fromRGB(180, 220, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0.34, 0, 0, 44),
		Text = "",
		BackgroundColor3 = Color3.fromRGB(80, 200, 120),
		ZIndex = 13,
		Parent = row,
	})
	-- gedrückt halten = mehrfach kaufen
	local holding = false
	buy.MouseButton1Down:Connect(function()
		holding = true
		Remotes.Upgrade:FireServer(stat)
		task.delay(0.35, function()
			while holding do
				Remotes.Upgrade:FireServer(stat)
				task.wait(0.08)
			end
		end)
	end)
	buy.MouseButton1Up:Connect(function()
		holding = false
	end)
	buy.MouseLeave:Connect(function()
		holding = false
	end)
	upgradeRows[stat] = { Title = title, Value = value, Buy = buy }
end

-- Beschwörungs-Panel
local _, summonContent = makePanel("Summon", "✨ Waffen beschwören")
local summonInfo = label({
	Size = UDim2.new(1, 0, 0, 24),
	Text = "Chancen: Gewöhnlich 50% · Ungewöhnlich 28% · Selten 14% · Episch 6% · Legendär 1.8% · Mythisch 0.2%",
	TextColor3 = Color3.fromRGB(200, 200, 230),
	ZIndex = 12,
	Parent = summonContent,
})
local summon1 = button({
	Position = UDim2.new(0, 0, 0, 32),
	Size = UDim2.new(0.48, 0, 0, 50),
	Text = "1x  (" .. Config.SummonCost1 .. " 💎)",
	BackgroundColor3 = Color3.fromRGB(150, 80, 230),
	ZIndex = 12,
	Parent = summonContent,
})
local summon10 = button({
	Position = UDim2.new(0.52, 0, 0, 32),
	Size = UDim2.new(0.48, 0, 0, 50),
	Text = "10x  (" .. Config.SummonCost10 .. " 💎)",
	BackgroundColor3 = Color3.fromRGB(230, 80, 180),
	ZIndex = 12,
	Parent = summonContent,
})
local summonResults = make("Frame", {
	Position = UDim2.new(0, 0, 0, 92),
	Size = UDim2.new(1, 0, 0, 230),
	BackgroundTransparency = 1,
	ZIndex = 12,
	Parent = summonContent,
}, {
	make("UIGridLayout", {
		CellSize = UDim2.new(0.19, 0, 0, 104),
		CellPadding = UDim2.new(0.0125, 0, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local function weaponCard(parent, id, order, extra)
	local w = Config.Weapons[id]
	local r = Config.Rarities[w.Rarity]
	local card = make("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = r.Color:Lerp(Color3.new(0, 0, 0), 0.55),
		ZIndex = 13,
		Parent = parent,
	}, { corner(8), stroke(r.Color, 3) })
	label({
		Size = UDim2.new(1, 0, 0.45, 0),
		Text = "🗡",
		ZIndex = 14,
		Parent = card,
	})
	label({
		Position = UDim2.new(0, 2, 0.45, 0),
		Size = UDim2.new(1, -4, 0.3, 0),
		Text = w.Name,
		ZIndex = 14,
		Parent = card,
	})
	label({
		Position = UDim2.new(0, 2, 0.75, 0),
		Size = UDim2.new(1, -4, 0.2, 0),
		Text = extra or r.Name,
		TextColor3 = r.Color,
		ZIndex = 14,
		Parent = card,
	})
	return card
end

local function doSummon(count)
	local results, err = Remotes.Summon:InvokeServer(count)
	for _, c in ipairs(summonResults:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	if not results then
		Hud.Notify(err or "Nicht genug Edelsteine!", "bad")
		return
	end
	for i, id in ipairs(results) do
		local card = weaponCard(summonResults, id, i)
		card.Visible = false
		task.delay(i * 0.07, function()
			card.Visible = true
		end)
		local rarity = Config.Weapons[id].Rarity
		if rarity == "Legendary" or rarity == "Mythic" then
			Hud.Notify("WOW! " .. Config.Rarities[rarity].Name .. ": " .. Config.Weapons[id].Name .. "!", "awaken")
		end
	end
end
summon1.MouseButton1Click:Connect(function()
	doSummon(1)
end)
summon10.MouseButton1Click:Connect(function()
	doSummon(10)
end)

-- Waffen-Panel
local _, weaponContent = makePanel("Weapons", "🗡 Meine Waffen")
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = weaponContent })
local weaponSummary = label({
	LayoutOrder = 0,
	Size = UDim2.new(1, -8, 0, 24),
	Text = "",
	TextColor3 = Color3.fromRGB(255, 220, 120),
	ZIndex = 12,
	Parent = weaponContent,
})
local weaponRows = {}

local function rarityRank(id)
	local rarity = Config.Weapons[id].Rarity
	for i, name in ipairs(Config.RarityOrder) do
		if name == rarity then
			return i
		end
	end
	return 0
end

local sortedWeaponIds = {}
for id in pairs(Config.Weapons) do
	table.insert(sortedWeaponIds, id)
end
table.sort(sortedWeaponIds, function(a, b)
	local ra, rb = rarityRank(a), rarityRank(b)
	if ra ~= rb then
		return ra > rb
	end
	return Config.Weapons[a].Equip > Config.Weapons[b].Equip
end)

for i, id in ipairs(sortedWeaponIds) do
	local w = Config.Weapons[id]
	local r = Config.Rarities[w.Rarity]
	local row = make("Frame", {
		LayoutOrder = i,
		Size = UDim2.new(1, -8, 0, 64),
		BackgroundColor3 = DARK,
		Visible = false,
		ZIndex = 12,
		Parent = weaponContent,
	}, { corner(10), stroke(r.Color, 2) })
	local name = label({
		Position = UDim2.new(0, 10, 0, 4),
		Size = UDim2.new(0.62, 0, 0, 24),
		Text = w.Name,
		TextColor3 = r.Color,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = row,
	})
	local info = label({
		Position = UDim2.new(0, 10, 0, 30),
		Size = UDim2.new(0.62, 0, 0, 30),
		Text = "",
		TextColor3 = Color3.fromRGB(200, 210, 240),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 13,
		Parent = row,
	})
	local equip = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0.3, 0, 0, 44),
		Text = "Ausrüsten",
		BackgroundColor3 = Color3.fromRGB(255, 170, 50),
		ZIndex = 13,
		Parent = row,
	})
	equip.MouseButton1Click:Connect(function()
		Remotes.Equip:FireServer(id)
	end)
	weaponRows[id] = { Row = row, Name = name, Info = info, Equip = equip }
end

-- Klassen-Panel
local _, classContent = makePanel("Class", "👑 Klassenaufstieg")
local classCurrent = label({
	Size = UDim2.new(1, 0, 0, 32),
	Text = "",
	TextColor3 = Color3.fromRGB(255, 220, 120),
	ZIndex = 12,
	Parent = classContent,
})
local classNext = label({
	Position = UDim2.new(0, 0, 0, 40),
	Size = UDim2.new(1, 0, 0, 90),
	Text = "",
	TextWrapped = true,
	ZIndex = 12,
	Parent = classContent,
})
local advanceButton = button({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 140),
	Size = UDim2.new(0.6, 0, 0, 56),
	Text = "AUFSTEIGEN",
	BackgroundColor3 = Color3.fromRGB(255, 80, 100),
	ZIndex = 12,
	Parent = classContent,
})
advanceButton.MouseButton1Click:Connect(function()
	Remotes.Advance:FireServer()
end)

-- Benachrichtigungen (große Schrift in der Mitte)
local notifyHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	Position = UDim2.new(0.5, 0, 0, 110),
	Size = UDim2.new(0.6, 0, 0, 200),
	Parent = gui,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})

local NOTIFY_COLORS = {
	info = Color3.fromRGB(255, 255, 255),
	good = Color3.fromRGB(120, 255, 140),
	bad = Color3.fromRGB(255, 110, 110),
	boss = Color3.fromRGB(255, 60, 60),
	level = Color3.fromRGB(255, 220, 80),
	awaken = Color3.fromRGB(255, 170, 255),
}

function Hud.Notify(text, kind)
	local big = kind == "boss" or kind == "awaken"
	local l = label({
		Size = UDim2.new(1, 0, 0, big and 48 or 30),
		Text = text,
		TextColor3 = NOTIFY_COLORS[kind] or NOTIFY_COLORS.info,
		Parent = notifyHolder,
	})
	task.delay(big and 2.5 or 1.8, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		local s = l:FindFirstChildOfClass("UIStroke")
		if s then
			TweenService:Create(s, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end
		task.wait(0.45)
		l:Destroy()
	end)
end

---------------------------------------------------------------------
-- Aktualisieren
---------------------------------------------------------------------
local function refresh()
	if not state then
		return
	end
	local d, s = state.Data, state.Stats
	local class = Config.Classes[d.Class]

	goldLabel.Text = "💰 " .. short(d.Gold)
	gemLabel.Text = "💎 " .. short(d.Gems)

	local theme = Config.Themes[Config.ThemeIndex(d.Stage)]
	stageLabel.Text = "Stage " .. Config.StageLabel(d.Stage) .. " · " .. theme.Name
	if state.BossActive then
		progressFill.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
		progressFill.Size = UDim2.fromScale(state.BossTimeLeft / Config.BossTime, 1)
		progressText.Text = string.format("BOSS  %.1fs", state.BossTimeLeft)
	else
		progressFill.BackgroundColor3 = Color3.fromRGB(90, 220, 120)
		progressFill.Size = UDim2.fromScale(math.min(state.Kills / Config.KillsPerStage, 1), 1)
		progressText.Text = state.Kills .. " / " .. Config.KillsPerStage
	end

	classLabel.Text = "Lv. " .. d.Level .. "  " .. class.Name
	hpFill.Size = UDim2.fromScale(math.clamp(state.HeroHp / s.MaxHp, 0, 1), 1)
	hpText.Text = short(state.HeroHp) .. " / " .. short(s.MaxHp)
	local expPct = math.clamp(d.Exp / state.ExpNeeded, 0, 1)
	expFill.Size = UDim2.fromScale(expPct, 1)
	expText.Text = string.format("EXP %.1f%%", expPct * 100)

	-- Skills
	for skillId, slot in pairs(skillSlots) do
		slot.Lock.Visible = d.Class < slot.ClassIndex
		slot.Icon.TextTransparency = d.Class < slot.ClassIndex and 0.7 or 0
	end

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
		local u = Config.Upgrades[stat]
		row.Title.Text = u.Icon .. " " .. u.Name .. "  Lv." .. lvl
		row.Value.Text = values[stat]
		if lvl >= u.Max then
			row.Buy.Text = "MAX"
			row.Buy.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
		else
			local cost = Config.UpgradeCost(stat, lvl)
			row.Buy.Text = "💰 " .. short(cost)
			row.Buy.BackgroundColor3 = d.Gold >= cost and Color3.fromRGB(80, 200, 120) or Color3.fromRGB(110, 110, 130)
		end
	end

	-- Waffen
	weaponSummary.Text = "Besitzeffekt gesamt: ATK +" .. NumberFormat.Percent(s.OwnBonus)
	for id, row in pairs(weaponRows) do
		local copies = d.Weapons[id] or 0
		row.Row.Visible = copies > 0
		if copies > 0 then
			local w = Config.Weapons[id]
			local mult = Config.WeaponMult(copies)
			row.Name.Text = w.Name .. "  Lv." .. copies
			row.Info.Text = "Ausrüstungseffekt: ATK +"
				.. NumberFormat.Percent(w.Equip * mult)
				.. "\nBesitzeffekt: ATK +"
				.. NumberFormat.Percent(w.Own * mult)
			local equipped = d.Equipped == id
			row.Equip.Text = equipped and "Ausgerüstet" or "Ausrüsten"
			row.Equip.BackgroundColor3 = equipped and Color3.fromRGB(90, 90, 110) or Color3.fromRGB(255, 170, 50)
		end
	end

	-- Klasse
	classCurrent.Text = "Aktuell: " .. class.Name .. "  (ATK x" .. short(class.AtkMult) .. ")"
	local nextClass = Config.Classes[d.Class + 1]
	if nextClass then
		local skill = Config.Skills[nextClass.Skill]
		classNext.Text = string.format(
			"Nächste Klasse: %s\nBenötigt: Lv. %d  ·  💰 %s\nBonus: ATK x%s · HP x%s · neuer Skill: %s %s",
			nextClass.Name,
			nextClass.Level,
			short(nextClass.Cost),
			short(nextClass.AtkMult),
			short(nextClass.HpMult),
			skill.Icon,
			skill.Name
		)
		local ok = d.Level >= nextClass.Level and d.Gold >= nextClass.Cost
		advanceButton.Visible = true
		advanceButton.BackgroundColor3 = ok and Color3.fromRGB(255, 80, 100) or Color3.fromRGB(110, 110, 130)
		menuButtons.Class.Text = ok and "👑 Klasse ❗" or "👑 Klasse"
	else
		classNext.Text = "Du hast die höchste Klasse erreicht!"
		advanceButton.Visible = false
		menuButtons.Class.Text = "👑 Klasse"
	end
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
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for skillId, slot in pairs(skillSlots) do
			local endTime = skillCooldownEnd[skillId]
			if endTime and endTime > now then
				slot.Cooldown.Size = UDim2.fromScale(1, (endTime - now) / skillCooldownLen[skillId])
			else
				slot.Cooldown.Size = UDim2.fromScale(1, 0)
			end
		end
	end)
end

return Hud
