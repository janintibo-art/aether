extends Node

## État global d'AETHER (chargé automatiquement sous le nom « Game »).

signal message(text: String, duration: float)
signal health_changed(value: int, max_value: int)
signal player_hit
signal player_died
signal settings_changed
signal time_slowed(active: bool)
signal gravity_changed(up: Vector3)

const MAX_HEALTH := 5
const SLOW_SCALE := 0.35
const SLOW_DURATION := 4.0
const SLOW_COOLDOWN := 6.0

var health := MAX_HEALTH
var xr_active := false
var world_index := 0
## Progression sauvegardée : dernier monde atteint (1 à 5).
var max_world := 1
var music_volume := 7
var sfx_volume := 8

## Confort VR
var continuous_move := true
var smooth_turn := false
var vignette := true
var seated := false

## Fluidité : qualité 0 basse, 1 moyenne, 2 haute (-1 = choix automatique selon la plateforme)
var quality := -1
var show_fps := false

var _slow_active := false
var _slow_ready_at := 0.0

const SAVE_PATH := "user://aether_save.cfg"


func _ready() -> void:
	load_save()
	if quality < 0:
		quality = Quality.default_level()


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	max_world = clampi(int(cfg.get_value("progression", "max_world", 1)), 1, 5)
	continuous_move = bool(cfg.get_value("confort", "continuous_move", continuous_move))
	smooth_turn = bool(cfg.get_value("confort", "smooth_turn", smooth_turn))
	vignette = bool(cfg.get_value("confort", "vignette", vignette))
	seated = bool(cfg.get_value("confort", "seated", seated))
	music_volume = clampi(int(cfg.get_value("son", "music", music_volume)), 0, 10)
	sfx_volume = clampi(int(cfg.get_value("son", "sfx", sfx_volume)), 0, 10)
	quality = clampi(int(cfg.get_value("graphismes", "quality_v14", quality)), -1, 3)
	show_fps = bool(cfg.get_value("graphismes", "show_fps", show_fps))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progression", "max_world", max_world)
	cfg.set_value("confort", "continuous_move", continuous_move)
	cfg.set_value("confort", "smooth_turn", smooth_turn)
	cfg.set_value("confort", "vignette", vignette)
	cfg.set_value("confort", "seated", seated)
	cfg.set_value("son", "music", music_volume)
	cfg.set_value("son", "sfx", sfx_volume)
	cfg.set_value("graphismes", "quality_v14", quality)
	cfg.set_value("graphismes", "show_fps", show_fps)
	cfg.save(SAVE_PATH)


func unlock(index: int) -> void:
	if index > max_world:
		max_world = mini(index, 5)
		save()


func change_volume(which: String, step: int) -> void:
	if which == "music":
		music_volume = clampi(music_volume + step, 0, 10)
	else:
		sfx_volume = clampi(sfx_volume + step, 0, 10)
	save()
	settings_changed.emit()


func say(text: String, duration: float = 5.0) -> void:
	message.emit(text, duration)


func damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, MAX_HEALTH)
	player_hit.emit()
	if health == 0:
		player_died.emit()


func heal_full() -> void:
	health = MAX_HEALTH
	health_changed.emit(health, MAX_HEALTH)


func is_time_slowed() -> bool:
	return _slow_active


func try_slow_time() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if _slow_active:
		return
	if now < _slow_ready_at:
		say("Manipulation temporelle : recharge (%d s)" % ceili(_slow_ready_at - now), 2.0)
		return
	_slow_active = true
	_slow_ready_at = now + SLOW_DURATION + SLOW_COOLDOWN
	Engine.time_scale = SLOW_SCALE
	time_slowed.emit(true)
	var t := get_tree().create_timer(SLOW_DURATION, true, false, true)
	t.timeout.connect(_end_slow_time)


func _end_slow_time() -> void:
	_slow_active = false
	Engine.time_scale = 1.0
	time_slowed.emit(false)


func toggle_setting(setting: String) -> void:
	match setting:
		"move":
			continuous_move = not continuous_move
			say("Déplacement : " + ("continu + téléportation" if continuous_move else "téléportation seule"), 2.5)
		"turn":
			smooth_turn = not smooth_turn
			say("Rotation : " + ("fluide" if smooth_turn else "par crans"), 2.5)
		"vignette":
			vignette = not vignette
			say("Vignettage : " + ("activé" if vignette else "désactivé"), 2.5)
		"seated":
			seated = not seated
			say("Mode " + ("assis" if seated else "debout"), 2.5)
		"quality":
			quality = (quality + 1) % (Quality.max_level() + 1)
			say("Qualité graphique : " + Quality.NAMES[quality], 2.5)
		"fps":
			show_fps = not show_fps
	save()
	settings_changed.emit()


func reset_run() -> void:
	if _slow_active:
		_end_slow_time()
	Engine.time_scale = 1.0
	heal_full()
