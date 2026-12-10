class_name WorldCity
extends AetherWorld

## Monde 2 — La Cité silencieuse.
## Toits d'une métropole éteinte, au crépuscule. Nouvelle capacité : les portails liés.
## Boucle : trancher le verrou du portail, traverser vers la tour des sentinelles,
## rapporter 2 cœurs d'énergie sur les socles, vaincre les drones, prendre la sortie.

const SPAWN := Vector3(0, 0.1, 5.5)
const STEEL := Color(0.5, 0.53, 0.6)
const CONCRETE := Color(0.62, 0.64, 0.7)
const NIGHT := Color(0.06, 0.08, 0.2)

var _gate_a: LinkGate
var _gate_b: LinkGate
var _portal: Portal
var _cores_done := 0
var _drones_left := 0
var _drones_woken := false
var _sentinels: Array[Sentinel] = []

# Deuxième zone : la navette et le noyau de la Cité
const RELAY := Vector3(-42.0, 0, -10.0)
const DOCK_A := Vector3(-10.5, 0.35, 3.5)
const DOCK_B := Vector3(-32.5, 0.35, -10.0)
var _shuttle: AnimatableBody3D
var _shuttle_state := "locked"
var _shuttle_timer := 0.0
var _shuttle_tween: Tween
var _ride_drones := 0
var _conduits := 0
var _core: Sentinel
var _relay_started := false


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_plaza()
	_build_tower()
	_build_city_below()
	_build_relay()
	Game.say(get_title(), 4.0)
	Game.say("La ville est muette. Les machines veillent encore.", 5.0)
	Game.say("Le portail de droite est verrouillé par une membrane : tranche-la avec la lame.", 7.0)


func get_spawn() -> Vector3:
	return SPAWN


func get_title() -> String:
	return "Monde 2 — La Cité silencieuse"


# ---------------------------------------------------------------- Ambiance

func _build_environment() -> void:
	var mobile := OS.has_feature("android")

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.08, 0.24)
	sky_mat.sky_horizon_color = Color(1.0, 0.5, 0.28)
	sky_mat.sky_curve = 0.18
	sky_mat.ground_horizon_color = Color(0.85, 0.42, 0.3)
	sky_mat.ground_bottom_color = Color(0.05, 0.06, 0.12)
	sky_mat.sun_angle_max = 12.0
	sky_mat.sun_curve = 0.05
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.ambient_light_color = Color(0.55, 0.62, 0.85)
	env.ambient_light_sky_contribution = 0.5
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.34, 0.5)
	env.fog_density = 0.007
	env.fog_sky_affect = 0.0
	env.glow_enabled = not mobile
	env.glow_intensity = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.1

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.62, 0.38)
	sun.light_energy = 1.3
	sun.rotation_degrees = Vector3(-10, -70, 0)
	sun.shadow_enabled = not mobile
	sun.shadow_opacity = 0.8
	sun.directional_shadow_max_distance = 50.0
	add_child(sun)

	# Lune froide et anneau de débris dans le ciel nocturne
	Build.mesh(self, Build.sphere_mesh(16.0, 24, 12), Palette.glow(Color(0.75, 0.82, 1.0), 1.0), Vector3(-160, 170, 260))
	var ring := Build.mesh(self, Build.torus_mesh(300.0, 304.0, 120, 4), Palette.ghost(Color(0.65, 0.72, 0.95), 0.25), Vector3(0, 160, 0), Vector3(14, 0, 8))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- Toit d'arrivée

