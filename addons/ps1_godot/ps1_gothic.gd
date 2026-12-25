## Low-poly gothic / medieval architecture, built in code: walls with crenellations, towers,
## spires, pointed (ogival) arches, lancet and rose windows, buttresses, gable roofs, steps.
## A builder: add shapes (each under the current `xform`), then make a mesh or a ready node.
##
##   var g := PS1Gothic.new()
##   g.wall(Vector3(0, 0, -10), 20.0, 8.0, 1.2)            # curtain wall with merlons
##   g.tower(Vector3(10, 0, -10), 2.5, 14.0)               # round tower (octagonal prism)
##   g.spire(Vector3(10, 14, -10), 2.9, 9.0)                # roof
##   g.surface("glow")                                       # next shapes go to another material
##   g.lancet(Vector3(0, 4, -9.35), 1.0, 2.6)                # glowing window
##   add_child(g.build({stone = stone_mat, glow = glow_mat}, true))   # StaticBody3D + collision
##
## Everything has real polygons for vertex lighting (faces are subdivided ~every `max_edge`
## meters) and box-projected UVs, `uv_meters` per texture repeat, so textures line up.
class_name PS1Gothic
extends RefCounted

## Transform applied to the shapes added next (position/rotation of a whole facade, etc.).
var xform := Transform3D.IDENTITY
## Meters per texture repeat.
var uv_meters := 2.0
## Faces longer than this are split (vertex lighting needs vertices).
var max_edge := 1.6

## surface name -> angle in degrees: faces of that surface meeting below it are shaded smooth
## (organic shapes: statues, roots, cloth). Surfaces not listed stay faceted.
var smooth_angles := {}

var _uv_fn := Callable()   # (local position, normal) -> UV, to override the box mapping
var _st := {}            # surface name -> SurfaceTool
var _cur := "stone"
var _shapes: Array = []  # [surface, Transform3D, Shape3D] for collisions (boxes / convex)

func surface(name: String) -> PS1Gothic:
	_cur = name
	return self

func _tool() -> SurfaceTool:
	if not _st.has(_cur):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[_cur] = st
	return _st[_cur]

# ------------------------------------------------------------------ primitives

func _uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z) / uv_meters
	if a.x >= a.z:
		return Vector2(p.z, -p.y) / uv_meters
	return Vector2(p.x, -p.y) / uv_meters

## Quad a-b-c-d (counter-clockwise seen from the front), subdivided, in local space.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, subdivide := true) -> void:
	var st := _tool()
	var A := xform * a; var B := xform * b; var C := xform * c; var D := xform * d
	var n := (B - A).cross(D - A).normalized()
	if n == Vector3.ZERO:
		n = (C - B).cross(A - B).normalized()
	var nu := 1
	var nv := 1
	if subdivide:
		nu = clampi(int(ceil(maxf(A.distance_to(B), D.distance_to(C)) / max_edge)), 1, 24)
		nv = clampi(int(ceil(maxf(A.distance_to(D), B.distance_to(C)) / max_edge)), 1, 24)
	# no lambdas or temporary arrays here: every vertex of a level goes through this loop
	var mapped := _uv_fn.is_valid()
	for i in nu:
		var u0 := float(i) / nu
		var u1 := float(i + 1) / nu
		var a0 := A.lerp(B, u0)
		var a1 := A.lerp(B, u1)
		var d0 := D.lerp(C, u0)
		var d1 := D.lerp(C, u1)
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var p00 := a0.lerp(d0, v0)
			var p10 := a1.lerp(d1, v0)
			var p11 := a1.lerp(d1, v1)
			var p01 := a0.lerp(d0, v1)
			if mapped:
				_tri(st, p00, p10, p11, n)
				_tri(st, p00, p11, p01, n)
				continue
			var t00 := _uv(p00, n)
			var t11 := _uv(p11, n)
			st.set_normal(n); st.set_uv(t00); st.add_vertex(p00)
			st.set_uv(t11); st.add_vertex(p11)
			st.set_uv(_uv(p10, n)); st.add_vertex(p10)
			st.set_uv(t00); st.add_vertex(p00)
			st.set_uv(_uv(p01, n)); st.add_vertex(p01)
			st.set_uv(t11); st.add_vertex(p11)

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	# Godot front faces are clockwise: emit a, c, b for a counter-clockwise quad
	var mapped := _uv_fn.is_valid()
	st.set_normal(n)
	st.set_uv(_uv_fn.call(a, n) if mapped else _uv(a, n))
	st.add_vertex(a)
	st.set_uv(_uv_fn.call(c, n) if mapped else _uv(c, n))
	st.add_vertex(c)
	st.set_uv(_uv_fn.call(b, n) if mapped else _uv(b, n))
	st.add_vertex(b)

## Quad/triangle wound so its front faces AWAY from `center` (organic shapes, where working out
## the winding by hand is error-prone).
func quad_away(center: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, subdivide := false) -> void:
	var n := (b - a).cross(d - a)
	if n.dot((a + b + c + d) * 0.25 - center) < 0.0:
		quad(b, a, d, c, subdivide)
	else:
		quad(a, b, c, d, subdivide)

## Same, facing TOWARD `center` (insides: vaults, tunnels, rooms seen from within).
func quad_toward(center: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, subdivide := false) -> void:
	var n := (b - a).cross(d - a)
	if n.dot((a + b + c + d) * 0.25 - center) > 0.0:
		quad(b, a, d, c, subdivide)
	else:
		quad(a, b, c, d, subdivide)

func tri_away(center: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).dot((a + b + c) / 3.0 - center) < 0.0:
		tri(a, c, b)
	else:
		tri(a, b, c)

## Low-poly spindle (body part) along -Z from z = +length/2 (back) to -length/2 (front):
## radii at back, middle and front (the ends are rounded off); `squash` flattens it vertically.
func spindle(center: Vector3, length: float, r_back: float, r_mid: float, r_front: float, sides := 6, squash := 1.0, tip := 0.15) -> PS1Gothic:
	var zs := [length * 0.5, length * 0.27, 0.0, -length * 0.27, -length * 0.5]
	var rs := [r_back * 0.62, r_back, r_mid, lerpf(r_mid, r_front, 0.55), r_front]
	var ring := func(k: int, i: int) -> Vector3:
		var a := TAU * i / sides + PI / sides
		return center + Vector3(cos(a) * rs[k], sin(a) * rs[k] * squash, zs[k])
	for k in zs.size() - 1:
		for i in sides:
			var j := (i + 1) % sides
			var axis := center + Vector3(0, 0, (zs[k] + zs[k + 1]) * 0.5)
			quad_away(axis, ring.call(k, i), ring.call(k, j), ring.call(k + 1, j), ring.call(k + 1, i))
	var n := zs.size() - 1
	var back := center + Vector3(0, 0, length * 0.5 + tip * length * 0.5)
	var front := center + Vector3(0, 0, -length * 0.5 - tip * length)
	for i in sides:
		var j := (i + 1) % sides
		tri_away(center + Vector3(0, 0, length * 0.4), back, ring.call(0, i), ring.call(0, j))
		tri_away(center + Vector3(0, 0, -length * 0.4), front, ring.call(n, j), ring.call(n, i))
	return self

## Tapered limb between two points (legs, arms, tails, horns), `sides`-gon cross-section.
func limb(a: Vector3, b: Vector3, r_a: float, r_b: float, sides := 5) -> PS1Gothic:
	var d := (b - a).normalized()
	var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(d).normalized()
	for i in sides:
		var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
		var o0 := side * cos(a0) + up * sin(a0); var o1 := side * cos(a1) + up * sin(a1)
		quad_away((a + b) * 0.5, a + o0 * r_a, a + o1 * r_a, b + o1 * r_b, b + o0 * r_b)
	for i in sides:
		var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
		var o0 := side * cos(a0) + up * sin(a0); var o1 := side * cos(a1) + up * sin(a1)
		tri_away((a + b) * 0.5, b + d * r_b, b + o0 * r_b, b + o1 * r_b)
		tri_away((a + b) * 0.5, a - d * r_a, a + o1 * r_a, a + o0 * r_a)
	return self

func tri(a: Vector3, b: Vector3, c: Vector3) -> void:
	var A := xform * a; var B := xform * b; var C := xform * c
	_tri(_tool(), A, B, C, (B - A).cross(C - A).normalized())

## Axis-aligned box (before `xform`), center + size; `rot_y` in radians. bottom=false skips the
## floor face (things standing on the ground).
func box(center: Vector3, size: Vector3, rot_y := 0.0, bottom := false, collide := true) -> PS1Gothic:
	var b := Basis(Vector3.UP, rot_y)
	var h := size * 0.5
	var c := func(x: float, y: float, z: float) -> Vector3: return center + b * Vector3(x * h.x, y * h.y, z * h.z)
	quad(c.call(-1, -1, 1), c.call(1, -1, 1), c.call(1, 1, 1), c.call(-1, 1, 1))       # +Z
	quad(c.call(1, -1, -1), c.call(-1, -1, -1), c.call(-1, 1, -1), c.call(1, 1, -1))   # -Z
	quad(c.call(1, -1, 1), c.call(1, -1, -1), c.call(1, 1, -1), c.call(1, 1, 1))       # +X
	quad(c.call(-1, -1, -1), c.call(-1, -1, 1), c.call(-1, 1, 1), c.call(-1, 1, -1))   # -X
	quad(c.call(-1, 1, 1), c.call(1, 1, 1), c.call(1, 1, -1), c.call(-1, 1, -1))       # top
	if bottom:
		quad(c.call(-1, -1, -1), c.call(1, -1, -1), c.call(1, -1, 1), c.call(-1, -1, 1))
	if collide:
		var bs := BoxShape3D.new(); bs.size = size
		_shapes.append([xform * Transform3D(b, center), bs])
	return self

## Vertical prism (towers, columns): `sides` faces, open bottom, flat top.
func prism(base: Vector3, radius: float, height: float, sides := 8, top := true, collide := true, rot := 0.0) -> PS1Gothic:
	var pts := _ring(radius, sides, rot)
	for i in sides:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % sides]
		quad(base + b, base + a, base + a + Vector3.UP * height, base + b + Vector3.UP * height)
	if top:
		var c := base + Vector3.UP * height
		for i in sides:
			tri(c, c + pts[(i + 1) % sides], c + pts[i])
	if collide:
		var cs := CylinderShape3D.new(); cs.radius = radius; cs.height = height
		_shapes.append([xform * Transform3D(Basis(), base + Vector3.UP * height * 0.5), cs])
	return self

func _ring(radius: float, sides: int, rot := 0.0) -> Array:
	var r := []
	for i in sides:
		var a := TAU * i / sides + rot + PI / sides
		r.append(Vector3(cos(a), 0, sin(a)) * radius)
	return r

## Cone/pyramid roof (spires). `flare` > 0 makes the eaves stick out (radius at the base).
func spire(base: Vector3, radius: float, height: float, sides := 8, rot := 0.0) -> PS1Gothic:
	var pts := _ring(radius, sides, rot)
	var tip := base + Vector3.UP * height
	# two rings so the long faces get vertices for the light
	var mid := base + Vector3.UP * height * 0.45
	for i in sides:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % sides]
		var am := mid + a * 0.55; var bm := mid + b * 0.55
		quad(base + b, base + a, am, bm, false)
		tri(bm, am, tip)
	# underside (seen from below when the eaves overhang)
	for i in sides:
		tri(base, base + pts[i], base + pts[(i + 1) % sides])
	return self

