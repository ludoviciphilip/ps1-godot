## Crypt pieces for the PS1Gothic builder: ribbed vaults on worn columns, burial niches with
## shrouded bodies, standing tomb lids with faceless effigies, sarcophagi, roots, ash drifts,
## floor grates over bones, a pointed double door, a skylight and candles. It is a PS1Gothic,
## so both sets of shapes share one builder:
##
##   var g := PS1Crypt.new()
##   g.floor_slab(Vector3.ZERO, Vector2(12, 28), [Rect2(2, -8, 1.6, 1.6)])
##   g.floor_grate(Vector3(2.8, 0, -7.2), Vector2(1.6, 1.6))
##   g.effigy_slab(Vector3(-5, 0, -6), PI / 2.0, 1, "cracked")
##   add_child(g.build(materials))
##
## Pieces draw their frame in the current surface and their details in fixed surface names
## ("rib", "effigy", "shade" (painted shadow and cracks), "shroud", "dark", "bone", "iron", "bark", "ash", "door", "groove", "glow",
## "wax"), so one materials dictionary dresses the whole crypt. Textures for each are in
## PS1Textures (crypt_stone, crypt_floor, carved_stone, shroud, root_bark, grave_ash, bone,
## door_wood, rusty_iron, wax).
##
## Every piece faces +Z at rot_y 0 and solid pieces collide as one or two simple shapes.
class_name PS1Crypt
extends PS1Gothic

const EFFIGY_VARIANTS := 3
const EFFIGY_STATES := ["whole", "cracked", "fallen"]

func _init() -> void:
	# carved figures, roots and wrapped bodies are organic: no facets on their gentle turns
	smooth_angles = {effigy = 62.0, bark = 75.0, shroud = 50.0}

func _use(name_: String) -> String:
	var prev := _cur
	_cur = name_
	return prev

func _place(pos: Vector3, rot_y: float) -> Transform3D:
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y), pos)
	return old

func _col(center: Vector3, size: Vector3, basis := Basis()) -> void:
	var bs := BoxShape3D.new()
	bs.size = size
	_shapes.append([xform * Transform3D(basis, center), bs])

## Flat quad facing `normal` (no winding to work out).
func _face(normal: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, sub := false) -> void:
	quad_away((a + b + c + d) * 0.25 - normal, a, b, c, d, sub)

func _tri_face(normal: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	tri_away((a + b + c) / 3.0 - normal, a, b, c)

## A carved line on a face looking +Z: the shadowed wall of the cut, the lit lower lip
## ("rib") and a thin core deep inside (the current surface).
func _groove(pts: PackedVector3Array, width: float) -> void:
	var at := func(off: Vector3) -> PackedVector3Array:
		var out := PackedVector3Array()
		for p in pts:
			out.append(p + off)
		return out
	var prev := _use("rib")
	ribbon(at.call(Vector3(width * 0.95, -width * 0.7, 0.002)), width * 1.1)
	_cur = "dark"
	ribbon(at.call(Vector3(-width * 0.25, width * 0.18, 0.007)), width * 2.1)
	_cur = prev
	ribbon(at.call(Vector3(width * 0.3, -width * 0.2, 0.012)), width * 0.42)

## A flat strip along `pts`, `width` wide, facing `normal` (grooves, cracks, wraps).
func ribbon(pts: PackedVector3Array, width: float, normal := Vector3(0, 0, 1)) -> PS1Crypt:
	for i in pts.size() - 1:
		var d := pts[i + 1] - pts[i]
		if d.length() < 0.001:
			continue
		var s := d.cross(normal).normalized() * width * 0.5
		var e := d.normalized() * width * 0.3
		_face(normal, pts[i] - e - s, pts[i + 1] + e - s, pts[i + 1] + e + s, pts[i] - e + s)
	return self

# ------------------------------------------------------------------ architecture

## Height (0..1) of a pointed arch at offset t (-1..1) from its middle. `point` sharpens it.
static func vault_curve(t: float, point := 0.6) -> float:
	var a := minf(absf(t), 1.0)
	return sqrt(maxf((1.0 + point) * (1.0 + point) - (a + point) * (a + point), 0.0)) / sqrt(1.0 + 2.0 * point)

## One bay of a ribbed cross vault seen from below. `center` = floor point under the middle of
## the bay, `size` = (x, z) of the bay, `spring` = height where the vault starts, `rise` = how
## much the crown is above it. Ribs run along the diagonals and the `edges` chosen (bit 1 = -Z,
## 2 = +X, 4 = +Z, 8 = -X). `opening` (x, z) leaves a hole at the crown (skylight). No collision.
func ribbed_vault(center: Vector3, size: Vector2, spring: float, rise: float, opening := Vector2.ZERO,
		segments := 8, rib := 0.18, edges := 15) -> PS1Crypt:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var at := func(u: float, v: float) -> Vector3:
		return center + Vector3(u * hx, spring + rise * maxf(vault_curve(u), vault_curve(v)), v * hz)
	var ou := opening.x / size.x
	var ov := opening.y / size.y
	var coords := func(o: float) -> Array:
		var out := []
		for i in segments + 1:
			var t := -1.0 + 2.0 * i / segments
			if o <= 0.0 or absf(absf(t) - o) > 0.08:
				out.append(t)
		if o > 0.0:
			out.append(-o)
			out.append(o)
		out.sort()
		return out
	var us: Array = coords.call(ou)
	var vs: Array = coords.call(ov)
	var down := Vector3.DOWN
	for i in us.size() - 1:
		for j in vs.size() - 1:
			var u0: float = us[i]
			var u1: float = us[i + 1]
			var v0: float = vs[j]
			var v1: float = vs[j + 1]
			var um := (u0 + u1) * 0.5
			var vm := (v0 + v1) * 0.5
			if absf(um) < ou and absf(vm) < ov:
				continue
			var a: Vector3 = at.call(u0, v0)
			var b: Vector3 = at.call(u1, v0)
			var c: Vector3 = at.call(u1, v1)
			var d: Vector3 = at.call(u0, v1)
			# split along the groin so the crease stays sharp
			if um * vm > 0.0:
				_tri_face(down, a, b, c)
				_tri_face(down, a, c, d)
			else:
				_tri_face(down, a, b, d)
				_tri_face(down, b, c, d)
	var prev := _use("rib")
	var lines := []
	if edges & 1: lines.append([Vector2(-1, -1), Vector2(1, -1)])
	if edges & 2: lines.append([Vector2(1, -1), Vector2(1, 1)])
	if edges & 4: lines.append([Vector2(1, 1), Vector2(-1, 1)])
	if edges & 8: lines.append([Vector2(-1, 1), Vector2(-1, -1)])
	lines.append([Vector2(-1, -1), Vector2(1, 1)])
	lines.append([Vector2(1, -1), Vector2(-1, 1)])
	for l in lines:
		var run := PackedVector3Array()
		for i in segments + 1:
			var q: Vector2 = (l[0] as Vector2).lerp(l[1], float(i) / segments)
			if ou > 0.0 and absf(q.x) < ou - 0.01 and absf(q.y) < ov - 0.01:
				_rib(run, rib)
				run = PackedVector3Array()
				continue
			run.append(at.call(q.x, q.y))
		_rib(run, rib)
	if ou > 0.0:
		var ring := PackedVector3Array()
		for q in [Vector2(-ou, -ov), Vector2(ou, -ov), Vector2(ou, ov), Vector2(-ou, ov), Vector2(-ou, -ov)]:
			ring.append(at.call(q.x, q.y))
		_rib(ring, rib * 1.3)
	_cur = prev
	return self

## Pointed barrel vault over a corridor section seen from below: `size` = (x, z), the tunnel runs
## along Z (or X with along_x). A transverse rib closes the near (-) end. No collision.
func barrel_vault(center: Vector3, size: Vector2, spring: float, rise: float, along_x := false, segments := 6, rib := 0.16) -> PS1Crypt:
	var half_w := (size.y if along_x else size.x) * 0.5
	var half_l := (size.x if along_x else size.y) * 0.5
	var at := func(u: float, l: float) -> Vector3:
		var y := spring + rise * vault_curve(u)
		return center + (Vector3(l, y, u * half_w) if along_x else Vector3(u * half_w, y, l))
	for i in segments:
		var u0 := -1.0 + 2.0 * i / segments
		var u1 := -1.0 + 2.0 * (i + 1) / segments
		_face(Vector3.DOWN, at.call(u0, -half_l), at.call(u1, -half_l), at.call(u1, half_l), at.call(u0, half_l), true)
	if rib > 0.0:
		var pts := PackedVector3Array()
		for i in segments + 1:
			pts.append(at.call(-1.0 + 2.0 * i / segments, -half_l))
		var prev := _use("rib")
		_rib(pts, rib)
		_cur = prev
	return self

## A standing stone carved with broken abstract grooves that glow faintly (surfaces: the current
## one for the slab, "rib", "dark", "groove"): a marker for a relic, a chest or a sealed way.
## Faces +Z, one box collider.
func rune_stele(base: Vector3, rot_y := 0.0, height := 2.4, width := 1.0, seed_ := 1) -> PS1Crypt:
	var old := _place(base, rot_y)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var hw := width * 0.5
	var shoulder := height - width * 0.5
	box(Vector3(0, 0.12, 0), Vector3(width + 0.35, 0.24, 0.5), 0.0, false, false)
	box(Vector3(0, shoulder * 0.5, 0), Vector3(width, shoulder, 0.3), 0.0, false, false)
	# pointed head
	var apex := Vector3(0, height, 0)
	for z: float in [0.15, -0.15]:
		_tri_face(Vector3(0, 0, signf(z)), Vector3(-hw, shoulder, z), Vector3(hw, shoulder, z), apex + Vector3(0, 0, z))
	for s: float in [-1.0, 1.0]:
		_face(Vector3(s, 1, 0), Vector3(s * hw, shoulder, -0.15), Vector3(s * hw, shoulder, 0.15), apex + Vector3(0, 0, 0.15), apex + Vector3(0, 0, -0.15))
	var prev := _use("groove")
	for k in 2:
		var x := (k - 0.5) * width * 0.38
		var pts := PackedVector3Array()
		var y := 0.45
		while y < shoulder - 0.05:
			pts.append(Vector3(x + rng.randf_range(-0.1, 0.1), y, 0.16))
			y += rng.randf_range(0.22, 0.34)
		if pts.size() > 2:
			_groove(pts, 0.05)
			var p := pts[pts.size() / 2]
			_groove(PackedVector3Array([p, p + Vector3(signf(x) * 0.12, 0.16, 0)]), 0.032)
	_cur = prev
	_col(Vector3(0, height * 0.5, 0), Vector3(width, height, 0.34))
	xform = old
	return self

## Square-section moulding hanging under the points of an arc.
func _rib(pts: PackedVector3Array, width: float) -> void:
	var drop := Vector3(0, -width, 0)
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var d := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var s := Vector3(-d.z, 0, d.x) * width * 0.5
		_face(Vector3.DOWN, a - s + drop, b - s + drop, b + s + drop, a + s + drop)
		_face(s, a + s + drop, b + s + drop, b + s, a + s)
		_face(-s, a - s, b - s, b - s + drop, a - s + drop)

## Worn octagonal column: plinth, chipped and uneven shaft, flared capital where the ribs land.
## `height` = top of the capital. Collides as one cylinder.
func worn_column(base: Vector3, radius := 0.35, height := 5.0, seed_ := 1, collide := true) -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	box(base + Vector3(0, 0.2, 0), Vector3(radius * 2.9, 0.4, radius * 2.9), 0.0, false, false)
	var prof := [Vector2(1.3, 0.4), Vector2(1.02, 0.62), Vector2(0.94, 1.3), Vector2(1.0, height * 0.45),
		Vector2(0.9, height * 0.68), Vector2(0.95, height - 0.62), Vector2(1.12, height - 0.55),
		Vector2(0.92, height - 0.45), Vector2(1.45, height - 0.18)]
	var rings := []
	for k in prof.size():
		var r := []
		for i in 8:
			var a := TAU * i / 8.0 + PI / 8.0
			var rr: float = prof[k].x * radius
			if k > 1 and k < 6 and rng.randf() < 0.22:
				rr *= rng.randf_range(0.82, 0.92)   # a chip
			r.append(base + Vector3(cos(a) * rr, prof[k].y, sin(a) * rr))
		rings.append(r)
	for k in prof.size() - 1:
		var axis := base + Vector3(0, (prof[k].y + prof[k + 1].y) * 0.5, 0)
		for i in 8:
			var j := (i + 1) % 8
			quad_away(axis, rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i], true)
	box(base + Vector3(0, height - 0.09, 0), Vector3(radius * 3.1, 0.18, radius * 3.1), 0.0, true, false)
	if collide:
		var cs := CylinderShape3D.new()
		cs.radius = radius * 1.3
		cs.height = height
		_shapes.append([xform * Transform3D(Basis(), base + Vector3.UP * height * 0.5), cs])
	return self

