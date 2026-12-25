## A shaft of light falling from an opening, with slow motes (ash, dust) drifting in it. It is
## only the visible beam: add a SpotLight3D/OmniLight3D for the light it casts.
##
##   var s := PS1LightShaft.new()
##   s.position = Vector3(0, 7.5, -22)     # the middle of the opening
##   s.to = Vector3(0, -6.0, -4)           # where it lands, relative to the opening
##   s.top_size = Vector2(1.8, 2.0)        # (x, z) at the opening
##   s.bottom_size = Vector2(3.4, 2.6)     # (x, z) at the foot
##   add_child(s)
@tool
class_name PS1LightShaft
extends Node3D

const SHADER := preload("res://addons/ps1_godot/shaders/ps1_shaft.gdshader")
const CONE_SHADER := preload("res://addons/ps1_godot/shaders/ps1_shaft_cone.gdshader")

@export var to := Vector3(0, -5, 0):
	set(v): to = v; _rebuild()
@export var top_size := Vector2(1.6, 1.6):
	set(v): top_size = v; _rebuild()
@export var bottom_size := Vector2(3.0, 2.4):
	set(v): bottom_size = v; _rebuild()
@export var color := Color(0.35, 0.5, 0.82):
	set(v): color = v; _rebuild()
@export_range(0.0, 1.0) var intensity := 0.22:
	set(v): intensity = v; _rebuild()
## Sheets of light across the beam (more = fuller).
@export_range(1, 6) var sheets := 3:
	set(v): sheets = v; _rebuild()
## A smooth round cone instead of crossed sheets (top_size.x and bottom_size.x are its
## diameters): for a beam from a round opening.
@export var cone := false:
	set(v): cone = v; _rebuild()
## Motes alive in the beam (0 = none).
@export_range(0, 200) var motes := 40:
	set(v): motes = v; _rebuild()

var _built: Array[Node] = []

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for n in _built:
		if is_instance_valid(n):
			n.queue_free()
	_built.clear()
	var mi := MeshInstance3D.new()
	mi.mesh = cone_mesh(to, top_size.x * 0.5, bottom_size.x * 0.5) if cone else beam_mesh(to, top_size, bottom_size, sheets)
	var m := ShaderMaterial.new()
	m.shader = CONE_SHADER if cone else SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("intensity", intensity)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ps1_no_bake", true)
	mi.set_meta("ps1_no_audit", true)
	add_child(mi)
	_built.append(mi)
	if motes <= 0:
		return
	# three boxes of motes down the beam, so they follow its slant
	for i in 3:
		var t := 0.28 + 0.27 * i
		var sz := top_size.lerp(bottom_size, t)
		var p := PS1Particles.new()
		p.shape = PS1Particles.Shape.BOX
		p.shape_extents = Vector3(sz.x * 0.4, to.length() * 0.13, sz.y * 0.4)
		p.lifetime = 9.0
		p.amount = maxi(motes / 3, 1)
		p.rate = p.amount / p.lifetime
		p.direction = Vector3.DOWN
		p.spread = 35.0
		p.speed_min = 0.04
		p.speed_max = 0.12
		p.turbulence = 0.07
		p.turbulence_freq = 0.5
		p.size_start = 0.025
		p.size_end = 0.035
		p.size_random = 0.5
		p.update_fps = 15.0
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		var c := color.lerp(Color.WHITE, 0.45)
		g.colors = PackedColorArray([Color(c, 0.0), Color(c, 0.7), Color(c, 0.55), Color(c, 0.0)])
		p.colors = g
		p.color_steps = 0
		p.position = to * t
		add_child(p)
		# born already spread over their lives
		for k in p.amount:
			p.burst(1)
			p._age[p._alive - 1] = p.lifetime * k / p.amount
		_built.append(p)

## Open truncated cone from radius `top` at the origin to radius `bottom` at `to`, smooth normals.
static func cone_mesh(to_: Vector3, top: float, bottom: float, sides := 16, rows := 5) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in sides:
		for j in rows:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]:
				var u := float(i + q.x) / sides
				var v := float(j + q.y) / rows
				var dir := Vector3(cos(u * TAU), 0, sin(u * TAU))
				st.set_uv(Vector2(u, v))
				st.set_normal(dir)
				st.add_vertex(to_ * v + dir * lerpf(top, bottom, v))
	return st.commit()

## Crossed sheets inside the frustum from `top` at the origin to `bottom` at `to`; UV.y = 0 at
## the opening, 1 at the foot.
static func beam_mesh(to_: Vector3, top: Vector2, bottom: Vector2, sheets_ := 3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3):
		for v in [[a, Vector2(0, 0)], [b, Vector2(1, 0)], [c, Vector2(1, 1)], [a, Vector2(0, 0)], [c, Vector2(1, 1)], [d, Vector2(0, 1)]]:
			st.set_uv(v[1])
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v[0])
	for i in sheets_:
		var f := 0.0 if sheets_ == 1 else float(i) / (sheets_ - 1) - 0.5
		var za := Vector3(0, 0, f * top.y)
		var zb := Vector3(0, 0, f * bottom.y)
		quad.call(za + Vector3(-top.x * 0.5, 0, 0), za + Vector3(top.x * 0.5, 0, 0), to_ + zb + Vector3(bottom.x * 0.5, 0, 0), to_ + zb + Vector3(-bottom.x * 0.5, 0, 0))
	for s: float in [-0.5, 0.5]:
		var xa := Vector3(s * top.x, 0, 0)
		var xb := Vector3(s * bottom.x, 0, 0)
		quad.call(xa + Vector3(0, 0, -top.y * 0.5), xa + Vector3(0, 0, top.y * 0.5), to_ + xb + Vector3(0, 0, bottom.y * 0.5), to_ + xb + Vector3(0, 0, -bottom.y * 0.5))
	return st.commit()
