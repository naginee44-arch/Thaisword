-- GameConfig.luau (ReplicatedStorage.GameConfig)
-- ชุดข้อมูลเกม Roblox Simulator / Auto-Battle RPG แนวไทย (ครบ 10 อาวุธ, 7 ชุดเกราะ, 7 รองเท้า, 5 โซน+บอส, 5 หุ่นซ้อม, ระบบเปิดผอบเครื่องราง & จุติ)

local GameConfig = {}

GameConfig.HubSpawn = Vector3.new(0, 5, 34)
GameConfig.ForgePosition = Vector3.new(-62, 5, -28)
GameConfig.TrainingPosition = Vector3.new(62, 5, 0)

-- ============================================================================
-- 1. อาวุธไทย ๆ 10 ขั้น (Common -> Mythic)
-- ============================================================================
GameConfig.Swords = {
	{
		Id = 1,
		Tier = "Common",
		Name = "ดาบไม้ซ้อม",
		Description = "ดาบไม้ขัดเรียบธรรมดา พลังโจมตีพื้นฐาน",
		Cost = 0,
		DamageMultiplier = 1,
		AttackBonus = 0,
		SpeedBonus = 0,
		CritChance = 0.05,
		Hits = 1,
		AoERadius = 0,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(168, 122, 74),
		HiltColor = Color3.fromRGB(92, 60, 32),
		GuardColor = Color3.fromRGB(122, 84, 48),
		Material = Enum.Material.Wood,
		BladeLength = 3.3,
		WeaponStyle = "Sword",
	},
	{
		Id = 2,
		Tier = "Common",
		Name = "มีดพร้า / ดาบปลายตัด",
		Description = "มีดเหล็กชาวบ้าน ด้ามไม้พันเชือก (+5% โจมตี)",
		Cost = 500,
		DamageMultiplier = 5,
		AttackBonus = 0.05,
		SpeedBonus = 0,
		CritChance = 0.05,
		Hits = 1,
		AoERadius = 0,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(148, 154, 162),
		HiltColor = Color3.fromRGB(108, 74, 42),
		GuardColor = Color3.fromRGB(185, 165, 118),
		Material = Enum.Material.Metal,
		BladeLength = 3.1,
		WeaponStyle = "Cleaver",
	},
	{
		Id = 3,
		Tier = "Uncommon",
		Name = "ดาบเมือง (ดาบล้านนา)",
		Description = "ดาบโค้งปลายแหลม ฟักไม้สวยงาม (ตีไวขึ้น +12%)",
		Cost = 15e3,
		DamageMultiplier = 25,
		AttackBonus = 0.08,
		SpeedBonus = 0.12,
		CritChance = 0.08,
		Hits = 1,
		AoERadius = 0,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(205, 212, 222),
		HiltColor = Color3.fromRGB(128, 32, 32),
		GuardColor = Color3.fromRGB(224, 178, 66),
		Material = Enum.Material.Metal,
		BladeLength = 3.9,
		WeaponStyle = "Sword",
	},
	{
		Id = 4,
		Tier = "Uncommon",
		Name = "ง้าว (ของ้าว)",
		Description = "ด้ามยาว ใบดาบโค้งใหญ่ (กวาดมอน AoE รอบเป้าหมาย)",
		Cost = 500e3,
		DamageMultiplier = 150,
		AttackBonus = 0.1,
		SpeedBonus = 0,
		CritChance = 0.08,
		Hits = 1,
		AoERadius = 12,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(190, 198, 210),
		HiltColor = Color3.fromRGB(98, 52, 28),
		GuardColor = Color3.fromRGB(222, 175, 58),
		Material = Enum.Material.Metal,
		BladeLength = 5.4,
		WeaponStyle = "Polearm",
	},
	{
		Id = 5,
		Tier = "Rare",
		Name = "ดาบคู่ (เพลงดาบไทย)",
		Description = "ถือสองมือ ด้ามพันสายสิญจน์ (คอมโบ 2 ฮิตต่อครั้ง!)",
		Cost = 25e6,
		DamageMultiplier = 1e3,
		AttackBonus = 0.12,
		SpeedBonus = 0.15,
		CritChance = 0.1,
		Hits = 2,
		AoERadius = 0,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(220, 228, 238),
		HiltColor = Color3.fromRGB(240, 235, 215),
		GuardColor = Color3.fromRGB(228, 185, 72),
		Material = Enum.Material.Metal,
		BladeLength = 3.7,
		WeaponStyle = "Dual",
	},
	{
		Id = 6,
		Tier = "Rare",
		Name = "ตรีศูล (สามง่าม)",
		Description = "หอกสามง่ามทองเหลือง มีแสงวิบวับ (+15% โอกาสคริติคอล)",
		Cost = 1.5e9,
		DamageMultiplier = 8e3,
		AttackBonus = 0.15,
		SpeedBonus = 0.08,
		CritChance = 0.25,
		Hits = 1,
		AoERadius = 8,
		GhostBonus = 0,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(245, 205, 78),
		HiltColor = Color3.fromRGB(155, 112, 32),
		GuardColor = Color3.fromRGB(255, 225, 110),
		Material = Enum.Material.Neon,
		Glow = true,
		GlowColor = Color3.fromRGB(255, 215, 85),
		BladeLength = 5.2,
		WeaponStyle = "Trident",
	},
	{
		Id = 7,
		Tier = "Epic",
		Name = "ดาบฟ้าฟื้น",
		Description = "ดาบสีเงินอมดำ ไอหมอกม่วง-น้ำเงิน (ปล่อยคลื่นดาบ AoE!)",
		Cost = 100e9,
		DamageMultiplier = 60e3,
		AttackBonus = 0.25,
		SpeedBonus = 0.15,
		CritChance = 0.2,
		Hits = 1,
		AoERadius = 16,
		GhostBonus = 0.25,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(115, 145, 235),
		HiltColor = Color3.fromRGB(32, 26, 62),
		GuardColor = Color3.fromRGB(245, 205, 75),
		Material = Enum.Material.Neon,
		Glow = true,
		GlowColor = Color3.fromRGB(130, 110, 255),
		Particles = true,
		BladeLength = 4.9,
		WeaponStyle = "Sword",
	},
	{
		Id = 8,
		Tier = "Epic",
		Name = "พระแสงขรรค์",
		Description = "ดาบศักดิ์สิทธิ์สองคม ด้ามทองคำ (+60% ดาเมจใส่มอนประเภทผี!)",
		Cost = 5e12,
		DamageMultiplier = 500e3,
		AttackBonus = 0.3,
		SpeedBonus = 0.18,
		CritChance = 0.22,
		Hits = 1,
		AoERadius = 14,
		GhostBonus = 0.6,
		PoisonDPS = 0,
		BladeColor = Color3.fromRGB(255, 235, 150),
		HiltColor = Color3.fromRGB(210, 165, 42),
		GuardColor = Color3.fromRGB(255, 80, 95),
		Material = Enum.Material.Neon,
		Glow = true,
		GlowColor = Color3.fromRGB(255, 225, 110),
		Particles = true,
		BladeLength = 4.8,
		WeaponStyle = "Sword",
	},
	{
		Id = 9,
		Tier = "Legendary",
		Name = "กริชพญานาค",
		Description = "ดาบคลื่นลายเกล็ดนาค ออร่าเขียว/ทอง (โจมตีติดพิษ DoT!)",
		Cost = 250e12,
		DamageMultiplier = 5e6,
		AttackBonus = 0.4,
		SpeedBonus = 0.22,
		CritChance = 0.28,
		Hits = 2,
		AoERadius = 16,
		GhostBonus = 0.35,
		PoisonDPS = 0.45, -- ติดพิษเพิ่ม 45% ของดาเมจต่อเนื่อง
		BladeColor = Color3.fromRGB(58, 235, 140),
		HiltColor = Color3.fromRGB(240, 195, 55),
		GuardColor = Color3.fromRGB(255, 220, 85),
		Material = Enum.Material.Neon,
		Glow = true,
		GlowColor = Color3.fromRGB(65, 255, 155),
		Particles = true,
		BladeLength = 4.2,
		WeaponStyle = "Kris",
	},
	{
		Id = 10,
		Tier = "Mythic",
		Name = "ดาบสุริยันจันทรา (ศาสตราเทวะ)",
		Description = "ดาบทองคำเปลวเพลิง อักขระยันต์ลอย (ฟันคลื่นอักขระรอบทิศ!)",
		Cost = 50e15,
		DamageMultiplier = 100e6,
		AttackBonus = 0.6,
		SpeedBonus = 0.28,
		CritChance = 0.35,
		Hits = 2,
		AoERadius = 26,
		GhostBonus = 0.75,
		PoisonDPS = 0.5,
		BladeColor = Color3.fromRGB(255, 215, 72),
		HiltColor = Color3.fromRGB(190, 32, 32),
		GuardColor = Color3.fromRGB(255, 242, 165),
		Material = Enum.Material.Neon,
		Glow = true,
		GlowColor = Color3.fromRGB(255, 160, 45),
		Particles = true,
		BladeLength = 5.6,
		WeaponStyle = "Sword",
	},
}

