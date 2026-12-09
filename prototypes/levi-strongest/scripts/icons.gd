extends RefCounted
## Generated icon art (art_src/README.md) by name: assets/art/icons/<name>.png. Gear items use their own id.

const RUN_SKILL := {"sharp": "sharp", "reach": "reach", "tank": "tank", "blades": "blade_rack", "heart": "heart_up",
	"focus": "focus", "spin": "spin", "power": "power", "rush": "rush", "pursuit": "pursuit", "heal": "bandage",
	"angel_heal": "angel"}
const TALENT := {&"whetstone": "whetstone", &"spare_rack": "blade_rack", &"long_blade": "reach", &"chain_pursuit": "pursuit",
	&"big_tank": "tank", &"gas_saver": "gas_saver", &"launch_power": "power", &"scavenger": "scavenger",
	&"air_turn": "air_turn", &"focus": "focus", &"long_spin": "spin", &"kill_boost": "kill_boost", &"wide_spin": "wide_spin"}


static func get_icon(name: String) -> Texture2D:
	return load("res://assets/art/icons/%s.png" % name)
