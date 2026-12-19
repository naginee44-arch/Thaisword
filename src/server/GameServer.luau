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
		JoinTime = os.time(),
		ClaimedPlaytime = {},
		ClaimedQuests = {},
		RedeemedCodes = {},
		Stats = {
			DummyHits = 0,
			MonstersKilled = 0,
			BossesKilled = 0,
			GachaRolls = 0,
		},
	}
end

local function getGoldPassMult(data)
	local passes = data.Passes or {}
	local bootsCfg = GameConfig.Boots[data.BootsId] or GameConfig.Boots[1]
	local m = (passes.X2Gold and 2 or 1) * (passes.VIP and 1.5 or 1) * (1 + (bootsCfg.GoldBonus or 0))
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

local function makeGearPart(parent, size, color, material, shape, transparency)
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Shape = shape or Enum.PartType.Block
	p.Transparency = transparency or 0
	p.CanCollide = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildWeaponOnHand(character, hand, swordCfg, modelName)
	local model = Instance.new("Model")
	model.Name = modelName

	local style = swordCfg.WeaponStyle or "Sword"
	local id = swordCfg.Id or 1
	local handleLen = (style == "Polearm" or style == "Trident") and 3.8 or 1.2

	local handle = makeGearPart(model, Vector3.new(0.24, handleLen, 0.24), swordCfg.HiltColor, Enum.Material.Wood)
	handle.Name = "Handle"

	-- ลูกตุ้มปลายด้าม (Pommel)
	local pommel = makeGearPart(model, Vector3.new(0.38, 0.32, 0.38), swordCfg.GuardColor, Enum.Material.Metal, Enum.PartType.Ball)
	weldParts(handle, pommel, CFrame.new(0, -handleLen * 0.5 - 0.12, 0))

	local topY = handleLen * 0.5
	local bladeLen = swordCfg.BladeLength or 3.6
	local mainBlade

	if style == "Trident" or id == 6 then
		-- ตรีศูลสามง่ามทองคำ (ตามคอนเซปต์อาร์ต)
		local collar = makeGearPart(model, Vector3.new(0.55, 0.45, 0.55), swordCfg.GuardColor, Enum.Material.Metal)
		weldParts(handle, collar, CFrame.new(0, topY + 0.15, 0))
		local cross = makeGearPart(model, Vector3.new(1.55, 0.28, 0.32), swordCfg.GuardColor, Enum.Material.Metal)
		weldParts(handle, cross, CFrame.new(0, topY + 0.55, 0))
		mainBlade = makeGearPart(model, Vector3.new(0.24, 2.35, 0.24), swordCfg.BladeColor, swordCfg.Material)
		mainBlade.Name = "Blade"
		weldParts(handle, mainBlade, CFrame.new(0, topY + 1.7, 0))
		local midTip = Instance.new("WedgePart")
		midTip.Size = Vector3.new(0.24, 0.75, 0.28)
		midTip.Color = swordCfg.BladeColor
		midTip.Material = swordCfg.Material
		midTip.CanCollide = false
		midTip.Massless = true
		midTip.Parent = model
		weldParts(handle, midTip, CFrame.new(0, topY + 3.2, 0))
		for _, s in ipairs({ -1, 1 }) do
			local prongLow = makeGearPart(model, Vector3.new(0.18, 0.95, 0.18), swordCfg.BladeColor, swordCfg.Material)
			weldParts(handle, prongLow, CFrame.new(s * 0.72, topY + 1.05, 0) * CFrame.Angles(0, 0, math.rad(s * -22)))
			local prongUp = makeGearPart(model, Vector3.new(0.16, 1.35, 0.16), swordCfg.BladeColor, swordCfg.Material)
			weldParts(handle, prongUp, CFrame.new(s * 0.85, topY + 2.0, 0) * CFrame.Angles(0, 0, math.rad(s * 12)))
		end

	elseif style == "Kris" or id == 9 then
		-- กริชพญานาคใบหยักคลื่นสีเขียวมรกต + ด้ามหัวพญานาคทอง
		local guard = makeGearPart(model, Vector3.new(0.95, 0.38, 0.55), swordCfg.GuardColor, Enum.Material.Metal)
		weldParts(handle, guard, CFrame.new(0, topY + 0.18, 0))
		local nagaCrest = makeGearPart(model, Vector3.new(0.42, 0.65, 0.65), Color3.fromRGB(255, 215, 65), Enum.Material.Neon)
		weldParts(handle, nagaCrest, CFrame.new(0, topY + 0.45, 0.25) * CFrame.Angles(math.rad(-25), 0, 0))
		local segs = 5
		local segLen = bladeLen / segs
		for i = 1, segs do
			local dir = (i % 2 == 1) and 1 or -1
			local seg = makeGearPart(model, Vector3.new(0.16, segLen + 0.16, 0.42 - i * 0.03), swordCfg.BladeColor, swordCfg.Material)
			seg.Name = i == 3 and "Blade" or ("KrisSeg_" .. tostring(i))
			weldParts(handle, seg, CFrame.new(0, topY + 0.35 + (i - 0.5) * segLen, dir * 0.14) * CFrame.Angles(math.rad(dir * 16), 0, 0))
			if i == 3 then
				mainBlade = seg
			end
		end

	elseif id == 7 then
		-- ดาบฟ้าฟื้น: ใบดาบคริสตัลสายฟ้าสีน้ำเงิน-ม่วง + สายฟ้าแลบข้างใบดาบ
		local guard = makeGearPart(model, Vector3.new(1.05, 0.32, 0.52), Color3.fromRGB(165, 195, 255), Enum.Material.Metal)
		weldParts(handle, guard, CFrame.new(0, topY + 0.15, 0))
		mainBlade = makeGearPart(model, Vector3.new(0.2, bladeLen, 0.52), swordCfg.BladeColor, Enum.Material.Neon)
		mainBlade.Name = "Blade"
		weldParts(handle, mainBlade, CFrame.new(0, topY + 0.25 + bladeLen * 0.5, 0))
		-- สายฟ้าสีฟ้าอ่อนหยักพาดรอบใบดาบ
		for i = 1, 4 do
			local s = (i % 2 == 1) and 1 or -1
			local bolt = makeGearPart(model, Vector3.new(0.1, 0.95, 0.14), Color3.fromRGB(175, 235, 255), Enum.Material.Neon)
			weldParts(handle, bolt, CFrame.new(s * 0.18, topY + 0.7 + i * 0.9, s * 0.22) * CFrame.Angles(math.rad(s * 28), 0, math.rad(s * 22)))
		end

	elseif id == 10 then
		-- ดาบสุริยันจันทรา: การ์ดพระอาทิตย์เปล่งรัศมีทอง + ใบดาบเพลิงอักขระทอง
		local sunCore = makeGearPart(model, Vector3.new(0.95, 0.95, 0.35), Color3.fromRGB(255, 215, 60), Enum.Material.Neon, Enum.PartType.Ball)
		weldParts(handle, sunCore, CFrame.new(0, topY + 0.28, 0))
		for _, s in ipairs({ -1, 1 }) do
			local ray = makeGearPart(model, Vector3.new(0.22, 0.95, 0.22), Color3.fromRGB(255, 175, 45), Enum.Material.Neon)
			weldParts(handle, ray, CFrame.new(s * 0.65, topY + 0.4, 0) * CFrame.Angles(0, 0, math.rad(s * -48)))
		end
		mainBlade = makeGearPart(model, Vector3.new(0.22, bladeLen, 0.62), swordCfg.BladeColor, Enum.Material.Neon)
		mainBlade.Name = "Blade"
		weldParts(handle, mainBlade, CFrame.new(0, topY + 0.45 + bladeLen * 0.5, 0))
		local runeCore = makeGearPart(model, Vector3.new(0.26, bladeLen * 0.8, 0.2), Color3.fromRGB(255, 248, 200), Enum.Material.Neon)
		weldParts(handle, runeCore, CFrame.new(0, topY + 0.45 + bladeLen * 0.5, 0))

	else
		-- ดาบไม้ซ้อม / ดาบเมืองโค้ง / ดาบคู่ / ง้าว / พระแสงขรรค์
		local guard = makeGearPart(model, Vector3.new(0.78, 0.24, 0.46), swordCfg.GuardColor, Enum.Material.Metal)
		weldParts(handle, guard, CFrame.new(0, topY + 0.12, 0))
		local bladeWidth = (style == "Cleaver" or id == 1) and 0.52 or 0.36
		mainBlade = makeGearPart(model, Vector3.new(0.18, bladeLen, bladeWidth), swordCfg.BladeColor, swordCfg.Material)
		mainBlade.Name = "Blade"
		weldParts(handle, mainBlade, CFrame.new(0, topY + 0.18 + bladeLen * 0.5, 0))

		local tip = Instance.new("WedgePart")
		tip.Name = "Tip"
		tip.Size = Vector3.new(0.18, 0.78, bladeWidth)
		tip.Color = swordCfg.BladeColor
		tip.Material = swordCfg.Material
		tip.CanCollide = false
		tip.Massless = true
		tip.Parent = model
		weldParts(handle, tip, CFrame.new(0, topY + 0.18 + bladeLen + 0.38, (id == 3 or id == 5) and -0.08 or 0) * CFrame.Angles(math.rad((id == 3 or id == 5) and -10 or 0), 0, 0))
	end

	if swordCfg.Glow and mainBlade then
		local light = Instance.new("PointLight")
		light.Color = swordCfg.GlowColor or swordCfg.BladeColor
		light.Brightness = 2.2
		light.Range = 13
		light.Parent = mainBlade
	end

	if swordCfg.Particles and mainBlade then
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
		pe.Parent = mainBlade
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

	-- 2) ชุดไทย & เกราะ 3D ตามคอนเซปต์อาร์ต (ม่อฮ่อม / เสื้อยันต์ / บางระจัน / ขุนศึก / เทพหนุมาน)
	local armorCfg = GameConfig.Armors[data.ArmorId] or GameConfig.Armors[1]
	local hrp = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	local lowerTorso = character:FindFirstChild("LowerTorso") or torso
	local head = character:FindFirstChild("Head")

	if hrp then
		local oldAura = hrp:FindFirstChild("ArmorAura")
		if oldAura then
			oldAura:Destroy()
		end

		local armorFolder = Instance.new("Folder")
		armorFolder.Name = "ThaiArmorVisual"
		armorFolder.Parent = character

		local aId = armorCfg.Id or 1
		if torso then
			if aId == 1 then
				-- ชุดม่อฮ่อม + ผ้าขาวม้าคาดเอว
				local sash = makeGearPart(armorFolder, Vector3.new(2.1, 0.42, 1.25), Color3.fromRGB(185, 52, 58), Enum.Material.Fabric)
				weldParts(lowerTorso, sash, CFrame.new(0, 0.15, 0))
				local sashStripe = makeGearPart(armorFolder, Vector3.new(2.14, 0.16, 1.28), Color3.fromRGB(240, 235, 225), Enum.Material.Fabric)
				weldParts(lowerTorso, sashStripe, CFrame.new(0, 0.15, 0))
			elseif aId == 2 then
				-- เสื้อยันต์แดง + ตรายันต์ทอง + ผ้าประเจียดโพกหัว
				local vest = makeGearPart(armorFolder, Vector3.new(2.05, 1.55, 1.18), Color3.fromRGB(168, 32, 32), Enum.Material.Fabric)
				weldParts(torso, vest, CFrame.new(0, 0, 0))
				local yant = makeGearPart(armorFolder, Vector3.new(0.85, 0.85, 0.08), Color3.fromRGB(245, 205, 72), Enum.Material.Neon)
				weldParts(torso, yant, CFrame.new(0, 0.05, -0.62))
				if head then
					local band = makeGearPart(armorFolder, Vector3.new(1.32, 0.24, 1.32), Color3.fromRGB(185, 32, 32), Enum.Material.Fabric)
					weldParts(head, band, CFrame.new(0, 0.35, 0))
				end
			elseif aId == 3 then
				-- นักรบบางระจัน: สายสิญจน์/ตะกรุดไขว้อก + ผ้าประเจียดแดง
				for _, ang in ipairs({ -42, 42 }) do
					local cord = makeGearPart(armorFolder, Vector3.new(0.18, 2.0, 1.18), Color3.fromRGB(238, 228, 202), Enum.Material.Fabric)
					weldParts(torso, cord, CFrame.Angles(0, 0, math.rad(ang)))
				end
				if head then
					local band = makeGearPart(armorFolder, Vector3.new(1.32, 0.26, 1.32), Color3.fromRGB(195, 35, 35), Enum.Material.Fabric)
					weldParts(head, band, CFrame.new(0, 0.36, 0))
				end
			elseif aId == 4 or aId == 5 or aId == 6 then
				-- เกราะขุนศึก / จอมขมังเวท / เกราะพระยา (เกราะอก + ไหล่ทอง + หมวกขุนศึก)
				local chest = makeGearPart(armorFolder, Vector3.new(2.12, 1.62, 1.24), armorCfg.Color, Enum.Material.Metal)
				weldParts(torso, chest, CFrame.new(0, 0, 0))
				local trim = makeGearPart(armorFolder, Vector3.new(1.25, 0.5, 1.3), armorCfg.AccentColor, Enum.Material.Metal)
				weldParts(torso, trim, CFrame.new(0, 0.3, 0))
				for _, s in ipairs({ -1, 1 }) do
					local pauldron = makeGearPart(armorFolder, Vector3.new(0.75, 0.45, 1.15), armorCfg.AccentColor, Enum.Material.Metal)
					weldParts(torso, pauldron, CFrame.new(s * 1.25, 0.65, 0) * CFrame.Angles(0, 0, math.rad(s * -18)))
				end
				if aId == 4 and head then
					local helm = makeGearPart(armorFolder, Vector3.new(1.42, 0.65, 1.42), Color3.fromRGB(142, 92, 42), Enum.Material.Metal)
					weldParts(head, helm, CFrame.new(0, 0.55, 0))
					local spire = makeGearPart(armorFolder, Vector3.new(0.32, 0.65, 0.32), Color3.fromRGB(242, 198, 62), Enum.Material.Metal)
					weldParts(head, spire, CFrame.new(0, 1.1, 0))
				end
			elseif aId >= 7 then
				-- เกราะเทพหนุมาน / ทศกัณฐ์: เกราะทองลายกนก + อินทรธนูไหล่ + ชฎา 3 ชั้นเรืองแสง
				local chest = makeGearPart(armorFolder, Vector3.new(2.18, 1.68, 1.28), Color3.fromRGB(245, 242, 232), Enum.Material.Metal)
				weldParts(torso, chest, CFrame.new(0, 0, 0))
				local goldCollar = makeGearPart(armorFolder, Vector3.new(2.26, 0.55, 1.34), Color3.fromRGB(255, 208, 52), Enum.Material.Neon)
				weldParts(torso, goldCollar, CFrame.new(0, 0.55, 0))
				for _, s in ipairs({ -1, 1 }) do
					local pauldron = makeGearPart(armorFolder, Vector3.new(0.88, 0.55, 1.2), Color3.fromRGB(255, 208, 52), Enum.Material.Metal)
					weldParts(torso, pauldron, CFrame.new(s * 1.32, 0.78, 0) * CFrame.Angles(0, 0, math.rad(s * 24)))
				end
				if head then
					local c1 = makeGearPart(armorFolder, Vector3.new(1.45, 0.38, 1.45), Color3.fromRGB(255, 210, 55), Enum.Material.Metal)
					weldParts(head, c1, CFrame.new(0, 0.65, 0))
					local c2 = makeGearPart(armorFolder, Vector3.new(0.95, 0.65, 0.95), Color3.fromRGB(255, 215, 65), Enum.Material.Neon)
					weldParts(head, c2, CFrame.new(0, 1.15, 0))
					local c3 = makeGearPart(armorFolder, Vector3.new(0.35, 0.85, 0.35), Color3.fromRGB(255, 235, 115), Enum.Material.Neon)
					weldParts(head, c3, CFrame.new(0, 1.85, 0))
				end
			end
		end

		if armorCfg.HasAura then
			local pe = Instance.new("ParticleEmitter")
			pe.Name = "ArmorAura"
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
		end

		-- 3) รองเท้า 3D บนเท้าซ้าย-ขวา (รองเท้าสาน / ช้างดาวขาว-น้ำเงิน / เกือกทองติดปีก)
		local bootsCfg = GameConfig.Boots[data.BootsId] or GameConfig.Boots[1]
		local bId = bootsCfg.Id or 1
		local feet = {
			character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg"),
			character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg"),
		}
		for idx, foot in ipairs(feet) do
			if foot then
				local yOff = (foot.Name == "Left Leg" or foot.Name == "Right Leg") and -0.88 or -0.1
				if bId == 1 then
					local sole = makeGearPart(armorFolder, Vector3.new(1.05, 0.2, 1.25), Color3.fromRGB(196, 152, 82), Enum.Material.WoodPlanks)
					weldParts(foot, sole, CFrame.new(0, yOff, -0.05))
				elseif bId == 2 then
					-- รองเท้าแตะช้างดาว: พื้นขาว + สายคีบสีน้ำเงิน!
					local sole = makeGearPart(armorFolder, Vector3.new(1.08, 0.22, 1.3), Color3.fromRGB(245, 248, 255), Enum.Material.SmoothPlastic)
					weldParts(foot, sole, CFrame.new(0, yOff, -0.05))
					local strap = makeGearPart(armorFolder, Vector3.new(1.12, 0.16, 0.45), Color3.fromRGB(36, 112, 225), Enum.Material.SmoothPlastic)
					weldParts(foot, strap, CFrame.new(0, yOff + 0.16, -0.22))
				elseif bId >= 5 then
					-- เกือกทอง / วายุภักษ์ / พญาครุฑ: เกราะรองเท้าทอง + ปีกข้างข้อเท้า!
					local bootCol = (bId == 7) and Color3.fromRGB(255, 175, 45) or Color3.fromRGB(245, 202, 62)
					local greave = makeGearPart(armorFolder, Vector3.new(1.15, 0.72, 1.32), bootCol, Enum.Material.Metal)
					weldParts(foot, greave, CFrame.new(0, yOff + 0.24, -0.05))
					local side = (idx == 1) and -1 or 1
					local wing = makeGearPart(armorFolder, Vector3.new(0.14, 0.55, 0.85), Color3.fromRGB(255, 250, 235), Enum.Material.Neon)
					weldParts(foot, wing, CFrame.new(side * 0.65, yOff + 0.42, 0.28) * CFrame.Angles(math.rad(20), math.rad(side * -18), 0))
				else
					local boot = makeGearPart(armorFolder, Vector3.new(1.1, 0.55, 1.28), Color3.fromRGB(132, 82, 42), Enum.Material.Leather or Enum.Material.Wood)
					weldParts(foot, boot, CFrame.new(0, yOff + 0.16, -0.05))
				end
			end
		end
	end

	-- WalkSpeed + VIP +6 + MaxHealth จากชุดเกราะ + ฝุ่นประกายวิ่ง
	local bootsCfg = GameConfig.Boots[data.BootsId] or GameConfig.Boots[1]
	local vipSpeed = (data.Passes and data.Passes.VIP) and 6 or 0
	local hum = character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = math.min(60, (bootsCfg.WalkSpeed or 16) + vipSpeed)
		local targetHp = (armorCfg and armorCfg.MaxHealth) or 150
		hum.MaxHealth = targetHp
		hum.Health = targetHp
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
		bg.Size = UDim2.new(4.2, 0, 1.1, 0)
		bg.StudsOffset = Vector3.new(0, 1.1, 0)
		bg.AlwaysOnTop = false
		bg.MaxDistance = 35
		bg.Parent = orb

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = amulet.Name
		lbl.TextColor3 = amulet.Color
		lbl.TextStrokeTransparency = 0.25
		lbl.Font = Enum.Font.SourceSansBold
		lbl.TextScaled = true
		lbl.Parent = bg

		weldParts(hrp, orb, CFrame.new(2.2, 1.8, 0.8))
	end
