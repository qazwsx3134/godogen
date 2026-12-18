extends TacticalButton
## One talent in the radial tree: name, rank pips, effect, state styling, and JuicyButton feedback.

signal picked(id: StringName)

static var _state_styles := {}

var id := &""


func _ready() -> void:
	super._ready()
	pressed.connect(func() -> void: picked.emit(id))


func show_talent(talent_id: StringName, title: String, desc: String, rank: int, max_rank: int, buyable: bool, locked: bool) -> void:
	id = talent_id
	%Icon.texture = preload("res://scripts/icons.gd").get_icon(preload("res://scripts/icons.gd").TALENT[talent_id])
	%Name.text = title
	%Rank.text = "◆".repeat(rank) + "◇".repeat(max_rank - rank)
	%Desc.text = desc if not locked else "需要上一個天賦"
	disabled = not buyable
	modulate = Color(0.85, 0.88, 0.86, 0.55) if locked else Color.WHITE
	var visual_state := "locked" if locked else ("owned" if rank > 0 else ("buyable" if buyable else "unlocked"))
	_apply_state_style(visual_state)


func _apply_state_style(state_key: String) -> void:
	if _state_styles.is_empty():
		_state_styles = {
			"owned": _make_box(Color(0.11, 0.19, 0.14, 0.96), Color(0.82, 0.69, 0.41, 0.95), 2, 3),
			"buyable": _make_box(Color(0.11, 0.14, 0.13, 0.96), Color(0.76, 0.64, 0.38, 0.95), 2, 2),
			"unlocked": _make_box(Color(0.09, 0.11, 0.10, 0.94), Color(0.36, 0.43, 0.40, 0.85), 1, 2),
			"locked": _make_box(Color(0.06, 0.08, 0.07, 0.85), Color(0.20, 0.24, 0.22, 0.7), 1, 1),
		}
	var box: StyleBoxFlat = _state_styles[state_key]
	for s: Variant in ["normal", "disabled", "hover", "pressed"]:
		add_theme_stylebox_override(s, box)
	BezelFrame.attach(self, box.border_color, state_key == "owned", 8.0)


static func _make_box(bg: Color, border: Color, bw: int, top_w: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = border
	b.set_border_width_all(bw)
	b.border_width_top = top_w
	b.set_corner_radius_all(6)
	b.corner_detail = 1
	b.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	b.shadow_size = 3
	b.shadow_offset = Vector2(0, 2)
	b.anti_aliasing = true
	return b
