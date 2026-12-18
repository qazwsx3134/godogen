extends Node2D
## Each drop keeps its original roll until the hunter comes within reach.
signal collected
var _shine := 0.0
var _rare := false
var _rarity := "common"
var _ring_color := Color("ffe195d8")
var reduced_motion := false
const REACH := Vector2(82, 42)
const LIFETIME := 120.0
var _hunter: Node2D
var _landing: Vector2
var _claim: Callable
var _age := 0.0
var _retry_at := 0.32


func launch(at: Vector2, offset_x: float, hunter: Node2D, icon: Texture2D, tint: Color,
		rare: bool, claim: Callable, rarity := "common") -> void:
	_hunter = hunter
	_claim = claim
	_rarity = rarity
	position = at + Vector2.UP * 12
	_landing = at + Vector2(offset_x, -15)
	$Icon.texture = icon
	$Icon.scale = Vector2.ONE * (19.0 / maxf(icon.get_width(), icon.get_height()))
	$Icon.modulate = tint
	_rare = rare or rarity in ["rare", "epic", "legendary"]
	_apply_rarity_visuals(rare, rarity)
	if reduced_motion:
		position = _landing
		return
	var start := position
	var arc := start.lerp(_landing, 0.5) + Vector2.UP * (52.0 if rarity == "legendary" else 40.0)
	create_tween().tween_method(func(k: float): position = start.bezier_interpolate(arc, arc, _landing, k), 0.0, 1.0, 0.30)


func _apply_rarity_visuals(rare: bool, rarity: String) -> void:
	var beam: Polygon2D = $Beam
	var show_beam := rare
	var col := Color("ffdf52")
	var w_bot := 2.0
	var w_top := 4.0
	var h := 35.0
	match rarity:
		"uncommon":
			show_beam = false
			_ring_color = Color("5be38ce0")
		"rare":
			show_beam = true
			col = Color("5ab4ff")
			_ring_color = Color("5ab4ffe8")
			w_bot = 2.5
			w_top = 5.5
			h = 56.0
		"epic":
			show_beam = true
			col = Color("d27bff")
			_ring_color = Color("d27bfff0")
			w_bot = 3.5
			w_top = 8.0
			h = 108.0
		"legendary":
			show_beam = true
			col = Color("ffaa33")
			_ring_color = Color("ffca55ff")
			w_bot = 5.0
			w_top = 12.0
			h = 175.0
		_:
			_ring_color = Color("ffe195d8")
	beam.visible = show_beam
	if show_beam:
		beam.polygon = PackedVector2Array([Vector2(-w_bot, 0), Vector2(-w_top, -h), Vector2(w_top, -h), Vector2(w_bot, 0)])
		var top_col := Color(col.r, col.g, col.b, 0.0)
		var bot_col := Color(col.r, col.g, col.b, 0.92 if rarity == "legendary" else 0.78)
		beam.vertex_colors = PackedColorArray([bot_col, top_col, top_col, bot_col])
		if not reduced_motion:
			beam.scale = Vector2(1.4, 0.1)
			create_tween().tween_property(beam, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	if _age < 0.32:
		return
	if not reduced_motion:
		position.y = _landing.y + sin(_age * 3.8) * 1.5
		if _rarity in ["rare", "epic", "legendary"]:
			queue_redraw()
	if _age < _retry_at or not is_instance_valid(_hunter):
		return
	if ((_hunter.position - (_landing + Vector2.DOWN * 15)) / REACH).length_squared() > 1.0:
		return
	if not _claim.call():
		_retry_at = _age + 1.0
		return
	set_physics_process(false)
	if reduced_motion:
		collected.emit()
		queue_free()
		return
	var t := create_tween()
	t.tween_method(_magnet, 0.0, 1.0, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(_arrive)
	t.tween_method(_sparkle, 1.0, 0.0, 0.16)
	t.tween_callback(queue_free)


func _arrive() -> void:
	$Icon.hide()
	$Beam.hide()
	scale = Vector2.ONE
	collected.emit()


func _sparkle(amount: float) -> void:
	_shine = amount
	if is_instance_valid(_hunter):
		position = _hunter.position + Vector2.UP * 16
	queue_redraw()


func _magnet(k: float) -> void:
	if is_instance_valid(_hunter):
		position = _landing.lerp(_hunter.position + Vector2.UP * 16, k) + Vector2.UP * sin(PI * k) * 12
	scale = Vector2.ONE * lerpf(1.0, 0.45, k)


func _draw() -> void:
	if not $Icon.visible:
		var tint := Color("a9fff4") if _rare else Color("ffdf83")
		tint.a = _shine
		for i in (8 if _rare else 5):
			var ray := Vector2.UP.rotated(TAU * i / (8 if _rare else 5))
			var radius := (1.0 - _shine) * 14.0 + 5.0
			draw_line(ray * radius, ray * (radius + 6.0 * _shine), tint, 1.5)
		return
	# A small dark halo keeps coins and pale item sprites distinct against flowers.
	draw_circle(Vector2.ZERO, 10.0, Color("271629b0"))
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, _ring_color, 1.5 if _rarity in ["rare", "epic", "legendary"] else 0.8)
	if _rarity in ["rare", "epic", "legendary"]:
		var pulse := 1.0 + 0.18 * sin(_age * 6.5)
		var outer := Color(_ring_color.r, _ring_color.g, _ring_color.b, 0.62)
		draw_arc(Vector2.ZERO, 13.5 * pulse, 0.0, TAU, 28, outer, 1.3)
		var core_h := 165.0 if _rarity == "legendary" else (96.0 if _rarity == "epic" else 48.0)
		draw_line(Vector2.ZERO, Vector2(0, -core_h), Color(1.0, 0.98, 0.9, 0.55 if _rarity == "legendary" else 0.35), 2.0 if _rarity == "legendary" else 1.2)
		if _rarity == "legendary":
			draw_arc(Vector2.ZERO, 19.0 * pulse, 0.0, TAU, 32, Color(1.0, 0.88, 0.45, 0.45), 1.4)
		if _age >= 0.28 and _age < 0.70:
			var burst_t := (_age - 0.28) / 0.42
			var br := lerpf(10.0, 38.0 if _rarity == "legendary" else 26.0, burst_t)
			draw_arc(Vector2.ZERO, br, 0.0, TAU, 32, Color(_ring_color.r, _ring_color.g, _ring_color.b, (1.0 - burst_t) * 0.85), 2.0)
