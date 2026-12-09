"""Copy the Kenney Isometric Miniature art (CC0) used by the 2D battle view into assets/art/iso/.

All from the front 'Angle' renders (_S unless noted), which match the battle's straight-on oblique view:
- props: cropped to the opaque pixels (alpha >= 128, so the base sits on the bottom edge), at most 256 px tall;
- walls / column: cropped to their bounding box (the 2D view places them by their bottom-centre);
- floor.png: one 256x193 strip per floor tile, side by side (a TileSet atlas; 193 px is one tile's depth);
- male.png + male.json: the dungeon pack's "Male", 8 directions (rows; 0 = up-right, then clockwise) x 21 frames
  (Idle0, Run0-9, Pickup0-9), every frame cut to the same box so the feet stay put.
    uv run --with pillow python art_src/export_iso.py
"""
import json
from pathlib import Path
from PIL import Image

SRC = Path("/mnt/d/repo/godot/model-assets")
OUT = Path(__file__).resolve().parent.parent / "assets/art/iso"
DUNGEON = SRC / "kenney_isometric-miniature-dungeon"
FARM = SRC / "kenney_isometric-miniature-farm"
PROPS = {
    FARM: ["hayBales", "hayBalesStacked", "sacksCrate", "sack", "fenceLow"],
    DUNGEON: ["barrels", "barrelsStacked", "woodenCrates", "woodenPile", "chestClosed", "barrel"],
}
WALLS = ["stoneWall_S", "stoneWallGateOpen_S", "stoneWall_E", "stoneWall_W", "stoneColumn_S", "stoneWallColumn_S"]
FLOOR = ["dirt_S", "dirtTiles_S", "stone_S", "stoneUneven_S", "stoneMissingTiles_S"]
TILE_H = 193
ANIMS = ["Idle0"] + [f"Run{i}" for i in range(10)] + [f"Pickup{i}" for i in range(10)]


def angle(pack: Path, name: str) -> Image.Image:
    return Image.open(pack / "Angle" / f"{name}.png").convert("RGBA")


OUT.mkdir(parents=True, exist_ok=True)
for pack, names in PROPS.items():
    for name in names:
        im = angle(pack, name + "_S")
        solid = im.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
        im = im.crop(solid.getbbox())
        if im.height > 256:
            im = im.resize((round(im.width * 256 / im.height), 256), Image.LANCZOS)
        im.save(OUT / f"{name}.png")
for name in WALLS:
    im = angle(DUNGEON, name)
    im.crop(im.getbbox()).save(OUT / f"{name}.png")

floor = Image.new("RGBA", (256 * len(FLOOR), TILE_H))
for i, name in enumerate(FLOOR):
    floor.alpha_composite(angle(DUNGEON, name).crop((0, 512 - TILE_H, 256, 512)), (i * 256, 0))
floor.save(OUT / "floor.png")

frames = {(d, a): Image.open(DUNGEON / f"Characters/Male/Male_{d}_{a}.png").convert("RGBA") for d in range(8) for a in ANIMS}
box = None
for im in frames.values():
    b = im.getbbox()
    box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
feet = max(frames[(d, "Idle0")].getbbox()[3] for d in range(8))
w, h = box[2] - box[0], box[3] - box[1]
sheet = Image.new("RGBA", (w * len(ANIMS), h * 8))
for (d, a), im in frames.items():
    sheet.alpha_composite(im.crop(box), (ANIMS.index(a) * w, d * h))
sheet.save(OUT / "male.png")
meta = {"cell": [w, h], "columns": len(ANIMS), "rows": 8, "feet": [128 - box[0], feet - box[1]], "anims": ANIMS}
(OUT / "male.json").write_text(json.dumps(meta))
print("male cell", w, h, "feet", meta["feet"], "sheet", sheet.size)
for pack, tag in [(FARM, "farm"), (DUNGEON, "dungeon")]:
    (OUT / f"License-{tag}.txt").write_bytes((pack / "License.txt").read_bytes())
