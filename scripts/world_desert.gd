class_name WorldDesert
extends AetherWorld

## Monde 4 — Le Désert inversé.
## Un désert suspendu à l'envers au-dessus du vide. Nouvelle capacité mise en avant : ralentir le temps.
## Boucle : rampe puis bascule de gravité vers le plafond, passer les moulinets de sable (ralentir le temps),
## trancher le voile de sable, revenir sur la mesa, poser 2 cœurs d'ambre, vaincre les drones.

const SPAWN := Vector3(0, 0.1, 18.0)
const AMBER := Color(1.0, 0.55, 0.12)
const GOLD := Color(1.0, 0.8, 0.42)
const OBSIDIAN := Color(0.06, 0.045, 0.04)
const SAND_DARK := Color(0.52, 0.38, 0.22)
const SAND_LIGHT := Color(0.9, 0.76, 0.52)

const CEIL := 10.0
const TERRACE_Y := 6.8
const MESA_Y := 6.5
const ROAD_HALF := 4.0
const ROAD_NEAR := -2.0
const ROAD_FAR := -44.0
const MESA_NEAR := -36.0
const MESA_FAR := -62.0

var _portal: Portal
var _cores_done := 0
var _drones_left := 0
var _drones_woken := false
var _stage := 0

# Deuxième zone : le temple du sablier
const TEMPLE_Z := -80.0
const DOOR_Z := -78.0
const HALL_CEIL := 10.0
var _gate: Node3D
var _door: AnimatableBody3D
var _door_open_time := 0.0
var _door_was_open := false
var _temple_guards := 0
var _temple_plate_done := false
var _temple_msg := false


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_sky()
	_build_start()
	_build_ceiling_road()
	_build_mesa()
	_build_decor()
	_build_temple()
	Game.say(get_title(), 4.0)
	Game.say("Ici, le désert pend au-dessus du vide. Le chemin passe… par le plafond.", 6.0)
	Game.say("Monte la rampe et avance sur la plaque ambrée.", 5.0)


func get_spawn() -> Vector3:
	return SPAWN


func get_title() -> String:
	return "Monde 4 — Le Désert inversé"


# ---------------------------------------------------------------- Ambiance

func _build_environment() -> void:
	var mobile := OS.has_feature("android")
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.012, 0.02)
	sky_mat.sky_horizon_color = Color(0.95, 0.42, 0.1)
	sky_mat.sky_curve = 0.09
	sky_mat.ground_horizon_color = Color(0.9, 0.4, 0.1)
	sky_mat.ground_bottom_color = Color(0.04, 0.02, 0.015)
	sky_mat.ground_curve = 0.09
	sky_mat.sun_angle_max = 8.0
	sky_mat.sun_curve = 0.05
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.44, 0.42)
	env.ambient_light_energy = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.12, 0.06)
	env.fog_density = 0.005
	env.fog_sky_affect = 0.0
	env.glow_enabled = not mobile
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.08
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.66)
	sun.light_energy = 1.2
	sun.rotation_degrees = Vector3(-28, 160, 0)
	sun.shadow_enabled = not mobile
	sun.shadow_opacity = 0.75
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	# Lumière rasante venue d'en dessous : éclaire le plafond de sable
	var under := DirectionalLight3D.new()
	under.light_color = Color(1.0, 0.55, 0.25)
	under.light_energy = 0.4
	under.rotation_degrees = Vector3(70, 20, 0)
	under.shadow_enabled = false
	add_child(under)

	for spot in [Vector3(0, 3, 12), Vector3(0, 8.5, -4), Vector3(0, 8.0, -17), Vector3(0, 8.0, -33), Vector3(0, 9.5, -50)]:
		var l := OmniLight3D.new()
		l.position = spot
		l.light_color = AMBER
		l.light_energy = 1.0
		l.omni_range = 12.0
		add_child(l)


func _sand() -> Material:
	return Palette.sand("desert", SAND_DARK, SAND_LIGHT, 0.25)


func _stone() -> Material:
	return Palette.rock("sandstone", Color(0.42, 0.3, 0.2), Color(0.78, 0.64, 0.46), AMBER, 0.6, 0.3)


func _obsidian() -> Material:
	return Palette.rock("obsidian", Color(0.03, 0.025, 0.025), Color(0.14, 0.09, 0.07), AMBER, 1.1, 0.35)


