extends Node2D
## Sprite Fusion / PixelFX-inspired procedural particle & glint system with isolated RNG.
## Supports ground-plane bouncing, tumbling outlined debris, billowing smoke, swaying feathers,
## 4-point outBack glints, streaking sparks, and soft glow halos — zero global randf() mutation.

var _particles: Array[Dictionary] = []
var _age := 0.0
var _max_life := 0.85
var _rng := RandomNumberGenerator.new()
var _ground_local_y := INF


## Spawns `count` particles of `kind`:
## "spark", "ember", "shard", "star", "feather", "smoke", "glint", "inward"
func setup(seed_val: int, kind: String, count: int, color_core: Color, color_mid: Color,
		dir := 1.0, spread := 3.14159, speed_range := Vector2(65.0, 210.0),
		life_range := Vector2(0.24, 0.56), gravity := 140.0, size_scale := 1.0,
		origin_spread := Vector2(8.0, 8.0), ground_y := INF) -> void:
	_rng.seed = seed_val
	_particles.clear()
	_ground_local_y = ground_y
	_max_life = life_range.y + 0.08
	var base_ang := 0.0 if dir >= 0.0 else PI
	for i in count:
		var ang := base_ang + _rng.randf_range(-spread, spread)
		var spd := _rng.randf_range(speed_range.x, speed_range.y)
		var pos := Vector2(_rng.randf_range(-origin_spread.x, origin_spread.x),
			_rng.randf_range(-origin_spread.y, origin_spread.y))
		var vel := Vector2.from_angle(ang) * spd
		if kind == "inward":
			pos = Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(40.0, 92.0) * size_scale
			vel = -pos.normalized() * spd
		elif kind == "glint":
			pos = Vector2.ZERO
			vel = Vector2.ZERO
		elif kind == "feather":
			vel = Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(24.0, 48.0) * size_scale)
		elif kind == "smoke":
			vel = Vector2(_rng.randf_range(-28.0, 28.0), -_rng.randf_range(18.0, 56.0) * size_scale)
		_particles.append({
			"kind": kind,
			"pos": pos,
			"vel": vel,
			"life": _rng.randf_range(life_range.x, life_range.y),
			"age": 0.0,
			"size": _rng.randf_range(3.0, 6.8) * size_scale,
			"grav": gravity,
			"drag": 2.2 if kind in ["spark", "star"] else (0.7 if kind == "smoke" else 1.0),
			"rot": _rng.randf_range(0.0, TAU),
			"spin": _rng.randf_range(-11.0, 11.0),
			"sway": _rng.randf_range(0.0, TAU),
			"core": color_core,
			"mid": color_mid,
			"bounce": 0.42 if kind in ["spark", "shard"] else 0.0,
		})
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	var alive := 0
	for p in _particles:
		p.age += delta
		if p.age >= p.life:
			continue
		alive += 1
		if p.kind == "feather":
			p.pos.x += sin(_age * 3.8 + float(p.sway)) * 28.0 * delta
			p.pos.y += p.vel.y * delta
			p.rot = sin(_age * 3.8 + float(p.sway) - 0.5) * 0.55
			if p.pos.y > _ground_local_y:
				p.pos.y = _ground_local_y
				p.vel.y = 0.0
			continue
		p.vel.y += p.grav * delta
		p.vel *= maxf(0.0, 1.0 - p.drag * delta)
		p.pos += p.vel * delta
		p.rot += p.spin * delta
		if p.bounce > 0.0 and p.pos.y > _ground_local_y:
			p.pos.y = _ground_local_y
			p.vel.y = -absf(p.vel.y) * p.bounce
			p.vel.x *= 0.72
			p.spin *= 0.65
	if alive == 0 or _age >= _max_life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	for p in _particles:
		if p.age >= p.life:
			continue
		var t: float = p.age / p.life
		var alpha := (1.0 - t * t)
		var col: Color = p.core.lerp(p.mid, clampf(t * 1.45, 0.0, 1.0))
		col.a = alpha
		var hot := Color(p.core.r, p.core.g, p.core.b, alpha)
		var glow := Color(p.mid.r, p.mid.g, p.mid.b, alpha * 0.28)
		var sz: float = p.size * (1.0 - t * 0.48)
		var pos: Vector2 = p.pos
		match p.kind:
			"spark", "inward":
				var vdir: Vector2 = p.vel.normalized() if p.vel.length_squared() > 1.0 else Vector2.RIGHT
				var tail := pos - vdir * clampf(p.vel.length() * 0.078, 4.0, 24.0) * (1.0 - t * 0.35)
				draw_circle(pos, sz * 0.9, glow)
				draw_line(tail, pos, col, maxf(1.5, sz * 0.50))
				draw_line(pos.lerp(tail, 0.42), pos, hot, maxf(1.0, sz * 0.26))
			"ember":
				draw_circle(pos, sz * 1.35, glow)
				draw_circle(pos, sz * 0.68, col)
				draw_circle(pos, sz * 0.34, hot)
			"smoke":
				var sr: float = p.size * (0.75 + t * 1.45)
				var sa := (1.0 - t) * smoothstep(0.0, 0.14, t) * 0.42
				var sc := Color(p.mid.r * 0.32, p.mid.g * 0.32, p.mid.b * 0.38, sa)
				draw_circle(pos, sr, sc)
				draw_circle(pos + Vector2(-sr * 0.22, -sr * 0.22), sr * 0.55, Color(p.core.r * 0.45, p.core.g * 0.45, p.core.b * 0.52, sa * 0.7))
			"shard":
				# Sprite Fusion outlined rock/crystal chunk (dark outline + lit face + body).
				var fwd := Vector2.from_angle(p.rot) * sz * 1.35
				var side := Vector2(-fwd.y, fwd.x) * 0.48
				var pts := PackedVector2Array([pos + fwd, pos + side, pos - fwd * 0.78, pos - side])
				var outline := Color(0.08, 0.06, 0.12, alpha)
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), outline, 2.2)
				draw_colored_polygon(pts, col)
				draw_line(pos + fwd * 0.7, pos + side * 0.6, hot, 1.4)
			"star":
				var pop := 1.0 + 0.35 * sin(minf(1.0, t / 0.22) * PI)
				var r := sz * 1.55 * pop
				draw_circle(pos, r * 0.65, glow)
				draw_line(pos + Vector2(-r, 0), pos + Vector2(r, 0), col, 2.0)
				draw_line(pos + Vector2(0, -r), pos + Vector2(0, r), col, 2.0)
				draw_circle(pos, sz * 0.45, hot)
			"glint":
				# Sprite Fusion slash tip glint: outBack punch-in, crisp 4-point diamond star.
				var k_in := clampf(t / 0.22, 0.0, 1.0)
				var back := 1.0 + 2.2 * pow(k_in - 1.0, 3.0) + 1.2 * pow(k_in - 1.0, 2.0)
				var arm: float = p.size * 3.4 * back * (1.0 - t)
				if arm > 1.0:
					draw_circle(pos, arm * 0.75, glow)
					draw_line(pos + Vector2(-arm, 0), pos + Vector2(arm, 0), col, 2.6)
					draw_line(pos + Vector2(0, -arm), pos + Vector2(0, arm), col, 2.6)
					draw_line(pos + Vector2(-arm * 0.42, -arm * 0.42), pos + Vector2(arm * 0.42, arm * 0.42), col, 1.6)
					draw_line(pos + Vector2(-arm * 0.42, arm * 0.42), pos + Vector2(arm * 0.42, -arm * 0.42), col, 1.6)
					draw_circle(pos, arm * 0.24, hot)
			"feather":
				var fwd := Vector2.from_angle(p.rot) * sz * 1.55
				var side := Vector2(-fwd.y, fwd.x) * 0.36
				draw_circle(pos, sz * 0.8, glow)
				draw_colored_polygon(PackedVector2Array([pos - fwd, pos + side, pos + fwd, pos - side * 0.5]), col)
				draw_line(pos - fwd * 0.6, pos + fwd * 0.8, hot, 1.2)