## Floor `size` (x, z) with its top at center.y and rectangular `holes` (Rect2 in XZ, world
## coordinates of this builder) left open, for floor_grate().
func floor_slab(center: Vector3, size: Vector2, holes: Array = [], thick := 0.5) -> PS1Crypt:
	var x0 := center.x - size.x * 0.5
	var x1 := center.x + size.x * 0.5
	var z0 := center.z - size.y * 0.5
	var z1 := center.z + size.y * 0.5
	var zs := [z0, z1]
	for h: Rect2 in holes:
		for z in [h.position.y, h.end.y]:
			if z > z0 and z < z1:
				zs.append(z)
	zs.sort()
	for i in zs.size() - 1:
		var a: float = zs[i]
		var b: float = zs[i + 1]
		if b - a < 0.001:
			continue
		var cuts := []
		for h: Rect2 in holes:
			if h.position.y < b - 0.001 and h.end.y > a + 0.001:
				cuts.append(Vector2(h.position.x, h.end.x))
		cuts.sort_custom(func(p, q): return p.x < q.x)
		var t := x0
		var spans := []
		for c: Vector2 in cuts:
			if c.x > t:
				spans.append(Vector2(t, minf(c.x, x1)))
			t = maxf(t, c.y)
		if t < x1:
			spans.append(Vector2(t, x1))
		for s: Vector2 in spans:
			box(Vector3((s.x + s.y) * 0.5, center.y - thick * 0.5, (a + b) * 0.5), Vector3(s.y - s.x, thick, b - a))
	return self

## Grate set flush with the floor over a shallow pit with bones. `center` = floor level at the
## middle; leave a hole of the same size in the floor (floor_slab). Collides flat at floor level.
## Surfaces: "iron", "dark" (the pit), "bone".
func floor_grate(center: Vector3, size := Vector2(1.6, 1.6), depth := 0.55, seed_ := 1) -> PS1Crypt:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var prev := _use("dark")
	var y := center + Vector3(0, -depth, 0)
	_face(Vector3.UP, y + Vector3(-hx, 0, -hz), y + Vector3(hx, 0, -hz), y + Vector3(hx, 0, hz), y + Vector3(-hx, 0, hz), true)
	for s: float in [-1.0, 1.0]:
		_face(Vector3(-s, 0, 0), y + Vector3(s * hx, 0, -hz), y + Vector3(s * hx, 0, hz), center + Vector3(s * hx, 0, hz), center + Vector3(s * hx, 0, -hz))
		_face(Vector3(0, 0, -s), y + Vector3(-hx, 0, s * hz), y + Vector3(hx, 0, s * hz), center + Vector3(hx, 0, s * hz), center + Vector3(-hx, 0, s * hz))
	bones(y, minf(hx, hz) * 0.8, 9, seed_)
	_cur = "iron"
	# a heavy frame, a square grid of thick bars woven at one level and a rivet on every node:
	# forged iron, not wooden slats
	var frame := 0.15
	for s: float in [-1.0, 1.0]:
		box(center + Vector3(s * (hx - frame * 0.5), -0.045, 0), Vector3(frame, 0.1, size.y), 0.0, false, false)
		box(center + Vector3(0, -0.045, s * (hz - frame * 0.5)), Vector3(size.x - frame * 2.0, 0.1, frame), 0.0, false, false)
	var nx := maxi(int(round((size.x - frame * 2.0) / 0.3)), 2)
	var nz := maxi(int(round((size.y - frame * 2.0) / 0.3)), 2)
	var ix := (size.x - frame * 2.0) / nx
	var iz := (size.y - frame * 2.0) / nz
	for i in range(1, nx):
		box(center + Vector3(-hx + frame + ix * i, -0.043, 0), Vector3(0.07, 0.08, size.y - frame * 2.0), 0.0, false, false)
	for j in range(1, nz):
		box(center + Vector3(0, -0.047, -hz + frame + iz * j), Vector3(size.x - frame * 2.0, 0.08, 0.07), 0.0, false, false)
	var studs: Array[Vector3] = []
	for i in range(1, nx):
		for j in range(1, nz):
			studs.append(Vector3(-hx + frame + ix * i, 0, -hz + frame + iz * j))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 0.0, 1.0]:
			studs.append(Vector3(sx * (hx - frame * 0.5), 0, sz * (hz - frame * 0.5)))
	for p in studs:
		var top := center + p + Vector3(0, 0.009, 0)
		var q := [center + p + Vector3(-0.055, -0.002, 0), center + p + Vector3(0, -0.002, 0.055),
			center + p + Vector3(0.055, -0.002, 0), center + p + Vector3(0, -0.002, -0.055)]
		for e in 4:
			tri_away(center + p + Vector3(0, -0.2, 0), q[e], q[(e + 1) % 4], top)
	_cur = prev
	_col(center + Vector3(0, -0.08, 0), Vector3(size.x, 0.16, size.y))
	return self

