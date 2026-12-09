extends RefCounted
## Pure formulas shared by real flight, the trajectory preview and the tests. No scene access.


## Launch velocity from a drag. `drag` = anchor - pointer (the spec's drag_start - drag_current).
## Returns Vector2.ZERO when the drag is inside the dead zone (= cancel).
static func launch_velocity(drag: Vector2, cfg: CombatConfig) -> Vector2:
	var dist := minf(drag.length(), cfg.drag_max)
	if dist <= cfg.drag_dead_zone:
		return Vector2.ZERO
	var strength := clampf((dist - cfg.drag_dead_zone) / (cfg.drag_max - cfg.drag_dead_zone), 0.0, 1.0)
	return drag.normalized() * lerpf(cfg.min_launch_speed, cfg.max_launch_speed, strength)


## Mirror velocity on `normal` only when moving into the surface, then scale. Speed capped.
static func reflect(v: Vector2, normal: Vector2, restitution: float, cap: float) -> Vector2:
	if v.dot(normal) >= 0.0:
		return v
	return ((v - 2.0 * v.dot(normal) * normal) * restitution).limit_length(cap)


static func damp(v: Vector2, damping: float, dt: float) -> Vector2:
	return v * exp(-damping * dt)


static func damage(speed: float, cfg: CombatConfig, upgrade_multiplier := 1.0) -> float:
	return cfg.base_damage * clampf(speed / cfg.reference_speed, 0.75, 2.0) * upgrade_multiplier


## Earliest fraction t in [0, 1] where a point moving p0 -> p1 comes within `radius` of `center`; -1 if never.
## Covers the swept slash volume (capsule) without tunnelling at any speed.
static func sweep_hit(p0: Vector2, p1: Vector2, center: Vector2, radius: float) -> float:
	var f := p0 - center
	var c := f.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	var d := p1 - p0
	var a := d.length_squared()
	if a < 1e-9:
		return -1.0
	var b := 2.0 * f.dot(d)
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return -1.0
	var t := (-b - sqrt(disc)) / (2.0 * a)
	return t if t >= 0.0 and t <= 1.0 else -1.0
