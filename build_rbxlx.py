# build_rbxlx.py
# ตัวสร้างไฟล์แมพ Roblox Studio (.rbxlx) แนวไทยบรรยากาศกลางคืน (Python 3 mirror ของ build_rbxlx.js)

import math
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent
ref_counter = 1


def next_ref() -> str:
    global ref_counter
    r = f"RBX{ref_counter}"
    ref_counter += 1
    return r


def escape_xml(val) -> str:
    return (
        str(val)
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace('"', "&quot;")
        .replace("'", "&apos;")
    )


def color3uint8(r: int, g: int, b: int) -> int:
    return ((255 << 24) | ((r & 255) << 16) | ((g & 255) << 8) | (b & 255)) & 0xFFFFFFFF


MAT = {
    "Plastic": 256,
    "SmoothPlastic": 272,
    "Neon": 288,
    "Wood": 512,
    "WoodPlanks": 528,
    "Slate": 816,
    "Concrete": 832,
    "Metal": 1088,
    "Grass": 1280,
    "Sand": 1296,
    "Brick": 1312,
    "Granite": 832,
    "Cobblestone": 1536,
    "Water": 1568,
}


def cframe_xml(x, y, z, rot_y_deg=0, rot_x_deg=0, rot_z_deg=0) -> str:
    ry = math.radians(rot_y_deg)
    rx = math.radians(rot_x_deg)
    rz = math.radians(rot_z_deg)
    cy, sy = math.cos(ry), math.sin(ry)
    cx, sx = math.cos(rx), math.sin(rx)
    cz, sz = math.cos(rz), math.sin(rz)

    r00 = cy * cz + sy * sx * sz
    r01 = -cy * sz + sy * sx * cz
    r02 = sy * cx
    r10 = cx * sz
    r11 = cx * cz
    r12 = -sx
    r20 = -sy * cz + cy * sx * sz
    r21 = sy * sz + cy * sx * cz
    r22 = cy * cx

    return (
        f'<CoordinateFrame name="CFrame">\n'
        f"    <X>{x:.4f}</X><Y>{y:.4f}</Y><Z>{z:.4f}</Z>\n"
        f"    <R00>{r00:.6f}</R00><R01>{r01:.6f}</R01><R02>{r02:.6f}</R02>\n"
        f"    <R10>{r10:.6f}</R10><R11>{r11:.6f}</R11><R12>{r12:.6f}</R12>\n"
        f"    <R20>{r20:.6f}</R20><R21>{r21:.6f}</R21><R22>{r22:.6f}</R22>\n"
        f"  </CoordinateFrame>"
    )


def local_to_world(cx, cy, cz, yaw_deg, lx, ly, lz):
    rad = math.radians(yaw_deg)
    c, s = math.cos(rad), math.sin(rad)
    return [cx + lx * c + lz * s, cy + ly, cz - lx * s + lz * c]


def part_xml(
    name="Part",
    pos=(0, 0, 0),
    size=(4, 1, 4),
    color=(180, 180, 180),
    material=MAT["SmoothPlastic"],
    rot_y=0,
    rot_x=0,
    rot_z=0,
    transparency=0,
    can_collide=True,
    shape=1,
    children="",
    class_name="Part",
) -> str:
    shape_tag = f'<token name="shape">{shape}</token>' if class_name == "Part" else ""
    return (
        f'<Item class="{class_name}" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">{escape_xml(name)}</string>\n'
        f'      <bool name="Anchored">true</bool>\n'
        f'      <bool name="CanCollide">{"true" if can_collide else "false"}</bool>\n'
        f"      {cframe_xml(pos[0], pos[1], pos[2], rot_y, rot_x, rot_z)}\n"
        f'      <Vector3 name="size"><X>{size[0]}</X><Y>{size[1]}</Y><Z>{size[2]}</Z></Vector3>\n'
        f'      <Color3uint8 name="Color3uint8">{color3uint8(color[0], color[1], color[2])}</Color3uint8>\n'
        f'      <token name="Material">{material}</token>\n'
        f'      <float name="Transparency">{transparency}</float>\n'
        f'      <token name="TopSurface">0</token>\n'
        f'      <token name="BottomSurface">0</token>\n'
        f"      {shape_tag}\n"
        f"    </Properties>\n"
        f"    {children}\n"
        f"  </Item>"
    )


def point_light_xml(color=(255, 200, 110), brightness=2.2, light_range=28) -> str:
    return (
        f'<Item class="PointLight" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">PointLight</string>\n'
        f'      <Color3 name="Color"><R>{color[0]/255:.3f}</R><G>{color[1]/255:.3f}</G><B>{color[2]/255:.3f}</B></Color3>\n'
        f'      <float name="Brightness">{brightness}</float>\n'
        f'      <float name="Range">{light_range}</float>\n'
        f"    </Properties>\n"
        f"  </Item>"
    )


def firefly_emitter_xml(rate=10) -> str:
    return (
        f'<Item class="ParticleEmitter" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">Fireflies</string>\n'
        f'      <ColorSequence name="Color">0 1 0.92 0.45 0 1 0.62 1 0.45 0 </ColorSequence>\n'
        f'      <NumberSequence name="Size">0 0.25 0 0.5 0.38 0 1 0 0 </NumberSequence>\n'
        f'      <NumberSequence name="Transparency">0 1 0 0.25 0.1 0 0.75 0.1 0 1 1 0 </NumberSequence>\n'
        f'      <NumberRange name="Lifetime">3 6 </NumberRange>\n'
        f'      <float name="Rate">{rate}</float>\n'
        f'      <NumberRange name="Speed">0.5 1.8 </NumberRange>\n'
        f'      <Vector2 name="SpreadAngle"><X>180</X><Y>180</Y></Vector2>\n'
        f'      <float name="LightEmission">1</float>\n'
        f'      <float name="LightInfluence">0</float>\n'
        f"    </Properties>\n"
        f"  </Item>"
    )


def prompt_xml(name, action_text, object_text, max_dist=14) -> str:
    return (
        f'<Item class="ProximityPrompt" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">{escape_xml(name)}</string>\n'
        f'      <string name="ActionText">{escape_xml(action_text)}</string>\n'
        f'      <string name="ObjectText">{escape_xml(object_text)}</string>\n'
        f'      <float name="MaxActivationDistance">{max_dist}</float>\n'
        f'      <float name="HoldDuration">0</float>\n'
        f'      <bool name="RequiresLineOfSight">false</bool>\n'
        f"    </Properties>\n"
        f"  </Item>"
    )


