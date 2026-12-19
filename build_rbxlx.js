// build_rbxlx.js
// สร้างไฟล์แมพ Roblox Studio (.rbxlx) แนวไทยบรรยากาศกลางคืนครบชุด:
// ลานกลางหมู่บ้านไทยกลางคืน (บ้านเรือนไทยใต้ถุนสูง 5 หลัง + ศาลาไทย + สระบัวเรืองแสง + โคมไฟ/หิ่งห้อย
// + โรงตีดาบ + ซุ้มเปิดผอบเครื่องราง + หุ่นซ้อม 5 ขั้น + ซุ้มวาร์ปด่าน 1-5 แบบเช็กพลัง) + 5 โซนมอนสเตอร์ไทย + โค้ด Luau ทั้งหมด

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

function cframeXml(x, y, z, rotYDeg = 0, rotXDeg = 0, rotZDeg = 0) {
  const ry = (rotYDeg * Math.PI) / 180;
  const rx = (rotXDeg * Math.PI) / 180;
  const rz = (rotZDeg * Math.PI) / 180;
  const cy = Math.cos(ry), sy = Math.sin(ry);
  const cx = Math.cos(rx), sx = Math.sin(rx);
  const cz = Math.cos(rz), sz = Math.sin(rz);

  const r00 = cy * cz + sy * sx * sz;
  const r01 = -cy * sz + sy * sx * cz;
  const r02 = sy * cx;
  const r10 = cx * sz;
  const r11 = cx * cz;
  const r12 = -sx;
  const r20 = -sy * cz + cy * sx * sz;
  const r21 = sy * sz + cy * sx * cz;
  const r22 = cy * cx;

  return `<CoordinateFrame name="CFrame">
    <X>${x.toFixed(4)}</X><Y>${y.toFixed(4)}</Y><Z>${z.toFixed(4)}</Z>
    <R00>${r00.toFixed(6)}</R00><R01>${r01.toFixed(6)}</R01><R02>${r02.toFixed(6)}</R02>
    <R10>${r10.toFixed(6)}</R10><R11>${r11.toFixed(6)}</R11><R12>${r12.toFixed(6)}</R12>
    <R20>${r20.toFixed(6)}</R20><R21>${r21.toFixed(6)}</R21><R22>${r22.toFixed(6)}</R22>
  </CoordinateFrame>`;
}

function localToWorld(cx, cy, cz, yawDeg, lx, ly, lz) {
  const rad = (yawDeg * Math.PI) / 180;
  const c = Math.cos(rad);
  const s = Math.sin(rad);
  return [cx + lx * c + lz * s, cy + ly, cz - lx * s + lz * c];
}

