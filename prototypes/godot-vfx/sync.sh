#!/usr/bin/env bash
# Syncs shared VFX modules from prototypes/godot-vfx into a target Godot prototype.
#
# Usage:
#   bash prototypes/godot-vfx/sync.sh [--check] [--core|--all] <prototype-directory-name>
#
# Modes:
#   --core (default): copies lightweight modular VFEZ shaders + vfx.lab layered 3D scenes (vfez/, layers/).
#   --all: copies the full addons/godot_vfx catalog (vfez/, layers/, pixel/, 2d/, 3d/, assets/, licenses/, library.gd).
set -euo pipefail

module_dir="$(cd "$(dirname "$0")" && pwd)"
mode="copy"
scope="core"

while [[ $# -gt 0 ]]; do
	case "$1" in
		--check) mode="check" ;;
		--core) scope="core" ;;
		--all) scope="all" ;;
		--*) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
		*) break ;;
	esac
	shift
done

if [[ $# != 1 || ! "$1" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
	printf 'Usage: bash prototypes/godot-vfx/sync.sh [--check] [--core|--all] <prototype-directory-name>\n' >&2
	exit 2
fi

project="$module_dir/../$1"
if [[ ! -f "$project/project.godot" ]]; then
	printf 'Godot project not found: %s\n' "$project" >&2
	exit 2
fi

src_root="$module_dir/addons/godot_vfx"
dst_root="$project/addons/godot_vfx"

if [[ "$scope" == "core" ]]; then
	subdirs=(vfez layers)
	status=0
	for sub in "${subdirs[@]}"; do
		if [[ "$mode" == "check" ]]; then
			diff -ru --exclude='*.uid' --exclude='*.import' "$src_root/$sub" "$dst_root/$sub" || status=1
		else
			mkdir -p "$dst_root/$sub"
			cp -Rp "$src_root/$sub/." "$dst_root/$sub/"
		fi
	done
	[[ "$mode" == "copy" ]] && echo "synced godot-vfx (core): $1"
	exit $status
else
	if [[ "$mode" == "check" ]]; then
		diff -ru --exclude='*.uid' --exclude='*.import' "$src_root" "$dst_root"
	else
		mkdir -p "$dst_root"
		cp -Rp "$src_root/." "$dst_root/"
		echo "synced godot-vfx (all): $1"
	fi
fi

