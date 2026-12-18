extends Node2D
## Blade afterimage on a hit (presentation only, real time): a thin curved blade sweeps across the target, leaving a
## row of fading ghost copies behind it, then the whole trail fades. Spawned by CombatFeedback at the titan.
## Placeholder until the slash animation exists. Look values are exports: tune them in slash_trail.tscn.

@export var sweep := 2.2  ## radians the blade travels across the front
@export var sweep_time := 0.1
@export var fade_time := 0.22
@export var ghosts := 6
@export var blade_length := 0.7  ## radians of arc covered by one blade image
@export var thickness := 12.0
@export var core_color := Color(1.0, 1.0, 1.0)
@export var edge_color := Color(0.6, 0.85, 1.0)
@export var dull_color := Color(0.72, 0.7, 0.66)

var direction := Vector2.RIGHT  ## Levi's travel direction at the hit
var radius := 40.0
var side := 1.0  ## +1 / -1: alternate the swing so consecutive cuts cross
var dull := false
var heavy := false  ## kills: thicker, more ghosts
var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= sweep_time + fade_time:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var progress := clampf(_age / sweep_time, 0.0, 1.0)
	var fade := 1.0 - clampf((_age - sweep_time) / fade_time, 0.0, 1.0)
	var head := -sweep / 2.0 + sweep * ease(progress, 0.4)
	var count := ghosts + (3 if heavy else 0)
	var step := sweep / float(count + 2)
	var width := thickness * (1.5 if heavy else 1.0)
	var tint := dull_color if dull else edge_color
	# The arc's center sits behind the hit point, so the blade cuts straight through the target.
	var center := -direction * radius * 0.85
	# The cut line left behind: a thin bright arc over the part already swept.
	var cut := PackedVector2Array()
	for j: int in 17:
		var a := lerpf(-sweep / 2.0, head, float(j) / 16.0) * side
		cut.append(center + direction.rotated(a) * radius)
	draw_polyline(cut, Color(core_color if not dull else dull_color, 0.85 * fade), 2.0 + 1.5 * fade, true)
	for i: int in range(count, -1, -1):
		var a := head - step * i
		if a < -sweep / 2.0 - 0.01:
			continue
		var k := 1.0 - float(i) / (count + 1)
		var color := (dull_color if dull else core_color).lerp(tint, 1.0 - k)
		color.a = fade * (1.0 if i == 0 else 0.75 * k)
		_blade(center, a, width * (1.0 if i == 0 else 0.6 + 0.4 * k), color)


## One blade image: a crescent sliver along the arc, thick in the middle and sharp at both ends.
func _blade(center: Vector2, at: float, width: float, color: Color) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var steps := 8
	for j: int in steps + 1:
		var t := float(j) / steps
		var a := (at - blade_length * (1.0 - t)) * side
		var d := direction.rotated(a)
		var w := width * sin(t * PI) * (0.4 + 0.6 * t)  # heavier toward the leading tip
		outer.append(center + d * (radius + w * 0.5))
		inner.append(center + d * (radius - w * 0.5))
	inner.reverse()
	draw_colored_polygon(outer + inner, color)
