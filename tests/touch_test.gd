extends SceneTree
# Build the touch controls without a touchscreen and check they work.
func _initialize() -> void:
	var main = load("res://main.gd").new()
	root.add_child(main)
	await process_frame   # let _ready() build the world + UI
	var row: Control = main._build_touch_controls()
	main.add_child(row)
	var pad: GridContainer = row.get_child(0)
	var up: Button = pad.get_child(1)
	up.button_down.emit()
	print("held after ▲ down: ", main.held)
	main._process(0.1)
	print("facing (0=up): ", main.facing, "  player: ", main.player)
	up.button_up.emit()
	print("held after ▲ up: ", main.held)
	print("buttons: ", pad.get_children().filter(func(c): return c is Button).map(func(b): return b.text), " + ", row.get_child(2).text)
	quit()
