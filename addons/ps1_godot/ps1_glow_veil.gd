## Light standing in an opening: an additive dithered sheet that reads from far away (it ignores
## fog) and melts away as the camera gets close, so you walk into the light instead of through a
## card. For the green mouth of a tunnel, a lit room beyond a grate, a doorway to outside.
##
##   var veil := PS1GlowVeil.new()
##   veil.size = Vector2(4, 3)          # or veil.mesh = face.mouth_mesh()
##   veil.position = Vector3(0, 1.5, -20)
##   add_child(veil)
@tool
class_name PS1GlowVeil
extends MeshInstance3D

@export var size := Vector2.ZERO:
	set(v):
		size = v
		_build()
@export var color := Color(0.45, 0.85, 0.55):
	set(v):
		color = v
		_param("color", v)
@export_range(0.0, 2.0) var intensity := 0.45:
	set(v):
		intensity = v
		_param("intensity", v)
## Invisible closer than x metres, full from y metres on.
@export var fade := Vector2(4.0, 14.0):
	set(v):
		fade = v
		_param("fade", v)

func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/ps1_godot/shaders/ps1_glow_veil.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("ps1_no_bake", true)
	set_meta("ps1_no_audit", true)

func _param(k: String, v) -> void:
	if material_override:
		(material_override as ShaderMaterial).set_shader_parameter(k, v)

func _build() -> void:
	if size == Vector2.ZERO:
		return
	var q := QuadMesh.new()
	q.size = size
	mesh = q
