extends Control
## Town: climber sheet, gear, bag, gear detail (equip / enhance / reroll / salvage), the skill slots of the
## weapon in hand, healing crystals, the talent star map (%StarMap), the monument and the teleport gate to any
## unlocked floor. After a death the new life first picks one legacy of the fallen one (%LegacyPanel).

const DevPanel = preload("res://addons/godot_dev_panel/dev_panel.gd")
const ITEM_CARD_SCENE: PackedScene = preload("res://scenes/item_card.tscn")
const LEGACY_CARD_SCENE: PackedScene = preload("res://scenes/legacy_card.tscn")
const MOD_TAG_SCENE: PackedScene = preload("res://scenes/mod_tag.tscn")
const StarMapScript = preload("res://scripts/star_map.gd")  # for the region colours

var selected: Dictionary = {}

@onready var _slots: Dictionary = {"weapon": %WeaponSlot, "armor": %ArmorSlot, "charm": %CharmSlot}


func _ready() -> void:
	for slot: String in _slots:
		_slots[slot].pressed.connect(func() -> void: _select(Game.equipped.get(slot, {})))
	for button: Button in %SkillRow.get_children():
		button.pressed.connect(_on_skill.bind(button.get_index()))
	%RerollButton.pressed.connect(_on_reroll)
	%KeepButton.pressed.connect(func() -> void:
		if Game.toggle_keep(selected):
			Game.save_game())
	%MonumentButton.pressed.connect(func() -> void:
		%SoulPanel.visible = true
		refresh()
		%SoulClose.grab_focus(true))
	%SoulClose.pressed.connect(func() -> void:
		%SoulPanel.visible = false
		%MonumentButton.grab_focus(true))
	for card: Button in %UpgradeGrid.get_children():
		card.pressed.connect(func() -> void:
			if Game.buy_upgrade(String(card.name)):
				Game.save_game())
	for button: Button in %WeaponPick.get_children().filter(func(n: Node) -> bool: return n is Button):
		button.pressed.connect(func() -> void:
			Game.choose_start_weapon(String(button.name))
			Game.save_game())
	%StarButton.pressed.connect(%StarMap.open)
	%StarMap.closed.connect(refresh)
	%EquipButton.pressed.connect(_on_equip)
	%EnhanceButton.pressed.connect(_on_enhance)
	%SalvageButton.confirmed.connect(_on_salvage)
	%SalvageJunkButton.confirmed.connect(_on_salvage_junk)
	%UndoButton.pressed.connect(_on_undo_reroll)
	%BuyCrystal.pressed.connect(_on_buy_crystal)
	%PrevStage.pressed.connect(_pick_stage.bind(-1))
	%NextStage.pressed.connect(_pick_stage.bind(1))
	%StartButton.pressed.connect(_start)
	Game.changed.connect(refresh)
	refresh()
	_add_dev_panel()


