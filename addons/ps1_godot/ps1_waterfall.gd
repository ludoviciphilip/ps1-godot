## A thin fall of water from a pipe, a spout or a stone eye: a curved, ragged, scrolling sheet
## with drops where it lands. Change `foot` when the water below rises or drains.
##
##   var fall := PS1Waterfall.new()
##   fall.drop = 1.8; fall.width = 0.4; fall.out = 0.35   # +Z of the node is "outwards"
##   fall.position = spout
##   add_child(fall)
@tool
class_name PS1Waterfall
extends Node3D

@export var drop := 2.0:
	set(v): drop = v; _rebuild()
@export var width := 0.35:
	set(v): width = v; _rebuild()
## How far the water throws itself from the spout.
@export var out := 0.25:
	set(v): out = v; _rebuild()
@export var color := Color(0.55, 0.72, 0.6):
	set(v): color = v; _rebuild()
@export_range(0.0, 1.0) var density := 0.65:
	set(v): density = v; _rebuild()
@export var splash := true:
	set(v): splash = v; _rebuild()

var _sheet: MeshInstance3D
var _drops: PS1Particles

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _sheet:
		_sheet.free()
	if _drops:
		_drops.free()
		_drops = null
	_sheet = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var quad := [[-0.5, t0], [0.5, t1], [0.5, t0], [-0.5, t0], [-0.5, t1], [0.5, t1]]
		for q: Array in quad:
			var t: float = q[1]
			var w := width * (1.0 + 0.35 * t)
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(q[0] + 0.5, t * drop))
			st.add_vertex(Vector3(q[0] * w, -drop * t * t * 0.75 - drop * t * 0.25, out * sqrt(t)))
	_sheet.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/ps1_godot/shaders/ps1_waterfall.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("density", density)
	m.set_shader_parameter("length_m", drop)
	_sheet.material_override = m
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.set_meta("ps1_no_bake", true)
	_sheet.set_meta("ps1_no_audit", true)
	add_child(_sheet)
	if splash:
		_drops = PS1Particles.preset("mist")
		_drops.amount = 6
		_drops.size_start *= 0.5
		_drops.size_end *= 0.5
		_drops.position = Vector3(0, -drop + 0.05, out)
		add_child(_drops)
