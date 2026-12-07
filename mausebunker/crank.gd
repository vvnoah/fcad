# crank.gd — the flashlight runs on a battery you charge with a hand crank. Cranking is loud.
#
#   Laptop:      hold C to crank · F light on/off
#   Phone:       hold CRANK · tap LIGHT            Controller: hold X / Square · Y / Triangle light
#
# The dilemma of the game: you need light to see, but making light makes noise, and the monster
# hears noise (monster.gd asks noise_radius()). Walking is quiet, standing still is silent.
# While cranking you can barely walk (player.gd asks slow).
extends Node

const DRAIN := 1.0 / 90.0      # a full battery lasts 90 seconds of light
const CHARGE := 1.0 / 8.0      # 8 seconds of cranking fills it
const LOUD_CRANK := 22.0       # metres: how far the monster hears you crank
const LOUD_WALK := 5.0         # metres: how far it hears your footsteps
const LOUD_RUN := 12.0         # metres: ... when you sprint (sneaking is silent)
# Flash (G): crank the battery (almost) full, then dump it all at once. Blinds a monster in front of you,
# close by, with no wall between: it screeches, freezes, then flees. The price: your light is empty,
# and the cranking to fill it was loud. Miss, and you're in the dark with it close.
const FLASH_READY := 0.9       # battery needed for a flash
const FLASH_RANGE := 8.0       # metres
const FLASH_CONE := 35.0       # degrees either side of where you look
const LOUD_FLASH := 15.0       # metres: the pop is heard for a moment
const ENERGY := 2.0            # flashlight brightness when the battery is fine

var battery := 0.6             # 0..1, start a bit more than half
var on := true
var cranking := false
var torch: SpotLight3D         # set by main.gd
var player: CharacterBody3D    # set by main.gd
var slow := 1.0                # walking speed factor, read by player.gd
var cough := 0.0               # metres: set by health.gd while you cough (also noise)
var flashes := 0               # how many flashes (tests)
var _popping := 0.0            # seconds left of the flash's noise
var _touch_flash := false
var _white := ColorRect.new()  # the white screen of a flash
var _pop := AudioStreamPlayer.new()

var _touch_crank := false
var _sound := AudioStreamPlayer.new()
var _bar := ProgressBar.new()
var _noise := ProgressBar.new()


