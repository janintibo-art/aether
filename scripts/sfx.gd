extends Node

## Son d'AETHER (chargé automatiquement sous le nom « Sfx »).
## Bruitages en 3D (positionnés dans le monde) ou à l'oreille, boucles attachées à un objet,
## musique de chaque monde avec fondu. Les sons sont générés par tools/gen_audio.py.

const DIR := "res://assets/audio/"
const NAMES := [
	"tk_grab", "tk_hold", "tk_release", "blade_swing", "blade_hit", "barrier_cut",
	"shield_on", "shield_off", "shield_block", "orb_fire", "hurt", "explosion", "die",
	"chime", "portal_open", "portal_enter", "gravity", "slow_start", "slow_end", "warp",
	"snap", "blip", "spinner", "drone_hum", "ending",
]
const LOOPS := ["tk_hold", "spinner", "drone_hum"]
const POOL_3D := 18
const POOL_2D := 8
const MUSIC_DB := -9.0

var _streams: Dictionary = {}
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _next3d := 0
var _next2d := 0
var _music: Array[AudioStreamPlayer] = []
var _music_index := 0
var _current_music := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Musique", "Effets"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	for n in NAMES:
		_streams[n] = _load(n, n in LOOPS)
	for i in range(0, 6):
		_streams["music_%d" % i] = _load("music_%d" % i, true)
	for i in range(POOL_3D):
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 4.0
		p.max_distance = 60.0
		p.attenuation_filter_cutoff_hz = 9000.0
		p.bus = &"Effets"
		add_child(p)
		_pool3d.append(p)
	for i in range(POOL_2D):
		var p := AudioStreamPlayer.new()
		p.bus = &"Effets"
		add_child(p)
		_pool2d.append(p)
	for i in range(2):
		var m := AudioStreamPlayer.new()
		m.volume_db = -80.0
		m.bus = &"Musique"
		add_child(m)
		_music.append(m)
	Game.time_slowed.connect(_on_time_slowed)
	Game.settings_changed.connect(apply_volumes)
	apply_volumes()
	Game.gravity_changed.connect(func(_up: Vector3) -> void: play("gravity", -3.0))
	Game.player_hit.connect(func() -> void: play("hurt", -2.0))
	Game.player_died.connect(func() -> void: play("die", -2.0))


func _load(n: String, loop: bool) -> AudioStream:
	var path := DIR + n + ".wav"
	if not ResourceLoader.exists(path):
		push_warning("AETHER : son manquant " + path)
		return null
	var s := load(path) as AudioStream
	var wav := s as AudioStreamWAV
	if loop and wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * wav.mix_rate))
	return s


## Son « à l'oreille » (interface, joueur).
func play(n: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s: AudioStream = _streams.get(n)
	if s == null:
		return
	var p := _pool2d[_next2d]
	_next2d = (_next2d + 1) % _pool2d.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.97, 1.03)
	p.play()


## Son placé dans le monde.
func play_at(n: String, pos: Vector3, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var s: AudioStream = _streams.get(n)
	if s == null:
		return
	var p := _pool3d[_next3d]
	_next3d = (_next3d + 1) % _pool3d.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.global_position = pos
	p.play()


## Boucle attachée à un objet (moulinet, drone, objet tenu). Elle disparaît avec lui.
func loop_on(node: Node3D, n: String, volume_db: float = -6.0, unit_size: float = 3.0) -> AudioStreamPlayer3D:
	var s: AudioStream = _streams.get(n)
	if s == null or node == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.name = "Loop_" + n
	p.stream = s
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = 40.0
	p.autoplay = true
	p.bus = &"Effets"
	node.add_child(p)
	return p


func stop_loop(node: Node, n: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	var p := node.get_node_or_null("Loop_" + n)
	if p != null:
		p.queue_free()


## Musique du monde, avec fondu enchaîné.
func music(world_index: int) -> void:
	var key := "music_%d" % world_index
	if key == _current_music or _streams.get(key) == null:
		return
	_current_music = key
	var old := _music[_music_index]
	_music_index = 1 - _music_index
	var new := _music[_music_index]
	new.stream = _streams[key]
	new.volume_db = -40.0
	new.play()
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.set_parallel(true)
	tw.tween_property(new, "volume_db", MUSIC_DB, 2.5)
	if old.playing:
		tw.tween_property(old, "volume_db", -60.0, 2.0)
		tw.chain().tween_callback(old.stop)


func _on_time_slowed(active: bool) -> void:
	# Le ralenti s'entend : tous les sons descendent un peu.
	AudioServer.playback_speed_scale = 0.72 if active else 1.0
	play("slow_start" if active else "slow_end", -2.0)



func apply_volumes() -> void:
	for pair in [["Musique", Game.music_volume], ["Effets", Game.sfx_volume]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i < 0:
			continue
		var v: int = pair[1]
		AudioServer.set_bus_mute(i, v <= 0)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v / 10.0, 0.01)) + 2.0)
