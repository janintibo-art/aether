class_name EnergyOrb
extends Node3D

## Sphère d'énergie tirée par les drones. Le bouclier la renvoie vers son tireur.

const SPEED := 4.2
const LIFETIME := 9.0

var velocity := Vector3.ZERO
var color := Palette.ROSE
var speed := SPEED
var reflected := false
var shooter: Node3D = null
var _life := LIFETIME
var _mesh: MeshInstance3D


func _ready() -> void:
	_mesh = Build.mesh(self, Build.sphere_mesh(0.11, 12, 6), Palette.unique_glow(color, 2.2), Vector3.ZERO)
	Build.mesh(self, Build.sphere_mesh(0.2, 12, 6), Palette.ghost(color, 0.3), Vector3.ZERO)


func launch(from: Vector3, dir: Vector3, by: Node3D) -> void:
	global_position = from
	Sfx.play_at("orb_fire", from, -4.0)
	velocity = dir * speed
	shooter = by


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return

	var from := global_position
	var to := from + velocity * delta

	# Décor
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = Build.LAYER_WORLD | Build.LAYER_MOVABLE
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		queue_free()
		return
	global_position = to

	if not reflected:
		# Bouclier
		for s in get_tree().get_nodes_in_group("shield"):
			var shield := s as EnergyShield
			if shield != null and shield.active and shield.center().distance_to(global_position) < EnergyShield.RADIUS + 0.15:
				_reflect(shield)
				return
		# Joueur (tête)
		var cam := get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_to(global_position) < 0.35:
			Game.damage(1)
			queue_free()
			return
	else:
		for e in get_tree().get_nodes_in_group("enemy"):
			var d := e as Node3D
			if d != null and _aim_of(d).distance_to(global_position) < 0.6 and d.has_method("orb_hit"):
				d.call("orb_hit")
				queue_free()
				return


func _reflect(shield: EnergyShield) -> void:
	reflected = true
	Sfx.play_at("shield_block", global_position, 0.0)
	_life = LIFETIME
	var dir := velocity.normalized().bounce(shield.normal())
	if is_instance_valid(shooter):
		dir = (_aim_of(shooter) - global_position).normalized()
	velocity = dir * maxf(speed, SPEED) * 2.0
	(_mesh.material_override as StandardMaterial3D).albedo_color = Palette.CYAN * 2.2
	Game.say("Renvoyé !", 0.8)


func _aim_of(n: Node3D) -> Vector3:
	if n.has_method("aim_point"):
		return n.call("aim_point")
	return n.global_position
