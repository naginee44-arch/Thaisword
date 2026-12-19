-- GameServer.luau (ServerScriptService.GameServer)
-- เซิร์ฟเวอร์หลัก: อาวุธไทย 10 ขั้น, ชุดเกราะ 7 ขั้น, รองเท้า 7 ขั้น, เปิดผอบเครื่องราง, จุติ, หุ่นซ้อม 5 ขั้น, มอน+บอส 5 โซน

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))

-- สร้าง RemoteEvents
local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not Remotes then
	Remotes = Instance.new("Folder")
	Remotes.Name = "Remotes"
	Remotes.Parent = ReplicatedStorage
end

local function getOrCreateRemote(name)
	local existing = Remotes:FindFirstChild(name)
	if existing then
		return existing
	end
	local re = Instance.new("RemoteEvent")
	re.Name = name
	re.Parent = Remotes
	return re
end

local SwingRequest = getOrCreateRemote("SwingRequest")
local ActionRequest = getOrCreateRemote("ActionRequest")
local SyncState = getOrCreateRemote("SyncState")
local CombatFeedback = getOrCreateRemote("CombatFeedback")
local OpenForge = getOrCreateRemote("OpenForge")
local OpenGacha = getOrCreateRemote("OpenGacha")

local MonstersFolder = workspace:FindFirstChild("Monsters")
if not MonstersFolder then
	MonstersFolder = Instance.new("Folder")
	MonstersFolder.Name = "Monsters"
	MonstersFolder.Parent = workspace
end

local dataStore = nil
pcall(function()
	dataStore = DataStoreService:GetDataStore("ThaiSwordRPG_v2")
end)

local PlayerData = {}
local LastSwingTime = {}

local function getDefaultData()
	return {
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
		Passes = {
			X2Gold = false,
			X2Power = false,
			X2Damage = false,
			VIP = false,
		},
		GoldBoostUntil = 0,
		PowerBoostUntil = 0,
	}
end

local function getGoldPassMult(data)
	local passes = data.Passes or {}
	local m = (passes.X2Gold and 2 or 1) * (passes.VIP and 1.5 or 1)
	if (data.GoldBoostUntil or 0) > os.time() then
		m = m * 2
	end
	return m
end

local function getPowerPassMult(data)
	local passes = data.Passes or {}
	local m = (passes.X2Power and 2 or 1) * (passes.VIP and 1.5 or 1)
	if (data.PowerBoostUntil or 0) > os.time() then
		m = m * 2
	end
	return m
end

local function updateLeaderstats(player, data)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	local goldVal = ls:FindFirstChild("เหรียญ")
	local powerVal = ls:FindFirstChild("พลัง")
	local swordVal = ls:FindFirstChild("อาวุธ")
	local rbVal = ls:FindFirstChild("จุติ")
	if goldVal then
		goldVal.Value = math.floor(data.Gold)
	end
	if powerVal then
		powerVal.Value = math.floor(data.Power)
	end
	if swordVal then
		local sword = GameConfig.Swords[data.SwordId] or GameConfig.Swords[1]
		swordVal.Value = sword.Name
	end
	if rbVal then
		rbVal.Value = math.floor(data.Rebirths or 0)
	end
end

local function syncPlayer(player)
	local data = PlayerData[player.UserId]
	if not data then
		return
	end
	updateLeaderstats(player, data)
	SyncState:FireClient(player, data)
end

-- ============================================================================
-- ระบบตกแต่งตัวละคร: อาวุธ 10 แบบ, ชุดเกราะ/ออร่า, รองเท้า/ความเร็ววิ่ง, เครื่องรางลอย
-- ============================================================================

local function weldParts(p0, p1, c0)
	local w = Instance.new("Weld")
	w.Part0 = p0
	w.Part1 = p1
	w.C0 = c0
	w.Parent = p0
	return w
end

local function buildWeaponOnHand(character, hand, swordCfg, modelName)
	local model = Instance.new("Model")
	model.Name = modelName

	local style = swordCfg.WeaponStyle or "Sword"
	local handleLen = (style == "Polearm" or style == "Trident") and 3.4 or 1.15

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.26, handleLen, 0.26)
	handle.Color = swordCfg.HiltColor
	handle.Material = Enum.Material.Wood
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = model

	local guard = Instance.new("Part")
	guard.Name = "Guard"
	guard.Size = style == "Trident" and Vector3.new(1.3, 0.24, 0.32) or Vector3.new(0.72, 0.24, 0.42)
	guard.Color = swordCfg.GuardColor
	guard.Material = Enum.Material.Metal
	guard.CanCollide = false
	guard.Massless = true
	guard.Parent = model
	weldParts(handle, guard, CFrame.new(0, handleLen * 0.5 + 0.1, 0))

	local bladeLen = swordCfg.BladeLength or 3.6
	local bladeWidth = style == "Cleaver" and 0.62 or 0.36
	local blade = Instance.new("Part")
	blade.Name = "Blade"
	blade.Size = Vector3.new(0.18, bladeLen, bladeWidth)
	blade.Color = swordCfg.BladeColor
	blade.Material = swordCfg.Material
	blade.CanCollide = false
	blade.Massless = true
	blade.Parent = model
	weldParts(handle, blade, CFrame.new(0, handleLen * 0.5 + 0.15 + bladeLen * 0.5, 0))

	if style == "Trident" then
		-- ปลายสามง่ามซ้าย-ขวา
		for _, side in ipairs({ -0.55, 0.55 }) do
			local prong = Instance.new("Part")
			prong.Name = "Prong"
			prong.Size = Vector3.new(0.16, 1.8, 0.16)
			prong.Color = swordCfg.BladeColor
			prong.Material = swordCfg.Material
			prong.CanCollide = false
			prong.Massless = true
			prong.Parent = model
			weldParts(handle, prong, CFrame.new(side, handleLen * 0.5 + 1.1, 0))
		end
	else
		local tip = Instance.new("WedgePart")
		tip.Name = "Tip"
		tip.Size = Vector3.new(0.18, 0.72, bladeWidth)
		tip.Color = swordCfg.BladeColor
		tip.Material = swordCfg.Material
		tip.CanCollide = false
		tip.Massless = true
		tip.Parent = model
		weldParts(handle, tip, CFrame.new(0, handleLen * 0.5 + 0.15 + bladeLen + 0.36, 0))
	end

	if swordCfg.Glow then
		local light = Instance.new("PointLight")
		light.Color = swordCfg.GlowColor or swordCfg.BladeColor
		light.Brightness = 2.2
		light.Range = 13
		light.Parent = blade
	end

	if swordCfg.Particles then
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(swordCfg.GlowColor or swordCfg.BladeColor, Color3.fromRGB(255, 255, 255))
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.36),
			NumberSequenceKeypoint.new(1, 0),
		})
		pe.Lifetime = NumberRange.new(0.25, 0.55)
		pe.Rate = 26
		pe.Speed = NumberRange.new(1.5, 4)
		pe.SpreadAngle = Vector2.new(40, 40)
		pe.Parent = blade
	end

	model.PrimaryPart = handle
	model.Parent = character

	local handWeld = Instance.new("Weld")
	handWeld.Name = "SwordHandWeld"
	handWeld.Part0 = hand
	handWeld.Part1 = handle
	if hand.Name == "Right Arm" or hand.Name == "Left Arm" then
		handWeld.C0 = CFrame.new(0, -1.0, -0.35) * CFrame.Angles(math.rad(-90), 0, 0)
	else
		handWeld.C0 = CFrame.new(0, -0.15, -0.25) * CFrame.Angles(math.rad(-90), 0, 0)
	end
	handWeld.Parent = handle
