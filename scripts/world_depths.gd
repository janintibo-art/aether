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

# Deuxième zone : le puits de résonance (on grimpe en changeant de gravité)
const SHAFT_TOP := 30.0
const SHAFT_FRONT := -37.0
const SHAFT_BACK := -49.0
const SHAFT_HALF := 6.0
var _door: Node3D
var _shaft_crystals := 0
var _shaft_drones := false


func build(p: Node3D) -> void:
	player = p
	Game.gravity_changed.connect(_on_gravity_changed)
	_build_environment()
	_build_cave()
	_build_route()
	_build_far_side()
	_build_crystals()
	_build_shaft()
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

func _rock() -> Material:
	return Palette.rock("cave", Color(0.2, 0.16, 0.34), Color(0.46, 0.4, 0.66), TURQUOISE, 0.9, 0.38)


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
	# Fond de la caverne, percé d'une porte vers le puits
	for side in [-1.0, 1.0]:
		Build.solid_box(self, Vector3(HALF_W - 1.5, TOP + 50.0, 1.0), Vector3(side * (1.5 + (HALF_W - 1.5) * 0.5), (TOP - 50.0) * 0.5, Z_BACK - 0.5), rock)
	Build.solid_box(self, Vector3(3.0, TOP - 3.5, 1.0), Vector3(0, 3.5 + (TOP - 3.5) * 0.5, Z_BACK - 0.5), rock)
	Build.solid_box(self, Vector3(3.0, 50.0, 1.0), Vector3(0, -25.0, Z_BACK - 0.5), rock)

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


# ---------------------------------------------------------------- Cristaux, rochers, brume

