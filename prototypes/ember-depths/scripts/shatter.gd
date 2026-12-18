extends Node2D
## HP 0: the body breaks into glowing polygon shards that fly apart and fade.
## The shards are the Polygon2D children authored in shatter.tscn.


func burst(at: Vector2, size: float, color: Color) -> void:
	position = at
	var tween := create_tween().set_parallel()
	for shard: Polygon2D in get_children():
		shard.color = color.lightened(0.4)
		shard.position = Vector2.from_angle(Game.rng.randf() * TAU) * size * 0.4
		shard.scale = Vector2.ONE * size / 20.0
		var out: Vector2 = shard.position.normalized() * Game.rng.randf_range(40.0, 110.0) * size / 20.0
		tween.tween_property(shard, "position", shard.position + out, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(shard, "rotation", Game.rng.randf_range(-4.0, 4.0), 0.55)
	tween.tween_property(self, "modulate:a", 0.0, 0.4).set_delay(0.2)
	tween.chain().tween_callback(queue_free)
