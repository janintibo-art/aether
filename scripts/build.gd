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
	solid_cylinder(root, radius, 0.5, Vector3(0, -0.25, 0), Palette.solid(Palette.WHITE, 0.35), 32)
	mesh(root, torus_mesh(radius - 0.12, radius + 0.04, 48, 4), Palette.glow(neon, 1.6), Vector3(0, 0.0, 0))
	mesh(root, cyl_mesh(radius * 0.98, radius * 0.15, depth, 12), Palette.solid(Palette.ROCK, 0.95), Vector3(0, -0.5 - depth * 0.5, 0))
	mesh(root, cyl_mesh(radius * 1.02, radius * 0.98, 0.35, 32), Palette.solid(Palette.STONE, 0.9), Vector3(0, -0.6, 0))
	return root


## Arbre rouge stylisé.
static func tree(parent: Node, pos: Vector3, scale_factor: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.scale = Vector3.ONE * scale_factor
	parent.add_child(root)
	mesh(root, cyl_mesh(0.12, 0.2, 2.2, 6), Palette.solid(Palette.TRUNK, 0.9), Vector3(0, 1.1, 0))
	mesh(root, cyl_mesh(0.05, 0.1, 1.0, 5), Palette.solid(Palette.TRUNK, 0.9), Vector3(0.35, 2.1, 0), Vector3(0, 0, -40))
	var leaf := Palette.solid(Palette.LEAF, 0.8)
	var leaf2 := Palette.solid(Palette.CORAL, 0.8)
	mesh(root, sphere_mesh(1.1, 10, 5), leaf, Vector3(0, 2.7, 0)).scale = Vector3(1.4, 0.55, 1.4)
	mesh(root, sphere_mesh(0.8, 10, 5), leaf2, Vector3(0.8, 2.5, 0.3)).scale = Vector3(1.3, 0.5, 1.2)
	mesh(root, sphere_mesh(0.7, 10, 5), leaf, Vector3(-0.6, 3.1, -0.4)).scale = Vector3(1.3, 0.5, 1.3)
