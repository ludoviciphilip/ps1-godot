## A torn banner or war pennant waving in the wind: tattered cloth (holes, ragged tail) on an
## optional iron pole. Visual only (no collision, not baked).
##
##   var b := PS1Banner.new()
##   b.length = 2.6              # how far the cloth streams along the node's +X
##   b.drop = 0.8                # its width at the pole
##   b.pole = 3.2                # pole height (0 = no pole, e.g. nailed to a wall)
##   add_child(b)                # the node's origin is the foot of the pole
##
## `hanging = true` turns it into a standard that hangs down from a crossbar instead (length
## goes down, drop goes across). Turn the node to aim the wind.
@tool
class_name PS1Banner
extends Node3D

const SHADER := preload("res://addons/ps1_godot/shaders/ps1_banner.gdshader")

@export var length := 2.4
@export var drop := 0.8
@export var pole := 3.0
@export var hanging := false
@export var color := Color(0.11, 0.11, 0.17)
## Sway in metres at the tail, and how fast.
@export var wind := 0.25
@export var speed := 3.2
## How ragged the tail is (share of the length that may be torn away).
@export_range(0.0, 0.8) var torn := 0.4
@export var seed_ := 1
## Material of the pole (a dark iron one is made when empty).
@export var pole_material: Material

var cloth: MeshInstance3D

func _ready() -> void:
	if cloth == null:
		build()

func build() -> void:
	for c in get_children():
		c.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cols := 8
	var rows := 4
	# every row of the cloth ends somewhere else: a torn tail
	var ends := []
	for r in rows + 1:
		ends.append(1.0 - torn * rng.randf() * (0.3 if r == 0 else 1.0))
	var top := pole if pole > 0.0 else 0.0
	var point := func(c: int, r: int) -> Array:
		var u := float(c) / cols * float(ends[r])
		var v := float(r) / rows
		var taper := 1.0 - 0.45 * u
		var p: Vector3
		if hanging:
			p = Vector3((v - 0.5) * drop, top - u * length, 0.04)
		else:
			p = Vector3(u * length, top - drop * 0.5 + (0.5 - v) * drop * taper - u * u * length * 0.1, 0)
		return [p, Vector2(u, v), Vector2(float(c) / cols, 0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		for c in cols:
			var q := [point.call(c, r), point.call(c + 1, r), point.call(c + 1, r + 1), point.call(c, r + 1)]
			for i: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(0, 0, 1))
				st.set_uv(q[i][1])
				st.set_uv2(q[i][2])
				st.add_vertex(q[i][0])
	cloth = MeshInstance3D.new()
	cloth.name = "Cloth"
	cloth.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", PS1Textures.tatters(color, seed_ + 40))
	m.set_shader_parameter("wind_strength", wind)
	m.set_shader_parameter("wind_speed", speed)
	cloth.material_override = m
	cloth.extra_cull_margin = maxf(wind, 0.5)
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.set_meta("ps1_no_bake", true)
	cloth.set_meta("ps1_no_audit", true)
	add_child(cloth)
	if pole <= 0.0 and not hanging:
		return
	var g := PS1Gothic.new()
	g.surface("iron")
	if pole > 0.0:
		g.limb(Vector3.ZERO, Vector3(0, pole + 0.25, 0), 0.055, 0.035, 5)
		g.limb(Vector3(0, pole + 0.25, 0), Vector3(0, pole + 0.55, 0), 0.07, 0.005, 4)
	if hanging:
		g.limb(Vector3(-drop * 0.62, top + 0.03, 0), Vector3(drop * 0.62, top + 0.03, 0), 0.03, 0.03, 4)
	var mat := pole_material if pole_material else PS1.material(PS1Textures.metal(), Color(0.28, 0.28, 0.34))
	var mi := g.build({iron = mat}, false) as MeshInstance3D
	mi.name = "Pole"
	mi.set_meta("ps1_no_bake", true)
	mi.set_meta("ps1_no_audit", true)
	add_child(mi)