end

local function applyCharacterGear(character, data)
	if not character then
		return
	end

	-- ล้างของเก่า
	for _, oldName in ipairs({ "ThaiSwordModel", "ThaiSwordOffhand", "ThaiArmorVisual", "ThaiAmuletOrb" }) do
		local old = character:FindFirstChild(oldName)
		if old then
			old:Destroy()
		end
	end

	-- 1) อาวุธ
	local swordCfg = GameConfig.Swords[data.SwordId] or GameConfig.Swords[1]
	local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
	if rightHand then
		buildWeaponOnHand(character, rightHand, swordCfg, "ThaiSwordModel")
	end
	if swordCfg.WeaponStyle == "Dual" then
		local leftHand = character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm")
		if leftHand then
			buildWeaponOnHand(character, leftHand, swordCfg, "ThaiSwordOffhand")
		end
	end

	-- 2) ชุดเกราะ / ออร่า / ชฎา
	local armorCfg = GameConfig.Armors[data.ArmorId] or GameConfig.Armors[1]
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	if hrp then
		local armorFolder = Instance.new("Folder")
		armorFolder.Name = "ThaiArmorVisual"
		armorFolder.Parent = character

		if armorCfg.HasAura then
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(armorCfg.Color, armorCfg.AccentColor)
			pe.LightEmission = 0.85
			pe.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.45),
				NumberSequenceKeypoint.new(1, 0),
			})
			pe.Lifetime = NumberRange.new(0.5, 0.9)
			pe.Rate = 18
			pe.Speed = NumberRange.new(1, 3)
			pe.SpreadAngle = Vector2.new(180, 180)
			pe.Parent = hrp
			-- เก็บ reference ไว้ลบตอนเปลี่ยนชุด
			pe.Name = "ArmorAura"
		end

		if armorCfg.HasCrown and head then
			local crown = Instance.new("Part")
			crown.Name = "ThaiCrown"
			crown.Size = Vector3.new(1.1, 1.5, 1.1)
			crown.Color = Color3.fromRGB(255, 210, 55)
			crown.Material = Enum.Material.Neon
			crown.CanCollide = false
			crown.Massless = true
			crown.Parent = armorFolder
			weldParts(head, crown, CFrame.new(0, 1.15, 0))
		end
	end

	-- 3) รองเท้า -> WalkSpeed + VIP +6 + ฝุ่นประกายวิ่ง
	local bootsCfg = GameConfig.Boots[data.BootsId] or GameConfig.Boots[1]
	local vipSpeed = (data.Passes and data.Passes.VIP) and 6 or 0
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = (bootsCfg.WalkSpeed or 16) + vipSpeed
	end
	if hrp then
		local oldTrail = hrp:FindFirstChild("BootsParticles")
		if oldTrail then
			oldTrail:Destroy()
		end
		if bootsCfg.TrailColor then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "BootsParticles"
			pe.Color = ColorSequence.new(bootsCfg.TrailColor, Color3.fromRGB(255, 255, 255))
			pe.LightEmission = 0.9
			pe.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(1, 0),
			})
			pe.Lifetime = NumberRange.new(0.25, 0.45)
			pe.Rate = 16
			pe.Speed = NumberRange.new(0.5, 2)
			pe.Parent = hrp
		end
	end

	-- 4) เครื่องรางลอยข้างไหล่ (Amulet)
	local amulet = GameConfig.GetAmuletById(data.AmuletId)
	if amulet and hrp then
		local orb = Instance.new("Part")
		orb.Name = "ThaiAmuletOrb"
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(1.1, 1.1, 1.1)
		orb.Color = amulet.Color
		orb.Material = Enum.Material.Neon
		orb.CanCollide = false
		orb.Massless = true
		orb.Parent = character

		local light = Instance.new("PointLight")
		light.Color = amulet.Color
		light.Brightness = 1.6
		light.Range = 9
		light.Parent = orb

		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.new(0, 110, 0, 26)
		bg.StudsOffset = Vector3.new(0, 1.1, 0)
		bg.AlwaysOnTop = true
		bg.Parent = orb

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = amulet.Name
		lbl.TextColor3 = amulet.Color
		lbl.TextStrokeTransparency = 0.2
		lbl.Font = Enum.Font.GothamBold
		lbl.TextScaled = true
		lbl.Parent = bg

		weldParts(hrp, orb, CFrame.new(2.2, 1.8, 0.8))
	end
