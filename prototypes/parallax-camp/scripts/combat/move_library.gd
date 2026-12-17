extends Resource

const Move := preload("res://scripts/combat/skill_resource.gd")

@export var basics: Array[Move]
@export var skills: Dictionary[String, Move]
