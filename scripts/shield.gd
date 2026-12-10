class_name EnergyShield
extends Node3D

## Bouclier énergétique (main gauche) : bloque et renvoie les projectiles.

const RADIUS := 0.32

var active := false
var _disc: MeshInstance3D
var _rim: MeshInstance3D


func _ready() -> void:
	add_to_group("shield")
	_disc = Build.mesh(self, Build.cyl_mesh(RADIUS, RADIUS, 0.01, 24), Palette.ghost(Palette.CYAN, 0.3), Vector3(0, 0.0, -0.12), Vector3(90, 0, 0))
	_rim = Build.mesh(self, Build.torus_mesh(RADIUS - 0.015, RADIUS + 0.01, 32, 4), Palette.glow(Palette.CYAN, 1.5), Vector3(0, 0.0, -0.12), Vector3(90, 0, 0))
	set_active(false)


func set_active(value: bool) -> void:
	if value != active and is_inside_tree():
		Sfx.play_at("shield_on" if value else "shield_off", global_position, -8.0)
	active = value
	_disc.visible = value
	_rim.visible = value


## Centre du bouclier, dans le monde.
func center() -> Vector3:
	return _disc.global_position


## Normale du bouclier (vers l'avant de la main).
func normal() -> Vector3:
	return -global_transform.basis.z.normalized()
