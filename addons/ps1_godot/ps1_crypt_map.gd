## Turns a grid floor plan into a vaulted crypt shell: floor, walls, pointed doorways, burial
## niches set into walls, plinths, cornices, pilasters, rib vaults over rooms, barrel vaults over
## corridors and the ceiling colliders that keep a third-person camera indoors. It only builds the
## architecture; lights, props and gameplay are yours (ask wall_list() where the walls are).
##
##   var m := PS1CryptMap.new()
##   m.add_cells([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)])   # floor, `cell` meters each
##   m.add_edge(Vector2i(0, 0), 3, "arch")        # pointed doorway on the west edge
##   m.add_room(Rect2i(1, -1, 3, 3), 3.6, 1.8)    # these cells get a tall rib vault
##   m.close_open_edges()                         # plain walls wherever the floor just stops
##   var g := PS1Crypt.new()
##   m.build_floor(g)
##   m.build_walls(g)
##   m.build_vaults(g)
##   add_child(g.build(materials))
##
## Cells are Vector2i(x, z), centered on (x * cell, z * cell). Edge directions: 0 = -Z, 1 = +X,
## 2 = +Z, 3 = -X. Edge kinds: "wall", "niche" (a burial niche recessed outward), "arch"
## (pointed doorway), "gap" (nothing, but no automatic wall either).
## Surfaces used: "stone" (walls), "floor", "vault", "rib" (vault ribs), "trim" (plinths and
## cornices), "arch" (door frames),
## plus those of PS1Crypt.burial_niche().
class_name PS1CryptMap
extends RefCounted

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var cell := 2.0
## Walls straddle the cell edge, so they reach half this into the floor.
var wall_thickness := 0.5
var corridor_spring := 2.6
var corridor_rise := 0.95
var door_span := 1.4
var door_spring := 2.0
## Pilasters between wall sections (0 = none): how far they stick out.
var pilaster_depth := 0.12

var floors := {}        # Vector2i -> true
var edges := {}         # Vector3i(x2, z2, horizontal) -> {kind, cells: Array, dirs: Array}
var rooms: Array[Dictionary] = []

func add_cells(list: Array) -> PS1CryptMap:
	for c: Vector2i in list:
		floors[c] = true
	return self

## Sets what stands on one edge of a cell. Setting it again from either side replaces it.
func add_edge(c: Vector2i, dir: int, kind := "wall") -> PS1CryptMap:
	var k := _key(c, dir)
	if not edges.has(k):
		edges[k] = {kind = kind, cell = c, dir = posmod(dir, 4)}
	else:
		edges[k].kind = kind
	return self

func edge_kind(c: Vector2i, dir: int) -> String:
	var e = edges.get(_key(c, dir))
	return "" if e == null else e.kind

func _key(c: Vector2i, dir: int) -> Vector3i:
	var d := DIRS[posmod(dir, 4)]
	return Vector3i(c.x * 2 + d.x, c.y * 2 + d.y, 0)

## Walls on every floor edge that has no floor beyond it and no edge of its own yet.
func close_open_edges() -> PS1CryptMap:
	for c: Vector2i in floors:
		for d in 4:
			if not floors.has(c + DIRS[d]) and not edges.has(_key(c, d)):
				add_edge(c, d, "wall")
	return self

## Cells inside `rect` (in cells) share one tall ceiling: vault springing at `spring`, crown
## `rise` above it, split in `bays` (x, z) rib vaults. opening = skylight hole (meters) in the
## middle bay.
func add_room(rect: Rect2i, spring := 3.6, rise := 1.7, bays := Vector2i.ONE, opening := Vector2.ZERO) -> PS1CryptMap:
	rooms.append({rect = rect, spring = spring, rise = rise, bays = bays, opening = opening})
	return self

func room_of(c: Vector2i) -> int:
	for i in rooms.size():
		if (rooms[i].rect as Rect2i).has_point(c):
			return i
	return -1

func spring_at(c: Vector2i) -> float:
	var r := room_of(c)
	return corridor_spring if r < 0 else float(rooms[r].spring)

## Height walls need under the ceiling of this cell (crown plus a little).
func top_at(c: Vector2i) -> float:
	var r := room_of(c)
	if r < 0:
		return corridor_spring + corridor_rise + 0.15
	return float(rooms[r].spring) + float(rooms[r].rise) + 0.15

func world(c: Vector2i) -> Vector3:
	return Vector3(c.x * cell, 0, c.y * cell)

