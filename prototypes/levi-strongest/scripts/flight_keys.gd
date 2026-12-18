extends RefCounted
## Per-joint local offsets, keyed in milliseconds. The four stride previews share glide.
const DEFAULT := "res://data/flight_poses_v1.json"
const PATH := "user://flight_poses_v1.json"
const LENGTHS := {"fly": 1450, "glide": 840, "slash_left": 520, "slash_right": 520, "kick": 750, "land": 1100}
const JOINTS := {
	"Hips": "骨盆・全身", "Spine": "腰部", "Spine1": "軀幹", "Spine2": "胸口",
	"Neck": "頸部", "Head": "頭部",
	"LeftShoulder": "左肩", "LeftArm": "左上臂", "LeftForeArm": "左肘", "LeftHand": "左腕",
	"RightShoulder": "右肩", "RightArm": "右上臂", "RightForeArm": "右肘", "RightHand": "右腕",
	"LeftUpLeg": "左大腿", "LeftLeg": "左膝", "LeftFoot": "左腳踝",
	"RightUpLeg": "右大腿", "RightLeg": "右膝", "RightFoot": "右腳踝",
	"Offset": "骨盆位移（公分）"
}
var tracks := {}
var path := PATH
var _launch_times: Array[int] = []


func read_file() -> Error:
	var source := path
	if not FileAccess.file_exists(source):
		if path != PATH:
			return OK
		source = DEFAULT
	var decoded: Variant = JSON.parse_string(FileAccess.get_file_as_string(source))
	if not decoded is Dictionary:
		return ERR_FILE_CORRUPT
	var parsed := {}
	for clip: Variant in decoded:
		if not LENGTHS.has(clip) or not decoded[clip] is Dictionary:
			return ERR_FILE_CORRUPT
		parsed[clip] = {}
		for bone: Variant in decoded[clip]:
			var values: Variant = decoded[clip][bone]
			if not JOINTS.has(bone) or not values is Dictionary:
				return ERR_FILE_CORRUPT
			var curve := {}
			for stamp: Variant in values:
				var xyz: Variant = values[stamp]
				if not stamp.is_valid_int() or int(stamp) < 0 or int(stamp) > LENGTHS[clip] or not xyz is Array or xyz.size() != 3:
					return ERR_FILE_CORRUPT
				for component: Variant in xyz:
					if typeof(component) not in [TYPE_INT, TYPE_FLOAT] or absf(component) > 180:
						return ERR_FILE_CORRUPT
				curve[int(stamp)] = Vector3(xyz[0], xyz[1], xyz[2])
			parsed[clip][bone] = curve
	tracks = parsed
	_index_launch()
	return OK


func save_file() -> Error:
	var data := {}
	for clip: Variant in tracks:
		data[clip] = {}
		for bone: Variant in tracks[clip]:
			data[clip][bone] = {}
			for stamp: Variant in tracks[clip][bone]:
				var v: Vector3 = tracks[clip][bone][stamp]
				data[clip][bone][str(stamp)] = [v.x, v.y, v.z]
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var err := file.get_error()
	file.close()
	if err != OK:
		return err
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(path))


func edit(clip: String, bone: String, stamp: int, value: Variant) -> void:
	if value == null:
		var curve: Dictionary = tracks.get(clip, {}).get(bone, {})
		curve.erase(stamp)
		if curve.is_empty() and tracks.has(clip):
			tracks[clip].erase(bone)
			if tracks[clip].is_empty():
				tracks.erase(clip)
		if clip == "fly":
			_index_launch()
		return
	if not tracks.has(clip):
		tracks[clip] = {}
	if not tracks[clip].has(bone):
		tracks[clip][bone] = {}
	tracks[clip][bone][stamp] = value
	if clip == "fly":
		_index_launch()


func _index_launch() -> void:
	_launch_times.clear()
	for curve: Variant in tracks.get("fly", {}).values():
		for key: int in curve:
			if not _launch_times.has(key):
				_launch_times.append(key)
	_launch_times.sort()


# Retime the whole pose together so joints keyed at only one extreme retain
# the exact interpolated values the author saw at the other extreme.
func _launch_time(stamp: int) -> int:
	if _launch_times.size() < 2:
		return stamp
	var previous := 0
	for next: int in _launch_times:
		if stamp == next:
			return stamp
		if stamp < next:
			return roundi(lerpf(previous, next, smoothstep(previous, next, stamp)))
		previous = next
	return previous


func sample(clip: String, bone: String, stamp: int) -> Vector3:
	if clip == "fly":
		stamp = _launch_time(stamp)
	var curve: Dictionary = tracks.get(clip, {}).get(bone, {})
	if curve.has(stamp):
		return curve[stamp]
	var lo := 0
	var hi: int = LENGTHS[clip]
	if clip == "glide":
		# Unedited beats remain neutral, including the loop seam.
		lo = stamp - stamp % 210
		hi = lo + 210
	for key: int in curve:
		if key < stamp:
			lo = maxi(lo, key)
		else:
			hi = mini(hi, key)
	var a: Vector3 = curve.get(lo, Vector3.ZERO)
	var b: Vector3 = curve.get(0 if clip == "glide" and hi == 840 else hi, Vector3.ZERO)
	return a.lerp(b, inverse_lerp(float(lo), float(hi), float(stamp)))


## A slash keyed at both ends is the author's own swing: it moves between whole key poses (flight_arms._key_poses).
## With fewer keys the offsets only adjust the procedural swing.
func is_posed(clip: String) -> bool:
	var stamps := {}
	for curve: Dictionary in tracks.get(clip, {}).values():
		stamps.merge(curve)
	return clip.begins_with("slash") and stamps.has(0) and stamps.has(LENGTHS[clip])


func key_times(clip: String) -> Array[int]:
	var times: Array[int] = [0, LENGTHS[clip]]
	for curve: Dictionary in tracks.get(clip, {}).values():
		for stamp: int in curve:
			if not times.has(stamp):
				times.append(stamp)
	times.sort()
	return times


func apply(rig: Skeleton3D, clip: String, stamp: int) -> void:
	if not tracks.has(clip):
		return
	for joint: String in tracks[clip]:
		var offset := sample(clip, joint, stamp)
		if joint == "Offset":
			var hips := rig.find_bone("mixamorig_Hips")
			var pose := rig.get_bone_global_pose(hips)
			pose.origin += rig.global_basis.inverse() * (rig.global_basis.orthonormalized() * offset * 0.01)
			rig.set_bone_global_pose(hips, pose)
		else:
			var id := rig.find_bone("mixamorig_" + joint)
			if id >= 0:
				var delta := Quaternion.from_euler(offset * PI / 180.0)
				rig.set_bone_pose_rotation(id, rig.get_bone_pose_rotation(id) * delta)
