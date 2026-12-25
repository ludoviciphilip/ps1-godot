## A hoard: a mountain of lost things (bells, spoons, shoes, chairs, faceless portraits, bones,
## candles) heaped against a wall, plus the dressing of the den around it (a broken shaft in the
## ceiling, gnawed holes, hanging tails and roots). It is a PS1Crypt (so a PS1Gothic too): all the
## shapes share one builder.
##
##   var g := PS1Hoard.new()
##   var wicks := g.hoard(Vector3(0, 0, -10), 16.0, 7.0, 4.0, 3, 4.4, 5.6)   # arched gap in the middle
##   add_child(g.build(materials))
##
## Surfaces of the things: "wood", "brass", "iron", "bone", "wax", "canvas" (the scraped
## portraits), "leather" and "heap" (the shadowed bulk under them). broken_shaft() also uses
## "glow"; rat_hole() uses "dark". Masonry goes to the current surface.
class_name PS1Hoard
extends PS1Crypt

const THINGS := ["chair", "portrait", "bell", "spoon", "shoe", "bone", "skull", "crate"]

## How often each thing turns up in hoard() (same order as THINGS).
var weights := PackedFloat32Array([3.0, 3.0, 1.4, 1.6, 2.2, 3.0, 1.2, 2.6])

## Size of the things hoard() scatters (the grid spreads out with it: bigger means fewer).
var item_scale := 1.0
## Share of the things on the slope that get a board with candles on it (0 = none).
var candle_rate := 0.13

func _init() -> void:
	super()
	max_edge = 1.2

# ------------------------------------------------------------------ single things

## A straight wooden chair standing on the current transform (seat 0.46 m high).
func lost_chair(at: Transform3D) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("wood")
	for x: float in [-0.21, 0.21]:
		box(Vector3(x, 0.23, 0.19), Vector3(0.06, 0.46, 0.06), 0.0, true, false)
		box(Vector3(x, 0.52, -0.19), Vector3(0.07, 1.04, 0.07), 0.0, true, false)
	box(Vector3(0, 0.47, 0), Vector3(0.52, 0.07, 0.48), 0.0, true, false)
	box(Vector3(0, 0.98, -0.19), Vector3(0.5, 0.12, 0.05), 0.0, true, false)
	box(Vector3(0, 0.74, -0.19), Vector3(0.1, 0.4, 0.04), 0.0, true, false)
	return _leave(old, prev)

## A framed portrait facing +Z whose face has been scraped away.
func lost_portrait(at: Transform3D, width := 0.6, height := 0.8) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("wood")
	var b := width * 0.12
	for s: float in [-1.0, 1.0]:
		box(Vector3(s * (width - b) * 0.5, 0, 0), Vector3(b, height, 0.08), 0.0, true, false)
		box(Vector3(0, s * (height - b) * 0.5, 0), Vector3(width - b * 2.0, b, 0.08), 0.0, true, false)
	_cur = "canvas"
	var w := width * 0.5 - b
	var h := height * 0.5 - b
	_face(Vector3(0, 0, 1), Vector3(-w, -h, 0.005), Vector3(w, -h, 0.005), Vector3(w, h, 0.005), Vector3(-w, h, 0.005))
	# the shoulders are still there; where the face was there is only a pale blank
	_cur = "heap"
	_face(Vector3(0, 0, 1), Vector3(-w * 0.8, -h, 0.012), Vector3(w * 0.8, -h, 0.012), Vector3(w * 0.3, -h * 0.25, 0.012), Vector3(-w * 0.3, -h * 0.25, 0.012))
	_cur = "bone"
	_disc(Vector3(0, h * 0.2, 0.016), Vector2(w * 0.42, h * 0.38), 7)
	return _leave(old, prev)

