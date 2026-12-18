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


## A moving torso pulls across the flight path while forward momentum carries
## the rider through. A centred shot receives no lateral correction.
static func torso_pull(v: Vector2, offset: Vector2, seconds: float) -> Vector2:
	if offset.dot(v) <= 0.0:
		return v
	var lateral := offset.slide(v.normalized())
	# Ease toward the target without snapping the rider around at close range.
	var correction := clampf(v.angle_to(offset), -1.5 * seconds, 1.5 * seconds)
	return v.rotated(correction * smoothstep(0.0, 16.0, lateral.length()))


## Horizontal plane of the arena. The reel takes up slack during approach.
## Once taut, tension bends the trajectory without adding kinetic energy.
class Swing:
	var point := Vector2.INF
	var turned := 0.0
	var velocity := Vector2.ZERO
	var jet := Vector2.ZERO

	func attach(at: Vector2) -> void:
		point = at
		turned = 0.0
		jet = Vector2.ZERO

	func advance(pos: Vector2, v: Vector2, seconds: float, powered: bool, cfg: CombatConfig) -> Vector2:
		velocity = v
		jet = v.normalized()
		if point == Vector2.INF or seconds <= 0.0:
			return v * seconds
		var radial := pos - point
		var radius := radial.length()
		if radius > cfg.rope_max_length or radius < cfg.body_radius:
			point = Vector2.INF
			return v * seconds
		var normal := radial / radius
		var tangent := normal.orthogonal()
		var lateral := v.dot(tangent)
		# A head-on reel has no preferred left/right direction.
		if absf(lateral) < 0.06 * v.length() and turned == 0.0:
			if v.dot(normal) >= 0.0:
				point = Vector2.INF
			return v * seconds
		tangent *= signf(lateral)
		jet = tangent
		if powered:
			velocity = (v + tangent * cfg.jet_acceleration * seconds).limit_length(cfg.speed_cap)
		# Integrate the free approach up to the exact point of closest approach.
		var free_time := clampf(-radial.dot(velocity) / maxf(velocity.length_squared(), 0.001), 0.0, seconds)
		if free_time >= seconds:
			return velocity * seconds
		var closest := radial + velocity * free_time
		radius = closest.length()
		if radius < cfg.body_radius:
			point = Vector2.INF
			return velocity * seconds
		var along := velocity.slide(closest / radius)
		var speed := along.length()
		var remaining := seconds - free_time
		var arc := minf(speed * remaining / radius, maxf(0.0, deg_to_rad(cfg.release_angle_deg) - turned))
		var rotation := signf(closest.cross(along)) * arc
		velocity = along.rotated(rotation)
		jet = velocity.normalized()
		turned += arc
		var motion := closest.rotated(rotation) - radial
		if turned + 0.00001 >= deg_to_rad(cfg.release_angle_deg):
			point = Vector2.INF
			motion += velocity * maxf(0.0, remaining - arc * radius / maxf(speed, 0.001))
		return motion
