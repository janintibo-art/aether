class_name Sentinel
extends StaticBody3D

## Sentinelle fixe de la Cité silencieuse : elle vise le joueur et tire des sphères orange rapides.
## Le bouclier les renvoie ; la lame l'endommage aussi.

signal destroyed

const RANGE := 20.0
const FIRE_INTERVAL := 2.8
const WARN_TIME := 0.6

var target: Node3D = null
var color := Palette.PEACH
var awake := true
var health := 3
var _fire_timer := 2.0
var _head: Node3D
var _eye_mat: StandardMaterial3D
var _dead := false


func _init() -> void:
	collision_layer = Build.LAYER_ENEMY
	collision_mask = 0
	add_to_group("enemy")


func _ready() -> void:
	_fire_timer = 1.5 + randf() * 1.5
	var metal := Palette.polished(Color(0.42, 0.45, 0.52), 0.35, 0.5)
	Build.mesh(self, Build.cyl_mesh(0.35, 0.5, 0.5, 8), metal, Vector3(0, 0.25, 0))
	Build.mesh(self, Build.cyl_mesh(0.12, 0.16, 1.0, 8), Palette.solid(Palette.DARK, 0.4, 0.5), Vector3(0, 0.95, 0))
	Build.mesh(self, Build.torus_mesh(0.36, 0.44, 24, 4), Palette.glow(color, 1.6), Vector3(0, 0.5, 0))
	_head = Node3D.new()
	_head.position = Vector3(0, 1.55, 0)
	add_child(_head)
	var shell := Build.mesh(_head, Build.sphere_mesh(0.34, 14, 8), Palette.polished(Palette.WHITE, 0.2, 0.2), Vector3.ZERO)
	shell.scale = Vector3(1.0, 0.8, 1.1)
	_eye_mat = Palette.unique_glow(color, 1.5)
	Build.mesh(_head, Build.cyl_mesh(0.11, 0.11, 0.06, 12), _eye_mat, Vector3(0, 0, -0.35), Vector3(90, 0, 0))
	Build.mesh(_head, Build.box_mesh(Vector3(0.8, 0.05, 0.12)), Palette.solid(Palette.DARK, 0.4, 0.5), Vector3(0, 0.0, 0.05))

	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.42
	shape.height = 1.95
	cs.shape = shape
	cs.position = Vector3(0, 0.975, 0)
	add_child(cs)


func _physics_process(delta: float) -> void:
	if _dead or not awake or not is_instance_valid(target):
		return
	var aim := target.global_position
	var dist := _head.global_position.distance_to(aim)
	if dist > RANGE:
		return
	var flat := Vector3(aim.x, _head.global_position.y, aim.z)
	if flat.distance_to(_head.global_position) > 0.1:
		_head.look_at(aim, Vector3.UP)
	_fire_timer -= delta
	var warn := _fire_timer < WARN_TIME
	_eye_mat.albedo_color = color * (3.2 if warn else 1.5)
	if _fire_timer <= 0.0:
		_fire_timer = FIRE_INTERVAL + randf() * 0.8
		if _has_line_of_sight(aim):
			_fire(aim)


func _has_line_of_sight(aim: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(_head.global_position - _head.global_transform.basis.z * 0.5, aim)
	q.collision_mask = Build.LAYER_WORLD
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _fire(at: Vector3) -> void:
	var orb := EnergyOrb.new()
	orb.color = color
	orb.speed = 5.5
	get_tree().current_scene.add_child(orb)
	var from := _head.global_position - _head.global_transform.basis.z * 0.5
	orb.launch(from, (at - from).normalized(), self)


func aim_point() -> Vector3:
	return _head.global_position


func blade_hit(_speed: float) -> void:
	_take_damage(1)


func orb_hit() -> void:
	_take_damage(2)


func _take_damage(amount: int) -> void:
	if _dead:
		return
	health -= amount
	_eye_mat.albedo_color = Color(3, 3, 3)
	if health <= 0:
		_die()


func _die() -> void:
	_dead = true
	Sfx.play_at("explosion", global_position + Vector3(0, 1.2, 0), 1.0, 0.85)
	collision_layer = 0
	destroyed.emit()
	var flash := Build.mesh(get_parent(), Build.sphere_mesh(0.6, 12, 6), Palette.ghost(color, 0.6), _head.global_position)
	var tw := flash.create_tween()
	tw.tween_property(flash, "scale", Vector3.ONE * 3.0, 0.35)
	tw.tween_callback(flash.queue_free)
	queue_free()
