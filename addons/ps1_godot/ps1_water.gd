## PS1-style water surface: a subdivided plane with vertex waves, two scrolling affine
## texture layers and dithered transparency. Size is in meters (X/Z), centered on the node.
@tool
class_name PS1Water
extends MeshInstance3D

@export var size := Vector2(8, 8):
	set(v):
		size = v
		_rebuild()
## Quads per meter. Waves and per-vertex lighting need vertices.
@export var density := 1.5:
	set(v):
		density = v
		_rebuild()
@export var color := Color(0.35, 0.5, 0.62, 0.7):
	set(v):
		color = v
		_param("color", v)
@export var wave_height := 0.06:
	set(v):
		wave_height = v
		_param("wave_height", v)
## Faint self-glow (a fake sky/fog reflection that keeps night water readable). Tint it to the
## room: bluish under the sky, sick green in a sewer, 0 energy for black water.
@export var glow_color := Color(0.25, 0.32, 0.45):
	set(v):
		glow_color = v
		_param("emission_color", v)
@export var glow_energy := 0.35:
	set(v):
		glow_energy = v
		_param("emission_energy", v)
## Broken lines of reflected light drifting over the whole surface (black = off).
@export var sheen_color := Color.BLACK:
	set(v):
		sheen_color = v
		_param("sheen", v)
@export var texture: Texture2D:
	set(v):
		texture = v
		_param("water_tex", v)

## Most streaks / pools one surface can carry.
const MAX_LIGHTS := 16

var _mat: ShaderMaterial
var _glints: Array = []   # [Vector4(pos, width), Color(rgb, strength), follow, solid]
var _pools: Array = []    # [Vector4(x, z, radius, grate), Color(rgb, strength)]

## A broken streak of reflected light: `source` is the world position of a lamp, a lit doorway...
## The streak lies between it and the camera and follows the view, like a real reflection.
## `follow` < 1 holds it to the source's own X line instead (0 = fixed along Z): for a narrow
## channel, where a true reflection seen from the bank would fall on the floor, not the water.
## `solid` > 0 draws it longer and less broken, up to a continuous bright streak at 1.
func add_glint(source: Vector3, color_: Color, width := 0.3, strength := 1.0, follow := 1.0, solid := 0.0) -> void:
	if _glints.size() >= MAX_LIGHTS:
		push_warning("PS1Water: at most %d glints" % MAX_LIGHTS)
		return
	_glints.append([Vector4(source.x, source.y, source.z, width), Vector4(color_.r, color_.g, color_.b, strength), clampf(follow, 0.0, 1.0), clampf(solid, 0.0, 1.0)])
	_send_lights()

## A bright patch where light falls on the surface (world x/z), with slow rings. `grate` > 0
## cuts it with the shadow of bars that many metres apart.
func add_pool(at: Vector3, radius: float, color_: Color, grate := 0.0, strength := 1.0) -> void:
	if _pools.size() >= MAX_LIGHTS:
		push_warning("PS1Water: at most %d pools" % MAX_LIGHTS)
		return
	_pools.append([Vector4(at.x, at.z, radius, grate), Vector4(color_.r, color_.g, color_.b, strength)])
	_send_lights()

## One moving disturbance on the surface (something swimming under it): quick bright rings around
## `at`. Call it every frame as the thing moves; radius 0 turns it off.
func set_wake(at: Vector3, radius: float, color_ := Color(0.4, 0.5, 0.4)) -> void:
	_param("wake", Vector4(at.x, at.z, radius, 0.0))
	_param("wake_color", color_)

func clear_lights() -> void:
	_glints.clear()
	_pools.clear()
	_send_lights()

func glint_count() -> int:
	return _glints.size()

func pool_count() -> int:
	return _pools.size()

func _send_lights() -> void:
	for set_: Array in [["glint", _glints], ["pool", _pools]]:
		var a := PackedVector4Array()
		var b := PackedVector4Array()
		a.resize(MAX_LIGHTS)
		b.resize(MAX_LIGHTS)
		var list: Array = set_[1]
		for i in list.size():
			a[i] = list[i][0]
			b[i] = list[i][1]
		_param(set_[0] + "_a", a)
		_param(set_[0] + "_b", b)
		_param(set_[0] + "_count", list.size())
	var follow := PackedFloat32Array()
	follow.resize(MAX_LIGHTS)
	var solid := PackedFloat32Array()
	solid.resize(MAX_LIGHTS)
	for i in _glints.size():
		follow[i] = _glints[i][2]
		solid[i] = _glints[i][3]
	_param("glint_follow", follow)
	_param("glint_solid", solid)

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://addons/ps1_godot/shaders/ps1_water.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if texture == null:
		texture = water_texture()
	_param("water_tex", texture)
	_param("color", color)
	_param("wave_height", wave_height)
	_param("uv_scale", size / 2.0)
	_param("emission_color", glow_color)
	_param("emission_energy", glow_energy)
	_param("sheen", sheen_color)
	_send_lights()
	_rebuild()

func _param(k: String, v) -> void:
	if _mat:
		_mat.set_shader_parameter(k, v)

func _rebuild() -> void:
	if not is_inside_tree():
		return
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = maxi(int(size.x * density), 1)
	pm.subdivide_depth = maxi(int(size.y * density), 1)
	mesh = pm
	_param("uv_scale", size / 2.0)

## Procedural ripple texture (32x32, few levels).
static func water_texture(seed_ := 3) -> ImageTexture:
	var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = 0.18
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	for y in 32:
		for x in 32:
			var v := 0.55 + 0.45 * n.get_noise_2d(x, y)
			v = floor(v * 5.0) / 5.0
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)
