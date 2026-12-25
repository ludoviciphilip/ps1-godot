## Stone sockets that show the progress of a PS1Sequence: one iron-rimmed hollow per step, which
## fills with embers when that step has been done right, goes dark when the sequence resets and
## stays lit once solved (also right after loading a save). It only reads the sequence.
##
##   var s := PS1SequenceSockets.new()
##   add_child(s)
##   s.add_socket(Vector3(0, 3.0, 0))              # step 1; faces +Z
##   s.add_socket(Vector3(-0.6, 2.0, 0), door.left)  # step 2, mounted on another node
##   s.add_socket(Vector3(0.6, 2.0, 0))
##   s.follow(my_sequence)
class_name PS1SequenceSockets
extends Node3D

@export var radius := 0.38
@export var ember := Color(1.0, 0.46, 0.1)
## Seconds a socket takes to catch fire.
@export var kindle := 0.9
## Strength of the warm glow painted around a lit socket (0 = none).
@export var halo := 0.55
@export var ring_material: Material

var sockets: Array[Node3D] = []
var _sequence: PS1Sequence
var _lit := 0

## A new socket at `pos` (facing +Z) under `parent` (default: this node). Returns its node.
func add_socket(pos: Vector3, parent: Node3D = null) -> Node3D:
	if ring_material == null:
		ring_material = PS1.material(PS1Textures.rusty_iron(), Color(1.25, 1.15, 1.05))
	var root := Node3D.new()
	root.name = "Socket%d" % sockets.size()
	root.position = pos
	(parent if parent else self).add_child(root)
	var g := PS1Gothic.new()
	g.surface("ring")
	var n := 12
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		g.limb(Vector3(cos(a), sin(a), 0) * radius + Vector3(0, 0, 0.05), Vector3(cos(b), sin(b), 0) * radius + Vector3(0, 0, 0.05), radius * 0.17, radius * 0.17, 5)
	g.surface("hollow")
	g.rose(Vector3(0, 0, 0.012), radius, n)
	var mi := g.build({ring = ring_material, hollow = PS1.make(PS1Textures.flat(Color(0.018, 0.016, 0.022)), {mode = "unlit", vertex_color = false})}, false) as MeshInstance3D
	_visual(mi)
	root.add_child(mi)
	var fire := Node3D.new()
	fire.name = "Fire"
	fire.visible = false
	root.add_child(fire)
	var glow := PS1Gothic.new()
	var z := 0.0
	for p: Array in [[0.82, "outer"], [0.6, "mid"], [0.32, "core"]]:
		z += 0.008
		glow.surface(p[1])
		glow.rose(Vector3(0, 0, 0.012 + z), radius * float(p[0]), n)
	var mats := {}
	for p: Array in [["outer", ember * Color(0.62, 0.34, 0.3)], ["mid", ember], ["core", ember.lerp(Color(1.0, 0.92, 0.6), 0.65)]]:
		mats[p[0]] = PS1.make(PS1Textures.flat(Color(p[1], 1.0)), {mode = "unlit", vertex_color = false})
	var gm := glow.build(mats, false) as MeshInstance3D
	_visual(gm)
	fire.add_child(gm)
	if halo > 0.0:
		var pool := PS1LightPool.new()
		pool.radius = radius * 2.4
		pool.strength = halo
		pool.color = ember
		pool.rotation.x = PI / 2.0
		pool.position.z = 0.13
		fire.add_child(pool)
	sockets.append(root)
	return root

func _visual(mi: MeshInstance3D) -> void:
	mi.set_meta("ps1_no_bake", true)
	mi.set_meta("ps1_no_audit", true)

## Mirrors `sequence` from now on.
func follow(sequence: PS1Sequence) -> void:
	_sequence = sequence
	if not PS1Events.signals().var_changed.is_connected(_changed):
		PS1Events.signals().var_changed.connect(_changed)
	refresh(false)

func _exit_tree() -> void:
	if PS1Events.signals().var_changed.is_connected(_changed):
		PS1Events.signals().var_changed.disconnect(_changed)

func _enter_tree() -> void:
	if _sequence and not PS1Events.signals().var_changed.is_connected(_changed):
		PS1Events.signals().var_changed.connect(_changed)

func _changed(_n: String, _v: int) -> void:
	refresh(true)

## How many sockets are burning.
func lit_count() -> int:
	return _lit

func refresh(animate := true) -> void:
	if _sequence == null:
		return
	var n := sockets.size() if _sequence.is_solved() else mini(_sequence.progress(), sockets.size())
	for i in sockets.size():
		var fire := sockets[i].get_node("Fire") as Node3D
		var on := i < n
		if on and not fire.visible:
			fire.visible = true
			fire.scale = Vector3.ONE
			if animate and is_inside_tree():
				fire.scale = Vector3(0.05, 0.05, 1.0)
				create_tween().tween_property(fire, "scale", Vector3.ONE, kindle).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		elif not on:
			fire.visible = false
	_lit = n
