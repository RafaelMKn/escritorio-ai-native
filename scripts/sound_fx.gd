class_name SoundFX
extends Node

const MIX_RATE: int = 22050
const PLAYER_POOL_SIZE: int = 6
const CHATTER_COOLDOWN_MS: int = 900

var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0
var _last_chatter_ms: int = -10000

var _sfx_click: AudioStreamWAV
var _sfx_coffee: AudioStreamWAV
var _sfx_delivery: AudioStreamWAV
var _sfx_chatter: AudioStreamWAV
var _sfx_bell: AudioStreamWAV
var _sfx_warning: AudioStreamWAV
var _sfx_win: AudioStreamWAV
var _sfx_lose: AudioStreamWAV

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_init_player_pool()
	_synthesize_all()


func _init_player_pool() -> void:
	_players.clear()
	for i: int in range(PLAYER_POOL_SIZE):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SfxPlayer_%d" % i
		player.volume_db = -8.0
		add_child(player)
		_players.append(player)


func _synthesize_all() -> void:
	_sfx_click = _build_click_wav()
	_sfx_coffee = _build_coffee_wav()
	_sfx_delivery = _build_delivery_wav()
	_sfx_chatter = _build_chatter_wav()
	_sfx_bell = _build_bell_wav()
	_sfx_warning = _build_warning_wav()
	_sfx_win = _build_win_wav()
	_sfx_lose = _build_lose_wav()


func play_click() -> void:
	var pitch: float = _rng.randf_range(0.97, 1.04)
	_play_stream(_sfx_click, -8.5, pitch)


func play_coffee() -> void:
	_play_stream(_sfx_coffee, -7.5, 1.0)


func play_delivery() -> void:
	_play_stream(_sfx_delivery, -7.0, 1.0)


func play_chatter() -> void:
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_chatter_ms < CHATTER_COOLDOWN_MS:
		return
	_last_chatter_ms = now_ms
	var pitch: float = _rng.randf_range(0.92, 1.12)
	_play_stream(_sfx_chatter, -9.5, pitch)


func play_bell() -> void:
	_play_stream(_sfx_bell, -7.0, 1.0)


func play_warning() -> void:
	_play_stream(_sfx_warning, -8.0, 1.0)


func play_win() -> void:
	_play_stream(_sfx_win, -6.5, 1.0)


func play_lose() -> void:
	_play_stream(_sfx_lose, -7.5, 1.0)


func _play_stream(stream: AudioStreamWAV, volume_db: float, pitch_scale: float) -> void:
	if stream == null or _players.is_empty():
		return
	var chosen: AudioStreamPlayer = null
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			chosen = player
			break
	if chosen == null:
		chosen = _players[_next_player_idx]
		_next_player_idx = (_next_player_idx + 1) % _players.size()
	chosen.stream = stream
	chosen.volume_db = clampf(volume_db, -10.0, -6.0)
	chosen.pitch_scale = pitch_scale
	chosen.play()


func _encode_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var count: int = samples.size()
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(count * 2)
	for i: int in range(count):
		var s: float = clampf(samples[i], -0.95, 0.95)
		var pcm: int = clampi(int(roundf(s * 32767.0)), -32768, 32767)
		bytes.encode_s16(i * 2, pcm)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _create_buffer(duration_sec: float) -> PackedFloat32Array:
	var count: int = maxi(1, int(roundf(duration_sec * float(MIX_RATE))))
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(count)
	buf.fill(0.0)
	return buf


func _add_marimba_note(buf: PackedFloat32Array, start_sec: float, duration_sec: float, freq: float, amp: float) -> void:
	var start_idx: int = maxi(0, int(roundf(start_sec * float(MIX_RATE))))
	var note_samples: int = int(roundf(duration_sec * float(MIX_RATE)))
	var end_idx: int = mini(buf.size(), start_idx + note_samples)
	var attack_sec: float = 0.005
	for i: int in range(start_idx, end_idx):
		var t: float = float(i - start_idx) / float(MIX_RATE)
		var env_attack: float = minf(1.0, t / attack_sec)
		var env_decay: float = exp(-t * 8.5)
		var env_tail: float = clampf((duration_sec - t) / 0.015, 0.0, 1.0)
		var fundamental: float = sin(TAU * freq * t)
		var overtone: float = sin(TAU * (freq * 4.0) * t) * exp(-t * 36.0) * 0.22
		var warmth: float = sin(TAU * (freq * 2.0) * t) * exp(-t * 18.0) * 0.14
		buf[i] += (fundamental + overtone + warmth) * env_attack * env_decay * env_tail * amp


func _add_chime_note(buf: PackedFloat32Array, start_sec: float, duration_sec: float, freq: float, amp: float) -> void:
	var start_idx: int = maxi(0, int(roundf(start_sec * float(MIX_RATE))))
	var note_samples: int = int(roundf(duration_sec * float(MIX_RATE)))
	var end_idx: int = mini(buf.size(), start_idx + note_samples)
	var attack_sec: float = 0.008
	for i: int in range(start_idx, end_idx):
		var t: float = float(i - start_idx) / float(MIX_RATE)
		var env_attack: float = minf(1.0, t / attack_sec)
		var env_decay: float = exp(-t * 5.8)
		var env_tail: float = clampf((duration_sec - t) / 0.025, 0.0, 1.0)
		var body: float = sin(TAU * freq * t)
		var second: float = sin(TAU * (freq * 2.0) * t) * exp(-t * 11.0) * 0.26
		var shimmer: float = sin(TAU * (freq * 3.0) * t) * exp(-t * 20.0) * 0.08
		buf[i] += (body + second + shimmer) * env_attack * env_decay * env_tail * amp


