extends SceneTree
## One-shot authoring tool for the enlarged parallax-camp villages and field maps.
## Run with: godot --headless --path prototypes/parallax-camp --script res://tools/expand_fields.gd

const GROUND_TEXTURE := "res://art/final/ground.png"
const PROP_ROOT := "res://art/final/props/"
const GROUND_Y := 214.0

const FIELD_LAYOUTS := {
	"trail": {
		"width": 3600.0,
		"tint": Color("fff5df"),
		"platforms": [
			Vector3(180, 160, 300), Vector3(520, 106, 220), Vector3(780, 52, 280),
			Vector3(1100, 106, 260), Vector3(1400, 160, 300), Vector3(1740, 106, 240),
			Vector3(2020, 52, 300), Vector3(2360, 106, 260), Vector3(2660, 160, 260),
			Vector3(2960, 106, 260), Vector3(3260, 52, 260),
		],
		"spawns": [
			Vector2(150, 214), Vector2(230, 160), Vector2(330, 214), Vector2(420, 160),
			Vector2(1140, 106), Vector2(1500, 160), Vector2(1800, 106), Vector2(2400, 106),
			Vector2(3300, 52),
		],
		"waystone": 3440.0,
		"props": [
			["RestTentWest", "tent.png", 570.0, 0.78, Color("fff3dc")],
			["CookStopWest", "cook_rack.png", 660.0, 0.72, Color("fff5e6")],
			["TrailLampMid", "street_lamp.png", 1830.0, 0.58, Color("fff4d7")],
			["RestTentEast", "tent.png", 2240.0, 0.72, Color("fff0d7")],
			["SupplyRackEast", "item_rack.png", 2320.0, 0.72, Color("f9efd8")],
		],
	},
	"ridge": {
		"width": 3840.0,
		"tint": Color("e9d2a9"),
		"platforms": [
			Vector3(140, 166, 220), Vector3(400, 112, 200), Vector3(640, 58, 200),
			Vector3(880, 112, 230), Vector3(1150, 166, 190), Vector3(1370, 112, 190),
			Vector3(1590, 58, 210), Vector3(1830, 112, 200), Vector3(2070, 166, 220),
			Vector3(2330, 112, 210), Vector3(2580, 58, 190), Vector3(2810, 112, 210),
			Vector3(3050, 166, 220), Vector3(3310, 112, 220),
		],
		"spawns": [
			Vector2(150, 214), Vector2(220, 166), Vector2(330, 214), Vector2(440, 112),
			Vector2(1210, 166), Vector2(1650, 58), Vector2(2400, 112), Vector2(3400, 112),
		],
		"waystone": 3680.0,
		"props": [
			["LowerCampTent", "tent.png", 420.0, 0.72, Color("fff0d5")],
			["LowerCookRack", "cook_rack.png", 510.0, 0.66, Color("fff1d8")],
			["LookoutLamp", "street_lamp.png", 2040.0, 0.58, Color("fff3d3")],
			["HighCampTent", "tent.png", 3160.0, 0.70, Color("fff1d6")],
		],
	},
	"mushwood": {
		"width": 4000.0,
		"tint": Color("c9e3c5"),
		"platforms": [
			Vector3(160, 164, 320), Vector3(520, 110, 210), Vector3(770, 56, 250),
			Vector3(1060, 110, 300), Vector3(1400, 164, 250), Vector3(1690, 110, 210),
			Vector3(1940, 56, 340), Vector3(2320, 110, 280), Vector3(2640, 164, 300),
			Vector3(2980, 110, 220), Vector3(3240, 56, 300), Vector3(3580, 110, 240),
		],
		"spawns": [
			Vector2(150, 214), Vector2(230, 164), Vector2(330, 214), Vector2(430, 164),
			Vector2(1460, 164), Vector2(2010, 56), Vector2(2400, 110), Vector2(3320, 56),
			Vector2(3650, 110),
		],
		"waystone": 3840.0,
		"props": [
			["MossTentWest", "tent.png", 610.0, 0.72, Color("dff4d8")],
			["SporeCookRack", "cook_rack.png", 1450.0, 0.68, Color("daf0d4")],
			["GlowLampGrove", "street_lamp.png", 2630.0, 0.62, Color("d6f0d9")],
			["MossTentEast", "tent.png", 3390.0, 0.70, Color("dff3d9")],
		],
	},
	"ruins": {
		"width": 4160.0,
		"tint": Color("d6cdbd"),
		"platforms": [
			Vector3(120, 160, 260), Vector3(420, 106, 180), Vector3(640, 52, 200),
			Vector3(880, 106, 320), Vector3(1240, 160, 180), Vector3(1460, 106, 240),
			Vector3(1740, 52, 180), Vector3(1960, 106, 300), Vector3(2300, 160, 200),
			Vector3(2540, 106, 220), Vector3(2800, 52, 240), Vector3(3080, 106, 310),
			Vector3(3430, 160, 230), Vector3(3700, 106, 240),
		],
		"spawns": [
			Vector2(150, 214), Vector2(220, 160), Vector2(330, 214), Vector2(460, 106),
			Vector2(1280, 160), Vector2(1780, 52), Vector2(2340, 160), Vector2(3150, 106),
			Vector2(3800, 106),
		],
		"waystone": 3990.0,
		"props": [
			["RuinedSupplyCacheWest", "item_rack.png", 590.0, 0.72, Color("d2c8b7")],
			["RuinedCookSite", "cook_rack.png", 1930.0, 0.68, Color("d8cbbb")],
			["RuinedSupplyCacheEast", "item_rack.png", 3000.0, 0.74, Color("d0c5b4")],
			["FallenWatchLamp", "street_lamp.png", 3590.0, 0.58, Color("d5c9b8")],
		],
	},
	"starfall": {
		"width": 4400.0,
		"tint": Color("b9c5e8"),
		"platforms": [
			Vector3(120, 160, 240), Vector3(400, 106, 190), Vector3(630, 52, 200),
			Vector3(870, 106, 190), Vector3(1100, 160, 260), Vector3(1400, 106, 200),
			Vector3(1640, 52, 220), Vector3(1900, 106, 240), Vector3(2180, 160, 190),
			Vector3(2410, 106, 220), Vector3(2670, 52, 190), Vector3(2900, 106, 250),
			Vector3(3190, 160, 200), Vector3(3430, 106, 230), Vector3(3700, 52, 200),
			Vector3(3940, 106, 230),
		],
		"spawns": [
			Vector2(150, 214), Vector2(230, 160), Vector2(330, 214), Vector2(440, 106),
			Vector2(1180, 160), Vector2(1700, 52), Vector2(2470, 106), Vector2(3230, 160),
			Vector2(3760, 52),
		],
		"waystone": 4210.0,
		"props": [
			["StargazerLampWest", "street_lamp.png", 430.0, 0.58, Color("dfe5ff")],
			["StarwatchTentWest", "tent.png", 1260.0, 0.72, Color("e0e6ff")],
			["StargazerLampMid", "street_lamp.png", 2260.0, 0.62, Color("e5e8ff")],
			["StarwatchTentEast", "tent.png", 3260.0, 0.72, Color("dce4ff")],
		],
	},
}