def billboard_xml(
    title_text,
    sub_text="",
    offset_y=5,
    title_color=(255, 225, 110),
    name="SignBillboard",
    studs_w=9.0,
    studs_h=2.5,
    max_dist=60,
) -> str:
    sub_xml = ""
    if sub_text:
        sub_xml = (
            f'<Item class="TextLabel" referent="{next_ref()}">\n'
            f"        <Properties>\n"
            f'          <string name="Name">Sub</string>\n'
            f'          <float name="BackgroundTransparency">1</float>\n'
            f'          <UDim2 name="Position"><XS>0.04</XS><XO>0</XO><YS>0.56</YS><YO>0</YO></UDim2>\n'
            f'          <UDim2 name="Size"><XS>0.92</XS><XO>0</XO><YS>0.38</YS><YO>0</YO></UDim2>\n'
            f'          <string name="Text">{escape_xml(sub_text)}</string>\n'
            f'          <Color3 name="TextColor3"><R>0.96</R><G>0.96</G><B>1</B></Color3>\n'
            f'          <float name="TextStrokeTransparency">0.4</float>\n'
            f'          <bool name="TextScaled">true</bool>\n'
            f'          <token name="Font">39</token>\n'
            f"        </Properties>\n"
            f"      </Item>"
        )
    return (
        f'<Item class="BillboardGui" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">{escape_xml(name)}</string>\n'
        f'      <bool name="AlwaysOnTop">false</bool>\n'
        f'      <float name="MaxDistance">{max_dist}</float>\n'
        f'      <UDim2 name="Size"><XS>{studs_w}</XS><XO>0</XO><YS>{studs_h}</YS><YO>0</YO></UDim2>\n'
        f'      <Vector3 name="StudsOffset"><X>0</X><Y>{offset_y}</Y><Z>0</Z></Vector3>\n'
        f"    </Properties>\n"
        f'    <Item class="Frame" referent="{next_ref()}">\n'
        f"      <Properties>\n"
        f'        <string name="Name">Card</string>\n'
        f'        <Color3 name="BackgroundColor3"><R>0.08</R><G>0.07</G><B>0.12</B></Color3>\n'
        f'        <float name="BackgroundTransparency">0.28</float>\n'
        f'        <UDim2 name="Size"><XS>1</XS><XO>0</XO><YS>1</YS><YO>0</YO></UDim2>\n'
        f"      </Properties>\n"
        f'      <Item class="UICorner" referent="{next_ref()}">\n'
        f'        <Properties><UDim name="CornerRadius"><S>0</S><O>8</O></UDim></Properties>\n'
        f"      </Item>\n"
        f'      <Item class="TextLabel" referent="{next_ref()}">\n'
        f"        <Properties>\n"
        f'          <string name="Name">Title</string>\n'
        f'          <float name="BackgroundTransparency">1</float>\n'
        f'          <UDim2 name="Position"><XS>0.04</XS><XO>0</XO><YS>0.06</YS><YO>0</YO></UDim2>\n'
        f'          <UDim2 name="Size"><XS>0.92</XS><XO>0</XO><YS>0.50</YS><YO>0</YO></UDim2>\n'
        f'          <string name="Text">{escape_xml(title_text)}</string>\n'
        f'          <Color3 name="TextColor3"><R>{title_color[0]/255:.3f}</R><G>{title_color[1]/255:.3f}</G><B>{title_color[2]/255:.3f}</B></Color3>\n'
        f'          <float name="TextStrokeTransparency">0.35</float>\n'
        f'          <bool name="TextScaled">true</bool>\n'
        f'          <token name="Font">4</token>\n'
        f"        </Properties>\n"
        f"      </Item>\n"
        f"      {sub_xml}\n"
        f"    </Item>\n"
        f"  </Item>"
    )


def model_xml(name, children) -> str:
    return (
        f'<Item class="Model" referent="{next_ref()}">\n'
        f'    <Properties><string name="Name">{escape_xml(name)}</string></Properties>\n'
        f"    {children}\n"
        f"  </Item>"
    )


def folder_xml(name, children) -> str:
    return (
        f'<Item class="Folder" referent="{next_ref()}">\n'
        f'    <Properties><string name="Name">{escape_xml(name)}</string></Properties>\n'
        f"    {children}\n"
        f"  </Item>"
    )


def build_street_lantern(cx, cz, height=10, light_color=(255, 195, 95)) -> str:
    return model_xml(
        "ThaiLanternPost",
        "\n".join(
            [
                part_xml(name="Base", pos=(cx, 0.5, cz), size=(2.2, 1.0, 2.2), color=(72, 64, 62), material=MAT["Cobblestone"]),
                part_xml(name="Post", pos=(cx, height * 0.5, cz), size=(0.65, height, 0.65), color=(86, 46, 26), material=MAT["Wood"]),
                part_xml(name="CrossArm", pos=(cx, height - 0.6, cz), size=(2.2, 0.35, 0.35), color=(232, 185, 62), material=MAT["Metal"]),
                part_xml(name="Cap", pos=(cx, height + 0.5, cz), size=(2.0, 0.45, 2.0), color=(148, 32, 32), material=MAT["Slate"]),
                part_xml(
                    name="LanternGlow",
                    pos=(cx, height - 1.35, cz),
                    size=(1.3, 1.6, 1.3),
                    color=light_color,
                    material=MAT["Neon"],
                    can_collide=False,
                    children=point_light_xml(light_color, 2.2, 34),
                ),
            ]
        ),
    )


