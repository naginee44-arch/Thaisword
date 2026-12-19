-- ClientController.luau (StarterPlayer.StarterPlayerScripts.ClientController)
-- UI แนวไทยครบชุด: 5 แท็บโรงตีดาบ (อาวุธ/ชุดเกราะ/รองเท้า/เปิดผอบเครื่องราง/อัปเกรด&จุติ) + ฟาร์มอัตโนมัติ + ซ้อมอัตโนมัติ + วาร์ป 5 โซน

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")

-- ============================================================================
-- ระบบเสียงเอฟเฟกต์ (SFX) ใช้เสียงมาตรฐานของ Roblox เล่นได้ทันทีไม่ติดสิทธิ์
-- ============================================================================

local SFX_IDS = {
	swing = { id = "rbxassetid://12222216", vol = 0.42, minPitch = 0.95, maxPitch = 1.14 },
	hit = { id = "rbxassetid://12222200", vol = 0.48, minPitch = 0.92, maxPitch = 1.08 },
	crit = { id = "rbxassetid://12222225", vol = 0.65, minPitch = 1.12, maxPitch = 1.25 },
	kill = { id = "rbxassetid://12221967", vol = 0.55, minPitch = 1.0, maxPitch = 1.08 },
	warp = { id = "rbxassetid://12222084", vol = 0.55, minPitch = 0.98, maxPitch = 1.05 },
	upgrade = { id = "rbxassetid://12222140", vol = 0.6, minPitch = 1.0, maxPitch = 1.05 },
	click = { id = "rbxassetid://12221976", vol = 0.35, minPitch = 1.0, maxPitch = 1.06 },
	error = { id = "rbxassetid://12222046", vol = 0.45, minPitch = 0.95, maxPitch = 1.0 },
}

local function playSFX(kind)
	local cfg = SFX_IDS[kind]
	if not cfg then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = cfg.id
	s.Volume = cfg.vol
	s.PlaybackSpeed = cfg.minPitch + math.random() * (cfg.maxPitch - cfg.minPitch)
	s.Parent = SoundService
	s:Play()
	s.Ended:Connect(function()
		s:Destroy()
	end)
	task.delay(3, function()
		if s and s.Parent then
			s:Destroy()
		end
	end)
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SwingRequest = Remotes:WaitForChild("SwingRequest")
local ActionRequest = Remotes:WaitForChild("ActionRequest")
local SyncState = Remotes:WaitForChild("SyncState")
local CombatFeedback = Remotes:WaitForChild("CombatFeedback")
local OpenForge = Remotes:WaitForChild("OpenForge")
local OpenGacha = Remotes:WaitForChild("OpenGacha")

local State = {
	Gold = 0,
	Power = 0,
	SwordId = 1,
	ArmorId = 1,
	BootsId = 1,
	AmuletId = "",
	AttackLevel = 0,
	SpeedLevel = 0,
	GoldLevel = 0,
	Rebirths = 0,
	Passes = {},
	GoldBoostUntil = 0,
	PowerBoostUntil = 0,
}

local AutoFarmEnabled = false
local AutoTrainEnabled = false
local SelectedFarmZoneId = nil
local SelectedTrainDummyTier = nil -- nil = หุ่นขั้นสูงสุดที่ปลดล็อก, 1..5 = เจาะจงหุ่นตัวนั้น
local ActiveShopTab = "Weapons" -- Weapons | Armors | Boots | Amulets | Upgrades
local LastClientSwing = 0

local TIER_COLORS = {
	Common = Color3.fromRGB(205, 205, 210),
	Uncommon = Color3.fromRGB(110, 235, 130),
	Rare = Color3.fromRGB(95, 180, 255),
	Epic = Color3.fromRGB(190, 115, 255),
	Legendary = Color3.fromRGB(255, 210, 65),
	Mythic = Color3.fromRGB(255, 95, 65),
}

-- ============================================================================
-- สร้าง UI หลัก
-- ============================================================================

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ThaiSwordHUD"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local function addCorner(inst, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = inst
	return c
end

local function addStroke(inst, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(235, 190, 75)
	s.Thickness = thickness or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = inst
	return s
end

local function addGlossGradient(inst, topBoost, bottomShade)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(topBoost or 255, topBoost or 255, topBoost or 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(bottomShade or 185, bottomShade or 185, bottomShade or 185)),
	})
	g.Parent = inst
	return g
end

-- แถบสถานะด้านบน
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0, 790, 0, 58)
topBar.Position = UDim2.new(0.5, -395, 0, 12)
topBar.BackgroundColor3 = Color3.fromRGB(18, 16, 26)
topBar.BackgroundTransparency = 0.1
topBar.Parent = screenGui
addCorner(topBar, 14)
addStroke(topBar, Color3.fromRGB(232, 185, 65), 2)

local topLayout = Instance.new("UIListLayout")
topLayout.FillDirection = Enum.FillDirection.Horizontal
topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
topLayout.Padding = UDim.new(0, 10)
topLayout.Parent = topBar

local function createStatLabel(name, defaultText, textColor, width)
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.Size = UDim2.new(0, width or 142, 0, 42)
	lbl.BackgroundColor3 = Color3.fromRGB(30, 26, 40)
	lbl.Text = defaultText
	lbl.TextColor3 = textColor
	lbl.TextStrokeColor3 = Color3.fromRGB(8, 6, 12)
	lbl.TextStrokeTransparency = 0.55
	lbl.Font = Enum.Font.SourceSansBold
	lbl.TextSize = 18
	lbl.TextWrapped = true
	lbl.Parent = topBar
	addCorner(lbl, 10)
	addStroke(lbl, Color3.fromRGB(120, 98, 52), 1)
	return lbl
end

local goldLabel = createStatLabel("GoldLabel", "เหรียญ: 0", Color3.fromRGB(255, 224, 85), 144)
local powerLabel = createStatLabel("PowerLabel", "พลัง: 0", Color3.fromRGB(115, 232, 255), 144)
local swordLabel = createStatLabel("SwordLabel", "ดาบไม้ซ้อม", Color3.fromRGB(255, 248, 230), 192)
local dmgLabel = createStatLabel("DmgLabel", "ดาเมจ: 10", Color3.fromRGB(255, 140, 115), 138)
local rbLabel = createStatLabel("RebirthLabel", "จุติ: 0", Color3.fromRGB(222, 158, 255), 108)

-- แถบแจ้งเตือนตรงกลางบน
local noticeLabel = Instance.new("TextLabel")
noticeLabel.Name = "NoticeLabel"
noticeLabel.Size = UDim2.new(0, 620, 0, 44)
noticeLabel.Position = UDim2.new(0.5, -310, 0, 78)
noticeLabel.BackgroundColor3 = Color3.fromRGB(22, 18, 30)
noticeLabel.BackgroundTransparency = 0.08
noticeLabel.Text = ""
noticeLabel.TextColor3 = Color3.fromRGB(255, 236, 145)
noticeLabel.TextStrokeColor3 = Color3.fromRGB(10, 8, 14)
noticeLabel.TextStrokeTransparency = 0.45
noticeLabel.Font = Enum.Font.SourceSansBold
noticeLabel.TextSize = 19
noticeLabel.TextWrapped = true
noticeLabel.Visible = false
noticeLabel.Parent = screenGui
addCorner(noticeLabel, 12)
addStroke(noticeLabel, Color3.fromRGB(240, 192, 68), 1.8)

local noticeToken = 0
local function showNotice(msg)
	noticeToken += 1
	local myToken = noticeToken
	noticeLabel.Text = msg
	noticeLabel.Visible = true
	task.delay(3.2, function()
		if noticeToken == myToken then
			noticeLabel.Visible = false
		end
	end)
end

-- แถบปุ่มควบคุมด้านล่าง (ดีไซน์คมชัด อ่านง่าย มีมิติไล่สี)
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomBar"
bottomBar.Size = UDim2.new(0, 940, 0, 68)
bottomBar.Position = UDim2.new(0.5, -470, 1, -82)
bottomBar.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
bottomBar.BackgroundTransparency = 0.1
bottomBar.Parent = screenGui
addCorner(bottomBar, 16)
addStroke(bottomBar, Color3.fromRGB(235, 188, 68), 2)

local bottomLayout = Instance.new("UIListLayout")
bottomLayout.FillDirection = Enum.FillDirection.Horizontal
bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
bottomLayout.Padding = UDim.new(0, 10)
bottomLayout.Parent = bottomBar

local function createActionButton(text, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 144, 0, 48)
	btn.BackgroundColor3 = bgColor
	btn.AutoButtonColor = true
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.TextStrokeColor3 = Color3.fromRGB(12, 10, 18)
	btn.TextStrokeTransparency = 0.4
	btn.Font = Enum.Font.SourceSansBold
	btn.TextSize = 17
	btn.TextWrapped = true
	btn.Parent = bottomBar
	addCorner(btn, 11)
	addStroke(btn, Color3.fromRGB(255, 224, 125), 1.5)
	addGlossGradient(btn, 255, 195)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = btn

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { Size = UDim2.new(0, 148, 0, 52) }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.12), { Size = UDim2.new(0, 144, 0, 48) }):Play()
	end)
	btn.MouseButton1Click:Connect(function()
		playSFX("click")
	end)
	return btn
end

