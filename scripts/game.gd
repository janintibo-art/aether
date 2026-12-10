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
const SLOW_COOLDOWN := 10.0

var health := MAX_HEALTH
var xr_active := false
var world_index := 1

## Confort VR
var continuous_move := true
var smooth_turn := false
var vignette := true
var seated := false

var _slow_active := false
var _slow_ready_at := 0.0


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
	settings_changed.emit()


func reset_run() -> void:
	if _slow_active:
		_end_slow_time()
	Engine.time_scale = 1.0
	heal_full()
