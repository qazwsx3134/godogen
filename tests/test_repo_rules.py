"""Repo rules that used to live as prose in AGENTS.md / LESSONS.md, enforced as tests.

Run: python3 -m unittest tests.test_repo_rules -v
Ratchets compare against tests/repo_rules_baseline.json: a file may only go down. After you remove
violations, refresh the baseline with: python3 tests/test_repo_rules.py --write-baseline
"""
from __future__ import annotations

import fnmatch
import functools
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import unittest

REPO = Path(__file__).resolve().parents[1]
BASELINE = REPO / "tests" / "repo_rules_baseline.json"

OWN_ADDONS = ("proto_kit", "godot_dev_panel", "godot_vfx")

# Ratcheted patterns: (key, which files, regex, how to fix). "game" = hand-written prototype/kit code;
# "tests" = prototypes/*/tests; "tests_tools" adds tools/; "shaders" = own .gdshader/.gdshaderinc.
RATCHETS = [
    ("ui_built_with_new", "game", re.compile(
        r"\b(Control|Label|RichTextLabel|Button|TextureButton|LinkButton|CheckBox|CheckButton|OptionButton|MenuButton"
        r"|LineEdit|TextEdit|SpinBox|HSlider|VSlider|ProgressBar|TextureProgressBar|TextureRect|ColorRect"
        r"|NinePatchRect|Panel|PanelContainer|MarginContainer|CenterContainer|VBoxContainer|HBoxContainer"
        r"|GridContainer|FlowContainer|HFlowContainer|VFlowContainer|ScrollContainer|TabContainer"
        r"|AspectRatioContainer|ItemList|Tree)\.new\("),
     "Put the nodes in a saved .tscn (editable in the 2D editor) and instantiate() it."),
    ("string_signal", "game", re.compile(r"\bemit_signal\(\s*[\"'&]|\.connect\(\s*[\"']"),
     "Declare `signal name(arg: Type)` and use name.emit(...) / name.connect(callable)."),
    ("test_helper_without_await", "tests", re.compile(r"(?m)^\s*(?:self\.)?_(?:press|tap|drag|frames|until)\("),
     "test_kit's _press/_tap/_drag/_frames/_until are coroutines: `await` them or the check runs first."),
    ("assert_in_headless_scripts", "tests_tools", re.compile(r"(?m)^\s*assert\("),
     "A failed assert() in a headless run waits in the debugger until timeout; use _expect()/_ok() + return."),
    ("perf_monitor_frame_time", "tests_tools", re.compile(r"Performance\.TIME_(?:PHYSICS_)?PROCESS"),
     "Performance.TIME_PROCESS jumps around; measure frame time with Time.get_ticks_usec() deltas."),
    ("file_exists_on_res", "game", re.compile(r"FileAccess\.file_exists\(\s*\"res://"),
     "Exported builds pack res:// files: FileAccess.file_exists() is false there. Use ResourceLoader.exists()."),
    ("convex_shape_simplify", "game", re.compile(r"create_convex_shape\(\s*true\s*,\s*true"),
     "create_convex_shape(true, true) costs 18-77 ms; set ConvexPolygonShape3D.points from the vertices."),
    ("texture_fract_implicit_mip", "shaders", re.compile(r"\btexture\([^;]*\bfract\("),
     "Implicit mips after fract() draw seams: compute dFdx/dFdy on unwrapped UVs and sample with textureGrad."),
]


_ALL: list[str] = []


