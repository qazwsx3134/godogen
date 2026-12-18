extends CanvasLayer
## Battle overlay: hearts, gas/blade gauge, stage label and run EXP bar, pause button, spin skill button, banner,
## damage flash, and the skill choice / revive / pause / results screens. Forwards presses as signals; owns no run or
## combat decisions.

signal pause_pressed
signal view_pressed  ## the 3D view's camera button: over the shoulder <-> straight down
signal resume_pressed
signal quit_pressed
signal continue_pressed
signal skill_pressed
signal choice_picked(id: String)
signal revive_pressed
signal give_up_pressed

const CardScene = preload("res://scenes/choice_card.tscn")
const CutIn = preload("res://scenes/spin_cut_in.tscn")

@onready var banner: Label = %Banner
@onready var hearts: Control = %Hearts
@onready var gear: Control = %Gear
@onready var skill: Button = %SkillButton
@onready var flash: ColorRect = %DamageFlash
@onready var pause_panel: Control = %PausePanel
@onready var results_panel: Control = %ResultsPanel
@onready var choice_panel: Control = %ChoicePanel
@onready var revive_panel: Control = %RevivePanel

var _banner_left := 0.0


func _ready() -> void:
	%PauseButton.pressed.connect(pause_pressed.emit)
	%ViewButton.pressed.connect(view_pressed.emit)
	%ResumeButton.pressed.connect(resume_pressed.emit)
	%QuitButton.pressed.connect(quit_pressed.emit)
	%ContinueButton.pressed.connect(continue_pressed.emit)
	%ReviveButton.pressed.connect(revive_pressed.emit)
	%GiveUpButton.pressed.connect(give_up_pressed.emit)
	skill.pressed.connect(skill_pressed.emit)
	hide_overlays()


func _process(delta: float) -> void:
	if _banner_left > 0.0:
		_banner_left -= delta
		if _banner_left <= 0.0:
			banner.hide()
	if flash.color.a > 0.0:
		flash.color.a = maxf(flash.color.a - delta * 1.5, 0.0)


func hide_overlays() -> void:
	for panel: Control in [pause_panel, results_panel, choice_panel, revive_panel, banner]:
		panel.hide()


const TURN_HINT := "按住拖曳，放開改線"


const FIRST_PASS_HINT := "直飛接第二隻・也可拖曳改線"


func show_relay_hint(open: bool, first_pass: bool) -> void:
	if open:
		show_banner(FIRST_PASS_HINT if first_pass else TURN_HINT, 0.0)
	elif banner.text in [TURN_HINT, FIRST_PASS_HINT]:
		banner.hide()


func show_banner(text: String, seconds: float) -> void:
	banner.text = text
	banner.show()
	_banner_left = seconds


## The spin ultimate's banner (scenes/spin_cut_in.tscn); it frees itself.
func play_cut_in() -> void:
	add_child(CutIn.instantiate())


func show_stage(text: String) -> void:
	var parts := text.split("　")
	%StageLabel.text = "%s\n%s   %s" % [parts[1], parts[0], parts[2]] if parts.size() == 3 else text


func show_run_exp(level: int, exp: int, need: int) -> void:
	%RunLevel.text = "LV.%02d" % level
	%RunExp.max_value = need
	%RunExp.value = exp


func set_hp(current: int, maximum: int) -> void:
	hearts.set_hp(current, maximum)


func show_gear(gas_fraction: float, sharpness: float, spares: int, energy_fraction: float, skill_ready: bool, spin_fraction: float) -> void:
	gear.show_gear(gas_fraction, sharpness, spares)
	skill.show_energy(energy_fraction, skill_ready, spin_fraction)


func flash_damage() -> void:
	flash.color.a = 0.35


## The camera button shows the current 3D camera; hidden in the 2D view.
func set_view_mode(top: bool, shown := true) -> void:
	%ViewButton.visible = shown
	%ViewButton.text = "視角　俯視" if top else "視角　越肩"


func set_paused(paused: bool, best_combo := 0, skills: Array[String] = []) -> void:
	%PauseButton.focus_mode = Control.FOCUS_NONE if paused else Control.FOCUS_ALL
	pause_panel.visible = paused
	if paused:
		%ResumeButton.grab_focus()
	else:
		%PauseButton.grab_focus(true)
	%BestLabel.text = "最高 %d 連斬" % best_combo
	%SkillList.text = "本局技能\n" + ("\n".join(skills) if not skills.is_empty() else "（還沒有）")


## cards: [{id, name, desc}]
func show_choices(header: String, cards: Array) -> void:
	%ChoiceHeader.text = header
	banner.hide()
	for c: Variant in %Cards.get_children():
		c.queue_free()
	for card: Dictionary in cards:
		var node := CardScene.instantiate()
		%Cards.add_child(node)
		node.setup(card.id, card.name, card.desc, card.get("icon"))
		node.picked.connect(func(id: String) -> void:
			choice_panel.hide()
			choice_picked.emit(id))
	choice_panel.show()


func show_revive() -> void:
	revive_panel.show()


func hide_revive() -> void:
	revive_panel.hide()


func show_results(title: String, stats: String) -> void:
	hide_overlays()
	%ResultTitle.text = title
	%ResultStats.text = stats
	results_panel.show()