end

local function spawnSlashEffect(position, color, radiusScale)
	local r = radiusScale or 1
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(1.2 * r, 1.2 * r, 1.2 * r)
	part.Color = color or Color3.fromRGB(255, 235, 130)
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 0.25
	part.Position = position
	part.Parent = workspace

	task.spawn(function()
		for i = 1, 6 do
			part.Size = part.Size + Vector3.new(0.6 * r, 0.6 * r, 0.6 * r)
			part.Transparency = 0.25 + (i * 0.12)
			task.wait(0.03)
		end
		part:Destroy()
	end)
end

-- ============================================================================
-- ระบบมอนสเตอร์ & บอสประจำโซน 5 โซน
-- ============================================================================

local function pickWeighted(list)
	local total = 0
	for _, item in ipairs(list) do
		total += (item.Weight or 50)
	end
	local roll = math.random() * total
	local acc = 0
	for _, item in ipairs(list) do
		acc += (item.Weight or 50)
		if roll <= acc then
			return item
		end
	end
	return list[1]
end

local function updateMonsterBillboard(monsterModel)
	local head = monsterModel:FindFirstChild("Head")
	if not head then
		return
	end
	local bg = head:FindFirstChild("HealthBillboard")
	if not bg then
		return
	end
	local curHp = monsterModel:GetAttribute("CurrentHealth") or 0
	local maxHp = monsterModel:GetAttribute("MaxHealth") or 1
	local hpBack = bg:FindFirstChild("HPBack")
	if hpBack then
		local fill = hpBack:FindFirstChild("Fill")
		local hpText = hpBack:FindFirstChild("HPText")
		if fill then
			fill.Size = UDim2.new(math.clamp(curHp / maxHp, 0, 1), 0, 1, 0)
		end
		if hpText then
			hpText.Text = GameConfig.FormatNumber(curHp) .. " / " .. GameConfig.FormatNumber(maxHp)
		end
	end
end

local function spawnMonsterInZone(zoneCfg)
	local mCfg = pickWeighted(zoneCfg.Monsters)
	local scale = mCfg.Scale or 1
	local tall = mCfg.TallMultiplier or 1

	local angle = math.random() * math.pi * 2
	local dist = math.random(8, zoneCfg.SpawnRadius)
	local spawnPos = zoneCfg.Center + Vector3.new(math.cos(angle) * dist, 3.2 * scale * tall, math.sin(angle) * dist)

	local model = Instance.new("Model")
	model.Name = "Monster_Z" .. tostring(zoneCfg.Id) .. "_" .. mCfg.Name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.2 * scale, 2.8 * scale * tall, 1.3 * scale)
	root.Color = mCfg.BodyColor
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = CFrame.new(spawnPos)
	root.Anchored = true
	root.CanCollide = false
	root.Parent = model

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.6 * scale, 1.6 * scale, 1.6 * scale)
	head.Color = mCfg.HeadColor
	head.Material = Enum.Material.SmoothPlastic
	head.CFrame = root.CFrame * CFrame.new(0, (1.4 * scale * tall) + (0.9 * scale), 0)
	head.Anchored = true
	head.CanCollide = false
	head.Parent = model

	for _, xOff in ipairs({ -0.35 * scale, 0.35 * scale }) do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Size = Vector3.new(0.28 * scale, 0.28 * scale, 0.15 * scale)
		eye.Color = mCfg.IsBoss and Color3.fromRGB(255, 45, 45) or Color3.fromRGB(255, 240, 100)
		eye.Material = Enum.Material.Neon
		eye.CFrame = head.CFrame * CFrame.new(xOff, 0.15 * scale, -0.78 * scale)
		eye.Anchored = true
		eye.CanCollide = false
		eye.Parent = model
	end

	if mCfg.IsGiant or mCfg.IsBoss then
		local crown = Instance.new("Part")
		crown.Name = "ThaiCrown"
		crown.Size = Vector3.new(1.1 * scale, 1.5 * scale, 1.1 * scale)
		crown.Color = mCfg.AccentColor
		crown.Material = Enum.Material.Neon
		crown.CFrame = head.CFrame * CFrame.new(0, 1.45 * scale, 0)
		crown.Anchored = true
		crown.CanCollide = false
		crown.Parent = model
	end

	for _, side in ipairs({ -1, 1 }) do
		local arm = Instance.new("Part")
		arm.Name = side == -1 and "LeftArm" or "RightArm"
		arm.Size = Vector3.new(0.8 * scale, 2.3 * scale * math.min(tall, 1.8), 0.8 * scale)
		arm.Color = mCfg.AccentColor
		arm.Material = Enum.Material.SmoothPlastic
		arm.CFrame = root.CFrame * CFrame.new(side * 1.55 * scale, 0.3 * scale * tall, 0)
		arm.Anchored = true
		arm.CanCollide = false
		arm.Parent = model
	end

	for _, side in ipairs({ -1, 1 }) do
		local leg = Instance.new("Part")
		leg.Name = side == -1 and "LeftLeg" or "RightLeg"
		leg.Size = Vector3.new(0.9 * scale, 2.0 * scale * tall, 0.9 * scale)
		leg.Color = mCfg.BodyColor
		leg.Material = Enum.Material.SmoothPlastic
		leg.CFrame = root.CFrame * CFrame.new(side * 0.55 * scale, -2.2 * scale * tall, 0)
		leg.Anchored = true
		leg.CanCollide = false
		leg.Parent = model
	end

	local bg = Instance.new("BillboardGui")
	bg.Name = "HealthBillboard"
	bg.Size = UDim2.new(0, 190, 0, 54)
	bg.StudsOffset = Vector3.new(0, 2.6 * scale, 0)
	bg.AlwaysOnTop = true
	bg.MaxDistance = 120
	bg.Parent = head

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = mCfg.Name
	nameLabel.TextColor3 = mCfg.IsBoss and Color3.fromRGB(255, 215, 70) or Color3.fromRGB(255, 255, 255)
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextScaled = true
	nameLabel.Parent = bg

	local hpBack = Instance.new("Frame")
	hpBack.Name = "HPBack"
	hpBack.Size = UDim2.new(0.92, 0, 0.38, 0)
	hpBack.Position = UDim2.new(0.04, 0, 0.55, 0)
	hpBack.BackgroundColor3 = Color3.fromRGB(35, 35, 40)
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = hpBack

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = mCfg.IsBoss and Color3.fromRGB(255, 95, 35) or Color3.fromRGB(220, 55, 55)
	fill.BorderSizePixel = 0
	fill.Parent = hpBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = fill

	local hpText = Instance.new("TextLabel")
	hpText.Name = "HPText"
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.TextStrokeTransparency = 0.3
	hpText.Font = Enum.Font.GothamBold
	hpText.TextScaled = true
	hpText.ZIndex = 2
	hpText.Parent = hpBack

	model.PrimaryPart = root
	model:SetAttribute("ZoneId", zoneCfg.Id)
	model:SetAttribute("MonsterName", mCfg.Name)
	model:SetAttribute("MaxHealth", mCfg.MaxHealth)
	model:SetAttribute("CurrentHealth", mCfg.MaxHealth)
	model:SetAttribute("GoldReward", mCfg.GoldReward)
	model:SetAttribute("PowerReward", mCfg.PowerReward)
	model:SetAttribute("IsGhost", mCfg.IsGhost == true)
	model:SetAttribute("Alive", true)

	model.Parent = MonstersFolder
	updateMonsterBillboard(model)

	task.spawn(function()
		local phase = math.random() * math.pi * 2
		local basePivot = model:GetPivot()
		while model.Parent and model:GetAttribute("Alive") do
			phase += 0.08
			local bob = math.sin(phase) * 0.25
			model:PivotTo(basePivot * CFrame.new(0, bob, 0) * CFrame.Angles(0, math.sin(phase * 0.35) * 0.3, 0))
			task.wait(0.05)
		end
	end)

	return model
