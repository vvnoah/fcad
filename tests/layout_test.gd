extends SceneTree
# Everything must fit on landscape screens, and no touch control may cover the map.
# Headless Godot can't resize its window, so we size the game node itself to each screen.
# Sizes are in game units (base height 480; wider phones get extra width).
const SCREENS := {
	"iPhone 12 mini, Safari landscape": Vector2(1146, 480),
	"16:9 phone / laptop":            Vector2(854, 480),
	"4:3 tablet":                     Vector2(854, 640),
}
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	main.touch = true                       # headless has no touchscreen; pretend
	root.add_child(main)
	await process_frame
	for mode in ["3D", "2D"]:
		main.view_3d = mode == "3D"
		for screen in SCREENS:
			var view: Vector2 = SCREENS[screen]
			main.set_anchors_preset(Control.PRESET_TOP_LEFT)
			main.position = Vector2.ZERO
			main.size = view
			main._fit(view)
			await process_frame
			# The map you see: the minimap in 3D, the big map in 2D.
			var shown: MapView = main.minimap if main.view_3d else main.map_view
			var map_rect: Rect2 = shown.get_global_rect()
			var msg: Rect2 = main.message_label.get_global_rect()
			var bad := []
			if msg.end.y > view.y: bad.append("message off screen (bottom %d)" % msg.end.y)
			for key in main.touch_buttons:
				var btn: TouchScreenButton = main.touch_buttons[key]
				var r := Rect2(btn.position - btn.shape.size / 2, btn.shape.size)
				if not Rect2(Vector2.ZERO, view).encloses(r): bad.append(key + " off screen")
				if r.intersects(map_rect): bad.append(key + " covers map")
			if not Rect2(Vector2.ZERO, view).encloses(map_rect): bad.append("map off screen")
			print("%-6s %s %s %s  squares %dpx, map x %d-%d%s" % ["ok" if bad.is_empty() else "WRONG", mode, screen, view, shown.tile, map_rect.position.x, map_rect.end.x, "" if bad.is_empty() else "  " + ", ".join(bad)])
	quit()
