class_name Depth
extends RefCounted

## Profondeur : couches lointaines de décor (îles, tours, mesas, modules…) qui s'estompent
## dans la brume de chaque monde, plus réglages de brume en hauteur pour le rendu PC.
## Appelé par main.gd après la construction du monde. Moitié moins d'objets sur Quest.


static func decorate(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	if world is WorldHeart:
		_heart(world, rng)
	elif world is WorldDesert:
		_desert(world, rng)
	elif world is WorldDepths:
		_depths(world, rng)
	elif world is WorldCity:
		_city(world, rng)
	elif world is WorldGarden:
		_garden(world, rng)


static func _count(n: int) -> int:
	return n / 2 if OS.has_feature("android") else n


static func _env(world: Node3D) -> Environment:
	for we in world.find_children("*", "WorldEnvironment", true, false):
		return (we as WorldEnvironment).environment
	return null


## Réglages de brume pour le rendu PC (lus par Quality.apply) : perspective aérienne, brume basse.
static func _fog_hint(world: Node3D, aerial: float, height: float, height_density: float) -> void:
	var env := _env(world)
	if env != null:
		env.set_meta("depth_fog", [aerial, height, height_density])


static func _multimesh(parent: Node, m: Mesh, transforms: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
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
	mmi.name = "CoucheLointaine"
	parent.add_child(mmi)
	return mmi


static func _ring_point(rng: RandomNumberGenerator, center: Vector3, r_min: float, r_max: float, y_min: float, y_max: float) -> Vector3:
	var a := rng.randf() * TAU
	var r := rng.randf_range(r_min, r_max)
	return center + Vector3(cos(a) * r, rng.randf_range(y_min, y_max), sin(a) * r)


# ---------------------------------------------------------------- Monde 1 : archipel céleste à perte de vue

static func _garden(world: Node3D, rng: RandomNumberGenerator) -> void:
	var cones: Array[Transform3D] = []
	var tops: Array[Transform3D] = []
	var spires: Array[Transform3D] = []
	var trees: Array[Transform3D] = []
	var center := Vector3(5, 0, -20)
	for layer in [[90.0, 170.0, 16, 5.0, 12.0, -30.0, 30.0], [190.0, 320.0, 22, 12.0, 26.0, -50.0, 55.0], [350.0, 540.0, 20, 24.0, 48.0, -70.0, 80.0]]:
		for i in range(_count(int(layer[2]))):
			var pos := _ring_point(rng, center, layer[0], layer[1], layer[5], layer[6])
			var r := rng.randf_range(layer[3], layer[4])
			var spin := Basis(Vector3.UP, rng.randf() * TAU)
			cones.append(Transform3D(spin * Basis.from_scale(Vector3(r, r * rng.randf_range(0.9, 1.5), r)), pos))
			tops.append(Transform3D(spin * Basis.from_scale(Vector3(r * 1.02, r * 0.08, r * 1.02)), pos + Vector3(0, r * 0.5, 0)))
			if rng.randf() < 0.45:
				var h := r * rng.randf_range(0.8, 2.2)
				spires.append(Transform3D(Basis.from_scale(Vector3(r * 0.12, h, r * 0.12)), pos + Vector3(rng.randf_range(-0.4, 0.4) * r, r * 0.5 + h * 0.5, rng.randf_range(-0.4, 0.4) * r)))
			for k in range(rng.randi_range(0, 3)):
				var tp := pos + Vector3(rng.randf_range(-0.6, 0.6) * r, r * 0.55, rng.randf_range(-0.6, 0.6) * r)
				var ts := r * rng.randf_range(0.12, 0.22)
				trees.append(Transform3D(Basis.from_scale(Vector3(ts * 1.4, ts * 0.6, ts * 1.4)), tp + Vector3(0, ts, 0)))
	# Cône inversé (pointe en bas), dessus plat, flèches blanches, frondaisons roses
	_multimesh(world, Build.cyl_mesh(1.0, 0.0, 1.0, 7), cones, Palette.rock("far_isle", Color(0.62, 0.56, 0.72), Color(0.86, 0.8, 0.9)))
	_multimesh(world, Build.cyl_mesh(1.0, 1.0, 1.0, 14), tops, Palette.solid(Color(0.97, 0.95, 1.0), 0.5))
	_multimesh(world, Build.cyl_mesh(0.3, 1.0, 1.0, 6), spires, Palette.polished(Color(0.98, 0.98, 1.0), 0.2, 0.1))
	_multimesh(world, Build.sphere_mesh(1.0, 8, 4), trees, Palette.leaf(Color(1.0, 0.32, 0.4)))
	_fog_hint(world, 0.7, -18.0, 0.06)


# ---------------------------------------------------------------- Monde 2 : la métropole s'étend jusqu'à l'horizon

static func _city(world: Node3D, rng: RandomNumberGenerator) -> void:
	var towers: Array[Transform3D] = []
	var lights: Array[Transform3D] = []
	var center := Vector3(-15, 0, -5)
	for layer in [[110.0, 200.0, 34, 8.0, 18.0, -45.0, 0.0], [210.0, 330.0, 44, 12.0, 26.0, -30.0, 25.0], [340.0, 480.0, 40, 16.0, 34.0, -10.0, 55.0]]:
		for i in range(_count(int(layer[2]))):
			var top_y := rng.randf_range(layer[5], layer[6])
			var base := _ring_point(rng, center, layer[0], layer[1], 0.0, 0.0)
			var w := rng.randf_range(layer[3], layer[4])
			var d := w * rng.randf_range(0.6, 1.4)
			var h := top_y + 160.0
			towers.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(w, h, d)), Vector3(base.x, top_y - h * 0.5, base.z)))
			if rng.randf() < 0.5:
				lights.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.2)), Vector3(base.x, top_y + 1.5, base.z)))
	var win := Palette.windows("far_city", Color(0.16, 0.17, 0.26), 0.32)
	_multimesh(world, Build.box_mesh(Vector3.ONE), towers, win)
	_multimesh(world, Build.sphere_mesh(1.0, 6, 3), lights, Palette.glow(Color(1.0, 0.25, 0.2), 2.4))
	_fog_hint(world, 0.6, -12.0, 0.05)