-- ============================================================================
-- 2. ชุดเกราะ / เสื้อผ้าไทย ๆ 7 ระดับ (สเกล K -> Qa: MaxHP + Defense + คูณเหรียญ/พลัง)
-- ============================================================================
GameConfig.Armors = {
	{
		Id = 1,
		Name = "ชุดม่อฮ่อม / ผ้าขาวม้า",
		Description = "ชุดชาวบ้านเริ่มต้น (+150 HP, +10 DEF)",
		Cost = 0,
		MaxHealth = 150,
		Defense = 10,
		DamageBonus = 0,
		GoldMultiplier = 1.0,
		PowerMultiplier = 1.0,
		Color = Color3.fromRGB(52, 74, 118),
		AccentColor = Color3.fromRGB(185, 52, 52),
	},
	{
		Id = 2,
		Name = "ชุดเสือป่า / เสื้อยันต์แดง",
		Description = "เสื้อยันต์เกราะเพชร (+5K HP, +500 DEF, +25% โจมตี)",
		Cost = 2.5e3,
		MaxHealth = 5e3,
		Defense = 500,
		DamageBonus = 0.25,
		GoldMultiplier = 1.25,
		PowerMultiplier = 1.3,
		Color = Color3.fromRGB(165, 28, 28),
		AccentColor = Color3.fromRGB(240, 200, 75),
	},
	{
		Id = 3,
		Name = "ชุดนักรบบางระจัน",
		Description = "สายสิญจน์ไขว้อก ผ้าประเจียด (+150K HP, +15K DEF, x1.6 เหรียญ)",
		Cost = 50e3,
		MaxHealth = 150e3,
		Defense = 15e3,
		DamageBonus = 0.65,
		GoldMultiplier = 1.6,
		PowerMultiplier = 1.75,
		Color = Color3.fromRGB(78, 42, 34),
		AccentColor = Color3.fromRGB(210, 40, 40),
	},
	{
		Id = 4,
		Name = "เกราะขุนศึกอยุธยา",
		Description = "เกราะอกทองเหลือง+หมวกขุนศึก (+5M HP, +500K DEF, x2.2 เหรียญ)",
		Cost = 5e6,
		MaxHealth = 5e6,
		Defense = 500e3,
		DamageBonus = 1.4,
		GoldMultiplier = 2.2,
		PowerMultiplier = 2.4,
		Color = Color3.fromRGB(122, 78, 40),
		AccentColor = Color3.fromRGB(235, 190, 68),
	},
	{
		Id = 5,
		Name = "ชุดฤาษี / จอมขมังเวทลายเสือ",
		Description = "ออร่าสายสิญจน์ (+500M HP, +50M DEF, x3.2 เหรียญ)",
		Cost = 5e9,
		MaxHealth = 500e6,
		Defense = 50e6,
		DamageBonus = 2.8,
		GoldMultiplier = 3.2,
		PowerMultiplier = 3.5,
		Color = Color3.fromRGB(218, 128, 32),
		AccentColor = Color3.fromRGB(255, 240, 175),
		HasAura = true,
	},
	{
		Id = 6,
		Name = "ชุดราชปะแตนทอง / เกราะพระยา",
		Description = "เกราะขุนนางทองอร่าม (+250B HP, +25B DEF, x5 เหรียญ)",
		Cost = 5e12,
		MaxHealth = 250e9,
		Defense = 25e9,
		DamageBonus = 5.5,
		GoldMultiplier = 5.0,
		PowerMultiplier = 5.5,
		Color = Color3.fromRGB(245, 205, 72),
		AccentColor = Color3.fromRGB(255, 248, 220),
		HasAura = true,
	},
	{
		Id = 7,
		Name = "ชุดเกราะเทพหนุมาน / ทศกัณฐ์",
		Description = "ชฎาและเกราะเทพเรืองแสง (+250T HP, +25T DEF, x10 เหรียญ!)",
		Cost = 25e15,
		MaxHealth = 250e12,
		Defense = 25e12,
		DamageBonus = 12.0,
		GoldMultiplier = 10.0,
		PowerMultiplier = 10.0,
		Color = Color3.fromRGB(255, 192, 42),
		AccentColor = Color3.fromRGB(255, 65, 35),
		HasAura = true,
		HasCrown = true,
	},
}

