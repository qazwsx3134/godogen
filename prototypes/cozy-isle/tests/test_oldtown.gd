extends SceneTree
## Old-town buildings: scenes load, and the baked splat MultiMesh holds real data
## (a bake under --headless silently saves all-zero transforms).
## Needs a real renderer (headless cannot read MultiMesh data back either):
##   xvfb-run -a godot --path prototypes/cozy-isle --script res://tests/test_oldtown.gd


func _initialize() -> void:
	var failed := 0
	for id: String in ["timber_house", "bell_tower", "splat_bell_tower"]:
		var def := BuildingCatalog.get_def(id)
		var node: Node = (load(str(def["scene"])) as PackedScene).instantiate() if not def.is_empty() else null
		if node == null or node.get("item_id") != id:
			print("FAIL: %s scene/catalog" % id)
			failed += 1
		if node != null:
			node.free()
	var mm := load("res://assets/models/old-town/bell_tower_splat.res") as MultiMesh
	var t := mm.get_instance_transform(mm.instance_count / 2) if mm != null else Transform3D()
	if mm == null or mm.instance_count < 20000 or t.basis.x.length() < 0.01 or t.origin == Vector3.ZERO:
		print("FAIL: bell_tower_splat.res has no splat data (baked headless?)")
		failed += 1
	print("OLDTOWN %s" % ("PASSED" if failed == 0 else "FAILED: %d" % failed))
	quit(failed)
