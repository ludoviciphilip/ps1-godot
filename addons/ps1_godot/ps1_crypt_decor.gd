## Set dressing that gives each part of a crypt its own face, on top of PS1Crypt (same builder):
## rubble and fallen blocks, a breach in the vault, root arches and glowing fungi, walls and
## heaps of stacked skulls, embers, flat stains (soot, moss, cracks), loose litter for a floor, a
## reliquary chest and a memorial stone.
##
##   var g := PS1CryptDecor.new()
##   g.surface("stone")
##   g.rubble(Vector3(1.0, 0, -4), PI / 2.0, 1.6, 0.45, 0.5, 7)
##   g.skull_wall(Vector3(-0.73, 0, -4), PI / 2.0, 1.6, 1.8)
##   g.surface("soot")
##   g.stain(Vector3(-0.73, 2.0, -6), Vector3(1, 0, 0), Vector2(1.2, 1.8))
##
## Surfaces: rubble(), block(), breach_lip() and stain() draw on the current one; the others on
## fixed names ("bone", "dark", "bark", "glow", "fungus", "ember", "iron", "rib", "groove").
## Stains need a cutout material with PS1Textures.stain(). Decor never collides unless noted.
class_name PS1CryptDecor
extends PS1Crypt

## A box tilted any way (fallen blocks, broken beams), on the current surface.
func block(center: Vector3, size: Vector3, basis := Basis(), bottom := true) -> PS1CryptDecor:
	var h := size * 0.5
	var c := func(x: float, y: float, z: float) -> Vector3: return center + basis * Vector3(x * h.x, y * h.y, z * h.z)
	for f in [[Vector3(0, 0, 1), [-1, -1, 1, 1, -1, 1, 1, 1, 1, -1, 1, 1]], [Vector3(0, 0, -1), [1, -1, -1, -1, -1, -1, -1, 1, -1, 1, 1, -1]],
			[Vector3(1, 0, 0), [1, -1, 1, 1, -1, -1, 1, 1, -1, 1, 1, 1]], [Vector3(-1, 0, 0), [-1, -1, -1, -1, -1, 1, -1, 1, 1, -1, 1, -1]],
			[Vector3(0, 1, 0), [-1, 1, 1, 1, 1, 1, 1, 1, -1, -1, 1, -1]], [Vector3(0, -1, 0), [-1, -1, -1, 1, -1, -1, 1, -1, 1, -1, -1, 1]]]:
		if not bottom and f[0] == Vector3(0, -1, 0):
			continue
		var q: Array = f[1]
		_face(basis * (f[0] as Vector3), c.call(q[0], q[1], q[2]), c.call(q[3], q[4], q[5]), c.call(q[6], q[7], q[8]), c.call(q[9], q[10], q[11]))
	return self

## A heap of broken masonry `length` x `depth` with its crest about `height`, against a wall at
## local -Z (base = floor under the middle of the wall side). Current surface.
func rubble(base: Vector3, rot_y := 0.0, length := 1.6, depth := 0.5, height := 0.5, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(base, rot_y)
	var n := maxi(int(length * depth * 10.0), 6)
	for i in n:
		var t := rng.randf_range(-0.5, 0.5)
		var z := pow(rng.randf(), 1.4)
		var crest := height * (1.0 - z) * (1.0 - absf(t) * 1.5)
		var s := rng.randf_range(0.13, 0.3) * (1.0 - z * 0.4)
		block(Vector3(t * length, maxf(crest * rng.randf_range(0.4, 1.0), s * 0.25), z * depth + 0.06),
			Vector3(s * rng.randf_range(1.0, 1.7), s * 0.8, s),
			Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))), false)
	xform = old
	return self

## Ragged broken stones around a hole of `radius` in a ceiling at `center` (current surface) and
## the night showing through it ("glow"). Put a light and a PS1LightShaft under it.
func ceiling_breach(center: Vector3, radius := 0.6, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var pts := []
	for i in 10:
		var a := TAU * i / 10.0
		var r := radius * rng.randf_range(0.55, 1.15)
		pts.append(center + Vector3(cos(a) * r, 0, sin(a) * r))
	var prev := _use("glow")
	for i in 10:
		_tri_face(Vector3.DOWN, center, pts[i], pts[(i + 1) % 10])
	_cur = prev
	for i in 10:
		var mid: Vector3 = (pts[i] + pts[(i + 1) % 10]) * 0.5
		var out := (mid - center).normalized()
		var s := rng.randf_range(0.2, 0.34) * clampf(radius / 0.6, 0.7, 1.6)
		block(mid + out * s * 0.45 + Vector3(0, -rng.randf_range(0.0, 0.12), 0), Vector3(s * 1.3, s * 0.6, s),
			Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), atan2(out.x, out.z), rng.randf_range(-0.35, 0.35))))
	return self

