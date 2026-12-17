extends Node
## Bridge facade between Godot games and the iOS SwiftGodotKit host (`NativeBridge` singleton).
## Falls back to deterministic in-memory mocks when running standalone in the editor or headless tests.

signal profile_updated(profile: Dictionary)
signal entitlements_updated(entitlements: Dictionary)
signal cloud_save_resolved(slot: String, json_text: String)
signal app_lifecycle(state: String)

const SINGLETON_NAME := "NativeBridge"

var _bridge: Object = null
var _mock_kv: Dictionary = {}
var _mock_profile: Dictionary = {
	"player_id": "local_guest",
	"display_name": "Guest",
	"is_authenticated": false,
	"source": "guest",
}
var _mock_entitlements: Dictionary = {
	"is_vip": false,
	"expires_at": 0,
	"unlocked_skus": [],
}


func _ready() -> void:
	if Engine.has_singleton(SINGLETON_NAME):
		attach_bridge(Engine.get_singleton(SINGLETON_NAME))


func attach_bridge(bridge: Object) -> void:
	_disconnect_bridge()
	_bridge = bridge
	if _bridge == null:
		return
	if _bridge.has_signal("profile_updated"):
		_bridge.connect("profile_updated", _on_bridge_profile_updated)
	if _bridge.has_signal("entitlements_updated"):
		_bridge.connect("entitlements_updated", _on_bridge_entitlements_updated)
	if _bridge.has_signal("cloud_save_resolved"):
		_bridge.connect("cloud_save_resolved", _on_bridge_cloud_save_resolved)
	if _bridge.has_signal("app_lifecycle"):
		_bridge.connect("app_lifecycle", _on_bridge_app_lifecycle)


func _exit_tree() -> void:
	_disconnect_bridge()


func _disconnect_bridge() -> void:
	if _bridge == null:
		return
	if _bridge.has_signal("profile_updated") and _bridge.is_connected("profile_updated", _on_bridge_profile_updated):
		_bridge.disconnect("profile_updated", _on_bridge_profile_updated)
	if _bridge.has_signal("entitlements_updated") and _bridge.is_connected("entitlements_updated", _on_bridge_entitlements_updated):
		_bridge.disconnect("entitlements_updated", _on_bridge_entitlements_updated)
	if _bridge.has_signal("cloud_save_resolved") and _bridge.is_connected("cloud_save_resolved", _on_bridge_cloud_save_resolved):
		_bridge.disconnect("cloud_save_resolved", _on_bridge_cloud_save_resolved)
	if _bridge.has_signal("app_lifecycle") and _bridge.is_connected("app_lifecycle", _on_bridge_app_lifecycle):
		_bridge.disconnect("app_lifecycle", _on_bridge_app_lifecycle)
	_bridge = null


func is_native_hosted() -> bool:
	return _bridge != null


func get_player_profile() -> Dictionary:
	if _bridge != null and _bridge.has_method("get_player_profile"):
		var raw: Variant = _bridge.call("get_player_profile")
		if raw is Dictionary:
			return raw
		if raw is String:
			return _parse_dict(raw, _mock_profile)
	return _mock_profile.duplicate(true)


func get_entitlements() -> Dictionary:
	if _bridge != null and _bridge.has_method("get_entitlements"):
		var raw: Variant = _bridge.call("get_entitlements")
		if raw is Dictionary:
			return raw
		if raw is String:
			return _parse_dict(raw, _mock_entitlements)
	return _mock_entitlements.duplicate(true)


func open_paywall(source: String = "") -> void:
	if _bridge != null and _bridge.has_method("open_paywall"):
		_bridge.call("open_paywall", source)


func purchase(sku: String) -> void:
	if _bridge != null and _bridge.has_method("purchase"):
		_bridge.call("purchase", sku)


func restore_purchases() -> void:
	if _bridge != null and _bridge.has_method("restore_purchases"):
		_bridge.call("restore_purchases")


func save_secure_kv(key: String, value: String) -> bool:
	if key.is_empty():
		return false
	if _bridge != null and _bridge.has_method("save_secure_kv"):
		return bool(_bridge.call("save_secure_kv", key, value))
	_mock_kv[key] = value
	return true


func load_secure_kv(key: String) -> String:
	if key.is_empty():
		return ""
	if _bridge != null and _bridge.has_method("load_secure_kv"):
		return str(_bridge.call("load_secure_kv", key))
	return str(_mock_kv.get(key, ""))


func sync_cloud_save(slot: String, json_text: String) -> void:
	if _bridge != null and _bridge.has_method("sync_cloud_save"):
		_bridge.call("sync_cloud_save", slot, json_text)


func trigger_haptic(style: String = "medium") -> void:
	if _bridge != null and _bridge.has_method("trigger_haptic"):
		_bridge.call("trigger_haptic", style)


func get_safe_area() -> Rect2:
	if _bridge != null and _bridge.has_method("get_safe_area"):
		var raw: Variant = _bridge.call("get_safe_area")
		if raw is Rect2:
			return raw
	return DisplayServer.get_display_safe_area()


func _on_bridge_profile_updated(profile_json: String) -> void:
	profile_updated.emit(_parse_dict(profile_json, _mock_profile))


func _on_bridge_entitlements_updated(entitlements_json: String) -> void:
	entitlements_updated.emit(_parse_dict(entitlements_json, _mock_entitlements))


func _on_bridge_cloud_save_resolved(slot: String, json_text: String) -> void:
	cloud_save_resolved.emit(slot, json_text)


func _on_bridge_app_lifecycle(state: String) -> void:
	app_lifecycle.emit(state)


static func _parse_dict(json_text: String, fallback: Dictionary) -> Dictionary:
	var parsed: Variant = JSON.parse_string(json_text)
	if parsed is Dictionary:
		return parsed
	return fallback.duplicate(true)
