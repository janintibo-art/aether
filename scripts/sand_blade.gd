class_name SandBlade
extends Node3D

## Moulinet de sable : des bras ambrés tournent vite autour d'un moyeu, à hauteur du torse.
## Toucher un bras blesse le joueur (signal hit). Ralentir le temps (Q / bouton B) les rend faciles à passer.
## L'axe de rotation est l'axe +Y local : on peut le poser au sol ou, retourné, au plafond.

signal hit

const ARM_HEIGHT := 0.95
const ARM_WIDTH := 0.28

var arms := 3
var length := 4.2
var speed := 2.6
var color := Color(1.0, 0.55, 0.12)
var trail_color := Color(1.0, 0.7, 0.35, 0.8)
var player: Node3D = null
var _rotor: Node3D
var _cooldown := 0.0


func _ready() -> void:
	var dark := Palette.solid(Color(0.08, 0.05, 0.04), 0.35, 0.4)
	var amber := Palette.glow(color, 1.6)
	Build.mesh(self, Build.cyl_mesh(0.28, 0.42, ARM_HEIGHT + 0.25, 10), dark, Vector3(0, (ARM_HEIGHT + 0.25) * 0.5, 0))
	Build.mesh(self, Build.torus_mesh(0.4, 0.5, 24, 4), amber, Vector3(0, 0.04, 0))
	# Disque d'alerte ambré au sol : zone balayée
	var zone := Build.mesh(self, Build.cyl_mesh(length + 0.2, length + 0.2, 0.02, 48), Palette.ghost(color, 0.1), Vector3(0, 0.03, 0))
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.mesh(self, Build.torus_mesh(length + 0.1, length + 0.25, 64, 4), Palette.glow(color, 1.4), Vector3(0, 0.03, 0))
	Sfx.loop_on(self, "spinner", -4.0, 3.5)
	_rotor = Node3D.new()
	_rotor.position = Vector3(0, ARM_HEIGHT, 0)
	add_child(_rotor)
	for i in range(arms):
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / arms
		_rotor.add_child(arm)
		Build.mesh(arm, Build.box_mesh(Vector3(ARM_WIDTH, 0.1, length - 0.3)), dark, Vector3(0, 0, -(length - 0.3) * 0.5 - 0.3))
		Build.mesh(arm, Build.box_mesh(Vector3(0.06, 0.12, length - 0.3)), amber, Vector3(ARM_WIDTH * 0.5, 0, -(length - 0.3) * 0.5 - 0.3))
		Build.mesh(arm, Build.box_mesh(Vector3(0.06, 0.12, length - 0.3)), amber, Vector3(-ARM_WIDTH * 0.5, 0, -(length - 0.3) * 0.5 - 0.3))
		Build.mesh(arm, Build.octahedron(0.16, 0.5), amber, Vector3(0, 0, -length), Vector3(90, 0, 0))
	# Traînée de sable sur la pointe des bras
	var trail := Build.motes(_rotor, Vector3.ZERO, Vector3(length, 0.1, length), trail_color, 60, 0.06, Vector3.ZERO, 1.5)
	trail.local_coords = false


func _physics_process(delta: float) -> void:
	_rotor.rotate_y(speed * delta)
	_cooldown = maxf(_cooldown - delta / maxf(Engine.time_scale, 0.01), 0.0)
	if player == null or _cooldown > 0.0:
		return
	var up: Vector3 = player.get("up_dir")
	var body := player.global_position + up * 0.9
	var local := _rotor.to_local(body)
	if absf(local.y) > 0.9:
		return
	var flat := Vector2(local.x, local.z)
	if flat.length() > length + 0.3 or flat.length() < 0.2:
		return
	for i in range(arms):
		var a := _rotor.get_child(i) as Node3D
		var dir := Vector2(-sin(a.rotation.y), -cos(a.rotation.y))
		var along := flat.dot(dir)
		if along < 0.0:
			continue
		var side := absf(flat.x * dir.y - flat.y * dir.x)
		if side < ARM_WIDTH * 0.5 + 0.35:
			_cooldown = 1.5
			hit.emit()
			return
