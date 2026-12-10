class_name WorldGarden
extends AetherWorld

## Monde 1 — Les Jardins célestes.
## Boucle : explorer, apprendre la télékinésie, poser 3 cristaux, affronter les drones,
## traverser le portail.

const SPAWN := Vector3(0, 0.1, 7.0)

var _pedestals_done := 0
var _drones_left := 0
var _bridge: Array[Node3D] = []
var _portal: Portal
var _crystal: MeshInstance3D
var _bridge_open := false
var _cage_open := false

# Deuxième zone : le Jardin des cascades
const CASCADE := Vector3(19.0, 0, -38.0)
var _bridge2: Array[Node3D] = []
var _rings: Array[Dictionary] = []
var _rings_done := 0
var _zone2_drones := 0
var _zone2_started := false


func build(p: Node3D) -> void:
	player = p
	_build_environment()
	_build_main_island()
	_build_temple()
	_build_puzzle()
	_build_bridge_and_portal()
	_build_far_world()
	_build_clouds()
	# Pétales rouges qui tombent des arbres, poussière d'Aether autour du sanctuaire
	Build.motes(self, Vector3(0, 5.0, 0), Vector3(12.0, 3.0, 12.0), Color(0.9, 0.18, 0.25, 0.95), 140, 0.07, Vector3(0.15, -0.22, 0.05), 14.0, false)
	Build.motes(self, Vector3(0, 4.0, -8.0), Vector3(5.0, 4.0, 3.0), Color(0.6, 0.95, 1.0, 0.9), 70, 0.04)


func get_spawn() -> Vector3:
	return SPAWN


func get_title() -> String:
	return "Monde 1 — Les Jardins célestes"


func _process(delta: float) -> void:
	if _crystal != null:
		_crystal.rotate_y(delta * 0.6)


# ---------------------------------------------------------------- Ambiance

func _build_environment() -> void:
	var mobile := OS.has_feature("android")

	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.2, 0.36, 0.8)
	sky_mat.sky_horizon_color = Color(1.0, 0.62, 0.66)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = Color(1.0, 0.72, 0.78)
	sky_mat.ground_bottom_color = Color(0.62, 0.5, 0.75)
	sky_mat.sun_angle_max = 25.0
	sky_mat.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.ambient_light_color = Color(1.0, 0.94, 0.92)
	env.ambient_light_sky_contribution = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.98, 0.7, 0.78)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	env.glow_enabled = not mobile
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.12

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.78)
	sun.light_energy = 1.5
	sun.rotation_degrees = Vector3(-32, 150, 0)
	sun.shadow_opacity = 0.75
	sun.shadow_enabled = not mobile
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	# Lune pâle et grande planète bleue (comme dans l'illustration)
	Build.mesh(self, Build.sphere_mesh(9.0, 20, 10), Palette.glow(Color(0.92, 0.9, 1.0), 0.95), Vector3(110, 150, -250))
	var planet := Build.mesh(self, Build.sphere_mesh(190.0, 48, 24), Palette.planet(), Vector3(-90, 120, -430))
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.rotation_degrees = Vector3(20, 30, 0)
	var ring := Build.mesh(self, Build.torus_mesh(235.0, 243.0, 96, 4), Palette.ghost(Color(0.85, 0.92, 1.0), 0.3), Vector3(-90, 120, -430), Vector3(72, 20, 10))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- Île principale