end

for _, zoneCfg in ipairs(GameConfig.Zones) do
	for _ = 1, zoneCfg.MaxMonsters do
		spawnMonsterInZone(zoneCfg)
	end
end

local PortalTouchDebounce = {}

local function warpPlayerToHub(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = CFrame.new(GameConfig.HubSpawn)
		CombatFeedback:FireClient(player, { notice = "วาร์ปกลับลานกลางหมู่บ้านไทยแล้ว" })
		return true
	end
	return false
end

local function tryWarpPlayerToZone(player, zoneId)
	local data = PlayerData[player.UserId]
	local zoneCfg = zoneId and GameConfig.Zones[zoneId]
	if not data or not zoneCfg then
		return false
	end
	if data.Power < zoneCfg.RequiredPower then
		CombatFeedback:FireClient(player, {
			notice = "ล็อก! ด่าน " .. tostring(zoneCfg.Id) .. " (" .. zoneCfg.Name .. ") ต้องใช้พลังอย่างน้อย "
				.. GameConfig.FormatNumber(zoneCfg.RequiredPower)
				.. " (ตอนนี้มี " .. GameConfig.FormatNumber(data.Power) .. ")",
		})
		return false
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = CFrame.new(zoneCfg.WarpPosition)
		CombatFeedback:FireClient(player, {
			notice = "วาร์ปไปยังด่าน " .. tostring(zoneCfg.Id) .. ": " .. zoneCfg.Name .. " แล้ว!",
		})
		return true
	end
	return false
end

-- เชื่อมต่อ ProximityPrompt ที่โรงตีดาบ / ซุ้มเปิดผอบ / ซุ้มประตูวาร์ป 5 ด่าน และตั้งค่าหุ่นซ้อมในฐานกลาง
task.spawn(function()
	local hub = workspace:WaitForChild("Hub", 10)
	if hub then
		for _, desc in ipairs(hub:GetDescendants()) do
			if desc:IsA("ProximityPrompt") then
				if desc.Name == "ForgePrompt" then
					desc.Triggered:Connect(function(player)
						OpenForge:FireClient(player)
					end)
				elseif desc.Name == "GachaPrompt" then
					desc.Triggered:Connect(function(player)
						OpenGacha:FireClient(player)
					end)
				else
					local zoneStr = string.match(desc.Name, "^WarpPortalPrompt_(%d+)$")
					if zoneStr then
						local zId = tonumber(zoneStr)
						desc.Triggered:Connect(function(player)
							tryWarpPlayerToZone(player, zId)
						end)
					end
				end
			end
		end

		local portalsFolder = hub:FindFirstChild("WarpPortals")
		if portalsFolder then
			for _, zoneCfg in ipairs(GameConfig.Zones) do
				local portalModel = portalsFolder:FindFirstChild("Portal_Zone" .. tostring(zoneCfg.Id))
				local core = portalModel and portalModel:FindFirstChild("PortalCore")
				if core and core:IsA("BasePart") then
					local zId = zoneCfg.Id
					core.Touched:Connect(function(hit)
						local char = hit and hit.Parent
						local player = char and Players:GetPlayerFromCharacter(char)
						if not player then
							return
						end
						local now = os.clock()
						if (PortalTouchDebounce[player.UserId] or 0) > now then
							return
						end
						PortalTouchDebounce[player.UserId] = now + 1.4
						tryWarpPlayerToZone(player, zId)
					end)
				end
			end
		end
	end

	local zonesFolder = workspace:FindFirstChild("MonsterZones")
	if zonesFolder then
		for _, desc in ipairs(zonesFolder:GetDescendants()) do
			if desc:IsA("ProximityPrompt") and desc.Name == "ReturnHubPrompt" then
				desc.Triggered:Connect(function(player)
					warpPlayerToHub(player)
				end)
			elseif desc:IsA("BasePart") and desc.Name == "ReturnCore" then
				desc.Touched:Connect(function(hit)
					local char = hit and hit.Parent
					local player = char and Players:GetPlayerFromCharacter(char)
					if not player then
						return
					end
					local now = os.clock()
					if (PortalTouchDebounce[player.UserId] or 0) > now then
						return
					end
					PortalTouchDebounce[player.UserId] = now + 1.4
					warpPlayerToHub(player)
				end)
			end
		end
	end

	local dummiesFolder = workspace:WaitForChild("TrainingDummies", 10)
	if dummiesFolder then
		for _, cfg in ipairs(GameConfig.TrainingDummies) do
			local dm = dummiesFolder:FindFirstChild("Dummy_" .. tostring(cfg.Tier))
			if dm and dm:IsA("Model") then
				dm:SetAttribute("DummyTier", cfg.Tier)
				dm:SetAttribute("RequiredPower", cfg.RequiredPower)
				dm:SetAttribute("PowerGain", cfg.PowerGain)
				dm:SetAttribute("DisplayName", cfg.Name)
				local torso = dm:FindFirstChild("Torso")
				if torso and torso:IsA("BasePart") then
					dm.PrimaryPart = torso
				end
			end
		end
	end
end)

-- ============================================================================
-- จัดการผู้เล่นเข้า-ออกเกม
-- ============================================================================

Players.PlayerAdded:Connect(function(player)
	local data = getDefaultData()
	if dataStore then
		local ok, saved = pcall(function()
			return dataStore:GetAsync("p_" .. tostring(player.UserId))
		end)
		if ok and type(saved) == "table" then
			data.Gold = tonumber(saved.Gold) or 0
			data.Power = tonumber(saved.Power) or 0
			data.SwordId = math.clamp(tonumber(saved.SwordId) or 1, 1, #GameConfig.Swords)
			data.ArmorId = math.clamp(tonumber(saved.ArmorId) or 1, 1, #GameConfig.Armors)
			data.BootsId = math.clamp(tonumber(saved.BootsId) or 1, 1, #GameConfig.Boots)
			data.AmuletId = tostring(saved.AmuletId or "")
			data.AttackLevel = tonumber(saved.AttackLevel) or 0
			data.SpeedLevel = tonumber(saved.SpeedLevel) or 0
			data.GoldLevel = tonumber(saved.GoldLevel) or 0
			data.Rebirths = tonumber(saved.Rebirths) or 0
			if type(saved.Passes) == "table" then
				for k, v in pairs(saved.Passes) do
					data.Passes[k] = v == true
				end
			end
			data.GoldBoostUntil = tonumber(saved.GoldBoostUntil) or 0
			data.PowerBoostUntil = tonumber(saved.PowerBoostUntil) or 0
		end
	end

	-- ตรวจสอบ GamePass จริงจาก MarketplaceService
	for _, gp in ipairs(GameConfig.GamePasses) do
		if gp.GamePassId and gp.GamePassId > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.GamePassId)
			end)
			if ok and owns then
				data.Passes[gp.Key] = true
			end
		end
	end

	PlayerData[player.UserId] = data

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player

	local goldVal = Instance.new("IntValue")
	goldVal.Name = "เหรียญ"
	goldVal.Value = math.floor(data.Gold)
	goldVal.Parent = ls

	local powerVal = Instance.new("IntValue")
	powerVal.Name = "พลัง"
	powerVal.Value = math.floor(data.Power)
	powerVal.Parent = ls

	local swordVal = Instance.new("StringValue")
	swordVal.Name = "อาวุธ"
	swordVal.Value = (GameConfig.Swords[data.SwordId] or GameConfig.Swords[1]).Name
	swordVal.Parent = ls

	local rbVal = Instance.new("IntValue")
	rbVal.Name = "จุติ"
	rbVal.Value = math.floor(data.Rebirths)
	rbVal.Parent = ls

	player.CharacterAdded:Connect(function(character)
		task.wait(0.3)
		local pData = PlayerData[player.UserId]
		if pData then
			applyCharacterGear(character, pData)
			syncPlayer(player)
		end
	end)

	task.delay(0.5, function()
		syncPlayer(player)
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	local data = PlayerData[player.UserId]
	if data and dataStore then
		pcall(function()
			dataStore:SetAsync("p_" .. tostring(player.UserId), data)
		end)
	end
	PlayerData[player.UserId] = nil
	LastSwingTime[player.UserId] = nil
end)

-- ============================================================================
-- ฟังก์ชันสร้างดาเมจมอนสเตอร์ (รองรับ คริติคอล, 2 ฮิต, AoE, โบนัสตีผี, พิษ DoT)
-- ============================================================================

local function damageMonster(player, data, monsterModel, damageAmount, isCrit, isPoison)
	if not monsterModel or not monsterModel.Parent or not monsterModel:GetAttribute("Alive") then
		return
	end
	local mRoot = monsterModel.PrimaryPart or monsterModel:FindFirstChild("HumanoidRootPart")
	if not mRoot then
		return
	end

	local curHp = (monsterModel:GetAttribute("CurrentHealth") or 1) - damageAmount
	monsterModel:SetAttribute("CurrentHealth", math.max(0, curHp))
	updateMonsterBillboard(monsterModel)

	local textPrefix = isPoison and "พิษ -" or (isCrit and "CRIT! -" or "-")
	local color = isPoison and Color3.fromRGB(90, 255, 140)
		or (isCrit and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(255, 110, 80))

	CombatFeedback:FireClient(player, {
		text = textPrefix .. GameConfig.FormatNumber(damageAmount),
		color = color,
		position = mRoot.Position + Vector3.new(0, 3.0, 0),
	})

	if curHp <= 0 then
		monsterModel:SetAttribute("Alive", false)
		local armor = GameConfig.Armors[data.ArmorId] or GameConfig.Armors[1]
		local amulet = GameConfig.GetAmuletById(data.AmuletId)
		local rebirthMult = 1 + ((data.Rebirths or 0) * 1.5)

		local goldMult = (1 + (data.GoldLevel * GameConfig.Upgrades.Gold.BonusPerLevel) + (amulet and amulet.GoldBonus or 0))
			* (armor.GoldMultiplier or 1)
			* rebirthMult
			* getGoldPassMult(data)
		local powerMult = (armor.PowerMultiplier or 1) * rebirthMult * getPowerPassMult(data)

		local goldGain = math.floor((monsterModel:GetAttribute("GoldReward") or 10) * goldMult)
		local powerGain = math.floor((monsterModel:GetAttribute("PowerReward") or 5) * powerMult)

		data.Gold += goldGain
		data.Power += powerGain
		syncPlayer(player)

		CombatFeedback:FireClient(player, {
			text = "+" .. GameConfig.FormatNumber(goldGain) .. " เหรียญ  +" .. GameConfig.FormatNumber(powerGain) .. " พลัง",
			color = Color3.fromRGB(255, 225, 70),
			position = mRoot.Position + Vector3.new(0, 4.8, 0),
		})

		local zoneId = monsterModel:GetAttribute("ZoneId") or 1
		local zoneCfg = GameConfig.Zones[zoneId]
		local deathPos = mRoot.Position
		monsterModel:Destroy()
		spawnSlashEffect(deathPos, Color3.fromRGB(255, 215, 65), 1.4)

		if zoneCfg then
			task.delay(2.5, function()
				spawnMonsterInZone(zoneCfg)
			end)
		end
	end
end

-- ============================================================================
-- รับคำสั่งฟันดาบ
-- ============================================================================

SwingRequest.OnServerEvent:Connect(function(player, payload)
	local data = PlayerData[player.UserId]
	if not data then
		return
	end
	local character = player.Character
	local hrp = character and character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end

	local now = os.clock()
	local cooldown = GameConfig.GetSwingCooldown(data.SpeedLevel, data.SwordId, data.AmuletId)
	if LastSwingTime[player.UserId] and (now - LastSwingTime[player.UserId]) < (cooldown * 0.8) then
		return
	end
	LastSwingTime[player.UserId] = now

	local swordCfg = GameConfig.Swords[data.SwordId] or GameConfig.Swords[1]
	local armorCfg = GameConfig.Armors[data.ArmorId] or GameConfig.Armors[1]
	local rebirthMult = 1 + ((data.Rebirths or 0) * 1.5)

	local targetType = type(payload) == "table" and payload.targetType or "Air"
	local targetModel = type(payload) == "table" and payload.targetModel or nil

	-- 1) ฟันหุ่นซ้อมในฐานกลาง
	if targetType == "Dummy" and typeof(targetModel) == "Instance" then
		local dummiesFolder = workspace:FindFirstChild("TrainingDummies")
		if dummiesFolder and targetModel:IsDescendantOf(dummiesFolder) then
			local dummyRoot = targetModel.PrimaryPart or targetModel:FindFirstChildWhichIsA("BasePart")
			if dummyRoot and (hrp.Position - dummyRoot.Position).Magnitude <= 18 then
				local reqPower = targetModel:GetAttribute("RequiredPower") or 0
				if data.Power < reqPower then
					CombatFeedback:FireClient(player, {
						notice = "ต้องการพลังอย่างน้อย " .. GameConfig.FormatNumber(reqPower) .. " เพื่อซ้อมหุ่นนี้!",
					})
					return
				end

				local baseGain = targetModel:GetAttribute("PowerGain") or 5
				local swordBonus = 1 + (data.SwordId - 1) * 0.35
				local gain = math.max(1, math.floor(baseGain * swordBonus * (armorCfg.PowerMultiplier or 1) * rebirthMult * getPowerPassMult(data)))
				data.Power += gain
				syncPlayer(player)

				spawnSlashEffect(dummyRoot.Position + Vector3.new(0, 1.5, 0), swordCfg.GlowColor or swordCfg.BladeColor, 1.0)
				CombatFeedback:FireClient(player, {
					text = "+" .. GameConfig.FormatNumber(gain) .. " พลัง",
					color = Color3.fromRGB(110, 235, 255),
					position = dummyRoot.Position + Vector3.new(0, 3.2, 0),
				})
				return
			end
		end
	end

	-- 2) ฟันมอนสเตอร์
	if targetType == "Monster" and typeof(targetModel) == "Instance" and targetModel:IsDescendantOf(MonstersFolder) then
		if not targetModel:GetAttribute("Alive") then
			return
		end
		local mRoot = targetModel.PrimaryPart or targetModel:FindFirstChild("HumanoidRootPart")
		if not mRoot or (hrp.Position - mRoot.Position).Magnitude > 24 then
			return
		end

		local zoneId = targetModel:GetAttribute("ZoneId") or 1
		local zoneCfg = GameConfig.Zones[zoneId]
		if zoneCfg and data.Power < zoneCfg.RequiredPower then
			CombatFeedback:FireClient(player, {
				notice = "ต้องมีพลังอย่างน้อย " .. GameConfig.FormatNumber(zoneCfg.RequiredPower) .. " เพื่อตีมอนโซนนี้!",
			})
			return
		end

		local hits = swordCfg.Hits or 1
		local aoeRadius = swordCfg.AoERadius or 0
		local originPos = mRoot.Position

		spawnSlashEffect(originPos + Vector3.new(0, 1.2, 0), swordCfg.GlowColor or Color3.fromRGB(255, 225, 90), aoeRadius > 0 and 1.8 or 1.0)

		-- เป้าหมายที่จะโดนตี (ตัวหลัก + AoE ถ้าอาวุธมี)
		local targets = { targetModel }
		if aoeRadius > 0 then
			for _, other in ipairs(MonstersFolder:GetChildren()) do
				if other ~= targetModel and other:IsA("Model") and other:GetAttribute("Alive") and other:GetAttribute("ZoneId") == zoneId then
					local oRoot = other.PrimaryPart or other:FindFirstChild("HumanoidRootPart")
					if oRoot and (oRoot.Position - originPos).Magnitude <= aoeRadius then
						table.insert(targets, other)
					end
				end
			end
		end

		for _, tModel in ipairs(targets) do
			local isGhost = tModel:GetAttribute("IsGhost") == true
			for _ = 1, hits do
				if not tModel.Parent or not tModel:GetAttribute("Alive") then
					break
				end
				local isCrit = math.random() < (swordCfg.CritChance or 0.05)
				local dmg = GameConfig.GetPlayerDamage(data, isGhost)
				if isCrit then
					dmg = math.floor(dmg * 2)
				end
				damageMonster(player, data, tModel, dmg, isCrit, false)
			end

			-- กริชพญานาค / ดาบสุริยันจันทรา: พิษ DoT
			if (swordCfg.PoisonDPS or 0) > 0 and tModel.Parent and tModel:GetAttribute("Alive") then
				local poisonDmg = math.max(1, math.floor(GameConfig.GetPlayerDamage(data, isGhost) * swordCfg.PoisonDPS))
				task.delay(0.6, function()
					if tModel.Parent and tModel:GetAttribute("Alive") and PlayerData[player.UserId] then
						damageMonster(player, PlayerData[player.UserId], tModel, poisonDmg, false, true)
					end
				end)
			end
		end
		return
	end

	-- 3) ฟันอากาศ
	data.Power += math.max(1, math.floor(1 * rebirthMult))
	syncPlayer(player)
end)

