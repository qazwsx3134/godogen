extends SceneTree
## Run in the editor project with godot --headless --script tools/bake_quarry_meshes.gd.

const Landscape = preload("res://scenes/quarry_landscape.tscn")
const RockVolume = preload("res://rock_volume.gd")
const OUTPUT := "res://assets/terrain"


func _initialize() -> void:
	bake.call_deferred()


func bake() -> void:
	var landscape := Landscape.instantiate()
	root.add_child(landscape)
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	for rock: RockVolume in get_nodes_in_group("quarry_rock"):
		var mesh := rock._mesh(rock.solid, Vector3.ZERO)
		mesh.surface_set_material(0, null)
		var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
		shape.backface_collision = true
		var path := OUTPUT.path_join(str(rock.name))
		var mesh_error := ResourceSaver.save(mesh, path + ".res", ResourceSaver.FLAG_COMPRESS)
		var shape_error := ResourceSaver.save(shape, path + "_shape.res", ResourceSaver.FLAG_COMPRESS)
		if mesh_error != OK or shape_error != OK:
			push_error("Cannot bake %s: %s / %s" % [rock.name, error_string(mesh_error), error_string(shape_error)])
			landscape.free()
			quit(1)
			return
	landscape.free()
	quit()