## Battlements along X: merlons of `merlon` width with `gap` between, on top of y = `base.y`.
## `broken` 0..1: that share of the merlons is missing or snapped to a stump (deterministic per
## `seed_`).
func crenels(base: Vector3, length: float, height := 0.8, thickness := 0.6, merlon := 0.7, gap := 0.55, rot_y := 0.0,
		broken := 0.0, seed_ := 1) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := maxi(int((length + gap) / (merlon + gap)), 1)
	var used := n * merlon + (n - 1) * gap
	var b := Basis(Vector3.UP, rot_y)
	for i in n:
		var x := -used * 0.5 + merlon * 0.5 + i * (merlon + gap)
		var h := height
		var wide := merlon
		if broken > 0.0 and rng.randf() < broken:
			if rng.randf() < 0.4:
				continue
			h = height * rng.randf_range(0.2, 0.55)
			wide = merlon * rng.randf_range(0.55, 0.9)
			tri(base + b * Vector3(x - wide * 0.5, h, thickness * 0.5), base + b * Vector3(x + wide * 0.5, h, thickness * 0.5),
				base + b * Vector3(x - wide * 0.25, h + height * 0.3, thickness * 0.5))
			tri(base + b * Vector3(x + wide * 0.5, h, thickness * 0.5), base + b * Vector3(x - wide * 0.5, h, thickness * 0.5),
				base + b * Vector3(x - wide * 0.25, h + height * 0.3, thickness * 0.5))
		box(base + b * Vector3(x, h * 0.5, 0), Vector3(wide, h, thickness), rot_y, false, false)
	return self

## Curtain wall along X centered at `base` (on the ground), with battlements.
func wall(base: Vector3, length: float, height: float, thickness := 1.0, battlements := true, rot_y := 0.0) -> PS1Gothic:
	box(base + Vector3.UP * height * 0.5, Vector3(length, height, thickness), rot_y)
	if battlements:
		var b := Basis(Vector3.UP, rot_y)
		crenels(base + Vector3.UP * height + b * Vector3(0, 0, thickness * 0.3), length, 0.8, thickness * 0.4, 0.7, 0.55, rot_y)
	return self

## Round (polygonal) tower with a corbelled parapet and battlements on top.
func tower(base: Vector3, radius: float, height: float, sides := 8, battlements := true) -> PS1Gothic:
	prism(base, radius, height, sides, true)
	if battlements:
		var top := base + Vector3.UP * height
		prism(top + Vector3.DOWN * 0.6, radius + 0.35, 0.6, sides, false, false)   # corbel ring
		var pts := _ring(radius + 0.2, sides)
		for i in sides:
			var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % sides]
			var m := (a + b) * 0.5
			box(top + m + Vector3.UP * 0.45, Vector3(a.distance_to(b) * 0.55, 0.9, 0.35), -atan2(b.z - a.z, b.x - a.x), false, false)
	return self

## Points of a pointed (equilateral gothic) arch outline: from the left foot up the left jamb,
## over the apex and down to the right foot. `span` = opening width, `spring` = jamb height.
static func arch_outline(span: float, spring: float, segments := 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var w := span
	pts.append(Vector2(-w * 0.5, 0))
	for i in segments + 1:      # left arc: center (w/2, spring), radius w, angle 180 -> 120
		var a := PI - (PI / 3.0) * i / segments
		pts.append(Vector2(w * 0.5 + w * cos(a), spring + w * sin(a)))
	for i in range(segments - 1, -1, -1):   # right arc, mirrored
		var a := PI - (PI / 3.0) * i / segments
		pts.append(Vector2(-(w * 0.5 + w * cos(a)), spring + w * sin(a)))
	pts.append(Vector2(w * 0.5, 0))
	return pts

## Arch molding (frame band around a pointed opening) in the XY plane facing +Z, `depth` thick.
## Put it on a wall face around a dark opening or a window.
func arch(center_bottom: Vector3, span: float, spring: float, band := 0.35, depth := 0.4, segments := 6) -> PS1Gothic:
	var inner := arch_outline(span, spring, segments)
	var outer := arch_outline(span + band * 2.0, spring, segments)
	var z0 := center_bottom.z + depth * 0.5
	var z1 := center_bottom.z - depth * 0.5
	var o := Vector3(center_bottom.x, center_bottom.y, 0)
	for i in inner.size() - 1:
		var i0 := o + Vector3(inner[i].x, inner[i].y, 0); var i1 := o + Vector3(inner[i + 1].x, inner[i + 1].y, 0)
		var o0 := o + Vector3(outer[i].x, outer[i].y, 0); var o1 := o + Vector3(outer[i + 1].x, outer[i + 1].y, 0)
		var f := func(p: Vector3, z: float) -> Vector3: return Vector3(p.x, p.y, z)
		quad(f.call(i0, z0), f.call(i1, z0), f.call(o1, z0), f.call(o0, z0), false)   # front
		quad(f.call(i0, z1), f.call(o0, z1), f.call(o1, z1), f.call(i1, z1), false)   # back
		quad(f.call(i0, z0), f.call(i0, z1), f.call(i1, z1), f.call(i1, z0), false)   # soffit
		quad(f.call(o1, z0), f.call(o1, z1), f.call(o0, z1), f.call(o0, z0), false)   # outside
	return self

## Filled pointed panel (window glass, dark doorway) in the XY plane facing +Z.
func lancet(center_bottom: Vector3, span: float, spring: float, segments := 6) -> PS1Gothic:
	var pts := arch_outline(span, spring, segments)
	var o := center_bottom
	var c := o + Vector3(0, spring * 0.5, 0)
	for i in pts.size() - 1:
		tri(c, o + Vector3(pts[i + 1].x, pts[i + 1].y, 0), o + Vector3(pts[i].x, pts[i].y, 0))
	tri(c, o + Vector3(pts[0].x, pts[0].y, 0), o + Vector3(pts[pts.size() - 1].x, pts[pts.size() - 1].y, 0))
	return self

## Round rose window (disc) facing +Z.
func rose(center: Vector3, radius: float, sides := 12) -> PS1Gothic:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		tri(center, center + Vector3(cos(a), sin(a), 0) * radius, center + Vector3(cos(b), sin(b), 0) * radius)
	return self

## Stone tracery for a rose window: an outer ring and `spokes` radial bars, slightly in front
## of the glass (call with your stone surface active, after rose()).
func rose_tracery(center: Vector3, radius: float, spokes := 8, bar := 0.18, depth := 0.15) -> PS1Gothic:
	var c := center + Vector3(0, 0, depth * 0.5)
	var sides := maxi(spokes * 2, 12)
	for i in sides:
		var a := TAU * i / sides; var b := TAU * (i + 1) / sides
		var d0 := Vector3(cos(a), sin(a), 0); var d1 := Vector3(cos(b), sin(b), 0)
		quad(c + d0 * (radius - bar), c + d0 * (radius + bar * 0.5), c + d1 * (radius + bar * 0.5), c + d1 * (radius - bar), false)
	for i in spokes:
		var a := TAU * i / spokes
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-d.y, d.x, 0) * bar * 0.5
		quad(c + d * radius * 0.18 - s, c + d * radius - s, c + d * radius + s, c + d * radius * 0.18 + s, false)
	quad(c + Vector3(-1, -1, 0) * radius * 0.2, c + Vector3(1, -1, 0) * radius * 0.2, c + Vector3(1, 1, 0) * radius * 0.2, c + Vector3(-1, 1, 0) * radius * 0.2, false)
	return self

## Central mullion (vertical stone bar) for a lancet window, in front of the glass.
func mullion(center_bottom: Vector3, span: float, spring: float, bar := 0.14, depth := 0.15) -> PS1Gothic:
	var h := spring + span * 0.866
	var c := center_bottom + Vector3(0, 0, depth * 0.5)
	quad(c + Vector3(-bar * 0.5, 0, 0), c + Vector3(bar * 0.5, 0, 0), c + Vector3(bar * 0.5, h, 0), c + Vector3(-bar * 0.5, h, 0), false)
	quad(c + Vector3(-span * 0.5, spring, 0), c + Vector3(span * 0.5, spring, 0), c + Vector3(span * 0.5, spring + bar, 0), c + Vector3(-span * 0.5, spring + bar, 0), false)
	return self

## Flying-buttress-like pier: a block with a sloped top, leaning against a wall at -Z.
func buttress(base: Vector3, width: float, depth: float, height: float, rot_y := 0.0) -> PS1Gothic:
	var b := Basis(Vector3.UP, rot_y)
	var hw := width * 0.5
	var low := height * 0.55
	var p := func(x: float, y: float, z: float) -> Vector3: return base + b * Vector3(x, y, z)
	# sides (trapezoids) + front + slope
	quad(p.call(hw, 0, 0), p.call(hw, 0, -depth), p.call(hw, height, -depth), p.call(hw, low, 0))
	quad(p.call(-hw, 0, -depth), p.call(-hw, 0, 0), p.call(-hw, low, 0), p.call(-hw, height, -depth))
	quad(p.call(-hw, 0, 0), p.call(hw, 0, 0), p.call(hw, low, 0), p.call(-hw, low, 0))
	quad(p.call(-hw, low, 0), p.call(hw, low, 0), p.call(hw, height, -depth), p.call(-hw, height, -depth))
	var bs := BoxShape3D.new(); bs.size = Vector3(width, low, depth)
	_shapes.append([xform * Transform3D(b, base + b * Vector3(0, low * 0.5, -depth * 0.5)), bs])
	return self

## Gable roof along X (ridge along X) over a `size` footprint, `height` tall.
func gable(base: Vector3, size: Vector2, height: float) -> PS1Gothic:
	var hx := size.x * 0.5; var hz := size.y * 0.5
	var r0 := base + Vector3(-hx, height, 0); var r1 := base + Vector3(hx, height, 0)
	quad(base + Vector3(-hx, 0, hz), base + Vector3(hx, 0, hz), r1, r0)
	quad(base + Vector3(hx, 0, -hz), base + Vector3(-hx, 0, -hz), r0, r1)
	tri(base + Vector3(hx, 0, hz), base + Vector3(hx, 0, -hz), r1)
	tri(base + Vector3(-hx, 0, -hz), base + Vector3(-hx, 0, hz), r0)
	return self

## Flight of steps going up toward -Z from `base` (front edge of the first step). Collision is a
## single ramp so characters walk up smoothly.
func steps(base: Vector3, width: float, count: int, rise := 0.2, run := 0.35) -> PS1Gothic:
	for i in count:
		var h := rise * (i + 1)
		box(base + Vector3(0, h * 0.5, -run * (i + 0.5)), Vector3(width, h, run), 0.0, false, false)
	# the stair's body is solid from the sides and below: one box per step, its top just under
	# the ramp (the ramp stays the walking surface)
	for i in range(1, count):
		var top := rise * i - 0.04
		var bs0 := BoxShape3D.new(); bs0.size = Vector3(width, top, run + 0.04)   # overlap: no seams
		_shapes.append([xform * Transform3D(Basis(), base + Vector3(0, top * 0.5, -run * (i + 0.5))), bs0])
	var length := run * count
	var height := rise * count
	var ang := atan2(height, length)
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, 0.2, sqrt(length * length + height * height))
	var t := Transform3D(Basis(Vector3.RIGHT, ang), base + Vector3(0, height * 0.5 - 0.1, -length * 0.5))
	_shapes.append([xform * t, bs])
	# top landing stays solid
	return self

