# birds.gd — birdsong in the courtyard, made in code (peaceful mode only).
#
# A bird song here is a few short notes. Each note is a quick whistle that glides from one
# pitch to another (say 3000 Hz → 4200 Hz in a tenth of a second), sometimes with a trill:
# the loudness flutters fast, like a real bird's "trrrr".
# A fixed seed makes four different songs, the same every visit.
# Four birds sit in the garden (the tree and the hedges): every few seconds one of them sings
# a song, a little higher or lower each time, heard in 3D from where it sits. At night they sleep,
# and crickets take over: a soft high "cri-cri-cri" from the hedges, made the same way.
extends Node

var main: Node                          # set by main.gd
var songs: Array[AudioStreamWAV] = []
var birds: Array[AudioStreamPlayer3D] = []
var _wait := 1.0                        # seconds until the next song
var sung := 0                           # how many songs so far (the test counts them)
var chirps := 0                         # how many cricket chirps so far (the test counts them)
var _cricket: AudioStreamWAV


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 4:
		songs.append(_song(rng))
	_cricket = _chirp()
	# Where the birds sit: in the tree crown, and on hedges around the courtyard.
	for spot in _perches():
		var bird := AudioStreamPlayer3D.new()
		bird.position = spot
		bird.unit_size = 6.0             # still clear 6 m away, fading after that
		bird.max_distance = 40.0
		add_child(bird)
		birds.append(bird)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or birds.is_empty():
		return
	if main.daynight.daylight < 0.25:   # birds sleep at night: a cricket chirps instead
		_wait = randf_range(0.4, 1.6)
		var cricket: AudioStreamPlayer3D = birds.pick_random()
		cricket.stream = _cricket                    # a chirp is 0.16 s: no need to wait for the last one
		cricket.pitch_scale = randf_range(0.93, 1.07)
		cricket.volume_db = randf_range(-16.0, -9.0)   # quieter than the birds: a night sound
		cricket.play()
		chirps += 1
		return
	_wait = randf_range(1.5, 5.0)
	var bird: AudioStreamPlayer3D = birds.pick_random()
	if bird.playing:
		return
	bird.stream = songs.pick_random()
	bird.pitch_scale = randf_range(0.9, 1.15)   # never quite the same twice
	bird.volume_db = randf_range(-8.0, -2.0)
	bird.play()
	sung += 1


func _perches() -> Array[Vector3]:
	"""The tree (P), and three cells of grass next to a wall, spread over the courtyard."""
	var tree: Array[Vector3] = []
	var hedge: Array[Vector3] = []
	for y in main.rows.size():
		for x in main.rows[y].length():
			var c: String = main.rows[y][x]
			if c == "P":
				tree.append(main.centre(x, y, 4.0))
			elif c == "," and "#" in main.cell_at(x - 1, y) + main.cell_at(x + 1, y):
				hedge.append(main.centre(x, y, 1.5))
	var spots := tree
	for i in 3:
		if hedge.size() > 0:
			spots.append(hedge[int(hedge.size() * (i + 0.5) / 3.0)])   # beginning, middle, end
	return spots


## A cricket's chirp: three very short pulses of a high tone (4.5 kHz), 45 ms apart.
## Real crickets rub their wings; to the ear it is exactly this: a tone switched on and off fast.
func _chirp() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.16))
	for i in data.size():
		var now := float(i) / rate
		var pulse := fmod(now, 0.045) / 0.025          # 0..1 inside a 25 ms pulse, more = the gap
		var shape := sin(PI * pulse) if pulse < 1.0 else 0.0
		data[i] = int(sin(TAU * 4500.0 * now) * shape * 90.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


func _song(rng: RandomNumberGenerator) -> AudioStreamWAV:
	# Plan the notes first: (start time, length, from Hz, to Hz, trill?)
	var notes := []
	var t := 0.0
	for i in rng.randi_range(3, 7):
		var length := rng.randf_range(0.05, 0.16)
		var from := rng.randf_range(2200.0, 4800.0)
		notes.append([t, length, from, from + rng.randf_range(-1500.0, 1500.0), rng.randf() < 0.3])
		t += length + rng.randf_range(0.03, 0.12)   # a tiny pause between notes
	# Then play them into one sound: the phase adds up the pitch, so a glide stays smooth.
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * (t + 0.05)))
	var phase := 0.0
	for i in data.size():
		var now := float(i) / rate
		var v := 0.0
		for n in notes:
			var into: float = (now - n[0]) / n[1]   # 0..1 through this note
			if into < 0.0 or into > 1.0:
				continue
			var hz: float = lerp(n[2], n[3], into)
			phase += TAU * hz / rate
			var shape := sin(PI * into)            # soft in, soft out
			if n[4]:
				shape *= 0.5 + 0.5 * sin(TAU * 45.0 * now)   # trill: 45 flutters a second
			v = sin(phase) * shape
		data[i] = int(v * 100.0) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav
