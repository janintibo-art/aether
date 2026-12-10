class_name WorldDepths
extends AetherWorld

## Monde 3 — Les Profondeurs de cristal.
## Caverne souterraine où la gravité devient instable. Nouvelle capacité : la gravité.
## Boucle : basculer sur le mur pour franchir le gouffre, trancher le rideau de cristal,
## esquiver la sentinelle, revenir au sol, poser 2 cristaux de résonance, vaincre les drones.

const SPAWN := Vector3(0, 0.1, 8.0)
const VIOLET := Color(0.62, 0.32, 1.0)
const INDIGO := Color(0.2, 0.16, 0.45)
const TURQUOISE := Color(0.25, 1.0, 0.85)
const ROCK := Color(0.36, 0.31, 0.52)

const HALF_W := 8.0
const TOP := 14.0
const Z_FRONT := 12.0
const Z_BACK := -36.0
const CHASM_NEAR := 0.0
const CHASM_FAR := -20.0

var _portal: Portal
var _crystals_done := 0
var _drones_left := 0
var _drones_woken := false


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_cave()
	_build_route()
	_build_far_side()
	_build_crystals()
	Game.say(get_title(), 4.0)
	Game.say("La gravité est instable ici. Le gouffre est trop large pour sauter.", 5.0)
	Game.say("Monte sur la plaque violette près du mur de gauche : tu marcheras sur le mur.", 7.0)


func get_spawn() -> Vector3:
	return SPAWN


func get_title() -> String:
	return "Monde 3 — Les Profondeurs de cristal"


# ---------------------------------------------------------------- Ambiance

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.02, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.38, 0.75)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.2
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.3, 0.2, 0.52)
	env.fog_density = 0.016
	env.glow_enabled = not OS.has_feature("android")
	env.glow_intensity = 0.6
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Lumière zénithale très douce (puits de lumière)
	var shaft := DirectionalLight3D.new()
	shaft.light_color = Color(0.6, 0.7, 1.0)
	shaft.light_energy = 0.35
	shaft.rotation_degrees = Vector3(-70, 20, 0)
	shaft.shadow_enabled = false
	add_child(shaft)

	for spot in [Vector3(0, 4, 6), Vector3(-5, 3, -10), Vector3(5, 3, -10), Vector3(0, 4, -28), Vector3(0, -20, -10)]:
		var l := OmniLight3D.new()
		l.position = spot
		l.light_color = VIOLET if spot.z > -20.0 else TURQUOISE
		l.light_energy = 1.6
		l.omni_range = 16.0
		add_child(l)


# ---------------------------------------------------------------- Caverne

func _rock() -> StandardMaterial3D:
	return Palette.polished(ROCK, 0.45, 0.2)


func _build_cave() -> void:
	var rock := _rock()
	var length := Z_FRONT - Z_BACK
	var mid_z := (Z_FRONT + Z_BACK) * 0.5
	# Sols de part et d'autre du gouffre
	Build.solid_box(self, Vector3(HALF_W * 2.0, 2.0, Z_FRONT - CHASM_NEAR), Vector3(0, -1.0, (Z_FRONT + CHASM_NEAR) * 0.5), rock)
	Build.solid_box(self, Vector3(HALF_W * 2.0, 2.0, CHASM_FAR - Z_BACK), Vector3(0, -1.0, (CHASM_FAR + Z_BACK) * 0.5), rock)
	# Murs (on peut marcher dessus), plafond, fonds
	for side in [-1.0, 1.0]:
		Build.solid_box(self, Vector3(1.0, TOP + 50.0, length), Vector3(side * (HALF_W + 0.5), (TOP - 50.0) * 0.5, mid_z), rock)
	Build.solid_box(self, Vector3(HALF_W * 2.0 + 2.0, 1.0, length), Vector3(0, TOP + 0.5, mid_z), rock)
	Build.solid_box(self, Vector3(HALF_W * 2.0, TOP + 50.0, 1.0), Vector3(0, (TOP - 50.0) * 0.5, Z_FRONT + 0.5), rock)
	Build.solid_box(self, Vector3(HALF_W * 2.0, TOP + 50.0, 1.0), Vector3(0, (TOP - 50.0) * 0.5, Z_BACK - 0.5), rock)

	# Bords lumineux du gouffre
	Build.mesh(self, Build.box_mesh(Vector3(HALF_W * 2.0, 0.05, 0.12)), Palette.glow(VIOLET, 1.8), Vector3(0, 0.02, CHASM_NEAR - 0.06))
	Build.mesh(self, Build.box_mesh(Vector3(HALF_W * 2.0, 0.05, 0.12)), Palette.glow(TURQUOISE, 1.8), Vector3(0, 0.02, CHASM_FAR + 0.06))
	# Chemin lumineux tracé sur le mur de gauche (guide la marche murale)
	Build.mesh(self, Build.box_mesh(Vector3(0.05, 0.12, -CHASM_FAR + 6.0)), Palette.glow(TURQUOISE, 1.6), Vector3(-HALF_W + 0.02, 1.4, (CHASM_NEAR + CHASM_FAR) * 0.5))
	Build.mesh(self, Build.box_mesh(Vector3(0.05, 0.12, -CHASM_FAR + 6.0)), Palette.glow(TURQUOISE, 1.6), Vector3(-HALF_W + 0.02, -1.4, (CHASM_NEAR + CHASM_FAR) * 0.5))

	# Rivière de lumière au fond du gouffre et cristal d'origine
	Build.mesh(self, Build.box_mesh(Vector3(HALF_W * 2.0, 0.1, -CHASM_FAR)), Palette.glow(Color(0.3, 0.9, 1.0), 1.4), Vector3(0, -48.0, (CHASM_NEAR + CHASM_FAR) * 0.5))
	Build.mesh(self, Build.octahedron(3.0, 5.0), Palette.glow(Color(0.75, 0.55, 1.0), 2.0), Vector3(2.0, -26.0, -10.0))

	# Stalactites
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	for i in range(26):
		var pos := Vector3(rng.randf_range(-7.0, 7.0), TOP, rng.randf_range(Z_BACK + 1.0, Z_FRONT - 1.0))
		var h := rng.randf_range(1.5, 4.5)
		Build.mesh(self, Build.cyl_mesh(rng.randf_range(0.3, 0.7), 0.0, h, 6), rock, pos - Vector3(0, h * 0.5, 0))


