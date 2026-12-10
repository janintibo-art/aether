class_name AetherPlayer
extends CharacterBody3D

## Joueur d'AETHER : VR (OpenXR, Quest 3 / PC VR) ou PC classique (clavier + souris).
##
## VR — main gauche : stick = déplacement, gâchette = télékinésie, poignée = bouclier,
##      X = assis/debout, Y = rotation crans/fluide, clic stick = déplacement continu/téléportation,
##      Menu = aide.
## VR — main droite : lame énergétique, stick gauche/droite = rotation, stick vers l'avant = téléportation,
##      B = ralentir le temps, clic stick = vignettage.
## PC — ZQSD/WASD, souris, clic gauche = lame, clic droit = télékinésie, E = bouclier,
##      A = ralentir le temps, Espace = saut, H = aide, Échap = libérer la souris.

const WALK_SPEED := 2.6
const SNAP_ANGLE := 45.0
const SMOOTH_TURN_SPEED := 110.0
const MOUSE_SENSITIVITY := 0.0025
const STAND_HEIGHT := 1.65
const SEATED_OFFSET := 0.45

var xr_mode := false
var origin: XROrigin3D
var xr_camera: XRCamera3D
var desktop_camera: Camera3D
var left_ctrl: XRController3D
var right_ctrl: XRController3D
var left_rig: Node3D
var right_rig: Node3D
var telekinesis: Telekinesis
var blade: EnergyBlade
var shield: EnergyShield
var hud: Hud

var spawn_point := Vector3.ZERO
var spawn_up := Vector3.UP
var _pitch := 0.0
var _snap_ready := true
var _prev: Dictionary = {}
var _teleport_aiming := false
var _teleport_valid := false
var _teleport_target := Vector3.ZERO
var _teleport_dots: Array[MeshInstance3D] = []
var _teleport_marker: MeshInstance3D
var _swinging := false
var _rig_rest := Transform3D.IDENTITY
## Direction « haut » du joueur : elle change avec les plaques de gravité.
var up_dir := Vector3.UP
var _gravity_busy := false
## Menus : pointeur (rayon main droite en VR, souris sur PC).
signal menu_pressed
var menu_mode := false
var _laser: MeshInstance3D
var _laser_dot: MeshInstance3D
var _pc_click := false
var _trigger_was := false


func setup(use_xr: bool) -> void:
	xr_mode = use_xr
	collision_layer = Build.LAYER_PLAYER
	collision_mask = Build.LAYER_WORLD | Build.LAYER_MOVABLE
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 0.3

	var cs := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.5
	cs.shape = capsule
	cs.position = Vector3(0, 0.75, 0)
	add_child(cs)

	origin = XROrigin3D.new()
	origin.name = "XROrigin3D"
	add_child(origin)

	xr_camera = XRCamera3D.new()
	xr_camera.name = "XRCamera3D"
	xr_camera.near = 0.05
	xr_camera.far = 900.0
	origin.add_child(xr_camera)

	left_ctrl = XRController3D.new()
	left_ctrl.name = "LeftHand"
	left_ctrl.tracker = &"left_hand"
	left_ctrl.pose = &"aim"
	origin.add_child(left_ctrl)

	right_ctrl = XRController3D.new()
	right_ctrl.name = "RightHand"
	right_ctrl.tracker = &"right_hand"
	right_ctrl.pose = &"aim"
	origin.add_child(right_ctrl)

	left_rig = _make_hand(true)
	right_rig = _make_hand(false)

	telekinesis = Telekinesis.new()
	left_rig.add_child(telekinesis)
	shield = EnergyShield.new()
	left_rig.add_child(shield)
	blade = EnergyBlade.new()
	right_rig.add_child(blade)

	telekinesis.haptic.connect(_on_left_haptic)
	blade.haptic.connect(_on_right_haptic)

	hud = Hud.new()

	if xr_mode:
		xr_camera.current = true
		left_ctrl.add_child(left_rig)
		right_ctrl.add_child(right_rig)
		xr_camera.add_child(hud)
	else:
		desktop_camera = Camera3D.new()
		desktop_camera.name = "DesktopCamera"
		desktop_camera.position = Vector3(0, STAND_HEIGHT, 0)
		desktop_camera.near = 0.05
		desktop_camera.far = 900.0
		desktop_camera.fov = 75.0
		origin.add_child(desktop_camera)
		desktop_camera.current = true
		desktop_camera.add_child(left_rig)
		desktop_camera.add_child(right_rig)
		left_rig.position = Vector3(-0.24, -0.22, -0.42)
		_rig_rest = Transform3D(Basis.from_euler(Vector3(deg_to_rad(10.0), deg_to_rad(-12.0), deg_to_rad(-15.0))), Vector3(0.26, -0.26, -0.38))
		right_rig.transform = _rig_rest
		desktop_camera.add_child(hud)

	_build_teleport_visuals()
	_build_laser()
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in [telekinesis, shield, blade]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	Game.settings_changed.connect(_apply_settings)
	Game.player_hit.connect(_on_player_hit)
	_apply_settings()


