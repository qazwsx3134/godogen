#!/usr/bin/env bash
# Export a Godot 4.7 project as an iOS-ready main.pck for SwiftGodotKit / LibGodot.
# Usage:
#   prototypes/godot-kit/tools/ios/build_pck.sh <project_dir> [--out <path/to/main.pck>] [--preset <name>]
#
# Environment:
#   GODOT_BIN            Path to Godot binary (default: `godot`, or /Applications/Godot.app/Contents/MacOS/Godot on macOS)
#   EXPECTED_GODOT_MINOR Required Godot major.minor version (default: 4.7)
set -euo pipefail

tools_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
web_tools_dir="$(cd "$tools_dir/../web" && pwd)"

if [ -n "${GODOT_BIN:-}" ]; then
	godot="$GODOT_BIN"
elif command -v godot >/dev/null 2>&1; then
	godot="godot"
elif [ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]; then
	godot="/Applications/Godot.app/Contents/MacOS/Godot"
else
	echo "error: Godot binary not found. Set GODOT_BIN or install /Applications/Godot.app." >&2
	exit 1
fi

if [ $# -lt 1 ]; then
	echo "usage: build_pck.sh <project_dir> [--out <path/to/main.pck>] [--preset <name>]" >&2
	exit 2
fi

project="$(cd "$1" && pwd)"
shift

out_path="$project/build/ios/main.pck"
preset="iOS_PCK"

while [ $# -gt 0 ]; do
	case "$1" in
		--out)
			out_path="${2:?--out requires a path}"
			shift 2
			;;
		--preset)
			preset="${2:?--preset requires a preset name}"
			shift 2
			;;
		*)
			echo "unknown argument: $1" >&2
			exit 2
			;;
	esac
done

[ -f "$project/project.godot" ] || { echo "error: $project has no project.godot" >&2; exit 2; }
[ -f "$project/export_presets.cfg" ] || { echo "error: $project has no export_presets.cfg" >&2; exit 2; }

expected_minor="${EXPECTED_GODOT_MINOR:-4.7}"
actual_version="$("$godot" --version | head -n 1)"
actual_minor="$(echo "$actual_version" | sed -E 's/^([0-9]+\.[0-9]+).*/\1/')"
if [ "$actual_minor" != "$expected_minor" ]; then
	echo "error: Godot version mismatch. Expected $expected_minor.x, got $actual_version" >&2
	exit 1
fi

out_dir="$(dirname "$out_path")"
mkdir -p "$out_dir"
out_path="$(cd "$out_dir" && pwd)/$(basename "$out_path")"
out_dir="$(dirname "$out_path")"
if [[ "$out_dir" == "$project/build"* ]]; then
	mkdir -p "$project/build"
	touch "$project/build/.gdignore"
fi

echo "Importing project with Godot $actual_version..."
"$godot" --headless --path "$project" --editor --quit >/dev/null 2>&1 || true

rm -f "$out_path"
echo "Exporting pack preset '$preset' -> $out_path"
"$godot" --headless --path "$project" --export-pack "$preset" "$out_path"

if [ ! -f "$out_path" ]; then
	echo "error: export failed, $out_path was not created." >&2
	exit 1
fi

if [ -f "$web_tools_dir/pck_size.py" ]; then
	python3 "$web_tools_dir/pck_size.py" "$out_path" | sed -n '1,12p'
fi

echo "OK: exported $out_path ($(du -h "$out_path" | cut -f1))"
