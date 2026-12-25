## Painted far scenery in layers: a colossal ruined cathedral with a burning rose window, a
## valley of ridges, bridges and towers sinking into mist, fog banks and ash on the wind.
## Everything is drawn past the camera's far plane (no lights, no scene fog, never reached),
## so it costs a handful of draw calls.
##
##   var vista := PS1Vista.new()
##   vista.mist_color = Color(0.3, 0.36, 0.5)          # match your PS1Sky horizon
##   add_child(vista)
##   vista.mist_sea(-14.0)
##   vista.cathedral(0.0, 400.0, 14.0)                  # north (bearing 0 = -Z), rose 14 deg up
##   vista.valley(180.0, 400.0)                         # south
##
## Bearings are degrees clockwise from -Z (90 = +X). Sheets with a bigger `order` are drawn in
## front. Angles seen by the player do not depend on the distance: a shape `h` metres tall at
## `d` metres spans atan(h / d).
class_name PS1Vista
extends Node3D

const SHADER := preload("res://addons/ps1_godot/shaders/ps1_vista.gdshader")
const SOFT_SHADER := preload("res://addons/ps1_godot/shaders/ps1_vista_soft.gdshader")
const ASH_SHADER := preload("res://addons/ps1_godot/shaders/ps1_vista_ash.gdshader")

## Color the feet of the sheets dissolve into (use the sky's horizon color).
@export var mist_color := Color(0.27, 0.33, 0.46)
## Base stone color of the silhouettes (near layers darker, far ones closer to the mist).
@export var stone := Color(0.07, 0.085, 0.14)
## Window / fire color of the landmark.
@export var glow := Color(1.0, 0.55, 0.18)
## Eye height the angles are measured from (the usual camera height).
@export var eye := 2.3

## Where a sheet goes: at `bearing` degrees and `distance` metres, its x axis to the viewer's
## right, facing the origin.
func facing(bearing: float, distance: float, y := 0.0) -> Transform3D:
	var a := deg_to_rad(bearing)
	var dir := Vector3(sin(a), 0, -cos(a))
	return Transform3D(Basis(Vector3.UP, -a), dir * distance + Vector3(0, y, 0))

## Height (world Y) seen `deg` degrees above the horizon at `distance`.
func height_at(deg: float, distance: float) -> float:
	return eye + distance * tan(deg_to_rad(deg))

## How far `color` is between stone (0) and mist (1): the usual way to paint depth.
func tone(haze: float) -> Color:
	return stone.lerp(mist_color, clampf(haze, 0.0, 1.0))

