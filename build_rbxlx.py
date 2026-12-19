# build_rbxlx.py
# ตัวสร้างไฟล์แมพ Roblox Studio (.rbxlx) แนวไทยบรรยากาศกลางคืน (Python 3 mirror ของ build_rbxlx.js)

import math
import re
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


def point_light_xml(color=(255, 200, 110), brightness=2.2, light_range=34, shadows=True) -> str:
    return (
        f'<Item class="PointLight" referent="{next_ref()}">\n'
        f"    <Properties>\n"
        f'      <string name="Name">PointLight</string>\n'
        f'      <Color3 name="Color"><R>{color[0]/255:.3f}</R><G>{color[1]/255:.3f}</G><B>{color[2]/255:.3f}</B></Color3>\n'
        f'      <float name="Brightness">{brightness}</float>\n'
        f'      <float name="Range">{light_range}</float>\n'
        f'      <bool name="Shadows">{"true" if shadows else "false"}</bool>\n'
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
            + billboard_xml(title, sub_text, 12.2, portal_color, "PortalSign", 10.5, 2.8, 65),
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


def build_tree(cx, cz, trunk_color, leaf_color, height=16, radius=8) -> str:
    dark_leaf = tuple(max(12, int(v * 0.78)) for v in leaf_color)
    light_leaf = tuple(min(255, int(v * 1.12)) for v in leaf_color)
    return model_xml(
        "Tree",
        "\n".join(
            [
                part_xml(name="RootBase", pos=(cx, 0.9, cz), size=(3.2, 1.8, 3.2), color=trunk_color, material=MAT["Wood"], shape=0),
                part_xml(name="Trunk", pos=(cx, height * 0.5, cz), size=(height, 1.9, 1.9), color=trunk_color, material=MAT["Wood"], shape=2, rot_z=90),
                part_xml(name="CanopyMain", pos=(cx, height + radius * 0.25, cz), size=(radius * 1.25, radius * 0.95, radius * 1.25), color=leaf_color, material=MAT["Grass"], shape=0),
                part_xml(name="CanopyL", pos=(cx - radius * 0.42, height, cz + radius * 0.2), size=(radius * 0.9, radius * 0.75, radius * 0.9), color=dark_leaf, material=MAT["Grass"], shape=0),
                part_xml(name="CanopyR", pos=(cx + radius * 0.42, height + 0.5, cz - radius * 0.22), size=(radius * 0.95, radius * 0.78, radius * 0.95), color=light_leaf, material=MAT["Grass"], shape=0),
                part_xml(name="CanopyTop", pos=(cx, height + radius * 0.65, cz), size=(radius * 0.8, radius * 0.65, radius * 0.8), color=light_leaf, material=MAT["Grass"], shape=0),
            ]
        ),
    )


def build_rock_cluster(cx, cz, scale=1.0) -> str:
    return model_xml(
        "RockCluster",
        "\n".join(
            [
                part_xml(name="Rock1", pos=(cx, 1.1 * scale, cz), size=(4.2 * scale, 2.4 * scale, 3.6 * scale), color=(88, 90, 92), material=MAT["Slate"], shape=0),
                part_xml(name="Rock2", pos=(cx + 2.2 * scale, 0.8 * scale, cz + 1.4 * scale), size=(2.8 * scale, 1.8 * scale, 2.6 * scale), color=(76, 82, 78), material=MAT["Cobblestone"], shape=0),
                part_xml(name="MossRock", pos=(cx - 1.8 * scale, 0.65 * scale, cz - 1.2 * scale), size=(2.4 * scale, 1.4 * scale, 2.2 * scale), color=(62, 86, 56), material=MAT["Grass"], shape=0),
            ]
        ),
    )


def build_wooden_bridge(cx, cz, rot_y=0) -> str:
    parts = []
    for lx, ly, tilt in ((-6, 0.5, -12), (-3, 1.15, -8), (0, 1.45, 0), (3, 1.15, 8), (6, 0.5, 12)):
        pos = local_to_world(cx, 0, cz, rot_y, lx, ly, 0)
        parts.append(part_xml(name="BridgeDeck", pos=pos, size=(3.6, 0.45, 7.2), color=(112, 72, 42), material=MAT["WoodPlanks"], rot_y=rot_y, rot_z=tilt))
    for sz in (-3.3, 3.3):
        p1 = local_to_world(cx, 0, cz, rot_y, 0, 2.6, sz)
        parts.append(part_xml(name="BridgeRail", pos=p1, size=(14.5, 0.35, 0.35), color=(88, 52, 28), material=MAT["Wood"], rot_y=rot_y))
        for sx in (-6, 0, 6):
            pp = local_to_world(cx, 0, cz, rot_y, sx, 1.6, sz)
            parts.append(part_xml(name="BridgePost", pos=pp, size=(0.45, 2.4, 0.45), color=(82, 48, 26), material=MAT["Wood"], rot_y=rot_y))
    return model_xml("ThaiWoodenBridge", "\n".join(parts))


def build_training_dummies() -> str:
    dummies = [
        (1, "straw", "หุ่นฟางพันเชือก (ขั้น 1)", "เริ่มต้น | +10 พลัง/ครั้ง", -45, (204, 170, 90), (128, 86, 44), (168, 38, 38), MAT["WoodPlanks"], MAT["Wood"], False, None),
        (2, "straw", "หุ่นไม้ไผ่พันเชือก (ขั้น 2)", "พลัง 500+ | +250 พลัง/ครั้ง", -27, (84, 146, 58), (204, 184, 136), (232, 185, 58), MAT["WoodPlanks"], MAT["Wood"], False, None),
        (3, "straw", "หุ่นไม้สักมัดสายสิญจน์ (ขั้น 3)", "พลัง 50K+ | +15K พลัง/ครั้ง", -9, (112, 62, 34), (236, 232, 218), (224, 180, 58), MAT["Wood"], MAT["SmoothPlastic"], False, None),
        (4, "straw", "หุ่นหินอักขระ (ขั้น 4)", "พลัง 100M+ | +2.5M พลัง/ครั้ง", 9, (78, 82, 92), (125, 195, 255), (255, 220, 88), MAT["Slate"], MAT["Neon"], True, (125, 195, 255)),
        (5, "straw", "หุ่นศิลาทองคำ (ขั้น 5)", "พลัง 100B+ | +500M พลัง/ครั้ง", 27, (198, 152, 46), (255, 232, 105), (255, 115, 45), MAT["Metal"], MAT["Neon"], True, (255, 215, 70)),
        (6, "straw", "หุ่นเหล็กไหลอาคม (ขั้น 6)", "พลัง 100T+ | +100B พลัง/ครั้ง", 45, (38, 34, 54), (185, 95, 255), (115, 235, 255), MAT["Metal"], MAT["Neon"], True, (185, 105, 255)),
    ]
    items = []
    for tier, style, name, sub, z, body_col, rope_col, band_col, mat, rope_mat, glow, glow_col in dummies:
        x = 74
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
    R = 128
    parts.append(part_xml(name="WallNorth", pos=(0, 2.4, -R), size=(R * 2, 4.8, 2.6), color=(186, 176, 158), material=MAT["Cobblestone"]))
    parts.append(part_xml(name="WallSouth", pos=(0, 2.4, R), size=(R * 2, 4.8, 2.6), color=(186, 176, 158), material=MAT["Cobblestone"]))
    parts.append(part_xml(name="WallWest", pos=(-R, 2.4, 0), size=(2.6, 4.8, R * 2), color=(186, 176, 158), material=MAT["Cobblestone"]))
    parts.append(part_xml(name="WallEast", pos=(R, 2.4, 0), size=(2.6, 4.8, R * 2), color=(186, 176, 158), material=MAT["Cobblestone"]))
    for i in range(-128, 129, 32):
        for px, pz in ((i, -R), (i, R), (-R, i), (R, i)):
            parts.append(part_xml(name="WallPost", pos=(px, 3.6, pz), size=(3.6, 7.2, 3.6), color=(198, 188, 168), material=MAT["Cobblestone"]))
            parts.append(part_xml(name="LotusFinial", pos=(px, 8.0, pz), size=(1.7, 2.1, 1.7), color=(232, 188, 58), material=MAT["Metal"], shape=0))
    return folder_xml("VillageWall", "\n".join(parts))


def build_hub() -> str:
    items = [
        part_xml(name="HubOuterGrass", pos=(0, -1.9, 0), size=(320, 1.8, 320), color=(38, 72, 38), material=MAT["Grass"]),
        part_xml(name="HubGround", pos=(0, -1, 0), size=(260, 2, 260), color=(52, 94, 46), material=MAT["Grass"]),
        part_xml(name="HubDirtPlaza", pos=(0, 0.04, 2), size=(86, 0.16, 92), color=(152, 122, 82), material=MAT["Sand"]),
        part_xml(name="PathNorthSouth", pos=(0, 0.06, -10), size=(20, 0.18, 188), color=(158, 128, 86), material=MAT["Sand"]),
        part_xml(name="PathEastWest", pos=(0, 0.06, 0), size=(176, 0.18, 18), color=(158, 128, 86), material=MAT["Sand"]),
        part_xml(name="HubInnerGoldBorder", pos=(0, 0.09, -6), size=(36, 0.14, 36), color=(218, 174, 56), material=MAT["Metal"]),
        part_xml(name="HubInnerRing", pos=(0, 0.12, -6), size=(32, 0.18, 32), color=(122, 42, 36), material=MAT["Brick"]),
        part_xml(
            name="PortalPlazaFloor",
            pos=(0, 0.25, -96),
            size=(196, 0.5, 30),
            color=(68, 64, 74),
            material=MAT["Cobblestone"],
            children=billboard_xml("ซุ้มประตูวาร์ป 5 ด่าน", "ด่าน 1 เข้าได้ทันที | ด่าน 2-5 ปลดล็อกเมื่อพลังถึง!", 23.0, (255, 224, 105), "SignBillboard", 14.0, 3.2, 90),
        ),
        part_xml(name="PortalPlazaTrim", pos=(0, 0.3, -81), size=(196, 0.28, 1.4), color=(232, 186, 58), material=MAT["Metal"]),
        (
            f'<Item class="SpawnLocation" referent="{next_ref()}">\n'
            f"    <Properties>\n"
            f'      <string name="Name">HubSpawn</string>\n'
            f'      <bool name="Anchored">true</bool>\n'
            f'      <bool name="CanCollide">true</bool>\n'
            f"      {cframe_xml(0, 0.5, 34, 0)}\n"
            f'      <Vector3 name="size"><X>12</X><Y>1</Y><Z>12</Z></Vector3>\n'
            f'      <Color3uint8 name="Color3uint8">{color3uint8(228, 186, 68)}</Color3uint8>\n'
            f'      <token name="Material">{MAT["Cobblestone"]}</token>\n'
            f'      <token name="TopSurface">0</token>\n'
            f'      <token name="BottomSurface">0</token>\n'
            f"    </Properties>\n"
            f"  </Item>"
        ),
        build_thai_sala("CentralThaiSala", 0, 0, -6, 1.25, (138, 28, 28), "หมู่บ้านไทยยามราตรี (Safe Zone)", "ฟันหุ่นเพิ่มพลัง -> ตีดาบ -> เข้าซุ้มวาร์ปด่าน 1-5"),
        build_thai_house("ThaiHouse_SouthCenter", 0, 104, 180, 1.12),
        build_thai_house("ThaiHouse_SouthWest", -68, 94, 155, 1.05),
        build_thai_house("ThaiHouse_SouthEast", 68, 94, -155, 1.05),
        build_thai_house("ThaiHouse_WestMid", -106, 2, 90, 1.0),
        build_thai_house("ThaiHouse_EastNorth", 108, -36, -90, 1.0),
        build_thai_house("ThaiHouse_EastSouth", 108, 36, -90, 1.0),
        build_lotus_pond("LotusPond_Left", -38, 56, 32, 22),
        build_lotus_pond("LotusPond_Right", 38, 56, 32, 22),
        build_wooden_bridge(-38, 56, 0),
        build_wooden_bridge(38, 56, 0),
        build_rock_cluster(-56, 46, 1.2),
        build_rock_cluster(-22, 68, 1.0),
        build_rock_cluster(56, 46, 1.2),
        build_rock_cluster(22, 68, 1.0),
        build_rock_cluster(-88, -68, 1.4),
        build_rock_cluster(94, -70, 1.3),
        build_thai_sala("ThaiForgeShop", -76, 0, -28, 0.95, (158, 58, 24), "โรงตีดาบ & ร้านค้าไทย", "กด [E] อัปเกรดอาวุธ ชุดเกราะ รองเท้า จุติ"),
        part_xml(
            name="ForgeAnvilPad",
            pos=(-62, 1.5, -28),
            size=(5.0, 3, 5.0),
            color=(255, 130, 40),
            material=MAT["Neon"],
            children=point_light_xml((255, 145, 50), 2.5, 28) + prompt_xml("ForgePrompt", "เปิดโรงตีดาบ / ร้านค้า", "ช่างตีดาบไทย"),
        ),
        part_xml(name="ForgeFurnace", pos=(-76, 3.5, -40), size=(6.4, 7.0, 5.2), color=(88, 84, 86), material=MAT["Cobblestone"]),
        part_xml(name="ForgeFire", pos=(-76, 2.4, -37.2), size=(3.6, 2.6, 0.9), color=(255, 115, 32), material=MAT["Neon"], children=point_light_xml((255, 125, 40), 2.8, 30)),
        part_xml(name="ForgeBarrel", pos=(-60, 1.5, -36), size=(3.0, 2.4, 2.4), color=(112, 68, 36), material=MAT["Wood"], shape=2, rot_z=90),
        part_xml(name="ForgeChest", pos=(-60, 1.3, -20), size=(3.8, 2.4, 2.6), color=(126, 70, 34), material=MAT["Wood"]),
        part_xml(name="ForgeChestGold", pos=(-60, 2.2, -20), size=(4.0, 0.45, 2.8), color=(236, 192, 58), material=MAT["Metal"]),
        build_thai_sala("AmuletGachaShrine", -76, 0, 32, 0.88, (92, 38, 138), "ซุ้มเปิดผอบเครื่องรางไทย", "กด [E] สุ่ม กุมารทอง / นางกวัก / พญาครุฑ"),
        part_xml(
            name="GachaPedestal",
            pos=(-62, 1.5, 32),
            size=(4.6, 3, 4.6),
            color=(222, 178, 56),
            material=MAT["Metal"],
            children=point_light_xml((135, 225, 255), 2.6, 28) + prompt_xml("GachaPrompt", "เปิดผอบสุ่มเครื่องราง (500 เหรียญ)", "ผอบแก้วอาคม"),
        ),
        part_xml(name="GachaCrystalDome", pos=(-62, 5.0, 32), size=(4.6, 4.6, 4.6), color=(145, 232, 255), material=MAT["Neon"], shape=0, transparency=0.45, can_collide=False),
        part_xml(
            name="TrainingGround",
            pos=(74, 0.1, 0),
            size=(36, 0.25, 116),
            color=(156, 122, 78),
            material=MAT["Sand"],
            children=billboard_xml("ลานซ้อมฟันดาบ 6 ขั้น", "กด [E] ที่หุ่นเพื่อออโต้ฟันปลดล็อกด่าน!", 14.0, (110, 235, 255), "SignBillboard", 11.0, 2.8, 70),
        ),
        part_xml(name="TrainFenceRailN", pos=(74, 2.3, -58), size=(36, 0.48, 0.48), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="TrainFenceRailNL", pos=(74, 1.15, -58), size=(36, 0.42, 0.42), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="TrainFenceRailS", pos=(74, 2.3, 58), size=(36, 0.48, 0.48), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="TrainFenceRailSL", pos=(74, 1.15, 58), size=(36, 0.42, 0.42), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="TrainFenceSideN", pos=(56, 2.3, -36), size=(0.48, 0.48, 44), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="TrainFenceSideS", pos=(56, 2.3, 36), size=(0.48, 0.48, 44), color=(108, 68, 36), material=MAT["Wood"]),
        part_xml(name="MarketStallRoof", pos=(36, 7.2, 82), size=(11, 0.85, 7.5), color=(158, 122, 62), material=MAT["Grass"], rot_x=14),
        part_xml(name="MarketStallCounter", pos=(36, 2.0, 82), size=(9.5, 2.4, 3.4), color=(112, 68, 36), material=MAT["WoodPlanks"]),
        part_xml(name="ClayJar1", pos=(29, 1.3, 82), size=(2.2, 2.4, 2.2), color=(142, 80, 48), material=MAT["Brick"], shape=0),
        part_xml(name="ClayJar2", pos=(43, 1.3, 83), size=(2.2, 2.4, 2.2), color=(142, 80, 48), material=MAT["Brick"], shape=0),
        part_xml(name="ClayJar3", pos=(-24, 1.3, 36), size=(2.2, 2.4, 2.2), color=(142, 80, 48), material=MAT["Brick"], shape=0),
        part_xml(name="ClayJar4", pos=(24, 1.3, 36), size=(2.2, 2.4, 2.2), color=(142, 80, 48), material=MAT["Brick"], shape=0),
    ]

    portal_configs = [
        (1, -76, "ด่าน 1: ป่าชานหมู่บ้าน", "ปลดล็อกแล้ว! | บอส: เสือสมิง", (95, 235, 125)),
        (2, -38, "ด่าน 2: ป่าช้าและวัดร้าง", "ต้องใช้พลัง 100K+ | บอส: ผีเปรต", (185, 125, 255)),
        (3, 0, "ด่าน 3: ลุ่มน้ำโขงและถ้ำนาคา", "ต้องใช้พลัง 100M+ | บอส: พญาชาละวัน", (75, 215, 255)),
        (4, 38, "ด่าน 4: หุบเขายักษ์", "ต้องใช้พลัง 100B+ | บอส: ยักษ์วัดแจ้ง", (255, 125, 65)),
        (5, 76, "ด่าน 5: ป่าหิมพานต์", "ต้องใช้พลัง 100T+ | พญาครุฑ & พญานาค", (255, 215, 65)),
    ]
    items.append(folder_xml("WarpPortals", "\n".join(build_warp_portal(z, x, -96, t, s, c) for z, x, t, s, c in portal_configs)))

    lantern_coords = [
        (-14, 24), (14, 24), (-14, 52), (14, 52), (-14, -46), (14, -46),
        (-42, -16), (42, -16), (-42, 16), (42, 16),
        (-92, -78), (-56, -78), (-20, -78), (20, -78), (56, -78), (92, -78),
        (-46, 82), (46, 82),
    ]
    items.append(folder_xml("NightLanterns", "\n".join(build_street_lantern(lx, lz, 11) for lx, lz in lantern_coords)))

    hub_trees = [
        (-112, -108), (-110, -56), (112, -108), (110, -72),
        (-112, 64), (-112, 110), (112, 72), (112, 110),
        (-36, 108), (36, 108), (-44, -56), (44, -56),
        (98, -8), (-94, -62),
    ]
    items.append(folder_xml("VillageTrees", "\n".join(build_tree(tx, tz, (74, 48, 30), (38, 86, 44), 17, 9) for tx, tz in hub_trees)))
    items.append(build_perimeter_wall())

    return folder_xml("Hub", "\n".join(items))


def build_next_zone_gate(target_zone_id, cx, cz, rot_y, title, sub, glow_color, pillar_color=(148, 62, 42)) -> str:
    parts = []
    rad = math.radians(rot_y)
    dx = math.cos(rad) * 5.2
    dz = -math.sin(rad) * 5.2
    for s in (-1, 1):
        parts.append(part_xml(name="GatePillar", pos=(cx + s * dx, 5.5, cz + s * dz), size=(2.2, 11, 2.2), color=pillar_color, material=MAT["Brick"], rot_y=rot_y))
        parts.append(part_xml(name="GateCap", pos=(cx + s * dx, 11.4, cz + s * dz), size=(2.8, 1.2, 2.8), color=(242, 196, 58), material=MAT["Metal"], rot_y=rot_y))
    parts.append(part_xml(name="GateArch", pos=(cx, 11.4, cz), size=(13.5, 2.0, 2.6), color=pillar_color, material=MAT["Brick"], rot_y=rot_y))
    parts.append(
        part_xml(
            name="PortalCore",
            pos=(cx, 5.4, cz),
            size=(8.2, 9.8, 1.0),
            color=glow_color,
            material=MAT["Neon"],
            transparency=0.32,
            can_collide=False,
            rot_y=rot_y,
            children=point_light_xml(glow_color, 2.2, 26)
            + prompt_xml(f"WarpPortalPrompt_{target_zone_id}", f"ข้ามไปด่าน {target_zone_id}", title, 14)
            + billboard_xml(title, sub, 9.8, glow_color, "NextZoneSign", 9.5, 2.6, 55),
        )
    )
    return model_xml(f"Gate_ToZone{target_zone_id}", "\n".join(parts))


def shift_xml_coords(xml_str: str, dx: float, dz: float) -> str:
    def _repl(m):
        x = float(m.group(1)) + dx
        y = m.group(2)
        z = float(m.group(3)) + dz
        return f'<CoordinateFrame name="CFrame">\n    <X>{x:.4f}</X><Y>{y}</Y><Z>{z:.4f}</Z>'
    return re.sub(
        r'<CoordinateFrame name="CFrame">\s*<X>([^<]+)</X><Y>([^<]+)</Y><Z>([^<]+)</Z>',
        _repl,
        xml_str,
    )


def build_zones() -> str:
    z1, z2, z3, z4, z5 = [], [], [], [], []
    items = z1

    # ZONE 1: ป่าชานหมู่บ้าน (Z = -180)
    items.append(part_xml(name="Zone1_Ground", pos=(0, -1, -180), size=(130, 2, 130), color=(72, 122, 56), material=MAT["Grass"]))
    items.append(build_return_portal(1, 16, -125))
    items.append(part_xml(name="Z1_DirtPath", pos=(0, 0.05, -180), size=(12, 0.15, 110), color=(148, 118, 76), material=MAT["Sand"]))
    for bx in range(-44, 45, 8):
        if abs(bx) > 10:
            items.append(part_xml(name="BambooFence", pos=(bx, 2.2, -120), size=(7.6, 4.4, 0.6), color=(138, 152, 68), material=MAT["Wood"]))
    for rx, rz in ((-28, -154), (28, -154), (-28, -184), (28, -184)):
        items.append(part_xml(name="PaddyBund", pos=(rx, 0.15, rz), size=(26, 0.35, 22), color=(118, 94, 58), material=MAT["Slate"]))
        items.append(part_xml(name="PaddyWater", pos=(rx, 0.28, rz), size=(23, 0.2, 19), color=(62, 132, 92), material=MAT["SmoothPlastic"], transparency=0.25, can_collide=False))
        items.append(part_xml(name="RiceCrop", pos=(rx, 0.55, rz), size=(21, 0.5, 17), color=(96, 176, 68), material=MAT["Grass"], can_collide=False))
    for hx, hz in ((-46, -142), (-46, -162)):
        items.append(
            model_xml(
                "ThatchedHut",
                part_xml(name="Base", pos=(hx, 2.6, hz), size=(10, 5.2, 9), color=(146, 112, 68), material=MAT["WoodPlanks"])
                + part_xml(name="RoofL", pos=(hx, 6.8, hz + 2.4), size=(12, 0.7, 6.8), color=(178, 146, 76), material=MAT["Grass"], rot_x=35)
                + part_xml(name="RoofR", pos=(hx, 6.8, hz - 2.4), size=(12, 0.7, 6.8), color=(178, 146, 76), material=MAT["Grass"], rot_x=-35),
            )
        )
    for fx, fz in ((44, -148), (50, -156), (42, -160)):
        items.append(part_xml(name="Haystack", pos=(fx, 2.2, fz), size=(4.8, 4.4, 4.8), color=(212, 176, 76), material=MAT["Grass"], shape=0))
    items.append(part_xml(name="WeretigerArenaFloor", pos=(0, 0.6, -214), size=(34, 1.2, 26), color=(126, 82, 46), material=MAT["WoodPlanks"], children=billboard_xml("ลานบอสเสือสมิง", "บอสประจำด่าน 1", 9, (255, 165, 65), "ArenaSign", 9.0, 2.3, 55)))
    for sx in (-15, 15):
        for sz in (-202, -226):
            items.append(part_xml(name="ArenaPost", pos=(sx, 4.2, sz), size=(1.2, 7.2, 1.2), color=(92, 54, 30), material=MAT["Wood"]))
            items.append(part_xml(name="ArenaTorch", pos=(sx, 8.2, sz), size=(1.4, 1.4, 1.4), color=(255, 135, 45), material=MAT["Neon"], shape=0, children=point_light_xml((255, 145, 55), 2.0, 26)))
    items.append(build_next_zone_gate(2, -52, -206, 90, "ทางไปด่าน 2: ป่าช้าและวัดร้าง", "ต้องใช้พลัง 100K+", (185, 125, 255), (148, 66, 48)))
    for tx, tz in ((-52, -132), (52, -132), (-54, -228), (54, -228), (26, -234)):
        items.append(build_tree(tx, tz, (82, 54, 34), (46, 118, 48), 14, 8))

    # ZONE 2: ป่าช้าและวัดร้าง (X = -285)
    items = z2
    items.append(part_xml(name="Zone2_Ground", pos=(-185, -1, 0), size=(130, 2, 130), color=(62, 58, 70), material=MAT["Slate"]))
    items.append(build_return_portal(2, -125, 16))
    items.append(
        model_xml(
            "AncientChedi",
            part_xml(name="Base1", pos=(-224, 2.5, -36), size=(20, 5, 20), color=(136, 82, 58), material=MAT["Brick"])
            + part_xml(name="Base2", pos=(-224, 7.2, -36), size=(15, 4.5, 15), color=(148, 92, 64), material=MAT["Brick"])
            + part_xml(name="Bell", pos=(-224, 13.5, -36), size=(11, 9, 11), color=(132, 78, 54), material=MAT["Brick"], shape=0)
            + part_xml(name="Spire1", pos=(-224, 21.0, -36), size=(4.2, 8.5, 4.2), color=(152, 98, 66), material=MAT["Brick"])
            + part_xml(name="SpireTip", pos=(-224, 26.8, -36), size=(1.6, 4.5, 1.6), color=(232, 182, 62), material=MAT["Metal"]),
        )
    )
    items.append(part_xml(name="RuinedTempleBase", pos=(-174, 3.2, -44), size=(16, 6.4, 12), color=(108, 96, 92), material=MAT["Cobblestone"]))
    items.append(part_xml(name="RuinedTempleRoof", pos=(-174, 8.0, -44), size=(19, 2.4, 14), color=(96, 42, 38), material=MAT["Slate"]))
    for gx, gz in ((-155, -24), (-164, -18), (-152, 22), (-166, 30), (-196, 34), (-212, 26), (-180, 42)):
        items.append(part_xml(name="Gravestone", pos=(gx, 1.8, gz), size=(2.2, 3.6, 0.7), color=(94, 96, 108), material=MAT["Cobblestone"], rot_y=(gx + gz) % 30))
    for wx, wz in ((-162, -10), (-204, 14), (-185, -26)):
        items.append(part_xml(name="GhostWisp", pos=(wx, 4.2, wz), size=(1.2, 1.2, 1.2), color=(115, 255, 165), material=MAT["Neon"], shape=0, transparency=0.2, can_collide=False, children=point_light_xml((115, 255, 165), 1.6, 20)))
    items.append(part_xml(name="PretaBossArena", pos=(-216, 0.8, 12), size=(28, 1.6, 28), color=(78, 76, 92), material=MAT["Cobblestone"], children=billboard_xml("ลานบอสผีเปรต", "บอสประจำด่าน 2", 10, (165, 255, 145), "ArenaSign", 9.0, 2.3, 55)))
    items.append(build_next_zone_gate(3, -185, 56, 0, "ทางไปด่าน 3: ลุ่มน้ำโขงและถ้ำนาคา", "ต้องใช้พลัง 100M+", (75, 215, 255), (72, 86, 102)))
    for tx, tz in ((-148, -46), (-148, 46), (-230, 44), (-234, -10)):
        items.append(build_tree(tx, tz, (48, 40, 44), (58, 48, 72), 15, 7))

    # ZONE 3: ลุ่มน้ำโขงและถ้ำนาคา (Z = 285)
    items = z3
    items.append(part_xml(name="Zone3_Ground", pos=(0, -1, 185), size=(130, 2, 130), color=(54, 102, 72), material=MAT["Grass"]))
    items.append(part_xml(name="Zone3_Water", pos=(0, -0.15, 185), size=(112, 0.45, 112), color=(36, 152, 162), material=MAT["SmoothPlastic"], transparency=0.28, can_collide=False))
    items.append(build_return_portal(3, 16, 125))
    items.append(part_xml(name="WaterfallCliff", pos=(-38, 12, 132), size=(28, 24, 14), color=(74, 82, 88), material=MAT["Slate"]))
    items.append(part_xml(name="WaterfallStream", pos=(-38, 11.5, 139.5), size=(12, 23, 1.4), color=(115, 238, 255), material=MAT["Neon"], transparency=0.25, can_collide=False, children=point_light_xml((115, 238, 255), 2.2, 30)))
    items.append(part_xml(name="RiversidePier", pos=(-40, 1.2, 182), size=(22, 1.0, 26), color=(118, 78, 44), material=MAT["WoodPlanks"]))
    items.append(part_xml(name="PierHutBody", pos=(-45, 4.8, 178), size=(11, 6.2, 10), color=(128, 86, 48), material=MAT["Wood"]))
    items.append(part_xml(name="PierHutRoof", pos=(-45, 9.0, 178), size=(14, 2.2, 13), color=(142, 46, 36), material=MAT["Slate"]))
    for bx, bz, rot in ((-18, 198, 25), (-8, 212, -15)):
        items.append(part_xml(name="LongtailBoat", pos=(bx, 0.35, bz), size=(3.2, 1.0, 11.5), color=(112, 68, 36), material=MAT["Wood"], rot_y=rot))
    items.append(part_xml(name="NagaCavernArch", pos=(42, 10, 162), size=(26, 20, 18), color=(52, 56, 68), material=MAT["Slate"]))
    for cx, cy, cz, col in ((34, 4.5, 174, (185, 95, 255)), (42, 5.5, 176, (85, 225, 255)), (50, 4.2, 173, (255, 212, 72))):
        items.append(part_xml(name="NagaCrystal", pos=(cx, cy, cz), size=(2.6, 7.5, 2.6), color=col, material=MAT["Neon"], rot_z=14 if cx % 2 == 0 else -14, children=point_light_xml(col, 1.8, 22)))
    items.append(part_xml(name="ChalawanLair", pos=(28, 0.65, 214), size=(32, 1.3, 28), color=(68, 92, 66), material=MAT["Cobblestone"], children=billboard_xml("ลานบอสพญาชาละวัน", "บอสประจำด่าน 3", 9, (95, 235, 195), "ArenaSign", 9.0, 2.3, 55)))
    items.append(build_next_zone_gate(4, 56, 185, 90, "ทางไปด่าน 4: หุบเขายักษ์", "ต้องใช้พลัง 100B+", (255, 145, 65), (128, 96, 62)))
    for tx, tz in ((-52, 152), (52, 145), (-50, 226), (52, 226)):
        items.append(build_tree(tx, tz, (74, 54, 34), (38, 122, 68), 14, 8))

    # ZONE 4: หุบเขายักษ์ & ป้อมปราการยักษ์ (X = 285)
    items = z4
    items.append(part_xml(name="Zone4_Ground", pos=(185, -1, 0), size=(130, 2, 130), color=(118, 92, 66), material=MAT["Sand"]))
    items.append(build_return_portal(4, 125, 16))
    items.append(part_xml(name="FortWallBack", pos=(236, 9, 0), size=(8, 18, 108), color=(138, 116, 88), material=MAT["Cobblestone"]))
    items.append(part_xml(name="FortWallNorth", pos=(192, 8, -54), size=(96, 16, 8), color=(138, 116, 88), material=MAT["Cobblestone"]))
    items.append(part_xml(name="FortWallSouth", pos=(192, 8, 54), size=(96, 16, 8), color=(138, 116, 88), material=MAT["Cobblestone"]))
    for px, pz in ((146, -48), (146, 48), (234, -48), (234, 48)):
        items.append(part_xml(name="FortTower", pos=(px, 14, pz), size=(12, 28, 12), color=(148, 124, 92), material=MAT["Brick"]))
        items.append(part_xml(name="TowerGoldRoof", pos=(px, 30.2, pz), size=(14, 4.5, 14), color=(242, 194, 58), material=MAT["Metal"]))
        items.append(part_xml(name="TowerSpire", pos=(px, 34.5, pz), size=(2.2, 5.0, 2.2), color=(255, 215, 72), material=MAT["Neon"], children=point_light_xml((255, 165, 65), 2.4, 34)))
    for sz in (-14, 14):
        items.append(
            model_xml(
                "GateYakshaStatue",
                part_xml(name="Base", pos=(142, 1.5, sz), size=(6, 3, 6), color=(122, 102, 78), material=MAT["Cobblestone"])
                + part_xml(name="Body", pos=(142, 7.5, sz), size=(4.2, 9.0, 3.2), color=(48, 118, 72), material=MAT["Slate"])
                + part_xml(name="Crown", pos=(142, 14.5, sz), size=(2.4, 4.5, 2.4), color=(245, 202, 62), material=MAT["Metal"]),
            )
        )
    for cx, cz in ((195, 34), (208, 36), (195, -34)):
        items.append(part_xml(name="TreasureChest", pos=(cx, 1.4, cz), size=(4.2, 2.8, 3.0), color=(142, 78, 36), material=MAT["Wood"]))
        items.append(part_xml(name="ChestGoldTrim", pos=(cx, 2.4, cz), size=(4.4, 0.5, 3.2), color=(255, 212, 65), material=MAT["Neon"]))
    items.append(part_xml(name="YakshaBossArena", pos=(204, 0.7, 0), size=(42, 1.4, 42), color=(152, 128, 92), material=MAT["Cobblestone"], children=billboard_xml("ลานบอสยักษ์วัดแจ้ง", "บอสประจำด่าน 4", 11, (255, 195, 65), "ArenaSign", 9.5, 2.4, 55)))
    items.append(build_next_zone_gate(5, 185, -50, 0, "ทางไปด่าน 5: ป่าหิมพานต์", "ต้องใช้พลัง 100T+", (255, 215, 65), (228, 178, 52)))

    # ZONE 5: ป่าหิมพานต์ (X = 285, Z = -285)
    items = z5
    items.append(part_xml(name="Zone5_Ground", pos=(185, -1, -185), size=(136, 2, 136), color=(214, 182, 92), material=MAT["Cobblestone"]))
    for cx, cz, r in ((124, -185, 22), (246, -185, 22), (185, -124, 22), (185, -246, 22), (134, -134, 18), (236, -134, 18), (134, -236, 18), (236, -236, 18)):
        items.append(part_xml(name="HimavantaCloud", pos=(cx, -2.5, cz), size=(r, 7, r), color=(248, 244, 236), material=MAT["SmoothPlastic"], shape=0, transparency=0.15, can_collide=False))
    items.append(part_xml(name="AnodardPool", pos=(160, -0.1, -170), size=(34, 0.4, 34), color=(88, 225, 245), material=MAT["Neon"], transparency=0.35, can_collide=False))
    items.append(build_thai_sala("HimavantaGoldenPalace", 146, 0, -218, 1.15, (225, 172, 42), "ปราสาททองคำหิมพานต์", "ดินแดนเทพสัตว์ในตำนาน"))
    items.append(part_xml(name="Zone5_MagicCore", pos=(198, 0.4, -196), size=(44, 0.8, 44), color=(255, 212, 72), material=MAT["Neon"], transparency=0.32, can_collide=False, children=billboard_xml("ลานบอสพญาครุฑ & พญานาค", "บอสใหญ่ End-Game!", 12, (255, 228, 95), "ArenaSign", 10.5, 2.6, 60)))
    items.append(build_return_portal(5, 135, -128))
    for tx, tz, leaf_col in (
        (136, -148, (255, 138, 182)),
        (232, -144, (255, 198, 72)),
        (136, -232, (255, 138, 182)),
        (232, -232, (255, 198, 72)),
        (238, -188, (255, 152, 190)),
    ):
        items.append(build_tree(tx, tz, (205, 162, 62), leaf_col, 17, 10))

    all_zones = [
        shift_xml_coords("\n".join(z1), 0, -100),
        shift_xml_coords("\n".join(z2), -100, 0),
        shift_xml_coords("\n".join(z3), 0, 100),
        shift_xml_coords("\n".join(z4), 100, 0),
        shift_xml_coords("\n".join(z5), 100, -100),
    ]
    return folder_xml("MonsterZones", "\n".join(all_zones))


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
    <Item class="Sky" referent="{next_ref()}">
      <Properties>
        <string name="Name">ThaiNightSky</string>
        <bool name="CelestialBodiesShown">true</bool>
        <int name="StarCount">4000</int>
        <float name="MoonAngularSize">16</float>
      </Properties>
    </Item>
    <Item class="Atmosphere" referent="{next_ref()}">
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
    <Item class="BloomEffect" referent="{next_ref()}">
      <Properties>
        <string name="Name">LanternBloom</string>
        <bool name="Enabled">true</bool>
        <float name="Intensity">0.36</float>
        <float name="Size">22</float>
        <float name="Threshold">1.25</float>
      </Properties>
    </Item>
    <Item class="ColorCorrectionEffect" referent="{next_ref()}">
      <Properties>
        <string name="Name">RealisticTone</string>
        <bool name="Enabled">true</bool>
        <float name="Brightness">0.03</float>
        <float name="Contrast">0.12</float>
        <float name="Saturation">0.12</float>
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
