class_name AetherBarrier
extends StaticBody3D

## Membrane d'énergie qu'on peut trancher avec la lame.

signal cut

var _broken := false
var _visual: Node3D
var color := Palette.ROSE


func setup(size: Vector3) -> void:
	collision_layer = Build.LAYER_WORLD
	collision_mask = 0
	_visual = Node3D.new()
	add_child(_visual)
	Build.mesh(_visual, Build.box_mesh(size), Palette.ghost(color, 0.4), Vector3.ZERO)
	Build.mesh(_visual, Build.box_mesh(Vector3(size.x, 0.04, size.z + 0.02)), Palette.glow(color, 1.5), Vector3(0, size.y * 0.5, 0))
	Build.mesh(_visual, Build.box_mesh(Vector3(size.x, 0.04, size.z + 0.02)), Palette.glow(color, 1.5), Vector3(0, -size.y * 0.5, 0))
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	add_child(cs)


func blade_hit(_speed: float) -> void:
	if _broken:
		return
	_broken = true
	collision_layer = 0
	Sfx.play_at("barrier_cut", global_position, -2.0)
	cut.emit()
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector3(1.0, 0.01, 1.0), 0.25)
	tween.tween_callback(queue_free)