def build_thai_house(name, cx, cz, rot_y=0, scale=1.0) -> str:
    parts = []
    s = scale

    def add_local(lx, ly, lz, l_rot_x=0, l_rot_y=0, l_rot_z=0, **opts):
        pos = local_to_world(cx, 0, cz, rot_y, lx * s, ly * s, lz * s)
        opts["size"] = tuple(v * s for v in opts["size"])
        parts.append(
            part_xml(
                pos=pos,
                rot_y=rot_y + l_rot_y,
                rot_x=l_rot_x,
                rot_z=l_rot_z,
                **opts,
            )
        )

    for px in (-8.5, -3.0, 3.0, 8.5):
        for pz in (-5.5, 4.5):
            add_local(px, 3.1, pz, name="StiltPillar", size=(1.1, 6.2, 1.1), color=(76, 42, 24), material=MAT["Wood"])
            add_local(px, 0.35, pz, name="PillarFoot", size=(1.7, 0.7, 1.7), color=(96, 92, 90), material=MAT["Cobblestone"])

    add_local(0, 5.8, 4.5, name="BeamFront", size=(18.5, 0.7, 0.8), color=(68, 36, 20), material=MAT["Wood"])
    add_local(0, 5.8, -5.5, name="BeamBack", size=(18.5, 0.7, 0.8), color=(68, 36, 20), material=MAT["Wood"])

    add_local(0, 6.4, -0.5, name="MainFloor", size=(19.5, 0.65, 11.5), color=(112, 66, 36), material=MAT["WoodPlanks"])
    add_local(0, 6.35, 7.6, name="VerandaFloor", size=(18.5, 0.55, 5.2), color=(124, 74, 40), material=MAT["WoodPlanks"])

    for vx in (-8.2, 8.2):
        add_local(vx, 3.05, 9.5, name="VerandaStilt", size=(0.95, 6.1, 0.95), color=(76, 42, 24), material=MAT["Wood"])

    add_local(-5.8, 8.6, 10.0, name="RailLeft", size=(6.4, 0.35, 0.35), color=(94, 52, 28), material=MAT["Wood"])
    add_local(5.8, 8.6, 10.0, name="RailRight", size=(6.4, 0.35, 0.35), color=(94, 52, 28), material=MAT["Wood"])
    add_local(-9.0, 8.6, 7.6, name="RailSideL", size=(0.35, 0.35, 5.0), color=(94, 52, 28), material=MAT["Wood"])
    add_local(9.0, 8.6, 7.6, name="RailSideR", size=(0.35, 0.35, 5.0), color=(94, 52, 28), material=MAT["Wood"])

    for i in range(5):
        add_local(0, 1.1 + i * 1.1, 14.2 - i * 0.95, name=f"Stair_{i+1}", size=(4.6, 0.45, 1.3), color=(118, 70, 38), material=MAT["WoodPlanks"])
    for sx in (-2.4, 2.4):
        add_local(sx, 4.6, 12.2, 42, 0, 0, name="StairRail", size=(0.35, 0.45, 6.8), color=(88, 48, 26), material=MAT["Wood"])

    add_local(0, 10.5, -0.5, name="HouseBody", size=(17.4, 7.6, 10.2), color=(96, 52, 28), material=MAT["Wood"])
    add_local(0, 9.6, -0.5, name="WallTrimMid", size=(17.8, 0.45, 10.6), color=(64, 34, 18), material=MAT["Wood"])
    add_local(0, 14.3, -0.5, name="WallTrimTop", size=(18.0, 0.55, 10.8), color=(224, 178, 56), material=MAT["Metal"])

    add_local(0, 9.5, 4.65, name="DoorFrame", size=(3.6, 5.6, 0.45), color=(62, 32, 16), material=MAT["Wood"])
    add_local(
        0,
        9.5,
        4.72,
        name="DoorGlow",
        size=(2.7, 4.8, 0.25),
        color=(255, 198, 96),
        material=MAT["Neon"],
        children=point_light_xml((255, 190, 95), 1.6, 26),
    )

    for wx in (-5.2, 5.2):
        add_local(wx, 10.8, 4.65, name="WinFrameF", size=(2.8, 3.2, 0.45), color=(62, 32, 16), material=MAT["Wood"])
        add_local(wx, 10.8, 4.74, name="WinGlowF", size=(2.1, 2.5, 0.25), color=(255, 204, 102), material=MAT["Neon"])
        add_local(wx, 10.8, -5.65, name="WinFrameB", size=(2.8, 3.2, 0.45), color=(62, 32, 16), material=MAT["Wood"])
        add_local(wx, 10.8, -5.74, name="WinGlowB", size=(2.1, 2.5, 0.25), color=(255, 196, 92), material=MAT["Neon"])
    for sx in (-1, 1):
        add_local(sx * 8.75, 10.8, -0.5, name="WinFrameS", size=(0.45, 3.2, 2.8), color=(62, 32, 16), material=MAT["Wood"])
        add_local(sx * 8.84, 10.8, -0.5, name="WinGlowS", size=(0.25, 2.5, 2.1), color=(255, 204, 102), material=MAT["Neon"])

    add_local(0, 17.6, 3.2, 42, 0, 0, name="RoofSlopeFront", size=(22.4, 0.75, 10.6), color=(138, 34, 30), material=MAT["Slate"])
    add_local(0, 17.6, -4.2, -42, 0, 0, name="RoofSlopeBack", size=(22.4, 0.75, 10.6), color=(138, 34, 30), material=MAT["Slate"])
    add_local(0, 21.1, -0.5, name="RoofRidge", size=(23.2, 0.9, 1.1), color=(242, 194, 58), material=MAT["Metal"])
    add_local(-8.9, 17.2, -0.5, name="GableLeft", size=(0.6, 6.2, 8.8), color=(84, 44, 24), material=MAT["Wood"])
    add_local(8.9, 17.2, -0.5, name="GableRight", size=(0.6, 6.2, 8.8), color=(84, 44, 24), material=MAT["Wood"])

    for gx in (-11.3, 11.3):
        add_local(gx, 22.4, -0.5, 0, 0, 18 if gx < 0 else -18, name="ChofaLeft", size=(0.55, 3.8, 0.55), color=(255, 212, 68), material=MAT["Neon"])
        add_local(gx, 17.7, 3.2, 42, 0, 0, name="BargeboardF", size=(0.5, 0.7, 11.0), color=(242, 194, 58), material=MAT["Metal"])
        add_local(gx, 17.7, -4.2, -42, 0, 0, name="BargeboardB", size=(0.5, 0.7, 11.0), color=(242, 194, 58), material=MAT["Metal"])

    for lx in (-6.8, 6.8):
        add_local(
            lx,
            12.8,
            7.4,
            name="EaveLantern",
            size=(1.1, 1.5, 1.1),
            color=(255, 185, 85),
            material=MAT["Neon"],
            can_collide=False,
            children=point_light_xml((255, 185, 85), 1.8, 28),
        )

    return model_xml(name, "\n".join(parts))