## Adds a sheet (a PS1Silhouette or any Mesh in the XY plane). `order`: bigger = in front.
## options: mist_height, mist_fade, mist_amount, mist_color, emission, coverage, and sink_height /
## sink_fade (below sink_height + sink_fade the sheet dithers away into what is behind).
func add_sheet(shape, xf: Transform3D, color: Color, order := 1.0, options := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = shape.mesh() if shape is PS1Silhouette else shape
	var m := ShaderMaterial.new()
	var blended := float(options.get("soft", 0.0)) > 0.0
	m.shader = SOFT_SHADER if blended else SHADER
	if blended:
		m.render_priority = clampi(int(order * 10.0) - 100, -128, 127)   # back to front, before other glass
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("mist_color", options.get("mist_color", mist_color))
	for k in ["mist_height", "mist_fade", "mist_amount", "emission", "coverage", "soft", "patchy", "drift",
			"sink_height", "sink_fade"]:
		if options.has(k):
			m.set_shader_parameter(k, options[k])
	m.set_shader_parameter("depth_order", order)
	mi.material_override = m
	mi.transform = xf
	_far(mi)
	add_child(mi)
	return mi

func _far(g: GeometryInstance3D) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.extra_cull_margin = 16384.0
	g.set_meta("ps1_no_bake", true)
	g.set_meta("ps1_no_audit", true)

## Lightning on the sheets (0..1); glowing parts stay as they are. See PS1Backdrop.flashed.
func set_flash(v: float) -> void:
	for mi: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m:
			m.set_shader_parameter("flash", v)

## A soft, see-through bank (fog, or a halo of light): an oval `size` metres across, centred on
## `center` in the sheet's plane. `density` 0..1; `patchy` breaks it into drifting clumps.
func fog_bank(xf: Transform3D, center: Vector2, size: Vector2, color: Color, density: float, order: float,
		patchy := 0.6, drift := 0.05, softness := 0.8) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size * 0.5
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for c: Vector2 in corners:
		st.set_uv(c * 0.5 + Vector2(0.5, 0.5))
		st.add_vertex(Vector3(center.x + c.x * h.x, center.y + c.y * h.y, 0))
	return add_sheet(st.commit(), xf, color, order, {coverage = density, soft = softness, patchy = patchy, drift = drift, emission = 1.0})

## A sea of mist filling the valleys at height `y`.
func mist_sea(y := -14.0, color := Color(0, 0, 0, 0), radius := 2000.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var a := TAU * i / 24
		var b := TAU * (i + 1) / 24
		for p in [Vector3.ZERO, Vector3(cos(b), 0, sin(b)) * radius, Vector3(cos(a), 0, sin(a)) * radius]:
			st.add_vertex(p)
	return add_sheet(st.commit(), Transform3D(Basis(), Vector3(0, y, 0)), color if color.a > 0.0 else mist_color, 0.2)

## Depth for a mist sea seen from above: broken patches on the sea itself and rings of ragged
## crests (hidden hills, roofs of a drowned town) that stick out of the mist at `y`, the nearer
## the darker, their feet melting into it. `rings` = [radius, crest height above y] far to near.
## `sea` is the node mist_sea() returned (null = no patches). Returns the ring nodes.
func mist_layers(y := -30.0, sea: MeshInstance3D = null, rings := [[320.0, 17.0], [190.0, 13.0], [105.0, 10.0]], seed_ := 1) -> Array[MeshInstance3D]:
	if sea:
		var m := sea.material_override as ShaderMaterial
		m.set_shader_parameter("mottle", 1.0)
		m.set_shader_parameter("mottle_color", mist_color.lerp(stone, 0.12))
		m.set_shader_parameter("mottle_size", 19.0)
		m.set_shader_parameter("near_shade", 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array[MeshInstance3D] = []
	for i in rings.size():
		var radius: float = rings[i][0]
		var tall: float = rings[i][1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides := 96
		var tops := []
		var h := 0.5
		for k in sides:
			h = clampf(h + rng.randf_range(-0.34, 0.34), 0.05, 1.0)
			tops.append(y + tall * h)
		for k in sides:
			var a := TAU * k / sides
			var b := TAU * (k + 1) / sides
			var p := Vector3(cos(a), 0, sin(a)) * radius
			var q := Vector3(cos(b), 0, sin(b)) * radius
			var pt := p + Vector3(0, tops[k], 0)
			var qt := q + Vector3(0, tops[(k + 1) % sides], 0)
			for v: Vector3 in [p + Vector3(0, y - 6, 0), q + Vector3(0, y - 6, 0), qt, p + Vector3(0, y - 6, 0), qt, pt]:
				st.add_vertex(v)
		var haze := lerpf(0.72, 0.3, float(i) / maxi(rings.size() - 1, 1))
		out.append(add_sheet(st.commit(), Transform3D(), tone(haze), 0.3 + 0.1 * i, {sink_height = y - 2.0, sink_fade = tall * 0.8}))
	return out

## Ash (or snow) streaming from a box around `origin` along `wind` (metres per `period` s).
func ash(origin: Vector3, extent: Vector3, count := 90, wind := Vector3(70, 22, 0), color := Color(0.5, 0.52, 0.6),
		size := 1.6, period := 16.0, seed_ := 1) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [Vector3(-1, 0, 0), Vector3(0, 0.6, 0), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0.2, -0.5, 0)]:
		st.add_vertex(p)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = count
	for i in count:
		var at := origin + Vector3(rng.randf_range(-1, 1) * extent.x, rng.randf_range(-1, 1) * extent.y, rng.randf_range(-1, 1) * extent.z)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, rng.randf() * TAU).scaled(Vector3.ONE * size * rng.randf_range(0.5, 1.3)), at))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.7, 1.3), rng.randf() * TAU, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = ASH_SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("wind", wind)
	m.set_shader_parameter("period", period)
	mi.material_override = m
	_far(mi)
	add_child(mi)
	return mi

# ------------------------------------------------------------------ the landmark

