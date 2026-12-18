extends Control
## Hub (docs/chapter-flow.md): top bar with account level, EXP and stamina; five tabs along the bottom
## (商店｜裝備｜戰役｜天賦｜設定, 戰役 in the middle and selected on open). The chapter tab picks a chapter and starts a
## run for 5 stamina. Equipment and talents are the existing inventory and talent tree screens, without close buttons.

const Talents = preload("res://scripts/talents.gd")
const Armory = preload("res://scripts/armory.gd")
const Profile = preload("res://scripts/profile.gd")
const Chapters = preload("res://scripts/chapters.gd")
const CHAPTER_ART := [preload("res://assets/art/ui/chapter1.png"), preload("res://assets/art/ui/chapter2.png"), preload("res://assets/art/ui/chapter3.png")]
const Main = preload("res://scripts/main.gd")
const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const BATTLE := "res://scenes/main.tscn"
const TABS := ["Shop", "Gear", "Chapter", "Talent", "Settings"]

var talents: RefCounted = Talents.new()
var armory: RefCounted = Armory.new()
var profile: RefCounted = Profile.new()
var tab := "Chapter"
var _last_top_key := ""

@onready var talent_page: Control = %TalentPage
@onready var gear_page: Control = %GearPage


func _ready() -> void:
	talents.load_save()
	armory.load_save()
	profile.load_save(now())
	profile.chapter = clampi(profile.chapter, 0, profile.unlocked - 1)
	for t: String in TABS:
		get_node("%" + t + "Tab").pressed.connect(show_tab.bind(t))
	%PrevButton.pressed.connect(_step_chapter.bind(-1))
	%NextButton.pressed.connect(_step_chapter.bind(1))
	%StartButton.pressed.connect(start)
	talent_page.get_node("%CloseButton").hide()
	talent_page.get_node("%GearButton").hide()
	gear_page.get_node("%CloseButton").hide()
	_add_dev_panel()
	show_tab("Chapter")


static func now() -> int:
	return int(Time.get_unix_time_from_system())


func _process(_delta: float) -> void:
	profile.regen(now())
	_refresh_top()


func show_tab(t: String) -> void:
	tab = t
	for name: String in TABS:
		get_node("%" + name + "Page").visible = name == t
		get_node("%" + name + "Tab").button_pressed = name == t
	match t:
		"Talent": talent_page.open(talents, "天賦")
		"Gear": gear_page.open(armory, talents)
		"Chapter": _refresh_chapter()


func _refresh_top() -> void:
	var wait: int = profile.next_stamina_in(now())
	var key := "%d|%d|%d|%d|%d|%d" % [profile.level, profile.exp, profile.stamina, wait, profile.chapter, profile.unlocked]
	if key == _last_top_key:
		return
	_last_top_key = key
	%LevelLabel.text = "LV.%02d" % profile.level
	%ExpBar.max_value = Profile.exp_to_next(profile.level)
	%ExpBar.value = profile.exp
	%StaminaLabel.text = "%d/%d" % [profile.stamina, Profile.STAMINA_MAX]
	%StaminaTimer.text = "" if wait <= 0 else "+1　%d:%02d" % [wait / 60, wait % 60]
	%StartButton.disabled = profile.chapter >= profile.unlocked or profile.stamina < Profile.STAMINA_COST


func _refresh_chapter() -> void:
	var ch: int = profile.chapter
	var locked: bool = ch >= profile.unlocked
	%ChapterName.text = Chapters.chapter_name(ch)
	%ChapterArt.texture = CHAPTER_ART[mini(ch, CHAPTER_ART.size() - 1)]
	%ChapterArt.modulate = Color(0.45, 0.45, 0.5) if locked else Color.WHITE
	%LockedCover.visible = locked
	%Backdrop.texture = %ChapterArt.texture
	var best: int = profile.best_stage(ch)
	%BestLabel.text = "通關上一章解鎖" if locked else ("最佳紀錄　第 %d／%d 關" % [best, Chapters.stage_count(ch)] if best > 0 else "還沒挑戰過")
	%PrevButton.disabled = ch <= 0
	%NextButton.disabled = ch >= Chapters.count() - 1
	_refresh_top()


func _step_chapter(delta: int) -> void:
	profile.chapter = clampi(profile.chapter + delta, 0, Chapters.count() - 1)
	profile.save()
	_refresh_chapter()


## Spends stamina and opens the battle for the shown chapter. Returns false when not allowed.
func start() -> bool:
	if profile.chapter >= profile.unlocked or not profile.spend_stamina(now()):
		_refresh_top()
		return false
	profile.save()
	Main.chapter = profile.chapter
	Main.autostart = true
	get_tree().change_scene_to_file(BATTLE)
	return true


func _add_dev_panel() -> void:
	if not DevPanel.available():
		return
	var panel := (load("res://addons/godot_dev_panel/dev_panel.tscn") as PackedScene).instantiate() as DevPanel
	add_child(panel)
	panel.add_action("Hub", "補滿體力（會存檔）", func() -> void:
		profile.stamina = Profile.STAMINA_MAX
		profile.save())
	panel.add_action("Hub", "帳號經驗 +50（升級給天賦點，會存檔）", func() -> void:
		talents.points += profile.add_exp(50)
		talents.save()
		profile.save())
	panel.add_action("Hub", "解鎖全部章節（會存檔）", func() -> void:
		profile.unlocked = Chapters.count()
		profile.save()
		_refresh_chapter())
	panel.add_action("Hub", "天賦全滿（會存檔）", func() -> void:
		talents.unlock_all()
		talents.save())
	panel.add_action("Hub", "每種裝備各給 3 件 N（會存檔）", func() -> void:
		for id: StringName in Armory.ITEMS:
			armory.add(id, 0, 3)
		armory.save())