def build_thai_sala(name, cx, cy, cz, scale=1.0, roof_color=(148, 30, 30), sign_title="", sign_sub="") -> str:
    parts = [
        part_xml(name="Platform", pos=(cx, cy + 0.75 * scale, cz), size=(18 * scale, 1.5 * scale, 18 * scale), color=(162, 148, 128), material=MAT["Cobblestone"]),
        part_xml(name="Floor", pos=(cx, cy + 1.65 * scale, cz), size=(16 * scale, 0.35 * scale, 16 * scale), color=(110, 64, 36), material=MAT["WoodPlanks"]),
    ]
    off = 6.8 * scale
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(part_xml(name="Pillar", pos=(cx + sx * off, cy + 7.2 * scale, cz + sz * off), size=(1.2 * scale, 11 * scale, 1.2 * scale), color=(104, 48, 28), material=MAT["Wood"]))
            parts.append(part_xml(name="PillarGoldCap", pos=(cx + sx * off, cy + 12.6 * scale, cz + sz * off), size=(1.65 * scale, 0.75 * scale, 1.65 * scale), color=(242, 196, 58), material=MAT["Metal"]))
            parts.append(
                part_xml(
                    name="CornerLantern",
                    pos=(cx + sx * (off + 1.2 * scale), cy + 11.4 * scale, cz + sz * (off + 1.2 * scale)),
                    size=(0.95 * scale, 1.35 * scale, 0.95 * scale),
                    color=(255, 195, 92),
                    material=MAT["Neon"],
                    can_collide=False,
                    children=point_light_xml((255, 195, 100), 2.0, 36) if (sx == 1 and sz == 1) else "",
                )
            )
    parts.append(part_xml(name="RoofLower", pos=(cx, cy + 13.5 * scale, cz), size=(21.5 * scale, 1.25 * scale, 21.5 * scale), color=roof_color, material=MAT["Slate"]))
    parts.append(part_xml(name="RoofTrim1", pos=(cx, cy + 14.35 * scale, cz), size=(19 * scale, 0.6 * scale, 19 * scale), color=(242, 196, 58), material=MAT["Metal"]))
    parts.append(part_xml(name="RoofUpper", pos=(cx, cy + 16.1 * scale, cz), size=(14.2 * scale, 2.9 * scale, 14.2 * scale), color=roof_color, material=MAT["Slate"]))
    parts.append(
        part_xml(
            name="ThaiSpire",
            pos=(cx, cy + 19.6 * scale, cz),
            size=(2.2 * scale, 4.8 * scale, 2.2 * scale),
            color=(255, 215, 65),
            material=MAT["Neon"],
            children=point_light_xml((255, 215, 120), 2.8, 48) + (billboard_xml(sign_title, sign_sub, 4.8) if sign_title else ""),
        )
    )
    return model_xml(name, "\n".join(parts))


def build_lotus_pond(name, cx, cz, width=18, depth=14) -> str:
    parts = [
        part_xml(name="PondRim", pos=(cx, 0.2, cz), size=(width + 2, 0.6, depth + 2), color=(112, 104, 96), material=MAT["Cobblestone"]),
        part_xml(
            name="PondWater",
            pos=(cx, 0.35, cz),
            size=(width, 0.45, depth),
            color=(24, 62, 92),
            material=MAT["SmoothPlastic"],
            transparency=0.25,
            can_collide=False,
            children=firefly_emitter_xml(12),
        ),
    ]
    lotuses = [
        (-4.2, -2.5, (255, 130, 195)),
        (3.8, -2.2, (255, 210, 95)),
        (-1.2, 2.6, (255, 145, 205)),
        (4.6, 2.8, (255, 130, 195)),
        (-5.0, 1.8, (255, 210, 95)),
    ]
    for idx, (ox, oz, col) in enumerate(lotuses):
        parts.append(part_xml(name=f"LilyPad_{idx+1}", pos=(cx + ox, 0.62, cz + oz), size=(2.4, 0.14, 2.4), color=(38, 118, 56), material=MAT["Grass"], can_collide=False))
        parts.append(
            part_xml(
                name=f"LotusFlower_{idx+1}",
                pos=(cx + ox, 0.92, cz + oz),
                size=(0.95, 0.75, 0.95),
                color=col,
                material=MAT["Neon"],
                shape=0,
                can_collide=False,
                children=point_light_xml(col, 1.5, 22) if idx == 1 else "",
            )
        )
    return model_xml(name, "\n".join(parts))


def build_warp_portal(zone_id, cx, cz, title, sub_text, portal_color) -> str:
    parts = [
        part_xml(name="PortalBase", pos=(cx, 0.4, cz), size=(14, 0.8, 6.5), color=(76, 70, 82), material=MAT["Cobblestone"]),
        part_xml(name="PortalFloorRune", pos=(cx, 0.85, cz), size=(10.5, 0.15, 4.2), color=portal_color, material=MAT["Neon"], can_collide=False),
    ]
    for sx in (-5.8, 5.8):
        parts.append(part_xml(name="ArchPillar", pos=(cx + sx, 6.5, cz), size=(1.8, 12.2, 1.8), color=(132, 34, 34), material=MAT["Brick"]))
        parts.append(part_xml(name="ArchGoldCap", pos=(cx + sx, 13.0, cz), size=(2.4, 1.1, 2.4), color=(242, 196, 58), material=MAT["Metal"]))
    parts.append(part_xml(name="ArchBeam", pos=(cx, 13.2, cz), size=(15.0, 1.8, 2.6), color=(118, 28, 28), material=MAT["Wood"]))
    parts.append(part_xml(name="ArchRoof", pos=(cx, 14.8, cz), size=(16.5, 1.2, 3.6), color=(242, 196, 58), material=MAT["Metal"]))
    parts.append(part_xml(name="ArchSpire", pos=(cx, 16.6, cz), size=(1.4, 2.6, 1.4), color=(255, 215, 72), material=MAT["Neon"]))
    parts.append(
        part_xml(
            name="PortalCore",
            pos=(cx, 6.8, cz),
            size=(9.4, 11.4, 1.1),
            color=portal_color,
            material=MAT["Neon"],
            transparency=0.28,
            can_collide=False,
            children=point_light_xml(portal_color, 2.6, 30)
            + prompt_xml(f"WarpPortalPrompt_{zone_id}", f"วาร์ปไปด่าน {zone_id}", title, 12)
            + billboard_xml(title, sub_text, 6.4, portal_color, "PortalSign", 10.5, 2.8, 65),
        )
    )
    return model_xml(f"Portal_Zone{zone_id}", "\n".join(parts))