# ---------------------------------------------------------------- Ciel : étoiles, soleil d'ambre, mer de dunes

func _build_sky() -> void:
	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color(1.0, 0.92, 0.8)
	star_mat.disable_fog = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var stars: Array[Transform3D] = []
	for i in range(420):
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.15, 1.0), rng.randf_range(-1, 1)).normalized()
		var s := rng.randf_range(0.5, 1.4)
		stars.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), d * rng.randf_range(480.0, 560.0)))
	_multimesh(Build.octahedron(0.9, 1.6), stars, star_mat)

	# Soleil d'ambre géant, à demi couché sur l'horizon
	var sun := Build.mesh(self, Build.sphere_mesh(150.0, 48, 24), Palette.planet_tinted("ambre", Color(0.42, 0.12, 0.03), Color(1.0, 0.64, 0.22), Color(1.0, 0.82, 0.45)), Vector3(140, 30, -470))
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sun.rotation_degrees = Vector3(15, 40, 0)
	var ring := Build.mesh(self, Build.torus_mesh(190.0, 196.0, 96, 4), Palette.glow(Color(1.0, 0.6, 0.25), 1.2), Vector3(140, 30, -470), Vector3(72, 0, 18))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Mer de dunes, très loin sous le vide
	var plane := PlaneMesh.new()
	plane.size = Vector2(900, 900)
	plane.subdivide_width = 110
	plane.subdivide_depth = 110
	var sea_mat := Palette.sand("sea", Color(0.2, 0.12, 0.06), Color(0.78, 0.58, 0.34), 0.08, 26.0)
	var sea := Build.mesh(self, plane, sea_mat, Vector3(0, -78.0, -60.0))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Pyramides d'obsidienne inversées qui flottent dans le ciel
	var obs := _obsidian()
	for spec in [[Vector3(-40, 18, -30), 9.0], [Vector3(48, 26, -70), 14.0], [Vector3(-70, 40, -120), 20.0], [Vector3(30, -12, 10), 7.0], [Vector3(-26, -6, -80), 8.0], [Vector3(90, 55, -160), 26.0], [Vector3(-110, 10, -20), 16.0], [Vector3(10, 48, 60), 12.0]]:
		var pos: Vector3 = spec[0]
		var r: float = spec[1]
		var pyr := Build.mesh(self, Build.cyl_mesh(r, 0.0, r * 1.6, 4), obs, pos, Vector3(180, 45 + r * 7.0, 0))
		pyr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.mesh(self, Build.octahedron(r * 0.12, r * 0.3), Palette.glow(GOLD, 2.4), pos - Vector3(0, r * 1.05, 0))

	# Rochers de sable en suspension
	var rocks: Array[Transform3D] = []
	for i in range(60):
		var pos := Vector3(rng.randf_range(-60, 60), rng.randf_range(-30, 40), rng.randf_range(-110, 30))
		if absf(pos.x) < 14.0 and pos.z > -66.0:
			pos.x += 18.0 * signf(pos.x + 0.01)
		var r := rng.randf_range(0.8, 3.2)
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(Vector3(r * 1.3, r * 0.8, r))
		rocks.append(Transform3D(b, pos))
	Build.boulders(self, rocks, _stone())


# ---------------------------------------------------------------- Île de départ et rampe

