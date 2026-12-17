extends SceneTree
## Render resolved layers without a GPU. Each row is one loadout, columns share a feet origin.
const DOLL := preload("res://scenes/field_doll.tscn")
const POSES := ["stand1/0", "walk1/0", "walk1/1", "walk1/2", "walk1/3", "jump/0", "attack/0", "attack/1", "attack/2"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var doll := DOLL.instantiate()
	root.add_child(doll)
	if not doll.available:
		push_error("Extract the local HAR with tools/wz283_unpack.py first.")
		quit(1)
		return
	var sheet := Image.create(144 * POSES.size(), 112 * doll.LOOKS.size(), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("253346"))
	var row := 0
	var textures := {}
	for job in doll.LOOKS:
		doll.dress(job)
		var attack := "shoot1" if job in ["archer", "wind_hunter"] else ("heal" if job in ["mage", "star_mage"] else "swingO1")
		for col in POSES.size():
			var origin := Vector2i(72 + col * 144, row * 112 + 91)
			doll.set_pose(POSES[col].replace("attack", attack))
			if doll.get_resolved_part_count() < 6 or not doll.get_anchors().has("neck"):
				push_error("%s %s incomplete" % [job, doll.current_pose])
				quit(1)
				return
			sheet.fill_rect(Rect2i(origin + Vector2i(-68,0),Vector2i(136,1)), Color("506477"))
			for part in doll._resolved_parts:
				if not textures.has(part.sheet):
					var tex := Image.load_from_file(doll.LOCAL_DIR + "/" + part.sheet)
					tex.convert(Image.FORMAT_RGBA8)
					textures[part.sheet] = tex
				var dst := origin + Vector2i(part.pos - Vector2(part.ox,part.oy))
				sheet.blend_rect(textures[part.sheet], Rect2i(part.rect), dst)
		row += 1
	var path := "user://field_lineup.png"
	var result := sheet.save_png(path)
	print(row, " loadouts x ", POSES.size(), " poses: ", ProjectSettings.globalize_path(path))
	doll.free()
	quit(result)