end

local function spawnSlashEffect(position, color, radiusScale)
	local r = radiusScale or 1
	local baseCol = color or Color3.fromRGB(255, 225, 110)
	local slashModel = Instance.new("Model")
	slashModel.Name = "SlashVFX"

	local yaw = math.rad(math.random(0, 359))
	local tilt = math.rad(math.random(-35, 35))
	local centerCF = CFrame.new(position) * CFrame.Angles(0, yaw, tilt)

	-- สร้างเสี้ยววงเดือนโค้ง 5 ชิ้นเรียงเป็นคลื่นดาบ
	local segments = {}
	for i = -2, 2 do
		local seg = Instance.new("Part")
		seg.Size = Vector3.new(0.45 * r, 0.22 * r, 1.35 * r)
		seg.Color = baseCol
		seg.Material = Enum.Material.Neon
		seg.Anchored = true
		seg.CanCollide = false
		seg.Transparency = 0.15 + math.abs(i) * 0.12
		local ang = math.rad(i * 22)
		local radDist = 2.0 * r
		seg.CFrame = centerCF * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -radDist) * CFrame.Angles(0, math.rad(90), 0)
		seg.Parent = slashModel
		table.insert(segments, { part = seg, ang = ang, idx = i })
	end

	-- แสงปะทะตรงกลาง
	local core = Instance.new("Part")
	core.Shape = Enum.PartType.Ball
	core.Size = Vector3.new(1.0 * r, 1.0 * r, 1.0 * r)
	core.Color = Color3.fromRGB(255, 250, 225)
	core.Material = Enum.Material.Neon
	core.Anchored = true
	core.CanCollide = false
	core.Transparency = 0.2
	core.CFrame = centerCF
	core.Parent = slashModel

	slashModel.Parent = workspace

	task.spawn(function()
		for step = 1, 7 do
			local frac = step / 7
			local radDist = (2.0 + step * 0.45) * r
			for _, s in ipairs(segments) do
				s.part.CFrame = centerCF * CFrame.Angles(0, s.ang, 0) * CFrame.new(0, 0, -radDist) * CFrame.Angles(0, math.rad(90), 0)
				s.part.Size = Vector3.new(0.45 * r * (1 - frac * 0.6), 0.22 * r, (1.35 + step * 0.18) * r)
				s.part.Transparency = math.clamp(0.15 + math.abs(s.idx) * 0.1 + frac * 0.85, 0, 1)
			end
			core.Size = Vector3.new(1 + step * 0.4, 1 + step * 0.4, 1 + step * 0.4) * r
			core.Transparency = math.clamp(0.2 + frac * 0.8, 0, 1)
			task.wait(0.028)
		end
		slashModel:Destroy()
	end)