func refresh() -> void:
	%HeroLabel.text = "第 %d 代攀登者　Lv %d" % [Game.generation, Game.level]
	%GoldLabel.text = "%d 金幣" % Game.gold
	%ShardLabel.text = "%d 碎晶" % Game.shards
	%StatsLabel.text = "攻擊 %d（每秒 %d）　生命 %d　暴擊 %d%%%s" % [
		int(Game.attack()), int(Game.attack() / Game.attack_interval()), Game.max_hp(), roundi(Game.crit_chance() * 100.0),
		"" if Game.bloodline.is_empty() else "　" + Game.BLOODLINES[Game.bloodline].name]
	%XpBar.value = float(Game.xp) / Game.xp_to_next() * 100.0
	for slot: String in _slots:
		_slots[slot].show_item(Game.equipped.get(slot, {}), Game.SLOT_NAMES[slot])

	var slots: Array = Game.slots()
	%SkillTitle.text = "%s　熟練 %d　技能槽位 %d / %d（點選裝上或卸下）" % [Game.weapon().name, Game.prof(), slots.size(), Game.SKILL_SLOTS]
	%SkillTitle.modulate = StarMapScript.REGION_COLORS[Game.weapon_type()].lerp(Color.WHITE, 0.3)
	var ids: Array[String] = Game.skills_of(Game.weapon_type())
	for button: Button in %SkillRow.get_children():
		var id: String = ids[button.get_index()]
		var skill: Dictionary = Game.SKILLS[id]
		button.text = skill.name if Game.skill_unlocked(id) else "%s\n熟練 %d" % [skill.name, skill.need]
		button.set_pressed_no_signal(slots.has(id))
		button.disabled = not slots.has(id) and slots.size() >= Game.SKILL_SLOTS
		if button.disabled and Game.skill_unlocked(id):
			button.text += "\n槽位已滿"
	var free: int = 0
	for type: String in Game.WEAPON_ORDER:
		free += Game.star_free(type)
	%StarButton.text = "天賦星圖" + ("　★%d 可用" % free if free > 0 else "")

	%CrystalLabel.text = "回復結晶 ×%d" % Game.crystals
	%BuyCrystal.text = _cost_text("購買", Game.crystal_cost(), Game.gold, "金幣", " ")
	%BuyCrystal.disabled = Game.gold < Game.crystal_cost()
	var ready: int = Game.ready_upgrades()
	%MonumentButton.text = "英魂碑　英魂 %d" % Game.souls
	%MonumentButton.tooltip_text = "%d 項可以升級" % ready if ready > 0 else ""
	%Badge.visible = ready > 0
	%Badge.text = str(ready)
	_show_souls()

	%BagLabel.text = "背包　%d / %d" % [Game.inventory.size(), Game.INVENTORY_CAP]
	var junk: int = Game.junk_items().size()
	%SalvageJunkButton.disarm()
	%SalvageJunkButton.text = "分解精良以下 ×%d" % junk
	%SalvageJunkButton.disabled = junk == 0
	var grid: GridContainer = %Grid
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for item: Dictionary in Game.inventory:
		var card: Button = ITEM_CARD_SCENE.instantiate()
		grid.add_child(card)
		card.show_item(item)
		card.pressed.connect(_select.bind(item))

	var info: Dictionary = Game.floor_data(Game.stage)
	%StageLabel.text = "第 %d 層" % Game.stage
	%FloorTitle.text = info.name
	%FloorInfo.text = "%s　推薦 Lv %d\n守層者：%s%s" % [Game.act(Game.stage).name, Game.expected_level(Game.stage), info.boss,
		"" if info.la.is_empty() or Game.la_claimed.has(Game.stage) else "\n終擊獎勵：%s" % info.la]
	for tag: Node in %ModList.get_children():
		%ModList.remove_child(tag)
		tag.queue_free()
	for m: String in Game.mods(Game.stage):
		var tag: Label = MOD_TAG_SCENE.instantiate()
		%ModList.add_child(tag)
		tag.text = "%s　%s" % [Game.MODS[m].name, Game.MODS[m].text]
	%FirstHint.visible = Game.seen_count("start") == 0
	%PrevStage.disabled = Game.stage <= 1
	%NextStage.disabled = Game.stage >= Game.stage_max
	_show_detail()
	_show_legacy()


func _show_legacy() -> void:
	%LegacyPanel.visible = not Game.pending_legacy.is_empty()
	if Game.pending_legacy.is_empty():
		return  # the old cards stay hidden: freeing the card whose press triggered this would cut its signal short
	var list: HBoxContainer = %LegacyList
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var fallen: Dictionary = Game.monument[-1] if not Game.monument.is_empty() else {"gen": Game.generation - 1, "level": 1, "floor": 1}
	%LegacyTitle.text = "第 %d 代攀登者（Lv %d）倒在第 %d 層。\n第 %d 代攀登者在第 %d 層甦醒，選擇一項傳承：" % [
		int(fallen.gen), int(fallen.level), int(fallen.floor), Game.generation, Game.checkpoint]
	%WeaponPick.visible = Game.rank("armory") > 0
	for button: Node in %WeaponPick.get_children():
		if button is Button:
			button.set_pressed_no_signal(String(button.name) == Game.weapon_type())
	for i: int in Game.pending_legacy.size():
		var card: Button = LEGACY_CARD_SCENE.instantiate()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(card)
		card.show_offer(Game.pending_legacy[i])
		card.pressed.connect(Game.choose_legacy.bind(i))
	%StartPreview.text = "下一代起點：第 %d 層・Lv %d・%s%s・回復結晶 ×%d・保管的裝備 %d 件" % [Game.checkpoint, Game.level,
		Game.weapon().name, "與護甲" if Game.equipped.has("armor") else "", Game.crystals, Game.inventory.size()]
	if get_viewport().gui_get_focus_owner() == null:
		list.get_child(0).grab_focus(true)


