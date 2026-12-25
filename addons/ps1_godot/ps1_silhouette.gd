## Flat silhouette builder for far scenery: draw in the XY plane (metres, +Y up) with a few
## shapes and get one mesh, to be used as a PS1Vista sheet (one sheet = one flat color).
##
##   var s := PS1Silhouette.new()
##   s.rect(-20, 0, 20, 60).spire(0, 60, 14, 80)
##   s.arches(-200, -40, 30, 22, 5, -40)        # a distant bridge on pointed arches
##   vista.add_sheet(s, vista.facing(0.0, 400.0), Color(0.1, 0.12, 0.2), 3.0)
##
## Every method returns the builder, so calls chain. Deterministic: random shapes take a seed.
class_name PS1Silhouette
extends RefCounted

var _v := PackedVector3Array()

## True when nothing was drawn.
func is_empty() -> bool:
	return _v.is_empty()

## Number of triangles so far.
func triangle_count() -> int:
	return _v.size() / 3

func tri(a: Vector2, b: Vector2, c: Vector2) -> PS1Silhouette:
	_v.append(Vector3(a.x, a.y, 0))
	_v.append(Vector3(b.x, b.y, 0))
	_v.append(Vector3(c.x, c.y, 0))
	return self

func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PS1Silhouette:
	tri(a, b, c)
	return tri(a, c, d)

func rect(x0: float, y0: float, x1: float, y1: float) -> PS1Silhouette:
	return quad(Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1))

## Any simple polygon (concave is fine).
func poly(points: PackedVector2Array) -> PS1Silhouette:
	var idx := Geometry2D.triangulate_polygon(points)
	for i in range(0, idx.size(), 3):
		tri(points[idx[i]], points[idx[i + 1]], points[idx[i + 2]])
	return self

## A thick line from `a` to `b`, `w0` wide at a, `w1` at b.
func line(a: Vector2, b: Vector2, w0: float, w1 := -1.0) -> PS1Silhouette:
	if w1 < 0.0:
		w1 = w0
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	return quad(a - n * w0 * 0.5, b - n * w1 * 0.5, b + n * w1 * 0.5, a + n * w0 * 0.5)

## A thick polyline (mouldings, flying buttresses, branches).
func path(points: PackedVector2Array, width: float) -> PS1Silhouette:
	for i in points.size() - 1:
		line(points[i], points[i + 1], width)
	return self

func disc(c: Vector2, radius: float, sides := 24) -> PS1Silhouette:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		tri(c, c + Vector2(cos(a), sin(a)) * radius, c + Vector2(cos(b), sin(b)) * radius)
	return self

func ring(c: Vector2, inner: float, outer: float, sides := 24, from := 0.0, to := TAU) -> PS1Silhouette:
	for i in sides:
		var a := lerpf(from, to, float(i) / sides)
		var b := lerpf(from, to, float(i + 1) / sides)
		var da := Vector2(cos(a), sin(a))
		var db := Vector2(cos(b), sin(b))
		quad(c + da * inner, c + da * outer, c + db * outer, c + db * inner)
	return self

