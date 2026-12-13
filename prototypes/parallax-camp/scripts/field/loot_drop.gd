extends Node2D
## Each drop keeps its original roll until the hunter comes within reach.
signal collected
var _shine := 0.0
var _rare := false
var reduced_motion := false
const REACH := Vector2(82, 42)
const LIFETIME := 120.0
var _hunter: Node2D
var _landing: Vector2
var _claim: Callable
var _age := 0.0
var _retry_at := 0.32


func launch(at: Vector2, offset_x: float, hunter: Node2D, icon: Texture2D, tint: Color, rare: bool, claim: Callable) -> void:
	_hunter = hunter
	_claim = claim
	position = at + Vector2.UP * 12
	_landing = at + Vector2(offset_x, -15)
	$Icon.texture = icon
	$Icon.scale = Vector2.ONE * (19.0 / maxf(icon.get_width(), icon.get_height()))
	$Icon.modulate = tint
	$Beam.visible = rare
	_rare = rare
	if reduced_motion:
		position = _landing
		return
	var start := position
	var arc := start.lerp(_landing, 0.5) + Vector2.UP * 40
	create_tween().tween_method(func(k: float): position = start.bezier_interpolate(arc, arc, _landing, k), 0.0, 1.0, 0.30)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	if _age < 0.32:
		return
	if not reduced_motion:
		position.y = _landing.y + sin(_age * 3.8) * 1.5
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
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 24, Color("ffe195d8"), 0.8)
