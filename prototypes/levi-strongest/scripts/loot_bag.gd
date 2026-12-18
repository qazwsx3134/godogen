extends RefCounted
## Shuffle bag for drops and lottery rolls (user rule 2026-12-14): each refill holds every outcome in exact
## proportion and draws remove one, so a streak can never beat the stated odds the way independent dice can.
## One bag per kind of drop. A bag spans draws within one run; a new run starts fresh bags.
## ponytail: per-run only; persist `_left` in the save if a rare outcome must stay exact across runs.

var counts: Dictionary  ## outcome -> tokens per refill
var _left: Array = []


func _init(outcome_counts: Dictionary) -> void:
	counts = outcome_counts


## Yes/no bag for chance `p`: the smallest refill (up to 1000) whose hit share is within 2% of p.
static func chance(p: float) -> RefCounted:
	p = clampf(p, 0.0, 1.0)
	if p <= 0.0 or p >= 1.0:
		return new({p >= 1.0: 1})
	var size := 1000
	for n: int in range(1, 1001):
		var k := roundi(p * n)
		if k >= 1 and k < n and absf(float(k) / n - p) <= p * 0.02:
			size = n
			break
	var hits := clampi(roundi(p * size), 1, size - 1)
	return new({true: hits, false: size - hits})


## Weights as decimals (e.g. [0.75, 0.2, 0.045, 0.005]) to a bag of indices with whole-number tokens.
static func weighted(weights: Array, scale := 1000) -> RefCounted:
	var c := {}
	for i: int in weights.size():
		var tokens := roundi(float(weights[i]) * scale)
		if tokens > 0:
			c[i] = tokens
	return new(c)


func draw(rng: RandomNumberGenerator) -> Variant:
	if _left.is_empty():
		for outcome: Variant in counts:
			for t: Variant in int(counts[outcome]):
				_left.append(outcome)
	var i := rng.randi_range(0, _left.size() - 1)
	var picked: Variant = _left[i]
	_left[i] = _left.back()
	_left.pop_back()
	return picked