local autoFarmBtn = createActionButton("ฟาร์มอัตโนมัติ: ปิด", Color3.fromRGB(132, 42, 48))
local autoTrainBtn = createActionButton("ซ้อมอัตโนมัติ: ปิด", Color3.fromRGB(36, 98, 132))
local forgeBtn = createActionButton("โรงตีดาบ / ร้านค้า", Color3.fromRGB(185, 118, 28))
local robuxBtn = createActionButton("ร้าน x2 (Robux)", Color3.fromRGB(32, 156, 88))
local warpBtn = createActionButton("วาร์ป 5 โซน", Color3.fromRGB(98, 56, 158))
local hubBtn = createActionButton("กลับลานกลาง", Color3.fromRGB(42, 136, 82))

-- ============================================================================
-- หน้าต่างร้านค้า / โรงตีดาบ 5 แท็บ
-- ============================================================================

local forgeModal = Instance.new("Frame")
forgeModal.Name = "ForgeModal"
forgeModal.Size = UDim2.new(0, 680, 0, 470)
forgeModal.Position = UDim2.new(0.5, -340, 0.5, -235)
forgeModal.BackgroundColor3 = Color3.fromRGB(28, 22, 26)
forgeModal.Visible = false
forgeModal.Parent = screenGui
addCorner(forgeModal, 14)
addStroke(forgeModal, Color3.fromRGB(240, 192, 65), 2.5)

local forgeTitle = Instance.new("TextLabel")
forgeTitle.Size = UDim2.new(1, -60, 0, 42)
forgeTitle.Position = UDim2.new(0, 16, 0, 6)
forgeTitle.BackgroundTransparency = 1
forgeTitle.Text = "โรงตีดาบ & ร้านค้าไทย"
forgeTitle.TextColor3 = Color3.fromRGB(255, 218, 95)
forgeTitle.Font = Enum.Font.SourceSansBold
forgeTitle.TextSize = 21
forgeTitle.TextXAlignment = Enum.TextXAlignment.Left
forgeTitle.Parent = forgeModal

local forgeClose = Instance.new("TextButton")
forgeClose.Size = UDim2.new(0, 34, 0, 34)
forgeClose.Position = UDim2.new(1, -44, 0, 10)
forgeClose.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
forgeClose.Text = "X"
forgeClose.TextColor3 = Color3.fromRGB(255, 255, 255)
forgeClose.Font = Enum.Font.SourceSansBold
forgeClose.TextSize = 18
forgeClose.Parent = forgeModal
addCorner(forgeClose, 8)

-- แถบเลือกแท็บ 5 แท็บ
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -24, 0, 38)
tabBar.Position = UDim2.new(0, 12, 0, 50)
tabBar.BackgroundTransparency = 1
tabBar.Parent = forgeModal

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabLayout.Padding = UDim.new(0, 8)
tabLayout.Parent = tabBar

local TAB_DEFS = {
	{ Key = "Weapons", Label = "อาวุธ (10)" },
	{ Key = "Armors", Label = "ชุดเกราะ (7)" },
	{ Key = "Boots", Label = "รองเท้า (7)" },
	{ Key = "Amulets", Label = "เปิดผอบ" },
	{ Key = "Upgrades", Label = "อัปเกรด/จุติ" },
	{ Key = "Robux", Label = "x2 / Robux" },
	{ Key = "Gifts", Label = "ของขวัญ/โค้ด" },
}
local tabButtons = {}

local forgeScroll = Instance.new("ScrollingFrame")
forgeScroll.Size = UDim2.new(1, -24, 1, -106)
forgeScroll.Position = UDim2.new(0, 12, 0, 96)
forgeScroll.BackgroundTransparency = 1
forgeScroll.ScrollBarThickness = 6
forgeScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
forgeScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
forgeScroll.Parent = forgeModal

local forgeList = Instance.new("UIListLayout")
forgeList.Padding = UDim.new(0, 8)
forgeList.Parent = forgeScroll

-- ============================================================================
-- หน้าต่างวาร์ป 5 โซน
-- ============================================================================

local warpModal = Instance.new("Frame")
warpModal.Name = "WarpModal"
warpModal.Size = UDim2.new(0, 560, 0, 430)
warpModal.Position = UDim2.new(0.5, -280, 0.5, -215)
warpModal.BackgroundColor3 = Color3.fromRGB(24, 22, 34)
warpModal.Visible = false
warpModal.Parent = screenGui
addCorner(warpModal, 14)
addStroke(warpModal, Color3.fromRGB(175, 130, 255), 2.5)

local warpTitle = Instance.new("TextLabel")
warpTitle.Size = UDim2.new(1, -60, 0, 44)
warpTitle.Position = UDim2.new(0, 16, 0, 6)
warpTitle.BackgroundTransparency = 1
warpTitle.Text = "แผนที่วาร์ป 5 โซนมอนสเตอร์ไทย"
warpTitle.TextColor3 = Color3.fromRGB(215, 185, 255)
warpTitle.Font = Enum.Font.SourceSansBold
warpTitle.TextSize = 20
warpTitle.TextXAlignment = Enum.TextXAlignment.Left
warpTitle.Parent = warpModal

local warpClose = Instance.new("TextButton")
warpClose.Size = UDim2.new(0, 34, 0, 34)
warpClose.Position = UDim2.new(1, -44, 0, 10)
warpClose.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
warpClose.Text = "X"
warpClose.TextColor3 = Color3.fromRGB(255, 255, 255)
warpClose.Font = Enum.Font.SourceSansBold
warpClose.TextSize = 18
warpClose.Parent = warpModal
addCorner(warpClose, 8)

local warpScroll = Instance.new("ScrollingFrame")
warpScroll.Size = UDim2.new(1, -24, 1, -64)
warpScroll.Position = UDim2.new(0, 12, 0, 54)
warpScroll.BackgroundTransparency = 1
warpScroll.ScrollBarThickness = 6
warpScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
warpScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
warpScroll.Parent = warpModal

local warpList = Instance.new("UIListLayout")
warpList.Padding = UDim.new(0, 8)
warpList.Parent = warpScroll

-- ============================================================================
-- หน้าต่างเลือกหุ่นซ้อมอัตโนมัติ (เลือกออโต้เป็นตัว ๆ ได้)
-- ============================================================================

local trainModal = Instance.new("Frame")
trainModal.Name = "TrainModal"
trainModal.Size = UDim2.new(0, 500, 0, 415)
trainModal.Position = UDim2.new(0.5, -250, 0.5, -208)
trainModal.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
trainModal.Visible = false
trainModal.Parent = screenGui
addCorner(trainModal, 14)
addStroke(trainModal, Color3.fromRGB(105, 225, 255), 2.2)

local trainTitle = Instance.new("TextLabel")
trainTitle.Size = UDim2.new(1, -60, 0, 42)
trainTitle.Position = UDim2.new(0, 16, 0, 6)
trainTitle.BackgroundTransparency = 1
trainTitle.Text = "เลือกหุ่นซ้อมฟันดาบอัตโนมัติ (ขั้น 1-6)"
trainTitle.TextColor3 = Color3.fromRGB(125, 235, 255)
trainTitle.Font = Enum.Font.SourceSansBold
trainTitle.TextSize = 21
trainTitle.TextXAlignment = Enum.TextXAlignment.Left
trainTitle.Parent = trainModal

local trainClose = Instance.new("TextButton")
trainClose.Size = UDim2.new(0, 34, 0, 34)
trainClose.Position = UDim2.new(1, -44, 0, 10)
trainClose.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
trainClose.Text = "X"
trainClose.TextColor3 = Color3.fromRGB(255, 255, 255)
trainClose.Font = Enum.Font.SourceSansBold
trainClose.TextSize = 18
trainClose.Parent = trainModal
addCorner(trainClose, 8)

local trainScroll = Instance.new("ScrollingFrame")
trainScroll.Size = UDim2.new(1, -24, 1, -62)
trainScroll.Position = UDim2.new(0, 12, 0, 52)
trainScroll.BackgroundTransparency = 1
trainScroll.ScrollBarThickness = 6
trainScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
trainScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
trainScroll.Parent = trainModal

local trainList = Instance.new("UIListLayout")
trainList.Padding = UDim.new(0, 8)
trainList.Parent = trainScroll

local function updateAutoTrainButtonUI()
	if AutoTrainEnabled then
		local suffix = SelectedTrainDummyTier and ("ขั้น " .. tostring(SelectedTrainDummyTier)) or "อัตโนมัติ"
		autoTrainBtn.Text = "ซ้อมออโต้: " .. suffix
		autoTrainBtn.BackgroundColor3 = Color3.fromRGB(40, 168, 88)
	else
		autoTrainBtn.Text = "ซ้อมอัตโนมัติ: ปิด"
		autoTrainBtn.BackgroundColor3 = Color3.fromRGB(36, 98, 132)
	end
end

local function startAutoTrainOnTier(tier)
	if tier then
		local cfg = GameConfig.TrainingDummies[tier]
		if cfg and (State.Power or 0) < cfg.RequiredPower then
			showNotice("พลังยังไม่ถึง! " .. cfg.Name .. " ต้องใช้พลังอย่างน้อย " .. GameConfig.FormatNumber(cfg.RequiredPower))
			return
		end
	end
	SelectedTrainDummyTier = tier
	AutoTrainEnabled = true
	AutoFarmEnabled = false
	autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: ปิด"
	autoFarmBtn.BackgroundColor3 = Color3.fromRGB(132, 42, 48)
	updateAutoTrainButtonUI()
	if tier then
		local cfg = GameConfig.TrainingDummies[tier]
		showNotice("เริ่มออโต้ฟัน " .. (cfg and cfg.Name or ("หุ่นขั้น " .. tostring(tier))) .. " แล้ว!")
	else
		showNotice("เริ่มออโต้ฟันหุ่นขั้นสูงสุดที่ปลดล็อกแล้ว!")
	end
