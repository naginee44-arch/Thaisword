// build_rbxlx.js
// สร้างไฟล์แมพ Roblox Studio (.rbxlx) แนวไทยครบชุด:
// ลานกลาง (ศาลาไทย + โรงตีดาบ + ซุ้มเปิดผอบเครื่องราง + หุ่นซ้อม 5 ขั้น) + 5 โซนมอนสเตอร์ไทย + โค้ด Luau ทั้งหมด

const fs = require("fs");
const path = require("path");

let refCounter = 1;
function nextRef() {
  return `RBX${refCounter++}`;
}

function escapeXml(str) {
  return String(str)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

function color3uint8(r, g, b) {
  return (((255 << 24) | ((r & 255) << 16) | ((g & 255) << 8) | (b & 255)) >>> 0);
}

const MAT = {
  Plastic: 256,
  SmoothPlastic: 272,
  Neon: 288,
  Wood: 512,
  WoodPlanks: 528,
  Slate: 816,
  Concrete: 832,
  Metal: 1088,
  Grass: 1280,
  Sand: 1296,
  Brick: 1312,
  Granite: 832,
  Cobblestone: 1536,
  Water: 1568,
};

function cframeXml(x, y, z, rotYDeg = 0) {
  const rad = (rotYDeg * Math.PI) / 180;
  const c = Math.cos(rad);
  const s = Math.sin(rad);
  return `<CoordinateFrame name="CFrame">
    <X>${x}</X><Y>${y}</Y><Z>${z}</Z>
    <R00>${c.toFixed(6)}</R00><R01>0</R01><R02>${s.toFixed(6)}</R02>
    <R10>0</R10><R11>1</R11><R12>0</R12>
    <R20>${(-s).toFixed(6)}</R20><R21>0</R21><R22>${c.toFixed(6)}</R22>
  </CoordinateFrame>`;
}

function partXml({
  className = "Part",
  name = "Part",
  pos = [0, 0, 0],
  size = [4, 1, 4],
  color = [180, 180, 180],
  material = MAT.SmoothPlastic,
  rotY = 0,
  transparency = 0,
  canCollide = true,
  shape = 1, // 0=Ball, 1=Block, 2=Cylinder
  children = "",
}) {
  return `<Item class="${className}" referent="${nextRef()}">
    <Properties>
      <string name="Name">${escapeXml(name)}</string>
      <bool name="Anchored">true</bool>
      <bool name="CanCollide">${canCollide ? "true" : "false"}</bool>
      ${cframeXml(pos[0], pos[1], pos[2], rotY)}
      <Vector3 name="size"><X>${size[0]}</X><Y>${size[1]}</Y><Z>${size[2]}</Z></Vector3>
      <Color3uint8 name="Color3uint8">${color3uint8(color[0], color[1], color[2])}</Color3uint8>
      <token name="Material">${material}</token>
      <float name="Transparency">${transparency}</float>
      <token name="TopSurface">0</token>
      <token name="BottomSurface">0</token>
      ${className === "Part" ? `<token name="shape">${shape}</token>` : ""}
    </Properties>
    ${children}
  </Item>`;
}

function pointLightXml(color = [255, 215, 130], brightness = 2.2, range = 28) {
  return `<Item class="PointLight" referent="${nextRef()}">
    <Properties>
      <string name="Name">PointLight</string>
      <Color3 name="Color"><R>${(color[0] / 255).toFixed(3)}</R><G>${(color[1] / 255).toFixed(3)}</G><B>${(color[2] / 255).toFixed(3)}</B></Color3>
      <float name="Brightness">${brightness}</float>
      <float name="Range">${range}</float>
    </Properties>
  </Item>`;
}

function promptXml(name, actionText, objectText) {
  return `<Item class="ProximityPrompt" referent="${nextRef()}">
    <Properties>
      <string name="Name">${escapeXml(name)}</string>
      <string name="ActionText">${escapeXml(actionText)}</string>
      <string name="ObjectText">${escapeXml(objectText)}</string>
      <float name="MaxActivationDistance">14</float>
      <float name="HoldDuration">0</float>
    </Properties>
  </Item>`;
}

function billboardXml(titleText, subText = "", offsetY = 5, titleColor = [255, 225, 110]) {
  return `<Item class="BillboardGui" referent="${nextRef()}">
    <Properties>
      <string name="Name">SignBillboard</string>
      <bool name="AlwaysOnTop">true</bool>
      <float name="MaxDistance">110</float>
      <UDim2 name="Size"><XS>0</XS><XO>230</XO><YS>0</YS><YO>62</YO></UDim2>
      <Vector3 name="StudsOffset"><X>0</X><Y>${offsetY}</Y><Z>0</Z></Vector3>
    </Properties>
    <Item class="TextLabel" referent="${nextRef()}">
      <Properties>
        <string name="Name">Title</string>
        <float name="BackgroundTransparency">1</float>
        <UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>0.55</YS><YO>0</YO></UDim2>
        <string name="Text">${escapeXml(titleText)}</string>
        <Color3 name="TextColor3"><R>${(titleColor[0] / 255).toFixed(3)}</R><G>${(titleColor[1] / 255).toFixed(3)}</G><B>${(titleColor[2] / 255).toFixed(3)}</B></Color3>
        <float name="TextStrokeTransparency">0.15</float>
        <bool name="TextScaled">true</bool>
        <token name="Font">26</token>
      </Properties>
    </Item>
    ${
      subText
        ? `<Item class="TextLabel" referent="${nextRef()}">
      <Properties>
        <string name="Name">Sub</string>
        <float name="BackgroundTransparency">1</float>
        <UDim2 name="Position"><XS>0</XS><XO>0</XO><YS>0.55</YS><YO>0</YO></UDim2>
        <UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>0.45</YS><YO>0</YO></UDim2>
        <string name="Text">${escapeXml(subText)}</string>
        <Color3 name="TextColor3"><R>1</R><G>1</G><B>1</B></Color3>
        <float name="TextStrokeTransparency">0.2</float>
        <bool name="TextScaled">true</bool>
        <token name="Font">25</token>
      </Properties>
    </Item>`
        : ""
    }
  </Item>`;
}

function modelXml(name, children) {
  return `<Item class="Model" referent="${nextRef()}">
    <Properties><string name="Name">${escapeXml(name)}</string></Properties>
    ${children}
  </Item>`;
}

function folderXml(name, children) {
  return `<Item class="Folder" referent="${nextRef()}">
    <Properties><string name="Name">${escapeXml(name)}</string></Properties>
    ${children}
  </Item>`;
}

// ศาลาไทย (หลังคาซ้อน 2 ชั้น + ช่อฟ้าสีทอง + เสาไม้สัก + โคมไฟ)
function buildThaiSala(name, cx, cy, cz, scale = 1, roofColor = [155, 32, 32], signTitle = "", signSub = "") {
  const parts = [];
  // ฐานยกพื้น
  parts.push(
    partXml({
      name: "Platform",
      pos: [cx, cy + 0.75 * scale, cz],
      size: [18 * scale, 1.5 * scale, 18 * scale],
      color: [215, 198, 165],
      material: MAT.Cobblestone,
    })
  );
  // พื้นไม้สัก
  parts.push(
    partXml({
      name: "Floor",
      pos: [cx, cy + 1.65 * scale, cz],
      size: [16 * scale, 0.35 * scale, 16 * scale],
      color: [122, 74, 42],
      material: MAT.WoodPlanks,
    })
  );
  // เสา 4 มุม
  const off = 6.8 * scale;
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      parts.push(
        partXml({
          name: "Pillar",
          pos: [cx + sx * off, cy + 7.2 * scale, cz + sz * off],
          size: [1.2 * scale, 11 * scale, 1.2 * scale],
          color: [110, 56, 32],
          material: MAT.Wood,
        })
      );
      parts.push(
        partXml({
          name: "PillarGoldCap",
          pos: [cx + sx * off, cy + 12.6 * scale, cz + sz * off],
          size: [1.6 * scale, 0.7 * scale, 1.6 * scale],
          color: [242, 196, 58],
          material: MAT.Metal,
        })
      );
    }
  }
  // หลังคาชั้นที่ 1
  parts.push(
    partXml({
      name: "RoofLower",
      pos: [cx, cy + 13.5 * scale, cz],
      size: [21 * scale, 1.2 * scale, 21 * scale],
      color: roofColor,
      material: MAT.Slate,
    })
  );
  // ขอบทองชั้นที่ 1
  parts.push(
    partXml({
      name: "RoofTrim1",
      pos: [cx, cy + 14.3 * scale, cz],
      size: [18.5 * scale, 0.6 * scale, 18.5 * scale],
      color: [242, 196, 58],
      material: MAT.Metal,
    })
  );
  // หลังคาชั้นที่ 2
  parts.push(
    partXml({
      name: "RoofUpper",
      pos: [cx, cy + 16.0 * scale, cz],
      size: [14 * scale, 2.8 * scale, 14 * scale],
      color: roofColor,
      material: MAT.Slate,
    })
  );
  // ยอดมณฑป/ช่อฟ้าสีทอง
  parts.push(
    partXml({
      name: "ThaiSpire",
      pos: [cx, cy + 19.2 * scale, cz],
      size: [2.2 * scale, 4.4 * scale, 2.2 * scale],
      color: [255, 215, 65],
      material: MAT.Neon,
      children:
        pointLightXml([255, 225, 130], 2.5, 42) +
        (signTitle ? billboardXml(signTitle, signSub, 4.5) : ""),
    })
  );
  return modelXml(name, parts.join("\n"));
}