func _soft_limit_buffer(buf: PackedFloat32Array) -> void:
	for i: int in range(buf.size()):
		buf[i] = tanh(buf[i])


func _build_click_wav() -> AudioStreamWAV:
	# Crisp soft wooden UI tap (~48ms)
	var duration: float = 0.048
	var buf: PackedFloat32Array = _create_buffer(duration)
	for i: int in range(buf.size()):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.002)
		var decay: float = exp(-t * 72.0)
		var pitch_drop: float = 640.0 - 180.0 * minf(1.0, t / 0.02)
		var wood: float = sin(TAU * pitch_drop * t) * 0.65
		var knock: float = sin(TAU * 1240.0 * t) * exp(-t * 120.0) * 0.30
		var tail: float = clampf((duration - t) / 0.008, 0.0, 1.0)
		buf[i] = (wood + knock) * attack * decay * tail * 0.72
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_coffee_wav() -> AudioStreamWAV:
	# Warm ascending cozy 2-note chime (G4 -> D5)
	var buf: PackedFloat32Array = _create_buffer(0.46)
	_add_chime_note(buf, 0.0, 0.24, 392.00, 0.45)
	_add_chime_note(buf, 0.105, 0.34, 587.33, 0.50)
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_delivery_wav() -> AudioStreamWAV:
	# Cheerful 3-note marimba chord C5 - E5 - G5
	var buf: PackedFloat32Array = _create_buffer(0.56)
	_add_marimba_note(buf, 0.00, 0.34, 523.25, 0.44)
	_add_marimba_note(buf, 0.065, 0.36, 659.25, 0.44)
	_add_marimba_note(buf, 0.130, 0.42, 783.99, 0.48)
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_chatter_wav() -> AudioStreamWAV:
	# Short gentle playful speech blip (~95ms)
	var duration: float = 0.095
	var buf: PackedFloat32Array = _create_buffer(duration)
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(MIX_RATE)
		var progress: float = t / duration
		# Gentle upward-then-soft-down pitch contour
		var freq: float = 470.0 + sin(PI * progress) * 165.0
		phase += TAU * freq / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.010)
		var release: float = clampf((duration - t) / 0.028, 0.0, 1.0)
		var env: float = attack * release
		var tone: float = sin(phase) * 0.72 + sin(phase * 2.0) * 0.16
		buf[i] = tone * env * 0.48
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_bell_wav() -> AudioStreamWAV:
	# Clear bright cafe service bell ding (~0.62s)
	var duration: float = 0.62
	var buf: PackedFloat32Array = _create_buffer(duration)
	var f0: float = 1567.98 # G6
	for i: int in range(buf.size()):
		var t: float = float(i) / float(MIX_RATE)
		var attack: float = minf(1.0, t / 0.002)
		var tail: float = clampf((duration - t) / 0.04, 0.0, 1.0)
		var p1: float = sin(TAU * f0 * t) * exp(-t * 5.2) * 0.56
		var p2: float = sin(TAU * (f0 * 2.02) * t) * exp(-t * 11.5) * 0.24
		var p3: float = sin(TAU * (f0 * 2.76) * t) * exp(-t * 19.0) * 0.14
		var p4: float = sin(TAU * (f0 * 4.10) * t) * exp(-t * 32.0) * 0.08
		buf[i] = (p1 + p2 + p3 + p4) * attack * tail * 0.78
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_warning_wav() -> AudioStreamWAV:
	# Gentle low 2-note nudge (E4 -> C4)
	var buf: PackedFloat32Array = _create_buffer(0.42)
	_add_marimba_note(buf, 0.00, 0.20, 329.63, 0.44)
	_add_marimba_note(buf, 0.13, 0.28, 261.63, 0.46)
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_win_wav() -> AudioStreamWAV:
	# Warm 4-note victory fanfare (C5 -> E5 -> G5 -> C6 with warm chord finish)
	var buf: PackedFloat32Array = _create_buffer(0.92)
	_add_chime_note(buf, 0.00, 0.26, 523.25, 0.38)
	_add_chime_note(buf, 0.11, 0.28, 659.25, 0.40)
	_add_chime_note(buf, 0.22, 0.30, 783.99, 0.42)
	_add_chime_note(buf, 0.34, 0.56, 1046.50, 0.46)
	_add_chime_note(buf, 0.34, 0.54, 523.25, 0.22)
	_add_chime_note(buf, 0.34, 0.54, 659.25, 0.20)
	_soft_limit_buffer(buf)
	return _encode_wav(buf)


func _build_lose_wav() -> AudioStreamWAV:
	# Soft descending pause chord (A4 -> G4 -> E4 -> C4 mellow fade)
	var buf: PackedFloat32Array = _create_buffer(0.86)
	_add_chime_note(buf, 0.00, 0.32, 440.00, 0.36)
	_add_chime_note(buf, 0.14, 0.34, 392.00, 0.34)
	_add_chime_note(buf, 0.28, 0.48, 329.63, 0.36)
	_add_chime_note(buf, 0.28, 0.56, 261.63, 0.30)
	_soft_limit_buffer(buf)
	return _encode_wav(buf)