## A scatter of skulls and long bones on the ground ("bone" surface). No collision.
func bones(base: Vector3, radius := 0.6, count := 8, seed_ := 1) -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use("bone")
	for i in count:
		var p := base + Vector3(rng.randf_range(-1, 1) * radius, 0.05, rng.randf_range(-1, 1) * radius)
		if i % 4 == 0:
			_skull(p + Vector3(0, 0.05, 0), rng.randf_range(0.11, 0.14), rng.randf() * TAU)
		else:
			var d := Vector3(cos(rng.randf() * TAU), rng.randf_range(-0.1, 0.25), sin(rng.randf() * TAU)).normalized() * rng.randf_range(0.14, 0.24)
			limb(p - d, p + d, 0.028, 0.028, 3)
	_cur = prev
	return self

func _skull(c: Vector3, r: float, rot: float) -> void:
	var b := Basis(Vector3.UP, rot)
	var top := c + Vector3(0, r, 0)
	var ring := []
	for i in 6:
		var a := TAU * i / 6.0
		ring.append(c + b * Vector3(cos(a) * r, 0, sin(a) * r * 1.2))
	for i in 6:
		tri_away(c, top, ring[i], ring[(i + 1) % 6])
		tri_away(c, c - Vector3(0, r * 0.6, 0), ring[(i + 1) % 6], ring[i])

# ------------------------------------------------------------------ the dead

## A body wrapped in its shroud, lying along X, `center` = the surface it rests on.
## "shroud" surface. No collision (it goes on shelves and in coffins).
func shrouded_body(center: Vector3, length := 1.75, rot_y := 0.0, seed_ := 1) -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(center, rot_y)
	var prev := _use("shroud")
	var k := length / 1.75
	# x (-0.5 head .. 0.5 feet), half depth, height
	var prof := [Vector3(-0.5, 0.06, 0.1), Vector3(-0.44, 0.15, 0.27), Vector3(-0.35, 0.11, 0.19),
		Vector3(-0.24, 0.25, 0.3), Vector3(-0.02, 0.2, 0.24), Vector3(0.18, 0.19, 0.22),
		Vector3(0.38, 0.11, 0.17), Vector3(0.5, 0.1, 0.25)]
	var rings := []
	for p: Vector3 in prof:
		var j := rng.randf_range(0.92, 1.08)
		var x := p.x * length
		var w := p.y * k * j
		var h := p.z * k * j
		rings.append([Vector3(x, 0, w), Vector3(x, h * 0.65, w * 0.8), Vector3(x, h, 0), Vector3(x, h * 0.65, -w * 0.8), Vector3(x, 0, -w)])
	for i in rings.size() - 1:
		var axis := Vector3((prof[i].x + prof[i + 1].x) * 0.5 * length, 0.02, 0)
		for s in 4:
			quad_away(axis, rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s])
	for e in [0, rings.size() - 1]:
		var out := Vector3(-1.0 if e == 0 else 1.0, 0, 0)
		for s in range(1, 4):
			_tri_face(out, rings[e][0], rings[e][s], rings[e][s + 1])
	# two tight bindings
	_cur = "dark"
	for i in [3, 6]:
		var up := Vector3(0, 0.006, 0)
		for s in 4:
			var a: Vector3 = rings[i][s] * Vector3(1, 1.03, 1.03) + up
			var b: Vector3 = rings[i][s + 1] * Vector3(1, 1.03, 1.03) + up
			quad_away(Vector3(a.x + 0.02, 0, 0), a, b, b + Vector3(0.045, 0, 0), a + Vector3(0.045, 0, 0))
	_cur = prev
	xform = old
	return self

## Burial niches in a wall: a stone case of `tiers` shelves with shrouded bodies, its front
## facing +Z. `base` = floor under the middle of the FRONT face; it goes back `depth` meters.
## `occupied` is a bit mask of shelves with a body (-1 = all). Collides as one box.
func burial_niche(base: Vector3, width := 2.2, height := 3.0, depth := 0.8, rot_y := 0.0, tiers := 3,
		seed_ := 1, occupied := -1) -> PS1Crypt:
	var old := _place(base, rot_y)
	var hw := width * 0.5
	var jamb := 0.16
	var sill := 0.3
	var lintel := 0.3
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (hw - jamb * 0.5), height * 0.5, -depth * 0.5), Vector3(jamb, height, depth), 0.0, false, false)
	box(Vector3(0, height - lintel * 0.5, -depth * 0.5), Vector3(width - jamb * 2.0, lintel, depth), 0.0, true, false)
	box(Vector3(0, sill * 0.5, -depth * 0.5), Vector3(width - jamb * 2.0, sill, depth), 0.0, false, false)
	var gap := (height - sill - lintel) / tiers
	for i in range(1, tiers):
		box(Vector3(0, sill + gap * i - 0.06, -depth * 0.5 - 0.03), Vector3(width - jamb * 2.0, 0.12, depth - 0.06), 0.0, true, false)
	# worn light edges on jambs, lintel and shelf fronts
	var prev := _use("rib")
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (hw - jamb + 0.03), height * 0.5, 0.02), Vector3(0.07, height - 0.1, 0.05), 0.0, false, false)
	box(Vector3(0, height - lintel + 0.04, 0.03), Vector3(width - 0.1, 0.1, 0.07), 0.0, true, false)
	for i in tiers:
		box(Vector3(0, sill + gap * i - 0.03, -0.035), Vector3(width - jamb * 2.0, 0.06, 0.06), 0.0, true, false)
	_cur = "dark"
	_face(Vector3(0, 0, 1), Vector3(-hw + jamb, sill, -depth + 0.02), Vector3(hw - jamb, sill, -depth + 0.02),
		Vector3(hw - jamb, height - lintel, -depth + 0.02), Vector3(-hw + jamb, height - lintel, -depth + 0.02), true)
	_cur = prev
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in tiers:
		if occupied >= 0 and not (occupied & (1 << i)):
			continue
		var y := sill + gap * i
		var turn := 0.0 if rng.randf() < 0.5 else PI
		var keep := xform
		xform = keep * Transform3D(Basis.from_scale(Vector3(1, clampf((gap - 0.2) / 0.32, 1.1, 1.8), 1.35)), Vector3(rng.randf_range(-0.02, 0.02), y, -depth * 0.46))
		shrouded_body(Vector3.ZERO, minf(width - jamb * 2.0 - 0.02, 1.9), turn, seed_ * 7 + i)
		xform = keep
	_col(Vector3(0, height * 0.5, -depth * 0.5), Vector3(width, height, depth))
	xform = old
	return self