## Raised platform you can climb from any side: a `size.x` x `size.y` top `height` above
## `base` (floor center), ringed by tiers of steps (each at most `rise` high, `run` deep) so
## there is no "wrong side". Keep `rise` under the character's step height.
func dais(base: Vector3, size: Vector2, height: float, rise := 0.34, run := 0.6) -> PS1Gothic:
	var tiers := maxi(int(ceil(height / rise - 0.01)), 1)
	for i in tiers:
		var h := height - i * (height / tiers)
		box(base + Vector3(0, h * 0.5, 0), Vector3(size.x + 2.0 * run * i, h, size.y + 2.0 * run * i), 0.0, false, false)
	# collision: one sloped frustum through the step nosings, so bodies walk up (and down) it
	# like a ramp from any side — climbing box steps one by one looked like teleporting
	var slope_run := run * (float(tiers) - 0.5)   # between the nosings (feet a bit above) and the last step's edge
	var hx := size.x * 0.5
	var hz := size.y * 0.5
	var ox := hx + slope_run
	var oz := hz + slope_run
	var pts := PackedVector3Array([
		Vector3(-ox, 0, -oz), Vector3(ox, 0, -oz), Vector3(ox, 0, oz), Vector3(-ox, 0, oz),
		Vector3(-hx, height, -hz), Vector3(hx, height, -hz), Vector3(hx, height, hz), Vector3(-hx, height, hz)])
	var cs := ConvexPolygonShape3D.new()
	cs.points = pts
	_shapes.append([xform * Transform3D(Basis(), base), cs])
	return self

## Wall lantern: an arm out of the wall, an open iron cage (two plates joined by four bars) and
## a bowl for the flame. `pos` = centre of the cage, `out` = direction from the wall into the
## room (the wall face is ~0.35 m behind `pos`). `post_from` (a height, optional): the wall is
## lower than the lantern (a parapet) — an iron post rises from that height to hold it.
## Returns where the flame goes.
func sconce(pos: Vector3, out: Vector3, post_from := NAN) -> Vector3:
	out = Vector3(out.x, 0, out.z).normalized()
	var wall := pos - out * 0.35
	var arm_y := pos.y - 0.1
	limb(wall, pos - out * 0.05 + Vector3(0, -0.1, 0), 0.045, 0.035, 4)
	if is_finite(post_from) and post_from < arm_y:
		limb(Vector3(wall.x, post_from, wall.z), Vector3(wall.x, arm_y + 0.08, wall.z), 0.05, 0.045, 5)
		box(Vector3(wall.x, post_from + 0.04, wall.z), Vector3(0.22, 0.08, 0.22), 0.0, false, false)   # foot plate
	box(pos + Vector3(0, -0.25, 0), Vector3(0.3, 0.06, 0.3), 0.0, true, false)
	box(pos + Vector3(0, 0.25, 0), Vector3(0.3, 0.06, 0.3), 0.0, true, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := pos + Vector3(sx * 0.13, 0, sz * 0.13)
			limb(c + Vector3(0, -0.25, 0), c + Vector3(0, 0.25, 0), 0.015, 0.015, 3)
	box(pos + Vector3(0, -0.19, 0), Vector3(0.18, 0.06, 0.18), 0.0, true, false)   # the bowl
	return pos + Vector3(0, -0.22, 0)

## Iron valve wheel (sluices, gates, winches): rim, `spokes` spokes with handles and a hub,
## solid all round. Stands in the XY plane facing +Z (turn it with `rot_y`). No collider.
func valve_wheel(center: Vector3, radius := 0.7, spokes := 6, thick := 0.05, rot_y := 0.0) -> PS1Gothic:
	var b := Basis(Vector3.UP, rot_y)
	var n := 12
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		limb(center + b * Vector3(cos(a0), sin(a0), 0) * radius, center + b * Vector3(cos(a1), sin(a1), 0) * radius, thick, thick, 5)
	for i in spokes:
		var d := b * Vector3(cos(TAU * i / spokes), sin(TAU * i / spokes), 0)
		limb(center + d * radius * 0.12, center + d * radius * 0.97, thick * 0.7, thick * 0.6, 4)
		limb(center + d * radius, center + d * radius * 1.18, thick * 0.6, thick * 0.75, 4)
	limb(center + b * Vector3(0, 0, -thick * 4.0), center + b * Vector3(0, 0, thick * 2.0), radius * 0.16, radius * 0.16, 8)
	return self

## Wall section with a pointed doorway through it (XY plane, facing +Z, centered on
## `center_bottom`): `wall_w` x `wall_h` x `depth`, opening `span` wide whose jambs rise
## `spring` before the arch. Collision leaves the doorway walkable.
func portal(center_bottom: Vector3, wall_w: float, wall_h: float, span: float, spring: float, depth := 1.0, segments := 6) -> PS1Gothic:
	var o := center_bottom
	var pts := arch_outline(span, spring, segments)
	var hw := wall_w * 0.5; var hs := span * 0.5
	var zf := depth * 0.5; var zb := -depth * 0.5
	var v := func(x: float, y: float, z: float) -> Vector3: return o + Vector3(x, y, z)
	# front and back: side panels + strips above the arch
	quad(v.call(-hw, 0, zf), v.call(-hs, 0, zf), v.call(-hs, wall_h, zf), v.call(-hw, wall_h, zf))
	quad(v.call(hs, 0, zf), v.call(hw, 0, zf), v.call(hw, wall_h, zf), v.call(hs, wall_h, zf))
	quad(v.call(-hs, 0, zb), v.call(-hw, 0, zb), v.call(-hw, wall_h, zb), v.call(-hs, wall_h, zb))
	quad(v.call(hw, 0, zb), v.call(hs, 0, zb), v.call(hs, wall_h, zb), v.call(hw, wall_h, zb))
	for i in range(1, pts.size() - 2):
		var a := pts[i]; var b := pts[i + 1]
		quad(v.call(a.x, a.y, zf), v.call(b.x, b.y, zf), v.call(b.x, wall_h, zf), v.call(a.x, wall_h, zf), false)
		quad(v.call(b.x, b.y, zb), v.call(a.x, a.y, zb), v.call(a.x, wall_h, zb), v.call(b.x, wall_h, zb), false)
	# reveal (inside of the opening)
	for i in pts.size() - 1:
		var a := pts[i]; var b := pts[i + 1]
		quad(v.call(a.x, a.y, zf), v.call(a.x, a.y, zb), v.call(b.x, b.y, zb), v.call(b.x, b.y, zf), i == 0 or i == pts.size() - 2)
	# ends and top
	quad(v.call(-hw, 0, zb), v.call(-hw, 0, zf), v.call(-hw, wall_h, zf), v.call(-hw, wall_h, zb))
	quad(v.call(hw, 0, zf), v.call(hw, 0, zb), v.call(hw, wall_h, zb), v.call(hw, wall_h, zf))
	quad(v.call(-hw, wall_h, zf), v.call(hw, wall_h, zf), v.call(hw, wall_h, zb), v.call(-hw, wall_h, zb))
	var apex := spring + span * 0.866
	var side_w := hw - hs
	for sx in [-1.0, 1.0]:
		var bs := BoxShape3D.new(); bs.size = Vector3(side_w, wall_h, depth)
		_shapes.append([xform * Transform3D(Basis(), o + Vector3(sx * (hs + side_w * 0.5), wall_h * 0.5, 0)), bs])
	var top_y := spring + (apex - spring) * 0.55
	var tb := BoxShape3D.new(); tb.size = Vector3(span, wall_h - top_y, depth)
	_shapes.append([xform * Transform3D(Basis(), o + Vector3(0, (wall_h + top_y) * 0.5, 0)), tb])
	return self

## Iron/stone brazier: stand and a flared bowl. The fire (sprite + light) is up to you; its
## center is `base + (0, height + 0.1, 0)`.
func brazier(base: Vector3, height := 1.0, radius := 0.45) -> PS1Gothic:
	prism(base, radius * 0.6, 0.15, 6, true, false)
	prism(base + Vector3.UP * 0.15, radius * 0.2, height - 0.4, 6, false, false)
	var b0 := base + Vector3.UP * (height - 0.25)
	var b1 := base + Vector3.UP * height
	var r0 := _ring(radius * 0.35, 8); var r1 := _ring(radius, 8)
	for i in 8:
		var j := (i + 1) % 8
		quad(b0 + r0[j], b0 + r0[i], b1 + r1[i], b1 + r1[j], false)   # outside
		quad(b0 + r0[i], b0 + r0[j], b1 + r1[j], b1 + r1[i], false)   # inside
	var cs := CylinderShape3D.new(); cs.radius = radius * 0.6; cs.height = height
	_shapes.append([xform * Transform3D(Basis(), base + Vector3.UP * height * 0.5), cs])
	return self

## Irregular rock / rubble chunk (jittered octahedron-ish blob), deterministic per seed.
func rock(center: Vector3, size: Vector3, seed_ := 1, collide := false) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var ring := 6
	var pts := []
	for i in ring:
		var a := TAU * i / ring + rng.randf_range(-0.3, 0.3)
		pts.append(center + Vector3(cos(a) * size.x * 0.5 * rng.randf_range(0.7, 1.0),
			rng.randf_range(-0.15, 0.15) * size.y, sin(a) * size.z * 0.5 * rng.randf_range(0.7, 1.0)))
	var top := center + Vector3(rng.randf_range(-0.15, 0.15) * size.x, size.y * 0.5, rng.randf_range(-0.15, 0.15) * size.z)
	var bot := center + Vector3(0, -size.y * 0.45, 0)
	for i in ring:
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % ring]
		tri_away(center, top, a, b)
		tri_away(center, bot, b, a)
	if collide:
		var bs := BoxShape3D.new(); bs.size = size * 0.8
		_shapes.append([xform * Transform3D(Basis(), center), bs])
	return self