func _build_start() -> void:
	var sand := _sand()
	var stone := _stone()
	Build.solid_box(self, Vector3(22, 2, 30), Vector3(0, -1, 7), sand)
	# Falaises de grès sous l'île
	Build.mesh(self, Build.cyl_mesh(12.0, 4.0, 22.0, 9), stone, Vector3(0, -13.0, 7.0))
	Build.mesh(self, Build.cyl_mesh(6.0, 0.5, 16.0, 7), stone, Vector3(-4, -30.0, 9.0))

	# Rampe vers la terrasse
	var run := 14.0
	var angle := atan(TERRACE_Y / run)
	var length := sqrt(run * run + TERRACE_Y * TERRACE_Y)
	var center := Vector3(0, TERRACE_Y * 0.5 - 0.2 / cos(angle), -1.0 + run * 0.5)
	Build.solid_box(self, Vector3(5, 0.4, length), center, stone, Vector3(rad_to_deg(angle), 0, 0))
	for x in [-2.45, 2.45]:
		Build.mesh(self, Build.box_mesh(Vector3(0.1, 0.1, length)), Palette.glow(AMBER, 1.8), center + Vector3(x, 0.28, 0), Vector3(rad_to_deg(angle), 0, 0))
	# Terrasse
	Build.solid_box(self, Vector3(8, TERRACE_Y, 6), Vector3(0, TERRACE_Y * 0.5, -4), stone)
	Build.mesh(self, Build.box_mesh(Vector3(8.02, 0.08, 0.08)), Palette.glow(AMBER, 1.8), Vector3(0, TERRACE_Y - 0.02, -7.0))

	var p1 := GravityPlate.new()
	p1.target_up = Vector3.DOWN
	p1.player = player
	p1.position = Vector3(0, TERRACE_Y, -4.6)
	add_child(p1)

	# Arche à l'entrée de la rampe
	for x in [-3.4, 3.4]:
		Build.solid_box(self, Vector3(1.0, 5.5, 1.0), Vector3(x, 2.75, 14.0), stone)
		Build.mesh(self, Build.box_mesh(Vector3(1.04, 0.08, 1.04)), Palette.glow(AMBER, 1.6), Vector3(x, 4.6, 14.0))
	Build.mesh(self, Build.box_mesh(Vector3(8.2, 0.9, 1.3)), stone, Vector3(0, 5.9, 14.0))
	Build.mesh(self, Build.octahedron(0.35, 0.9), Palette.glow(GOLD, 2.4), Vector3(0, 6.9, 14.0))


# ---------------------------------------------------------------- La route au plafond

func _build_ceiling_road() -> void:
	var sand := _sand()
	var stone := _stone()
	var length := ROAD_NEAR - ROAD_FAR
	var mid := (ROAD_NEAR + ROAD_FAR) * 0.5
	Build.solid_box(self, Vector3(ROAD_HALF * 2.0, 3.0, length), Vector3(0, CEIL + 1.5, mid), sand)
	# Masse rocheuse au-dessus (le « dessous » du désert inversé)
	for i in range(7):
		var z := ROAD_NEAR - 3.0 - i * 6.2
		Build.mesh(self, Build.cyl_mesh(0.6, 5.5 - (i % 3), 7.0 + (i % 2) * 5.0, 7), stone, Vector3((i % 2) * 2.0 - 1.0, CEIL + 3.0 + (7.0 + (i % 2) * 5.0) * 0.5, z))
	# Bords lumineux et pointillés du chemin
	for x in [-ROAD_HALF + 0.05, ROAD_HALF - 0.05]:
		Build.mesh(self, Build.box_mesh(Vector3(0.1, 0.06, length)), Palette.glow(AMBER, 1.8), Vector3(x, CEIL - 0.03, mid))
	for k in range(int(length / 3.0)):
		Build.mesh(self, Build.box_mesh(Vector3(0.12, 0.04, 1.2)), Palette.glow(GOLD, 1.4), Vector3(0, CEIL - 0.02, ROAD_NEAR - 1.5 - k * 3.0))

	# Colonnes de grès « debout » au plafond (pendent vers le bas)
	for z in [-3.0, -30.5, -36.0, -41.0]:
		for x in [-3.6, 3.6]:
			Build.solid_cylinder(self, 0.32, 3.0, Vector3(x, CEIL - 1.5, z), stone, 10)
			Build.mesh(self, Build.cyl_mesh(0.5, 0.5, 0.25, 10), stone, Vector3(x, CEIL - 3.0, z))
			Build.mesh(self, Build.torus_mesh(0.33, 0.4, 16, 4), Palette.glow(AMBER, 1.6), Vector3(x, CEIL - 2.6, z))

	# Moulinets de sable
	for spec in [[-12.0, 3, 2.4], [-24.0, 3, -2.6]]:
		var blade := SandBlade.new()
		blade.arms = spec[1]
		blade.speed = spec[2]
		blade.player = player
		blade.position = Vector3(0, CEIL, spec[0])
		blade.rotation_degrees = Vector3(0, 0, 180)
		add_child(blade)
		blade.hit.connect(_on_blade_hit)

	# Voile de sable durci à trancher
	var veil := AetherBarrier.new()
	veil.color = AMBER
	veil.position = Vector3(0, CEIL - 1.0, -32.5)
	add_child(veil)
	veil.setup(Vector3(ROAD_HALF * 2.0 + 0.4, 4.0, 0.08))
	veil.cut.connect(func() -> void: Game.say("Le voile de sable se disperse.", 3.0))

	# Plaque de retour vers la mesa
	var p2 := GravityPlate.new()
	p2.target_up = Vector3.UP
	p2.player = player
	p2.position = Vector3(0, CEIL, -40.0)
	p2.rotation_degrees = Vector3(0, 0, 180)
	add_child(p2)


