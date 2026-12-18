extends RefCounted
## Player settings that outlive a save: reduced motion, volume and text size. Kept in their own file so
## resetting a hunt save, or a test save, never touches them.

const ZOOMS: Array[float] = [1.0, 1.2, 1.4]
const ZOOM_NAMES: Array[String] = ["標準", "大", "特大"]
const VOLUMES: Array[float] = [1.0, 0.7, 0.4, 0.0]

static var path := "user://prefs.cfg"
static var reduced_motion := false
static var volume := 1.0  # linear 0..1, master bus
static var text_size := 0  # index into ZOOMS


## The design canvas shrinks by this factor, so every control and line of text grows with it.
static func ui_zoom() -> float:
	return ZOOMS[clampi(text_size, 0, ZOOMS.size() - 1)]


static func load_file() -> void:
	reduced_motion = false
	volume = 1.0
	text_size = 0
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	reduced_motion = bool(cfg.get_value("prefs", "reduced_motion", false))
	volume = clampf(float(cfg.get_value("prefs", "volume", 1.0)), 0.0, 1.0)
	text_size = clampi(int(cfg.get_value("prefs", "text_size", 0)), 0, ZOOMS.size() - 1)


static func save_file() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("prefs", "reduced_motion", reduced_motion)
	cfg.set_value("prefs", "volume", volume)
	cfg.set_value("prefs", "text_size", text_size)
	if cfg.save(path) != OK:
		push_warning("Unable to save preferences to %s" % path)


static func apply_volume() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Master"), linear_to_db(maxf(volume, 0.0001)))