## Sewer tunnel along -Z from `start` (walkway level): a sunken channel (`channel_w` wide,
## `channel_d` deep) between two walkways, side walls and a barrel vault. `bridges` are
## distances from the start where a stone slab crosses the channel; elsewhere an invisible
## railing keeps characters from dropping into it (no jump needed to get out). Put water on
## top of the channel floor (e.g. a PS1Water at start.y - channel_d + 0.35).
func sewer(start: Vector3, length: float, width := 8.0, height := 4.5, channel_w := 1.8, channel_d := 1.0,
		bridges := PackedFloat32Array(), rail_height := 1.4, vault_segments := 6, end_grates := true,
		grate_surface := "", floor_surface := "", vault_surface := "") -> PS1Gothic:
	if grate_surface == "":
		grate_surface = _cur
	var wall_surface := _cur
	if floor_surface == "":
		floor_surface = _cur
	if vault_surface == "":
		vault_surface = _cur
	surface(floor_surface)
	var hw := width * 0.5
	var hc := channel_w * 0.5
	var z0 := start.z
	var z1 := start.z - length
	var zc := (z0 + z1) * 0.5
	var y := start.y
	var x := start.x
	for sx in [-1.0, 1.0]:
		box(Vector3(x + sx * (hc + (hw - hc) * 0.5), y - 0.25, zc), Vector3(hw - hc, 0.5, length), 0.0, false)
		# stone curb along the channel
		box(Vector3(x + sx * (hc + 0.15), y + 0.1, zc), Vector3(0.3, 0.2, length), 0.0, false, false)
	box(Vector3(x, y - channel_d - 0.25, zc), Vector3(channel_w, 0.5, length), 0.0, false)
	for sx in [-1.0, 1.0]:
		quad_toward(Vector3(x, y - channel_d * 0.5, zc), Vector3(x + sx * hc, y - channel_d, z0), Vector3(x + sx * hc, y - channel_d, z1),
			Vector3(x + sx * hc, y, z1), Vector3(x + sx * hc, y, z0), true)
	# bridges + railings between them
	var cuts := [0.0]
	for bz in bridges:
		box(Vector3(x, y - 0.15, z0 - bz), Vector3(channel_w + 0.6, 0.3, 1.8), 0.0, true)
		cuts.append(bz - 1.0)
		cuts.append(bz + 1.0)
		# low stone curbs on both sides of the bridge + invisible railing over the water, so
		# crossing at an angle can't drop you in
		for sz in [-1.0, 1.0]:
			var ez: float = z0 - bz + sz * 0.8
			box(Vector3(x, y + 0.15, ez), Vector3(channel_w + 0.2, 0.3, 0.2), 0.0, true, false)
			var rs := BoxShape3D.new(); rs.size = Vector3(channel_w + 0.4, rail_height, 0.25)
			_shapes.append([xform * Transform3D(Basis(), Vector3(x, y + rail_height * 0.5, ez + sz * 0.12)), rs])
	cuts.append(length)
	for k in range(0, cuts.size(), 2):
		var a: float = cuts[k]
		var b: float = cuts[k + 1]
		if b - a < 0.2:
			continue
		for sx in [-1.0, 1.0]:
			var bs := BoxShape3D.new(); bs.size = Vector3(0.2, rail_height, b - a)
			_shapes.append([xform * Transform3D(Basis(), Vector3(x + sx * (hc + 0.1), y + rail_height * 0.5, z0 - (a + b) * 0.5)), bs])
	# both ends: an iron grate across the channel (the water runs under it) closes the trench,
	# so nobody walks in from the rooms the tunnel connects
	if end_grates:
		for zz in [z0 - 0.15, z1 + 0.15]:
			var gs := BoxShape3D.new(); gs.size = Vector3(channel_w + 0.4, rail_height + channel_d, 0.3)
			_shapes.append([xform * Transform3D(Basis(), Vector3(x, y - channel_d + (rail_height + channel_d) * 0.5, zz)), gs])
			var old := _cur
			surface(grate_surface)
			box(Vector3(x, y + 0.45, zz), Vector3(channel_w + 0.3, 0.12, 0.12), 0.0, true, false)
			for k in 7:
				var bx := x - channel_w * 0.5 + channel_w * (k + 0.5) / 7.0
				box(Vector3(bx, y - channel_d * 0.5 + 0.2, zz), Vector3(0.07, channel_d + 0.5, 0.07), 0.0, true, false)
			surface(old)
	var spring := height - hw * 0.6
	surface(wall_surface)
	for sx in [-1.0, 1.0]:
		box(Vector3(x + sx * (hw + 0.3), y + spring * 0.5, zc), Vector3(0.6, spring, length))
	surface(vault_surface)
	var prev := Vector3(x - hw, y + spring, 0)
	for i in range(1, vault_segments + 1):
		var a := PI - PI * i / vault_segments
		var p := Vector3(x + cos(a) * hw, y + spring + sin(a) * hw * 0.6, 0)
		quad_toward(Vector3(x, y + spring - 1.0, zc), Vector3(prev.x, prev.y, z0), Vector3(p.x, p.y, z0), Vector3(p.x, p.y, z1), Vector3(prev.x, prev.y, z1), true)
		prev = p
	surface(wall_surface)
	return self

## Closed room seen from inside: floor, flat ceiling and walls (0.6 m thick) with door gaps.
## `center` is the floor center; `size` = (width x, height, depth z). `doors` items are
## Vector3(side, offset, width): side 0 = north (-Z), 1 = east, 2 = south, 3 = west; offset
## along the wall from its middle. Doors are `door_h` tall (lintel above).
## `floor_surface` / `ceiling_surface` give the floor and ceiling their own materials.
func room(center: Vector3, size: Vector3, doors: Array = [], door_h := 4.5, ceiling := true,
		floor_surface := "", ceiling_surface := "") -> PS1Gothic:
	var w := size.x; var h := size.y; var d := size.z
	var wall_surface := _cur
	surface(floor_surface if floor_surface != "" else wall_surface)
	box(center + Vector3(0, -0.25, 0), Vector3(w, 0.5, d), 0.0, false)
	if ceiling:
		surface(ceiling_surface if ceiling_surface != "" else wall_surface)
		box(center + Vector3(0, h + 0.25, 0), Vector3(w, 0.5, d), 0.0, true)
	surface(wall_surface)
	for side in 4:
		var along_x := side % 2 == 0
		var length := w if along_x else d
		var wall_c: Vector3
		match side:
			0: wall_c = center + Vector3(0, 0, -d * 0.5 - 0.3)
			1: wall_c = center + Vector3(w * 0.5 + 0.3, 0, 0)
			2: wall_c = center + Vector3(0, 0, d * 0.5 + 0.3)
			3: wall_c = center + Vector3(-w * 0.5 - 0.3, 0, 0)
		var gaps := []
		for dr in doors:
			if int(dr.x) == side:
				gaps.append([dr.y - dr.z * 0.5, dr.y + dr.z * 0.5])
		gaps.sort_custom(func(a, b): return a[0] < b[0])
		var t := -length * 0.5 - (0.6 if along_x else 0.0)
		var end := length * 0.5 + (0.6 if along_x else 0.0)
		var spans := []
		for g in gaps:
			spans.append([t, g[0]])
			t = g[1]
			# lintel over the door
			var mid: float = (g[0] + g[1]) * 0.5
			var lw: float = g[1] - g[0]
			var lc := wall_c + (Vector3(mid, door_h + (h - door_h) * 0.5, 0) if along_x else Vector3(0, door_h + (h - door_h) * 0.5, mid))
			if h - door_h > 0.05:
				box(lc, Vector3(lw, h - door_h, 0.6) if along_x else Vector3(0.6, h - door_h, lw))
			# threshold: floor under the doorway (the wall is outside the room's floor), or two
			# rooms joined at a door leave a gap you fall into
			var tc := wall_c + (Vector3(mid, -0.25, 0) if along_x else Vector3(0, -0.25, mid))
			box(tc, Vector3(lw, 0.5, 0.62) if along_x else Vector3(0.62, 0.5, lw), 0.0, false)
		spans.append([t, end])
		for sp in spans:
			var a: float = sp[0]
			var b: float = sp[1]
			if b - a < 0.05:
				continue
			var m := (a + b) * 0.5
			var c := wall_c + (Vector3(m, h * 0.5, 0) if along_x else Vector3(0, h * 0.5, m))
			box(c, Vector3(b - a, h, 0.6) if along_x else Vector3(0.6, h, b - a))
	return self

## Ruined tower stump: like tower() but the top is broken into uneven chunks.
func ruined_tower(base: Vector3, radius: float, height: float, seed_ := 1, sides := 8) -> PS1Gothic:
	prism(base, radius, height, sides, true)
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	var pts := _ring(radius - 0.15, sides)
	for i in sides:
		if rng.randf() < 0.35:
			continue
		var a: Vector3 = pts[i]; var b: Vector3 = pts[(i + 1) % sides]
		var h := rng.randf_range(0.4, 2.2)
		box(base + Vector3.UP * (height + h * 0.5) + (a + b) * 0.5, Vector3(a.distance_to(b) * 0.9, h, 0.5),
			-atan2(b.z - a.z, b.x - a.x), false, false)
	return self

## Surface of revolution around the vertical axis through `base`: `profile` points are
## (radius, height), bottom to top; faces outward (double_sided adds the inside, for bells,
## cups and domes seen from below).
func lathe(base: Vector3, profile: PackedVector2Array, sides := 8, double_sided := false) -> PS1Gothic:
	for k in profile.size() - 1:
		var p0 := profile[k]; var p1 := profile[k + 1]
		for i in sides:
			var a0 := TAU * i / sides; var a1 := TAU * (i + 1) / sides
			var q := [base + Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x), base + Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x),
				base + Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x), base + Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)]
			var axis := base + Vector3(0, (p0.y + p1.y) * 0.5, 0)
			if (q[0] - q[3]).length() < 0.0001 and (q[1] - q[2]).length() < 0.0001:
				continue
			quad_away(axis, q[0], q[1], q[2], q[3])
			if double_sided:
				quad_toward(axis, q[0], q[1], q[2], q[3])
	return self

## Church bell hanging from `top` (the crown), mouth down: flared bronze shell (open, seen from
## below too), crown loop and a clapper inside. ~`height` tall, mouth `radius`.
func bell(top: Vector3, radius := 0.6, height := 1.1, sides := 10) -> PS1Gothic:
	var r := radius; var h := height
	var prof := PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.9, h * 0.1), Vector2(r * 0.66, h * 0.35),
		Vector2(r * 0.58, h * 0.7), Vector2(r * 0.5, h * 0.9), Vector2(r * 0.28, h), Vector2(0.0, h * 1.02)])
	var base := top - Vector3(0, h, 0)
	lathe(base, prof, sides, true)
	# lip ring
	lathe(base, PackedVector2Array([Vector2(r * 1.04, -0.03), Vector2(r * 1.04, h * 0.05), Vector2(r * 0.92, h * 0.1)]), sides)
	# crown (yoke) and clapper
	box(top + Vector3(0, 0.08, 0), Vector3(r * 0.5, 0.16, 0.12), 0.0, true, false)
	limb(top - Vector3(0, h * 0.1, 0), base + Vector3(0, h * 0.05, 0), 0.035, 0.03, 4)
	spindle(base + Vector3(0, h * 0.05, 0), r * 0.32, r * 0.14, r * 0.17, r * 0.12, 6, 1.0, 0.1)
	return self

## Belfry: four corner piers on a plinth with a pyramid roof; the bell hangs from a beam in the
## middle (`hang` = where; put a bell() there, or a separate node to swing it). Footprint `size`.
func belfry(base: Vector3, size := 3.2, height := 4.2, rot_y := 0.0) -> Vector3:
	var b := Basis(Vector3.UP, rot_y)
	var h := size * 0.5 - 0.25
	box(base + Vector3(0, 0.15, 0), Vector3(size, 0.3, size), rot_y)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(base + b * Vector3(sx * h, 0.3 + (height - 0.3) * 0.5, sz * h), Vector3(0.45, height - 0.3, 0.45), rot_y)
	box(base + Vector3(0, height + 0.2, 0), Vector3(size + 0.3, 0.4, size + 0.3), rot_y, true, false)
	box(base + b * Vector3(0, height - 0.15, 0), Vector3(size - 0.4, 0.22, 0.25), rot_y, true, false)   # beam
	spire(base + Vector3(0, height + 0.4, 0), (size + 0.4) * 0.72, size * 0.9, 4, PI / 4.0 + rot_y)
	return base + Vector3(0, height - 0.26, 0)

