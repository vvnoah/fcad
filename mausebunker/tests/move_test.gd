# Headless check of sprinting, breath (stamina), sneaking, and the keys menu (keys.gd).
#   godot --headless --path mausebunker --script tests/move_test.gd
extends SceneTree

var main: Node
var player: CharacterBody3D
var t := 0.0
var step := 0
var mark := 0.0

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

func flat_speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()

func _process(delta: float) -> bool:
	t += delta
	var crank = main.crank
	if after(0.1, 0):
		player = main.player
		main.monsters[0].global_position += Vector3(500, 0, 500)   # out of the way for this test
		player.global_position = main.centre(20, 7, 0.9)             # the long top corridor
		player.yaw = PI / 2                                         # face west, down the corridor
		crank.on = false
		Input.action_press("move_forward")
	if after(0.3, 1):
		ok(abs(flat_speed() - player.SPEED) < 0.3, "walking: %.1f m/s, heard %d m away" % [flat_speed(), crank.noise_radius()])
		Input.action_press("sprint")
	if after(0.3, 2):
		ok(flat_speed() > 3.6 + 2.0, "sprinting: %.1f m/s, faster than the monster hunts (3.6)" % flat_speed())
		ok(crank.noise_radius() == crank.LOUD_RUN, "sprinting is loud: %d m" % crank.noise_radius())
		ok(player.stamina < 1.0, "it costs breath: %.2f" % player.stamina)
		player.stamina = 0.05                                       # nearly out
	if after(0.5, 3):
		ok(player.winded and not player.running and flat_speed() < player.SPEED + 0.3, "out of breath: back to walking")
		ok(main.fear._breath.pitch_scale > 1.3, "and you pant: %.2f" % main.fear._breath.pitch_scale)
		Input.action_release("sprint")
		Input.action_press("sneak")
	if after(0.5, 4):
		ok(abs(flat_speed() - player.SNEAK) < 0.3, "sneaking: %.1f m/s" % flat_speed())
		ok(crank.noise_radius() == 0.0, "sneaking is silent")
		ok(player._eye < 0.4, "you duck: eyes at %.2f m" % player._eye)
		ok(player.stamina > 0.05, "breath comes back: %.2f" % player.stamina)
		Input.action_release("sneak")
		Input.action_release("move_forward")
		# The keys menu, with its own file (never your real one)
		var keys = main.keys
		keys.FILE = "user://keys_test.cfg"
		keys.set_key("move_forward", KEY_UP)
		keys._save()
		keys.set_key("move_forward", KEY_W)
		keys._load()
		ok(keys.key_of("move_forward") == KEY_UP, "a new key is kept and comes back: %s" % keys.key_name(KEY_UP))
		ok(InputMap.action_get_events("move_forward").any(func(e): return e is InputEventJoypadMotion), "the controller stick still works")
		keys.open(true)
		ok(paused and keys._panel.visible, "the menu pauses the game")
		keys.open(false)
		ok(not paused, "and Play goes on")
		keys.set_key("move_forward", keys.defaults["move_forward"])
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://keys_test.cfg"))
		return true
	return false