func _show_souls() -> void:
	%SoulLabel.text = "英魂 %d　檢查點：第 %d 層　已刻 %d 名" % [Game.souls, Game.checkpoint, Game.monument.size()]
	for card: Button in %UpgradeGrid.get_children():
		var id: String = card.name
		var up: Dictionary = Game.UPGRADES[id]
		var maxed: bool = Game.rank(id) >= up.ranks
		var cost_text: String = "已滿" if maxed else _cost_text("需要", Game.upgrade_cost(id), Game.souls, "英魂", " ")
		card.show_offer({"title": "%s　%d / %d" % [up.name, Game.rank(id), up.ranks], "text": "%s\n%s" % [up.text, cost_text]})
		card.disabled = not Game.can_upgrade(id)
	var lines: Array = []
	for stone: Dictionary in Game.monument.slice(-5):
		lines.append("第 %d 代　Lv %d　%s　倒在第 %d 層" % [int(stone.gen), int(stone.level),
			Game.WEAPONS[stone.get("weapon", "sword")].name, int(stone.floor)])
	%StoneList.text = "\n".join(lines) if not lines.is_empty() else "（還沒有人倒下）"


func _select(item: Dictionary) -> void:
	selected = item
	_show_detail()


func _show_detail() -> void:
	var item: Dictionary = selected
	var owned: bool = not item.is_empty() and (Game.inventory.has(item) or Game.equipped.values().has(item))
	%SalvageButton.disarm()
	if not owned:
		selected = {}
		%DetailName.text = "點選裝備查看"
		%DetailName.modulate = Color.WHITE
		%DetailStats.text = ""
		%UndoRow.visible = false
		for button: Button in [%EquipButton, %EnhanceButton, %RerollButton, %KeepButton, %SalvageButton]:
			button.disabled = true
		%EquipButton.text = "裝備"
		%EnhanceButton.text = "強化"
		%RerollButton.text = "重鑄"
		%KeepButton.text = "保管"
		%SalvageButton.text = "分解"
		return
	var worn: bool = Game.equipped.get(item.slot, {}) == item
	%DetailName.text = "%s【%s%s】" % [Game.item_name(item), Game.RARITY_NAMES[item.rarity], "・終擊" if item.get("la", false) else ""]
	%DetailName.modulate = Game.RARITY_COLORS[item.rarity]
	var kind: String = Game.WEAPONS[item.wtype].name if item.slot == "weapon" else Game.SLOT_NAMES[item.slot]
	var text: String = "%s・%d 級　%s" % [kind, item.ilvl, Game.item_stat_text(item)]
	if not worn:
		var diff: float = Game.item_diff(item)
		text += "　（%s%.1f）" % ["▲" if diff >= 0.0 else "▼", absf(diff)]
	var affixes: String = Game.affix_text(item)
	%DetailStats.text = text + ("　已裝備" if worn else "") + ("" if affixes.is_empty() else "\n" + affixes)
	var undo: bool = Game.can_undo_reroll(item)
	%UndoRow.visible = undo
	if undo:
		%UndoLabel.text = "剛換掉的詞綴：%s" % Game.affix_text({"affixes": Game.reroll_undo.affixes})
	# every action button says what it costs, or why it cannot be pressed
	var kept: bool = item.get("kept", false)
	var vault: int = Game.rank("vault")
	var reroll_cost: int = Game.reroll_cost(item)
	%RerollButton.text = "重鑄\n無詞綴" if item.rarity == 0 else _cost_text("重鑄", reroll_cost, Game.shards, "碎晶")
	%RerollButton.disabled = item.rarity == 0 or Game.shards < reroll_cost
	if kept:
		%KeepButton.text = "取消保管"
	elif vault == 0:
		%KeepButton.text = "保管\n需保管箱"
	else:
		%KeepButton.text = "保管\n%s" % ("已滿" if Game.kept_count() >= vault else "%d/%d" % [Game.kept_count(), vault])
	%KeepButton.disabled = not kept and Game.kept_count() >= vault
	%EquipButton.text = "已裝備" if worn else "裝備"
	%EquipButton.disabled = worn
	%SalvageButton.needs_confirm = item.rarity >= 3  # epic and legendary pieces ask twice
	%SalvageButton.disabled = worn or kept
	%SalvageButton.text = "分解\n穿戴中" if worn else ("分解\n保管中" if kept else "分解\n+%d 碎晶" % Game.salvage_shards(item))
	%EnhanceButton.text = _cost_text("強化", Game.enhance_cost(item), Game.gold, "金幣")
	%EnhanceButton.disabled = Game.gold < Game.enhance_cost(item)