func _ready() -> void:
	_bind("crank", [_key(KEY_C), _button(JOY_BUTTON_X)])
	_bind("light", [_key(KEY_F), _button(JOY_BUTTON_Y)])
	_bind("flash", [_key(KEY_G), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	_pop.stream = _pop_sound()
	add_child(_pop)
	_sound.stream = _whirr()
	_sound.volume_db = -6.0
	add_child(_sound)
	var hud := CanvasLayer.new()
	add_child(hud)
	meter(hud, _bar, 12, Color(1.0, 0.85, 0.3), "light")
	meter(hud, _noise, 40, Color(0.9, 0.3, 0.3), "noise")
	var touch := DisplayServer.is_touchscreen_available()
	_touch_button(hud, "CRANK", -300, func(down): _touch_crank = down, true, touch)
	_touch_button(hud, "LIGHT", -420, func(_down): on = not on, false, touch)
	# A row higher: sprint while held, sneak on/off (player.gd)
	_touch_button(hud, "RUN", -300, func(down): player.touch_run = down, true, touch, -60)
	_touch_button(hud, "SNEAK", -420, func(_down): player.touch_sneak = not player.touch_sneak, false, touch, -60)
	_touch_button(hud, "FLASH", -300, func(_down): _touch_flash = true, false, touch, -120)
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.color = Color(1, 1, 1, 0)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_white)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("light"):
		on = not on
	if Input.is_action_just_pressed("flash") or _touch_flash:
		_touch_flash = false
		flash()
	_popping = max(0.0, _popping - delta)
	_white.color.a = max(0.0, _white.color.a - delta * 1.5)   # the white fades in ~0.7 s
	cranking = Input.is_action_pressed("crank") or _touch_crank
	if cranking:
		battery = min(1.0, battery + CHARGE * delta)
	elif on:
		battery = max(0.0, battery - DRAIN * delta)
	slow = 0.3 if cranking else 1.0
	# The light: steady while there is charge, flickers when almost empty, dark at zero.
	var lit := on and battery > 0.0
	var dying := battery < 0.15 and randf() < 0.15
	if torch:
		torch.visible = lit
		torch.light_energy = ENERGY * clamp(battery * 3.0, 0.25, 1.0) * (0.2 if dying else 1.0)
	if cranking and not _sound.playing:
		_sound.play()
	elif not cranking and _sound.playing:
		_sound.stop()
	_sound.pitch_scale = 0.8 + battery * 0.6           # the whirr rises as the battery fills
	_bar.value = battery * 100.0
	_noise.value = noise_radius() / LOUD_CRANK * 100.0


## How far away you can be heard right now, in metres.
func noise_radius() -> float:
	var loud := cough                      # a cough is heard too (health.gd)
	if _popping > 0.0:
		loud = max(loud, LOUD_FLASH)
	if cranking:
		loud = max(loud, LOUD_CRANK)
	elif player and Vector2(player.velocity.x, player.velocity.z).length() > 0.5 and not player.sneaking:
		loud = max(loud, LOUD_RUN if player.running else LOUD_WALK)
	return loud


## Dump the whole battery in one flash. Returns how many monsters it blinded (-1 = not charged enough).
func flash() -> int:
	if battery < FLASH_READY:
		return -1
	battery = 0.0                          # all of it: dark afterwards
	flashes += 1
	_popping = 0.3
	_white.color.a = 1.0
	_pop.play()
	var main := get_parent()
	var eye: Vector3 = player.camera.global_position
	var aim: Vector3 = -player.camera.global_basis.z     # where you look = where the torch points
	var hit := 0
	for m in main.monsters:
		var to: Vector3 = m.global_position - eye
		var in_cone := rad_to_deg(aim.angle_to(to)) < FLASH_CONE
		if to.length() < FLASH_RANGE and in_cone and main.sound.line_clear(eye, m.global_position) and m.state != m.BLIND:
			m.blind()
			hit += 1
	return hit


## The flash: a sharp electric pop, a bright crack of noise that dies fast.
func _pop_sound() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.35))
	for i in data.size():
		var t := float(i) / rate
		var crack := randf_range(-1, 1) * exp(-t * 18.0) + 0.5 * sin(TAU * 1800.0 * t) * exp(-t * 40.0)
		data[i] = int(clamp(crack, -1.0, 1.0) * 115.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func light_on() -> bool:
	return on and battery > 0.0


# --- the crank sound, made in code: a rough, buzzing whirr (no sound file needed) ---------------
func _whirr() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate / 2)                      # half a second, looped; 8-bit samples
	for i in data.size():
		var t := float(i) / rate
		var saw := fmod(t * 110.0, 1.0) * 2.0 - 1.0          # the gear: a buzzing sawtooth
		var rattle := (randf() * 2.0 - 1.0) * 0.35           # metal rattle: a bit of noise
		var wobble := 0.6 + 0.4 * sin(TAU * 6.0 * t)         # the hand going round, 6 times a second
		data[i] = int(clamp((saw * 0.5 + rattle) * wobble, -1.0, 1.0) * 100.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = data.size()
	return wav


# --- on screen: two thin meters top-left, and two buttons on a phone ---------------------------
func meter(hud: CanvasLayer, bar: ProgressBar, top: int, colour: Color, label: String) -> void:
	bar.show_percentage = false
	bar.position = Vector2(12, top)
	bar.size = Vector2(160, 18)
	var fill := StyleBoxFlat.new()
	fill.bg_color = colour
	bar.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.45)
	bar.add_theme_stylebox_override("background", back)
	hud.add_child(bar)
	var text := Label.new()
	text.text = label
	text.position = Vector2(180, top - 3)
	text.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	hud.add_child(text)


func _touch_button(hud: CanvasLayer, text: String, from_right: int, act: Callable, hold: bool, show: bool, up := 0) -> void:
	var b := Button.new()
	b.text = text
	b.visible = show
	b.focus_mode = Control.FOCUS_NONE
	b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	b.offset_left = from_right; b.offset_right = from_right + 100
	b.offset_top = -90 + up; b.offset_bottom = -40 + up
	if hold:                                   # CRANK: works while held down
		b.button_down.connect(func(): act.call(true))
		b.button_up.connect(func(): act.call(false))
	else:
		b.pressed.connect(func(): act.call(true))
	hud.add_child(b)


# --- input action helpers (like controls.gd) ---------------------------------------------------
func _bind(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for e in events:
		InputMap.action_add_event(action, e)


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _button(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	return e