end

local function stopAutoTrain()
	AutoTrainEnabled = false
	SelectedTrainDummyTier = nil
	updateAutoTrainButtonUI()
	showNotice("ปิดระบบซ้อมอัตโนมัติแล้ว")
end

local function rebuildTrainUI()
	for _, child in ipairs(trainScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	local topRow = Instance.new("Frame")
	topRow.Size = UDim2.new(1, -6, 0, 42)
	topRow.BackgroundTransparency = 1
	topRow.Parent = trainScroll

	local autoBestBtn = Instance.new("TextButton")
	autoBestBtn.Size = UDim2.new(0.62, -4, 1, 0)
	autoBestBtn.BackgroundColor3 = (AutoTrainEnabled and SelectedTrainDummyTier == nil) and Color3.fromRGB(45, 170, 88) or Color3.fromRGB(46, 118, 168)
	autoBestBtn.Text = "ออโต้หุ่นขั้นสูงสุดที่ปลดล็อก"
	autoBestBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	autoBestBtn.Font = Enum.Font.SourceSansBold
	autoBestBtn.TextSize = 16
	autoBestBtn.Parent = topRow
	addCorner(autoBestBtn, 9)
	autoBestBtn.MouseButton1Click:Connect(function()
		startAutoTrainOnTier(nil)
		trainModal.Visible = false
	end)

	local stopBtn = Instance.new("TextButton")
	stopBtn.Size = UDim2.new(0.38, -4, 1, 0)
	stopBtn.Position = UDim2.new(0.62, 4, 0, 0)
	stopBtn.BackgroundColor3 = Color3.fromRGB(155, 48, 52)
	stopBtn.Text = "หยุดซ้อม"
	stopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	stopBtn.Font = Enum.Font.SourceSansBold
	stopBtn.TextSize = 16
	stopBtn.Parent = topRow
	addCorner(stopBtn, 9)
	stopBtn.MouseButton1Click:Connect(function()
		stopAutoTrain()
		trainModal.Visible = false
	end)

	for _, cfg in ipairs(GameConfig.TrainingDummies) do
		local unlocked = (State.Power or 0) >= cfg.RequiredPower
		local isSelected = AutoTrainEnabled and (SelectedTrainDummyTier == cfg.Tier)

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 56)
		row.BackgroundColor3 = isSelected and Color3.fromRGB(32, 62, 48) or Color3.fromRGB(34, 30, 44)
		row.Parent = trainScroll
		addCorner(row, 10)
		addStroke(row, isSelected and Color3.fromRGB(95, 235, 135) or Color3.fromRGB(90, 82, 110), 1.2)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -135, 0, 26)
		title.Position = UDim2.new(0, 12, 0, 4)
		title.BackgroundTransparency = 1
		title.Text = cfg.Name
		title.TextColor3 = unlocked and Color3.fromRGB(255, 232, 125) or Color3.fromRGB(165, 155, 175)
		title.Font = Enum.Font.SourceSansBold
		title.TextSize = 17
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = row

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -135, 0, 22)
		sub.Position = UDim2.new(0, 12, 0, 30)
		sub.BackgroundTransparency = 1
		sub.Text = unlocked and ("+" .. GameConfig.FormatNumber(cfg.PowerGain) .. " พลัง/ครั้ง | พลังขั้นต่ำ " .. GameConfig.FormatNumber(cfg.RequiredPower))
			or ("ล็อก | ต้องใช้พลัง " .. GameConfig.FormatNumber(cfg.RequiredPower))
		sub.TextColor3 = unlocked and Color3.fromRGB(150, 235, 255) or Color3.fromRGB(255, 140, 130)
		sub.Font = Enum.Font.Nunito
		sub.TextSize = 14
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Parent = row

		local pickBtn = Instance.new("TextButton")
		pickBtn.Size = UDim2.new(0, 114, 0, 38)
		pickBtn.Position = UDim2.new(1, -124, 0.5, -19)
		pickBtn.BackgroundColor3 = isSelected and Color3.fromRGB(45, 175, 92) or (unlocked and Color3.fromRGB(48, 122, 185) or Color3.fromRGB(72, 68, 78))
		pickBtn.Text = isSelected and "กำลังฟันตัวนี้" or (unlocked and "ออโต้ตัวนี้" or "ล็อก")
		pickBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		pickBtn.Font = Enum.Font.SourceSansBold
		pickBtn.TextSize = 15
		pickBtn.Parent = row
		addCorner(pickBtn, 8)
		pickBtn.MouseButton1Click:Connect(function()
			startAutoTrainOnTier(cfg.Tier)
			trainModal.Visible = false
		end)
	end
end

trainClose.MouseButton1Click:Connect(function()
	trainModal.Visible = false
end)

-- เชื่อมต่อการกด [E] ที่หุ่นซ้อมแต่ละตัวในฉากเพื่อออโต้ฟันหุ่นตัวนั้นทันที! (กดซ้ำตัวเดิม = หยุดซ้อม)
ProximityPromptService.PromptTriggered:Connect(function(prompt, triggerPlayer)
	if triggerPlayer ~= player then
		return
	end
	local tierStr = string.match(prompt.Name, "^AutoTrainDummyPrompt_(%d+)$")
	if tierStr then
		local t = tonumber(tierStr)
		if AutoTrainEnabled and SelectedTrainDummyTier == t then
			playSFX("click")
			stopAutoTrain()
		else
			playSFX("click")
			startAutoTrainOnTier(t)
		end
	end
end)

-- ============================================================================
-- ฟังก์ชันสร้างรายการในร้านค้า
-- ============================================================================

local function buildTierList(items, currentId, actionName, formatTitle, getTitleColor)
	for _, item in ipairs(items) do
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 64)
		row.BackgroundColor3 = item.Id == currentId and Color3.fromRGB(58, 48, 30) or Color3.fromRGB(38, 32, 38)
		row.Parent = forgeScroll
		addCorner(row, 8)
		if item.Id == currentId then
			addStroke(row, Color3.fromRGB(255, 215, 70), 1.8)
		end

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -168, 0, 26)
		title.Position = UDim2.new(0, 12, 0, 6)
		title.BackgroundTransparency = 1
		title.Text = formatTitle(item)
		title.TextColor3 = getTitleColor(item)
		title.Font = Enum.Font.SourceSansBold
		title.TextSize = 15
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = row

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -168, 0, 24)
		desc.Position = UDim2.new(0, 12, 0, 34)
		desc.BackgroundTransparency = 1
		desc.Text = item.Description
		desc.TextColor3 = Color3.fromRGB(205, 205, 210)
		desc.Font = Enum.Font.Nunito
		desc.TextSize = 13
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.Parent = row

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 146, 0, 38)
		btn.Position = UDim2.new(1, -156, 0.5, -19)
		btn.Font = Enum.Font.SourceSansBold
		btn.TextSize = 14
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)

		if item.Id < currentId then
			btn.Text = "ปลดล็อกแล้ว"
			btn.BackgroundColor3 = Color3.fromRGB(70, 75, 82)
		elseif item.Id == currentId then
			btn.Text = "กำลังใช้งาน"
			btn.BackgroundColor3 = Color3.fromRGB(185, 132, 32)
		elseif item.Id == currentId + 1 then
			btn.Text = "ซื้อ " .. GameConfig.FormatNumber(item.Cost)
			btn.BackgroundColor3 = State.Gold >= item.Cost and Color3.fromRGB(45, 160, 85) or Color3.fromRGB(125, 52, 52)
		else
			btn.Text = "ล็อก (ซื้อขั้นก่อน)"
			btn.BackgroundColor3 = Color3.fromRGB(58, 52, 60)
		end
		btn.Parent = row
		addCorner(btn, 7)

		btn.MouseButton1Click:Connect(function()
			ActionRequest:FireServer({ action = actionName, id = item.Id })
		end)
	end
end