def build_return_portal(zone_id, cx, cz) -> str:
    return model_xml(
        f"ReturnHub_Zone{zone_id}",
        "\n".join(
            [
                part_xml(name="Base", pos=(cx, 0.4, cz), size=(7, 0.8, 7), color=(88, 76, 62), material=MAT["Cobblestone"]),
                part_xml(
                    name="ReturnCore",
                    pos=(cx, 4.4, cz),
                    size=(4.8, 7.2, 1.0),
                    color=(255, 212, 85),
                    material=MAT["Neon"],
                    transparency=0.3,
                    can_collide=False,
                    children=point_light_xml((255, 212, 95), 2.0, 24)
                    + prompt_xml("ReturnHubPrompt", "วาร์ปกลับลานกลางหมู่บ้าน", "ประตูกลับหมู่บ้านไทย", 12)
                    + billboard_xml("กลับลานกลางหมู่บ้าน", "เดินเข้าหรือกด [E]", 4.6, (255, 224, 110)),
                ),
            ]
        ),
    )


def build_tree(cx, cz, trunk_color, leaf_color, height=14, radius=6) -> str:
    return model_xml(
        "Tree",
        part_xml(name="Trunk", pos=(cx, height * 0.5, cz), size=(1.6, height, 1.6), color=trunk_color, material=MAT["Wood"])
        + part_xml(name="Leaves", pos=(cx, height + radius * 0.3, cz), size=(radius, radius, radius), color=leaf_color, material=MAT["Grass"], shape=0),
    )


def build_training_dummies() -> str:
    dummies = [
        (1, "straw", "หุ่นฟางพันเชือก (ขั้น 1)", "พลัง 0+ | +5 พลัง/ครั้ง", -26, (212, 178, 92), (138, 92, 46), (185, 42, 42), MAT["WoodPlanks"], MAT["Wood"], False, None),
        (2, "banana", "ต้นกล้วยซ้อม (ขั้น 2)", "พลัง 120+ | +22 พลัง/ครั้ง", -13, (92, 168, 64), (214, 194, 145), (64, 142, 52), MAT["Grass"], MAT["WoodPlanks"], False, None),
        (3, "straw", "หุ่นไม้สักมัดสายสิญจน์ (ขั้น 3)", "พลัง 800+ | +95 พลัง/ครั้ง", 0, (122, 68, 36), (242, 238, 224), (235, 190, 62), MAT["Wood"], MAT["SmoothPlastic"], False, None),
        (4, "stele", "ศิลาอักขระ (ขั้น 4)", "พลัง 4.5K+ | +420 พลัง/ครั้ง", 13, (82, 86, 98), (255, 212, 72), (255, 220, 88), MAT["Slate"], MAT["Neon"], True, (255, 212, 78)),
        (5, "stele", "ศิลาทองคำ / เหล็กไหล (ขั้น 5)", "พลัง 25K+ | +2.2K พลัง/ครั้ง", 26, (212, 162, 46), (255, 232, 105), (255, 115, 45), MAT["Metal"], MAT["Neon"], True, (255, 215, 70)),
    ]
    items = []
    for tier, style, name, sub, z, body_col, rope_col, band_col, mat, rope_mat, glow, glow_col in dummies:
        x = 38
        parts = []
        torso_children = (
            billboard_xml(name, sub, 6.2 if style == "banana" else 4.2, glow_col if glow else (255, 235, 140), "SignBillboard", 6.2, 1.85, 32)
            + prompt_xml(f"AutoTrainDummyPrompt_{tier}", "ออโต้ฟันหุ่นนี้ (กดซ้ำเพื่อหยุด)", name, 14)
            + (point_light_xml(glow_col, 2.0, 18) if glow else "")
        )
        if style == "banana":
            parts.append(part_xml(name="Pedestal", pos=(x, 0.55, z), size=(6.0, 1.1, 6.0), color=(92, 68, 44), material=MAT["Grass"]))
            parts.append(part_xml(name="Torso", pos=(x, 4.4, z), size=(6.8, 1.75, 1.75), color=body_col, material=MAT["Grass"], shape=2, rot_z=90, children=torso_children))
            for i in range(4):
                parts.append(part_xml(name=f"RopeCoil_{i+1}", pos=(x, 2.6 + i * 0.9, z), size=(0.2, 1.9, 1.9), color=rope_col, material=rope_mat, shape=2, rot_z=90))
            for i in range(6):
                yaw = i * 60
                rad = math.radians(yaw)
                lx = x + math.sin(rad) * 2.4
                lz = z + math.cos(rad) * 2.4
                parts.append(part_xml(name=f"BananaLeaf_{i+1}", pos=(lx, 8.2, lz), size=(1.6, 0.16, 4.6), color=(68, 152, 54) if i % 2 == 0 else (86, 174, 62), material=MAT["Grass"], rot_y=yaw, rot_x=-24))
        elif style == "stele":
            parts.append(part_xml(name="Pedestal", pos=(x, 0.65, z), size=(6.4, 1.3, 6.4), color=(66, 68, 76), material=MAT["Cobblestone"]))
            parts.append(part_xml(name="Torso", pos=(x, 4.8, z), size=(2.3, 7.2, 3.2), color=body_col, material=mat, children=torso_children))
            parts.append(part_xml(name="SteleTop", pos=(x, 8.85, z), size=(1.85, 1.2, 2.5), color=body_col, material=mat))
            for i in range(4):
                ry = 2.8 + i * 1.45
                parts.append(part_xml(name=f"RuneGlyph_{i+1}", pos=(x - 1.18, ry, z), size=(0.12, 0.65, 1.25 - i * 0.12), color=rope_col, material=MAT["Neon"]))
                parts.append(part_xml(name=f"RuneGlyphBack_{i+1}", pos=(x + 1.18, ry, z), size=(0.12, 0.65, 1.25 - i * 0.12), color=rope_col, material=MAT["Neon"]))
            parts.append(part_xml(name="SteleCrown", pos=(x, 9.7, z), size=(0.9, 0.9, 0.9), color=band_col, material=MAT["Neon"], shape=0))
        else:
            parts.append(part_xml(name="Pedestal", pos=(x, 0.55, z), size=(6.4, 1.1, 6.4), color=(86, 54, 32), material=MAT["Wood"]))
            parts.append(part_xml(name="PedestalTrim", pos=(x, 1.25, z), size=(4.8, 0.45, 4.8), color=(112, 72, 42), material=MAT["WoodPlanks"]))
            parts.append(part_xml(name="Post", pos=(x, 2.7, z), size=(2.6, 0.95, 0.95), color=(78, 48, 28), material=MAT["Wood"], shape=2, rot_z=90))
            parts.append(part_xml(name="Torso", pos=(x, 5.2, z), size=(3.9, 2.35, 2.35), color=body_col, material=mat, shape=2, rot_z=90, children=torso_children))
            parts.append(part_xml(name="Arms", pos=(x, 5.8, z), size=(5.4, 0.78, 0.78), color=body_col, material=mat, shape=2, rot_y=90))
            parts.append(part_xml(name="NeckRope", pos=(x, 7.25, z), size=(0.38, 1.55, 1.55), color=rope_col, material=rope_mat, shape=2, rot_z=90))
            parts.append(part_xml(name="Head", pos=(x, 8.2, z), size=(1.85, 1.85, 1.85), color=body_col, material=mat, shape=0))
            parts.append(part_xml(name="Headband", pos=(x, 8.55, z), size=(0.35, 1.95, 1.95), color=band_col, material=MAT["SmoothPlastic"], shape=2, rot_z=90))
            parts.append(part_xml(name="StrawTopTuft", pos=(x, 9.45, z), size=(1.35, 0.95, 1.35), color=body_col, material=mat))
            for s in (-1, 1):
                parts.append(part_xml(name="StrawArmTuft", pos=(x, 5.8, z + s * 2.95), size=(1.1, 1.1, 0.8), color=body_col, material=mat))
            for i in range(5):
                parts.append(part_xml(name=f"RopeCoil_{i+1}", pos=(x, 3.7 + i * 0.75, z), size=(0.24, 2.52, 2.52), color=rope_col, material=rope_mat, shape=2, rot_z=90))
            for ang in (-42, 42):
                parts.append(part_xml(name="ChestCrossRope", pos=(x, 5.3, z), size=(2.58, 0.22, 3.6), color=rope_col, material=rope_mat, rot_x=ang))
            for oz in (-2.0, -1.5, 1.5, 2.0):
                parts.append(part_xml(name="ArmRope", pos=(x, 5.8, z + oz), size=(0.24, 0.96, 0.96), color=rope_col, material=rope_mat, shape=2, rot_y=90))
        items.append(model_xml(f"Dummy_{tier}", "\n".join(parts)))
    return folder_xml("TrainingDummies", "\n".join(items))


