## Low mist creeping over a floor (graveyards, courtyards, the foot of a gate): a few flat,
## soft layers that drift. Walk-through, visual only, nearly free.
##
##   var m := PS1GroundMist.new()
##   m.size = Vector2(16, 11)        # metres along X and Z, centred on the node
##   m.height = 0.55                 # top layer above the node's origin
##   add_child(m)
@tool
class_name PS1GroundMist
extends Node3D

const SHADER := preload("res://addons/ps1_godot/shaders/ps1_ground_mist.gdshader")

@export var size := Vector2(10, 10):
	set(v): size = v; _rebuild()
@export var height := 0.55:
	set(v): height = v; _rebuild()
@export var color := Color(0.42, 0.49, 0.66):
	set(v): color = v; _rebuild()
@export_range(0.0, 1.0) var density := 0.45:
	set(v): density = v; _rebuild()
@export_range(1, 5) var layers := 3:
	set(v): layers = v; _rebuild()
@export var drift := Vector2(0.12, 0.05):
	set(v): drift = v; _rebuild()

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		c.free()
	for i in layers:
		var mi := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = size
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("color", color)
		m.set_shader_parameter("density", density * (1.0 - 0.18 * i))
		m.set_shader_parameter("drift", drift)
		m.set_shader_parameter("layer", float(i))
		mi.material_override = m
		mi.position.y = height * float(i + 1) / layers
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("ps1_no_bake", true)
		mi.set_meta("ps1_no_audit", true)
		add_child(mi)
