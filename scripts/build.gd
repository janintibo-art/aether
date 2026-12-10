class_name Build
extends RefCounted

## Petites fonctions pour construire le décor en code (géométrie simple, adaptée au Quest 3).

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_MOVABLE := 4
const LAYER_ENEMY := 8


static func mesh(parent: Node, m: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cyl_mesh(top: float, bottom: float, height: float, segments: int = 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segments
	c.rings = 1
	return c


static func sphere_mesh(radius: float, segments: int = 12, rings: int = 6) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segments
	s.rings = rings
	return s


static func torus_mesh(inner: float, outer: float, rings: int = 32, ring_segments: int = 8) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = rings
	t.ring_segments = ring_segments
	return t


## Octaèdre (le cristal d'Aether).
static func octahedron(radius: float, height: float) -> ArrayMesh:
	var top := Vector3(0, height, 0)
	var bottom := Vector3(0, -height, 0)
	var ring: Array[Vector3] = [
		Vector3(radius, 0, 0), Vector3(0, 0, radius), Vector3(-radius, 0, 0), Vector3(0, 0, -radius)
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(4):
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		st.add_vertex(top)
		st.add_vertex(b)
		st.add_vertex(a)
		st.add_vertex(bottom)
		st.add_vertex(a)
		st.add_vertex(b)
	st.generate_normals()
	return st.commit()


## Bloc solide : un StaticBody3D avec maillage et collision.
static func solid_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	parent.add_child(body)
	mesh(body, box_mesh(size), mat, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	return body


static func solid_cylinder(parent: Node, radius: float, height: float, pos: Vector3, mat: Material, segments: int = 24) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.position = pos
	parent.add_child(body)
	mesh(body, cyl_mesh(radius, radius, height, segments), mat, Vector3.ZERO)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	cs.shape = shape
	body.add_child(cs)
	return body


## Île flottante : plateau blanc, liseré néon et socle rocheux conique.
static func island(parent: Node, center: Vector3, radius: float, depth: float, neon: Color) -> Node3D:
	var root := Node3D.new()
	root.position = center
	parent.add_child(root)
	solid_cylinder(root, radius, 0.5, Vector3(0, -0.25, 0), Palette.polished(Palette.WHITE), 32)
	mesh(root, torus_mesh(radius - 0.16, radius + 0.04, 48, 4), Palette.glow(neon, 1.8), Vector3(0, 0.0, 0))
	mesh(root, torus_mesh(radius + 0.02, radius + 0.1, 48, 4), Palette.glow(neon, 1.4), Vector3(0, -0.45, 0))
	mesh(root, cyl_mesh(radius * 0.98, radius * 0.15, depth, 9), Palette.solid(Palette.ROCK, 0.95), Vector3(0, -0.5 - depth * 0.5, 0))
	mesh(root, cyl_mesh(radius * 0.55, radius * 0.05, depth * 0.6, 7), Palette.solid(Palette.ROCK.darkened(0.15), 0.95), Vector3(radius * 0.35, -0.5 - depth * 0.95, radius * 0.2))
	mesh(root, cyl_mesh(radius * 1.02, radius * 0.98, 0.35, 32), Palette.solid(Palette.STONE, 0.9), Vector3(0, -0.6, 0))
	return root


## Arbre rouge stylisé (feuillage en grappes, comme les érables de l'illustration).
static func tree(parent: Node, pos: Vector3, scale_factor: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_factor
	root.rotation.y = pos.x * 1.7 + pos.z * 0.9
	parent.add_child(root)
	var bark := Palette.solid(Palette.TRUNK, 0.9)
	mesh(root, cyl_mesh(0.1, 0.22, 2.0, 6), bark, Vector3(0, 1.0, 0), Vector3(0, 0, 6))
	mesh(root, cyl_mesh(0.05, 0.11, 1.4, 5), bark, Vector3(0.45, 2.1, 0.1), Vector3(0, 0, -48))
	mesh(root, cyl_mesh(0.05, 0.1, 1.3, 5), bark, Vector3(-0.4, 2.2, -0.15), Vector3(10, 0, 42))
	var colors := [Palette.LEAF, Palette.CORAL, Color(0.93, 0.24, 0.32), Palette.LEAF]
	var clusters := [
		Vector3(0, 2.9, 0), Vector3(1.0, 2.6, 0.3), Vector3(-0.9, 2.8, -0.4), Vector3(0.4, 3.3, -0.6),
		Vector3(-0.3, 3.2, 0.7), Vector3(1.5, 2.3, -0.4), Vector3(-1.4, 2.5, 0.3),
	]
	for i in range(clusters.size()):
		var c: Vector3 = clusters[i]
		var r := 0.55 + 0.12 * float(i % 3)
		var m := mesh(root, sphere_mesh(r, 9, 5), Palette.leaf(colors[i % colors.size()]), c)
		m.scale = Vector3(1.5, 0.6, 1.4)
		m.rotation.y = float(i) * 0.8


## Flèche blanche de la cité (tour fine à sommet pointu et liseré de néon).
static func spire(parent: Node, pos: Vector3, width: float, height: float, neon: Color) -> void:
	var white := Palette.polished(Palette.WHITE, 0.2, 0.2)
	mesh(parent, box_mesh(Vector3(width, height, width)), white, pos + Vector3(0, height * 0.5, 0))
	mesh(parent, cyl_mesh(0.0, width * 0.71, width * 2.2, 4), white, pos + Vector3(0, height + width * 1.1, 0), Vector3(0, 45, 0))
	mesh(parent, box_mesh(Vector3(width * 0.12, height * 0.85, width * 1.02)), Palette.glow(neon, 1.6), pos + Vector3(0, height * 0.5, 0))
