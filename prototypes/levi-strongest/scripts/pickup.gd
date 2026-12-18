extends Node2D
## A titan drop lying in the arena: a gas canister, a spare blade or a gear crate (`item` = {id, rarity}).
## Supplies can be touched. Equipment returns during the clear sweep.
## Drawn as simple original icons; it bobs so it reads as collectable.

const Armory = preload("res://scripts/armory.gd")
const Look = preload("res://scripts/look.gd")

@export var kind := &"gas"  ## &"gas", &"blade" or &"gear"
var item := {}

const TRAVEL := 0.46
var start := Vector2.ZERO
var delay := 0.0
var grace := 0.0
var progress := 0.0
var _t := 0.0


func pull(elapsed: float, target: Vector2) -> bool:
	progress = clampf((elapsed - delay) / TRAVEL, 0.0, 1.0)
	var arc := sin(PI * progress)
	position = start.lerp(target, progress * progress) + (target - start).normalized().orthogonal() * arc * 16.0
	if not Look.in_3d:
		position.y -= arc * 36.0
	return progress >= 1.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if Look.in_3d:  # the 2.5D view shows a model; keep a glow ring on the ground
		var color: Color = Armory.RARITY_COLORS[item.get("rarity", 0)] if kind == &"gear" else Color(0.8, 0.95, 1.0)
		draw_arc(Vector2.ZERO, 12.0, 0.0, TAU, 20, Color(color, 0.5 + 0.3 * sin(_t * 6.0)), 2.5)
		return
	var bob := Vector2(0, sin(_t * 4.0) * 2.0)
	draw_circle(Vector2(0, 8), 9.0, Color(0, 0, 0, 0.25))
	draw_circle(bob, 13.0, Color(1, 1, 1, 0.12 + 0.08 * sin(_t * 6.0)))
	if kind == &"gear":
		var color: Color = Armory.RARITY_COLORS[item.get("rarity", 0)]
		draw_circle(bob, 15.0, Color(color, 0.25 + 0.15 * sin(_t * 6.0)))
		draw_rect(Rect2(bob + Vector2(-8, -6), Vector2(16, 12)), Color(0.45, 0.32, 0.2))
		draw_rect(Rect2(bob + Vector2(-8, -6), Vector2(16, 12)), color, false, 2.0)
		draw_rect(Rect2(bob + Vector2(-2, -2), Vector2(4, 4)), color)
	elif kind == &"gas":
		draw_rect(Rect2(bob + Vector2(-5, -8), Vector2(10, 16)), Color(0.55, 0.7, 0.8))
		draw_rect(Rect2(bob + Vector2(-3, -11), Vector2(6, 3)), Color(0.3, 0.35, 0.4))
		draw_rect(Rect2(bob + Vector2(-5, -1), Vector2(10, 2)), Color(0.85, 0.95, 1.0))
	else:
		for x: float in [-3.0, 3.0]:
			draw_colored_polygon(PackedVector2Array([bob + Vector2(x - 1.5, 9), bob + Vector2(x + 1.5, 9),
				bob + Vector2(x + 1.5, -6), bob + Vector2(x, -10), bob + Vector2(x - 1.5, -6)]), Color(0.9, 0.95, 1.0))
		draw_rect(Rect2(bob + Vector2(-6, 6), Vector2(12, 3)), Color(0.35, 0.3, 0.25))