-- ============================================================================
-- 3. รองเท้า / สนับแข้ง 7 ระดับ (WalkSpeed 16..58 คุมง่ายไม่ทะลุกำแพง + Dodge + คูณเหรียญ)
-- ============================================================================
GameConfig.Boots = {
	{
		Id = 1,
		Name = "รองเท้าสานหญ้า",
		Description = "ความเร็วเริ่มต้น (WalkSpeed 16)",
		Cost = 0,
		WalkSpeed = 16,
		DodgeChance = 0,
		GoldBonus = 0,
		TrailColor = nil,
	},
	{
		Id = 2,
		Name = "รองเท้าแตะช้างดาว",
		Description = "ตำนานขาว-น้ำเงิน! (Speed 22, หลบ +5%, เหรียญ +10%)",
		Cost = 1.5e3,
		WalkSpeed = 22,
		DodgeChance = 0.05,
		GoldBonus = 0.1,
		TrailColor = Color3.fromRGB(80, 165, 255),
	},
	{
		Id = 3,
		Name = "รองเท้าหนังวัวโบราณ",
		Description = "รองเท้าทหารไทย (Speed 28, หลบ +10%, เหรียญ +25%)",
		Cost = 35e3,
		WalkSpeed = 28,
		DodgeChance = 0.1,
		GoldBonus = 0.25,
		TrailColor = Color3.fromRGB(165, 112, 62),
	},
	{
		Id = 4,
		Name = "ผ้าพันแข้งลายเสือ (นักมวย)",
		Description = "คล่องตัวสูง (Speed 35, หลบ +15%, เหรียญ +50%)",
		Cost = 3.5e6,
		WalkSpeed = 35,
		DodgeChance = 0.15,
		GoldBonus = 0.5,
		TrailColor = Color3.fromRGB(238, 145, 38),
	},
	{
		Id = 5,
		Name = "เกือกทองติดปีก (ขุนศึก)",
		Description = "วิ่งไวประกายทอง (Speed 42, หลบ +22%, เหรียญ +100%)",
		Cost = 3.5e9,
		WalkSpeed = 42,
		DodgeChance = 0.22,
		GoldBonus = 1.0,
		TrailColor = Color3.fromRGB(255, 215, 65),
	},
	{
		Id = 6,
		Name = "รองเท้าลมพายุ (วายุภักษ์)",
		Description = "ปีกนกข้อเท้า (Speed 50, หลบ +30%, เหรียญ +200%)",
		Cost = 3.5e12,
		WalkSpeed = 50,
		DodgeChance = 0.3,
		GoldBonus = 2.0,
		TrailColor = Color3.fromRGB(120, 245, 255),
	},
	{
		Id = 7,
		Name = "เกือกแก้ว / รองเท้าพญาครุฑ",
		Description = "ระดับสูงสุดคุมง่าย (Speed 58, หลบ +40%, เหรียญ +400%!)",
		Cost = 15e15,
		WalkSpeed = 58,
		DodgeChance = 0.4,
		GoldBonus = 4.0,
		TrailColor = Color3.fromRGB(255, 95, 45),
	},
}