end

-- ============================================================================
-- ระบบมอนสเตอร์ & บอสประจำโซน 5 โซน (โมเดล 3D เฉพาะตัวตามชื่อ + อนิเมชัน)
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

local function makeMonsterPart(model, rootCF, opts)
	local p = Instance.new("Part")
	p.Name = opts.name or "Part"
	p.Size = opts.size or Vector3.new(1, 1, 1)
	p.Color = opts.color or Color3.fromRGB(200, 200, 200)
	p.Material = opts.material or Enum.Material.SmoothPlastic
	p.Transparency = opts.transparency or 0
	p.Shape = opts.shape or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = rootCF * (opts.cf or CFrame.new())
	p.Parent = model
	if opts.lightColor then
		local pl = Instance.new("PointLight")
		pl.Color = opts.lightColor
		pl.Brightness = opts.lightBrightness or 1.6
		pl.Range = opts.lightRange or 16
		pl.Parent = p
	end
	return p
end

local function addEyesOnHead(model, headCF, scale, color, zOff, yOff, spacing)
	local sp = spacing or 0.36
	for _, side in ipairs({ -1, 1 }) do
		makeMonsterPart(model, headCF, {
			name = "Eye",
			size = Vector3.new(0.28 * scale, 0.24 * scale, 0.16 * scale),
			color = color,
			material = Enum.Material.Neon,
			cf = CFrame.new(side * sp * scale, (yOff or 0.14) * scale, -(zOff or 0.78) * scale),
		})
	end
end

local function addThaiChada(model, headCF, scale, goldColor, yBase)
	local g = goldColor or Color3.fromRGB(255, 212, 62)
	local y0 = yBase or 0.85
	makeMonsterPart(model, headCF, { name = "ChadaBand", size = Vector3.new(1.75 * scale, 0.35 * scale, 1.75 * scale), color = g, material = Enum.Material.Metal, cf = CFrame.new(0, y0 * scale, 0) })
	makeMonsterPart(model, headCF, { name = "ChadaTier1", size = Vector3.new(1.25 * scale, 0.7 * scale, 1.25 * scale), color = g, material = Enum.Material.Metal, cf = CFrame.new(0, (y0 + 0.52) * scale, 0) })
	makeMonsterPart(model, headCF, { name = "ChadaTier2", size = Vector3.new(0.75 * scale, 0.85 * scale, 0.75 * scale), color = g, material = Enum.Material.Neon, cf = CFrame.new(0, (y0 + 1.25) * scale, 0) })
	makeMonsterPart(model, headCF, { name = "ChadaTip", size = Vector3.new(0.32 * scale, 0.9 * scale, 0.32 * scale), color = Color3.fromRGB(255, 235, 110), material = Enum.Material.Neon, cf = CFrame.new(0, (y0 + 2.05) * scale, 0) })
end

