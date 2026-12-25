## A colossal carved face that fills the end of a tunnel or a wall, with its open mouth as a
## doorway. It is a sculpted height field: heavy brows, shut eyelids (no hollow sockets), a worn
## nose, sunken cheeks, cracks, and water stains running from the eyes. Painted cavity shading
## lives in the vertex colors, so PS1BakedLevel keeps it. Faces +Z, the floor is y = 0.
##
##   var face := PS1StoneFace.new()
##   face.width = 8.4; face.height = 8.4
##   face.mouth_width = 7.5          # the doorway: walkways and channel pass through
##   face.mouth_height = 4.1         # crown of the mouth
##   face.mouth_corner = 2.6         # height at the corners (keep it over the camera)
##   level.add_child(face)
##
## Put PS1GlowVeil.new() with `face.mouth_mesh()` behind it for light coming out of the mouth, and
## PS1Waterfall at `face.tear_points()` to make it weep.
@tool
class_name PS1StoneFace
extends MeshInstance3D

@export var width := 8.4:
	set(v): width = v; _rebuild()
@export var height := 8.4:
	set(v): height = v; _rebuild()
@export var mouth_width := 7.4:
	set(v): mouth_width = v; _rebuild()
@export var mouth_height := 4.0:
	set(v): mouth_height = v; _rebuild()
@export var mouth_corner := 2.6:
	set(v): mouth_corner = v; _rebuild()
## Depth of the carving, metres (how far the nose stands out).
@export var relief := 1.15:
	set(v): relief = v; _rebuild()
## Depth of the throat behind the face (towards -Z).
@export var throat := 0.7:
	set(v): throat = v; _rebuild()
## Grid size of the sculpture, metres.
@export var cell := 0.18:
	set(v): cell = v; _rebuild()
## Wet tear tracks running from the eyelids over the carving, down to the upper lip.
@export var tears := true:
	set(v): tears = v; _rebuild()
@export var tear_color := Color(0.62, 0.86, 0.7):
	set(v): tear_color = v; _rebuild()
## Strength of the painted light and shadow (1 = as carved; more reads from farther away).
@export var contrast := 1.0:
	set(v): contrast = v; _rebuild()
## 0..1: more cracks, chips, and a ragged dark gap where the head comes away from the wall.
@export var wear := 0.0:
	set(v): wear = v; _rebuild()
@export var seed_ := 7:
	set(v): seed_ = v; _rebuild()
## Box colliders for the stone beside the mouth (the mouth itself is always free).
@export var collide := false:
	set(v): collide = v; _rebuild()

var _noise := FastNoiseLite.new()
var _body: StaticBody3D
var _tears: MeshInstance3D

func _ready() -> void:
	if material_override == null:
		material_override = PS1.material(PS1Textures.carved_stone(), Color(0.8, 0.85, 0.75))
	_rebuild()

## Height of the mouth opening at x (0 outside it).
func mouth_top(x: float) -> float:
	var hm := mouth_width * 0.5
	if absf(x) >= hm - 0.001:
		return 0.0
	var t := 1.0 - pow(absf(x) / hm, 2.0)
	# a dip in the middle of the upper lip
	return mouth_corner + (mouth_height - mouth_corner) * pow(t, 0.7) - 0.16 * exp(-pow(x / (width * 0.045), 2.0))

## The inner corners under the eyelids, where tears start (local).
func tear_points() -> PackedVector3Array:
	var hw := width * 0.5
	var f := height - mouth_height
	var y := mouth_height + f * 0.43
	var out := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		var x := s * hw * 0.34
		out.append(Vector3(x, y, _depth(x, y) + 0.04))
	return out

static func _bump(d: float) -> float:
	return exp(-d * d)