func get_head() -> Node3D:
	return xr_camera if xr_mode else desktop_camera


func respawn(at: Vector3, up: Vector3 = Vector3.UP) -> void:
	spawn_point = at
	spawn_up = up
	global_position = at
	velocity = Vector3.ZERO
	up_dir = up
	up_direction = up
	rotation = Vector3.ZERO
	if not up.is_equal_approx(Vector3.UP):
		# Point de reprise sur un mur ou au plafond : on oriente le corps selon « up ».
		# Sur un mur, on regarde vers le haut du mur ; au plafond, vers -Z.
		var fwd := Vector3.UP if absf(up.y) < 0.5 else Vector3.FORWARD
		fwd = (fwd - up * fwd.dot(up)).normalized()
		global_basis = Basis(fwd.cross(up).normalized(), up, -fwd)
	if xr_mode:
		origin.position = Vector3(0.0, SEATED_OFFSET if Game.seated else 0.0, 0.0)
		XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


## Téléportation par un portail lié : déplace le joueur (et l'objet tenu) et le tourne.
func warp(to: Vector3, yaw_delta: float) -> void:
	var carried: Node3D = telekinesis.held
	var carried_offset := Vector3.ZERO
	if carried != null and is_instance_valid(carried):
		carried_offset = carried.global_position - global_position
	rotate(up_dir, yaw_delta)
	global_position = to
	velocity = Vector3.ZERO
	spawn_point = to
	if carried != null and is_instance_valid(carried):
		carried.global_position = to + carried_offset.rotated(Vector3.UP, yaw_delta) + Vector3(0, 0.2, 0)


## Change la gravité du joueur. Un court fondu au noir masque la bascule (confort VR) :
## aucune rotation n'est imposée pendant que l'image est visible.
func change_gravity(new_up: Vector3) -> void:
	new_up = new_up.normalized()
	if _gravity_busy or new_up.is_equal_approx(up_dir):
		return
	_gravity_busy = true
	hud.blackout(0.18, 0.35)
	get_tree().create_timer(0.18, true, false, true).timeout.connect(_apply_gravity.bind(new_up))


func _apply_gravity(new_up: Vector3) -> void:
	var fwd := -get_head().global_transform.basis.z
	fwd = fwd - new_up * fwd.dot(new_up)
	if fwd.length() < 0.1:
		fwd = up_dir - new_up * up_dir.dot(new_up)
	if fwd.length() < 0.1:
		fwd = new_up.cross(Vector3.RIGHT)
	fwd = fwd.normalized()
	var right := fwd.cross(new_up).normalized()
	# Bascule autour du centre du corps : on ne rentre pas dans le mur d'arrivée.
	var center := global_position + up_dir * 0.75
	global_basis = Basis(right, new_up, -fwd)
	if not xr_mode:
		_pitch = 0.0
		desktop_camera.rotation.x = 0.0
	global_position = center - new_up * 0.75
	up_dir = new_up
	up_direction = new_up
	velocity = Vector3.ZERO
	_gravity_busy = false
	Game.gravity_changed.emit(new_up)


# ---------------------------------------------------------------- Mains

func _make_hand(left: bool) -> Node3D:
	var rig := Node3D.new()
	rig.name = "LeftRig" if left else "RightRig"
	var white := Palette.solid(Palette.WHITE, 0.3, 0.1)
	var palm := Build.mesh(rig, Build.box_mesh(Vector3(0.08, 0.035, 0.1)), white, Vector3(0, -0.01, 0.06))
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Build.mesh(rig, Build.cyl_mesh(0.032, 0.038, 0.1, 12), Palette.solid(Palette.STONE, 0.4, 0.2), Vector3(0, -0.01, 0.15), Vector3(90, 0, 0))
	Build.mesh(rig, Build.torus_mesh(0.034, 0.046, 16, 4), Palette.glow(Palette.CYAN, 1.1), Vector3(0, -0.01, 0.12), Vector3(90, 0, 0))
	if left:
		# Émetteur d'Aether sur l'avant-bras gauche
		Build.mesh(rig, Build.octahedron(0.022, 0.03), Palette.glow(Palette.CYAN, 1.3), Vector3(0, 0.025, 0.08))
	return rig