## A faceless robed figure in high relief with joined hands, facing +Z, flat back at base.z,
## feet at base.y, smooth shaded. About 240 triangles ("effigy" surface). Variants: 0 = deep hood,
## 1 = long veil, head bowed, arms crossed low; 2 = broad mantle and a tall blank cap.
func faceless_figure(base: Vector3, height := 2.4, variant := 0) -> PS1Crypt:
	var old := _place(base, 0.0)
	var prev := _use("effigy")
	var k := height / 2.4
	var v := posmod(variant, EFFIGY_VARIANTS)
	var shoulder: float = [0.36, 0.33, 0.45][v]
	var hem: float = [0.32, 0.37, 0.4][v]
	# front projection for the painted robe: the whole figure is one picture
	var frame := xform.affine_inverse()
	_uv_fn = func(p: Vector3, _n: Vector3) -> Vector2:
		var q := frame * p
		return Vector2(clampf(q.x / (1.15 * k) + 0.5, 0.01, 0.99), clampf(1.0 - q.y / (2.45 * k), 0.01, 0.99))
	# y, half width, depth
	var prof := [Vector3(0.0, hem, 0.17), Vector3(0.14, hem * 0.9, 0.2), Vector3(0.55, hem * 0.74, 0.2),
		Vector3(0.98, 0.23, 0.2), Vector3(1.38, 0.25, 0.22), Vector3(1.62, shoulder * 0.9, 0.23),
		Vector3(1.78, shoulder, 0.21), Vector3(1.9, shoulder * 0.55, 0.13)]
	var rings := []
	for p: Vector3 in prof:
		var w := p.y * k
		var d := p.z * k
		var y := p.x * k
		# alternate points pull in and out: robe folds, deepest below the waist
		var fold := 0.3 if p.x < 1.2 else 0.04
		rings.append([Vector3(-w, y, 0), Vector3(-w * 0.82, y, d * 0.72), Vector3(-w * 0.55, y, d * 1.08),
			Vector3(-w * 0.26, y, d * (1.0 - fold)), Vector3(0, y, d * 1.08), Vector3(w * 0.26, y, d * (1.0 - fold)),
			Vector3(w * 0.55, y, d * 1.08), Vector3(w * 0.82, y, d * 0.72), Vector3(w, y, 0)])
	for i in rings.size() - 1:
		var axis := Vector3(0, (prof[i].x + prof[i + 1].x) * 0.5 * k, -0.1)
		for s in 8:
			quad_away(axis, rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s])
	# head: hood / veil / cap around a smooth blank face
	var bow := 0.07 * k if v == 1 else 0.0
	var hy := (2.1 - (0.05 if v == 1 else 0.0)) * k
	var head := Vector3(0, hy, 0.13 * k + bow)
	var chin := head + Vector3(0, -0.19, 0.04) * k
	var brow := head + Vector3(0, 0.11, 0.09) * k
	var cl := head + Vector3(-0.11, -0.02, 0.06) * k
	var cr := head + Vector3(0.11, -0.02, 0.06) * k
	var nose := head + Vector3(0, -0.03, 0.12) * k
	# the face: four flat planes, nothing on them
	_tri_face(Vector3(-0.4, -0.2, 1), chin, nose, cl)
	_tri_face(Vector3(0.4, -0.2, 1), chin, cr, nose)
	_tri_face(Vector3(-0.4, 0.3, 1), cl, nose, brow)
	_tri_face(Vector3(0.4, 0.3, 1), nose, cr, brow)
	var top := head + Vector3(0, [0.27, 0.22, 0.42][v], -0.01) * k
	var drop: float = [-0.24, -0.46, -0.2][v]
	var wide: float = [0.2, 0.25, 0.15][v]
	var hood := [head + Vector3(-wide * 1.1, drop, -0.08) * k, head + Vector3(-wide, 0.05, 0.07) * k,
		head + Vector3(-wide * 0.55, 0.19, 0.1) * k, top, head + Vector3(wide * 0.55, 0.19, 0.1) * k,
		head + Vector3(wide, 0.05, 0.07) * k, head + Vector3(wide * 1.1, drop, -0.08) * k]
	for i in hood.size() - 1:
		var a: Vector3 = hood[i]
		var b: Vector3 = hood[i + 1]
		quad_away(head + Vector3(0, -0.1, -0.05), a, b, Vector3(b.x, b.y, 0), Vector3(a.x, a.y, 0))
	# the hood's lining closes the gap between its rim and the face (no holes that read as eyes)
	for t: Array in [[hood[0], hood[1], chin], [hood[1], cl, chin], [hood[1], hood[2], cl], [hood[2], brow, cl], [hood[2], top, brow],
			[hood[6], hood[5], chin], [hood[5], cr, chin], [hood[5], hood[4], cr], [hood[4], brow, cr], [hood[4], top, brow]]:
		_tri_face(Vector3(0, 0, 1), t[0], t[1], t[2])
	# arms from the shoulders to the elbows to the joined hands
	var hands := Vector3(0, [1.52, 1.34, 1.55][v], [0.34, 0.31, 0.35][v]) * k
	for s: float in [-1.0, 1.0]:
		var sh := Vector3(s * (shoulder - 0.05), 1.7, 0.11) * k
		var elbow := Vector3(s * (shoulder + 0.02), 1.22 if v != 1 else 1.16, 0.19) * k
		limb(sh, elbow, 0.085 * k, 0.1 * k, 6)
		limb(elbow, hands + Vector3(s * 0.07, -0.05, -0.04) * k, 0.1 * k, 0.05 * k, 6)
	# hands: palms together, fingers up (variant 1: crossed, fingers out)
	var tip := hands + (Vector3(0, 0.2, 0.02) if v != 1 else Vector3(0, 0.07, 0.04)) * k
	var hl := hands + Vector3(-0.085, -0.07, -0.02) * k
	var hr := hands + Vector3(0.085, -0.07, -0.02) * k
	var hf := hands + Vector3(0, -0.04, 0.09) * k
	_tri_face(Vector3(-1, 0.2, 0.5), hl, hf, tip)
	_tri_face(Vector3(1, 0.2, 0.5), hf, hr, tip)
	_tri_face(Vector3(0, -1, 0.3), hl, hr, hf)
	_tri_face(Vector3(0, 0, -1), hr, hl, tip)
	_uv_fn = Callable()
	# painted contact shadow under the hands (the folds are in the robe texture; nothing near
	# the head: any dark spot there reads as a face)
	_cur = "shade"
	_tri_face(Vector3(0, 0, 1), Vector3(-0.14 * k, hands.y - 0.13 * k, 0.25 * k), Vector3(0.14 * k, hands.y - 0.13 * k, 0.25 * k), Vector3(0, hands.y - 0.25 * k, 0.248 * k))
	_cur = prev
	xform = old
	return self

## A faceless figure kneeling with joined hands, facing +Z, knees at `base` (`height` m from the
## floor to the top of the head): for flooded halls and shrines. With `waterline` > 0 (world
## metres above `base`) everything below it uses the surface `wet` and a dark tide mark is cut at
## that height, so a drained pool shows where the water stood. `bulk` widens it. One box collider
## if `collide`.
func kneeling_figure(base: Vector3, height := 1.6, rot_y := 0.0, waterline := 0.0, wet := "wet", collide := false, bulk := 1.0) -> PS1Crypt:
	var old := _place(base, rot_y)
	xform = xform * Transform3D(Basis.from_scale(Vector3(bulk, 1.0, bulk)), Vector3.ZERO)
	var dry := _cur
	var k := height / 1.8
	# y, half width, front, back
	var prof := [Vector4(0.0, 0.42, 0.5, -0.34), Vector4(0.24, 0.38, 0.46, -0.3), Vector4(0.42, 0.26, 0.14, -0.24),
		Vector4(0.66, 0.19, 0.13, -0.16), Vector4(0.92, 0.22, 0.18, -0.15), Vector4(1.18, 0.3, 0.16, -0.17),
		Vector4(1.32, 0.27, 0.11, -0.14), Vector4(1.39, 0.08, 0.07, -0.08)]
	var ys: Array = []
	for p: Vector4 in prof:
		ys.append(p.x * k)
	var marks := [waterline, waterline + 0.09] if waterline > 0.0 else []
	for m: float in marks:
		if m > 0.02 and m < float(ys[ys.size() - 1]) - 0.02:
			ys.append(m)
	ys.sort()
	var ring := func(y: float) -> Array:
		var a: Vector4 = prof[0]
		var b: Vector4 = prof[prof.size() - 1]
		for i in prof.size() - 1:
			if y >= (prof[i] as Vector4).x * k and y <= (prof[i + 1] as Vector4).x * k:
				a = prof[i]
				b = prof[i + 1]
				break
		var t := 0.0 if is_equal_approx(a.x, b.x) else clampf((y / k - a.x) / (b.x - a.x), 0.0, 1.0)
		var v := a.lerp(b, t)
		return [Vector3(-v.y, v.x, v.w * 0.5) * k, Vector3(-v.y * 0.8, v.x, v.z) * k, Vector3(0, v.x, v.z * 0.82) * k,
			Vector3(v.y * 0.8, v.x, v.z) * k, Vector3(v.y, v.x, v.w * 0.5) * k, Vector3(v.y * 0.55, v.x, v.w) * k,
			Vector3(-v.y * 0.55, v.x, v.w) * k]
	# front projection: the painted robe is one picture, as on the standing figures
	var frame := xform.affine_inverse()
	_uv_fn = func(p: Vector3, _n: Vector3) -> Vector2:
		var q := frame * p
		return Vector2(clampf(q.x / (0.95 * k) + 0.5, 0.01, 0.99), clampf(1.0 - q.y / (1.85 * k), 0.01, 0.99))
	for i in ys.size() - 1:
		var y0: float = ys[i]
		var y1: float = ys[i + 1]
		var mid := (y0 + y1) * 0.5
		_cur = dry
		if waterline > 0.0:
			if mid < waterline:
				_cur = wet
			elif mid < waterline + 0.09:
				_cur = "shade"
		var a: Array = ring.call(y0)
		var b: Array = ring.call(y1)
		for s in 7:
			quad_away(Vector3(0, mid, 0), a[s], a[(s + 1) % 7], b[(s + 1) % 7], b[s])
	_uv_fn = Callable()
	_cur = dry
	# bowed blank head in a hood
	limb(Vector3(0, 1.34, 0.0) * k, Vector3(0, 1.56, 0.06) * k, 0.07 * k, 0.065 * k, 6)
	spindle(Vector3(0, 1.62, 0.09) * k, 0.3 * k, 0.12 * k, 0.165 * k, 0.1 * k, 8, 1.3, 0.1)
	quad_away(Vector3(0, 1.45, 0.3) * k, Vector3(-0.17, 1.33, -0.07) * k, Vector3(0.17, 1.33, -0.07) * k, Vector3(0.09, 1.8, -0.03) * k, Vector3(-0.09, 1.8, -0.03) * k)
	for s: float in [-1.0, 1.0]:
		quad_away(Vector3(0, 1.6, 0.05) * k, Vector3(s * 0.17, 1.33, -0.07) * k, Vector3(s * 0.09, 1.8, -0.03) * k, Vector3(s * 0.08, 1.78, 0.12) * k, Vector3(s * 0.17, 1.5, 0.1) * k)
		limb(Vector3(s * 0.27, 1.22, 0.0) * k, Vector3(s * 0.31, 0.88, 0.15) * k, 0.075 * k, 0.07 * k, 6)
		limb(Vector3(s * 0.31, 0.88, 0.15) * k, Vector3(s * 0.04, 1.08, 0.27) * k, 0.07 * k, 0.04 * k, 6)
	limb(Vector3(0, 1.05, 0.28) * k, Vector3(0, 1.28, 0.27) * k, 0.055 * k, 0.014 * k, 5)
	# painted contact shadows: under the chin, under the hands, between arms and body
	_cur = "shade"
	_tri_face(Vector3(0, 0, 1), Vector3(-0.11, 1.45, 0.14) * k, Vector3(0.11, 1.45, 0.14) * k, Vector3(0, 1.33, 0.19) * k)
	_tri_face(Vector3(0, 0, 1), Vector3(-0.14, 1.04, 0.25) * k, Vector3(0.14, 1.04, 0.25) * k, Vector3(0, 0.88, 0.22) * k)
	for s: float in [-1.0, 1.0]:
		quad_away(Vector3(0, 1.0, -0.1) * k, Vector3(s * 0.17, 1.22, 0.165) * k, Vector3(s * 0.23, 1.19, 0.165) * k, Vector3(s * 0.25, 0.94, 0.17) * k, Vector3(s * 0.19, 0.94, 0.17) * k)
	if collide:
		_col(Vector3(0, height * 0.5, 0.05), Vector3(0.8 * k, height, 0.8 * k))
	xform = old
	return self

