class_name Wz283Preview
extends Node2D
## Real MapleStory WZ283 local sprite renderer for PaperDollLab research & side-by-side comparison.
## Loads unpacked PNG sheets + JSON from gitignored res://art/wz283_local/ via Image.load_from_file().
## Gracefully stays inactive if art/wz283_local/ is absent on a fresh clone.

const LOCAL_DIR := "res://art/wz283_local"

var available := false
var manifest := {}
var z_order := {} # z_name -> int (0 = frontmost)
var poses: Array[String] = []
var categories := {}

# Offset in left-facing sprite space. Keep the torso moving while a shoe is planted.
var foot_offset := 0.0:
	set(value):
		if foot_offset != value:
			foot_offset = value
			queue_redraw()

var current_pose := "stand1/0"
var facing_left := false:
	set(v):
		facing_left = v
		# WZ283 sprites face LEFT natively; flip X when facing right to match PaperDollRig.
		scale.x = 1.0 if facing_left else -1.0
var show_debug_anchors := true:
	set(v):
		show_debug_anchors = v
		queue_redraw()

var equipped := {
	"body": 2000,
	"head": 12000,
	"face": 0,
	"hair": 0,
	"hat": 0,
	"overall": 0,
	"top": 0,
	"bottom": 0,
	"shoes": 0,
	"weapon": 0,
}

var _item_cache := {}
var _tex_cache := {}
var _resolved_parts: Array[Dictionary] = []
var _resolved_anchors := {}


func _ready() -> void:
	scale.x = 1.0 if facing_left else -1.0
	_load_manifest()
	if available:
		_pick_defaults()
		rebuild()


func _load_manifest() -> void:
	var mpath := ProjectSettings.globalize_path(LOCAL_DIR + "/manifest.json")
	if not FileAccess.file_exists(mpath):
		available = false
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(mpath))
	if not (parsed is Dictionary):
		available = false
		return
	manifest = parsed
	var order_arr: Array = manifest.get("order", [])
	for i in order_arr.size():
		z_order[String(order_arr[i])] = i
	poses.clear()
	for p: Variant in manifest.get("poses", []):
		poses.append(String(p))
	categories = manifest.get("categories", {})
	available = not order_arr.is_empty()


func _pick_defaults() -> void:
	for cat: String in ["face", "hair", "top", "bottom", "shoes", "weapon"]:
		var list: Array = categories.get(cat, [])
		if not list.is_empty():
			equipped[cat] = int(list[0].id)


func set_slot(cat: String, item_id: int) -> void:
	equipped[cat] = item_id
	if cat == "overall" and item_id > 0:
		equipped["top"] = 0
		equipped["bottom"] = 0
	elif cat in ["top", "bottom"] and item_id > 0:
		equipped["overall"] = 0
	rebuild()


func set_pose(pose: String) -> void:
	current_pose = pose
	rebuild()


func _get_item(item_id: int) -> Dictionary:
	if item_id <= 0:
		return {}
	if _item_cache.has(item_id):
		return _item_cache[item_id]
	var path := ProjectSettings.globalize_path("%s/items/%d.json" % [LOCAL_DIR, item_id])
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		_item_cache[item_id] = parsed
		return parsed
	return {}


func _get_sheet_tex(rel_path: String) -> ImageTexture:
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var full := ProjectSettings.globalize_path("%s/%s" % [LOCAL_DIR, rel_path])
	if not FileAccess.file_exists(full):
		return null
	var img := Image.load_from_file(full)
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[rel_path] = tex
	return tex


func _frames_for(item: Dictionary, pose: String, cat: String) -> Array:
	var frames: Dictionary = item.get("frames", {})
	if frames.has(pose):
		return frames[pose]
	if cat == "face":
		for fb: String in ["default", "blink/0", "smile/0"]:
			if frames.has(fb):
				return frames[fb]
	if cat in ["hair", "hat", "head"]:
		for fb: String in ["stand1/0", "default"]:
			if frames.has(fb):
				return frames[fb]
	return []


