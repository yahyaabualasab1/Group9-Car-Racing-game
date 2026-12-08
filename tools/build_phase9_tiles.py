"""Build the original 64 px RF atlases and editable Godot TileSet resources."""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
SIZE = 64
X, Y = np.meshgrid(np.arange(SIZE) + .5, np.arange(SIZE) + .5)
RNG = np.random.default_rng(721)
GRAIN = RNG.uniform(-2.2, 2.2, (SIZE, SIZE))
SIDES = ("top_side", "right_side", "bottom_side", "left_side")
ENDS = ((32, -36), (100, 32), (32, 100), (-36, 32))
NUBS = ((32, 12), (52, 32), (32, 52), (12, 32))
TYPES = (4, 1, 3, 3, 1, 1)
KEYS = ("surface_type", "is_drivable", "traction_multiplier", "speed_multiplier", "is_hazard", "is_track_boundary")
PALETTES = {
    "neon_district": ("Sidewalk", "Grass", "#253346", "#24362e", "#4aeaf8", "#cf63f1"),
    "port_after_dark": ("Industrial ground", "Harbor surface", "#343840", "#183a4b", "#ffbc66", "#48c4e8"),
    "midnight_ridge": ("Mountain ground", "Grass", "#373b48", "#263b37", "#f79cbf", "#91d9da"),
}


def texture(base):
    rgb = np.array(Image.new("RGB", (1, 1), base).getpixel((0, 0)))
    return Image.fromarray(np.uint8(np.clip(rgb + GRAIN[:, :, None], 0, 255))).convert("RGBA")


def tile_distance(path):
    distance = np.full(X.shape, 1000.)
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        dx, dy = bx - ax, by - ay
        progress = np.clip(((X - ax)*dx + (Y - ay)*dy) / (dx*dx + dy*dy), 0, 1)
        distance = np.minimum(distance, np.hypot(X - ax - dx*progress, Y - ay - dy*progress))
    return distance


def field(mask, terrain_color, outer_color, edge_color):
    ground = np.array(texture(outer_color))
    fill = np.array(texture(terrain_color))
    arms = [i for i in range(4) if mask & (1 << i)]
    if len(arms) == 2 and (arms[1] - arms[0]) % 2:
        a, b = [NUBS[i] for i in arms]
        turn = [((1-t)**2*a[0] + 2*t*(1-t)*32 + t*t*b[0],
                 (1-t)**2*a[1] + 2*t*(1-t)*32 + t*t*b[1]) for t in np.linspace(0, 1, 12)]
        path = [ENDS[arms[0]], *turn, ENDS[arms[1]]]
        dist = tile_distance(path)
    elif arms:
        dist = np.minimum.reduce([tile_distance([(32, 32), ENDS[i]]) for i in arms])
    else:
        dist = np.hypot(X-32, Y-32)
    outline = (dist >= 22) & (dist < 23.4)
    ground[dist < 22] = fill[dist < 22]
    ground[outline] = Image.new("RGBA",(1,1),edge_color).getpixel((0,0))
    return Image.fromarray(ground), dist


def ground_patch(mask, base, outer):
    image = texture(outer)
    shape = Image.new("L", (SIZE, SIZE))
    start_x = -16 if mask & 8 else 5
    start_y = -16 if mask & 1 else 5
    end_x = 80 if mask & 2 else 58
    end_y = 80 if mask & 4 else 58
    ImageDraw.Draw(shape).rounded_rectangle((start_x, start_y, end_x, end_y), radius=10, fill=255)
    image.paste(texture(base), (0, 0), shape)
    return image


def road(mask):
    im, d = field(mask, "#151c28", "#283039", "#78818a")
    rgb = np.array(im)
    shoulder = (d >= 23.4) & (d < 26)
    rgb[shoulder, :3] = (51, 64, 77)
    return Image.fromarray(rgb)