local function rebuildForgeUI()
	for _, tBtn in pairs(tabButtons) do
		local isSelected = (tBtn.Name == "Tab_" .. ActiveShopTab)
		tBtn.BackgroundColor3 = isSelected and Color3.fromRGB(205, 142, 35) or Color3.fromRGB(48, 38, 44)
	end

	for _, child in ipairs(forgeScroll:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then
			child:Destroy()
		end
	end

	if ActiveShopTab == "Weapons" then
		buildTierList(
			GameConfig.Swords,
			State.SwordId,
			"BuySword",
			function(s)
				return string.format("%d. [%s] %s  (x%s ดาเมจ)", s.Id, s.Tier, s.Name, tostring(s.DamageMultiplier))
			end,
			function(s)
				return TIER_COLORS[s.Tier] or Color3.fromRGB(255, 255, 255)
			end
		)

	elseif ActiveShopTab == "Armors" then
		buildTierList(
			GameConfig.Armors,
			State.ArmorId,
			"BuyArmor",
			function(a)
				return string.format("Tier %d: %s", a.Id, a.Name)
			end,
			function(a)
				return a.Id >= 6 and Color3.fromRGB(255, 215, 75) or Color3.fromRGB(235, 235, 240)
			end
		)

	elseif ActiveShopTab == "Boots" then
		buildTierList(
			GameConfig.Boots,
			State.BootsId,
			"BuyBoots",
			function(b)
				return string.format("ขั้น %d: %s  (ความเร็ว %d)", b.Id, b.Name, b.WalkSpeed)
			end,
			function(b)
				return b.TrailColor or Color3.fromRGB(220, 235, 255)
			end
		)

	elseif ActiveShopTab == "Amulets" then
		local curAmulet = GameConfig.GetAmuletById(State.AmuletId)
		local header = Instance.new("Frame")
		header.Size = UDim2.new(1, -8, 0, 88)
		header.BackgroundColor3 = Color3.fromRGB(48, 34, 46)
		header.Parent = forgeScroll
		addCorner(header, 10)
		addStroke(header, Color3.fromRGB(255, 200, 75), 1.5)

		local curText = Instance.new("TextLabel")
		curText.Size = UDim2.new(1, -210, 1, 0)
		curText.Position = UDim2.new(0, 14, 0, 0)
		curText.BackgroundTransparency = 1
		curText.Text = curAmulet
			and ("เครื่องรางที่สวมอยู่: " .. curAmulet.Name .. " [" .. curAmulet.Rarity .. "]\n" .. curAmulet.Description)
			or "ยังไม่มีเครื่องราง! กดเปิดผอบเพื่อสุ่มเครื่องรางลอยข้างกาย"
		curText.TextColor3 = curAmulet and curAmulet.Color or Color3.fromRGB(235, 225, 200)
		curText.Font = Enum.Font.SourceSansBold
		curText.TextSize = 15
		curText.TextWrapped = true
		curText.TextXAlignment = Enum.TextXAlignment.Left
		curText.Parent = header

		local rollBtn = Instance.new("TextButton")
		rollBtn.Size = UDim2.new(0, 180, 0, 50)
		rollBtn.Position = UDim2.new(1, -194, 0.5, -25)
		rollBtn.BackgroundColor3 = State.Gold >= GameConfig.AmuletBoxCost and Color3.fromRGB(215, 138, 28) or Color3.fromRGB(115, 55, 55)
		rollBtn.Text = "เปิดผอบ (" .. GameConfig.FormatNumber(GameConfig.AmuletBoxCost) .. " เหรียญ)"
		rollBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rollBtn.Font = Enum.Font.SourceSansBold
		rollBtn.TextSize = 15
		rollBtn.Parent = header
		addCorner(rollBtn, 9)

		rollBtn.MouseButton1Click:Connect(function()
			ActionRequest:FireServer({ action = "RollAmulet" })
		end)

		for _, am in ipairs(GameConfig.Amulets) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 50)
			row.BackgroundColor3 = Color3.fromRGB(38, 32, 42)
			row.Parent = forgeScroll
			addCorner(row, 8)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -24, 1, 0)
			lbl.Position = UDim2.new(0, 12, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = string.format("[%s - %d%%] %s : %s", am.Rarity, am.Weight, am.Name, am.Description)
			lbl.TextColor3 = TIER_COLORS[am.Rarity] or Color3.fromRGB(255, 255, 255)
			lbl.Font = Enum.Font.SourceSansBold
			lbl.TextSize = 14
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Parent = row
		end

	elseif ActiveShopTab == "Upgrades" then
		for _, key in ipairs({ "Attack", "Speed", "Gold" }) do
			local cfg = GameConfig.Upgrades[key]
			local curLvl = State[key .. "Level"] or 0
			local cost = GameConfig.GetUpgradeCost(key, curLvl)

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 56)
			row.BackgroundColor3 = Color3.fromRGB(44, 34, 40)
			row.Parent = forgeScroll
			addCorner(row, 8)

			local info = Instance.new("TextLabel")
			info.Size = UDim2.new(1, -165, 1, 0)
			info.Position = UDim2.new(0, 12, 0, 0)
			info.BackgroundTransparency = 1
			info.Text = cfg.Name .. "  (ระดับ " .. tostring(curLvl) .. "/" .. tostring(cfg.MaxLevel) .. ")"
			info.TextColor3 = Color3.fromRGB(255, 255, 255)
			info.Font = Enum.Font.SourceSansBold
			info.TextSize = 15
			info.TextXAlignment = Enum.TextXAlignment.Left
			info.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 144, 0, 38)
			btn.Position = UDim2.new(1, -154, 0.5, -19)
			btn.Font = Enum.Font.SourceSansBold
			btn.TextSize = 14
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			if curLvl >= cfg.MaxLevel then
				btn.Text = "เต็มแล้ว"
				btn.BackgroundColor3 = Color3.fromRGB(80, 80, 85)
			else
				btn.Text = GameConfig.FormatNumber(cost) .. " เหรียญ"
				btn.BackgroundColor3 = State.Gold >= cost and Color3.fromRGB(46, 152, 74) or Color3.fromRGB(115, 55, 55)
			end
			btn.Parent = row
			addCorner(btn, 7)

			btn.MouseButton1Click:Connect(function()
				ActionRequest:FireServer({ action = "Upgrade", key = key })
			end)
		end

		-- การ์ดจุติ (Rebirth)
		local reqRb = GameConfig.GetRebirthRequirement(State.Rebirths)
		local rbCard = Instance.new("Frame")
		rbCard.Size = UDim2.new(1, -8, 0, 88)
		rbCard.BackgroundColor3 = Color3.fromRGB(52, 28, 66)
		rbCard.Parent = forgeScroll
		addCorner(rbCard, 10)
		addStroke(rbCard, Color3.fromRGB(205, 120, 255), 1.8)

		local rbInfo = Instance.new("TextLabel")
		rbInfo.Size = UDim2.new(1, -180, 1, 0)
		rbInfo.Position = UDim2.new(0, 14, 0, 0)
		rbInfo.BackgroundTransparency = 1
		rbInfo.Text = string.format(
			"ระบบจุติ (Rebirth ครั้งที่ %d -> %d)\nรีเซ็ตของเพื่อรับโบนัสถาวร +150%% ดาเมจ/พลัง/เหรียญ (เก็บเครื่องรางไว้!)\nต้องการพลัง: %s",
			State.Rebirths or 0,
			(State.Rebirths or 0) + 1,
			GameConfig.FormatNumber(reqRb)
		)
		rbInfo.TextColor3 = Color3.fromRGB(240, 215, 255)
		rbInfo.Font = Enum.Font.SourceSansBold
		rbInfo.TextSize = 14
		rbInfo.TextWrapped = true
		rbInfo.TextXAlignment = Enum.TextXAlignment.Left
		rbInfo.Parent = rbCard

		local rbBtn = Instance.new("TextButton")
		rbBtn.Size = UDim2.new(0, 156, 0, 44)
		rbBtn.Position = UDim2.new(1, -168, 0.5, -22)
		rbBtn.BackgroundColor3 = State.Power >= reqRb and Color3.fromRGB(165, 55, 230) or Color3.fromRGB(78, 56, 92)
		rbBtn.Text = "จุติเลย!"
		rbBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		rbBtn.Font = Enum.Font.SourceSansBold
		rbBtn.TextSize = 16
		rbBtn.Parent = rbCard
		addCorner(rbBtn, 8)

		rbBtn.MouseButton1Click:Connect(function()
			ActionRequest:FireServer({ action = "Rebirth" })
		end)

	elseif ActiveShopTab == "Robux" then
		local sec1 = Instance.new("TextLabel")
		sec1.Size = UDim2.new(1, -8, 0, 26)
		sec1.BackgroundTransparency = 1
		sec1.Text = "GamePass ถาวร (ซื้อครั้งเดียวติดตัวตลอดไป)"
		sec1.TextColor3 = Color3.fromRGB(255, 215, 75)
		sec1.Font = Enum.Font.SourceSansBold
		sec1.TextSize = 16
		sec1.TextXAlignment = Enum.TextXAlignment.Left
		sec1.Parent = forgeScroll

		local passes = State.Passes or {}
		for _, gp in ipairs(GameConfig.GamePasses) do
			local owned = passes[gp.Key] == true
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 64)
			row.BackgroundColor3 = owned and Color3.fromRGB(36, 56, 42) or Color3.fromRGB(40, 34, 44)
			row.Parent = forgeScroll
			addCorner(row, 8)
			if owned then
				addStroke(row, Color3.fromRGB(95, 235, 130), 1.5)
			end

			local title = Instance.new("TextLabel")
			title.Size = UDim2.new(1, -168, 0, 26)
			title.Position = UDim2.new(0, 12, 0, 6)
			title.BackgroundTransparency = 1
			title.Text = gp.Name
			title.TextColor3 = gp.Color
			title.Font = Enum.Font.SourceSansBold
			title.TextSize = 15
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.Parent = row

			local desc = Instance.new("TextLabel")
			desc.Size = UDim2.new(1, -168, 0, 24)
			desc.Position = UDim2.new(0, 12, 0, 34)
			desc.BackgroundTransparency = 1
			desc.Text = gp.Description
			desc.TextColor3 = Color3.fromRGB(210, 210, 215)
			desc.Font = Enum.Font.Nunito
			desc.TextSize = 13
			desc.TextXAlignment = Enum.TextXAlignment.Left
			desc.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 146, 0, 38)
			btn.Position = UDim2.new(1, -156, 0.5, -19)
			btn.Font = Enum.Font.SourceSansBold
			btn.TextSize = 14
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Text = owned and "เปิดใช้งานแล้ว" or (tostring(gp.RobuxPrice) .. " Robux")
			btn.BackgroundColor3 = owned and Color3.fromRGB(62, 135, 82) or Color3.fromRGB(40, 165, 92)
			btn.Parent = row
			addCorner(btn, 7)

			btn.MouseButton1Click:Connect(function()
				ActionRequest:FireServer({ action = "BuyPass", key = gp.Key })
			end)
		end

		local sec2 = Instance.new("TextLabel")
		sec2.Size = UDim2.new(1, -8, 0, 28)
		sec2.BackgroundTransparency = 1
		sec2.Text = "ยาคูณ x2 ชั่วคราว & แพ็กเหรียญ (ซื้อซ้ำได้)"
		sec2.TextColor3 = Color3.fromRGB(115, 230, 255)
		sec2.Font = Enum.Font.SourceSansBold
		sec2.TextSize = 16
		sec2.TextXAlignment = Enum.TextXAlignment.Left
		sec2.Parent = forgeScroll

		for _, prod in ipairs(GameConfig.DevProducts) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 64)
			row.BackgroundColor3 = Color3.fromRGB(36, 36, 48)
			row.Parent = forgeScroll
			addCorner(row, 8)

			local title = Instance.new("TextLabel")
			title.Size = UDim2.new(1, -168, 0, 26)
			title.Position = UDim2.new(0, 12, 0, 6)
			title.BackgroundTransparency = 1
			title.Text = prod.Name
			title.TextColor3 = prod.Color
			title.Font = Enum.Font.SourceSansBold
			title.TextSize = 15
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.Parent = row

			local desc = Instance.new("TextLabel")
			desc.Size = UDim2.new(1, -168, 0, 24)
			desc.Position = UDim2.new(0, 12, 0, 34)
			desc.BackgroundTransparency = 1
			desc.Text = prod.Description
			desc.TextColor3 = Color3.fromRGB(210, 210, 215)
			desc.Font = Enum.Font.Nunito
			desc.TextSize = 13
			desc.TextXAlignment = Enum.TextXAlignment.Left
			desc.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 146, 0, 38)
			btn.Position = UDim2.new(1, -156, 0.5, -19)
			btn.Font = Enum.Font.SourceSansBold
			btn.TextSize = 14
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Text = tostring(prod.RobuxPrice) .. " Robux"
			btn.BackgroundColor3 = Color3.fromRGB(42, 138, 210)
			btn.Parent = row
			addCorner(btn, 7)

			btn.MouseButton1Click:Connect(function()
				ActionRequest:FireServer({ action = "BuyProduct", key = prod.Key })
			end)
		end

	elseif ActiveShopTab == "Gifts" then
		local codeRow = Instance.new("Frame")
		codeRow.Size = UDim2.new(1, -8, 0, 56)
		codeRow.BackgroundColor3 = Color3.fromRGB(36, 30, 50)
		codeRow.Parent = forgeScroll
		addCorner(codeRow, 9)
		addStroke(codeRow, Color3.fromRGB(235, 190, 68), 1.4)

		local codeBox = Instance.new("TextBox")
		codeBox.Size = UDim2.new(1, -160, 0, 38)
		codeBox.Position = UDim2.new(0, 10, 0.5, -19)
		codeBox.BackgroundColor3 = Color3.fromRGB(20, 18, 28)
		codeBox.PlaceholderText = "กรอกโค้ด เช่น THAISWORD, NEWBIE, FREEGOLD"
		codeBox.Text = ""
		codeBox.TextColor3 = Color3.fromRGB(255, 255, 255)
		codeBox.Font = Enum.Font.SourceSansBold
		codeBox.TextSize = 15
		codeBox.Parent = codeRow
		addCorner(codeBox, 7)

		local redeemBtn = Instance.new("TextButton")
		redeemBtn.Size = UDim2.new(0, 134, 0, 38)
		redeemBtn.Position = UDim2.new(1, -144, 0.5, -19)
		redeemBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 88)
		redeemBtn.Text = "แลกโค้ดฟรี!"
		redeemBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		redeemBtn.Font = Enum.Font.SourceSansBold
		redeemBtn.TextSize = 16
		redeemBtn.Parent = codeRow
		addCorner(redeemBtn, 7)
		redeemBtn.MouseButton1Click:Connect(function()
			ActionRequest:FireServer({ action = "RedeemCode", code = codeBox.Text })
			codeBox.Text = ""
		end)

		for _, r in ipairs(GameConfig.PlaytimeRewards) do
			local claimed = State.ClaimedPlaytime and State.ClaimedPlaytime[tostring(r.Id)]
			local elapsed = os.time() - (State.JoinTime or os.time())
			local ready = elapsed >= (r.Minutes * 60)

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 52)
			row.BackgroundColor3 = Color3.fromRGB(38, 34, 48)
			row.Parent = forgeScroll
			addCorner(row, 8)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -155, 1, 0)
			lbl.Position = UDim2.new(0, 12, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = r.Title .. " | +" .. GameConfig.FormatNumber(r.Gold) .. " เหรียญ, +" .. GameConfig.FormatNumber(r.Power) .. " พลัง"
			lbl.TextColor3 = Color3.fromRGB(255, 232, 125)
			lbl.Font = Enum.Font.SourceSansBold
			lbl.TextSize = 15
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 134, 0, 36)
			btn.Position = UDim2.new(1, -144, 0.5, -18)
			btn.BackgroundColor3 = claimed and Color3.fromRGB(70, 70, 78) or (ready and Color3.fromRGB(45, 168, 88) or Color3.fromRGB(115, 82, 38))
			btn.Text = claimed and "รับแล้ว" or (ready and "กดรับฟรี!" or ("รอ " .. tostring(math.max(1, math.ceil((r.Minutes * 60 - elapsed) / 60))) .. " นาที"))
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.SourceSansBold
			btn.TextSize = 15
			btn.Parent = row
			addCorner(btn, 7)
			btn.MouseButton1Click:Connect(function()
				ActionRequest:FireServer({ action = "ClaimPlaytime", id = r.Id })
			end)
		end

		for _, q in ipairs(GameConfig.Quests) do
			local claimed = State.ClaimedQuests and State.ClaimedQuests[q.Id]
			local cur = (State.Stats and State.Stats[q.StatKey]) or 0
			local ready = cur >= q.Target

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -8, 0, 52)
			row.BackgroundColor3 = Color3.fromRGB(34, 42, 46)
			row.Parent = forgeScroll
			addCorner(row, 8)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -155, 1, 0)
			lbl.Position = UDim2.new(0, 12, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = q.Title .. " (" .. tostring(math.min(cur, q.Target)) .. "/" .. tostring(q.Target) .. ") | +" .. GameConfig.FormatNumber(q.Gold) .. " เหรียญ"
			lbl.TextColor3 = Color3.fromRGB(150, 235, 255)
			lbl.Font = Enum.Font.SourceSansBold
			lbl.TextSize = 15
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 134, 0, 36)
			btn.Position = UDim2.new(1, -144, 0.5, -18)
			btn.BackgroundColor3 = claimed and Color3.fromRGB(70, 70, 78) or (ready and Color3.fromRGB(45, 168, 88) or Color3.fromRGB(68, 88, 112))
			btn.Text = claimed and "สำเร็จแล้ว" or (ready and "รับรางวัล!" or "กำลังทำ")
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
			btn.Font = Enum.Font.SourceSansBold
			btn.TextSize = 15
			btn.Parent = row
			addCorner(btn, 7)
			btn.MouseButton1Click:Connect(function()
				ActionRequest:FireServer({ action = "ClaimQuest", id = q.Id })
			end)
		end
	end