def build_perimeter_wall() -> str:
    parts = []
    R = 84
    parts.append(part_xml(name="WallNorth", pos=(0, 2.2, -R), size=(R * 2, 4.4, 2.2), color=(198, 188, 170), material=MAT["Concrete"]))
    parts.append(part_xml(name="WallSouth", pos=(0, 2.2, R), size=(R * 2, 4.4, 2.2), color=(198, 188, 170), material=MAT["Concrete"]))
    parts.append(part_xml(name="WallWest", pos=(-R, 2.2, 0), size=(2.2, 4.4, R * 2), color=(198, 188, 170), material=MAT["Concrete"]))
    parts.append(part_xml(name="WallEast", pos=(R, 2.2, 0), size=(2.2, 4.4, R * 2), color=(198, 188, 170), material=MAT["Concrete"]))
    for i in range(-84, 85, 28):
        for px, pz in ((i, -R), (i, R), (-R, i), (R, i)):
            parts.append(part_xml(name="WallPost", pos=(px, 3.2, pz), size=(3.2, 6.4, 3.2), color=(212, 200, 178), material=MAT["Concrete"]))
            parts.append(part_xml(name="LotusFinial", pos=(px, 7.1, pz), size=(1.5, 1.8, 1.5), color=(245, 200, 62), material=MAT["Metal"], shape=0))
    return folder_xml("VillageWall", "\n".join(parts))