-- ============================================================================
-- รับคำสั่งซื้ออาวุธ, ชุดเกราะ, รองเท้า, เปิดผอบเครื่องราง, อัปเกรด, จุติ, วาร์ป
-- ============================================================================

ActionRequest.OnServerEvent:Connect(function(player, payload)
	if type(payload) ~= "table" then
		return
	end
	local data = PlayerData[player.UserId]
	if not data then
		return
	end

	local action = payload.action

	if action == "BuySword" then
		local targetId = tonumber(payload.id)
		local cfg = targetId and GameConfig.Swords[targetId]
		if not cfg then
			return
		end
		if targetId <= data.SwordId then
			CombatFeedback:FireClient(player, { notice = "คุณมีอาวุธระดับนี้หรือสูงกว่าแล้ว!" })
			return
		end
		if targetId > data.SwordId + 1 then
			CombatFeedback:FireClient(player, { notice = "กรุณาอัปเกรดอาวุธตามลำดับขั้นก่อน!" })
			return
		end
		if data.Gold < cfg.Cost then
			CombatFeedback:FireClient(player, { notice = "เหรียญไม่พอ! ต้องการ " .. GameConfig.FormatNumber(cfg.Cost) .. " เหรียญ" })
			return
		end
		data.Gold -= cfg.Cost
		data.SwordId = targetId
		applyCharacterGear(player.Character, data)
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "ได้รับอาวุธใหม่: " .. cfg.Name .. " [" .. cfg.Tier .. "]!" })

	elseif action == "BuyArmor" then
		local targetId = tonumber(payload.id)
		local cfg = targetId and GameConfig.Armors[targetId]
		if not cfg then
			return
		end
		if targetId <= data.ArmorId then
			CombatFeedback:FireClient(player, { notice = "คุณมีชุดเกราะระดับนี้หรือสูงกว่าแล้ว!" })
			return
		end
		if targetId > data.ArmorId + 1 then
			CombatFeedback:FireClient(player, { notice = "กรุณาอัปเกรดชุดตามลำดับขั้นก่อน!" })
			return
		end
		if data.Gold < cfg.Cost then
			CombatFeedback:FireClient(player, { notice = "เหรียญไม่พอ! ต้องการ " .. GameConfig.FormatNumber(cfg.Cost) .. " เหรียญ" })
			return
		end
		data.Gold -= cfg.Cost
		data.ArmorId = targetId
		applyCharacterGear(player.Character, data)
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "สวมใส่ชุดใหม่: " .. cfg.Name .. " แล้ว!" })

	elseif action == "BuyBoots" then
		local targetId = tonumber(payload.id)
		local cfg = targetId and GameConfig.Boots[targetId]
		if not cfg then
			return
		end
		if targetId <= data.BootsId then
			CombatFeedback:FireClient(player, { notice = "คุณมีรองเท้าระดับนี้หรือสูงกว่าแล้ว!" })
			return
		end
		if targetId > data.BootsId + 1 then
			CombatFeedback:FireClient(player, { notice = "กรุณาอัปเกรดรองเท้าตามลำดับขั้นก่อน!" })
			return
		end
		if data.Gold < cfg.Cost then
			CombatFeedback:FireClient(player, { notice = "เหรียญไม่พอ! ต้องการ " .. GameConfig.FormatNumber(cfg.Cost) .. " เหรียญ" })
			return
		end
		data.Gold -= cfg.Cost
		data.BootsId = targetId
		applyCharacterGear(player.Character, data)
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "สวมใส่ " .. cfg.Name .. " (วิ่งไว " .. tostring(cfg.WalkSpeed) .. ")!" })

	elseif action == "RollAmulet" then
		local cost = GameConfig.AmuletBoxCost
		if data.Gold < cost then
			CombatFeedback:FireClient(player, { notice = "เหรียญไม่พอเปิดผอบ! ต้องการ " .. GameConfig.FormatNumber(cost) .. " เหรียญ" })
			return
		end
		data.Gold -= cost
		local rolled = pickWeighted(GameConfig.Amulets)
		data.AmuletId = rolled.Id
		applyCharacterGear(player.Character, data)
		syncPlayer(player)
		CombatFeedback:FireClient(player, {
			notice = "เปิดผอบได้เครื่องราง [" .. rolled.Rarity .. "] " .. rolled.Name .. " (" .. rolled.Description .. ")!",
		})

	elseif action == "Upgrade" then
		local key = tostring(payload.key or "")
		local cfg = GameConfig.Upgrades[key]
		if not cfg then
			return
		end
		local levelField = key .. "Level"
		local curLevel = data[levelField] or 0
		if curLevel >= cfg.MaxLevel then
			CombatFeedback:FireClient(player, { notice = cfg.Name .. " เต็มระดับสูงสุดแล้ว!" })
			return
		end
		local cost = GameConfig.GetUpgradeCost(key, curLevel)
		if data.Gold < cost then
			CombatFeedback:FireClient(player, { notice = "เหรียญไม่พอ! ต้องการ " .. GameConfig.FormatNumber(cost) .. " เหรียญ" })
			return
		end
		data.Gold -= cost
		data[levelField] = curLevel + 1
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = cfg.Name .. " เป็นระดับ " .. tostring(data[levelField]) .. " แล้ว!" })

	elseif action == "Rebirth" then
		local req = GameConfig.GetRebirthRequirement(data.Rebirths)
		if data.Power < req then
			CombatFeedback:FireClient(player, {
				notice = "ต้องมีพลังอย่างน้อย " .. GameConfig.FormatNumber(req) .. " เพื่อจุติ!",
			})
			return
		end
		data.Rebirths += 1
		data.Gold = 0
		data.Power = 0
		data.SwordId = 1
		data.ArmorId = 1
		data.BootsId = 1
		data.AttackLevel = 0
		data.SpeedLevel = 0
		data.GoldLevel = 0
		-- เก็บเครื่องรางไว้ให้หลังจุติ!
		applyCharacterGear(player.Character, data)
		syncPlayer(player)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(GameConfig.HubSpawn)
		end
		CombatFeedback:FireClient(player, {
			notice = "จุติสำเร็จครั้งที่ " .. tostring(data.Rebirths) .. "! โบนัสพลัง/เหรียญถาวร x" .. string.format("%.1f", 1 + data.Rebirths * 1.5),
		})

	elseif action == "WarpHub" then
		warpPlayerToHub(player)

	elseif action == "WarpZone" then
		local zoneId = tonumber(payload.id)
		tryWarpPlayerToZone(player, zoneId)

	elseif action == "BuyPass" then
		local key = tostring(payload.key or "")
		local targetPass = nil
		for _, gp in ipairs(GameConfig.GamePasses) do
			if gp.Key == key then
				targetPass = gp
				break
			end
		end
		if not targetPass then
			return
		end
		if data.Passes and data.Passes[key] then
			CombatFeedback:FireClient(player, { notice = "คุณมีสิทธิ์ " .. targetPass.Name .. " อยู่แล้ว!" })
			return
		end
		if targetPass.GamePassId and targetPass.GamePassId > 0 then
			MarketplaceService:PromptGamePassPurchase(player, targetPass.GamePassId)
		elseif RunService:IsStudio() then
			-- โหมดทดสอบใน Roblox Studio (ยังไม่ได้ใส่ GamePassId จริง)
			data.Passes[key] = true
			applyCharacterGear(player.Character, data)
			syncPlayer(player)
			CombatFeedback:FireClient(player, { notice = "[Studio Test] เปิดใช้งาน " .. targetPass.Name .. " แล้ว!" })
		else
			CombatFeedback:FireClient(player, { notice = "ยังไม่ได้ตั้งค่า GamePassId ใน GameConfig!" })
		end

	elseif action == "BuyProduct" then
		local key = tostring(payload.key or "")
		local targetProd = nil
		for _, prod in ipairs(GameConfig.DevProducts) do
			if prod.Key == key then
				targetProd = prod
				break
			end
		end
		if not targetProd then
			return
		end
		if targetProd.ProductId and targetProd.ProductId > 0 then
			MarketplaceService:PromptProductPurchase(player, targetProd.ProductId)
		elseif RunService:IsStudio() then
			-- โหมดทดสอบใน Roblox Studio (ยังไม่ได้ใส่ ProductId จริง)
			if targetProd.RewardType == "Gold" then
				data.Gold += targetProd.Amount
			elseif targetProd.RewardType == "GoldBoost" then
				local baseTime = math.max(os.time(), data.GoldBoostUntil or 0)
				data.GoldBoostUntil = baseTime + targetProd.Amount
			elseif targetProd.RewardType == "PowerBoost" then
				local baseTime = math.max(os.time(), data.PowerBoostUntil or 0)
				data.PowerBoostUntil = baseTime + targetProd.Amount
			end
			syncPlayer(player)
			CombatFeedback:FireClient(player, { notice = "[Studio Test] ซื้อ " .. targetProd.Name .. " สำเร็จ!" })
		else
			CombatFeedback:FireClient(player, { notice = "ยังไม่ได้ตั้งค่า ProductId ใน GameConfig!" })
		end
	end
