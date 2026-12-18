extends Node
## Spawn schedule, alive/pending bookkeeping, safe spawn placement and titan AI ticks for one wave at a time
## (spec §7.3). A wave is cleared only when nothing is pending and every spawned titan is dead.

signal spawned(titan: Node2D)

const Look = preload("res://scripts/look.gd")
const TitanScene = preload("res://scenes/titan.tscn")
const SLOT_JITTER := 18.0
const RANDOM_TRIES := 30

var cfg: CombatConfig
var field := Rect2(0, 0, 540, 960)
var container: Node2D
var slots: Array[Vector2] = []
var bumpers: Array = []
## Live titans in spawn order, shared by reference with the player. Dead ones are pruned at the next tick.
var titans: Array = []
var pending: Array[StringName] = []
## Tests and the dev panel: no spawning, walking or attacking.
var frozen := false

var _def: WaveDefinition
var _rng := RandomNumberGenerator.new()
var relay_target_id := -1
var _formation: Array[Vector2] = []
var _spawn_left := 0.0
var _next_id := 1
# Cosmetic rolls must not change spawn points, encounter order or loot.
var _appearance := RandomNumberGenerator.new()
var _skins: Array[String] = []
var _heights: Array[float] = []


func start(definition: WaveDefinition, rng_seed: int, avoid: Vector2) -> void:
	clear_all()
	_def = definition
	_formation = definition.formation.duplicate()
	_rng.seed = rng_seed
	_appearance.seed = rng_seed ^ 0x4ac31
	_skins.clear()
	_heights.clear()
	pending.clear()
	for i: Variant in definition.normal:
		pending.append(&"normal")
	for i: Variant in definition.abnormal:
		pending.append(&"abnormal")
	for i: Variant in definition.armored:
		pending.append(&"armored")
	# Solid enemies reflect the player. Keep the opening relay passable.
	var reserved := 0 if _formation.is_empty() else mini(2, definition.normal)
	for i: int in range(pending.size() - 1, reserved, -1):
		var j := _rng.randi_range(reserved, i)
		var tmp := pending[i]
		pending[i] = pending[j]
		pending[j] = tmp
	var free_slots := slots.duplicate()
	for i: int in range(free_slots.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Vector2 = free_slots[i]
		free_slots[i] = free_slots[j]
		free_slots[j] = tmp
	for i: int in mini(definition.initial, pending.size()):
		var at: Variant = _pick_spot(avoid, free_slots)
		if at == null:
			break
		var spawned_titan := _spawn(pending.pop_front(), at, definition.relay_trial and i < 3)
		if definition.relay_trial and i == 2:
			relay_target_id = spawned_titan.id
	_spawn_left = definition.spawn_interval


func tick(dt: float, levi_pos: Vector2) -> void:
	# In place (Levi holds the same array). A dead titan frees itself in its own _process, which keeps running while
	# the run is paused or on a choice screen and this tick does not, so the list can hold freed titans here.
	for i: int in range(titans.size() - 1, -1, -1):
		if not is_instance_valid(titans[i]) or titans[i].dead:
			titans.remove_at(i)
	if frozen or dt <= 0.0:
		return
	_spawn_left -= dt
	if _spawn_left <= 0.0 and not pending.is_empty() and titans.size() < _def.max_alive:
		var at: Variant = _pick_spot(levi_pos, [])
		if at != null:  # no safe spot: try again next interval
			_spawn(pending.pop_front(), at)
		_spawn_left = _def.spawn_interval
	for t: Node2D in titans:
		t.tick(dt, levi_pos)
	_separate()


func cleared() -> bool:
	return pending.is_empty() and titans.all(func(t: Variant) -> bool: return not is_instance_valid(t) or t.dead)


func alive() -> int:
	return titans.filter(func(t: Variant) -> bool: return is_instance_valid(t) and not t.dead).size()


func by_id(titan_id: int) -> Node2D:
	for t: Node2D in titans:
		if t.id == titan_id:
			return t
	return null


func clear_all() -> void:
	relay_target_id = -1
	for t: Variant in titans:
		if is_instance_valid(t):
			t.remove()
	titans.clear()
	pending.clear()


## Direct placement for tests and debugging; skips the safety checks.
func spawn_at(kind: StringName, at: Vector2) -> Node2D:
	return _spawn(kind, at)


func _spawn(kind: StringName, at: Vector2, practice := false) -> Node2D:
	var t := TitanScene.instantiate()
	var hp_scale := _def.hp_scale if _def else 1.0
	if practice:
		hp_scale = cfg.base_damage * 0.6 / cfg.normal_hp
	t.setup(cfg, kind, hp_scale)
	if not t.is_boss_part():
		if _skins.is_empty():
			_skins.assign(Look.FIELD_SKINS)
			_heights.assign([7.0, 8.75, 10.5])
		t.skin_key = _skins.pop_at(_appearance.randi_range(0, _skins.size() - 1))
		t.visual_height = _heights.pop_at(_appearance.randi_range(0, _heights.size() - 1)) + _appearance.randf_range(0.0, 1.0)
	t.id = _next_id
	_next_id += 1
	t.position = at
	container.add_child(t)
	titans.append(t)
	spawned.emit(t)
	return t


## Authored slots first (with jitter), then random spots; null when nothing is safe.
func _pick_spot(avoid: Vector2, free_slots: Array) -> Variant:
	# Keep authored pairs collinear. A player moving into a reserve position
	# can invalidate it, so check again at the actual reinforcement tick.
	while not _formation.is_empty():
		var point: Vector2 = _formation.pop_front()
		if _is_safe(point, avoid):
			return point
	while not free_slots.is_empty():
		var at: Vector2 = free_slots.pop_back() + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * SLOT_JITTER
		if _is_safe(at, avoid):
			return at
	for i: Variant in RANDOM_TRIES:
		var inner := field.grow(-40.0)
		var at := Vector2(_rng.randf_range(inner.position.x, inner.end.x), _rng.randf_range(inner.position.y, inner.end.y))
		if _is_safe(at, avoid):
			return at
	return null


func _is_safe(at: Vector2, avoid: Vector2) -> bool:
	if not field.grow(-30.0).has_point(at) or at.distance_to(avoid) < cfg.spawn_safety_radius:
		return false
	for b: Node2D in bumpers:
		if b.clearance(at) < 34.0:
			return false
	for t: Node2D in titans:
		if not t.dead and at.distance_to(t.position) < t.radius * 2.0 + 16.0:
			return false
	return true


## Cheap pairwise push-apart plus tree and wall avoidance (ponytail: O(n^2), fine for the ~30 alive at most).
func _separate() -> void:
	for i: int in titans.size():
		var a: Node2D = titans[i]
		if a.dead or a.is_boss_part():  # boss targets stay where boss.gd put them
			continue
		for j: int in range(i + 1, titans.size()):
			var b: Node2D = titans[j]
			if b.dead or b.is_boss_part():
				continue
			var d: Vector2 = b.position - a.position
			var need: float = a.radius + b.radius + 4.0
			if d.length() < need:
				var push := (d.normalized() if d.length() > 0.01 else Vector2.RIGHT) * (need - d.length()) * 0.5
				a.position -= push
				b.position += push
		for bumper: Node2D in bumpers:
			a.position = bumper.push_out(a.position, a.radius)
		var inner := field.grow(-a.radius)
		a.position = a.position.clamp(inner.position, inner.end)
