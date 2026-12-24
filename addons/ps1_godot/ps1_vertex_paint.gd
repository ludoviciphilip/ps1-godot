## Vertex-color painting helpers: the cheap tricks PS1 games used instead of real lighting detail.
## Paint is stored in the mesh's vertex colors; PS1 materials show it (use_vertex_color) and
## PS1Bake MULTIPLIES its light by it, so paint survives baking.
##
##   PS1VertexPaint.gradient($Level, Color(0.35, 0.33, 0.4), Color.WHITE, 0.0, 3.0)  # dark floors
##   await PS1VertexPaint.ambient_occlusion($Level)                              # corners, crevices
##   PS1VertexPaint.grime($Level, 0.2)                                           # dirt variation
##   PS1VertexPaint.clear($Level)
##
## Every helper works on a node and all MeshInstance3D below it (meta "ps1_no_paint" skips one).
## Meshes are made unique first, so painting one piece doesn't paint every copy of it.
## For levels, prefer the "Vertex paint" options of PS1BakedLevel/PS1GridLevel: the paint is
## applied when baking and stored in the bake cache (painted instanced pieces aren't saved
## in the level scene). Editor: 3D toolbar > "PS1 Paint" for meshes your scene owns.
@tool
class_name PS1VertexPaint
extends RefCounted

enum Blend { MULTIPLY, REPLACE }

## true = every paint call gives the mesh a NEW ArrayMesh (the editor uses it so undo can swap
## the old mesh back).
static var always_new := false

static func meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var all: Array = ([node] if node is MeshInstance3D else []) + node.find_children("*", "MeshInstance3D", true, false)
	for n in all:
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.has_meta("ps1_no_paint") or mi.has_meta("ps1_no_bake"):
			continue
		out.append(mi)
	return out

## Makes mi.mesh an ArrayMesh owned by this node (PrimitiveMeshes can't hold vertex colors) and
## returns it. Surface materials are kept.
static func own_mesh(mi: MeshInstance3D) -> ArrayMesh:
	var src := mi.mesh
	if not always_new and src is ArrayMesh and src.has_meta("ps1_painted_owner") and src.get_meta("ps1_painted_owner") == mi.get_instance_id():
		return src
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var prim := (src as ArrayMesh).surface_get_primitive_type(s) if src is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		out.add_surface_from_arrays(prim, src.surface_get_arrays(s))
		# per-surface overrides on the MeshInstance3D (PS1Gothic.build, multi-material meshes)
		# would be dropped when the mesh is swapped: carry them into the new mesh
		var ov := mi.get_surface_override_material(s) if s < mi.get_surface_override_material_count() else null
		out.surface_set_material(s, ov if ov else src.surface_get_material(s))
		if src is ArrayMesh:
			out.surface_set_name(s, (src as ArrayMesh).surface_get_name(s))
	out.set_meta("ps1_painted_owner", mi.get_instance_id())
	mi.mesh = out
	_enable_vertex_color(mi)
	return out

static func _enable_vertex_color(mi: MeshInstance3D) -> void:
	var mats: Array = [mi.material_override] if mi.material_override else []
	for s in mi.mesh.get_surface_count():
		mats.append(mi.get_active_material(s))
	for m in mats:
		if m is ShaderMaterial and PS1Convert.is_ps1(m) and not m.get_shader_parameter("use_vertex_color"):
			m.set_shader_parameter("use_vertex_color", true)

## Calls f(world_pos, world_normal, old_color) -> Color for every vertex.
static func paint(node: Node, f: Callable) -> int:
	var count := 0
	for mi in meshes(node):
		count += paint_mesh(mi, f)
	return count

