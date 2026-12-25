## Ankle-deep still water over an existing floor, mirroring the flames around it (the PS1 had no
## reflections; this works each point light out per pixel, broken by slow ripples). Visual only:
## no collision, characters walk through it on the floor underneath.
##
##   var w := PS1Pool.new()
##   w.areas = [Rect2(-1, -8, 2, 8)]                       # XZ rectangles, local meters
##   w.points = PackedVector3Array([Vector3(0.8, 0.5, -6)]) # flames, world space (up to 24)
##   w.colors = PackedColorArray([Color(1, 0.55, 0.2)])
##   add_child(w)
@tool
class_name PS1Pool
extends MeshInstance3D

const SHADER := preload("res://addons/ps1_godot/shaders/ps1_pool.gdshader")
const MAX_POINTS := 24

@export var areas: Array[Rect2] = []:
	set(v): areas = v; _rebuild()
@export var level := 0.035:
	set(v): level = v; _rebuild()
## Water color and how much it hides the floor (alpha).
@export var deep := Color(0.02, 0.08, 0.11, 0.7):
	set(v): deep = v; _rebuild()
## Color picked up at grazing angles.
@export var sheen := Color(0.13, 0.32, 0.38):
	set(v): sheen = v; _rebuild()
@export var points := PackedVector3Array():
	set(v): points = v; _rebuild()
## One per point (missing ones are candle orange).
@export var colors := PackedColorArray():
	set(v): colors = v; _rebuild()
@export var ripple := 0.035:
	set(v): ripple = v; _rebuild()

func _ready() -> void:
	set_meta("ps1_no_bake", true)
	set_meta("ps1_no_audit", true)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree() or areas.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: Rect2 in areas:
		var nx := maxi(int(ceil(r.size.x)), 1)
		var nz := maxi(int(ceil(r.size.y)), 1)
		var d := r.size / Vector2(nx, nz)
		for i in nx:
			for j in nz:
				var a := r.position + Vector2(i, j) * d
				var q := [Vector3(a.x, level, a.y), Vector3(a.x + d.x, level, a.y), Vector3(a.x + d.x, level, a.y + d.y), Vector3(a.x, level, a.y + d.y)]
				for k in [0, 1, 2, 0, 2, 3]:
					st.set_normal(Vector3.UP)
					st.add_vertex(q[k])
	mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var n := mini(points.size(), MAX_POINTS)
	var cols := PackedVector3Array()
	var pts := points.slice(0, n)
	for i in n:
		var c: Color = colors[i] if i < colors.size() else Color(1.0, 0.55, 0.2)
		cols.append(Vector3(c.r, c.g, c.b))
	pts.resize(MAX_POINTS)
	cols.resize(MAX_POINTS)
	m.set_shader_parameter("points", pts)
	m.set_shader_parameter("colors", cols)
	m.set_shader_parameter("count", n)
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("sheen", sheen)
	m.set_shader_parameter("ripple", ripple)
	material_override = m
