class_name WorldHeart
extends AetherWorld

## Monde 5 — Le Cœur de l'Aether.
## Une station entre les dimensions. Nouvelle capacité : la construction.
## Boucle : reconstruire le passage avec des fragments flottants (télékinésie), vaincre les trois
## gardiens de l'arène (bouclier, lame), entrer dans la chambre du Cœur, apprendre la vérité, choisir une fin.

const SPAWN := Vector3(0, 0.1, 7.0)
const BLUE := Color(0.2, 0.55, 1.0)
const ICE := Color(0.75, 0.9, 1.0)
const WHITE := Color(0.93, 0.95, 0.99)
const BLACK := Color(0.02, 0.025, 0.04)
const HEART_POS := Vector3(0, 7.0, -106.0)
const ARENA := Vector3(0, 0, -26.0)
const ARENA_R := 10.0
const ECHO := Vector3(0, 0, -57.0)
const ECHO_R := 9.0
const CH := -30.0  # décalage de la chambre du Cœur (après la zone de l'Écho)

var _stage := 0
var _slots_filled := 0
var _guardians_left := 0
var _gate: Node3D
var _heart_rings: Array[Node3D] = []
var _station_rings: Array[Node3D] = []
var _choices: Array[Dictionary] = []
var _choices_active := false
var _ended := false
var _heart_light: OmniLight3D
var _sentinels: Array[Sentinel] = []
var _echo: Sentinel
var _pylons_left := 0
var _pylon_beams: Array[Node3D] = []
var _echo_spinners: Array[SandBlade] = []
var _echo_drones := 0
var _echo_bridge: Array[Node3D] = []
var _echo_slots := 0
var _echo_drones_woken := false


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_space()
	_build_start()
	_build_arena()
	_build_echo()
	_build_chamber()
	Game.say(get_title(), 4.0)
	Game.say("Une station entre les dimensions. Le passage vers le Cœur est brisé.", 5.0)
	Game.say("Nouvelle capacité : la construction. Attire un fragment flottant par télékinésie et approche-le de la silhouette bleue.", 8.0)


func get_spawn() -> Vector3:
	return SPAWN


func get_title() -> String:
	return "Monde 5 — Le Cœur de l'Aether"


# ---------------------------------------------------------------- Ambiance

func _build_environment() -> void:
	var mobile := OS.has_feature("android")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.008, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.5, 0.7)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.tonemap_white = 6.0
	env.glow_enabled = not mobile
	env.glow_intensity = 0.7
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var key := DirectionalLight3D.new()
	key.light_color = Color(0.88, 0.92, 1.0)
	key.light_energy = 1.1
	key.rotation_degrees = Vector3(-40, 30, 0)
	key.shadow_enabled = not mobile
	key.shadow_opacity = 0.7
	key.directional_shadow_max_distance = 60.0
	add_child(key)

	for spot in [Vector3(0, 4, 4), Vector3(0, 5, -26), Vector3(0, 6, -57), Vector3(0, 5, -80)]:
		var l := OmniLight3D.new()
		l.position = spot
		l.light_color = BLUE
		l.light_energy = 1.4
		l.omni_range = 16.0
		add_child(l)
	_heart_light = OmniLight3D.new()
	_heart_light.position = HEART_POS
	_heart_light.light_color = Color(0.4, 0.7, 1.0)
	_heart_light.light_energy = 3.0
	_heart_light.omni_range = 45.0
	add_child(_heart_light)


func _floor() -> Material:
	return Palette.tech_floor("station", BLACK, BLUE, 2.0)


func _white() -> Material:
	return Palette.polished(WHITE, 0.18, 0.15)


# ---------------------------------------------------------------- Espace : étoiles, anneaux, modules, Cœur