# ---------------------------------------------------------------- Monde 3 : le gouffre a un fond, très loin

static func _depths(world: Node3D, rng: RandomNumberGenerator) -> void:
	var columns: Array[Transform3D] = []
	var crystals: Array[Transform3D] = []
	var deep: Array[Transform3D] = []
	for i in range(_count(26)):
		var top := rng.randf_range(-70.0, -10.0)
		var r := rng.randf_range(0.5, 1.6)
		var pos := Vector3(rng.randf_range(-7.0, 7.0), top, rng.randf_range(-19.0, -1.0))
		var h := 140.0 + top
		columns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 140.0, r)), Vector3(pos.x, top - 70.0, pos.z)))
		Build.crystal_cluster_transforms(rng, pos, Vector3.UP, r * 1.4, crystals)
	for i in range(_count(40)):
		var p := Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(-110.0, -25.0), rng.randf_range(-20.0, 0.0))
		var s := rng.randf_range(0.25, 0.8)
		deep.append(Transform3D(Basis.from_scale(Vector3(s, s * 2.0, s)), p))
	_multimesh(world, Build.cyl_mesh(0.7, 1.0, 1.0, 7), columns, Palette.rock("abyss", Color(0.16, 0.12, 0.3), Color(0.36, 0.3, 0.56), Color(0.62, 0.32, 1.0), 0.5))
	_multimesh(world, Build.octahedron(0.5, 1.6), crystals, Palette.crystal("abyss_c", Color(0.62, 0.32, 1.0)))
	_multimesh(world, Build.octahedron(0.5, 1.0), deep, Palette.glow(Color(0.25, 1.0, 0.85), 2.6))
	_fog_hint(world, 0.0, -14.0, 0.08)