end

for _, def in ipairs(TAB_DEFS) do
	local tb = Instance.new("TextButton")
	tb.Name = "Tab_" .. def.Key
	tb.Size = UDim2.new(0, 88, 0, 34)
	tb.BackgroundColor3 = Color3.fromRGB(48, 38, 44)
	tb.Text = def.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.SourceSansBold
	tb.TextSize = 13
	tb.Parent = tabBar
	addCorner(tb, 7)
	tabButtons[def.Key] = tb

	tb.MouseButton1Click:Connect(function()
		ActiveShopTab = def.Key
		rebuildForgeUI()
	end)
end

local function rebuildWarpUI()
	for _, child in ipairs(warpScroll:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for _, zone in ipairs(GameConfig.Zones) do
		local unlocked = State.Power >= zone.RequiredPower
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 68)
		row.BackgroundColor3 = unlocked and Color3.fromRGB(40, 36, 56) or Color3.fromRGB(34, 30, 36)
		row.Parent = warpScroll
		addCorner(row, 10)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -210, 0, 26)
		title.Position = UDim2.new(0, 12, 0, 8)
		title.BackgroundTransparency = 1
		title.Text = zone.Name
		title.TextColor3 = unlocked and Color3.fromRGB(255, 232, 130) or Color3.fromRGB(160, 160, 165)
		title.Font = Enum.Font.SourceSansBold
		title.TextSize = 16
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = row

		local req = Instance.new("TextLabel")
		req.Size = UDim2.new(1, -210, 0, 26)
		req.Position = UDim2.new(0, 12, 0, 34)
		req.BackgroundTransparency = 1
		req.Text = unlocked and zone.Subtitle or ("ล็อก | ต้องการพลัง: " .. GameConfig.FormatNumber(zone.RequiredPower))
		req.TextColor3 = unlocked and Color3.fromRGB(130, 240, 160) or Color3.fromRGB(240, 115, 115)
		req.Font = Enum.Font.Nunito
		req.TextSize = 13
		req.TextXAlignment = Enum.TextXAlignment.Left
		req.Parent = row

		local goBtn = Instance.new("TextButton")
		goBtn.Size = UDim2.new(0, 90, 0, 38)
		goBtn.Position = UDim2.new(1, -194, 0.5, -19)
		goBtn.BackgroundColor3 = unlocked and Color3.fromRGB(70, 132, 220) or Color3.fromRGB(65, 65, 72)
		goBtn.Text = "วาร์ปไป"
		goBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		goBtn.Font = Enum.Font.SourceSansBold
		goBtn.TextSize = 14
		goBtn.Parent = row
		addCorner(goBtn, 7)

		goBtn.MouseButton1Click:Connect(function()
			ActionRequest:FireServer({ action = "WarpZone", id = zone.Id })
			warpModal.Visible = false
		end)

		local autoBtn = Instance.new("TextButton")
		autoBtn.Size = UDim2.new(0, 92, 0, 38)
		autoBtn.Position = UDim2.new(1, -98, 0.5, -19)
		autoBtn.BackgroundColor3 = (SelectedFarmZoneId == zone.Id) and Color3.fromRGB(220, 140, 35) or Color3.fromRGB(52, 148, 86)
		autoBtn.Text = (SelectedFarmZoneId == zone.Id) and "กำลังฟาร์ม" or "ออโต้โซนนี้"
		autoBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		autoBtn.Font = Enum.Font.SourceSansBold
		autoBtn.TextSize = 13
		autoBtn.Parent = row
		addCorner(autoBtn, 7)

		autoBtn.MouseButton1Click:Connect(function()
			if not unlocked then
				showNotice("พลังยังไม่พอปลดล็อกโซนนี้!")
				return
			end
			SelectedFarmZoneId = zone.Id
			AutoTrainEnabled = false
			AutoFarmEnabled = true
			autoTrainBtn.Text = "ซ้อมอัตโนมัติ: ปิด"
			autoTrainBtn.BackgroundColor3 = Color3.fromRGB(38, 86, 110)
			autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: เปิด"
			autoFarmBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 78)
			ActionRequest:FireServer({ action = "WarpZone", id = zone.Id })
			warpModal.Visible = false
			rebuildWarpUI()
		end)
	end