## Sculpted depth (towards +Z) at (x, y).
func _depth(x: float, y: float) -> float:
	var hw := width * 0.5
	var mh := mouth_height
	var f := height - mh                 # the part of the face above the mouth
	var ax := absf(x)
	var u := ax / hw
	# head: an oval dome standing out of the rock
	var oval := _oval(x, y)
	var head := 1.0 - smoothstep(0.86, 1.02, oval)
	var z := head * (0.22 + 0.34 * sqrt(maxf(0.0, 1.0 - u * u * 0.8)))
	# a carved veil around the head, so the face has a frame at any distance
	z += 0.34 * _bump((oval - 1.09) / 0.055) * smoothstep(mouth_corner * 0.6, mouth_corner * 1.2, y)
	# lips: a heavy ridge following the mouth
	var lip_y := mouth_top(clampf(x, -mouth_width * 0.5 + 0.01, mouth_width * 0.5 - 0.01))
	z += 0.46 * _bump((y - lip_y - 0.2) / 0.2) * (1.0 - 0.3 * u)
	z -= 0.14 * _bump((y - lip_y - 0.52) / 0.13) * (1.0 - smoothstep(0.55, 0.85, u))
	# nose: narrow bridge widening into wings, cut flat underneath
	var tip := mh + f * 0.13
	var top := mh + f * 0.62
	var along := clampf((top - y) / (top - tip), 0.0, 1.0)
	var half := lerpf(hw * 0.055, hw * 0.15, along * along)
	var nose := (1.0 - smoothstep(0.45, 1.5, ax / half)) * smoothstep(tip - 0.16, tip + 0.1, y) * (1.0 - smoothstep(top - 0.1, top + 0.25, y))
	z += nose * lerpf(0.22, 0.95, along)
	var wing := Vector2((ax - hw * 0.15) / (hw * 0.075), (y - tip - 0.12) / (f * 0.075))
	z += 0.34 * _bump(wing.length())
	# brows: high at the middle, sinking outwards (grief)
	var by := mh + f * 0.66 - f * 0.1 * clampf((u - 0.1) / 0.65, 0.0, 1.0)
	z += 0.5 * _bump((y - by) / (f * 0.065)) * smoothstep(0.02, 0.14, u) * (1.0 - smoothstep(0.62, 0.86, u))
	z -= 0.16 * _bump(x / (hw * 0.035)) * _bump((y - mh - f * 0.7) / (f * 0.09))   # the knot between them
	# eyes: sockets, then a swollen shut lid in each
	var ex := (ax - hw * 0.42) / (hw * 0.235)
	var ey := (y - mh - f * 0.47) / (f * 0.125)
	var er := sqrt(ex * ex + ey * ey)
	z -= 0.3 * (1.0 - smoothstep(0.75, 1.55, er))
	var lid := Vector2(ex * 1.25, ey * 1.45).length()
	z += 0.4 * sqrt(maxf(0.0, 1.0 - lid * lid))
	z -= 0.1 * _bump((ey - _slit(ex)) / 0.11) * (1.0 - smoothstep(0.55, 0.8, absf(ex)))
	# cheekbones over hollow cheeks
	z += 0.3 * _bump(Vector2((u - 0.66) / 0.17, (y - mh - f * 0.24) / (f * 0.14)).length())
	z -= 0.1 * _bump(Vector2((u - 0.47) / 0.12, (y - mh - f * 0.06) / (f * 0.14)).length())
	# fold from the nose down to the corners of the mouth
	var fold_t := clampf((ax - hw * 0.19) / (hw * 0.55), 0.0, 1.0)
	var fold_y := lerpf(tip + f * 0.04, mouth_corner + f * 0.12, fold_t * fold_t)
	z += (0.2 * _bump((y - fold_y - 0.17) / 0.15) - 0.18 * _bump((y - fold_y + 0.06) / 0.11)) * smoothstep(0.17, 0.25, u) * (1.0 - smoothstep(0.75, 0.92, u))
	# forehead furrows
	for k: float in [0.79, 0.88]:
		z -= 0.085 * _bump((y - mh - f * k - 0.05 * sin(x * 1.7)) / 0.085) * (1.0 - smoothstep(0.35, 0.65, u))
	z += _noise.get_noise_2d(x * 9.0, y * 9.0) * 0.07
	return z * relief

## 1 on the outline of the head: wide at the cheeks, narrower towards the crown.
func _oval(x: float, y: float) -> float:
	var f := height - mouth_height
	var taper := 1.0 - 0.2 * clampf((y - mouth_height) / f, 0.0, 1.0)
	return Vector2(x / (width * 0.5 * 0.95 * taper), (y - mouth_height * 0.95) / (f * 1.1)).length()

static func _slit(ex: float) -> float:
	return -0.12 - 0.32 * (1.0 - ex * ex) + 0.3

