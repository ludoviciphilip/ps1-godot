## Dresses a crypt: the ready-made materials for every PS1Crypt surface plus one-line helpers
## for pieces, flames and lights. Put it under a PS1BakedLevel, build, then hand it the lights:
##
##   var kit := PS1CryptKit.new()
##   level.add_child(kit)
##   var g := kit.piece("stone")
##   g.box(Vector3(0, 1, -4), Vector3(6, 2, 0.5))
##   kit.add(g, "Wall")
##   kit.torch(Vector3(0, 2.3, -3.4), Vector3(0, 0, 1))      # iron arm, flame, light and soot
##   kit.candles(Vector3(1.5, 0, -3))                        # melted candles with their glow
##   level.lights = kit.lights
##   level.soot_points = kit.soot
##
## `materials` can be edited (tint, swap a texture) before building. `lights` are real lights in
## the tree: baked into the level, and still lighting the moving characters afterwards.
class_name PS1CryptKit
extends Node3D

const COOL := Color(0.45, 0.62, 1.0)
const CANDLE := Color(1.0, 0.5, 0.14)

var materials := {}
var lights: Array[Light3D] = []
## World positions above flames, for PS1BakedLevel.soot_points.
var soot := PackedVector3Array()
var _flames: Texture2D
var _far_particles: Array[Node] = []   # simulated on the CPU: asleep when far from the camera
var _particle_range := 16.0
var _wake := 0.0

func _init(materials_: Dictionary = {}) -> void:
	materials = materials_ if not materials_.is_empty() else default_materials()

static func default_materials() -> Dictionary:
	var stone := PS1Textures.crypt_stone()
	var carved := PS1Textures.carved_stone()
	var void_ := PS1Textures.flat(Color(0.035, 0.038, 0.052))
	return {
		stone = PS1.material(stone, Color(1.08, 0.99, 0.9)),
		vault = PS1.material(stone, Color(0.82, 0.8, 0.85)),
		floor = PS1.material(PS1Textures.crypt_floor(), Color(1.0, 0.97, 0.96)),
		rib = PS1.material(carved, Color(0.68, 0.62, 0.57)),
		arch = PS1.material(carved, Color(0.72, 0.68, 0.65)),
		trim = PS1.material(carved, Color(0.48, 0.45, 0.44)),
		column = PS1.material(carved, Color(0.72, 0.66, 0.61)),
		slab = PS1.material(stone, Color(0.62, 0.58, 0.6)),
		effigy = PS1.material(PS1Textures.robe_stone(), Color(0.64, 0.6, 0.58)),
		shroud = PS1.material(PS1Textures.shroud(), Color(0.98, 0.94, 0.88)),
		dark = PS1.material(void_, Color.WHITE),
		shade = PS1.material(PS1Textures.flat(Color(0.14, 0.13, 0.14)), Color.WHITE),
		bone = PS1.material(PS1Textures.bone(), Color(0.95, 0.93, 0.9)),
		iron = PS1.material(PS1Textures.rusty_iron(), Color(1.25, 1.3, 1.45)),
		bark = PS1.material(PS1Textures.root_bark(), Color(1.15, 1.0, 0.88)),
		ash = PS1.material(PS1Textures.grave_ash(), Color(0.58, 0.58, 0.64)),
		door = PS1.material(PS1Textures.door_wood(), Color(0.56, 0.58, 0.68)),
		groove = PS1.make(PS1Textures.flat(Color(0.3, 0.52, 0.78)), {mode = "unlit"}),
		glow = PS1.make(PS1Textures.flat(Color(0.66, 0.82, 1.0)), {mode = "unlit"}),
		wax = PS1.make(PS1Textures.wax(), {emission = Color(0.45, 0.27, 0.1), emission_energy = 0.7}),
		earth = PS1.material(PS1Textures.earth(), Color(0.95, 0.92, 0.88)),
		soot = PS1.make(PS1Textures.stain("streak", Color(0.11, 0.085, 0.08)), {mode = "cutout"}),
		scorch = PS1.make(PS1Textures.stain("blot", Color(0.1, 0.085, 0.08), 33), {mode = "cutout"}),
		moss = PS1.make(PS1Textures.stain("blot", Color(0.17, 0.3, 0.13), 41), {mode = "cutout"}),
		dust = PS1.make(PS1Textures.stain("blot", Color(0.33, 0.32, 0.33), 47), {mode = "cutout"}),
		crack = PS1.make(PS1Textures.stain("crack", Color(0.07, 0.065, 0.07), 53), {mode = "cutout"}),
		fungus = PS1.make(PS1Textures.flat(Color(0.45, 0.88, 0.62)), {mode = "unlit"}),
		ember = PS1.make(PS1Textures.flat(Color(1.0, 0.38, 0.08)), {mode = "unlit"}),
	}