func _build_space() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5050
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color(0.85, 0.92, 1.0)
	star_mat.disable_fog = true
	var stars: Array[Transform3D] = []
	for i in range(650):
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var s := rng.randf_range(0.4, 1.3)
		stars.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), d * rng.randf_range(480.0, 560.0)))
	_multimesh(Build.octahedron(0.9, 1.6), stars, star_mat)

	# Le Cœur
	var heart := Build.mesh(self, Build.sphere_mesh(5.5, 48, 24), Palette.heart(), HEART_POS)
	heart.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for spec in [[7.0, Vector3(70, 0, 10)], [8.4, Vector3(20, 0, 70)], [9.8, Vector3(-45, 30, 0)]]:
		var ring := Node3D.new()
		ring.position = HEART_POS
		ring.rotation_degrees = spec[1]
		add_child(ring)
		var r: float = spec[0]
		Build.mesh(ring, Build.torus_mesh(r, r + 0.35, 72, 6), _white(), Vector3.ZERO)
		Build.mesh(ring, Build.torus_mesh(r - 0.08, r + 0.02, 72, 4), Palette.glow(BLUE, 2.2), Vector3.ZERO)
		for k in range(4):
			var a := TAU * k / 4.0
			Build.mesh(ring, Build.octahedron(0.3, 0.8), Palette.glow(ICE, 2.4), Vector3(cos(a) * r, 0, sin(a) * r))
		_heart_rings.append(ring)

	# Anneaux de la station autour du Cœur
	for spec in [[62.0, Vector3(78, 0, 0)], [86.0, Vector3(64, 25, 0)]]:
		var ring := Node3D.new()
		ring.position = HEART_POS
		ring.rotation_degrees = spec[1]
		add_child(ring)
		var r: float = spec[0]
		Build.mesh(ring, Build.torus_mesh(r, r + 3.0, 128, 6), _white(), Vector3.ZERO)
		Build.mesh(ring, Build.torus_mesh(r - 0.3, r + 0.1, 128, 4), Palette.glow(BLUE, 1.8), Vector3.ZERO)
		for k in range(6):
			var a := TAU * k / 6.0 + 0.3
			var spoke := Build.mesh(ring, Build.box_mesh(Vector3(0.8, 0.8, r - 10.0)), _white(), Vector3(cos(a), 0, sin(a)) * (r * 0.5 + 5.0))
			spoke.rotation.y = -a + PI * 0.5
			Build.mesh(ring, Build.box_mesh(Vector3(1.6, 1.6, 4.0)), Palette.glow(ICE, 1.6), Vector3(cos(a), 0, sin(a)) * (r - 2.0), Vector3(0, rad_to_deg(-a + PI * 0.5), 0))
		_station_rings.append(ring)

	# Modules de la station, fenêtres éclairées
	var modules: Array[Transform3D] = []
	for i in range(34):
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)).normalized()
		var pos := HEART_POS + d * rng.randf_range(45.0, 120.0)
		if absf(pos.x) < 22.0 and pos.z > -100.0 and pos.y > -20.0 and pos.y < 25.0:
			pos.x += 30.0 * signf(pos.x + 0.01)
		var s := Vector3(rng.randf_range(4, 10), rng.randf_range(4, 14), rng.randf_range(4, 10))
		modules.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)) * Basis.from_scale(s), pos))
	var win := Palette.windows("station", Color(0.78, 0.82, 0.9), 0.5)
	win.set_shader_parameter("lit_a", Color(0.3, 0.65, 1.0))
	win.set_shader_parameter("lit_b", Color(1.0, 1.0, 1.0))
	_multimesh(Build.box_mesh(Vector3.ONE), modules, win)

	# Fond lumineux de la faille, très loin dessous
	for k in range(4):
		var rr := 40.0 + k * 35.0
		var t := Build.mesh(self, Build.torus_mesh(rr, rr + 1.2, 96, 4), Palette.glow(BLUE if k % 2 == 0 else ICE, 1.2 - k * 0.2), Vector3(0, -140.0 - k * 10.0, -50.0))
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Flux de données vers le Cœur
	Build.motes(self, Vector3(0, 3.0, -45.0), Vector3(10.0, 5.0, 50.0), Color(0.45, 0.75, 1.0, 0.9), 220, 0.05, Vector3(0, 0, -0.35))
	Build.motes(self, HEART_POS, Vector3(9.0, 9.0, 9.0), Color(0.8, 0.92, 1.0, 0.9), 120, 0.09, Vector3.ZERO, 5.0)