func _build_main_island() -> void:
	Build.island(self, Vector3.ZERO, 12.0, 14.0, Palette.CYAN)

	# Dallage : joints entre les grandes dalles polies
	var groove := Palette.solid(Palette.GROOVE, 0.5)
	for k in range(-5, 6):
		var x := float(k) * 2.0 + 1.0
		if absf(x) < 11.5:
			var chord := 2.0 * sqrt(144.0 - x * x) - 0.6
			Build.mesh(self, Build.box_mesh(Vector3(0.03, 0.006, chord)), groove, Vector3(x, 0.003, 0))
			Build.mesh(self, Build.box_mesh(Vector3(chord, 0.006, 0.03)), groove, Vector3(0, 0.003, x))

	# Lignes de néon
	for i in range(-2, 3):
		if i != 0:
			Build.mesh(self, Build.box_mesh(Vector3(0.06, 0.02, 20.0)), Palette.glow(Palette.CYAN, 1.6), Vector3(i * 3.0, 0.01, 0))
	Build.mesh(self, Build.box_mesh(Vector3(0.08, 0.02, 24.0)), Palette.glow(Palette.PEACH, 1.6), Vector3(0, 0.012, -1.0))
	Build.mesh(self, Build.box_mesh(Vector3(20.0, 0.02, 0.06)), Palette.glow(Palette.CYAN, 1.6), Vector3(0, 0.01, 3.5))
	Build.mesh(self, Build.torus_mesh(2.6, 2.7, 40, 4), Palette.glow(Palette.ROSE, 1.3), Vector3(0, 0.02, 0))

	# Arbres rouges sur le pourtour
	var tree_spots := [
		Vector3(-9, 0, 4), Vector3(9.5, 0, 3), Vector3(-9.2, 0, -5.2), Vector3(9.4, 0, -4.8),
		Vector3(-4, 0, 9.5), Vector3(5, 0, 9), Vector3(10.5, 0, -1), Vector3(-10.5, 0, -2),
	]
	for i in range(tree_spots.size()):
		Build.tree(self, tree_spots[i], 0.9 + 0.25 * float(i % 3))

	# Cascades qui tombent du bord de l'île
	for spot in [Vector3(-11.7, -6.0, -4.0), Vector3(11.6, -6.0, 5.0), Vector3(3.0, -6.0, 11.7)]:
		var fall := Build.mesh(self, Build.box_mesh(Vector3(1.4, 12.0, 0.15)), Palette.ghost(Color(0.75, 0.95, 1.0), 0.55), spot)
		fall.look_at_from_position(spot, Vector3(0, spot.y, 0), Vector3.UP)

	# Bancs / murets blancs
	Build.solid_box(self, Vector3(2.4, 0.5, 0.6), Vector3(-6.5, 0.25, 6.5), Palette.solid(Palette.WHITE, 0.4), Vector3(0, 30, 0))
	Build.solid_box(self, Vector3(2.4, 0.5, 0.6), Vector3(6.5, 0.25, 6.0), Palette.solid(Palette.WHITE, 0.4), Vector3(0, -30, 0))


# ---------------------------------------------------------------- Sanctuaire