# ---------------------------------------------------------------- Le passage par le mur

func _build_route() -> void:
	# Plaque 1 : sol -> mur de gauche
	var p1 := GravityPlate.new()
	p1.target_up = Vector3.RIGHT
	p1.player = player
	p1.position = Vector3(-6.8, 0.0, 1.8)
	add_child(p1)

	# Rideau de cristal en travers du mur (à trancher)
	var curtain := AetherBarrier.new()
	curtain.color = Color(0.6, 0.45, 1.0)
	curtain.position = Vector3(-HALF_W + 1.6, (TOP - 50.0) * 0.5, -8.0)
	add_child(curtain)
	curtain.setup(Vector3(3.2, TOP + 50.0, 0.08))
	curtain.cut.connect(func() -> void: Game.say("Le rideau de cristal vole en éclats.", 3.0))

	# Sentinelle sur un pilier de cristal au milieu du gouffre
	var pillar := Build.solid_cylinder(self, 0.9, 50.0, Vector3(3.0, -24.0, -11.0), _rock(), 8)
	pillar.name = "Pilier"
	Build.mesh(self, Build.torus_mesh(0.9, 1.05, 24, 4), Palette.glow(VIOLET, 1.8), Vector3(3.0, 0.95, -11.0))
	var s := Sentinel.new()
	s.position = Vector3(3.0, 1.0, -11.0)
	s.target = player.call("get_head") as Node3D
	add_child(s)

	# Plaque 2 : mur de gauche -> sol, au-dessus de l'autre rive
	var p2 := GravityPlate.new()
	p2.target_up = Vector3.UP
	p2.player = player
	p2.position = Vector3(-HALF_W + 0.01, 1.0, -24.0)
	p2.rotation_degrees = Vector3(0, 0, -90)
	add_child(p2)


# ---------------------------------------------------------------- Autre rive

func _build_far_side() -> void:
	for x in [-2.5, 2.5]:
		var ped := Pedestal.new()
		ped.accent = VIOLET
		ped.active_color = TURQUOISE
		ped.position = Vector3(x, 0, -29.0)
		add_child(ped)
		ped.activated.connect(_on_crystal_placed)

	_portal = Portal.new()
	_portal.position = Vector3(0, 0, -33.5)
	add_child(_portal)
	_portal.set_player(player)
	_portal.entered.connect(func() -> void: finished.emit())

	# Cristal 1 : sur une corniche haute du mur de droite (télékinésie)
	Build.solid_box(self, Vector3(2.0, 0.4, 2.4), Vector3(HALF_W - 1.0, 6.0, -25.0), _rock())
	Build.mesh(self, Build.box_mesh(Vector3(2.0, 0.05, 0.08)), Palette.glow(TURQUOISE, 1.6), Vector3(HALF_W - 1.0, 6.22, -23.8))
	_spawn_crystal(Vector3(HALF_W - 1.0, 6.6, -25.0))

	# Cristal 2 : dans une cage de cristal (lame)
	var cage := Vector3(-5.0, 0, -32.0)
	Build.solid_box(self, Vector3(2.6, 0.2, 2.6), cage + Vector3(0, 0.1, 0), _rock())
	Build.solid_box(self, Vector3(2.7, 0.25, 2.7), cage + Vector3(0, 2.3, 0), _rock())
	var walls: Array[AetherBarrier] = []
	for side in [[Vector3(0, 1.2, 1.2), Vector3(2.4, 2.0, 0.06)], [Vector3(1.2, 1.2, 0), Vector3(0.06, 2.0, 2.4)], [Vector3(0, 1.2, -1.2), Vector3(2.4, 2.0, 0.06)], [Vector3(-1.2, 1.2, 0), Vector3(0.06, 2.0, 2.4)]]:
		var b := AetherBarrier.new()
		b.color = Color(0.6, 0.45, 1.0)
		b.position = cage + side[0]
		add_child(b)
		b.setup(side[1])
		walls.append(b)
	for w in walls:
		w.cut.connect(_open_cage.bind(walls))
	_spawn_crystal(cage + Vector3(0, 0.6, 0))