func _process(delta: float) -> void:
	for i in range(_heart_rings.size()):
		_heart_rings[i].rotate_object_local(Vector3.UP, (0.35 + i * 0.2) * delta * (1.0 if i % 2 == 0 else -1.0))
	for i in range(_station_rings.size()):
		_station_rings[i].rotate_object_local(Vector3.UP, (0.02 + i * 0.012) * delta)


func _platform_underside(center: Vector3, radius: float, depth: float) -> void:
	var rock := Palette.rock("station_under", Color(0.05, 0.06, 0.09), Color(0.16, 0.19, 0.27), BLUE, 0.6, 0.4)
	Build.mesh(self, Build.cyl_mesh(radius, radius * 0.2, depth, 8), rock, center - Vector3(0, 1.0 + depth * 0.5, 0), Vector3(0, 22.5, 0))
	Build.mesh(self, Build.cyl_mesh(radius * 0.2, 0.0, depth * 0.6, 8), rock, center - Vector3(0, 1.0 + depth * 1.3, 0))
	Build.mesh(self, Build.torus_mesh(radius * 0.95, radius, 48, 4), Palette.glow(BLUE, 1.6), center - Vector3(0, 1.0, 0))


# ---------------------------------------------------------------- Plateforme de départ et passage à construire

func _build_start() -> void:
	Build.solid_box(self, Vector3(12, 1, 16), Vector3(0, -0.5, 2), _floor())
	_platform_underside(Vector3(0, 0, 2), 8.0, 10.0)
	for x in [-6.02, 6.02]:
		Build.mesh(self, Build.box_mesh(Vector3(0.06, 1.0, 16.0)), Palette.glow(BLUE, 1.6), Vector3(x, -0.5, 2))
	Build.mesh(self, Build.box_mesh(Vector3(12.0, 1.0, 0.06)), Palette.glow(BLUE, 1.6), Vector3(0, -0.5, -6.02))

	# Arche et monolithes blancs
	for x in [-3.2, 3.2]:
		Build.solid_box(self, Vector3(0.9, 5.0, 0.9), Vector3(x, 2.5, 9.0), _white())
		Build.mesh(self, Build.box_mesh(Vector3(0.94, 0.06, 0.94)), Palette.glow(BLUE, 1.8), Vector3(x, 4.2, 9.0))
	Build.mesh(self, Build.box_mesh(Vector3(7.4, 0.7, 1.1)), _white(), Vector3(0, 5.35, 9.0))
	Build.mesh(self, Build.box_mesh(Vector3(7.44, 0.06, 1.14)), Palette.glow(BLUE, 1.8), Vector3(0, 5.0, 9.0))
	for spec in [[Vector3(-4.8, 0, 2.0), 6.0], [Vector3(4.9, 0, -1.0), 8.0], [Vector3(-4.9, 0, -4.0), 4.0], [Vector3(4.6, 0, 6.0), 3.0]]:
		var pos: Vector3 = spec[0]
		var h: float = spec[1]
		Build.solid_box(self, Vector3(0.7, h, 0.7), pos + Vector3(0, h * 0.5, 0), _white())
		Build.mesh(self, Build.box_mesh(Vector3(0.05, h * 0.8, 0.72)), Palette.glow(BLUE, 1.6), pos + Vector3(0, h * 0.5, 0))

	# Emplacements du passage (vide entre z -6 et -16)
	for z in [-7.67, -11.0, -14.33]:
		var slot := BuildSlot.new()
		slot.size = Vector3(2.6, 0.35, 3.34)
		slot.position = Vector3(0, -0.175, z)
		add_child(slot)
		slot.filled_signal.connect(_on_slot_filled)
	# Fragments flottants (un de plus que nécessaire)
	for pos in [Vector3(-8.8, 0.8, 1.0), Vector3(8.8, 1.6, -2.5), Vector3(-6.0, 2.2, -11.0), Vector3(6.2, 0.6, -13.0)]:
		var f := BuildFragment.new()
		f.size = Vector3(2.6, 0.35, 3.34)
		f.color = BLUE
		f.position = pos
		add_child(f)