func _initialize() -> void:
	call_deferred("_expand")


func _expand() -> void:
	var ids := ["town", "summit", "trail", "ridge", "mushwood", "ruins", "starfall"]
	for map_id in ids:
		var path := "res://scenes/maps/%s.tscn" % map_id
		var source := load(path) as PackedScene
		if source == null:
			push_error("Could not load map: " + path)
			quit(1)
			return
		var root := source.instantiate() as Node2D
		if map_id in ["town", "summit"]:
			_expand_village(root, map_id)
		else:
			_expand_field(root, map_id)
		var output := PackedScene.new()
		var result := output.pack(root)
		if result == OK:
			var check := output.instantiate()
			var intact := check.find_children("*","",true,false).size() == root.find_children("*","",true,false).size()
			intact = intact and check.get_node("Npcs/Waystone").scene_file_path == "res://scenes/waystone.tscn"
			for marker in check.get_node("Spawns").get_children():
				intact = intact and marker.owner == check
			check.free()
			result = ResourceSaver.save(output, path) if intact else ERR_INVALID_DATA
		root.free()
		if result != OK:
			push_error("Could not save %s (error %d)" % [path, result])
			quit(1)
			return
		print("Expanded %s" % map_id)
	quit(0)


func _expand_village(root: Node2D, map_id: String) -> void:
	var width := 2600.0 if map_id == "town" else 2800.0
	_set_width(root, width)
	var village_tint := Color("fff5df") if map_id == "town" else Color("e4eafa")
	(root.get_node("Ground/Surface") as Sprite2D).modulate = village_tint
	var positions: Dictionary
	if map_id == "town":
		positions = {"Start": 900.0, "Shop": 1050.0, "Instructor": 745.0, "TownFire": 1370.0, "Cook": 1540.0, "Waystone": 1790.0}
	else:
		positions = {"Start": 1380.0, "Shop": 1530.0, "Instructor": 1230.0, "TownFire": 1990.0, "Cook": 1800.0, "Waystone": 2200.0}
	root.get_node("Start").position = Vector2(positions.Start, GROUND_Y)
	var npcs: Node2D = root.get_node("Npcs")
	for name in ["Shop", "Instructor", "Cook", "Waystone"]:
		npcs.get_node(name).position.x = positions[name]
	root.get_node("TownFire").position.x = positions.TownFire
	var platforms: Node2D = root.get_node("Platforms")
	for child in platforms.get_children():
		platforms.remove_child(child)
		child.free()
	if map_id == "town":
		_add_platform(root, platforms, 1, 180.0, 160.0, 220.0, Color("e8d7b1"))
		_add_platform(root, platforms, 2, 440.0, 106.0, 170.0, Color("e8d7b1"))
	else:
		_add_platform(root, platforms, 1, 2320.0, 160.0, 240.0, Color("d7deeb"))
		_add_platform(root, platforms, 2, 2600.0, 106.0, 170.0, Color("d7deeb"))
	var props: Array
	if map_id == "town":
		props = [
			["MarketLampWest", "street_lamp.png", 510.0, 0.58, Color("fff4dc")],
			["WayfarerTent", "tent.png", 2010.0, 0.74, Color("fff2dd")],
			["MarketLampEast", "street_lamp.png", 2210.0, 0.58, Color("fff1d8")],
		]
	else:
		props = [
			["RidgeLampWest", "street_lamp.png", 670.0, 0.58, Color("edf1ff")],
			["SupplyTentWest", "tent.png", 930.0, 0.72, Color("e8edff")],
			["RidgeLampEast", "street_lamp.png", 2440.0, 0.60, Color("e8eeff")],
		]
	_add_props(root, props)


