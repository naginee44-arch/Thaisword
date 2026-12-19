-- ClientController.luau (StarterPlayer.StarterPlayerScripts.ClientController)
-- UI แนวไทยครบชุด: 5 แท็บโรงตีดาบ (อาวุธ/ชุดเกราะ/รองเท้า/เปิดผอบเครื่องราง/อัปเกรด&จุติ) + ฟาร์มอัตโนมัติ + ซ้อมอัตโนมัติ + วาร์ป 5 โซน

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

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
	s.Parent = inst
	return s
end

-- แถบสถานะด้านบน
local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.Size = UDim2.new(0, 720, 0, 56)
topBar.Position = UDim2.new(0.5, -360, 0, 12)
topBar.BackgroundColor3 = Color3.fromRGB(26, 20, 24)
topBar.BackgroundTransparency = 0.12
topBar.Parent = screenGui
addCorner(topBar, 12)
addStroke(topBar, Color3.fromRGB(228, 178, 62), 2)

local topLayout = Instance.new("UIListLayout")
topLayout.FillDirection = Enum.FillDirection.Horizontal
topLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
topLayout.VerticalAlignment = Enum.VerticalAlignment.Center
topLayout.Padding = UDim.new(0, 10)
topLayout.Parent = topBar

local function createStatLabel(name, defaultText, textColor, width)
	local lbl = Instance.new("TextLabel")
	lbl.Name = name
	lbl.Size = UDim2.new(0, width or 132, 0, 40)
	lbl.BackgroundColor3 = Color3.fromRGB(40, 30, 34)
	lbl.Text = defaultText
	lbl.TextColor3 = textColor
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextSize = 14
	lbl.TextWrapped = true
	lbl.Parent = topBar
	addCorner(lbl, 8)
	return lbl
end

local goldLabel = createStatLabel("GoldLabel", "เหรียญ: 0", Color3.fromRGB(255, 220, 75), 130)
local powerLabel = createStatLabel("PowerLabel", "พลัง: 0", Color3.fromRGB(110, 230, 255), 130)
local swordLabel = createStatLabel("SwordLabel", "ดาบไม้ซ้อม", Color3.fromRGB(255, 245, 220), 175)
local dmgLabel = createStatLabel("DmgLabel", "ดาเมจ: 10", Color3.fromRGB(255, 130, 100), 125)
local rbLabel = createStatLabel("RebirthLabel", "จุติ: 0", Color3.fromRGB(215, 145, 255), 95)

-- แถบแจ้งเตือนตรงกลางบน
local noticeLabel = Instance.new("TextLabel")
noticeLabel.Name = "NoticeLabel"
noticeLabel.Size = UDim2.new(0, 560, 0, 40)
noticeLabel.Position = UDim2.new(0.5, -280, 0, 76)
noticeLabel.BackgroundColor3 = Color3.fromRGB(35, 24, 20)
noticeLabel.BackgroundTransparency = 0.12
noticeLabel.Text = ""
noticeLabel.TextColor3 = Color3.fromRGB(255, 232, 130)
noticeLabel.Font = Enum.Font.FredokaOne
noticeLabel.TextSize = 15
noticeLabel.TextWrapped = true
noticeLabel.Visible = false
noticeLabel.Parent = screenGui
addCorner(noticeLabel, 10)
addStroke(noticeLabel, Color3.fromRGB(240, 190, 65), 1.5)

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

-- แถบปุ่มควบคุมด้านล่าง
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomBar"
bottomBar.Size = UDim2.new(0, 860, 0, 62)
bottomBar.Position = UDim2.new(0.5, -430, 1, -76)
bottomBar.BackgroundColor3 = Color3.fromRGB(24, 18, 22)
bottomBar.BackgroundTransparency = 0.15
bottomBar.Parent = screenGui
addCorner(bottomBar, 14)
addStroke(bottomBar, Color3.fromRGB(228, 178, 62), 2)

local bottomLayout = Instance.new("UIListLayout")
bottomLayout.FillDirection = Enum.FillDirection.Horizontal
bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
bottomLayout.Padding = UDim.new(0, 8)
bottomLayout.Parent = bottomBar

local function createActionButton(text, bgColor)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 132, 0, 44)
	btn.BackgroundColor3 = bgColor
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.FredokaOne
	btn.TextSize = 13
	btn.TextWrapped = true
	btn.Parent = bottomBar
	addCorner(btn, 9)
	addStroke(btn, Color3.fromRGB(255, 220, 110), 1.2)
	return btn
end

