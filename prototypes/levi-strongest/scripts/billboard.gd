extends Node3D
## One 2.5D billboard character or prop (shaders/billboard.gdshader) with a ground shadow (kit sprite3d_shadow).
## The node origin is the feet. Each instance copies its materials in _ready so many can differ.

@export var texture: Texture2D:
	set(value):
		texture = value
		_apply()
@export var height := 1.5  ## metres; width follows the texture aspect
@export var shadow_scale := 0.7  ## shadow width relative to the sprite width
@export var lean := 0.8  ## the art is drawn from slightly above: mostly face the camera (skill sprite-actors-3d §3)

var _mat: ShaderMaterial
var _shadow_mat: ShaderMaterial

@onready var sprite: MeshInstance3D = %Sprite
@onready var shadow: MeshInstance3D = %Shadow


func _ready() -> void:
	_mat = (sprite.material_override as ShaderMaterial).duplicate()
	sprite.material_override = _mat
	_shadow_mat = (shadow.material_override as ShaderMaterial).duplicate()
	shadow.material_override = _shadow_mat
	_apply()


func _apply() -> void:
	if _mat == null or texture == null:
		return
	_mat.set_shader_parameter(&"tex", texture)
	_mat.set_shader_parameter(&"lean", lean)
	var w := height * float(texture.get_width()) / float(texture.get_height())
	sprite.scale = Vector3(w, height, 1.0)
	shadow.scale = Vector3.ONE * w * shadow_scale  # the kit shadow shader flattens it into an oval


func set_look(facing: float, flash: float, squash: float, fade := 1.0, tilt := 0.0, phase := 0.0, bob := 0.0) -> void:
	_mat.set_shader_parameter(&"facing", facing)
	_mat.set_shader_parameter(&"flash", flash)
	_mat.set_shader_parameter(&"squash", squash)
	_mat.set_shader_parameter(&"fade", fade)
	_mat.set_shader_parameter(&"tilt", tilt)
	_mat.set_shader_parameter(&"phase", phase)
	_mat.set_shader_parameter(&"bob", bob)
	shadow.visible = fade > 0.05