// ซุ้มประตูทางเข้าโซน (Thai Gateway)
function buildGateway(name, cx, cz, rotY, title, sub, glowColor) {
  const parts = [];
  const rad = (rotY * Math.PI) / 180;
  const dx = Math.cos(rad) * 9;
  const dz = -Math.sin(rad) * 9;

  for (const s of [-1, 1]) {
    parts.push(
      partXml({
        name: "GatePillar",
        pos: [cx + s * dx, 8, cz + s * dz],
        size: [2.6, 16, 2.6],
        color: [165, 42, 38],
        material: MAT.Brick,
        rotY,
      })
    );
    parts.push(
      partXml({
        name: "GateCap",
        pos: [cx + s * dx, 16.8, cz + s * dz],
        size: [3.4, 1.8, 3.4],
        color: [245, 200, 62],
        material: MAT.Metal,
        rotY,
      })
    );
  }
  parts.push(
    partXml({
      name: "GateBeam",
      pos: [cx, 15.6, cz],
      size: [22, 2.4, 3.2],
      color: [145, 32, 32],
      material: MAT.Wood,
      rotY,
      children: billboardXml(title, sub, 4.5, glowColor),
    })
  );
  parts.push(
    partXml({
      name: "GateRoof",
      pos: [cx, 18.0, cz],
      size: [24, 1.8, 4.5],
      color: [245, 200, 62],
      material: MAT.Metal,
      rotY,
    })
  );
  parts.push(
    partXml({
      name: "GateLight",
      pos: [cx, 13.5, cz],
      size: [14, 0.5, 0.5],
      color: glowColor,
      material: MAT.Neon,
      canCollide: false,
      rotY,
      children: pointLightXml(glowColor, 2.0, 26),
    })
  );
  return modelXml(name, parts.join("\n"));
}

