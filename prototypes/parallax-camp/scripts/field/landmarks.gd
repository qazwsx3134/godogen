extends RefCounted
## Rectangles reference the original, unmodified local world atlases.
const PARTS := {
	"birch": ["fb8b7", Rect2(0, 580, 355, 425)],
	"berries": ["fb8b7", Rect2(149, 272, 315, 158)],
	"mushrooms": ["fb8b7", Rect2(490, 338, 110, 109)],
	"house": ["97da4", Rect2(228, 1111, 110, 101)],
	"sign": ["97da4", Rect2(146, 1022, 69, 191)],
	"stone": ["84b3c", Rect2(384, 1153, 318, 410)],
	"portal": ["84b3c", Rect2(990, 1307, 257, 509)],
	"trunk": ["84b3c", Rect2(1310, 0, 682, 858)],
	"gate": ["84b3c", Rect2(400, 392, 583, 399)],
}
# One pattern per district. Only decorative sprites, never collision.
const ROUTES := {
	"town": [["house", 96], ["sign", 52], ["birch", 144], ["house", 72], ["berries", 43]],
	"summit": [["trunk", 342], ["house", 64], ["portal", 132], ["birch", 190]],
	"trail": [["sign", 45], ["berries", 39], ["birch", 124], ["mushrooms", 34]],
	"ridge": [["berries", 32], ["stone", 110], ["sign", 46]],
	"mushwood": [["trunk", 385], ["mushrooms", 65], ["birch", 172], ["mushrooms", 46]],
	"ruins": [["gate", 120], ["stone", 168], ["stone", 66]],
	"starfall": [["portal", 138], ["berries", 29], ["birch", 119]],
}


static func populate(map: Node2D, id: String) -> void:
	var entries: Array = ROUTES[id]
	var x := 56.0
	var i := 0
	while x < float(map.get_meta("width")):
		var entry: Array = entries[i % entries.size()]
		var part: Array = PARTS[entry[0]]
		var path := "res://art/placeholder_har/land_%s.webp" % part[0]
		if not ResourceLoader.exists(path):
			return
		var sprite := preload("res://scenes/maps/landmark.tscn").instantiate()
		sprite.texture = load(path)
		sprite.region_rect = part[1]
		sprite.scale = Vector2.ONE * float(entry[1]) / sprite.region_rect.size.y
		sprite.position = Vector2(x, 215 - entry[1] * 0.5)
		sprite.flip_h = i % 2 == 1
		sprite.modulate = Color("777fb2") if id == "starfall" else Color("dae0d4")
		map.add_child(sprite)
		x += 195.0 + (i * 73) % 142
		i += 1