## Wall walk (adarve) on top of a curtain wall: walkway `width` wide running from `start`
## along -Z (turn it with `xform`), `length` long, walking surface at start.y. The wall body
## drops `drop` meters below. Parapets on both sides (`parapet` tall, blocks the player: no
## falling off) with merlons on the OUTER side (+X when `outer_right`, else -X). `gaps` =
## [Vector3(side, z_from, z_to)] openings in a parapet (side -1 = -X, 1 = +X), z measured
## from start along the walk (0..length), for stairs, balconies and doors.
func rampart(start: Vector3, length: float, width := 4.0, drop := 8.0, parapet := 1.1, outer_right := true, gaps: Array = [],
		broken := 0.0, seed_ := 1) -> PS1Gothic:
	var hw := width * 0.5
	var z0 := start.z; var z1 := start.z - length
	var zc := (z0 + z1) * 0.5
	# walkway slab and the wall body under it
	box(Vector3(start.x, start.y - 0.25, zc), Vector3(width + 1.2, 0.5, length))
	box(Vector3(start.x, start.y - 0.5 - (drop - 0.5) * 0.5, zc), Vector3(width + 1.2, drop - 0.5, length))   # solid: the yard below walks along it
	for side in [-1.0, 1.0]:
		var x: float = start.x + side * (hw + 0.3)
		var cuts := []
		for g in gaps:
			if signf(float(g.x)) == side:
				cuts.append([g.y, g.z])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		var t := 0.0
		var spans := []
		for c in cuts:
			spans.append([t, c[0]]); t = c[1]
		spans.append([t, length])
		for sp in spans:
			var a: float = sp[0]; var b2: float = sp[1]
			if b2 - a < 0.1:
				continue
			var m := start.z - (a + b2) * 0.5
			box(Vector3(x, start.y + parapet * 0.5, m), Vector3(0.6, parapet, b2 - a))
			var outer: bool = (side > 0.0) == outer_right
			if outer:
				var xf_old := xform
				crenels(Vector3(x, start.y + parapet, m), b2 - a, 0.75, 0.5, 0.75, 0.6, PI / 2.0, broken, seed_ + int(a * 3.0))
				xform = xf_old
	return self

# ------------------------------------------------------------------ props

## Heater shield (flat-topped, pointed bottom), facing +Z, centered on `center`, slightly bowed.
## Surfaces: "wood" (the face and back), "rim" (iron edge), "boss" (central emblem) — give them
## materials in build(). Size in meters.
func heater_shield(center: Vector3, width := 0.56, height := 0.72, bow := 0.06, segments := 7) -> PS1Gothic:
	var hw := width * 0.5
	var outline := PackedVector2Array([Vector2(-hw, height * 0.42), Vector2(hw, height * 0.42)])
	for i in range(1, segments + 1):   # right side curving down to the point
		var u := float(i) / segments
		outline.append(Vector2(hw * cos(u * PI * 0.5) * (1.0 - 0.1 * u), height * 0.42 - u * height))
	for i in range(segments - 1, 0, -1):
		var u := float(i) / segments
		outline.append(Vector2(-hw * cos(u * PI * 0.5) * (1.0 - 0.1 * u), height * 0.42 - u * height))
	var z_of := func(p: Vector2) -> float: return bow * (1.0 - (p.x / hw) * (p.x / hw))
	var c := center + Vector3(0, 0, bow)
	var old := _cur
	surface("wood")
	for i in outline.size():
		var a := outline[i]; var b := outline[(i + 1) % outline.size()]
		var A3 := center + Vector3(a.x, a.y, z_of.call(a)); var B3 := center + Vector3(b.x, b.y, z_of.call(b))
		tri_away(c - Vector3(0, 0, 1.0), c, A3, B3)                                   # face (+Z)
		tri_away(c + Vector3(0, 0, 1.0), c - Vector3(0, 0, 0.03), A3 - Vector3(0, 0, 0.03), B3 - Vector3(0, 0, 0.03))   # back
	surface("rim")
	for i in outline.size():
		var a := outline[i]; var b := outline[(i + 1) % outline.size()]
		limb(center + Vector3(a.x, a.y, z_of.call(a) - 0.012), center + Vector3(b.x, b.y, z_of.call(b) - 0.012), 0.022, 0.022, 4)
	surface("boss")
	var e := center + Vector3(0, height * 0.05, bow + 0.012)
	for i in 8:   # a round boss with a cross on it
		var a0 := TAU * i / 8.0; var a1 := TAU * (i + 1) / 8.0
		tri_away(e - Vector3(0, 0, 1.0), e + Vector3(0, 0, 0.03), e + Vector3(cos(a0), sin(a0), 0) * width * 0.14, e + Vector3(cos(a1), sin(a1), 0) * width * 0.14)
	box(e + Vector3(0, 0, 0.01), Vector3(width * 0.08, height * 0.62, 0.02), 0.0, true, false)
	box(e + Vector3(0, height * 0.12, 0.01), Vector3(width * 0.7, width * 0.08, 0.02), 0.0, true, false)
	_cur = old
	return self

## A collapsed wall: stone piers of uneven height along X (rot_y turns it), jagged on top,
## with fallen blocks at its foot. `min_h`..`height` = how ragged; each run collides.
func broken_wall(base: Vector3, length: float, height: float, thickness := 0.8, rot_y := 0.0, seed_ := 1,
		min_h := 0.3, rubble := true) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y), base)
	var n := maxi(int(round(length / 0.9)), 1)
	var w := length / n
	var h := lerpf(min_h, height, rng.randf())
	for i in n:
		h = clampf(h + rng.randf_range(-0.35, 0.35) * height, min_h, height)
		var x := -length * 0.5 + w * (i + 0.5)
		box(Vector3(x, h * 0.5, 0), Vector3(w + 0.01, h, thickness))
		if rng.randf() < 0.6 and h > 0.6:   # a loose block left on top
			box(Vector3(x + rng.randf_range(-0.15, 0.15), h + 0.13, 0), Vector3(w * 0.55, 0.26, thickness * 0.8),
				rng.randf_range(-0.2, 0.2), true, false)
		if rubble and rng.randf() < 0.55:
			var s := rng.randf_range(0.22, 0.55)
			rock(Vector3(x, s * 0.25, (thickness * 0.5 + s * 0.4) * (1.0 if rng.randf() < 0.5 else -1.0)),
				Vector3(s, s * 0.7, s), seed_ * 31 + i)
	xform = old
	return self

## A free-standing gothic arch of a ruined cloister or nave: two piers `spring` tall, `span`
## apart (inner), with the pointed moulding over them. `keep` = how much of the arch survived:
## 1 = whole, 0.5 = only the left half, 0 = two bare piers. `top` > 0 adds wall over the arch,
## broken along its upper edge. Only the piers collide.
func ruin_arch(base: Vector3, span := 3.0, spring := 3.0, pier := 0.8, rot_y := 0.0, keep := 1.0, top := 0.0,
		seed_ := 1, segments := 6) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y), base)
	for s: float in [-1.0, 1.0]:
		var x := s * (span + pier) * 0.5
		box(Vector3(x, 0.2, 0), Vector3(pier * 1.35, 0.4, pier * 1.35))
		var h := spring if (keep > 0.0 or s < 0) else spring * rng.randf_range(0.6, 0.85)
		box(Vector3(x, h * 0.5, 0), Vector3(pier, h, pier))
		box(Vector3(x, h - 0.1, 0), Vector3(pier * 1.3, 0.24, pier * 1.3), 0.0, true, false)   # impost
		# a slim shaft on each face, the gothic cluster
		for z: float in [-1.0, 1.0]:
			box(Vector3(x, h * 0.5, z * pier * 0.56), Vector3(pier * 0.28, h - 0.3, pier * 0.14), 0.0, false, false)
	var inner := arch_outline(span, spring, segments)
	var outer := arch_outline(span + pier * 1.5, spring, segments)
	var n := inner.size() - 1
	var z0 := pier * 0.42
	var limit := int(round(clampf(keep, 0.0, 1.0) * n))
	for i in range(1, n - 1):
		if i > limit:
			break
		var i0 := inner[i]; var i1 := inner[i + 1]; var o0 := outer[i]; var o1 := outer[i + 1]
		var f := func(p: Vector2, z: float) -> Vector3: return Vector3(p.x, p.y, z)
		quad(f.call(i0, z0), f.call(i1, z0), f.call(o1, z0), f.call(o0, z0), false)
		quad(f.call(i0, -z0), f.call(o0, -z0), f.call(o1, -z0), f.call(i1, -z0), false)
		quad(f.call(i0, z0), f.call(i0, -z0), f.call(i1, -z0), f.call(i1, z0), false)
		quad(f.call(o1, z0), f.call(o1, -z0), f.call(o0, -z0), f.call(o0, z0), false)
		if i == limit or i == n - 2:
			quad(f.call(i1, z0), f.call(i1, -z0), f.call(o1, -z0), f.call(o1, z0), false)
	if top > 0.0:
		var apex := spring + (span + pier * 1.5) * 0.866
		var total := span + pier * 2.0
		var m := maxi(int(total / 0.6), 3)
		for i in m:
			var x0 := -total * 0.5 + total * i / m
			var x := x0 + total / m * 0.5
			if x > lerpf(-total * 0.5, total * 0.5, clampf(keep, 0.0, 1.0)):
				continue
			# the wall starts on the back of the arch at this x
			var y0 := spring
			for k in range(1, outer.size() - 2):
				var a := outer[k]; var b := outer[k + 1]
				if x >= minf(a.x, b.x) and x <= maxf(a.x, b.x) and absf(b.x - a.x) > 0.001:
					y0 = lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)) - 0.05
			var y1 := apex + top * rng.randf_range(0.25, 1.0)
			box(Vector3(x, (y0 + y1) * 0.5, 0), Vector3(total / m + 0.01, y1 - y0, pier * 0.7), 0.0, true, false)
	xform = old
	return self

## A thick, twisted dead tree (a silhouette piece for the edge of a view): bent trunk, a few
## crooked boughs ending in claws. Use a dark bark material. The trunk collides.
func gnarled_tree(base: Vector3, height := 6.0, seed_ := 1, rot_y := 0.0) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y), base)
	var r := height * 0.075
	var p0 := Vector3.ZERO
	var p1 := Vector3(rng.randf_range(0.0, 0.06) * height, height * 0.3, 0)
	var p2 := Vector3(-rng.randf_range(0.02, 0.08) * height, height * 0.55, rng.randf_range(-0.04, 0.04) * height)
	var p3 := Vector3(rng.randf_range(0.0, 0.05) * height, height * 0.78, 0)
	limb(p0, p1, r * 1.25, r * 0.85, 6)
	limb(p1, p2, r * 0.85, r * 0.62, 6)
	limb(p2, p3, r * 0.62, r * 0.36, 5)
	for i in 4:   # roots
		var a := TAU * (i + rng.randf_range(-0.2, 0.2)) / 4.0
		limb(Vector3(0, height * 0.07, 0), Vector3(cos(a) * r * 3.2, 0.02, sin(a) * r * 3.2), r * 0.6, r * 0.12, 4)
	for b: Array in [[p1, -1.0, 0.36, 0.55], [p2, 1.0, 0.4, 0.6], [p3, -1.0, 0.3, 0.45], [p3, 1.0, 0.22, 0.35], [p2, -1.0, 0.24, 0.4]]:
		var at: Vector3 = b[0]
		var s: float = b[1]
		var out: float = float(b[2]) * height
		var br: float = r * float(b[3])
		var elbow := at + Vector3(s * out * 0.55, out * rng.randf_range(0.15, 0.45), rng.randf_range(-0.2, 0.2) * out)
		var tip := elbow + Vector3(s * out * rng.randf_range(0.35, 0.6), out * rng.randf_range(-0.05, 0.55), rng.randf_range(-0.2, 0.2) * out)
		limb(at, elbow, br, br * 0.62, 4)
		limb(elbow, tip, br * 0.62, br * 0.14, 4)
		for k in 2:   # claws
			var m := elbow.lerp(tip, 0.3 + 0.4 * k)
			limb(m, m + Vector3(s * out * rng.randf_range(0.05, 0.25), out * rng.randf_range(0.12, 0.34) * (1.0 if k == 0 else -0.5), rng.randf_range(-0.1, 0.1) * out), br * 0.3, br * 0.05, 3)
	_solid(Vector3(0, height * 0.22, 0), Vector3(r * 2.0, height * 0.44, r * 2.0))
	xform = old
	return self

