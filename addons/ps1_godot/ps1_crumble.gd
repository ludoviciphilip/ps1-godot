## Things turning to dust: a body, an ash statue, a book, a door of ash. The meshes dissolve from
## the top down in PS1 dither steps (the `ps1_crumble` instance uniform of every PS1 material),
## ash puffs off the dissolving edge, the collisions switch off and a small heap of ash stays.
##
##   await PS1Crumble.crumble(statue, 1.6).finished     # statue is hidden afterwards
##
## Works on anything using PS1 materials (PS1Gothic builds, PS1Biped, converted models).
class_name PS1Crumble
extends Node3D

signal finished

@export var duration := 1.5
## Height of the dithered edge, in meters.
@export var band := 0.3
## Leave a little cone of ash where it stood.
@export var heap := true
@export var heap_color := Color(0.42, 0.4, 0.37)
## PS1Audio sound played at the start ("" = none).
@export var sound := ""
## Free the target at the end (otherwise it is only hidden).
@export var free_target := false
## Run backwards: the body builds up from the floor (a teleport's arrival, a statue reforming).
## No heap; collisions come back at the end.
@export var reform := false

var target: Node3D
var _geo: Array[GeometryInstance3D] = []
var _box := AABB()
var _t := 0.0
var _next_puff := 0.0
var _done := false

## The reverse of crumble(): a hidden (or crumbled) node builds up from the floor to the top.
static func reform_node(node: Node3D, duration_ := 1.0, sound_ := "") -> PS1Crumble:
	var c := PS1Crumble.new()
	c.target = node
	c.duration = duration_
	c.heap = false
	c.reform = true
	c.sound = sound_
	node.get_parent().add_child(c)
	c.global_position = node.global_position
	return c

static func crumble(node: Node3D, duration_ := 1.5, heap_ := true, sound_ := "") -> PS1Crumble:
	var c := PS1Crumble.new()
	c.target = node
	c.duration = duration_
	c.heap = heap_
	c.sound = sound_
	node.get_parent().add_child(c)   # a sibling: it outlives the target
	c.global_position = node.global_position
	return c

func _ready() -> void:
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	var first := true
	if reform:
		target.visible = true
	var all: Array = [target] + target.find_children("*", "MeshInstance3D", true, false)
	for n in all:
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree():
			var g := n as MeshInstance3D
			_geo.append(g)
			var b := g.global_transform * g.get_aabb()
			_box = b if first else _box.merge(b)
			first = false
	if reform:
		_process(0.0)   # hidden from the first frame
	else:
		for cs in target.find_children("*", "CollisionShape3D", true, false):
			(cs as CollisionShape3D).set_deferred("disabled", true)
		if target is CollisionObject3D:
			(target as CollisionObject3D).set_deferred("collision_layer", 0)
	if sound != "":
		PS1Audio.play(sound, global_position)

## Current height of the dissolving edge.
func edge() -> float:
	var u := clampf(_t / maxf(duration, 0.01), 0.0, 1.0)
	if reform:
		u = 1.0 - u
	return lerpf(_box.end.y + band, _box.position.y, u)

func _process(dt: float) -> void:
	if _done:
		return
	_t += dt
	var y := edge()
	for g in _geo:
		if is_instance_valid(g):
			g.set_instance_shader_parameter("ps1_crumble", Vector2(y, band))
	_next_puff -= dt
	if _next_puff <= 0.0 and y > _box.position.y and y < _box.end.y + band:
		_next_puff = 0.09
		var c := _box.get_center()
		var p := Vector3(c.x + randf_range(-0.4, 0.4) * _box.size.x, y - band * 0.5, c.z + randf_range(-0.4, 0.4) * _box.size.z)
		PS1Particles.spawn(get_parent(), "ash", p, clampf(_box.size.x, 0.4, 1.2) * 0.55)
	if _t >= duration:
		_finish()

func _finish() -> void:
	_done = true
	if reform:
		for g in _geo:
			if is_instance_valid(g):
				g.set_instance_shader_parameter("ps1_crumble", Vector2.ZERO)
		if is_instance_valid(target):
			for cs in target.find_children("*", "CollisionShape3D", true, false):
				(cs as CollisionShape3D).set_deferred("disabled", false)
		finished.emit()
		queue_free()
		return
	if heap and _box.size != Vector3.ZERO:
		var g := PS1Gothic.new()
		var r := clampf(maxf(_box.size.x, _box.size.z) * 0.35, 0.25, 1.4)
		g.spire(Vector3(_box.get_center().x, _box.position.y, _box.get_center().z) - global_position, r, r * 0.45, 7)
		var mi := g.build({stone = PS1.material(PS1Textures.ash(), heap_color)}, false)
		mi.name = "AshHeap"
		add_child(mi)
	if is_instance_valid(target):
		if free_target:
			target.queue_free()
		else:
			target.visible = false
	finished.emit()
