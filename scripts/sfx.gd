class_name Sfx
extends Node
## All sounds are synthesized at startup, so the project needs no audio files.

const RATE := 22050

var streams := {}
var players: Array[AudioStreamPlayer] = []
var wind_player: AudioStreamPlayer
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 7
	streams["bell"] = _make(_bell())
	streams["gun"] = _make(_gunshot())
	streams["heart"] = _make(_heartbeat())
	streams["blip"] = _make(_blip())
	streams["caw"] = _make(_caw())
	streams["ricochet"] = _make(_ricochet())
	streams["squelch"] = _make(_squelch())
	streams["thud"] = _make(_thud())
	streams["wind"] = _make(_wind(), true)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	wind_player = AudioStreamPlayer.new()
	add_child(wind_player)
	wind_player.stream = streams["wind"]
	wind_player.volume_db = -16.0


func play(sound: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	for p in players:
		if not p.playing:
			p.stream = streams[sound]
			p.volume_db = vol_db
			p.pitch_scale = pitch
			p.play()
			return


func start_wind() -> void:
	if not wind_player.playing:
		wind_player.play()


func _make(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * RATE))
	return b


func _bell() -> PackedFloat32Array:
	var b := _buf(2.2)
	var f0 := 640.0
	var partials := [[1.0, 1.0, 1.4], [2.0, 0.45, 2.4], [2.76, 0.6, 3.0], [5.4, 0.25, 5.0], [8.93, 0.12, 7.0]]
	for i in b.size():
		var t := float(i) / RATE
		var v := 0.0
		for p in partials:
			v += sin(TAU * f0 * p[0] * t) * p[1] * exp(-t * p[2])
		if t < 0.004:
			v *= t / 0.004
		b[i] = v * 0.32
	return b


func _gunshot() -> PackedFloat32Array:
	var b := _buf(0.9)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		var alpha := lerpf(0.9, 0.08, clampf(t * 5.0, 0.0, 1.0))
		lp += (n - lp) * alpha
		var crack := n * exp(-t * 90.0) * 0.9
		var body := lp * exp(-t * 7.0) * 1.2
		var thump := sin(TAU * 52.0 * t * (1.0 - t * 0.6)) * exp(-t * 9.0) * 0.9
		b[i] = (crack + body + thump) * 0.75
	return b


func _heartbeat() -> PackedFloat32Array:
	var b := _buf(0.55)
	for i in b.size():
		var t := float(i) / RATE
		var v := 0.0
		for onset in [0.0, 0.2]:
			var u: float = t - onset
			if u >= 0.0:
				var amp := 1.0 if onset == 0.0 else 0.7
				v += sin(TAU * 46.0 * u) * exp(-u * 22.0) * minf(u / 0.008, 1.0) * amp
		b[i] = v * 0.9
	return b


func _blip() -> PackedFloat32Array:
	var b := _buf(0.03)
	for i in b.size():
		var t := float(i) / RATE
		var sq := 1.0 if fmod(t * 1500.0, 1.0) < 0.5 else -1.0
		b[i] = sq * 0.12 * (1.0 - t / 0.03)
	return b


func _caw() -> PackedFloat32Array:
	var b := _buf(0.75)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var v := 0.0
		for onset in [0.0, 0.38]:
			var u: float = t - onset
			if u >= 0.0 and u < 0.3:
				var f := lerpf(560.0, 380.0, u / 0.3) * (1.0 + rng.randf_range(-0.08, 0.08))
				ph += f / RATE
				var saw := fmod(ph, 1.0) * 2.0 - 1.0
				var env := sin(PI * u / 0.3)
				v += clampf(saw * 2.2, -1.0, 1.0) * env * 0.35 + rng.randf_range(-1.0, 1.0) * env * 0.08
		b[i] = v
	return b


func _ricochet() -> PackedFloat32Array:
	var b := _buf(0.6)
	var ph := 0.0
	for i in b.size():
		var t := float(i) / RATE
		var f := lerpf(2600.0, 700.0, pow(t / 0.6, 0.7))
		ph += f / RATE
		b[i] = sin(TAU * ph) * exp(-t * 4.5) * 0.3 + rng.randf_range(-1.0, 1.0) * exp(-t * 40.0) * 0.4
	return b


func _squelch() -> PackedFloat32Array:
	var b := _buf(0.45)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.06
		var wob := sin(TAU * lerpf(140.0, 60.0, t / 0.45) * t)
		b[i] = (lp * 2.5 + wob * 0.3) * exp(-t * 8.0) * 0.8
	return b


func _thud() -> PackedFloat32Array:
	var b := _buf(0.7)
	var lp := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.03
		b[i] = (sin(TAU * 38.0 * t) * 0.9 + lp * 1.5) * exp(-t * 6.0)
	return b


func _wind() -> PackedFloat32Array:
	var b := _buf(6.0)
	var lp := 0.0
	var lp2 := 0.0
	for i in b.size():
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.02
		lp2 += (lp - lp2) * 0.05
		var swell := 0.55 + 0.45 * sin(TAU * t / 6.0 * 2.0) * sin(TAU * t / 6.0)
		b[i] = lp2 * 6.0 * swell
	# Crossfade the ends so the loop is seamless.
	var fade := int(0.3 * RATE)
	for i in fade:
		var k := float(i) / fade
		b[i] = b[i] * k + b[b.size() - fade + i] * (1.0 - k)
	b.resize(b.size() - fade)
	return b
