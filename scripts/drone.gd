class_name Drone
extends CharacterBody3D

## Drone gardien : il tourne autour du joueur et tire des sphères d'énergie lentes.
## Se détruit à la lame (3 coups), par un projectile renvoyé, ou projeté par télékinésie.

signal destroyed

const ORBIT_RADIUS := 4.5
const SPEED := 2.6
const FIRE_INTERVAL := 3.6
const WARN_TIME := 0.7

var target: Node3D = null
var eye_color := Palette.ROSE
var fire_interval := FIRE_INTERVAL
var awake := false
var health := 3
var _fire_timer := 2.5
var _orbit_angle := 0.0
var _stunned := 0.0
var _held := false
var _eye_mat: StandardMaterial3D
var _body: Node3D
var _dead := false


func _init() -> void:
	collision_layer = Build.LAYER_ENEMY
	collision_mask = Build.LAYER_WORLD
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_to_group("enemy")


func _ready() -> void:
	_orbit_angle = randf() * TAU
	Sfx.loop_on(self, "drone_hum", -12.0, 2.0)
	_body = Node3D.new()
	add_child(_body)
	var shell := Build.mesh(_body, Build.sphere_mesh(0.32, 16, 8), Palette.solid(Palette.WHITE, 0.25, 0.2), Vector3.ZERO)
	shell.scale = Vector3(1.0, 0.6, 1.25)
	Build.mesh(_body, Build.box_mesh(Vector3(0.9, 0.04, 0.22)), Palette.solid(Palette.DARK, 0.4, 0.4), Vector3(0, 0, 0.05))
	_eye_mat = Palette.unique_glow(eye_color, 1.4)
	Build.mesh(_body, Build.torus_mesh(0.07, 0.11, 16, 4), _eye_mat, Vector3(0, 0, -0.38), Vector3(90, 0, 0))
	Build.mesh(_body, Build.sphere_mesh(0.06, 8, 4), _eye_mat, Vector3(0, 0, -0.37))
	for side in [-1.0, 1.0]:
		Build.mesh(_body, Build.cyl_mesh(0.09, 0.12, 0.05, 10), Palette.glow(Palette.CYAN, 1.3), Vector3(side * 0.45, -0.03, 0.05))
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.38
	cs.shape = shape
	add_child(cs)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_body.position.y = sin(Time.get_ticks_msec() * 0.003) * 0.06

	if _held:
		move_and_slide()
		return

	if _stunned > 0.0:
		_stunned -= delta
		velocity = velocity.lerp(Vector3.ZERO, delta * 2.0)
		velocity.y -= 2.0 * delta
		move_and_slide()
		if get_slide_collision_count() > 0 and velocity.length() > 5.0:
			_take_damage(1)
		return

	if not awake or not is_instance_valid(target):
		velocity = velocity.lerp(Vector3.ZERO, delta * 2.0)
		move_and_slide()
		return

	var head := target.global_position
	_orbit_angle += delta * 0.35
	# Le rayon d'orbite varie : le drone plonge régulièrement à portée de lame.
	var radius := lerpf(1.3, ORBIT_RADIUS, 0.5 + 0.5 * sin(_orbit_angle * 1.3))
	var goal := head + Vector3(cos(_orbit_angle), 0.0, sin(_orbit_angle)) * radius + Vector3(0, 0.4, 0)
	var desired := (goal - global_position)
	if desired.length() > 0.1:
		desired = desired.normalized() * minf(SPEED, desired.length() * 1.5)
	velocity = velocity.lerp(desired, delta * 2.0)
	move_and_slide()

	var to_head := head - global_position
	if to_head.length() > 0.2:
		look_at(head, Vector3.UP)

	_fire_timer -= delta
	var warn := _fire_timer < WARN_TIME
	_eye_mat.albedo_color = (eye_color * (3.0 if warn else 1.4))
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval + randf() * 1.2
		_fire(head)


func _fire(at: Vector3) -> void:
	var p := EnergyOrb.new()
	p.color = eye_color
	get_tree().current_scene.add_child(p)
	var from := global_position - global_transform.basis.z * 0.5
	p.launch(from, (at - from).normalized(), self)


func blade_hit(_speed: float) -> void:
	_take_damage(1)
	if is_instance_valid(target):
		velocity += (global_position - target.global_position).normalized() * 3.0


func orb_hit() -> void:
	_take_damage(2)


func tk_hold(vel: Vector3) -> void:
	_held = true
	velocity = vel


func tk_release(vel: Vector3) -> void:
	_held = false
	velocity = vel
	_stunned = 2.0


func _take_damage(amount: int) -> void:
	if _dead:
		return
	health -= amount
	_stunned = maxf(_stunned, 0.4)
	_eye_mat.albedo_color = Color(3, 3, 3)
	if health <= 0:
		_die()


func _die() -> void:
	_dead = true
	Sfx.play_at("explosion", global_position, 0.0)
	collision_layer = 0
	destroyed.emit()
	var flash := Build.mesh(get_parent(), Build.sphere_mesh(0.5, 12, 6), Palette.ghost(Palette.CYAN, 0.6), global_position)
	var tw := flash.create_tween()
	tw.tween_property(flash, "scale", Vector3.ONE * 3.0, 0.35)
	tw.tween_callback(flash.queue_free)
	queue_free()