## A faceless guardian in armour, resting both hands on the pommel of a greatsword whose point
## stands on the ground before it (facing +Z, `height` m, feet at `base`). The statue that
## watches a grave or a sealed gate. Current surface: the stone; `blade` names another surface
## for the sword, so it reads against the body. The silhouette is kept simple for low resolution:
## legs apart, narrow waist, wide pauldrons, elbows out, a tall helm. Collides as one box.
func sentinel(base: Vector3, height := 2.4, blade := "") -> PS1Crypt:
	var old := xform
	xform = xform * Transform3D(Basis(), base)
	var k := height / 2.4
	var stone := _cur
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.25, 0.12, 0.0) * k, Vector3(s * 0.14, 1.0, 0.0) * k, 0.085 * k, 0.13 * k, 6)
		box(Vector3(s * 0.26, 0.07, 0.07) * k, Vector3(0.19, 0.14, 0.34) * k, 0.0, false, false)
		box(Vector3(s * 0.2, 0.56, 0.09) * k, Vector3(0.17, 0.13, 0.12) * k, 0.0, true, false)   # knee
	lathe(Vector3(0, 0.82, -0.03) * k, PackedVector2Array([Vector2(0.3, 0.0) * k, Vector2(0.19, 0.26) * k, Vector2(0.18, 0.4) * k,
		Vector2(0.32, 0.76) * k, Vector2(0.28, 0.92) * k, Vector2(0.09, 0.98) * k]), 8)
	for s: float in [-1.0, 1.0]:
		var shoulder := Vector3(s * 0.4, 1.7, -0.02) * k
		spindle(shoulder, 0.4 * k, 0.1 * k, 0.17 * k, 0.09 * k, 6, 0.75, 0.2)
		var elbow := Vector3(s * 0.52, 1.34, 0.06) * k
		limb(shoulder, elbow, 0.085 * k, 0.07 * k, 5)
		limb(elbow, Vector3(s * 0.08, 1.37, 0.4) * k, 0.075 * k, 0.06 * k, 5)
		box(Vector3(s * 0.07, 1.37, 0.41) * k, Vector3(0.12, 0.11, 0.13) * k, 0.0, true, false)
	# helm: tall and smooth with a crest, nothing on the face
	limb(Vector3(0, 1.76, 0.0) * k, Vector3(0, 1.9, 0.0) * k, 0.07 * k, 0.07 * k, 6)
	lathe(Vector3(0, 1.87, 0.02) * k, PackedVector2Array([Vector2(0.11, 0.0) * k, Vector2(0.16, 0.08) * k, Vector2(0.155, 0.3) * k,
		Vector2(0.1, 0.42) * k, Vector2(0.0, 0.48) * k]), 8)
	box(Vector3(0, 2.33, 0.0) * k, Vector3(0.04, 0.12, 0.26) * k, 0.0, true, false)
	if blade != "":
		_cur = blade
	box(Vector3(0, 0.67, 0.46) * k, Vector3(0.11, 1.18, 0.04) * k, 0.0, false, false)
	tri_away(Vector3(0, 0.5, 0.0) * k, Vector3(-0.055, 0.08, 0.485) * k, Vector3(0.055, 0.08, 0.485) * k, Vector3(0, 0.0, 0.47) * k)
	box(Vector3(0, 1.27, 0.46) * k, Vector3(0.52, 0.07, 0.09) * k, 0.0, true, false)
	box(Vector3(0, 1.39, 0.46) * k, Vector3(0.06, 0.2, 0.06) * k, 0.0, true, false)
	box(Vector3(0, 1.52, 0.46) * k, Vector3(0.11, 0.09, 0.09) * k, 0.0, true, false)
	_cur = stone
	_col(Vector3(0, height * 0.48, 0.1 * k), Vector3(0.9, height * 0.96, 0.75) * Vector3(k, 1.0, k))
	xform = old
	return self

## A faceless keeper carved as one plain mass, for statues that must read from far away and in
## the dark (facing +Z, `height` m, feet at `base`): smooth egg head, broad rounded shoulders, a
## long robe narrowing at the waist, and hands joined in front of the chest. Current surface: the
## stone; `hands` names a paler surface for the joined hands. Collides as one box.
func keeper(base: Vector3, height := 3.0, hands := "") -> PS1Crypt:
	var old := xform
	var stone := _cur
	xform = xform * Transform3D(Basis(), base)
	var k := height / 3.0
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(0.52, 0.0) * k, Vector2(0.44, 0.5) * k, Vector2(0.27, 1.45) * k,
		Vector2(0.36, 1.9) * k, Vector2(0.4, 2.15) * k]), 8)
	lathe(Vector3(0, 2.05 * k, 0), PackedVector2Array([Vector2(0.4, 0.0) * k, Vector2(0.66, 0.1) * k, Vector2(0.6, 0.28) * k,
		Vector2(0.2, 0.44) * k]), 8)
	lathe(Vector3(0, 2.46 * k, 0.02 * k), PackedVector2Array([Vector2(0.13, 0.0) * k, Vector2(0.18, 0.06) * k, Vector2(0.28, 0.27) * k,
		Vector2(0.24, 0.47) * k, Vector2(0.0, 0.6) * k]), 8)
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 0.52, 2.2, 0.0) * k, Vector3(s * 0.46, 1.68, 0.14) * k, 0.12 * k, 0.1 * k, 5)
		limb(Vector3(s * 0.46, 1.68, 0.14) * k, Vector3(s * 0.08, 1.86, 0.46) * k, 0.1 * k, 0.08 * k, 5)
	if hands != "":
		_cur = hands
	var tip := Vector3(0, 2.3, 0.52) * k
	var front := Vector3(0, 1.82, 0.64) * k
	var inside := Vector3(0, 1.95, 0.45) * k
	for s: float in [-1.0, 1.0]:
		var corner := Vector3(s * 0.2, 1.76, 0.5) * k
		tri_away(inside, corner, front, tip)
		tri_away(inside, corner, Vector3(0, 1.76, 0.36) * k, tip)
		tri_away(inside, corner, front, Vector3(0, 1.76, 0.36) * k)
	_cur = stone
	_col(Vector3(0, height * 0.48, 0.05 * k), Vector3(1.0 * k, height * 0.96, 0.85 * k))
	xform = old
	return self

