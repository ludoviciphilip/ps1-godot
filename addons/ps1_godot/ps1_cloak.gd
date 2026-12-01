## Cloth cape / cloak / tabard hanging from a rigged character: a small Verlet cloth whose top
## edge is pinned between two bones (the shoulders), with gravity, damping, wind and sphere
## colliders on bones so it drapes over the back and legs instead of passing through them.
## It lags behind turns and lunges, swings back on its own and never needs keyframes.
##
##   var sk := model.find_children("*", "Skeleton3D", true, false)[0]
##   var cape := PS1Cloak.attach(sk, "mixamorig_LeftShoulder", "mixamorig_RightShoulder", 1.6, {
##       spread = 1.5, back = 0.16, material = PS1.make(PS1Textures.cloak(), {mode = "cutout"}),
##       colliders = {mixamorig_Spine1 = 0.3, mixamorig_Hips = 0.3, mixamorig_LeftUpLeg = 0.18,
##                    mixamorig_RightUpLeg = 0.18}})
##
## All sizes are in world metres (bone scales of imported rigs don't matter). The cloth lives in
## world space (top_level), so it is added under the rig but ignores its transform. Call
## `reset()` after teleporting the character (or it is done for you when the shoulders jump > 2 m).
class_name PS1Cloak
extends MeshInstance3D

## Length of the cloth from the shoulder line down (m).
@export var length := 1.4
## Width of the top edge = shoulder distance × spread.
@export var spread := 1.4
## Bottom edge width relative to the top (1 = straight, >1 = flared cloak).
@export var flare := 1.35
## The top edge sits this far behind the shoulder bones (m) and this far below them.
@export var back := 0.14
@export var drop := 0.0
@export var columns := 7
@export var rows := 10
@export var gravity := 9.8
## Swing lost per step (0..1), measured relative to the character: higher = heavier, calmer
## cloth that settles fast. It does not make the cloth trail behind a walking character.
@export var damping := 0.06
## Air drag per step on the absolute velocity: how far the hem streams back while moving.
@export var drag := 0.012
@export var iterations := 6
## Wind strength (m/s²) blowing along `wind_dir`, with gusts.
@export var wind := 0.0
@export var wind_dir := Vector3(1, 0, 0)
## Model forward axis in rig space (Mixamo rigs face +Z).
@export var forward_axis := Vector3(0, 0, 1)

var rig: Skeleton3D
var bone_left := -1
var bone_right := -1
## [{bone: int, radius: float, offset: Vector3 (rig-space, m)}]
var colliders: Array = []

var _p := PackedVector3Array()
var _prev := PackedVector3Array()
var _rest_h := 0.0
var _rest_v := 0.0
var _last_anchor := Vector3.INF
var _t := 0.0
var _mesh := ArrayMesh.new()

## Creates the cloak under `sk`. opts: spread, flare, back, drop, columns, rows, damping, wind,
## material, colliders ({bone_name: radius_m} or {bone_name: [radius_m, offset_m]}).
static func attach(sk: Skeleton3D, left_bone: String, right_bone: String, length_m := 1.4, opts := {}) -> PS1Cloak:
	var c := PS1Cloak.new()
	c.name = "Cloak"
	c.rig = sk
	c.bone_left = sk.find_bone(left_bone)
	c.bone_right = sk.find_bone(right_bone)
	c.length = length_m
	for k in ["spread", "flare", "back", "drop", "columns", "rows", "damping", "drag", "wind", "wind_dir", "gravity", "iterations", "forward_axis"]:
		if opts.has(k):
			c.set(k, opts[k])
	if opts.has("material"):
		c.material_override = opts.material
	var cols: Dictionary = opts.get("colliders", {})
	for b in cols:
		var i := sk.find_bone(b)
		if i < 0:
			push_warning("PS1Cloak: no bone %s" % b)
			continue
		var v = cols[b]
		c.colliders.append({bone = i, radius = float(v[0]) if v is Array else float(v), offset = v[1] if v is Array else Vector3.ZERO})
	if c.bone_left < 0 or c.bone_right < 0:
		push_warning("PS1Cloak: shoulder bones not found (%s, %s)" % [left_bone, right_bone])
	sk.add_child(c)
	return c

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _mesh
	if material_override == null:
		material_override = PS1Convert.make(PS1Textures.cloak(), {mode = "cutout"})
	reset()

## World positions of the left/right ends of the top edge and the "back" direction.
func _anchor() -> Array:
	var xf := rig.global_transform
	var l := xf * rig.get_bone_global_pose(bone_left).origin
	var r := xf * rig.get_bone_global_pose(bone_right).origin
	var fwd := (xf.basis * forward_axis)
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.001 else Vector3.FORWARD
	var mid := (l + r) * 0.5
	var half := (r - l) * 0.5 * spread
	return [mid - half - fwd * back + Vector3.DOWN * drop, mid + half - fwd * back + Vector3.DOWN * drop, -fwd]

