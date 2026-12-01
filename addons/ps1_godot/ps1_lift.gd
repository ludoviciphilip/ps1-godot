## A lift / moving platform that carries whoever stands on it (an AnimatableBody3D, so a
## CharacterBody3D on top rides along). `stops` are offsets from where it starts. Drive it with a
## PS1Events variable: setting `variable` to N (an event's Set Variable is enough) sends it to stop
## N, and loading a save puts it there right away. Or call go(i) / toggle().
##
##   var lift := PS1Lift.new()
##   lift.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, 8, 0)])
##   lift.variable = "archive_lift"
##   lift.build_platform(Vector3(3, 0.3, 3), stone_material)   # or add your own mesh + shape
##   add_child(lift)
class_name PS1Lift
extends AnimatableBody3D

signal departed(stop: int)
signal arrived(stop: int)

@export var stops := PackedVector3Array([Vector3.ZERO, Vector3(0, 6, 0)])
## Meters per second at full speed (it eases in and out over `ease_distance`).
@export var speed := 2.0
@export var ease_distance := 0.8
## PS1Events variable holding the stop index ("" = not saved).
@export var variable := ""
## PS1Audio sounds at departure and arrival ("" = none).
@export var sound_start := ""
@export var sound_stop := ""

var current := 0
var target := 0
var moving := false
var _origin := Vector3.ZERO
var _from := Vector3.ZERO

func _ready() -> void:
	sync_to_physics = false   # with it on, placing the body here is undone by the physics sync
	_origin = position
	if variable != "":
		current = clampi(PS1Events.get_var(variable), 0, stops.size() - 1)
		target = current
		PS1Events.signals().var_changed.connect(_on_var)
	position = _origin + stops[current]
	set_deferred("sync_to_physics", true)

func _exit_tree() -> void:
	if variable != "" and PS1Events.signals().var_changed.is_connected(_on_var):
		PS1Events.signals().var_changed.disconnect(_on_var)

func _on_var(n: String, v: int) -> void:
	if n == variable:
		go(v)

## Travel to stop i.
func go(i: int) -> void:
	i = clampi(i, 0, stops.size() - 1)
	if i == target and (moving or i == current):
		return
	target = i
	moving = true
	_from = position
	departed.emit(current)
	if sound_start != "":
		PS1Audio.play(sound_start, global_position)
	if variable != "" and PS1Events.get_var(variable) != i:
		PS1Events.set_var(variable, i)

## Next stop (wraps around): one lever for a two-stop lift.
func toggle() -> void:
	go((target + 1) % stops.size())

func _physics_process(dt: float) -> void:
	if not moving:
		return
	var to := _origin + stops[target]
	var d := to - position
	var left := d.length()
	var done := position.distance_to(_from)
	var k := clampf(minf(left, done + 0.05) / maxf(ease_distance, 0.01), 0.2, 1.0)
	var step := speed * k * dt
	if left <= step:
		position = to
		moving = false
		current = target
		if sound_stop != "":
			PS1Audio.play(sound_stop, global_position)
		arrived.emit(current)
	else:
		position += d / left * step

## Adds a simple slab (top at the node's origin) with its collision.
func build_platform(size := Vector3(3, 0.3, 3), material: Material = null) -> PS1Lift:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	bm.subdivide_width = 2; bm.subdivide_depth = 2
	mi.mesh = bm
	mi.material_override = material
	mi.position.y = -size.y * 0.5
	mi.set_meta("ps1_no_bake", true)
	add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new(); bs.size = size
	cs.shape = bs
	cs.position.y = -size.y * 0.5
	add_child(cs)
	return self