def overlay(kind, a="#75ebff", b="#ef70fd"):
    im = Image.new("RGBA", (64,64))
    d = ImageDraw.Draw(im, "RGBA")
    if kind in {"lane", "lane_v"}:
        d.rounded_rectangle((7,31,23,33),1,fill="#8593a6")
        d.rounded_rectangle((40,31,56,33),1,fill="#8593a6")
    elif kind in {"start","finish"}:
        for x in range(2):
            for y in range(14):
                d.rectangle((27+x*5,10+y*3,31+x*5,12+y*3),fill=("#eaf1ff" if (x+y)%2 else "#17222d"))
        d.line((24,10,24,53),fill=a,width=1)
        d.line((38,10,38,53),fill=a,width=1)
        if kind == "start":
            d.line((14,23,22,32,14,41),fill="#f5f500",width=2)
    elif kind in {"barrier","guardrail","curb","warning","neon"}:
        d.rounded_rectangle((2,23,61,41),4,fill="#0c1324",outline="#617487",width=1)
        for x in range(7,58,9):
            d.polygon((x,24,x+6,24,x+1,39,x-4,39),fill=a if kind != "curb" else ("#e5e4e6" if x%2 else "#bc5d75"))
        if kind == "warning":
            d.line((5,46,59,46),fill=b,width=2)
    elif kind in {"lamp","sign"}:
        for rad in range(26,3,-2):
            d.ellipse((32-rad,32-rad,32+rad,32+rad), fill=(*Image.new("RGB",(1,1),a).getpixel((0,0)), min(86,(27-rad)*3)))
        d.rounded_rectangle((19,25,44,39),3,fill="#0d1323",outline=a,width=2)
        d.line((24,31,39,31),fill=a,width=2)
        d.line((28,36,38,36),fill=b,width=1)
        if kind == "lamp":
            d.line((31,40,31,54),fill="#7a8595",width=3)
    elif kind in {"trees","grass","rock","cliff"}:
        for x,y,r in [(22,24,11),(39,21,10),(35,39,17),(17,41,8),(46,43,9)]:
            d.polygon((x-r,y+7,x-r+2,y-3,x-2,y-r,x+r-3,y-r+3,x+r,y+3,x+3,y+r), fill="#111e2d", outline="#4f6579")
            d.line((x-4,y+2,x+3,y-r+4,x+r-5,y-4),fill=(a if kind in {"rock","cliff"} else "#6b9d88"))
    elif kind in {"container","roof","warehouse","parking","cargo","machinery","graffiti"}:
        d.rounded_rectangle((4,9,61,58),4,fill="#090f1c")
        d.rounded_rectangle((5,5,58,53),3,fill="#23394d" if kind != "container" else "#374150",outline="#5e7490",width=2)
        d.rectangle((10,10,53,49),outline="#182434",width=2)
        if kind in {"container","warehouse"}:
            for x in range(12,54,4):
                d.line((x,12,x,46),fill="#61708c")
            d.line((12,47,52,47),fill=a,width=2)
        elif kind in {"cargo","machinery","roof"}:
            for x,y in [(13,15),(33,15),(23,33)]:
                d.rectangle((x,y,x+15,y+11),fill="#152333",outline="#70869b")
                d.line((x+2,y+2,x+12,y+2),fill=a)
            d.line((9,52,55,52),fill=b,width=2)
        else:
            for x in range(13,48,7):
                d.line((x,17,x+9,38),fill=a if kind=="graffiti" and x%2 else "#8294a4",width=2)
            d.line((12,46,50,46),fill=b,width=2)
    return im.rotate(90) if kind == "lane_v" else im


def serialize(value):
    if isinstance(value, bool):
        return str(value).lower()
    if isinstance(value, str):
        return '"' + value + '"'
    return str(value)