func _on_blade_hit() -> void:
	Game.damage(1)
	if Game.health <= 0:
		return
	Game.say("Le sable te projette en arrière ! Ralentis le temps (B en VR, Q sur PC).", 4.0)
	var hud: Node = player.get("hud")
	if hud != null and hud.has_method("blackout"):
		hud.call("blackout", 0.12, 0.3)
	player.call("respawn", player.get("spawn_point"), player.get("spawn_up"))


# ---------------------------------------------------------------- Mesa d'arrivée

func _build_mesa() -> void:
	var sand := _sand()
	var stone := _stone()
	var length := MESA_NEAR - MESA_FAR
	var mid := (MESA_NEAR + MESA_FAR) * 0.5
	Build.solid_box(self, Vector3(18, 1.0, length), Vector3(0, MESA_Y - 0.5, mid), sand)
	Build.mesh(self, Build.box_mesh(Vector3(17.6, 30.0, length - 0.4)), stone, Vector3(0, MESA_Y - 16.0, mid))
	Build.mesh(self, Build.cyl_mesh(9.0, 1.0, 26.0, 8), stone, Vector3(0, MESA_Y - 44.0, mid))
	Build.mesh(self, Build.box_mesh(Vector3(18.04, 0.08, 0.1)), Palette.glow(AMBER, 1.8), Vector3(0, MESA_Y - 0.02, MESA_NEAR))

	for x in [-2.5, 2.5]:
		var ped := Pedestal.new()
		ped.accent = AMBER
		ped.active_color = GOLD
		ped.position = Vector3(x, MESA_Y, -50.0)
		add_child(ped)
		ped.activated.connect(_on_core_placed)


	# Cœur 1 : au sommet d'un obélisque d'obsidienne (télékinésie)
	var obelisk := Vector3(6.0, MESA_Y, -47.0)
	Build.solid_box(self, Vector3(1.4, 5.0, 1.4), obelisk + Vector3(0, 2.5, 0), _obsidian())
	Build.mesh(self, Build.box_mesh(Vector3(1.9, 0.3, 1.9)), stone, obelisk + Vector3(0, 5.15, 0))
	for h in [1.2, 2.6, 4.0]:
		Build.mesh(self, Build.box_mesh(Vector3(1.44, 0.06, 1.44)), Palette.glow(AMBER, 1.8), obelisk + Vector3(0, h, 0))
	_spawn_core(obelisk + Vector3(0, 5.6, 0))

	# Cœur 2 : prisonnier d'une cage de sable durci (lame)
	var cage := Vector3(-6.0, MESA_Y, -54.0)
	Build.solid_box(self, Vector3(2.6, 0.2, 2.6), cage + Vector3(0, 0.1, 0), stone)
	Build.solid_box(self, Vector3(2.7, 0.25, 2.7), cage + Vector3(0, 2.3, 0), stone)
	var walls: Array[AetherBarrier] = []
	for side in [[Vector3(0, 1.2, 1.2), Vector3(2.4, 2.0, 0.06)], [Vector3(1.2, 1.2, 0), Vector3(0.06, 2.0, 2.4)], [Vector3(0, 1.2, -1.2), Vector3(2.4, 2.0, 0.06)], [Vector3(-1.2, 1.2, 0), Vector3(0.06, 2.0, 2.4)]]:
		var b := AetherBarrier.new()
		b.color = AMBER
		b.position = cage + side[0]
		add_child(b)
		b.setup(side[1])
		walls.append(b)
	for w in walls:
		w.cut.connect(_open_cage.bind(walls))
	_spawn_core(cage + Vector3(0, 0.6, 0))

	# Sentinelle qui garde la sortie
	Build.solid_box(self, Vector3(1.6, 0.6, 1.6), Vector3(6.0, MESA_Y + 0.3, -56.0), _obsidian())
	var s := Sentinel.new()
	s.position = Vector3(6.0, MESA_Y + 0.6, -56.0)
	s.target = player.call("get_head") as Node3D
	add_child(s)

	# Ruines sur la mesa
	for spec in [[Vector3(-7.5, 0, -40), 3.2], [Vector3(7.6, 0, -41), 2.2], [Vector3(-7.4, 0, -60), 4.0], [Vector3(7.5, 0, -61), 2.8]]:
		var pos: Vector3 = spec[0] + Vector3(0, MESA_Y, 0)
		var h: float = spec[1]
		Build.solid_cylinder(self, 0.45, h, pos + Vector3(0, h * 0.5, 0), stone, 10)
		Build.mesh(self, Build.torus_mesh(0.46, 0.54, 16, 4), Palette.glow(AMBER, 1.6), pos + Vector3(0, h * 0.7, 0))


