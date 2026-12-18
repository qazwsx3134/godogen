extends SceneTree
## One-off generator for the Isometric Miniature battle view (user request 2026-12-08). Applied 2026-12-08: writes
## assets/art/iso/floor_tileset.tres and scenes/iso_view.tscn, and adds an IsoView instance to scenes/main.tscn (right
## after Levi, so effects drawn later stay on top). After it has run, the .tscn / .tres files are the source: edit them
## in the editor. Existing iso_view.tscn is skipped; main.tscn is only changed when it has no IsoView yet.
##   godot --headless --path . --script res://tools/build_iso.gd

const SB = preload("res://addons/proto_kit/scene_builder.gd")
const ISO := "res://assets/art/iso/"
const S := 0.5  ## art scale (scripts/iso_view.gd ART_SCALE)
const TILE := Vector2i(256, 193)
const FLOOR_ORIGIN := Vector2(270 - 2.5 * 128, 0)  ## puts the middle tile column (the stone road) on the arena centre
const TOP_BASE := 48.0  ## y of the top wall's foot
## Props along the edges and behind the top wall: [image, foot position].
const PROPS := [
	["hayBalesStacked", Vector2(96, 60)], ["sacksCrate", Vector2(170, 58)], ["chestClosed", Vector2(372, 56)],
	["barrelsStacked", Vector2(448, 60)], ["barrels", Vector2(34, 230)], ["woodenCrates", Vector2(508, 250)],
	["sack", Vector2(26, 560)], ["hayBales", Vector2(512, 600)], ["barrel", Vector2(28, 820)],
	["woodenPile", Vector2(506, 860)], ["fenceLow", Vector2(150, 952)], ["fenceLow", Vector2(390, 952)],
]

var _ok := true


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var tileset := _tileset()
	_save(_iso_view(tileset), "res://scenes/iso_view.tscn")
	_add_to_main()
	quit(0 if _ok else 1)


func _save(root: Node, path: String, options := {}) -> void:
	var result: Dictionary = SB.save_scene(root, path, options)
	print("%s: %s" % [path, "skipped (exists)" if result.skipped else ("ok, %d nodes" % result.nodes if result.ok else result.error)])
	_ok = _ok and result.ok


## Floor tiles from assets/art/iso/floor.png: 0 dirt, 1 dirt with slabs, 2 stone, 3 uneven stone, 4 missing stones.
func _tileset() -> TileSet:
	var path := ISO + "floor_tileset.tres"
	if ResourceLoader.exists(path):
		return load(path)
	var ts := TileSet.new()
	ts.tile_size = TILE
	var src := TileSetAtlasSource.new()
	src.texture = load(ISO + "floor.png")
	src.texture_region_size = TILE
	for i: int in 5:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	ResourceSaver.save(ts, path)
	return load(path)


func _sprite(parent: Node, name: String, image: String, foot: Vector2, scale := S) -> void:
	var tex: Texture2D = load(ISO + image + ".png")
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	s.scale = Vector2.ONE * scale
	s.position = foot
	SB.add(parent, s, name)


func _iso_view(tileset: TileSet) -> Node:
	var root := Node2D.new()
	root.name = "IsoView"
	root.script = load("res://scripts/iso_view.gd")
	var floor := TileMapLayer.new()
	floor.tile_set = tileset
	floor.scale = Vector2.ONE * S
	floor.position = FLOOR_ORIGIN
	floor.z_index = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y: int in 11:
		for x: int in 5:
			var tile := 0 if rng.randf() < 0.8 else 1  # dirt, sometimes with loose slabs
			if x == 2 or (y >= 3 and y <= 6 and x >= 1 and x <= 3):  # stone road to the gate, square in the middle
				tile = [2, 2, 3, 4][rng.randi() % 4]
			floor.set_cell(Vector2i(x, y), 0, Vector2i(tile, 0))
	SB.add(root, SB.unique(floor), "Floor")

	var sprites := Node2D.new()
	sprites.y_sort_enabled = true
	sprites.z_index = 1
	SB.add(root, SB.unique(sprites), "Sprites")
	for k: int in range(-2, 3):  # top wall, the gate (the stage exit) in the middle
		_sprite(sprites, "Gate" if k == 0 else "WallTop%d" % (k + 3), "stoneWallGateOpen_S" if k == 0 else "stoneWall_S",
			Vector2(270 + k * 128, TOP_BASE))
	var n := 0
	var y := TOP_BASE + TILE.y * S
	while y < 960 + TILE.y * S:
		n += 1
		_sprite(sprites, "WallLeft%d" % n, "stoneWall_E", Vector2(8, y))
		_sprite(sprites, "WallRight%d" % n, "stoneWall_W", Vector2(532, y))
		y += TILE.y * S
	for i: int in PROPS.size():
		_sprite(sprites, "%s%d" % [String(PROPS[i][0]).capitalize().replace(" ", ""), i + 1], PROPS[i][0], PROPS[i][1])

	var overlay := Node2D.new()
	overlay.z_index = 3
	SB.add(root, SB.unique(overlay), "Overlay")
	return root


func _add_to_main() -> void:
	const MAIN := "res://scenes/main.tscn"
	var opened := SB.open_scene(MAIN)
	var main: Node = opened.root
	if main.has_node("IsoView"):
		print("main.tscn: skipped (has IsoView)")
		main.free()
		return
	var view := SB.unique(SB.instance("res://scenes/iso_view.tscn"))
	SB.put(main, view, "IsoView", main.get_node("Levi").get_index() + 1)
	for fx: String in ["Fx", "HitFx"]:  # hit sparks and slash trails over the sprites
		(main.get_node(fx) as Node2D).z_index = 2
	var refs: Array = opened.refs.duplicate()
	refs.append("res://scenes/iso_view.tscn")
	_save(main, MAIN, {"overwrite": true, "expected_refs": refs})