# ---------------------------------------------------------------- Boucle

func _physics_process(delta: float) -> void:
	var paused := get_tree().paused
	hud.set_menu(menu_mode or paused, menu_mode and not paused)
	if menu_mode or paused:
		_menu_pointer()
	else:
		_laser.visible = false
		_laser_dot.visible = false
	if paused:
		if xr_mode and _just(left_ctrl, "menu_button"):
			menu_pressed.emit()
		return
	var real_delta := delta / maxf(Engine.time_scale, 0.01)
	if xr_mode:
		_follow_head()
		_xr_input(real_delta)
	else:
		_desktop_input(real_delta)

	var v_up := velocity.dot(up_dir)
	if not is_on_floor():
		v_up -= 9.8 * real_delta
	elif v_up < 0.0:
		v_up = 0.0
	velocity = (velocity - up_dir * velocity.dot(up_dir)) + up_dir * v_up
	var saved := velocity
	velocity = velocity / maxf(Engine.time_scale, 0.01)
	move_and_slide()
	velocity = saved
	if is_on_floor():
		velocity -= up_dir * minf(velocity.dot(up_dir), 0.0)

	if global_position.y < -35.0:
		Game.say("Tu as chuté dans le vide… L'Aether te ramène.", 3.0)
		respawn(spawn_point, spawn_up)
	elif global_position.y > 60.0:
		Game.say("Tu es tombé dans le ciel… L'Aether te ramène.", 3.0)
		respawn(spawn_point, spawn_up)


## Garde le corps physique sous la tête du joueur (VR à l'échelle de la pièce).
func _follow_head() -> void:
	var offset := xr_camera.global_position - global_position
	offset -= up_dir * offset.dot(up_dir)
	if offset.length() < 0.05:
		return
	var before := global_position
	move_and_collide(offset)
	var moved := global_position - before
	origin.global_position -= moved


func _xr_input(delta: float) -> void:
	var stick_l := left_ctrl.get_vector2("primary")
	var stick_r := right_ctrl.get_vector2("primary")

	# Déplacement continu (relatif au regard)
	var comfort := 0.0
	var move := Vector3.ZERO
	if Game.continuous_move and stick_l.length() > 0.15:
		var basis := xr_camera.global_transform.basis
		var fwd := _flat(-basis.z)
		var right := _flat(basis.x)
		move = (fwd * stick_l.y + right * stick_l.x) * WALK_SPEED
		comfort = clampf(stick_l.length(), 0.0, 1.0)
	_set_planar_velocity(move)

	# Rotation
	if Game.smooth_turn:
		if absf(stick_r.x) > 0.2 and not _teleport_aiming:
			_turn(-stick_r.x * deg_to_rad(SMOOTH_TURN_SPEED) * delta)
			comfort = maxf(comfort, absf(stick_r.x))
	else:
		if absf(stick_r.x) > 0.7 and _snap_ready and not _teleport_aiming:
			_turn(-signf(stick_r.x) * deg_to_rad(SNAP_ANGLE))
			_snap_ready = false
		elif absf(stick_r.x) < 0.3:
			_snap_ready = true
	hud.set_comfort(comfort)

	# Téléportation : stick droit vers l'avant, relâcher pour sauter
	if stick_r.y > 0.6:
		_aim_teleport()
	elif _teleport_aiming and stick_r.y < 0.3:
		_finish_teleport()

	# Pouvoirs
	telekinesis.update_power(left_ctrl.get_float("trigger") > 0.5, delta)
	shield.set_active(left_ctrl.get_float("grip") > 0.5)

	# Boutons
	if _just(left_ctrl, "ax_button"):
		Game.toggle_setting("seated")
	if _just(left_ctrl, "by_button"):
		Game.toggle_setting("turn")
	if _just(left_ctrl, "primary_click"):
		Game.toggle_setting("move")
	if _just(right_ctrl, "primary_click"):
		Game.toggle_setting("vignette")
	if _just(right_ctrl, "by_button"):
		Game.try_slow_time()
	if _just(left_ctrl, "menu_button"):
		if menu_mode:
			show_help()
		else:
			menu_pressed.emit()


func _just(ctrl: XRController3D, button: String) -> bool:
	var key := String(ctrl.name) + button
	var now := ctrl.is_button_pressed(button)
	var before: bool = _prev.get(key, false)
	_prev[key] = now
	return now and not before


func _turn(angle: float) -> void:
	var head_before := xr_camera.global_position
	rotate(up_dir, angle)
	var head_after := xr_camera.global_position
	global_position += _flat_raw(head_before - head_after)