func _spawn_core(pos: Vector3) -> void:
	var c := AetherCube.new()
	c.tint = AMBER
	c.placed_color = GOLD
	c.position = pos
	add_child(c)


func _open_cage(walls: Array[AetherBarrier]) -> void:
	for w in walls:
		if is_instance_valid(w):
			w.blade_hit(10.0)


# ---------------------------------------------------------------- Décor : dunes, ruines, sable qui « tombe » vers le haut

func _build_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400
	var sand := _sand()
	var stone := _stone()
	# Dunes basses sur l'île de départ (loin de la rampe)
	var dunes: Array[Transform3D] = []
	for i in range(14):
		var x := rng.randf_range(4.5, 10.0) * (1.0 if i % 2 == 0 else -1.0)
		var z := rng.randf_range(-6.0, 21.0)
		var r := rng.randf_range(1.5, 3.2)
		dunes.append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)) * Basis.from_scale(Vector3(r * 1.6, r * 0.35, r)), Vector3(x, -r * 0.08, z)))
	Build.boulders(self, dunes, sand)
	# Rochers et colonnes brisées
	var rocks: Array[Transform3D] = []
	for i in range(26):
		var x := rng.randf_range(5.0, 10.4) * (1.0 if i % 2 == 0 else -1.0)
		var z := rng.randf_range(-7.0, 21.5)
		var r := rng.randf_range(0.3, 0.9)
		rocks.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(Vector3(r * 1.3, r * 0.8, r)), Vector3(x, r * 0.3, z)))
	Build.boulders(self, rocks, stone)
	for spec in [[Vector3(-7.0, 0, 4.0), 4.5], [Vector3(-8.5, 0, 9.0), 2.0], [Vector3(7.2, 0, 2.0), 3.4], [Vector3(8.0, 0, 16.0), 5.2], [Vector3(-6.5, 0, 18.0), 1.4]]:
		var pos: Vector3 = spec[0]
		var h: float = spec[1]
		Build.solid_cylinder(self, 0.5, h, pos + Vector3(0, h * 0.5, 0), stone, 10)
		Build.mesh(self, Build.cyl_mesh(0.7, 0.7, 0.3, 10), stone, pos + Vector3(0, h + 0.15, 0))
		Build.mesh(self, Build.torus_mesh(0.5, 0.58, 16, 4), Palette.glow(AMBER, 1.5), pos + Vector3(0, h * 0.6, 0))
	# Obélisque monumental
	Build.solid_box(self, Vector3(1.6, 9.0, 1.6), Vector3(7.0, 4.5, -4.0), _obsidian())
	Build.mesh(self, Build.cyl_mesh(0.0, 1.15, 1.6, 4), _obsidian(), Vector3(7.0, 9.8, -4.0), Vector3(0, 45, 0))
	for h in [2.0, 4.5, 7.0]:
		Build.mesh(self, Build.box_mesh(Vector3(1.64, 0.08, 1.64)), Palette.glow(AMBER, 1.8), Vector3(7.0, h, -4.0))
	# Lanternes d'ambre
	for pos in [Vector3(-3.0, 0, 18.0), Vector3(3.0, 0, 18.0), Vector3(-3.2, 0, 8.0), Vector3(3.2, 0, 8.0)]:
		Build.mesh(self, Build.cyl_mesh(0.05, 0.07, 2.2, 6), Palette.solid(OBSIDIAN, 0.4, 0.4), pos + Vector3(0, 1.1, 0))
		Build.mesh(self, Build.octahedron(0.16, 0.42), Palette.glow(GOLD, 2.6), pos + Vector3(0, 2.4, 0))

	# Colonnes de sable qui s'élèvent du vide jusqu'au désert du plafond
	for spec in [Vector3(-9.0, 0, -14.0), Vector3(9.5, 0, -24.0), Vector3(-10.0, 0, -36.0)]:
		var column := Build.mesh(self, Build.cyl_mesh(0.9, 1.4, 60.0, 14), Palette.ghost(Color(1.0, 0.62, 0.28), 0.12), Vector3(spec.x, CEIL - 30.0, spec.z))
		column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.motes(self, Vector3(spec.x, CEIL - 22.0, spec.z), Vector3(0.9, 22.0, 0.9), Color(1.0, 0.72, 0.38, 0.9), 90, 0.07, Vector3(0, 2.2, 0), 6.0)
		Build.mesh(self, Build.cyl_mesh(2.4, 2.0, 1.6, 9), stone, Vector3(spec.x, CEIL + 0.8, spec.z))

	# Poussières d'ambre
	Build.motes(self, Vector3(0, 3.0, 8.0), Vector3(10.0, 4.0, 12.0), Color(1.0, 0.7, 0.35, 0.85), 140, 0.05, Vector3(0.15, 0.02, 0))
	Build.motes(self, Vector3(0, 6.0, -24.0), Vector3(8.0, 5.0, 20.0), Color(1.0, 0.6, 0.25, 0.85), 160, 0.05, Vector3(0.1, 0.05, 0))
	Build.motes(self, Vector3(0, MESA_Y + 3.0, -50.0), Vector3(9.0, 3.0, 12.0), Color(1.0, 0.78, 0.45, 0.85), 110, 0.05)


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