## A colossal faceless ruler seated on a block throne, facing +Z with its back at base.z: the
## landmark behind an altar or a real throne. `height` runs from the feet to the top of the head;
## it is about 0.52 x height wide and 0.31 x height deep. Current surface: the stone (the whole
## front is one projected picture, made for PS1Textures.robe_stone()). `crown` names the surface
## of a crown ("" = bare head). Collides as one box.
func enthroned_giant(base: Vector3, height := 10.0, crown := "") -> PS1Crypt:
	var old := xform
	var stone := _cur
	xform = xform * Transform3D(Basis(), base)
	var k := height / 10.0
	var frame := xform.affine_inverse()
	_uv_fn = func(p: Vector3, _n: Vector3) -> Vector2:
		var q := frame * p
		return Vector2(clampf(q.x / (5.6 * k) + 0.5, 0.01, 0.99), clampf(1.0 - q.y / (10.0 * k), 0.01, 0.99))
	# the seat: a tall back and two arm blocks
	box(Vector3(0, 3.4, 0.35) * k, Vector3(5.0, 6.8, 0.7) * k, 0.0, false, false)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 2.25, 2.35, 1.5) * k, Vector3(0.75, 4.7, 2.6) * k, 0.0, false, false)
		box(Vector3(s * 2.25, 4.8, 1.55) * k, Vector3(0.95, 0.3, 2.9) * k, 0.0, true, false)
	# robe, lap, torso and mantle: rings of folds (y, half width, depth, how deep the folds are)
	var prof := [[0.0, 1.8, 3.05, 0.22], [0.5, 1.72, 2.95, 0.2], [3.9, 1.62, 2.75, 0.12], [4.45, 1.6, 2.6, 0.03],
		[4.85, 1.45, 1.75, 0.0], [5.5, 1.2, 1.5, 0.04], [6.9, 1.42, 1.55, 0.03], [7.35, 2.0, 1.45, 0.0],
		[7.85, 1.75, 1.25, 0.0], [8.2, 0.62, 1.05, 0.0]]
	var rings := []
	for p: Array in prof:
		var ring := []
		for i in 9:
			var u := -1.0 + i * 0.25
			var out: float = p[2] * sqrt(1.0 - 0.82 * u * u) - (p[3] * p[2] if i % 2 == 1 else 0.0)
			ring.append(Vector3(u * p[1], p[0], maxf(out, 0.4)) * k)
		rings.append(ring)
	for i in rings.size() - 1:
		var axis := Vector3(0, (prof[i][0] + prof[i + 1][0]) * 0.5 - 0.2, 0.1) * k
		for s in 8:
			quad_away(axis, rings[i][s], rings[i][s + 1], rings[i + 1][s + 1], rings[i + 1][s])
	# arms resting on the arm blocks
	for s: float in [-1.0, 1.0]:
		limb(Vector3(s * 1.8, 7.45, 0.8) * k, Vector3(s * 2.2, 5.4, 1.0) * k, 0.52 * k, 0.42 * k, 6)
		limb(Vector3(s * 2.2, 5.45, 0.8) * k, Vector3(s * 2.25, 5.2, 2.5) * k, 0.42 * k, 0.3 * k, 6)
		box(Vector3(s * 2.25, 5.1, 2.75) * k, Vector3(0.6, 0.32, 0.6) * k, 0.0, true, false)
	# feet under the hem
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 0.75, 0.2, 3.05) * k, Vector3(0.75, 0.4, 0.7) * k, 0.0, false, false)
	# a smooth egg of a head on a thick neck: nothing on the face
	lathe(Vector3(0, 7.9, 0.75) * k, PackedVector2Array([Vector2(0.5, 0.0) * k, Vector2(0.4, 0.45) * k, Vector2(0.56, 0.75) * k,
		Vector2(0.68, 1.25) * k, Vector2(0.6, 1.75) * k, Vector2(0.0, 2.1) * k]), 10)
	_uv_fn = Callable()
	if crown != "":
		_cur = crown
		lathe(Vector3(0, 9.4, 0.75) * k, PackedVector2Array([Vector2(0.68, 0.0) * k, Vector2(0.74, 0.42) * k]), 12, true)
		for i in 10:
			var a := TAU * i / 10.0
			spire(Vector3(sin(a) * 0.7, 9.78, 0.75 + cos(a) * 0.7) * k, 0.13 * k, (0.62 if i % 2 == 0 else 0.36) * k, 4)
	_cur = stone
	_col(Vector3(0, 4.0, 1.5) * k, Vector3(5.2, 8.0, 3.0) * k)
	xform = old
	return self

## A standing tomb lid with a faceless effigy, leaning on a wall: its back at base.z, facing +Z.
## `variant` 0..2 (see faceless_figure), `state` "whole", "cracked" (a broken corner, fissures,
## rubble) or "fallen" (the stump stays, the rest lies along the wall). Collides as one box
## (two when fallen).
func effigy_slab(base: Vector3, rot_y := 0.0, variant := 0, state := "whole", seed_ := 1,
		width := 1.5, height := 3.4) -> PS1Crypt:
	var old := _place(base, rot_y)
	var plinth := 0.42
	box(Vector3(0, plinth * 0.5, 0.3), Vector3(width + 0.3, plinth, 0.6), 0.0, false, false)
	box(Vector3(0, plinth + 0.05, 0.27), Vector3(width + 0.08, 0.1, 0.54), 0.0, true, false)
	var bottom := plinth + 0.1
	var h := height - bottom
	if state == "fallen":
		# jagged stump on the plinth
		var y := bottom
		var pts := [Vector2(-0.5, 0.55), Vector2(-0.22, 0.28), Vector2(0.02, 0.72), Vector2(0.24, 0.4), Vector2(0.5, 0.5)]
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			_face(Vector3(0, 0, 1), Vector3(a.x * width, y, 0.2), Vector3(b.x * width, y, 0.2), Vector3(b.x * width, y + b.y, 0.2), Vector3(a.x * width, y + a.y, 0.2))
			_face(Vector3(0, 1, 0.2), Vector3(a.x * width, y + a.y, 0.2), Vector3(b.x * width, y + b.y, 0.2), Vector3(b.x * width, y + b.y, 0.0), Vector3(a.x * width, y + a.y, 0.0))
		_col(Vector3(0, (bottom + 0.6) * 0.5, 0.3), Vector3(width + 0.3, bottom + 0.6, 0.6))
		# the rest of the lid, face up, beside the wall
		var keep := xform
		var lay := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.07)
		var len_ := h - 0.45
		xform = keep * Transform3D(lay, Vector3(len_ * 0.5, 0.06, 0.6 + width * 0.5))
		_lid(width, len_, variant, false, seed_)
		xform = keep
		_col(Vector3(0, 0.26, 0.6 + width * 0.5), Vector3(len_ + 0.1, 0.52, width))
		for i in 4:
			var r := RandomNumberGenerator.new()
			r.seed = seed_ * 31 + i
			rock(Vector3(r.randf_range(-0.8, 0.8), 0.09, r.randf_range(0.7, 1.1) + width * 0.6), Vector3(0.3, 0.2, 0.26) * r.randf_range(0.6, 1.2), seed_ + i)
	else:
		var keep := xform
		xform = keep * Transform3D(Basis(), Vector3(0, bottom, 0))
		_lid(width, h, variant, state == "cracked", seed_)
		xform = keep
		if state == "cracked":
			rock(Vector3(width * 0.5, 0.1, 0.78), Vector3(0.36, 0.22, 0.3), seed_ + 3)
			rock(Vector3(width * 0.22, 0.06, 0.9), Vector3(0.2, 0.14, 0.18), seed_ + 4)
		_col(Vector3(0, height * 0.5, 0.3), Vector3(width + 0.3, height, 0.6))
	xform = old
	return self

## The lid itself, bottom at y 0: slab, raised border, figure; broken corner when cracked.
func _lid(width: float, h: float, variant: int, broken: bool, seed_: int) -> void:
	var hw := width * 0.5
	var shoulder := h - 0.42
	# front and sides of a pointed-top slab
	var out := PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, shoulder),
		Vector2(hw * 0.55, h - 0.1), Vector2(0, h), Vector2(-hw * 0.55, h - 0.1), Vector2(-hw, shoulder)])
	if broken:
		out = PackedVector2Array([Vector2(-hw, 0), Vector2(hw, 0), Vector2(hw, shoulder - 0.65),
			Vector2(hw * 0.66, shoulder - 0.34), Vector2(hw * 0.72, shoulder - 0.02), Vector2(hw * 0.3, h - 0.16),
			Vector2(0, h), Vector2(-hw * 0.55, h - 0.1), Vector2(-hw, shoulder)])
	var mid := Vector3(0, h * 0.5, 0.16)
	for i in out.size():
		var a := out[i]
		var b := out[(i + 1) % out.size()]
		_tri_face(Vector3(0, 0, 1), mid, Vector3(a.x, a.y, 0.16), Vector3(b.x, b.y, 0.16))
		quad_away(Vector3(0, h * 0.5, 0.08), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, 0.16), Vector3(a.x, a.y, 0.16))
		# the back, for lids that stand free
		_tri_face(Vector3(0, 0, -1), Vector3(0, h * 0.5, 0), Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0))
	# raised border: the light edge around the dark field
	var field := _use("rib")
	for i in range(1, out.size()):
		var a := out[i]
		var b := out[(i + 1) % out.size()]
		var ia := a + (Vector2(0, h * 0.5) - a).normalized() * 0.13
		var ib := b + (Vector2(0, h * 0.5) - b).normalized() * 0.13
		var f := Vector3(0, 0, 0.23)
		_face(Vector3(0, 0, 1), Vector3(a.x, a.y, 0) + f, Vector3(b.x, b.y, 0) + f, Vector3(ib.x, ib.y, 0) + f, Vector3(ia.x, ia.y, 0) + f)
		quad_away(Vector3(a.x, a.y, 0.2), Vector3(ia.x, ia.y, 0.16), Vector3(ib.x, ib.y, 0.16), Vector3(ib.x, ib.y, 0.23), Vector3(ia.x, ia.y, 0.23))
	_cur = field
	faceless_figure(Vector3(0, 0.02, 0.17), h - 0.34, variant)
	var prev := _use("shade")
	# shadow painted on the slab behind the figure's feet and head
	_face(Vector3(0, 0, 1), Vector3(-hw * 0.62, 0.02, 0.165), Vector3(hw * 0.62, 0.02, 0.165), Vector3(hw * 0.4, h * 0.45, 0.165), Vector3(-hw * 0.4, h * 0.45, 0.165))
	if broken:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		var k := (h - 0.34) / 2.4
		var p := Vector3(hw * 0.62, shoulder - 0.4, 0)
		var path := PackedVector3Array()
		for t: Vector3 in [Vector3(hw * 0.62, shoulder - 0.4, 0.236), Vector3(0.3, 1.95 * k, 0.2), Vector3(0.12 * k, 1.72 * k, 0.17 + 0.25 * k),
				Vector3(-0.08 * k, 1.28 * k, 0.17 + 0.24 * k), Vector3(0.04, 0.92 * k, 0.17 + 0.2 * k), Vector3(-0.12, 0.5 * k, 0.17 + 0.2 * k), Vector3(-hw * 0.7, 0.3 * k, 0.236)]:
			path.append(t + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05), 0.012))
		var jag := PackedVector3Array([path[0]])
		for i in path.size() - 1:
			jag.append(path[i].lerp(path[i + 1], 0.35) + Vector3(rng.randf_range(0.05, 0.11) * (1.0 if i % 2 == 0 else -1.0), 0, 0.01))
			jag.append(path[i].lerp(path[i + 1], 0.7) + Vector3(rng.randf_range(-0.07, 0.03), rng.randf_range(-0.04, 0.04), 0.008))
			jag.append(path[i + 1])
		ribbon(jag, 0.02)
		ribbon(PackedVector3Array([path[3], path[3] + Vector3(-0.3, 0.12, -0.02), Vector3(-hw + 0.06, path[3].y + 0.05, 0.24)]), 0.013)
		p = path[5]
		ribbon(PackedVector3Array([p, p + Vector3(0.24, -0.16, 0), Vector3(hw - 0.05, p.y - 0.22, 0.24)]), 0.013)
	_cur = prev

