class_name Portal
extends Node3D

## Portail vers le monde suivant. Inactif tant que les gardiens ne sont pas vaincus.

signal entered

const RADIUS := 1.6

var active := false
var _disc_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _inner: MeshInstance3D
var _player: Node3D = null
var _triggered := false


func _ready() -> void:
	Build.solid_box(self, Vector3(4.2, 0.3, 1.2), Vector3(0, 0.15, 0), Palette.solid(Palette.WHITE, 0.3))
	_ring = Build.mesh(self, Build.torus_mesh(RADIUS, RADIUS + 0.22, 48, 8), Palette.solid(Palette.WHITE, 0.25, 0.2), Vector3(0, RADIUS + 0.4, 0), Vector3(90, 0, 0))
	Build.mesh(self, Build.torus_mesh(RADIUS - 0.06, RADIUS + 0.02, 48, 4), Palette.glow(Palette.CYAN, 1.8), Vector3(0, RADIUS + 0.4, 0.02), Vector3(90, 0, 0))
	Build.mesh(self, Build.torus_mesh(RADIUS + 0.2, RADIUS + 0.26, 48, 4), Palette.glow(Palette.ROSE, 1.6), Vector3(0, RADIUS + 0.4, -0.02), Vector3(90, 0, 0))
	_disc_mat = Palette.ghost(Palette.DARK, 0.5).duplicate()
	_inner = Build.mesh(self, Build.cyl_mesh(RADIUS - 0.05, RADIUS - 0.05, 0.02, 32), _disc_mat, Vector3(0, RADIUS + 0.4, 0), Vector3(90, 0, 0))


func set_player(p: Node3D) -> void:
	_player = p


func activate() -> void:
	active = true
	Sfx.play_at("portal_open", global_position + Vector3(0, 1.5, 0), 2.0)
	_disc_mat.albedo_color = Color(0.3, 0.95, 1.0, 0.7)
	var tw := create_tween().set_loops()
	tw.tween_property(_inner, "scale", Vector3(1.0, 1.0, 1.0) * 0.92, 1.2)
	tw.tween_property(_inner, "scale", Vector3.ONE, 1.2)


func _physics_process(_delta: float) -> void:
	if not active or _triggered or _player == null:
		return
	var local := to_local(_player.global_position)
	if absf(local.x) < RADIUS * 0.8 and absf(local.z) < 0.7 and local.y > -0.5 and local.y < 2.5:
		_triggered = true
		Sfx.play("portal_enter", 0.0)
		entered.emit()
