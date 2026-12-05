extends Node
## Procedural chiptune music + sound effects. Everything is synthesized
## into 16-bit PCM buffers at runtime - no audio files in the project.

const RATE := 22050

var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _current_track := ""


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -7.0
	add_child(_music_player)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		_sfx_players.append(p)


# ---------------------------------------------------------------- oscillators

func _osc(kind: String, phase: float, rng: RandomNumberGenerator) -> float:
	match kind:
		"square":
			return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		"pulse":
			return 1.0 if fmod(phase, 1.0) < 0.25 else -1.0
		"triangle":
			return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		"saw":
			return 2.0 * fmod(phase, 1.0) - 1.0
		"sine":
			return sin(phase * TAU)
		"noise":
			return rng.randf_range(-1.0, 1.0)
	return 0.0


func _freq(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


# ---------------------------------------------------------------- building blocks

func _tone(duration: float, f0: float, f1: float, amp: float, kind: String, decay: float = 2.0) -> PackedFloat32Array:
	var n := int(duration * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7717
	for i in n:
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, t)
		phase += freq / RATE
		var env: float = pow(1.0 - t, decay)
		buf[i] = _osc(kind, phase, rng) * amp * env
	return buf


func _noise_burst(duration: float, amp: float, decay: float = 6.0) -> PackedFloat32Array:
	var n := int(duration * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	for i in n:
		var t := float(i) / float(n)
		buf[i] = rng.randf_range(-1.0, 1.0) * amp * pow(1.0 - t, decay)
	return buf


func _mix(buffers: Array) -> PackedFloat32Array:
	var length := 0
	for b in buffers:
		length = maxi(length, (b as PackedFloat32Array).size())
	var out := PackedFloat32Array()
	out.resize(length)
	for b in buffers:
		var src: PackedFloat32Array = b
		for i in src.size():
			out[i] += src[i]
	return out


func _delayed(buf: PackedFloat32Array, delay: float) -> PackedFloat32Array:
	var pad := int(delay * RATE)
	var out := PackedFloat32Array()
	out.resize(buf.size() + pad)
	for i in buf.size():
		out[pad + i] = buf[i]
	return out


func _to_wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = buf.size()
	return wav


# ---------------------------------------------------------------- music

func _add_note(buf: PackedFloat32Array, start_s: float, dur_s: float, freq: float, amp: float, kind: String, decay: float = 5.0) -> void:
	var start := int(start_s * RATE)
	var count := int(dur_s * RATE)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 313
	for i in count:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(i) / RATE
		var env := minf(1.0, t * 160.0)
		env *= exp(-t * decay)
		env *= minf(1.0, (dur_s - t) * 90.0)
		phase += freq / RATE
		buf[idx] += _osc(kind, phase, rng) * amp * env


func _add_kick(buf: PackedFloat32Array, start_s: float) -> void:
	var start := int(start_s * RATE)
	var count := int(0.16 * RATE)
	var phase := 0.0
	for i in count:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(i) / RATE
		var f := lerpf(150.0, 42.0, minf(1.0, t * 14.0))
		phase += f / RATE
		buf[idx] += sin(phase * TAU) * 0.55 * exp(-t * 20.0)


func _add_snare(buf: PackedFloat32Array, start_s: float) -> void:
	var start := int(start_s * RATE)
	var count := int(0.14 * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(start_s * 1000.0) + 7
	for i in count:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(i) / RATE
		buf[idx] += rng.randf_range(-1.0, 1.0) * 0.22 * exp(-t * 26.0)


func _add_hat(buf: PackedFloat32Array, start_s: float) -> void:
	var start := int(start_s * RATE)
	var count := int(0.035 * RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(start_s * 2000.0) + 3
	for i in count:
		var idx := start + i
		if idx < 0 or idx >= buf.size():
			continue
		var t := float(i) / RATE
		buf[idx] += rng.randf_range(-1.0, 1.0) * 0.07 * exp(-t * 70.0)


func _make_music(track: String) -> AudioStreamWAV:
	var battle := track == "battle"
	var bpm := 138.0 if battle else 92.0
	var beat := 60.0 / bpm
	var bars := 8
	var total := float(bars) * 4.0 * beat
	var n := int(total * RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)

	var roots := [45, 41, 48, 43]           # A2 F2 C3 G2
	var chords := [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
	var scale := [57, 60, 62, 64, 67, 69, 72, 74]
	var motif := [0, 2, 4, 3, 2, 4, 5, 4, 0, 2, 4, 6, 5, 4, 2, 1]
	var eighth := beat * 0.5

	for bar in bars:
		var chord_idx := bar % 4
		var root: int = roots[chord_idx]
		var chord: Array = chords[chord_idx]
		var bar_t := float(bar) * 4.0 * beat
		# bass on every beat
		for b in 4:
			_add_note(buf, bar_t + b * beat, beat * 0.85, _freq(root - 12), 0.19, "triangle", 3.0)
		# arpeggio on eighths
		for e in 8:
			var tone_midi: int = chord[e % chord.size()] + 12
			_add_note(buf, bar_t + e * eighth, eighth * 0.7, _freq(tone_midi), 0.045, "pulse", 9.0)
		# lead motif
		for e in 8:
			var step := bar * 8 + e
			var idx: int = motif[step % motif.size()]
			var octave := 12 if (step / 16) % 2 == 1 else 0
			var midi: int = scale[idx] + octave
			_add_note(buf, bar_t + e * eighth, eighth * 0.85, _freq(midi), 0.10 if battle else 0.085, "square", 6.0)
		# pad chord once per bar
		for tone_midi in chord:
			_add_note(buf, bar_t, beat * 3.8, _freq(tone_midi), 0.028, "triangle", 1.2)
		# drums
		for b in 4:
			if battle:
				if b % 2 == 0:
					_add_kick(buf, bar_t + b * beat)
				else:
					_add_snare(buf, bar_t + b * beat)
			else:
				if b == 0:
					_add_kick(buf, bar_t + b * beat)
		var hats := 8 if battle else 4
		for h in hats:
			_add_hat(buf, bar_t + h * (4.0 * beat / hats))

	_normalize(buf, 0.72)
	return _to_wav(buf, true)


# ---------------------------------------------------------------- sfx

func _make_sfx(sfx_name: String) -> AudioStreamWAV:
	var buf: PackedFloat32Array
	match sfx_name:
		"arrow":
			buf = _tone(0.07, 1300.0, 620.0, 0.16, "pulse", 2.5)
		"cannon":
			buf = _mix([
				_tone(0.24, 130.0, 42.0, 0.42, "sine", 1.4),
				_noise_burst(0.22, 0.30, 7.0),
			])
		"frost":
			buf = _mix([
				_tone(0.18, 1700.0, 800.0, 0.12, "sine", 1.2),
				_noise_burst(0.08, 0.05, 10.0),
			])
		"magic":
			buf = _mix([
				_tone(0.16, 480.0, 1500.0, 0.14, "triangle", 1.5),
				_delayed(_tone(0.1, 1200.0, 900.0, 0.08, "sine", 2.0), 0.05),
			])
		"hit":
			buf = _noise_burst(0.05, 0.14, 8.0)
		"explosion":
			buf = _mix([
				_noise_burst(0.38, 0.34, 4.5),
				_tone(0.3, 90.0, 30.0, 0.35, "sine", 1.2),
			])
		"coin":
			buf = _mix([
				_tone(0.05, 1100.0, 1100.0, 0.13, "square", 1.5),
				_delayed(_tone(0.09, 1480.0, 1480.0, 0.13, "square", 2.0), 0.05),
			])
		"build":
			buf = _mix([
				_tone(0.12, 220.0, 150.0, 0.3, "triangle", 2.0),
				_delayed(_noise_burst(0.06, 0.18, 9.0), 0.08),
			])
		"upgrade":
			buf = _mix([
				_tone(0.07, 600.0, 600.0, 0.13, "square", 2.0),
				_delayed(_tone(0.07, 800.0, 800.0, 0.13, "square", 2.0), 0.07),
				_delayed(_tone(0.12, 1080.0, 1080.0, 0.13, "square", 2.5), 0.14),
			])
		"sell":
			buf = _mix([
				_tone(0.07, 900.0, 900.0, 0.1, "square", 2.0),
				_delayed(_tone(0.1, 640.0, 640.0, 0.1, "square", 2.5), 0.07),
			])
		"deny":
			buf = _tone(0.16, 170.0, 110.0, 0.2, "saw", 1.6)
		"leak":
			buf = _tone(0.35, 420.0, 90.0, 0.25, "saw", 1.4)
		"wave":
			buf = _mix([
				_tone(0.35, 330.0, 330.0, 0.14, "square", 1.0),
				_tone(0.35, 440.0, 440.0, 0.10, "square", 1.0),
			])
		"victory":
			buf = _mix([
				_tone(0.16, 523.0, 523.0, 0.16, "square", 1.2),
				_delayed(_tone(0.16, 659.0, 659.0, 0.16, "square", 1.2), 0.16),
				_delayed(_tone(0.16, 784.0, 784.0, 0.16, "square", 1.2), 0.32),
				_delayed(_tone(0.5, 1046.0, 1046.0, 0.16, "square", 1.0), 0.48),
			])
		"defeat":
			buf = _mix([
				_tone(0.22, 392.0, 392.0, 0.16, "square", 1.2),
				_delayed(_tone(0.22, 311.0, 311.0, 0.16, "square", 1.2), 0.22),
				_delayed(_tone(0.55, 233.0, 220.0, 0.16, "square", 0.8), 0.44),
			])
		"click":
			buf = _tone(0.035, 700.0, 700.0, 0.1, "square", 2.0)
		_:
			buf = _tone(0.05, 440.0, 440.0, 0.1, "square", 2.0)
	_normalize(buf, 0.85)
	return _to_wav(buf, false)


func _normalize(buf: PackedFloat32Array, target: float) -> void:
	var peak := 0.0
	for v in buf:
		peak = maxf(peak, absf(v))
	if peak < 0.0001:
		return
	var k := target / peak
	for i in buf.size():
		buf[i] *= k


# ---------------------------------------------------------------- playback api

func get_sfx(sfx_name: String) -> AudioStreamWAV:
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = _make_sfx(sfx_name)
	return _sfx_cache[sfx_name]


func get_music(track: String) -> AudioStreamWAV:
	if not _music_cache.has(track):
		_music_cache[track] = _make_music(track)
	return _music_cache[track]


func play(sfx_name: String) -> void:
	var stream := get_sfx(sfx_name)
	if stream == null or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = stream
	p.play()


func play_music(track: String) -> void:
	if track == _current_track and _music_player.playing:
		return
	_current_track = track
	_music_player.stream = get_music(track)
	_music_player.play()


func stop_music() -> void:
	_current_track = ""
	_music_player.stop()


## Used by the headless self-test to verify every generated stream.
func prebuild_for_test() -> Dictionary:
	var result := {}
	for sfx_name in ["arrow", "cannon", "frost", "magic", "hit", "explosion", "coin", "build", "upgrade", "sell", "deny", "leak", "wave", "victory", "defeat", "click"]:
		var s := get_sfx(sfx_name)
		result["sfx_" + sfx_name] = s.data.size() if s != null else 0
	for track in ["menu", "battle"]:
		var m := get_music(track)
		result["music_" + track] = m.data.size() if m != null else 0
	return result
