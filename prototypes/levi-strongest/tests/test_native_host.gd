extends SceneTree
## Unit test for NativeHost (standalone mock fallback + attached native bridge forwarding).

const NativeHostScript = preload("res://addons/proto_kit/native_host.gd")


class FakeBridge extends Object:
	signal profile_updated(profile_json: String)
	signal entitlements_updated(entitlements_json: String)
	signal cloud_save_resolved(slot: String, json_text: String)
	signal app_lifecycle(state: String)

	var last_paywall_source := ""
	var last_purchase_sku := ""
	var restored := false
	var last_haptic := ""
	var last_cloud_slot := ""
	var last_cloud_json := ""
	var kv: Dictionary = {}

	func get_player_profile() -> String:
		return JSON.stringify({
			"player_id": "gc_123",
			"display_name": "LeviAckerman",
			"is_authenticated": true,
			"source": "game_center",
		})

	func get_entitlements() -> String:
		return JSON.stringify({
			"is_vip": true,
			"expires_at": 1893456000,
			"unlocked_skus": ["vip_monthly"],
		})

	func open_paywall(source: String) -> void:
		last_paywall_source = source

	func purchase(sku: String) -> void:
		last_purchase_sku = sku

	func restore_purchases() -> void:
		restored = true

	func save_secure_kv(key: String, value: String) -> bool:
		kv[key] = value
		return true

	func load_secure_kv(key: String) -> String:
		return str(kv.get(key, ""))

	func sync_cloud_save(slot: String, json_text: String) -> void:
		last_cloud_slot = slot
		last_cloud_json = json_text

	func trigger_haptic(style: String) -> void:
		last_haptic = style


var _fails := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		print("FAIL: ", label)
		_fails += 1


func _init() -> void:
	var host: Node = NativeHostScript.new()
	root.add_child(host)

	# 1. Standalone mock mode
	_check(not host.is_native_hosted(), "standalone defaults to non-native mock")
	var guest: Dictionary = host.get_player_profile()
	_check(guest.get("source", "") == "guest", "mock profile defaults to guest")
	var ent: Dictionary = host.get_entitlements()
	_check(ent.get("is_vip", true) == false, "mock entitlements defaults to non-vip")
	_check(host.save_secure_kv("k1", "v1"), "mock save_secure_kv succeeds")
	_check(host.load_secure_kv("k1") == "v1", "mock load_secure_kv roundtrips")

	# 2. Attached bridge mode
	var fake := FakeBridge.new()
	host.attach_bridge(fake)
	_check(host.is_native_hosted(), "attach_bridge marks native hosted")
	var gc_profile: Dictionary = host.get_player_profile()
	_check(gc_profile.get("player_id", "") == "gc_123", "bridge get_player_profile parses json")
	var gc_ent: Dictionary = host.get_entitlements()
	_check(gc_ent.get("is_vip", false) == true, "bridge get_entitlements parses json")

	host.open_paywall("hub_banner")
	host.purchase("vip_monthly")
	host.restore_purchases()
	host.trigger_haptic("heavy")
	host.sync_cloud_save("profile", "{\"level\":5}")
	_check(fake.last_paywall_source == "hub_banner", "open_paywall forwarded")
	_check(fake.last_purchase_sku == "vip_monthly", "purchase forwarded")
	_check(fake.restored, "restore_purchases forwarded")
	_check(fake.last_haptic == "heavy", "trigger_haptic forwarded")
	_check(fake.last_cloud_slot == "profile" and fake.last_cloud_json == "{\"level\":5}", "sync_cloud_save forwarded")

	# 3. Signal forwarding
	var got_lifecycle: Array[String] = []
	host.app_lifecycle.connect(func(s: String) -> void: got_lifecycle.append(s))
	fake.app_lifecycle.emit("pause")
	_check(got_lifecycle.size() == 1 and got_lifecycle[0] == "pause", "app_lifecycle signal forwarded")

	host.free()
	fake.free()

	if _fails > 0:
		push_error("test_native_host failed: %d" % _fails)
		quit(1)
	else:
		print("ALL PASS (test_native_host)")
		quit(0)