## A thick root crawling overhead from `a` to `b`, sagging `sag` meters, with rootlets hanging.
func root_arch(a: Vector3, b: Vector3, sag := 0.3, thick := 0.11, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use("bark")
	var p := a
	for i in range(1, 8):
		var f := i / 7.0
		var q := a.lerp(b, f) + Vector3(0, -sag * sin(PI * f), 0)
		if i < 7:
			q += Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.07, 0.07), rng.randf_range(-0.14, 0.14))
		limb(p, q, thick * (1.0 - 0.25 * sin(PI * f)), thick * (1.0 - 0.25 * sin(PI * f)), 4)
		if i < 7 and rng.randf() < 0.65:
			var m := q + Vector3(rng.randf_range(-0.15, 0.15), -rng.randf_range(0.15, 0.3), rng.randf_range(-0.15, 0.15))
			limb(q, m, thick * 0.4, thick * 0.22, 3)
			limb(m, m + Vector3(rng.randf_range(-0.1, 0.1), -rng.randf_range(0.12, 0.35), 0), thick * 0.22, 0.012, 3)
		p = q
	_cur = prev
	return self

## Clusters of pale cap fungi ("fungus", give it an unlit material) on a floor or, with `normal`
## sideways, on a wall.
func fungi(base: Vector3, count := 7, radius := 0.3, seed_ := 1, normal := Vector3.UP) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var side := normal.cross(Vector3.RIGHT if absf(normal.y) > 0.9 else Vector3.UP).normalized()
	var other := normal.cross(side)
	var prev := _use("fungus")
	for i in count:
		var at := base + side * rng.randf_range(-radius, radius) + other * rng.randf_range(-radius, radius) * 0.7
		var r := rng.randf_range(0.03, 0.085)
		var top := at + normal * r * 1.5
		var ring := []
		for k in 5:
			var an := TAU * k / 5.0
			ring.append(at + normal * r * 0.8 + (side * cos(an) + other * sin(an)) * r)
		for k in 5:
			tri_away(at, top, ring[k], ring[(k + 1) % 5])
	_cur = prev
	return self

## A skull looking along `facing` (horizontal): cranium, jaw and two dark eye sockets.
## back_side=false skips the back of the cranium (skulls set against a wall).
func skull(center: Vector3, r := 0.11, facing := Vector3(0, 0, 1), back_side := true) -> PS1CryptDecor:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var x := Vector3.UP.cross(f)
	var at := func(a: float, b: float, c: float) -> Vector3: return center + x * a * r + Vector3.UP * b * r + f * c * r
	var prev := _use("bone")
	# front outline (brow, cheeks, jaw), a little proud of the sides
	var face := [at.call(-0.55, 1.0, 0.6), at.call(0.55, 1.0, 0.6), at.call(1.0, 0.25, 0.55), at.call(0.55, -0.45, 0.8),
		at.call(0.4, -0.95, 0.75), at.call(-0.4, -0.95, 0.75), at.call(-0.55, -0.45, 0.8), at.call(-1.0, 0.25, 0.55)]
	var mid: Vector3 = at.call(0.0, 0.2, 1.0)
	var back: Vector3 = at.call(0.0, 0.3, -0.7)
	for i in 8:
		var a: Vector3 = face[i]
		var b: Vector3 = face[(i + 1) % 8]
		tri_away(center, mid, a, b)
		if back_side:
			tri_away(center, back, a, b)
	_cur = "dark"
	for s: float in [-1.0, 1.0]:
		var e: Vector3 = at.call(s * 0.43, 0.2, 1.04)
		_face(f, e + x * r * 0.27, e + Vector3.UP * r * 0.25, e - x * r * 0.27, e - Vector3.UP * r * 0.25)
	_tri_face(f, at.call(0.0, -0.12, 1.06), at.call(-0.14, -0.4, 0.98), at.call(0.14, -0.4, 0.98))
	_cur = prev
	return self