local autoFarmBtn = createActionButton("ฟาร์มอัตโนมัติ: ปิด", Color3.fromRGB(110, 40, 40))
local autoTrainBtn = createActionButton("ซ้อมอัตโนมัติ: ปิด", Color3.fromRGB(38, 86, 110))
local forgeBtn = createActionButton("โรงตีดาบ / ร้านค้า", Color3.fromRGB(170, 110, 28))
local robuxBtn = createActionButton("ร้าน x2 (Robux)", Color3.fromRGB(36, 148, 86))
local warpBtn = createActionButton("วาร์ป 5 โซน", Color3.fromRGB(88, 52, 138))
local hubBtn = createActionButton("กลับลานกลาง", Color3.fromRGB(46, 128, 72))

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
forgeTitle.Font = Enum.Font.FredokaOne
forgeTitle.TextSize = 21
forgeTitle.TextXAlignment = Enum.TextXAlignment.Left
forgeTitle.Parent = forgeModal

local forgeClose = Instance.new("TextButton")
forgeClose.Size = UDim2.new(0, 34, 0, 34)
forgeClose.Position = UDim2.new(1, -44, 0, 10)
forgeClose.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
forgeClose.Text = "X"
forgeClose.TextColor3 = Color3.fromRGB(255, 255, 255)
forgeClose.Font = Enum.Font.FredokaOne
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
warpTitle.Font = Enum.Font.FredokaOne
warpTitle.TextSize = 20
warpTitle.TextXAlignment = Enum.TextXAlignment.Left
warpTitle.Parent = warpModal

local warpClose = Instance.new("TextButton")
warpClose.Size = UDim2.new(0, 34, 0, 34)
warpClose.Position = UDim2.new(1, -44, 0, 10)
warpClose.BackgroundColor3 = Color3.fromRGB(165, 45, 45)
warpClose.Text = "X"
warpClose.TextColor3 = Color3.fromRGB(255, 255, 255)
warpClose.Font = Enum.Font.FredokaOne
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
		title.Font = Enum.Font.FredokaOne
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
		btn.Font = Enum.Font.FredokaOne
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
		curText.Font = Enum.Font.FredokaOne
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
		rollBtn.Font = Enum.Font.FredokaOne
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
			lbl.Font = Enum.Font.FredokaOne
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
			info.Font = Enum.Font.FredokaOne
			info.TextSize = 15
			info.TextXAlignment = Enum.TextXAlignment.Left
			info.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(0, 144, 0, 38)
			btn.Position = UDim2.new(1, -154, 0.5, -19)
			btn.Font = Enum.Font.FredokaOne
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
		rbInfo.Font = Enum.Font.FredokaOne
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
		rbBtn.Font = Enum.Font.FredokaOne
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
		sec1.Font = Enum.Font.FredokaOne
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
			title.Font = Enum.Font.FredokaOne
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
			btn.Font = Enum.Font.FredokaOne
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
		sec2.Font = Enum.Font.FredokaOne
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
			title.Font = Enum.Font.FredokaOne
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
			btn.Font = Enum.Font.FredokaOne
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
	end
end

for _, def in ipairs(TAB_DEFS) do
	local tb = Instance.new("TextButton")
	tb.Name = "Tab_" .. def.Key
	tb.Size = UDim2.new(0, 102, 0, 34)
	tb.BackgroundColor3 = Color3.fromRGB(48, 38, 44)
	tb.Text = def.Label
	tb.TextColor3 = Color3.fromRGB(255, 255, 255)
	tb.Font = Enum.Font.FredokaOne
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
		title.Font = Enum.Font.FredokaOne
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
		goBtn.Font = Enum.Font.FredokaOne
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
		autoBtn.Font = Enum.Font.FredokaOne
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
					local sub = sign:FindFirstChild("Sub")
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
	lbl.Font = Enum.Font.FredokaOne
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
-- ระบบอนิเมชันเคลื่อนไหว (ยืนหายใจ + เดิน/วิ่งพลิ้ว + ฟันดาบคอมโบ 3 จังหวะ + คลื่นดาบ)
-- รองรับทั้ง R15 และ R6 โดยปรับ Motor6D.Transform แบบเรียลไทม์
-- ============================================================================

