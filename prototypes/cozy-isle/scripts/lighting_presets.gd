class_name LightingPresets
extends RefCounted

const ORDER: Array[String] = ["day", "sunset", "night"]

const PRESETS: Dictionary = {
	"day": {
		"label": "☀ 晴晝",
		"sun_rot": Vector3(-48.0, 38.0, 0.0),
		"sun_color": Color(1.0, 0.96, 0.88),
		"sun_energy": 0.98,
		"fill_color": Color(0.68, 0.82, 1.0),
		"fill_energy": 0.40,
		"sky_top": Color(0.42, 0.68, 0.92),
		"sky_horizon": Color(0.86, 0.93, 0.96),
		"ground_horizon": Color(0.76, 0.84, 0.88),
		"ground_bottom": Color(0.46, 0.58, 0.68),
		"fog_color": Color(0.84, 0.90, 0.94),
		"fog_density": 0.0042,
		"ambient_energy": 0.56,
		"exposure": 0.93,
		"glow_intensity": 0.45,
		"vignette_strength": 0.28,
		"lamp_strength": 0.0,
		"window_strength": 0.0,
		"fireflies": false,
		"day_motes": true,
	},
	"sunset": {
		"label": "🌅 黃昏",
		"sun_rot": Vector3(-38.0, 48.0, 0.0),
		"sun_color": Color("c2dcdb"),
		"sun_energy": 0.36,
		"fill_color": Color("7091a6"),
		"fill_energy": 0.22,
		"sky_top": Color("253339"),
		"sky_horizon": Color("485255"),
		"ground_horizon": Color("41494c"),
		"ground_bottom": Color("282f35"),
		"fog_color": Color("536465"),
		"fog_density": 0.002,
		"ambient_energy": 0.48,
		"exposure": 0.78,
		"glow_intensity": 0.82,
		"vignette_strength": 0.41,
		"lamp_strength": 0.47,
		"window_strength": 0.46,
		"fireflies": true,
		"day_motes": false,
	},
	"night": {
		"label": "🌙 星夜",
		"sun_rot": Vector3(-55.0, -32.0, 0.0),
		"sun_color": Color(0.54, 0.68, 0.96),
		"sun_energy": 0.42,
		"fill_color": Color(0.22, 0.30, 0.54),
		"fill_energy": 0.30,
		"sky_top": Color(0.04, 0.07, 0.16),
		"sky_horizon": Color(0.13, 0.19, 0.34),
		"ground_horizon": Color(0.09, 0.13, 0.24),
		"ground_bottom": Color(0.03, 0.05, 0.11),
		"fog_color": Color(0.12, 0.17, 0.30),
		"fog_density": 0.0062,
		"ambient_energy": 0.36,
		"exposure": 1.02,
		"glow_intensity": 1.15,
		"vignette_strength": 0.46,
		"lamp_strength": 1.0,
		"window_strength": 0.62,
		"fireflies": true,
		"day_motes": false,
	},
}


static func get_preset(mode: String) -> Dictionary:
	if PRESETS.has(mode):
		return PRESETS[mode]
	return PRESETS["day"]