## Ossuary wall: rows of skulls stacked between courses of long bone ends, front toward local +Z.
## `base` = floor under the middle of the wall face; stands about 0.17 m proud of it.
func skull_wall(base: Vector3, rot_y := 0.0, width := 1.6, height := 1.8, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(base, rot_y)
	var y := 0.12
	var course := 0
	while y < height - 0.1:
		var prev := _use("bone")
		if course % 3 == 2:
			var x := -width * 0.5 + 0.05
			while x < width * 0.5 - 0.03:
				var c := Vector3(x, y - 0.03 + rng.randf_range(-0.015, 0.015), 0.11 + rng.randf_range(-0.02, 0.03))
				var turn := rng.randf() * PI   # only the sawn end shows
				var u := Vector3(cos(turn), sin(turn), 0) * 0.048
				var v := Vector3(-u.y, u.x, 0)
				var tip := c + Vector3(0, 0, 0.02)
				_face(Vector3(0, 0, 1), tip + u, tip + v, tip - u, tip - v)
				x += 0.09
			y += 0.11
		else:
			var x := -width * 0.5 + 0.12 + (0.09 if course % 2 == 1 else 0.0)
			while x < width * 0.5 - 0.09:
				if rng.randf() > 0.06:
					skull(Vector3(x + rng.randf_range(-0.015, 0.015), y, 0.07), rng.randf_range(0.092, 0.11),
						Vector3(rng.randf_range(-0.3, 0.3), 0, 1), false)
				x += 0.215
			y += 0.205
		_cur = prev
		course += 1
	var back := _use("dark")
	_face(Vector3(0, 0, 1), Vector3(-width * 0.5, 0, 0.015), Vector3(width * 0.5, 0, 0.015), Vector3(width * 0.5, height - 0.05, 0.015), Vector3(-width * 0.5, height - 0.05, 0.015))
	_cur = back
	xform = old
	return self

## A pyramid of skulls, `rows` high, looking toward local +Z.
func skull_heap(base: Vector3, rot_y := 0.0, rows := 4, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(base, rot_y)
	for row in rows:
		var n := rows - row
		for i in n:
			skull(Vector3((i - (n - 1) * 0.5) * 0.22, 0.1 + row * 0.17, -row * 0.05 + rng.randf_range(-0.02, 0.02)),
				rng.randf_range(0.1, 0.12), Vector3(rng.randf_range(-0.35, 0.35), 0, 1))
	bones(Vector3(0, 0, 0.16), rows * 0.13, rows * 2, seed_ + 3)
	xform = old
	return self

## Glowing chips of charcoal scattered over `radius` ("ember", unlit material).
func embers(base: Vector3, radius := 0.4, count := 14, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use("ember")
	for i in count:
		var p := base + Vector3(rng.randf_range(-1, 1) * radius, rng.randf_range(0.012, 0.05), rng.randf_range(-1, 1) * radius)
		var r := rng.randf_range(0.015, 0.045)
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a)) * r
		var e := Vector3(-d.z, 0, d.x) * 0.6
		_face(Vector3.UP, p + d, p + e + Vector3(0, r * 0.4, 0), p - d, p - e)
	_cur = prev
	return self

## Flat decal on the current surface (cutout material + PS1Textures.stain()): `center` on a wall
## or floor, `normal` away from it, `size` in meters. `spin` turns it around the normal.
func stain(center: Vector3, normal: Vector3, size: Vector2, spin := 0.0, lift := 0.012) -> PS1CryptDecor:
	var n := normal.normalized()
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3(0, 0, -1)
	var u := up.cross(n).normalized().rotated(n, spin)
	var v := n.cross(u)
	var c := center + n * lift
	var x := u * size.x * 0.5
	var y := v * size.y * 0.5
	var origin := xform * (c - x + y)
	var wu := xform.basis * (x * 2.0)
	var wv := xform.basis * (-y * 2.0)
	var keep := _uv_fn
	_uv_fn = func(p: Vector3, _n: Vector3) -> Vector2:
		return Vector2((p - origin).dot(wu) / wu.length_squared(), (p - origin).dot(wv) / wv.length_squared())
	_face(n, c - x - y, c + x - y, c + x + y, c - x + y, true)
	_uv_fn = keep
	return self

## Loose pebbles and small bones pressed flat into a floor over `area` (Rect2 in XZ) at height
## `y`: wear you can fight on (nothing taller than 6 cm, no collision). "bone" for the bones,
## the current surface for the pebbles.
func litter(area: Rect2, y := 0.0, count := 40, seed_ := 1, bone_share := 0.4) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in count:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), y + 0.014, rng.randf_range(area.position.y, area.end.y))
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		if rng.randf() < bone_share:
			var prev := _use("bone")
			var l := rng.randf_range(0.09, 0.2)
			limb(p - d * l, p + d * l, 0.016, 0.016, 3)
			for s: float in [-1.0, 1.0]:
				var k := p + d * l * s + Vector3(0, 0.014, 0)
				_face(Vector3.UP, k + d * 0.035, k + Vector3(-d.z, 0, d.x) * 0.026, k - d * 0.035, k - Vector3(-d.z, 0, d.x) * 0.026)
			_cur = prev
		else:
			var s := rng.randf_range(0.035, 0.11)
			block(p - Vector3(0, s * 0.12, 0), Vector3(s * 1.3, s * 0.45, s), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)), false)
	return self