# ---------------------------------------------------------------- Déroulé

func _physics_process(delta: float) -> void:
	if player == null:
		return
	_temple_process(delta)
	var up: Vector3 = player.get("up_dir")
	var pos := player.global_position
	match _stage:
		0:
			if up.y < -0.5:
				_stage = 1
				_checkpoint(Vector3(0, CEIL - 0.05, -4.6), Vector3.DOWN)
				Game.say("Tu marches sur le plafond. Les moulinets de sable sont trop rapides…", 5.0)
				Game.say("Ralentis le temps (bouton B en VR, Q sur PC), puis passe sur le côté, loin du moyeu.", 6.0)
		1:
			if up.y < -0.5 and pos.z < -29.5:
				_stage = 2
				_checkpoint(Vector3(0, CEIL - 0.05, -30.0), Vector3.DOWN)
				Game.say("Un voile de sable durci barre la route : tranche-le.", 4.0)
		2:
			if up.y > 0.5 and pos.z < MESA_NEAR + 1.0 and pos.y > MESA_Y - 1.0 and pos.z > MESA_FAR:
				_stage = 3
				_checkpoint(Vector3(0, MESA_Y + 0.1, -43.0), Vector3.UP)
				Game.say("La mesa d'ambre. Pose les 2 cœurs sur les socles.", 5.0)


func _checkpoint(at: Vector3, up: Vector3) -> void:
	player.set("spawn_point", at)
	player.set("spawn_up", up)


func _on_core_placed() -> void:
	_cores_done += 1
	if _cores_done == 1:
		Game.say("Cœur d'ambre en place : 1 / 2", 3.0)
		_wake_drones()
		return
	if _drones_left > 0:
		Game.say("Les deux cœurs brûlent. Abats les drones pour ouvrir la sortie.", 5.0)
	else:
		_open_exit()


