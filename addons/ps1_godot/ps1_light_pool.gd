## A pool of light painted on the floor, for baked levels whose floor ignores realtime lights
## (a bonfire that gets lit, a brazier): an additive disc in dithered bands that flickers.
## Show and hide it with the fire.
##
##   var pool := PS1LightPool.new()
##   pool.radius = 5.0
##   pool.position = fire.position + Vector3(0, 0.02, 0)   # just above the floor
##   add_child(pool)
class_name PS1LightPool
extends MeshInstance3D

@export var radius := 4.0:
	set(v):
		radius = v
		_build()
@export var color := Color(1.0, 0.5, 0.15):
	set(v):
		color = v
		_param("color", v)
@export_range(0.0, 2.0) var strength := 0.3:
	set(v):
		strength = v
		_param("strength", v)
## How much the light trembles (0 = steady).
@export_range(0.0, 0.5) var flicker := 0.08:
	set(v):
		flicker = v
		_param("flicker", v)

func _init() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/ps1_godot/shaders/ps1_light_pool.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_meta("ps1_no_bake", true)
	set_meta("ps1_no_audit", true)
	_build()

func _param(k: String, v) -> void:
	if material_override:
		(material_override as ShaderMaterial).set_shader_parameter(k, v)

func _build() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * radius * 2.0
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	mesh = pm