# ------------------------------------------------------------------ props the player uses

## Body of a stone reliquary chest facing +Z, about 1.04 x 0.5 x 0.64: footed plinth, coffer with
## corner colonnettes, a row of blind lancets and iron corner straps. Current surface plus "rib",
## "dark", "iron". `open` shows the hollow with a cold light inside ("glow").
func reliquary(base: Vector3, rot_y := 0.0, open := false) -> PS1CryptDecor:
	var old := _place(base, rot_y)
	for x: float in [-0.43, 0.43]:
		for z: float in [-0.23, 0.23]:
			box(Vector3(x, 0.05, z), Vector3(0.2, 0.1, 0.18), 0.0, false, false)
	box(Vector3(0, 0.13, 0), Vector3(1.04, 0.08, 0.64), 0.0, true, false)
	box(Vector3(0, 0.32, 0), Vector3(0.9, 0.3, 0.52), 0.0, false, false)
	var prev := _use("rib")
	box(Vector3(0, 0.48, 0.25), Vector3(1.0, 0.06, 0.1), 0.0, true, false)
	box(Vector3(0, 0.48, -0.25), Vector3(1.0, 0.06, 0.1), 0.0, true, false)
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 0.47, 0.48, 0), Vector3(0.08, 0.06, 0.42), 0.0, true, false)
		for z: float in [-0.26, 0.26]:
			prism(Vector3(s * 0.45, 0.17, z), 0.055, 0.29, 6, true, false)
	_cur = "dark"
	for i in 3:
		var x := (i - 1) * 0.24
		var z := 0.263
		_face(Vector3(0, 0, 1), Vector3(x - 0.07, 0.21, z), Vector3(x + 0.07, 0.21, z), Vector3(x + 0.07, 0.34, z), Vector3(x - 0.07, 0.34, z))
		_tri_face(Vector3(0, 0, 1), Vector3(x - 0.07, 0.34, z), Vector3(x + 0.07, 0.34, z), Vector3(x, 0.43, z))
	if open:
		_face(Vector3.UP, Vector3(-0.42, 0.474, -0.2), Vector3(0.42, 0.474, -0.2), Vector3(0.42, 0.474, 0.2), Vector3(-0.42, 0.474, 0.2))
		_cur = "glow"
		for i in 5:
			var x := (i - 2) * 0.14
			_face(Vector3.UP, Vector3(x - 0.05, 0.482, 0), Vector3(x, 0.482, -0.09), Vector3(x + 0.05, 0.482, 0), Vector3(x, 0.482, 0.09))
	_cur = "iron"
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * 0.33, 0.31, 0), Vector3(0.07, 0.33, 0.55), 0.0, false, false)
	_cur = prev
	xform = old
	return self