// ต้นไม้ / ไผ่ประดับ
function buildTree(cx, cz, trunkColor, leafColor, height = 14, radius = 6) {
  return modelXml(
    "Tree",
    partXml({
      name: "Trunk",
      pos: [cx, height * 0.5, cz],
      size: [1.6, height, 1.6],
      color: trunkColor,
      material: MAT.Wood,
    }) +
      partXml({
        name: "Leaves",
        pos: [cx, height + radius * 0.3, cz],
        size: [radius, radius, radius],
        color: leafColor,
        material: MAT.Grass,
        shape: 0,
      })
  );
}

// สร้างหุ่นซ้อม 5 ขั้นในฐานกลาง
function buildTrainingDummies() {
  const dummies = [
    {
      tier: 1,
      name: "หุ่นฟางพันเชือก (ขั้น 1)",
      sub: "พลัง 0+ | +5 พลัง/ครั้ง",
      z: -26,
      bodyColor: [214, 182, 96],
      mat: MAT.WoodPlanks,
      glow: false,
    },
    {
      tier: 2,
      name: "ต้นกล้วยซ้อมมวยไทย (ขั้น 2)",
      sub: "พลัง 120+ | +22 พลัง/ครั้ง",
      z: -13,
      bodyColor: [78, 178, 72],
      mat: MAT.Grass,
      glow: false,
    },
    {
      tier: 3,
      name: "หุ่นไม้กลึงไม้สัก (ขั้น 3)",
      sub: "พลัง 800+ | +95 พลัง/ครั้ง",
      z: 0,
      bodyColor: [132, 76, 40],
      mat: MAT.Wood,
      glow: false,
    },
    {
      tier: 4,
      name: "เสาหินลงอักขระ (ขั้น 4)",
      sub: "พลัง 4.5K+ | +420 พลัง/ครั้ง",
      z: 13,
      bodyColor: [115, 118, 132],
      mat: MAT.Slate,
      glow: true,
      glowColor: [130, 175, 255],
    },
    {
      tier: 5,
      name: "ศิลาทองคำ / หุ่นเหล็กไหล (ขั้น 5)",
      sub: "พลัง 25K+ | +2.2K พลัง/ครั้ง",
      z: 26,
      bodyColor: [255, 208, 62],
      mat: MAT.Neon,
      glow: true,
      glowColor: [255, 215, 70],
    },
  ];

  const items = dummies.map((d) => {
    const x = 38;
    const parts = [
      partXml({
        name: "Pedestal",
        pos: [x, 0.75, d.z],
        size: [6, 1.5, 6],
        color: [98, 64, 38],
        material: MAT.Wood,
      }),
      partXml({
        name: "Post",
        pos: [x, 2.5, d.z],
        size: [0.9, 2.2, 0.9],
        color: [85, 55, 32],
        material: MAT.Wood,
      }),
      partXml({
        name: "Torso",
        pos: [x, 5.2, d.z],
        size: [2.4, 3.8, 2.0],
        color: d.bodyColor,
        material: d.mat,
        children:
          billboardXml(d.name, d.sub, 4.4, d.glow ? d.glowColor : [255, 235, 140]) +
          (d.glow ? pointLightXml(d.glowColor, 1.8, 14) : ""),
      }),
      partXml({
        name: "Arms",
        pos: [x, 5.6, d.z],
        size: [0.7, 0.7, 5.2],
        color: d.bodyColor,
        material: d.mat,
      }),
      partXml({
        name: "Head",
        pos: [x, 7.9, d.z],
        size: [1.7, 1.7, 1.7],
        color: d.bodyColor,
        material: d.mat,
        shape: 0,
      }),
    ];
    return modelXml(`Dummy_${d.tier}`, parts.join("\n"));
  });

  return folderXml("TrainingDummies", items.join("\n"));
}

