class_name AetherCube
extends RigidBody3D

## Cristal d'Aether à déplacer par télékinésie jusqu'à un socle.

var placed := false
var tint := Palette.CYAN
var placed_color := Palette.ROSE
var home := Vector3.ZERO
var _held := false
var _glow: MeshInstance3D
var _beacon: MeshInstance3D


func _init() -> void:
	collision_layer = Build.LAYER_MOVABLE
	collision_mask = Build.LAYER_WORLD | Build.LAYER_MOVABLE | Build.LAYER_ENEMY
	mass = 2.0
	angular_damp = 2.0
	linear_damp = 0.3
	continuous_cd = true
	add_to_group("aether_cube")


func _ready() -> void:
	home = global_position
	var size := 0.42
	Build.mesh(self, Build.box_mesh(Vector3.ONE * size), Palette.solid(Palette.WHITE, 0.25, 0.1), Vector3.ZERO)
	_glow = Build.mesh(self, Build.octahedron(0.2, 0.26), Palette.unique_glow(tint, 1.6), Vector3.ZERO)
	for x in [-1, 1]:
		for z in [-1, 1]:
			Build.mesh(self, Build.box_mesh(Vector3(0.03, size + 0.01, 0.03)), Palette.glow(tint, 1.4), Vector3(x * size * 0.5, 0, z * size * 0.5))
	# Colonne de lumière pour repérer le cristal de loin
	_beacon = Build.mesh(self, Build.cyl_mesh(0.06, 0.06, 7.0, 6), Palette.ghost(tint, 0.35), Vector3(0, 3.8, 0))
	_beacon.top_level = true
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3.ONE * size
	cs.shape = shape
	add_child(cs)


func _physics_process(_delta: float) -> void:
	_beacon.visible = not placed and not _held
	if _beacon.visible:
		_beacon.global_position = global_position + Vector3(0, 3.8, 0)
	if not placed and global_position.y < -30.0:
		# Tombé dans les nuages : il revient à sa place.
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_position = home + Vector3(0, 0.6, 0)
		Game.say("Le cristal est revenu à sa place.", 2.5)


func tk_hold(velocity: Vector3) -> void:
	if placed:
		return
	_held = true
	gravity_scale = 0.0
	linear_velocity = velocity
	angular_velocity = angular_velocity * 0.9


func tk_release(velocity: Vector3) -> void:
	_held = false
	gravity_scale = 1.0
	if not placed:
		linear_velocity = velocity


func is_held() -> bool:
	return _held


func lock_on(point: Vector3) -> void:
	placed = true
	Sfx.stop_loop(self, "tk_hold")
	_held = false
	freeze = true
	gravity_scale = 1.0
	global_position = point
	rotation = Vector3.ZERO
	var m := _glow.material_override as StandardMaterial3D
	m.albedo_color = placed_color * 2.0