## Every visible wall face: {pos (floor point on the face), out (into the room), rot_y (turns +Z
## to `out`), kind, cell, dir, height, spring, room, void_behind}.
func wall_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in edges:
		var e: Dictionary = edges[k]
		var c: Vector2i = e.cell
		var d: int = e.dir
		var other := c + DIRS[d]
		var sides := []
		if floors.has(c):
			sides.append([c, d])
		if floors.has(other):
			sides.append([other, (d + 2) % 4])
		for s in sides:
			var sc: Vector2i = s[0]
			var sd: int = s[1]
			var n := Vector3(-DIRS[sd].x, 0, -DIRS[sd].y)
			out.append({
				pos = world(sc) - n * (cell * 0.5 - wall_thickness * 0.5), out = n,
				rot_y = atan2(n.x, n.z), kind = e.kind, cell = sc, dir = sd,
				height = top_at(sc), spring = spring_at(sc), room = room_of(sc),
				void_behind = not floors.has(sc + DIRS[sd]),
			})
	out.sort_custom(func(a, b): return Vector3i(a.cell.x, a.cell.y, a.dir) < Vector3i(b.cell.x, b.cell.y, b.dir))
	return out

## Floor slab per cell. `holes` (Rect2 in XZ) stay open for PS1Crypt.floor_grate().
func build_floor(g: PS1Crypt, holes: Array = [], filter := Callable()) -> void:
	g.surface("floor")
	for c: Vector2i in floors:
		if filter.is_valid() and not filter.call(c):
			continue
		var p := world(c)
		var mine := []
		var r := Rect2(p.x - cell * 0.5, p.z - cell * 0.5, cell, cell)
		for h: Rect2 in holes:
			if h.intersects(r):
				mine.append(h)
		g.floor_slab(p, Vector2(cell, cell), mine)

## Walls, niches, doorways and mouldings. `filter` (cell -> bool) picks the cells to build, so a
## big map can be split in several meshes.
func build_walls(g: PS1Crypt, filter := Callable()) -> void:
	for k in edges:
		var e: Dictionary = edges[k]
		if e.kind == "gap" or (filter.is_valid() and not filter.call(e.cell)):
			continue
		_edge_geometry(g, e)
	_height_steps(g, filter)

func _edge_geometry(g: PS1Crypt, e: Dictionary) -> void:
	var c: Vector2i = e.cell
	var d: int = e.dir
	var other := c + DIRS[d]
	var h := 0.0
	for s: Vector2i in [c, other]:
		if floors.has(s):
			h = maxf(h, top_at(s))
	if h <= 0.0:
		return
	var n := Vector3(DIRS[d].x, 0, DIRS[d].y)   # from c toward the edge
	var mid := world(c) + n * cell * 0.5
	var yaw := atan2(-n.x, -n.z)
	var keep := g.xform
	g.xform = keep * Transform3D(Basis(Vector3.UP, yaw), mid)   # +Z looks into c
	var t := wall_thickness
	match String(e.kind):
		"arch":
			g.surface("stone")
			g.portal(Vector3.ZERO, cell, h, door_span, door_spring, t, 5)
		"niche":
			var nh := minf(2.9, spring_at(c))
			g.burial_niche(Vector3(0, 0, t * 0.5), cell, nh, 0.8 + t * 0.5, 0.0, 3, c.x * 31 + c.y * 7 + d,
				7 if (c.x + c.y + d) % 3 != 0 else 5)
			g.surface("stone")
			g.box(Vector3(0, (nh + h) * 0.5, 0), Vector3(cell, h - nh, t))
		_:
			g.surface("stone")
			g.box(Vector3(0, h * 0.5, 0), Vector3(cell, h, t))
	g.xform = keep
	# mouldings on each face that looks at a floor cell
	for s in [[c, 1.0], [other, -1.0]]:
		if not floors.has(s[0]):
			continue
		var face: float = s[1]
		var spring := spring_at(s[0])
		g.xform = keep * Transform3D(Basis(Vector3.UP, yaw + (0.0 if face > 0.0 else PI)), mid)
		var z := t * 0.5
		if e.kind == "arch":
			g.surface("arch")
			g.arch(Vector3(0, 0, z + 0.03), door_span + 0.02, door_spring, 0.17, 0.16, 5)
			g.surface("trim")
			for x: float in [-1.0, 1.0]:
				g.box(Vector3(x * (door_span * 0.5 + 0.11), door_spring, z + 0.06), Vector3(0.28, 0.16, 0.18), 0.0, true, false)
		elif e.kind == "wall":
			g.surface("trim")
			g.box(Vector3(0, 0.17, z + 0.04), Vector3(cell, 0.34, 0.1), 0.0, false, false)
		g.surface("trim")
		if e.kind != "arch":   # a cornice would cross the doorway
			g.box(Vector3(0, spring - 0.08, z + 0.05), Vector3(cell, 0.14, 0.1), 0.0, true, false)
		if pilaster_depth > 0.0 and e.kind != "arch":
			g.surface("stone")
			g.box(Vector3(-cell * 0.5, spring * 0.5, z + pilaster_depth * 0.5), Vector3(0.3, spring, pilaster_depth), 0.0, false, false)
			g.surface("trim")
			g.box(Vector3(-cell * 0.5, 0.2, z + pilaster_depth * 0.5 + 0.03), Vector3(0.42, 0.4, pilaster_depth + 0.06), 0.0, false, false)
			g.box(Vector3(-cell * 0.5, spring - 0.1, z + pilaster_depth * 0.5 + 0.03), Vector3(0.42, 0.2, pilaster_depth + 0.06), 0.0, true, false)
		g.xform = keep