-- สร้างรูปลักษณ์เฉพาะตัวสำหรับมอนสเตอร์ไทยทั้ง 19 ชนิด
local function buildCustomMonsterAppearance(model, root, mCfg, scale, tall)
	local name = mCfg.Name
	local rootCF = root.CFrame
	local bodyCol = mCfg.BodyColor
	local headCol = mCfg.HeadColor
	local accCol = mCfg.AccentColor
	local eyeCol = mCfg.IsBoss and Color3.fromRGB(255, 55, 45) or Color3.fromRGB(255, 235, 95)

	local head
	local animStyle = "humanoid"

	if name == "หมูป่าเขี้ยวตัน" then
		animStyle = "quadruped"
		root.Size = Vector3.new(2.2 * scale, 1.8 * scale, 3.6 * scale)
		root.Material = Enum.Material.Slate
		-- แผงขนหลัง + หางขด
		makeMonsterPart(model, rootCF, { name = "Mane", size = Vector3.new(0.55 * scale, 0.65 * scale, 2.8 * scale), color = Color3.fromRGB(58, 38, 24), cf = CFrame.new(0, 1.05 * scale, -0.2 * scale) })
		makeMonsterPart(model, rootCF, { name = "Tail", size = Vector3.new(0.3 * scale, 0.3 * scale, 0.85 * scale), color = bodyCol, cf = CFrame.new(0, 0.35 * scale, 2.0 * scale) * CFrame.Angles(math.rad(25), 0, 0) })
		-- หัว + จมูกหมู + เขี้ยวตันสีขาวโง้ง 2 ข้าง + หูตั้ง
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.7 * scale, 1.45 * scale, 1.75 * scale), color = headCol, cf = CFrame.new(0, 0.35 * scale, -2.35 * scale) })
		makeMonsterPart(model, head.CFrame, { name = "Snout", size = Vector3.new(0.95 * scale, 0.72 * scale, 0.65 * scale), color = Color3.fromRGB(142, 92, 76), cf = CFrame.new(0, -0.2 * scale, -1.05 * scale) })
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, head.CFrame, { name = "Tusk", size = Vector3.new(0.24 * scale, 0.95 * scale, 0.24 * scale), color = accCol, cf = CFrame.new(s * 0.65 * scale, -0.15 * scale, -1.05 * scale) * CFrame.Angles(math.rad(-28), 0, math.rad(s * -24)) })
			makeMonsterPart(model, head.CFrame, { name = "Ear", size = Vector3.new(0.32 * scale, 0.65 * scale, 0.24 * scale), color = headCol, cf = CFrame.new(s * 0.65 * scale, 0.9 * scale, 0.2 * scale) * CFrame.Angles(0, 0, math.rad(s * -18)) })
		end
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 90, 40), 0.88, 0.22, 0.48)
		for _, lx in ipairs({ -0.82, 0.82 }) do
			for _, lz in ipairs({ -1.25, 1.25 }) do
				makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.55 * scale, 1.35 * scale, 0.55 * scale), color = Color3.fromRGB(64, 42, 28), cf = CFrame.new(lx * scale, -1.35 * scale, lz * scale) })
			end
		end

	elseif name == "งูเห่าดง" then
		animStyle = "slither"
		root.Size = Vector3.new(1.3 * scale, 2.2 * scale, 1.3 * scale)
		root.Transparency = 1
		-- ลำตัวขดเป็นวง + คอชูตั้ง + แม่เบี้ยแผ่กว้าง + ลิ้นสองแฉก
		makeMonsterPart(model, rootCF, { name = "Coil1", size = Vector3.new(3.2 * scale, 0.75 * scale, 3.2 * scale), color = bodyCol, shape = Enum.PartType.Cylinder, cf = CFrame.new(0, -1.4 * scale, 0.5 * scale) * CFrame.Angles(0, 0, math.rad(90)) })
		makeMonsterPart(model, rootCF, { name = "Coil2", size = Vector3.new(2.2 * scale, 0.7 * scale, 2.2 * scale), color = headCol, shape = Enum.PartType.Cylinder, cf = CFrame.new(0, -0.75 * scale, 0.35 * scale) * CFrame.Angles(0, 0, math.rad(90)) })
		makeMonsterPart(model, rootCF, { name = "Neck", size = Vector3.new(0.85 * scale, 2.8 * scale, 0.85 * scale), color = bodyCol, cf = CFrame.new(0, 0.65 * scale, -0.25 * scale) * CFrame.Angles(math.rad(-14), 0, 0) })
		-- แม่เบี้ยแผ่ + ลายทอง
		makeMonsterPart(model, rootCF, { name = "Hood", size = Vector3.new(2.55 * scale, 2.15 * scale, 0.38 * scale), color = headCol, cf = CFrame.new(0, 1.75 * scale, -0.42 * scale) })
		makeMonsterPart(model, rootCF, { name = "HoodMark", size = Vector3.new(1.55 * scale, 1.2 * scale, 0.44 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 1.75 * scale, -0.45 * scale) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.25 * scale, 0.9 * scale, 1.65 * scale), color = headCol, cf = CFrame.new(0, 2.55 * scale, -0.95 * scale) })
		makeMonsterPart(model, head.CFrame, { name = "Tongue", size = Vector3.new(0.14 * scale, 0.08 * scale, 0.9 * scale), color = Color3.fromRGB(255, 50, 65), material = Enum.Material.Neon, cf = CFrame.new(0, -0.15 * scale, -1.2 * scale) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 225, 45), 0.82, 0.15, 0.38)

	elseif name == "[บอส] เสือสมิง" then
		-- เสือสมิงยืน 2 ขาตามคอนเซปต์อาร์ต (ร่างนักรบเสือกล้ามโต + ผ้านุ่ง + ลายพาดกลอน + หาง)
		animStyle = "giant"
		root.Size = Vector3.new(2.4 * scale, 2.8 * scale, 1.45 * scale)
		makeMonsterPart(model, rootCF, { name = "WhiteBelly", size = Vector3.new(1.45 * scale, 2.2 * scale, 1.52 * scale), color = Color3.fromRGB(245, 232, 208), cf = CFrame.new(0, -0.1 * scale, -0.05 * scale) })
		makeMonsterPart(model, rootCF, { name = "Loincloth", size = Vector3.new(2.55 * scale, 1.05 * scale, 1.58 * scale), color = Color3.fromRGB(108, 62, 32), cf = CFrame.new(0, -1.15 * scale, 0) })
		for _, sy in ipairs({ -0.35, 0.35, 0.95 }) do
			makeMonsterPart(model, rootCF, { name = "Stripe", size = Vector3.new(2.48 * scale, 0.26 * scale, 1.5 * scale), color = accCol, cf = CFrame.new(0, sy * scale, 0) })
		end
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.75 * scale, 1.65 * scale, 1.75 * scale), color = headCol, cf = CFrame.new(0, 2.25 * scale, -0.1 * scale), lightColor = Color3.fromRGB(255, 115, 35), lightBrightness = 1.8, lightRange = 22 })
		makeMonsterPart(model, head.CFrame, { name = "Muzzle", size = Vector3.new(0.95 * scale, 0.68 * scale, 0.72 * scale), color = Color3.fromRGB(245, 228, 200), cf = CFrame.new(0, -0.25 * scale, -0.95 * scale) })
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, head.CFrame, { name = "Ear", size = Vector3.new(0.42 * scale, 0.52 * scale, 0.3 * scale), color = headCol, cf = CFrame.new(s * 0.68 * scale, 0.92 * scale, 0.1 * scale) })
			makeMonsterPart(model, head.CFrame, { name = "Fang", size = Vector3.new(0.16 * scale, 0.45 * scale, 0.16 * scale), color = Color3.fromRGB(255, 255, 245), cf = CFrame.new(s * 0.3 * scale, -0.62 * scale, -1.12 * scale) })
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.88 * scale, 2.4 * scale, 0.88 * scale), color = bodyCol, cf = CFrame.new(s * 1.68 * scale, 0.2 * scale, -0.15 * scale) * CFrame.Angles(math.rad(-18), 0, math.rad(s * 12)) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.92 * scale, 2.1 * scale, 0.92 * scale), color = bodyCol, cf = CFrame.new(s * 0.65 * scale, -2.3 * scale, 0) })
		end
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 65, 25), 0.9, 0.2, 0.42)
		makeMonsterPart(model, rootCF, { name = "Tail", size = Vector3.new(0.36 * scale, 0.36 * scale, 2.4 * scale), color = bodyCol, cf = CFrame.new(0, -0.95 * scale, 1.8 * scale) * CFrame.Angles(math.rad(28), 0, 0) })

	elseif name == "ผีกองกอย" then
		animStyle = "hop"
		root.Size = Vector3.new(1.6 * scale, 2.1 * scale, 1.1 * scale)
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.55 * scale, 1.55 * scale, 1.55 * scale), color = headCol, cf = CFrame.new(0, 1.85 * scale, -0.25 * scale) })
		makeMonsterPart(model, head.CFrame, { name = "Hair", size = Vector3.new(1.75 * scale, 1.1 * scale, 1.75 * scale), color = Color3.fromRGB(25, 25, 28), cf = CFrame.new(0, 0.52 * scale, 0.1 * scale) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 35, 35), 0.78, 0.1, 0.38)
		-- ขาเดียวตามตำนานผีกองกอย + แขนยาวกรงเล็บ
		makeMonsterPart(model, rootCF, { name = "SingleLeg", size = Vector3.new(0.85 * scale, 2.2 * scale, 0.85 * scale), color = bodyCol, cf = CFrame.new(0, -2.05 * scale, 0) })
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.55 * scale, 2.35 * scale, 0.55 * scale), color = headCol, cf = CFrame.new(s * 1.15 * scale, 0.25 * scale, -0.45 * scale) * CFrame.Angles(math.rad(-42), 0, 0) })
		end

	elseif name == "ผีกระสือ" then
		animStyle = "float"
		root.Size = Vector3.new(1.4 * scale, 1.4 * scale, 1.4 * scale)
		root.Transparency = 1
		-- หัวลอย + ผมดำยาว + ไส้เรืองแสงสีเขียว-แดงลอยด้านล่าง
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.7 * scale, 1.8 * scale, 1.7 * scale), color = headCol, cf = CFrame.new(0, 1.3 * scale, 0), lightColor = accCol, lightBrightness = 2.0, lightRange = 20 })
		makeMonsterPart(model, head.CFrame, { name = "LongHair", size = Vector3.new(1.95 * scale, 2.8 * scale, 1.2 * scale), color = Color3.fromRGB(20, 20, 24), cf = CFrame.new(0, -0.35 * scale, 0.45 * scale) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(115, 255, 130), 0.86, 0.12, 0.42)
		makeMonsterPart(model, rootCF, { name = "GlowCore", size = Vector3.new(1.1 * scale, 1.3 * scale, 1.1 * scale), color = accCol, material = Enum.Material.Neon, shape = Enum.PartType.Ball, cf = CFrame.new(0, -0.25 * scale, 0) })
		for _, ox in ipairs({ -0.48, 0, 0.48 }) do
			makeMonsterPart(model, rootCF, { name = "WispTail", size = Vector3.new(0.28 * scale, 2.1 * scale, 0.28 * scale), color = ox == 0 and Color3.fromRGB(255, 65, 85) or accCol, material = Enum.Material.Neon, transparency = 0.2, cf = CFrame.new(ox * scale, -1.45 * scale, 0) })
		end

	elseif name == "ผีตาโขน" then
		animStyle = "giant"
		root.Size = Vector3.new(2.1 * scale, 2.8 * scale, 1.3 * scale)
		-- ชุดผ้าหลากสี
		makeMonsterPart(model, rootCF, { name = "RobeGold", size = Vector3.new(2.22 * scale, 0.9 * scale, 1.42 * scale), color = accCol, cf = CFrame.new(0, -0.6 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.65 * scale, 1.85 * scale, 1.55 * scale), color = headCol, cf = CFrame.new(0, 2.3 * scale, 0) })
		-- หน้ากากยอดแหลม + จมูกงุ้มยาวเอกลักษณ์ผีตาโขน
		makeMonsterPart(model, head.CFrame, { name = "MaskCrest", size = Vector3.new(1.3 * scale, 2.2 * scale, 0.65 * scale), color = bodyCol, cf = CFrame.new(0, 1.75 * scale, 0.1 * scale) })
		makeMonsterPart(model, head.CFrame, { name = "MaskTip", size = Vector3.new(0.65 * scale, 1.2 * scale, 0.55 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 3.25 * scale, 0.1 * scale) })
		makeMonsterPart(model, head.CFrame, { name = "LongNose", size = Vector3.new(0.45 * scale, 0.45 * scale, 1.55 * scale), color = Color3.fromRGB(220, 62, 52), cf = CFrame.new(0, -0.1 * scale, -1.25 * scale) * CFrame.Angles(math.rad(-25), 0, 0) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 220, 65), 0.78, 0.25, 0.42)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.72 * scale, 2.2 * scale, 0.72 * scale), color = bodyCol, cf = CFrame.new(s * 1.48 * scale, 0.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.8 * scale, 1.9 * scale, 0.8 * scale), color = Color3.fromRGB(72, 48, 42), cf = CFrame.new(s * 0.52 * scale, -2.2 * scale, 0) })
		end

	elseif name == "[บอส] ผีเปรต" then
		animStyle = "giant"
		-- ตัวสูงผอมปรี๊ด แขนยาว มือใหญ่ ปากเท่ารูเข็ม
		root.Size = Vector3.new(1.35 * scale, 3.2 * scale * tall, 0.9 * scale)
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.35 * scale, 1.55 * scale, 1.35 * scale), color = headCol, cf = CFrame.new(0, (1.6 * scale * tall) + 0.95 * scale, 0), lightColor = accCol, lightBrightness = 1.8, lightRange = 28 })
		addEyesOnHead(model, head.CFrame, scale, accCol, 0.68, 0.2, 0.34)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "LongArm", size = Vector3.new(0.48 * scale, 2.8 * scale * tall, 0.48 * scale), color = bodyCol, cf = CFrame.new(s * 1.15 * scale, 0.1 * scale * tall, -0.25 * scale) })
			makeMonsterPart(model, rootCF, { name = "GiantHand", size = Vector3.new(1.5 * scale, 1.8 * scale, 0.42 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(s * 1.15 * scale, -1.4 * scale * tall, -0.35 * scale) })
			makeMonsterPart(model, rootCF, { name = "LongLeg", size = Vector3.new(0.55 * scale, 2.2 * scale * tall, 0.55 * scale), color = bodyCol, cf = CFrame.new(s * 0.42 * scale, -2.5 * scale * tall, 0) })
		end

	elseif name == "[บอส] พญาชาละวัน" then
		-- พญาชาละวันยืน 2 ขาสวมเกราะไหล่ทองและเข็มขัดไทยตามคอนเซปต์อาร์ต
		animStyle = "giant"
		root.Size = Vector3.new(2.5 * scale, 2.9 * scale, 1.55 * scale)
		root.Color = Color3.fromRGB(48, 92, 54)
		root.Material = Enum.Material.Slate
		makeMonsterPart(model, rootCF, { name = "CrocBelly", size = Vector3.new(1.55 * scale, 2.4 * scale, 1.62 * scale), color = Color3.fromRGB(205, 192, 132), cf = CFrame.new(0, -0.1 * scale, -0.05 * scale) })
		makeMonsterPart(model, rootCF, { name = "GoldBelt", size = Vector3.new(2.65 * scale, 0.85 * scale, 1.68 * scale), color = accCol, material = Enum.Material.Metal, cf = CFrame.new(0, -1.0 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.9 * scale, 1.25 * scale, 2.8 * scale), color = Color3.fromRGB(54, 108, 60), cf = CFrame.new(0, 2.15 * scale, -0.75 * scale), lightColor = accCol, lightBrightness = 2.0, lightRange = 28 })
		for _, s in ipairs({ -1, 1 }) do
			for _, tz in ipairs({ -1.0, -0.5, 0.0 }) do
				makeMonsterPart(model, head.CFrame, { name = "Tooth", size = Vector3.new(0.18 * scale, 0.35 * scale, 0.18 * scale), color = Color3.fromRGB(255, 255, 245), cf = CFrame.new(s * 0.82 * scale, -0.58 * scale, tz * scale) })
			end
			makeMonsterPart(model, rootCF, { name = "GoldPauldron", size = Vector3.new(1.15 * scale, 0.72 * scale, 1.3 * scale), color = accCol, material = Enum.Material.Metal, cf = CFrame.new(s * 1.75 * scale, 1.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.9 * scale, 2.35 * scale, 0.9 * scale), color = Color3.fromRGB(48, 92, 54), cf = CFrame.new(s * 1.75 * scale, 0.05 * scale, -0.15 * scale) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.95 * scale, 2.1 * scale, 0.95 * scale), color = Color3.fromRGB(48, 92, 54), cf = CFrame.new(s * 0.68 * scale, -2.35 * scale, 0) })
		end
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 215, 55), 0.25, 0.62, 0.62)
		makeMonsterPart(model, rootCF, { name = "CrocTail", size = Vector3.new(1.05 * scale, 0.85 * scale, 3.4 * scale), color = Color3.fromRGB(42, 82, 48), cf = CFrame.new(0, -1.2 * scale, 2.2 * scale) * CFrame.Angles(math.rad(15), 0, 0) })

	elseif name == "จระเข้ยักษ์" then
		animStyle = "quadruped"
		local isKing = false
		root.Size = Vector3.new(2.5 * scale, 1.35 * scale, 4.8 * scale)
		root.Material = Enum.Material.Slate
		-- เกล็ดสันหลังเรียงยาว + หางจระเข้
		for i = -2, 2 do
			makeMonsterPart(model, rootCF, { name = "Ridge", size = Vector3.new(0.55 * scale, 0.55 * scale, 0.65 * scale), color = isKing and accCol or Color3.fromRGB(36, 82, 44), material = isKing and Enum.Material.Neon or Enum.Material.Slate, cf = CFrame.new(0, 0.85 * scale, i * 0.85 * scale) })
		end
		makeMonsterPart(model, rootCF, { name = "Tail1", size = Vector3.new(1.65 * scale, 0.95 * scale, 2.6 * scale), color = bodyCol, cf = CFrame.new(0, -0.1 * scale, 3.4 * scale) })
		makeMonsterPart(model, rootCF, { name = "Tail2", size = Vector3.new(0.95 * scale, 0.65 * scale, 2.2 * scale), color = bodyCol, cf = CFrame.new(0, -0.15 * scale, 5.5 * scale) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(2.0 * scale, 1.15 * scale, 2.9 * scale), color = headCol, cf = CFrame.new(0, 0.15 * scale, -3.5 * scale), lightColor = isKing and accCol or nil, lightBrightness = 2.0, lightRange = 28 })
		-- ฟันขาวเรียงสองข้างปาก
		for _, s in ipairs({ -1, 1 }) do
			for _, tz in ipairs({ -0.95, -0.45, 0.05 }) do
				makeMonsterPart(model, head.CFrame, { name = "Tooth", size = Vector3.new(0.18 * scale, 0.36 * scale, 0.18 * scale), color = Color3.fromRGB(255, 255, 245), cf = CFrame.new(s * 0.85 * scale, -0.55 * scale, tz * scale) })
			end
		end
		addEyesOnHead(model, head.CFrame, scale, isKing and Color3.fromRGB(255, 55, 45) or Color3.fromRGB(255, 225, 60), 0.25, 0.62, 0.65)
		if isKing then
			addThaiChada(model, head.CFrame, scale * 0.9, accCol, 0.65)
		end
		for _, lx in ipairs({ -1.35, 1.35 }) do
			for _, lz in ipairs({ -1.55, 1.55 }) do
				makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.75 * scale, 1.1 * scale, 0.85 * scale), color = bodyCol, cf = CFrame.new(lx * scale, -0.95 * scale, lz * scale) })
			end
		end

	elseif name == "ผีพรายน้ำ" then
		animStyle = "float"
		root.Size = Vector3.new(1.7 * scale, 2.7 * scale, 1.0 * scale)
		root.Transparency = 0.25
		root.Material = Enum.Material.Neon
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.5 * scale, 1.55 * scale, 1.5 * scale), color = headCol, transparency = 0.15, cf = CFrame.new(0, 2.1 * scale, 0), lightColor = accCol, lightBrightness = 1.8, lightRange = 20 })
		makeMonsterPart(model, head.CFrame, { name = "WaterHair", size = Vector3.new(1.8 * scale, 2.4 * scale, 0.9 * scale), color = Color3.fromRGB(28, 92, 128), transparency = 0.25, cf = CFrame.new(0, -0.35 * scale, 0.55 * scale) })
		addEyesOnHead(model, head.CFrame, scale, accCol, 0.76, 0.12, 0.36)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "WaterOrb", size = Vector3.new(0.75 * scale, 0.75 * scale, 0.75 * scale), color = accCol, material = Enum.Material.Neon, shape = Enum.PartType.Ball, cf = CFrame.new(s * 1.85 * scale, 0.6 * scale, -0.3 * scale) })
		end

	elseif name == "กุมารทองยักษ์" then
		animStyle = "float"
		root.Size = Vector3.new(2.0 * scale, 2.4 * scale, 1.2 * scale)
		root.Material = Enum.Material.Metal
		-- โจงกระเบนสีแดง + สังวาลทอง
		makeMonsterPart(model, rootCF, { name = "ChongKraben", size = Vector3.new(2.15 * scale, 1.2 * scale, 1.35 * scale), color = accCol, cf = CFrame.new(0, -0.85 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.65 * scale, 1.65 * scale, 1.65 * scale), color = headCol, cf = CFrame.new(0, 2.05 * scale, 0), lightColor = Color3.fromRGB(255, 205, 75), lightBrightness = 1.6, lightRange = 20 })
		-- ผมจุก + รัดเกล้าทอง
		makeMonsterPart(model, head.CFrame, { name = "TopknotBand", size = Vector3.new(0.75 * scale, 0.25 * scale, 0.75 * scale), color = Color3.fromRGB(255, 225, 75), material = Enum.Material.Neon, cf = CFrame.new(0, 0.95 * scale, 0) })
		makeMonsterPart(model, head.CFrame, { name = "Topknot", size = Vector3.new(0.65 * scale, 0.85 * scale, 0.65 * scale), color = Color3.fromRGB(28, 24, 24), shape = Enum.PartType.Ball, cf = CFrame.new(0, 1.35 * scale, 0) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 245, 130), 0.84, 0.1, 0.38)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.72 * scale, 2.0 * scale, 0.72 * scale), color = bodyCol, material = Enum.Material.Metal, cf = CFrame.new(s * 1.42 * scale, 0.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.75 * scale, 1.6 * scale, 0.75 * scale), color = bodyCol, material = Enum.Material.Metal, cf = CFrame.new(s * 0.52 * scale, -2.0 * scale, 0) })
		end

	elseif name == "หุ่นพยนต์" then
		animStyle = "giant"
		root.Size = Vector3.new(2.0 * scale, 2.7 * scale, 1.2 * scale)
		root.Material = Enum.Material.WoodPlanks
		-- สายสิญจน์ + ผ้ายันต์อาคมสีม่วงเรืองแสง
		makeMonsterPart(model, rootCF, { name = "YantTalisman", size = Vector3.new(0.95 * scale, 1.85 * scale, 1.32 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 0.1 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.5 * scale, 1.55 * scale, 1.5 * scale), color = headCol, material = Enum.Material.WoodPlanks, cf = CFrame.new(0, 2.15 * scale, 0) })
		makeMonsterPart(model, head.CFrame, { name = "Headband", size = Vector3.new(1.62 * scale, 0.32 * scale, 1.62 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 0.35 * scale, 0) })
		addEyesOnHead(model, head.CFrame, scale, accCol, 0.76, 0.05, 0.36)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.68 * scale, 2.3 * scale, 0.68 * scale), color = bodyCol, material = Enum.Material.WoodPlanks, cf = CFrame.new(s * 1.42 * scale, 0.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.75 * scale, 1.9 * scale, 0.75 * scale), color = bodyCol, material = Enum.Material.WoodPlanks, cf = CFrame.new(s * 0.52 * scale, -2.15 * scale, 0) })
		end

	elseif name == "ควายธนู" then
		animStyle = "quadruped"
		root.Size = Vector3.new(2.4 * scale, 2.1 * scale, 3.8 * scale)
		root.Material = Enum.Material.Metal
		makeMonsterPart(model, rootCF, { name = "FlameRidge", size = Vector3.new(0.7 * scale, 0.65 * scale, 2.8 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 1.2 * scale, -0.2 * scale) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.9 * scale, 1.65 * scale, 2.0 * scale), color = headCol, material = Enum.Material.Metal, cf = CFrame.new(0, 0.65 * scale, -2.35 * scale), lightColor = accCol, lightBrightness = 1.8, lightRange = 20 })
		-- เขาควายธนูโค้งยาวติดไฟ + ห่วงจมูกทอง
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, head.CFrame, { name = "Horn", size = Vector3.new(0.38 * scale, 2.1 * scale, 0.38 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(s * 1.35 * scale, 0.95 * scale, -0.15 * scale) * CFrame.Angles(math.rad(-18), 0, math.rad(s * -42)) })
		end
		makeMonsterPart(model, head.CFrame, { name = "NoseRing", size = Vector3.new(0.55 * scale, 0.55 * scale, 0.2 * scale), color = Color3.fromRGB(255, 210, 65), material = Enum.Material.Metal, cf = CFrame.new(0, -0.55 * scale, -1.05 * scale) })
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 75, 25), 1.02, 0.22, 0.48)
		for _, lx in ipairs({ -0.92, 0.92 }) do
			for _, lz in ipairs({ -1.35, 1.35 }) do
				makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.68 * scale, 1.85 * scale, 0.68 * scale), color = bodyCol, material = Enum.Material.Metal, cf = CFrame.new(lx * scale, -1.65 * scale, lz * scale) })
			end
		end

	elseif name == "[บอส] ยักษ์วัดแจ้ง" then
		animStyle = "giant"
		root.Size = Vector3.new(2.7 * scale, 3.2 * scale, 1.65 * scale)
		-- เกราะอกแดง-ทอง + อินทรธนูไหล่ + เขี้ยวยักษ์ + ชฎายอดแหลม + กระบองหนามเหล็กดำ
		makeMonsterPart(model, rootCF, { name = "CrimsonArmor", size = Vector3.new(2.8 * scale, 2.0 * scale, 1.74 * scale), color = Color3.fromRGB(162, 32, 32), cf = CFrame.new(0, 0.2 * scale, 0) })
		makeMonsterPart(model, rootCF, { name = "GoldArmor", size = Vector3.new(2.9 * scale, 0.85 * scale, 1.82 * scale), color = accCol, material = Enum.Material.Metal, cf = CFrame.new(0, 0.85 * scale, 0) })
		makeMonsterPart(model, rootCF, { name = "GoldWaist", size = Vector3.new(2.85 * scale, 0.65 * scale, 1.8 * scale), color = accCol, material = Enum.Material.Metal, cf = CFrame.new(0, -1.1 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.85 * scale, 1.85 * scale, 1.85 * scale), color = headCol, cf = CFrame.new(0, 2.55 * scale, 0), lightColor = accCol, lightBrightness = 2.0, lightRange = 28 })
		addThaiChada(model, head.CFrame, scale * 1.1, accCol, 0.92)
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 225, 65), 0.94, 0.2, 0.45)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, head.CFrame, { name = "YakFang", size = Vector3.new(0.22 * scale, 0.62 * scale, 0.22 * scale), color = Color3.fromRGB(255, 255, 245), cf = CFrame.new(s * 0.48 * scale, -0.45 * scale, -0.95 * scale) * CFrame.Angles(math.rad(-20), 0, math.rad(s * -15)) })
			makeMonsterPart(model, rootCF, { name = "Pauldron", size = Vector3.new(1.25 * scale, 0.65 * scale, 1.35 * scale), color = accCol, material = Enum.Material.Metal, cf = CFrame.new(s * 1.85 * scale, 1.45 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.95 * scale, 2.55 * scale, 0.95 * scale), color = bodyCol, cf = CFrame.new(s * 1.85 * scale, 0.1 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(1.05 * scale, 2.2 * scale, 1.05 * scale), color = bodyCol, cf = CFrame.new(s * 0.68 * scale, -2.55 * scale, 0) })
		end
		-- กระบองหนามเหล็กดำในมือ
		makeMonsterPart(model, rootCF, { name = "GiantClub", size = Vector3.new(0.75 * scale, 5.4 * scale, 0.75 * scale), color = Color3.fromRGB(68, 72, 82), material = Enum.Material.Metal, cf = CFrame.new(2.25 * scale, 0.5 * scale, -1.2 * scale) * CFrame.Angles(math.rad(-35), 0, math.rad(15)) })
		makeMonsterPart(model, rootCF, { name = "ClubHead", size = Vector3.new(1.35 * scale, 1.65 * scale, 1.35 * scale), color = Color3.fromRGB(54, 58, 66), material = Enum.Material.Metal, shape = Enum.PartType.Ball, cf = CFrame.new(2.55 * scale, 2.4 * scale, -2.25 * scale) })

	elseif name == "กินรีนักรบ" then
		animStyle = "wings"
		root.Size = Vector3.new(1.8 * scale, 2.6 * scale, 1.1 * scale)
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.45 * scale, 1.5 * scale, 1.45 * scale), color = headCol, cf = CFrame.new(0, 2.1 * scale, 0) })
		addThaiChada(model, head.CFrame, scale * 0.85, Color3.fromRGB(255, 215, 70), 0.75)
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 130, 185), 0.74, 0.12, 0.34)
		-- ปีกกินรีสีชมพู-ทองสยาย 2 ข้าง
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Wing", size = Vector3.new(3.2 * scale, 1.75 * scale, 0.32 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(s * 2.35 * scale, 0.75 * scale, 0.65 * scale) * CFrame.Angles(0, math.rad(s * -20), math.rad(s * 18)) })
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.62 * scale, 2.0 * scale, 0.62 * scale), color = headCol, cf = CFrame.new(s * 1.28 * scale, 0.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.65 * scale, 1.85 * scale, 0.65 * scale), color = bodyCol, cf = CFrame.new(s * 0.45 * scale, -2.1 * scale, 0) })
		end

	elseif name == "คชสีห์" or name == "ราชสีห์หิมพานต์" then
		animStyle = "quadruped"
		local isElephantLion = (name == "คชสีห์")
		root.Size = Vector3.new(2.4 * scale, 2.1 * scale, 3.8 * scale)
		-- แผงคอไฟ/ทอง
		makeMonsterPart(model, rootCF, { name = "Mane", size = Vector3.new(2.75 * scale, 2.55 * scale, 1.4 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 0.65 * scale, -1.65 * scale) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.85 * scale, 1.75 * scale, 1.9 * scale), color = headCol, cf = CFrame.new(0, 0.85 * scale, -2.55 * scale) })
		if isElephantLion then
			-- งวงช้าง + งาคู่สีขาว
			makeMonsterPart(model, head.CFrame, { name = "Trunk", size = Vector3.new(0.55 * scale, 1.85 * scale, 0.55 * scale), color = headCol, cf = CFrame.new(0, -0.65 * scale, -1.2 * scale) * CFrame.Angles(math.rad(-24), 0, 0) })
			for _, s in ipairs({ -1, 1 }) do
				makeMonsterPart(model, head.CFrame, { name = "Tusk", size = Vector3.new(0.24 * scale, 1.15 * scale, 0.24 * scale), color = Color3.fromRGB(255, 255, 245), cf = CFrame.new(s * 0.62 * scale, -0.45 * scale, -1.15 * scale) * CFrame.Angles(math.rad(-32), 0, 0) })
			end
		else
			addThaiChada(model, head.CFrame, scale * 0.75, Color3.fromRGB(255, 215, 65), 0.9)
		end
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 95, 35), 0.96, 0.2, 0.45)
		makeMonsterPart(model, rootCF, { name = "Tail", size = Vector3.new(0.38 * scale, 0.38 * scale, 2.3 * scale), color = bodyCol, cf = CFrame.new(0, 0.55 * scale, 2.7 * scale) * CFrame.Angles(math.rad(25), 0, 0) })
		for _, lx in ipairs({ -0.9, 0.9 }) do
			for _, lz in ipairs({ -1.35, 1.35 }) do
				makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.7 * scale, 1.85 * scale, 0.7 * scale), color = bodyCol, cf = CFrame.new(lx * scale, -1.65 * scale, lz * scale) })
			end
		end

	elseif name == "[บอสใหญ่] พญานาค 7 เศียร" then
		animStyle = "slither"
		root.Size = Vector3.new(2.2 * scale, 3.0 * scale, 2.2 * scale)
		root.Transparency = 1
		-- ลำตัวพญานาคขดมรกตขอบทอง
		makeMonsterPart(model, rootCF, { name = "NagaCoil1", size = Vector3.new(5.2 * scale, 1.25 * scale, 5.2 * scale), color = bodyCol, shape = Enum.PartType.Cylinder, cf = CFrame.new(0, -1.9 * scale, 0.6 * scale) * CFrame.Angles(0, 0, math.rad(90)) })
		makeMonsterPart(model, rootCF, { name = "NagaCoil2", size = Vector3.new(3.8 * scale, 1.15 * scale, 3.8 * scale), color = headCol, shape = Enum.PartType.Cylinder, cf = CFrame.new(0, -0.8 * scale, 0.4 * scale) * CFrame.Angles(0, 0, math.rad(90)) })
		makeMonsterPart(model, rootCF, { name = "NagaTorso", size = Vector3.new(1.85 * scale, 3.8 * scale, 1.5 * scale), color = bodyCol, cf = CFrame.new(0, 1.2 * scale, 0) })
		-- เศียรพญานาค 7 เศียรแผ่พังพานเป็นซุ้มโค้ง พร้อมหงอนทองทุกเศียร!
		for i = -3, 3 do
			local ang = math.rad(i * 19)
			local hx = math.sin(ang) * 3.1 * scale
			local hy = (3.4 + math.cos(ang) * 1.15) * scale
			local hz = (-0.75 + math.abs(i) * 0.25) * scale
			local hPart = makeMonsterPart(model, rootCF, {
				name = i == 0 and "Head" or ("NagaHead_" .. tostring(i + 4)),
				size = Vector3.new(1.15 * scale, 1.05 * scale, 1.55 * scale),
				color = headCol,
				cf = CFrame.new(hx, hy, hz) * CFrame.Angles(0, -ang * 0.45, 0),
				lightColor = i == 0 and accCol or nil,
				lightBrightness = 2.6,
				lightRange = 34,
			})
			makeMonsterPart(model, hPart.CFrame, { name = "NagaCrest", size = Vector3.new(0.45 * scale, 1.35 * scale, 0.55 * scale), color = accCol, material = Enum.Material.Neon, cf = CFrame.new(0, 0.95 * scale, 0.1 * scale) })
			addEyesOnHead(model, hPart.CFrame, scale * 0.72, Color3.fromRGB(255, 225, 55), 0.78, 0.12, 0.38)
			if i == 0 then
				head = hPart
			end
		end

	elseif name == "[บอสใหญ่] พญาครุฑ" then
		animStyle = "wings"
		root.Size = Vector3.new(2.5 * scale, 3.0 * scale, 1.5 * scale)
		root.Color = Color3.fromRGB(238, 178, 52)
		-- เกราะทองอร่าม + ผ้านุ่งแดง + หัวครุฑจงอยปากทอง + ชฎาทอง + ปีกครุฑสีทองสยายใหญ่ตามคอนเซปต์อาร์ต
		makeMonsterPart(model, rootCF, { name = "GarudaArmor", size = Vector3.new(2.65 * scale, 1.8 * scale, 1.65 * scale), color = headCol, material = Enum.Material.Metal, cf = CFrame.new(0, 0.35 * scale, 0) })
		makeMonsterPart(model, rootCF, { name = "GarudaSkirt", size = Vector3.new(2.6 * scale, 1.0 * scale, 1.6 * scale), color = Color3.fromRGB(185, 36, 32), cf = CFrame.new(0, -1.1 * scale, 0) })
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.8 * scale, 1.75 * scale, 1.8 * scale), color = Color3.fromRGB(242, 186, 62), cf = CFrame.new(0, 2.4 * scale, 0), lightColor = headCol, lightBrightness = 2.6, lightRange = 36 })
		makeMonsterPart(model, head.CFrame, { name = "Beak", size = Vector3.new(0.68 * scale, 0.65 * scale, 1.35 * scale), color = Color3.fromRGB(255, 220, 75), material = Enum.Material.Neon, cf = CFrame.new(0, -0.18 * scale, -1.25 * scale) * CFrame.Angles(math.rad(-22), 0, 0) })
		addThaiChada(model, head.CFrame, scale * 1.05, headCol, 0.9)
		addEyesOnHead(model, head.CFrame, scale, Color3.fromRGB(255, 75, 35), 0.92, 0.22, 0.46)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "WingUpper", size = Vector3.new(4.8 * scale, 1.9 * scale, 0.42 * scale), color = Color3.fromRGB(245, 192, 58), material = Enum.Material.Metal, cf = CFrame.new(s * 3.4 * scale, 1.45 * scale, 0.72 * scale) * CFrame.Angles(0, math.rad(s * -16), math.rad(s * 28)) })
			makeMonsterPart(model, rootCF, { name = "WingGoldTip", size = Vector3.new(5.2 * scale, 0.85 * scale, 0.45 * scale), color = Color3.fromRGB(255, 224, 95), material = Enum.Material.Neon, cf = CFrame.new(s * 3.7 * scale, 0.4 * scale, 0.76 * scale) * CFrame.Angles(0, math.rad(s * -16), math.rad(s * 18)) })
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.88 * scale, 2.35 * scale, 0.88 * scale), color = Color3.fromRGB(238, 178, 52), cf = CFrame.new(s * 1.72 * scale, 0.1 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "TalonLeg", size = Vector3.new(0.85 * scale, 2.0 * scale, 0.85 * scale), color = headCol, material = Enum.Material.Metal, cf = CFrame.new(s * 0.68 * scale, -2.4 * scale, 0) })
		end

	else
		-- สำรองกรณีมีมอนสเตอร์ใหม่ในอนาคต
		head = makeMonsterPart(model, rootCF, { name = "Head", size = Vector3.new(1.6 * scale, 1.6 * scale, 1.6 * scale), color = headCol, cf = CFrame.new(0, (1.4 * scale * tall) + (0.9 * scale), 0) })
		addEyesOnHead(model, head.CFrame, scale, eyeCol, 0.78, 0.15, 0.35)
		for _, s in ipairs({ -1, 1 }) do
			makeMonsterPart(model, rootCF, { name = "Arm", size = Vector3.new(0.8 * scale, 2.2 * scale, 0.8 * scale), color = accCol, cf = CFrame.new(s * 1.5 * scale, 0.25 * scale, 0) })
			makeMonsterPart(model, rootCF, { name = "Leg", size = Vector3.new(0.85 * scale, 1.9 * scale, 0.85 * scale), color = bodyCol, cf = CFrame.new(s * 0.55 * scale, -2.1 * scale, 0) })
		end
	end

	return head, animStyle
