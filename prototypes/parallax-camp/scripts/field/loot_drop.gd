extends Node2D
## A visual receipt for an already credited reward. Leaving the map simply discards the animation.
signal collected
var _hunter: Node2D
var _landing: Vector2

func launch(at: Vector2, offset_x: float, hunter: Node2D, icon: Texture2D, tint: Color, rare: bool) -> void:
	_hunter = hunter
	position = at + Vector2.UP * 12
	_landing = at + Vector2(offset_x, -5)
	$Icon.texture = icon
	$Icon.scale = Vector2.ONE * (12.0 / maxf(icon.get_width(), icon.get_height()))
	$Icon.modulate = tint
	$Beam.visible = rare
	var start := position
	var arc := start.lerp(_landing, 0.5) + Vector2.UP * 40
	var t := create_tween()
	t.tween_method(func(k: float) -> void: position = start.bezier_interpolate(arc, arc, _landing, k), 0.0, 1.0, 0.32)
	t.tween_interval(0.4)
	t.tween_method(_magnet, 0.0, 1.0, 0.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: collected.emit(); queue_free())

func _magnet(k: float) -> void:
	if is_instance_valid(_hunter):
		position = _landing.lerp(_hunter.global_position + Vector2.UP * 16, k) + Vector2.UP * sin(PI * k) * 12
	scale = Vector2.ONE * lerpf(1.0, 0.45, k)