## Gabled lid of the reliquary, its hinge line at `hinge` (the back top edge of the coffer):
## parent it on a node there to swing it open. Current surface plus "rib", "iron", "groove".
func reliquary_lid(hinge := Vector3.ZERO) -> PS1CryptDecor:
	var h := hinge + Vector3(0, 0, 0.3)
	var hw := 0.52
	box(h + Vector3(0, 0.035, 0), Vector3(hw * 2.0, 0.07, 0.62), 0.0, true, false)
	var ridge := 0.27
	for s: float in [-1.0, 1.0]:
		_face(Vector3(0, 1, s), h + Vector3(-hw + 0.03, 0.07, s * 0.29), h + Vector3(hw - 0.03, 0.07, s * 0.29), h + Vector3(hw - 0.09, ridge, 0), h + Vector3(-hw + 0.09, ridge, 0), true)
	for s: float in [-1.0, 1.0]:
		_tri_face(Vector3(s, 0.3, 0), h + Vector3(s * (hw - 0.03), 0.07, -0.29), h + Vector3(s * (hw - 0.03), 0.07, 0.29), h + Vector3(s * (hw - 0.09), ridge, 0))
	var prev := _use("rib")
	block(h + Vector3(0, ridge, 0), Vector3(hw * 2.0 - 0.1, 0.055, 0.07))
	for s: float in [-1.0, 1.0]:
		block(h + Vector3(s * (hw - 0.04), ridge + 0.04, 0), Vector3(0.09, 0.14, 0.09), Basis(Vector3.BACK, PI / 4.0))
	_cur = "iron"
	var tilt := atan2(ridge - 0.07, 0.29)
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.33, 0.33]:
			block(h + Vector3(x, (ridge + 0.07) * 0.5 + 0.012, s * 0.145), Vector3(0.07, 0.025, 0.36), Basis(Vector3.RIGHT, s * tilt))
	block(h + Vector3(0, 0.05, 0.315), Vector3(0.13, 0.17, 0.035))
	_cur = "groove"
	ribbon(PackedVector3Array([h + Vector3(-0.022, 0.0, 0.335), h + Vector3(0.012, 0.05, 0.335), h + Vector3(-0.008, 0.11, 0.335)]), 0.022)
	_cur = prev
	return self

## A memorial of fallen guards facing +Z, about 1.2 x 1.5 x 0.45: two steps, a broad pointed
## stone with shoulder pinnacles, a sword in relief and three broken name grooves (nothing that
## reads as writing). Current surface plus "rib", "iron", "dark", "groove". No collision (the
## game keeps its own).
func memorial(base: Vector3, rot_y := 0.0, seed_ := 1) -> PS1CryptDecor:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _place(base, rot_y)
	box(Vector3(0, 0.06, 0.06), Vector3(1.2, 0.12, 0.46), 0.0, false, false)
	box(Vector3(0, 0.16, 0.0), Vector3(1.04, 0.08, 0.32), 0.0, false, false)
	box(Vector3(0, 0.64, -0.04), Vector3(0.8, 0.9, 0.18), 0.0, false, false)
	for z: float in [0.05, -0.13]:
		_tri_face(Vector3(0, 0, z), Vector3(-0.4, 1.09, z), Vector3(0.4, 1.09, z), Vector3(0, 1.5, z))
	for s: float in [-1.0, 1.0]:
		_face(Vector3(s, 1, 0), Vector3(s * 0.4, 1.09, -0.13), Vector3(s * 0.4, 1.09, 0.05), Vector3(0, 1.5, 0.05), Vector3(0, 1.5, -0.13))
		box(Vector3(s * 0.48, 0.66, -0.04), Vector3(0.13, 0.94, 0.2), 0.0, false, false)
		spire(Vector3(s * 0.48, 1.13, -0.04), 0.085, 0.24, 4, PI / 4.0)
	var prev := _use("rib")
	for s: float in [-1.0, 1.0]:
		ribbon(PackedVector3Array([Vector3(s * 0.38, 1.08, 0.065), Vector3(0, 1.47, 0.065)]), 0.075)
	ribbon(PackedVector3Array([Vector3(-0.38, 0.24, 0.065), Vector3(0.38, 0.24, 0.065)]), 0.07)
	_cur = "iron"
	block(Vector3(0, 0.73, 0.075), Vector3(0.085, 0.78, 0.05))
	block(Vector3(0, 1.08, 0.085), Vector3(0.34, 0.065, 0.06))
	block(Vector3(0, 1.19, 0.075), Vector3(0.05, 0.17, 0.045))
	block(Vector3(0, 1.3, 0.08), Vector3(0.1, 0.09, 0.05), Basis(Vector3.BACK, PI / 4.0))
	_tri_face(Vector3(0, 0, 1), Vector3(-0.0425, 0.34, 0.1), Vector3(0.0425, 0.34, 0.1), Vector3(0, 0.22, 0.1))
	_cur = "groove"
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var y := 0.82 - k * 0.19
			ribbon(PackedVector3Array([Vector3(s * 0.11, y, 0.058), Vector3(s * (0.2 + rng.randf() * 0.05), y + rng.randf_range(-0.03, 0.03), 0.058),
				Vector3(s * (0.26 + rng.randf() * 0.08), y, 0.058)]), 0.022)
	_cur = prev
	xform = old
	return self