## Painted light: upward faces pale, hollows and undersides dark, stains and cracks.
func _paint(x: float, y: float, cracks: Array) -> Color:
	var hw := width * 0.5
	var mh := mouth_height
	var f := height - mh
	var z := _depth(x, y)
	var r := 0.3
	var avg := (_depth(x - r, y) + _depth(x + r, y) + _depth(x, y - r) + _depth(x, y + r)) * 0.25
	var shade := 0.95 + clampf((z - avg) * 2.6, -0.45, 0.4)
	var up := (_depth(x, y - 0.12) - _depth(x, y + 0.12)) / 0.24    # > 0: the surface looks up
	shade += clampf(up * 0.34, -0.34, 0.3)
	var ex := (absf(x) - hw * 0.42) / (hw * 0.235)
	var ey := (y - mh - f * 0.47) / (f * 0.125)
	if absf(ex) < 0.82:
		shade *= 1.0 - 0.6 * _bump((ey - _slit(ex)) / 0.13)          # the closed line of the eyes
	# nostrils
	shade *= 1.0 - 0.65 * _bump(Vector2((absf(x) - hw * 0.085) / (hw * 0.045), (y - mh - f * 0.11) / (f * 0.03)).length())
	for c: PackedVector2Array in cracks:
		for i in c.size() - 1:
			var p := Geometry2D.get_closest_point_to_segment(Vector2(x, y), c[i], c[i + 1])
			if p.distance_to(Vector2(x, y)) < cell * 0.6:
				shade *= 0.55
				break
	# painted relief, so the features read from across a hall: brow shadow, nose flanks, the
	# shadow under the nose, the dark line under the upper lip and the pale lip above it
	var u := absf(x) / hw
	var by := mh + f * 0.66 - f * 0.1 * clampf((u - 0.1) / 0.65, 0.0, 1.0)
	shade *= 1.0 - 0.42 * _bump((y - by + f * 0.085) / (f * 0.045)) * smoothstep(0.08, 0.2, u) * (1.0 - smoothstep(0.68, 0.84, u))
	shade *= 1.0 + 0.2 * _bump((y - by - f * 0.01) / (f * 0.04)) * smoothstep(0.02, 0.14, u) * (1.0 - smoothstep(0.62, 0.86, u))
	var tip := mh + f * 0.13
	var down := clampf((mh + f * 0.62 - y) / (f * 0.49), 0.0, 1.0)
	var flank := absf(absf(x) - lerpf(hw * 0.075, hw * 0.18, down * down))
	if y > tip and y < mh + f * 0.62:
		shade *= 1.0 - 0.34 * _bump(flank / (hw * 0.035))
	shade *= 1.0 - 0.55 * _bump((y - tip + f * 0.035) / (f * 0.035)) * (1.0 - smoothstep(0.13, 0.21, u))
	var lip := y - mouth_top(clampf(x, -mouth_width * 0.5 + 0.01, mouth_width * 0.5 - 0.01))
	shade *= 1.0 - 0.55 * _bump(lip / 0.11)
	shade *= 1.0 + 0.28 * _bump((lip - 0.3) / 0.12)
	shade = maxf(0.0, (shade - 0.95) * 1.25 + 0.95)
	var col := Color(shade, shade, shade)
	# wet tear stains from the eyelids down over the lips
	var wob := hw * 0.34 + 0.09 * sin(y * 4.1) + 0.05 * sin(y * 11.0)
	var sw := 0.15 + 0.06 * sin(y * 7.0)
	if y < mh + f * 0.43 and absf(absf(x) - wob) < sw:
		col = Color(col.r * 0.26, col.g * 0.36, col.b * 0.3)
	var side := absf(absf(x) - wob - 0.34 - 0.06 * sin(y * 6.0))
	if y < mh + f * 0.34 and side < 0.07:
		col = Color(col.r * 0.55, col.g * 0.68, col.b * 0.55)
	# moss climbing the lower sides
	var moss := smoothstep(0.0, 1.0, (mouth_corner + f * 0.3 - y) / 1.6) * clampf(0.5 + _noise.get_noise_2d(x * 4.0 + 50.0, y * 4.0) * 2.5, 0.0, 1.0)
	col = col.lerp(Color(col.r * 0.55, col.g * 0.72, col.b * 0.4), moss)
	# the rock around the head falls into shadow, so the face has an outline
	var oval := _oval(x, y)
	var high := smoothstep(mouth_corner * 0.6, mouth_corner * 1.2, y)
	# with wear the outline breaks up and a black gap opens where the head comes loose
	var ragged := oval + _noise.get_noise_2d(x * 7.0 + 9.0, y * 7.0) * 0.07 * wear
	var k := lerpf(1.0, 0.28, smoothstep(0.93, 1.0, ragged))
	k = lerpf(k, 0.62, _bump((ragged - 1.09) / 0.05) * high)
	k *= 1.0 - 0.85 * wear * _bump((ragged - 1.01) / 0.028) * high
	# chips knocked out of the stone
	k *= 1.0 - 0.45 * wear * smoothstep(0.34, 0.46, _noise.get_noise_2d(x * 11.0 + 31.0, y * 11.0))
	col = Color(maxf(0.0, (col.r - 0.95) * contrast + 0.95), maxf(0.0, (col.g - 0.95) * contrast + 0.95), maxf(0.0, (col.b - 0.95) * contrast + 0.95))
	return Color(col.r * k, col.g * k, col.b * k)

