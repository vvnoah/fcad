# Screenshots from inside the game (needs a screen, not --headless):
#   godot --path mausebunker --script tests/shot.gd      → tests/out/shot-1.png, shot-2.png, …
#   … tests/shot.gd -- peace                            → the same spots in peaceful mode
#   … tests/shot.gd -- peace night                      → … at midnight
# Each shot: stand somewhere (map x, y), look in a direction, wait a moment for the light, save what the camera sees.
extends SceneTree

const SPOTS := [                       # [map x, map y, look: 0 = north, 90 = west, 180 = south, 270 = east, (look up, degrees)]
	[26, 7, 90],                         # the start, looking west down the corridor
	[16, 7, 0],                          # at a doorway, looking north into a room
	[7, 15, 180],                        # the west corridor, looking south
	[16, 4, 0],                          # the lab bench (T), looking north
	[21, 4, 20],                         # the cage racks (R), looking north
	[30, 12, 270],                       # lockers (C) and tables in the east room
	[18, 34, 0, 35],                     # the courtyard, looking up past the tree: the sky (stars at night)
	[13, 30, 340, 0],                    # the courtyard at eye level, over the grass (fireflies at night)
]
var main: Node
var frames := 0
var shot := 0

func _initialize() -> void:
	load("res://main.gd").peaceful = OS.get_cmdline_user_args().has("peace")   # static: set before building
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2 and OS.get_cmdline_user_args().has("night"):
		main.daynight.hour = 0.0                   # midnight (not earlier: building the bunker sets the morning)
	if frames == 30:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://tests/out"))
	if frames % 40 == 0:
		if shot > 0:
			var img := root.get_viewport().get_texture().get_image()
			img.save_png("res://tests/out/shot-%d.png" % shot)
			print("saved tests/out/shot-%d.png" % shot)
		if shot == SPOTS.size():
			return true
		var s: Array = SPOTS[shot]
		var p = main.player
		p.position = main.centre(s[0], s[1], 1.0)
		p.yaw = deg_to_rad(s[2])
		p.pitch = deg_to_rad(s[3]) if s.size() > 3 else 0.0
		main.crank.battery = 1.0
		shot += 1
	return false