def build(name, cells, terrains):
    atlas = Image.new("RGBA", (512, math.ceil(len(cells)/8)*64))
    tile_path = ROOT / "assets/tilesets" / name / "atlas.png"
    tile_path.parent.mkdir(parents=True, exist_ok=True)
    tres = ROOT / "resources/tilesets" / f"{name}_tileset.tres"
    tres.parent.mkdir(parents=True, exist_ok=True)
    lines = [
        '[gd_resource type="TileSet" load_steps=3 format=3]', '',
        f'[ext_resource type="Texture2D" path="res://assets/tilesets/{name}/atlas.png" id="1"]', '',
        '[sub_resource type="TileSetAtlasSource" id="Atlas"]',
        'texture = ExtResource("1")', 'texture_region_size = Vector2i(64, 64)',
    ]
    for idx, (img, metadata, group, mask) in enumerate(cells):
        x,y = idx % 8,idx // 8
        atlas.paste(img,(x*64,y*64))
        prefix = f"{x}:{y}/0"
        lines.append(f"{prefix} = 0")
        for i, val in enumerate(metadata):
            lines.append(f"{prefix}/custom_data_{i} = {serialize(val)}")
        if group is not None:
            lines.extend([f"{prefix}/terrain_set = 0",f"{prefix}/terrain = {group}"])
            for i, side in enumerate(SIDES):
                lines.append(f"{prefix}/terrains_peering_bit/{side} = {group if mask & (1 << i) else -1}")
    lines.extend(["", "[resource]", "tile_size = Vector2i(64, 64)", "terrain_set_0/mode = 2"])
    for i,(label,color) in enumerate(terrains):
        rgb = [int(color[i:i+2],16)/255 for i in (1,3,5)]
        lines.extend([f'terrain_set_0/terrain_{i}/name = "{label}"',
                      f"terrain_set_0/terrain_{i}/color = Color({rgb[0]:.4f}, {rgb[1]:.4f}, {rgb[2]:.4f}, 1)"])
    for i,(key, type_id) in enumerate(zip(KEYS, TYPES)):
        lines.extend([f'custom_data_layer_{i}/name = "{key}"',f"custom_data_layer_{i}/type = {type_id}"])
    lines.append('sources/0 = SubResource("Atlas")')
    atlas.save(tile_path)
    tres.write_text("\n".join(lines)+"\n", encoding="utf-8")


def meta(surface, drive=False, traction=1.0, speed=1.0, hazard=False, boundary=False):
    return surface, drive, traction, speed, hazard, boundary


if __name__ == "__main__":
    markings = ["lane","lane_v","start","finish","barrier","guardrail","curb","neon","warning"]
    asphalt = [(road(i),meta("asphalt",True),0,i) for i in range(16)]
    shoulder = [(field(i,"#41505b","#283039","#5d7480")[0],meta("shoulder",True,.84,.88),1,i) for i in range(16)]
    details = [(overlay(kind),meta(kind,boundary=kind in {"barrier","guardrail","curb"}),None,0) for kind in markings]
    build("racing_road",asphalt+shoulder+details,[("Asphalt","#748aa8"),("Shoulder","#c19769")])
    for name,(label,sublabel,color,alt,accent,glow) in PALETTES.items():
        themed = {
            "neon_district": ["roof","parking","sign","lamp","trees","graffiti","barrier","curb"],
            "port_after_dark": ["warehouse","container","cargo","lamp","machinery","warning","barrier","sign"],
            "midnight_ridge": ["rock","cliff","trees","lamp","grass","warning","guardrail","sign"],
        }[name]
        terrain_groups = []
        for group,(key,base,other) in enumerate([(label,color,alt),(sublabel,alt,color)]):
            terrain_groups.extend((ground_patch(mask,base,other),
                                   meta(key.lower().replace(" ","_"),False,.65,.65,key=="Harbor surface"),group,mask)
                                  for mask in range(16))
        deco = [(overlay(kind,accent,glow),meta(kind,boundary=kind in {"cliff","barrier","guardrail"},hazard=kind=="cliff"),None,0) for kind in themed]
        fill = [(texture(color),meta(label.lower().replace(" ","_")),None,0),(texture(alt),meta(sublabel.lower().replace(" ","_")),None,0)]
        build(name,terrain_groups+deco+fill,[(label,color),(sublabel,alt)])

