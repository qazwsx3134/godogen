"""Copies the approved generated art into the game (assets/art/), cropped and sized for Godot.

Sources (see art_src/README.md): masters/<name>/master_rgba.png (keyed characters), proc/<sheet>/single-N.png (keyed
icons, N in reading order), gen/<name>/generated.png (chapter cards, ground). Re-run after approving new art:
    uv run --with pillow python art_src/export_assets.py
"""
from pathlib import Path
from PIL import Image

HERE = Path(__file__).parent
OUT = HERE.parent / "assets" / "art"

CHARS = {"levi": "levi", "levi_dash": "levi_dash", "titan_normal": "titan_normal", "titan_abnormal": "titan_abnormal",
         "titan_armored": "titan_armored", "boss": "boss", "tree": "tree"}
ICONS = {
    "icons_ui": ["shop", "equipment", "battle", "talents", "settings", "energy", "star", "lock", "heart", "gas", "blades", "chest"],
    "icons_skills": ["sharp", "reach", "tank", "blade_rack", "heart_up", "focus", "spin", "power", "rush", "pursuit", "bandage", "angel"],
    "icons_talents": ["whetstone", "gas_saver", "scavenger", "air_turn", "kill_boost", "wide_spin"],
    "icons_gear": ["bandana", "goggles", "helm", "cloak", "leather", "plate", "twin_blades", "long_sword", "serrated",
                   "light_boots", "iron_boots", "jet_boots"],
}


def crop(im: Image.Image, margin: int) -> Image.Image:
    box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    l, t, r, b = box
    return im.crop((max(l - margin, 0), max(t - margin, 0), min(r + margin, im.width), min(b + margin, im.height)))


def main() -> None:
    (OUT / "chars").mkdir(parents=True, exist_ok=True)
    (OUT / "icons").mkdir(parents=True, exist_ok=True)
    (OUT / "ui").mkdir(parents=True, exist_ok=True)
    for src, name in CHARS.items():
        path = HERE / "masters" / src / "master_rgba.png"
        if not path.exists():
            print("missing", path)
            continue
        im = crop(Image.open(path).convert("RGBA"), 4)
        # Feet on the bottom row (the billboard origin is the feet): no margin below the lowest pixel.
        box = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
        im = im.crop((0, 0, im.width, box[3]))
        h = 512
        im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
        im.save(OUT / "chars" / f"{name}.png")
    for sheet, names in ICONS.items():
        for i, name in enumerate(names, 1):
            im = crop(Image.open(HERE / "proc" / sheet / f"single-{i}.png").convert("RGBA"), 2)
            side = max(im.size)
            square = Image.new("RGBA", (side, side))
            square.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
            square.resize((128, 128), Image.LANCZOS).save(OUT / "icons" / f"{name}.png")
    for name, size in {"chapter1": (512, 768), "chapter2": (512, 768)}.items():
        Image.open(HERE / "gen" / name / "generated.png").convert("RGB").resize(size, Image.LANCZOS).save(OUT / "ui" / f"{name}.png")
    Image.open(HERE / "gen" / "ground" / "generated.png").convert("RGB").resize((512, 512), Image.LANCZOS).save(OUT / "ui" / "grass.png")
    print("ok")


if __name__ == "__main__":
    main()