## A small bell lying or hanging: mouth down at rot zero, `radius` at the lip.
func lost_bell(at: Transform3D, radius := 0.25) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("brass")
	var r := radius
	lathe(Vector3.ZERO, PackedVector2Array([Vector2(r * 1.08, 0.0), Vector2(r * 0.82, r * 0.22), Vector2(r * 0.62, r * 0.7),
		Vector2(r * 0.54, r * 1.3), Vector2(r * 0.3, r * 1.6), Vector2(0.0, r * 1.68)]), 7)
	_cur = "heap"
	_disc_y(Vector3(0, 0.01, 0), r, 7, false)
	_cur = "brass"
	box(Vector3(0, r * 1.8, 0), Vector3(r * 0.5, r * 0.3, r * 0.16), 0.0, true, false)
	return _leave(old, prev)

## A big old spoon lying along X.
func spoon(at: Transform3D, length := 0.6) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("iron")
	limb(Vector3(-length * 0.5, 0, 0), Vector3(length * 0.2, 0, 0), length * 0.04, length * 0.028, 4)
	spindle_at(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(length * 0.36, 0, 0)), length * 0.3, length * 0.07, length * 0.13, length * 0.05, 6, 0.3)
	return _leave(old, prev)

## One shoe, toe toward +X.
func shoe(at: Transform3D, length := 0.34) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("leather")
	var l := length
	box(Vector3(0, l * 0.06, 0), Vector3(l, l * 0.12, l * 0.38), 0.0, true, false)
	spindle_at(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(l * 0.16, l * 0.2, 0)), l * 0.5, l * 0.17, l * 0.19, l * 0.13, 6, 0.8)
	prism(Vector3(-l * 0.27, l * 0.1, 0), l * 0.19, l * 0.42, 6, false, false)
	_cur = "heap"
	_disc_y(Vector3(-l * 0.27, l * 0.5, 0), l * 0.17, 6, true)
	return _leave(old, prev)

## A long bone with knobbed ends, along X.
func long_bone(at: Transform3D, length := 0.6) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("bone")
	var r := length * 0.055
	limb(Vector3(-length * 0.5, 0, 0), Vector3(length * 0.5, 0, 0), r, r, 4)
	for s: float in [-0.5, 0.5]:
		for k: float in [-1.0, 1.0]:
			spindle_at(Transform3D(Basis(), Vector3(s * length, 0, k * r * 0.8)), r * 1.8, r, r * 1.3, r, 5, 1.0)
	return _leave(old, prev)

## A skull facing +Z, `size` across.
func skull(at: Transform3D, size := 0.26) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("bone")
	spindle_at(Transform3D(Basis(), Vector3(0, size * 0.5, 0)), size * 0.9, size * 0.36, size * 0.5, size * 0.34, 7, 0.92)
	box(Vector3(0, size * 0.17, size * 0.3), Vector3(size * 0.46, size * 0.22, size * 0.3), 0.0, true, false)
	_cur = "heap"
	for s: float in [-1.0, 1.0]:
		_disc(Vector3(s * size * 0.17, size * 0.46, size * 0.53), Vector2.ONE * size * 0.12, 6)
	_tri_face(Vector3(0, 0, 1), Vector3(-size * 0.06, size * 0.27, size * 0.55), Vector3(size * 0.06, size * 0.27, size * 0.55), Vector3(0, size * 0.38, size * 0.55))
	return _leave(old, prev)

## A wooden crate or trunk with two iron bands.
func crate(at: Transform3D, size := Vector3(0.7, 0.45, 0.45)) -> PS1Hoard:
	var old := _enter(at)
	var prev := _use("wood")
	box(Vector3.ZERO, size, 0.0, true, false)
	_cur = "iron"
	for s: float in [-0.3, 0.3]:
		box(Vector3(s * size.x, 0, 0), Vector3(size.x * 0.08, size.y * 1.05, size.z * 1.05), 0.0, true, false)
	return _leave(old, prev)

## Spindle under its own transform (spindle() itself only points along Z).
func spindle_at(at: Transform3D, length: float, r_back: float, r_mid: float, r_front: float, sides := 6, squash := 1.0) -> PS1Hoard:
	var old := _enter(at)
	spindle(Vector3.ZERO, length, r_back, r_mid, r_front, sides, squash, 0.1)
	xform = old
	return self