## paint() for one mesh.
static func paint_mesh(mi: MeshInstance3D, f: Callable) -> int:
	var count := 0
	if true:
		var m := own_mesh(mi)
		var xf := mi.global_transform
		var nb := xf.basis.inverse().transposed()
		var arrays := []
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nrm = arr[Mesh.ARRAY_NORMAL]
			var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
			if cols.size() != v.size():
				cols.resize(v.size())
				cols.fill(Color.WHITE)
			for i in v.size():
				var n: Vector3 = (nb * nrm[i]).normalized() if nrm != null and i < nrm.size() else Vector3.UP
				cols[i] = f.call(xf * v[i], n, cols[i])
			arr[Mesh.ARRAY_COLOR] = cols
			count += v.size()
			arrays.append([m.surface_get_primitive_type(s), arr, m.surface_get_material(s), m.surface_get_name(s)])
		m.clear_surfaces()
		for a in arrays:
			m.add_surface_from_arrays(a[0], a[1])
			var s := m.get_surface_count() - 1
			m.surface_set_material(s, a[2])
			m.surface_set_name(s, a[3])
	return count

static func _mix(old: Color, c: Color, blend: Blend) -> Color:
	return Color(old.r * c.r, old.g * c.g, old.b * c.b, old.a) if blend == Blend.MULTIPLY else Color(c.r, c.g, c.b, old.a)

static func fill(node: Node, color: Color, blend := Blend.REPLACE) -> int:
	return paint(node, func(_p, _n, old): return _mix(old, color, blend))

## Back to white (no paint).
static func clear(node: Node) -> int:
	return fill(node, Color.WHITE, Blend.REPLACE)

## World-space height gradient: `bottom` at y0 and below, `top` at y1 and above (stepped into
## `steps` bands, 0 = smooth). Classic use: darker floors and wall bases, like fog pooling.
static func gradient(node: Node, bottom: Color, top: Color, y0: float, y1: float, steps := 0, blend := Blend.MULTIPLY) -> int:
	return paint(node, func(p, _n, old):
		var t := clampf(inverse_lerp(y0, y1, p.y), 0.0, 1.0) if y1 != y0 else 1.0
		if steps > 0:
			t = floorf(t * steps + 0.5) / steps
		return _mix(old, bottom.lerp(top, t), blend))

## Grime: per-vertex brightness variation (hashed from the world position, so vertices shared by
## two faces/pieces get the same value: no seams). amount 0..1.
static func grime(node: Node, amount := 0.2, scale := 1.3, tint := Color(0.85, 0.8, 0.7), seed := 0) -> int:
	return paint(node, func(p, _n, old):
		var q: Vector3 = (p / scale).snapped(Vector3.ONE * 0.01)
		var h := float(hash(Vector3i(q * 100.0) + Vector3i(seed, seed * 7, seed * 13)) % 1000) / 1000.0
		var k := 1.0 - amount * h
		return _mix(old, Color.WHITE.lerp(tint, amount * h) * k, Blend.MULTIPLY))

## Broad patches of darker and lighter surface (world space, a few steps): breaks the sameness
## of a tiled texture without grain. amount 0..1, scale = patch size in meters.
static func mottle(node: Node, amount := 0.25, scale := 2.5, seed := 0, tint := Color(0.82, 0.84, 0.9)) -> int:
	var noise := _value_noise(scale, seed)
	return paint(node, func(p, _n, old):
		var t := roundf(clampf(noise.get_noise_3dv(p) * 1.8, -1.0, 1.0) * 2.0) / 2.0
		var c: Color = Color.WHITE.lerp(tint, maxf(-t, 0.0)) * (1.0 + amount * t)
		return _mix(old, c, Blend.MULTIPLY))

## Rising damp: `tint` from floor_y up to an uneven tide line around floor_y + height.
## irregular 0..1 = how much the line wanders. Floors keep their own color.
static func damp(node: Node, floor_y: float, height := 1.2, tint := Color(0.55, 0.6, 0.62), irregular := 0.7, scale := 1.6, seed := 5) -> int:
	var noise := _value_noise(scale, seed)
	return paint(node, func(p, n, old):
		if n.y > 0.8 or p.y < floor_y - 0.05:
			return old
		var top := maxf(height * (1.0 + irregular * noise.get_noise_3d(p.x, 0.0, p.z) * 2.0), 0.05)
		var t := clampf((p.y - floor_y) / top, 0.0, 1.0)
		return _mix(old, tint.lerp(Color.WHITE, smoothstep(0.55, 1.0, t)), Blend.MULTIPLY))

