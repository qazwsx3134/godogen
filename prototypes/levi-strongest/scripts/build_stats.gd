extends RefCounted
## The player's effective build: permanent talents, equipped gear and this run's skills (run_skills.gd). The player
## and RunDirector read every bonus from here, so neither needs to know where a bonus comes from.

const RunSkills = preload("res://scripts/run_skills.gd")

var talents: RefCounted
var armory: RefCounted
var run: RefCounted = RunSkills.new(RandomNumberGenerator.new())


func _init(talent_tree: RefCounted, gear: RefCounted) -> void:
	talents = talent_tree
	armory = gear


func has(id: StringName) -> bool:
	return talents.has(id) or (id == &"chain_pursuit" and run.rank("pursuit") > 0)


func air_turns() -> int:
	return talents.air_turns()


func blade_wear_multiplier() -> float:
	return talents.blade_wear_multiplier() * (1.0 - minf(armory.stat(&"blade_saving"), 0.8))


func spare_blade_bonus() -> int:
	return talents.spare_blade_bonus()


func reach_bonus() -> float:
	return talents.reach_bonus() + armory.stat(&"reach") + 4.0 * run.rank("reach")


func gas_max_multiplier() -> float:
	return talents.gas_max_multiplier() + armory.stat(&"gas_max") + 0.25 * run.rank("tank")


func gas_drain_multiplier() -> float:
	return talents.gas_drain_multiplier() * (1.0 - minf(armory.stat(&"gas_saving"), 0.8))


func launch_multiplier() -> float:
	return talents.launch_multiplier() + armory.stat(&"launch") + 0.1 * run.rank("power")


func drop_multiplier() -> float:
	return talents.drop_multiplier()


func energy_multiplier() -> float:
	return talents.energy_multiplier() + armory.stat(&"energy") + 0.3 * run.rank("focus")


func spin_duration_bonus() -> float:
	return talents.spin_duration_bonus() + armory.stat(&"spin_time") + 1.0 * run.rank("spin")


func kill_speed_bonus() -> float:
	return talents.kill_speed_bonus() + armory.stat(&"kill_speed") + 0.04 * run.rank("rush")


func spin_radius_bonus() -> float:
	return talents.spin_radius_bonus()


func damage_multiplier() -> float:
	return 1.0 + armory.stat(&"damage") + 0.2 * run.rank("sharp")


## Half-hearts are not shown: max HP bonus rounds down (N leather +0.5, R +1, SR +1.75, UR +3).
func max_hp_bonus() -> int:
	return int(armory.stat(&"max_hp")) + run.rank("heart")


func tree_speed_bonus() -> float:
	return armory.stat(&"tree_speed")