end

local PORTAL_UNLOCK_COLORS = {
	[1] = Color3.fromRGB(95, 235, 125),
	[2] = Color3.fromRGB(185, 125, 255),
	[3] = Color3.fromRGB(75, 215, 255),
	[4] = Color3.fromRGB(255, 125, 65),
	[5] = Color3.fromRGB(255, 215, 65),
}

local function refreshWarpPortals()
	local hub = workspace:FindFirstChild("Hub")
	local portals = hub and hub:FindFirstChild("WarpPortals")
	if not portals then
		return
	end
	local currentPower = State.Power or 0
	for _, zone in ipairs(GameConfig.Zones) do
		local portalModel = portals:FindFirstChild("Portal_Zone" .. tostring(zone.Id))
		if portalModel then
			local unlocked = currentPower >= zone.RequiredPower
			local core = portalModel:FindFirstChild("PortalCore")
			local rune = portalModel:FindFirstChild("PortalFloorRune")
			local themeColor = PORTAL_UNLOCK_COLORS[zone.Id] or Color3.fromRGB(255, 215, 75)
			local lockedColor = Color3.fromRGB(150, 35, 45)

			if core and core:IsA("BasePart") then
				core.Color = unlocked and themeColor or lockedColor
				core.Transparency = unlocked and 0.25 or 0.48
				local light = core:FindFirstChildOfClass("PointLight")
				if light then
					light.Color = unlocked and themeColor or Color3.fromRGB(190, 45, 55)
				end
				local sign = core:FindFirstChild("PortalSign")
				if sign then
					local sub = sign:FindFirstChild("Sub", true)
					if sub and sub:IsA("TextLabel") then
						if unlocked then
							sub.Text = "ปลดล็อกแล้ว! เดินเข้าหรือกด [E] เพื่อวาร์ป"
							sub.TextColor3 = Color3.fromRGB(130, 255, 155)
						else
							sub.Text = "ล็อก | ต้องใช้พลัง " .. GameConfig.FormatNumber(zone.RequiredPower) .. " (มี " .. GameConfig.FormatNumber(currentPower) .. ")"
							sub.TextColor3 = Color3.fromRGB(255, 150, 135)
						end
					end
				end
			end
			if rune and rune:IsA("BasePart") then
				rune.Color = unlocked and themeColor or lockedColor
			end
		end
	end
end

local function refreshHUD()
	local sword = GameConfig.Swords[State.SwordId] or GameConfig.Swords[1]
	local dmg = GameConfig.GetPlayerDamage(State, false)
	goldLabel.Text = "เหรียญ: " .. GameConfig.FormatNumber(State.Gold)
	powerLabel.Text = "พลัง: " .. GameConfig.FormatNumber(State.Power)
	swordLabel.Text = sword.Name
	dmgLabel.Text = "ดาเมจ: " .. GameConfig.FormatNumber(dmg)
	rbLabel.Text = "จุติ: " .. tostring(State.Rebirths or 0)

	refreshWarpPortals()

	if forgeModal.Visible then
		rebuildForgeUI()
	end
	if warpModal.Visible then
		rebuildWarpUI()
	end
	if trainModal.Visible then
		rebuildTrainUI()
	end
end

local function spawnFloatingText(pos, text, color)
	if typeof(pos) ~= "Vector3" then
		return
	end
	local isCrit = string.find(tostring(text), "CRIT") ~= nil
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Position = pos + Vector3.new((math.random() - 0.5) * 1.8, 0.4, (math.random() - 0.5) * 1.8)
	anchor.Parent = workspace

	local bg = Instance.new("BillboardGui")
	bg.Size = UDim2.new(0, isCrit and 250 or 205, 0, isCrit and 58 or 46)
	bg.AlwaysOnTop = true
	bg.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.4, 0, 0.4, 0)
	lbl.Position = UDim2.new(0.3, 0, 0.3, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	lbl.TextStrokeColor3 = Color3.fromRGB(20, 10, 6)
	lbl.TextStrokeTransparency = 0.05
	lbl.Font = Enum.Font.SourceSansBold
	lbl.TextScaled = true
	lbl.Parent = bg

	TweenService:Create(lbl, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 0),
	}):Play()

	local tween = TweenService:Create(anchor, TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, isCrit and 4.8 or 3.8, 0),
	})
	tween:Play()

	task.delay(0.65, function()
		if lbl and lbl.Parent then
			TweenService:Create(lbl, TweenInfo.new(0.28), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
	task.delay(0.98, function()
		if anchor and anchor.Parent then
			anchor:Destroy()
		end
	end)
end

-- ============================================================================
-- ระบบอนิเมชันเคลื่อนไหว (ขับผ่าน Motor6D.C0 อ้างอิง BaseC0 เพื่อให้แสดงผลชัวร์ไม่โดน Animate ทับ!)
-- รองรับทั้ง R15 และ R6: ยืนหายใจ + โน้มตัววิ่ง + ฟันดาบคอมโบ 3 จังหวะเต็มวง + คลื่นดาบ
-- ============================================================================

local SwingAnimStart = 0
local SwingAnimDuration = 0.34
local SwingComboIndex = 0
local AnimClock = 0
local CachedChar = nil
local BaseC0Map = {}

local function getJointWithBase(char, names)
	if CachedChar ~= char then
		CachedChar = char
		table.clear(BaseC0Map)
	end
	for _, n in ipairs(names) do
		local j = char:FindFirstChild(n, true)
		if j and j:IsA("Motor6D") then
			if not BaseC0Map[j] then
				BaseC0Map[j] = j.C0
			end
			return j, BaseC0Map[j]
		end
	end
	return nil, nil
end

local function spawnClientSlashArc(comboIdx)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local swordCfg = GameConfig.Swords[State.SwordId] or GameConfig.Swords[1]
	local arcColor = swordCfg.BladeColor or Color3.fromRGB(255, 225, 110)
	if swordCfg.Tier == "Mythic" or swordCfg.Tier == "Legendary" then
		arcColor = Color3.fromRGB(255, 215, 70)
	elseif swordCfg.Tier == "Epic" then
		arcColor = Color3.fromRGB(190, 125, 255)
	end

	local tilt = 0
	if comboIdx == 1 then
		tilt = math.rad(-26)
	elseif comboIdx == 2 then
		tilt = math.rad(28)
	else
		tilt = math.rad(88)
	end

	local arcModel = Instance.new("Model")
	arcModel.Name = "ClientSlashArc"
	local originCF = hrp.CFrame * CFrame.new(0, 0.3, -1.6) * CFrame.Angles(0, 0, tilt)
	local radius = math.clamp((swordCfg.BladeLength or 3.5) * 0.98, 3.2, 6.4)

	local segs = {}
	for i = -3, 3 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.32, 0.18, 1.2)
		p.Color = arcColor
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.Transparency = 0.12 + math.abs(i) * 0.1
		local ang = math.rad(i * 18)
		p.CFrame = originCF * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -radius) * CFrame.Angles(0, math.rad(90), 0)
		p.Parent = arcModel
		table.insert(segs, { part = p, ang = ang, idx = i })
	end
	arcModel.Parent = workspace

	task.spawn(function()
		for step = 1, 6 do
			local frac = step / 6
			local rNow = radius + step * 0.28
			for _, s in ipairs(segs) do
				s.part.CFrame = originCF * CFrame.Angles(0, s.ang, 0) * CFrame.new(0, 0, -rNow) * CFrame.Angles(0, math.rad(90), 0)
				s.part.Transparency = math.clamp(0.15 + math.abs(s.idx) * 0.1 + frac * 0.85, 0, 1)
			end
			task.wait(0.022)
		end
		arcModel:Destroy()
	end)
