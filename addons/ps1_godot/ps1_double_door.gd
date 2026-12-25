## A tall double door with an arched head that swings open: plank leaves bound in iron, hinged at
## the jambs. The node's origin is the middle of the threshold; the face looks at +Z and the
## leaves swing away (toward -Z). Visual only: block the doorway with your own collider.
##
##   var d := PS1DoubleDoor.new()
##   d.width = 3.2; d.spring = 3.0; d.rise = 1.6   # round head; rise 2.77 = pointed-ish
##   d.variable = "gate_open"                      # opens when the event variable reaches 1
##   add_child(d)                                  # (already open after loading such a save)
##
## Decorate a leaf by adding children to `left` / `right` (their x is measured from the hinge).
class_name PS1DoubleDoor
extends Node3D

signal opened

@export var width := 3.2
## Height of the straight part and of the arch above it.
@export var spring := 3.0
@export var rise := 1.6
@export var thickness := 0.2
@export var swing_degrees := 102.0
@export var duration := 3.0
## Event variable that opens the door (empty = call open() yourself).
@export var variable := ""
@export var wood: Material
@export var iron: Material

var left: Node3D
var right: Node3D
var is_open := false

## Height of the arch at `x` metres from the middle of the door.
func top_at(x: float) -> float:
	var t := clampf(absf(x) / (width * 0.5), 0.0, 1.0)
	return spring + rise * sqrt(1.0 - t * t)

func _ready() -> void:
	if left == null:
		build()
	if variable != "":
		PS1Events.signals().var_changed.connect(_changed)
		if PS1Events.get_var(variable) >= 1:
			open(false)

func _exit_tree() -> void:
	if PS1Events.signals().var_changed.is_connected(_changed):
		PS1Events.signals().var_changed.disconnect(_changed)

func _changed(_n: String, _v: int) -> void:
	if PS1Events.get_var(variable) >= 1:
		open(true)

func build() -> void:
	if wood == null:
		wood = PS1.material(PS1Textures.door_wood(), Color(0.8, 0.76, 0.74))
	if iron == null:
		iron = PS1.material(PS1Textures.rusty_iron(), Color(0.85, 0.85, 0.9))
	for s: float in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.name = "Left" if s < 0 else "Right"
		pivot.position.x = s * width * 0.5
		add_child(pivot)
		var mi := _leaf(-s).build({wood = wood, iron = iron}, false) as MeshInstance3D
		mi.set_meta("ps1_no_bake", true)
		mi.set_meta("ps1_no_audit", true)
		pivot.add_child(mi)
		if s < 0:
			left = pivot
		else:
			right = pivot

## One leaf, growing toward `dir` (+1 = +X) from its hinge at the origin.
func _leaf(dir: float) -> PS1Gothic:
	var g := PS1Gothic.new()
	var half := width * 0.5
	var planks := 4
	var t := thickness * 0.5
	var inside := Vector3(dir * half * 0.5, spring * 0.5, 0)
	for i in planks:
		var a := half * i / planks
		var b := half * (i + 1) / planks
		var ha := top_at(half - a)
		var hb := top_at(half - b)
		var z := t - (0.025 if i % 2 == 1 else 0.0)   # planks stand proud in turns
		var p := func(x: float, y: float, d: float) -> Vector3: return Vector3(dir * x, y, d)
		g.surface("wood")
		g.quad_away(p.call((a + b) * 0.5, spring * 0.5, z - 1.0), p.call(a, 0, z), p.call(b, 0, z), p.call(b, hb, z), p.call(a, ha, z), true)
		g.quad_away(p.call((a + b) * 0.5, spring * 0.5, -t + 1.0), p.call(a, 0, -t), p.call(b, 0, -t), p.call(b, hb, -t), p.call(a, ha, -t), true)
		g.quad_away(inside, p.call(a, ha, t), p.call(b, hb, t), p.call(b, hb, -t), p.call(a, ha, -t))
	g.quad_away(inside, Vector3(dir * half, 0, t), Vector3(dir * half, top_at(0.0), t), Vector3(dir * half, top_at(0.0), -t), Vector3(dir * half, 0, -t))
	g.surface("iron")
	for y: float in [0.45, spring * 0.55, spring]:
		g.box(Vector3(dir * half * 0.47, y, t + 0.02), Vector3(half * 0.92, 0.14, 0.05), 0.0, true, false)
		for k in 3:
			g.box(Vector3(dir * half * (0.14 + 0.3 * k), y, t + 0.055), Vector3(0.08, 0.08, 0.04), 0.0, true, false)
	return g

func open(animate := true) -> void:
	if is_open:
		return
	is_open = true
	var a := deg_to_rad(swing_degrees)
	if not animate or not is_inside_tree():
		left.rotation.y = a
		right.rotation.y = -a
		opened.emit()
		return
	var tw := create_tween().set_parallel()
	tw.tween_property(left, "rotation:y", a, duration).set_trans(Tween.TRANS_SINE)
	tw.tween_property(right, "rotation:y", -a, duration).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(opened.emit)