end

local function spawnMonsterInZone(zoneCfg)
	local mCfg = pickWeighted(zoneCfg.Monsters)
	local scale = mCfg.Scale or 1
	local tall = mCfg.TallMultiplier or 1

	local angle = math.random() * math.pi * 2
	local dist = math.random(8, zoneCfg.SpawnRadius)
	local spawnPos = zoneCfg.Center + Vector3.new(math.cos(angle) * dist, 2.8 * scale * math.min(tall, 2.2), math.sin(angle) * dist)

	local model = Instance.new("Model")
	model.Name = "Monster_Z" .. tostring(zoneCfg.Id) .. "_" .. mCfg.Name

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.2 * scale, 2.8 * scale * tall, 1.3 * scale)
	root.Color = mCfg.BodyColor
	root.Material = Enum.Material.SmoothPlastic
	root.CFrame = CFrame.new(spawnPos) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
	root.Anchored = true
	root.CanCollide = false
	root.Parent = model

	local head, animStyle = buildCustomMonsterAppearance(model, root, mCfg, scale, tall)

	-- ป้ายชื่อ + หลอดเลือดมอนสเตอร์ (ขนาดแบบ 3D Studs ไม่ทะลุกำแพง ไม่ซ้อนกัน)
	local bg = Instance.new("BillboardGui")
	bg.Name = "HealthBillboard"
	bg.Size = UDim2.new(mCfg.IsBoss and 9.0 or 6.5, 0, mCfg.IsBoss and 2.5 or 1.9, 0)
	bg.StudsOffset = Vector3.new(0, 2.8 * scale, 0)
	bg.AlwaysOnTop = false
	bg.MaxDistance = 55
	bg.Parent = head

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, 0, 0.52, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = (mCfg.IsBoss and "👑 " or "") .. mCfg.Name
	nameLabel.TextColor3 = mCfg.IsBoss and Color3.fromRGB(255, 220, 75) or Color3.fromRGB(255, 248, 232)
	nameLabel.TextStrokeColor3 = Color3.fromRGB(14, 10, 16)
	nameLabel.TextStrokeTransparency = 0.25
	nameLabel.Font = Enum.Font.SourceSansBold
	nameLabel.TextScaled = true
	nameLabel.Parent = bg

	local hpBack = Instance.new("Frame")
	hpBack.Name = "HPBack"
	hpBack.Size = UDim2.new(0.92, 0, 0.4, 0)
	hpBack.Position = UDim2.new(0.04, 0, 0.55, 0)
	hpBack.BackgroundColor3 = Color3.fromRGB(24, 20, 30)
	hpBack.BorderSizePixel = 0
	hpBack.Parent = bg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = hpBack

	local hpStroke = Instance.new("UIStroke")
	hpStroke.Color = mCfg.IsBoss and Color3.fromRGB(255, 205, 65) or Color3.fromRGB(165, 130, 85)
	hpStroke.Thickness = mCfg.IsBoss and 2 or 1.4
	hpStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	hpStroke.Parent = hpBack

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = mCfg.IsBoss and Color3.fromRGB(255, 95, 35) or Color3.fromRGB(225, 55, 62)
	fill.BorderSizePixel = 0
	fill.Parent = hpBack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 8)
	fillCorner.Parent = fill

	local hpText = Instance.new("TextLabel")
	hpText.Name = "HPText"
	hpText.Size = UDim2.new(1, 0, 1, 0)
	hpText.BackgroundTransparency = 1
	hpText.TextColor3 = Color3.fromRGB(255, 255, 255)
	hpText.TextStrokeColor3 = Color3.fromRGB(14, 10, 16)
	hpText.TextStrokeTransparency = 0.25
	hpText.Font = Enum.Font.SourceSansBold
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

	-- อนิเมชันเคลื่อนไหวเฉพาะตามชนิดมอนสเตอร์ (กระโดด / ลอย / เลื้อย / เดินย่ำ / กระพือปีก)
	task.spawn(function()
		local phase = math.random() * math.pi * 2
		local basePivot = model:GetPivot()
		while model.Parent and model:GetAttribute("Alive") do
			phase += 0.1
			local offsetCF
			if animStyle == "hop" then
				local hopY = math.abs(math.sin(phase * 1.4)) * 1.6
				offsetCF = CFrame.new(0, hopY, 0) * CFrame.Angles(math.sin(phase * 1.4) * 0.18, math.sin(phase * 0.4) * 0.45, 0)
			elseif animStyle == "float" then
				local floatY = math.sin(phase * 0.9) * 0.95 + 0.6
				offsetCF = CFrame.new(math.cos(phase * 0.5) * 0.5, floatY, math.sin(phase * 0.5) * 0.5) * CFrame.Angles(0, math.sin(phase * 0.35) * 0.4, math.sin(phase * 0.7) * 0.08)
			elseif animStyle == "slither" then
				offsetCF = CFrame.new(math.sin(phase * 0.8) * 0.45, math.sin(phase * 1.1) * 0.25, 0) * CFrame.Angles(0, math.sin(phase * 0.8) * 0.35, math.sin(phase * 0.8) * 0.08)
			elseif animStyle == "wings" then
				local soarY = math.sin(phase * 1.2) * 0.85 + 1.0
				offsetCF = CFrame.new(0, soarY, 0) * CFrame.Angles(math.sin(phase * 0.9) * 0.1, math.sin(phase * 0.4) * 0.38, math.sin(phase * 1.2) * 0.09)
			elseif animStyle == "quadruped" then
				offsetCF = CFrame.new(0, math.abs(math.sin(phase * 1.1)) * 0.32, math.sin(phase * 0.55) * 0.7) * CFrame.Angles(math.sin(phase * 1.1) * 0.06, math.sin(phase * 0.4) * 0.42, 0)
			else
				offsetCF = CFrame.new(0, math.abs(math.sin(phase * 0.8)) * 0.28, 0) * CFrame.Angles(0, math.sin(phase * 0.32) * 0.32, math.sin(phase * 0.8) * 0.05)
			end
			model:PivotTo(basePivot * offsetCF)
			task.wait(0.04)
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
			if desc:IsA("ProximityPrompt") then
				if desc.Name == "ReturnHubPrompt" then
					desc.Triggered:Connect(function(player)
						warpPlayerToHub(player)
					end)
				else
					local nextZoneStr = string.match(desc.Name, "^WarpPortalPrompt_(%d+)$")
					if nextZoneStr then
						local nextZId = tonumber(nextZoneStr)
						desc.Triggered:Connect(function(player)
							tryWarpPlayerToZone(player, nextZId)
						end)
					end
				end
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

	elseif action == "ClaimPlaytime" then
		local rId = tonumber(payload.id)
		local reward = rId and GameConfig.PlaytimeRewards[rId]
		if not reward then
			return
		end
		data.ClaimedPlaytime = data.ClaimedPlaytime or {}
		if data.ClaimedPlaytime[tostring(rId)] then
			CombatFeedback:FireClient(player, { notice = "รับของขวัญชิ้นนี้ไปแล้ว!" })
			return
		end
		local elapsed = os.time() - (data.JoinTime or os.time())
		if elapsed < reward.Minutes * 60 then
			local left = math.ceil((reward.Minutes * 60 - elapsed) / 60)
			CombatFeedback:FireClient(player, { notice = "ต้องออนไลน์อีก " .. tostring(left) .. " นาที!" })
			return
		end
		data.ClaimedPlaytime[tostring(rId)] = true
		data.Gold += (reward.Gold or 0)
		data.Power += (reward.Power or 0)
		if reward.PowerBoostSec then
			data.PowerBoostUntil = math.max(os.time(), data.PowerBoostUntil or 0) + reward.PowerBoostSec
		end
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "รับของขวัญ " .. reward.Title .. " สำเร็จ!" })

	elseif action == "ClaimQuest" then
		local qId = tostring(payload.id or "")
		local quest = nil
		for _, q in ipairs(GameConfig.Quests) do
			if q.Id == qId then
				quest = q
				break
			end
		end
		if not quest then
			return
		end
		data.ClaimedQuests = data.ClaimedQuests or {}
		data.Stats = data.Stats or {}
		if data.ClaimedQuests[qId] then
			CombatFeedback:FireClient(player, { notice = "รับรางวัลเควสนี้ไปแล้ว!" })
			return
		end
		local cur = data.Stats[quest.StatKey] or 0
		if cur < quest.Target then
			CombatFeedback:FireClient(player, { notice = "เควสยังไม่ครบ (" .. tostring(cur) .. "/" .. tostring(quest.Target) .. ")" })
			return
		end
		data.ClaimedQuests[qId] = true
		data.Gold += (quest.Gold or 0)
		data.Power += (quest.Power or 0)
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "สำเร็จเควส: " .. quest.Title .. "!" })

	elseif action == "RedeemCode" then
		local code = string.upper(string.gsub(tostring(payload.code or ""), "%s+", ""))
		local reward = GameConfig.PromoCodes[code]
		if not reward then
			CombatFeedback:FireClient(player, { notice = "ไม่พบโค้ด '" .. code .. "' หรือโค้ดหมดอายุแล้ว!" })
			return
		end
		data.RedeemedCodes = data.RedeemedCodes or {}
		if data.RedeemedCodes[code] then
			CombatFeedback:FireClient(player, { notice = "คุณใช้โค้ด '" .. code .. "' ไปแล้ว!" })
			return
		end
		data.RedeemedCodes[code] = true
		data.Gold += (reward.Gold or 0)
		data.Power += (reward.Power or 0)
		syncPlayer(player)
		CombatFeedback:FireClient(player, { notice = "ใช้โค้ด " .. code .. " สำเร็จ! (" .. reward.Label .. ")" })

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
