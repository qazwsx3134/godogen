extends Control
## The talent star map (Game.STARS). Each child of %Stars is a star named by its id; lines follow the links.
## Tap a star to read it, tap 點亮 to spend a star point of its weapon region (ranked stars take several). Lit stars glow in their region's
## colour, stars that can be lit now are outlined white, the rest stay dark.

signal closed

## Hues kept clear of the rarity colours (grey / green / blue / purple / orange): teal, lime-yellow and red.
const REGION_COLORS: Dictionary = {"core": Color("e8d8a0"), "sword": Color("4fd8c8"), "blades": Color("dfe35c"),
	"great": Color("ff6a6a")}
## The effect line on each star, short enough for the pill (Game.STATS has the long form for the detail panel).
const SHORT_STATS: Dictionary = {"atk_pct": "攻擊 +%d%%", "hp_pct": "生命 +%d%%", "crit": "暴擊 +%d%%", "haste": "攻速 +%d%%",
	"move": "移速 +%d%%", "cdr": "冷卻 -%d%%", "leech": "吸血 %d%%", "dodge": "閃避 %d%%", "guard": "減傷 %d%%",
	"knock": "擊退 +%d%%", "skill_dmg": "技傷 +%d%%", "boss_dmg": "對王 +%d%%"}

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
	if selected.is_empty():  # start on a star that can be lit now, so the first tap is already useful
		for star: Button in %Stars.get_children():
			if Game.can_light(String(star.name)):
				selected = String(star.name)
				break
	refresh()
	%CloseButton.grab_focus(true)


func refresh() -> void:
	for star: Button in %Stars.get_children():
		var id: String = star.name
		var data: Dictionary = Game.STARS[id]
		var ranked: bool = Game.star_ranks(id) > 1
		var effect: String = "旅程的起點" if data.stat.is_empty() else SHORT_STATS[data.stat] % data.value + ("/階" if ranked else "")
		star.text = "%s\n%s" % [data.name if not ranked else "%s %d/%d" % [data.name, Game.star_rank(id), Game.star_ranks(id)], effect]
		var color: Color = REGION_COLORS[data.region]
		if Game.star_lit(id):
			star.modulate = color.lightened(0.3)
		elif Game.can_light(id):
			star.modulate = Color.WHITE
		else:  # out of reach: dimmed, but its text still reads (about 5:1 on the backdrop)
			star.modulate = color.lerp(Color(0.8, 0.8, 0.86), 0.45) * 0.8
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
