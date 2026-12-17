extends RefCounted
## Modular ground loot fountain spawner (extracted from hunt_field.gd for M1 modularization).
## Prepares a single entry point for M4 rarity beams/affixes and M5 companion pet auto-pickup.

const Sim = preload("res://scripts/idle_sim.gd")
const LOOT_SCENE := preload("res://scenes/loot_drop.tscn")
const COIN_ICON := preload("res://assets/items/gold-coin_pile-S_01.png")


static func spawn_kill_drops(
	drops_parent: Node,
	at: Vector2,
	rewards: Dictionary,
	gain_result: Dictionary,
	target_body: Node2D,
	rng: RandomNumberGenerator,
	icon_loader: Callable,
	on_collected: Callable
) -> int:
	var visuals := []
	if int(rewards.get("meso", 0)) > 0:
		visuals.append([COIN_ICON, Color.WHITE, false])
	for key: Variant in rewards.get("items", {}):
		if gain_result.lost.has(key) or Sim.is_gear(key):
			continue
		var item: Dictionary = Sim.ITEMS[key]
		visuals.append([icon_loader.call(key), Color(item.tint), item.kind == "scroll"])
	for piece: Variant in rewards.get("gear", []):
		if not gain_result.lost.has(piece.id):
			visuals.append([icon_loader.call(piece.id), Color(Sim.ITEMS[piece.id].tint), true])
	var count := visuals.size()
	for i in count:
		var drop: Node2D = LOOT_SCENE.instantiate()
		drops_parent.add_child(drop)
		var spread := (float(i) - (count - 1) * 0.5) * 14.0 + rng.randf_range(-4.0, 4.0)
		drop.launch(at, spread, target_body, visuals[i][0], visuals[i][1], visuals[i][2])
		if on_collected.is_valid():
			drop.collected.connect(on_collected)
	return count