func _build_temple() -> void:
	var temple := Node3D.new()
	temple.position = Vector3(0, 0, -8.5)
	add_child(temple)
	var white := Palette.solid(Palette.WHITE, 0.3)

	# Marches
	for i in range(3):
		Build.solid_box(temple, Vector3(9.0 - i * 1.2, 0.07, 2.6 - i * 0.5), Vector3(0, 0.035 + i * 0.07, 0.6 - i * 0.1), white)

	# Piliers et tours
	var heights := [5.0, 7.5, 9.5, 7.5, 5.0]
	var xs := [-4.2, -2.8, 0.0, 2.8, 4.2]
	for i in range(5):
		if i == 2:
			continue
		var h: float = heights[i]
		Build.solid_box(temple, Vector3(0.8, h, 0.8), Vector3(xs[i], h * 0.5, -0.4), white)
		Build.mesh(temple, Build.box_mesh(Vector3(0.06, h * 0.8, 0.82)), Palette.glow(Palette.CYAN, 1.4), Vector3(xs[i], h * 0.5, -0.4))
	# Linteau
	Build.solid_box(temple, Vector3(6.4, 0.5, 1.0), Vector3(0, 6.2, -0.4), white)
	Build.mesh(temple, Build.box_mesh(Vector3(6.0, 0.05, 1.02)), Palette.glow(Palette.CYAN, 1.5), Vector3(0, 5.95, -0.4))

	# Arche monumentale : anneau de pierre blanche, néon pêche à l'intérieur
	var arch_white := Palette.polished(Palette.WHITE, 0.25, 0.15)
	Build.mesh(temple, Build.torus_mesh(7.2, 8.8, 72, 4), arch_white, Vector3(0, 6.0, -1.8), Vector3(90, 0, 45))
	Build.mesh(temple, Build.torus_mesh(7.05, 7.3, 72, 4), Palette.glow(Palette.PEACH, 2.0), Vector3(0, 6.0, -1.8), Vector3(90, 0, 0))
	Build.mesh(temple, Build.torus_mesh(8.75, 8.9, 72, 4), Palette.glow(Palette.CYAN, 1.6), Vector3(0, 6.0, -1.8), Vector3(90, 0, 0))

	# Flèches de la cité autour du sanctuaire
	var spires := [
		[Vector3(-5.6, 0, -0.8), 1.0, 11.0], [Vector3(5.6, 0, -0.8), 1.0, 11.5],
		[Vector3(-7.4, 0, 0.4), 0.8, 7.5], [Vector3(7.4, 0, 0.4), 0.8, 8.0],
		[Vector3(-3.6, 0, -1.8), 0.7, 13.5], [Vector3(3.6, 0, -1.8), 0.7, 14.0],
	]
	for sp in spires:
		Build.spire(temple, sp[0], sp[1], sp[2], Palette.CYAN)

	# Cristal d'Aether et faisceau vers le ciel
	_crystal = Build.mesh(temple, Build.octahedron(0.9, 1.3), Palette.glow(Color(0.55, 0.95, 1.0), 1.6), Vector3(0, 8.2, -0.4))
	Build.mesh(temple, Build.cyl_mesh(0.12, 0.12, 80.0, 8), Palette.ghost(Palette.CYAN, 0.35), Vector3(0, 48.0, -0.4))
	var light := OmniLight3D.new()
	light.light_color = Palette.CYAN
	light.light_energy = 2.0
	light.omni_range = 9.0
	light.position = Vector3(0, 7.5, 0.5)
	temple.add_child(light)


# ---------------------------------------------------------------- Énigme de télékinésie

func _build_puzzle() -> void:
	var spots := [Vector3(-4.0, 0, -2.0), Vector3(4.0, 0, -2.0), Vector3(0, 0, 2.2)]
	for s in spots:
		var ped := Pedestal.new()
		ped.position = s
		add_child(ped)
		ped.activated.connect(_on_pedestal)

	# Cristal 1 : îlot à gauche, à attirer par-dessus le vide
	Build.island(self, Vector3(-21.0, 1.0, 1.0), 2.4, 4.0, Palette.ROSE)
	Build.tree(self, Vector3(-21.8, 1.0, 0.0), 0.7)
	_spawn_cube(Vector3(-20.6, 1.5, 1.6))

	# Cristal 2 : îlot à droite, plus haut
	Build.island(self, Vector3(20.0, 3.0, -5.0), 2.4, 4.0, Palette.ROSE)
	_spawn_cube(Vector3(20.0, 3.5, -5.0))

	# Cristal 3 : enfermé derrière une membrane d'énergie (à trancher avec la lame)
	var cage_center := Vector3(-7.5, 0, 0.5)
	Build.solid_box(self, Vector3(2.6, 0.2, 2.6), cage_center + Vector3(0, 0.1, 0), Palette.solid(Palette.STONE, 0.8))
	for corner in [Vector3(-1.2, 0, -1.2), Vector3(1.2, 0, -1.2), Vector3(-1.2, 0, 1.2), Vector3(1.2, 0, 1.2)]:
		Build.solid_box(self, Vector3(0.25, 2.2, 0.25), cage_center + corner + Vector3(0, 1.1, 0), Palette.solid(Palette.WHITE, 0.3))
	Build.solid_box(self, Vector3(2.7, 0.25, 2.7), cage_center + Vector3(0, 2.3, 0), Palette.solid(Palette.WHITE, 0.3))
	var sides := [
		[Vector3(0, 1.2, -1.2), Vector3(2.2, 2.0, 0.06)],
		[Vector3(0, 1.2, 1.2), Vector3(2.2, 2.0, 0.06)],
		[Vector3(-1.2, 1.2, 0), Vector3(0.06, 2.0, 2.2)],
		[Vector3(1.2, 1.2, 0), Vector3(0.06, 2.0, 2.2)],
	]
	var walls: Array[AetherBarrier] = []
	for side in sides:
		var b := AetherBarrier.new()
		b.position = cage_center + side[0]
		add_child(b)
		b.setup(side[1])
		walls.append(b)
	for w in walls:
		w.cut.connect(_on_cage_cut.bind(walls))
	_spawn_cube(cage_center + Vector3(0, 0.6, 0))