## Runs the exact 10-pass WZ283 anchor chain solver + vslot H1 hair suppression + 183-layer Z sort.
func rebuild() -> void:
	_resolved_parts.clear()
	_resolved_anchors.clear()
	if not available:
		queue_redraw()
		return

	var is_back_pose := current_pose.begins_with("ladder/") or current_pose.begins_with("rope/")
	var hat_item := _get_item(int(equipped.hat))
	var hat_frames := _frames_for(hat_item, current_pose, "hat") if not hat_item.is_empty() else []
	var suppress_top_hair := not hat_frames.is_empty() and "H1" in String(hat_item.get("info", {}).get("vslot", ""))

	var raw_parts: Array[Dictionary] = []
	var order_cats := ["body", "head", "face", "hair", "hat", "overall", "top", "bottom", "shoes", "weapon"]
	for cat: String in order_cats:
		if cat == "face" and is_back_pose:
			continue
		if cat in ["top", "bottom"] and int(equipped.overall) > 0:
			continue
		var iid := int(equipped.get(cat, 0))
		if iid <= 0:
			continue
		var item := _get_item(iid)
		if item.is_empty():
			continue
		var f_list := _frames_for(item, current_pose, cat)
		var rects: Array = item.get("rects", [])
		var sheets: Array = item.get("sheets", [])
		for f: Variant in f_list:
			var pname := String(f.get("name", ""))
			if cat == "hair" and suppress_top_hair and pname == "hairOverHead":
				continue
			var s_idx := int(f.get("sprite", -1))
			if s_idx < 0 or s_idx >= rects.size():
				continue
			var r: Array = rects[s_idx]
			if r.size() < 5 or int(r[0]) >= sheets.size():
				continue
			raw_parts.append({
				"cat": cat,
				"name": pname,
				"sheet": String(sheets[int(r[0])]),
				"rect": Rect2(float(r[1]), float(r[2]), float(r[3]), float(r[4])),
				"ox": float(f.get("x", 0)),
				"oy": float(f.get("y", 0)),
				"z": String(f.get("z", pname)),
				"map": f.get("map", {}),
				"placed": false,
				"pos": Vector2.ZERO,
			})

	# Step 1: Pin body feet strictly to FeetOrigin (0, 0)
	for p in raw_parts:
		if p.cat == "body" and p.name == "body":
			var bottom_offset: float = p.rect.size.y - p.oy
			p.pos = Vector2(0.0, -bottom_offset)
			p.placed = true
			_register_anchors(p)
			break

	# Step 2: 10-pass anchor chain propagation (neck -> brow, navel -> hand)
	for _pass in 10:
		var progressed := false
		for p in raw_parts:
			if p.placed:
				continue
			var pmap: Dictionary = p.map
			for anchor_key: Variant in pmap:
				if _resolved_anchors.has(anchor_key):
					var av: Dictionary = pmap[anchor_key]
					p.pos = _resolved_anchors[anchor_key] - Vector2(float(av.x), float(av.y))
					p.placed = true
					_register_anchors(p)
					progressed = true
					break
		if not progressed:
			break

	# Step 3: Collect placed parts & sort back-to-front by 183-layer Z-order
	for p in raw_parts:
		if p.placed:
			p["z_idx"] = int(z_order.get(p.z, 999))
			_resolved_parts.append(p)
	_resolved_parts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.z_idx) > int(b.z_idx)
	)
	queue_redraw()


func _register_anchors(p: Dictionary) -> void:
	var pmap: Dictionary = p.map
	for anchor_key: Variant in pmap:
		if not _resolved_anchors.has(anchor_key):
			var av: Dictionary = pmap[anchor_key]
			_resolved_anchors[anchor_key] = p.pos + Vector2(float(av.x), float(av.y))


func get_resolved_part_count() -> int:
	return _resolved_parts.size()


func get_anchors() -> Dictionary:
	return _resolved_anchors.duplicate()


func _draw() -> void:
	if not available:
		return
	for p in _resolved_parts:
		var tex := _get_sheet_tex(p.sheet)
		if tex == null:
			continue
		var dst := Rect2(p.pos.x - p.ox, p.pos.y - p.oy, p.rect.size.x, p.rect.size.y)
		if is_zero_approx(foot_offset) or dst.end.y <= -12 or p.cat not in ["shoes", "body", "bottom", "overall"]:
			draw_texture_rect_region(tex, dst, p.rect)
			continue
		# Bend only the last few rows of the legs. Each strip samples whole source pixels.
		var top := dst.position.y
		for bottom in [-12.0, -9.0, -6.0, -3.0, dst.end.y]:
			var height: float = minf(bottom, dst.end.y) - top
			if height <= 0.0:
				continue
			var source := Rect2(p.rect.position.x, p.rect.position.y + top - dst.position.y, dst.size.x, height)
			var offset := foot_offset * clampf((top + 12.0) / 9.0, 0.0, 1.0)
			draw_texture_rect_region(tex, Rect2(dst.position.x + offset, top, dst.size.x, height), source)
			top += height

	if show_debug_anchors:
		draw_line(Vector2(-32, 0), Vector2(32, 0), Color(0.3, 1.0, 0.5, 0.85), 1.0)
		_cross(Vector2.ZERO, Color(0.2, 1.0, 0.4), 3.5)
		var colors := {
			"neck": Color(1.0, 0.85, 0.2),
			"brow": Color(0.3, 0.85, 1.0),
			"navel": Color(1.0, 0.55, 0.2),
			"hand": Color(1.0, 0.25, 0.35),
		}
		for k: Variant in colors:
			if _resolved_anchors.has(k):
				_cross(_resolved_anchors[k], colors[k], 3.0)


func _cross(pt: Vector2, col: Color, r: float) -> void:
	draw_line(pt + Vector2(-r, 0), pt + Vector2(r, 0), col, 1.0)
	draw_line(pt + Vector2(0, -r), pt + Vector2(0, r), col, 1.0)
