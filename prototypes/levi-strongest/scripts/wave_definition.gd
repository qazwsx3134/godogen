class_name WaveDefinition
extends Resource
## One stage's titans (spec §7.3). Built by scripts/chapters.gd.

@export var normal := 12
@export var abnormal := 0
@export var armored := 0
## Spawned at wave start (on the authored slots first), the rest trickle in.
@export var initial := 12
@export var max_alive := 12
@export var spawn_interval := 1.0
## Titan HP multiplier (later chapters).
@export var hp_scale := 1.0

## Ordered relay targets in arena pixels. Empty uses the scene spawn slots.
var formation: Array[Vector2] = []
var relay_trial := false