func _thing(kind: String, at: Transform3D, rng: RandomNumberGenerator) -> void:
	match kind:
		"chair": lost_chair(at.translated_local(Vector3(0, -0.45, 0)))
		"portrait": lost_portrait(at, rng.randf_range(0.45, 0.85), rng.randf_range(0.6, 1.05))
		"bell": lost_bell(at.translated_local(Vector3(0, -0.2, 0)), rng.randf_range(0.2, 0.36))
		"spoon": spoon(at, rng.randf_range(0.5, 0.95))
		"shoe": shoe(at, rng.randf_range(0.32, 0.48))
		"bone": long_bone(at, rng.randf_range(0.5, 0.95))
		"skull": skull(at.translated_local(Vector3(0, -0.13, 0)), rng.randf_range(0.26, 0.36))
		_: crate(at, Vector3(rng.randf_range(0.45, 0.85), rng.randf_range(0.3, 0.5), rng.randf_range(0.3, 0.55)))

func _pick(rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for w: float in weights:
		total += w
	var r := rng.randf() * total
	for i in THINGS.size():
		r -= weights[i]
		if r <= 0.0:
			return THINGS[i]
	return THINGS[-1]

# ------------------------------------------------------------------ the mountain

## Ridge height of a hoard at `x` (from its middle).
static func hoard_height(x: float, width: float, height: float) -> float:
	var t := clampf(absf(x) / (width * 0.5), 0.0, 1.0)
	return height * (1.0 - pow(t, 1.6))

## How far the slope of a hoard reaches from the wall at (x, y).
static func hoard_front(x: float, y: float, width: float, height: float, depth: float) -> float:
	var h := hoard_height(x, width, height)
	if h <= 0.01 or y >= h:
		return 0.0
	return depth * sqrt(h / height) * pow(1.0 - y / h, 0.62) + 0.3

## Half width of the arched gap at height `y` (0 above it).
static func gap_half(y: float, gap_width: float, gap_height: float) -> float:
	if gap_width <= 0.0 or y >= gap_height:
		return 0.0
	var spring := gap_height * 0.5
	if y <= spring:
		return gap_width * 0.5
	var t := (y - spring) / (gap_height - spring)
	return gap_width * 0.5 * sqrt(maxf(1.0 - t * t, 0.0))

## A mountain of lost things. `base` = floor point in the middle of the wall behind it; it spreads
## `width` along X, rises to `height` and reaches `depth` toward +Z (turn the whole builder with
## `xform` for other walls). `gap_width` x `gap_height` leave a pointed arch open in the middle, the
## mountain closing over it. `density` scales how many things lie on the slope. With `collide` the
## slope blocks characters (boxes a metre wide, only where it stands above the knee). Returns the
## tips of the candle wicks, bottom to top not guaranteed: light the ones you want.
## Deterministic per `seed_`.
func hoard(base: Vector3, width: float, height: float, depth: float, seed_ := 1, gap_width := 0.0,
		gap_height := 0.0, density := 1.0, collide := true) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := _enter(Transform3D(Basis(), base))
	var prev := _cur
	var hw := width * 0.5
	var wicks := PackedVector3Array()
	_heap_core(width, height, depth, gap_width, gap_height, rng)
	# things on the slope: a jittered grid over (x, y)
	var step := 0.52 * item_scale / sqrt(maxf(density, 0.05))
	var y := 0.14
	var row := 0
	while y < height:
		var x := -hw + (step * 0.5 if row % 2 == 1 else 0.0)
		while x <= hw:
			var px := x + rng.randf_range(-0.18, 0.18)
			var py := y + rng.randf_range(-0.14, 0.14)
			x += step
			var h := hoard_height(px, width, height)
			if py > h or h < 0.25:
				continue
			if absf(px) < gap_half(py, gap_width, gap_height) + 0.32 and py < gap_height + 0.3:
				continue
			var pz := hoard_front(px, py, width, height, depth) - rng.randf_range(0.02, 0.28)
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.55, 0.35), rng.randf_range(-0.8, 0.8), rng.randf_range(-0.85, 0.85)))
			var kind := _pick(rng)
			var k := rng.randf_range(0.95, 1.4) * item_scale
			_thing(kind, Transform3D(b.scaled(Vector3.ONE * k), Vector3(px, maxf(py, 0.12), maxf(pz, 0.15))), rng)
			# candles stand on what sticks out
			if rng.randf() < candle_rate:
				var at := Vector3(px + rng.randf_range(-0.15, 0.15), py + 0.16, pz + 0.18)
				_cur = "wood"
				box(at + Vector3(0, -0.03, -0.1), Vector3(0.42, 0.06, 0.34), rng.randf_range(-0.5, 0.5), true, false)
				for w in candle_cluster(at, rng.randi_range(3, 6), seed_ + wicks.size() * 7, 0.15):
					wicks.append(xform * w)
		y += step * 0.86
		row += 1
	# the crest
	for i in int(width * 0.8 * density):
		var px := rng.randf_range(-hw * 0.6, hw * 0.6)
		var py := hoard_height(px, width, height) - rng.randf_range(0.0, 0.3)
		if py > gap_height + 0.3 or absf(px) > gap_width * 0.5:
			var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-1.2, 1.2), rng.randf_range(-0.6, 0.6)))
			_thing(_pick(rng), Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.9, 1.3)), Vector3(px, py, 0.45)), rng)
	if gap_width > 0.0:
		_hoard_arch(width, height, depth, gap_width, gap_height, rng)
	# spill at the foot (walk-through: lower than the knee)
	for i in int(width * 2.2 * density):
		var px := rng.randf_range(-hw, hw)
		if absf(px) < gap_width * 0.5 + 0.2:
			continue
		var pz := hoard_front(px, 0.0, width, height, depth) + rng.randf_range(-0.1, 0.5)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
		var kind: String = ["spoon", "shoe", "bone", "skull"][rng.randi() % 4]
		_thing(kind, Transform3D(b, Vector3(px, 0.14 if kind == "skull" else 0.05, pz)), rng)
	if collide:
		var n := int(ceil(width))
		for i in n:
			var x0 := -hw + width * i / n
			var x1 := -hw + width * (i + 1) / n
			if gap_width > 0.0 and x0 < gap_width * 0.5 and x1 > -gap_width * 0.5:
				if x0 < -gap_width * 0.5:
					x1 = -gap_width * 0.5
				elif x1 > gap_width * 0.5:
					x0 = gap_width * 0.5
				else:
					continue
			var mx := (x0 + x1) * 0.5
			var h := hoard_height(mx, width, height)
			if h < 0.6:
				continue
			# a little in front of the slope and as tall as the head, so a camera stays out of it
			var z := hoard_front(mx, 0.5, width, height, depth) + 0.35
			var tall := clampf(h, 2.6, 3.6)
			_col(Vector3(mx, tall * 0.5, z * 0.5), Vector3(x1 - x0, tall, z))
	_cur = prev
	xform = old
	return wicks