-- ============================================================================
-- 4. ระบบเปิดผอบ / สุ่มเครื่องราง (Amulet Gacha - แทนไข่สัตว์เลี้ยง)
-- ============================================================================
GameConfig.AmuletBoxCost = 500
GameConfig.Amulets = {
	{
		Id = "Kuman",
		Name = "กุมารทอง",
		Rarity = "Common",
		Weight = 40,
		Description = "+30% พลังโจมตีทั้งหมด",
		DamageBonus = 0.30,
		GoldBonus = 0.10,
		SpeedBonus = 0,
		Color = Color3.fromRGB(255, 210, 85),
	},
	{
		Id = "NangKwak",
		Name = "นางกวัก",
		Rarity = "Uncommon",
		Weight = 30,
		Description = "+55% เหรียญดรอปจากมอนสเตอร์",
		DamageBonus = 0.10,
		GoldBonus = 0.55,
		SpeedBonus = 0,
		Color = Color3.fromRGB(255, 145, 190),
	},
	{
		Id = "KwaiThanu",
		Name = "ควายธนูจิ๋ว",
		Rarity = "Rare",
		Weight = 18,
		Description = "+80% พลังโจมตี ช่วยพุ่งชนมอน!",
		DamageBonus = 0.80,
		GoldBonus = 0.15,
		SpeedBonus = 0.05,
		Color = Color3.fromRGB(175, 85, 45),
	},
	{
		Id = "PhayaTor",
		Name = "พญาต่อเงินต่อทอง",
		Rarity = "Epic",
		Weight = 9,
		Description = "ฟันไวขึ้น +22% และ +45% เหรียญ!",
		DamageBonus = 0.45,
		GoldBonus = 0.45,
		SpeedBonus = 0.22,
		Color = Color3.fromRGB(255, 232, 70),
	},
	{
		Id = "GarudaMini",
		Name = "เครื่องรางพญาครุฑ",
		Rarity = "Mythic",
		Weight = 3,
		Description = "+180% โจมตี, +120% เหรียญ, ฟันไว +25%!",
		DamageBonus = 1.80,
		GoldBonus = 1.20,
		SpeedBonus = 0.25,
		Color = Color3.fromRGB(255, 78, 45),
	},
}

-- ============================================================================
-- 5. หุ่นซ้อมฟันดาบในฐานกลางตามลำดับขั้น 6 ขั้น (Training Dummies)
-- ============================================================================
GameConfig.TrainingDummies = {
	{
		Tier = 1,
		Name = "หุ่นฟาง (ขั้น 1)",
		RequiredPower = 0,
		PowerGain = 10,
		Position = Vector3.new(74, 3.5, -45),
	},
	{
		Tier = 2,
		Name = "หุ่นไม้ไผ่พันเชือก (ขั้น 2)",
		RequiredPower = 500,
		PowerGain = 250,
		Position = Vector3.new(74, 3.5, -27),
	},
	{
		Tier = 3,
		Name = "หุ่นไม้สัก (ขั้น 3)",
		RequiredPower = 50e3,
		PowerGain = 15e3,
		Position = Vector3.new(74, 3.5, -9),
	},
	{
		Tier = 4,
		Name = "เสาหินอักขระ (ขั้น 4)",
		RequiredPower = 100e6,
		PowerGain = 2.5e6,
		Position = Vector3.new(74, 3.5, 9),
	},
	{
		Tier = 5,
		Name = "ศิลาทองคำ (ขั้น 5)",
		RequiredPower = 100e9,
		PowerGain = 500e6,
		Position = Vector3.new(74, 3.5, 27),
	},
	{
		Tier = 6,
		Name = "แท่นเหล็กไหล (ขั้น 6)",
		RequiredPower = 100e12,
		PowerGain = 100e9,
		Position = Vector3.new(74, 3.5, 45),
	},
}

