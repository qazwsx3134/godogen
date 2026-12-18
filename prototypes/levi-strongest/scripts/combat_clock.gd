extends Node
## The one source of combat time (spec §4.3). Main calls tick() once per physics frame with the real delta.
## Hit-stop and pause run on real time; Engine.time_scale is never touched.

var cfg: CombatConfig
var aiming := false
var paused := false
var hit_stop_left := 0.0
## Slow motion (the spin cut-in): combat runs at `slow_scale` for `slow_left` more real seconds.
var slow_left := 0.0
var slow_scale := 1.0
## Hit focus is independent of the spin cut-in. Releasing a turn cancels only focus.
@export_range(0.1, 1.0, 0.05) var focus_seconds := 0.55
@export_range(0.05, 1.0, 0.05) var focus_scale := 0.2
var focus_left := 0.0
var _hit_stop_cooldown := 0.0


func tick(real_dt: float) -> float:
	if paused:
		return 0.0
	if hit_stop_left > 0.0:
		hit_stop_left -= real_dt
		if hit_stop_left <= 0.0:
			hit_stop_left = 0.0
			_hit_stop_cooldown = cfg.hit_stop_cooldown
		return 0.0
	_hit_stop_cooldown = maxf(_hit_stop_cooldown - real_dt, 0.0)
	var scale := rate()
	slow_left = maxf(0.0, slow_left - real_dt)
	focus_left = maxf(0.0, focus_left - real_dt)
	return real_dt * scale


## Presentation samples the same rate without advancing any timers.
func rate() -> float:
	if paused or hit_stop_left > 0.0:
		return 0.0
	var scale := cfg.aim_time_scale if aiming else 1.0
	if slow_left > 0.0:
		scale = minf(scale, slow_scale)
	if focus_left > 0.0:
		# Stay slow through the cut, ease back to full speed over the last third.
		var weight := smoothstep(0.0, focus_seconds / 3.0, focus_left)
		scale = minf(scale, lerpf(1.0, focus_scale, weight))
	return scale


func slow_motion(seconds: float, scale: float) -> void:
	slow_left = seconds
	slow_scale = scale


## Several kills in one tick coalesce to the longest request, capped; a short cooldown after each
## stop keeps a long chain from freezing the game repeatedly.
func hit_stop(duration: float) -> void:
	if _hit_stop_cooldown > 0.0:
		return
	hit_stop_left = minf(maxf(hit_stop_left, duration), cfg.hit_stop_max)
