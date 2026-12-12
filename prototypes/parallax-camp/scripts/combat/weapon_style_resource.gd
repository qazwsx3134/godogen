class_name WeaponStyleResource
extends Resource

enum Delivery { BLADE, ARROW, SPELL }

@export var delivery := Delivery.BLADE
@export var reach := 30.0
@export var grip := Vector2(4, -18)
@export var weapon_height := 27.0
@export var angles := Vector3(-40, -125, 75)
@export var effect_color := Color(1.0, 0.63, 0.27)
@export var effect_size := 1.0
@export_range(30.0, 70.0) var blade_half_angle := 60.0
@export_range(1.0, 12.0) var projectile_radius := 3.5
@export_range(8.0, 72.0) var blast_radius := 31.0