## Vecteur projeté sur le plan du sol courant (perpendiculaire à up_dir), normalisé.
func _flat(v: Vector3) -> Vector3:
	var f := v - up_dir * v.dot(up_dir)
	return f.normalized() if f.length() > 0.0001 else Vector3.ZERO


func _flat_raw(v: Vector3) -> Vector3:
	return v - up_dir * v.dot(up_dir)


func _set_planar_velocity(move: Vector3) -> void:
	velocity = up_dir * velocity.dot(up_dir) + _flat_raw(move)


# ---------------------------------------------------------------- Téléportation

func _build_teleport_visuals() -> void:
	var dot_mat := Palette.glow(Palette.CYAN, 1.6)
	var dot_mesh := Build.sphere_mesh(0.025, 6, 3)
	for i in range(16):
		var d := MeshInstance3D.new()
		d.mesh = dot_mesh
		d.material_override = dot_mat
		d.top_level = true
		d.visible = false
		add_child(d)
		_teleport_dots.append(d)
	_teleport_marker = MeshInstance3D.new()
	_teleport_marker.mesh = Build.torus_mesh(0.3, 0.38, 32, 4)
	_teleport_marker.material_override = Palette.glow(Palette.CYAN, 1.8)
	_teleport_marker.top_level = true
	_teleport_marker.visible = false
	add_child(_teleport_marker)


func _aim_teleport() -> void:
	_teleport_aiming = true
	_teleport_valid = false
	var pos := right_ctrl.global_position
	var vel := -right_ctrl.global_transform.basis.z.normalized() * 8.0
	var space := get_world_3d().direct_space_state
	var step := 0.06
	var dot_index := 0
	for i in range(48):
		var next := pos + vel * step
		vel -= up_dir * 9.8 * step
		var q := PhysicsRayQueryParameters3D.create(pos, next)
		q.collision_mask = Build.LAYER_WORLD
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit["normal"]
			if n.dot(up_dir) > 0.7:
				_teleport_valid = true
				_teleport_target = hit["position"]
			break
		if i % 3 == 0 and dot_index < _teleport_dots.size():
			_teleport_dots[dot_index].global_position = next
			_teleport_dots[dot_index].visible = true
			dot_index += 1
		pos = next
	for j in range(dot_index, _teleport_dots.size()):
		_teleport_dots[j].visible = false
	_teleport_marker.visible = _teleport_valid
	if _teleport_valid:
		_teleport_marker.global_position = _teleport_target + Vector3(0, 0.03, 0)


func _finish_teleport() -> void:
	_teleport_aiming = false
	for d in _teleport_dots:
		d.visible = false
	_teleport_marker.visible = false
	if _teleport_valid:
		var head_offset := _flat_raw(xr_camera.global_position - global_position)
		global_position = _teleport_target
		origin.global_position -= head_offset
		velocity = Vector3.ZERO


# ---------------------------------------------------------------- Mode PC

func _unhandled_input(event: InputEvent) -> void:
	if xr_mode:
		return
	if menu_mode or get_tree().paused:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_pc_click = true
		elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode in [KEY_H, KEY_F1]:
			show_help()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate(up_dir, -motion.relative.x * MOUSE_SENSITIVITY)
		_pitch = clampf(_pitch - motion.relative.y * MOUSE_SENSITIVITY, deg_to_rad(-85.0), deg_to_rad(85.0))
		desktop_camera.rotation.x = _pitch
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_swing()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).physical_keycode
		match key:
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_Q:
				Game.try_slow_time()
			KEY_H, KEY_F1:
				show_help()
			KEY_SPACE:
				if is_on_floor():
					velocity += up_dir * 4.2


