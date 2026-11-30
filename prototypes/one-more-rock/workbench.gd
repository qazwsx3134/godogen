extends Node3D

signal specimen_opened(item: String)
signal sample_collected(index: int)
signal specimen_kept(index: int, grade: float)
signal coins_changed(total: int)
signal wallet_displayed_changed(total: int)
signal relic_crafted(recipe_id: StringName)

const SOFT_DURABILITY := 5
# find is the index shared by Finds and IconModels.
const Minerals = preload("res://mineral_catalog.gd")
const StoneFracture = preload("res://stone_fracture.gd")
const Crafting = preload("res://unique_crafting.gd")
const Vfez = preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")
const LOOT := Minerals.LOOT
const ORDER_SIZE := 3
const ORDER_BONUS := 20
const GLOW := Color("ffe9a8")
const DULL := Color("6f675c")
const REPEAT_DELAY := 0.18
const REPEAT_INTERVAL := 0.13
const HELD_PRODUCT_DELAY := 0.55
const MOUSE_POINTER := -2
## Strike timing, measured from the previous strike (game seconds). The ring closes onto the stone at PERFECT_FROM.
const PERFECT_FROM := 0.34
const PERFECT_TO := 0.55
const STEADY_BONUS := 0.05
const PERFECT_BONUS := 0.15
const LUCKY_BONUS := 0.12
## Applied when the stone opens with at least FLAWLESS_PERFECTS perfect strikes.
const FLAWLESS_BONUS := 1.25
const FLAWLESS_PERFECTS := 2
const GOLD := Color("ffd75a")
const STEADY := Color("f3ead8")

## Shortest gap between two counted hits (game seconds). Lower = faster tapping.
@export var min_hit_interval := 0.09
## Chance that a rubble stone still glows through the last crack (keeps the clue honest-but-uncertain).
@export var rubble_glow_chance := 0.3
@export var indoor := false
@export var raw_shells: Array[ArrayMesh] = []
@export var raw_hulls: Array[ConvexPolygonShape3D] = []

@onready var stone: StoneFracture = %Stone
@onready var shell := $Stone/Shell as MeshInstance3D
@onready var hit_shape := $Stone/HitShape as CollisionShape3D
@onready var original_shell := shell.mesh
@onready var original_material := shell.material_override
@onready var original_hull := hit_shape.shape
@onready var hammer: Node3D = %Hammer
@onready var hammer_home := hammer.transform
@onready var strike_face: Marker3D = %StrikeFace
@onready var stone_home := stone.transform
@onready var start_scale := stone.scale
@onready var camera: Camera3D = %Camera
@onready var hint: Label = %Hint
@onready var count: Label = %Count
@onready var coins_label: Label = %Coins
@onready var impact_emitters := %ImpactEmitters.get_children()
@onready var estimate_label: Label = %Estimate
@onready var icon_viewport: SubViewport = %IconViewport
@onready var price: Label3D = %Price
@onready var price_color := price.modulate
@onready var ring: MeshInstance3D = %TimingRing
@onready var ring_material := ring.mesh.surface_get_material(0) as StandardMaterial3D
@onready var gem_aura: Node3D = %GemAura
@onready var sky_beam: Node3D = %SkyBeam
@onready var impact_burst: Node3D = %ImpactBurst
@onready var shatter_debris: Node3D = %ShatterDebris
@onready var rare_sound: AudioStreamPlayer = %RareSound
@onready var first_rare_sound: AudioStreamPlayer = %FirstRareSound
@onready var unique_sound: AudioStreamPlayer = %UniqueSound
@onready var craft_sound: AudioStreamPlayer = %CraftSound
@onready var craft_button: Button = %CraftButton
@onready var craft_panel: PanelContainer = %CraftPanel
@onready var craft_material_count: Label = %CraftMaterialCount
@onready var craft_list: VBoxContainer = %CraftList
@onready var craft_close: Button = %CraftClose

var take_raw_stone: Callable
var source_id := -1
var source_mineral := -1
var source_hardness := 1
var source_encased := false
var waiting_hardness := 0
var at_station := true

