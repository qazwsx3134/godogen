"""Extract only the local landscape WebPs from the supplied HAR."""
import base64
import json
from pathlib import Path
from urllib.parse import urlsplit

root = Path(__file__).resolve().parents[1]
dest = root / "art/placeholder_har"
dest.mkdir(exist_ok=True)
wanted = {"1180b", "19d8d", "46856", "4c410", "5e373", "7d3cd", "b7898", "bdcac", "e62ef"}
for entry in json.loads((root / "mgrpgworld.com.har").read_bytes())["log"]["entries"]:
    path = Path(urlsplit(entry["request"]["url"]).path)
    key = path.stem[:5]
    if path.parent.name != "battle-backgrounds-v283" or key not in wanted:
        continue
    data = base64.b64decode(entry["response"]["content"]["text"], validate=True)
    if data[8:12] != b"WEBP":
        raise ValueError(key)
    (dest / f"land_{key}.webp").write_bytes(data)
    wanted.remove(key)
if wanted:
    raise ValueError(wanted)
