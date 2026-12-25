@tool
## Put your static level geometry under this node: at runtime it loads the baked lighting
## from its cache instantly (or bakes and saves it the first time). Use the "PS1 Bake" button
## in the 3D editor toolbar to (re)bake the open scene with one click.
@icon("res://addons/ps1_godot/icons/baked_level.svg")
class_name PS1BakedLevel
extends Node3D

signal baked(from_cache: bool)

@export var ambient := Color(0.2, 0.2, 0.25)
@export var shadows := true
## Empty = res://ps1_bake_cache/<scene>_<node>.res
@export var cache_path := ""
## Lights to bake. Empty = every visible light in the scene.
@export var lights: Array[Light3D] = []
## Put a light in this group to use it for baking only: it is freed when all levels are baked.
const BAKE_ONLY := "ps1_bake_only_light"
@export_group("Vertex paint")
## Corners, floor/wall joints and the ground under props get darker (raycast AO, 0 = off).
@export_range(0.0, 1.0) var ao_strength := 0.0
@export var ao_radius := 1.2
@export var ao_tint := Color(0.75, 0.72, 0.85)
## Height gradient: this color at the level's floor (y of this node), white `gradient_height`
## meters up. White = off. Darkens wall bases like pooled darkness.
@export var gradient_bottom := Color.WHITE
@export var gradient_height := 3.0
## Per-vertex dirt variation (0 = off).
@export_range(0.0, 1.0) var grime := 0.0
## Broad darker/lighter patches (PS1VertexPaint.mottle), 0 = off, and their size in meters.
@export_range(0.0, 1.0) var mottle := 0.0
@export var mottle_scale := 2.5
## Rising damp on walls up to about this height above the node (0 = off) and its color.
@export var damp_height := 0.0
@export var damp_tint := Color(0.55, 0.6, 0.62)
## Flames that have blackened the wall above them (world positions).
@export var soot_points := PackedVector3Array()
@export var soot_radius := 0.9
@export_group("")

var is_baked := false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	add_to_group("ps1_baked_level")
	# Let sibling nodes (lights, spawned props) enter the tree first.
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	if args.has("--ps1-bake-force"):
		var path := resolved_cache_path()
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var from_cache := await PS1Bake.bake_scene_cached(self, ambient, resolved_cache_path(), shadows, lights,
		_paint_signature(), _paint)
	is_baked = true
	baked.emit(from_cache)
	_free_bake_only_lights()
	print("PS1BakedLevel %s: %s (%s)" % [name, "loaded from cache" if from_cache else "baked + saved", resolved_cache_path()])
	if args.has("--ps1-bake-only"):
		for n in get_tree().get_nodes_in_group("ps1_baked_level"):
			if not n.is_baked:
				return
		get_tree().quit()

## Lights in the BAKE_ONLY group leave the scene once EVERY baked level is done, because one
## level may still be baking with a light that another one owns.
func _free_bake_only_lights() -> void:
	for n in get_tree().get_nodes_in_group("ps1_baked_level"):
		if not n.is_baked:
			return
	for l in get_tree().get_nodes_in_group(BAKE_ONLY):
		l.queue_free()

func resolved_cache_path() -> String:
	if cache_path != "":
		return cache_path
	var scene_file := get_tree().current_scene.scene_file_path if get_tree().current_scene else ""
	return "res://ps1_bake_cache/%s_%s.res" % [scene_file.get_file().get_basename() if scene_file else "scene", name]

func _paint_signature() -> String:
	var s := "|paint:%s|%s|%s|%s|%s|%s" % [ao_strength, ao_radius, ao_tint, gradient_bottom, gradient_height, grime]
	# only when used, so existing bake caches stay valid
	if mottle > 0.0 or damp_height > 0.0 or not soot_points.is_empty():
		s += "|%s|%s|%s|%s|%s|%s" % [mottle, mottle_scale, damp_height, damp_tint, soot_points, soot_radius]
	return s

## Vertex paint applied right before baking (so it's part of the cache, not of the scene file).
func _paint() -> void:
	if gradient_bottom != Color.WHITE:
		PS1VertexPaint.gradient(self, gradient_bottom, Color.WHITE, global_position.y, global_position.y + gradient_height)
	if grime > 0.0:
		PS1VertexPaint.grime(self, grime)
	if mottle > 0.0:
		PS1VertexPaint.mottle(self, mottle, mottle_scale)
	if damp_height > 0.0:
		PS1VertexPaint.damp(self, global_position.y, damp_height, damp_tint)
	if not soot_points.is_empty():
		PS1VertexPaint.soot(self, soot_points, soot_radius)
	if ao_strength > 0.0:
		await PS1VertexPaint.ambient_occlusion(self, ao_radius, ao_strength, 12, ao_tint)
