extends Control
## The talent star map (Game.STARS). Each child of %Stars is a star named by its id; lines follow the links.
## Tap a star to read it, tap 點亮 to spend a star point of its weapon region (ranked stars take several). Lit stars glow in their region's
## colour, stars that can be lit now are outlined white, the rest stay dark.

signal closed

const REGION_COLORS: Dictionary = {"core": Color("e8d8a0"), "sword": Color("6aa8ff"), "blades": Color("6ae0a0"),
	"great": Color("ff8a5a")}

var selected: String = ""


func _ready() -> void:
	for star: Button in %Stars.get_children():
		star.pressed.connect(_select.bind(String(star.name)))
	%LightButton.pressed.connect(_light)
	%CloseButton.pressed.connect(func() -> void:
		visible = false
		closed.emit())
	%Lines.draw.connect(_draw_lines)
	Game.changed.connect(refresh)
	refresh()


func open() -> void:
	visible = true
	refresh()


func refresh() -> void:
	for star: Button in %Stars.get_children():
		var id: String = star.name
		var data: Dictionary = Game.STARS[id]
		star.text = data.name if Game.star_ranks(id) == 1 else "%s %d/%d" % [data.name, Game.star_rank(id), Game.star_ranks(id)]
		var color: Color = REGION_COLORS[data.region]
		if Game.star_lit(id):
			star.modulate = color.lightened(0.3)
		elif Game.can_light(id):
			star.modulate = Color.WHITE
		else:
			star.modulate = color.darkened(0.55)
		star.button_pressed = id == selected
	var parts: Array = []
	for type: String in Game.WEAPON_ORDER:
		parts.append("%s ★%d" % [Game.WEAPONS[type].name, Game.star_free(type)])
	%PointsLabel.text = "可用星點\n" + "　".join(parts)
	if selected.is_empty():
		%StarDetail.text = "點選星星查看"
		%LightButton.disabled = true
	else:
		var data: Dictionary = Game.STARS[selected]
		var region: String = "" if data.region == "core" else "（%s區）" % Game.WEAPONS[data.region].name
		%StarDetail.text = "%s%s\n%s\n%s" % [data.name, region, Game.star_text(selected),
			"已點亮" if Game.star_lit(selected) else ("可以點亮" if Game.can_light(selected) else "需要相連的星與該區星點")]
		%LightButton.disabled = not Game.can_light(selected)
	%Lines.queue_redraw()


func _select(id: String) -> void:
	selected = id
	refresh()


func _light() -> void:
	if Game.light_star(selected):
		Game.save_game()
	refresh()


func _draw_lines() -> void:
	var lines: Control = %Lines
	for star: Button in %Stars.get_children():
		for link: String in Game.STARS[String(star.name)].links:
			var other: Button = %Stars.get_node(link)
			var lit: bool = Game.star_lit(star.name) and Game.star_lit(link)
			lines.draw_line(star.position + star.size * 0.5, other.position + other.size * 0.5,
				Color(1, 0.9, 0.6, 0.9) if lit else Color(1, 1, 1, 0.18), 3.0 if lit else 2.0)