func _build_crystals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2600
	var violet: Array[Transform3D] = []
	var turq: Array[Transform3D] = []
	# Amas sur les murs, le plafond et les bords des sols (hors chemins de jeu)
	for i in range(44):
		var surface := i % 4
		var z := rng.randf_range(Z_BACK + 1.0, Z_FRONT - 1.0)
		var pos := Vector3.ZERO
		var normal := Vector3.UP
		match surface:
			0:
				var y := rng.randf_range(-30.0, TOP - 1.0)
				if absf(y - 0.5) < 3.5:
					y += 6.0
				pos = Vector3(-HALF_W, y, z)
				normal = Vector3.RIGHT
			1:
				pos = Vector3(HALF_W, rng.randf_range(-30.0, TOP - 1.0), z)
				normal = Vector3.LEFT
			2:
				pos = Vector3(rng.randf_range(-7.0, 7.0), TOP, z)
				normal = Vector3.DOWN
			_:
				if z < CHASM_NEAR and z > CHASM_FAR:
					z = CHASM_NEAR + 3.0 + rng.randf() * 8.0 if rng.randf() < 0.5 else CHASM_FAR - 2.0 - rng.randf() * 4.0
				pos = Vector3(rng.randf_range(5.0, 7.3) * (1.0 if rng.randf() < 0.6 else -1.0), 0.0, z)
				if pos.x < 0.0 and z < 4.0:
					pos.x = -pos.x
				normal = Vector3.UP
		var target := violet if i % 3 != 0 else turq
		Build.crystal_cluster_transforms(rng, pos, normal, rng.randf_range(0.7, 1.8), target)
	# Grands cristaux qui montent du gouffre
	for k in range(6):
		var pos := Vector3(rng.randf_range(-6.0, 6.0), -32.0 + rng.randf() * 6.0, rng.randf_range(CHASM_FAR + 2.0, CHASM_NEAR - 2.0))
		Build.crystal_cluster_transforms(rng, pos, Vector3.UP, rng.randf_range(3.0, 5.0), violet if k % 2 == 0 else turq)
	_multimesh(violet, Palette.crystal("violet", Color(0.55, 0.25, 1.0), Color(0.9, 0.8, 1.0), 1.1))
	_multimesh(turq, Palette.crystal("turquoise", Color(0.1, 0.75, 0.7), Color(0.8, 1.0, 0.98), 1.1))

	# Rochers irréguliers le long des murs et au plafond
	var rocks: Array[Transform3D] = []
	for i in range(70):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(Z_BACK + 1.0, Z_FRONT - 1.0)
		var pos: Vector3
		var r := rng.randf_range(0.6, 1.8)
		match i % 3:
			0:
				pos = Vector3(rng.randf_range(-7.5, 7.5), TOP - 0.2, z)
			1:
				pos = Vector3(side * (HALF_W - 0.2), rng.randf_range(-35.0, -4.0), z)
			_:
				if (z < CHASM_NEAR and z > CHASM_FAR) or (side < 0.0 and z < 5.0 and z > -27.0):
					side = 1.0
				pos = Vector3(side * rng.randf_range(6.3, 7.6), 0.0, z)
				if z < CHASM_NEAR and z > CHASM_FAR:
					pos.y = rng.randf_range(-35.0, -4.0)
					pos.x = side * (HALF_W - 0.2)
		var b := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)) * Basis.from_scale(Vector3(r * 1.3, r * 0.8, r))
		rocks.append(Transform3D(b, pos))
	Build.boulders(self, rocks, _rock())

	# Brume en couches dans le gouffre
	for y in [-8.0, -18.0, -30.0]:
		var q := Build.mesh(self, Build.box_mesh(Vector3(HALF_W * 2.0, 0.02, -CHASM_FAR)), Palette.ghost(Color(0.55, 0.4, 0.95), 0.16), Vector3(0, y, (CHASM_NEAR + CHASM_FAR) * 0.5))
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Puits de lumière tombant de failles au plafond
	for spot in [Vector3(-2.0, 0, 6.0), Vector3(3.5, 0, -10.0), Vector3(-1.0, 0, -27.0)]:
		var cone := Build.mesh(self, Build.cyl_mesh(0.5, 2.6, TOP, 12), Palette.ghost(Color(0.7, 0.85, 1.0), 0.07), Vector3(spot.x, TOP * 0.5, spot.z))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Build.mesh(self, Build.cyl_mesh(0.55, 0.55, 0.05, 12), Palette.glow(Color(0.8, 0.9, 1.0), 1.5), Vector3(spot.x, TOP - 0.02, spot.z))

	# Poussières lumineuses
	Build.motes(self, Vector3(0, 5.0, -12.0), Vector3(7.5, 7.0, 22.0), Color(0.7, 0.55, 1.0, 0.9), 160, 0.05)
	Build.motes(self, Vector3(0, -14.0, -10.0), Vector3(7.5, 12.0, 9.0), Color(0.4, 1.0, 0.9, 0.9), 90, 0.08, Vector3(0, 0.15, 0))


