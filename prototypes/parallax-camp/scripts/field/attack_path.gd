extends RefCounted

const Mob := preload("res://scripts/mob.gd")


static func blade(mobs: Array[Node], origin: Vector2, facing: float, angle: float,
		half_angle: float, reach: float) -> Array[Mob]:
	var hits: Array[Mob] = []
	var axis := Vector2(facing, 0.0).rotated(angle * facing)
	for mob: Mob in mobs:
		if not mob.alive:
			continue
		var offset := mob.hurt_center() - origin
		if offset.x * facing < 0.0:
			continue
		var nearest_ray := axis.rotated(clampf(axis.angle_to(offset), -half_angle, half_angle))
		var nearest_point := nearest_ray * clampf(offset.dot(nearest_ray), 0.0, reach)
		if offset.distance_squared_to(nearest_point) <= pow(mob.world_hurt_radius(), 2):
			hits.append(mob)
	_sort_nearest(hits, origin)
	return hits


## Test the swept projectile against each hurtbox in the order it reaches them.
static func projectile(mobs: Array[Node], from: Vector2, to: Vector2, radius: float,
		already_hit: Array[Mob]) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	for mob: Mob in mobs:
		if not mob.alive or mob in already_hit:
			continue
		var center := mob.hurt_center()
		var padding := mob.world_hurt_radius() + radius
		var contact := 0.0 if from.distance_squared_to(center) <= padding * padding else +			Geometry2D.segment_intersects_circle(from, to, center, padding)
		if contact >= 0.0:
			hits.append({"mob": mob, "time": contact})
	hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	return hits


static func blast(mobs: Array[Node], origin: Vector2, radius: float) -> Array[Mob]:
	var hits: Array[Mob] = []
	for mob: Mob in mobs:
		if mob.alive and mob.hurt_center().distance_squared_to(origin) <= pow(radius + mob.world_hurt_radius(), 2):
			hits.append(mob)
	_sort_nearest(hits, origin)
	return hits


static func _sort_nearest(hits: Array[Mob], origin: Vector2) -> void:
	hits.sort_custom(func(a: Mob, b: Mob) -> bool:
		return a.hurt_center().distance_squared_to(origin) < b.hurt_center().distance_squared_to(origin))
