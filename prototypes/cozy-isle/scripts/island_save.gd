class_name IslandSave
extends RefCounted

const AtomicFile = preload("res://addons/proto_kit/atomic_file.gd")

const DEFAULT_PATH: String = "user://cozy_isle_save_v1.json"
const SAVE_VERSION: int = 1


static func save_state(state: Dictionary, path: String = DEFAULT_PATH) -> Error:
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"grid_size": int(state.get("grid_size", 12)),
		"terrain_seed": int(state.get("terrain_seed", 20261211)),
		"terrain_cells": state.get("terrain_cells", {}),
		"auto_rotate": bool(state.get("auto_rotate", true)),
		"time_of_day": str(state.get("time_of_day", "day")),
		"prompt_dismissed": bool(state.get("prompt_dismissed", false)),
		"items": state.get("items", []),
	}
	var text: String = JSON.stringify(payload, "\t")
	return AtomicFile.write_text(path, text)


static func load_state(path: String = DEFAULT_PATH) -> Dictionary:
	var raw_bytes: PackedByteArray = AtomicFile.read_bytes(path)
	if raw_bytes.is_empty():
		return {}
	var text: String = raw_bytes.get_string_from_utf8()
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var data: Dictionary = parsed
	if int(data.get("version", 0)) != SAVE_VERSION:
		return {}
	var items_raw: Variant = data.get("items", [])
	var items_clean: Array[Dictionary] = []
	if items_raw is Array:
		for entry: Variant in items_raw:
			if entry is Dictionary:
				items_clean.append(entry)
	var t_cells: Dictionary = {}
	var raw_t: Variant = data.get("terrain_cells", {})
	if raw_t is Dictionary:
		t_cells = raw_t
	return {
		"version": SAVE_VERSION,
		"grid_size": clampi(int(data.get("grid_size", 12)), IslandTerrain.MIN_GRID_SIZE, IslandTerrain.MAX_GRID_SIZE),
		"terrain_seed": int(data.get("terrain_seed", 20261211)),
		"terrain_cells": t_cells,
		"auto_rotate": bool(data.get("auto_rotate", true)),
		"time_of_day": str(data.get("time_of_day", "day")),
		"prompt_dismissed": bool(data.get("prompt_dismissed", false)),
		"items": items_clean,
	}


static func delete_save(path: String = DEFAULT_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