func _on_slot_filled() -> void:
	_slots_filled += 1
	if _slots_filled < 3:
		Game.say("Passage : %d / 3. Avance sur le fragment posé pour atteindre le suivant." % _slots_filled, 4.0)
	else:
		Game.say("Le passage est reconstruit. L'arène des gardiens t'attend.", 4.0)


# ---------------------------------------------------------------- Arène des gardiens

func _build_arena() -> void:
	Build.solid_cylinder(self, ARENA_R, 1.0, ARENA - Vector3(0, 0.5, 0), _floor(), 48)
	_platform_underside(ARENA, ARENA_R, 12.0)
	Build.mesh(self, Build.torus_mesh(ARENA_R - 0.08, ARENA_R + 0.04, 64, 4), Palette.glow(BLUE, 1.8), ARENA + Vector3(0, 0.01, 0))
	Build.mesh(self, Build.torus_mesh(3.0, 3.1, 48, 4), Palette.glow(ICE, 1.4), ARENA + Vector3(0, 0.01, 0))
	# Pilier central et anneaux suspendus
	Build.solid_cylinder(self, 0.8, 3.0, ARENA + Vector3(0, 1.5, 0), _white(), 16)
	Build.mesh(self, Build.octahedron(0.6, 1.6), Palette.glow(ICE, 2.2), ARENA + Vector3(0, 4.2, 0))
	for k in range(3):
		var a := TAU * k / 3.0 + PI * 0.5
		var pos := ARENA + Vector3(cos(a), 0, sin(a)) * 6.5
		Build.solid_box(self, Vector3(1.6, 0.5, 1.6), pos + Vector3(0, 0.25, 0), Palette.polished(BLACK, 0.2, 0.5))
		Build.mesh(self, Build.box_mesh(Vector3(1.64, 0.05, 1.64)), Palette.glow(BLUE, 1.8), pos + Vector3(0, 0.45, 0))
		var s := Sentinel.new()
		s.color = Color(0.35, 0.7, 1.0)
		s.awake = false
		s.position = pos + Vector3(0, 0.5, 0)
		s.target = player.call("get_head") as Node3D
		add_child(s)
		s.destroyed.connect(_on_guardian_destroyed)
		_sentinels.append(s)
	_guardians_left = _sentinels.size()

	# Couloir vers la chambre et porte d'énergie
	Build.solid_box(self, Vector3(3.0, 1.0, 6.0), Vector3(0, -0.5, -38.5), _floor())
	for x in [-1.52, 1.52]:
		Build.mesh(self, Build.box_mesh(Vector3(0.06, 1.0, 6.0)), Palette.glow(BLUE, 1.6), Vector3(x, -0.5, -38.5))
	_gate = Build.solid_box(self, Vector3(3.8, 4.0, 0.2), Vector3(0, 2.0, -36.9), Palette.ghost(BLUE, 0.35))
	Build.mesh(_gate, Build.box_mesh(Vector3(3.8, 0.06, 0.24)), Palette.glow(ICE, 2.0), Vector3(0, 2.0, 0))
	Build.mesh(_gate, Build.box_mesh(Vector3(3.8, 0.06, 0.24)), Palette.glow(ICE, 2.0), Vector3(0, -2.0, 0))
	for x in [-2.1, 2.1]:
		Build.solid_box(self, Vector3(0.4, 4.6, 0.6), Vector3(x, 2.3, -36.9), _white())