func _spawn_cube(pos: Vector3) -> void:
	var c := AetherCube.new()
	c.position = pos
	add_child(c)


func _on_cage_cut(walls: Array[AetherBarrier]) -> void:
	if _cage_open:
		return
	_cage_open = true
	for w in walls:
		if is_instance_valid(w):
			w.blade_hit(10.0)
	Game.say("La membrane cède. La lame tranche l'énergie.", 3.0)


func _on_pedestal() -> void:
	_pedestals_done += 1
	if _pedestals_done < 3:
		Game.say("Socle activé : %d / 3" % _pedestals_done, 3.0)
		return
	Game.say("Les trois socles résonnent. Un pont de lumière se forme…", 5.0)
	_open_bridge()


# ---------------------------------------------------------------- Pont, gardiens et portail

func _build_bridge_and_portal() -> void:
	for i in range(9):
		var seg := Node3D.new()
		seg.position = Vector3(0, -30.0, -12.5 - i * 2.0)
		add_child(seg)
		Build.solid_box(seg, Vector3(2.4, 0.25, 2.0), Vector3(0, -0.125, 0), Palette.solid(Palette.WHITE, 0.3))
		Build.mesh(seg, Build.box_mesh(Vector3(0.06, 0.03, 2.0)), Palette.glow(Palette.CYAN, 1.5), Vector3(-1.15, 0.01, 0))
		Build.mesh(seg, Build.box_mesh(Vector3(0.06, 0.03, 2.0)), Palette.glow(Palette.CYAN, 1.5), Vector3(1.15, 0.01, 0))
		seg.visible = false
		_bridge.append(seg)

	Build.island(self, Vector3(0, 0, -34.0), 6.0, 8.0, Palette.ROSE)
	Build.tree(self, Vector3(-3.5, 0, -36.0), 1.0)
	Build.tree(self, Vector3(3.8, 0, -32.5), 0.8)
	_build_citadel(Vector3(0, -4.0, -78.0))
	_build_cascades()