func _crack_lines() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	for i in 4 + int(round(wear * 9.0)):
		var p := Vector2(rng.randf_range(-0.6, 0.6) * width * 0.5, rng.randf_range(mouth_height + (height - mouth_height) * 0.55, height * 0.95))
		if i >= 4:   # worn: cracks over cheeks and sides too
			p = Vector2(rng.randf_range(-0.9, 0.9) * width * 0.5, rng.randf_range(mouth_height * 0.8, height * 0.9))
		var line := PackedVector2Array([p])
		for k in 5:
			p += Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.42, -0.1))
			line.append(p)
		out.append(line)
	return out

func _rebuild() -> void:
	if not is_inside_tree():
		return
	_noise.seed = seed_
	_noise.frequency = 0.16
	var hw := width * 0.5
	var hm := minf(mouth_width * 0.5, hw)
	var cracks := _crack_lines()
	# columns: the sides of the mouth get their own, so the opening has a clean edge
	var xs := PackedFloat32Array()
	for seg: Array in [[-hw, -hm], [-hm, hm], [hm, hw]]:
		var n := maxi(int(ceil((seg[1] - seg[0]) / cell)), 1)
		for i in n:
			xs.append(lerpf(seg[0], seg[1], float(i) / n))
	xs.append(hw)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := maxi(int(ceil((height - mouth_corner) / cell)), 2)
	var side_rows := maxi(int(ceil(height / cell)), 2)
	for i in xs.size() - 1:
		var xa := xs[i]
		var xb := xs[i + 1]
		if xb - xa < 0.0005:
			continue
		var inside := absf((xa + xb) * 0.5) < hm
		var n := rows if inside else side_rows
		# just inside the corner the edge is the corner height, not the floor
		var ya := mouth_top(clampf(xa, -hm + 0.002, hm - 0.002)) if inside else 0.0
		var yb := mouth_top(clampf(xb, -hm + 0.002, hm - 0.002)) if inside else 0.0
		for j in n:
			var a := Vector2(xa, lerpf(ya, height, float(j) / n))
			var b := Vector2(xb, lerpf(yb, height, float(j) / n))
			var c := Vector2(xb, lerpf(yb, height, float(j + 1) / n))
			var d := Vector2(xa, lerpf(ya, height, float(j + 1) / n))
			for p: Vector2 in [a, c, b, a, d, c]:
				_vertex(st, p, cracks)
		if inside:   # the throat: the underside of the upper lip going back
			_strip(st, Vector3(xa, ya, _depth(xa, ya)), Vector3(xb, yb, _depth(xb, yb)), Vector3.DOWN)
	# the jambs, inside of each corner
	for s: float in [-1.0, 1.0]:
		if hm >= hw:
			continue
		var k := 6
		for j in k:
			var y0 := mouth_corner * j / k
			var y1 := mouth_corner * (j + 1) / k
			_strip(st, Vector3(s * hm, y0, _depth(s * hm, y0)), Vector3(s * hm, y1, _depth(s * hm, y1)), Vector3(-s, 0, 0))
	mesh = st.commit()
	_colliders(hw, hm)
	_tear_ribbons()

