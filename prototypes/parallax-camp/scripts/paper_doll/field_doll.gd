extends "res://scripts/paper_doll/wz283_preview.gd"
## All part IDs reference the supplied HAR. No combat stats live here.
const STEP := preload("res://scripts/player.gd").DOLL_STEP
const LOOKS := {
	"warrior": {"face":22043,"hair":35180,"overall":1050819,"shoes":1070120,"weapon":1542048},
	"fighter": {"face":57047,"hair":65830,"overall":1050855,"shoes":1070166,"weapon":1542099},
	"page": {"face":58220,"hair":66704,"overall":1050908,"shoes":1070189,"weapon":1542006},
	"archer": {"face":58060,"hair":66884,"top":1040045,"bottom":1060035,"shoes":1070211,"weapon":1216015},
	"wind_hunter": {"face":57211,"hair":68626,"overall":1051908,"shoes":1071221,"weapon":1216006},
	"mage": {"face":58338,"hair":68776,"overall":1051931,"shoes":1074255,"weapon":1215000},
	"star_mage": {"face":57738,"hair":66220,"overall":1051982,"shoes":1074229,"weapon":1215017},
}
var look := ""
var idle_time := 0.0


func _ready() -> void:
	show_debug_anchors = false
	_load_manifest()
	visible = available


func dress(job: String, hat := false) -> void:
	if not available:
		return
	var key := job if LOOKS.has(job) else "warrior"
	var id := key + ("_hat" if hat else "")
	if look == id:
		return
	look = id
	for slot in equipped:
		if slot not in ["body", "head"]:
			equipped[slot] = LOOKS[key].get(slot, 0)
	if hat:
		equipped.hat = 1000109
	rebuild()


func pose(name_: String, left: bool) -> void:
	facing_left = left
	if current_pose != name_:
		set_pose(name_)


func idle(delta: float, left: bool) -> void:
	idle_time = fmod(idle_time + delta, 1.6)
	pose("stand1/%d" % [0, 1, 2, 1][int(idle_time / 0.4)], left)


func follow(art: AnimatedSprite2D, distance: float, move, frame: int, family: String, delta: float) -> void:
	if not available:
		return
	var left := art.flip_h
	if move != null or art.animation != &"run":
		foot_offset = 0.0
	modulate = art.modulate
	rotation = art.rotation
	if move != null:
		var action := "shoot1" if family == "bow" else ("heal" if family == "staff" else "swingO1")
		var phase := 0 if frame < move.strike_frames[0] else (1 if frame < move.strike_frames[-1] + 5 else 2)
		pose("%s/%d" % [action, phase], left)
	elif art.animation == &"run":
		# Follow actual post-collision displacement. Hold the support foot between poses.
		var step := distance / STEP
		pose("walk1/%d" % (floori(step) % 4), left)
		foot_offset = fmod(distance, STEP) - STEP * 0.5
	elif art.animation in [&"rise", &"apex", &"fall"]:
		pose("jump/0", left)
	else:
		idle(delta, left)
	scale = Vector2(1 if left else -1, 1) * art.scale