func _on_guardian_destroyed() -> void:
	_guardians_left -= 1
	if _guardians_left > 0:
		Game.say("Gardien détruit. Encore %d." % _guardians_left, 3.0)
		return
	Game.say("Les gardiens sont tombés. La porte s'ouvre… mais le pont vers le Cœur est en ruine.", 5.0)
	if is_instance_valid(_gate):
		Sfx.play_at("portal_open", _gate.global_position, 2.0)
		_gate.queue_free()


# ---------------------------------------------------------------- Zone 2 : l'Écho du Gardien

func _build_echo() -> void:
	# Pont brisé à reconstruire entre le couloir et l'arène de l'Écho
	for z in [-43.125, -46.375]:
		var slot := BuildSlot.new()
		slot.size = Vector3(2.6, 0.35, 3.25)
		slot.position = Vector3(0, -0.175, z)
		add_child(slot)
		slot.filled_signal.connect(_on_echo_slot_filled)
	for pos in [Vector3(-7.0, 1.0, -40.0), Vector3(7.5, 1.8, -44.0), Vector3(-6.5, 0.6, -49.5)]:
		var f := BuildFragment.new()
		f.size = Vector3(2.6, 0.35, 3.25)
		f.color = BLUE
		f.position = pos
		add_child(f)

	# Arène de l'Écho
	Build.solid_cylinder(self, ECHO_R, 1.0, ECHO - Vector3(0, 0.5, 0), _floor(), 48)
	_platform_underside(ECHO, ECHO_R, 11.0)
	Build.mesh(self, Build.torus_mesh(ECHO_R - 0.08, ECHO_R + 0.04, 64, 4), Palette.glow(BLUE, 1.8), ECHO + Vector3(0, 0.01, 0))
	Build.mesh(self, Build.torus_mesh(6.0, 6.08, 64, 4), Palette.glow(ICE, 1.2), ECHO + Vector3(0, 0.01, 0))

	# L'Écho : un gardien géant, invulnérable tant que ses pylônes l'alimentent
	Build.solid_cylinder(self, 1.3, 0.8, ECHO + Vector3(0, 0.4, 0), _white(), 24)
	Build.mesh(self, Build.torus_mesh(1.3, 1.38, 32, 4), Palette.glow(BLUE, 2.0), ECHO + Vector3(0, 0.78, 0))
	_echo = Sentinel.new()
	_echo.color = Color(0.55, 0.85, 1.0)
	_echo.health = 999
	_echo.awake = false
	_echo.position = ECHO + Vector3(0, 0.8, 0)
	_echo.target = player.call("get_head") as Node3D
	add_child(_echo)
	_echo.scale = Vector3.ONE * 2.0
	_echo.destroyed.connect(_on_echo_destroyed)
	for spec in [[2.6, Vector3(70, 0, 20)], [3.2, Vector3(-60, 0, 30)]]:
		var ring := Node3D.new()
		ring.position = ECHO + Vector3(0, 4.0, 0)
		ring.rotation_degrees = spec[1]
		add_child(ring)
		var r: float = spec[0]
		Build.mesh(ring, Build.torus_mesh(r, r + 0.12, 48, 4), Palette.glow(ICE, 1.8), Vector3.ZERO)
		_heart_rings.append(ring)

	# Trois pylônes de cristal, chacun gardé par un moulinet de lumière
	for k in range(3):
		var a := PI * 0.5 + PI / 3.0 + TAU * k / 3.0
		var pos := ECHO + Vector3(cos(a), 0, sin(a)) * 6.0
		var spinner := SandBlade.new()
		spinner.color = BLUE
		spinner.trail_color = Color(0.7, 0.88, 1.0, 0.85)
		spinner.arms = 3
		spinner.length = 2.6
		spinner.speed = 3.4
		spinner.player = player
		spinner.position = pos
		add_child(spinner)
		spinner.hit.connect(_on_echo_spinner_hit)
		_echo_spinners.append(spinner)
		var crystal := AetherBarrier.new()
		crystal.color = Color(0.4, 0.75, 1.0)
		crystal.position = pos + Vector3(0, 1.95, 0)
		add_child(crystal)
		crystal.setup(Vector3(0.5, 1.4, 0.5))
		crystal.cut.connect(_on_pylon_cut.bind(k))
		var from := pos + Vector3(0, 2.6, 0)
		var to := ECHO + Vector3(0, 3.6, 0)
		var beam := Build.mesh(self, Build.box_mesh(Vector3(0.07, 0.07, from.distance_to(to))), Palette.glow(Color(0.55, 0.85, 1.0), 2.4), (from + to) * 0.5)
		beam.look_at(to, Vector3.UP)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pylon_beams.append(beam)
	_pylons_left = 3

	# Pont de lumière vers la chambre du Cœur (apparaît quand l'Écho tombe)
	for i in range(3):
		var seg := Build.solid_box(self, Vector3(2.6, 0.3, 1.9), Vector3(0, -6.15, -66.9 - i * 1.9), Palette.glow(BLUE, 1.2))
		seg.visible = false
		_echo_bridge.append(seg)
	var l := OmniLight3D.new()
	l.position = ECHO + Vector3(0, 5.0, 0)
	l.light_color = ICE
	l.light_energy = 1.2
	l.omni_range = 16.0
	add_child(l)