## "強化\n35 金幣", or how far short the player is when the button cannot be pressed.
func _cost_text(verb: String, cost: int, have: int, unit: String, sep: String = "\n") -> String:
	return "%s%s%d %s" % [verb, sep, cost, unit] if have >= cost else "%s%s差 %d %s" % [verb, sep, cost - have, unit]


func _on_equip() -> void:
	Game.equip(selected)
	Game.save_game()


func _on_enhance() -> void:
	if Game.enhance(selected):
		Game.save_game()


func _on_salvage() -> void:
	Game.salvage(selected)
	selected = {}
	Game.save_game()
	refresh()


func _on_salvage_junk() -> void:
	Game.salvage_junk()
	Game.save_game()


func _on_undo_reroll() -> void:
	if Game.undo_reroll(selected):
		Game.save_game()


func _on_skill(index: int) -> void:
	Game.toggle_skill(Game.skills_of(Game.weapon_type())[index])
	Game.save_game()


func _on_reroll() -> void:
	if Game.reroll(selected):
		Game.save_game()


func _on_buy_crystal() -> void:
	if Game.buy_crystal():
		Game.save_game()


func _pick_stage(step: int) -> void:
	Game.stage = clampi(Game.stage + step, 1, Game.stage_max)
	refresh()


func _start() -> void:
	Game.see("start")
	get_tree().change_scene_to_file("res://scenes/battle.tscn")


func _add_dev_panel() -> void:
	if not DevPanel.available():
		return
	var panel: DevPanel = (load("res://addons/godot_dev_panel/dev_panel.tscn") as PackedScene).instantiate()
	add_child(panel)
	panel.add_action("Rewards", "金幣 +10000、碎晶 +100、英魂 +100", func() -> void:
		Game.gold += 10000
		Game.shards += 100
		Game.souls += 100
		refresh())
	panel.add_action("Rewards", "等級 +5", func() -> void:
		Game.gain_xp(0)
		for i: int in 5:
			Game.gain_xp(Game.xp_to_next() - Game.xp)
		refresh())
	panel.add_action("Rewards", "熟練度 +100", func() -> void:
		Game.proficiency[Game.weapon_type()] = mini(Game.prof() + 100, Game.MAX_PROFICIENCY)
		refresh())
	panel.add_action("Rewards", "轉移門開到第 +10 層", func() -> void:
		Game.stage_max = mini(Game.stage_max + 10, Game.MAX_FLOOR)
		refresh())
	panel.add_action("Run", "重置存檔", func() -> void:
		Game.reset()
		Game.start_life()
		Game.save_game())