// สร้างแมพตรงกลาง (Hub)
function buildHub() {
  const items = [];

  // พื้นลานกลางสไตล์วัด/หมู่บ้านไทย
  items.push(
    partXml({
      name: "HubGround",
      pos: [0, -1, 0],
      size: [130, 2, 130],
      color: [204, 186, 148],
      material: MAT.Cobblestone,
    })
  );
  // ขอบทองรอบลาน
  items.push(
    partXml({
      name: "HubInnerRing",
      pos: [0, 0.08, 0],
      size: [54, 0.2, 54],
      color: [168, 52, 42],
      material: MAT.Brick,
    })
  );

  // จุดเกิดผู้เล่น
  items.push(`<Item class="SpawnLocation" referent="${nextRef()}">
    <Properties>
      <string name="Name">HubSpawn</string>
      <bool name="Anchored">true</bool>
      <bool name="CanCollide">true</bool>
      ${cframeXml(0, 0.5, 22)}
      <Vector3 name="size"><X>10</X><Y>1</Y><Z>10</Z></Vector3>
      <Color3uint8 name="Color3uint8">${color3uint8(245, 200, 62)}</Color3uint8>
      <token name="Material">${MAT.SmoothPlastic}</token>
      <token name="TopSurface">0</token>
      <token name="BottomSurface">0</token>
    </Properties>
  </Item>`);

  // ศาลาไทยกลางหมู่บ้าน
  items.push(
    buildThaiSala(
      "CentralThaiSala",
      0,
      0,
      -4,
      1.1,
      [158, 30, 30],
      "ลานกลางหมู่บ้านไทย (Safe Zone)",
      "ฟันหุ่นซ้อม -> ตีดาบ/อัปเกรด -> ลงฟาร์ม 5 โซน"
    )
  );

  // โรงตีดาบและร้านอัปเกรด (ฝั่งตะวันตกของ Hub)
  items.push(
    buildThaiSala(
      "ThaiForgeShop",
      -40,
      0,
      -12,
      0.85,
      [175, 65, 25],
      "โรงตีดาบ & ร้านค้าไทย",
      "กด [E] อัปเกรดอาวุธ ชุดเกราะ รองเท้า จุติ"
    )
  );
  // แท่นโต้ตอบโรงตีดาบ + ProximityPrompt
  items.push(
    partXml({
      name: "ForgeAnvilPad",
      pos: [-34, 1.5, -12],
      size: [4.5, 3, 4.5],
      color: [255, 130, 40],
      material: MAT.Neon,
      children:
        pointLightXml([255, 145, 50], 2.5, 20) +
        promptXml("ForgePrompt", "เปิดโรงตีดาบ / ร้านค้า", "ช่างตีดาบไทย"),
    })
  );

  // ซุ้มเปิดผอบ / สุ่มเครื่องราง (ฝั่งตะวันตกเฉียงใต้ของ Hub)
  items.push(
    buildThaiSala(
      "AmuletGachaShrine",
      -40,
      0,
      18,
      0.78,
      [98, 42, 145],
      "ซุ้มเปิดผอบเครื่องรางไทย",
      "กด [E] สุ่ม กุมารทอง / นางกวัก / พญาครุฑ"
    )
  );
  items.push(
    partXml({
      name: "GachaPedestal",
      pos: [-34, 1.5, 18],
      size: [4.2, 3, 4.2],
      color: [205, 110, 255],
      material: MAT.Neon,
      children:
        pointLightXml([205, 115, 255], 2.4, 20) +
        promptXml("GachaPrompt", "เปิดผอบสุ่มเครื่องราง (500 เหรียญ)", "ผอบอาคม"),
    })
  );

  // พื้นลานซ้อมฟันดาบ (ฝั่งตะวันออกของ Hub)
  items.push(
    partXml({
      name: "TrainingGround",
      pos: [38, 0.1, 0],
      size: [20, 0.25, 66],
      color: [148, 108, 66],
      material: MAT.WoodPlanks,
      children: billboardXml("ลานซ้อมฟันดาบ 5 ขั้น", "ฟันหุ่นเพื่อเพิ่มพลังปลดล็อกโซน!", 9, [110, 235, 255]),
    })
  );

  // สะพานเชื่อมจากลานกลางไปยัง 5 โซนมอนสเตอร์
  // เหนือ -> โซน 1
  items.push(partXml({ name: "Bridge_Zone1", pos: [0, -0.5, -92], size: [18, 1, 60], color: [135, 88, 48], material: MAT.WoodPlanks }));
  // ตะวันตก -> โซน 2
  items.push(partXml({ name: "Bridge_Zone2", pos: [-92, -0.5, 0], size: [60, 1, 18], color: [105, 96, 102], material: MAT.Cobblestone }));
  // ใต้ -> โซน 3
  items.push(partXml({ name: "Bridge_Zone3", pos: [0, -0.5, 92], size: [18, 1, 60], color: [122, 92, 56], material: MAT.WoodPlanks }));
  // ตะวันออก -> โซน 4
  items.push(partXml({ name: "Bridge_Zone4", pos: [92, -0.5, 0], size: [60, 1, 18], color: [92, 72, 68], material: MAT.Slate }));
  // เฉียงตะวันออกเฉียงเหนือ -> โซน 5 ป่าหิมพานต์
  items.push(partXml({ name: "Bridge_Zone5", pos: [92, -0.5, -92], size: [18, 1, 95], color: [228, 188, 72], material: MAT.SmoothPlastic, rotY: 45 }));

  // ซุ้มประตูทางออก 5 โซน
  items.push(buildGateway("Gate_Zone1", 0, -64, 0, "โซน 1: ป่าชานหมู่บ้าน", "ปลดล็อกเริ่มต้น | บอส: เสือสมิง", [105, 235, 115]));
  items.push(buildGateway("Gate_Zone2", -64, 0, 90, "โซน 2: ป่าช้าและวัดร้าง", "พลัง 300+ | บอส: ผีเปรต", [185, 125, 255]));
  items.push(buildGateway("Gate_Zone3", 0, 64, 0, "โซน 3: ลุ่มน้ำโขงและหนองน้ำ", "พลัง 2.2K+ | บอส: พญาชาละวัน", [85, 215, 255]));
  items.push(buildGateway("Gate_Zone4", 64, 0, 90, "โซน 4: ถ้ำลับและหุบเขาอาถรรพ์", "พลัง 12K+ | บอส: ยักษ์วัดแจ้ง", [255, 125, 65]));
  items.push(buildGateway("Gate_Zone5", 52, -52, 45, "โซน 5: ป่าหิมพานต์ (End-Game)", "พลัง 75K+ | พญานาค & พญาครุฑ", [255, 215, 65]));

  return folderXml("Hub", items.join("\n"));
}