## Gothic pier: plinth, octagonal shaft, capital. `broken` > 0 cuts it at that fraction with a
## slanted break (ruins).
func column(base: Vector3, radius: float, height: float, broken := 0.0) -> PS1Gothic:
	box(base + Vector3.UP * 0.25, Vector3(radius * 2.6, 0.5, radius * 2.6))
	var h := height if broken <= 0.0 else height * broken
	prism(base + Vector3.UP * 0.5, radius, h - 0.5, 8, broken > 0.0, true)
	if broken <= 0.0:
		box(base + Vector3.UP * (height + 0.2), Vector3(radius * 2.8, 0.4, radius * 2.8), 0.0, true, false)
	else:
		# jagged stub on top of the break
		var t := base + Vector3.UP * h
		tri(t + Vector3(-radius, 0, 0), t + Vector3(0, radius * 1.2, radius * 0.3), t + Vector3(radius, 0, 0))
		tri(t + Vector3(radius, 0, 0), t + Vector3(0, radius * 1.2, radius * 0.3), t + Vector3(-radius, 0, 0))
	return self

## Rounded-top tombstone, slightly tilted by `lean` (radians) toward +Z.
func tombstone(base: Vector3, width := 0.6, height := 0.9, rot_y := 0.0, lean := 0.0) -> PS1Gothic:
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, lean), base)
	box(Vector3(0, height * 0.4, 0), Vector3(width, height * 0.8, 0.16), 0.0, false, false)
	_solid(Vector3(0, height * 0.5, 0), Vector3(width, height, 0.3))
	var pts := 5
	for i in pts:
		var a0 := PI * i / pts
		var a1 := PI * (i + 1) / pts
		var r := width * 0.5
		var c := Vector3(0, height * 0.8, 0)
		var p0 := c + Vector3(cos(a0) * r, sin(a0) * r * 0.5, 0)
		var p1 := c + Vector3(cos(a1) * r, sin(a1) * r * 0.5, 0)
		var f := Vector3(0, 0, 0.08)
		tri(c + f, p0 + f, p1 + f)
		tri(c - f, p1 - f, p0 - f)
		quad(p1 + f, p0 + f, p0 - f, p1 - f, false)
	xform = old
	return self

## Stone or wooden grave cross.
func cross(base: Vector3, height := 1.3, rot_y := 0.0, lean := 0.0, thick := 0.14, edge := "") -> PS1Gothic:
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, lean), base)
	box(Vector3(0, height * 0.5, 0), Vector3(thick, height, thick), 0.0, false, false)
	box(Vector3(0, height * 0.72, 0), Vector3(height * 0.55, thick, thick), 0.0, true, false)
	_solid(Vector3(0, height * 0.5, 0), Vector3(maxf(thick, 0.3), height, maxf(thick, 0.3)))
	if edge != "":   # moonlit top and one side, painted by geometry (give `edge` an unlit pale material)
		var stone := _cur
		_cur = edge
		var e := thick * 0.34
		var h := height * 0.55
		var front := thick * 0.5 + 0.006
		for z: float in [-front, front]:
			box(Vector3(0, height - e * 0.5, z), Vector3(thick, e, 0.004), 0.0, false, false)
			box(Vector3(thick * 0.5 - e * 0.5, height * 0.5, z), Vector3(e, height, 0.004), 0.0, false, false)
			box(Vector3(0, height * 0.72 + thick * 0.5 - e * 0.5, z), Vector3(h, e, 0.004), 0.0, false, false)
		_cur = stone
	xform = old
	return self

## A sword stuck in the ground (fallen warrior's grave): blade, guard, grip, pommel.
func grave_sword(base: Vector3, rot_y := 0.0, lean := 0.0, length := 1.1) -> PS1Gothic:
	var old := xform
	xform = xform * Transform3D(Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, lean), base)
	box(Vector3(0, length * 0.35, 0), Vector3(0.08, length * 0.7, 0.025), 0.0, false, false)
	box(Vector3(0, length * 0.72, 0), Vector3(0.36, 0.05, 0.06), 0.0, true, false)
	box(Vector3(0, length * 0.84, 0), Vector3(0.045, length * 0.2, 0.045), 0.0, false, false)
	box(Vector3(0, length * 0.96, 0), Vector3(0.08, 0.06, 0.08), 0.0, true, false)
	_solid(Vector3(0, length * 0.5, 0), Vector3(0.36, length, 0.3))
	xform = old
	return self

## Collision box (in the current `xform`) for props whose visible parts don't collide.
## `props_collide = false` turns it off for every prop (tombstones, crosses, grave swords).
var props_collide := true

func _solid_rot(center: Vector3, size: Vector3, rot_y: float) -> void:
	var bs := BoxShape3D.new(); bs.size = size
	_shapes.append([xform * Transform3D(Basis(Vector3.UP, rot_y), center), bs])

## Start angle that makes step `index` of a spiral_stair point toward `dir` (XZ).
static func spiral_start_for(index: int, dir: Vector3, per_turn := 16) -> float:
	return atan2(-dir.x, -dir.z) - TAU * index / per_turn

func _solid(center: Vector3, size: Vector3) -> void:
	if not props_collide:
		return
	var bs := BoxShape3D.new(); bs.size = size
	_shapes.append([xform * Transform3D(Basis(), center), bs])

## Leafless, gnarled tree: tapered trunk and branches that split `depth` times. Deterministic
## per seed. Use a bark material.
func dead_tree(base: Vector3, height := 5.0, seed_ := 1, depth := 3) -> PS1Gothic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	_branch(base, Vector3(rng.randf_range(-0.15, 0.15), 1, rng.randf_range(-0.15, 0.15)).normalized(),
		height * 0.45, height * 0.035, depth, rng)
	var cs := CylinderShape3D.new(); cs.radius = height * 0.04; cs.height = height * 0.45
	_shapes.append([xform * Transform3D(Basis(), base + Vector3.UP * height * 0.22), cs])
	return self

func _branch(from: Vector3, dir: Vector3, length: float, radius: float, depth: int, rng: RandomNumberGenerator) -> void:
	var to := from + dir * length
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	var up := side.cross(dir).normalized()
	var r1 := radius * 0.62
	var s := 5
	for i in s:
		var a0 := TAU * i / s; var a1 := TAU * (i + 1) / s
		var o0 := side * cos(a0) + up * sin(a0); var o1 := side * cos(a1) + up * sin(a1)
		quad(from + o1 * radius, from + o0 * radius, to + o0 * r1, to + o1 * r1, false)
	if depth <= 0:
		return
	var n := 2 if depth > 1 else rng.randi_range(2, 3)
	for k in n:
		var bend := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.1, 0.6), rng.randf_range(-1, 1)).normalized()
		var nd := (dir + bend * rng.randf_range(0.6, 1.1)).normalized()
		_branch(to, nd, length * rng.randf_range(0.55, 0.75), r1, depth - 1, rng)

## Gothic pinnacle / monument: square base, open arcade of 4 thin columns, little spire.
func pinnacle(base: Vector3, width := 1.6, height := 4.0) -> PS1Gothic:
	var w := width
	box(base + Vector3.UP * 0.4, Vector3(w, 0.8, w))
	var ch := height * 0.45
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			prism(base + Vector3(sx * w * 0.36, 0.8, sz * w * 0.36), w * 0.08, ch, 6, false, false)
	box(base + Vector3.UP * (0.8 + ch + 0.15), Vector3(w * 1.05, 0.3, w * 1.05), 0.0, true, false)
	spire(base + Vector3.UP * (0.8 + ch + 0.3), w * 0.62, height - ch - 1.1, 4, PI / 4.0)
	return self

## A hanging iron chain from `a` to `b`: links of `link` m, every other one turned 90 degrees,
## sagging `sag` m in the middle. No collision. Surface: the current one (iron).
func chain(a: Vector3, b: Vector3, sag := 0.0, link := 0.2, thick := 0.035) -> PS1Gothic:
	var n := maxi(int(ceil((a.distance_to(b) + sag) / (link * 0.72))), 2)
	var at := func(t: float) -> Vector3: return a.lerp(b, t) + Vector3(0, -sag * 4.0 * t * (1.0 - t), 0)
	var old := xform
	for i in n:
		var p0: Vector3 = at.call(float(i) / n)
		var p1: Vector3 = at.call(float(i + 1) / n)
		var d := (p1 - p0).normalized()
		var side := d.cross(Vector3.FORWARD if absf(d.z) < 0.9 else Vector3.RIGHT).normalized()
		var basis := Basis(side, d, side.cross(d))
		if i % 2 == 1:
			basis = basis * Basis(Vector3.UP, PI / 2.0)
		xform = old * Transform3D(basis, (p0 + p1) * 0.5)
		# a flat link: two long sides and the two ends
		for s: float in [-1.0, 1.0]:
			box(Vector3(s * thick * 1.3, 0, 0), Vector3(thick, link, thick), 0.0, true, false)
			box(Vector3(0, s * (link - thick) * 0.5, 0), Vector3(thick * 3.6, thick, thick), 0.0, true, false)
	xform = old
	return self

## A weathered headstone whose names were scraped off: a slab with a round, pointed or broken
## head (`variant` 0..2) on a low plinth, facing +Z, leaning `lean` radians. The front plate
## goes on surface "epitaph" (give it PS1Textures.epitaph()); the stone on the current surface.
## Collides unless `props_collide` is false.
func headstone(base: Vector3, width := 0.62, height := 1.0, rot_y := 0.0, lean := 0.0, variant := 0) -> PS1Gothic:
	var old := xform
	var stone := _cur
	xform = old * Transform3D(Basis(Vector3.UP, rot_y), base)
	box(Vector3(0, 0.07, 0), Vector3(width * 1.3, 0.14, 0.34), 0.0, false, false)
	xform = xform * Transform3D(Basis(Vector3.FORWARD, lean), Vector3(0, 0.08, 0))
	var w := width * 0.5
	var t := 0.075
	var outline := PackedVector2Array([Vector2(-w, 0)])
	match variant % 3:
		0:   # round head
			for i in 7:
				var a := PI - PI * i / 6.0
				outline.append(Vector2(cos(a) * w, height - w + sin(a) * w))
		1:   # pointed
			outline.append_array(PackedVector2Array([Vector2(-w, height * 0.74), Vector2(-w * 0.55, height * 0.9), Vector2(0, height),
				Vector2(w * 0.55, height * 0.9), Vector2(w, height * 0.74)]))
		_:   # broken
			outline.append_array(PackedVector2Array([Vector2(-w, height * 0.66), Vector2(-w * 0.45, height * 0.88), Vector2(-w * 0.1, height * 0.64),
				Vector2(w * 0.35, height * 0.74), Vector2(w, height * 0.52)]))
	outline.append(Vector2(w, 0))
	var mid := Vector2(0, height * 0.35)
	for i in outline.size() - 1:
		var a := outline[i]
		var b := outline[i + 1]
		var inside := Vector3(mid.x, mid.y, 0)
		tri_away(inside + Vector3(0, 0, -1), Vector3(mid.x, mid.y, t), Vector3(a.x, a.y, t), Vector3(b.x, b.y, t))
		tri_away(inside + Vector3(0, 0, 1), Vector3(mid.x, mid.y, -t), Vector3(a.x, a.y, -t), Vector3(b.x, b.y, -t))
		quad_away(inside, Vector3(a.x, a.y, t), Vector3(b.x, b.y, t), Vector3(b.x, b.y, -t), Vector3(a.x, a.y, -t))
	_cur = "epitaph"
	var st := _tool()
	var top := height * (0.72 if variant % 3 != 2 else 0.54)
	var front := t + 0.006
	var n := (xform.basis * Vector3(0, 0, 1)).normalized()
	var corners := [[Vector3(-w * 0.82, top * 0.2, front), Vector2(0, 1)], [Vector3(-w * 0.82, top, front), Vector2(0, 0)],
		[Vector3(w * 0.82, top, front), Vector2(1, 0)], [Vector3(w * 0.82, top * 0.2, front), Vector2(1, 1)]]
	for i: int in [0, 1, 2, 0, 2, 3]:   # clockwise seen from the front
		st.set_normal(n)
		st.set_uv(corners[i][1])
		st.add_vertex(xform * (corners[i][0] as Vector3))
	_cur = stone
	if props_collide:
		_solid(Vector3(0, height * 0.5, 0), Vector3(width, height, 0.2))
	xform = old
	return self