func _roof(center: Vector3, size: Vector2, height: float) -> Node3D:
	var root := Node3D.new()
	root.position = center
	add_child(root)
	Build.solid_box(root, Vector3(size.x, 0.4, size.y), Vector3(0, -0.2, 0), Palette.polished(CONCRETE, 0.25, 0.25))
	Build.mesh(root, Build.box_mesh(Vector3(size.x - 0.6, height, size.y - 0.6)), Palette.windows("roof", Color(0.32, 0.35, 0.44), 0.35), Vector3(0, -0.4 - height * 0.5, 0))
	# Rebord et liserés
	for side in [-1.0, 1.0]:
		Build.solid_box(root, Vector3(size.x, 0.5, 0.3), Vector3(0, 0.25, side * (size.y * 0.5 - 0.15)), Palette.solid(STEEL, 0.5, 0.3))
		Build.solid_box(root, Vector3(0.3, 0.5, size.y), Vector3(side * (size.x * 0.5 - 0.15), 0.25, 0), Palette.solid(STEEL, 0.5, 0.3))
		Build.mesh(root, Build.box_mesh(Vector3(size.x, 0.04, 0.32)), Palette.glow(Palette.CYAN, 1.6), Vector3(0, 0.52, side * (size.y * 0.5 - 0.15)))
		Build.mesh(root, Build.box_mesh(Vector3(0.32, 0.04, size.y)), Palette.glow(Palette.CYAN, 1.6), Vector3(side * (size.x * 0.5 - 0.15), 0.52, 0))
	return root


func _build_plaza() -> void:
	var roof := _roof(Vector3.ZERO, Vector2(18, 18), 60.0)
	# Lignes au sol
	Build.mesh(roof, Build.box_mesh(Vector3(0.08, 0.02, 16.0)), Palette.glow(Palette.PEACH, 1.6), Vector3(0, 0.01, 0))
	Build.mesh(roof, Build.box_mesh(Vector3(10.0, 0.02, 0.08)), Palette.glow(Palette.PEACH, 1.6), Vector3(0, 0.01, 0))
	Build.mesh(roof, Build.torus_mesh(3.0, 3.1, 40, 4), Palette.glow(Palette.CYAN, 1.4), Vector3(0, 0.02, -3.5))
	# Mobilier : bouches d'aération, antenne
	Build.solid_box(roof, Vector3(1.6, 1.2, 1.6), Vector3(-6.5, 0.6, 6.0), Palette.solid(STEEL, 0.5, 0.4))
	Build.solid_box(roof, Vector3(1.2, 0.9, 2.4), Vector3(-6.8, 0.45, -1.0), Palette.solid(STEEL, 0.5, 0.4))
	Build.solid_cylinder(roof, 0.12, 9.0, Vector3(-7.2, 4.5, -7.2), Palette.solid(Palette.DARK, 0.4, 0.6), 6)
	Build.mesh(roof, Build.sphere_mesh(0.22, 8, 4), Palette.glow(Color(1.0, 0.25, 0.2), 2.0), Vector3(-7.2, 9.1, -7.2))
	# Arbre rouge survivant dans un bac
	Build.solid_box(roof, Vector3(2.2, 0.5, 2.2), Vector3(6.2, 0.25, 6.2), Palette.solid(CONCRETE, 0.6))
	Build.tree(roof, Vector3(6.2, 0.5, 6.2), 0.8)

	# Portail d'arrivée (éteint, décoratif)
	var arrival := LinkGate.new()
	arrival.position = Vector3(0, 0, 8.2)
	arrival.accent = Palette.CYAN
	roof.add_child(arrival)

	# Socles des cœurs et sortie
	for x in [-3.5, 3.5]:
		var ped := Pedestal.new()
		ped.accent = Palette.PEACH
		ped.active_color = Palette.CYAN
		ped.position = Vector3(x, 0, -3.5)
		roof.add_child(ped)
		ped.activated.connect(_on_core_placed)

	# Portail lié A, verrouillé par une membrane
	_gate_a = LinkGate.new()
	_gate_a.position = Vector3(5.0, 0, 0)
	_gate_a.rotation_degrees = Vector3(0, -90, 0)
	_gate_a.player = player
	roof.add_child(_gate_a)
	var lock := AetherBarrier.new()
	lock.position = Vector3(4.55, 1.3, 0)
	roof.add_child(lock)
	lock.setup(Vector3(0.06, 2.6, 2.0))
	lock.cut.connect(_on_lock_cut)