## A PS1Crypt builder set up for level pieces, drawing on `surface`.
func piece(surface := "stone", uv_meters := 3.4) -> PS1CryptDecor:
	var g := PS1CryptDecor.new()
	g.uv_meters = uv_meters
	g.max_edge = 1.2
	g.surface(surface)
	return g

## Adds what the builder drew as a child of the kit. `overrides` = {surface: material} for this
## piece only (a darker, mossier or burnt version of the same stone in one wing).
func add(g: PS1Gothic, node_name: String, collide := true, overrides := {}) -> Node3D:
	var n := g.build(materials.merged(overrides, true) if not overrides.is_empty() else materials, collide)
	n.name = node_name
	add_child(n, true)
	return n

func omni(pos: Vector3, color: Color, energy: float, range_: float, shadow := true, attenuation := 0.9) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_
	l.omni_attenuation = attenuation
	l.position = pos
	if not shadow:
		l.set_meta("ps1_no_shadow", true)
	add_child(l)
	lights.append(l)
	return l

func spot(from: Vector3, to: Vector3, color: Color, energy: float, range_: float, angle: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.spot_range = range_
	l.spot_angle = angle
	l.spot_attenuation = 0.4
	var dir := (to - from).normalized()
	l.transform = Transform3D(Basis.looking_at(dir, Vector3.FORWARD if absf(dir.y) > 0.99 else Vector3.UP), from)
	add_child(l)
	lights.append(l)
	return l

func flame(pos: Vector3, size := Vector2(0.13, 0.22)) -> PS1Sprite:
	if _flames == null:
		_flames = PS1Textures.flame_sheet()
	var c := PS1Sprite.new()
	c.texture = _flames
	c.hframes = 4
	c.fps = 9.0
	c.lit = false
	c.size = size
	c.position = pos - Vector3(0, 0.03, 0)
	add_child(c)
	return c

func _process(dt: float) -> void:
	_wake -= dt
	var cam := get_viewport().get_camera_3d() if _wake <= 0.0 else null
	if cam == null:
		return
	_wake = 0.4
	for p: Node3D in _far_particles:
		if is_instance_valid(p):
			var near := p.global_position.distance_to(cam.global_position) < _particle_range
			p.visible = near
			p.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED

## Call after the bake: switches off the little accent lights (glow of a fungus, an ember, a
## candle stub) whose light is already baked into the level and hardly reaches a character.
func drop_accent_lights(max_range := 2.7) -> int:
	var n := 0
	for l in lights:
		if l is OmniLight3D and l.omni_range <= max_range:
			l.visible = false
			n += 1
	return n

## Joins the still meshes of every piece added so far into one mesh per `block` meters, one
## surface per material: hundreds of draw calls become a few. Collisions stay where they are.
## Call it before the bake. Meshes with metadata (no_bake, no_cast...), sprites, and anything
## under a node in `keep` (pieces that will move or be hidden) are left alone.
func merge(block := 14.0, keep: Array = []) -> int:
	var groups := {}   # Vector3i -> {Material -> SurfaceTool}
	var merged: Array[MeshInstance3D] = []
	var to_kit := global_transform.affine_inverse() if is_inside_tree() else transform.affine_inverse()
	for n in find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi is PS1Sprite or not mi.get_meta_list().is_empty() or mi.material_override:
			continue
		if keep.any(func(k: Node): return k == mi or k.is_ancestor_of(mi)):
			continue
		var xf := mi.transform
		var p: Node = mi.get_parent()
		while p != self and p is Node3D:
			xf = (p as Node3D).transform * xf
			p = p.get_parent()
		var c := (xf * mi.mesh.get_aabb()).get_center() / block
		var key := Vector3i(floori(c.x), floori(c.y), floori(c.z))
		var by: Dictionary = groups.get_or_add(key, {})
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			if not by.has(mat):
				by[mat] = SurfaceTool.new()
			(by[mat] as SurfaceTool).append_from(mi.mesh, s, xf)
		merged.append(mi)
	for key in groups:
		var mesh := ArrayMesh.new()
		var mats := []
		for mat in groups[key]:
			(groups[key][mat] as SurfaceTool).commit(mesh)
			mats.append(mat)
		var out := MeshInstance3D.new()
		out.name = "Block"
		out.mesh = mesh
		for i in mats.size():
			out.set_surface_override_material(i, mats[i])
		add_child(out, true)
	for mi in merged:
		mi.get_parent().remove_child(mi)
		mi.free()
	return groups.size()

## Keeps big levels cheap: flame sprites stop drawing past `flames` meters and the real lights
## (which only matter for moving characters once the level is baked) fade out past `lit` meters.
## Call it after placing everything; pair the distances with your fog.
func cull_far(flames := 26.0, lit := 16.0) -> void:
	for n in find_children("*", "PS1Sprite", true, false):
		(n as GeometryInstance3D).visibility_range_end = flames
	_far_particles = find_children("*", "PS1Particles", true, false)
	_particle_range = lit
	set_process(not _far_particles.is_empty())
	for l in lights:
		l.distance_fade_enabled = true
		l.distance_fade_begin = lit
		l.distance_fade_length = 4.0

## Wall torch: `pos` = the cup (0.35 m out of the wall), `out` = away from the wall.
func torch(pos: Vector3, out: Vector3, energy := 3.6, range_ := 5.5, shadow := true, color := CANDLE) -> void:
	out = Vector3(out.x, 0, out.z).normalized()
	var g := piece("iron", 1.0)
	var tip := g.wall_torch(pos, out)
	add(g, "Torch", false)
	flame(tip, Vector2(0.42, 0.72))
	soot.append(to_global(tip - out * 0.3 + Vector3(0, 0.1, 0)) if is_inside_tree() else transform * (tip - out * 0.3))
	omni(tip + out * 0.2 + Vector3(0, 0.25, 0), color, energy, range_, shadow, 0.85)

## Melted candles on the floor or a surface. energy 0 = no light of their own.
func candles(pos: Vector3, count := 4, seed_ := 1, energy := 1.7, range_ := 3.0) -> void:
	var g := piece("wax", 0.6)
	var tips := g.candle_cluster(pos, count, seed_, 0.2)
	add(g, "Candles", false)
	for t in tips:
		flame(t, Vector2(0.09, 0.16))
	if energy > 0.0:
		omni(pos + Vector3(0, 0.75, 0), CANDLE, energy, range_, false, 1.0)

## Two candles on an iron arm: `pos` = the dish (0.3 m out of the wall).
func bracket(pos: Vector3, out: Vector3, energy := 2.4, range_ := 4.0) -> void:
	var g := piece("iron", 1.0)
	for t in g.candle_bracket(pos, out):
		flame(t, Vector2(0.14, 0.25))
	add(g, "Bracket", false)
	soot.append(transform * (pos - out.normalized() * 0.2 + Vector3(0, 0.45, 0)))
	omni(pos + out.normalized() * 0.25 + Vector3(0, 0.45, 0), CANDLE, energy, range_, true, 0.8)

## Standing iron candelabrum (collides as a thin post).
func candelabrum(pos: Vector3, energy := 1.6, height := 1.5) -> void:
	var g := piece("iron", 1.0)
	var tips := g.candelabrum(pos, height, 3)
	add(g, "Candelabrum")
	for t in tips:
		flame(t, Vector2(0.11, 0.18))
	omni(pos + Vector3(0, height + 0.45, 0), CANDLE, energy, 3.8, true, 1.0)
