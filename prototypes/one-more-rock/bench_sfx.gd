extends RefCounted
## Procedural celebratory 16-bit 22050 Hz WAV synthesizer for One More Rock workbench reveals & crafting.
## Distinct harmonic signatures for:
##   1. Repeat rare gem celebration (bright crystalline arpeggio)
##   2. First-ever rare gem discovery (sky-beam sweep + triumphant soaring fanfare)
##   3. Once-per-run unique mineral grand celebration (resonant impact + prismatic major-9th cascade)
##   4. Relic crafting forge chime (crisp anvil ring + ascending shimmer)

const RATE := 22050


static func rare_celebration() -> AudioStreamWAV:
	# Shimmering major-7th crystal arpeggio (C5 - E5 - G5 - B5 - C6).
	var notes := [523.25, 659.25, 783.99, 987.77, 1046.50]
	var total := int(RATE * 0.92)
	var samples := PackedFloat32Array()
	samples.resize(total)
	for n_idx in notes.size():
		var start := int(float(n_idx) * 0.085 * RATE)
		var freq: float = notes[n_idx]
		var dur := 0.48 if n_idx == notes.size() - 1 else 0.28
		var length := int(dur * RATE)
		for i in length:
			var pos := start + i
			if pos >= total:
				break
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.008) * exp(-t * (4.2 if n_idx == notes.size() - 1 else 7.2))
			var tone := sin(TAU * freq * t) * 0.68 + sin(TAU * freq * 2.0 * t) * 0.24 + sin(TAU * freq * 3.0 * t) * 0.08
			samples[pos] += tone * env * 0.36
	return _to_wav(samples)


static func first_rare_discovery() -> AudioStreamWAV:
	# Sky-beam upward shimmer sweep + triumphant soaring fanfare (G4 -> C5 -> E5 -> G5 -> C6 -> E6).
	var total := int(RATE * 1.55)
	var samples := PackedFloat32Array()
	samples.resize(total)

	# Layer A: Radiant rising light-pillar shimmer sweep (0.0s .. 0.65s).
	var sweep_len := int(RATE * 0.65)
	var phase := 0.0
	for i in sweep_len:
		var t := float(i) / RATE
		var u := t / 0.65
		var freq := lerpf(240.0, 1480.0, u * u)
		phase += TAU * freq / RATE
		var env := sin(PI * u) * 0.20
		samples[i] += (sin(phase) * 0.7 + sin(phase * 1.5) * 0.3) * env

	# Layer B: Heroic ascending fanfare bells.
	var fanfare := [
		[0.04, 392.00, 0.24, 0.26],
		[0.14, 523.25, 0.26, 0.30],
		[0.24, 659.25, 0.28, 0.32],
		[0.35, 783.99, 0.36, 0.36],
		[0.48, 1046.50, 0.85, 0.40],
		[0.54, 1318.51, 0.85, 0.28],
	]
	for entry in fanfare:
		var start := int(float(entry[0]) * RATE)
		var freq := float(entry[1])
		var dur := float(entry[2])
		var amp := float(entry[3])
		var length := int(dur * RATE)
		for i in length:
			var pos := start + i
			if pos >= total:
				break
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.009) * exp(-t * (3.1 if dur > 0.5 else 6.5))
			var sig := sin(TAU * freq * t) * 0.62 + sin(TAU * freq * 2.0 * t) * 0.25 + sin(TAU * freq * 4.0 * t) * 0.13
			samples[pos] += sig * env * amp

	return _to_wav(samples)


static func unique_grand_celebration() -> AudioStreamWAV:
	# Grand prismatic fanfare: deep resonant chime boom + rapid 7-note rainbow run + lush Cmaj9 bloom.
	var total := int(RATE * 2.25)
	var samples := PackedFloat32Array()
	samples.resize(total)

	# Layer A: Deep celestial bass impact (C3 + G3) at t=0.
	var bass_len := int(RATE * 0.95)
	for i in bass_len:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.012) * exp(-t * 3.4)
		samples[i] += (sin(TAU * 130.81 * t) * 0.65 + sin(TAU * 196.00 * t) * 0.35) * env * 0.34

	# Layer B: Sparkling 7-color rainbow ascending run.
	var run_notes := [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51, 1567.98]
	for idx in run_notes.size():
		var start := int((0.05 + float(idx) * 0.068) * RATE)
		var freq: float = run_notes[idx]
		var length := int(0.45 * RATE)
		for i in length:
			var pos := start + i
			if pos >= total:
				break
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.006) * exp(-t * 6.0)
			var bell := sin(TAU * freq * t) * 0.65 + sin(TAU * freq * 2.0 * t) * 0.25 + sin(TAU * freq * 3.01 * t) * 0.10
			samples[pos] += bell * env * 0.26

	# Layer C: Sustained major-9th radiant choir/crystal bloom at t=0.68s.
	var chord := [523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98]
	var chord_start := int(0.68 * RATE)
	var chord_len := total - chord_start
	for i in chord_len:
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.06) * exp(-t * 1.95)
		var shimmer := 0.9 + 0.1 * sin(TAU * 5.5 * t)
		var mix := 0.0
		for freq in chord:
			mix += sin(TAU * freq * t) + sin(TAU * freq * 2.0 * t) * 0.18
		samples[chord_start + i] += (mix / float(chord.size())) * env * shimmer * 0.42

	return _to_wav(samples)


static func craft_relic_sound() -> AudioStreamWAV:
	# Crisp metallic forge strike followed by ascending magical chord.
	var total := int(RATE * 1.15)
	var samples := PackedFloat32Array()
	samples.resize(total)
	# Metallic bell clang at t=0
	for i in int(RATE * 0.35):
		var t := float(i) / RATE
		var env := minf(1.0, t / 0.003) * exp(-t * 11.0)
		var clang := sin(TAU * 880.0 * t) * 0.45 + sin(TAU * 1345.0 * t) * 0.35 + sin(TAU * 2110.0 * t) * 0.20
		samples[i] += clang * env * 0.42
	# Ascending magic resonance
	var freqs := [587.33, 880.0, 1174.66, 1479.98]
	for idx in freqs.size():
		var start := int((0.12 + float(idx) * 0.075) * RATE)
		var freq: float = freqs[idx]
		for i in int(RATE * 0.65):
			var pos := start + i
			if pos >= total:
				break
			var t := float(i) / RATE
			var env := minf(1.0, t / 0.01) * exp(-t * 4.2)
			samples[pos] += (sin(TAU * freq * t) * 0.72 + sin(TAU * freq * 2.0 * t) * 0.28) * env * 0.28
	return _to_wav(samples)


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var clamped := clampf(samples[i], -0.95, 0.95)
		var pcm := int(roundf(clamped * 32767.0))
		data.encode_s16(i * 2, pcm)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream

