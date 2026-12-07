# keys.gd — choose your own keys. Esc (or the ⚙ top-right) opens it and pauses the game.
#
#   click an action → "press a key…" → the key you press next becomes that action's key (Esc = never mind)
#   Default puts everything back. Your choice is kept in user://keys.cfg, so it is there next time.
#
# Keys are stored by *position* (physical keycode), like controls.gd binds them, so the menu shows
# the letter that is printed on YOUR keyboard there: Z Q S D on AZERTY, W A S D on QWERTY.
# Only keyboard keys change here; controller and touch stay as they are.
extends CanvasLayer

var FILE := "user://keys.cfg"   # a var so the tests can use their own file
const ACTIONS := [
	["move_forward", "Forward"], ["move_back", "Back"], ["move_left", "Left"], ["move_right", "Right"],
	["sprint", "Sprint"], ["sneak", "Sneak"], ["jump", "Jump"], ["crank", "Crank"], ["light", "Light"], ["flash", "Flash"],
]
var main: Node                # set by main.gd (to know if the console is open)
var defaults := {}            # action → physical keycode, as the game set them up
var waiting := ""             # the action waiting for a key, or ""
var _panel := PanelContainer.new()
var _buttons := {}            # action → its Button
var _gear := Button.new()


func _ready() -> void:
	layer = 10                                   # above the HUD
	process_mode = Node.PROCESS_MODE_ALWAYS      # keeps working while the game is paused
	for a in ACTIONS:
		defaults[a[0]] = key_of(a[0])
	_load()
	_build()
	_panel.visible = false


## The keyboard key (physical keycode) of an action, or 0 if it has none.
func key_of(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return e.physical_keycode
	return 0


## Give an action this key instead of its old keyboard key(s). Controller/touch stay.
func set_key(action: String, code: int) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			InputMap.action_erase_event(action, e)
	var k := InputEventKey.new()
	k.physical_keycode = code
	InputMap.action_add_event(action, k)


## The letter printed on this keyboard at that position (Z on AZERTY where QWERTY has W).
func key_name(code: int) -> String:
	if code == 0:
		return "—"
	if DisplayServer.get_name() == "headless":    # tests: no keyboard to ask, show the QWERTY name
		return OS.get_keycode_string(code)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code))


func open(yes: bool) -> void:
	_panel.visible = yes
	waiting = ""
	_refresh()
	get_tree().paused = yes
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if yes else Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if waiting != "":                            # this key becomes the new one
		if event.physical_keycode != KEY_ESCAPE:
			set_key(waiting, event.physical_keycode)
			_save()
		waiting = ""
		_refresh()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_ESCAPE and not (main and main.console.line.visible):
		open(not _panel.visible)
		get_viewport().set_input_as_handled()


func _save() -> void:
	var cfg := ConfigFile.new()
	for a in ACTIONS:
		cfg.set_value("keys", a[0], key_of(a[0]))
	cfg.save(FILE)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return                                   # first time: the game's own keys
	for a in ACTIONS:
		var code: int = cfg.get_value("keys", a[0], 0)
		if code != 0:
			set_key(a[0], code)


func _refresh() -> void:
	for a in ACTIONS:
		_buttons[a[0]].text = "press a key…" if waiting == a[0] else key_name(key_of(a[0]))


# --- what it looks like: a dark panel in the middle, one row per action ------------------------
func _build() -> void:
	_gear.text = "⚙"
	_gear.tooltip_text = "Keys"
	_gear.focus_mode = Control.FOCUS_NONE
	_gear.visible = not DisplayServer.is_touchscreen_available()   # phones have touch buttons instead
	_gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_gear.offset_left = -52; _gear.offset_right = -12; _gear.offset_top = 12; _gear.offset_bottom = 52
	_gear.pressed.connect(func(): open(not _panel.visible))
	add_child(_gear)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.06, 0.92)
	style.set_content_margin_all(20)
	style.set_corner_radius_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	_panel.add_child(list)
	var title := Label.new()
	title.text = "Keys"
	title.add_theme_font_size_override("font_size", 22)
	list.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	list.add_child(grid)
	for a in ACTIONS:
		var name := Label.new()
		name.text = a[1]
		grid.add_child(name)
		var b := Button.new()
		b.custom_minimum_size = Vector2(140, 0)
		b.focus_mode = Control.FOCUS_NONE        # so Space/Enter don't press it by accident
		b.pressed.connect(func(): waiting = a[0]; _refresh())
		grid.add_child(b)
		_buttons[a[0]] = b
	var row := HBoxContainer.new()
	list.add_child(row)
	var reset := Button.new()
	reset.text = "Default"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func():
		for a in ACTIONS:
			set_key(a[0], defaults[a[0]])
		_save(); _refresh())
	row.add_child(reset)
	var back := Button.new()
	back.text = "Play"
	back.focus_mode = Control.FOCUS_NONE
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func(): open(false))
	row.add_child(back)
	_refresh()