def build_hub() -> str:
    items = [
        part_xml(name="HubOuterGrass", pos=(0, -1.8, 0), size=(220, 1.6, 220), color=(34, 64, 42), material=MAT["Grass"]),
        part_xml(name="HubGround", pos=(0, -1, 0), size=(170, 2, 170), color=(72, 68, 80), material=MAT["Cobblestone"]),
        part_xml(name="HubInnerGoldBorder", pos=(0, 0.05, -4), size=(48, 0.14, 48), color=(228, 182, 58), material=MAT["Metal"]),
        part_xml(name="HubInnerRing", pos=(0, 0.1, -4), size=(45, 0.2, 45), color=(128, 36, 36), material=MAT["Brick"]),
        part_xml(name="PathNorthSouth", pos=(0, 0.06, -10), size=(12, 0.18, 108), color=(112, 102, 92), material=MAT["Slate"]),
        part_xml(name="PathEastWest", pos=(0, 0.06, 0), size=(108, 0.18, 10), color=(112, 102, 92), material=MAT["Slate"]),
        part_xml(
            name="PortalPlazaFloor",
            pos=(0, 0.12, -58),
            size=(116, 0.25, 22),
            color=(54, 52, 68),
            material=MAT["Slate"],
            children=billboard_xml("ซุ้มประตูวาร์ป 5 ด่าน", "ด่าน 1 เข้าได้ทันที | ด่าน 2-5 ปลดล็อกเมื่อพลังถึง!", 14, (255, 224, 105)),
        ),
        part_xml(name="PortalPlazaTrim", pos=(0, 0.16, -47), size=(116, 0.2, 1.0), color=(242, 196, 58), material=MAT["Metal"]),
        (
            f'<Item class="SpawnLocation" referent="{next_ref()}">\n'
            f"    <Properties>\n"
            f'      <string name="Name">HubSpawn</string>\n'
            f'      <bool name="Anchored">true</bool>\n'
            f'      <bool name="CanCollide">true</bool>\n'
            f"      {cframe_xml(0, 0.5, 22, 0)}\n"
            f'      <Vector3 name="size"><X>10</X><Y>1</Y><Z>10</Z></Vector3>\n'
            f'      <Color3uint8 name="Color3uint8">{color3uint8(245, 200, 62)}</Color3uint8>\n'
            f'      <token name="Material">{MAT["SmoothPlastic"]}</token>\n'
            f'      <token name="TopSurface">0</token>\n'
            f'      <token name="BottomSurface">0</token>\n'
            f"    </Properties>\n"
            f"  </Item>"
        ),
        build_thai_sala("CentralThaiSala", 0, 0, -4, 1.05, (148, 28, 28), "หมู่บ้านไทยยามราตรี (Safe Zone)", "ฟันหุ่นเพิ่มพลัง -> ตีดาบ -> เดินเข้าซุ้มวาร์ปด่าน 1-5"),
        build_thai_house("ThaiHouse_South", 0, 62, 180, 1.05),
        build_thai_house("ThaiHouse_SouthWest", -48, 56, 155, 0.95),
        build_thai_house("ThaiHouse_SouthEast", 48, 56, -155, 0.95),
        build_thai_house("ThaiHouse_West", -70, 2, 90, 0.92),
        build_thai_house("ThaiHouse_East", 68, 0, -90, 0.92),
        build_lotus_pond("LotusPond_Left", -19, 34, 18, 14),
        build_lotus_pond("LotusPond_Right", 19, 34, 18, 14),
        build_thai_sala("ThaiForgeShop", -44, 0, -12, 0.82, (168, 62, 24), "โรงตีดาบ & ร้านค้าไทย", "กด [E] อัปเกรดอาวุธ ชุดเกราะ รองเท้า จุติ"),
        part_xml(
            name="ForgeAnvilPad",
            pos=(-34, 1.5, -12),
            size=(4.5, 3, 4.5),
            color=(255, 130, 40),
            material=MAT["Neon"],
            children=point_light_xml((255, 145, 50), 2.5, 22) + prompt_xml("ForgePrompt", "เปิดโรงตีดาบ / ร้านค้า", "ช่างตีดาบไทย"),
        ),
        build_thai_sala("AmuletGachaShrine", -44, 0, 18, 0.76, (96, 40, 145), "ซุ้มเปิดผอบเครื่องรางไทย", "กด [E] สุ่ม กุมารทอง / นางกวัก / พญาครุฑ"),
        part_xml(
            name="GachaPedestal",
            pos=(-34, 1.5, 18),
            size=(4.2, 3, 4.2),
            color=(205, 110, 255),
            material=MAT["Neon"],
            children=point_light_xml((205, 115, 255), 2.4, 22) + prompt_xml("GachaPrompt", "เปิดผอบสุ่มเครื่องราง (500 เหรียญ)", "ผอบอาคม"),
        ),
        part_xml(
            name="TrainingGround",
            pos=(38, 0.1, 0),
            size=(20, 0.25, 66),
            color=(122, 82, 48),
            material=MAT["WoodPlanks"],
            children=billboard_xml("ลานซ้อมฟันดาบ 5 ขั้น", "ฟันหุ่นเพิ่มพลังเพื่อปลดล็อกวาร์ปด่าน 2-5!", 9, (110, 235, 255)),
        ),
    ]

    portal_configs = [
        (1, -44, "ด่าน 1: ป่าชานหมู่บ้าน", "ปลดล็อกแล้ว! | บอส: เสือสมิง", (95, 235, 125)),
        (2, -22, "ด่าน 2: ป่าช้าและวัดร้าง", "ต้องใช้พลัง 300+ | บอส: ผีเปรต", (185, 125, 255)),
        (3, 0, "ด่าน 3: ลุ่มน้ำโขงและหนองน้ำ", "ต้องใช้พลัง 2.2K+ | บอส: พญาชาละวัน", (75, 215, 255)),
        (4, 22, "ด่าน 4: ถ้ำลับและหุบเขาอาถรรพ์", "ต้องใช้พลัง 12K+ | บอส: ยักษ์วัดแจ้ง", (255, 125, 65)),
        (5, 44, "ด่าน 5: ป่าหิมพานต์", "ต้องใช้พลัง 75K+ | พญานาค & พญาครุฑ", (255, 215, 65)),
    ]
    items.append(folder_xml("WarpPortals", "\n".join(build_warp_portal(z, x, -58, t, s, c) for z, x, t, s, c in portal_configs)))

    lantern_coords = [
        (-9, 18), (9, 18), (-9, 36), (9, 36),
        (-26, -24), (24, -24), (-26, 20), (24, 20),
        (-55, -45), (-33, -45), (-11, -45), (11, -45), (33, -45), (55, -45),
        (-26, 48), (26, 48),
    ]
    items.append(folder_xml("NightLanterns", "\n".join(build_street_lantern(lx, lz) for lx, lz in lantern_coords)))

    hub_trees = [
        (-72, -70), (-66, -34), (72, -70), (66, -34),
        (-74, 42), (-74, 72), (74, 42), (74, 72),
        (-26, 68), (26, 68),
    ]
    items.append(folder_xml("VillageTrees", "\n".join(build_tree(tx, tz, (74, 48, 30), (32, 82, 46), 15, 8) for tx, tz in hub_trees)))
    items.append(build_perimeter_wall())

    return folder_xml("Hub", "\n".join(items))