## The shadowed bulk under the things, so the wall never shows through; it also lines the arch.
func _heap_core(width: float, height: float, depth: float, gap_w: float, gap_h: float, rng: RandomNumberGenerator) -> void:
	_cur = "heap"
	var hw := width * 0.5
	var nx := int(ceil(width / 0.55))
	var ny := 14
	var pts: Array = []
	for i in nx + 1:
		var x := -hw + width * i / nx
		var h := hoard_height(x, width, height) * 0.94
		var column: Array = []
		for j in ny + 1:
			var y := h * j / ny
			var z := maxf(hoard_front(x, y, width, height, depth) - 0.42, 0.04)
			column.append(Vector3(x, y, z + rng.randf_range(-0.1, 0.1) * minf(z, 1.0)))
		pts.append(column)
	for i in nx:
		for j in ny:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i + 1][j]
			var c: Vector3 = pts[i + 1][j + 1]
			var d: Vector3 = pts[i][j + 1]
			var m := (a + b + c + d) * 0.25
			if absf(m.x) < gap_half(m.y, gap_w, gap_h) + 0.18:
				continue
			_tri_face(Vector3(0, 0.4, 1), a, b, c)
			_tri_face(Vector3(0, 0.4, 1), a, c, d)
	if gap_w <= 0.0:
		return
	# the throat of the arch: from the wall out to the slope, facing into the opening
	var seg := 16
	var outline := PackedVector2Array()
	for k in seg + 1:
		var t := float(k) / seg
		var y := gap_h * (1.0 - absf(2.0 * t - 1.0))
		outline.append(Vector2((gap_half(minf(y, gap_h - 0.02), gap_w, gap_h) + 0.18) * (-1.0 if t <= 0.5 else 1.0), y))
	for k in seg:
		var a := outline[k]
		var b := outline[k + 1]
		var za := maxf(hoard_front(a.x, a.y, width, height, depth) - 0.42, 0.05)
		var zb := maxf(hoard_front(b.x, b.y, width, height, depth) - 0.42, 0.05)
		var inward := Vector3(-signf(a.x + b.x), -0.5, 0)
		_face(inward, Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0), Vector3(b.x, b.y, zb), Vector3(a.x, a.y, za), true)