## Ribbons of water that hug the sculpted surface (the PS1Waterfall shader scrolls them).
func _tear_ribbons() -> void:
	if _tears:
		_tears.free()
		_tears = null
	if not tears:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := 0
	for from: Vector3 in tear_points():
		var side := signf(from.x)
		for track: Array in [[0.0, 0.17, 1.0], [0.32, 0.09, 0.72]]:
			var x0: float = from.x + side * track[0]
			var w: float = track[1]
			var end := mouth_top(clampf(x0, -mouth_width * 0.5 + 0.02, mouth_width * 0.5 - 0.02)) + 0.02
			var y0 := end + (from.y - end) * float(track[2])
			var n := maxi(int((y0 - end) / cell) + 1, 2)
			var prev: Array = []
			for i in n + 1:
				var t := float(i) / n
				var y := lerpf(y0, end, t)
				var x := x0 + 0.07 * sin(y * 3.3 + k) * t
				var half := w * (0.45 + 0.55 * t) * 0.5
				var row := [Vector3(x - half, y, _depth(x - half, y) + 0.05), Vector3(x + half, y, _depth(x + half, y) + 0.05), t * (y0 - end)]
				if not prev.is_empty():
					for v: Array in [[prev[0], 0.0, prev[2]], [row[1], 1.0, row[2]], [prev[1], 1.0, prev[2]], [prev[0], 0.0, prev[2]], [row[0], 0.0, row[2]], [row[1], 1.0, row[2]]]:
						st.set_normal(Vector3.BACK)
						st.set_uv(Vector2(v[1], v[2]))
						st.add_vertex(v[0])
				prev = row
			k += 1
	_tears = MeshInstance3D.new()
	_tears.name = "Tears"
	_tears.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://addons/ps1_godot/shaders/ps1_waterfall.gdshader")
	m.set_shader_parameter("color", tear_color)
	m.set_shader_parameter("density", 0.85)
	m.set_shader_parameter("length_m", height - mouth_height)
	m.set_shader_parameter("speed", 0.7)
	_tears.material_override = m
	_tears.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tears.set_meta("ps1_no_bake", true)
	_tears.set_meta("ps1_no_audit", true)
	add_child(_tears)

func _vertex(st: SurfaceTool, p: Vector2, cracks: Array) -> void:
	var e := 0.07
	var n := Vector3(-(_depth(p.x + e, p.y) - _depth(p.x - e, p.y)) / (2.0 * e),
		-(_depth(p.x, p.y + e) - _depth(p.x, p.y - e)) / (2.0 * e), 1.0).normalized()
	st.set_normal(n)
	st.set_color(_paint(p.x, p.y, cracks))
	st.set_uv(Vector2(p.x, -p.y) / 2.0)
	st.add_vertex(Vector3(p.x, p.y, _depth(p.x, p.y)))

## A quad from the edge (a, b) on the face back into the throat, facing `into`.
func _strip(st: SurfaceTool, a: Vector3, b: Vector3, into: Vector3) -> void:
	var a2 := Vector3(a.x, a.y, -throat)
	var b2 := Vector3(b.x, b.y, -throat)
	var tris := [a, b, b2, a, b2, a2]
	if (b - a).cross(b2 - a).dot(into) > 0.0:   # Godot front faces are clockwise
		tris = [a, b2, b, a, a2, b2]
	for p: Vector3 in tris:
		var deep := clampf(-p.z / maxf(throat, 0.01), 0.0, 1.0)
		var k := lerpf(0.55, 0.2, deep)
		st.set_normal(into)
		st.set_color(Color(k * 0.8, k, k * 0.85))
		st.set_uv(Vector2(p.x + p.z, p.y + p.z) / 2.0)
		st.add_vertex(p)

## Flat mesh filling the mouth opening, at depth z (for a glow or a veil). UV.y = 0 at the crown.
func mouth_mesh(z := -0.4, segments := 16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hm := mouth_width * 0.5
	for i in segments:
		var xa := lerpf(-hm, hm, float(i) / segments)
		var xb := lerpf(-hm, hm, float(i + 1) / segments)
		var ta := maxf(mouth_top(xa), mouth_corner)
		var tb := maxf(mouth_top(xb), mouth_corner)
		for p: Vector2 in [Vector2(xa, 0), Vector2(xb, tb), Vector2(xb, 0), Vector2(xa, 0), Vector2(xa, ta), Vector2(xb, tb)]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(p.x / mouth_width + 0.5, 1.0 - p.y / mouth_height))
			st.add_vertex(Vector3(p.x, p.y, z))
	return st.commit()

func _colliders(hw: float, hm: float) -> void:
	if _body:
		_body.free()
		_body = null
	if not collide or hw - hm < 0.01:
		return
	_body = StaticBody3D.new()
	for s: float in [-1.0, 1.0]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(hw - hm, height, throat + 0.3)
		cs.shape = b
		cs.position = Vector3(s * (hm + hw) * 0.5, height * 0.5, (0.3 - throat) * 0.5)
		_body.add_child(cs)
	add_child(_body)
