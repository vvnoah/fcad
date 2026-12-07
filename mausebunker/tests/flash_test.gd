# Headless check of the flash (crank.gd → monster.gd BLIND/FLEE).
#   godot --headless --path mausebunker --script tests/flash_test.gd
extends SceneTree

var main: Node
var player: CharacterBody3D
var monster: Node
var t := 0.0
var step := 0
var mark := 0.0
var dist_at_flash := 0.0

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)

func after(seconds: float, n: int) -> bool:
	if step == n and t >= mark + seconds:
		step += 1
		mark = t
		return true
	return false

func _process(delta: float) -> bool:
	t += delta
	var crank = main.crank
	if after(0.1, 0):
		player = main.player
		monster = main.monsters[0]
		monster.global_position += Vector3(500, 0, 500)              # away while we set up
		player.global_position = main.centre(20, 7, 0.9)             # the long top corridor
		player.yaw = PI / 2                                          # look west, down the corridor
		player.pitch = 0.0
	if after(0.2, 1):
		monster.global_position = main.centre(16, 7, 1.1)            # 6 m in front of you
		monster.path.clear()
		monster.state = monster.HUNT
		crank.battery = 0.5
		ok(crank.flash() == -1 and crank.battery == 0.5, "half a battery: no flash, nothing used")
		crank.battery = 1.0
		ok(crank.flash() == 1, "full battery: the flash hits the monster in front of you")
		ok(monster.state == monster.BLIND, "it is blind")
		ok(crank.battery == 0.0 and not crank.light_on(), "the battery is empty: you're in the dark")
		ok(crank._white.color.a > 0.9, "the screen goes white")
		ok(crank.noise_radius() == crank.LOUD_FLASH, "the pop is loud: %d m" % crank.LOUD_FLASH)
		dist_at_flash = monster.global_position.distance_to(player.global_position)
	if after(1.0, 2):
		ok(monster.state == monster.BLIND and monster.global_position.distance_to(player.global_position) > dist_at_flash - 0.2, "blind: it stands still")
		ok(crank._white.color.a < 0.1, "the white has faded")
	if after(4.0, 3):   # blind for 3.5 s, then 1.5 s of fleeing
		ok(monster.state == monster.FLEE or monster.state == monster.WANDER, "then it flees (state %d)" % monster.state)
		ok(monster.global_position.distance_to(player.global_position) > dist_at_flash + 2.0, "away from you: %.1f m → %.1f m" % [dist_at_flash, monster.global_position.distance_to(player.global_position)])
		ok(not main._caught, "and you were not caught")
		# Miss: the monster behind you
		monster.global_position = main.centre(23, 7, 1.1)
		monster.state = monster.WANDER
		monster.path.clear()
		crank.battery = 1.0
		ok(crank.flash() == 0 and monster.state != monster.BLIND, "behind you: the flash misses, and the battery is gone anyway")
		return true
	return false
