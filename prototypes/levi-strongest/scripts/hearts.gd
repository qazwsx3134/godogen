extends Control
## Player HP as a row of drawn hearts (original shape). Size and spacing are exports.

@export var heart_size := 22.0
@export var spacing := 6.0
@export var full_color := Color(0.92, 0.22, 0.25)
@export var empty_color := Color(0.15, 0.1, 0.1, 0.6)

var current := 5
var maximum := 5


func set_hp(value: int, max_value: int) -> void:
	current = value
	maximum = max_value
	custom_minimum_size = Vector2(maximum * (heart_size + spacing), heart_size)
	queue_redraw()


const HEART = preload("res://assets/art/icons/heart.png")


func _draw() -> void:
	for i in maximum:
		var r := Rect2(i * (heart_size + spacing) - 2.0, -2.0, heart_size + 4.0, heart_size + 4.0)
		draw_texture_rect(HEART, r, false, Color.WHITE if i < current else Color(0.15, 0.12, 0.2, 0.75))