end)

-- รับผลซื้อ GamePass จริงจาก Roblox
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
	if not wasPurchased then
		return
	end
	local data = PlayerData[player.UserId]
	if not data then
		return
	end
	for _, gp in ipairs(GameConfig.GamePasses) do
		if gp.GamePassId == gamePassId then
			data.Passes[gp.Key] = true
			applyCharacterGear(player.Character, data)
			syncPlayer(player)
			CombatFeedback:FireClient(player, { notice = "ขอบคุณที่อุดหนุน! เปิดใช้งาน " .. gp.Name .. " ถาวรแล้ว!" })
			break
		end
	end
end)

-- รับผลซื้อ Developer Product จริงจาก Roblox
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = PlayerData[player.UserId]
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, prod in ipairs(GameConfig.DevProducts) do
		if prod.ProductId == receiptInfo.ProductId then
			if prod.RewardType == "Gold" then
				data.Gold += prod.Amount
			elseif prod.RewardType == "GoldBoost" then
				local baseTime = math.max(os.time(), data.GoldBoostUntil or 0)
				data.GoldBoostUntil = baseTime + prod.Amount
			elseif prod.RewardType == "PowerBoost" then
				local baseTime = math.max(os.time(), data.PowerBoostUntil or 0)
				data.PowerBoostUntil = baseTime + prod.Amount
			end
			syncPlayer(player)
			CombatFeedback:FireClient(player, { notice = "ขอบคุณที่อุดหนุน! ได้รับ " .. prod.Name .. " แล้ว!" })
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end