-- ============================================================================
-- 6. โซนมอนสเตอร์ไทย & บอสประจำด่าน 5 โซน (สเกล K -> M -> B -> T -> Qa -> Qi)
-- ============================================================================
GameConfig.Zones = {
	{
		Id = 1,
		Name = "ป่าชานหมู่บ้าน",
		Subtitle = "โซน 1 (ระดับ K) | บอส: เสือสมิง",
		RequiredPower = 0,
		WarpPosition = Vector3.new(0, 5, -225),
		Center = Vector3.new(0, 3, -280),
		SpawnRadius = 40,
		MaxMonsters = 6,
		Monsters = {
			{
				Name = "หมูป่าเขี้ยวตัน",
				MaxHealth = 150,
				Attack = 10,
				GoldReward = 50,
				PowerReward = 25,
				Scale = 0.95,
				BodyColor = Color3.fromRGB(108, 74, 52),
				HeadColor = Color3.fromRGB(92, 62, 44),
				AccentColor = Color3.fromRGB(235, 230, 215),
				Weight = 50,
			},
			{
				Name = "งูเห่าดง",
				MaxHealth = 2.5e3,
				Attack = 80,
				GoldReward = 600,
				PowerReward = 300,
				Scale = 0.9,
				BodyColor = Color3.fromRGB(48, 128, 62),
				HeadColor = Color3.fromRGB(62, 155, 76),
				AccentColor = Color3.fromRGB(235, 210, 65),
				Weight = 35,
			},
			{
				Name = "[บอส] เสือสมิง",
				MaxHealth = 250e3,
				Attack = 1.5e3,
				GoldReward = 50e3,
				PowerReward = 25e3,
				Scale = 1.55,
				BodyColor = Color3.fromRGB(220, 122, 28),
				HeadColor = Color3.fromRGB(235, 140, 38),
				AccentColor = Color3.fromRGB(42, 26, 18),
				IsBoss = true,
				Weight = 15,
			},
		},
	},
	{
		Id = 2,
		Name = "ป่าช้าและวัดร้าง",
		Subtitle = "โซน 2 (ระดับ M) | บอส: ผีเปรต",
		RequiredPower = 100e3,
		WarpPosition = Vector3.new(-225, 5, 0),
		Center = Vector3.new(-285, 3, 0),
		SpawnRadius = 42,
		MaxMonsters = 6,
		Monsters = {
			{
				Name = "ผีกองกอย",
				MaxHealth = 1.2e6,
				Attack = 8e3,
				GoldReward = 250e3,
				PowerReward = 150e3,
				Scale = 0.92,
				BodyColor = Color3.fromRGB(78, 86, 72),
				HeadColor = Color3.fromRGB(165, 175, 155),
				AccentColor = Color3.fromRGB(190, 45, 45),
				IsGhost = true,
				Weight = 35,
			},
			{
				Name = "ผีกระสือ",
				MaxHealth = 8.5e6,
				Attack = 35e3,
				GoldReward = 1.5e6,
				PowerReward = 900e3,
				Scale = 1.05,
				BodyColor = Color3.fromRGB(75, 28, 88),
				HeadColor = Color3.fromRGB(215, 225, 215),
				AccentColor = Color3.fromRGB(95, 255, 125),
				IsGhost = true,
				Weight = 30,
			},
			{
				Name = "ผีตาโขน",
				MaxHealth = 35e6,
				Attack = 120e3,
				GoldReward = 8e6,
				PowerReward = 4.5e6,
				Scale = 1.15,
				BodyColor = Color3.fromRGB(185, 48, 48),
				HeadColor = Color3.fromRGB(245, 232, 185),
				AccentColor = Color3.fromRGB(245, 195, 55),
				IsGhost = true,
				Weight = 22,
			},
			{
				Name = "[บอส] ผีเปรต",
				MaxHealth = 150e6,
				Attack = 500e3,
				GoldReward = 50e6,
				PowerReward = 25e6,
				Scale = 1.2,
				TallMultiplier = 3.2,
				BodyColor = Color3.fromRGB(132, 122, 118),
				HeadColor = Color3.fromRGB(152, 142, 138),
				AccentColor = Color3.fromRGB(195, 255, 145),
				IsGhost = true,
				IsBoss = true,
				Weight = 13,
			},
		},
	},
	{
		Id = 3,
		Name = "ลุ่มน้ำโขงและถ้ำนาคา",
		Subtitle = "โซน 3 (ระดับ B) | บอส: พญาชาละวัน",
		RequiredPower = 100e6,
		WarpPosition = Vector3.new(0, 5, 225),
		Center = Vector3.new(0, 3, 285),
		SpawnRadius = 42,
		MaxMonsters = 6,
		Monsters = {
			{
				Name = "ผีพรายน้ำ",
				MaxHealth = 1.5e9,
				Attack = 2.5e6,
				GoldReward = 300e6,
				PowerReward = 180e6,
				Scale = 1.15,
				BodyColor = Color3.fromRGB(42, 132, 165),
				HeadColor = Color3.fromRGB(150, 228, 240),
				AccentColor = Color3.fromRGB(95, 245, 255),
				IsGhost = true,
				Weight = 45,
			},
			{
				Name = "จระเข้ยักษ์",
				MaxHealth = 12e9,
				Attack = 15e6,
				GoldReward = 2.5e9,
				PowerReward = 1.5e9,
				Scale = 1.3,
				BodyColor = Color3.fromRGB(48, 108, 62),
				HeadColor = Color3.fromRGB(58, 128, 72),
				AccentColor = Color3.fromRGB(210, 195, 110),
				Weight = 40,
			},
			{
				Name = "[บอส] พญาชาละวัน",
				MaxHealth = 150e9,
				Attack = 120e6,
				GoldReward = 50e9,
				PowerReward = 25e9,
				Scale = 2.0,
				BodyColor = Color3.fromRGB(32, 32, 36),
				HeadColor = Color3.fromRGB(235, 188, 52),
				AccentColor = Color3.fromRGB(255, 215, 70),
				IsGiant = true,
				IsBoss = true,
				Weight = 15,
			},
		},
	},
	{
		Id = 4,
		Name = "หุบเขายักษ์",
		Subtitle = "โซน 4 (ระดับ T) | บอส: ยักษ์วัดแจ้ง",
		RequiredPower = 100e9,
		WarpPosition = Vector3.new(225, 5, 0),
		Center = Vector3.new(285, 3, 0),
		SpawnRadius = 42,
		MaxMonsters = 6,
		Monsters = {
			{
				Name = "หุ่นพยนต์",
				MaxHealth = 1.5e12,
				Attack = 800e6,
				GoldReward = 300e9,
				PowerReward = 180e9,
				Scale = 1.3,
				BodyColor = Color3.fromRGB(185, 152, 78),
				HeadColor = Color3.fromRGB(205, 172, 95),
				AccentColor = Color3.fromRGB(175, 75, 255),
				Weight = 45,
			},
			{
				Name = "ควายธนู",
				MaxHealth = 15e12,
				Attack = 5e9,
				GoldReward = 3e12,
				PowerReward = 1.8e12,
				Scale = 1.5,
				BodyColor = Color3.fromRGB(62, 42, 36),
				HeadColor = Color3.fromRGB(78, 52, 44),
				AccentColor = Color3.fromRGB(255, 95, 45),
				Weight = 40,
			},
			{
				Name = "[บอส] ยักษ์วัดแจ้ง",
				MaxHealth = 150e12,
				Attack = 45e9,
				GoldReward = 50e12,
				PowerReward = 25e12,
				Scale = 2.15,
				BodyColor = Color3.fromRGB(36, 112, 62),
				HeadColor = Color3.fromRGB(48, 138, 76),
				AccentColor = Color3.fromRGB(255, 210, 58),
				IsGiant = true,
				IsBoss = true,
				Weight = 15,
			},
		},
	},
	{
		Id = 5,
		Name = "ป่าหิมพานต์ (End-Game)",
		Subtitle = "โซน 5 (ระดับ Qa-Qi) | บอสใหญ่: พญาครุฑ & พญานาค 7 เศียร",
		RequiredPower = 100e12,
		WarpPosition = Vector3.new(225, 5, -225),
		Center = Vector3.new(285, 3, -285),
		SpawnRadius = 46,
		MaxMonsters = 6,
		Monsters = {
			{
				Name = "กินรีนักรบ",
				MaxHealth = 2e15,
				Attack = 500e9,
				GoldReward = 400e12,
				PowerReward = 250e12,
				Scale = 1.35,
				BodyColor = Color3.fromRGB(245, 210, 120),
				HeadColor = Color3.fromRGB(255, 232, 185),
				AccentColor = Color3.fromRGB(255, 115, 165),
				Weight = 42,
			},
			{
				Name = "คชสีห์",
				MaxHealth = 25e15,
				Attack = 4e12,
				GoldReward = 5e15,
				PowerReward = 3e15,
				Scale = 1.65,
				BodyColor = Color3.fromRGB(235, 175, 55),
				HeadColor = Color3.fromRGB(215, 215, 225),
				AccentColor = Color3.fromRGB(255, 80, 45),
				Weight = 38,
			},
			{
				Name = "[บอสใหญ่] พญาครุฑ",
				MaxHealth = 500e15,
				Attack = 50e12,
				GoldReward = 150e15,
				PowerReward = 80e15,
				Scale = 2.4,
				BodyColor = Color3.fromRGB(205, 38, 32),
				HeadColor = Color3.fromRGB(255, 205, 55),
				AccentColor = Color3.fromRGB(255, 145, 35),
				IsGiant = true,
				IsBoss = true,
				Weight = 12,
			},
			{
				Name = "[บอสใหญ่] พญานาค 7 เศียร",
				MaxHealth = 5e18,
				Attack = 500e12,
				GoldReward = 2e18,
				PowerReward = 1e18,
				Scale = 2.35,
				BodyColor = Color3.fromRGB(32, 185, 112),
				HeadColor = Color3.fromRGB(58, 235, 145),
				AccentColor = Color3.fromRGB(255, 215, 60),
				IsGiant = true,
				IsBoss = true,
				Weight = 8,
			},
		},
	},
}

