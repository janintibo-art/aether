class_name LinkGate
extends Node3D

## Portail lié : ce qui entre dans un cadre ressort par le cadre jumeau.
## Le joueur passe en marchant ; les cœurs d'énergie lancés par télékinésie passent aussi.
## La sortie se fait devant le cadre jumeau (son axe -Z local).

signal crossed(body: Node3D)

const HALF_WIDTH := 1.0
const HEIGHT := 2.6
const COOLDOWN := 1.0

var linked: LinkGate = null
var active := false
var player: Node3D = null
var accent := Palette.PEACH
var _disc_mat: StandardMaterial3D
var _disc: MeshInstance3D
var _cooldown_until := 0.0
var _last_side: Dictionary = {}


func _ready() -> void:
	var frame := Palette.polished(Color(0.55, 0.58, 0.64), 0.3, 0.4)
	Build.solid_box(self, Vector3(0.3, HEIGHT + 0.3, 0.4), Vector3(-HALF_WIDTH - 0.15, (HEIGHT + 0.3) * 0.5, 0), frame)
	Build.solid_box(self, Vector3(0.3, HEIGHT + 0.3, 0.4), Vector3(HALF_WIDTH + 0.15, (HEIGHT + 0.3) * 0.5, 0), frame)
	Build.solid_box(self, Vector3(HALF_WIDTH * 2.0 + 0.6, 0.3, 0.4), Vector3(0, HEIGHT + 0.15, 0), frame)
	for side in [-1.0, 1.0]:
		Build.mesh(self, Build.box_mesh(Vector3(0.05, HEIGHT, 0.42)), Palette.glow(accent, 1.8), Vector3(side * (HALF_WIDTH + 0.02), HEIGHT * 0.5, 0))
	Build.mesh(self, Build.box_mesh(Vector3(HALF_WIDTH * 2.0, 0.05, 0.42)), Palette.glow(accent, 1.8), Vector3(0, HEIGHT - 0.02, 0))
	_disc_mat = Palette.ghost(Palette.DARK, 0.35).duplicate()
	_disc = Build.mesh(self, Build.box_mesh(Vector3(HALF_WIDTH * 2.0, HEIGHT, 0.02)), _disc_mat, Vector3(0, HEIGHT * 0.5, 0))
	set_active(active)


func set_active(value: bool) -> void:
	active = value
	if _disc_mat == null:
		return
	if active:
		_disc_mat.albedo_color = Color(accent.r, accent.g, accent.b, 0.55)
	else:
		_disc_mat.albedo_color = Color(0.1, 0.11, 0.15, 0.35)


## Position de sortie : devant le cadre (sens -Z) ou derrière (sens +Z).
func exit_point(forward: bool = true) -> Vector3:
	var dir := -global_transform.basis.z if forward else global_transform.basis.z
	return global_position + dir * 1.3 + Vector3(0, 0.05, 0)


func receive_cooldown() -> void:
	_cooldown_until = Time.get_ticks_msec() / 1000.0 + COOLDOWN
	_last_side.clear()


func _physics_process(_delta: float) -> void:
	if not active or linked == null or not linked.active:
		return
	if Time.get_ticks_msec() / 1000.0 < _cooldown_until:
		return
	var candidates: Array[Node3D] = []
	if player != null:
		candidates.append(player)
	for c in get_tree().get_nodes_in_group("aether_cube"):
		var cube := c as AetherCube
		if cube != null and not cube.placed:
			candidates.append(cube)
	for body in candidates:
		var local := to_local(body.global_position + (Vector3(0, 0.9, 0) if body == player else Vector3.ZERO))
		var id := body.get_instance_id()
		var inside := absf(local.x) < HALF_WIDTH and local.y > 0.0 and local.y < HEIGHT and absf(local.z) < 1.5
		var side := signf(local.z)
		if inside and _last_side.has(id) and _last_side[id] != side and side != 0.0:
			_last_side.erase(id)
			_send(body, side < 0.0)
			return
		if inside:
			_last_side[id] = side
		else:
			_last_side.erase(id)


func _send(body: Node3D, forward: bool) -> void:
	linked.receive_cooldown()
	receive_cooldown()
	var yaw_delta := linked.global_rotation.y - global_rotation.y
	crossed.emit(body)
	if body == player:
		Sfx.play("warp", -2.0)
	else:
		Sfx.play_at("warp", linked.exit_point(forward), -4.0)
	if body == player and player.has_method("warp"):
		player.call("warp", linked.exit_point(forward), yaw_delta)
	elif body is RigidBody3D:
		var rb := body as RigidBody3D
		rb.global_position = linked.exit_point(forward) + Vector3(0, 0.8, 0)
		rb.linear_velocity = rb.linear_velocity.rotated(Vector3.UP, yaw_delta)