def build_zones() -> str:
    items = []
    # โซน 1
    items.append(part_xml(name="Zone1_Ground", pos=(0, -1, -180), size=(120, 2, 120), color=(52, 96, 48), material=MAT["Grass"]))
    items.append(build_return_portal(1, 14, -125))
    for tx, tz in ((-46, -145), (46, -145), (-48, -215), (48, -215), (-25, -225), (25, -225)):
        items.append(build_tree(tx, tz, (82, 54, 34), (38, 102, 46), 14, 8))

    # โซน 2
    items.append(part_xml(name="Zone2_Ground", pos=(-185, -1, 0), size=(120, 2, 120), color=(58, 60, 56), material=MAT["Slate"]))
    items.append(build_return_portal(2, -125, 14))
    items.append(part_xml(name="OldChediBase", pos=(-222, 6, -34), size=(14, 12, 14), color=(112, 106, 98), material=MAT["Brick"]))
    items.append(part_xml(name="OldChediTop", pos=(-222, 16, -34), size=(8, 10, 8), color=(126, 118, 108), material=MAT["Brick"]))
    for tx, tz in ((-150, -45), (-150, 45), (-220, 42)):
        items.append(build_tree(tx, tz, (54, 46, 42), (46, 62, 50), 15, 7))

    # โซน 3
    items.append(part_xml(name="Zone3_Ground", pos=(0, -1, 185), size=(120, 2, 120), color=(42, 92, 106), material=MAT["Sand"]))
    items.append(part_xml(name="Zone3_Water", pos=(0, -0.2, 185), size=(108, 0.4, 108), color=(36, 128, 152), material=MAT["SmoothPlastic"], transparency=0.35, can_collide=False))
    items.append(build_return_portal(3, 14, 125))
    for tx, tz in ((-46, 150), (46, 150), (-48, 222), (48, 222)):
        items.append(build_tree(tx, tz, (74, 54, 34), (32, 96, 68), 13, 8))

    # โซน 4
    items.append(part_xml(name="Zone4_Ground", pos=(185, -1, 0), size=(120, 2, 120), color=(52, 38, 42), material=MAT["Slate"]))
    items.append(build_return_portal(4, 125, 14))
    for px, pz in ((148, -42), (148, 42), (225, -42), (225, 42)):
        items.append(part_xml(name="CavePillar", pos=(px, 12, pz), size=(8, 24, 8), color=(72, 50, 48), material=MAT["Slate"]))
        items.append(part_xml(name="Brazier", pos=(px, 24.8, pz), size=(4, 2, 4), color=(255, 95, 35), material=MAT["Neon"], children=point_light_xml((255, 110, 45), 2.5, 34)))

    # โซน 5
    items.append(part_xml(name="Zone5_Ground", pos=(185, -1, -185), size=(130, 2, 130), color=(168, 130, 52), material=MAT["Cobblestone"]))
    items.append(part_xml(name="Zone5_MagicCore", pos=(185, 0.1, -185), size=(42, 0.25, 42), color=(255, 210, 75), material=MAT["Neon"], transparency=0.45, can_collide=False))
    items.append(build_return_portal(5, 135, -122))
    for tx, tz in ((140, -140), (230, -140), (140, -230), (230, -230)):
        items.append(build_tree(tx, tz, (205, 162, 58), (245, 115, 152), 17, 10))

    return folder_xml("MonsterZones", "\n".join(items))


def script_item_xml(class_name, name, source_code) -> str:
    safe = source_code.replace("]]>", "]]]]><![CDATA[>")
    return (
        f'<Item class="{class_name}" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">{escape_xml(name)}</string>\n'
        f'      <ProtectedString name="Source"><![CDATA[{safe}]]></ProtectedString>\n'
        f"    </Properties>\n"
        f"  </Item>"
    )


def build_rbxlx():
    game_config_src = (BASE_DIR / "src/shared/GameConfig.luau").read_text(encoding="utf-8")
    game_server_src = (BASE_DIR / "src/server/GameServer.luau").read_text(encoding="utf-8")
    client_ctrl_src = (BASE_DIR / "src/client/ClientController.luau").read_text(encoding="utf-8")

    xml = f"""<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">
  <External>null</External>
  <External>nil</External>
  <Item class="Workspace" referent="{next_ref()}">
    <Properties>
      <string name="Name">Workspace</string>
      <bool name="FilteringEnabled">true</bool>
    </Properties>
    {build_hub()}
    {build_training_dummies()}
    {build_zones()}
  </Item>
  <Item class="Lighting" referent="{next_ref()}">
    <Properties>
      <string name="Name">Lighting</string>
      <float name="ClockTime">20.8</float>
      <float name="Brightness">1.65</float>
      <Color3 name="Ambient"><R>0.16</R><G>0.16</G><B>0.24</B></Color3>
      <Color3 name="OutdoorAmbient"><R>0.20</R><G>0.22</G><B>0.34</B></Color3>
      <Color3 name="FogColor"><R>0.07</R><G>0.08</G><B>0.16</B></Color3>
      <float name="FogStart">150</float>
      <float name="FogEnd">580</float>
      <bool name="GlobalShadows">true</bool>
    </Properties>
    <Item class="Sky" referent="{next_ref()}">
      <Properties>
        <string name="Name">ThaiNightSky</string>
        <bool name="CelestialBodiesShown">true</bool>
        <int name="StarCount">3500</int>
        <float name="MoonAngularSize">18</float>
      </Properties>
    </Item>
    <Item class="Atmosphere" referent="{next_ref()}">
      <Properties>
        <string name="Name">NightAtmosphere</string>
        <float name="Density">0.24</float>
        <float name="Offset">0.15</float>
        <Color3 name="Color"><R>0.14</R><G>0.16</G><B>0.28</B></Color3>
        <Color3 name="Decay"><R>0.08</R><G>0.09</G><B>0.16</B></Color3>
        <float name="Glare">0.12</float>
        <float name="Haze">1.1</float>
      </Properties>
    </Item>
    <Item class="BloomEffect" referent="{next_ref()}">
      <Properties>
        <string name="Name">LanternBloom</string>
        <bool name="Enabled">true</bool>
        <float name="Intensity">0.55</float>
        <float name="Size">24</float>
        <float name="Threshold">1.05</float>
      </Properties>
    </Item>
  </Item>
  <Item class="ReplicatedStorage" referent="{next_ref()}">
    <Properties><string name="Name">ReplicatedStorage</string></Properties>
    {script_item_xml("ModuleScript", "GameConfig", game_config_src)}
  </Item>
  <Item class="ServerScriptService" referent="{next_ref()}">
    <Properties><string name="Name">ServerScriptService</string></Properties>
    {script_item_xml("Script", "GameServer", game_server_src)}
  </Item>
  <Item class="StarterPlayer" referent="{next_ref()}">
    <Properties><string name="Name">StarterPlayer</string></Properties>
    <Item class="StarterPlayerScripts" referent="{next_ref()}">
      <Properties><string name="Name">StarterPlayerScripts</string></Properties>
      {script_item_xml("LocalScript", "ClientController", client_ctrl_src)}
    </Item>
  </Item>
</roblox>"""

    out_path = BASE_DIR / "ThaiSwordSimulator.rbxlx"
    out_path.write_text(xml, encoding="utf-8")
    print(f"Generated {out_path} ({len(xml.encode('utf-8')) / 1024:.1f} KB)")


if __name__ == "__main__":
    build_rbxlx()