-- ============================================================================
-- 7. อัปเกรดสเตตัส & ระบบจุติ (Rebirth)
-- ============================================================================
GameConfig.Upgrades = {
	Attack = {
		Name = "อัปเกรดพลังโจมตี",
		BaseCost = 60,
		CostScale = 1.55,
		MaxLevel = 50,
		BonusPerLevel = 0.25,
	},
	Speed = {
		Name = "อัปเกรดความเร็วฟัน",
		BaseCost = 100,
		CostScale = 1.7,
		MaxLevel = 15,
		BaseCooldown = 0.85,
		ReductionPerLevel = 0.035,
	},
	Gold = {
		Name = "อัปเกรดโชคเหรียญ",
		BaseCost = 120,
		CostScale = 1.65,
		MaxLevel = 30,
		BonusPerLevel = 0.25,
	},
}

-- ============================================================================
-- 8. ระบบ x2 & ร้านเติมเงิน Robux (GamePasses & Developer Products)
-- หมายเหตุ: เมื่อ Publish เกมขึ้น Roblox แล้ว ให้เปลี่ยน GamePassId / ProductId จาก 0 เป็น ID จริงจาก Creator Hub
-- (ระหว่างทดสอบใน Roblox Studio หาก ID เป็น 0 จะทำงานในโหมดทดสอบ กดซื้อจำลองได้ทันที!)
-- ============================================================================
GameConfig.GamePasses = {
	{
		Key = "X2Gold",
		Name = "เหรียญ x2 ถาวร (2x Gold)",
		Description = "ได้รับเหรียญจากมอนสเตอร์และบอสคูณ 2 ตลอดไป!",
		RobuxPrice = 199,
		GamePassId = 0, -- ใส่ GamePass ID จริงที่นี่
		Color = Color3.fromRGB(255, 215, 65),
	},
	{
		Key = "X2Power",
		Name = "พลัง x2 ถาวร (2x Power)",
		Description = "ซ้อมหุ่นและตีมอนได้พลังคูณ 2 ตลอดไป!",
		RobuxPrice = 199,
		GamePassId = 0, -- ใส่ GamePass ID จริงที่นี่
		Color = Color3.fromRGB(95, 225, 255),
	},
	{
		Key = "X2Damage",
		Name = "ดาเมจ x2 ถาวร (2x Damage)",
		Description = "ฟันมอนสเตอร์และบอสแรงขึ้น 2 เท่าถาวร!",
		RobuxPrice = 299,
		GamePassId = 0, -- ใส่ GamePass ID จริงที่นี่
		Color = Color3.fromRGB(255, 95, 75),
	},
	{
		Key = "VIP",
		Name = "VIP ขุนศึก (x1.5 ทุกอย่าง + วิ่งไว +6)",
		Description = "เหรียญ x1.5, พลัง x1.5, ดาเมจ x1.5 และ WalkSpeed +6 ถาวร!",
		RobuxPrice = 399,
		GamePassId = 0, -- ใส่ GamePass ID จริงที่นี่
		Color = Color3.fromRGB(210, 120, 255),
	},
}