def git_files(*pathspec: str) -> list[str]:
    """Tracked plus untracked-not-ignored files, listed once; pathspecs use git's glob semantics."""
    if not _ALL:
        out = subprocess.run(["git", "-C", str(REPO), "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
                             capture_output=True, text=True, check=True).stdout
        _ALL.extend(sorted({p for p in out.split("\0") if p and (REPO / p).is_file()}))
    if not pathspec:
        return list(_ALL)
    return [p for p in _ALL if any(fnmatch.fnmatch(p, s) if any(c in s for c in "*?[") else
                                   p == s or p.startswith(s.rstrip("/") + "/") for s in pathspec)]


def _own(path: str) -> bool:
    parts = path.split("/")
    if {"third_party", ".godot"} & set(parts):
        return False
    return "addons" not in parts or parts[parts.index("addons") + 1] in OWN_ADDONS



@functools.cache
def read(path: str) -> str:
    return (REPO / path).read_text(encoding="utf-8", errors="replace")


@functools.cache
def scope(kind: str) -> list[str]:
    if kind == "shaders":
        return [p for p in git_files("prototypes/**.gdshader", "prototypes/**.gdshaderinc") if _own(p)]
    files = [p for p in git_files("prototypes/**.gd") if _own(p)]
    dirs = lambda p: set(p.split("/")[2:-1])
    if kind == "game":  # authoring tools and tests may build nodes in code
        return [p for p in files if not {"tools", "tests"} & dirs(p)]
    if kind == "tests":
        return [p for p in files if "tests" in dirs(p)]
    return [p for p in files if {"tests", "tools"} & dirs(p)]


def multimesh_without_buffer() -> dict[str, int]:
    """MultiMesh baked headless keeps instance_count but saves no (or all-zero) transforms."""
    block = re.compile(r'\[sub_resource type="MultiMesh"[^\]]*\](.*?)(?=\n\[|\Z)', re.S)
    hits = {}
    for path in git_files("prototypes/**.tscn", "prototypes/**.tres"):
        if not _own(path):
            continue
        text = (REPO / path).read_text(encoding="utf-8", errors="replace")
        n = 0
        for body in block.findall(text):
            count = re.search(r"^instance_count = (\d+)", body, re.M)
            buf = re.search(r"^buffer = PackedFloat32Array\(([^)]*)\)", body, re.M)
            if count and int(count.group(1)) > 0 and (not buf or not re.search(r"[1-9]", buf.group(1))):
                n += 1
        if n:
            hits[path] = n
    return hits


KITS = {"proto_kit": "prototypes/godot-kit/addons/proto_kit",
        "godot_dev_panel": "prototypes/godot-dev-panel/addons/godot_dev_panel",
        "godot_vfx": "prototypes/godot-vfx/addons/godot_vfx"}
_HISTORY: dict[str, set[str]] = {}


def git_blob(data: bytes) -> str:
    return hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()


def kit_history(kit_file: str) -> set[str]:
    """Every blob a kit file has had in git history (one `git log` per kit)."""
    kit = next(k for k in KITS.values() if kit_file.startswith(k + "/"))
    if kit not in _HISTORY:
        raw = subprocess.run(["git", "-C", str(REPO), "log", "--raw", "--no-abbrev", "--format=", "--", kit],
                             capture_output=True, text=True, check=True).stdout
        for line in raw.splitlines():
            if line.startswith(":"):
                meta, path = line.split("\t", 1)
                _HISTORY.setdefault(path.split("\t")[-1], set()).add(meta.split()[3])
        _HISTORY[kit] = set()
    return _HISTORY.get(kit_file, set())


def kit_copy_drift() -> list[tuple[str, str, bytes]]:
    """(copy, kit file, copy bytes) for every addons copy whose content differs from its kit file."""
    drift = []
    for addon, kit in KITS.items():
        for root in sorted(REPO.glob(f"prototypes/*/addons/{addon}")):
            root = root.relative_to(REPO).as_posix()
            if root == kit:
                continue
            for copy in git_files(root):
                rel = copy[len(root) + 1:]
                kit_file = f"{kit}/{rel}"
                if rel.endswith((".uid", ".import")) or not (REPO / kit_file).is_file():
                    continue
                data = (REPO / copy).read_bytes()
                if data != (REPO / kit_file).read_bytes():
                    drift.append((copy, kit_file, data))
    return drift


def measure() -> dict[str, dict[str, int]]:
    counts: dict[str, dict[str, int]] = {}
    for key, kind, pattern, _ in RATCHETS:
        counts[key] = {}
        for path in scope(kind):
            n = len(pattern.findall(read(path)))
            if n:
                counts[key][path] = n
    counts["multimesh_without_buffer"] = multimesh_without_buffer()
    return counts


def instruction_files() -> list[str]:
    names = ("AGENTS.md", "CLAUDE.md")
    nested = [p for p in git_files("prototypes") if p.rsplit("/", 1)[-1] in names]
    skills = git_files("prototypes/godot-kit/skills/**.md")
    return [p for p in ["AGENTS.md", "CLAUDE.md", "prototypes/LESSONS.md", *nested, *skills] if (REPO / p).is_file()]


class RepoRules(unittest.TestCase):
    maxDiff = None
    def test_instruction_links_resolve(self):
        """Every markdown link in agent-facing docs, and every backticked path in the root files, must exist."""
        link = re.compile(r"\]\(([^)\s#]+)(?:#[^)]*)?\)")
        tick = re.compile(r"`([\w.-]+(?:/[\w.-]+)+/?)`")
        missing = []
        for doc in instruction_files():
            text = (REPO / doc).read_text(encoding="utf-8")
            base = (REPO / doc).parent
            refs = [m for m in link.findall(text) if not re.match(r"[a-z]+:", m)]
            if doc in ("AGENTS.md", "CLAUDE.md"):
                refs += [m for m in tick.findall(text) if "." in m.rsplit("/", 1)[-1] or m.endswith("/")]
            for ref in refs:
                if not ((base / ref).exists() or (REPO / ref).exists()):
                    missing.append(f"{doc}: {ref}")
        self.assertEqual(missing, [], "Dangling paths in agent instructions: fix the path or delete the sentence.")

    def test_path_scoped_rules_match_files(self):
        """A .claude/rules file whose `paths:` globs match nothing is never loaded: delete it."""
        tracked = git_files()
        dead = []
        for rule in sorted((REPO / ".claude" / "rules").glob("*.md")):
            front = rule.read_text(encoding="utf-8").split("---")
            globs = re.findall(r'"([^"]+)"', front[1]) if len(front) > 2 else []
            if globs and not any(fnmatch.fnmatch(p, g) for p in tracked for g in globs):
                dead.append(f"{rule.relative_to(REPO)} {globs}")
        self.assertEqual(dead, [])

    def test_kit_copies_are_unedited(self):
        """A kit copy may lag behind the kit (re-syncing can change behaviour) but must equal a committed kit
        version or a lag recorded in the baseline. Anything else was edited by hand in the copy."""
        lag = set(json.loads(BASELINE.read_text(encoding="utf-8")).get("kit_copy_lag", []))
        edited = [copy for copy, kit_file, data in kit_copy_drift()
                  if hashlib.sha256(data).hexdigest() not in lag and git_blob(data) not in kit_history(kit_file)]
        self.assertEqual(edited, [], "These copies match no committed kit version. Move the change into the kit "
                                     "and run that kit's sync.sh <project>; never edit addons/ copies.")

    def test_ratchets_do_not_grow(self):
        """Known-bad patterns may only shrink, file by file (see RATCHETS for each fix)."""
        baseline = json.loads(BASELINE.read_text(encoding="utf-8"))
        fixes = {key: fix for key, _, _, fix in RATCHETS}
        fixes["multimesh_without_buffer"] = ("Bake MultiMesh with a real renderer (not --headless) and read the "
                                             "saved scene back, or build it at runtime.")
        grew = []
        for key, files in measure().items():
            for path, n in files.items():
                allowed = baseline.get(key, {}).get(path, 0)
                if n > allowed:
                    grew.append(f"{key}: {path} has {n}, allowed {allowed}. {fixes[key]}")
        self.assertEqual(grew, [])

    def test_ignored_files_are_not_tracked(self):
        """A path tracked before its .gitignore rule keeps showing as modified; `git rm -r --cached` it."""
        out = subprocess.run(["git", "-C", str(REPO), "ls-files", "-ci", "--exclude-standard"],
                             capture_output=True, text=True, check=True).stdout.splitlines()
        allowed = json.loads(BASELINE.read_text(encoding="utf-8")).get("tracked_but_ignored_prefixes", [])
        stray = [p for p in out if not any(fnmatch.fnmatch(p, a + "*") for a in allowed)]
        self.assertEqual(stray, [])

    def test_web_export_presets(self):
        """Web builds must export all resources (files found by name at runtime vanish otherwise), and
        mobile VRAM compression needs ETC2/ASTC import enabled or export fails with 'configuration errors'."""
        bad = []
        for preset in git_files("prototypes/*/export_presets.cfg"):
            text = (REPO / preset).read_text(encoding="utf-8")
            project = (REPO / preset).parent / "project.godot"
            for section in re.split(r"(?m)^\[preset\.\d+\]$", text)[1:]:
                if 'platform="Web"' in section and 'export_filter="all_resources"' not in section:
                    bad.append(f"{preset}: Web preset must use export_filter=\"all_resources\"")
            if "vram_texture_compression/for_mobile=true" in text and project.is_file() \
                    and "import_etc2_astc=true" not in project.read_text(encoding="utf-8"):
                bad.append(f"{preset}: for_mobile VRAM compression without import_etc2_astc=true in project.godot")
        self.assertEqual(bad, [])

    def test_lessons_entries_are_one_line_symptom_first(self):
        """prototypes/LESSONS.md: every entry is `- **symptom** ... → fix` on one line."""
        lessons = REPO / "prototypes" / "LESSONS.md"
        if not lessons.is_file():
            self.skipTest("no LESSONS.md")
        bad = []
        lines = lessons.read_text(encoding="utf-8").splitlines()
        in_section = False
        for n, line in enumerate(lines, 1):
            if line.startswith("## "):
                in_section = True
            elif in_section and line.startswith("- ") and not re.match(r"- \*\*.+?\*\*", line):
                bad.append(f"LESSONS.md:{n}")
        self.assertEqual(bad, [])

    def test_no_paths_that_differ_only_by_case(self):
        """macOS and Windows checkouts silently overwrite one of two such files."""
        seen: dict[str, str] = {}
        clashes = []
        for path in git_files():
            other = seen.setdefault(path.lower(), path)
            if other != path:
                clashes.append(f"{other} <> {path}")
        self.assertEqual(clashes, [])

    def test_shell_scripts_with_shebang_are_executable(self):
        bad = [p for p in git_files("*.sh")
               if (REPO / p).read_bytes()[:2] == b"#!" and not os.access(REPO / p, os.X_OK)]
        self.assertEqual(bad, [], "chmod +x <file>")


if __name__ == "__main__":
    if sys.argv[1:] == ["--write-baseline"]:
        data = measure()
        if BASELINE.exists():  # keep the hand-kept allowlist
            data["tracked_but_ignored_prefixes"] = json.loads(BASELINE.read_text(encoding="utf-8")).get(
                "tracked_but_ignored_prefixes", [])
        data["kit_copy_lag"] = sorted({hashlib.sha256(d).hexdigest() for _, _, d in kit_copy_drift()})
        BASELINE.write_text(json.dumps(data, indent=1, sort_keys=True) + "\n", encoding="utf-8")
        print(f"wrote {BASELINE.relative_to(REPO)}")
    else:
        unittest.main()