func _open_bridge() -> void:
	if _bridge_open:
		return
	_bridge_open = true
	for i in range(_bridge.size()):
		var seg := _bridge[i]
		var final_pos := Vector3(0, 0, -12.5 - i * 2.0)
		seg.position = final_pos + Vector3(0, -6.0, 0)
		seg.visible = true
		var tw := create_tween()
		tw.tween_interval(0.25 * i)
		tw.tween_property(seg, "position", final_pos, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(3.5).timeout.connect(_wake_guardians)


func _wake_guardians() -> void:
	Game.say("Des gardiens s'éveillent ! Bouclier (main gauche) pour renvoyer leurs tirs, lame pour frapper.", 6.0)
	var spots := [Vector3(-4, 3.5, -30.0), Vector3(4, 4.0, -31.0)]
	_drones_left = spots.size()
	for s in spots:
		var d := Drone.new()
		d.position = s
		add_child(d)
		d.target = player.call("get_head") as Node3D
		d.awake = true
		d.destroyed.connect(_on_drone_destroyed)


func _on_drone_destroyed() -> void:
	_drones_left -= 1
	if _drones_left > 0:
		Game.say("Gardien détruit. Encore %d." % _drones_left, 3.0)
		return
	Game.say("Les gardiens sont tombés. Un sentier de lumière s'ouvre vers le Jardin des cascades, à droite.", 6.0)
	_open_bridge2()


func _on_portal_entered() -> void:
	finished.emit()


# ---------------------------------------------------------------- Zone 2 : le Jardin des cascades

func _build_cascades() -> void:
	# Sentier de lumière (caché) entre l'île du portail et le jardin
	for i in range(5):
		var seg := Node3D.new()
		seg.position = Vector3(6.6 + i * 1.9, -30.0, -35.2 - i * 0.5)
		add_child(seg)
		Build.solid_box(seg, Vector3(2.0, 0.25, 2.2), Vector3(0, -0.125, 0), Palette.solid(Palette.WHITE, 0.3))
		Build.mesh(seg, Build.box_mesh(Vector3(2.0, 0.03, 0.06)), Palette.glow(Palette.ROSE, 1.5), Vector3(0, 0.01, -1.05))
		Build.mesh(seg, Build.box_mesh(Vector3(2.0, 0.03, 0.06)), Palette.glow(Palette.ROSE, 1.5), Vector3(0, 0.01, 1.05))
		seg.visible = false
		_bridge2.append(seg)

	Build.island(self, CASCADE, 8.0, 10.0, Palette.CYAN)
	Build.tree(self, CASCADE + Vector3(-4.5, 0, 3.5), 1.1)
	Build.tree(self, CASCADE + Vector3(5.0, 0, 2.5), 0.9)
	Build.tree(self, CASCADE + Vector3(3.0, 0, -5.5), 1.2)
	Build.mesh(self, Build.torus_mesh(2.0, 2.1, 40, 4), Palette.glow(Palette.CYAN, 1.3), CASCADE + Vector3(0, 0.02, 0))

	# Rochers suspendus d'où tombent les cascades infinies
	var cliff := Palette.rock("island", Color(0.48, 0.45, 0.5), Color(0.78, 0.75, 0.76), Palette.CYAN, 0.0, 0.25)
	var water := Palette.waterfall()
	for spec in [[Vector3(9.5, 9.0, -2.0), 2.2], [Vector3(-3.0, 12.0, -10.5), 2.8], [Vector3(8.0, 7.0, -9.0), 1.8]]:
		var top: Vector3 = CASCADE + spec[0]
		var r: float = spec[1]
		Build.mesh(self, Build.cyl_mesh(r, r * 0.2, r * 2.0, 9), cliff, top + Vector3(0, -r, 0))
		Build.mesh(self, Build.cyl_mesh(r * 1.02, r * 1.02, 0.4, 9), Palette.polished(Palette.WHITE), top + Vector3(0, 0.2, 0))
		Build.tree(self, top + Vector3(0, 0.4, 0), r * 0.35)
		var q := QuadMesh.new()
		q.size = Vector2(r * 0.9, 70.0)
		var fall := Build.mesh(self, q, water, top + Vector3(0, -35.0, r * 0.55))
		fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fall.look_at_from_position(fall.position, fall.position + (fall.position - CASCADE) * Vector3(1, 0, 1), Vector3.UP)
		Build.motes(self, top + Vector3(0, -6.0, r * 0.55), Vector3(r * 0.6, 4.0, 0.6), Color(0.85, 0.97, 1.0, 0.7), 40, 0.12, Vector3(0, -1.5, 0), 4.0)

	# Trois anneaux suspendus au-dessus du vide : y faire passer le cristal par télékinésie
	for spec in [[Vector3(11.0, 2.5, 3.0), Vector3(1, 0, 0.3)], [Vector3(2.0, 4.0, -11.0), Vector3(0.2, 0, -1)], [Vector3(-10.5, 6.0, -3.0), Vector3(-1, 0, -0.2)]]:
		var pos: Vector3 = CASCADE + spec[0]
		var n: Vector3 = (spec[1] as Vector3).normalized()
		var ring := Node3D.new()
		ring.position = pos
		add_child(ring)
		ring.look_at(pos + n, Vector3.UP)
		var mat := Palette.unique_glow(Palette.ROSE, 1.2)
		Build.mesh(ring, Build.torus_mesh(0.95, 1.15, 40, 6), Palette.polished(Palette.WHITE), Vector3.ZERO, Vector3(90, 0, 0))
		Build.mesh(ring, Build.torus_mesh(0.88, 0.96, 40, 4), mat, Vector3.ZERO, Vector3(90, 0, 0))
		_rings.append({"node": ring, "mat": mat, "done": false})

	var c := AetherCube.new()
	c.tint = Palette.ROSE
	c.placed_color = Palette.CYAN
	c.position = CASCADE + Vector3(-1.5, 1.0, 1.5)
	add_child(c)
	var ped := Build.solid_box(self, Vector3(0.8, 0.5, 0.8), CASCADE + Vector3(-1.5, 0.25, 1.5), Palette.solid(Palette.WHITE, 0.3))
	ped.name = "SocleCascade"

	_portal = Portal.new()
	_portal.position = CASCADE + Vector3(0, 0, -6.0)
	add_child(_portal)
	_portal.set_player(player)
	_portal.entered.connect(_on_portal_entered)


func _open_bridge2() -> void:
	for i in range(_bridge2.size()):
		var seg := _bridge2[i]
		var final_pos := Vector3(6.6 + i * 1.9, 0, -35.2 - i * 0.5)
		seg.position = final_pos + Vector3(0, -6.0, 0)
		seg.visible = true
		var tw := create_tween()
		tw.tween_interval(0.25 * i)
		tw.tween_property(seg, "position", final_pos, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(_delta: float) -> void:
	if _rings.is_empty() or player == null:
		return
	if not _zone2_started and player.global_position.distance_to(CASCADE) < 7.0:
		_zone2_started = true
		Game.say("Le Jardin des cascades. Fais passer le cristal rose à travers les trois anneaux, par télékinésie.", 7.0)
	for cube in get_tree().get_nodes_in_group("aether_cube"):
		var c := cube as Node3D
		for r in _rings:
			if r["done"]:
				continue
			var ring := r["node"] as Node3D
			if c.global_position.distance_to(ring.global_position) < 0.85:
				r["done"] = true
				(r["mat"] as StandardMaterial3D).albedo_color = Palette.CYAN * 2.4
				Sfx.play_at("chime", ring.global_position, 0.0)
				_rings_done += 1
				if _rings_done < 3:
					Game.say("Anneau éveillé : %d / 3" % _rings_done, 3.0)
				else:
					_wake_cascade_guardians()


func _wake_cascade_guardians() -> void:
	Game.say("Les cascades se figent… Une sentinelle et ses drones descendent du ciel !", 5.0)
	var s := Sentinel.new()
	s.position = CASCADE + Vector3(0, 0, -3.0)
	s.color = Palette.ROSE
	s.target = player.call("get_head") as Node3D
	add_child(s)
	s.destroyed.connect(_on_cascade_enemy_down)
	_zone2_drones = 1
	for spot in [Vector3(-4, 4.0, 0), Vector3(4, 4.5, -1), Vector3(0, 5.0, 4)]:
		var d := Drone.new()
		d.position = CASCADE + spot
		add_child(d)
		d.target = player.call("get_head") as Node3D
		d.awake = true
		d.destroyed.connect(_on_cascade_enemy_down)
		_zone2_drones += 1


func _on_cascade_enemy_down() -> void:
	_zone2_drones -= 1
	if _zone2_drones > 0:
		Game.say("Encore %d." % _zone2_drones, 2.5)
		return
	Game.say("Le jardin retrouve son calme. Le portail s'éveille.", 5.0)
	_portal.activate()


# ---------------------------------------------------------------- Lointain

## Citadelle de l'Aether au loin, dans l'axe du portail.
func _build_citadel(center: Vector3) -> void:
	var root := Build.island(self, center, 16.0, 22.0, Palette.CYAN)
	var heights := [16.0, 22.0, 28.0, 36.0, 28.0, 22.0, 16.0]
	for i in range(heights.size()):
		var x := (float(i) - 3.0) * 3.2
		Build.spire(root, Vector3(x, 0, -4.0 + absf(x) * 0.35), 1.8, heights[i], Palette.CYAN if i % 2 == 0 else Palette.PEACH)
	for i in range(8):
		var a := TAU * float(i) / 8.0
		Build.spire(root, Vector3(cos(a) * 11.0, 0, sin(a) * 11.0), 1.1, 9.0 + 3.0 * float(i % 3), Palette.CYAN)
	Build.mesh(root, Build.octahedron(2.2, 3.2), Palette.glow(Color(0.55, 0.95, 1.0), 1.8), Vector3(0, 12.0, 4.0))
	Build.mesh(root, Build.cyl_mesh(0.5, 0.5, 260.0, 8), Palette.ghost(Color(0.7, 0.97, 1.0), 0.45), Vector3(0, 130.0, -4.0))
	Build.mesh(root, Build.torus_mesh(17.0, 19.0, 72, 4), Palette.polished(Palette.WHITE, 0.25, 0.15), Vector3(0, 14.0, -8.0), Vector3(90, 0, 45))
	Build.mesh(root, Build.torus_mesh(16.9, 17.3, 72, 4), Palette.glow(Palette.PEACH, 2.0), Vector3(0, 14.0, -8.0), Vector3(90, 0, 0))


func _build_far_world() -> void:
	var far := [
		[Vector3(-60, 8, -70), 9.0], [Vector3(55, -4, -90), 12.0], [Vector3(90, 12, 10), 8.0],
		[Vector3(-95, 2, 30), 10.0], [Vector3(20, 18, -150), 16.0], [Vector3(-40, -10, 90), 9.0],
	]
	var white := Palette.solid(Palette.WHITE, 0.4)
	for entry in far:
		var c: Vector3 = entry[0]
		var r: float = entry[1]
		var root := Node3D.new()
		root.position = c
		add_child(root)
		Build.mesh(root, Build.cyl_mesh(r, r, 0.8, 24), white, Vector3(0, -0.4, 0))
		Build.mesh(root, Build.cyl_mesh(r * 0.95, r * 0.12, r * 1.3, 10), Palette.solid(Palette.ROCK, 0.95), Vector3(0, -0.8 - r * 0.65, 0))
		Build.mesh(root, Build.torus_mesh(r - 0.3, r + 0.1, 32, 4), Palette.glow(Palette.CYAN, 1.3), Vector3.ZERO)
		for k in range(4):
			var a := TAU * float(k) / 4.0 + r
			var h := r * (1.0 + 0.6 * float(k % 2))
			var p := Vector3(cos(a), 0, sin(a)) * r * 0.45
			Build.mesh(root, Build.box_mesh(Vector3(r * 0.14, h, r * 0.14)), white, p + Vector3(0, h * 0.5, 0))
			Build.mesh(root, Build.box_mesh(Vector3(r * 0.02, h * 0.8, r * 0.145)), Palette.glow(Palette.ROSE if k % 2 == 0 else Palette.CYAN, 1.5), p + Vector3(0, h * 0.5, 0))
		Build.tree(root, Vector3(r * 0.6, 0, 0), r * 0.25)


func _build_clouds() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Build.sphere_mesh(1.0, 10, 5)
	mm.instance_count = 220
	var rng := RandomNumberGenerator.new()
	rng.seed = 2478
	for i in range(mm.instance_count):
		var a := rng.randf() * TAU
		var d := rng.randf_range(14.0, 160.0)
		var pos := Vector3(cos(a) * d, rng.randf_range(-24.0, -14.0), sin(a) * d)
		var s := rng.randf_range(5.0, 16.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.8, s * 0.4, s * 1.1))
		mm.set_instance_transform(i, Transform3D(basis, pos))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Palette.cloud()
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