func _on_echo_slot_filled() -> void:
	_echo_slots += 1
	if _echo_slots < 2:
		Game.say("Pont : 1 / 2. Avance sur le fragment pour poser le suivant.", 4.0)
	else:
		Game.say("Le pont tient. Quelque chose d'immense t'attend de l'autre côté…", 4.0)


func _spawn_echo_drones(spots: Array) -> void:
	for s in spots:
		var d := Drone.new()
		d.eye_color = BLUE
		d.position = s
		add_child(d)
		d.target = player.call("get_head") as Node3D
		d.awake = true
		_echo_drones += 1
		d.destroyed.connect(_on_echo_drone_down)


func _on_echo_drone_down() -> void:
	_echo_drones -= 1
	if _echo_drones > 0:
		Game.say("Drone détruit. Encore %d." % _echo_drones, 2.5)


func _wake_echo() -> void:
	if _echo.awake:
		return
	_echo.awake = true
	Sfx.play_at("portal_open", _echo.global_position, 0.0, 0.6)
	Game.say("L'Écho du Gardien. Trois pylônes le rendent invulnérable.", 5.0)
	Game.say("Ralentis le temps pour franchir les lames bleues, puis tranche chaque cristal.", 6.0)


func _on_echo_spinner_hit() -> void:
	Game.damage(1)
	if Game.health <= 0:
		return
	Game.say("La lame de lumière te repousse ! Ralentis le temps (B en VR, Q sur PC).", 4.0)
	var hud: Node = player.get("hud")
	if hud != null and hud.has_method("blackout"):
		hud.call("blackout", 0.12, 0.3)
	player.call("respawn", player.get("spawn_point"), Vector3.UP)


func _on_pylon_cut(k: int) -> void:
	_pylons_left -= 1
	if is_instance_valid(_pylon_beams[k]):
		_pylon_beams[k].queue_free()
	if is_instance_valid(_echo_spinners[k]):
		_echo_spinners[k].queue_free()
	if _pylons_left > 0:
		Game.say("Pylône brisé. Encore %d." % _pylons_left, 3.0)
		return
	_echo.health = 5
	Game.say("L'Écho est à découvert ! Renvoie ses tirs avec le bouclier, ou tranche-le.", 5.0)
	_spawn_echo_drones([Vector3(-4, 4.5, -52), Vector3(4, 5.0, -62)])


