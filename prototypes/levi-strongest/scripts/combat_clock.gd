extends Node
## The one source of combat time (spec §4.3). Main calls tick() once per physics frame with the real delta.
## Hit-stop and pause run on real time; Engine.time_scale is never touched.

var cfg: CombatConfig
var aiming := false
var paused := false
var hit_stop_left := 0.0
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
	return real_dt * (cfg.aim_time_scale if aiming else 1.0)


## Several kills in one tick coalesce to the longest request, capped; a short cooldown after each
## stop keeps a long chain from freezing the game repeatedly.
func hit_stop(duration: float) -> void:
	if _hit_stop_cooldown > 0.0:
		return
	hit_stop_left = minf(maxf(hit_stop_left, duration), cfg.hit_stop_max)
