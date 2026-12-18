extends RefCounted
## Crack decal for wall and tree impacts: one small texture drawn once and shared by every crack (the 2D ground mark
## in combat_feedback.gd and the 2.5D surface decal in view3d.gd). Radial, so callers just rotate and scale it.

const SIZE := 96
const DARK := Color(0.07, 0.06, 0.05, 0.95)
const LIGHT := Color(1.0, 0.97, 0.9, 0.35)  ## lit lower edge, reads as carved

static var _texture: Texture2D


static func texture() -> Texture2D:
	if _texture == null:
		var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var c := Vector2(SIZE, SIZE) / 2.0
		for i: int in 7:
			_branch(img, rng, c, TAU * i / 7.0 + rng.randf_range(-0.3, 0.3), rng.randf_range(26.0, 44.0), 2)
		_line(img, c - Vector2(3, 0), c + Vector2(3, 0), 4)  # impact pit
		_texture = ImageTexture.create_from_image(img)
	return _texture


static func _branch(img: Image, rng: RandomNumberGenerator, from: Vector2, angle: float, length: float, width: int) -> void:
	var p := from
	var steps := int(length / 4.0)
	for s: Variant in steps:
		angle += rng.randf_range(-0.5, 0.5)
		var q := p + Vector2.from_angle(angle) * 4.0
		_line(img, p, q, width if s < steps / 2 else 1)
		if width > 1 and s == steps / 2:
			_branch(img, rng, q, angle + rng.randf_range(-0.9, 0.9), length * 0.45, 1)
		p = q


static func _line(img: Image, a: Vector2, b: Vector2, width: int) -> void:
	var n := int(a.distance_to(b)) + 1
	for i: int in n + 1:
		var p := a.lerp(b, float(i) / n)
		for ox: Variant in width:
			for oy: Variant in width:
				_put(img, int(p.x) + ox, int(p.y) + oy, DARK)
				if img.get_pixel(clampi(int(p.x) + ox, 0, SIZE - 1), clampi(int(p.y) + oy + 1, 0, SIZE - 1)).a == 0.0:
					_put(img, int(p.x) + ox, int(p.y) + oy + 1, LIGHT)


static func _put(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		img.set_pixel(x, y, color)
