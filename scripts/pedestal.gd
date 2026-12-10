class_name Pedestal
extends Node3D

## Socle d'activation : il verrouille le premier cristal d'Aether qui s'y pose.

signal activated

var active := false
var accent := Palette.CYAN
var active_color := Palette.ROSE
var _area: Area3D
var _ring_mat: StandardMaterial3D
var _beam: MeshInstance3D


func _ready() -> void:
	Build.solid_cylinder(self, 0.45, 1.0, Vector3(0, 0.5, 0), Palette.solid(Palette.WHITE, 0.3), 16)
	Build.mesh(self, Build.cyl_mesh(0.6, 0.7, 0.12, 16), Palette.solid(Palette.STONE, 0.8), Vector3(0, 0.06, 0))
	_ring_mat = Palette.unique_glow(accent, 0.6)
	Build.mesh(self, Build.torus_mesh(0.42, 0.5, 24, 4), _ring_mat, Vector3(0, 1.01, 0))
	_beam = Build.mesh(self, Build.cyl_mesh(0.05, 0.05, 6.0, 6), Palette.ghost(active_color, 0.35), Vector3(0, 4.2, 0))
	_beam.visible = false

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = Build.LAYER_MOVABLE
	_area.position = Vector3(0, 1.4, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.6
	shape.height = 0.9
	cs.shape = shape
	_area.add_child(cs)
	add_child(_area)


func _physics_process(_delta: float) -> void:
	if active:
		return
	for body in _area.get_overlapping_bodies():
		if body is AetherCube and not body.placed and not body.is_held():
			_activate(body)
			return


func _activate(cube: AetherCube) -> void:
	active = true
	Sfx.play_at("chime", global_position + Vector3(0, 1.2, 0), 0.0)
	cube.lock_on(global_position + Vector3(0, 1.25, 0))
	_ring_mat.albedo_color = active_color * 2.0
	_beam.visible = true
	activated.emit()