func _wake_drones() -> void:
	if _drones_woken:
		return
	_drones_woken = true
	Game.say("Des drones surgissent des dunes du ciel !", 4.0)
	var spots := [Vector3(-4, MESA_Y + 5.0, -46), Vector3(4, MESA_Y + 6.0, -46)]
	_drones_left = spots.size()
	for s in spots:
		var d := Drone.new()
		d.eye_color = AMBER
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
	Game.say("Au bout de la mesa, la porte d'ambre s'efface : le temple du sablier.", 5.0)
	if is_instance_valid(_gate):
		Sfx.play_at("portal_open", _gate.global_position, 0.0)
		_gate.queue_free()


# ---------------------------------------------------------------- Zone 2 : le temple du sablier

func _build_temple() -> void:
	var stone := _stone()
	var sand := _sand()
	var y := MESA_Y
	# Porte d'énergie au bout de la mesa, chaussée, plateforme du temple
	_gate = Build.solid_box(self, Vector3(3.4, 3.5, 0.25), Vector3(0, y + 1.75, MESA_FAR - 0.1), Palette.ghost(AMBER, 0.4))
	Build.solid_box(self, Vector3(3.0, 1.0, 4.2), Vector3(0, y - 0.5, MESA_FAR - 2.0), stone)
	Build.solid_box(self, Vector3(14.0, 1.0, 28.0), Vector3(0, y - 0.5, TEMPLE_Z), sand)
	Build.mesh(self, Build.box_mesh(Vector3(13.6, 24.0, 27.6)), stone, Vector3(0, y - 13.0, TEMPLE_Z))
	Build.mesh(self, Build.cyl_mesh(8.0, 0.5, 20.0, 8), stone, Vector3(0, y - 35.0, TEMPLE_Z))
	for x in [-7.02, 7.02]:
		Build.mesh(self, Build.box_mesh(Vector3(0.08, 0.08, 28.0)), Palette.glow(AMBER, 1.8), Vector3(x, y - 0.02, TEMPLE_Z))

	# Dalle de pression et sablier géant
	Build.mesh(self, Build.cyl_mesh(0.9, 1.0, 0.08, 24), Palette.polished(OBSIDIAN, 0.2, 0.5), Vector3(0, y + 0.04, -68.5))
	Build.mesh(self, Build.torus_mesh(0.78, 0.9, 32, 4), Palette.glow(GOLD, 1.8), Vector3(0, y + 0.09, -68.5))
	for side in [-1.0, 1.0]:
		var hg := Vector3(side * 5.0, y, -71.0)
		Build.mesh(self, Build.cyl_mesh(0.0, 0.9, 1.5, 12), Palette.ghost(GOLD, 0.35), hg + Vector3(0, 0.75, 0))
		Build.mesh(self, Build.cyl_mesh(0.9, 0.0, 1.5, 12), Palette.ghost(GOLD, 0.35), hg + Vector3(0, 2.25, 0))
		Build.mesh(self, Build.cyl_mesh(1.0, 1.0, 0.2, 12), _obsidian(), hg + Vector3(0, 3.1, 0))
		Build.mesh(self, Build.cyl_mesh(1.0, 1.0, 0.2, 12), _obsidian(), hg + Vector3(0, 0.0, 0))
		Build.motes(self, hg + Vector3(0, 1.4, 0), Vector3(0.05, 0.6, 0.05), Color(1.0, 0.8, 0.45, 1.0), 40, 0.05, Vector3(0, -3.0, 0), 0.5)

	# Mur et porte qui se referme vite
	for side in [-1.0, 1.0]:
		Build.solid_box(self, Vector3(5.8, 4.0, 0.6), Vector3(side * (1.2 + 2.9), y + 2.0, DOOR_Z), stone)
	Build.solid_box(self, Vector3(2.4, 1.0, 0.6), Vector3(0, y + 3.5, DOOR_Z), stone)
	Build.mesh(self, Build.box_mesh(Vector3(14.0, 0.1, 0.64)), Palette.glow(AMBER, 1.8), Vector3(0, y + 4.0, DOOR_Z))
	_door = AnimatableBody3D.new()
	_door.position = Vector3(0, y + 1.5, DOOR_Z)
	_door.collision_layer = Build.LAYER_WORLD
	add_child(_door)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 3.0, 0.4)
	cs.shape = box
	_door.add_child(cs)
	Build.mesh(_door, Build.box_mesh(Vector3(2.4, 3.0, 0.4)), _obsidian(), Vector3.ZERO)
	Build.mesh(_door, Build.box_mesh(Vector3(0.1, 2.6, 0.44)), Palette.glow(GOLD, 2.0), Vector3.ZERO)

	# Salle des gardiens : piliers, deux sentinelles
	for spec in [Vector3(-2.8, 0, -84.0), Vector3(2.8, 0, -85.0)]:
		Build.solid_box(self, Vector3(1.0, 3.2, 1.0), Vector3(spec.x, y + 1.6, spec.z), stone)
		Build.mesh(self, Build.box_mesh(Vector3(1.04, 0.06, 1.04)), Palette.glow(AMBER, 1.6), Vector3(spec.x, y + 2.4, spec.z))
	for x in [-4.0, 4.0]:
		Build.solid_box(self, Vector3(1.4, 0.5, 1.4), Vector3(x, y + 0.25, -90.5), _obsidian())
		var s := Sentinel.new()
		s.color = AMBER
		s.awake = false
		s.position = Vector3(x, y + 0.5, -90.5)
		s.target = player.call("get_head") as Node3D
		add_child(s)
		s.destroyed.connect(_on_temple_guard_down)
		_temple_guards += 1
	# Plafond de la salle : la sortie y est suspendue
	Build.solid_box(self, Vector3(14.0, 1.0, 15.6), Vector3(0, HALL_CEIL + 0.5, -86.5), stone)
	Build.mesh(self, Build.box_mesh(Vector3(14.0, 0.06, 0.1)), Palette.glow(AMBER, 1.8), Vector3(0, HALL_CEIL - 0.03, -78.75))
	_portal = Portal.new()
	_portal.position = Vector3(0, HALL_CEIL, -91.5)
	_portal.rotation_degrees = Vector3(0, 0, 180)
	add_child(_portal)
	_portal.set_player(player)
	_portal.entered.connect(func() -> void: finished.emit())
	Build.motes(self, Vector3(0, y + 2.0, -82.0), Vector3(6.5, 2.0, 12.0), Color(1.0, 0.75, 0.4, 0.85), 120, 0.05, Vector3(0.1, 0.0, 0))
	var l := OmniLight3D.new()
	l.position = Vector3(0, y + 2.5, -85.0)
	l.light_color = AMBER
	l.light_energy = 1.3
	l.omni_range = 14.0
	add_child(l)