// สร้าง 5 โซนมอนสเตอร์
function buildZones() {
  const items = [];

  // โซน 1: ป่าชานหมู่บ้าน (Z = -180)
  items.push(partXml({ name: "Zone1_Ground", pos: [0, -1, -180], size: [120, 2, 120], color: [76, 138, 62], material: MAT.Grass }));
  for (const [tx, tz] of [[-46, -145], [46, -145], [-48, -215], [48, -215], [-25, -225], [25, -225]]) {
    items.push(buildTree(tx, tz, [105, 72, 42], [52, 148, 58], 14, 8));
  }

  // โซน 2: ป่าช้าและวัดร้าง (X = -185)
  items.push(partXml({ name: "Zone2_Ground", pos: [-185, -1, 0], size: [120, 2, 120], color: [68, 72, 64], material: MAT.Slate }));
  // เจดีย์เก่าประดับวัดร้าง
  items.push(partXml({ name: "OldChediBase", pos: [-222, 6, -34], size: [14, 12, 14], color: [132, 124, 114], material: MAT.Brick }));
  items.push(partXml({ name: "OldChediTop", pos: [-222, 16, -34], size: [8, 10, 8], color: [148, 138, 126], material: MAT.Brick }));
  for (const [tx, tz] of [[-150, -45], [-150, 45], [-220, 42]]) {
    items.push(buildTree(tx, tz, [64, 54, 48], [58, 78, 62], 15, 7));
  }

  // โซน 3: ลุ่มน้ำโขงและหนองน้ำ (Z = 185)
  items.push(partXml({ name: "Zone3_Ground", pos: [0, -1, 185], size: [120, 2, 120], color: [52, 125, 138], material: MAT.Sand }));
  items.push(partXml({ name: "Zone3_Water", pos: [0, -0.2, 185], size: [108, 0.4, 108], color: [48, 162, 188], material: MAT.SmoothPlastic, transparency: 0.35, canCollide: false }));
  for (const [tx, tz] of [[-46, 150], [46, 150], [-48, 222], [48, 222]]) {
    items.push(buildTree(tx, tz, [92, 68, 42], [42, 138, 92], 13, 8));
  }

  // โซน 4: ถ้ำลับและหุบเขาอาถรรพ์ (X = 185)
  items.push(partXml({ name: "Zone4_Ground", pos: [185, -1, 0], size: [120, 2, 120], color: [62, 46, 48], material: MAT.Slate }));
  for (const [px, pz] of [[148, -42], [148, 42], [225, -42], [225, 42]]) {
    items.push(partXml({ name: "CavePillar", pos: [px, 12, pz], size: [8, 24, 8], color: [78, 54, 52], material: MAT.Slate }));
    items.push(partXml({ name: "Brazier", pos: [px, 24.8, pz], size: [4, 2, 4], color: [255, 95, 35], material: MAT.Neon, children: pointLightXml([255, 110, 45], 2.5, 32) }));
  }

  // โซน 5: ป่าหิมพานต์ (X = 185, Z = -185)
  items.push(partXml({ name: "Zone5_Ground", pos: [185, -1, -185], size: [130, 2, 130], color: [195, 152, 58], material: MAT.Cobblestone }));
  items.push(partXml({ name: "Zone5_MagicCore", pos: [185, 0.1, -185], size: [42, 0.25, 42], color: [255, 210, 75], material: MAT.Neon, transparency: 0.45, canCollide: false }));
  for (const [tx, tz] of [[140, -140], [230, -140], [140, -230], [230, -230]]) {
    items.push(buildTree(tx, tz, [225, 180, 62], [255, 120, 155], 17, 10));
  }

  return folderXml("MonsterZones", items.join("\n"));
}