## Where an open passage joins two ceilings of different height, close the step above the low one.
func _height_steps(g: PS1Crypt, filter: Callable) -> void:
	for c: Vector2i in floors:
		if filter.is_valid() and not filter.call(c):
			continue
		for d in 4:
			var o := c + DIRS[d]
			if not floors.has(o) or edges.has(_key(c, d)):
				continue
			var lo := top_at(o)
			var hi := top_at(c)
			if hi - lo < 0.05:
				continue
			var n := Vector3(DIRS[d].x, 0, DIRS[d].y)
			var keep := g.xform
			g.xform = keep * Transform3D(Basis(Vector3.UP, atan2(-n.x, -n.z)), world(c) + n * cell * 0.5)
			var from := spring_at(o)
			g.surface("stone")
			g.box(Vector3(0, (from + hi) * 0.5, 0), Vector3(cell, hi - from, 0.2), 0.0, true, false)
			g.surface("trim")
			g.box(Vector3(0, from, 0.14), Vector3(cell, 0.2, 0.1), 0.0, true, false)
			g.xform = keep

## Rib vaults over rooms, barrel vaults (a rib at every cell joint) over corridors.
func build_vaults(g: PS1Crypt, filter := Callable()) -> void:
	for c: Vector2i in floors:
		if room_of(c) >= 0 or (filter.is_valid() and not filter.call(c)):
			continue
		var open: Array[bool] = []
		for d in 4:
			open.append(floors.has(c + DIRS[d]) and edge_kind(c, d) in ["", "gap"])
		var along_x := open[1] or open[3]
		var along_z := open[0] or open[2]
		g.surface("vault")
		if along_x and along_z:
			g.ribbed_vault(world(c), Vector2(cell, cell), corridor_spring, corridor_rise, Vector2.ZERO, 4, 0.14, 0)
		else:
			# doorways alone give the direction of a one-cell corridor
			if not along_x and not along_z:
				along_x = edge_kind(c, 1) == "arch" or edge_kind(c, 3) == "arch"
			g.barrel_vault(world(c), Vector2(cell, cell), corridor_spring, corridor_rise, along_x, 6, 0.16)
	for r in rooms:
		var rect: Rect2i = r.rect
		if filter.is_valid() and not filter.call(rect.position):
			continue
		var size := Vector2(rect.size) * cell
		var origin := Vector3((rect.position.x - 0.5) * cell, 0, (rect.position.y - 0.5) * cell)
		var bays: Vector2i = r.bays
		var bay := size / Vector2(bays)
		for i in bays.x:
			for j in bays.y:
				var mid := origin + Vector3((i + 0.5) * bay.x, 0, (j + 0.5) * bay.y)
				var hole: Vector2 = r.opening if Vector2i(i, j) == bays / 2 else Vector2.ZERO
				g.surface("vault")
				var big := maxf(bay.x, bay.y) > 10.0
				g.ribbed_vault(mid, bay, r.spring, r.rise, hole, 14 if big else 8, 0.45 if big else 0.24, 15)

## Invisible ceiling (keeps the camera spring arm indoors). Add it next to the built meshes.
func ceiling_body() -> StaticBody3D:
	var body := StaticBody3D.new()
	for c: Vector2i in floors:
		var r := room_of(c)
		var y := corridor_spring + corridor_rise * 0.75 if r < 0 else float(rooms[r].spring) + float(rooms[r].rise) * 0.55
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(cell, 0.2, cell)
		cs.shape = bs
		cs.position = world(c) + Vector3(0, y + 0.1, 0)
		body.add_child(cs)
	return body
