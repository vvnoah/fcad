# fear.gd — your own body: a heartbeat and breathing that tell you how close it is.
#
#   fear 0..1   how near the monster is, the way sound travels (sound.gd: through corridors, not walls),
#               and 1 straight away when it is hunting you. It rises fast and calms down slowly.
#   heartbeat   60 beats a minute when calm, up to 150 in panic; louder when afraid
#   breathing   slow and soft when calm, fast and loud in panic; sickness makes it heavier
#
# These are only for you: the monster does not hear your heart or your breath (that would be unfair).
# Your crank and cough also get the echo when you're indoors (sound.gd's Echo bus).
extends Node

const NEAR := 25.0            # metres (the way around): closer than this and you start to feel it
var main: Node                # set by main.gd
var fear := 0.0
var bpm := 60.0               # the tests read this
var beats := 0
var _until_beat := 1.0
var _heart := AudioStreamPlayer.new()
var _breath := AudioStreamPlayer.new()
var _wind = preload("res://ui.gd").Meter.new("breath", Color(0.45, 0.7, 1.0))   # breath for sprinting (player.stamina)


func _ready() -> void:
	_heart.stream = _lub_dub()
	_breath.stream = _breathing()
	add_child(_heart)
	add_child(_breath)
	_breath.play()
	var hud := CanvasLayer.new()
	add_child(hud)
	# in peace there are no noise and sick meters, so breath sits right under the light
	main.crank.add_meter(hud, _wind, 1 if main.peaceful else 3)
	_wind.modulate.a = 0.0                     # only shows while you are out of breath


func _process(delta: float) -> void:
	# How afraid: the nearest monster, measured along the way sound travels.
	var target := 0.0
	for m in main.monsters:
		var near: float = clamp(1.0 - m.heard.metres / NEAR, 0.0, 1.0)
		target = max(target, 1.0 if m.state == m.HUNT else near)
	fear += (target - fear) * min(1.0, delta * (3.0 if target > fear else 0.3))   # up fast, down slow

	bpm = 60.0 + 90.0 * fear
	_until_beat -= delta
	if _until_beat <= 0.0:
		_until_beat = 60.0 / bpm
		beats += 1
		_heart.volume_db = lerp(-22.0, -4.0, fear)   # calm: you barely notice it
		_heart.play()

	var sick: float = main.health.sick
	var puff: float = 1.0 - main.player.stamina      # out of breath after sprinting
	_wind.bar.value = main.player.stamina * 100.0
	_wind.fade(main.player.stamina < 0.99, delta)
	_breath.pitch_scale = 0.8 + 0.9 * max(fear, puff) + 0.2 * sick
	_breath.volume_db = lerp(-26.0, -8.0, max(fear, puff, sick * 0.6))

	# Your own sounds echo indoors, not in the courtyard.
	var bus: String = main.sound.bus_at(main.player.global_position)
	for s in [main.crank._sound, main.health._sound, main.crank._pop]:
		s.bus = bus


## One heartbeat: "lub" (low, strong) and "dub" (a bit higher, softer) 0.15 s later.
func _lub_dub() -> AudioStreamWAV:
	var wave := func(t: float) -> float:
		var lub := sin(TAU * 45.0 * t) * exp(-t * 25.0)
		var dub := 0.0
		if t > 0.15:
			dub = 0.6 * sin(TAU * 60.0 * (t - 0.15)) * exp(-(t - 0.15) * 30.0)
		return lub + dub
	return _make(0.4, wave)


## Your breathing, 2.5 s: in through the nose, out a bit longer. Softer than the monster's.
func _breathing() -> AudioStreamWAV:
	var air := [0.0]
	var wave := func(t: float) -> float:
		air[0] += 0.3 * (randf_range(-1, 1) - air[0])     # smoothed noise: air, not hiss
		var breath := 0.0
		if t < 1.0:
			breath = 0.6 * pow(sin(PI * t / 1.0), 2)
		elif t > 1.1:
			breath = pow(sin(PI * (t - 1.1) / 1.3), 2)
		return air[0] * 2.0 * breath
	return _make(2.5, wave, true)


## Same as monster.gd's: a short 8-bit sound from a function of time.
func _make(seconds: float, wave: Callable, loop := false) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * seconds))
	for i in data.size():
		data[i] = int(clamp(wave.call(float(i) / rate), -1.0, 1.0) * 110.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = data.size()
	return wav
