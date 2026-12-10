#!/usr/bin/env python3
"""Unpack real MapleStory WZ283 sprites & metadata from a local HAR into gitignored art/wz283_local/.

Strips all HTTP headers/cookies and outputs clean PNG sheets + JSON item definitions
for local research, side-by-side white-model comparison, and Godot PaperDollLab testing.
"""
import argparse
import base64
import json
from pathlib import Path


def classify_item(item_id: int) -> str:
    if 2000 <= item_id < 3000:
        return "body"
    if 12000 <= item_id < 13000:
        return "head"
    if 20000 <= item_id < 30000 or 50000 <= item_id < 60000:
        return "face"
    if 30000 <= item_id < 50000 or 60000 <= item_id < 80000:
        return "hair"
    if 1000000 <= item_id < 1010000:
        return "hat"
    if 1040000 <= item_id < 1050000:
        return "top"
    if 1050000 <= item_id < 1060000:
        return "overall"
    if 1060000 <= item_id < 1070000:
        return "bottom"
    if 1070000 <= item_id < 1080000:
        return "shoes"
    if 1200000 <= item_id < 1800000:
        return "weapon"
    return "other"


def decode_entry_bytes(content: dict) -> bytes:
    text = content.get("text", "")
    if not text:
        return b""
    if content.get("encoding") == "base64":
        return base64.b64decode(text)
    return text.encode("latin1")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--har", default="prototypes/parallax-camp/har/mgrpgworld.com.har")
    parser.add_argument("--out", default="prototypes/parallax-camp/art/wz283_local")
    parser.add_argument("--per-cat", type=int, default=10, help="Max items per cosmetic/equip category (0 = all)")
    args = parser.parse_args()

    har_path = Path(args.har)
    out_dir = Path(args.out)
    items_dir = out_dir / "items"
    sheets_dir = out_dir / "sheets"
    items_dir.mkdir(parents=True, exist_ok=True)
    sheets_dir.mkdir(parents=True, exist_ok=True)
    (out_dir / ".gdignore").write_text("# Local unpacked WZ283 assets loaded via Image.load_from_file\n", encoding="utf-8")

    print(f"Loading HAR: {har_path} ...")
    with har_path.open("rb") as f:
        har = json.load(f)

    index_data = None
    groups = {}
    packs = {}
    damage_data = None

    for entry in har["log"]["entries"]:
        url = entry["request"]["url"].split("?")[0]
        content = entry["response"].get("content", {})
        if not content.get("text"):
            continue
        if "/assets/appearance/wz283/index.json" in url:
            index_data = json.loads(content["text"])
        elif "/assets/appearance/wz283/group-" in url and url.endswith(".json"):
            groups[url.split("/")[-1]] = json.loads(content["text"])
        elif "/assets/appearance/wz283/packs/" in url and url.endswith(".bin"):
            packs[url.split("/assets/appearance/wz283/packs/")[-1]] = decode_entry_bytes(content)
        elif url.endswith("/damage.json"):
            damage_data = json.loads(content["text"])

    if not index_data:
        raise SystemExit("ERROR: wz283/index.json not found in HAR")

    print(f"Found {len(groups)} group JSONs, {len(packs)} binary packs.")

    # Collect all items whose binary packs are 100% present in HAR
    complete_by_cat: dict[str, list[tuple[int, dict]]] = {}
    for gname, gdata in groups.items():
        for sid, idata in gdata.items():
            if not sid.isdigit():
                continue
            item_id = int(sid)
            sheets = idata.get("sheets", [])
            if not sheets:
                continue
            ok = True
            for s in sheets:
                if "#" not in s:
                    ok = False
                    break
                pack_file = s.split("/packs/")[-1].split("#")[0]
                if pack_file not in packs:
                    ok = False
                    break
            if not ok:
                continue
            cat = classify_item(item_id)
            complete_by_cat.setdefault(cat, []).append((item_id, idata))

    # Curate balanced set: always include 2000 & 12000, and for hats include both H1 (full helm) & non-H1
    selected: list[tuple[str, int, dict]] = []
    for cat, entries in sorted(complete_by_cat.items()):
        if cat == "other":
            continue
        entries.sort(key=lambda x: x[0])
        if cat in ("body", "head"):
            target_id = 2000 if cat == "body" else 12000
            for iid, idata in entries:
                if iid == target_id:
                    selected.append((cat, iid, idata))
            continue
        if args.per_cat <= 0 or len(entries) <= args.per_cat:
            picked = entries
        elif cat == "hat":
            h1 = [e for e in entries if "H1" in str(e[1].get("info", {}).get("vslot", ""))]
            non_h1 = [e for e in entries if "H1" not in str(e[1].get("info", {}).get("vslot", ""))]
            half = max(1, args.per_cat // 2)
            picked = h1[:half] + non_h1[: args.per_cat - len(h1[:half])]
        else:
            # Spread evenly across available IDs for visual variety
            step = max(1, len(entries) // args.per_cat)
            picked = entries[::step][: args.per_cat]
        for iid, idata in picked:
            selected.append((cat, iid, idata))

    manifest_cats: dict[str, list[dict]] = {}
    total_pngs = 0
    total_bytes = 0

    for cat, iid, idata in selected:
        local_sheets = []
        for idx, s in enumerate(idata.get("sheets", [])):
            pack_part, range_part = s.split("#", 1)
            pack_file = pack_part.split("/packs/")[-1]
            offset_s, length_s = range_part.split(",", 1)
            off, length = int(offset_s), int(length_s)
            png_bytes = packs[pack_file][off : off + length]
            rel_png = f"sheets/{iid}_{idx}.png"
            (out_dir / rel_png).write_bytes(png_bytes)
            local_sheets.append(rel_png)
            total_pngs += 1
            total_bytes += len(png_bytes)

        clean_item = {
            "id": iid,
            "info": idata.get("info", {}),
            "rects": idata.get("rects", []),
            "frames": idata.get("frames", {}),
            "sheets": local_sheets,
        }
        (items_dir / f"{iid}.json").write_text(json.dumps(clean_item, separators=(",", ":")), encoding="utf-8")
        manifest_cats.setdefault(cat, []).append({
            "id": iid,
            "islot": clean_item["info"].get("islot", ""),
            "vslot": clean_item["info"].get("vslot", ""),
            "frame_count": len(clean_item["frames"]),
        })

    manifest = {
        "order": index_data.get("order", []),
        "poses": index_data.get("poses", []),
        "categories": manifest_cats,
    }
    (out_dir / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # Also extract damage.json glyphs if present
    if damage_data:
        dmg_dir = out_dir / "damage"
        dmg_dir.mkdir(exist_ok=True)
        (dmg_dir / "damage.json").write_text(json.dumps(damage_data, separators=(",", ":")), encoding="utf-8")

    print(
        f"Unpacked {len(selected)} items ({total_pngs} PNG sheets, {total_bytes / (1024 * 1024):.2f} MB) -> {out_dir}"
    )
    for cat, lst in manifest_cats.items():
        print(f"  {cat}: {len(lst)} items (first={[x['id'] for x in lst[:3]]})")


if __name__ == "__main__":
    main()
