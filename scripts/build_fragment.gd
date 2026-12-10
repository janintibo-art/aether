class_name BuildFragment
extends RigidBody3D

## Construction : fragment du monde qui flotte dans le vide.
## On l'attire par télékinésie ; approché d'un emplacement libre (BuildSlot), il s'y emboîte
## et devient un morceau de passage solide.

const SNAP_DISTANCE := 2.4

var size := Vector3(2.6, 0.35, 3.3)
var color := Color(0.25, 0.6, 1.0)
var placed := false
var home := Vector3.ZERO
var _held := false
var _shape: CollisionShape3D


func _init() -> void:
	collision_layer = Build.LAYER_MOVABLE
	collision_mask = Build.LAYER_WORLD | Build.LAYER_MOVABLE
	mass = 4.0
	angular_damp = 3.0
	linear_damp = 1.2
	gravity_scale = 0.0
	add_to_group("build_fragment")


func _ready() -> void:
	home = global_position
	Build.mesh(self, Build.box_mesh(size), Palette.polished(Color(0.92, 0.94, 0.98), 0.15, 0.2), Vector3.ZERO)
	var edge := Palette.glow(color, 1.8)
	for x in [-1.0, 1.0]:
		Build.mesh(self, Build.box_mesh(Vector3(0.06, size.y + 0.02, size.z)), edge, Vector3(x * size.x * 0.5, 0, 0))
	Build.mesh(self, Build.box_mesh(Vector3(size.x * 0.5, 0.02, 0.06)), edge, Vector3(0, size.y * 0.5 + 0.005, 0))
	# Dessous brisé : roche arrachée au monde
	var rock := Palette.rock("fragment", Color(0.08, 0.09, 0.13), Color(0.22, 0.25, 0.34), color, 0.8, 0.6)
	Build.mesh(self, Build.cyl_mesh(size.x * 0.55, 0.1, size.x * 0.7, 6), rock, Vector3(0, -size.y * 0.5 - size.x * 0.35, 0), Vector3(0, 30, 0))
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	_shape.shape = box
	add_child(_shape)


func _physics_process(_delta: float) -> void:
	if placed:
		return
	if not _held:
		# Lente dérive autour de sa position d'origine
		angular_velocity = Vector3(0, 0.15, 0)
	if global_position.y < -30.0:
		_return_home()
		return
	if _held:
		for slot in get_tree().get_nodes_in_group("build_slot"):
			if not slot.filled and slot.global_position.distance_to(global_position) < SNAP_DISTANCE:
				_snap(slot)
				return


func _return_home() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gravity_scale = 0.0
	global_position = home
	Game.say("Le fragment retourne flotter à sa place.", 2.5)


func _snap(slot: Node3D) -> void:
	placed = true
	_held = false
	slot.call("fill")
	Sfx.stop_loop(self, "tk_hold")
	Sfx.play_at("snap", slot.global_position, 0.0)
	freeze = true
	gravity_scale = 0.0
	collision_layer = Build.LAYER_WORLD
	var tw := create_tween()
	tw.tween_property(self, "global_transform", slot.global_transform, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	Game.say("Fragment assemblé.", 1.5)


func tk_hold(velocity: Vector3) -> void:
	if placed:
		return
	_held = true
	gravity_scale = 0.0
	linear_velocity = velocity
	angular_velocity = angular_velocity * 0.8


func tk_release(velocity: Vector3) -> void:
	_held = false
	if not placed:
		gravity_scale = 0.35
		linear_velocity = velocity


func is_held() -> bool:
	return _held