func _desktop_input(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	input = input.limit_length(1.0)
	var fwd := -global_transform.basis.z
	var right := global_transform.basis.x
	var speed := WALK_SPEED * (1.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var move := (fwd * input.y + right * input.x) * speed
	_set_planar_velocity(move)

	var shielding := Input.is_physical_key_pressed(KEY_E)
	shield.set_active(shielding)
	left_rig.position = Vector3(0.08, -0.2, -0.55) if shielding else Vector3(-0.24, -0.22, -0.42)
	var aim := desktop_camera.global_position - desktop_camera.global_transform.basis.z * 12.0
	left_rig.look_at(aim, up_dir)
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	telekinesis.update_power(captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT), delta)


func _swing() -> void:
	if _swinging:
		return
	_swinging = true
	var raised := Transform3D(Basis.from_euler(Vector3(deg_to_rad(70.0), deg_to_rad(-25.0), deg_to_rad(-30.0))), Vector3(0.3, -0.1, -0.35))
	var struck := Transform3D(Basis.from_euler(Vector3(deg_to_rad(-40.0), deg_to_rad(35.0), deg_to_rad(20.0))), Vector3(-0.05, -0.3, -0.45))
	var tw := create_tween()
	tw.tween_property(right_rig, "transform", raised, 0.08)
	tw.tween_property(right_rig, "transform", struck, 0.14)
	tw.tween_property(right_rig, "transform", _rig_rest, 0.22)
	tw.tween_callback(_end_swing)


func _end_swing() -> void:
	_swinging = false


# ---------------------------------------------------------------- Divers

func _apply_settings() -> void:
	if xr_mode:
		origin.position.y = SEATED_OFFSET if Game.seated else 0.0


func _on_left_haptic(strength: float, duration: float) -> void:
	if xr_mode:
		left_ctrl.trigger_haptic_pulse("haptic", 0.0, strength, duration, 0.0)


func _on_right_haptic(strength: float, duration: float) -> void:
	if xr_mode:
		right_ctrl.trigger_haptic_pulse("haptic", 0.0, strength, duration, 0.0)


func _on_player_hit() -> void:
	_on_left_haptic(0.7, 0.2)
	_on_right_haptic(0.7, 0.2)


func show_help() -> void:
	if xr_mode:
		Game.say("Main gauche : stick = marcher · gâchette = télékinésie · poignée = bouclier · X = assis/debout · Y = rotation crans/fluide · clic stick = téléportation seule", 9.0)
		Game.say("Main droite : lame · stick gauche-droite = tourner · stick vers l'avant = téléportation · B = ralentir le temps · clic stick = vignettage", 9.0)
	else:
		Game.say("ZQSD/WASD : marcher · Souris : regarder · Clic gauche : lame · Clic droit maintenu : télékinésie · E : bouclier · A/Q : ralentir le temps · Espace : saut · Échap ou Tab : pause · F3 : images/s", 10.0)


# ---------------------------------------------------------------- Pointeur de menu

func _build_laser() -> void:
	_laser = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = 0.004
	c.height = 1.0
	c.radial_segments = 6
	_laser.mesh = c
	_laser.material_override = Palette.glow(Color(0.4, 0.95, 1.0), 2.0)
	_laser.top_level = true
	_laser.visible = false
	_laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_laser)
	_laser_dot = Build.mesh(self, Build.sphere_mesh(0.012, 8, 4), Palette.glow(Color(0.8, 1.0, 1.0), 2.5), Vector3.ZERO)
	_laser_dot.top_level = true
	_laser_dot.visible = false


func _menu_pointer() -> void:
	var head := get_head()
	var panel_near := false
	for p in get_tree().get_nodes_in_group("menu_panel"):
		if (p as Node3D).is_visible_in_tree() and (p as Node3D).global_position.distance_to(head.global_position) < 12.0:
			panel_near = true
	if not panel_near:
		_laser.visible = false
		_laser_dot.visible = false
		_pc_click = false
		return
	var from: Vector3
	var dir: Vector3
	var clicked := false
	if xr_mode:
		from = right_ctrl.global_position
		dir = -right_ctrl.global_transform.basis.z.normalized()
		var trig := right_ctrl.get_float("trigger") > 0.6
		clicked = trig and not _trigger_was
		_trigger_was = trig
	else:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var mp := get_viewport().get_mouse_position()
		from = desktop_camera.project_ray_origin(mp)
		dir = desktop_camera.project_ray_normal(mp)
		clicked = _pc_click
		_pc_click = false
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 12.0)
	q.collision_mask = MenuPanel.LAYER_UI
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end := from + dir * 3.0
	var body: Object = null
	if not hit.is_empty():
		end = hit["position"]
		body = hit["collider"]
	for p in get_tree().get_nodes_in_group("menu_panel"):
		var panel := p as MenuPanel
		if body != null and panel.is_ancestor_of(body as Node):
			panel.hover(body)
			if clicked:
				panel.click(body)
				if xr_mode:
					_on_right_haptic(0.4, 0.05)
		else:
			panel.hover(null)
	if xr_mode:
		var v := end - from
		var length := maxf(v.length(), 0.01)
		var up := Vector3.UP if absf(v.normalized().dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
		var b := Basis.looking_at(v / length, up) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		b.y = b.y * length
		_laser.global_transform = Transform3D(b, from + v * 0.5)
		_laser.visible = true
	_laser_dot.global_position = end
	_laser_dot.visible = body != null
