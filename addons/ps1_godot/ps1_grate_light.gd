## A round grate in a ceiling with daylight (or torchlight) behind it: stone ring, iron bars, the
## glowing hole, the dusty shaft under it and, optionally, the light it casts. Visual only.
##
##   var g := PS1GrateLight.new()
##   g.radius = 1.3; g.drop = 7.0            # down to the floor or the water
##   g.position = Vector3(4, 8, -6)          # just under the ceiling
##   level.add_child(g)
##   if g.light: level.lights.append(g.light)   # so PS1BakedLevel bakes it
@tool
class_name PS1GrateLight
extends Node3D

@export var radius := 1.2
@export var drop := 6.0
@export var color := Color(0.55, 0.9, 0.62)
@export_range(0.0, 1.0) var intensity := 0.22
## Width of the beam relative to the grate.
@export var width := 1.0
## A stone neck from the grate up to the ceiling, metres (0 = none): hang the grate lower so the
## camera sees it.
@export var neck := 0.0
## Spot light energy (0 = no light).
@export var energy := 1.6
@export var motes := 24
## Materials of the iron bars and of the stone ring (defaults are made if empty).
@export var iron: Material
@export var stone: Material

var light: SpotLight3D

func _ready() -> void:
	var g := PS1Gothic.new()
	var n := 12
	g.surface("stone")
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		g.quad_toward(Vector3(0, -3, 0), pa * radius * 1.34, pb * radius * 1.34, pb * radius + Vector3(0, -0.14, 0), pa * radius + Vector3(0, -0.14, 0))
		g.quad_toward((pa + pb) * radius * 0.5 * 0.2, pa * radius + Vector3(0, -0.14, 0), pb * radius + Vector3(0, -0.14, 0), pb * radius, pa * radius)
	if neck > 0.0:
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var pa := Vector3(cos(a), 0, sin(a)) * radius * 1.34
			var pb := Vector3(cos(b), 0, sin(b)) * radius * 1.34
			var up := Vector3(0, neck, 0)
			g.quad_toward(Vector3.ZERO, pa, pb, pb * 0.94 + up, pa * 0.94 + up)
	g.surface("iron")
	for k in range(-2, 3):
		var t := k * radius * 0.36
		var half := sqrt(maxf(radius * radius - t * t, 0.01))
		g.box(Vector3(t, -0.08, 0), Vector3(0.09, 0.06, half * 2.0), 0.0, true, false)
		g.box(Vector3(0, -0.1, t), Vector3(half * 2.0, 0.05, 0.07), 0.0, true, false)
	var frame := g.build({"stone": stone if stone else PS1.material(PS1Textures.carved_stone(), Color(0.6, 0.66, 0.55)),
		"iron": iron if iron else PS1.material(PS1Textures.metal(), Color(0.2, 0.2, 0.18))}, false) as MeshInstance3D
	add_child(frame)
	var glow := PS1Gothic.new()
	glow.surface("glow")
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		glow.tri_away(Vector3(0, 1, 0), Vector3(0, -0.02, 0), Vector3(cos(a), 0, sin(a)) * radius + Vector3(0, -0.02, 0), Vector3(cos(b), 0, sin(b)) * radius + Vector3(0, -0.02, 0))
	var disc := glow.build({"glow": PS1.make(PS1Textures.flat(color.lerp(Color.WHITE, 0.45)), {mode = "unlit"})}, false) as MeshInstance3D
	disc.set_meta("ps1_no_bake", true)
	disc.position.y = -0.09
	add_child(disc)
	var shaft := PS1LightShaft.new()
	shaft.position = Vector3(0, -0.2, 0)
	shaft.to = Vector3(0, -drop + 0.2, 0)
	shaft.cone = true
	shaft.top_size = Vector2.ONE * radius * 1.5 * width
	shaft.bottom_size = Vector2.ONE * radius * 3.2 * width
	shaft.color = color
	shaft.intensity = intensity
	shaft.motes = motes
	add_child(shaft)
	if energy > 0.0:
		light = SpotLight3D.new()
		light.light_color = color
		light.light_energy = energy
		light.spot_range = drop + 4.0
		light.spot_angle = rad_to_deg(atan(radius * 1.8 / maxf(drop, 1.0)))
		light.spot_attenuation = 0.5
		light.position = Vector3(0, -0.25, 0)
		light.rotation.x = -PI / 2.0
		add_child(light)
