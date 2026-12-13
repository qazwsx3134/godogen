"""Extract only the local landscape and combat WebPs from the supplied HAR."""
import base64
import json
from pathlib import Path
from urllib.parse import urlsplit

root = Path(__file__).resolve().parents[1]
dest = root / "art/placeholder_har"
dest.mkdir(exist_ok=True)
wanted = {"84b3c", "97da4", "fb8b7", "1180b", "19d8d", "46856", "4c410", "5e373", "7d3cd", "b7898", "bdcac", "e62ef"}
effects = {"3381df054b8dd60fb241": "arc", "27c2d734764c703b2397": "strike"}
for entry in json.loads((root / "mgrpgworld.com.har").read_bytes())["log"]["entries"]:
    path = Path(urlsplit(entry["request"]["url"]).path)
    if path.parent.name == "basic-v283" and path.stem in effects:
        data = base64.b64decode(entry["response"]["content"]["text"], validate=True)
        if data[8:12] != b"WEBP":
            raise ValueError(path.name)
        (dest / f"combat_{effects.pop(path.stem)}.webp").write_bytes(data)
        continue
    key = path.stem[:5]
    if path.parent.name not in ("battle-backgrounds-v283", "world-atlases-v283") or key not in wanted:
        continue
    data = base64.b64decode(entry["response"]["content"]["text"], validate=True)
    if data[8:12] != b"WEBP":
        raise ValueError(key)
    target = dest / f"land_{key}.webp"
    if not target.exists() or target.read_bytes() != data:
        target.write_bytes(data)
    wanted.remove(key)
if wanted or effects:
    raise ValueError((wanted, effects))