## A stone coffin on the floor (long side along X) with its lid pushed aside: `shift` = how far
## the lid slid (x, z), `turn` = its twist. Bones and a shroud inside. One box collider.
func sarcophagus(base: Vector3, rot_y := 0.0, length := 2.2, width := 1.0, height := 0.85,
		shift := Vector2(0.35, 0.32), turn := 0.16, seed_ := 1) -> PS1Crypt:
	var old := _place(base, rot_y)
	var hl := length * 0.5
	var hw := width * 0.5
	var t := 0.14
	box(Vector3(0, 0.07, 0), Vector3(length + 0.18, 0.14, width + 0.18), 0.0, false, false)
	for s: float in [-1.0, 1.0]:
		box(Vector3(0, height * 0.5 + 0.05, s * (hw - t * 0.5)), Vector3(length, height - 0.1, t), 0.0, false, false)
		box(Vector3(s * (hl - t * 0.5), height * 0.5 + 0.05, 0), Vector3(t, height - 0.1, width - t * 2.0), 0.0, false, false)
	# carved pilasters on the long sides
	for i in 4:
		for s: float in [-1.0, 1.0]:
			box(Vector3(-hl + 0.12 + (length - 0.24) * i / 3.0, height * 0.5 + 0.05, s * (hw + 0.025)), Vector3(0.14, height - 0.18, 0.05), 0.0, true, false)
	var prev := _use("dark")
	_face(Vector3.UP, Vector3(-hl + t, 0.3, -hw + t), Vector3(hl - t, 0.3, -hw + t), Vector3(hl - t, 0.3, hw - t), Vector3(-hl + t, 0.3, hw - t))
	_cur = prev
	shrouded_body(Vector3(0, 0.32, 0), length - 0.55, 0.0, seed_)
	bones(Vector3(length * 0.22, 0.32, 0), hw - t - 0.15, 4, seed_ + 2)
	var keep := xform
	xform = keep * Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.06), Vector3(shift.x, height + 0.09, shift.y))
	box(Vector3.ZERO, Vector3(length + 0.14, 0.14, width + 0.12), 0.0, true, false)
	box(Vector3(0, 0.11, 0), Vector3(length - 0.25, 0.09, width - 0.3), 0.0, false, false)
	box(Vector3(0, 0.18, 0), Vector3(length - 0.55, 0.06, 0.12), 0.0, false, false)
	xform = keep
	_col(Vector3(0, (height + 0.25) * 0.5, 0), Vector3(length + 0.18, height + 0.25, width + 0.18))
	_col(Vector3(shift.x, height + 0.1, shift.y), Vector3(length, 0.22, width), Basis(Vector3.UP, turn))
	xform = old
	return self

# ------------------------------------------------------------------ decay

## Roots bursting through the ceiling at `top` (a point on the wall plane) and creeping `drop`
## meters down the wall whose face looks toward `out`. `spread` = how far strands wander
## sideways. Where they come below `floor_y` + 1.8 they collide. "bark" surface.
func roots(top: Vector3, out: Vector3, drop := 3.0, spread := 1.4, seed_ := 1, strands := 4,
		thick := 0.17, floor_y := -INF) -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	out = out.normalized()
	var side := out.cross(Vector3.UP).normalized()
	var prev := _use("bark")
	for s in strands:
		var lane := lerpf(-1.0, 1.0, (s + 0.5) / strands)
		var r := thick * rng.randf_range(0.65, 1.15)
		var len_ := drop * rng.randf_range(0.55, 1.0) if s != strands / 2 else drop
		var n := maxi(int(len_ / 0.5), 3)
		var p := top + side * lane * spread * 0.2 + Vector3(0, 0.5, 0) - out * r
		var next := top + side * lane * spread * 0.35 + out * (r + 0.18)
		_root_seg(p, next, r * 1.5, r, floor_y)
		p = next
		for i in range(1, n + 1):
			var f := float(i) / n
			next = top + side * (lane * spread * (0.35 + 0.65 * f) * 0.5 + rng.randf_range(-0.18, 0.18)) \
				+ Vector3(0, -len_ * f, 0) + out * (r * (1.0 - f * 0.7) + rng.randf_range(0.0, 0.1) * (1.0 - f))
			var r1 := r * (1.0 - float(i) / (n + 0.6))
			var r0 := r * (1.0 - float(i - 1) / (n + 0.6))
			_root_seg(p, next, r0, r1, floor_y)
			if i < n and rng.randf() < 0.4:
				var tip := next + side * rng.randf_range(0.25, 0.6) * (1.0 if rng.randf() < 0.5 else -1.0) + Vector3(0, -rng.randf_range(0.15, 0.6), 0)
				_root_seg(next, tip, r1 * 0.6, 0.012, floor_y)
			p = next
	_cur = prev
	return self

func _root_seg(a: Vector3, b: Vector3, ra: float, rb: float, floor_y: float) -> void:
	limb(a, b, maxf(ra, 0.012), maxf(rb, 0.012), 4)
	if minf(a.y, b.y) < floor_y + 1.8 and maxf(ra, rb) > 0.05:
		var lo := a.min(b)
		var hi := a.max(b)
		_col((lo + hi) * 0.5, (hi - lo) + Vector3.ONE * (ra + rb))

## A drift of ash heaped against a wall: the wall is at base.z, the pile spreads toward +Z with
## an uneven toe. Keep it low (no collision, walk through it). "ash" surface, or `surface_`
## (earth, sand...).
func ash_drift(base: Vector3, length := 3.0, depth := 0.9, height := 0.35, rot_y := 0.0, seed_ := 1, surface_ := "ash") -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(base, rot_y)
	var prev := _use(surface_)
	var n := maxi(int(length / 0.45), 3)
	var rows := []
	for i in n + 1:
		var x := -length * 0.5 + length * i / n
		var fade := sin(PI * clampf(float(i) / n, 0.04, 0.96))
		var h := height * fade * rng.randf_range(0.65, 1.15)
		var d := depth * (0.35 + 0.65 * fade) * rng.randf_range(0.7, 1.2)
		rows.append([Vector3(x, h, 0.0), Vector3(x, h * 0.62, d * 0.38), Vector3(x + rng.randf_range(-0.08, 0.08), 0.008, d)])
	for i in n:
		for s in 2:
			_face(Vector3(0, 1, 0.5), rows[i][s], rows[i + 1][s], rows[i + 1][s + 1], rows[i][s + 1])
	for e in [0, n]:
		_tri_face(Vector3(-1.0 if e == 0 else 1.0, 0.2, 0), rows[e][0], rows[e][2], Vector3(rows[e][0].x, 0, 0))
	_cur = prev
	xform = old
	return self

## Ash banked around the foot of a column, from radius `inner` out to about `outer`.
func ash_ring(center: Vector3, inner := 0.45, outer := 1.1, height := 0.3, seed_ := 1, sides := 12) -> PS1Crypt:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use("ash")
	var rows := []
	for i in sides:
		var a := TAU * i / sides
		var dir := Vector3(cos(a), 0, sin(a))
		var o := outer * rng.randf_range(0.75, 1.2)
		var h := height * rng.randf_range(0.5, 1.15)
		rows.append([center + dir * inner + Vector3(0, h, 0), center + dir * lerpf(inner, o, 0.4) + Vector3(0, h * 0.6, 0), center + dir * o + Vector3(0, 0.008, 0)])
	for i in sides:
		var j := (i + 1) % sides
		for s in 2:
			_face(Vector3.UP, rows[i][s], rows[j][s], rows[j][s + 1], rows[i][s + 1])
	_cur = prev
	return self

