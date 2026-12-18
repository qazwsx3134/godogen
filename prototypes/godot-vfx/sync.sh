#!/usr/bin/env bash
# Syncs shared 2D or 3D VFX modules from prototypes/godot-vfx into a target Godot prototype.
#
# Usage:
#   bash prototypes/godot-vfx/sync.sh [--check] [--2d|--3d|--2d-all|--3d-all|--core|--all] <prototype-directory-name>
#
# Modes:
#   --2d       : lightweight 2D skill VFX (2d/skill_vfx/ + vfez/weapon_trail_2d.gdshader)
#   --3d       : lightweight 3D VFEZ + vfx.lab layered scenes (vfez/*_3d.* + vfez_common + layers/)
#   --2d-all   : full 2D catalog (2d/ incl. 41 Scenario + 18 skill_vfx, pixel 2D, assets/, licenses/, sheet_frames.gd)
#   --3d-all   : full 3D catalog (3d/ incl. 46 00GameDevs + 41 Scenario, vfez/, layers/, pixel 3D, assets/, licenses/)
#   --core     : (default, legacy) vfez/ + layers/
#   --all      : full addons/godot_vfx catalog (2D + 3D)
set -euo pipefail

module_dir="$(cd "$(dirname "$0")" && pwd)"
mode="copy"
scope="core"

while [[ $# -gt 0 ]]; do
	case "$1" in
		--check) mode="check" ;;
		--2d) scope="2d" ;;
		--3d) scope="3d" ;;
		--2d-all) scope="2d-all" ;;
		--3d-all) scope="3d-all" ;;
		--core) scope="core" ;;
		--all) scope="all" ;;
		--*) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
		*) break ;;
	esac
	shift
done

if [[ $# != 1 || ! "$1" =~ ^[a-zA-Z0-9][a-zA-Z0-9_-]*$ ]]; then
	printf 'Usage: bash prototypes/godot-vfx/sync.sh [--check] [--2d|--3d|--2d-all|--3d-all|--core|--all] <prototype-directory-name>\n' >&2
	exit 2
fi

project="$module_dir/../$1"
if [[ ! -f "$project/project.godot" ]]; then
	printf 'Godot project not found: %s\n' "$project" >&2
	exit 2
fi

src_root="$module_dir/addons/godot_vfx"
dst_root="$project/addons/godot_vfx"
status=0

sync_dir() {
	local rel="$1"
	if [[ "$mode" == "check" ]]; then
		diff -ru --exclude='*.uid' --exclude='*.import' "$src_root/$rel" "$dst_root/$rel" || status=1
	else
		mkdir -p "$dst_root/$rel"
		cp -Rp "$src_root/$rel/." "$dst_root/$rel/"
	fi
}

sync_file() {
	local rel="$1"
	if [[ "$mode" == "check" ]]; then
		diff -u "$src_root/$rel" "$dst_root/$rel" || status=1
	else
		mkdir -p "$(dirname "$dst_root/$rel")"
		cp -p "$src_root/$rel" "$dst_root/$rel"
	fi
}

case "$scope" in
	2d)
		sync_dir "2d/skill_vfx"
		sync_file "vfez/weapon_trail_2d.gdshader"
		;;
	3d)
		sync_dir "layers"
		for f in vfez_common.gdshaderinc vfez_material_3d.gd vfez_aura_3d.gdshader vfez_beam_3d.gdshader vfez_crystal_glow_3d.gdshader vfez_halo_billboard_3d.gdshader vfez_laser_ray_3d.gdshader; do
			sync_file "vfez/$f"
		done
		;;
	2d-all)
		sync_dir "2d"
		sync_dir "assets"
		sync_dir "licenses"
		sync_file "vfez/weapon_trail_2d.gdshader"
		sync_file "sheet_frames.gd"
		for f in pixel_vfx.gd pixel_vfx.gdshaderinc pixel_vfx_explosion.gdshader pixel_vfx_gas.gdshader pixel_vfx_shade.gdshaderinc pixel_vfx_smoke.gdshader; do
			sync_file "pixel/$f"
		done
		;;
	3d-all)
		sync_dir "3d"
		sync_dir "vfez"
		sync_dir "layers"
		sync_dir "assets"
		sync_dir "licenses"
		for f in pixel_vfx3d.gd pixel_vfx3d_ring.gdshader pixel_vfx3d_ring.gdshaderinc; do
			sync_file "pixel/$f"
		done
		;;
	core)
		sync_dir "vfez"
		sync_dir "layers"
		;;
	all)
		if [[ "$mode" == "check" ]]; then
			diff -ru --exclude='*.uid' --exclude='*.import' "$src_root" "$dst_root" || status=1
		else
			mkdir -p "$dst_root"
			cp -Rp "$src_root/." "$dst_root/"
		fi
		;;
esac

[[ "$mode" == "copy" ]] && echo "synced godot-vfx ($scope): $1"
exit $status
