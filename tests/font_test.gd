extends SceneTree
# Every Label/Button must resolve to the bundled font (web has no system fallback).
func _initialize() -> void:
	var main = load("res://main.gd").new()
	root.add_child(main)
	await process_frame
	main.add_child(main._build_touch_controls())   # headless has no touchscreen, so add them by hand
	await process_frame
	var font = load("res://fonts/LiberationMono-Regular.ttf")
	var bad := 0
	var nodes: Array = main.find_children("*", "Control", true, false)
	for n in nodes:
		if n is Label or n is Button:
			var ok: bool = n.get_theme_font("font") == font
			if not ok: bad += 1
			print("%-6s %-8s %s" % ["ok" if ok else "WRONG", n.get_class(), (n.text as String).left(30).replace("\n", " ")])
	print("wrong fonts: ", bad)
	quit()
