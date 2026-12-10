extends Control
## Ultimate cut-in for the spin skill (scenes/spin_cut_in.tscn): the screen dims and flashes, a slanted banner sweeps
## in, the title slams down, then the banner leaves and the node frees itself. Real time; combat is slowed meanwhile
## by combat_feedback.gd. Layout lives in the scene; this only animates offsets, scale and alpha.

@export var hold := 0.4

@onready var dim: ColorRect = %Dim
@onready var flash: ColorRect = %Flash
@onready var strip: Control = %Strip
@onready var title: Label = %Title


func _ready() -> void:
	var home := strip.position
	var width := get_viewport_rect().size.x * 1.4
	strip.position.x = home.x - width
	title.pivot_offset = title.size / 2.0
	title.scale = Vector2.ONE * 2.2
	title.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.18).from(0.7)
	t.parallel().tween_property(dim, "color:a", 0.4, 0.12).from(0.0)
	t.parallel().tween_property(strip, "position:x", home.x, 0.14).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.tween_property(title, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(title, "modulate:a", 1.0, 0.08)
	t.tween_interval(hold)
	t.tween_property(strip, "position:x", home.x + width, 0.16).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(dim, "color:a", 0.0, 0.16)
	t.finished.connect(queue_free)