## The arch itself: beams, long bones and chairs wedged around the opening, so it reads as one.
func _hoard_arch(width: float, height: float, depth: float, gap_w: float, gap_h: float, rng: RandomNumberGenerator) -> void:
	for ring in 2:
		var grow := 0.14 + ring * 0.42
		var pts := PackedVector3Array()
		for k in 17:
			var t := k / 16.0
			var y := gap_h * sin(PI * t)
			var x := (gap_half(minf(y, gap_h - 0.01), gap_w, gap_h) + grow) * (-1.0 if t <= 0.5 else 1.0)
			var yy := y + (grow if y > gap_h * 0.6 else 0.0)
			pts.append(Vector3(x, yy, hoard_front(x, minf(yy, hoard_height(x, width, height) - 0.3), width, height, depth) + 0.05 - ring * 0.1))
		for k in pts.size() - 1:
			var a := pts[k]
			var b := pts[k + 1]
			if a.distance_to(b) < 0.05:
				continue
			_cur = "wood" if (k + ring) % 3 != 0 else "bone"
			var over := (b - a).normalized() * 0.14
			limb(a - over, b + over, 0.17 - ring * 0.05, 0.15 - ring * 0.045, 5)
			if ring == 1 and k % 3 == 1:
				_thing(_pick(rng), Transform3D(Basis.from_euler(Vector3(0, 0, rng.randf_range(-1.0, 1.0))), a + Vector3(0, 0.15, 0.1)), rng)

# ------------------------------------------------------------------ the den

## A ragged shaft broken up through a ceiling: `center` = middle of the hole at ceiling height,
## `radius` of the hole, `height` of the shaft above it. Masonry in the current surface, the sky
## at the top in "glow" (give it an unlit material). Snapped blocks stick out of the lip.
func broken_shaft(center: Vector3, radius := 2.0, height := 3.0, seed_ := 1, sides := 12) -> PS1Hoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var courses := int(ceil(height / 0.5))
	for c in courses:
		var y0 := center.y + height * c / courses
		var y1 := center.y + height * (c + 1) / courses
		for i in sides:
			var a0 := TAU * (i + 0.5 * (c % 2)) / sides
			var a1 := TAU * (i + 1 + 0.5 * (c % 2)) / sides
			var r := radius * rng.randf_range(0.92, 1.1) * (1.0 - 0.12 * float(c) / courses)
			var p0 := Vector3(center.x + cos(a0) * r, y0, center.z + sin(a0) * r)
			var p1 := Vector3(center.x + cos(a1) * r, y0, center.z + sin(a1) * r)
			var up := Vector3(0, y1 - y0 - 0.04, 0)
			quad_toward(Vector3(center.x, (y0 + y1) * 0.5, center.z), p0, p1, p1 + up, p0 + up)
	for i in sides:
		var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / sides
		var out := Vector3(cos(a), 0, sin(a))
		var at := center + out * (radius + rng.randf_range(0.0, 0.3))
		var size := Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.2, 0.55), rng.randf_range(0.3, 0.7))
		var old := _enter(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), -a, rng.randf_range(-0.4, 0.4))), at))
		box(Vector3(0, rng.randf_range(-0.25, 0.1), 0), size, 0.0, true, false)
		xform = old
	var prev := _use("glow")
	var top := center + Vector3(0, height, 0)
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		tri_away(top + Vector3.UP, top, top + Vector3(cos(a0), 0, sin(a0)) * radius * 1.15, top + Vector3(cos(a1), 0, sin(a1)) * radius * 1.15)
	_cur = prev
	return self