function partXml({
  className = "Part",
  name = "Part",
  pos = [0, 0, 0],
  size = [4, 1, 4],
  color = [180, 180, 180],
  material = MAT.SmoothPlastic,
  rotY = 0,
  rotX = 0,
  rotZ = 0,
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
      ${cframeXml(pos[0], pos[1], pos[2], rotY, rotX, rotZ)}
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

function pointLightXml(color = [255, 200, 110], brightness = 2.2, range = 34, shadows = true) {
  return `<Item class="PointLight" referent="${nextRef()}">
    <Properties>
      <string name="Name">PointLight</string>
      <Color3 name="Color"><R>${(color[0] / 255).toFixed(3)}</R><G>${(color[1] / 255).toFixed(3)}</G><B>${(color[2] / 255).toFixed(3)}</B></Color3>
      <float name="Brightness">${brightness}</float>
      <float name="Range">${range}</float>
      <bool name="Shadows">${shadows ? "true" : "false"}</bool>
    </Properties>
  </Item>`;
}

function fireflyEmitterXml(rate = 10) {
  return `<Item class="ParticleEmitter" referent="${nextRef()}">
    <Properties>
      <string name="Name">Fireflies</string>
      <ColorSequence name="Color">0 1 0.92 0.45 0 1 0.62 1 0.45 0 </ColorSequence>
      <NumberSequence name="Size">0 0.25 0 0.5 0.38 0 1 0 0 </NumberSequence>
      <NumberSequence name="Transparency">0 1 0 0.25 0.1 0 0.75 0.1 0 1 1 0 </NumberSequence>
      <NumberRange name="Lifetime">3 6 </NumberRange>
      <float name="Rate">${rate}</float>
      <NumberRange name="Speed">0.5 1.8 </NumberRange>
      <Vector2 name="SpreadAngle"><X>180</X><Y>180</Y></Vector2>
      <float name="LightEmission">1</float>
      <float name="LightInfluence">0</float>
    </Properties>
  </Item>`;
}

function promptXml(name, actionText, objectText, maxDist = 14) {
  return `<Item class="ProximityPrompt" referent="${nextRef()}">
    <Properties>
      <string name="Name">${escapeXml(name)}</string>
      <string name="ActionText">${escapeXml(actionText)}</string>
      <string name="ObjectText">${escapeXml(objectText)}</string>
      <float name="MaxActivationDistance">${maxDist}</float>
      <float name="HoldDuration">0</float>
      <bool name="RequiresLineOfSight">false</bool>
    </Properties>
  </Item>`;
}

function billboardXml(titleText, subText = "", offsetY = 5, titleColor = [255, 225, 110], name = "SignBillboard", studsW = 9.0, studsH = 2.5, maxDist = 60) {
  return `<Item class="BillboardGui" referent="${nextRef()}">
    <Properties>
      <string name="Name">${escapeXml(name)}</string>
      <bool name="AlwaysOnTop">false</bool>
      <float name="MaxDistance">${maxDist}</float>
      <UDim2 name="Size"><XS>${studsW}</XS><XO>0</XO><YS>${studsH}</YS><YO>0</YO></UDim2>
      <Vector3 name="StudsOffset"><X>0</X><Y>${offsetY}</Y><Z>0</Z></Vector3>
    </Properties>
    <Item class="Frame" referent="${nextRef()}">
      <Properties>
        <string name="Name">Card</string>
        <Color3 name="BackgroundColor3"><R>0.08</R><G>0.07</G><B>0.12</B></Color3>
        <float name="BackgroundTransparency">0.28</float>
        <UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>
      </Properties>
      <Item class="UICorner" referent="${nextRef()}">
        <Properties><UDim name="CornerRadius"><S>0</S><O>8</O></UDim></Properties>
      </Item>
      <Item class="TextLabel" referent="${nextRef()}">
        <Properties>
          <string name="Name">Title</string>
          <float name="BackgroundTransparency">1</float>
          <UDim2 name="Position"><XS>0.04</XS><XO>0</XO><YS>0.06</YS><YO>0</YO></UDim2>
          <UDim2 name="Size"><XS>0.92</XS><XO>0</XO><YS>0.50</YS><YO>0</YO></UDim2>
          <string name="Text">${escapeXml(titleText)}</string>
          <Color3 name="TextColor3"><R>${(titleColor[0] / 255).toFixed(3)}</R><G>${(titleColor[1] / 255).toFixed(3)}</G><B>${(titleColor[2] / 255).toFixed(3)}</B></Color3>
          <float name="TextStrokeTransparency">0.35</float>
          <bool name="TextScaled">true</bool>
          <token name="Font">4</token>
        </Properties>
      </Item>
      ${
        subText
          ? `<Item class="TextLabel" referent="${nextRef()}">
        <Properties>
          <string name="Name">Sub</string>
          <float name="BackgroundTransparency">1</float>
          <UDim2 name="Position"><XS>0.04</XS><XO>0</XO><YS>0.56</YS><YO>0</YO></UDim2>
          <UDim2 name="Size"><XS>0.92</XS><XO>0</XO><YS>0.38</YS><YO>0</YO></UDim2>
          <string name="Text">${escapeXml(subText)}</string>
          <Color3 name="TextColor3"><R>0.96</R><G>0.96</G><B>1</B></Color3>
          <float name="TextStrokeTransparency">0.4</float>
          <bool name="TextScaled">true</bool>
          <token name="Font">39</token>
        </Properties>
      </Item>`
          : ""
      }
    </Item>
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

// โคมไฟเสาไม้แบบไทยกลางคืน
function buildStreetLantern(cx, cz, height = 10, lightColor = [255, 195, 95]) {
  return modelXml(
    "ThaiLanternPost",
    [
      partXml({ name: "Base", pos: [cx, 0.5, cz], size: [2.2, 1.0, 2.2], color: [72, 64, 62], material: MAT.Cobblestone }),
      partXml({ name: "Post", pos: [cx, height * 0.5, cz], size: [0.65, height, 0.65], color: [86, 46, 26], material: MAT.Wood }),
      partXml({ name: "CrossArm", pos: [cx, height - 0.6, cz], size: [2.2, 0.35, 0.35], color: [232, 185, 62], material: MAT.Metal }),
      partXml({ name: "Cap", pos: [cx, height + 0.5, cz], size: [2.0, 0.45, 2.0], color: [148, 32, 32], material: MAT.Slate }),
      partXml({
        name: "LanternGlow",
        pos: [cx, height - 1.35, cz],
        size: [1.3, 1.6, 1.3],
        color: lightColor,
        material: MAT.Neon,
        canCollide: false,
        children: pointLightXml(lightColor, 2.2, 34),
      }),
    ].join("\n")
  );
}

// บ้านเรือนไทยใต้ถุนสูง (หลังคาทรงจั่วสูง + กาแล/ช่อฟ้าทอง + ชานเรือน + บันไดไม้ + หน้าต่างไฟอุ่น + โคมไฟแขวน)
function buildThaiHouse(name, cx, cz, rotY = 0, scale = 1.0) {
  const parts = [];
  const s = scale;
  const addLocal = (opts, lx, ly, lz, lRotX = 0, lRotY = 0, lRotZ = 0) => {
    const pos = localToWorld(cx, 0, cz, rotY, lx * s, ly * s, lz * s);
    parts.push(
      partXml({
        ...opts,
        pos,
        size: opts.size.map((v) => v * s),
        rotY: rotY + lRotY,
        rotX: lRotX,
        rotZ: lRotZ,
      })
    );
  };

  // เสาเรือนใต้ถุนสูง (8 ต้น)
  for (const px of [-8.5, -3.0, 3.0, 8.5]) {
    for (const pz of [-5.5, 4.5]) {
      addLocal({ name: "StiltPillar", size: [1.1, 6.2, 1.1], color: [76, 42, 24], material: MAT.Wood }, px, 3.1, pz);
      addLocal({ name: "PillarFoot", size: [1.7, 0.7, 1.7], color: [96, 92, 90], material: MAT.Cobblestone }, px, 0.35, pz);
    }
  }
  // คานใต้ถุน
  addLocal({ name: "BeamFront", size: [18.5, 0.7, 0.8], color: [68, 36, 20], material: MAT.Wood }, 0, 5.8, 4.5);
  addLocal({ name: "BeamBack", size: [18.5, 0.7, 0.8], color: [68, 36, 20], material: MAT.Wood }, 0, 5.8, -5.5);

  // พื้นเรือน + ชานเรือนด้านหน้า
  addLocal({ name: "MainFloor", size: [19.5, 0.65, 11.5], color: [112, 66, 36], material: MAT.WoodPlanks }, 0, 6.4, -0.5);
  addLocal({ name: "VerandaFloor", size: [18.5, 0.55, 5.2], color: [124, 74, 40], material: MAT.WoodPlanks }, 0, 6.35, 7.6);
  // เสารับชานเรือน
  for (const vx of [-8.2, 8.2]) {
    addLocal({ name: "VerandaStilt", size: [0.95, 6.1, 0.95], color: [76, 42, 24], material: MAT.Wood }, vx, 3.05, 9.5);
  }
  // ราวระเบียงชานเรือน (เว้นช่องบันไดตรงกลาง)
  addLocal({ name: "RailLeft", size: [6.4, 0.35, 0.35], color: [94, 52, 28], material: MAT.Wood }, -5.8, 8.6, 10.0);
  addLocal({ name: "RailRight", size: [6.4, 0.35, 0.35], color: [94, 52, 28], material: MAT.Wood }, 5.8, 8.6, 10.0);
  addLocal({ name: "RailSideL", size: [0.35, 0.35, 5.0], color: [94, 52, 28], material: MAT.Wood }, -9.0, 8.6, 7.6);
  addLocal({ name: "RailSideR", size: [0.35, 0.35, 5.0], color: [94, 52, 28], material: MAT.Wood }, 9.0, 8.6, 7.6);

  // บันไดไม้ขึ้นชานเรือน (5 ขั้น)
  for (let i = 0; i < 5; i++) {
    addLocal(
      { name: `Stair_${i + 1}`, size: [4.6, 0.45, 1.3], color: [118, 70, 38], material: MAT.WoodPlanks },
      0,
      1.1 + i * 1.1,
      14.2 - i * 0.95
    );
  }
  // ราวบันไดซ้าย-ขวา
  for (const sx of [-2.4, 2.4]) {
    addLocal({ name: "StairRail", size: [0.35, 0.45, 6.8], color: [88, 48, 26], material: MAT.Wood }, sx, 4.6, 12.2, 42, 0, 0);
  }

  // ตัวเรือน (ฝาปะกนไม้สักสีเข้มอบอุ่น)
  addLocal({ name: "HouseBody", size: [17.4, 7.6, 10.2], color: [96, 52, 28], material: MAT.Wood }, 0, 10.5, -0.5);
  // ขอบไม้สักคาดเอว/ขอบบน
  addLocal({ name: "WallTrimMid", size: [17.8, 0.45, 10.6], color: [64, 34, 18], material: MAT.Wood }, 0, 9.6, -0.5);
  addLocal({ name: "WallTrimTop", size: [18.0, 0.55, 10.8], color: [224, 178, 56], material: MAT.Metal }, 0, 14.3, -0.5);

  // ประตูเรือนไทยตรงกลาง + แสงอุ่นจากข้างใน
  addLocal({ name: "DoorFrame", size: [3.6, 5.6, 0.45], color: [62, 32, 16], material: MAT.Wood }, 0, 9.5, 4.65);
  addLocal(
    {
      name: "DoorGlow",
      size: [2.7, 4.8, 0.25],
      color: [255, 198, 96],
      material: MAT.Neon,
      children: pointLightXml([255, 190, 95], 1.6, 26),
    },
    0,
    9.5,
    4.72
  );

  // หน้าต่างเรืองแสงสีทองอุ่น (หน้า 2 บาน, ข้างซ้าย-ขวา, หลัง 2 บาน)
  for (const wx of [-5.2, 5.2]) {
    addLocal({ name: "WinFrameF", size: [2.8, 3.2, 0.45], color: [62, 32, 16], material: MAT.Wood }, wx, 10.8, 4.65);
    addLocal({ name: "WinGlowF", size: [2.1, 2.5, 0.25], color: [255, 204, 102], material: MAT.Neon }, wx, 10.8, 4.74);
    addLocal({ name: "WinFrameB", size: [2.8, 3.2, 0.45], color: [62, 32, 16], material: MAT.Wood }, wx, 10.8, -5.65);
    addLocal({ name: "WinGlowB", size: [2.1, 2.5, 0.25], color: [255, 196, 92], material: MAT.Neon }, wx, 10.8, -5.74);
  }
  for (const sx of [-1, 1]) {
    addLocal({ name: "WinFrameS", size: [0.45, 3.2, 2.8], color: [62, 32, 16], material: MAT.Wood }, sx * 8.75, 10.8, -0.5);
    addLocal({ name: "WinGlowS", size: [0.25, 2.5, 2.1], color: [255, 204, 102], material: MAT.Neon }, sx * 8.84, 10.8, -0.5);
  }

  // หลังคาทรงจั่วสูงแบบเรือนไทย (ลาดชัน 42 องศา ซ้าย-ขวา)
  addLocal({ name: "RoofSlopeFront", size: [22.4, 0.75, 10.6], color: [138, 34, 30], material: MAT.Slate }, 0, 17.6, 3.2, 42, 0, 0);
  addLocal({ name: "RoofSlopeBack", size: [22.4, 0.75, 10.6], color: [138, 34, 30], material: MAT.Slate }, 0, 17.6, -4.2, -42, 0, 0);
  // สันหลังคาสีทอง
  addLocal({ name: "RoofRidge", size: [23.2, 0.9, 1.1], color: [242, 194, 58], material: MAT.Metal }, 0, 21.1, -0.5);
  // หน้าจั่วไม้สักปิดหัว-ท้าย
  addLocal({ name: "GableLeft", size: [0.6, 6.2, 8.8], color: [84, 44, 24], material: MAT.Wood }, -8.9, 17.2, -0.5);
  addLocal({ name: "GableRight", size: [0.6, 6.2, 8.8], color: [84, 44, 24], material: MAT.Wood }, 8.9, 17.2, -0.5);
  // ปั้นลม / กาแล / ช่อฟ้าสีทองปลายจั่วทั้งสองด้าน
  for (const gx of [-11.3, 11.3]) {
    addLocal({ name: "ChofaLeft", size: [0.55, 3.8, 0.55], color: [255, 212, 68], material: MAT.Neon }, gx, 22.4, -0.5, 0, 0, gx < 0 ? 18 : -18);
    addLocal({ name: "BargeboardF", size: [0.5, 0.7, 11.0], color: [242, 194, 58], material: MAT.Metal }, gx, 17.7, 3.2, 42, 0, 0);
    addLocal({ name: "BargeboardB", size: [0.5, 0.7, 11.0], color: [242, 194, 58], material: MAT.Metal }, gx, 17.7, -4.2, -42, 0, 0);
  }

  // โคมไฟแขวนหน้าชานเรือน 2 ดวง (แสงอบอุ่นกลางคืน)
  for (const lx of [-6.8, 6.8]) {
    addLocal(
      {
        name: "EaveLantern",
        size: [1.1, 1.5, 1.1],
        color: [255, 185, 85],
        material: MAT.Neon,
        canCollide: false,
        children: pointLightXml([255, 185, 85], 1.8, 28),
      },
      lx,
      12.8,
      7.4
    );
  }

  return modelXml(name, parts.join("\n"));
}

// ศาลาไทย (หลังคาซ้อน 2 ชั้น + ช่อฟ้าสีทอง + เสาไม้สัก + โคมไฟแขวน 4 มุม)
function buildThaiSala(name, cx, cy, cz, scale = 1, roofColor = [148, 30, 30], signTitle = "", signSub = "") {
  const parts = [];
  parts.push(
    partXml({
      name: "Platform",
      pos: [cx, cy + 0.75 * scale, cz],
      size: [18 * scale, 1.5 * scale, 18 * scale],
      color: [162, 148, 128],
      material: MAT.Cobblestone,
    })
  );
  parts.push(
    partXml({
      name: "Floor",
      pos: [cx, cy + 1.65 * scale, cz],
      size: [16 * scale, 0.35 * scale, 16 * scale],
      color: [110, 64, 36],
      material: MAT.WoodPlanks,
    })
  );
  const off = 6.8 * scale;
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      parts.push(
        partXml({
          name: "Pillar",
          pos: [cx + sx * off, cy + 7.2 * scale, cz + sz * off],
          size: [1.2 * scale, 11 * scale, 1.2 * scale],
          color: [104, 48, 28],
          material: MAT.Wood,
        })
      );
      parts.push(
        partXml({
          name: "PillarGoldCap",
          pos: [cx + sx * off, cy + 12.6 * scale, cz + sz * off],
          size: [1.65 * scale, 0.75 * scale, 1.65 * scale],
          color: [242, 196, 58],
          material: MAT.Metal,
        })
      );
      // โคมไฟแขวนมุมศาลา
      parts.push(
        partXml({
          name: "CornerLantern",
          pos: [cx + sx * (off + 1.2 * scale), cy + 11.4 * scale, cz + sz * (off + 1.2 * scale)],
          size: [0.95 * scale, 1.35 * scale, 0.95 * scale],
          color: [255, 195, 92],
          material: MAT.Neon,
          canCollide: false,
          children: sx === 1 && sz === 1 ? pointLightXml([255, 195, 100], 2.0, 36) : "",
        })
      );
    }
  }
  // หลังคาชั้นที่ 1 + ขอบทอง + ชั้นที่ 2
  parts.push(
    partXml({
      name: "RoofLower",
      pos: [cx, cy + 13.5 * scale, cz],
      size: [21.5 * scale, 1.25 * scale, 21.5 * scale],
      color: roofColor,
      material: MAT.Slate,
    })
  );
  parts.push(
    partXml({
      name: "RoofTrim1",
      pos: [cx, cy + 14.35 * scale, cz],
      size: [19 * scale, 0.6 * scale, 19 * scale],
      color: [242, 196, 58],
      material: MAT.Metal,
    })
  );
  parts.push(
    partXml({
      name: "RoofUpper",
      pos: [cx, cy + 16.1 * scale, cz],
      size: [14.2 * scale, 2.9 * scale, 14.2 * scale],
      color: roofColor,
      material: MAT.Slate,
    })
  );
  parts.push(
    partXml({
      name: "ThaiSpire",
      pos: [cx, cy + 19.6 * scale, cz],
      size: [2.2 * scale, 4.8 * scale, 2.2 * scale],
      color: [255, 215, 65],
      material: MAT.Neon,
      children:
        pointLightXml([255, 215, 120], 2.8, 48) +
        (signTitle ? billboardXml(signTitle, signSub, 4.8) : ""),
    })
  );
  return modelXml(name, parts.join("\n"));
}

// สระบัวกลางคืนเรืองแสง + หิ่งห้อย
function buildLotusPond(name, cx, cz, width = 18, depth = 14) {
  const parts = [];
  // ขอบสระหิน
  parts.push(partXml({ name: "PondRim", pos: [cx, 0.2, cz], size: [width + 2, 0.6, depth + 2], color: [112, 104, 96], material: MAT.Cobblestone }));
  // น้ำกลางคืนสีครามเข้ม
  parts.push(
    partXml({
      name: "PondWater",
      pos: [cx, 0.35, cz],
      size: [width, 0.45, depth],
      color: [24, 62, 92],
      material: MAT.SmoothPlastic,
      transparency: 0.25,
      canCollide: false,
      children: fireflyEmitterXml(12),
    })
  );
  // ใบบัว + ดอกบัวเรืองแสง
  const lotuses = [
    [-4.2, -2.5, [255, 130, 195]],
    [3.8, -2.2, [255, 210, 95]],
    [-1.2, 2.6, [255, 145, 205]],
    [4.6, 2.8, [255, 130, 195]],
    [-5.0, 1.8, [255, 210, 95]],
  ];
  lotuses.forEach(([ox, oz, col], idx) => {
    parts.push(
      partXml({
        name: `LilyPad_${idx + 1}`,
        pos: [cx + ox, 0.62, cz + oz],
        size: [2.4, 0.14, 2.4],
        color: [38, 118, 56],
        material: MAT.Grass,
        canCollide: false,
      })
    );
    parts.push(
      partXml({
        name: `LotusFlower_${idx + 1}`,
        pos: [cx + ox, 0.92, cz + oz],
        size: [0.95, 0.75, 0.95],
        color: col,
        material: MAT.Neon,
        shape: 0,
        canCollide: false,
        children: idx === 1 ? pointLightXml(col, 1.5, 22) : "",
      })
    );
  });
  return modelXml(name, parts.join("\n"));
}

// ซุ้มประตูวาร์ปด่าน 1-5 (เดินเข้าหรือกด E เพื่อวาร์ป, เช็กพลังที่เซิร์ฟเวอร์ + อัปเดตสีสถานะบนไคลเอนต์)
function buildWarpPortal(zoneId, cx, cz, title, subText, portalColor) {
  const parts = [];
  // แท่นฐานซุ้มวาร์ป
  parts.push(partXml({ name: "PortalBase", pos: [cx, 0.4, cz], size: [14, 0.8, 6.5], color: [76, 70, 82], material: MAT.Cobblestone }));
  parts.push(partXml({ name: "PortalFloorRune", pos: [cx, 0.85, cz], size: [10.5, 0.15, 4.2], color: portalColor, material: MAT.Neon, canCollide: false }));

  // เสาซุ้มทรงไทยซ้าย-ขวา
  for (const sx of [-5.8, 5.8]) {
    parts.push(partXml({ name: "ArchPillar", pos: [cx + sx, 6.5, cz], size: [1.8, 12.2, 1.8], color: [132, 34, 34], material: MAT.Brick }));
    parts.push(partXml({ name: "ArchGoldCap", pos: [cx + sx, 13.0, cz], size: [2.4, 1.1, 2.4], color: [242, 196, 58], material: MAT.Metal }));
  }
  // คานและหลังคาซุ้มทรงไทย
  parts.push(partXml({ name: "ArchBeam", pos: [cx, 13.2, cz], size: [15.0, 1.8, 2.6], color: [118, 28, 28], material: MAT.Wood }));
  parts.push(partXml({ name: "ArchRoof", pos: [cx, 14.8, cz], size: [16.5, 1.2, 3.6], color: [242, 196, 58], material: MAT.Metal }));
  parts.push(partXml({ name: "ArchSpire", pos: [cx, 16.6, cz], size: [1.4, 2.6, 1.4], color: [255, 215, 72], material: MAT.Neon }));

  // ม่านพลังวาร์ปตรงกลาง (เดินทะลุเพื่อวาร์ป หรือกด E)
  parts.push(
    partXml({
      name: "PortalCore",
      pos: [cx, 6.8, cz],
      size: [9.4, 11.4, 1.1],
      color: portalColor,
      material: MAT.Neon,
      transparency: 0.28,
      canCollide: false,
      children:
        pointLightXml(portalColor, 2.6, 30) +
        promptXml(`WarpPortalPrompt_${zoneId}`, `วาร์ปไปด่าน ${zoneId}`, title, 12) +
        billboardXml(title, subText, 12.2, portalColor, "PortalSign", 10.5, 2.8, 65),
    })
  );

  return modelXml(`Portal_Zone${zoneId}`, parts.join("\n"));
}

// แท่นวาร์ปกลับหมู่บ้านในแต่ละโซนมอนสเตอร์
function buildReturnPortal(zoneId, cx, cz) {
  return modelXml(
    `ReturnHub_Zone${zoneId}`,
    [
      partXml({ name: "Base", pos: [cx, 0.4, cz], size: [7, 0.8, 7], color: [88, 76, 62], material: MAT.Cobblestone }),
      partXml({
        name: "ReturnCore",
        pos: [cx, 4.4, cz],
        size: [4.8, 7.2, 1.0],
        color: [255, 212, 85],
        material: MAT.Neon,
        transparency: 0.3,
        canCollide: false,
        children:
          pointLightXml([255, 212, 95], 2.0, 24) +
          promptXml("ReturnHubPrompt", "วาร์ปกลับลานกลางหมู่บ้าน", "ประตูกลับหมู่บ้านไทย", 12) +
          billboardXml("กลับลานกลางหมู่บ้าน", "เดินเข้าหรือกด [E]", 4.6, [255, 224, 110]),
      }),
    ].join("\n")
  );
}

// ต้นไม้สมจริง (ลำต้นทรงกระบอกมีโคนราก + พุ่มใบซ้อน 5 ชั้นธรรมชาติ)
function buildTree(cx, cz, trunkColor, leafColor, height = 16, radius = 8) {
  const darkLeaf = leafColor.map((v) => Math.max(12, Math.floor(v * 0.78)));
  const lightLeaf = leafColor.map((v) => Math.min(255, Math.floor(v * 1.12)));
  return modelXml(
    "Tree",
    [
      partXml({ name: "RootBase", pos: [cx, 0.9, cz], size: [3.2, 1.8, 3.2], color: trunkColor, material: MAT.Wood, shape: 0 }),
      partXml({ name: "Trunk", pos: [cx, height * 0.5, cz], size: [height, 1.9, 1.9], color: trunkColor, material: MAT.Wood, shape: 2, rotZ: 90 }),
      partXml({ name: "CanopyMain", pos: [cx, height + radius * 0.25, cz], size: [radius * 1.25, radius * 0.95, radius * 1.25], color: leafColor, material: MAT.Grass, shape: 0 }),
      partXml({ name: "CanopyL", pos: [cx - radius * 0.42, height, cz + radius * 0.2], size: [radius * 0.9, radius * 0.75, radius * 0.9], color: darkLeaf, material: MAT.Grass, shape: 0 }),
      partXml({ name: "CanopyR", pos: [cx + radius * 0.42, height + 0.5, cz - radius * 0.22], size: [radius * 0.95, radius * 0.78, radius * 0.95], color: lightLeaf, material: MAT.Grass, shape: 0 }),
      partXml({ name: "CanopyTop", pos: [cx, height + radius * 0.65, cz], size: [radius * 0.8, radius * 0.65, radius * 0.8], color: lightLeaf, material: MAT.Grass, shape: 0 }),
    ].join("\n")
  );
}

// กลุ่มโขดหินธรรมชาติริมสระ/ทางเดิน
function buildRockCluster(cx, cz, scale = 1.0) {
  return modelXml(
    "RockCluster",
    [
      partXml({ name: "Rock1", pos: [cx, 1.1 * scale, cz], size: [4.2 * scale, 2.4 * scale, 3.6 * scale], color: [88, 90, 92], material: MAT.Slate, shape: 0 }),
      partXml({ name: "Rock2", pos: [cx + 2.2 * scale, 0.8 * scale, cz + 1.4 * scale], size: [2.8 * scale, 1.8 * scale, 2.6 * scale], color: [76, 82, 78], material: MAT.Cobblestone, shape: 0 }),
      partXml({ name: "MossRock", pos: [cx - 1.8 * scale, 0.65 * scale, cz - 1.2 * scale], size: [2.4 * scale, 1.4 * scale, 2.2 * scale], color: [62, 86, 56], material: MAT.Grass, shape: 0 }),
    ].join("\n")
  );
}

// สะพานไม้โค้งข้ามสระบัว
function buildWoodenBridge(cx, cz, rotY = 0) {
  const parts = [];
  const steps = [
    [-6, 0.5, -12], [-3, 1.15, -8], [0, 1.45, 0], [3, 1.15, 8], [6, 0.5, 12],
  ];
  for (const [lx, ly, tilt] of steps) {
    const pos = localToWorld(cx, 0, cz, rotY, lx, ly, 0);
    parts.push(partXml({ name: "BridgeDeck", pos, size: [3.6, 0.45, 7.2], color: [112, 72, 42], material: MAT.WoodPlanks, rotY, rotZ: tilt }));
  }
  for (const sz of [-3.3, 3.3]) {
    const p1 = localToWorld(cx, 0, cz, rotY, 0, 2.6, sz);
    parts.push(partXml({ name: "BridgeRail", pos: p1, size: [14.5, 0.35, 0.35], color: [88, 52, 28], material: MAT.Wood, rotY }));
    for (const sx of [-6, 0, 6]) {
      const pp = localToWorld(cx, 0, cz, rotY, sx, 1.6, sz);
      parts.push(partXml({ name: "BridgePost", pos: pp, size: [0.45, 2.4, 0.45], color: [82, 48, 26], material: MAT.Wood, rotY }));
    }
  }
  return modelXml("ThaiWoodenBridge", parts.join("\n"));
}

// สร้างหุ่นซ้อม 5 ขั้นตามคอนเซปต์อาร์ต (หุ่นฟางปลายฟางบาน / ต้นกล้วยใบแผ่ 6 ใบ / หุ่นไม้สักมัดสายสิญจน์ / ศิลาอักขระแท่งหินสลักอักขระทอง / ศิลาทองคำ)
function buildTrainingDummies() {
  // หุ่นซ้อมมัดเชือกทรงคนทั้ง 6 ขั้น (ไม่มีต้นไม้!)
  const dummies = [
    { tier: 1, style: "straw", name: "หุ่นฟางพันเชือก (ขั้น 1)", sub: "เริ่มต้น | +10 พลัง/ครั้ง", z: -45, bodyColor: [204, 170, 90], ropeColor: [128, 86, 44], bandColor: [168, 38, 38], mat: MAT.WoodPlanks, ropeMat: MAT.Wood, glow: false },
    { tier: 2, style: "straw", name: "หุ่นไม้ไผ่พันเชือก (ขั้น 2)", sub: "พลัง 500+ | +250 พลัง/ครั้ง", z: -27, bodyColor: [84, 146, 58], ropeColor: [204, 184, 136], bandColor: [232, 185, 58], mat: MAT.WoodPlanks, ropeMat: MAT.Wood, glow: false },
    { tier: 3, style: "straw", name: "หุ่นไม้สักมัดสายสิญจน์ (ขั้น 3)", sub: "พลัง 50K+ | +15K พลัง/ครั้ง", z: -9, bodyColor: [112, 62, 34], ropeColor: [236, 232, 218], bandColor: [224, 180, 58], mat: MAT.Wood, ropeMat: MAT.SmoothPlastic, glow: false },
    { tier: 4, style: "straw", name: "หุ่นหินอักขระ (ขั้น 4)", sub: "พลัง 100M+ | +2.5M พลัง/ครั้ง", z: 9, bodyColor: [78, 82, 92], ropeColor: [125, 195, 255], bandColor: [255, 220, 88], mat: MAT.Slate, ropeMat: MAT.Neon, glow: true, glowColor: [125, 195, 255] },
    { tier: 5, style: "straw", name: "หุ่นศิลาทองคำ (ขั้น 5)", sub: "พลัง 100B+ | +500M พลัง/ครั้ง", z: 27, bodyColor: [198, 152, 46], ropeColor: [255, 232, 105], bandColor: [255, 115, 45], mat: MAT.Metal, ropeMat: MAT.Neon, glow: true, glowColor: [255, 215, 70] },
    { tier: 6, style: "straw", name: "หุ่นเหล็กไหลอาคม (ขั้น 6)", sub: "พลัง 100T+ | +100B พลัง/ครั้ง", z: 45, bodyColor: [38, 34, 54], ropeColor: [185, 95, 255], bandColor: [115, 235, 255], mat: MAT.Metal, ropeMat: MAT.Neon, glow: true, glowColor: [185, 105, 255] },
  ];

  const items = dummies.map((d) => {
    const x = 74;
    const parts = [];
    const torsoChildren =
      billboardXml(d.name, d.sub, d.style === "banana" ? 6.2 : 4.2, d.glow ? d.glowColor : [255, 235, 140], "SignBillboard", 6.2, 1.85, 32) +
      promptXml(`AutoTrainDummyPrompt_${d.tier}`, "ออโต้ฟันหุ่นนี้ (กดซ้ำเพื่อหยุด)", d.name, 14) +
      (d.glow ? pointLightXml(d.glowColor, 2.0, 18) : "");

    if (d.style === "banana") {
      // ต้นกล้วยซ้อมตามคอนเซปต์อาร์ต: ดินโคนต้น + ลำต้นกล้วยเขียว + เชือกพัน + ใบกล้วยแผ่โค้ง 6 ใบ!
      parts.push(partXml({ name: "Pedestal", pos: [x, 0.55, d.z], size: [6.0, 1.1, 6.0], color: [92, 68, 44], material: MAT.Grass }));
      parts.push(partXml({ name: "Torso", pos: [x, 4.4, d.z], size: [6.8, 1.75, 1.75], color: d.bodyColor, material: MAT.Grass, shape: 2, rotZ: 90, children: torsoChildren }));
      for (let i = 0; i < 4; i++) {
        parts.push(partXml({ name: `RopeCoil_${i + 1}`, pos: [x, 2.6 + i * 0.9, d.z], size: [0.2, 1.9, 1.9], color: d.ropeColor, material: d.ropeMat, shape: 2, rotZ: 90 }));
      }
      // ใบกล้วยโค้งแผ่ 6 ทิศทาง
      for (let i = 0; i < 6; i++) {
        const yaw = i * 60;
        const rad = (yaw * Math.PI) / 180;
        const lx = x + Math.sin(rad) * 2.4;
        const lz = d.z + Math.cos(rad) * 2.4;
        parts.push(partXml({ name: `BananaLeaf_${i + 1}`, pos: [lx, 8.2, lz], size: [1.6, 0.16, 4.6], color: i % 2 === 0 ? [68, 152, 54] : [86, 174, 62], material: MAT.Grass, rotY: yaw, rotX: -24 }));
      }
    } else if (d.style === "stele") {
      // ศิลาอักขระตามคอนเซปต์อาร์ต: ฐานหิน + แท่งหินตั้งสูงปลายสอบ + อักขระทองเรืองแสงสลักด้านหน้า!
      parts.push(partXml({ name: "Pedestal", pos: [x, 0.65, d.z], size: [6.4, 1.3, 6.4], color: [66, 68, 76], material: MAT.Cobblestone }));
      parts.push(partXml({ name: "Torso", pos: [x, 4.8, d.z], size: [2.3, 7.2, 3.2], color: d.bodyColor, material: d.mat, children: torsoChildren }));
      parts.push(partXml({ name: "SteleTop", pos: [x, 8.85, d.z], size: [1.85, 1.2, 2.5], color: d.bodyColor, material: d.mat }));
      // อักขระทองเรืองแสงเรียงลงมาด้านหน้า (หันเข้าหาลานซ้อมฝั่ง -X)
      for (let i = 0; i < 4; i++) {
        const ry = 2.8 + i * 1.45;
        parts.push(partXml({ name: `RuneGlyph_${i + 1}`, pos: [x - 1.18, ry, d.z], size: [0.12, 0.65, 1.25 - i * 0.12], color: d.ropeColor, material: MAT.Neon }));
        parts.push(partXml({ name: `RuneGlyphBack_${i + 1}`, pos: [x + 1.18, ry, d.z], size: [0.12, 0.65, 1.25 - i * 0.12], color: d.ropeColor, material: MAT.Neon }));
      }
      parts.push(partXml({ name: "SteleCrown", pos: [x, 9.7, d.z], size: [0.9, 0.9, 0.9], color: d.bandColor, material: MAT.Neon, shape: 0 }));
    } else {
      // หุ่นฟางพันเชือก / หุ่นไม้สักมัดสายสิญจน์ (ตามคอนเซปต์อาร์ต: ปลายฟางบาน + เชือกรอบตัว + เชือกไขว้อก)
      parts.push(partXml({ name: "Pedestal", pos: [x, 0.55, d.z], size: [6.4, 1.1, 6.4], color: [86, 54, 32], material: MAT.Wood }));
      parts.push(partXml({ name: "PedestalTrim", pos: [x, 1.25, d.z], size: [4.8, 0.45, 4.8], color: [112, 72, 42], material: MAT.WoodPlanks }));
      parts.push(partXml({ name: "Post", pos: [x, 2.7, d.z], size: [2.6, 0.95, 0.95], color: [78, 48, 28], material: MAT.Wood, shape: 2, rotZ: 90 }));
      parts.push(partXml({ name: "Torso", pos: [x, 5.2, d.z], size: [3.9, 2.35, 2.35], color: d.bodyColor, material: d.mat, shape: 2, rotZ: 90, children: torsoChildren }));
      parts.push(partXml({ name: "Arms", pos: [x, 5.8, d.z], size: [5.4, 0.78, 0.78], color: d.bodyColor, material: d.mat, shape: 2, rotY: 90 }));
      parts.push(partXml({ name: "NeckRope", pos: [x, 7.25, d.z], size: [0.38, 1.55, 1.55], color: d.ropeColor, material: d.ropeMat, shape: 2, rotZ: 90 }));
      parts.push(partXml({ name: "Head", pos: [x, 8.2, d.z], size: [1.85, 1.85, 1.85], color: d.bodyColor, material: d.mat, shape: 0 }));
      parts.push(partXml({ name: "Headband", pos: [x, 8.55, d.z], size: [0.35, 1.95, 1.95], color: d.bandColor, material: MAT.SmoothPlastic, shape: 2, rotZ: 90 }));
      // จุกฟางบานบนหัว + ปลายแขนฟางบาน 2 ข้าง
      parts.push(partXml({ name: "StrawTopTuft", pos: [x, 9.45, d.z], size: [1.35, 0.95, 1.35], color: d.bodyColor, material: d.mat }));
      for (const s of [-1, 1]) {
        parts.push(partXml({ name: "StrawArmTuft", pos: [x, 5.8, d.z + s * 2.95], size: [1.1, 1.1, 0.8], color: d.bodyColor, material: d.mat }));
      }
      for (let i = 0; i < 5; i++) {
        parts.push(partXml({ name: `RopeCoil_${i + 1}`, pos: [x, 3.7 + i * 0.75, d.z], size: [0.24, 2.52, 2.52], color: d.ropeColor, material: d.ropeMat, shape: 2, rotZ: 90 }));
      }
      for (const ang of [-42, 42]) {
        parts.push(partXml({ name: "ChestCrossRope", pos: [x, 5.3, d.z], size: [2.58, 0.22, 3.6], color: d.ropeColor, material: d.ropeMat, rotX: ang }));
      }
      for (const oz of [-2.0, -1.5, 1.5, 2.0]) {
        parts.push(partXml({ name: "ArmRope", pos: [x, 5.8, d.z + oz], size: [0.24, 0.96, 0.96], color: d.ropeColor, material: d.ropeMat, shape: 2, rotY: 90 }));
      }
    }

    return modelXml(`Dummy_${d.tier}`, parts.join("\n"));
  });

  return folderXml("TrainingDummies", items.join("\n"));
}

// สร้างกำแพงแก้วรอบหมู่บ้านไทยขนาดใหญ่ (R = 128)
function buildPerimeterWall() {
  const parts = [];
  const R = 128;
  parts.push(partXml({ name: "WallNorth", pos: [0, 2.4, -R], size: [R * 2, 4.8, 2.6], color: [186, 176, 158], material: MAT.Cobblestone }));
  parts.push(partXml({ name: "WallSouth", pos: [0, 2.4, R], size: [R * 2, 4.8, 2.6], color: [186, 176, 158], material: MAT.Cobblestone }));
  parts.push(partXml({ name: "WallWest", pos: [-R, 2.4, 0], size: [2.6, 4.8, R * 2], color: [186, 176, 158], material: MAT.Cobblestone }));
  parts.push(partXml({ name: "WallEast", pos: [R, 2.4, 0], size: [2.6, 4.8, R * 2], color: [186, 176, 158], material: MAT.Cobblestone }));
  for (let i = -128; i <= 128; i += 32) {
    for (const [px, pz] of [[i, -R], [i, R], [-R, i], [R, i]]) {
      parts.push(partXml({ name: "WallPost", pos: [px, 3.6, pz], size: [3.6, 7.2, 3.6], color: [198, 188, 168], material: MAT.Cobblestone }));
      parts.push(partXml({ name: "LotusFinial", pos: [px, 8.0, pz], size: [1.7, 2.1, 1.7], color: [232, 188, 58], material: MAT.Metal, shape: 0 }));
    }
  }
  return folderXml("VillageWall", parts.join("\n"));
}

// สร้างแมพตรงกลางขนาดใหญ่ กว้าง โล่ง สมจริง (260 x 260 studs!)
function buildHub() {
  const items = [];

  // พื้นหญ้าธรรมชาติขนาดใหญ่ 260x260 + ขอบหญ้ารอบนอก 320x320
  items.push(partXml({ name: "HubOuterGrass", pos: [0, -1.9, 0], size: [320, 1.8, 320], color: [38, 72, 38], material: MAT.Grass }));
  items.push(partXml({ name: "HubGround", pos: [0, -1, 0], size: [260, 2, 260], color: [52, 94, 46], material: MAT.Grass }));

  // ลานดินทรายกลางหมู่บ้านขนาดใหญ่ + ถนนทางเดินกว้าง 20 studs เชื่อมทุกโซน
  items.push(partXml({ name: "HubDirtPlaza", pos: [0, 0.04, 2], size: [86, 0.16, 92], color: [152, 122, 82], material: MAT.Sand }));
  items.push(partXml({ name: "PathNorthSouth", pos: [0, 0.06, -10], size: [20, 0.18, 188], color: [158, 128, 86], material: MAT.Sand }));
  items.push(partXml({ name: "PathEastWest", pos: [0, 0.06, 0], size: [176, 0.18, 18], color: [158, 128, 86], material: MAT.Sand }));
  // วงแหวนหินทรายขอบทองกลางลานศาลาไทย
  items.push(partXml({ name: "HubInnerGoldBorder", pos: [0, 0.09, -6], size: [36, 0.14, 36], color: [218, 174, 56], material: MAT.Metal }));
  items.push(partXml({ name: "HubInnerRing", pos: [0, 0.12, -6], size: [32, 0.18, 32], color: [122, 42, 36], material: MAT.Brick }));

  // ลานซุ้มประตูวาร์ป 5 ด่านฝั่งทิศเหนือ (กว้าง 196 studs เว้นระยะแต่ละซุ้ม 38 studs!)
  items.push(
    partXml({
      name: "PortalPlazaFloor",
      pos: [0, 0.25, -96],
      size: [196, 0.5, 30],
      color: [68, 64, 74],
      material: MAT.Cobblestone,
      children: billboardXml("ซุ้มประตูวาร์ป 5 ด่าน", "ด่าน 1 เข้าได้ทันที | ด่าน 2-5 ปลดล็อกเมื่อพลังถึง!", 23.0, [255, 224, 105], "SignBillboard", 14.0, 3.2, 90),
    })
  );
  items.push(partXml({ name: "PortalPlazaTrim", pos: [0, 0.3, -81], size: [196, 0.28, 1.4], color: [232, 186, 58], material: MAT.Metal }));

  // จุดเกิดผู้เล่น (หันหน้าเข้าศาลาไทยและซุ้มวาร์ป 5 ด่าน)
  items.push(`<Item class="SpawnLocation" referent="${nextRef()}">
    <Properties>
      <string name="Name">HubSpawn</string>
      <bool name="Anchored">true</bool>
      <bool name="CanCollide">true</bool>
      ${cframeXml(0, 0.5, 34, 0)}
      <Vector3 name="size"><X>12</X><Y>1</Y><Z>12</Z></Vector3>
      <Color3uint8 name="Color3uint8">${color3uint8(228, 186, 68)}</Color3uint8>
      <token name="Material">${MAT.Cobblestone}</token>
      <token name="TopSurface">0</token>
      <token name="BottomSurface">0</token>
    </Properties>
  </Item>`);

  // ศาลาไทยกลางหมู่บ้านขนาดใหญ่ (1.25x)
  items.push(
    buildThaiSala(
      "CentralThaiSala",
      0,
      0,
      -6,
      1.25,
      [138, 28, 28],
      "หมู่บ้านไทยยามราตรี (Safe Zone)",
      "ฟันหุ่นเพิ่มพลัง -> ตีดาบ -> เข้าซุ้มวาร์ปด่าน 1-5"
    )
  );

  // บ้านเรือนไทยใต้ถุนสูง 6 หลังล้อมหมู่บ้านอย่างกว้างขวาง
  items.push(buildThaiHouse("ThaiHouse_SouthCenter", 0, 104, 180, 1.12));
  items.push(buildThaiHouse("ThaiHouse_SouthWest", -68, 94, 155, 1.05));
  items.push(buildThaiHouse("ThaiHouse_SouthEast", 68, 94, -155, 1.05));
  items.push(buildThaiHouse("ThaiHouse_WestMid", -106, 2, 90, 1.0));
  items.push(buildThaiHouse("ThaiHouse_EastNorth", 108, -36, -90, 1.0));
  items.push(buildThaiHouse("ThaiHouse_EastSouth", 108, 36, -90, 1.0));

  // สระบัวกลางคืนขนาดใหญ่ 2 สระ + สะพานไม้โค้ง + โขดหินมอสธรรมชาติ
  items.push(buildLotusPond("LotusPond_Left", -38, 56, 32, 22));
  items.push(buildLotusPond("LotusPond_Right", 38, 56, 32, 22));
  items.push(buildWoodenBridge(-38, 56, 0));
  items.push(buildWoodenBridge(38, 56, 0));
  for (const [rx, rz, sc] of [[-56, 46, 1.2], [-22, 68, 1.0], [56, 46, 1.2], [22, 68, 1.0], [-88, -68, 1.4], [94, -70, 1.3]]) {
    items.push(buildRockCluster(rx, rz, sc));
  }

  // โซนโรงตีดาบฝั่งตะวันตกเฉียงเหนือ (กว้าง โปร่ง พร้อมเตาหลอมไฟลุก หีบสมบัติ ถังไม้)
  items.push(
    buildThaiSala(
      "ThaiForgeShop",
      -76,
      0,
      -28,
      0.95,
      [158, 58, 24],
      "โรงตีดาบ & ร้านค้าไทย",
      "กด [E] อัปเกรดอาวุธ ชุดเกราะ รองเท้า จุติ"
    )
  );
  items.push(
    partXml({
      name: "ForgeAnvilPad",
      pos: [-62, 1.5, -28],
      size: [5.0, 3, 5.0],
      color: [255, 130, 40],
      material: MAT.Neon,
      children:
        pointLightXml([255, 145, 50], 2.5, 28) +
        promptXml("ForgePrompt", "เปิดโรงตีดาบ / ร้านค้า", "ช่างตีดาบไทย"),
    })
  );
  items.push(partXml({ name: "ForgeFurnace", pos: [-76, 3.5, -40], size: [6.4, 7.0, 5.2], color: [88, 84, 86], material: MAT.Cobblestone }));
  items.push(partXml({ name: "ForgeFire", pos: [-76, 2.4, -37.2], size: [3.6, 2.6, 0.9], color: [255, 115, 32], material: MAT.Neon, children: pointLightXml([255, 125, 40], 2.8, 30) }));
  items.push(partXml({ name: "ForgeBarrel", pos: [-60, 1.5, -36], size: [3.0, 2.4, 2.4], color: [112, 68, 36], material: MAT.Wood, shape: 2, rotZ: 90 }));
  items.push(partXml({ name: "ForgeChest", pos: [-60, 1.3, -20], size: [3.8, 2.4, 2.6], color: [126, 70, 34], material: MAT.Wood }));
  items.push(partXml({ name: "ForgeChestGold", pos: [-60, 2.2, -20], size: [4.0, 0.45, 2.8], color: [236, 192, 58], material: MAT.Metal }));

  // โซนซุ้มเปิดผอบโดมแก้วเรืองแสงฝั่งตะวันตกเฉียงใต้
  items.push(
    buildThaiSala(
      "AmuletGachaShrine",
      -76,
      0,
      32,
      0.88,
      [92, 38, 138],
      "ซุ้มเปิดผอบเครื่องรางไทย",
      "กด [E] สุ่ม กุมารทอง / นางกวัก / พญาครุฑ"
    )
  );
  items.push(
    partXml({
      name: "GachaPedestal",
      pos: [-62, 1.5, 32],
      size: [4.6, 3, 4.6],
      color: [222, 178, 56],
      material: MAT.Metal,
      children:
        pointLightXml([135, 225, 255], 2.6, 28) +
        promptXml("GachaPrompt", "เปิดผอบสุ่มเครื่องราง (500 เหรียญ)", "ผอบแก้วอาคม"),
    })
  );
  items.push(partXml({ name: "GachaCrystalDome", pos: [-62, 5.0, 32], size: [4.6, 4.6, 4.6], color: [145, 232, 255], material: MAT.Neon, shape: 0, transparency: 0.45, canCollide: false }));

  // ลานซ้อมฟันดาบ 6 ขั้นขนาดใหญ่ฝั่งตะวันออก (36 x 116 studs!)
  items.push(
    partXml({
      name: "TrainingGround",
      pos: [74, 0.1, 0],
      size: [36, 0.25, 116],
      color: [156, 122, 78],
      material: MAT.Sand,
      children: billboardXml("ลานซ้อมฟันดาบ 6 ขั้น", "กด [E] ที่หุ่นเพื่อออโต้ฟันปลดล็อกด่าน!", 14.0, [110, 235, 255], "SignBillboard", 11.0, 2.8, 70),
    })
  );
  // รั้วไม้คอกล้อมลานซ้อม
  for (const rz of [-58, 58]) {
    items.push(partXml({ name: "TrainFenceRail", pos: [74, 2.3, rz], size: [36, 0.48, 0.48], color: [108, 68, 36], material: MAT.Wood }));
    items.push(partXml({ name: "TrainFenceRailLow", pos: [74, 1.15, rz], size: [36, 0.42, 0.42], color: [108, 68, 36], material: MAT.Wood }));
  }
  for (const rz of [-36, 36]) {
    items.push(partXml({ name: "TrainFenceSide", pos: [56, 2.3, rz], size: [0.48, 0.48, 44], color: [108, 68, 36], material: MAT.Wood }));
    items.push(partXml({ name: "TrainFenceSideLow", pos: [56, 1.15, rz], size: [0.42, 0.42, 44], color: [108, 68, 36], material: MAT.Wood }));
  }
  // แผงร้านค้าหมู่บ้าน & โอ่งดินเผา
  items.push(partXml({ name: "MarketStallRoof", pos: [36, 7.2, 82], size: [11, 0.85, 7.5], color: [158, 122, 62], material: MAT.Grass, rotX: 14 }));
  items.push(partXml({ name: "MarketStallCounter", pos: [36, 2.0, 82], size: [9.5, 2.4, 3.4], color: [112, 68, 36], material: MAT.WoodPlanks }));
  for (const [jx, jz] of [[29, 82], [43, 83], [-24, 36], [24, 36]]) {
    items.push(partXml({ name: "ClayJar", pos: [jx, 1.3, jz], size: [2.2, 2.4, 2.2], color: [142, 80, 48], material: MAT.Brick, shape: 0 }));
  }

  // ซุ้มประตูวาร์ปด่าน 1 - 5 เรียงอย่างยิ่งใหญ่ฝั่งทิศเหนือ (ระยะห่างซุ้มละ 38 studs!)
  const portalConfigs = [
    { id: 1, x: -76, title: "ด่าน 1: ป่าชานหมู่บ้าน", sub: "ปลดล็อกแล้ว! | บอส: เสือสมิง", color: [95, 235, 125] },
    { id: 2, x: -38, title: "ด่าน 2: ป่าช้าและวัดร้าง", sub: "ต้องใช้พลัง 100K+ | บอส: ผีเปรต", color: [185, 125, 255] },
    { id: 3, x: 0, title: "ด่าน 3: ลุ่มน้ำโขงและถ้ำนาคา", sub: "ต้องใช้พลัง 100M+ | บอส: พญาชาละวัน", color: [75, 215, 255] },
    { id: 4, x: 38, title: "ด่าน 4: หุบเขายักษ์", sub: "ต้องใช้พลัง 100B+ | บอส: ยักษ์วัดแจ้ง", color: [255, 125, 65] },
    { id: 5, x: 76, title: "ด่าน 5: ป่าหิมพานต์", sub: "ต้องใช้พลัง 100T+ | พญาครุฑ & พญานาค", color: [255, 215, 65] },
  ];
  const portalModels = portalConfigs.map((p) => buildWarpPortal(p.id, p.x, -96, p.title, p.sub, p.color));
  items.push(folderXml("WarpPortals", portalModels.join("\n")));

  // โคมไฟเสาไม้ไทยเรียงตามถนนกว้างและรอบหมู่บ้าน
  const lanternCoords = [
    [-14, 24], [14, 24],
    [-14, 52], [14, 52],
    [-14, -46], [14, -46],
    [-42, -16], [42, -16],
    [-42, 16], [42, 16],
    [-92, -78], [-56, -78], [-20, -78], [20, -78], [56, -78], [92, -78],
    [-46, 82], [46, 82],
  ];
  items.push(folderXml("NightLanterns", lanternCoords.map(([lx, lz]) => buildStreetLantern(lx, lz, 11)).join("\n")));

  // ต้นไม้ใหญ่พุ่มซ้อนสมจริงประดับทั่วหมู่บ้าน
  const hubTrees = [
    [-112, -108], [-110, -56], [112, -108], [110, -72],
    [-112, 64], [-112, 110], [112, 72], [112, 110],
    [-36, 108], [36, 108], [-44, -56], [44, -56],
    [98, -8], [-94, -62],
  ];
  items.push(
    folderXml(
      "VillageTrees",
      hubTrees.map(([tx, tz]) => buildTree(tx, tz, [74, 48, 30], [38, 86, 44], 17, 9)).join("\n")
    )
  );

  // กำแพงแก้วล้อมหมู่บ้าน
  items.push(buildPerimeterWall());

  return folderXml("Hub", items.join("\n"));
}

// สร้างซุ้มประตูข้ามด่าน (เชื่อม Zone 1->2->3->4->5 แบบเช็กพลัง)
function buildNextZoneGate(targetZoneId, cx, cz, rotY, title, sub, glowColor, pillarColor = [148, 62, 42]) {
  const parts = [];
  const rad = (rotY * Math.PI) / 180;
  const dx = Math.cos(rad) * 5.2;
  const dz = -Math.sin(rad) * 5.2;
  for (const s of [-1, 1]) {
    parts.push(partXml({ name: "GatePillar", pos: [cx + s * dx, 5.5, cz + s * dz], size: [2.2, 11, 2.2], color: pillarColor, material: MAT.Brick, rotY }));
    parts.push(partXml({ name: "GateCap", pos: [cx + s * dx, 11.4, cz + s * dz], size: [2.8, 1.2, 2.8], color: [242, 196, 58], material: MAT.Metal, rotY }));
  }
  parts.push(partXml({ name: "GateArch", pos: [cx, 11.4, cz], size: [13.5, 2.0, 2.6], color: pillarColor, material: MAT.Brick, rotY }));
  parts.push(
    partXml({
      name: "PortalCore",
      pos: [cx, 5.4, cz],
      size: [8.2, 9.8, 1.0],
      color: glowColor,
      material: MAT.Neon,
      transparency: 0.32,
      canCollide: false,
      rotY,
      children:
        pointLightXml(glowColor, 2.2, 26) +
        promptXml(`WarpPortalPrompt_${targetZoneId}`, `ข้ามไปด่าน ${targetZoneId}`, title, 14) +
        billboardXml(title, sub, 9.8, glowColor, "NextZoneSign", 9.5, 2.6, 55),
    })
  );
  return modelXml(`Gate_ToZone${targetZoneId}`, parts.join("\n"));
}

function shiftXmlCoords(xmlStr, dx, dz) {
  return xmlStr.replace(/<CoordinateFrame name="CFrame">\s*<X>([^<]+)<\/X><Y>([^<]+)<\/Y><Z>([^<]+)<\/Z>/g, (_, x, y, z) => {
    return `<CoordinateFrame name="CFrame">\n    <X>${(parseFloat(x) + dx).toFixed(4)}</X><Y>${y}</Y><Z>${(parseFloat(z) + dz).toFixed(4)}</Z>`;
  });
}

// สร้าง 5 โซนมอนสเตอร์ตามแผนที่โลก (ขยับออกไป ±100 เพื่อเปิดพื้นที่ให้แมพกลาง 260x260!)
function buildZones() {
  const z1 = [], z2 = [], z3 = [], z4 = [], z5 = [];
  let items = z1;

  // =========================================================================
  // ZONE 1: ป่าชานหมู่บ้าน (Z = -180) — ทุ่งนาข้าว 4 แปลง + กระท่อมมุงจาก + กองฟาง + รั้วไม้ไผ่ + ลานบอสเสือสมิง
  // =========================================================================
  items.push(partXml({ name: "Zone1_Ground", pos: [0, -1, -180], size: [130, 2, 130], color: [72, 122, 56], material: MAT.Grass }));
  items.push(buildReturnPortal(1, 16, -125));
  // ทางเดินดินกลางหมู่บ้านชานเมือง
  items.push(partXml({ name: "Z1_DirtPath", pos: [0, 0.05, -180], size: [12, 0.15, 110], color: [148, 118, 76], material: MAT.Sand }));
  // รั้วไม้ไผ่ด้านหน้าโซน 1
  for (let bx = -44; bx <= 44; bx += 8) {
    if (Math.abs(bx) > 10) {
      items.push(partXml({ name: "BambooFence", pos: [bx, 2.2, -120], size: [7.6, 4.4, 0.6], color: [138, 152, 68], material: MAT.Wood }));
    }
  }
  // ทุ่งนาข้าวเขียวขจี 4 แปลง + คันนา
  for (const [rx, rz] of [[-28, -154], [28, -154], [-28, -184], [28, -184]]) {
    items.push(partXml({ name: "PaddyBund", pos: [rx, 0.15, rz], size: [26, 0.35, 22], color: [118, 94, 58], material: MAT.Slate }));
    items.push(partXml({ name: "PaddyWater", pos: [rx, 0.28, rz], size: [23, 0.2, 19], color: [62, 132, 92], material: MAT.SmoothPlastic, transparency: 0.25, canCollide: false }));
    items.push(partXml({ name: "RiceCrop", pos: [rx, 0.55, rz], size: [21, 0.5, 17], color: [96, 176, 68], material: MAT.Grass, canCollide: false }));
  }
  // กระท่อมมุงจากชาวบ้าน 2 หลัง
  for (const [hx, hz] of [[-46, -142], [-46, -162]]) {
    items.push(
      modelXml(
        "ThatchedHut",
        partXml({ name: "Base", pos: [hx, 2.6, hz], size: [10, 5.2, 9], color: [146, 112, 68], material: MAT.WoodPlanks }) +
          partXml({ name: "RoofL", pos: [hx, 6.8, hz + 2.4], size: [12, 0.7, 6.8], color: [178, 146, 76], material: MAT.Grass, rotX: 35 }) +
          partXml({ name: "RoofR", pos: [hx, 6.8, hz - 2.4], size: [12, 0.7, 6.8], color: [178, 146, 76], material: MAT.Grass, rotX: -35 })
      )
    );
  }
  // กองฟางสีทอง
  for (const [fx, fz] of [[44, -148], [50, -156], [42, -160]]) {
    items.push(partXml({ name: "Haystack", pos: [fx, 2.2, fz], size: [4.8, 4.4, 4.8], color: [212, 176, 76], material: MAT.Grass, shape: 0 }));
  }
  // ลานบอสเสือสมิง (ยกพื้นไม้ + เสาคบเพลิง 4 มุม)
  items.push(partXml({ name: "WeretigerArenaFloor", pos: [0, 0.6, -214], size: [34, 1.2, 26], color: [126, 82, 46], material: MAT.WoodPlanks, children: billboardXml("ลานบอสเสือสมิง", "บอสประจำด่าน 1", 9, [255, 165, 65], "ArenaSign", 9.0, 2.3, 55) }));
  for (const sx of [-15, 15]) {
    for (const sz of [-202, -226]) {
      items.push(partXml({ name: "ArenaPost", pos: [sx, 4.2, sz], size: [1.2, 7.2, 1.2], color: [92, 54, 30], material: MAT.Wood }));
      items.push(partXml({ name: "ArenaTorch", pos: [sx, 8.2, sz], size: [1.4, 1.4, 1.4], color: [255, 135, 45], material: MAT.Neon, shape: 0, children: pointLightXml([255, 145, 55], 2.0, 26) }));
    }
  }
  // ประตูอิฐแดงไปด่าน 2
  items.push(buildNextZoneGate(2, -52, -206, 90, "ทางไปด่าน 2: ป่าช้าและวัดร้าง", "ต้องใช้พลัง 100K+", [185, 125, 255], [148, 66, 48]));
  for (const [tx, tz] of [[-52, -132], [52, -132], [-54, -228], [54, -228], [26, -234]]) {
    items.push(buildTree(tx, tz, [82, 54, 34], [46, 118, 48], 14, 8));
  }

  // =========================================================================
  // ZONE 2: ป่าช้าและวัดร้าง (X = -285) — เจดีย์โบราณหลายชั้น + วิหารร้าง + หลุมศพ + ต้นไม้แห้ง + ลานบอสผีเปรต
  // =========================================================================
  items = z2;
  items.push(partXml({ name: "Zone2_Ground", pos: [-185, -1, 0], size: [130, 2, 130], color: [62, 58, 70], material: MAT.Slate }));
  items.push(buildReturnPortal(2, -125, 16));
  // เจดีย์โบราณสีอิฐหลายชั้น (Ancient Chedi)
  items.push(
    modelXml(
      "AncientChedi",
      partXml({ name: "Base1", pos: [-224, 2.5, -36], size: [20, 5, 20], color: [136, 82, 58], material: MAT.Brick }) +
        partXml({ name: "Base2", pos: [-224, 7.2, -36], size: [15, 4.5, 15], color: [148, 92, 64], material: MAT.Brick }) +
        partXml({ name: "Bell", pos: [-224, 13.5, -36], size: [11, 9, 11], color: [132, 78, 54], material: MAT.Brick, shape: 0 }) +
        partXml({ name: "Spire1", pos: [-224, 21.0, -36], size: [4.2, 8.5, 4.2], color: [152, 98, 66], material: MAT.Brick }) +
        partXml({ name: "SpireTip", pos: [-224, 26.8, -36], size: [1.6, 4.5, 1.6], color: [232, 182, 62], material: MAT.Metal })
    )
  );
  // วิหารวัดร้าง
  items.push(partXml({ name: "RuinedTempleBase", pos: [-174, 3.2, -44], size: [16, 6.4, 12], color: [108, 96, 92], material: MAT.Cobblestone }));
  items.push(partXml({ name: "RuinedTempleRoof", pos: [-174, 8.0, -44], size: [19, 2.4, 14], color: [96, 42, 38], material: MAT.Slate }));
  // ป้ายหลุมศพ & ดวงไฟวิญญาณ
  for (const [gx, gz] of [[-155, -24], [-164, -18], [-152, 22], [-166, 30], [-196, 34], [-212, 26], [-180, 42]]) {
    items.push(partXml({ name: "Gravestone", pos: [gx, 1.8, gz], size: [2.2, 3.6, 0.7], color: [94, 96, 108], material: MAT.Cobblestone, rotY: (gx + gz) % 30 }));
  }
  for (const [wx, wz] of [[-162, -10], [-204, 14], [-185, -26]]) {
    items.push(partXml({ name: "GhostWisp", pos: [wx, 4.2, wz], size: [1.2, 1.2, 1.2], color: [115, 255, 165], material: MAT.Neon, shape: 0, transparency: 0.2, canCollide: false, children: pointLightXml([115, 255, 165], 1.6, 20) }));
  }
  // ลานบอสผีเปรต (แท่นหินพิธีกรรม)
  items.push(partXml({ name: "PretaBossArena", pos: [-216, 0.8, 12], size: [28, 1.6, 28], color: [78, 76, 92], material: MAT.Cobblestone, children: billboardXml("ลานบอสผีเปรต", "บอสประจำด่าน 2", 10, [165, 255, 145], "ArenaSign", 9.0, 2.3, 55) }));
  // ทางไปด่าน 3 (ซุ้มน้ำตก)
  items.push(buildNextZoneGate(3, -185, 56, 0, "ทางไปด่าน 3: ลุ่มน้ำโขงและถ้ำนาคา", "ต้องใช้พลัง 100M+", [75, 215, 255], [72, 86, 102]));
  for (const [tx, tz] of [[-148, -46], [-148, 46], [-230, 44], [-234, -10]]) {
    items.push(buildTree(tx, tz, [48, 40, 44], [58, 48, 72], 15, 7));
  }

  // =========================================================================
  // ZONE 3: ลุ่มน้ำโขงและถ้ำนาคา (Z = 285) — แม่น้ำมรกต + น้ำตก + เรือนแพ + เรือหางยาว + ถ้ำคริสตัลนาคา + ลานบอสพญาชาละวัน
  // =========================================================================
  items = z3;
  items.push(partXml({ name: "Zone3_Ground", pos: [0, -1, 185], size: [130, 2, 130], color: [54, 102, 72], material: MAT.Grass }));
  items.push(partXml({ name: "Zone3_Water", pos: [0, -0.15, 185], size: [112, 0.45, 112], color: [36, 152, 162], material: MAT.SmoothPlastic, transparency: 0.28, canCollide: false }));
  items.push(buildReturnPortal(3, 16, 125));
  // หน้าผาหิน + น้ำตกสีฟ้าใส
  items.push(partXml({ name: "WaterfallCliff", pos: [-38, 12, 132], size: [28, 24, 14], color: [74, 82, 88], material: MAT.Slate }));
  items.push(partXml({ name: "WaterfallStream", pos: [-38, 11.5, 139.5], size: [12, 23, 1.4], color: [115, 238, 255], material: MAT.Neon, transparency: 0.25, canCollide: false, children: pointLightXml([115, 238, 255], 2.2, 30) }));
  // เรือนแพและท่าเรือไม้ริมน้ำโขง + เรือหางยาว 2 ลำ
  items.push(partXml({ name: "RiversidePier", pos: [-40, 1.2, 182], size: [22, 1.0, 26], color: [118, 78, 44], material: MAT.WoodPlanks }));
  items.push(partXml({ name: "PierHutBody", pos: [-45, 4.8, 178], size: [11, 6.2, 10], color: [128, 86, 48], material: MAT.Wood }));
  items.push(partXml({ name: "PierHutRoof", pos: [-45, 9.0, 178], size: [14, 2.2, 13], color: [142, 46, 36], material: MAT.Slate }));
  for (const [bx, bz, rot] of [[-18, 198, 25], [-8, 212, -15]]) {
    items.push(partXml({ name: "LongtailBoat", pos: [bx, 0.35, bz], size: [3.2, 1.0, 11.5], color: [112, 68, 36], material: MAT.Wood, rotY: rot }));
  }
  // ถ้ำนาคาคริสตัลเรืองแสง (ฝั่งตะวันออกของโซน 3)
  items.push(partXml({ name: "NagaCavernArch", pos: [42, 10, 162], size: [26, 20, 18], color: [52, 56, 68], material: MAT.Slate }));
  for (const [cx, cy, cz, col] of [[34, 4.5, 174, [185, 95, 255]], [42, 5.5, 176, [85, 225, 255]], [50, 4.2, 173, [255, 212, 72]]]) {
    items.push(partXml({ name: "NagaCrystal", pos: [cx, cy, cz], size: [2.6, 7.5, 2.6], color: col, material: MAT.Neon, rotZ: (cx % 2 === 0 ? 14 : -14), children: pointLightXml(col, 1.8, 22) }));
  }
  // ลานบอสพญาชาละวัน (เกาะหินกลางหนองน้ำ)
  items.push(partXml({ name: "ChalawanLair", pos: [28, 0.65, 214], size: [32, 1.3, 28], color: [68, 92, 66], material: MAT.Cobblestone, children: billboardXml("ลานบอสพญาชาละวัน", "บอสประจำด่าน 3", 9, [95, 235, 195], "ArenaSign", 9.0, 2.3, 55) }));
  // ทางไปด่าน 4
  items.push(buildNextZoneGate(4, 56, 185, 90, "ทางไปด่าน 4: หุบเขายักษ์", "ต้องใช้พลัง 100B+", [255, 145, 65], [128, 96, 62]));
  for (const [tx, tz] of [[-52, 152], [52, 145], [-50, 226], [52, 226]]) {
    items.push(buildTree(tx, tz, [74, 54, 34], [38, 122, 68], 14, 8));
  }

  // =========================================================================
  // ZONE 4: หุบเขายักษ์ & ป้อมปราการยักษ์ (X = 285) — กำแพงป้อมหิน + หอคอยหลังคาทอง + ยักษ์เฝ้าประตู + หีบสมบัติ + ลานบอสยักษ์วัดแจ้ง
  // =========================================================================
  items = z4;
  items.push(partXml({ name: "Zone4_Ground", pos: [185, -1, 0], size: [130, 2, 130], color: [118, 92, 66], material: MAT.Sand }));
  items.push(buildReturnPortal(4, 125, 16));
  // ป้อมปราการยักษ์ (กำแพงหิน + หอคอยหลังคาทอง 4 มุม + กระถางไฟ)
  items.push(partXml({ name: "FortWallBack", pos: [236, 9, 0], size: [8, 18, 108], color: [138, 116, 88], material: MAT.Cobblestone }));
  items.push(partXml({ name: "FortWallNorth", pos: [192, 8, -54], size: [96, 16, 8], color: [138, 116, 88], material: MAT.Cobblestone }));
  items.push(partXml({ name: "FortWallSouth", pos: [192, 8, 54], size: [96, 16, 8], color: [138, 116, 88], material: MAT.Cobblestone }));
  for (const [px, pz] of [[146, -48], [146, 48], [234, -48], [234, 48]]) {
    items.push(partXml({ name: "FortTower", pos: [px, 14, pz], size: [12, 28, 12], color: [148, 124, 92], material: MAT.Brick }));
    items.push(partXml({ name: "TowerGoldRoof", pos: [px, 30.2, pz], size: [14, 4.5, 14], color: [242, 194, 58], material: MAT.Metal }));
    items.push(partXml({ name: "TowerSpire", pos: [px, 34.5, pz], size: [2.2, 5.0, 2.2], color: [255, 215, 72], material: MAT.Neon, children: pointLightXml([255, 165, 65], 2.4, 34) }));
  }
  // รูปปั้นยักษ์เฝ้าประตูคู่ทางเข้าป้อม
  for (const sz of [-14, 14]) {
    items.push(
      modelXml(
        "GateYakshaStatue",
        partXml({ name: "Base", pos: [142, 1.5, sz], size: [6, 3, 6], color: [122, 102, 78], material: MAT.Cobblestone }) +
          partXml({ name: "Body", pos: [142, 7.5, sz], size: [4.2, 9.0, 3.2], color: [48, 118, 72], material: MAT.Slate }) +
          partXml({ name: "Crown", pos: [142, 14.5, sz], size: [2.4, 4.5, 2.4], color: [245, 202, 62], material: MAT.Metal })
      )
    );
  }
  // หีบสมบัติโบราณ + ลานบอสยักษ์วัดแจ้ง
  for (const [cx, cz] of [[195, 34], [208, 36], [195, -34]]) {
    items.push(partXml({ name: "TreasureChest", pos: [cx, 1.4, cz], size: [4.2, 2.8, 3.0], color: [142, 78, 36], material: MAT.Wood }));
    items.push(partXml({ name: "ChestGoldTrim", pos: [cx, 2.4, cz], size: [4.4, 0.5, 3.2], color: [255, 212, 65], material: MAT.Neon }));
  }
  items.push(partXml({ name: "YakshaBossArena", pos: [204, 0.7, 0], size: [42, 1.4, 42], color: [152, 128, 92], material: MAT.Cobblestone, children: billboardXml("ลานบอสยักษ์วัดแจ้ง", "บอสประจำด่าน 4", 11, [255, 195, 65], "ArenaSign", 9.5, 2.4, 55) }));
  // ทางไปด่าน 5 ป่าหิมพานต์
  items.push(buildNextZoneGate(5, 185, -50, 0, "ทางไปด่าน 5: ป่าหิมพานต์", "ต้องใช้พลัง 100T+", [255, 215, 65], [228, 178, 52]));

  // =========================================================================
  // ZONE 5: ป่าหิมพานต์ (X = 285, Z = -285) — เกาะเมฆสวรรค์ + สระอโนดาต + ปราสาททองคำ + ต้นชมพู/ทอง + ลานบอสพญาครุฑ
  // =========================================================================
  items = z5;
  items.push(partXml({ name: "Zone5_Ground", pos: [185, -1, -185], size: [136, 2, 136], color: [214, 182, 92], material: MAT.Cobblestone }));
  // หมู่เมฆสวรรค์ล้อมรอบเกาะหิมพานต์
  for (const [cx, cz, r] of [[124, -185, 22], [246, -185, 22], [185, -124, 22], [185, -246, 22], [134, -134, 18], [236, -134, 18], [134, -236, 18], [236, -236, 18]]) {
    items.push(partXml({ name: "HimavantaCloud", pos: [cx, -2.5, cz], size: [r, 7, r], color: [248, 244, 236], material: MAT.SmoothPlastic, shape: 0, transparency: 0.15, canCollide: false }));
  }
  // สระอโนดาตสีฟ้าคราม
  items.push(partXml({ name: "AnodardPool", pos: [160, -0.1, -170], size: [34, 0.4, 34], color: [88, 225, 245], material: MAT.Neon, transparency: 0.35, canCollide: false }));
  // ปราสาททองคำหิมพานต์ (มุมตะวันตกเฉียงเหนือของโซน 5)
  items.push(buildThaiSala("HimavantaGoldenPalace", 146, 0, -218, 1.15, [225, 172, 42], "ปราสาททองคำหิมพานต์", "ดินแดนเทพสัตว์ในตำนาน"));
  // ลานบอสพญาครุฑ & พญานาค (แท่นทองคำวงกลมเรืองแสง)
  items.push(partXml({ name: "Zone5_MagicCore", pos: [198, 0.4, -196], size: [44, 0.8, 44], color: [255, 212, 72], material: MAT.Neon, transparency: 0.32, canCollide: false, children: billboardXml("ลานบอสพญาครุฑ & พญานาค", "บอสใหญ่ End-Game!", 12, [255, 228, 95], "ArenaSign", 10.5, 2.6, 60) }));
  items.push(buildReturnPortal(5, 135, -128));
  // ต้นชมพูหิมพานต์ & ต้นไม้ทองคำ
  for (const [tx, tz, leafCol] of [
    [136, -148, [255, 138, 182]],
    [232, -144, [255, 198, 72]],
    [136, -232, [255, 138, 182]],
    [232, -232, [255, 198, 72]],
    [238, -188, [255, 152, 190]],
  ]) {
    items.push(buildTree(tx, tz, [205, 162, 62], leafCol, 17, 10));
  }

  const allZones = [
    shiftXmlCoords(z1.join("\n"), 0, -100),
    shiftXmlCoords(z2.join("\n"), -100, 0),
    shiftXmlCoords(z3.join("\n"), 0, 100),
    shiftXmlCoords(z4.join("\n"), 100, 0),
    shiftXmlCoords(z5.join("\n"), 100, -100),
  ];
  return folderXml("MonsterZones", allZones.join("\n"));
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
      <token name="Technology">4</token>
      <float name="ClockTime">20.6</float>
      <float name="Brightness">1.8</float>
      <float name="EnvironmentDiffuseScale">0.65</float>
      <float name="EnvironmentSpecularScale">0.85</float>
      <Color3 name="Ambient"><R>0.18</R><G>0.18</G><B>0.26</B></Color3>
      <Color3 name="OutdoorAmbient"><R>0.22</R><G>0.24</G><B>0.36</B></Color3>
      <Color3 name="FogColor"><R>0.07</R><G>0.08</G><B>0.15</B></Color3>
      <float name="FogStart">190</float>
      <float name="FogEnd">720</float>
      <bool name="GlobalShadows">true</bool>
    </Properties>
    <Item class="Sky" referent="${nextRef()}">
      <Properties>
        <string name="Name">ThaiNightSky</string>
        <bool name="CelestialBodiesShown">true</bool>
        <int name="StarCount">4000</int>
        <float name="MoonAngularSize">16</float>
      </Properties>
    </Item>
    <Item class="Atmosphere" referent="${nextRef()}">
      <Properties>
        <string name="Name">NightAtmosphere</string>
        <float name="Density">0.22</float>
        <float name="Offset">0.2</float>
        <Color3 name="Color"><R>0.15</R><G>0.17</G><B>0.28</B></Color3>
        <Color3 name="Decay"><R>0.08</R><G>0.09</G><B>0.16</B></Color3>
        <float name="Glare">0.1</float>
        <float name="Haze">1.0</float>
      </Properties>
    </Item>
    <Item class="BloomEffect" referent="${nextRef()}">
      <Properties>
        <string name="Name">LanternBloom</string>
        <bool name="Enabled">true</bool>
        <float name="Intensity">0.36</float>
        <float name="Size">22</float>
        <float name="Threshold">1.25</float>
      </Properties>
    </Item>
    <Item class="ColorCorrectionEffect" referent="${nextRef()}">
      <Properties>
        <string name="Name">RealisticTone</string>
        <bool name="Enabled">true</bool>
        <float name="Brightness">0.03</float>
        <float name="Contrast">0.12</float>
        <float name="Saturation">0.12</float>
      </Properties>
    </Item>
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