var hits := 0
var hit_power := 1
var durability := SOFT_DURABILITY
var finishing_level := 0
var lucky_chance := 0.12
var held_pointer := -1
var held_position := Vector2.ZERO
var repeat_in := 0.0
var reveal_until := 0.0
var clear_animation: Tween
var opened := 0
var order_delivered := 0
var coins := 0
var loot_index := 0:
	set(value):
		var clamped := clampi(value, 0, LOOT.size() - 1)
		loot_index = clamped
		if is_node_ready() and stone.visible and hits == 0:
			_sync_stone_fracture()
var revealing := false
var new_sample := false
var clearing := false
var loading_stone := false
var displayed_coins := 0
## Quality multiplier of the stone on the bench; set by how it is struck, applied to the price on reveal.
var quality := 1.0
var shown_quality := 1.0
var perfects := 0
var flawless := false
var payout := 0
var clock := 0.0
var last_strike_at := -1.0
var ring_animation: Tween
var impact_index := 0
var wallet_animation: Tween
var estimate_animation: Tween
var product_animation: Tween
var collection_animation: Tween
var achievement_animation: Tween
var last_impact := Vector3.ZERO
var discoveries: Dictionary[String, bool] = {}
var achievements: Dictionary[String, bool] = {}
var cooldown := 0.0
var animation: Tween
var shake: Tween
var price_animation: Tween
var rng := RandomNumberGenerator.new()

## Once-per-run unique mineral guard & relic crafting state.
var unique_claimed := false
var crafting := Crafting.new()
var rare_rate_boost := 1.0
var price_relic_multiplier := 1.0
var perfect_window_bonus := 0.0
var relic_strike_bonus := 0.0
var durability_reduction := 0
var last_celebration_kind := "none"
var last_sky_beam_fired := false


func _ready() -> void:
	%Keep.pressed.connect(_take_product.bind(true))
	craft_button.pressed.connect(_toggle_craft_panel)
	craft_close.pressed.connect(_close_craft_panel)
	for recipe in Crafting.RECIPES:
		var card := craft_list.get_node_or_null(String(recipe.id))
		if card:
			var btn := card.get_node("Row/Action") as Button
			btn.pressed.connect(craft_relic.bind(recipe.id))
	if indoor:
		$Meadow.hide()
		$Foothills.hide()
	if take_raw_stone.is_valid():
		$Handcart.hide()
		count.text = "試單 0／%d　賞 %d 幣" % [ORDER_SIZE, ORDER_BONUS]
		coins_label.hide()
	%MineralIcon.texture = icon_viewport.get_texture()
	# The torus lies flat on Y; turn it to face the bench camera.
	ring.basis = Basis(Quaternion(Vector3.UP, (camera.position - ring.position).normalized()))
	_refresh_craft_ui()
	_next_stone()


func set_station_active(active: bool) -> void:
	at_station = active
	$HUD.visible = active
	if not active:
		cancel_held_strike()
		_close_craft_panel()
		%StockClear.hide()
		return
	camera.make_current()
	_refresh_craft_ui()
	if not stone.visible and not revealing and not clearing and not loading_stone:
		_next_stone()


func _process(delta: float) -> void:
	clock += delta
	cooldown -= delta
	if held_pointer == -1 or not at_station or craft_panel.visible:
		return
	if revealing:
		if clock >= reveal_until:
			_take_product()
		return
	repeat_in -= delta
	if repeat_in <= 0.0 and _try_strike(held_position, true):
		repeat_in = REPEAT_INTERVAL


func _input(event: InputEvent) -> void:
	if craft_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_craft_panel()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if %Keep.is_visible_in_tree() and %Keep.get_global_rect().has_point(event.position):
			cancel_held_strike()
			_take_product(true)
			get_viewport().set_input_as_handled()
			return
		if craft_button.is_visible_in_tree() and craft_button.get_global_rect().has_point(event.position):
			cancel_held_strike()
			_toggle_craft_panel()
			get_viewport().set_input_as_handled()
			return
	if held_pointer == -1:
		return
	if event is InputEventScreenTouch and event.index == held_pointer and (not event.pressed or event.canceled):
		cancel_held_strike()
	elif event is InputEventMouseButton and held_pointer == MOUSE_POINTER and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		cancel_held_strike()