# ---------------------------------------------------------------- Monde 4 : mesas sur la mer de dunes

static func _desert(world: Node3D, rng: RandomNumberGenerator) -> void:
	var mesas: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var center := Vector3(0, -78, -40)
	for layer in [[110.0, 220.0, 18, 10.0, 24.0, 18.0, 60.0], [240.0, 400.0, 22, 18.0, 40.0, 30.0, 90.0]]:
		for i in range(_count(int(layer[2]))):
			var base := _ring_point(rng, center, layer[0], layer[1], 0.0, 0.0)
			var r := rng.randf_range(layer[3], layer[4])
			var h := rng.randf_range(layer[5], layer[6])
			var spin := Basis(Vector3.UP, rng.randf() * TAU)
			mesas.append(Transform3D(spin * Basis.from_scale(Vector3(r, h, r)), base + Vector3(0, h * 0.5, 0)))
			caps.append(Transform3D(spin * Basis.from_scale(Vector3(r * 1.08, 1.2, r * 1.08)), base + Vector3(0, h, 0)))
	var stone := Palette.rock("far_mesa", Color(0.36, 0.2, 0.1), Color(0.72, 0.48, 0.28), Color(1.0, 0.55, 0.12), 0.25)
	_multimesh(world, Build.cyl_mesh(0.85, 1.0, 1.0, 8), mesas, stone)
	_multimesh(world, Build.cyl_mesh(1.0, 0.92, 1.0, 8), caps, Palette.solid(Color(0.86, 0.66, 0.42), 0.8))
	_fog_hint(world, 0.6, -40.0, 0.04)


# ---------------------------------------------------------------- Monde 5 : la station continue dans le noir

static func _heart(world: Node3D, rng: RandomNumberGenerator) -> void:
	var modules: Array[Transform3D] = []
	var beacons: Array[Transform3D] = []
	var beams: Array[Transform3D] = []
	var center := Vector3(0, 7, -80)
	for layer in [[150.0, 260.0, 26, 6.0, 16.0], [280.0, 420.0, 30, 10.0, 26.0]]:
		for i in range(_count(int(layer[2]))):
			var pos := _ring_point(rng, center, layer[0], layer[1], -90.0, 90.0)
			var s := rng.randf_range(layer[3], layer[4])
			var size := Vector3(s, s * rng.randf_range(0.8, 2.5), s * rng.randf_range(0.6, 1.4))
			var b := Basis(Vector3.UP, rng.randf() * TAU)
			modules.append(Transform3D(b * Basis.from_scale(size), pos))
			beacons.append(Transform3D(Basis.from_scale(Vector3.ONE * s * 0.08), pos + Vector3(0, size.y * 0.5 + s * 0.1, 0)))
			if rng.randf() < 0.4:
				var len := s * rng.randf_range(3.0, 6.0)
				beams.append(Transform3D(b * Basis.from_scale(Vector3(s * 0.08, s * 0.08, len)), pos + b.z * (len * 0.5 + size.z * 0.5)))
	var win := Palette.windows("far_station", Color(0.7, 0.75, 0.84), 0.4)
	win.set_shader_parameter("lit_a", Color(0.3, 0.65, 1.0))
	win.set_shader_parameter("lit_b", Color(1.0, 1.0, 1.0))
	_multimesh(world, Build.box_mesh(Vector3.ONE), modules, win)
	_multimesh(world, Build.sphere_mesh(1.0, 6, 3), beacons, Palette.glow(Color(0.4, 0.75, 1.0), 3.0))
	_multimesh(world, Build.box_mesh(Vector3.ONE), beams, Palette.solid(Color(0.85, 0.88, 0.95), 0.4))
	# Brouillard spatial très léger : les modules lointains bleuissent et s'enfoncent dans le noir
	var env := _env(world)
	if env != null and not env.fog_enabled:
		env.fog_enabled = true
		env.fog_light_color = Color(0.03, 0.06, 0.14)
		env.fog_density = 0.0035
		env.fog_sky_affect = 0.0
