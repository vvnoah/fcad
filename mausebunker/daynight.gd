# daynight.gd — the sun, the sky and the darkness, following the hour of the day.
#
# hour runs from 0 to 24 and goes round once every DAY_LENGTH seconds (× speed).
# The sun only reaches where there's no ceiling (the courtyard): it casts shadows, so the
# ceilings and walls keep the corridors dark. At night only the lamps and your flashlight are left.
#
# Commands (typed in console.gd, like Minecraft):
#   time set day | noon | night | midnight | <hour 0–24>
#   time speed <n>      1 = normal, 60 = a day per 10 s, 0 = stop the clock
#   time                what time is it now?
extends Node

const DAY_LENGTH := 600.0   # seconds of play for 24 hours: 10 minutes
const NAMED := {"day": 8.0, "noon": 12.0, "night": 21.0, "midnight": 0.0}

var hour := 22.0            # start at night: it's a horror game
var speed := 1.0
var peaceful := false       # set by main.gd: warm days, calm moonlit nights
var daylight := 0.0         # 0 = night, 1 = full day (main.gd and birds.gd follow it)
var env := Environment.new()
var sun := DirectionalLight3D.new()


func _ready() -> void:
	if peaceful:
		hour = 9.5              # start on a sunny morning; the clock runs, night comes too
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.shadow_enabled = true   # without shadows the sun would shine straight through the ceilings
	add_child(sun)
	_apply()


func _process(delta: float) -> void:
	hour = fmod(hour + delta * speed * 24.0 / DAY_LENGTH, 24.0)
	_apply()


func _apply() -> void:
	# height: 1 at noon, 0 at 6:00 and 18:00, below 0 at night (a sine wave over 24 hours)
	var height := sin((hour - 6.0) / 12.0 * PI)
	var day: float = clamp(height * 2.0 + 0.3, 0.0, 1.0)   # 0 = night, 1 = full day, short dusk/dawn
	daylight = day
	sun.rotation_degrees = Vector3(-10.0 - 70.0 * clamp(height, 0.0, 1.0), (hour - 12.0) * 15.0, 0)
	sun.light_energy = day * 1.2
	sun.visible = day > 0.0
	env.background_color = Color(0.01, 0.01, 0.03).lerp(Color(0.45, 0.6, 0.8), day)
	env.ambient_light_color = Color(0.05, 0.06, 0.07).lerp(Color(0.16, 0.17, 0.19), day)
	env.fog_light_color = Color(0.02, 0.02, 0.03).lerp(Color(0.3, 0.33, 0.36), day)
	env.fog_density = lerp(0.06, 0.02, day)
	if peaceful:   # day: warm and bright, a thin haze. Night: soft blue moonlight, calm, not black.
		sun.light_color = Color(1.0, 0.93, 0.8)
		# Indoors the sun doesn't reach: the warm ambient light is what makes the corridors bright.
		# Night: moonlight, a clear deep blue (not grey), and a deep-blue sky for the stars (night.gd).
		env.background_color = Color(0.03, 0.05, 0.14).lerp(Color(0.45, 0.6, 0.8), day)
		env.ambient_light_color = Color(0.14, 0.18, 0.36).lerp(Color(0.82, 0.79, 0.72), day)
		env.fog_light_color = Color(0.02, 0.03, 0.08).lerp(Color(0.98, 0.9, 0.76), day)   # golden haze by day
		env.fog_density = lerp(0.004, 0.004, day)   # thin: a clear night, the amber lamps stand out


func part_of_day() -> String:
	"""ochtend 6–12, middag 12–18, avond 18–23, nacht 23–6: for the greeting in peace."""
	if hour >= 6.0 and hour < 12.0:
		return "ochtend"
	if hour >= 12.0 and hour < 18.0:
		return "middag"
	if hour >= 18.0 and hour < 23.0:
		return "avond"
	return "nacht"


func clock() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60)]


func command(line: String) -> String:
	"""Run one typed command; the answer is shown on screen."""
	var words := line.strip_edges().trim_prefix("/").to_lower().split(" ", false)
	if words.size() == 1 and words[0] == "time":
		return "it is " + clock()
	if words.size() == 3 and words[0] == "time" and words[1] == "set":
		if NAMED.has(words[2]):
			hour = NAMED[words[2]]
		elif words[2].is_valid_float() and float(words[2]) >= 0 and float(words[2]) < 24:
			hour = float(words[2])
		else:
			return "time set day | noon | night | midnight | 0–24"
		_apply()
		return "time set to " + clock()
	if words.size() == 3 and words[0] == "time" and words[1] == "speed" and words[2].is_valid_float():
		speed = float(words[2])
		return "time speed " + words[2]
	return "try: time set day · time set night · time speed 60"


func next_part() -> String:
	"""The phone button: jump to the next part of the day (day → noon → night → midnight → day)."""
	var order := [8.0, 12.0, 21.0, 0.0]
	var i := 0
	while i < order.size() and not is_equal_approx(order[i], hour):
		i += 1
	hour = order[(i + 1) % order.size()] if i < order.size() else 8.0
	_apply()
	return "time set to " + clock()