## Outline of a pointed (gothic) opening: jambs of height `spring`, two arcs to the apex.
static func pointed(x: float, y: float, span: float, spring: float, segments := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in PS1Gothic.arch_outline(span, spring, segments):
		out.append(Vector2(x, y) + p)
	return out

## A filled pointed window/door, centred on x, its foot at y.
func lancet(x: float, y: float, span: float, spring: float) -> PS1Silhouette:
	return poly(pointed(x, y, span, spring))

## A steeple: a narrow cone with two small flags of stone (crockets) on its sides.
func spire(x: float, y: float, width: float, height: float, crockets := 3) -> PS1Silhouette:
	tri(Vector2(x - width * 0.5, y), Vector2(x, y + height), Vector2(x + width * 0.5, y))
	for i in crockets:
		var t := float(i + 1) / (crockets + 1)
		var hw := width * 0.5 * (1.0 - t)
		for s: float in [-1.0, 1.0]:
			tri(Vector2(x + s * hw, y + height * t), Vector2(x + s * (hw + width * 0.12), y + height * (t + 0.02)), Vector2(x + s * hw * 0.8, y + height * (t + 0.07)))
	line(Vector2(x, y + height * 0.96), Vector2(x, y + height * 1.08), width * 0.05)
	return self

## A pinnacle: a shaft topped by a little spire.
func pinnacle(x: float, y: float, width: float, height: float) -> PS1Silhouette:
	rect(x - width * 0.5, y, x + width * 0.5, y + height * 0.45)
	rect(x - width * 0.7, y + height * 0.42, x + width * 0.7, y + height * 0.49)
	return spire(x, y + height * 0.49, width, height * 0.51, 2)

## A row of merlons along [x0, x1] on top of height y; `broken` 0..1 drops some.
func crenels(x0: float, x1: float, y: float, merlon: float, height: float, gap: float, broken := 0.0, seed_ := 1) -> PS1Silhouette:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var x := x0
	while x + merlon <= x1 + 0.001:
		if rng.randf() >= broken:
			rect(x, y, x + merlon, y + height * rng.randf_range(0.85, 1.0))
		x += merlon + gap
	return self

## A ragged, fallen top over [x0, x1]: a block from y0 whose upper edge wanders between
## y - jag and y + jag (ruins).
func ragged(x0: float, x1: float, y0: float, y: float, jag: float, steps := 8, seed_ := 1) -> PS1Silhouette:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var w := (x1 - x0) / steps
	for i in steps:
		var h := y + rng.randf_range(-jag, jag)
		rect(x0 + w * i, y0, x0 + w * (i + 1) + 0.02, h)
		if rng.randf() < 0.5:
			tri(Vector2(x0 + w * i, h), Vector2(x0 + w * (i + rng.randf_range(0.2, 0.8)), h + jag * 0.7), Vector2(x0 + w * (i + 1), h))
	return self

## A tower ruin: tapering shaft, a ledge, a broken top with a standing sliver and dark slits
## are left to a separate sheet.
func ruin_tower(x: float, y: float, width: float, height: float, seed_ := 1) -> PS1Silhouette:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	quad(Vector2(x - width * 0.58, y), Vector2(x + width * 0.58, y), Vector2(x + width * 0.45, y + height * 0.8), Vector2(x - width * 0.45, y + height * 0.8))
	rect(x - width * 0.55, y + height * 0.74, x + width * 0.55, y + height * 0.8)
	ragged(x - width * 0.45, x + width * 0.45, y + height * 0.78, y + height * 0.88, height * 0.07, 4, seed_ + 1)
	var s := 1.0 if rng.randf() < 0.5 else -1.0
	poly(PackedVector2Array([Vector2(x + s * width * 0.45, y + height * 0.8), Vector2(x + s * width * 0.15, y + height * 0.8),
		Vector2(x + s * width * 0.3, y + height), Vector2(x + s * width * 0.45, y + height * 0.96)]))
	return self

## A bridge/aqueduct on pointed arches from x0 to x1: deck top at `deck`, openings `span` wide
## with `pier` between them, piers reaching down to `bottom`. `broken` lists the bays that have
## fallen (their deck is gone, the piers stand as stubs).
func arches(x0: float, x1: float, deck: float, span: float, pier: float, bottom: float, broken := PackedInt32Array()) -> PS1Silhouette:
	var n := maxi(int((x1 - x0) / (span + pier)), 1)
	var thick := span * 0.16
	var apex := deck - thick
	var spring := apex - span * 0.866
	for i in n + 1:
		var px := x0 + i * (span + pier)
		var fallen := broken.has(i) and (broken.has(i - 1) or i == 0)
		rect(px - pier * 0.5, bottom, px + pier * 0.5, spring if fallen else deck)
		rect(px - pier * 0.75, spring - thick * 0.4, px + pier * 0.75, spring)
	for i in n:
		var cx := x0 + i * (span + pier) + (span + pier) * 0.5
		if broken.has(i):
			# the two springers left of the fallen arch
			tri(Vector2(cx - span * 0.5 - 0.5, spring), Vector2(cx - span * 0.5 - 0.5, deck - thick), Vector2(cx - span * 0.2, spring + span * 0.45))
			continue
		var o := pointed(cx, spring, span, 0.0)
		# spandrels: everything between the arch curve and the deck (the outline runs left to right)
		for k in range(1, o.size() - 2):
			quad(o[k], o[k + 1], Vector2(o[k + 1].x, deck), Vector2(o[k].x, deck))
		rect(cx - span * 0.5 - 0.1, spring, o[1].x + 0.1, deck)
		rect(o[o.size() - 2].x - 0.1, spring, cx + span * 0.5 + 0.1, deck)
	rect(x0 - pier, deck - 0.01, x1 + pier * 0.5 if broken.is_empty() else x0, deck + thick * 0.6)
	for i in n:
		if not broken.has(i):
			var a := x0 + i * (span + pier)
			rect(a - pier * 0.5, deck - 0.01, a + span + pier * 1.5, deck + thick * 0.6)
	return self

## A jagged ridge of hills from x0 to x1: crest around `y`, wandering by `jag`, filled down to
## `bottom`.
func ridge(x0: float, x1: float, y: float, jag: float, bottom: float, points := 24, seed_ := 1) -> PS1Silhouette:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := Vector2(x0, y + rng.randf_range(-jag, jag))
	for i in range(1, points + 1):
		var p := Vector2(lerpf(x0, x1, float(i) / points), y + rng.randf_range(-jag, jag) * (1.0 if i % 2 == 0 else 0.45))
		quad(Vector2(prev.x, bottom), Vector2(p.x, bottom), p, prev)
		prev = p
	return self

## A crag: a flat-topped rock `top` wide at height `y`, flaring to `base` wide at `bottom`.
func crag(x: float, y: float, top: float, base: float, bottom: float, seed_ := 1) -> PS1Silhouette:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 6
	for i in n + 1:
		var t := float(i) / n
		var hw := lerpf(top, base, pow(t, 1.4)) * 0.5
		var h := lerpf(y, bottom, t)
		var j := 0.0 if i == 0 or i == n else top * 0.08
		left.append(Vector2(x - hw + rng.randf_range(-j, j), h + rng.randf_range(-j, j)))
		right.append(Vector2(x + hw + rng.randf_range(-j, j), h + rng.randf_range(-j, j)))
	for i in n:
		quad(left[i], right[i], right[i + 1], left[i + 1])
	return self

## The painted mesh (in the XY plane, facing +Z).
func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var normals := PackedVector3Array()
	normals.resize(_v.size())
	normals.fill(Vector3(0, 0, 1))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = normals
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
