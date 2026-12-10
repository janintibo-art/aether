class_name Telekinesis
extends Node3D

## Télékinésie (main gauche) : attire et déplace les objets d'Aether et étourdit les drones.
## Le rayon part de ce nœud, vers son axe -Z.

const RANGE := 22.0
const HOLD_STIFFNESS := 9.0
const MAX_SPEED := 14.0

signal haptic(strength: float, duration: float)

var held: Node3D = null
var hold_distance := 2.0
var _beam: MeshInstance3D
var _beam_mat_idle: StandardMaterial3D
var _beam_mat_hold: StandardMaterial3D
var _last_target := Vector3.ZERO
var _target_velocity := Vector3.ZERO


func _ready() -> void:
	_beam_mat_idle = Palette.ghost(Palette.CYAN, 0.55)
	_beam_mat_hold = Palette.glow(Palette.ROSE, 1.8)
	_beam = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.014
	c.bottom_radius = 0.014
	c.height = 1.0
	c.radial_segments = 6
	c.rings = 1
	_beam.mesh = c
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


## Appelé par le joueur à chaque image physique.
func update_power(pressed: bool, delta: float) -> void:
	var origin := global_position
	var dir := -global_transform.basis.z.normalized()

	if held != null and not is_instance_valid(held):
		held = null

	if not pressed:
		if held != null:
			_release()
		_beam.visible = false
		return

	if held == null:
		var hit := _ray(origin, dir)
		var end := origin + dir * RANGE
		if not hit.is_empty():
			end = hit["position"]
			var collider: Object = hit["collider"]
			if collider is Node3D and collider.has_method("tk_hold"):
				held = collider
				Sfx.play_at("tk_grab", held.global_position, -3.0)
				Sfx.loop_on(held, "tk_hold", -14.0, 2.0)
				hold_distance = clampf(origin.distance_to(end), 1.2, RANGE)
				_last_target = origin + dir * hold_distance
				_target_velocity = Vector3.ZERO
				haptic.emit(0.5, 0.08)
				Game.say("Télékinésie", 0.8)
		_show_beam(origin, end, false)
		return

	# Rapproche doucement l'objet tenu jusqu'à 1,5 m.
	hold_distance = move_toward(hold_distance, 1.6, delta * 1.5)
	var target := origin + dir * hold_distance
	_target_velocity = (target - _last_target) / maxf(delta, 0.001)
	_last_target = target
	var vel := (target - held.global_position) * HOLD_STIFFNESS + _target_velocity * 0.4
	if vel.length() > MAX_SPEED:
		vel = vel.normalized() * MAX_SPEED
	held.call("tk_hold", vel)
	_show_beam(origin, held.global_position, true)


func _release() -> void:
	if held != null and is_instance_valid(held):
		Sfx.stop_loop(held, "tk_hold")
		Sfx.play_at("tk_release", held.global_position, -4.0)
		var throw := _target_velocity * 1.2
		if throw.length() > MAX_SPEED:
			throw = throw.normalized() * MAX_SPEED
		held.call("tk_release", throw)
	held = null


func _ray(from: Vector3, dir: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * RANGE)
	query.collision_mask = Build.LAYER_WORLD | Build.LAYER_MOVABLE | Build.LAYER_ENEMY
	query.collide_with_areas = false
	return get_world_3d().direct_space_state.intersect_ray(query)


func _show_beam(from: Vector3, to: Vector3, holding: bool) -> void:
	var v := to - from
	var length := v.length()
	if length < 0.05:
		_beam.visible = false
		return
	var dir := v / length
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.FORWARD
	var b := Basis.looking_at(dir, up)
	b = b * Basis(Vector3.RIGHT, deg_to_rad(90.0))
	b.y = b.y * length
	_beam.global_transform = Transform3D(b, from + v * 0.5)
	_beam.material_override = _beam_mat_hold if holding else _beam_mat_idle
	_beam.visible = true
