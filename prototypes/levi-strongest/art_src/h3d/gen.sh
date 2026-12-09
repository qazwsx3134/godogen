#!/usr/bin/env bash
# Generate one Hunyuan3D reference image with agent-sprite-forge (local Codex image route).
#   gen.sh <prompt name> [reference png]   ->  ../gen/h3d/<prompt name>/generated.png
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
name="$1"; ref="${2:-}"
out="$here/../gen/h3d/$name"
rm -rf "${out:?}"
args=(image --prompt-file "$here/prompts/$name.txt" --size 1024x1024 --out-dir "$out" --route codex-cli)
[ -n "$ref" ] && args+=(--reference "$ref")
cd /mnt/d/repo/agent-sprite-forge
uv run --with pillow --with numpy --with scipy python skills/generate2dmedia/scripts/route_media.py "${args[@]}" > "$out.log" 2>&1 || { echo "FAIL $name"; exit 1; }
echo "OK $name"