func _expand_field(root: Node2D, map_id: String) -> void:
	var layout: Dictionary = FIELD_LAYOUTS[map_id]
	var width := float(layout.width)
	_set_width(root, width)
	var platforms: Node2D = root.get_node("Platforms")
	for child in platforms.get_children():
		platforms.remove_child(child)
		child.free()
	var ground_tint: Color = layout.tint
	root.get_node("Ground/Surface").modulate = ground_tint
	for i in layout.platforms.size():
		var spec: Vector3 = layout.platforms[i]
		_add_platform(root, platforms, i + 1, spec.x, spec.y, spec.z, ground_tint)
	var markers: Node2D = root.get_node("Spawns")
	var spawn_positions: Array = layout.spawns
	for old in markers.get_children():
		if old.name.begins_with("Patrol"):
			old.free()
	if markers.get_child_count() != spawn_positions.size():
		push_error("Spawn count changed for %s" % map_id)
		return
	for i in spawn_positions.size():
		(markers.get_child(i) as Marker2D).position = spawn_positions[i]
	# Repeat the local species mix along the lower path between elevated encounters.
	for i in spawn_positions.size():
		var marker := Marker2D.new()
		marker.name = "Patrol%d" % (i + 1)
		var start := 490.0 if map_id == "trail" else 820.0
		marker.position = Vector2(roundf(lerpf(start, width - 120, float(i) / (spawn_positions.size()-1))), GROUND_Y)
		for other in markers.get_children():
			if marker.position.distance_to(other.position) < 86.0:
				marker.position.x -= 100.0
		markers.add_child(marker)
		marker.owner = root
	var waystone: Node2D = root.get_node("Npcs/Waystone")
	waystone.position = Vector2(float(layout.waystone), GROUND_Y)
	_add_props(root, layout.props)


func _set_width(root: Node2D, width: float) -> void:
	root.set_meta("width", width)
	var ground: StaticBody2D = root.get_node("Ground")
	var surface: Sprite2D = ground.get_node("Surface")
	surface.region_rect = Rect2(0, 0, width, 120)
	var collision: CollisionShape2D = ground.get_node("CollisionShape2D")
	var shape := collision.shape.duplicate() as RectangleShape2D
	shape.size = Vector2(width, 115)
	collision.shape = shape
	collision.position = Vector2(width * 0.5, 57.5)
	var east: CollisionShape2D = root.get_node("Walls/East")
	east.position.x = width + 10.0


func _add_platform(root: Node2D, parent: Node2D, index: int, x: float, y: float, width: float, tint: Color) -> void:
	var body := StaticBody2D.new()
	body.name = "Shelf%02d" % index
	body.position = Vector2(x, y)
	body.collision_layer = 2
	body.collision_mask = 0
	parent.add_child(body)
	body.owner = root

	var surface := Sprite2D.new()
	surface.name = "Surface"
	surface.texture = load(GROUND_TEXTURE)
	surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	surface.centered = false
	surface.region_enabled = true
	surface.region_rect = Rect2(0, 0, width, 26)
	surface.modulate = tint.lightened(0.04)
	body.add_child(surface)
	surface.owner = root

	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 8)
	collision.shape = shape
	collision.position = Vector2(width * 0.5, 4)
	collision.one_way_collision = true
	body.add_child(collision)
	collision.owner = root


func _add_props(root: Node2D, props: Array) -> void:
	var scenery := root.get_node_or_null("Scenery") as Node2D
	if scenery == null:
		scenery = Node2D.new()
		scenery.name = "Scenery"
		root.add_child(scenery)
		scenery.owner = root
	else:
		for child in scenery.get_children():
			scenery.remove_child(child)
			child.free()
	for row in props:
		var sprite := Sprite2D.new()
		sprite.name = row[0]
		sprite.texture = load(PROP_ROOT + row[1]) as Texture2D
		sprite.centered = true
		sprite.scale = Vector2.ONE * float(row[3])
		sprite.position = Vector2(float(row[2]), GROUND_Y - sprite.texture.get_height() * float(row[3]) * 0.5)
		sprite.modulate = row[4]
		sprite.z_index = -1
		scenery.add_child(sprite)
		sprite.owner = root
