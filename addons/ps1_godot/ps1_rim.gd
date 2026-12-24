## Rim light on a whole subtree. Use it through PS1.rim(); this node is the helper it leaves
## under the target so that meshes attached later (weapon, shield, crown) are lit too.
class_name PS1Rim
extends Node

const CHILD := "PS1Rim"

var color := Color(0.5, 0.65, 1.0)
var strength := 0.6
var width := 0.6
var steps := 3

## See PS1.rim().
static func apply(node: Node, color_ := Color(0.5, 0.65, 1.0), strength_ := 0.6, width_ := 0.6, steps_ := 3) -> void:
	var helper := node.get_node_or_null(CHILD) as PS1Rim
	if strength_ <= 0.0:
		if helper:
			node.remove_child(helper)
			helper.queue_free()
		for g in PS1LOD.geometries(node):
			g.set_instance_shader_parameter("ps1_rim", Vector4.ZERO)
		return
	if helper == null:
		helper = PS1Rim.new()
		helper.name = CHILD
		node.add_child(helper)
	helper.color = color_
	helper.strength = strength_
	helper.width = width_
	helper.steps = steps_
	for g in PS1LOD.geometries(node):
		helper._light(g)

func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)

func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)

func _on_node_added(n: Node) -> void:
	if n is GeometryInstance3D and get_parent().is_ancestor_of(n):
		# deferred: its material is often assigned right after add_child()
		_light.call_deferred(n)

func _light(g: Variant) -> void:
	if not is_instance_valid(g) or not PS1._has_shader_material(g):
		return
	g.set_instance_shader_parameter("ps1_rim", Vector4(color.r, color.g, color.b, strength))
	g.set_instance_shader_parameter("ps1_rim_shape", Vector2(width, steps))
