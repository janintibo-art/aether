class_name BuildSlot
extends Node3D

## Emplacement de construction : silhouette lumineuse d'un morceau de passage manquant.

signal filled_signal

var size := Vector3(2.6, 0.35, 3.3)
var color := Color(0.25, 0.6, 1.0)
var filled := false
var _ghost: Node3D


func _ready() -> void:
	add_to_group("build_slot")
	_ghost = Node3D.new()
	add_child(_ghost)
	var g := Build.mesh(_ghost, Build.box_mesh(size), Palette.ghost(color, 0.12), Vector3.ZERO)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var edge := Palette.glow(color, 1.2)
	for x in [-1.0, 1.0]:
		Build.mesh(_ghost, Build.box_mesh(Vector3(0.04, 0.04, size.z)), edge, Vector3(x * size.x * 0.5, size.y * 0.5, 0))
	for z in [-1.0, 1.0]:
		Build.mesh(_ghost, Build.box_mesh(Vector3(size.x, 0.04, 0.04)), edge, Vector3(0, size.y * 0.5, z * size.z * 0.5))


func _process(_delta: float) -> void:
	if not filled:
		_ghost.scale = Vector3.ONE * (1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.02)


func fill() -> void:
	filled = true
	_ghost.visible = false
	filled_signal.emit()
