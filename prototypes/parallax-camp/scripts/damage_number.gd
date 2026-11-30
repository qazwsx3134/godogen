extends Label
## Maple-style damage pop (spec §8): punches in big, bounces, holds, then floats up and fades. Frees itself.
## Lives in UI space so it stays crisp; `to_ui` maps its world anchor to the screen every frame, so it follows
## the monster while the camera moves.

const STYLES := {
	"dmg": {"color": Color(1.0, 0.8, 0.25), "outline": Color(0.33, 0.13, 0.02), "size": 1.0},
	"crit": {"color": Color(1.0, 0.4, 0.2), "outline": Color(0.32, 0.02, 0.02), "size": 1.45},
	"hurt": {"color": Color(0.86, 0.48, 1.0), "outline": Color(0.2, 0.02, 0.26), "size": 1.0},
	"heal": {"color": Color(0.52, 1.0, 0.45), "outline": Color(0.04, 0.2, 0.04), "size": 0.9},
	"exp": {"color": Color(0.72, 0.92, 1.0), "outline": Color(0.04, 0.12, 0.22), "size": 0.7},
	"meso": {"color": Color(1.0, 0.86, 0.32), "outline": Color(0.25, 0.16, 0.02), "size": 0.7},
	"level": {"color": Color(1.0, 0.96, 0.45), "outline": Color(0.35, 0.18, 0.0), "size": 1.3},
	"skill": {"color": Color(1.0, 0.6, 0.85), "outline": Color(0.3, 0.02, 0.18), "size": 1.2},
	"skillname": {"color": Color(1.0, 0.95, 0.8), "outline": Color(0.3, 0.15, 0.05), "size": 0.6},
	"buff": {"color": Color(0.6, 0.95, 1.0), "outline": Color(0.02, 0.15, 0.3), "size": 0.7},
	"heavy": {"color": Color(1.0, 0.35, 0.35), "outline": Color(0.3, 0.0, 0.05), "size": 1.4},
	"poison": {"color": Color(0.6, 0.95, 0.35), "outline": Color(0.08, 0.2, 0.02), "size": 0.85},
	"mana": {"color": Color(0.5, 0.7, 1.0), "outline": Color(0.02, 0.06, 0.25), "size": 0.9},
}

@export var punch := 1.6  ## starting scale multiple
@export var pop_height := 24.0  ## UI pixels
@export var settle_drop := 9.0
@export var hold := 0.35
@export var rise := 54.0
@export var fade := 0.4

var anchor := Vector2.ZERO
var lift := 0.0
var to_ui: Callable


func pop(value: String, at_world: Vector2, style := "dmg", delay := 0.0, mapper := Callable()) -> void:
	var st: Dictionary = STYLES[style]
	anchor = at_world
	to_ui = mapper
	text = value
	add_theme_color_override("font_color", st.color)
	add_theme_color_override("font_outline_color", st.outline)
	size = get_minimum_size()
	pivot_offset = size / 2.0
	var base := Vector2.ONE * float(st.size)
	scale = base * punch
	modulate.a = 0.0
	rotation = randf_range(-0.2, 0.2) if style == "crit" else 0.0
	_place()
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(self, "modulate:a", 1.0, 0.03)
	t.parallel().tween_property(self, "scale", base, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "rotation", 0.0, 0.14)
	t.parallel().tween_property(self, "lift", pop_height, 0.1).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "lift", pop_height - settle_drop, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_interval(hold)
	t.tween_property(self, "lift", pop_height - settle_drop + rise, fade).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(self, "modulate:a", 0.0, fade).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


func _process(_delta: float) -> void:
	_place()


func _place() -> void:
	var at: Vector2 = to_ui.call(anchor) if to_ui.is_valid() else anchor
	position = at - pivot_offset - Vector2(0, lift)