local SwingAnimStart = 0
local SwingAnimDuration = 0.28
local SwingComboIndex = 0
local AnimClock = 0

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
		tilt = math.rad(88) -- ฟันผ่ากลางแนวตั้ง
	end

	local arcModel = Instance.new("Model")
	arcModel.Name = "ClientSlashArc"
	local originCF = hrp.CFrame * CFrame.new(0, 0.3, -1.5) * CFrame.Angles(0, 0, tilt)
	local radius = math.clamp((swordCfg.BladeLength or 3.5) * 0.95, 3.0, 6.2)

	local segs = {}
	for i = -3, 3 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.28, 0.16, 1.15)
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
			local rNow = radius + step * 0.25
			for _, s in ipairs(segs) do
				s.part.CFrame = originCF * CFrame.Angles(0, s.ang, 0) * CFrame.new(0, 0, -rNow) * CFrame.Angles(0, math.rad(90), 0)
				s.part.Transparency = math.clamp(0.15 + math.abs(s.idx) * 0.1 + frac * 0.85, 0, 1)
			end
			task.wait(0.022)
		end
		arcModel:Destroy()
	end)
end

local function findJoint(char, names)
	for _, n in ipairs(names) do
		local j = char:FindFirstChild(n, true)
		if j and j:IsA("Motor6D") then
			return j
		end
	end
	return nil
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

	local waist = findJoint(char, { "Waist", "RootJoint" })
	local rShoulder = findJoint(char, { "RightShoulder", "Right Shoulder" })
	local lShoulder = findJoint(char, { "LeftShoulder", "Left Shoulder" })
	local rElbow = findJoint(char, { "RightElbow" })
	local lElbow = findJoint(char, { "LeftElbow" })
	local rHip = findJoint(char, { "RightHip", "Right Hip" })
	local lHip = findJoint(char, { "LeftHip", "Left Hip" })
	local rKnee = findJoint(char, { "RightKnee" })
	local lKnee = findJoint(char, { "LeftKnee" })

	local swordCfg = GameConfig.Swords[State.SwordId] or GameConfig.Swords[1]
	local isDual = (swordCfg.WeaponStyle == "Dual")

	-- 1) ท่ายืนหายใจ + ท่าเดิน/วิ่งที่ลื่นไหล
	local waistCF = CFrame.new()
	local rArmCF = CFrame.Angles(math.rad(14), 0, math.rad(8))
	local lArmCF = CFrame.Angles(math.rad(10), 0, math.rad(-8))
	local rElbowCF = CFrame.Angles(math.rad(18), 0, 0)
	local lElbowCF = CFrame.Angles(math.rad(14), 0, 0)

	if isMoving then
		local strideFreq = 8.5 + walkRatio * 3.2
		local cycle = math.sin(AnimClock * strideFreq)
		local bob = math.abs(math.cos(AnimClock * strideFreq)) * 0.14 * math.min(walkRatio, 1.5)
		local lean = math.rad(math.clamp(walkRatio * 9, 4, 15))
		waistCF = CFrame.new(0, bob, 0) * CFrame.Angles(-lean, cycle * math.rad(7), cycle * math.rad(3))
		rArmCF = CFrame.Angles(cycle * math.rad(32) + math.rad(12), 0, math.rad(10))
		lArmCF = CFrame.Angles(-cycle * math.rad(36), 0, math.rad(-10))
		rElbowCF = CFrame.Angles(math.rad(28 + math.max(0, cycle) * 18), 0, 0)
		lElbowCF = CFrame.Angles(math.rad(24 + math.max(0, -cycle) * 18), 0, 0)

		if rHip then
			rHip.Transform = rHip.Transform:Lerp(CFrame.Angles(-cycle * math.rad(38 * math.min(walkRatio, 1.4)), 0, 0), 0.35)
		end
		if lHip then
			lHip.Transform = lHip.Transform:Lerp(CFrame.Angles(cycle * math.rad(38 * math.min(walkRatio, 1.4)), 0, 0), 0.35)
		end
		if rKnee then
			rKnee.Transform = rKnee.Transform:Lerp(CFrame.Angles(math.rad(-math.max(0, cycle) * 32), 0, 0), 0.35)
		end
		if lKnee then
			lKnee.Transform = lKnee.Transform:Lerp(CFrame.Angles(math.rad(-math.max(0, -cycle) * 32), 0, 0), 0.35)
		end
	else
		local breath = math.sin(AnimClock * 2.6)
		waistCF = CFrame.new(0, breath * 0.04, 0) * CFrame.Angles(math.rad(breath * 1.5), math.rad(-6), 0)
		rArmCF = CFrame.Angles(math.rad(22 + breath * 3), math.rad(-10), math.rad(12))
		lArmCF = CFrame.Angles(math.rad(isDual and 22 or 8) - math.rad(breath * 2), math.rad(10), math.rad(-12))
	end

	-- 2) ท่าฟันดาบคอมโบ 3 จังหวะ (ฟันเฉียงขวา -> ตวัดกลับซ้าย -> ฟันผ่ากลาง!)
	local swingElapsed = os.clock() - SwingAnimStart
	if swingElapsed < SwingAnimDuration then
		local t = math.clamp(swingElapsed / SwingAnimDuration, 0, 1)
		local s = math.sin(t * math.pi)
		local p = 1 - (1 - t) * (1 - t)

		if SwingComboIndex == 1 then
			waistCF = waistCF * CFrame.Angles(math.rad(-8 * s), math.rad(-38 + p * 82), 0)
			rArmCF = CFrame.Angles(math.rad(115 - p * 145), math.rad(-35 + p * 75), math.rad(30 - p * 55))
			rElbowCF = CFrame.Angles(math.rad(35 * (1 - s * 0.5)), 0, 0)
			if isDual then
				lArmCF = CFrame.Angles(math.rad(-25 + s * 45), math.rad(20), math.rad(-25))
			end
		elseif SwingComboIndex == 2 then
			waistCF = waistCF * CFrame.Angles(math.rad(6 * s), math.rad(42 - p * 86), 0)
			if isDual then
				lArmCF = CFrame.Angles(math.rad(110 - p * 140), math.rad(35 - p * 75), math.rad(-30 + p * 55))
				rArmCF = CFrame.Angles(math.rad(-20 + s * 35), math.rad(-20), math.rad(22))
			else
				rArmCF = CFrame.Angles(math.rad(-35 + p * 155), math.rad(45 - p * 95), math.rad(-35 + p * 65))
				rElbowCF = CFrame.Angles(math.rad(25), 0, 0)
			end
		else
			waistCF = waistCF * CFrame.Angles(math.rad(18 - p * 44), math.rad(12 * s), 0)
			rArmCF = CFrame.Angles(math.rad(155 - p * 185), math.rad(-15), math.rad(18 - p * 30))
			rElbowCF = CFrame.Angles(math.rad(18), 0, 0)
			if isDual then
				lArmCF = CFrame.Angles(math.rad(155 - p * 185), math.rad(15), math.rad(-18 + p * 30))
				lElbowCF = CFrame.Angles(math.rad(18), 0, 0)
			else
				lArmCF = CFrame.Angles(math.rad(75 - p * 95), math.rad(25), math.rad(-20))
			end
		end
	end

	if waist then
		waist.Transform = waist.Transform:Lerp(waistCF, 0.45)
	end
	if rShoulder then
		rShoulder.Transform = rShoulder.Transform:Lerp(rArmCF, 0.55)
	end
	if lShoulder then
		lShoulder.Transform = lShoulder.Transform:Lerp(lArmCF, 0.55)
	end
	if rElbow then
		rElbow.Transform = rElbow.Transform:Lerp(rElbowCF, 0.5)
	end
	if lElbow then
		lElbow.Transform = lElbow.Transform:Lerp(lElbowCF, 0.5)
	end
