class_name GravityPlate
extends Node3D

## Plaque de gravité : le joueur qui s'y tient voit sa gravité basculer vers target_up.
## La plaque est posée sur une surface dont la normale est son axe +Y local.

const RADIUS := 0.9

var target_up := Vector3.UP
var player: Node3D = null
var _ring_mat: StandardMaterial3D
var _arrow: Node3D
var _cooldown := 0.0


func _ready() -> void:
	Build.mesh(self, Build.cyl_mesh(RADIUS, RADIUS + 0.1, 0.08, 24), Palette.polished(Color(0.25, 0.2, 0.4), 0.2, 0.4), Vector3(0, 0.04, 0))
	_ring_mat = Palette.unique_glow(Color(0.7, 0.4, 1.0), 1.8)
	Build.mesh(self, Build.torus_mesh(RADIUS - 0.12, RADIUS - 0.02, 32, 4), _ring_mat, Vector3(0, 0.09, 0))
	# Flèche lumineuse qui montre vers où l'on va « tomber »
	_arrow = Node3D.new()
	add_child(_arrow)
	var down_local := to_local(global_position - target_up) - Vector3.ZERO
	Build.mesh(_arrow, Build.cyl_mesh(0.0, 0.22, 0.4, 4), Palette.glow(Color(0.4, 1.0, 0.9), 1.8), Vector3(0, 0, 0))
	_arrow.position = Vector3(0, 1.2, 0)
	if down_local.length() > 0.01:
		var d := down_local.normalized()
		var up := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
		_arrow.basis = Basis.looking_at(d, up) * Basis(Vector3.RIGHT, deg_to_rad(-90.0))


func _process(delta: float) -> void:
	_arrow.position.y = 1.2 + sin(Time.get_ticks_msec() * 0.004) * 0.1
	_cooldown = maxf(_cooldown - delta, 0.0)
	if player == null or _cooldown > 0.0:
		return
	var local := to_local(player.global_position)
	if Vector2(local.x, local.z).length() < RADIUS and local.y > -0.3 and local.y < 1.0:
		var current: Vector3 = player.get("up_dir")
		if not current.is_equal_approx(target_up.normalized()):
			_cooldown = 1.5
			player.call("change_gravity", target_up)
			Game.say("La gravité bascule !", 1.5)