func _temple_process(delta: float) -> void:
	if _door == null:
		return
	var pos := player.global_position
	var on_plate := Vector2(pos.x, pos.z + 68.5).length() < 0.9 and absf(pos.y - MESA_Y) < 1.0
	if on_plate:
		if _door_open_time <= 0.0:
			Sfx.play_at("portal_open", _door.global_position, -4.0, 1.6)
			if not _temple_msg:
				_temple_msg = true
				Game.say("La porte ne reste ouverte qu'un instant… Ralentis le temps et cours !", 5.0)
		_door_open_time = 2.0
	# Le temps du jeu s'écoule (delta est ralenti par la manipulation temporelle)
	_door_open_time = maxf(_door_open_time - delta, 0.0)
	var open := _door_open_time > 0.0
	var target_y := MESA_Y + (4.6 if open else 1.5)
	_door.position.y = move_toward(_door.position.y, target_y, delta * (12.0 if open else 8.0))
	if pos.z < DOOR_Z - 1.0 and pos.y > MESA_Y - 1.0 and player.get("up_dir").y > 0.5 and _stage < 4:
		_stage = 4
		_checkpoint(Vector3(0, MESA_Y + 0.1, DOOR_Z - 1.5), Vector3.UP)
		for s in find_children("*", "Sentinel", true, false):
			if s.global_position.z < -88.0:
				s.awake = true
		Game.say("Deux sentinelles gardent la salle. Renvoie leurs tirs.", 4.0)


func _on_temple_guard_down() -> void:
	_temple_guards -= 1
	if _temple_guards > 0:
		Game.say("Sentinelle détruite. Encore une.", 3.0)
		return
	Game.say("La salle se tait. Une plaque s'allume : la sortie est au plafond.", 5.0)
	var p := GravityPlate.new()
	p.target_up = Vector3.DOWN
	p.player = player
	p.position = Vector3(0, MESA_Y, -87.5)
	add_child(p)
	_portal.activate()
