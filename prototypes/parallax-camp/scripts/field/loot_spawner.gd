extends RefCounted

const Sim = preload("res://scripts/idle_sim.gd")
const LOOT_SCENE := preload("res://scenes/loot_drop.tscn")
const COIN_ICON := preload("res://assets/items/gold-coin_pile-S_01.png")


static func spawn_kill_drops(drops: Node, at: Vector2, rewards: Dictionary,
		hunter: Node2D, icon_loader: Callable, claim: Callable, arrive: Callable, reduced: bool) -> void:
	var parcels: Array[Dictionary] = []
	if rewards.meso > 0:
		parcels.append({"xp": 0, "meso": rewards.meso, "items": {}})
	for key in rewards.items:
		if not Sim.is_gear(key):
			parcels.append({"xp": 0, "meso": 0, "species": {}, "items": {key: rewards.items[key]}})
	for piece in rewards.gear:
		parcels.append({"xp": 0, "meso": 0, "items": {piece.id: 1}, "gear": [piece]})
	for i in parcels.size():
		var reward := parcels[i]
		var icon: Texture2D = COIN_ICON
		var tint := Color.WHITE
		var rare := false
		var rarity := "common"
		if reward.meso == 0:
			var key: String = reward.items.keys()[0]
			icon = icon_loader.call(key)
			tint = Color(Sim.ITEMS[key].tint)
			if reward.has("gear"):
				rarity = String(reward.gear[0].get("rarity", "common"))
				rare = rarity in ["rare", "epic", "legendary"]
			else:
				rare = Sim.ITEMS[key].kind == "scroll"
		var drop := LOOT_SCENE.instantiate()
		drops.add_child(drop)
		drop.reduced_motion = reduced
		var cue := &"legendary_drop" if rarity == "legendary" else (&"epic_drop" if rarity == "epic" else (&"treasure" if rare else (&"coin" if reward.meso > 0 else &"gather")))
		drop.collected.connect(arrive.bind(cue), CONNECT_ONE_SHOT)
		var spread := (i - (parcels.size() - 1) * 0.5) * 23.0
		drop.launch(at, spread, hunter, icon, tint, rare, claim.bind(reward), rarity)