func _multimesh(transforms: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Build.octahedron(0.25, 1.0)
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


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
	Game.say("Le fond de la caverne s'ouvre : le puits de résonance. Il faut monter… par les murs.", 6.0)
	if is_instance_valid(_door):
		Sfx.play_at("portal_open", _door.global_position, 0.0)
		_door.queue_free()


# ---------------------------------------------------------------- Zone 2 : le puits de résonance

func _build_shaft() -> void:
	var rock := _rock()
	var depth := SHAFT_FRONT - SHAFT_BACK
	var mid_z := (SHAFT_FRONT + SHAFT_BACK) * 0.5
	# Porte d'énergie (non tranchable), ouverte à la fin de la caverne
	_door = Build.solid_box(self, Vector3(3.0, 3.5, 0.3), Vector3(0, 1.75, Z_BACK - 0.5), Palette.ghost(TURQUOISE, 0.4))
	# Sol, murs, fond, plafond, haut du mur avant
	Build.solid_box(self, Vector3(SHAFT_HALF * 2.0, 2.0, depth), Vector3(0, -1.0, mid_z), rock)
	for side in [-1.0, 1.0]:
		Build.solid_box(self, Vector3(1.0, SHAFT_TOP + 2.0, depth + 2.0), Vector3(side * (SHAFT_HALF + 0.5), SHAFT_TOP * 0.5, mid_z), rock)
	Build.solid_box(self, Vector3(SHAFT_HALF * 2.0 + 2.0, SHAFT_TOP + 2.0, 1.0), Vector3(0, SHAFT_TOP * 0.5, SHAFT_BACK - 0.5), rock)
	Build.solid_box(self, Vector3(SHAFT_HALF * 2.0 + 2.0, 1.0, depth + 2.0), Vector3(0, SHAFT_TOP + 0.5, mid_z), rock)
	Build.solid_box(self, Vector3(SHAFT_HALF * 2.0 + 2.0, SHAFT_TOP - TOP, 1.0), Vector3(0, TOP + (SHAFT_TOP - TOP) * 0.5, SHAFT_FRONT + 0.5), rock)

	# Plaque 1 : sol -> mur de gauche
	var p1 := GravityPlate.new()
	p1.target_up = Vector3.RIGHT
	p1.player = player
	p1.position = Vector3(-4.6, 0.0, -41.0)
	add_child(p1)
	# Sur le mur de gauche : un rideau de cristal à trancher, puis un moulinet à passer au ralenti
	var slab := AetherBarrier.new()
	slab.color = Color(0.6, 0.45, 1.0)
	slab.position = Vector3(-SHAFT_HALF + 1.6, 5.0, mid_z)
	add_child(slab)
	slab.setup(Vector3(3.2, 0.08, depth + 0.2))
	var spinner := SandBlade.new()
	spinner.arms = 3
	spinner.length = 5.8
	spinner.speed = 1.9
	spinner.player = player
	spinner.position = Vector3(-SHAFT_HALF, 10.5, mid_z)
	spinner.rotation_degrees = Vector3(0, 0, -90)
	add_child(spinner)
	spinner.hit.connect(_on_shaft_hit)
	# Plaque 2 : mur de gauche -> mur avant (près de l'angle)
	var p2 := GravityPlate.new()
	p2.target_up = Vector3.FORWARD
	p2.player = player
	p2.position = Vector3(-SHAFT_HALF + 0.01, 16.0, SHAFT_FRONT - 1.4)
	p2.rotation_degrees = Vector3(0, 0, -90)
	add_child(p2)
	# Plaque 3 : mur avant -> plafond
	var p3 := GravityPlate.new()
	p3.target_up = Vector3.DOWN
	p3.player = player
	p3.position = Vector3(-4.0, SHAFT_TOP - 1.7, SHAFT_FRONT - 0.01)
	p3.rotation_degrees = Vector3(-90, 0, 0)
	add_child(p3)
	# Guides lumineux le long du chemin
	Build.mesh(self, Build.box_mesh(Vector3(0.05, 16.0, 0.12)), Palette.glow(TURQUOISE, 1.6), Vector3(-SHAFT_HALF + 0.02, 8.0, SHAFT_FRONT - 1.4))
	Build.mesh(self, Build.box_mesh(Vector3(0.12, 12.0, 0.05)), Palette.glow(TURQUOISE, 1.6), Vector3(-4.0, 22.0, SHAFT_FRONT - 0.02))

	# Au plafond : trois cristaux de résonance à trancher, et la sortie
	for pos in [Vector3(-3.5, SHAFT_TOP - 1.0, -42.0), Vector3(3.5, SHAFT_TOP - 1.0, -42.5), Vector3(0.0, SHAFT_TOP - 1.0, -45.0)]:
		var c := AetherBarrier.new()
		c.color = TURQUOISE
		c.position = pos
		add_child(c)
		c.setup(Vector3(0.7, 2.0, 0.7))
		c.cut.connect(_on_shaft_crystal)
		var cl: Array[Transform3D] = []
		Build.crystal_cluster_transforms(RandomNumberGenerator.new(), pos + Vector3(0, 1.0, 0), Vector3.DOWN, 0.9, cl)
		_multimesh(cl, Palette.crystal("turquoise", Color(0.1, 0.75, 0.7), Color(0.8, 1.0, 0.98), 1.1))
	_portal = Portal.new()
	_portal.position = Vector3(0, SHAFT_TOP, -47.6)
	_portal.rotation_degrees = Vector3(0, 0, 180)
	add_child(_portal)
	_portal.set_player(player)
	_portal.entered.connect(func() -> void: finished.emit())

	# Décor du puits : amas de cristaux, brume lumineuse, poussières
	var rng := RandomNumberGenerator.new()
	rng.seed = 3300
	var violet: Array[Transform3D] = []
	for i in range(30):
		var pos: Vector3
		var n: Vector3
		match i % 3:
			0:
				pos = Vector3(SHAFT_HALF, rng.randf_range(1.0, SHAFT_TOP - 1.0), rng.randf_range(SHAFT_BACK + 0.5, SHAFT_FRONT - 0.5))
				n = Vector3.LEFT
			1:
				pos = Vector3(rng.randf_range(-SHAFT_HALF + 0.5, SHAFT_HALF - 0.5), rng.randf_range(1.0, SHAFT_TOP - 1.0), SHAFT_BACK)
				n = Vector3.BACK
			_:
				pos = Vector3(rng.randf_range(1.0, SHAFT_HALF - 0.5), 0.0, rng.randf_range(SHAFT_BACK + 0.5, SHAFT_FRONT - 0.5))
				n = Vector3.UP
		Build.crystal_cluster_transforms(rng, pos, n, rng.randf_range(0.6, 1.4), violet)
	_multimesh(violet, Palette.crystal("violet", Color(0.55, 0.25, 1.0), Color(0.9, 0.8, 1.0), 1.1))
	for y in [6.0, 14.0, 22.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(0, y, -43.0)
		l.light_color = TURQUOISE if y > 10.0 else VIOLET
		l.light_energy = 1.4
		l.omni_range = 14.0
		add_child(l)
	Build.motes(self, Vector3(0, SHAFT_TOP * 0.5, -43.0), Vector3(5.5, SHAFT_TOP * 0.5, 5.5), Color(0.5, 1.0, 0.9, 0.9), 160, 0.05, Vector3(0, 0.2, 0))


func _on_shaft_hit() -> void:
	Game.damage(1)
	if Game.health <= 0:
		return
	Game.say("Le moulinet te renvoie en arrière ! Ralentis le temps (B en VR, Q sur PC).", 4.0)
	player.call("respawn", player.get("spawn_point"), player.get("spawn_up"))


func _on_shaft_crystal() -> void:
	_shaft_crystals += 1
	if _shaft_crystals < 3:
		Game.say("Cristal de résonance brisé : %d / 3" % _shaft_crystals, 3.0)
		return
	Game.say("Le puits chante. La sortie s'ouvre vers le Désert inversé.", 5.0)
	_portal.activate()


func _on_gravity_changed(up: Vector3) -> void:
	if player == null or player.global_position.z > SHAFT_FRONT + 0.5:
		return
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func() -> void:
		player.set("spawn_point", player.global_position)
		player.set("spawn_up", up))
	if up.is_equal_approx(Vector3.RIGHT):
		Game.say("Tourne-toi vers le haut du mur et grimpe. Attention au moulinet : ralentis le temps.", 6.0)
	elif up.is_equal_approx(Vector3.FORWARD):
		Game.say("Continue à monter le long de ce mur, jusqu'à la plaque près du plafond.", 5.0)
	if up.y < -0.5 and not _shaft_drones:
		_shaft_drones = true
		Game.say("Tu marches au plafond du puits. Tranche les trois cristaux de résonance.", 5.0)