func _spawn_crystal(pos: Vector3) -> void:
	var c := AetherCube.new()
	c.tint = VIOLET
	c.placed_color = TURQUOISE
	c.position = pos
	add_child(c)


func _open_cage(walls: Array[AetherBarrier]) -> void:
	for w in walls:
		if is_instance_valid(w):
			w.blade_hit(10.0)


# ---------------------------------------------------------------- Cristaux décoratifs

func _build_crystals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2600
	var count := 90
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Build.octahedron(0.25, 1.0)
	mm.instance_count = count
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.mesh = mm.mesh
	mm2.instance_count = count
	for i in range(count):
		# Grappes posées sur les murs, le sol et le plafond
		var surface := i % 4
		var pos := Vector3.ZERO
		var normal := Vector3.UP
		var z := rng.randf_range(Z_BACK + 1.0, Z_FRONT - 1.0)
		match surface:
			0:
				pos = Vector3(-HALF_W, rng.randf_range(-30.0, TOP - 1.0), z)
				normal = Vector3.RIGHT
			1:
				pos = Vector3(HALF_W, rng.randf_range(-30.0, TOP - 1.0), z)
				normal = Vector3.LEFT
			2:
				pos = Vector3(rng.randf_range(-7.5, 7.5), TOP, z)
				normal = Vector3.DOWN
			_:
				if z > CHASM_FAR and z < CHASM_NEAR:
					z += 22.0 if z > -10.0 else -12.0
				pos = Vector3(rng.randf_range(-7.5, 7.5), 0.0, clampf(z, Z_BACK + 1.0, Z_FRONT - 1.0))
				normal = Vector3.UP
		# Évite le chemin mural et les zones de jeu au sol
		if surface == 0 and absf(pos.y) < 2.5:
			pos.y += 4.0 * signf(pos.y + 0.01)
		if surface == 3 and absf(pos.x) < 4.0:
			pos.x = 6.5 * signf(pos.x + 0.01)
		var tilt := Basis(normal.cross(Vector3.FORWARD).normalized() if absf(normal.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
		var align := _basis_from_up(normal)
		var s := rng.randf_range(0.6, 2.2)
		var t := Transform3D(tilt * align * Basis.from_scale(Vector3(s, s * rng.randf_range(0.8, 1.6), s)), pos + normal * 0.4 * s)
		if i % 2 == 0:
			mm.set_instance_transform(i, t)
			mm2.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -500, 0)))
		else:
			mm2.set_instance_transform(i, t)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -500, 0)))
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.material_override = Palette.glow(VIOLET, 1.05)
	a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(a)
	var b := MultiMeshInstance3D.new()
	b.multimesh = mm2
	b.material_override = Palette.glow(TURQUOISE, 0.95)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)


func _basis_from_up(up: Vector3) -> Basis:
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := ref.cross(up).normalized()
	var z := x.cross(up).normalized()
	return Basis(x, up, z)


# ---------------------------------------------------------------- Déroulé

func _on_crystal_placed() -> void:
	_crystals_done += 1
	if _crystals_done == 1:
		Game.say("Cristal de résonance en place : 1 / 2", 3.0)
		_wake_drones()
		return
	if _drones_left > 0:
		Game.say("Les deux cristaux résonnent. Abats les drones pour ouvrir la sortie.", 5.0)
	else:
		_open_exit()


func _wake_drones() -> void:
	if _drones_woken:
		return
	_drones_woken = true
	Game.say("Des drones de cristal surgissent des profondeurs !", 4.0)
	var spots := [Vector3(-4, 5, -22), Vector3(4, 6, -22)]
	_drones_left = spots.size()
	for s in spots:
		var d := Drone.new()
		d.eye_color = VIOLET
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
	if _crystals_done >= 2:
		_open_exit()
	else:
		Game.say("Drones détruits. Il manque encore un cristal.", 4.0)


func _open_exit() -> void:
	Game.say("La sortie s'ouvre vers le Désert inversé.", 5.0)
	_portal.activate()
