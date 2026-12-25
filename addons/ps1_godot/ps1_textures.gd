## Procedural 64x64 placeholder textures (until you have hand-painted ones).
class_name PS1Textures

static func _img(size := 64) -> Image:
	return Image.create(size, size, false, Image.FORMAT_RGB8)

static func _noise(seed_: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = freq
	return n

static func _quant(c: Color, steps := 6.0) -> Color:
	return Color(floor(c.r * steps) / steps, floor(c.g * steps) / steps, floor(c.b * steps) / steps)

static func stone_bricks() -> ImageTexture:
	var img := _img()
	var n := _noise(3, 0.15)
	for y in 64:
		for x in 64:
			var row := y / 16
			var bx := (x + (8 if row % 2 == 1 else 0)) % 32
			var mortar := (y % 16 < 2) or (bx < 2)
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var c: Color
			if mortar:
				c = Color(0.12, 0.11, 0.10)
			else:
				var tint := 0.9 + 0.2 * (hash(Vector2i(row, (x + (8 if row % 2 == 1 else 0)) / 32)) % 100) / 100.0
				c = Color(0.36, 0.34, 0.30) * (0.6 + 0.5 * v) * tint
			img.set_pixel(x, y, _quant(c, 10.0))
	return ImageTexture.create_from_image(img)

static func ground() -> ImageTexture:
	var img := _img()
	var n := _noise(7, 0.08)
	var n2 := _noise(11, 0.4)
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var d := 0.5 + 0.5 * n2.get_noise_2d(x, y)
			var mud := Color(0.20, 0.16, 0.11)
			var moss := Color(0.16, 0.22, 0.12)
			var c := mud.lerp(moss, v) * (0.7 + 0.5 * d)
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

static func bark() -> ImageTexture:
	var img := _img(32)
	var n := _noise(5, 0.3)
	for y in 32:
		for x in 32:
			var v := 0.5 + 0.5 * n.get_noise_2d(x * 3.0, y * 0.4)
			img.set_pixel(x, y, _quant(Color(0.18, 0.13, 0.10) * (0.5 + 0.7 * v), 10.0))
	return ImageTexture.create_from_image(img)

static func metal() -> ImageTexture:
	var img := _img(32)
	var n := _noise(9, 0.25)
	for y in 32:
		for x in 32:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var band := 0.15 if (y % 8 == 0) else 0.0
			img.set_pixel(x, y, _quant(Color(0.30, 0.31, 0.34) * (0.6 + 0.5 * v) - Color(band, band, band, 0), 10.0))
	return ImageTexture.create_from_image(img)

static func flat(c: Color) -> ImageTexture:
	var img := _img(4)
	img.fill(c)
	return ImageTexture.create_from_image(img)

static func _img_rgba(size := 64) -> Image:
	return Image.create(size, size, false, Image.FORMAT_RGBA8)

## Wrought-iron fence with transparent gaps (use with mode "cutout").
static func iron_fence() -> ImageTexture:
	var img := _img_rgba()
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(13, 0.3)
	for y in 64:
		for x in 64:
			var bar := x % 16 < 3
			var rail := (y >= 8 and y < 11) or (y >= 52 and y < 55)
			var spike := y < 8 and x % 16 < 3 and absi((x % 16) - 1) <= (y / 3)
			if (bar and y >= 6) or rail or spike:
				var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
				img.set_pixel(x, y, _quant(Color(0.16, 0.15, 0.15) * (0.7 + 0.6 * v), 10.0))
	return ImageTexture.create_from_image(img)

## Grass tuft card (use with mode "cutout" on crossed quads).
static func grass() -> ImageTexture:
	var img := _img_rgba()
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 22:
		var x0 := rng.randf_range(4, 60)
		var hgt := rng.randf_range(24, 60)
		var lean := rng.randf_range(-10, 10)
		var c := Color(0.2, 0.28, 0.12).lerp(Color(0.36, 0.38, 0.16), rng.randf())
		for t in int(hgt):
			var f := t / hgt
			var x := int(x0 + lean * f * f)
			var wdt := int(2.0 * (1.0 - f)) + 1
			for dx in wdt:
				var px := clampi(x + dx, 0, 63)
				img.set_pixel(px, 63 - t, _quant(c * (0.6 + 0.6 * f), 10.0))
	return ImageTexture.create_from_image(img)

## Smooth, colorful texture (many colors): handy to show what PS1Palette does.
static func mossy_rock() -> ImageTexture:
	var img := _img(64)
	var n := _noise(31, 0.06)
	var n2 := _noise(37, 0.25)
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var d := 0.5 + 0.5 * n2.get_noise_2d(x, y)
			var rock := Color(0.42, 0.40, 0.38).lerp(Color(0.25, 0.27, 0.33), d)
			var moss := Color(0.22, 0.38, 0.14).lerp(Color(0.45, 0.48, 0.18), d)
			img.set_pixel(x, y, rock.lerp(moss, smoothstep(0.45, 0.7, v)) * (0.75 + 0.4 * d))
	return ImageTexture.create_from_image(img)

## 4-frame flame sprite sheet (256x64: 4 frames of 64x64), for PS1Sprite (hframes = 4, unlit).
static func flame_sheet() -> ImageTexture:
	var img := Image.create(256, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(41, 0.09)
	for f in 4:
		for y in 64:
			for x in 64:
				var u := (x - 32.0) / 32.0
				var v := 1.0 - y / 63.0   # 0 = bottom, 1 = top
				var wob := n.get_noise_3d(x * 1.0, y * 1.6 + f * 22.0, f * 7.0) * 0.45
				var width := (1.0 - v) * 0.85 + 0.08
				var d := absf(u + wob * v) / width
				var heat := (1.0 - d) * (1.0 - v * 0.75) + 0.2 * n.get_noise_2d(x + f * 30, y)
				if d < 1.0 and heat > 0.15:
					var c := Color(0.85, 0.2, 0.05).lerp(Color(1.0, 0.65, 0.15), smoothstep(0.2, 0.6, heat))
					c = c.lerp(Color(1.0, 0.95, 0.7), smoothstep(0.65, 0.95, heat))
					img.set_pixel(f * 64 + x, y, _quant(c, 8.0))
	return ImageTexture.create_from_image(img)

## Dark pine silhouette for distant sprite trees (64x128, alpha).
static func pine() -> ImageTexture:
	var img := Image.create(64, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(43, 0.25)
	for y in 128:
		for x in 64:
			var v := 1.0 - y / 127.0
			var u := absf(x - 32.0) / 32.0
			var tier := fmod(v * 5.0, 1.0)
			var width := (1.0 - v) * (0.55 + 0.45 * (1.0 - tier)) + 0.02
			var trunk := v < 0.12 and u < 0.08
			if (u < width and v > 0.1) or trunk:
				var k := 0.5 + 0.5 * n.get_noise_2d(x, y)
				var c := Color(0.2, 0.14, 0.1) if trunk else Color(0.07, 0.13, 0.09) * (0.7 + 0.6 * k)
				img.set_pixel(x, y, _quant(c, 10.0))
	return ImageTexture.create_from_image(img)

## Cut ashlar blocks in cool grey stone (gothic walls, towers). Larger, cleaner blocks than
## stone_bricks(), with a few darker, weathered ones.
static func ashlar() -> ImageTexture:
	var img := _img()
	var n := _noise(31, 0.12)
	var n2 := _noise(37, 0.5)
	for y in 64:
		for x in 64:
			var row := y / 21
			var off := 11 if row % 2 == 1 else 0
			var bx := (x + off) % 32
			var by := y % 21
			var mortar := by < 1 or bx < 1 or y >= 63
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var g := 0.5 + 0.5 * n2.get_noise_2d(x, y)
			var c: Color
			if mortar:
				c = Color(0.08, 0.08, 0.09)
			else:
				var block := hash(Vector2i(row, (x + off) / 32)) % 100
				var tint := 0.82 + 0.3 * block / 100.0
				c = Color(0.36, 0.37, 0.40) * (0.65 + 0.45 * v) * tint * (0.9 + 0.2 * g)
				if by == 1 or bx == 1:
					c *= 1.25   # bevel catches the light
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

## Worn flagstone paving (courtyards, cathedral floors): irregular slabs with mossy cracks.
static func flagstones() -> ImageTexture:
	var img := _img()
	var n := _noise(41, 0.1)
	var moss := _noise(43, 0.07)
	for y in 64:
		for x in 64:
			var row := y / 16
			var off := (row * 13) % 32
			var w := 32 if row % 2 == 0 else 21
			var bx := (x + off) % w
			var crack := (y % 16 < 1) or (bx < 1)
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var m := 0.5 + 0.5 * moss.get_noise_2d(x, y)
			var c: Color
			if crack:
				c = Color(0.07, 0.08, 0.06).lerp(Color(0.10, 0.14, 0.07), m)
			else:
				var slab := hash(Vector2i(row, (x + off) / w)) % 100
				c = Color(0.30, 0.30, 0.31) * (0.6 + 0.5 * v) * (0.85 + 0.3 * slab / 100.0)
				if m > 0.72:
					c = c.lerp(Color(0.16, 0.19, 0.11), (m - 0.72) * 2.5)
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

## Dark slate roof tiles (spires, roofs). Rows of rounded scales.
## Big courtyard flagstones: two staggered rows of wide slabs per tile, dark joints, a worn
## light edge and broad patches (3-4 value bands, no noise), for a floor seen from above.
static func great_flags(base := Color(0.27, 0.29, 0.37), seed_ := 41) -> ImageTexture:
	return _masonry(seed_, base, [34, 30, 36, 28], 26, 46, 2, 0.3, 0.6)

static func slate_roof() -> ImageTexture:
	var img := _img()
	var n := _noise(53, 0.2)
	for y in 64:
		for x in 64:
			var row := y / 8
			var off := 4 if row % 2 == 1 else 0
			var bx := (x + off) % 8
			var by := y % 8
			var edge := by == 7 or (bx == 0 and by > 2)
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var c := Color(0.16, 0.17, 0.21) * (0.7 + 0.5 * v) * (0.75 + 0.06 * by)
			if edge:
				c = Color(0.05, 0.05, 0.07)
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

## Royal/hooded cloak cloth for `PS1Cloak` (mode "cutout"): heavy vertical folds, a trim band
## along the edges and a frayed, moth-eaten hem (alpha holes at the bottom).
static func cloak(cloth := Color(0.32, 0.05, 0.08), trim := Color(0.6, 0.46, 0.2), seed_ := 9, wear := 0.5) -> ImageTexture:
	var img := _img_rgba()
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(seed_, 0.2)
	var holes := _noise(seed_ + 7, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cuts := []
	for i in 16:
		cuts.append(rng.randi_range(52, 63))
	for x in 64:
		var bottom: int = cuts[x / 4] - absi(x % 4 - 2)
		var fold := 0.5 + 0.5 * sin(x * 0.55 + 0.6 * sin(x * 0.21))
		for y in bottom:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			# moth-eaten: holes grow toward the hem
			if y > 38 and holes.get_noise_2d(x, y) > 0.55 - wear * float(y - 38) / 40.0:
				continue
			var c := cloth * (0.5 + 0.45 * fold + 0.3 * (v - 0.5))
			if x < 3 or x > 60 or (y > bottom - 5):
				c = trim * (0.6 + 0.4 * v) * (0.7 + 0.3 * fold)
			img.set_pixel(x, y, Color(_quant(Color(c.r, c.g, c.b), 12.0), 1.0))
	return ImageTexture.create_from_image(img)

## Tattered heraldic banner with an emblem (mode "cutout"; map the full 0..1 UV on a quad).
static func banner(cloth := Color(0.35, 0.05, 0.06), trim := Color(0.55, 0.42, 0.2), seed_ := 3) -> ImageTexture:
	var img := _img_rgba()
	img.fill(Color(0, 0, 0, 0))
	var n := _noise(seed_, 0.25)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var cuts := []
	for i in 8:
		cuts.append(rng.randi_range(44, 63))
	for x in 64:
		var bottom: int = cuts[x / 8] - absi(x % 8 - 4)   # ragged, torn hem
		for y in bottom:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var c := cloth * (0.65 + 0.5 * v)
			if x < 3 or x > 60 or (y > 3 and y < 6):
				c = trim * (0.7 + 0.4 * v)
			# emblem: a downward sword inside a ring
			var d := Vector2(x - 32, y - 26).length()
			if (d > 10.0 and d < 12.5) or (absi(x - 32) <= 1 and y > 12 and y < 44) or (absi(y - 20) <= 1 and absi(x - 32) < 7):
				c = trim * (0.8 + 0.3 * v)
			if y < 2:
				c = Color(0.1, 0.09, 0.08)   # rod
			img.set_pixel(x, y, _quant(Color(c.r, c.g, c.b), 12.0))
			img.set_pixel(x, y, Color(img.get_pixel(x, y), 1.0))
	return ImageTexture.create_from_image(img)

## Matted fur (rats, wolves): streaky strands in a dark base color.
static func fur(base := Color(0.25, 0.21, 0.18), seed_ := 61) -> ImageTexture:
	var img := _img()
	var n := _noise(seed_, 0.06)
	var streak := _noise(seed_ + 1, 0.9)
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var st := 0.5 + 0.5 * streak.get_noise_2d(x * 0.25, y * 2.0)
			var c := base * (0.55 + 0.45 * v + 0.35 * (st - 0.5))
			if st > 0.82:
				c = c * 0.55   # clumps
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

## Pale, sickly skin with veins and blotches (undead, grotesque creatures).
static func skin(base := Color(0.62, 0.56, 0.5), seed_ := 71) -> ImageTexture:
	var img := _img()
	var n := _noise(seed_, 0.08)
	var veins := _noise(seed_ + 3, 0.18)
	veins.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var r := 0.5 + 0.5 * veins.get_noise_2d(x, y)
			var c := base * (0.75 + 0.35 * v)
			if r > 0.86:
				c = c.lerp(Color(0.35, 0.22, 0.3), 0.6)
			if v < 0.22:
				c = c.lerp(Color(0.3, 0.32, 0.2), 0.5)   # rot
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

## Rows of book spines (libraries, archives): two rows per tile, spines of random width, height
## and faded colors, gilt bands, dark gaps. `faded` 0..1 washes them toward grey dust.
static func book_spines(seed_ := 91, faded := 0.0) -> ImageTexture:
	var img := _img()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var n := _noise(seed_, 0.3)
	var cols := [Color(0.35, 0.1, 0.08), Color(0.12, 0.2, 0.12), Color(0.1, 0.12, 0.25), Color(0.4, 0.3, 0.16), Color(0.22, 0.14, 0.1), Color(0.3, 0.28, 0.24)]
	for row in 2:
		var y0 := row * 32
		var x := 0
		while x < 64:
			var w := rng.randi_range(3, 6)
			var top := y0 + rng.randi_range(2, 9)
			var c: Color = cols[rng.randi() % cols.size()]
			c = c.lerp(Color(0.33, 0.32, 0.3), faded * rng.randf_range(0.6, 1.0))
			var band := rng.randi_range(top + 3, y0 + 20)
			for xx in range(x, mini(x + w, 64)):
				for y in range(y0, y0 + 32):
					var v := 0.5 + 0.5 * n.get_noise_2d(xx, y)
					var p := Color(0.03, 0.025, 0.02)
					if y >= top and y < y0 + 30 and xx < x + w - 1 and xx < 64:
						p = c * (0.7 + 0.5 * v)
						if xx == x:
							p = p * 0.6   # spine edge shadow
						if y == band or y == band + 2:
							p = Color(0.6, 0.48, 0.22).lerp(Color(0.35, 0.34, 0.32), faded) * (0.6 + 0.4 * v)
					elif y >= y0 + 30:
						p = Color(0.22, 0.15, 0.1) * (0.8 + 0.3 * v)   # shelf board
					img.set_pixel(xx, y, _quant(p, 12.0))
			x += w
	return ImageTexture.create_from_image(img)

## Pale ash / dust with darker flecks (ash statues, dust-covered floors and cloth).
static func ash(base := Color(0.5, 0.48, 0.45), seed_ := 97) -> ImageTexture:
	var img := _img()
	var n := _noise(seed_, 0.12)
	var m := _noise(seed_ + 1, 0.6)
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var f := m.get_noise_2d(x, y)
			var c := base * (0.75 + 0.35 * v)
			if f > 0.55:
				c = c * 0.55
			elif f < -0.6:
				c = c * 1.15
			img.set_pixel(x, y, _quant(c, 12.0))
	return ImageTexture.create_from_image(img)

# ---------------- crypt set (PS1Crypt) ----------------
# Painted, not noisy: each texture uses 3-4 flat value bands (light edge, face, shade, joint),
# so it still reads at PS1 resolution. 64 or 128 px, seamless.

static func _fill(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	var s := img.get_width()
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			img.set_pixel(posmod(xx, s), posmod(yy, s), c)

## A painted stone block: face `pal[tone]`, a worn lit lip broken by chips, a shaded foot,
## knocked-off corners and, on some blocks, damp or soot creeping in. `pal` goes from light (0)
## to the joint color (4).
static func _block(img: Image, x: int, y: int, w: int, h: int, pal: Array, rng: RandomNumberGenerator, tone: int) -> void:
	var face: Color = pal[tone]
	var lit: Color = pal[maxi(tone - 1, 0)]
	var shade: Color = pal[mini(tone + 1, 3)]
	_fill(img, x, y, w, h, face)
	_fill(img, x, y + h - 3, w, 3, shade)
	_fill(img, x + w - 2, y + 2, 2, h - 2, shade)
	# worn lip along the top and left edges, broken in places
	var at := 1
	while at < w - 3:
		var run := rng.randi_range(5, 16)
		if rng.randf() < 0.72:
			_fill(img, x + at, y, mini(run, w - 2 - at), 1 + int(rng.randf() < 0.45), lit)
		at += run + rng.randi_range(0, 3)
	_fill(img, x, y + 2, 1, h - 6, lit)
	# knocked-off corners and a bite out of an edge
	for c in rng.randi_range(1, 3):
		var cx := x if rng.randf() < 0.5 else x + w - 5
		var cy := y if rng.randf() < 0.5 else y + h - 4
		_fill(img, cx, cy, 5, 2, pal[4])
		_fill(img, cx + (0 if cx == x else 2), cy + (2 if cy == y else -2), 3, 2, pal[4])
	if rng.randf() < 0.5:
		_fill(img, x + rng.randi_range(6, maxi(w - 12, 7)), y + h - 2, rng.randi_range(3, 8), 2, pal[4])
	# damp rising from the foot or soot hanging from the top: one broad ragged patch
	if rng.randf() < 0.55:
		var from_top := rng.randf() < 0.45
		var pw := rng.randi_range(w / 3, w * 3 / 4)
		var px := x + rng.randi_range(1, maxi(w - pw - 1, 2))
		var deep := rng.randi_range(h / 4, h * 2 / 3)
		for i in deep:
			var k := 1.0 - float(i) / deep
			var run := maxi(int(pw * sqrt(k)) + rng.randi_range(-3, 1), 1)
			var row := y + i if from_top else y + h - 1 - i
			_fill(img, px + (pw - run) / 2 + (i / 5) % 3, row, run, 1, shade)

static func _masonry(seed_: int, base: Color, courses: Array, min_w: int, max_w: int, joint: int, cracks: float,
		contrast := 1.0) -> ImageTexture:
	var img := _img(128)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var pal := [base * 1.42, base * 1.06, base * 0.8, base * 0.58, base * 0.3]
	if contrast != 1.0:   # quieter floors: pull every band toward the face value
		for i in pal.size():
			pal[i] = (base * 0.84).lerp(pal[i], contrast)
	img.fill(pal[4])
	var y := 0
	var last := -1
	for h: int in courses:
		var x := rng.randi_range(0, 60)
		var left := 128
		while left > 0:
			var w := mini(rng.randi_range(min_w, max_w), left)
			if left - w < min_w * 2 / 3:
				w = left
			# neighbors never share a tone: big light and dark blocks, not one grey wall
			var roll := rng.randf()
			var tone := 1 if roll < 0.4 else (2 if roll < 0.75 else 3)
			if tone == last:
				tone = 1 + (tone % 3)
			last = tone
			var sag := rng.randi_range(0, 2)
			_block(img, x, y + sag, w - joint, h - joint - sag, pal, rng, tone)
			if rng.randf() < cracks:
				var cx := x + rng.randi_range(6, maxi(w - 8, 7))
				for i in h - joint:
					cx += rng.randi_range(-1, 1)
					_fill(img, cx, y + i, 1, 1, pal[4])
			x += w
			left -= w
		y += h
	return ImageTexture.create_from_image(img)

## Cool blue-grey crypt ashlar, 128 px: uneven courses of blocks in clearly different values,
## worn lips, broken corners, painted damp and soot. No grain. `contrast` < 1 quiets it (for walls
## the camera gets close to).
static func crypt_stone(seed_ := 5, base := Color(0.34, 0.35, 0.39), contrast := 1.0) -> ImageTexture:
	return _masonry(seed_, base, [36, 28, 34, 30], 30, 58, 3, 0.16, contrast)

## Crypt paving, 128 px: irregular flagstones of different values, broken and cracked.
static func crypt_floor(seed_ := 11, base := Color(0.3, 0.31, 0.34)) -> ImageTexture:
	return _masonry(seed_, base, [34, 26, 38, 30], 22, 46, 2, 0.4)

## Painted robe for carved figures, 128 px, mapped on the front of PS1Crypt.faceless_figure()
## (top of the image = top of the head): deep vertical folds with a lit ridge, shadow under the
## chin, mantle and hands, grime climbing from the hem. The face area stays blank.
static func robe_stone(base := Color(0.5, 0.49, 0.5), seed_ := 23) -> ImageTexture:
	var img := _img(128)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var pal := [base * 1.25, base, base * 0.76, base * 0.54, base * 0.36]
	img.fill(pal[1])
	# x 64 = middle of the figure; y 0 = top, 127 = feet
	for f: Array in [[34, 52, 5], [48, 66, 4], [62, 74, 7], [78, 60, 5], [92, 50, 6]]:
		var fx: int = f[0]
		var top: int = f[1]
		var fw: int = f[2]
		for y in range(top, 128):
			var t := float(y - top) / (127 - top)
			var w := maxi(int(roundf(fw * (0.25 + 0.75 * t))), 1)
			var x := fx + int(roundf((fx - 64) * 0.22 * t))
			_fill(img, x, y, w, 1, pal[3] if t > 0.12 else pal[2])
			_fill(img, x - maxi(w / 2, 1), y, maxi(w / 2, 1), 1, pal[0])
			_fill(img, x + w, y, 2, 1, pal[2])
	# mantle edge across the chest and its shadow
	for x in range(26, 103):
		var y := 44 - int(absf(x - 64) * 0.18)
		_fill(img, x, y, 1, 2, pal[0])
		_fill(img, x, y + 2, 1, 4, pal[3])
	# shadow under the chin and under the joined hands
	_fill(img, 48, 27, 32, 3, pal[3])
	_fill(img, 54, 30, 20, 2, pal[2])
	for i in 9:
		_fill(img, 46 + i * 2, 56 + i, maxi(36 - i * 4, 2), 1, pal[3])
	# grime climbing from the hem, ragged
	for x in range(0, 128, 3):
		var h := 8 + rng.randi_range(0, 14)
		_fill(img, x, 128 - h, 3, h, pal[3])
		_fill(img, x, 128 - h / 2, 3, h / 2, pal[4])
	# runs of old water from the shoulders
	for i in 6:
		var x := rng.randi_range(22, 104)
		if x > 46 and x < 80:
			continue
		_fill(img, x, rng.randi_range(36, 60), 2, rng.randi_range(18, 40), pal[2])
	return ImageTexture.create_from_image(img)

## Smooth dressed stone for effigies and mouldings, 64 px: long vertical chisel planes.
static func carved_stone(base := Color(0.5, 0.5, 0.52), seed_ := 3) -> ImageTexture:
	var img := _img(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	img.fill(base)
	for i in 7:
		var x := rng.randi_range(0, 63)
		var y := rng.randi_range(0, 63)
		var w := rng.randi_range(3, 7)
		var h := rng.randi_range(16, 36)
		_fill(img, x, y, w, h, base * 0.84)
		_fill(img, x + w, y + 2, 1, h - 4, base * 1.14)
	for i in 5:
		_fill(img, rng.randi_range(0, 63), rng.randi_range(0, 63), rng.randi_range(3, 6), 2, base * 0.66)
	return ImageTexture.create_from_image(img)

## Burial shroud, 64 px: slanted wraps of old linen, each with a lit lip and a shadow.
static func shroud(base := Color(0.55, 0.51, 0.43)) -> ImageTexture:
	var img := _img(64)
	for y in 64:
		for x in 64:
			var t := posmod(y * 1 + x / 2 + (3 if (x / 32) % 2 == 0 else 0), 16)
			var k := 1.18 if t < 3 else (1.0 if t < 10 else (0.78 if t < 14 else 0.52))
			img.set_pixel(x, y, base * k)
	return ImageTexture.create_from_image(img)

## Gnarled root bark, 64 px: vertical ridges and furrows.
static func root_bark(base := Color(0.27, 0.22, 0.17), seed_ := 7) -> ImageTexture:
	var img := _img(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	img.fill(base)
	var x := 0
	while x < 64:
		var w := rng.randi_range(5, 10)
		var phase := rng.randf() * TAU
		for y in 64:
			var off := int(round(sin(TAU * y / 64.0 + phase) * 2.0))
			_fill(img, x + off, y, 2, 1, base * 1.4)
			_fill(img, x + off + w - 2, y, 2, 1, base * 0.45)
			_fill(img, x + off + w - 4, y, 2, 1, base * 0.75)
		x += w
	return ImageTexture.create_from_image(img)

## Settled grave ash, 64 px: soft wind-laid crescents (no grain).
static func grave_ash(base := Color(0.46, 0.45, 0.46), seed_ := 13) -> ImageTexture:
	var img := _img(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	img.fill(base)
	for i in 16:
		var x := rng.randi_range(0, 63)
		var y := rng.randi_range(0, 63)
		var w := rng.randi_range(10, 22)
		for dx in w:
			var dy := int(round(sin(PI * dx / float(w)) * 3.0))
			_fill(img, x + dx, y - dy, 1, 2, base * 1.2)
			_fill(img, x + dx, y - dy + 2, 1, 2, base * 0.82)
	return ImageTexture.create_from_image(img)

## Old bone, 64 px.
static func bone(base := Color(0.62, 0.57, 0.46)) -> ImageTexture:
	var img := _img(64)
	img.fill(base)
	for i in 8:
		_fill(img, (i * 23) % 64, (i * 41) % 64, 3, 14, base * 0.72)
		_fill(img, (i * 37 + 9) % 64, (i * 17 + 30) % 64, 6, 3, base * 0.5)
		_fill(img, (i * 11 + 4) % 64, (i * 29 + 7) % 64, 2, 10, base * 1.15)
	return ImageTexture.create_from_image(img)

## Weathered grey door planks, 64 px, with sawn joints and nail heads.
static func door_wood(base := Color(0.34, 0.33, 0.33), seed_ := 17) -> ImageTexture:
	var img := _img(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in 4:
		var x := i * 16
		var c := base * (1.0 if i % 2 == 0 else 0.86)
		_fill(img, x, 0, 16, 64, c)
		_fill(img, x, 0, 2, 64, base * 0.42)
		_fill(img, x + 2, 0, 1, 64, base * 1.25)
		for k in 3:
			var gx := x + rng.randi_range(5, 13)
			_fill(img, gx, rng.randi_range(0, 63), 1, rng.randi_range(14, 30), base * 0.68)
		_fill(img, x + 8, 6 + (i % 2) * 2, 2, 2, base * 0.42)
		_fill(img, x + 8, 50 - (i % 2) * 2, 2, 2, base * 0.42)
	return ImageTexture.create_from_image(img)

## Dark iron with rust blooms, 64 px.
static func rusty_iron(base := Color(0.2, 0.18, 0.18), seed_ := 19) -> ImageTexture:
	var img := _img(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	img.fill(base)
	for y in 4:
		_fill(img, 0, y * 16, 64, 2, base * 1.5)
		_fill(img, 0, y * 16 + 13, 64, 3, base * 0.6)
	for i in 14:
		var x := rng.randi_range(0, 63)
		var y := rng.randi_range(0, 63)
		for k in 4:
			_fill(img, x + absi(k - 1), y + k, rng.randi_range(3, 7), 1, Color(0.33, 0.19, 0.12))
	return ImageTexture.create_from_image(img)

## Candle wax, 64 px: pale with long drips.
static func wax(base := Color(0.72, 0.63, 0.44)) -> ImageTexture:
	var img := _img(64)
	img.fill(base)
	for i in 10:
		var x := (i * 13) % 64
		var h := 10 + (i * 29) % 34
		_fill(img, x, 0, 3, h, base * 1.18)
		_fill(img, x + 3, 0, 1, h - 3, base * 0.74)
	return ImageTexture.create_from_image(img)

## Trodden earth with clods and pale grit, 64 px, 4 values.
static func earth(base := Color(0.27, 0.2, 0.13), seed_ := 29) -> ImageTexture:
	var img := _img()
	var n := _noise(seed_, 0.09)
	var fine := _noise(seed_ + 1, 0.23)
	var pal := [base.darkened(0.35), base, base.lightened(0.14), base.lightened(0.34)]
	for y in 64:
		for x in 64:
			var v := n.get_noise_2d(x, y)
			var c: Color = pal[0] if v < -0.2 else (pal[1] if v < 0.2 else pal[2])
			if fine.get_noise_2d(x, y) > 0.42:
				c = pal[3]
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

## Cutout decal, 64 px, ordered-dither edges (no soft alpha): kind "blot" (moss, damp, ash
## patch), "streak" (soot licking up a wall from the bottom edge) or "crack" (branching lines).
static func stain(kind := "blot", base := Color(0.08, 0.07, 0.07), seed_ := 31) -> ImageTexture:
	const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var img := _img_rgba()
	img.fill(Color(0, 0, 0, 0))
	var pal := [base.darkened(0.3), base, base.lightened(0.18)]
	if kind == "crack":
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		var walks := [[Vector2(2, 34), 0.0, 62], [Vector2(24, 32), -1.0, 26], [Vector2(38, 36), 1.1, 24], [Vector2(46, 30), -0.7, 16]]
		for w in walks:
			var p: Vector2 = w[0]
			var a: float = w[1]
			for i in w[2]:
				a = lerpf(a, w[1], 0.3) + rng.randf_range(-0.6, 0.6)
				p += Vector2(cos(a), sin(a))
				var q := Vector2i(p.floor())
				if q.x >= 0 and q.x < 63 and q.y >= 0 and q.y < 63:
					img.set_pixelv(q, pal[0])
					img.set_pixelv(q + Vector2i(0, 1), pal[2])
					if i < w[2] / 2:
						img.set_pixelv(q - Vector2i(0, 1), pal[0])
		return ImageTexture.create_from_image(img)
	var n := _noise(seed_, 0.085)
	for y in 64:
		for x in 64:
			var u := (x - 31.5) / 32.0
			var v := (y - 31.5) / 32.0
			var k := 1.0 - sqrt(u * u + v * v)
			if kind == "streak":
				var up := (63 - y) / 63.0   # 0 at the bottom
				k = (1.0 - up) * 1.1 - absf(u) / (0.35 + up * 0.55) * 0.55 + 0.12 * (1.0 - absf(u))
			# a solid core with a narrow ragged rim: a wide dithered area turns into noise when
			# several decals are seen edge on down a corridor
			var d := (k * 1.5 + n.get_noise_2d(x, y * (0.45 if kind == "streak" else 1.0)) * 0.8 - 0.5) * 3.0 + 0.5
			if absf(u) > 0.93 or (kind != "streak" and absf(v) > 0.93):
				continue
			if d > (BAYER[(y % 4) * 4 + x % 4] + 0.5) / 16.0:
				var t := n.get_noise_2d(x * 2.3 + 40.0, y * 2.3)
				img.set_pixel(x, y, pal[0] if t < -0.15 else (pal[1] if t < 0.25 else pal[2]))
	return ImageTexture.create_from_image(img)

## Front plate of a headstone: carved lines of lettering that someone scraped away with a blade
## (the names are gone, only strokes and gouges are left). Map the full 0..1 UV on the plate.
static func epitaph(base := Color(0.4, 0.42, 0.5), seed_ := 37) -> ImageTexture:
	var img := _img()
	var n := _noise(seed_, 0.09)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x, y)
			var k := 0.82 if v < 0.45 else (1.0 if v < 0.68 else 1.12)
			img.set_pixel(x, y, base * Color(k, k, k, 1.0))
	var dark := base * Color(0.42, 0.42, 0.45, 1.0)
	var lit := base * Color(1.45, 1.45, 1.45, 1.0)
	# three rows of glyph-like cuts (never real letters)
	for row in 3:
		var y0 := 10 + row * 15
		var x := 8 + rng.randi_range(0, 4)
		while x < 54:
			var h := rng.randi_range(6, 8)
			_fill(img, x, y0, 2, h, dark)
			_fill(img, x + 2, y0 + 1, 1, h - 1, lit)
			if rng.randf() < 0.6:
				_fill(img, x, y0 + rng.randi_range(0, h - 2), 5, 2, dark)
			x += rng.randi_range(6, 9)
	# the scraping: long slanted gouges through the rows, pale where the stone is fresh
	for i in 9:
		var p := Vector2(rng.randf_range(4, 46), 9 + (i % 3) * 15 + rng.randf_range(-1, 7))
		var d := Vector2(1.0, rng.randf_range(-0.28, 0.28)).normalized()
		for j in rng.randi_range(12, 24):
			var q := Vector2i(p + d * j)
			if q.x >= 0 and q.x < 63 and q.y >= 0 and q.y < 62:
				_fill(img, q.x, q.y, 2, 1, lit)
				_fill(img, q.x, q.y + 1, 2, 1, dark)
	return ImageTexture.create_from_image(img)

## Weathered cloth with torn holes and a frayed edge, for PS1Banner (alpha = holes). The cloth
## runs along +U from the pole (u = 0) to the torn tail (u = 1).
static func tatters(cloth := Color(0.1, 0.1, 0.16), seed_ := 43) -> ImageTexture:
	var img := _img_rgba()
	var n := _noise(seed_, 0.07)
	var holes := _noise(seed_ + 1, 0.11)
	for y in 64:
		for x in 64:
			var v := 0.5 + 0.5 * n.get_noise_2d(x * 0.6, y * 2.0)
			var k := 0.72 if v < 0.42 else (1.0 if v < 0.66 else 1.25)
			var c := Color(cloth.r * k, cloth.g * k, cloth.b * k, 1.0)
			if y < 3 or y > 60:
				c = Color(cloth.r * 1.6, cloth.g * 1.6, cloth.b * 1.6, 1.0)   # worn hem catches light
			if x > 20 and holes.get_noise_2d(x, y) > 0.52 - 0.4 * float(x - 20) / 44.0:
				c.a = 0.0
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)