end)

local function playLocalSwingAnim()
	SwingComboIndex = (SwingComboIndex % 3) + 1
	SwingAnimStart = os.clock()
	spawnClientSlashArc(SwingComboIndex)

	local char = player.Character
	for _, modelName in ipairs({ "ThaiSwordModel", "ThaiSwordOffhand" }) do
		local sword = char and char:FindFirstChild(modelName)
		local handle = sword and sword:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChild("SwordHandWeld")
		if weld then
			local baseC0 = weld.C0
			local tiltZ = (SwingComboIndex == 1) and -35 or ((SwingComboIndex == 2) and 35 or 0)
			task.spawn(function()
				weld.C0 = baseC0 * CFrame.Angles(math.rad(75), 0, math.rad(tiltZ))
				task.wait(0.14)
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
	AutoTrainEnabled = not AutoTrainEnabled
	if AutoTrainEnabled then
		AutoFarmEnabled = false
		autoFarmBtn.Text = "ฟาร์มอัตโนมัติ: ปิด"
		autoFarmBtn.BackgroundColor3 = Color3.fromRGB(110, 40, 40)
		autoTrainBtn.Text = "ซ้อมอัตโนมัติ: เปิด"
		autoTrainBtn.BackgroundColor3 = Color3.fromRGB(45, 165, 78)
		showNotice("เปิดระบบซ้อมฟันดาบอัตโนมัติที่ลานกลาง!")
	else
		autoTrainBtn.Text = "ซ้อมอัตโนมัติ: ปิด"
		autoTrainBtn.BackgroundColor3 = Color3.fromRGB(38, 86, 110)
		showNotice("ปิดระบบซ้อมอัตโนมัติแล้ว")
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
	end
	if info.text and info.position then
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
						if dist > 85 then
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