# ---------------------------------------------------------------- Tour des sentinelles

func _build_tower() -> void:
	var roof := _roof(Vector3(40.0, 8.0, -6.0), Vector2(16, 16), 70.0)

	_gate_b = LinkGate.new()
	_gate_b.position = Vector3(-5.5, 0, 0)
	_gate_b.rotation_degrees = Vector3(0, -90, 0)
	_gate_b.player = player
	roof.add_child(_gate_b)
	_gate_a.linked = _gate_b
	_gate_b.linked = _gate_a

	# Murets pour se mettre à couvert
	Build.solid_box(roof, Vector3(0.4, 1.2, 3.0), Vector3(-1.5, 0.6, -3.0), Palette.solid(STEEL, 0.5, 0.3))
	Build.solid_box(roof, Vector3(0.4, 1.2, 3.0), Vector3(-1.5, 0.6, 3.0), Palette.solid(STEEL, 0.5, 0.3))
	Build.solid_box(roof, Vector3(3.0, 1.2, 0.4), Vector3(2.5, 0.6, 0.0), Palette.solid(STEEL, 0.5, 0.3))

	# Cœurs d'énergie dans leurs niches
	for z in [-5.0, 5.0]:
		Build.solid_box(roof, Vector3(1.6, 0.3, 1.6), Vector3(5.5, 0.15, z), Palette.solid(Palette.DARK, 0.4, 0.5))
		Build.mesh(roof, Build.torus_mesh(0.6, 0.7, 24, 4), Palette.glow(Palette.PEACH, 1.6), Vector3(5.5, 0.31, z))
		var core := AetherCube.new()
		core.tint = Palette.PEACH
		core.placed_color = Palette.CYAN
		core.position = Vector3(5.5, 0.8, z)
		roof.add_child(core)

	# Sentinelles
	for spot in [Vector3(6.2, 0, 0.0), Vector3(1.0, 0, -6.5)]:
		var s := Sentinel.new()
		s.position = spot
		s.target = player.call("get_head") as Node3D
		roof.add_child(s)
		_sentinels.append(s)
		s.destroyed.connect(_on_sentinel_destroyed)

	# Grande antenne
	Build.solid_cylinder(roof, 0.2, 14.0, Vector3(6.5, 7.0, 6.5), Palette.solid(Palette.DARK, 0.4, 0.6), 6)
	Build.mesh(roof, Build.sphere_mesh(0.3, 8, 4), Palette.glow(Color(1.0, 0.25, 0.2), 2.0), Vector3(6.5, 14.2, 6.5))


# ---------------------------------------------------------------- Ville en contrebas

func _build_city_below() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1999
	var count := 170
	var towers := MultiMesh.new()
	towers.transform_format = MultiMesh.TRANSFORM_3D
	towers.mesh = Build.box_mesh(Vector3.ONE)
	towers.instance_count = count
	for i in range(count):
		var a := rng.randf() * TAU
		var d := rng.randf_range(24.0, 230.0)
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		if Vector2(pos.x, pos.z).distance_to(Vector2(20, -3)) < 30.0:
			pos += Vector3(cos(a), 0, sin(a)) * 30.0
		var width := rng.randf_range(6.0, 16.0)
		var depth := rng.randf_range(6.0, 16.0)
		var top := rng.randf_range(-45.0, -3.0) + d * 0.07
		var bottom := -120.0
		var h := top - bottom
		var yaw := rng.randf_range(-0.2, 0.2)
		var basis := Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(width, h, depth))
		towers.set_instance_transform(i, Transform3D(basis, pos + Vector3(0, bottom + h * 0.5, 0)))
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = towers
	tmi.material_override = Palette.windows("city", Color(0.19, 0.22, 0.32), 0.28)
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tmi)
	# Poussière orange en suspension
	Build.motes(self, Vector3(20, 4.0, -3.0), Vector3(30.0, 6.0, 15.0), Color(1.0, 0.6, 0.35, 0.8), 140, 0.04, Vector3(0.1, 0.0, 0.0))

	# Silhouette d'une machine géante éteinte, au loin
	var hulk := Node3D.new()
	hulk.position = Vector3(-30, 10, -150)
	add_child(hulk)
	Build.mesh(hulk, Build.torus_mesh(26.0, 30.0, 48, 6), Palette.solid(Color(0.22, 0.24, 0.32), 0.6, 0.5), Vector3.ZERO, Vector3(90, 20, 0))
	Build.mesh(hulk, Build.torus_mesh(25.6, 26.2, 48, 4), Palette.glow(Palette.PEACH, 1.3), Vector3.ZERO, Vector3(90, 20, 0))
	Build.mesh(hulk, Build.octahedron(6.0, 9.0), Palette.glow(Color(0.35, 0.55, 1.0), 1.2), Vector3.ZERO)


