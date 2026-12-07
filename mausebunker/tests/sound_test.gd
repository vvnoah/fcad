# Headless check of how sound travels (sound.gd), the monster's fair hearing, and your heart (fear.gd).
#   godot --headless --path mausebunker --script tests/sound_test.gd
# The test finds its own spots in map.txt: two cells close by, but with a wall between them
# and a long way around — the place where "through the wall" and "through the corridors" differ most.
extends SceneTree

var main: Node
var monster: Node
var frames := 0
var t := 0.0                  # seconds of game time (headless, frames come much faster than physics steps)
var step := 0                 # which part of the test is next
var me: Vector2i              # where you stand
var it: Vector2i              # where the monster stands, behind the wall

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)

func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)

func at(c: Vector2i, h := 1.0) -> Vector3:
	return main.centre(c.x, c.y, h)

## True once, the first frame after `seconds` of game time (each part of the test runs once).
func after(seconds: float, n: int) -> bool:
	if step == n and t >= seconds:
		step += 1
		return true
	return false

func _process(delta: float) -> bool:
	frames += 1
	t += delta
	var s = main.sound
	var player: CharacterBody3D = main.player
	if after(0.1, 0):
		monster = main.monsters[0]
		# Search: close (≤ 3 cells straight), a wall between, and the way around longer than the crank is loud.
		var best := 0
		for y in main.rows.size():
			for x in main.rows[y].length():
				var a := Vector2i(x, y)
				if not s.walkable(a) or main.cell_at(x, y) == ",":
					continue
				for b in [a + Vector2i(3, 0), a + Vector2i(0, 3)]:
					if s.walkable(b) and main.cell_at(b.x, b.y) != "," and not s.line_clear(at(a), at(b)):
						var n: int = s.route(a, b).size()
						if n > best:
							best = n; me = a; it = b
		ok(best * main.CELL > main.crank.LOUD_CRANK, "found a spot: 4.5 m through the wall, %.0f m around" % (best * main.CELL))
		player.global_position = at(me, 0.9)
		monster.global_position = at(it, 1.1)
		monster.path.clear()
		monster.state = monster.WANDER
		main.crank.on = false
		Input.action_press("crank")
	if after(0.6, 1):
		var h: Dictionary = monster.heard
		ok(not h.direct, "a wall between: heard around the corner, not straight")
		ok(h.metres > main.crank.LOUD_CRANK, "the way around is %.0f m, longer than your crank is loud (%d m)" % [h.metres, main.crank.LOUD_CRANK])
		ok(s.line_clear(player.global_position, h.from), "it seems to come from a corner you can see")
		ok(monster._step.attenuation_filter_cutoff_hz < 1000.0, "and it sounds muffled")
	if after(1.6, 2):   # a second of cranking right behind the wall
		ok(monster.state == monster.WANDER, "fair hearing: it does not hear your crank through the wall")
		Input.action_release("crank")
		# Same corridor, 5 cells away: straight line, so heard directly.
		# In sight, 3–6 cells away in any straight direction (not on top of you: that would be "caught").
		var near := Vector2i(-1, -1)
		for d in range(6, 2, -1):
			for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if near.x < 0 and s.line_clear(at(me), at(me + dir * d)):
					near = me + dir * d
		ok(near.x >= 0, "found a spot in sight: %s → %s" % [me, near])
		monster.global_position = at(near, 1.1)
		monster.path.clear()
	if after(2.2, 3):
		ok(monster.heard.direct and monster._step.attenuation_filter_cutoff_hz > 1000.0, "in sight: heard straight, not muffled (%.1f m)" % monster.heard.metres)
		ok(main.fear.bpm > 100.0, "your heart races when it is close: %d bpm" % main.fear.bpm)
		ok(main.fear._breath.pitch_scale > 1.3, "and you breathe faster: %.2f" % main.fear._breath.pitch_scale)
		monster.global_position = at(it, 1.1) + Vector3(200, 0, 200)   # far outside: no way to you at all
		monster.state = monster.WANDER
	if after(8.0, 4):   # 6 s later: calming down slowly
		ok(main.fear.bpm < 100.0, "far away again: your heart calms down: %d bpm" % main.fear.bpm)
		var yard := Vector2i(17, 20)   # the courtyard
		ok(s.bus_at(at(yard)) == "Master" and s.bus_at(at(me)) == s.ECHO, "echo inside, none in the courtyard")
		ok(main.crank._sound.bus == s.ECHO, "your crank echoes in the corridor too")
		return true
	return false
