# health.gd — the bunker makes you sick. Find medicine, find the way out.
#
# The story: you came in through the front, but the monster blocked the entrance behind you.
# Somewhere is another exit (E in map.txt). Until you find it, the air, the mould and the old lab
# make you sicker every minute:
#   sicker  →  you walk slower, the view sways, the edges go green
#   sicker  →  you cough now and then, and a cough is noise the monster hears (crank.gd's noise_radius)
#   fully sick (1.0)  →  you collapse: start again
# Medicine (+ in map.txt) takes half of it away. Reach the exit and you escaped.
extends Node

const SICKEN := 1.0 / 300.0    # from healthy to collapse in 5 minutes, if you find nothing
const MEDICINE := 0.5          # one box of medicine takes this much away
const COUGH_LOUD := 12.0       # metres: how far a cough is heard
const PICK := 1.3              # metres: this close and you pick it up / step through the exit

var sick := 0.0                # 0 healthy .. 1 collapse
var main: Node                 # set by main.gd
var medicine: Array[Node3D] = []
var exits: Array[Vector3] = []
var _coughing := 0.0           # seconds left of the current cough
var _sound := AudioStreamPlayer.new()
var _meter = preload("res://ui.gd").Meter.new("sick", Color(0.45, 0.8, 0.3))
var _haze := ColorRect.new()
var _say := Label.new()
var _done := false
var _part := ""                # peace: the part of the day we last greeted


func _ready() -> void:
	_sound.stream = _cough_sound()
	add_child(_sound)
	var hud := CanvasLayer.new()
	add_child(hud)
	_haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_haze)
	if not main.peaceful:   # in peace you don't get sick: no meter either
		main.crank.add_meter(hud, _meter, 2)
	# Messages: a band across the top, between the meters (left) and the round buttons (right), wrapped
	# onto a second line when long, so they never run off the screen or under a button.
	_say.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_say.offset_left = 260; _say.offset_right = -260; _say.offset_top = 24
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.add_theme_font_size_override("font_size", 24)
	hud.add_child(_say)
	if not main.peaceful:
		message("De ingang is dicht. Zoek een andere uitgang.", 6.0)


func _process(delta: float) -> void:
	if _done:
		return
	# In peace: greet each part of the day as it begins (and at the start): "Een rustige avond."
	if main.peaceful and main.daynight.part_of_day() != _part:
		_part = main.daynight.part_of_day()
		message("Een rustige " + _part + ".", 4.0)
	if not main.peaceful:   # in peace the bunker doesn't make you sick
		sick = min(1.0, sick + SICKEN * delta)
	var player: CharacterBody3D = main.player
	# Cough: the sicker, the more often. A cough is loud for a moment.
	_coughing = max(0.0, _coughing - delta)
	if _coughing == 0.0 and sick > 0.25 and randf() < sick * 0.25 * delta:
		_coughing = 0.7
		_sound.play()
	main.crank.cough = COUGH_LOUD if _coughing > 0.0 else 0.0
	# What sickness does to you: slower, swaying view, green edges.
	player.sick = sick
	_haze.color = Color(0.15, 0.3, 0.05, sick * 0.35)
	_meter.bar.value = sick * 100.0
	# Medicine within reach?
	for box in medicine.duplicate():
		if box.global_position.distance_to(player.global_position) < PICK:
			medicine.erase(box)
			box.queue_free()
			sick = max(0.0, sick - MEDICINE)
			message("Medicijnen. Je voelt je beter.", 3.0)
	# The way out?
	for e in exits:
		if Vector2(e.x - player.global_position.x, e.z - player.global_position.z).length() < PICK:
			_done = true
			main.end("Je bent ontsnapt", Color(0.05, 0.25, 0.1, 0.75))
	if sick >= 1.0:
		_done = true
		main.end("Je bent bezweken", Color(0.15, 0.25, 0.0, 0.75))


func message(text: String, seconds: float) -> void:
	_say.text = text
	await get_tree().create_timer(seconds).timeout
	if _say.text == text:
		_say.text = ""


# --- the things in the map --------------------------------------------------------------------

## A small white box with a green cross, glowing a little so you can spot it in the dark.
func add_medicine(at: Vector3) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = Vector3(0.35, 0.22, 0.25)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.85, 0.85, 0.8)
	white.emission_enabled = true
	white.emission = Color(0.2, 0.5, 0.2)
	white.emission_energy_multiplier = 0.4
	box.material_override = white
	box.position = at + Vector3(0, 0.11, 0)
	var green := StandardMaterial3D.new()
	green.emission_enabled = true
	green.emission = Color(0.1, 0.9, 0.2)
	for size in [Vector3(0.18, 0.02, 0.06), Vector3(0.06, 0.02, 0.18)]:   # the cross on the lid: two bars
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		bar.mesh.size = size
		bar.material_override = green
		bar.position = Vector3(0, 0.12, 0)
		box.add_child(bar)
	main.add_child(box)
	medicine.append(box)


## An exit sign over the way out: green light, like in a real building.
func add_exit(at: Vector3) -> void:
	exits.append(at)
	var plate := MeshInstance3D.new()
	plate.mesh = BoxMesh.new()
	plate.mesh.size = Vector3(0.6, 0.25, 0.08)
	var green := StandardMaterial3D.new()
	green.emission_enabled = true
	green.emission = Color(0.1, 1.0, 0.3)
	green.emission_energy_multiplier = 2.0
	plate.material_override = green
	plate.position = at + Vector3(0, 2.6, 0)
	main.add_child(plate)
	var light := OmniLight3D.new()
	light.light_color = Color(0.2, 1.0, 0.4)
	light.omni_range = 4.0
	light.light_energy = 0.6
	light.position = at + Vector3(0, 2.3, 0)
	main.add_child(light)


# --- the cough, made in code: a short burst of rough noise -----------------------------------
func _cough_sound() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.6))
	for i in data.size():
		var t := float(i) / rate
		var burst := exp(-t * 7.0) + 0.6 * exp(-pow((t - 0.32) * 12.0, 2))   # one hard cough, a smaller one after
		var rough := (randf() * 2.0 - 1.0) * (0.6 + 0.4 * sin(TAU * 140.0 * t))
		data[i] = int(clamp(rough * burst, -1.0, 1.0) * 110.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
