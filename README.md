# Thai Sword Auto-Farm RPG (Roblox)

แมพและระบบเกม Roblox แนว **Simulator / Auto-Battle RPG แนวไทย** (ฟันหุ่นซ้อม -> ตีดาบ/อัปเกรด -> ลงฟาร์มอัตโนมัติ 5 โซน -> บอสประจำด่าน -> จุติ Rebirth)

## โครงสร้างโปรเจกต์
- `ThaiSwordSimulator.rbxlx` — ไฟล์แมพพร้อมเปิดเล่นใน **Roblox Studio** ได้ทันที
- `src/shared/GameConfig.luau` — ตั้งค่าอาวุธไทย 10 ขั้น, ชุดเกราะ 7 ขั้น, รองเท้า 7 ขั้น, เปิดผอบเครื่องราง, หุ่นซ้อม 5 ขั้น, มอนสเตอร์+บอส 5 โซน, และระบบ x2 / Robux
- `src/server/GameServer.luau` — ระบบเซิร์ฟเวอร์หลัก (คอมแบต, มอนสเตอร์, DataStore, MarketplaceService)
- `src/client/ClientController.luau` — ระบบ UI แนวไทย 6 แท็บ, Auto-Farm, Auto-Train, วาร์ป 5 โซน
- `build_rbxlx.js` — สคริปต์ Node.js สำหรับสร้าง/อัปเดตไฟล์ `ThaiSwordSimulator.rbxlx` ใหม่หลังแก้โค้ดใน `src/`

## วิธีเอาไปทำต่อที่บ้าน
1. โคลนโปรเจกต์ลงเครื่องใหม่:
   ```bash
   git clone <REPO_URL>
   cd <REPO_NAME>
   ```
2. เปิดไฟล์ `ThaiSwordSimulator.rbxlx` ด้วย **Roblox Studio** แล้วกด **Play (F5)** ได้เลย
3. หากแก้ไขโค้ดในโฟลเดอร์ `src/` หรือแก้โครงสร้างแมพใน `build_rbxlx.js` ให้รันคำสั่งนี้เพื่อสร้างไฟล์ `.rbxlx` ใหม่:
   ```bash
   node build_rbxlx.js
   ```

## ตั้งค่า GamePass / Developer Product จริง
เมื่อ Publish เกมขึ้น Roblox แล้ว ให้เปิด `src/shared/GameConfig.luau` (หรือ `ReplicatedStorage.GameConfig` ใน Roblox Studio) แล้วเปลี่ยนเลข `0` ใน `GameConfig.GamePasses` และ `GameConfig.DevProducts` เป็น ID จริงจาก Creator Hub