end

RunService.RenderStepped:Connect(function(dt)
	AnimClock += dt
	local char = player.Character
	if not char then
		return
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
		return
	end

	local speed = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
	local isMoving = speed > 1.2
	local walkRatio = math.clamp(speed / 16, 0, 2.2)

	local rootJoint, rootBase = getJointWithBase(char, { "Root", "RootJoint" })
	local waist, waistBase = getJointWithBase(char, { "Waist" })
	local rShoulder, rShBase = getJointWithBase(char, { "RightShoulder", "Right Shoulder" })
	local lShoulder, lShBase = getJointWithBase(char, { "LeftShoulder", "Left Shoulder" })
	local rElbow, rElBase = getJointWithBase(char, { "RightElbow" })
	local lElbow, lElBase = getJointWithBase(char, { "LeftElbow" })

	local swordCfg = GameConfig.Swords[State.SwordId] or GameConfig.Swords[1]
	local isDual = (swordCfg.WeaponStyle == "Dual")

	-- 1) ท่ายืนถือดาบ & ท่าวิ่งโน้มตัว
	local rootOff = CFrame.new()
	local waistOff = CFrame.new()
	local rShOff = CFrame.Angles(math.rad(18), 0, math.rad(10))
	local lShOff = CFrame.Angles(math.rad(isDual and 18 or 4), 0, math.rad(-8))
	local rElOff = CFrame.Angles(math.rad(20), 0, 0)
	local lElOff = CFrame.Angles(math.rad(isDual and 20 or 8), 0, 0)

	if isMoving then
		local cycle = math.sin(AnimClock * (8.5 + walkRatio * 3.0))
		local lean = math.rad(math.clamp(walkRatio * 8, 4, 14))
		waistOff = CFrame.Angles(-lean, cycle * math.rad(6), 0)
		rShOff = CFrame.Angles(math.rad(12) + cycle * math.rad(14), 0, math.rad(14))
		lShOff = CFrame.Angles(-cycle * math.rad(16), 0, math.rad(-12))
	else
		local breath = math.sin(AnimClock * 2.8)
		waistOff = CFrame.Angles(math.rad(breath * 2), math.rad(-8), 0)
		rShOff = CFrame.Angles(math.rad(24 + breath * 4), math.rad(-8), math.rad(14))
		lShOff = CFrame.Angles(math.rad(isDual and 24 or 6) - math.rad(breath * 3), math.rad(8), math.rad(-12))
	end

	-- 2) ท่าฟันดาบคอมโบ 3 จังหวะ (จังหวะ 1 หมุนตัว 360° / จังหวะ 2 เอนตัวตวัด / จังหวะ 3 กระโดดตีลังกาหน้า 360° ฟันผ่ากลาง!)
	local swingElapsed = os.clock() - SwingAnimStart
	local activeDur = (SwingComboIndex == 3) and 0.44 or SwingAnimDuration
	local lerpAlpha = 0.25
	if swingElapsed < activeDur then
		lerpAlpha = 0.72
		local t = math.clamp(swingElapsed / activeDur, 0, 1)
		local p = 1 - (1 - t) * (1 - t)
		local s = math.sin(t * math.pi)

		if SwingComboIndex == 1 then
			-- จังหวะ 1: หมุนตัว 360° ฟันเฉียงรอบวง
			rootOff = CFrame.new(0, s * 0.55, 0) * CFrame.Angles(math.rad(-10 * s), -p * math.pi * 2, 0)
			waistOff = CFrame.Angles(math.rad(-10 * s), math.rad(-30 + p * 60), 0)
			rShOff = CFrame.Angles(math.rad(120 - p * 155), math.rad(-40 + p * 85), math.rad(35 - p * 65))
			rElOff = CFrame.Angles(math.rad(28 * (1 - s * 0.5)), 0, 0)
		elseif SwingComboIndex == 2 then
			-- จังหวะ 2: เอนตัวตวัดดาบเฉียงขึ้น
			rootOff = CFrame.new(0, s * 0.75, -s * 0.4) * CFrame.Angles(math.rad(14 * s), math.rad(48 - p * 96), math.rad(-16 * s))
			waistOff = CFrame.Angles(math.rad(8 * s), math.rad(35 - p * 70), 0)
			if isDual then
				lShOff = CFrame.Angles(math.rad(135 - p * 175), math.rad(40 - p * 85), math.rad(-35 + p * 65))
			else
				rShOff = CFrame.Angles(math.rad(-45 + p * 185), math.rad(55 - p * 115), math.rad(-40 + p * 75))
			end
		else
			-- จังหวะ 3: กระโดดตีลังกาหน้า 360° ฟันผ่ากลาง! (เห็นชัดทุกอวตารรวมถึง Skinned Mesh!)
			local flipJumpY = math.sin(t * math.pi) * 2.6
			local flipAngle = -p * math.pi * 2
			rootOff = CFrame.new(0, flipJumpY, -s * 0.65) * CFrame.Angles(flipAngle, 0, 0)
			waistOff = CFrame.Angles(math.rad(20 - p * 45), 0, 0)
			rShOff = CFrame.Angles(math.rad(175 - p * 215), math.rad(-12), math.rad(18 - p * 30))
			rElOff = CFrame.Angles(math.rad(14), 0, 0)
			if isDual then
				lShOff = CFrame.Angles(math.rad(175 - p * 215), math.rad(12), math.rad(-18 + p * 30))
			else
				lShOff = CFrame.Angles(math.rad(95 - p * 120), math.rad(22), math.rad(-20))
			end
		end
	end

	if rootJoint and rootBase then
		rootJoint.C0 = rootJoint.C0:Lerp(rootBase * rootOff, lerpAlpha)
	end
	if waist and waistBase then
		waist.C0 = waist.C0:Lerp(waistBase * waistOff, lerpAlpha)
	end
	if rShoulder and rShBase then
		rShoulder.C0 = rShoulder.C0:Lerp(rShBase * rShOff, lerpAlpha)
	end
	if lShoulder and lShBase then
		lShoulder.C0 = lShoulder.C0:Lerp(lShBase * lShOff, lerpAlpha)
	end
	if rElbow and rElBase then
		rElbow.C0 = rElbow.C0:Lerp(rElBase * rElOff, lerpAlpha)
	end
	if lElbow and lElBase then
		lElbow.C0 = lElbow.C0:Lerp(lElBase * lElOff, lerpAlpha)
	end
end)

local CachedAnimChar = nil
local CachedSlashTracks = {}

local function playCharacterSlashTrack(char, comboIdx)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	if CachedAnimChar ~= char then
		CachedAnimChar = char
		table.clear(CachedSlashTracks)
		local ids = (hum.RigType == Enum.HumanoidRigType.R6)
			and { "rbxassetid://129967390", "rbxassetid://129967478", "rbxassetid://129967390" }
			or { "rbxassetid://522635514", "rbxassetid://522638767", "rbxassetid://522635514" }
		for i, animId in ipairs(ids) do
			local anim = Instance.new("Animation")
			anim.AnimationId = animId
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action4
				track.Looped = false
				CachedSlashTracks[i] = track
			end
		end
	end
	local track = CachedSlashTracks[comboIdx] or CachedSlashTracks[1]
	if track then
		for _, t in ipairs(CachedSlashTracks) do
			if t.IsPlaying then
				t:Stop(0.05)
			end
		end
		track:Play(0.05, 1, comboIdx == 3 and 1.35 or 1.15)
	end
end

local function findBone(char, names)
	for _, n in ipairs(names) do
		local b = char:FindFirstChild(n, true)
		if b and b:IsA("Bone") then
			return b
		end
	end
	return nil
end

local function playLocalSwingAnim()
	SwingComboIndex = (SwingComboIndex % 3) + 1
	SwingAnimStart = os.clock()
	playSFX("swing")
	spawnClientSlashArc(SwingComboIndex)

	local char = player.Character
	if char then
		playCharacterSlashTrack(char, SwingComboIndex)

		-- รองรับ Skinned Mesh / Dynamic Avatar ที่ใช้ Bone ด้วย
		local rArmBone = findBone(char, { "RightUpperArm", "RightShoulder", "UpperArm_R" })
		if rArmBone then
			task.spawn(function()
				local startT = os.clock()
				while os.clock() - startT < 0.28 and rArmBone and rArmBone.Parent do
					local t = (os.clock() - startT) / 0.28
					local p = 1 - (1 - t) * (1 - t)
					rArmBone.Transform = CFrame.Angles(math.rad(120 - p * 170), math.rad(-25 + p * 60), math.rad(25 - p * 50))
					RunService.RenderStepped:Wait()
				end
				if rArmBone and rArmBone.Parent then
					rArmBone.Transform = CFrame.new()
				end
			end)
		end
	end

	-- เหวี่ยงตัวดาบในมือแบบต่อเนื่องตลอดจังหวะฟัน
	for _, modelName in ipairs({ "ThaiSwordModel", "ThaiSwordOffhand" }) do
		local sword = char and char:FindFirstChild(modelName)
		local handle = sword and sword:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChild("SwordHandWeld")
		if weld then
			if not BaseC0Map[weld] then
				BaseC0Map[weld] = weld.C0
			end
			local baseC0 = BaseC0Map[weld]
			local combo = SwingComboIndex
			task.spawn(function()
				local startT = os.clock()
				local dur = 0.28
				while os.clock() - startT < dur and weld and weld.Parent do
					local t = math.clamp((os.clock() - startT) / dur, 0, 1)
					local swingArc = math.sin(t * math.pi)
					local tiltZ = (combo == 1) and (-45 * swingArc) or ((combo == 2) and (45 * swingArc) or 0)
					weld.C0 = baseC0 * CFrame.Angles(math.rad(95 * swingArc), math.rad(25 * swingArc), math.rad(tiltZ))
					RunService.RenderStepped:Wait()
				end
				if weld and weld.Parent then
					weld.C0 = baseC0
				end
			end)
		end
	end