# ---------------------------------------------------------------- Déroulé

func _on_lock_cut() -> void:
	_gate_a.set_active(true)
	_gate_b.set_active(true)
	Game.say("Le portail s'allume. Traverse-le : il mène à la tour d'en face.", 5.0)
	Game.say("Rapporte les 2 cœurs d'énergie orange sur les socles. Tu peux les tenir en traversant.", 7.0)


func _on_sentinel_destroyed() -> void:
	Game.say("Sentinelle neutralisée.", 2.5)


func _on_core_placed() -> void:
	_cores_done += 1
	if _cores_done == 1:
		Game.say("Cœur en place : 1 / 2", 3.0)
		_wake_drones()
		return
	if _drones_left > 0:
		Game.say("Les deux cœurs sont en place. Abats les drones pour ouvrir la sortie.", 5.0)
	else:
		_open_exit()


func _wake_drones() -> void:
	if _drones_woken:
		return
	_drones_woken = true
	Game.say("Alerte ! Des drones de la cité arrivent.", 4.0)
	var spots := [Vector3(-10, 6, -10), Vector3(10, 7, 8)]
	_drones_left = spots.size()
	for s in spots:
		var d := Drone.new()
		d.eye_color = Palette.PEACH
		d.fire_interval = 3.0
		d.position = s
		add_child(d)
		d.target = player.call("get_head") as Node3D
		d.awake = true
		d.destroyed.connect(_on_drone_destroyed)


func _on_drone_destroyed() -> void:
	_drones_left -= 1
	if _drones_left > 0:
		Game.say("Drone détruit. Encore %d." % _drones_left, 3.0)
		return
	if _cores_done >= 2:
		_open_exit()
	else:
		Game.say("Drones détruits. Il manque encore un cœur.", 4.0)


func _open_exit() -> void:
	Game.say("Une navette s'allume au bord ouest du toit. Elle mène au noyau qui contrôle la Cité.", 6.0)
	_shuttle_state = "dock_a"
	_shuttle_mat.albedo_color = Palette.CYAN * 2.0


# ---------------------------------------------------------------- Zone 2 : la navette et le noyau

var _shuttle_mat: StandardMaterial3D


func _ramp(parent: Node3D, center: Vector3, rising_to_minus_x: bool) -> void:
	var angle := atan(0.5 / 2.5)
	var deg := rad_to_deg(angle) * (-1.0 if rising_to_minus_x else 1.0)
	Build.solid_box(parent, Vector3(2.6, 0.2, 2.2), center + Vector3(0, 0.25 - 0.1 / cos(angle), 0), Palette.solid(STEEL, 0.5, 0.3), Vector3(0, 0, deg))
	Build.mesh(parent, Build.box_mesh(Vector3(2.6, 0.03, 0.06)), Palette.glow(Palette.PEACH, 1.5), center + Vector3(0, 0.27, 1.1), Vector3(0, 0, deg))
	Build.mesh(parent, Build.box_mesh(Vector3(2.6, 0.03, 0.06)), Palette.glow(Palette.PEACH, 1.5), center + Vector3(0, 0.27, -1.1), Vector3(0, 0, deg))