## Soot licked up the wall above flames: a tall oval of `tint` rising from each point.
static func soot(node: Node, points: PackedVector3Array, radius := 0.9, tint := Color(0.3, 0.27, 0.27)) -> int:
	return paint(node, func(p, _n, old):
		var k := 0.0
		for f in points:
			var d: Vector3 = p - f
			if d.y < -0.15 or d.y > radius * 3.0:
				continue
			var q := Vector2(d.x, d.z).length() / (radius * (0.55 + 0.3 * maxf(d.y, 0.0) / radius))
			k = maxf(k, (1.0 - clampf(q, 0.0, 1.0)) * (1.0 - clampf(d.y / (radius * 3.0), 0.0, 1.0)))
		return _mix(old, Color.WHITE.lerp(tint, clampf(k * 1.8, 0.0, 1.0)), Blend.MULTIPLY))

static func _value_noise(scale: float, seed: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 1.0 / maxf(scale, 0.01)
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n

## Ambient occlusion by raycasting a hemisphere at every vertex against the physics world
## (geometry needs collision shapes). Darkens corners, floor/wall joints, under props.
## Coroutine (waits a physics frame). strength 0..1, radius in meters.
## mask: physics layers that occlude (default 1 = static world; characters don't count).
static func ambient_occlusion(node: Node, radius := 1.2, strength := 0.6, samples := 12, tint := Color(0.75, 0.72, 0.85), mask := 1) -> int:
	var n3 := node as Node3D if node is Node3D else (node.find_children("*", "Node3D", true, false).front() if node.find_children("*", "Node3D", true, false).size() else null)
	if n3 == null:
		return 0
	await n3.get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = n3.get_world_3d().direct_space_state
	var dirs := _hemisphere(samples)
	var q := PhysicsRayQueryParameters3D.new()
	q.hit_back_faces = false
	q.collision_mask = mask
	var f := func(p, n, old):
		var basis: Basis = Basis(Quaternion(Vector3.UP, n)) if n.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
		var occ := 0.0
		for d in dirs:
			q.from = p + n * 0.03
			q.to = q.from + basis * d * radius
			var hit: Dictionary = space.intersect_ray(q)
			if hit:
				occ += 1.0 - (hit.position - q.from).length() / radius
		var a := clampf(occ / dirs.size() * 2.0 * strength, 0.0, 1.0)
		return _mix(old, Color.WHITE.lerp(tint * (1.0 - a * 0.5), a), Blend.MULTIPLY)
	# a frame every ~30 ms so loading screens keep moving
	var count := 0
	var t0 := Time.get_ticks_msec()
	var tree: SceneTree = n3.get_tree()
	for mi in meshes(node):
		if not is_instance_valid(mi) or not mi.is_inside_tree():
			continue   # freed while we waited (level regenerated, scene changed)
		count += paint_mesh(mi, f)
		if Time.get_ticks_msec() - t0 > PS1Bake.frame_budget_ms:
			await tree.process_frame
			if not is_instance_valid(n3) or not n3.is_inside_tree():
				return count
			t0 = Time.get_ticks_msec()
	return count

## Evenly spread cosine-weighted directions around +Y (deterministic: no noise between runs).
static func _hemisphere(n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ga := PI * (3.0 - sqrt(5.0))
	for i in n:
		var r := sqrt((i + 0.5) / n)
		var a := i * ga
		out.append(Vector3(r * cos(a), sqrt(maxf(0.0, 1.0 - r * r)), r * sin(a)))
	return out