# ------------------------------------------------------------------ door, skylight, candles

## Half width of a pointed arch (arch_outline) at height y.
static func arch_half_width(y: float, span: float, spring: float) -> float:
	if y <= spring:
		return span * 0.5
	return maxf(sqrt(maxf(span * span - (y - spring) * (y - spring), 0.0)) - span * 0.5, 0.0)

## Closed pointed double door facing +Z, its face at center_bottom.z + 0.12. Carved with
## abstract grooves that follow the arch and break off (nothing that reads as writing).
## Surfaces: "door" (leaves), "groove" (the carvings; give it a faint glow), "dark" (seam),
## "iron" (hinge straps). Frame it with arch(). One box collider.
func pointed_door(center_bottom: Vector3, span := 3.0, spring := 2.6, seed_ := 1) -> PS1Crypt:
	var old := _place(center_bottom, 0.0)
	var apex := spring + span * sqrt(3.0) * 0.5
	var prev := _use("door")
	var rows := int(ceil(apex / 0.45))
	for i in rows:
		var y0 := apex * i / rows
		var y1 := apex * (i + 1) / rows
		var w0 := arch_half_width(y0, span, spring)
		var w1 := arch_half_width(y1, span, spring)
		for s: float in [-1.0, 1.0]:
			for c in 3:
				_face(Vector3(0, 0, 1), Vector3(s * w0 * c / 3.0, y0, 0.12), Vector3(s * w0 * (c + 1) / 3.0, y0, 0.12),
					Vector3(s * w1 * (c + 1) / 3.0, y1, 0.12), Vector3(s * w1 * c / 3.0, y1, 0.12))
	_cur = "dark"
	ribbon(PackedVector3Array([Vector3(0, 0, 0.128), Vector3(0, apex - 0.05, 0.128)]), 0.07)
	_cur = "groove"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for s: float in [-1.0, 1.0]:
		# one broken stroke following the arch
		var path := PackedVector3Array()
		var y := 0.35
		while y < apex:
			var w := arch_half_width(y, span, spring) - 0.24
			if w < 0.14:
				break
			path.append(Vector3(s * w, y, 0.135))
			y += 0.2
		var i := 0
		while i < path.size() - 1:
			var run := rng.randi_range(5, 10)
			_groove(path.slice(i, mini(i + run, path.size())), 0.055)
			i += run + 1
		# sinuous veins climbing from the foot, forking: organic, never letter-like
		for k in 2:
			var x0 := span * (0.11 + 0.17 * k)
			var top := spring * rng.randf_range(0.75, 0.95) + (0.9 if k == 0 else 0.0)
			var phase := rng.randf() * TAU
			var vein := PackedVector3Array()
			var n := 16
			for j in n + 1:
				var t := float(j) / n
				var vx := x0 + sin(phase + t * 7.0) * 0.11 * (1.0 - 0.5 * t) + t * (0.12 if k == 0 else -0.08)
				vein.append(Vector3(s * vx, 0.2 + k * 0.35 + (top - 0.2 - k * 0.35) * t, 0.136))
			_groove(vein.slice(0, n * 2 / 3), 0.06)
			_groove(vein.slice(n * 2 / 3 - 1), 0.032)
			for j: int in [5, 10]:
				var p := vein[j]
				var side := s * (1.0 if (j + k) % 2 == 0 else -1.0)
				_groove(PackedVector3Array([p, p + Vector3(side * 0.09, 0.13, 0), p + Vector3(side * 0.11, 0.34, 0)]), 0.028)
	_cur = "iron"
	for y: float in [0.45, spring - 0.25]:
		for s: float in [-1.0, 1.0]:
			box(Vector3(s * (span * 0.5 - 0.09), y, 0.14), Vector3(0.18, 0.12, 0.04), 0.0, false, false)
	_cur = prev
	_col(Vector3(0, apex * 0.5, 0.0), Vector3(span, apex, 0.24))
	xform = old
	return self

## Opening in a vault or ceiling with a shaft of well going up `well` meters: stone sides
## (current surface), iron bars ("iron") and the sky glow behind them ("glow"). `center` = the
## middle of the opening, seen from below. No collision.
func skylight(center: Vector3, size := Vector2(2.0, 2.4), well := 1.2) -> PS1Crypt:
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var up := Vector3(0, well, 0)
	for s: float in [-1.0, 1.0]:
		_face(Vector3(-s, 0, 0), center + Vector3(s * hx, -0.3, -hz), center + Vector3(s * hx, -0.3, hz), center + Vector3(s * hx, 0, hz) + up, center + Vector3(s * hx, 0, -hz) + up, true)
		_face(Vector3(0, 0, -s), center + Vector3(-hx, -0.3, s * hz), center + Vector3(hx, -0.3, s * hz), center + Vector3(hx, 0, s * hz) + up, center + Vector3(-hx, 0, s * hz) + up, true)
	var prev := _use("glow")
	_face(Vector3.DOWN, center + Vector3(-hx, 0, -hz) + up, center + Vector3(hx, 0, -hz) + up, center + Vector3(hx, 0, hz) + up, center + Vector3(-hx, 0, hz) + up)
	_cur = "iron"
	for i in range(1, 4):
		box(center + Vector3(-hx + size.x * i / 4.0, well * 0.35, 0), Vector3(0.09, 0.09, size.y), 0.0, true, false)
	for i in range(1, 3):
		box(center + Vector3(0, well * 0.35 - 0.02, -hz + size.y * i / 3.0), Vector3(size.x, 0.07, 0.09), 0.0, true, false)
	_cur = prev
	return self

## Melted candles standing on a surface ("wax"). Returns the flame positions. No collision.
func candle_cluster(base: Vector3, count := 4, seed_ := 1, radius := 0.18) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use("wax")
	var out := PackedVector3Array()
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.4, 0.4)
		var d := radius * (0.0 if i == 0 else rng.randf_range(0.6, 1.0))
		var p := base + Vector3(cos(a) * d, 0, sin(a) * d)
		var h := rng.randf_range(0.1, 0.34) if i > 0 else 0.36
		var r := rng.randf_range(0.03, 0.045)
		prism(p, r, h, 5, true, false)
		prism(p, r * 1.7, 0.025, 5, true, false)
		out.append(p + Vector3(0, h + 0.01, 0))
	_cur = prev
	return out

## Iron arm with a dish of two candles on a wall; `pos` = the dish, `out` = away from the wall
## (the wall is 0.3 m behind). Returns the flame positions.
func candle_bracket(pos: Vector3, out: Vector3) -> PackedVector3Array:
	out = Vector3(out.x, 0, out.z).normalized()
	var side := out.cross(Vector3.UP)
	var prev := _use("iron")
	var wall := pos - out * 0.3
	limb(wall + Vector3(0, -0.42, 0), pos + Vector3(0, -0.06, 0), 0.03, 0.03, 4)
	limb(wall + Vector3(0, -0.06, 0), pos + Vector3(0, -0.06, 0), 0.025, 0.025, 4)
	box(wall + Vector3(0, -0.24, 0), Vector3(0.1, 0.52, 0.1), atan2(out.x, out.z), true, false)
	box(pos + Vector3(0, -0.04, 0), Vector3(0.3, 0.05, 0.16), atan2(out.x, out.z), true, false)
	_cur = "wax"
	var tips := PackedVector3Array()
	for s: float in [-1.0, 1.0]:
		var h := 0.24 if s < 0.0 else 0.16
		var p := pos + side * s * 0.07
		prism(p, 0.038, h, 5, true, false)
		tips.append(p + Vector3(0, h + 0.01, 0))
	_cur = prev
	return tips

## A burning torch in an iron arm on a wall: `pos` = the cup, `out` = away from the wall (the
## wall is 0.35 m behind). The wrapped head leans outward. Surfaces "iron", "bark" (the haft)
## and "dark" (the charred wrapping). Returns where the flame sits.
func wall_torch(pos: Vector3, out: Vector3) -> Vector3:
	out = Vector3(out.x, 0, out.z).normalized()
	var yaw := atan2(out.x, out.z)
	var prev := _use("iron")
	var wall := pos - out * 0.35
	box(wall + Vector3(0, -0.2, 0), Vector3(0.16, 0.56, 0.08), yaw, true, false)
	limb(wall + Vector3(0, -0.34, 0), pos + Vector3(0, -0.1, 0), 0.032, 0.032, 4)
	limb(wall + Vector3(0, -0.02, 0), pos + Vector3(0, -0.06, 0), 0.026, 0.026, 4)
	prism(pos + Vector3(0, -0.1, 0), 0.085, 0.07, 6, true, false)
	var foot := pos - out * 0.1 + Vector3(0, -0.42, 0)
	var head := pos + out * 0.08 + Vector3(0, 0.22, 0)
	_cur = "bark"
	limb(foot, head, 0.035, 0.05, 5)
	_cur = "dark"
	limb(head - Vector3(0, 0.06, 0), head + out * 0.03 + Vector3(0, 0.13, 0), 0.085, 0.07, 6)
	_cur = prev
	return head + out * 0.02 + Vector3(0, 0.12, 0)

