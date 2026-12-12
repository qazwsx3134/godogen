extends RefCounted

## Damage moments of one cast (sum of independent strikes and the optional follow-up).
static func moments(rolls: Vector2i, defense: int, accuracy: float, crit: float, crit_mult: float,
		multiplier: float, strikes: int, follow_up: float, basic: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	for roll in range(rolls.x, rolls.y + 1):
		var normal := maxi(1, floori(roll * multiplier) - defense)
		var critical := maxi(1, floori(roll * multiplier * crit_mult) - defense)
		sum += Vector2(lerpf(normal, critical, crit), lerpf(normal * normal, critical * critical, crit))
	var hit := sum * (accuracy / (rolls.y - rolls.x + 1))
	var cast := Vector2(strikes * hit.x, strikes * hit.y + strikes * (strikes - 1) * hit.x * hit.x)
	return cast + follow_up * Vector2(basic.x, basic.y + 2.0 * cast.x * basic.x)


## The last attack generally overkills. The renewal correction estimates its excess damage.
static func expected_attacks(hp: int, cast: Vector2) -> float:
	return maxf(1.0, hp / cast.x + cast.y / (2.0 * cast.x * cast.x))
