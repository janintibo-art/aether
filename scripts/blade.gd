class_name EnergyBlade
extends Node3D

## Lame énergétique (main droite). Elle touche quand sa pointe bouge assez vite.

const LENGTH := 0.95
const HIT_SPEED := 2.2
const HIT_COOLDOWN := 0.35

signal haptic(strength: float, duration: float)

var _swing_ready := 0.0

var _area: Area3D
var _tip: Node3D
var _last_tip := Vector3.ZERO
var tip_speed := 0.0
var _cooldowns: Dictionary = {}
var _core: MeshInstance3D


func _ready() -> void:
	# Garde et poignée
	Build.mesh(self, Build.cyl_mesh(0.022, 0.022, 0.16, 8), Palette.solid(Palette.WHITE, 0.3), Vector3(0, 0, 0.02), Vector3(90, 0, 0))
	Build.mesh(self, Build.box_mesh(Vector3(0.1, 0.025, 0.03)), Palette.solid(Palette.DARK, 0.4, 0.5), Vector3(0, 0, -0.07))
	# Lame lumineuse
	_core = Build.mesh(self, Build.box_mesh(Vector3(0.018, 0.045, LENGTH)), Palette.glow(Palette.CYAN, 1.8), Vector3(0, 0, -0.09 - LENGTH * 0.5))
	Build.mesh(self, Build.box_mesh(Vector3(0.034, 0.07, LENGTH + 0.02)), Palette.ghost(Palette.CYAN, 0.25), Vector3(0, 0, -0.09 - LENGTH * 0.5))

	_tip = Node3D.new()
	_tip.position = Vector3(0, 0, -0.09 - LENGTH * 0.85)
	add_child(_tip)

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = Build.LAYER_WORLD | Build.LAYER_ENEMY
	_area.monitorable = false
	_area.position = Vector3(0, 0, -0.09 - LENGTH * 0.5)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.06, 0.1, LENGTH)
	cs.shape = shape
	_area.add_child(cs)
	add_child(_area)


func _physics_process(delta: float) -> void:
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	var tip_pos := _tip.global_position
	tip_speed = tip_pos.distance_to(_last_tip) / maxf(real_delta, 0.001)
	_last_tip = tip_pos

	var now := Time.get_ticks_msec() / 1000.0
	if tip_speed > 3.0 and now > _swing_ready:
		_swing_ready = now + 0.3
		Sfx.play_at("blade_swing", tip_pos, -6.0, clampf(tip_speed / 5.0, 0.85, 1.25))
	if tip_speed < HIT_SPEED:
		return
	for body in _area.get_overlapping_bodies():
		if not body.has_method("blade_hit"):
			continue
		var id := body.get_instance_id()
		if _cooldowns.get(id, 0.0) > now:
			continue
		_cooldowns[id] = now + HIT_COOLDOWN
		body.call("blade_hit", tip_speed)
		Sfx.play_at("blade_hit", tip_pos, -2.0)
		haptic.emit(0.9, 0.12)
