extends SceneTree

const Minerals := preload("res://mineral_catalog.gd")
const Inventory := preload("res://quarry_inventory.gd")

var bench
var failures := 0
var point: Vector2


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func press(pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)


func wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout


func wait_for_impact(expected_index: int) -> void:
	for _step in 60:
		if bench.impact_index >= expected_index:
			return
		await process_frame
		await wait(0.016)


func open_current_stone() -> void:
	var needed: int = ceili(float(bench.durability - bench.hits) / float(bench.hit_power))
	for i in needed:
		var target_impact: int = bench.impact_index + 1
		press(point)
		await wait_for_impact(target_impact)
		await wait(0.11)
	await wait(0.10)


func collect_current() -> void:
	press(point)
	await wait(0.55)


func run() -> void:
	bench = load("res://scenes/workbench.tscn").instantiate()
	root.add_child(bench)
	bench.lucky_chance = 0.0
	await physics_frame
	await physics_frame
	await process_frame
	var camera: Camera3D = bench.get_node("%Camera")
	point = camera.unproject_position(bench.get_node("%Stone").global_position)

	# 1. Partial fracturing proportional to remaining hits + inner mineral visibility
	bench.loot_index = 3 # Amethyst (rare tier 2)
	expect(bench.stone.shell.visible and bench.stone.broken_shards == 0 and not bench.stone.inner_preview_visible,
		"未敲擊前外殼完整且不外露內部礦物")
	expect(bench.stone.total_shards >= 6, "原石已切成多個可分次剝落的立體岩殼塊")

	var prev_broken := 0
	for hit_num in range(1, 5):
		var target_impact: int = bench.impact_index + 1
		press(point)
		await wait_for_impact(target_impact)
		await wait(0.11)
		expect(not bench.stone.shell.visible and bench.stone.shell_shards.visible,
			"第 %d 敲後切換為部分崩裂外殼" % hit_num)
		expect(bench.stone.broken_shards > prev_broken and bench.stone.remaining_shards > 0,
			"第 %d 敲崩落新岩塊並保留剩餘外殼（broken=%d, remaining=%d）" % [hit_num, bench.stone.broken_shards, bench.stone.remaining_shards])
		expect(bench.stone.inner_preview_visible and bench.stone.inner_core.visible and bench.stone.inner_core.get_child_count() == 1,
			"第 %d 敲後可透過裂口看到內部 3D 礦物模型" % hit_num)
		expect(bench.stone.crack_glow_light.visible and bench.stone.crack_glow_light.light_energy > 0.0,
			"稀有寶石在裂縫透出光暈")
		prev_broken = bench.stone.broken_shards

	# Final (5th) hit -> First discovery of Amethyst (Rare Tier 2)
	var final_impact: int = bench.impact_index + 1
	press(point)
	await wait_for_impact(final_impact)
	await wait(0.12)
	expect(bench.stone.remaining_shards == 0, "最後一敲崩碎全部剩餘外殼")
	expect(bench.revealing and bench.last_celebration_kind == "first_rare", "首次發現紫水晶觸發首次稀有慶祝")
	expect(bench.last_sky_beam_fired and bench.sky_beam.is_firing and not bench.sky_beam.is_prismatic and bench.sky_beam.effective_radius > 1.2,
		"首次發現稀有寶石發射更粗的直衝天際光束")
	expect(bench.first_rare_sound.playing and not bench.rare_sound.playing,
		"首次發現稀有寶石播放專屬慶祝音效")
	expect(bench.gem_aura.is_active and bench.gem_aura.active_tier == 2 and bench.gem_aura.active_beam_count == 8 and not bench.gem_aura.is_prismatic,
		"紫水晶顯示 Tier 2 四射雷射光束（8 道）")
	var amethyst_energy: float = bench.gem_aura.aura_light.light_energy
	var amethyst_halo_intensity: float = bench.gem_aura._halo_mat.get_shader_parameter(&"intensity")

	bench.first_rare_sound.stop()
	bench.sky_beam.reset_beam()
	await collect_current()

	# 2. Second (repeat) Amethyst: rare halo + repeat rare SFX, NO first-discovery sky beam
	bench.loot_index = 3
	await open_current_stone()
	expect(bench.revealing and bench.last_celebration_kind == "rare", "重複發現紫水晶改走一般稀有慶祝")
	expect(not bench.last_sky_beam_fired and not bench.sky_beam.is_firing, "重複發現稀有寶石不觸發首次光束")
	expect(bench.rare_sound.playing and not bench.first_rare_sound.playing, "重複發現播放與首次不同的稀有慶祝音效")
	bench.rare_sound.stop()
	await collect_current()

	# 3. First discovery of Star Ruby (Tier 3 Epic Rare): brighter/more elaborate halo + first-discovery beam
	bench.loot_index = Minerals.STAR_RUBY_INDEX
	await open_current_stone()
	expect(bench.revealing and bench.last_celebration_kind == "first_rare" and bench.last_sky_beam_fired,
		"首次發現緋紅星鑽觸發直衝天際光束")
	expect(bench.gem_aura.active_tier == 3 and bench.gem_aura.active_beam_count == 12 and bench.gem_aura.outer_corona.visible and bench.gem_aura.prism_ribbon.visible,
		"更高稀有度發射更多四射雷射光束（12 道）並解鎖外層星環與光帶")
	var ruby_energy: float = bench.gem_aura.aura_light.light_energy
	var ruby_halo_intensity: float = bench.gem_aura._halo_mat.get_shader_parameter(&"intensity")
	expect(ruby_energy > amethyst_energy and ruby_halo_intensity > amethyst_halo_intensity,
		"越稀有的寶石光暈越亮（ruby=%.2f > amethyst=%.2f）" % [ruby_halo_intensity, amethyst_halo_intensity])
	bench.first_rare_sound.stop()
	bench.sky_beam.reset_beam()
	await collect_current()

	# 4. Once-per-run Unique Mineral (虹晶石心): 7-color rainbow halo + prismatic sky beam + grand SFX + crafting
	bench.loot_index = Minerals.UNIQUE_INDEX
	await open_current_stone()
	expect(bench.revealing and bench.last_celebration_kind == "unique" and bench.unique_claimed,
		"獨特礦石觸發最盛大慶祝並標記本場已出現")
	expect(bench.gem_aura.active_tier == 4 and bench.gem_aura.is_prismatic and bench.gem_aura.active_beam_count == 16,
		"獨特礦石發射 16 道七彩四射雷射光束")
	expect(bench.last_sky_beam_fired and bench.sky_beam.is_firing and bench.sky_beam.is_prismatic and bench.sky_beam.effective_radius > 1.8,
		"獨特礦石發射最粗的七彩直衝天際光束")
	expect(bench.unique_sound.playing and not bench.rare_sound.playing and not bench.first_rare_sound.playing,
		"獨特礦石播放專屬盛大慶祝音效")

	# Verify once-per-run guarantee over 500 rolls in both workbench and quarry_inventory
	var unique_again := false
	for _i in 500:
		if bench.roll_mineral(1, true) == Minerals.UNIQUE_INDEX:
			unique_again = true
			break
	expect(not unique_again, "獨特礦石一場只會出現一次，不會重複抽到")

	var inv := Inventory.new()
	inv.rng.seed = 42
	inv.unique_spawned = true
	var inv_unique_again := false
	for _i in 300:
		var idx := Minerals.draw_mineral(inv.rng, 1, true, inv.unique_spawned, 2.0)
		if idx == Minerals.UNIQUE_INDEX:
			inv_unique_again = true
			break
	expect(not inv_unique_again, "採石場庫存目錄同樣保證獨特礦石一場最多一次")

	bench.unique_sound.stop()
	bench.sky_beam.reset_beam()
	await collect_current()

	# 5. Crafting with Unique Mineral
	expect(bench.crafting.material_count(&"prismatic_core") == 1 and bench.craft_button.visible,
		"收下獨特礦石後獲得合成素材並顯示獨特合成按鈕")
	expect(bench.craft_relic(&"prismatic_hammer"), "可用獨特礦石合成虹光共鳴槌")
	expect(bench.crafting.material_count(&"prismatic_core") == 0 and bench.crafting.has_crafted(&"prismatic_hammer"),
		"合成後扣除素材並記錄已合成遺物")
	expect(bench.craft_sound.playing, "合成道具播放鍛造慶祝音效")
	expect(bench.perfect_window_bonus > 0.0 and bench.relic_strike_bonus > 0.0,
		"虹光共鳴槌即時套用完美時窗與敲擊品相加成")
	expect(not bench.craft_relic(&"prism_charm"), "素材用完後不能再合成第二件遺物")

	for snd: AudioStreamPlayer in bench.find_children("*", "AudioStreamPlayer", true, false):
		snd.stop()
	bench.sky_beam.reset_beam()
	bench.gem_aura.stop_aura()
	await wait(0.15)
	bench.queue_free()
	await process_frame
	await process_frame
	print("fracture_and_rare_loop ", "PASS" if failures == 0 else "FAIL")
	quit(1 if failures else 0)