GameConfig.DevProducts = {
	{
		Key = "BoostGold15m",
		Name = "ยาคูณ 2 เหรียญ (15 นาที)",
		Description = "เพิ่มเหรียญดรอป x2 เป็นเวลา 15 นาที (ซ้อนกับ GamePass ได้เป็น x4!)",
		RobuxPrice = 49,
		ProductId = 0, -- ใส่ Developer Product ID จริงที่นี่
		RewardType = "GoldBoost",
		Amount = 900, -- 900 วินาที = 15 นาที
		Color = Color3.fromRGB(255, 200, 60),
	},
	{
		Key = "BoostPower15m",
		Name = "ยาคูณ 2 พลัง (15 นาที)",
		Description = "เพิ่มพลังซ้อมและฟาร์ม x2 เป็นเวลา 15 นาที (ซ้อนกับ GamePass ได้เป็น x4!)",
		RobuxPrice = 49,
		ProductId = 0, -- ใส่ Developer Product ID จริงที่นี่
		RewardType = "PowerBoost",
		Amount = 900,
		Color = Color3.fromRGB(85, 210, 255),
	},
	{
		Key = "GoldPackSmall",
		Name = "ถุงเหรียญ +25,000 เหรียญ",
		Description = "รับทันที 25,000 เหรียญ ไว้ตีดาบและเปิดผอบ!",
		RobuxPrice = 99,
		ProductId = 0, -- ใส่ Developer Product ID จริงที่นี่
		RewardType = "Gold",
		Amount = 25000,
		Color = Color3.fromRGB(95, 225, 115),
	},
	{
		Key = "GoldPackLarge",
		Name = "หีบสมบัติ +250,000 เหรียญ",
		Description = "รับทันที 250,000 เหรียญ ลัดขั้นไปดาบฟ้าฟื้นได้ไวสุดๆ!",
		RobuxPrice = 399,
		ProductId = 0, -- ใส่ Developer Product ID จริงที่นี่
		RewardType = "Gold",
		Amount = 250000,
		Color = Color3.fromRGB(255, 165, 45),
	},
}