## Lays the cloth straight down behind the shoulders (no motion).
func reset() -> void:
	if rig == null or bone_left < 0 or bone_right < 0:
		return
	var a := _anchor()
	var n := columns * rows
	_p.resize(n)
	_prev.resize(n)
	var top_w := (a[1] - a[0] as Vector3).length()
	_rest_h = top_w / float(columns - 1)
	_rest_v = length / float(rows - 1)
	for j in rows:
		var f := float(j) / float(rows - 1)
		var w := lerpf(1.0, flare, f)
		for i in columns:
			var u := float(i) / float(columns - 1)
			var top: Vector3 = (a[0] as Vector3).lerp(a[1], 0.5 + (u - 0.5) * w)
			var p := top + Vector3.DOWN * length * f + (a[2] as Vector3) * 0.05 * f
			_p[j * columns + i] = p
			_prev[j * columns + i] = p
	_last_anchor = (a[0] as Vector3 + a[1]) * 0.5
	_rebuild()

func _physics_process(dt: float) -> void:
	if rig == null or bone_left < 0 or _p.is_empty() or dt <= 0.0:
		return
	_t += dt
	var a := _anchor()
	var mid: Vector3 = (a[0] as Vector3 + a[1]) * 0.5
	if _last_anchor.distance_to(mid) > 2.0:
		reset()
		return
	var carry := mid - _last_anchor   # how far the character moved this step
	_last_anchor = mid
	# integrate
	var g := Vector3.DOWN * gravity
	if wind > 0.0:
		var gust := 0.6 + 0.4 * sin(_t * 1.7) * sin(_t * 0.63 + 1.0)
		g += wind_dir.normalized() * wind * gust
	var keep := 1.0 - damping
	for k in range(columns, _p.size()):
		var p := _p[k]
		var v := p - _prev[k]
		v = carry + (v - carry) * keep   # damp the swing in the character's frame
		v *= 1.0 - drag                   # and a little air drag on the real motion
		_prev[k] = p
		_p[k] = p + v + g * dt * dt
	# pin the top row
	for i in columns:
		var u := float(i) / float(columns - 1)
		var p: Vector3 = (a[0] as Vector3).lerp(a[1], u)
		_prev[i] = p
		_p[i] = p
	_rest_h = (a[1] - a[0] as Vector3).length() / float(columns - 1)
	# collider spheres in world space
	var spheres: Array = []
	var xf := rig.global_transform
	for c in colliders:
		spheres.append([xf * (rig.get_bone_global_pose(c.bone).origin) + xf.basis.orthonormalized() * (c.offset as Vector3), float(c.radius)])
	for it in iterations:
		for j in rows:
			var f := float(j) / float(rows - 1)
			var rest_row := _rest_h * lerpf(1.0, flare, f)
			for i in columns:
				var k := j * columns + i
				if i < columns - 1:
					_constrain(k, k + 1, rest_row, j == 0)
				if j < rows - 1:
					_constrain(k, k + columns, _rest_v, j == 0)
					if i < columns - 1:   # shear keeps it from collapsing into a rope
						_constrain(k, k + columns + 1, sqrt(rest_row * rest_row + _rest_v * _rest_v), j == 0)
		for k in range(columns, _p.size()):
			for s in spheres:
				var d: Vector3 = _p[k] - s[0]
				var r: float = s[1]
				if d.length_squared() < r * r:
					_p[k] = (s[0] as Vector3) + (d.normalized() if d.length() > 0.0001 else (a[2] as Vector3)) * r
	_rebuild()

func _constrain(a: int, b: int, rest: float, a_pinned: bool) -> void:
	var d := _p[b] - _p[a]
	var l := d.length()
	if l < 0.00001:
		return
	var diff := (l - rest) / l
	if a_pinned:
		_p[b] -= d * diff
	else:
		_p[a] += d * diff * 0.5
		_p[b] -= d * diff * 0.5

func _rebuild() -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(_p.size())
	norms.resize(_p.size())
	uvs.resize(_p.size())
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for j in rows:
		for i in columns:
			var k := j * columns + i
			var p := _p[k]
			verts[k] = p
			lo = lo.min(p)
			hi = hi.max(p)
			var dx := _p[j * columns + mini(i + 1, columns - 1)] - _p[j * columns + maxi(i - 1, 0)]
			var dy := _p[mini(j + 1, rows - 1) * columns + i] - _p[maxi(j - 1, 0) * columns + i]
			var nrm := dy.cross(dx)
			norms[k] = nrm.normalized() if nrm.length() > 0.00001 else Vector3.BACK
			uvs[k] = Vector2(float(i) / float(columns - 1), float(j) / float(rows - 1))
			if i < columns - 1 and j < rows - 1:
				idx.append_array([k, k + 1, k + columns, k + 1, k + columns + 1, k + columns])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	custom_aabb = AABB(lo, hi - lo).grow(0.2)

## Lowest point of the cloth (tests, ground checks).
func bottom_center() -> Vector3:
	return _p[(rows - 1) * columns + columns / 2] if not _p.is_empty() else Vector3.ZERO

## Current world position of particle (column i, row j).
func point(i: int, j: int) -> Vector3:
	return _p[j * columns + i]
