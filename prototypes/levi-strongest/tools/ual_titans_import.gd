@tool
extends EditorScenePostImport
## Import script of assets/models/ual/UAL2_Standard.glb (Quaternius Universal Animation Library 2, CC0): the titans.
## The file has 43 clips (~7 MB); only the four a titan plays are kept, under the names mini_actor.gd plays, so the
## export (web, phones) carries just those. Godot drops the "_Loop" name suffix and loops those clips itself.

const KEEP := {
	&"Zombie_Walk_Fwd": &"walk",
	&"Zombie_Idle": &"idle",
	&"Zombie_Scratch": &"attack-melee-right",
	&"Hit_Knockback": &"die",
}


func _post_import(scene: Node) -> Object:
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := player.get_animation_library(&"")
	for clip: StringName in lib.get_animation_list():
		if KEEP.has(clip):
			lib.rename_animation(clip, KEEP[clip])
		else:
			lib.remove_animation(clip)
	return scene
