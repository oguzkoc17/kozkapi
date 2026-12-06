extends Node
# Calisma aninda uretilen 8-bit sesler (dosya gerektirmez).

const RATE = 22050
var sounds = {}
var players = []
var next = 0

func _ready():
	# [baslangic Hz, bitis Hz, sure, gurultu orani, ses]
	var specs = {
		"swing": [500.0, 200.0, 0.08, 0.8, 0.25], "hit": [220.0, 70.0, 0.10, 0.5, 0.5],
		"crit": [900.0, 120.0, 0.16, 0.3, 0.55], "hurt": [160.0, 60.0, 0.18, 0.2, 0.5],
		"skill": [200.0, 800.0, 0.22, 0.15, 0.35], "dash": [300.0, 900.0, 0.10, 0.9, 0.2],
		"break": [140.0, 50.0, 0.20, 0.95, 0.45], "loot": [660.0, 1320.0, 0.20, 0.0, 0.25],
		"boom": [110.0, 30.0, 0.45, 0.7, 0.6],
	}
	for key in specs:
		sounds[key] = _make(specs[key])
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func _make(s: Array) -> AudioStreamWAV:
	var n = int(RATE * s[2])
	var data = PackedByteArray()
	data.resize(n)
	var phase = 0.0
	var noise = 0.0
	for i in n:
		var t = float(i) / n
		phase += lerpf(s[0], s[1], t) / RATE
		if i % 4 == 0:
			noise = randf_range(-1.0, 1.0)
		var square = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		var v = lerpf(square, noise, s[3]) * s[4] * (1.0 - t)
		data[i] = int(v * 127.0) & 0xFF
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav

func play(key: String):
	var p = players[next]
	next = (next + 1) % players.size()
	p.stream = sounds[key]
	p.pitch_scale = randf_range(0.92, 1.08)
	p.play()