end

local function findNearestTarget(maxDist)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return "Air", nil
	end

	local bestType, bestModel, bestDist = "Air", nil, maxDist or 18

	local monsters = workspace:FindFirstChild("Monsters")
	if monsters then
		for _, m in ipairs(monsters:GetChildren()) do
			if m:IsA("Model") and m:GetAttribute("Alive") then
				local r = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
				if r then
					local d = (hrp.Position - r.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestType = "Monster"
						bestModel = m
					end
				end
			end
		end
	end

	local dummies = workspace:FindFirstChild("TrainingDummies")
	if dummies then
		for _, dm in ipairs(dummies:GetChildren()) do
			if dm:IsA("Model") then
				local r = dm.PrimaryPart or dm:FindFirstChildWhichIsA("BasePart")
				if r then
					local d = (hrp.Position - r.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestType = "Dummy"
						bestModel = dm
					end
				end
			end
		end
	end

	return bestType, bestModel
end

local function trySwing(explicitType, explicitTarget)
	local now = os.clock()
	local cd = GameConfig.GetSwingCooldown(State.SpeedLevel, State.SwordId, State.AmuletId)
	if now - LastClientSwing < cd then
		return
	end
	LastClientSwing = now
	playLocalSwingAnim()

	if explicitType and explicitTarget then
		SwingRequest:FireServer({ targetType = explicitType, targetModel = explicitTarget })
	else
		local tType, tModel = findNearestTarget(20)
		SwingRequest:FireServer({ targetType = tType, targetModel = tModel })
	end
end

-- ============================================================================
-- เชื่อมต่อปุ่มและ Events
-- ============================================================================

forgeBtn.MouseButton1Click:Connect(function()
	warpModal.Visible = false
	forgeModal.Visible = not forgeModal.Visible
	if forgeModal.Visible then
		rebuildForgeUI()
	end
end)

robuxBtn.MouseButton1Click:Connect(function()
	warpModal.Visible = false
	ActiveShopTab = "Robux"
	forgeModal.Visible = true
	rebuildForgeUI()
end)

forgeClose.MouseButton1Click:Connect(function()
	forgeModal.Visible = false
end)

warpBtn.MouseButton1Click:Connect(function()
	forgeModal.Visible = false
	warpModal.Visible = not warpModal.Visible
	if warpModal.Visible then
		rebuildWarpUI()
	end
	if trainModal.Visible then
		rebuildTrainUI()
	end
end)

warpClose.MouseButton1Click:Connect(function()
	warpModal.Visible = false
end)

hubBtn.MouseButton1Click:Connect(function()
	AutoFarmEnabled = false
	autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: ปิด"
	autoFarmBtn.BackgroundColor3 = Color3.fromRGB(110, 40, 40)
	ActionRequest:FireServer({ action = "WarpHub" })
end)

autoFarmBtn.MouseButton1Click:Connect(function()
	AutoFarmEnabled = not AutoFarmEnabled
	if AutoFarmEnabled then
		AutoTrainEnabled = false
		autoTrainBtn.Text = "ซ้อมอัตโนมัติ: ปิด"
		autoTrainBtn.BackgroundColor3 = Color3.fromRGB(38, 86, 110)
		autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: เปิด"
		autoFarmBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 78)
		showNotice("เปิดระบบฟาร์มมอนสเตอร์อัตโนมัติ!")
	else
		autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: ปิด"
		autoFarmBtn.BackgroundColor3 = Color3.fromRGB(110, 40, 40)
		showNotice("ปิดระบบฟาร์มอัตโนมัติแล้ว")
	end
end)

autoTrainBtn.MouseButton1Click:Connect(function()
	forgeModal.Visible = false
	warpModal.Visible = false
	trainModal.Visible = not trainModal.Visible
	if trainModal.Visible then
		rebuildTrainUI()
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		trySwing()
	end
end)

SyncState.OnClientEvent:Connect(function(newData)
	if type(newData) == "table" then
		State = newData
		refreshHUD()
	end
end)

CombatFeedback.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.notice then
		showNotice(info.notice)
		local n = tostring(info.notice)
		if string.find(n, "วาร์ป") then
			playSFX("warp")
		elseif string.find(n, "ล็อก") or string.find(n, "ไม่พอ") or string.find(n, "ยังไม่ถึง") then
			playSFX("error")
		elseif string.find(n, "อัปเกรด") or string.find(n, "ซื้อ") or string.find(n, "สุ่มได้") or string.find(n, "จุติ") then
			playSFX("upgrade")
		elseif string.find(n, "กำจัด") or string.find(n, "ปราบ") then
			playSFX("kill")
		end
	end
	if info.text and info.position then
		local t = tostring(info.text)
		if string.find(t, "CRIT") then
			playSFX("crit")
		elseif string.find(t, "เหรียญ") then
			playSFX("kill")
		else
			playSFX("hit")
		end
		spawnFloatingText(info.position, info.text, info.color)
	end
end)

OpenForge.OnClientEvent:Connect(function()
	warpModal.Visible = false
	ActiveShopTab = "Weapons"
	forgeModal.Visible = true
	rebuildForgeUI()
end)

OpenGacha.OnClientEvent:Connect(function()
	warpModal.Visible = false
	ActiveShopTab = "Amulets"
	forgeModal.Visible = true
	rebuildForgeUI()
end)

-- ============================================================================
-- ลูป Auto-Train และ Auto-Farm
-- ============================================================================

local function getBestUnlockedZone()
	if SelectedFarmZoneId then
		local z = GameConfig.Zones[SelectedFarmZoneId]
		if z and State.Power >= z.RequiredPower then
			return z
		end
	end
	local best = GameConfig.Zones[1]
	for _, z in ipairs(GameConfig.Zones) do
		if State.Power >= z.RequiredPower then
			best = z
		end
	end
	return best
end

local function getBestUnlockedDummy()
	local dummiesFolder = workspace:FindFirstChild("TrainingDummies")
	if not dummiesFolder then
		return nil
	end
	if SelectedTrainDummyTier then
		local chosen = dummiesFolder:FindFirstChild("Dummy_" .. tostring(SelectedTrainDummyTier))
		if chosen and chosen:IsA("Model") then
			local req = chosen:GetAttribute("RequiredPower") or 0
			if State.Power >= req then
				return chosen
			end
		end
	end
	local bestModel = nil
	local bestTier = -1
	for _, dm in ipairs(dummiesFolder:GetChildren()) do
		if dm:IsA("Model") then
			local req = dm:GetAttribute("RequiredPower") or 0
			local tier = dm:GetAttribute("DummyTier") or 0
			if State.Power >= req and tier > bestTier then
				bestTier = tier
				bestModel = dm
			end
		end
	end
	return bestModel
end

task.spawn(function()
	while true do
		task.wait(0.14)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if hrp and hum and hum.Health > 0 then
			if AutoTrainEnabled then
				local dummy = getBestUnlockedDummy()
				if dummy then
					local dRoot = dummy.PrimaryPart or dummy:FindFirstChildWhichIsA("BasePart")
					if dRoot then
						local dist = (hrp.Position - dRoot.Position).Magnitude
						if dist > 165 then
							ActionRequest:FireServer({ action = "WarpHub" })
							task.wait(0.4)
						elseif dist > 8 then
							hum:MoveTo(dRoot.Position + Vector3.new(-4.5, 0, 0))
						else
							hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(dRoot.Position.X, hrp.Position.Y, dRoot.Position.Z))
							trySwing("Dummy", dummy)
						end
					end
				end

			elseif AutoFarmEnabled then
				local targetZone = getBestUnlockedZone()
				local distToZone = (hrp.Position - targetZone.Center).Magnitude
				if distToZone > 105 then
					ActionRequest:FireServer({ action = "WarpZone", id = targetZone.Id })
					task.wait(0.4)
				else
					local monsters = workspace:FindFirstChild("Monsters")
					local nearestMonster = nil
					local nearestDist = math.huge
					if monsters then
						for _, m in ipairs(monsters:GetChildren()) do
							if m:IsA("Model") and m:GetAttribute("Alive") and m:GetAttribute("ZoneId") == targetZone.Id then
								local r = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
								if r then
									local d = (hrp.Position - r.Position).Magnitude
									if d < nearestDist then
										nearestDist = d
										nearestMonster = m
									end
								end
							end
						end
					end

					if nearestMonster then
						local mRoot = nearestMonster.PrimaryPart or nearestMonster:FindFirstChild("HumanoidRootPart")
						if mRoot then
							if nearestDist > 10 then
								hum:MoveTo(mRoot.Position)
							else
								hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(mRoot.Position.X, hrp.Position.Y, mRoot.Position.Z))
								trySwing("Monster", nearestMonster)
							end
						end
					end
				end
			end
		end
	end
end)

refreshHUD()
