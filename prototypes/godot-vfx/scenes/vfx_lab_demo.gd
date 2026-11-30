extends Node3D
## Interactive showcase for VFEZ modular shaders & vfx.lab layered 3D celebration rigs.

const Vfez := preload("res://addons/godot_vfx/vfez/vfez_material_3d.gd")

@onready var crystal: MeshInstance3D = %DemoCrystal
@onready var aura: Node3D = %GemAura3D
@onready var beam: Node3D = %SkyBeam3D
@onready var burst: Node3D = %ImpactBurst3D
@onready var status_label: Label = %StatusLabel

var _current_tier := 2


func _ready() -> void:
	%Tier1Btn.pressed.connect(_show_tier.bind(1, Color("f6c25b"), false, "Tier 1 · 方解石溫潤微光"))
	%Tier2Btn.pressed.connect(_show_tier.bind(2, Color("b975ff"), false, "Tier 2 · 紫水晶稀有光暈"))
	%Tier3Btn.pressed.connect(_show_tier.bind(3, Color("ff5c72"), false, "Tier 3 · 緋紅星鑽雙層星環"))
	%UniqueBtn.pressed.connect(_show_tier.bind(4, Color("ffffff"), true, "Tier 4 · 獨特虹晶石心（七彩光暈＋光束）"))
	%BeamBtn.pressed.connect(_fire_beam)
	%BurstBtn.pressed.connect(_trigger_burst)
	_show_tier(2, Color("b975ff"), false, "Tier 2 · 紫水晶稀有光暈")


func _process(delta: float) -> void:
	crystal.rotation.y += delta * 0.7


func _show_tier(tier: int, tint: Color, prismatic: bool, title: String) -> void:
	_current_tier = tier
	status_label.text = title
	aura.play_tier(tier, tint, prismatic)
	crystal.material_overlay = Vfez.crystal_glow_material(tint, 0.7 + float(tier) * 0.45, prismatic)
	if prismatic:
		beam.fire(tint, true, 1.25)


func _fire_beam() -> void:
	var tint: Color = aura.active_tint if aura.is_active else Color("b975ff")
	beam.fire(tint, aura.is_prismatic, 1.0 + float(_current_tier) * 0.12)


func _trigger_burst() -> void:
	var tint: Color = aura.active_tint if aura.is_active else Color("ffe699")
	burst.trigger(crystal.global_position, Vector3.UP, tint, 1.1, aura.is_prismatic)