## A hole gnawed into the foot of a wall: `pos` on the wall face at floor level, `out` = from the
## wall into the room. A black arch ("dark"), broken stones around it (current surface).
func rat_hole(pos: Vector3, out: Vector3, width := 1.1, seed_ := 1) -> PS1Hoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	out = Vector3(out.x, 0, out.z).normalized()
	var old := _enter(Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), pos))
	var masonry := _cur
	var hw := width * 0.5
	var h := width * 0.9
	var rim := PackedVector2Array()
	for k in 10:
		var a := PI * k / 9.0
		var j := rng.randf_range(0.82, 1.18) if k > 0 and k < 9 else 1.0
		rim.append(Vector2(-cos(a) * hw * j, pow(maxf(sin(a), 0.0), 0.7) * h * j))
	_cur = "dark"
	for k in rim.size() - 1:
		_tri_face(Vector3(0, 0, 1), Vector3(0, 0, 0.03), Vector3(rim[k].x, rim[k].y, 0.03), Vector3(rim[k + 1].x, rim[k + 1].y, 0.03))
	_cur = masonry
	for k in rim.size():
		var p := rim[k]
		var d := p.normalized() if p.length() > 0.01 else Vector2.UP
		rock(Vector3(p.x + d.x * 0.12, p.y + d.y * 0.12, 0.06), Vector3.ONE * rng.randf_range(0.2, 0.36) * Vector3(1.0, 0.8, 0.55), seed_ + k)
	for i in 5:
		rock(Vector3(rng.randf_range(-width, width), 0.05, rng.randf_range(0.2, 0.7)), Vector3(0.2, 0.12, 0.18) * rng.randf_range(0.6, 1.4), seed_ + 40 + i)
	xform = old
	_cur = masonry
	return self

## Something long hanging from `top`: a rat's tail or a root, tapering over `length` metres and
## curling at the tip. `surface_` names its material. No collision.
func hanging(top: Vector3, length := 2.5, thick := 0.09, seed_ := 1, curl := 0.6, surface_ := "tail") -> PS1Hoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var prev := _use(surface_)
	var n := maxi(int(length / 0.28), 5)
	var a := rng.randf() * TAU
	var side := Vector3(cos(a), 0, sin(a))
	var p := top
	var drift := Vector3.ZERO
	for i in n:
		var f := float(i + 1) / n
		drift += Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06))
		var hook := maxf(f - 0.7, 0.0) / 0.3
		var next := top + drift + side * sin(f * 4.0 + a) * 0.16 * curl \
			+ side * hook * hook * curl * 0.5 + Vector3(0, -length * f + hook * hook * curl * 0.45, 0)
		limb(p, next, maxf(thick * (1.0 - float(i) / n), 0.012), maxf(thick * (1.0 - f), 0.01), 4)
		p = next
	_cur = prev
	return self

# ------------------------------------------------------------------ helpers

func _enter(at: Transform3D) -> Transform3D:
	var old := xform
	xform = xform * at
	return old

func _leave(old: Transform3D, prev: String) -> PS1Hoard:
	xform = old
	_cur = prev
	return self

## Flat ellipse facing +Z.
func _disc(c: Vector3, r: Vector2, sides: int) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		_tri_face(Vector3(0, 0, 1), c, c + Vector3(cos(a0) * r.x, sin(a0) * r.y, 0), c + Vector3(cos(a1) * r.x, sin(a1) * r.y, 0))

## Flat disc facing up (or down).
func _disc_y(c: Vector3, r: float, sides: int, up: bool) -> void:
	for i in sides:
		var a0 := TAU * i / sides
		var a1 := TAU * (i + 1) / sides
		_tri_face(Vector3.UP if up else Vector3.DOWN, c, c + Vector3(cos(a0), 0, sin(a0)) * r, c + Vector3(cos(a1), 0, sin(a1)) * r)