# ------------------------------------------------------------------ output

## ArrayMesh with one surface per surface name used (order: sorted by name). Returns also the
## names in `surface_names`.
var surface_names: PackedStringArray = []

func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	surface_names = PackedStringArray()
	var names: Array = _st.keys()
	names.sort()
	for n in names:
		var st: SurfaceTool = _st[n]
		if smooth_angles.has(n):
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, smooth_normals(st.commit_to_arrays(), smooth_angles[n]))
		else:
			st.commit(m)
		m.surface_set_name(m.get_surface_count() - 1, n)
		surface_names.append(n)
	return m

## Averages the normals of vertices that share a position and whose faces meet below `angle`
## degrees (surface arrays of a triangle list). Sharper edges stay hard.
static func smooth_normals(arrays: Array, angle: float) -> Array:
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var at := {}
	for i in verts.size():
		var key := Vector3i((verts[i] * 1000.0).round())
		if not at.has(key):
			at[key] = []
		at[key].append(i)
	var out := norms.duplicate()
	var limit := cos(deg_to_rad(angle))
	for key in at:
		for i: int in at[key]:
			var sum := Vector3.ZERO
			for j: int in at[key]:
				if norms[i].dot(norms[j]) >= limit:
					sum += norms[j]
			out[i] = sum.normalized() if sum.length() > 0.001 else norms[i]
	arrays[Mesh.ARRAY_NORMAL] = out
	return arrays

## Node ready to add: MeshInstance3D with the materials per surface name (missing names fall
## back to the first material); with collide=true, a StaticBody3D with box/cylinder shapes.
func build(materials: Dictionary, collide := true) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	for i in surface_names.size():
		var mat = materials.get(surface_names[i], materials.values()[0] if materials.size() else null)
		mi.set_surface_override_material(i, mat)
	if not collide:
		return mi
	var body := StaticBody3D.new()
	body.add_child(mi)
	for s in _shapes:
		var cs := CollisionShape3D.new()
		cs.shape = s[1]
		cs.transform = s[0]
		body.add_child(cs)
	return body

# ---------------------------------------------------------------- interiors
# Halls, libraries and throne rooms. Furniture faces -Z at rot_y 0 (a chair's back is on +Z,
# a bookcase's books face -Z). Surfaces: the current one for the frame; bookcase() also uses
# "books" (give it PS1Textures.book_spines()), chandelier() and candelabrum() use "iron".

func _rp(base: Vector3, rot_y: float, p: Vector3) -> Vector3:
	return base + Basis(Vector3.UP, rot_y) * p

## Long table: top at `height`, four legs. The top collides as one box.
func table(base: Vector3, length := 6.0, width := 1.2, height := 0.8, rot_y := 0.0) -> PS1Gothic:
	box(_rp(base, rot_y, Vector3(0, height - 0.06, 0)), Vector3(width, 0.12, length), rot_y, true)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box(_rp(base, rot_y, Vector3(sx * (width * 0.5 - 0.12), (height - 0.12) * 0.5, sz * (length * 0.5 - 0.2))), Vector3(0.14, height - 0.12, 0.14), rot_y, false, false)
	_solid(base + Vector3(0, height * 0.5, 0), Vector3(width, height, length) if is_zero_approx(fmod(rot_y, PI)) else Vector3(length, height, width))
	return self