func _build_relay() -> void:
	# Rampe sur le toit de départ, vers le quai de la navette
	_ramp(self, Vector3(-7.6, 0, 3.5), true)
	# Navette (plateforme mobile, avec garde-corps)
	_shuttle = AnimatableBody3D.new()
	_shuttle.position = DOCK_A
	_shuttle.collision_layer = Build.LAYER_WORLD
	add_child(_shuttle)
	var deck := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 0.3, 3.0)
	deck.shape = box
	_shuttle.add_child(deck)
	Build.mesh(_shuttle, Build.box_mesh(Vector3(3.0, 0.3, 3.0)), Palette.polished(CONCRETE, 0.2, 0.4), Vector3.ZERO)
	Build.mesh(_shuttle, Build.cyl_mesh(1.4, 0.4, 1.2, 8), Palette.solid(Palette.DARK, 0.4, 0.6), Vector3(0, -0.75, 0), Vector3(0, 22.5, 0))
	_shuttle_mat = Palette.unique_glow(Palette.PEACH, 0.5)
	Build.mesh(_shuttle, Build.torus_mesh(1.0, 1.1, 32, 4), _shuttle_mat, Vector3(0, -1.35, 0))
	for z in [-1.45, 1.45]:
		var rail := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(3.0, 0.9, 0.1)
		rail.shape = rb
		rail.position = Vector3(0, 0.6, z)
		_shuttle.add_child(rail)
		Build.mesh(_shuttle, Build.box_mesh(Vector3(3.0, 0.9, 0.06)), Palette.ghost(Palette.CYAN, 0.25), Vector3(0, 0.6, z))
		Build.mesh(_shuttle, Build.box_mesh(Vector3(3.0, 0.05, 0.1)), Palette.glow(Palette.CYAN, 1.6), Vector3(0, 1.05, z))
	Build.motes(_shuttle, Vector3(0, -1.4, 0), Vector3(0.8, 0.2, 0.8), Color(1.0, 0.6, 0.35, 0.9), 40, 0.06, Vector3(0, -2.0, 0), 1.2)

	# Toit du noyau
	var roof := _roof(RELAY, Vector2(16, 16), 80.0)
	_ramp(roof, Vector3(6.6, 0, 0), false)
	Build.mesh(roof, Build.torus_mesh(6.0, 6.1, 64, 4), Palette.glow(Palette.PEACH, 1.4), Vector3(0, 0.02, 0))
	# Le noyau : un œil sur un pilier, protégé par trois conduits
	Build.solid_cylinder(roof, 0.9, 2.0, Vector3(0, 1.0, 0), Palette.solid(Palette.DARK, 0.4, 0.6), 12)
	for k in range(3):
		var a := TAU * k / 3.0 + 0.5
		var pos := Vector3(cos(a), 0, sin(a)) * 5.0
		Build.solid_box(roof, Vector3(0.8, 3.2, 0.8), pos + Vector3(0, 1.6, 0), Palette.solid(STEEL, 0.5, 0.4))
		Build.mesh(roof, Build.box_mesh(Vector3(0.84, 0.06, 0.84)), Palette.glow(Palette.PEACH, 1.8), pos + Vector3(0, 3.0, 0))
		var conduit := AetherBarrier.new()
		conduit.color = Palette.PEACH
		var mid := pos * 0.62 + Vector3(0, 1.4, 0)
		conduit.position = mid
		roof.add_child(conduit)
		conduit.setup(Vector3(0.35, 2.8, 0.35))
		conduit.cut.connect(_on_conduit_cut)
	_core = Sentinel.new()
	_core.position = Vector3(0, 2.0, 0)
	_core.color = Color(1.0, 0.45, 0.25)
	_core.health = 999
	_core.awake = false
	_core.target = player.call("get_head") as Node3D
	roof.add_child(_core)
	_core.scale = Vector3.ONE * 1.6
	_core.destroyed.connect(_on_core_destroyed)
	for r in [2.2, 2.8]:
		var ring := Build.mesh(roof, Build.torus_mesh(r, r + 0.12, 48, 4), Palette.glow(Color(1.0, 0.45, 0.25), 1.6), Vector3(0, 4.6, 0), Vector3(70 if r < 2.5 else -60, 0, 20))
		ring.name = "CoreRing"
	_portal = Portal.new()
	_portal.position = Vector3(0, 0, -6.5)
	roof.add_child(_portal)
	_portal.set_player(player)
	_portal.entered.connect(_on_exit)