## A colossal ruined cathedral: burning rose window, gable and spires, flying buttresses, a
## ghost tower lost in the haze, mist swallowing its feet and ash leaving the towers. It is the
## one bright thing of the picture. `rose_deg` = how high above the horizon the rose sits (keep
## it just above your walls, inside the camera's view); `size` scales everything around it
## (1 = about 40 degrees wide). Options: {ash = 120, halo = 0.5, width = 1.0 (stretch sideways
## without moving the rose), height = 1.0 (same, upward), aura = 0.95 (dithered pale
## haze behind the church; 0 when your sky already glows there), mist = 1.0 (how much the mist
## swallows the body of the church: lower it to read the facade), banks = 1.0 (density of the
## drifting fog banks in front of it), body = false (true adds the dark mass of nave and
## transepts behind the front, so the church reads as one solid thing), rose = 1.0 (size of the
## rose window alone: smaller makes the church read as bigger), carved = false (depth in three
## tones: great open flying buttresses with stepped piers in front, a crown of thin spires
## behind, gallery, portals and moonlit edges), smoke = 0.0 (dark plumes trailing from the
## towers, with bigger ash), embers = true (false leaves the little windows under the rose dark:
## up close they read as red scratches), wind = Vector3(...)}.
## Returns the node holding it (hide or move it as one).
func cathedral(bearing := 0.0, distance := 400.0, rose_deg := 14.0, size := 1.0, seed_ := 1, options := {}) -> Node3D:
	var k := distance / 400.0 * size
	var wide := float(options.get("width", 1.0))   # stretches the church sideways (not the rose)
	var tall := float(options.get("height", 1.0))   # squashes or stretches it upward around the rose
	var cy := height_at(rose_deg, distance)      # the rose's centre
	var xf := facing(bearing, distance, cy)      # sheets are drawn around the rose (0, 0)
	var first := get_child_count()
	var mist := func(top: float, low: float, amount := 1.0) -> Dictionary:
		# mist from `low` (full) to `top` (clear), in the drawing's metres relative to the rose
		return {mist_height = cy + low * k * tall, mist_fade = (top - low) * k * tall, mist_amount = amount * float(options.get("mist", 1.0))}
	var sheet := func(s: PS1Silhouette, haze: float, order: float, opt: Dictionary) -> void:
		add_sheet(s, xf * Transform3D(Basis().scaled(Vector3(k * wide, k * tall, 1.0)), Vector3.ZERO), tone(haze), order, opt)

	# 0. a pale haze behind the whole church, so its black towers stand out against the sky
	var aura := mist_color.lerp(Color(0.66, 0.72, 0.9), 0.45)
	var around := float(options.get("aura", 0.95))
	if around > 0.0:
		fog_bank(xf * Transform3D(Basis().scaled(Vector3(k, k, 1.0)), Vector3.ZERO), Vector2(0, -6), Vector2(440, 270), aura, around, 0.8, 0.2, 0.004, 1.0)

	# 1. the ghost: a tower so tall it is almost sky, and far spires
	var ghost := PS1Silhouette.new()
	ghost.rect(-72, -90, -40, 104).rect(-66, 104, -46, 130).spire(-56, 130, 22, 62)
	ghost.spire(-72, 104, 9, 38).spire(-40, 104, 9, 46).pinnacle(-84, 40, 7, 50)
	ghost.rect(60, -90, 72, 40).spire(66, 40, 14, 52)
	sheet.call(ghost, 0.62, 1.0, mist.call(30.0, -110.0, 0.9))

	if bool(options.get("body", false)):
		# nave, transepts and their roofs: what stands between the front and the outer towers
		var body := PS1Silhouette.new()
		for s: float in [-1.0, 1.0]:
			body.poly(PackedVector2Array([Vector2(s * 56, -130), Vector2(s * 128, -130), Vector2(s * 128, -14), Vector2(s * 104, -2),
				Vector2(s * 88, 16), Vector2(s * 56, 6)]) if s > 0 else PackedVector2Array([Vector2(s * 128, -130), Vector2(s * 56, -130),
				Vector2(s * 56, 6), Vector2(s * 88, 16), Vector2(s * 104, -2), Vector2(s * 128, -14)]))
			for i in 4:
				body.pinnacle(s * (70.0 + i * 16.0), 4.0 - i * 6.0, 4, 22)
		body.rect(-60, -130, 60, -6)
		sheet.call(body, 0.13, 1.9, mist.call(-20.0, -90.0, 0.8))

	var carved := bool(options.get("carved", false))
	if carved:
		# a crown of thin spires far behind: the church goes on
		var crown := PS1Silhouette.new()
		for p: Array in [[-24.0, 120.0], [-12.0, 140.0], [13.0, 132.0], [27.0, 108.0], [-82.0, 66.0], [86.0, 74.0], [-112.0, 44.0], [116.0, 52.0]]:
			crown.rect(p[0] - 4.0, -90, p[0] + 4.0, p[1] - 34.0).spire(p[0], p[1] - 36.0, 9, 36)
		sheet.call(crown, 0.42, 1.5, mist.call(10.0, -100.0, 0.8))

	# 2. outer towers, broken, and the piers that carry the flying buttresses
	var back := PS1Silhouette.new()
	for s: float in [-1.0, 1.0]:
		back.ruin_tower(s * 126.0, -110, 22, 112 if s < 0 else 128, seed_ + int(s) + 3)
		back.rect(s * 100 - 7, -100, s * 100 + 7, 22).pinnacle(s * 100, 22, 9, 34)
		back.rect(s * 152 - 9, -100, s * 152 + 9, -20).ragged(s * 152 - 9, s * 152 + 9, -22, -14, 7, 4, seed_ + 11)
		# flying buttresses: two curved struts per side
		for f: Array in [[100.0, 16.0, 40.0, 40.0], [100.0, -12.0, 40.0, 12.0], [146.0, -24.0, 102.0, 6.0]]:
			var a := Vector2(s * f[0], f[1])
			var b := Vector2(s * f[2], f[3])
			var mid := Vector2((a.x + b.x) * 0.5, maxf(a.y, b.y) + 3.0)
			var curve := PackedVector2Array()
			for i in 7:
				var t := i / 6.0
				curve.append(a.lerp(mid, t).lerp(mid.lerp(b, t), t))
			back.path(curve, 4.0)
			back.line(a + Vector2(0, -14), Vector2((a.x + b.x) * 0.5, mid.y - 16.0), 2.4)
	sheet.call(back, 0.18, 2.0, mist.call(6.0, -46.0, 0.9))

	if carved:
		# great flying buttresses, open to the sky, from stepped piers into the towers
		var fly := PS1Silhouette.new()
		var edge := PS1Silhouette.new()
		for s: float in [-1.0, 1.0]:
			for f: Array in [[58.0, 40.0, 112.0, 10.0], [58.0, 8.0, 112.0, -18.0], [112.0, -8.0, 150.0, -34.0]]:
				var a := Vector2(s * f[0], f[1])
				var b := Vector2(s * f[2], f[3])
				var curve := PackedVector2Array()
				var under := PackedVector2Array()
				for i in 9:
					var t := i / 8.0
					curve.append(a.lerp(b, t) + Vector2(0, 2.0))
					under.append(a.lerp(b, t) + Vector2(0, -20.0 * pow(t, 2.2) - 4.0 - 14.0 * (1.0 - sin(t * PI * 0.5 + PI * 0.5))))
				for i in 8:
					fly.quad(under[i], under[i + 1], curve[i + 1], curve[i])
				edge.path(curve, 1.8)
			for p: Array in [[112.0, 24.0, 12.0], [150.0, -22.0, 14.0]]:
				var x: float = s * p[0]
				var w: float = p[2]
				var top: float = p[1]
				fly.rect(x - w * 0.5, -130, x + w * 0.5, top).rect(x - w * 0.8, -130, x + w * 0.8, top - 38.0)
				fly.pinnacle(x, top, w * 0.75, 34)
				edge.rect(x - w * 0.5, top - 1.5, x + w * 0.5, top).line(Vector2(x - w * 0.5, -60), Vector2(x - w * 0.5, top), 1.6)
		sheet.call(fly, 0.2, 2.7, mist.call(-18.0, -70.0, 0.9))
		sheet.call(edge, 0.5, 2.75, mist.call(-18.0, -70.0, 0.9))

	# 3. the spire of the crossing, behind the front
	var spire := PS1Silhouette.new()
	spire.rect(-17, 20, 17, 78).spire(0, 76, 30, 96, 5)
	for s: float in [-1.0, 1.0]:
		spire.pinnacle(s * 20, 46, 8, 46)
	sheet.call(spire, 0.24, 2.4, mist.call(6.0, -50.0))

	# 4. the west front: body, the tall gable, two towers with spires, pinnacles
	var front := PS1Silhouette.new()
	front.rect(-46, -130, 46, 34)
	front.poly(PackedVector2Array([Vector2(-37, 33), Vector2(37, 33), Vector2(0, 74)]))
	front.line(Vector2(0, 72), Vector2(0, 86), 2.2).line(Vector2(-5, 81), Vector2(5, 81), 2.2)
	for s: float in [-1.0, 1.0]:
		var h := 52.0 if s < 0 else 58.0
		front.rect(s * 49 - 10, -130, s * 49 + 10, h).rect(s * 49 - 12, h - 4, s * 49 + 12, h + 1)
		front.spire(s * 49, h, 18, 56 if s < 0 else 66, 4)
		front.pinnacle(s * 59, h - 2, 5, 24).pinnacle(s * 39, h - 6, 5, 22)
		front.rect(s * 65 - 6, -130, s * 65 + 6, -6).pinnacle(s * 65, -6, 8, 30)
		front.pinnacle(s * 25, 46, 4, 18)
	sheet.call(front, 0.08, 3.0, mist.call(-4.0, -52.0, 0.85))

	# 5. moonlit stone: the edges that make it read as carved, not cut out
	var lit := PS1Silhouette.new()
	lit.path(PackedVector2Array([Vector2(-37, 34), Vector2(0, 74), Vector2(37, 34)]), 2.6)
	lit.rect(-40, 30, 40, 33.5).rect(-39, -35, 39, -31.5)
	for s: float in [-1.0, 1.0]:
		lit.rect(s * 49 - 12, 48 if s < 0 else 54, s * 49 + 12, 51 if s < 0 else 57)
		lit.rect(s * 39 - 1.2, -130, s * 39 + 1.2, 30)
		lit.rect(s * 59 - 1.2, -130, s * 59 + 1.2, 46)
		lit.rect(s * 49 - 11, -2, s * 49 + 11, 1)
	sheet.call(lit, 0.45, 3.2, mist.call(-2.0, -50.0, 0.85))

	# 6. shadow: windows, niches, the great door arch
	var dark := PS1Silhouette.new()
	for i in 9:
		dark.lancet(-32.0 + i * 8.0, -54, 4.4, 14)
	for s: float in [-1.0, 1.0]:
		for y: float in [8.0, 30.0]:
			dark.lancet(s * 45.0, y - 2, 5, 9).lancet(s * 53.0, y - 2, 5, 9)
		dark.lancet(s * 49.0, -30, 9, 16)
		dark.lancet(s * 33.0, 4, 6, 14)
	for i in 5:
		dark.lancet(-12.0 + i * 6.0, 37, 3.6, 8.0 - absf(i - 2) * 2.0)
	dark.lancet(0, -112, 34, 30)
	sheet.call(dark, -0.06, 3.4, mist.call(-8.0, -56.0, 0.85))

	if carved:
		var fine := PS1Silhouette.new()   # mid tone: arcade, portals, tracery over the dark front
		var hole := PS1Silhouette.new()
		for i in 12:
			var x := -33.0 + i * 6.0
			fine.rect(x - 0.6, -26, x + 0.6, -12).line(Vector2(x, -12), Vector2(x + 3.0, -7), 1.2).line(Vector2(x + 6.0, -12), Vector2(x + 3.0, -7), 1.2)
		fine.rect(-42, -29, 42, -26.5).rect(-42, -6.0, 42, -4.0)
		for p: Array in [[0.0, 30.0], [-26.0, 18.0], [26.0, 18.0]]:
			var w: float = p[1]
			fine.path(PS1Silhouette.pointed(p[0], -84, w, 24.0), 2.4)
			fine.line(Vector2(p[0] - w * 0.62, -84 + 24 + w * 0.45), Vector2(p[0], -84 + 24 + w * 1.35), 2.0)
			fine.line(Vector2(p[0] + w * 0.62, -84 + 24 + w * 0.45), Vector2(p[0], -84 + 24 + w * 1.35), 2.0)
			hole.lancet(p[0], -84, w * 0.62, 22.0)
		for s: float in [-1.0, 1.0]:
			for x: float in [23.0, 31.0]:
				hole.lancet(s * x, -2, 4.6, 20)
				fine.path(PS1Silhouette.pointed(s * x, -3, 6.4, 21.0), 1.0)
			# the edges the moon catches
			var h := 52.0 if s < 0 else 58.0
			fine.line(Vector2(s * 58.5, -40), Vector2(s * 58.5, h), 1.6)
			fine.line(Vector2(s * 49, h + (56.0 if s < 0 else 66.0)), Vector2(s * 58, h + 1), 1.3)
		for i in 5:
			hole.lancet(-16.0 + i * 8.0, 44, 4.0, 9.0 - absf(i - 2) * 2.5)
		sheet.call(fine, 0.34, 3.45, mist.call(-30.0, -84.0, 0.85))
		sheet.call(hole, -0.08, 3.46, mist.call(-30.0, -90.0, 0.85))

	# 7. the rose window: a ring of stone, glass in two tones, tracery on top, a halo around
	var r := float(options.get("rose", 1.0))
	var flat := xf * Transform3D(Basis().scaled(Vector3(k * r, k * r, 1.0)), Vector3.ZERO)
	var small := flat * Transform3D(Basis().scaled(Vector3(0.9, 0.9, 1.0)), Vector3.ZERO)
	fog_bank(flat, Vector2.ZERO, Vector2(108, 108), glow * 0.36, float(options.get("halo", 0.55)), 3.6, 0.0, 0.0, 0.85)
	var rim := PS1Silhouette.new()
	rim.disc(Vector2.ZERO, 27.5, 28)
	var collar := PS1Silhouette.new()
	collar.ring(Vector2.ZERO, 26.5, 31.0, 28)
	add_sheet(collar, flat, tone(0.5), 3.65)
	add_sheet(rim, small, tone(-0.1), 3.8)
	var glass := PS1Silhouette.new()
	glass.disc(Vector2.ZERO, 24.0, 24)
	add_sheet(glass, small, glow * Color(0.78, 0.6, 0.5), 4.0, {emission = 1.0})
	var bright := PS1Silhouette.new()
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		bright.disc(Vector2(cos(a), sin(a)) * 15.0, 3.7, 10)
	bright.disc(Vector2.ZERO, 8.0, 16)
	add_sheet(bright, small, glow.lerp(Color(1.0, 0.86, 0.55), 0.55), 4.2, {emission = 1.0})
	var lead := PS1Silhouette.new()
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector2(cos(a), sin(a))
		lead.line(d * 6.0, d * 24.5, 1.9)
		lead.disc(d * 20.0, 1.7, 8)
	lead.ring(Vector2.ZERO, 8.6, 10.8, 20).ring(Vector2.ZERO, 2.6, 4.2, 12).ring(Vector2.ZERO, 22.8, 24.6, 28)
	add_sheet(lead, small, tone(-0.08), 4.4)
	# the same fire, faint, in the little windows under the rose
	var low := PS1Silhouette.new()
	for i in 7:
		low.lancet(-21.0 + i * 7.0, -52, 2.2, 9)
	if options.get("embers", true):
		add_sheet(low, xf * Transform3D(Basis().scaled(Vector3(k * wide, k * tall, 1.0)), Vector3.ZERO), glow * Color(0.45, 0.3, 0.25), 3.5, mist.call(-20.0, -78.0).merged({emission = 0.35}))

	# 8. broken walls and roofs in front, lower, drowned in mist, and the drifting banks
	var ruins := PS1Silhouette.new()
	ruins.ragged(-190, -74, -150, -60, 12, 10, seed_ + 20).ragged(74, 190, -150, -66, 12, 10, seed_ + 21)
	ruins.ruin_tower(-92, -150, 18, 106, seed_ + 22).ruin_tower(96, -150, 16, 96, seed_ + 23)
	ruins.ragged(-70, 70, -150, -84, 6, 16, seed_ + 24)
	sheet.call(ruins, 0.14 if carved else 0.3, 5.0, mist.call(-26.0, -70.0))
	var bank := mist_color.lerp(Color(0.6, 0.66, 0.8), 0.12)
	var thick := float(options.get("banks", 1.0))
	flat = xf * Transform3D(Basis().scaled(Vector3(k, k, 1.0)), Vector3.ZERO)   # the banks keep their size
	if thick > 0.0:
		fog_bank(flat, Vector2(-20, -46), Vector2(380, 56), bank, 0.75 * thick, 5.5, 0.55, 0.03)
		fog_bank(flat, Vector2(110, -18), Vector2(170, 28), bank, 0.45 * thick, 5.6, 0.8, -0.04)
		fog_bank(flat, Vector2(-110, 10), Vector2(150, 28), bank, 0.4 * thick, 5.7, 0.85, 0.05)

	var smoke := float(options.get("smoke", 0.0))
	if smoke > 0.0:
		var sooty := tone(-0.02)
		for p: Array in [[-49.0, 104.0], [49.0, 114.0], [-126.0, 8.0], [0.0, 166.0]]:
			var at := Vector2(p[0] * wide, p[1] * tall)
			for i in 4:
				fog_bank(flat, at + Vector2(16.0 + i * 25.0, 3.0 + i * 8.0), Vector2(40.0 + i * 20.0, 13.0 + i * 5.0), sooty,
					smoke * (0.85 - i * 0.16), 4.6 + i * 0.05, 0.85, 0.05 + i * 0.01)

	# 9. ash leaving the towers on the wind
	var n := int(options.get("ash", 130))
	if n > 0:
		var side := xf.basis.x
		var wind: Vector3 = options.get("wind", side * 120.0 * k + Vector3(0, 34.0 * k, 0))
		for p: Array in [[Vector2(-49, 100), 0.35], [Vector2(0, 160), 0.4], [Vector2(49, 110), 0.25]]:
			var at: Vector2 = p[0] * Vector2(wide, tall)
			ash(xf.origin + side * at.x * k + Vector3(0, at.y * k, 0), Vector3(8, 8, 2) * k, int(n * p[1]), wind,
				tone(0.02), 1.5 * k * (1.0 + smoke), 18.0, seed_ + int(at.x) + 80)

	var group := Node3D.new()
	group.name = "Cathedral"
	var mine := get_children().slice(first)
	add_child(group)
	for c in mine:
		remove_child(c)
		group.add_child(c)
	return group

