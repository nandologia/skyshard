extends Node
## Sound: a small pool of voices, quieter with distance from the camera.
var bank := {}
var voices: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var next := 0
var ear := Vector3(80, 0, 80)
var reach := 45.0
var last := {}
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 20: var p := AudioStreamPlayer.new(); add_child(p); voices.append(p)
	music = AudioStreamPlayer.new(); add_child(music)
	var m: AudioStreamWAV = load("res://assets/sfx/music.wav")
	if m: m.loop_mode = AudioStreamWAV.LOOP_FORWARD; m.loop_end = int(m.get_length() * m.mix_rate); music.stream = m; music.volume_db = linear_to_db(Cfg.music * 0.6); music.play()
func _get_s(n: String) -> AudioStream:
	if not bank.has(n): bank[n] = load("res://assets/sfx/%s.wav" % n) if ResourceLoader.exists("res://assets/sfx/%s.wav" % n) else null
	return bank[n]
func ui(n: String, v := 1.0) -> void: _play(n, v, 1.0)
func at(n: String, p: Vector3) -> void:
	var d := Vector2(p.x - ear.x, p.z - ear.z).length()
	if d < reach: _play(n, pow(1.0 - d / reach, 1.4) * 0.8, randf_range(0.9, 1.12))
func _play(n: String, v: float, pitch: float) -> void:
	var now := Time.get_ticks_msec(); var s := _get_s(n)
	if s == null or v * Cfg.sound < 0.02 or now - last.get(n, -999) < 45: return
	last[n] = now; var p := voices[next]; next = (next + 1) % voices.size(); p.stream = s; p.volume_db = linear_to_db(v * Cfg.sound); p.pitch_scale = pitch; p.play()
func apply() -> void: music.volume_db = linear_to_db(maxf(0.0001, Cfg.music * 0.6))