function readScript(relPath) {
  return fs.readFileSync(path.join(__dirname, relPath), "utf8");
}

function scriptItemXml(className, name, sourceCode) {
  return `<Item class="${className}" referent="${nextRef()}">
    <Properties>
      <string name="Name">${escapeXml(name)}</string>
      <ProtectedString name="Source"><![CDATA[${sourceCode.replace(/]]>/g, "]]]]><![CDATA[>")}]]></ProtectedString>
    </Properties>
  </Item>`;
}

function buildRbxlx() {
  const gameConfigSrc = readScript("src/shared/GameConfig.luau");
  const gameServerSrc = readScript("src/server/GameServer.luau");
  const clientCtrlSrc = readScript("src/client/ClientController.luau");

  const xml = `<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External>
  <External>nil</External>
  <Item class="Workspace" referent="${nextRef()}">
    <Properties>
      <string name="Name">Workspace</string>
      <bool name="FilteringEnabled">true</bool>
    </Properties>
    ${buildHub()}
    ${buildTrainingDummies()}
    ${buildZones()}
  </Item>
  <Item class="Lighting" referent="${nextRef()}">
    <Properties>
      <string name="Name">Lighting</string>
      <float name="ClockTime">16.6</float>
      <float name="Brightness">2.1</float>
      <Color3 name="Ambient"><R>0.48</R><G>0.42</G><B>0.38</B></Color3>
      <Color3 name="OutdoorAmbient"><R>0.55</R><G>0.48</G><B>0.42</B></Color3>
      <bool name="GlobalShadows">true</bool>
    </Properties>
  </Item>
  <Item class="ReplicatedStorage" referent="${nextRef()}">
    <Properties><string name="Name">ReplicatedStorage</string></Properties>
    ${scriptItemXml("ModuleScript", "GameConfig", gameConfigSrc)}
  </Item>
  <Item class="ServerScriptService" referent="${nextRef()}">
    <Properties><string name="Name">ServerScriptService</string></Properties>
    ${scriptItemXml("Script", "GameServer", gameServerSrc)}
  </Item>
  <Item class="StarterPlayer" referent="${nextRef()}">
    <Properties><string name="Name">StarterPlayer</string></Properties>
    <Item class="StarterPlayerScripts" referent="${nextRef()}">
      <Properties><string name="Name">StarterPlayerScripts</string></Properties>
      ${scriptItemXml("LocalScript", "ClientController", clientCtrlSrc)}
    </Item>
  </Item>
</roblox>`;

  const outPath = path.join(__dirname, "ThaiSwordSimulator.rbxlx");
  fs.writeFileSync(outPath, xml, "utf8");
  console.log(`Generated ${outPath} (${(Buffer.byteLength(xml, "utf8") / 1024).toFixed(1)} KB)`);
}

buildRbxlx();