# ------------------------------------------------------------------ the valley

## A valley seen from a height, `arc` degrees wide around `bearing`: mountains, a line of embers
## on the horizon, then ridges, bridges on arches and ruined towers in layers, each darker and
## lower as it gets nearer, with fog between them. Pair it with mist_sea(). Options:
## {ember = 0.85 (0 = no horizon line), mountains = true, relief = 1.0 (taller shapes and deeper
## drops)}. Returns its node.
func valley(bearing := 180.0, distance := 400.0, seed_ := 1, options := {}) -> Node3D:
	var first := get_child_count()
	var d := distance
	# the air of the valley: what each layer's foot sinks into (paler than the sky reads best)
	var air: Color = options.get("mist_color", mist_color)
	var xf := facing(bearing, d, eye)            # sheets drawn around eye level
	var relief := float(options.get("relief", 1.0))
	var deg := func(a: float) -> float: return d * tan(deg_to_rad(a * relief))   # metres above the horizon
	var side := func(a: float) -> float: return d * tan(deg_to_rad(a))  # metres right of centre
	var put := func(s: PS1Silhouette, haze: float, order: float, low: float, top: float, amount := 0.95, depth := 0.0) -> void:
		add_sheet(s, xf, stone.lerp(air, haze), order, {mist_color = air.lerp(stone, depth),
			sink_height = eye + float(deg.call(low)) - d * 0.03, sink_fade = d * 0.07, mist_height = eye + float(deg.call(low)), mist_fade = float(deg.call(top)) - float(deg.call(low)), mist_amount = amount})
	var bank := air.lerp(Color(0.62, 0.68, 0.82), 0.4)
	var wide := 62.0
	var b: float = deg.call(-60.0)

	if options.get("mountains", true):
		var far := PS1Silhouette.new()
		far.ridge(side.call(-wide - 8), side.call(wide + 8), deg.call(3.0), deg.call(1.6), b, 30, seed_)
		far.tri(Vector2(side.call(-46), deg.call(1.0)), Vector2(side.call(-31), deg.call(8.0)), Vector2(side.call(-17), deg.call(1.0)))
		far.tri(Vector2(side.call(26), deg.call(1.0)), Vector2(side.call(44), deg.call(7.0)), Vector2(side.call(58), deg.call(1.0)))
		put.call(far, 0.42, 1.0, -0.6, 3.0, 0.7)
	# the last light: a thin line of embers where the land ends
	var ember := float(options.get("ember", 0.85))
	if ember > 0.0:
		var line := PS1Silhouette.new()
		line.rect(side.call(-24), deg.call(0.55), side.call(20), deg.call(0.85))
		add_sheet(line, xf, air.lerp(glow, ember), 1.6, {emission = 1.0})
		fog_bank(xf, Vector2(side.call(-2), deg.call(0.7)), Vector2(side.call(60), deg.call(1.8)), air.lerp(glow, 0.45), ember * 0.7, 1.7, 0.3, 0.0, 0.9)
	# the land falls toward the middle from both sides: the layers are pairs of slopes, so the
	# valley has a V shape and depth instead of flat horizontal bands
	var slope := func(sil: PS1Silhouette, from_deg: float, from_side: float, to_deg: float, to_side: float, jag: float, sd: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = sd
		var prev := Vector2(side.call(from_side), deg.call(from_deg))
		for i in range(1, 13):
			var t := i / 12.0
			var p := Vector2(side.call(lerpf(from_side, to_side, t)),
				deg.call(lerpf(from_deg, to_deg, smoothstep(0.0, 1.0, t)) + rng.randf_range(-jag, jag) * (1.0 if i < 12 else 0.0)))
			sil.quad(Vector2(prev.x, b), Vector2(p.x, b), p, prev)
			prev = p

	var hills := PS1Silhouette.new()
	hills.ridge(side.call(-wide - 6), side.call(wide + 6), deg.call(-0.3), deg.call(0.35), b, 30, seed_ + 1)
	put.call(hills, 0.6, 2.0, -2.6, -0.2, 0.9)
	var roll := PS1Silhouette.new()
	slope.call(roll, 1.3, -wide, -4.4, -2.0, 0.35, seed_ + 14)
	slope.call(roll, 1.0, wide, -4.8, 5.0, 0.35, seed_ + 15)
	put.call(roll, 0.4, 2.5, -7.0, -1.0, 0.85)
	fog_bank(xf, Vector2(0, deg.call(-2.2)), Vector2(side.call(70), deg.call(2.4)), bank, 0.4, 2.7, 0.5, 0.03)

	# far bridge and keeps, almost gone
	var far_b := PS1Silhouette.new()
	far_b.arches(side.call(-11), side.call(7), deg.call(-0.9), deg.call(1.3), deg.call(0.4), deg.call(-9))
	far_b.ruin_tower(side.call(-12.5), deg.call(-3), deg.call(1.4), deg.call(6.4), seed_ + 2)
	far_b.crag(side.call(15), deg.call(0.3), deg.call(3), deg.call(15), deg.call(-10), seed_ + 4)
	far_b.ruin_tower(side.call(15.5), deg.call(0.1), deg.call(1.3), deg.call(4.4), seed_ + 3)
	put.call(far_b, 0.3, 3.0, -4.6, -1.0, 0.8)
	fog_bank(xf, Vector2(side.call(-4), deg.call(-2.9)), Vector2(side.call(60), deg.call(2.4)), bank, 0.45, 3.5, 0.6, 0.04)

	# the middle distance: the great bridge crossing from the left hill to a crag with its keep
	var mid := PS1Silhouette.new()
	mid.arches(side.call(-44), side.call(-11), deg.call(-3.4), deg.call(3.8), deg.call(0.9), deg.call(-22))
	mid.crag(side.call(-7), deg.call(-4.8), deg.call(5.5), deg.call(17), deg.call(-18), seed_ + 5)
	mid.ruin_tower(side.call(-7.5), deg.call(-5.2), deg.call(3.4), deg.call(11.4), seed_ + 6)
	mid.ragged(side.call(-6), side.call(-3.4), deg.call(-6), deg.call(-3.4), deg.call(0.6), 5, seed_ + 7)
	mid.arches(side.call(12), side.call(24), deg.call(-6.4), deg.call(2.4), deg.call(0.7), deg.call(-18), PackedInt32Array([3]))
	mid.crag(side.call(27), deg.call(-5.6), deg.call(5.0), deg.call(16), deg.call(-18), seed_ + 18)
	mid.ruin_tower(side.call(27), deg.call(-6.0), deg.call(3.0), deg.call(12.0), seed_ + 8)
	put.call(mid, 0.1, 4.0, -12.5, -4.0, 0.85)
	var roll2 := PS1Silhouette.new()
	slope.call(roll2, -0.8, -wide, -11.0, -8.0, 0.6, seed_ + 16)
	slope.call(roll2, -1.6, wide, -11.5, 7.0, 0.6, seed_ + 17)
	put.call(roll2, 0.08, 4.2, -15.0, -5.0, 0.8)
	fog_bank(xf, Vector2(side.call(3), deg.call(-10.2)), Vector2(side.call(52), deg.call(4.0)), bank, 0.6, 4.5, 0.65, -0.05)

	# near cliffs: the dark frame of the valley
	var near := PS1Silhouette.new()
	near.crag(side.call(-35), deg.call(0.2), deg.call(8), deg.call(28), b, seed_ + 9)
	near.ruin_tower(side.call(-36), deg.call(-0.2), deg.call(3.0), deg.call(8.0), seed_ + 10)
	near.crag(side.call(40), deg.call(-0.8), deg.call(10), deg.call(32), b, seed_ + 11)
	near.ragged(side.call(36), side.call(44), deg.call(-1.2), deg.call(1.2), deg.call(0.9), 8, seed_ + 12)
	near.ridge(side.call(-wide), side.call(wide), deg.call(-16), deg.call(1.8), b, 26, seed_ + 13)
	put.call(near, 0.0, 6.0, -18.0, -5.0, 0.8, 0.45)   # its feet stay darker than the valley air
	fog_bank(xf, Vector2(0, deg.call(-14)), Vector2(side.call(66), deg.call(5.0)), bank, 0.5, 6.5, 0.7, 0.03)

	var group := Node3D.new()
	group.name = "Valley"
	var mine := get_children().slice(first)
	add_child(group)
	for c in mine:
		remove_child(c)
		group.add_child(c)
	return group

## Mountains all around (leave out the arc a valley already covers with `skip` = [from, to]
## bearings).
## `foot_deg` > 0 (a view from above, over a mist sea): each ridge dissolves that many degrees
## below the horizon.
func mountains(distance := 520.0, height_deg := 4.0, haze := 0.45, seed_ := 3, skip := [], foot_deg := 0.0) -> void:
	var w := distance * tan(deg_to_rad(24.0))
	for i in 9:
		var bearing := i * 40.0
		if skip.size() == 2 and bearing > float(skip[0]) and bearing < float(skip[1]):
			continue
		var s := PS1Silhouette.new()
		s.ridge(-w, w, distance * tan(deg_to_rad(height_deg * (0.7 + 0.3 * ((i * 7) % 3)))), distance * 0.028, -distance, 14, seed_ + i)
		var look := {mist_height = eye - distance * 0.01, mist_fade = distance * 0.06, mist_amount = 0.9}
		if foot_deg > 0.0:   # seen from above: the skirt melts away instead of walling off the mist sea
			var down := distance * tan(deg_to_rad(foot_deg))
			look.merge({sink_height = eye - down, sink_fade = down * 0.8})
		add_sheet(s, facing(bearing, distance + i, eye), tone(haze), 0.6, look)