func _physics_process(delta: float) -> void:
	if player == null or _shuttle == null:
		return
	var local := _shuttle.to_local(player.global_position)
	var on_shuttle := absf(local.x) < 1.5 and absf(local.z) < 1.5 and local.y > -0.2 and local.y < 1.5
	match _shuttle_state:
		"dock_a":
			if on_shuttle:
				_shuttle_timer += delta
				if _shuttle_timer > 1.2:
					_start_ride(DOCK_B, true)
			else:
				_shuttle_timer = 0.0
		"dock_b":
			var rel := player.global_position - RELAY
			var on_relay := absf(rel.x) < 7.8 and absf(rel.z) < 7.8 and rel.y > -1.0
			if not on_shuttle and not on_relay:
				_shuttle_timer += delta
				if _shuttle_timer > 4.0:
					_start_ride(DOCK_A, false)
			else:
				_shuttle_timer = 0.0
			if on_relay and not _relay_started:
				_relay_started = true
				player.set("spawn_point", RELAY + Vector3(4.0, 0.1, 0))
				_core.awake = true
				Game.say("Le noyau de la Cité ! Il est protégé : tranche ses trois conduits d'énergie avec la lame.", 6.0)


func _process(delta: float) -> void:
	var roof := _core.get_parent() if _core != null and is_instance_valid(_core) else null
	if roof == null:
		return
	for c in roof.get_children():
		if c.name.begins_with("CoreRing"):
			(c as Node3D).rotate_y(0.8 * delta)


func _start_ride(to: Vector3, outward: bool) -> void:
	_shuttle_state = "moving"
	_shuttle_timer = 0.0
	if _shuttle_tween != null:
		_shuttle_tween.kill()
	_shuttle_tween = create_tween()
	_shuttle_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_shuttle_tween.tween_property(_shuttle, "position", to, 15.0 if outward else 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_shuttle_tween.tween_callback(func() -> void: _shuttle_state = "dock_b" if outward else "dock_a")
	Sfx.play_at("portal_open", _shuttle.global_position, -6.0, 0.6)
	if outward and _ride_drones == 0:
		Game.say("La navette décolle… Des drones l'interceptent ! Bouclier levé.", 5.0)
		for spot in [Vector3(-16, 5, 4), Vector3(-20, 6, -6), Vector3(-26, 4, 2)]:
			var d := Drone.new()
			d.eye_color = Palette.PEACH
			d.fire_interval = 3.4
			d.position = spot
			add_child(d)
			d.target = player.call("get_head") as Node3D
			d.awake = true
			_ride_drones += 1


func _on_conduit_cut() -> void:
	_conduits += 1
	if _conduits < 3:
		Game.say("Conduit tranché : %d / 3" % _conduits, 3.0)
		return
	_core.health = 3
	Game.say("Le noyau est à découvert ! Renvoie ses tirs avec le bouclier, ou frappe-le.", 6.0)


func _on_core_destroyed() -> void:
	Game.say("Le noyau s'éteint. La Cité respire enfin. Le portail vers les Profondeurs s'ouvre.", 6.0)
	_portal.activate()


func _on_exit() -> void:
	finished.emit()