func _unhandled_input(event: InputEvent) -> void:
	if not at_station or craft_panel.visible:
		return
	if event is InputEventScreenDrag:
		if event.index == held_pointer:
			held_position = event.position
		return
	if event is InputEventMouseMotion:
		if held_pointer == MOUSE_POINTER:
			held_position = event.position
		return
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		_pointer(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_pointer(MOUSE_POINTER, event.position)


func _pointer(pointer: int, point: Vector2) -> void:
	if held_pointer != -1 or clearing or loading_stone or craft_panel.visible:
		return
	if revealing:
		_take_product()
		get_viewport().set_input_as_handled()
		return
	held_pointer = pointer
	held_position = point
	repeat_in = REPEAT_DELAY
	if _try_strike(point):
		get_viewport().set_input_as_handled()


func cancel_held_strike() -> void:
	held_pointer = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel_held_strike()


func _try_strike(point: Vector2, forgiving := false) -> bool:
	if not stone.visible or loading_stone or hits >= durability or cooldown > 0.0:
		return false
	var origin := camera.project_ray_origin(point)
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(point) * 12.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.get("collider") == stone:
		_strike(hit.position, hit.normal)
		return true
	if forgiving and point.distance_to(camera.unproject_position(stone.global_position)) < 72.0:
		var center := camera.unproject_position(stone.global_position)
		return _try_strike(center)
	return false


func play_stock_clear() -> void:
	_unlock("清完整批")
	if clear_animation:
		clear_animation.kill()
	var label: Label = %StockClear
	label.show()
	label.modulate.a = 1.0
	label.pivot_offset = label.size * 0.5
	%ClearSound.play()
	clear_animation = create_tween().set_ignore_time_scale()
	clear_animation.tween_property(label, "scale", Vector2.ONE, 0.3).from(Vector2.ONE * 0.75).set_trans(Tween.TRANS_BACK)
	clear_animation.tween_interval(0.94)
	clear_animation.tween_property(label, "modulate:a", 0.0, 0.45)
	clear_animation.tween_callback(label.hide)


func _strike(contact: Vector3, normal: Vector3) -> void:
	cooldown = min_hit_interval
	var grade := _grade(clock - last_strike_at if last_strike_at >= 0.0 else -1.0)
	last_strike_at = clock
	hits = mini(hits + hit_power, durability)
	var final := hits == durability
	if animation:
		animation.kill()
	stone.scale = start_scale

	# The striking face, rather than the handle pivot, lands at the ray intersection.
	var axis := (global_basis.inverse() * normal).normalized()
	var handle := Vector3(-0.61, 0.79, 0.0).slide(axis).normalized()
	if handle.length_squared() < 0.1:
		handle = Vector3.FORWARD.slide(axis).normalized()
	var impact_basis := Basis(axis, handle, axis.cross(handle)).orthonormalized()
	var impact_pose := Transform3D(impact_basis, to_local(contact) - impact_basis * strike_face.position)
	animation = create_tween()
	animation.tween_property(hammer, "transform", impact_pose, 0.048).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	animation.tween_callback(_impact.bind(contact, normal, final, grade))
	var squash := Vector3(1.08, 0.88, 1.08) if final else Vector3(1.04, 0.95, 1.04)
	animation.tween_property(stone, "scale", start_scale * squash, 0.037)
	if final:
		animation.tween_interval(0.032)
		animation.tween_callback(_reveal)
	animation.tween_property(hammer, "transform", hammer_home, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	animation.parallel().tween_property(stone, "scale", start_scale, 0.13)


func _grade(since: float) -> String:
	if since >= PERFECT_FROM and since <= PERFECT_TO + perfect_window_bonus:
		return "perfect"
	return "lucky" if rng.randf() < lucky_chance else "steady"


func _impact(contact: Vector3, normal: Vector3, final: bool, grade := "steady") -> void:
	last_impact = contact
	var loot: Dictionary = LOOT[loot_index]
	var rarity_tier := int(loot.get("rarity_tier", 0))
	var loot_color: Color = loot.get("color", GLOW)
	var is_unique := bool(loot.get("unique", false))

	# Progressive partial rock fracturing: chips fly off proportionally to hits taken,
	# opening a real window into the 3D mineral sitting inside the stone!
	stone.apply_fracture(hits, durability, contact, normal, final)

	# Layered godot-vfx impact flash/ring on perfect/lucky/final hits or enchanted hammer.
	var burst_tint := loot_color if (final or rarity_tier >= 2) else (GOLD if grade == "perfect" else Color("f6e0b3"))
	var burst_prism := is_unique or crafting.has_crafted(&"prismatic_hammer")
	if final or grade != "steady" or rarity_tier >= 2 or burst_prism:
		impact_burst.trigger(contact + normal * 0.03, normal, burst_tint, 1.25 if final else 0.72, burst_prism)

	# Subtle preview aura bleeding out of rare/unique cracking rocks before full reveal.
	if not final and rarity_tier >= 2:
		var ratio := clampf(float(hits) / float(maxi(1, durability)), 0.0, 1.0)
		if not gem_aura.is_active:
			gem_aura.play_tier(rarity_tier, loot_color, is_unique, true)
		gem_aura.set_preview_intensity(0.30 + 0.65 * ratio)

	var emitter := impact_emitters[impact_index % impact_emitters.size()] as CPUParticles3D
	impact_index += 1
	emitter.global_position = contact + normal * 0.02
	emitter.direction = (normal + Vector3.UP * 0.55).normalized()
	emitter.restart()
	emitter.emitting = true
	var increase := STEADY_BONUS + finishing_level * 0.02 + relic_strike_bonus
	var label := "+%.2f　×%.2f"
	var tint := Color("d9efbb")
	match grade:
		"perfect":
			increase += PERFECT_BONUS - STEADY_BONUS
			perfects += 1
			label = "完美　+%.2f　×%.2f"
			tint = GOLD
		"lucky":
			increase += LUCKY_BONUS
			label = "亮面！ +%.2f　×%.2f"
			tint = Color("c7b3ff")
	if not final:
		var remaining_strikes := ceili(float(durability - hits) / float(maxi(1, hit_power)))
		hint.text = "%d／%d（剩 %d 敲）　%s" % [hits, durability, remaining_strikes, ["◇◇", "◆◇", "◆◆"][mini(perfects, 2)]]
	quality += increase
	match grade:
		"lucky": %Tap.pitch_scale = 1.20
		"perfect": %Tap.pitch_scale = rng.randf_range(1.26, 1.34)
		_: %Tap.pitch_scale = rng.randf_range(0.92, 1.12)
	if final:
		%Tap.pitch_scale *= 0.75
	%Tap.play()
	_shake(0.055 if final else 0.014)
	# Only the multiplier shows while striking: the price would give away what is inside.
	_show_price(label % [increase, quality], tint, contact + Vector3.UP * 0.16, 70 if grade != "steady" else 58)
	if estimate_animation:
		estimate_animation.kill()
	estimate_animation = create_tween().set_ignore_time_scale()
	estimate_animation.tween_method(_draw_estimate, shown_quality, quality, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not final:
		_start_ring()


## The ring closes onto the stone by PERFECT_FROM, glows gold through the perfect window, then fades.
func _start_ring() -> void:
	if ring_animation:
		ring_animation.kill()
	ring.show()
	ring.scale = Vector3.ONE * 1.8
	ring_material.albedo_color = Color(STEADY, 0.45)
	var elapsed := clock - last_strike_at
	ring_animation = create_tween()
	ring_animation.tween_property(ring, "scale", Vector3.ONE, maxf(0.01, PERFECT_FROM - elapsed))
	ring_animation.tween_callback(func(): ring_material.albedo_color = Color(GOLD, 0.95))
	ring_animation.tween_property(ring, "scale", Vector3.ONE * 0.94, (PERFECT_TO + perfect_window_bonus) - PERFECT_FROM)
	ring_animation.tween_callback(ring.hide)


func _draw_estimate(value: float) -> void:
	shown_quality = value
	estimate_label.text = "品相　×%.2f" % value


func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	_change_wallet(-amount)
	return true


func credit_coins(amount: int) -> void:
	_change_wallet(amount)


func _change_wallet(delta: int) -> void:
	coins += delta
	coins_changed.emit(coins)
	if wallet_animation:
		wallet_animation.kill()
	wallet_animation = create_tween().set_ignore_time_scale()
	wallet_animation.tween_method(_draw_wallet, float(displayed_coins), float(coins), 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _draw_wallet(value: float) -> void:
	var rounded := roundi(value)
	if displayed_coins == rounded:
		return
	displayed_coins = rounded
	coins_label.text = "金幣　%d" % displayed_coins
	wallet_displayed_changed.emit(displayed_coins)


func _reveal() -> void:
	source_id = -1
	var loot: Dictionary = LOOT[loot_index]
	var rarity_tier := int(loot.get("rarity_tier", 0))
	var loot_color: Color = loot.get("color", GLOW)
	var is_rare := bool(loot.get("rare", false))
	var is_unique := bool(loot.get("unique", false))
	var is_first_discovery := not discoveries.has(loot.name)
	if is_unique:
		unique_claimed = true

	if ring_animation:
		ring_animation.kill()
	ring.hide()
	flawless = perfects >= FLAWLESS_PERFECTS
	if flawless:
		quality *= FLAWLESS_BONUS
	var effective_base := int(roundi(float(loot.price) * price_relic_multiplier))
	payout = maxi(1, roundi(snappedf(effective_base * quality, 0.000001)))
	_draw_estimate(quality)
	stone.hide()
	opened += 1
	revealing = true
	reveal_until = clock + HELD_PRODUCT_DELAY
	if not take_raw_stone.is_valid() or order_delivered == ORDER_SIZE:
		count.text = "已開石　%d" % opened
	%Burst.global_position = last_impact
	%Burst.restart()
	%Burst.emitting = true

	var display := %Finds.get_child(loot.find) as Node3D
	display.show()
	_apply_reveal_crystal_sheen(display, rarity_tier, loot_color, is_unique)

	product_animation = create_tween()
	product_animation.tween_property(display, "position:y", 0.34 if is_unique else 0.30, 0.30).from(0.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Tiered celebration VFX (godot-vfx GemAura + SkyBeam) & distinct celebration SFX.
	last_sky_beam_fired = false
	if is_unique:
		last_celebration_kind = "unique"
		gem_aura.play_tier(4, Color.WHITE, true, false)
		sky_beam.fire(Color.WHITE, true, 1.55)
		last_sky_beam_fired = true
		impact_burst.trigger(display.global_position + Vector3.UP * 0.3, Vector3.UP, Color.WHITE, 1.55, true)
		unique_sound.play()
		product_animation.parallel().tween_property(display, "rotation:y", TAU * 1.5, 1.35).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_shake(0.11)
		cancel_held_strike()
	elif is_rare:
		gem_aura.play_tier(rarity_tier, loot_color, false, false)
		product_animation.parallel().tween_property(display, "rotation:y", TAU, 0.94 + float(rarity_tier - 2) * 0.18).from(0.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if is_first_discovery:
			last_celebration_kind = "first_rare"
			sky_beam.fire(loot_color, false, 1.25 + float(rarity_tier - 2) * 0.22)
			last_sky_beam_fired = true
			first_rare_sound.pitch_scale = 1.0 + float(rarity_tier - 2) * 0.06
			first_rare_sound.play()
			_shake(0.095)
		else:
			last_celebration_kind = "rare"
			rare_sound.pitch_scale = 1.0 + float(rarity_tier - 2) * 0.08
			rare_sound.play()
			_shake(0.075)
		cancel_held_strike()
	elif rarity_tier >= 1:
		last_celebration_kind = "normal"
		gem_aura.play_tier(1, loot_color, false, false)
		%Chime.pitch_scale = 1.06
		%Chime.play()
	else:
		last_celebration_kind = "normal" if loot_index > 0 else "none"
		gem_aura.stop_aura()
		if loot_index > 0:
			%Chime.pitch_scale = 1.0
			%Chime.play()

	var verdict := "完美無瑕！" if flawless else ""
	%Keep.visible = take_raw_stone.is_valid() and not is_unique
	if %Keep.visible and is_rare:
		cancel_held_strike()

	var action := ""
	if is_unique:
		action = "點擊收入合成素材（＋%d 幣）" % payout
		hint.text = "★ 獨特礦石！%s%s ★　／　%s" % [verdict, loot.name, action]
	else:
		action = "點擊出售 %d 幣" % payout if %Keep.visible else "點一下或按住收走"
		var prefix := "✦ 首次發現！ " if (is_rare and is_first_discovery) else ""
		hint.text = "%s%s%s　／　%s" % [prefix, verdict, loot.name, action]

	# The price appears only now, as base × quality.
	var price_tint := Color("ffdd78") if (flawless or is_unique) else (loot_color.lightened(0.25) if is_rare else price_color)
	_show_price("%d × %.2f = %d 幣" % [effective_base, quality, payout],
		price_tint, last_impact + Vector3.UP * 0.3, 84 if (flawless or is_unique) else 64, 1.8 if is_unique else 1.6)
	if flawless:
		_unlock("完美無瑕")
	if is_unique:
		_unlock("獨特礦石：%s" % loot.name)
	new_sample = _record_discovery(loot)
	if opened == 1:
		_unlock("第一次開石")
	elif opened == 10:
		_unlock("開石十顆")
	specimen_opened.emit(loot.name)


func _apply_reveal_crystal_sheen(display: Node3D, rarity_tier: int, tint: Color, prismatic: bool) -> void:
	if rarity_tier <= 0:
		return
	var mat := Vfez.crystal_glow_material(tint, 0.65 + float(rarity_tier) * 0.42, prismatic)
	for child in display.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_overlay = mat


func _take_product(keep := false) -> void:
	if not revealing or clearing:
		return
	%Keep.hide()
	gem_aura.stop_aura()
	clearing = true
	revealing = false
	var loot: Dictionary = LOOT[loot_index]
	var is_unique := bool(loot.get("unique", false))
	var display := %Finds.get_child(loot.find) as Node3D
	if product_animation:
		product_animation.kill()
	var origin := display.global_position
	var destination: Vector3 = %ProductTray.global_position
	product_animation = create_tween()
	product_animation.tween_method(func(t: float):
		display.global_position = origin.lerp(destination, t) + Vector3.UP * (0.38 * 4.0 * t * (1.0 - t))
		display.scale = Vector3.ONE.lerp(Vector3.ONE * 0.45, t)
	, 0.0, 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	product_animation.tween_callback(func():
		if new_sample:
			sample_collected.emit(loot.find)
			new_sample = false
		if is_unique:
			crafting.add_material(loot.id, 1)
			_refresh_craft_ui()
		if keep and not is_unique:
			specimen_kept.emit(loot.find, quality)
			_show_price("已留樣　×%.2f" % quality, GOLD, destination, 60)
			clearing = false
			_next_stone(true)
			return
		var payment := payout
		if take_raw_stone.is_valid() and order_delivered < ORDER_SIZE:
			order_delivered += 1
			count.text = "試單 %d／%d　賞 %d 幣" % [order_delivered, ORDER_SIZE, ORDER_BONUS]
			if order_delivered == ORDER_SIZE:
				payment += ORDER_BONUS
				_unlock("首批交貨　＋%d 幣" % ORDER_BONUS)
		_change_wallet(payment)
		%CashSound.play()
		var msg := "★ 獲得%s素材　+%d 幣" % [loot.name, payment] if is_unique else "+%d 幣" % payment
		_show_price(msg, GOLD if is_unique else price_color, destination + Vector3.UP * 0.16, 71)
		clearing = false
		_next_stone(true)
	)


func craft_relic(recipe_id: StringName) -> bool:
	if not crafting.craft(recipe_id):
		return false
	var recipe := crafting.get_recipe(recipe_id)
	match recipe_id:
		&"prismatic_hammer":
			perfect_window_bonus = 0.16
			relic_strike_bonus = 0.12
			var head := $Hammer/Head as MeshInstance3D
			head.material_overlay = Vfez.crystal_glow_material(Color.WHITE, 1.6, true)
		&"prism_charm":
			lucky_chance = minf(0.95, lucky_chance + 0.25)
			rare_rate_boost = 2.0
			price_relic_multiplier = 1.35
		&"astral_core":
			durability_reduction = 1
	craft_sound.play()
	impact_burst.trigger(stone.global_position, Vector3.UP, Color.WHITE, 1.35, true)
	sky_beam.fire(Color.WHITE, true, 0.9)
	_unlock("已合成：%s" % recipe.name)
	_refresh_craft_ui()
	relic_crafted.emit(recipe_id)
	return true


func _toggle_craft_panel() -> void:
	if craft_panel.visible:
		_close_craft_panel()
	else:
		cancel_held_strike()
		_refresh_craft_ui()
		craft_panel.show()


func _close_craft_panel() -> void:
	craft_panel.hide()


func _refresh_craft_ui() -> void:
	var core_qty := crafting.material_count(Crafting.CORE_MATERIAL)
	var crafted_count := crafting.crafted.size()
	craft_button.visible = core_qty > 0 or crafted_count > 0
	craft_button.text = "★ 獨特合成 (%d)" % core_qty if core_qty > 0 else "★ 已合成 (%d)" % crafted_count
	craft_material_count.text = "虹晶石心：%d" % core_qty
	for recipe in Crafting.RECIPES:
		var card := craft_list.get_node_or_null(String(recipe.id))
		if card == null:
			continue
		var btn := card.get_node("Row/Action") as Button
		if crafting.has_crafted(recipe.id):
			btn.text = "已合成"
			btn.disabled = true
		elif crafting.can_craft(recipe.id):
			btn.text = "合成"
			btn.disabled = false
		else:
			btn.text = "缺素材"
			btn.disabled = true


func _record_discovery(loot: Dictionary) -> bool:
	if discoveries.has(loot.name):
		return false
	discoveries[loot.name] = true
	for model in %IconModels.get_children():
		model.visible = model.get_index() == loot.find
	icon_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	%MineralName.text = loot.name
	collection_animation = _notify(%CollectionToast, collection_animation)
	return true


func _unlock(title: String) -> void:
	if achievements.has(title):
		return
	achievements[title] = true
	%AchievementName.text = title
	achievement_animation = _notify(%AchievementToast, achievement_animation)


func _notify(panel: Control, previous: Tween) -> Tween:
	if previous:
		previous.kill()
	panel.show()
	panel.pivot_offset = Vector2(panel.size.x, 0.0)
	panel.modulate.a = 1.0
	var toast := create_tween()
	toast.tween_property(panel, "scale", Vector2.ONE, 0.20).from(Vector2.ONE * 0.87).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	toast.tween_interval(3.0)
	toast.tween_property(panel, "modulate:a", 0.0, 0.29)
	toast.tween_callback(panel.hide)
	return toast


func _show_price(text: String, color: Color, from: Vector3, font_size: int, hold := 0.27) -> void:
	if price_animation:
		price_animation.kill()
	price.text = text
	price.font_size = font_size
	price.global_position = from
	price.modulate = color
	price.show()
	price_animation = create_tween()
	price_animation.tween_property(price, "global_position:y", from.y + 0.38, 0.53).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	price_animation.parallel().tween_property(price, "modulate:a", 0.0, 0.26).set_delay(hold)
	price_animation.tween_callback(price.hide)


func _shake(amount: float) -> void:
	if shake:
		shake.kill()
	shake = create_tween().set_ignore_time_scale()
	for i in 4:
		shake.tween_property(camera, "h_offset", rng.randf_range(-amount, amount), 0.025)
		shake.parallel().tween_property(camera, "v_offset", rng.randf_range(-amount, amount), 0.025)
		amount *= 0.6
	shake.tween_property(camera, "h_offset", 0.0, 0.03)
	shake.parallel().tween_property(camera, "v_offset", 0.0, 0.03)


func _next_stone(animate_entry := false) -> void:
	if not animate_entry:
		price.hide()
	if estimate_animation:
		estimate_animation.kill()
	gem_aura.stop_aura()
	quality = 1.0 + finishing_level * 0.10
	perfects = 0
	flawless = false
	last_strike_at = -1.0
	if ring_animation:
		ring_animation.kill()
	ring.hide()
	_draw_estimate(quality)
	stone.transform = stone_home
	for display in %Finds.get_children():
		display.hide()
		display.position = Vector3.ZERO
		display.rotation = Vector3.ZERO
		display.scale = Vector3.ONE
	for index in 3:
		stone.get_node("Crack%d" % (index + 1)).hide()
	hits = 0
	revealing = false
	if take_raw_stone.is_valid():
		source_encased = false
		source_id = take_raw_stone.call() if at_station else -1
		if source_id == -1:
			stone.hide()
			estimate_label.hide()
			hint.text = "料斗剩下硬度 %d 的原石，請到工坊升級槌子" % waiting_hardness if waiting_hardness > 0 else "工作台缺料，先到卸貨箱補貨"
			return
	else:
		source_encased = false
	_set_raw_shell()
	durability = maxi(3, SOFT_DURABILITY + (source_hardness - 1) * 2 - durability_reduction)
	var chosen := 0
	if source_mineral >= 0:
		chosen = source_mineral
	elif opened == 0:
		chosen = 1
	else:
		chosen = roll_mineral(source_hardness, not take_raw_stone.is_valid())
	if chosen == Minerals.UNIQUE_INDEX:
		if unique_claimed:
			chosen = Minerals.STAR_RUBY_INDEX
		else:
			unique_claimed = true
	loot_index = chosen
	stone.show()
	_sync_stone_fracture()
	estimate_label.show()
	hint.text = "硬度 %d" % source_hardness
	if opened == 0:
		hint.text += "　金環合攏時敲擊"
	if finishing_level > 0:
		hint.text += "　鑑定：" + String(LOOT[loot_index].clue)
	if animate_entry:
		loading_stone = true
		stone.position = %StoneEntry.position
		stone.rotation.z = 1.45
		var entry := create_tween().set_parallel()
		entry.tween_property(stone, "position", stone_home.origin, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		entry.tween_property(stone, "rotation:z", 0.0, 0.19)
		entry.chain().tween_callback(func(): loading_stone = false)


func _sync_stone_fracture() -> void:
	var loot: Dictionary = LOOT[loot_index]
	var rarity_tier := int(loot.get("rarity_tier", 0))
	var loot_color: Color = loot.get("color", GLOW)
	var is_unique := bool(loot.get("unique", false))
	var template := %Finds.get_child(loot.find) as Node3D
	stone.prepare_stone(
		shell.mesh,
		shell.material_override,
		shell.rotation.y,
		durability,
		template,
		rarity_tier,
		loot_color,
		is_unique,
		shatter_debris,
		source_encased
	)
	var glows := loot_index > 0 or rng.randf() < rubble_glow_chance
	var seam := stone.get_node("Crack3/Seam") as MeshInstance3D
	var mat := seam.material_override as StandardMaterial3D
	if mat:
		mat.albedo_color = (loot_color if rarity_tier >= 2 else GLOW) if glows else DULL


func _set_raw_shell() -> void:
	var id := source_id if take_raw_stone.is_valid() else opened
	var variant := posmod(id, raw_shells.size() + 1) - 1
	if source_hardness == 2 and not raw_shells.is_empty():
		variant = raw_shells.size() - 1
	var has_variant := variant >= 0 and variant < raw_hulls.size() and raw_shells[variant] != null and raw_hulls[variant] != null
	shell.mesh = raw_shells[variant] if has_variant else original_shell
	shell.material_override = null if has_variant else original_material
	hit_shape.set_deferred("shape", raw_hulls[variant] if has_variant else original_hull)
	# Keep the authored strike pose, with a small variation in how the stone rests.
	shell.rotation.y = deg_to_rad(float(posmod(id * 17, 25) - 12))
	hit_shape.rotation.y = shell.rotation.y


func roll_mineral(hardness: int, demo := false) -> int:
	return Minerals.draw_mineral(rng, hardness, demo, unique_claimed, rare_rate_boost)


func set_hammer_level(level: int) -> void:
	hit_power = level
	var head := $Hammer/Head as MeshInstance3D
	var face := $Hammer/Face as MeshInstance3D
	for part in [head, face]:
		var upgraded := part.material_override.duplicate() as StandardMaterial3D
		upgraded.albedo_color = Color("8ca7bc") if level == 2 else Color("9de1da")
		upgraded.metallic = 0.56
		part.material_override = upgraded
	head.scale = Vector3(1, 1.15, 1.12) if level == 2 else Vector3(1, 0.88, 1.20)
	face.scale = Vector3(1, 1.15, 1.12) if level == 2 else Vector3(1, 0.85, 0.90)