-- ============================================================================
-- 9. ระบบดึงผู้เล่น (Playtime Rewards + Quests + Promo Codes)
-- ============================================================================
GameConfig.PlaytimeRewards = {
	{ Id = 1, Minutes = 5, Title = "ออนไลน์ 5 นาที", Gold = 2500, Power = 1000 },
	{ Id = 2, Minutes = 10, Title = "ออนไลน์ 10 นาที", Gold = 15000, Power = 8000 },
	{ Id = 3, Minutes = 20, Title = "ออนไลน์ 20 นาที", Gold = 120000, Power = 50000 },
	{ Id = 4, Minutes = 30, Title = "ออนไลน์ 30 นาที (บัฟ x2 พลัง 15 นาที!)", Gold = 500000, Power = 250000, PowerBoostSec = 900 },
}

GameConfig.Quests = {
	{ Id = "train_50", Title = "ฝึกฟันหุ่นซ้อม 50 ครั้ง", StatKey = "DummyHits", Target = 50, Gold = 5000, Power = 2500 },
	{ Id = "kill_10", Title = "กำจัดมอนสเตอร์ 10 ตัว", StatKey = "MonstersKilled", Target = 10, Gold = 25000, Power = 15000 },
	{ Id = "boss_1", Title = "ปราบบอสประจำโซน 1 ตัว", StatKey = "BossesKilled", Target = 1, Gold = 250000, Power = 100000 },
	{ Id = "gacha_1", Title = "เปิดผอบสุ่มเครื่องราง 1 ครั้ง", StatKey = "GachaRolls", Target = 1, Gold = 15000, Power = 10000 },
}

GameConfig.PromoCodes = {
	THAISWORD = { Gold = 10000, Power = 2500, Label = "+10K เหรียญ & +2.5K พลัง" },
	NEWBIE = { Gold = 2500, Power = 1000, Label = "+2.5K เหรียญ & +1K พลัง" },
	FREEGOLD = { Gold = 50000, Power = 0, Label = "+50K เหรียญฟรี!" },
	HIMAVANTA = { Gold = 100000, Power = 25000, Label = "+100K เหรียญ & +25K พลัง" },
	YAKSHA = { Gold = 0, Power = 50000, Label = "+50K พลังซ้อม!" },
}

function GameConfig.GetRebirthRequirement(rebirths)
	return math.floor(100000 * (4 ^ (rebirths or 0)))
end

function GameConfig.GetAmuletById(id)
	for _, a in ipairs(GameConfig.Amulets) do
		if a.Id == id then
			return a
		end
	end
	return nil
end

function GameConfig.GetUpgradeCost(upgradeKey, currentLevel)
	local cfg = GameConfig.Upgrades[upgradeKey]
	if not cfg then
		return math.huge
	end
	return math.floor(cfg.BaseCost * (cfg.CostScale ^ currentLevel))
end

function GameConfig.GetSwingCooldown(speedLevel, swordId, amuletId)
	local cfg = GameConfig.Upgrades.Speed
	local base = cfg.BaseCooldown - (speedLevel * cfg.ReductionPerLevel)
	local sword = GameConfig.Swords[swordId] or GameConfig.Swords[1]
	local amulet = GameConfig.GetAmuletById(amuletId)
	local speedMult = 1 + (sword.SpeedBonus or 0) + (amulet and amulet.SpeedBonus or 0)
	return math.max(0.18, base / speedMult)
end

function GameConfig.GetPlayerDamage(data, isGhostTarget)
	local sword = GameConfig.Swords[data.SwordId] or GameConfig.Swords[1]
	local armor = GameConfig.Armors[data.ArmorId] or GameConfig.Armors[1]
	local amulet = GameConfig.GetAmuletById(data.AmuletId)
	local rebirthMult = 1 + ((data.Rebirths or 0) * 1.5)
	local passes = data.Passes or {}
	local passDmgMult = (passes.X2Damage and 2 or 1) * (passes.VIP and 1.5 or 1)

	local atkBonus = 1
		+ ((data.AttackLevel or 0) * GameConfig.Upgrades.Attack.BonusPerLevel)
		+ (sword.AttackBonus or 0)
		+ (armor.DamageBonus or 0)
		+ (amulet and amulet.DamageBonus or 0)

	local baseDmg = 10 + ((data.Power or 0) * 0.65)
	local total = baseDmg * sword.DamageMultiplier * atkBonus * rebirthMult * passDmgMult

	if isGhostTarget and (sword.GhostBonus or 0) > 0 then
		total = total * (1 + sword.GhostBonus)
	end

	return math.floor(total)
end

local NUMBER_SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function GameConfig.FormatNumber(number)
	number = tonumber(number) or 0
	if number < 0 then
		return "-" .. GameConfig.FormatNumber(-number)
	end
	if number < 1000 then
		return tostring(math.floor(number))
	end
	local index = math.floor(math.log10(number) / 3)
	local suffix = NUMBER_SUFFIXES[index + 1] or ("e" .. tostring(index * 3))
	local shortNumber = number / (10 ^ (index * 3))
	return string.format("%.1f%s", shortNumber, suffix)
end

return GameConfig
