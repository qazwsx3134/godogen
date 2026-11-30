extends RefCounted

const PACK_CAPACITY := 5
const CART_CAPACITY := 20
const STORAGE_CAPACITY := 30

const PITY_LIMIT := 80
const Minerals = preload("res://mineral_catalog.gd")
const RARE_CHANCE := 0.01
const STAR_RUBY_CHANCE := 0.005
const UNIQUE_CHANCE := 0.004

var misses := 0
var first_plain := true
var unique_spawned := false
var rare_boost := 1.0
var rng := RandomNumberGenerator.new()
var contents: Dictionary[int, int] = {}
var pack: Array[int] = []
var cart: Array[int] = []
var storage: Array[int] = []
var next_id := 0
var pack_capacity := PACK_CAPACITY
var cart_capacity := CART_CAPACITY
var storage_capacity := STORAGE_CAPACITY
var reserved_pack := 0
var reserved_cart := 0
var reserved_storage := 0
var rare_ids: Dictionary[int, bool] = {}
var known_minerals: Dictionary[int, int] = {}


func collect(using_cart: bool, rare := false) -> bool:
	if not reserve_collection(using_cart):
		return false
	finish_collection(using_cart, rare)
	return true


func reserve_collection(using_cart: bool) -> bool:
	if not has_room(using_cart):
		return false
	if using_cart:
		reserved_cart += 1
	else:
		reserved_pack += 1
	return true


func finish_collection(using_cart: bool, rare: bool, mineral := -1) -> void:
	if using_cart:
		reserved_cart -= 1
	else:
		reserved_pack -= 1
	var destination := cart if using_cart else pack
	var id := _new_ore(rare and mineral != 2)
	if mineral >= 2:
		known_minerals[id] = mineral
	_select_contents(id, true)
	destination.append(id)


func _select_contents(id: int, manual: bool) -> void:
	var hardness := stone_hardness(id)
	var result: int
	if known_minerals.has(id) or rare_ids.has(id):
		result = known_minerals.get(id, 3)
	elif manual and first_plain:
		first_plain = false
		result = 1
	elif manual and (misses >= PITY_LIMIT - 1 or rng.randf() < RARE_CHANCE * rare_boost):
		result = 3
	elif manual and not unique_spawned and rng.randf() < UNIQUE_CHANCE * rare_boost:
		unique_spawned = true
		result = Minerals.UNIQUE_INDEX
	elif manual and rng.randf() < STAR_RUBY_CHANCE * rare_boost:
		result = Minerals.STAR_RUBY_INDEX
	else:
		result = Minerals.draw_mineral(rng, hardness, false, unique_spawned, rare_boost)
	contents[id] = result
	if manual:
		misses = 0 if result >= 3 else misses + 1


func _new_ore(rare: bool) -> int:
	var id := next_id
	if rare:
		rare_ids[id] = true
	next_id += 1
	return id


func has_room(using_cart: bool) -> bool:
	return cart.size() + reserved_cart < cart_capacity if using_cart else pack.size() + reserved_pack < pack_capacity


func unload(cart_present: bool) -> int:
	var before := storage.size()
	_store(pack)
	if cart_present:
		_store(cart)
	return storage.size() - before


func _store(source: Array[int]) -> void:
	while not source.is_empty() and has_storage_room():
		storage.append(source.pop_front())


func has_storage_room() -> bool:
	return storage.size() + reserved_storage < storage_capacity


func reserve_storage_slot() -> bool:
	if not has_storage_room():
		return false
	reserved_storage += 1
	return true


func deliver_reserved_ore() -> void:
	reserved_storage -= 1
	var id := _new_ore(false)
	_select_contents(id, false)
	storage.append(id)


func stone_hardness(id: int) -> int:
	if known_minerals.has(id):
		return known_minerals[id]
	if rare_ids.has(id):
		return 3
	return 2 if id % 5 == 4 else 1


func take_known_mineral(id: int) -> int:
	var mineral: int = contents.get(id, known_minerals.get(id, 3 if rare_ids.has(id) else -1))
	contents.erase(id)
	known_minerals.erase(id)
	rare_ids.erase(id)
	return mineral


func take_stored(max_hardness: int) -> int:
	for index in storage.size():
		var id := storage[index]
		if stone_hardness(id) <= max_hardness:
			storage.remove_at(index)
			return id
	return -1