## Chair: seat at 0.48 m, a back `back` meters tall on its +Z side (sitter faces -Z).
func chair(base: Vector3, rot_y := 0.0, back := 0.7) -> PS1Gothic:
	box(_rp(base, rot_y, Vector3(0, 0.45, 0)), Vector3(0.5, 0.07, 0.5), rot_y, true, false)
	box(_rp(base, rot_y, Vector3(0, 0.48 + back * 0.5, 0.22)), Vector3(0.5, back, 0.07), rot_y, false, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			box(_rp(base, rot_y, Vector3(sx * 0.2, 0.21, sz * 0.2)), Vector3(0.06, 0.42, 0.06), rot_y, false, false)
	# one solid block for the whole chair (legs and back would be fiddly colliders)
	if props_collide:
		_solid_rot(_rp(base, rot_y, Vector3(0, (0.48 + back) * 0.5, 0.0)), Vector3(0.5, 0.48 + back, 0.5), rot_y)
	return self

## Throne on a two-step plinth: tall pointed back, broad armrests. The sitter faces -Z.
func throne(base: Vector3, rot_y := 0.0, scale_ := 1.0) -> PS1Gothic:
	var k := scale_
	box(_rp(base, rot_y, Vector3(0, 0.15 * k, 0.2 * k)), Vector3(3.2 * k, 0.3 * k, 2.6 * k), rot_y)
	box(_rp(base, rot_y, Vector3(0, 0.45 * k, 0.45 * k)), Vector3(2.4 * k, 0.3 * k, 1.8 * k), rot_y)
	var top := base + Vector3.UP * 0.6 * k
	box(_rp(top, rot_y, Vector3(0, 0.25 * k, 0.4 * k)), Vector3(1.2 * k, 0.5 * k, 1.0 * k), rot_y)          # seat block
	box(_rp(top, rot_y, Vector3(0, 1.6 * k, 0.85 * k)), Vector3(1.3 * k, 3.2 * k, 0.25 * k), rot_y)          # back
	for sx: float in [-1.0, 1.0]:
		box(_rp(top, rot_y, Vector3(sx * 0.7 * k, 0.55 * k, 0.4 * k)), Vector3(0.22 * k, 0.5 * k, 1.0 * k), rot_y, false, false)
		box(_rp(top, rot_y, Vector3(sx * 0.62 * k, 3.4 * k, 0.85 * k)), Vector3(0.12 * k, 0.6 * k, 0.12 * k), rot_y, false, false)
	# pointed crest over the back
	var c := _rp(top, rot_y, Vector3(0, 3.2 * k, 0.85 * k))
	var r := Basis(Vector3.UP, rot_y)
	var w := r * Vector3(0.65 * k, 0, 0); var d := r * Vector3(0, 0, 0.12 * k); var up := Vector3(0, 1.3 * k, 0)
	tri_away(c, c - w - d, c + w - d, c + up - d * 0.5)
	tri_away(c + d * 2.0, c - w + d, c + w + d, c + up + d * 0.5)
	return self

## Bookcase against a wall: frame in the current surface, rows of books ("books" surface) facing
## -Z. Returns to the previous surface. One collision box.
func bookcase(base: Vector3, width := 2.0, height := 3.0, depth := 0.45, rot_y := 0.0, shelf := 0.42) -> PS1Gothic:
	var frame := _cur
	var rows := int((height - 0.2) / shelf)
	box(_rp(base, rot_y, Vector3(0, height * 0.5, depth * 0.5 - 0.03)), Vector3(width, height, 0.06), rot_y, false, false)   # back
	for sx: float in [-1.0, 1.0]:
		box(_rp(base, rot_y, Vector3(sx * (width * 0.5 - 0.04), height * 0.5, 0)), Vector3(0.08, height, depth), rot_y, false, false)
	box(_rp(base, rot_y, Vector3(0, height - 0.04, 0)), Vector3(width + 0.1, 0.08, depth + 0.06), rot_y, false, false)
	for i in rows + 1:
		box(_rp(base, rot_y, Vector3(0, 0.06 + i * shelf, 0)), Vector3(width - 0.08, 0.05, depth), rot_y, false, false)
	surface("books")
	for i in rows:
		var bh := shelf * 0.78
		box(_rp(base, rot_y, Vector3(0, 0.085 + i * shelf + bh * 0.5, 0.03)), Vector3(width - 0.16, bh, depth - 0.12), rot_y, false, false)
	surface(frame)
	var bs := BoxShape3D.new(); bs.size = Vector3(width, height, depth)
	_shapes.append([xform * Transform3D(Basis(Vector3.UP, rot_y), base + Vector3.UP * height * 0.5), bs])
	return self

## Gallery / balcony walkway: a floor slab `length` along the rot_y local Z, `width` wide, with a
## railing on the open side (+X local, or both with both_sides). Floor top at base.y. `gaps` =
## local Z ranges (Vector2(from, to), -length/2..length/2) left open in the railing, where a
## bridge or a stair joins. Railing and floor collide.
func gallery(base: Vector3, length: float, width := 2.5, rot_y := 0.0, both_sides := false, rail := 1.0, thick := 0.4, gaps: Array = []) -> PS1Gothic:
	box(_rp(base, rot_y, Vector3(0, -thick * 0.5, 0)), Vector3(width, thick, length), rot_y, true)
	var sides: Array = [1.0, -1.0] if both_sides else [1.0]
	# railing spans between the gaps
	var spans: Array = []
	var t := -length * 0.5
	var sorted_gaps := gaps.duplicate()
	sorted_gaps.sort_custom(func(a, b): return a.x < b.x)
	for gp: Vector2 in sorted_gaps:
		if gp.x > t:
			spans.append(Vector2(t, gp.x))
		t = maxf(t, gp.y)
	if t < length * 0.5:
		spans.append(Vector2(t, length * 0.5))
	for sx: float in sides:
		var x := sx * (width * 0.5 - 0.08)
		for sp: Vector2 in spans:
			var l := sp.y - sp.x
			if l < 0.1:
				continue
			var mid := (sp.x + sp.y) * 0.5
			box(_rp(base, rot_y, Vector3(x, rail - 0.05, mid)), Vector3(0.16, 0.1, l), rot_y, true, false)
			var n := maxi(int(l / 0.9), 1)
			for i in n + 1:
				box(_rp(base, rot_y, Vector3(x, (rail - 0.1) * 0.5, sp.x + l * i / n)), Vector3(0.08, rail - 0.1, 0.08), rot_y, false, false)
			var bs := BoxShape3D.new(); bs.size = Vector3(0.2, rail + 0.6, l)
			_shapes.append([xform * Transform3D(Basis(Vector3.UP, rot_y), _rp(base, rot_y, Vector3(x, (rail + 0.6) * 0.5, mid))), bs])
	return self

## Spiral staircase around a central column: steps climb counter-clockwise (seen from above) from
## angle `start` (radians, 0 = -Z), each a box that collides (bodies climb them with PS1Step).
## Returns the top landing point (outer half of the last step).
## `rail` > 0 adds a railing on the outer edge, except on the step indices in `rail_gaps` (where
## bridges leave). step_angle(i) tells where step i points, to aim bridges.
func spiral_stair(center: Vector3, height: float, radius := 2.2, column_r := 0.4, rise := 0.25, per_turn := 16, start := 0.0, rail := 0.0, rail_gaps: PackedInt32Array = PackedInt32Array()) -> Vector3:
	var steps := maxi(int(ceil(height / rise)), 1)
	var r_mid := (radius + column_r) * 0.5
	var step_w := TAU * r_mid / per_turn * 1.15
	var last := center
	for i in steps:
		var ang := start + TAU * i / per_turn
		var y := (i + 1) * height / steps
		var dir := Vector3(-sin(ang), 0, -cos(ang))
		var c := center + dir * r_mid + Vector3(0, y - 0.1, 0)
		box(c, Vector3(step_w, 0.2, radius - column_r + 0.1), atan2(dir.x, dir.z), true)
		if rail > 0.0 and not (i in rail_gaps):
			var o := center + dir * (radius - 0.04) + Vector3(0, y, 0)
			box(o + Vector3(0, rail * 0.5, 0), Vector3(step_w, rail, 0.08), atan2(dir.x, dir.z), true, false)
			_solid_rot(o + Vector3(0, rail * 0.5 + 0.2, 0), Vector3(step_w, rail + 0.4, 0.12), atan2(dir.x, dir.z))
		last = center + dir * r_mid + Vector3(0, y, 0)
	prism(center, column_r, height + 0.3, 8, true, true)
	return last

## Hanging iron ring with `arms` candles; chain up `drop` meters to the ceiling. Returns the
## candle tip positions (put flames/lights there). No collision.
func chandelier(center: Vector3, radius := 1.2, arms := 8, drop := 2.0) -> PackedVector3Array:
	var prev := _cur
	surface("iron")
	var out := PackedVector3Array()
	var r0 := _ring(radius, arms * 2); var r1 := _ring(radius * 0.9, arms * 2)
	for i in arms * 2:
		var j := (i + 1) % (arms * 2)
		quad(center + r1[j], center + r0[j], center + r0[i], center + r1[i], false)
		quad(center + r0[j] + Vector3.UP * 0.08, center + r1[j] + Vector3.UP * 0.08, center + r1[i] + Vector3.UP * 0.08, center + r0[i] + Vector3.UP * 0.08, false)
	for i in arms:
		var p := center + Vector3(sin(TAU * i / arms), 0, cos(TAU * i / arms)) * radius
		limb(center + Vector3.UP * 0.05, p, 0.025, 0.025, 4)
		box(p + Vector3.UP * 0.13, Vector3(0.07, 0.22, 0.07), 0.0, false, false)
		out.append(p + Vector3.UP * 0.3)
		limb(p, center + Vector3.UP * (drop * 0.35), 0.012, 0.012, 3)
	limb(center + Vector3.UP * (drop * 0.35), center + Vector3.UP * drop, 0.02, 0.02, 4)
	surface(prev)
	return out

## Standing candelabrum (floor): returns its candle tips. One thin collision cylinder.
func candelabrum(base: Vector3, height := 1.6, arms := 3) -> PackedVector3Array:
	var prev := _cur
	surface("iron")
	prism(base, 0.22, 0.08, 6, true, false)
	limb(base, base + Vector3.UP * height, 0.035, 0.03, 5)
	var out := PackedVector3Array()
	for i in arms:
		var x := (i - (arms - 1) * 0.5) * 0.24
		var tip := base + Vector3(x, height + (0.0 if x != 0.0 else 0.12), 0)
		if x != 0.0:
			limb(base + Vector3.UP * (height - 0.25), tip, 0.02, 0.02, 4)
		box(tip + Vector3.UP * 0.08, Vector3(0.05, 0.16, 0.05), 0.0, false, false)
		out.append(tip + Vector3.UP * 0.2)
	surface(prev)
	_solid(base + Vector3.UP * height * 0.5, Vector3(0.3, height, 0.3))
	return out

## Picture frame on a wall, facing -Z after rot_y (frame only: put the painting in front of it
## as a QuadMesh of `size`, 0.03 m out, so its texture maps 0..1).
func portrait(center: Vector3, size := Vector2(1.2, 1.6), rot_y := 0.0) -> PS1Gothic:
	var t := 0.1
	for e in [[Vector3(0, size.y * 0.5 + t * 0.5, 0), Vector3(size.x + 2 * t, t, 0.1)], [Vector3(0, -size.y * 0.5 - t * 0.5, 0), Vector3(size.x + 2 * t, t, 0.1)],
			[Vector3(size.x * 0.5 + t * 0.5, 0, 0), Vector3(t, size.y, 0.1)], [Vector3(-size.x * 0.5 - t * 0.5, 0, 0), Vector3(t, size.y, 0.1)]]:
		box(_rp(center, rot_y, e[0]), e[1], rot_y, false, false)
	box(_rp(center, rot_y, Vector3(0, 0, 0.04)), Vector3(size.x, size.y, 0.02), rot_y, false, false)   # backing board
	return self

## A grave marker whose shape survives a low resolution and the night. `kind`: &"arch" (round
## head), &"cross" (broken: one arm snapped short), &"slab" (low and wide, a corner gone) or
## &"obelisk". Faces +Z, leans `lean` radians sideways, on a plinth. `edge` names a surface for
## the moonlight: the faces of the outline turned toward `light` (in this builder's space) get it,
## with a strip on both big faces, so the form reads without any realtime light. Give it an unlit
## pale material and the current surface a darker stone, over a ground one value lighter.
## Collides as a `width` x `height` slab unless `props_collide` is false.
func grave_marker(base: Vector3, kind := &"arch", width := 0.6, height := 1.0, rot_y := 0.0, lean := 0.0,
		edge := "", light := Vector3(0.5, 1.0, 0.6)) -> PS1Gothic:
	var old := xform
	var stone := _cur
	xform = old * Transform3D(Basis(Vector3.UP, rot_y), base)
	var w := width * 0.5
	var t := clampf(width * 0.13, 0.06, 0.11)   # half thickness
	var outline := PackedVector2Array()   # open: from the foot up, over the head, down the other side
	match kind:
		&"cross":
			var s := width * 0.17   # half width of the beams
			var low := height * 0.6
			var high := low + s * 2.0
			outline = PackedVector2Array([Vector2(-s, 0), Vector2(-s, low), Vector2(-w, low), Vector2(-w, high), Vector2(-s, high),
				Vector2(-s, height), Vector2(s, height), Vector2(s, high), Vector2(w * 0.55, high), Vector2(w * 0.68, low + s),
				Vector2(w * 0.45, low), Vector2(s, low), Vector2(s, 0)])
		&"slab":
			outline = PackedVector2Array([Vector2(-w, 0), Vector2(-w, height * 0.86), Vector2(-w * 0.72, height),
				Vector2(w * 0.3, height), Vector2(w * 0.5, height * 0.8), Vector2(w, height * 0.66), Vector2(w, 0)])
		&"obelisk":
			t = w * 0.62
			outline = PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.56, height * 0.82), Vector2(0, height),
				Vector2(w * 0.56, height * 0.82), Vector2(w, 0)])
		_:
			outline.append(Vector2(-w, 0))
			for i in 7:
				var a := PI - PI * i / 6.0
				outline.append(Vector2(cos(a) * w, height - w + sin(a) * w))
			outline.append(Vector2(w, 0))
	var pw := w * (0.72 if kind == &"cross" else 1.3)
	box(Vector3(0, 0.06, 0), Vector3(pw * 2.0 if kind != &"obelisk" else width * 1.35, 0.12, maxf(t * 3.2, 0.26)), 0.0, false, false)
	xform = xform * Transform3D(Basis(Vector3.FORWARD, lean), Vector3(0, 0.08, 0))
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in range(0, indices.size(), 3):
		var a := outline[indices[i]]
		var b := outline[indices[i + 1]]
		var c := outline[indices[i + 2]]
		var m := (a + b + c) / 3.0
		for z: float in [-t, t]:
			tri_away(Vector3(m.x, m.y, 0), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z))
	var basis_out := old.basis.inverse() * xform.basis
	var e := clampf(width * 0.13, 0.045, 0.085)
	for i in outline.size() - 1:
		var a := outline[i]
		var b := outline[i + 1]
		var out := (b - a).orthogonal().normalized()   # the outline runs clockwise: this points out
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.01, outline):
			out = -out
		var lit := edge != "" and (basis_out * Vector3(out.x, out.y, 0)).normalized().dot(light.normalized()) > 0.2
		var broad := t > 0.075 and absf(out.y) < 0.6   # a thick side face would read as a pale block
		_cur = edge if lit and not broad else stone
		var inner := Vector3((a.x + b.x) * 0.5 - out.x * 0.05, (a.y + b.y) * 0.5 - out.y * 0.05, 0)
		quad_away(inner, Vector3(a.x, a.y, t), Vector3(b.x, b.y, t), Vector3(b.x, b.y, -t), Vector3(a.x, a.y, -t))
		if lit and broad:
			_cur = edge
			var lift := out * 0.004
			for z: float in [-t, t - e]:
				quad_away(inner, Vector3(a.x + lift.x, a.y + lift.y, z), Vector3(b.x + lift.x, b.y + lift.y, z),
					Vector3(b.x + lift.x, b.y + lift.y, z + e), Vector3(a.x + lift.x, a.y + lift.y, z + e))
		if lit:
			_cur = edge
			var d := out * e
			for z: float in [-t - 0.006, t + 0.006]:
				quad_away(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z),
					Vector3(b.x - d.x, b.y - d.y, z), Vector3(a.x - d.x, a.y - d.y, z))
	_cur = stone
	if props_collide:
		var thin := kind == &"cross"
		_solid(Vector3(0, height * 0.5, 0), Vector3(0.3 if thin else width, height, 0.3 if thin else (maxf(t * 2.0, 0.2) if kind == &"obelisk" else 0.2)))
	xform = old
	return self

## The iron leaf of a sluice gate, facing +Z, standing on `base`: a heavy riveted lattice with a
## toothed foot, and two chains from its upper corners up and outwards by `chain_rise` metres
## (0 = none). Give the node the current surface as rusty iron. Visual only: no colliders.
func sluice_gate(base: Vector3, width := 3.2, height := 4.5, cols := 4, rows := 5, chain_rise := 3.5) -> PS1Gothic:
	var bar := maxf(0.2, width * 0.062)
	for i in cols + 1:
		var x := -width * 0.5 + width * i / cols
		box(base + Vector3(x, height * 0.5, 0), Vector3(bar, height, 0.2), 0.0, true, false)
	for j in rows + 1:
		var y := clampf(height * j / rows, bar * 0.6, height - bar * 0.6)
		box(base + Vector3(0, y, 0.06), Vector3(width + bar * 1.6, bar * 1.15, 0.12), 0.0, true, false)
		for i in cols + 1:
			var x := -width * 0.5 + width * i / cols
			box(base + Vector3(x, y, 0.16), Vector3(0.1, 0.1, 0.09), 0.0, true, false)
	for i in cols:   # teeth
		var x := -width * 0.5 + width * (i + 0.5) / cols
		box(base + Vector3(x, 0.02, 0), Vector3(0.1, 0.34, 0.1), 0.0, true, false)
	if chain_rise > 0.0:
		for s: float in [-1.0, 1.0]:
			var from := base + Vector3(s * width * 0.36, height - 0.1, 0.18)
			box(from, Vector3(0.24, 0.3, 0.14), 0.0, true, false)
			chain(from, from + Vector3(s * width * 0.26, chain_rise, 0), 0.0, 0.3, 0.06)
	return self