func _on_echo_destroyed() -> void:
	_stage = 3
	player.set("spawn_point", ECHO + Vector3(0, 0.1, -6.5))
	for sp in _echo_spinners:
		if is_instance_valid(sp):
			sp.queue_free()
	Game.say("L'Écho s'éteint. Un pont de lumière se forme vers le Cœur.", 5.0)
	Sfx.play_at("portal_open", ECHO + Vector3(0, 0, -9.0), 0.0)
	for i in range(_echo_bridge.size()):
		var seg := _echo_bridge[i]
		seg.visible = true
		var tw := create_tween()
		tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_interval(0.25 * i)
		tw.tween_property(seg, "position:y", -0.15, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- Chambre du Cœur et fins

func _build_chamber() -> void:
	Build.solid_box(self, Vector3(16, 1, 24.5), Vector3(0, -0.5, -53.75 + CH), _floor())
	_platform_underside(Vector3(0, 0, -53.75 + CH), 11.0, 14.0)
	for x in [-8.02, 8.02]:
		Build.mesh(self, Build.box_mesh(Vector3(0.06, 1.0, 24.5)), Palette.glow(BLUE, 1.6), Vector3(x, -0.5, -53.75 + CH))
	# Colonnade blanche
	for z in [-44.0 + CH, -50.0 + CH, -56.0 + CH, -62.0 + CH]:
		for x in [-7.2, 7.2]:
			Build.solid_box(self, Vector3(0.8, 7.0, 0.8), Vector3(x, 3.5, z), _white())
			Build.mesh(self, Build.box_mesh(Vector3(0.84, 0.06, 0.84)), Palette.glow(BLUE, 1.8), Vector3(x, 6.0, z))
	# Conduits d'énergie vers le Cœur
	for x in [-5.0, 5.0]:
		var c := Build.mesh(self, Build.cyl_mesh(0.18, 0.18, 14.0, 8), Palette.glow(BLUE, 2.0), Vector3(x * 0.6, 3.0, -70.0 + CH), Vector3(-75, 0, 0))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Les trois lumières du choix
	var specs := [
		["Restaurer\nl'ancien monde", Vector3(-5.0, 0, -59.0 + CH), WHITE, "restore"],
		["Créer une nouvelle\ncivilisation", Vector3(0.0, 0, -60.5 + CH), Color(0.3, 0.65, 1.0), "create"],
		["Libérer\nl'Aether", Vector3(5.0, 0, -59.0 + CH), Color(1.0, 0.55, 0.85), "free"],
	]
	for spec in specs:
		var pos: Vector3 = spec[1]
		var col: Color = spec[2]
		var ring_mat := Palette.unique_glow(col, 0.4)
		Build.mesh(self, Build.torus_mesh(0.85, 1.0, 40, 4), ring_mat, pos + Vector3(0, 0.02, 0))
		var beam := Build.mesh(self, Build.cyl_mesh(0.8, 0.8, 9.0, 24), Palette.ghost(col, 0.12), pos + Vector3(0, 4.5, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		var label := Label3D.new()
		label.text = spec[0]
		label.font_size = 84
		label.pixel_size = 0.005
		label.outline_size = 10
		label.modulate = col
		label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		label.position = pos + Vector3(0, 2.4, 0)
		label.visible = false
		add_child(label)
		_choices.append({"pos": pos, "ring": ring_mat, "beam": beam, "label": label, "id": spec[3], "color": col})


func _activate_choices() -> void:
	_choices_active = true
	for c in _choices:
		(c["ring"] as StandardMaterial3D).albedo_color = (c["color"] as Color) * 2.2
		(c["beam"] as Node3D).visible = true
		(c["label"] as Node3D).visible = true
	Game.say("Avance dans l'une des trois lumières pour choisir.", 6.0)


func _choose(id: String) -> void:
	_ended = true
	Sfx.play("ending", 0.0)
	for c in _choices:
		if c["id"] != id:
			(c["beam"] as Node3D).visible = false
			(c["label"] as Node3D).visible = false
	var heart := Palette.heart()
	match id:
		"restore":
			heart.set_shader_parameter("core", Color(0.9, 0.85, 0.7))
			heart.set_shader_parameter("edge", Color(1.0, 1.0, 1.0))
			_heart_light.light_color = Color(1.0, 0.95, 0.85)
			Game.say("Tu rends l'Aether aux cités. Une à une, elles se relèvent.", 6.0)
			Game.say("Les dormeurs s'éveillent dans le monde d'avant… avec ses merveilles, et ses erreurs.", 7.0)
			Game.say("Fin : la Restauration.", 5.0)
		"create":
			heart.set_shader_parameter("core", Color(0.1, 0.5, 1.0))
			heart.set_shader_parameter("edge", Color(0.6, 1.0, 0.95))
			_heart_light.light_color = Color(0.3, 0.8, 1.0)
			Game.say("Tu ouvres le Cœur aux humains comme aux machines.", 6.0)
			Game.say("Ensemble, ils bâtiront un monde nouveau. Tu en seras le premier citoyen.", 7.0)
			Game.say("Fin : l'Aube nouvelle.", 5.0)
		_:
			heart.set_shader_parameter("core", Color(1.0, 0.5, 0.85))
			heart.set_shader_parameter("edge", Color(1.0, 1.0, 1.0))
			_heart_light.light_color = Color(1.0, 0.6, 0.9)
			Game.say("Tu brises le Cœur. L'Aether se répand dans le ciel, libre pour toujours.", 6.0)
			Game.say("Ton corps, fait d'Aether, se dissout doucement dans la lumière…", 7.0)
			Game.say("Fin : la Libération.", 5.0)
	_heart_light.light_energy = 6.0
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_interval(17.0)
	tw.tween_callback(func() -> void: finished.emit())


# ---------------------------------------------------------------- Déroulé

func _physics_process(_delta: float) -> void:
	if player == null:
		return
	var pos := player.global_position
	match _stage:
		0:
			if pos.z < -16.5 and pos.y > -1.0:
				_stage = 1
				player.set("spawn_point", Vector3(0, 0.1, -17.5))
				for s in _sentinels:
					if is_instance_valid(s):
						s.awake = true
				Game.say("Trois gardiens protègent le Cœur. Renvoie leurs tirs avec le bouclier, ou tranche-les.", 6.0)
		1:
			if pos.z < ECHO.z + ECHO_R - 0.6 and pos.y > -1.0 and absf(pos.x) < ECHO_R:
				_stage = 2
				player.set("spawn_point", ECHO + Vector3(0, 0.1, ECHO_R - 1.2))
				_wake_echo()
			elif pos.z < -41.0 and pos.y > -1.0 and not _echo_drones_woken:
				_echo_drones_woken = true
				Game.say("Le pont est brisé. Reconstruis-le avec les fragments… et méfie-toi des drones.", 6.0)
				_spawn_echo_drones([Vector3(-5, 4.0, -46), Vector3(5, 5.0, -45)])
		3:
			if pos.z < -42.0 + CH and pos.y > -1.0:
				_stage = 4
				player.set("spawn_point", Vector3(0, 0.1, -44.0 + CH))
				_tell_truth()
		4:
			if _choices_active and not _ended:
				for c in _choices:
					var d: Vector3 = c["pos"]
					if Vector2(pos.x - d.x, pos.z - d.z).length() < 0.9:
						_choose(c["id"])
						return


func _tell_truth() -> void:
	Game.say("Le Cœur de l'Aether. Ici dorment toutes les réponses.", 5.0)
	Game.say("« Tu as traversé les mondes. Il est temps de te souvenir. »", 5.0)
	Game.say("« Avant la Grande Fracture, l'humanité t'a créé pour veiller sur l'Aether. Tu n'es pas humain. »", 7.0)
	Game.say("« Quand ils ont voulu tout prendre, tu as tout arrêté. La Fracture… c'était toi. »", 7.0)
	Game.say("« Les humains dorment dans l'Aether depuis des siècles. Toi seul peux décider de la suite. »", 7.0)
	var t := get_tree().create_timer(24.0, true, false, true)
	t.timeout.connect(_activate_choices)


func _multimesh(m: Mesh, transforms: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
