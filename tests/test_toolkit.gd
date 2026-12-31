## Headless regression tests for the toolkit:
##   godot --headless --path . res://tests/test_toolkit.tscn
extends Node3D

var _fails := 0

func check(cond: bool, msg: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + msg)
	if not cond:
		_fails += 1

func _ready() -> void:
	await _test_bake()
	await _test_bake_cache()
	await _test_bake_only_lights()
	_test_screen_palette()
	_test_palette()
	_test_lod()
	_test_convert()
	_test_sprite()
	_test_grid_level()
	await _test_events()
	await _test_particles()
	_test_audio()
	await _test_crt()
	await _test_vertex_paint()
	_test_level_gen()
	await _test_on_signal()
	_test_settings()
	_test_locale()
	_test_anim()
	await _test_mist()
	await _test_shockwave()
	_test_gothic()
	_test_backdrop()
	_test_creature()
	await _test_collapse()
	await _test_event_freed()
	_test_sequence()
	_test_inventory()
	await _test_parry()
	_test_stance()
	_test_arms()
	_test_blade_lift()
	await _test_cmd_item()
	_test_spellbook()
	_test_equipment_mods()
	_test_loot()
	_test_biped_freeze()
	await _test_npc()
	await _test_credits()
	await _test_choice_guard()
	await _test_homing()
	_test_fx()
	_test_shield()
	_test_navigation()
	await _test_projectile()
	_test_biped()
	await _test_animate()
	await _test_step()
	await _test_audit()
	_test_vista()
	await _test_music_switch()
	await _test_event_freeze()
	_test_interiors()
	await _test_crumble()
	await _test_lift()
	_test_region()
	await _test_cloak()
	await _test_foot_lock()
	await _test_blade_trail()
	_test_crypt()
	await _test_crypt_solids()
	_test_crypt_textures()
	await _test_light_shaft()
	await _test_rim()
	_test_crypt_paint()
	await _test_crypt_map()
	_test_silhouette()
	await _test_stonework()
	await _test_banner_mist()
	_test_vista_depth()
	_test_grave_markers()
	await _test_door_sockets()
	await _test_far_vista()
	_test_ruins()
	await _test_crypt_decor()
	await _test_pool()
	await _test_waterworks()
	_test_hoard()
	print("RESULT: %s (%d failures)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(1 if _fails else 0)

func _test_waterworks() -> void:
	print("PS1StoneFace, PS1GlowVeil, PS1Waterfall, PS1GrateLight, water lights, sluice_gate, kneeling_figure")
	var f := PS1StoneFace.new()
	f.width = 6.0
	f.height = 7.0
	f.mouth_width = 5.0
	f.mouth_height = 3.2
	f.mouth_corner = 2.2
	f.cell = 0.35
	f.collide = true
	add_child(f)
	var box := f.mesh.get_aabb()
	check(box.size.x > 5.9 and box.end.y > 6.99 and box.end.z > 0.5, "face: fills width and height, stands out of the wall")
	check(f.mouth_top(0.0) > 2.9 and f.mouth_top(2.4) >= 2.2 and f.mouth_top(2.6) == 0.0, "face: mouth opening follows its crown and corners")
	var free := true
	var verts: PackedVector3Array = f.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, verts.size(), 3):
		var c := (verts[i] + verts[i + 1] + verts[i + 2]) / 3.0
		if absf(c.x) < 2.3 and c.y < 2.1 and c.z > -0.05:
			free = false
	check(free, "face: nothing in front of the doorway")
	var shapes := f.find_children("*", "CollisionShape3D", true, false)
	check(shapes.size() == 2 and absf((shapes[0] as CollisionShape3D).position.x) - (shapes[0].shape as BoxShape3D).size.x * 0.5 >= 2.49, "face: colliders only beside the mouth")
	check(f.tear_points().size() == 2 and f.get_node_or_null("Tears") != null and f.mouth_mesh().get_surface_count() == 1, "face: tears and mouth sheet")
	f.tears = false
	check(f.get_node_or_null("Tears") == null, "face: tears can be turned off")
	f.free()
	var v := PS1GlowVeil.new()
	v.size = Vector2(2, 3)
	check((v.mesh as QuadMesh).size == Vector2(2, 3) and v.has_meta("ps1_no_bake") and v.has_meta("ps1_no_audit"), "veil: quad, left out of bake and audit")
	v.free()
	var fall := PS1Waterfall.new()
	fall.drop = 2.0
	fall.out = 0.3
	add_child(fall)
	var sheet := fall.get_child(0) as MeshInstance3D
	check(absf(sheet.mesh.get_aabb().position.y + 2.0) < 0.01 and sheet.mesh.get_aabb().end.z > 0.25, "waterfall: curves out and down")
	fall.drop = 3.0
	check(absf((fall.get_child(0) as MeshInstance3D).mesh.get_aabb().position.y + 3.0) < 0.01, "waterfall: follows a new drop")
	fall.free()
	var g := PS1GrateLight.new()
	g.drop = 5.0
	add_child(g)
	await get_tree().process_frame
	check(g.light != null and g.light.spot_range > 5.0 and g.find_children("*", "CollisionShape3D", true, false).is_empty(), "grate light: casts a spot, no collision")
	var cm2 := PS1LightShaft.cone_mesh(Vector3(0, -4, 0), 0.5, 1.5)
	var box2 := cm2.get_aabb()
	check(absf(box2.position.y + 4.0) < 0.01 and absf(box2.size.x - 3.0) < 0.05, "light shaft: cone mesh from the opening to the foot")
	g.free()
	var w := PS1Water.new()
	w.size = Vector2(4, 4)
	add_child(w)
	for i in PS1Water.MAX_LIGHTS:
		w.add_glint(Vector3(i, 2, 0), Color.WHITE)
		w.add_pool(Vector3(i, 0, 0), 1.0, Color.WHITE, 0.5)
	w.add_glint(Vector3.ZERO, Color.WHITE)
	var m := w.material_override as ShaderMaterial
	check(w.glint_count() == PS1Water.MAX_LIGHTS and w.pool_count() == PS1Water.MAX_LIGHTS and m.get_shader_parameter("glint_count") == PS1Water.MAX_LIGHTS and m.get_shader_parameter("pool_count") == PS1Water.MAX_LIGHTS, "water: glints and pools, capped at MAX_LIGHTS")
	w.clear_lights()
	w.sheen_color = Color(0.1, 0.2, 0.1)
	check(w.glint_count() == 0 and m.get_shader_parameter("pool_count") == 0 and m.get_shader_parameter("sheen") == Color(0.1, 0.2, 0.1), "water: lights cleared, sheen set")
	w.set_wake(Vector3(1, 0, 2), 1.5)
	check(m.get_shader_parameter("wake") == Vector4(1, 2, 1.5, 0), "water: wake follows a swimmer")
	w.free()
	var gate := PS1Gothic.new()
	gate.surface("iron")
	gate.sluice_gate(Vector3.ZERO, 3.0, 4.0, 3, 4, 2.0)
	var mesh := gate.mesh()
	check(mesh.get_aabb().end.y > 5.5 and mesh.get_aabb().size.x > 3.0 and gate._shapes.is_empty(), "sluice gate: leaf and chains, visual only")
	var cr := PS1Crypt.new()
	cr.surface("stone")
	cr.kneeling_figure(Vector3.ZERO, 1.6, 0.0, 0.7, "wet", true)
	var cm := cr.mesh()
	check("wet" in cr.surface_names and "shade" in cr.surface_names and cm.get_aabb().end.y > 1.4 and cm.get_aabb().end.y < 1.75 and cr._shapes.size() == 1, "kneeling figure: wet below the tide mark, height, one collider")
	var sw := PS1Gothic.new()
	sw.surface("wall")
	sw.room(Vector3.ZERO, Vector3(6, 4, 6), [], 3.0, true, "floor", "vault")
	sw.mesh()
	check("floor" in sw.surface_names and "vault" in sw.surface_names and "wall" in sw.surface_names, "room: floor and ceiling surfaces")
	var lo := PS1Textures.crypt_stone(3, Color(0.3, 0.3, 0.3), 0.4).get_image()
	var hi := PS1Textures.crypt_stone(3, Color(0.3, 0.3, 0.3)).get_image()
	var spread := func(i: Image) -> float:
		var a := 1.0
		var b := 0.0
		for x in i.get_width():
			for y in i.get_height():
				var lum := i.get_pixel(x, y).v
				a = minf(a, lum)
				b = maxf(b, lum)
		return b - a
	check(spread.call(lo) < spread.call(hi) * 0.6, "crypt stone: contrast parameter quiets it")
	sw = PS1Gothic.new()
	sw.surface("wall")
	sw.sewer(Vector3.ZERO, 8.0, 8.0, 6.0, 1.8, 1.0, PackedFloat32Array(), 1.4, 6, false, "", "floor", "vault")
	sw.mesh()
	check("floor" in sw.surface_names and "vault" in sw.surface_names and "wall" in sw.surface_names, "sewer: floor and vault surfaces")

## A -> B -> back to A's player (C) before A finished fading out: C must keep playing.
func _test_music_switch() -> void:
	print("PS1Audio music")
	var a := AudioStreamGenerator.new()
	var b := AudioStreamGenerator.new()
	var c := AudioStreamGenerator.new()
	PS1Audio.music(a, 0.05)
	await get_tree().create_timer(0.2).timeout
	PS1Audio.music(b, 0.6)       # a fades out over 0.6 s, then stops
	await get_tree().create_timer(0.2).timeout
	PS1Audio.music(c, 0.2)       # c reuses a's player while that fade-out still runs
	await get_tree().create_timer(1.0).timeout
	var p: AudioStreamPlayer = null
	for m in PS1Audio._music:
		if m.stream == c:
			p = m
	check(p != null and p.playing and p.volume_db > -10.0, "music: quick switches don't silence the new track (%s, %.0f dB)" % [p.playing if p else false, p.volume_db if p else -99.0])
	PS1Audio.music(null, 0.05)
	await get_tree().create_timer(0.2).timeout

func _test_event_freeze() -> void:
	print("PS1Events freeze")
	var enemy := Node3D.new()
	enemy.add_to_group(PS1Events.FREEZE_GROUP)
	add_child(enemy)
	var ev := PS1Event.new()
	var pg := PS1EventPage.new()
	pg.trigger = PS1EventPage.Trigger.NONE
	var w := PS1CmdWait.new(); w.seconds = 0.2
	pg.commands = [w]
	ev.pages = [pg]
	add_child(ev)
	ev.run(null, pg)   # not awaited: check while it runs
	await get_tree().process_frame
	var during := enemy.process_mode
	await get_tree().create_timer(0.4).timeout
	check(during == Node.PROCESS_MODE_DISABLED and enemy.process_mode == Node.PROCESS_MODE_INHERIT, "events: enemies freeze during an event and resume after")
	ev.free()
	enemy.free()

func _test_interiors() -> void:
	print("PS1Gothic interiors")
	var g := PS1Gothic.new()
	g.table(Vector3.ZERO, 6.0)
	g.chair(Vector3(2, 0, 0), PI)
	g.throne(Vector3(0, 0, 8))
	g.bookcase(Vector3(-4, 0, 0), 2.0, 3.0)
	g.gallery(Vector3(0, 4, -6), 8.0)
	var top := g.spiral_stair(Vector3(8, 0, 0), 6.0)
	var tips := g.chandelier(Vector3(0, 6, 0))
	var can := g.candelabrum(Vector3(3, 0, 3))
	g.portrait(Vector3(0, 2, -9))
	var m := g.mesh()
	check(m.get_surface_count() >= 3 and "books" in g.surface_names and "iron" in g.surface_names, "interiors: surfaces stone/books/iron (%s)" % [g.surface_names])
	check(absf(top.y - 6.0) < 0.01 and tips.size() == 8 and can.size() == 3, "interiors: spiral stair reaches its height, candle tips (%s, %d, %d)" % [top, tips.size(), can.size()])
	var body := g.build({stone = null}, true)
	check(body is StaticBody3D and body.get_child_count() > 20, "interiors: collision shapes (%d)" % body.get_child_count())
	body.free()
	check(PS1Textures.book_spines().get_width() == 64 and PS1Textures.ash().get_width() == 64, "interiors: book_spines/ash textures")

func _test_crumble() -> void:
	print("PS1Crumble")
	var holder := Node3D.new()
	holder.position = Vector3(500, 0, 0)
	add_child(holder)
	var g := PS1Gothic.new()
	g.box(Vector3(0, 1, 0), Vector3(0.6, 2, 0.6))
	var statue := g.build({stone = PS1.material(PS1Textures.ash())}, true)
	holder.add_child(statue)
	var c := PS1Crumble.crumble(statue, 0.4)
	await get_tree().create_timer(0.2).timeout
	var mid: Vector2 = (statue.get_child(0) as MeshInstance3D).get_instance_shader_parameter("ps1_crumble")
	await c.finished
	await get_tree().process_frame
	var cs := statue.get_child(1) as CollisionShape3D
	check(mid.x > 0.0 and mid.x < 2.4 and not statue.visible and cs.disabled and c.get_node_or_null("AshHeap") != null, "crumble: edge sweeps down, hides, no collision, ash heap (edge %.2f)" % mid.x)
	var r := PS1Crumble.reform_node(statue, 0.3)
	await r.finished
	await get_tree().process_frame
	check(statue.visible and (statue.get_child(0) as MeshInstance3D).get_instance_shader_parameter("ps1_crumble") == Vector2.ZERO, "crumble: reform shows it again")
	holder.free()

func _test_lift() -> void:
	print("PS1Lift")
	PS1Events.set_var("test_lift", 0)
	var lift := PS1Lift.new()
	lift.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, 2, 0)])
	lift.speed = 6.0
	lift.variable = "test_lift"
	lift.build_platform()
	lift.position = Vector3(600, 0, 0)
	add_child(lift)
	var got := [-1]
	lift.arrived.connect(func(i): got[0] = i)
	PS1Events.set_var("test_lift", 1)
	await get_tree().create_timer(1.0).timeout
	check(got[0] == 1 and absf(lift.position.y - 2.0) < 0.01, "lift: a variable sends it to the stop (y %.2f)" % lift.position.y)
	lift.free()
	var again := PS1Lift.new()
	again.variable = "test_lift"
	again.stops = PackedVector3Array([Vector3.ZERO, Vector3(0, 2, 0)])
	add_child(again)
	check(absf(again.position.y - 2.0) < 0.01, "lift: a reload starts at the saved stop (var %d, y %.2f, cur %d)" % [PS1Events.get_var("test_lift"), again.position.y, again.current])
	again.free()
	PS1Events.vars.erase("test_lift")

func _test_cloak() -> void:
	print("PS1Cloak")
	var holder := Node3D.new()
	holder.position = Vector3(600, 0, 0)
	add_child(holder)
	var sk := Skeleton3D.new()
	holder.add_child(sk)
	for b in [["root", -1, Vector3.ZERO], ["spine", 0, Vector3(0, 1.2, 0)], ["l", 1, Vector3(-0.2, 0.3, 0)], ["r", 1, Vector3(0.2, 0.3, 0)]]:
		var i := sk.add_bone(b[0])
		if b[1] >= 0:
			sk.set_bone_parent(i, b[1])
		sk.set_bone_rest(i, Transform3D(Basis(), b[2]))
		sk.set_bone_pose_position(i, b[2])
	var c := PS1Cloak.attach(sk, "l", "r", 1.0, {spread = 1.2, back = 0.1, colliders = {spine = 0.22}})
	for i in 120:
		sk.set_bone_pose_position(1, Vector3(0, 1.2, 0))   # keep the skeleton dirty like an animated one
		await get_tree().physics_frame
	var b := c.bottom_center() - holder.global_position
	check(absf(b.y - 0.5) < 0.12 and b.z < 0.0, "cloak: hangs down behind the shoulders (bottom at %s)" % b)
	var inside := 0
	for j in c.rows:
		for i in c.columns:
			if (c.point(i, j) - (holder.global_position + Vector3(0, 1.2, 0))).length() < 0.21:
				inside += 1
	check(inside == 0, "cloak: stays out of the body collider (%d points inside)" % inside)
	# the character lunges forward: the hem trails behind, then settles back
	for i in 10:
		holder.position.z += 0.08
		await get_tree().physics_frame
	var lag := (holder.global_position.z - 0.0) - c.bottom_center().z
	check(lag > 0.25, "cloak: trails behind a lunge (%.2f m)" % lag)
	for i in 120:
		await get_tree().physics_frame
	var settle := holder.global_position.z - c.bottom_center().z
	check(settle < lag and settle > 0.0, "cloak: settles back (%.2f m)" % settle)
	check(c.mesh.get_surface_count() == 1 and c.custom_aabb.size.y > 0.8, "cloak: mesh rebuilt with a live AABB")
	holder.position = Vector3(900, 0, 0)   # teleport
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(c.bottom_center().distance_to(Vector3(900, 0.5, -0.1)) < 0.6, "cloak: resets after a teleport")
	holder.free()

func _test_region() -> void:
	print("PS1Region")
	var r := PS1Region.new()
	r.area("yard", true)
	r.link("yard", "crypt")
	r.link("crypt", "boss", "runes")
	r.link("boss", "sewer", "boss_dead", true, "cave-in")
	r.link("sewer", "yard", "sewer_key", true, "ladder")
	r.link("yard", "throne", "boss_dead")
	r.link("yard", "attic", "never")
	r.give("crypt", "runes")
	r.give("boss", "boss_dead")
	r.give("crypt", "sewer_key")      # forgotten in the crypt: falling into the sewer without it = stuck
	r.give("throne", "throne_dead")
	r.give("yard", "trinket")
	r.goal = "throne_dead"
	var rep: Dictionary = r.check("yard")
	var stuck: bool = rep.softlocks.any(func(s): return s.area == "sewer")
	check(rep.finishable and not rep.ok and stuck, "region: finds the softlock in the sewer (%d situations)" % rep.softlocks.size())
	check("attic" in rep.unreachable_areas and "trinket" in rep.unused_variables and "never" in rep.never_given, "region: unreachable area, unused and never-given variables")
	r.give("sewer", "sewer_key")      # the key is down there too
	rep = r.check("yard")
	check(rep.ok and r.can_finish("sewer", {runes = true, boss_dead = true}), "region: fixed graph is ok: %s" % r.describe(rep).get_slice("\n", 0))
	check(r.to_dot().begins_with("digraph"), "region: to_dot")

func _test_foot_lock() -> void:
	print("PS1FootLock")
	var body := Node3D.new()
	body.position = Vector3(400, 0, 0)
	add_child(body)
	var sk := Skeleton3D.new()
	body.add_child(sk)
	var bones := [["Hips", -1, Vector3(0, 1.0, 0)]]
	for side in [["Left", 0.12], ["Right", -0.12]]:
		bones.append([side[0] + "UpLeg", 0, Vector3(side[1], -0.05, 0)])
		bones.append([side[0] + "Leg", -2, Vector3(0, -0.4, 0.12)])     # knees bent: room to reach
		bones.append([side[0] + "Foot", -2, Vector3(0, -0.4, -0.12)])
	for i in bones.size():
		var bi := sk.add_bone(bones[i][0])
		var parent: int = bones[i][1]
		if parent < -1:
			parent = i + parent + 1   # -2 = the bone added just before
		if parent >= 0:
			sk.set_bone_parent(bi, parent)
		sk.set_bone_rest(bi, Transform3D(Basis(), bones[i][2]))
		sk.set_bone_pose(bi, Transform3D(Basis(), bones[i][2]))
	var lock := PS1FootLock.attach(sk, body)
	check(lock != null and lock._legs.size() == 2, "foot lock: finds both legs")
	lock.fade_in = 0.0
	lock.enable(true)
	var lf := sk.find_bone("LeftFoot")
	# an animated skeleton is dirty every frame; this one is static, so "animate" it
	var hips_rest: Transform3D = sk.get_bone_rest(0)
	var tick := func(secs: float) -> void:
		var t_end := Time.get_ticks_msec() + int(secs * 1000.0)
		while Time.get_ticks_msec() < t_end:
			sk.set_bone_pose(0, hips_rest)
			await get_tree().create_timer(0.01).timeout
	var seen := [Vector3.ZERO]   # read the pose right after the modifiers ran
	sk.skeleton_updated.connect(func(): seen[0] = sk.global_transform * sk.get_bone_global_pose(lf).origin)
	var foot := func() -> Vector3: return seen[0]
	await tick.call(0.1)
	var p0: Vector3 = foot.call()
	body.position.z -= 0.12   # the body lunges less than a stride: the foot stays put
	await tick.call(0.1)
	var p1: Vector3 = foot.call()
	check(Vector2(p1.x - p0.x, p1.z - p0.z).length() < 0.03, "foot lock: planted foot stays while the body moves (%.3f m)" % Vector2(p1.x - p0.x, p1.z - p0.z).length())
	body.position.z -= 0.5    # past the stride: it steps
	await tick.call(0.5)
	var p2: Vector3 = foot.call()
	check(lock.steps_taken > 0 and absf(p2.z - body.position.z) < 0.1, "foot lock: steps to catch up (%d steps, foot z %.2f body z %.2f)" % [lock.steps_taken, p2.z, body.position.z])
	lock.enable(false)
	body.queue_free()
	await _test_limb_lock()

## attach_limbs: four limbs with their own bone names on a turning body.
func _test_limb_lock() -> void:
	var body := Node3D.new()
	body.position = Vector3(420, 0, 0)
	add_child(body)
	var sk := Skeleton3D.new()
	body.add_child(sk)
	sk.add_bone("root")
	sk.set_bone_rest(0, Transform3D(Basis(), Vector3(0, 0.6, 0)))
	sk.set_bone_pose(0, sk.get_bone_rest(0))
	var chains: Array = []
	for k in 4:
		var side := 1.0 if k % 2 == 0 else -1.0
		var z := 0.5 if k < 2 else -0.5
		var parent := 0
		var names: Array = []
		for part: Array in [["upper", Vector3(side * 0.1, 0, z)], ["lower", Vector3(side * 0.45, 0.3, 0)],
				["end", Vector3(side * 0.3, -0.85, 0)]]:
			var bi := sk.add_bone("%s_%d" % [part[0], k])
			sk.set_bone_parent(bi, parent)
			sk.set_bone_rest(bi, Transform3D(Basis(), part[1]))
			sk.set_bone_pose(bi, Transform3D(Basis(), part[1]))
			parent = bi
			names.append("%s_%d" % [part[0], k])
		chains.append(names)
	var lock := PS1FootLock.attach_limbs(sk, chains, body)
	check(lock != null and lock._legs.size() == 4, "limb lock: finds the four chains")
	lock.fade_in = 0.0
	lock.stride = 0.5
	lock.keep_rotation = true
	lock.enable(true)
	var end := sk.find_bone("end_0")
	var seen := [Transform3D()]
	sk.skeleton_updated.connect(func(): seen[0] = sk.global_transform * sk.get_bone_global_pose(end))
	var tick := func(frames: int) -> void:
		for i in frames:
			sk.set_bone_pose(0, sk.get_bone_rest(0))
			await get_tree().process_frame
	await tick.call(5)
	var a: Transform3D = seen[0]
	body.rotate_y(0.25)
	await tick.call(5)
	var b: Transform3D = seen[0]
	var drift := Vector2(b.origin.x - a.origin.x, b.origin.z - a.origin.z).length()
	check(drift < 0.03, "limb lock: planted end stays while the body turns (%.3f m)" % drift)
	check(a.basis.x.angle_to(b.basis.x) < 0.02, "limb lock: planted end keeps its orientation")
	body.position.z -= 5.0   # teleport: it re-plants instead of stepping across the room
	await tick.call(3)
	check(absf(seen[0].origin.z - body.position.z) < 1.5 and lock.steps_taken == 0, "limb lock: a teleport re-plants")
	lock.enable(false)
	body.queue_free()

func _test_blade_trail() -> void:
	print("PS1BladeTrail")
	var blade := Node3D.new()
	blade.position = Vector3(500, 1, 0)
	add_child(blade)
	var tr := PS1BladeTrail.attach(blade, Vector3(0, 0.2, 0), Vector3(0, 1.0, 0))
	tr.start("ember")
	for i in 8:
		blade.rotate_z(0.3)
		await get_tree().create_timer(0.02).timeout
	check(tr._samples.size() >= 3 and tr.mesh.get_surface_count() == 1, "blade trail: ribbon built while swinging (%d samples)" % tr._samples.size())
	tr.stop()
	await get_tree().create_timer(0.4).timeout
	check(tr.mesh.get_surface_count() == 0, "blade trail: fades out after stop")
	blade.queue_free()

func _vertex_color_near(mi: MeshInstance3D, p: Vector3) -> Color:
	var arr := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var best := 0
	for i in verts.size():
		if (mi.global_transform * verts[i]).distance_to(p) < (mi.global_transform * verts[best]).distance_to(p):
			best = i
	return cols[best]

func _test_bake() -> void:
	print("PS1Bake")
	var root := Node3D.new()
	add_child(root)
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 20)
	plane.subdivide_width = 19
	plane.subdivide_depth = 19
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = PS1.make(null, {})
	root.add_child(ground)
	var wall := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 3, 4)
	wall.mesh = bm
	wall.position = Vector3(3, 1.5, 0)
	wall.material_override = PS1.make(null, {})
	root.add_child(wall)
	var light := OmniLight3D.new()
	light.omni_range = 10.0
	light.light_energy = 2.0
	light.position = Vector3(0, 1.0, 0)
	add_child(light)
	await PS1Bake.bake_scene(root, Color.BLACK, true, [light])
	var near := _vertex_color_near(ground, Vector3(1, 0, 0))
	var behind := _vertex_color_near(ground, Vector3(5, 0, 0))
	var side := _vertex_color_near(ground, Vector3(-5, 0, 0))
	print("    near=%s behind_wall=%s same_dist_open=%s" % [near, behind, side])
	check(near.r > 0.1, "ground near the light is lit")
	check(side.r > 0.005, "ground at 5 m (open side) receives light")
	check(behind.r < side.r * 0.2, "ground behind the wall is in shadow")
	check(PS1Convert.mode_of(ground.material_override) == "unlit", "material switched to unlit")
	light.queue_free()
	root.queue_free()

func _scene_for_cache() -> Node3D:
	var root := Node3D.new()
	root.name = "CacheTest"
	add_child(root)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.subdivide_width = 4
	pm.subdivide_depth = 4
	mi.mesh = pm
	mi.material_override = PS1.make(null, {})
	root.add_child(mi)
	return root

## Two levels share a bake-only light: it must outlive the first one to finish.
func _test_bake_only_lights() -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(0, 1, 0)
	l.add_to_group(PS1BakedLevel.BAKE_ONLY)
	add_child(l)
	var levels: Array[PS1BakedLevel] = []
	var alive := []
	for i in 2:
		var lvl := PS1BakedLevel.new()
		lvl.cache_path = "user://test_bake_only_%d.res" % i
		lvl.lights = [l] as Array[Light3D]
		var mi := MeshInstance3D.new()
		mi.mesh = PlaneMesh.new()
		lvl.add_child(mi)
		lvl.baked.connect(func(_c): alive.append(is_instance_valid(l) and not l.is_queued_for_deletion()))
		add_child(lvl)
		levels.append(lvl)
	while not (levels[0].is_baked and levels[1].is_baked):
		await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	check(alive == [true, true], "bake-only light lives until the last level is baked")
	check(not is_instance_valid(l), "bake-only light is freed afterwards")
	PS1Bake.bake_mesh(levels[0].get_child(0), Color.WHITE, [l])   # a freed light is skipped
	for i in 2:
		levels[i].queue_free()
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_bake_only_%d.res" % i))

func _test_bake_cache() -> void:
	print("PS1Bake cache")
	var path := "user://test_bake_cache.res"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1, 0)
	add_child(light)
	var r1 := _scene_for_cache()
	var first: bool = await PS1Bake.bake_scene_cached(r1, Color.BLACK, path, true, [light])
	var baked_color := _vertex_color_near(r1.get_child(0), Vector3.ZERO)
	r1.free()
	var r2 := _scene_for_cache()
	var second: bool = await PS1Bake.bake_scene_cached(r2, Color.BLACK, path, true, [light])
	var cached_color := _vertex_color_near(r2.get_child(0), Vector3.ZERO)
	check(not first and FileAccess.file_exists(path), "first run bakes and saves the cache")
	check(second, "second run loads from the cache")
	check(baked_color.is_equal_approx(cached_color) and baked_color.r > 0.0, "cached result equals the bake")
	r2.free()
	light.position = Vector3(2, 1, 0)
	var r3 := _scene_for_cache()
	var third: bool = await PS1Bake.bake_scene_cached(r3, Color.BLACK, path, true, [light])
	check(not third, "moving a light invalidates the cache")
	r3.free()
	light.free()

func _test_screen_palette() -> void:
	print("Screen palette")
	PS1.set_screen_palette(PackedColorArray([Color.BLACK, Color.RED, Color.WHITE]))
	check(is_equal_approx(PS1.get_global("ps1_palette_size"), 3.0), "palette size set")
	var tex: Texture2D = PS1.get_global("ps1_palette")
	check(tex != null and tex.get_width() == 3, "palette texture is Nx1")
	PS1.clear_screen_palette()
	check(PS1.get_global("ps1_palette_size") == 0.0, "palette cleared")
	print("PS1 globals")
	check(PS1.get_global("ps1_jitter_enabled") == 1.0, "reads defaults from project settings")
	PS1.toggle("ps1_jitter_enabled")
	check(PS1.get_global("ps1_jitter_enabled") == 0.0, "toggle works at runtime (was broken: get() is editor-only)")
	PS1.toggle("ps1_jitter_enabled")

func _test_palette() -> void:
	print("PS1Palette")
	var tex := PS1Textures.mossy_rock()
	var q := PS1Palette.quantize(tex, 16)
	var img := q.get_image()
	var colors := {}
	for y in img.get_height():
		for x in img.get_width():
			colors[img.get_pixel(x, y).to_html()] = true
	var orig := {}
	var oi := tex.get_image()
	for y in oi.get_height():
		for x in oi.get_width():
			orig[oi.get_pixel(x, y).to_html()] = true
	print("    original colors=%d quantized=%d" % [orig.size(), colors.size()])
	check(colors.size() <= 16, "quantized texture has <= 16 colors")
	check(orig.size() > 16, "source texture had more than 16 colors")
	if OS.get_cmdline_user_args().has("--save-images"):
		var a := tex.get_image()
		var b := q.get_image()
		a.convert(Image.FORMAT_RGB8)
		b.convert(Image.FORMAT_RGB8)
		a.resize(256, 256, Image.INTERPOLATE_NEAREST)
		b.resize(256, 256, Image.INTERPOLATE_NEAREST)
		var out := Image.create(520, 256, false, Image.FORMAT_RGB8)
		out.fill(Color.BLACK)
		out.blit_rect(a, Rect2i(0, 0, 256, 256), Vector2i(0, 0))
		out.blit_rect(b, Rect2i(0, 0, 256, 256), Vector2i(264, 0))
		out.save_png(ProjectSettings.globalize_path("res://docs/palette.png"))

func _test_lod() -> void:
	print("PS1LOD")
	var lod := PS1LOD.new()
	lod.distances = PackedFloat32Array([10.0])
	lod.draw_distance = 20.0
	lod.fade = 2.0
	var a := MeshInstance3D.new()
	a.mesh = BoxMesh.new()
	a.material_override = PS1.make(null, {})
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.material_override = PS1.make(null, {})
	lod.add_child(a)
	lod.add_child(b)
	add_child(lod)
	var fa: Vector4 = a.get_instance_shader_parameter("ps1_fade")
	var fb: Vector4 = b.get_instance_shader_parameter("ps1_fade")
	print("    level0=%s level1=%s" % [fa, fb])
	check(fa == Vector4(0, 0, 9, 11), "level 0 fades out around 10 m")
	check(fb == Vector4(9, 11, 19, 21), "level 1 fades in at 10 m and out at 20 m")
	check(a.visibility_range_end > 11.0 and b.visibility_range_begin < 9.0, "culling ranges have margins")
	lod.queue_free()

func _test_sprite() -> void:
	print("PS1Sprite")
	var sp := PS1Sprite.new()
	sp.hframes = 4
	sp.vframes = 2
	add_child(sp)
	sp.frame = 5
	var r: Vector4 = sp.get_instance_shader_parameter("ps1_uv_rect")
	check(r.is_equal_approx(Vector4(0.25, 0.5, 0.25, 0.5)), "frame 5 of 4x2 -> uv rect (0.25,0.5,0.25,0.5): %s" % r)
	check(PS1Convert.mode_of(sp.material_override) == "billboard", "lit sprite uses billboard material")
	sp.lit = false
	check(PS1Convert.mode_of(sp.material_override) == "billboard_unlit", "unlit sprite uses billboard_unlit")
	check(sp.material_override.get_shader_parameter("use_vertex_color") == false, "unlit sprite ignores vertex color")
	PS1.set_composite(1.0)
	check(PS1.get_global("ps1_composite") == 1.0, "composite filter on")
	PS1.set_composite(0.0)
	sp.queue_free()

func _test_convert() -> void:
	var missing: Array[String] = []
	for mode: String in PS1Convert.SHADERS:
		if not (PS1Convert.SHADERS[mode] as Shader).get_shader_uniform_list().any(func(u): return u.name == "flash_scale"):
			missing.append(mode)
	check(missing.is_empty(), "every material mode has flash_scale %s" % [missing])
	print("PS1Convert")
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.3
	var m := PS1Convert.to_ps1(sm)
	check(PS1Convert.mode_of(m) == "cutout", "alpha scissor -> cutout")
	check(is_equal_approx(m.get_shader_parameter("alpha_cut"), 0.3), "keeps the scissor threshold")
	var sm2 := StandardMaterial3D.new()
	sm2.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	check(PS1Convert.mode_of(PS1Convert.to_ps1(sm2)) == "dither_alpha", "alpha blend -> dither_alpha")

func _test_grid_level() -> void:
	print("PS1GridLevel")
	var lvl := PS1GridLevel.new()
	add_child(lvl)
	var floor_s := _piece_scene("floor", false)
	var wall_s := _piece_scene("wall", true)
	var r := lvl.place(floor_s, Vector3i(2, 0, -1))
	check(r[0].position == Vector3(4, 0, -2), "cell -> position (cell 2 m)")
	check(lvl.local_to_cell(Vector3(4.6, 0.2, -2.7)) == Vector3i(2, 0, -1), "position -> cell")
	r = lvl.place(floor_s, Vector3i(2, 0, -1))
	check(r[1].size() == 1 and lvl.pieces_at(Vector3i(2, 0, -1)).size() == 1, "same slot replaces")
	lvl.place(wall_s, Vector3i(2, 0, -1), 0)
	lvl.place(wall_s, Vector3i(2, 0, -1), 1)
	check(lvl.pieces_at(Vector3i(2, 0, -1)).size() == 3, "edge pieces: one per edge + floor")
	var w1: Node3D = lvl.pieces_at(Vector3i(2, 0, -1), "wall:1")[0]
	check(w1.global_transform * Vector3(0, 0, -1) == Vector3(5, 0, -2).snapped(Vector3.ONE * 0.001) or
		(w1.global_transform * Vector3(0, 0, -1)).distance_to(Vector3(5, 0, -2)) < 0.01, "rot 1 = east edge")
	var gone := lvl.erase(Vector3i(2, 0, -1), "wall:0")
	check(gone.size() == 1 and lvl.pieces_at(Vector3i(2, 0, -1)).size() == 2, "erase one slot")
	var n := lvl.paint_ascii(PackedStringArray(["#.", ".#"]), {"#": [floor_s], ".": [[wall_s, 2]]}, 1, Vector2i(10, 10))
	check(n == 4 and lvl.pieces_at(Vector3i(11, 1, 10), "wall:2").size() == 1, "paint_ascii")
	for g in gone:
		g.free()
	# auto walls
	var auto := PS1GridLevel.new()
	add_child(auto)
	auto.auto_wall = wall_s
	auto.auto_ceiling = _piece_scene("ceiling", false)
	auto.place(floor_s, Vector3i(0, 0, 0))
	var a1 := auto.update_auto([Vector3i(0, 0, 0)])
	check(a1[0].size() == 5, "1 floor -> 4 walls + ceiling (%d)" % a1[0].size())
	auto.place(floor_s, Vector3i(1, 0, 0))
	var a2 := auto.update_auto([Vector3i(1, 0, 0)])
	check(a2[1].size() == 1 and auto.pieces_at(Vector3i(0, 0, 0), "wall:1").is_empty(), "neighbor floor removes the shared wall")
	check(auto.pieces_at(Vector3i(1, 0, 0), "wall:1").size() == 1 and auto.pieces_at(Vector3i(1, 0, 0), "wall:3").is_empty(), "new cell walls only outside")
	for e in auto.erase(Vector3i(1, 0, 0), "floor"):
		e.free()
	var a3 := auto.update_auto([Vector3i(1, 0, 0)])
	check(auto.pieces_at(Vector3i(0, 0, 0), "wall:1").size() == 1 and auto.pieces_at(Vector3i(1, 0, 0)).is_empty(), "erasing floor restores the wall, cleans the cell")
	for x in a2[1] + a3[1]:
		if is_instance_valid(x) and x.get_parent() == null:
			x.free()
	auto.queue_free()
	lvl.queue_free()

func _piece_scene(slot: String, edge: bool) -> PackedScene:
	var n := StaticBody3D.new()
	n.set_meta("ps1_slot", slot)
	if edge:
		n.set_meta("ps1_edge", true)
	var ps := PackedScene.new()
	ps.pack(n)
	n.free()
	return ps

class _Probe extends Node3D:
	var calls := []
	func hello(x) -> void:
		calls.append(x)

func _test_events() -> void:
	print("PS1Event")
	PS1Events.reset()
	var ev := PS1Event.new()
	ev.name = "Chest"
	var probe := _Probe.new()
	probe.name = "Probe"
	ev.add_child(probe)
	var closed := Node3D.new(); closed.name = "Closed"; ev.add_child(closed)
	var open := Node3D.new(); open.name = "Open"; ev.add_child(open)
	# page 1: interact -> if gold >= 0 then call probe + set $taken = 1 + gold += 5
	var p1 := PS1EventPage.new()
	p1.graphic = NodePath("Closed")
	var call := PS1CmdCall.new(); call.target = NodePath("Probe"); call.method = "hello"; call.args = ["hi"]
	var taken := PS1CmdSetVar.new(); taken.variable = "$taken"; taken.value = 1
	var gold := PS1CmdSetVar.new(); gold.variable = "gold"; gold.op = PS1CmdSetVar.Op.ADD; gold.value = 5
	var cif := PS1CmdIf.new(); cif.condition.variable = "gold"; cif.condition.op = PS1Condition.Op.GREATER_OR_EQUAL; cif.condition.value = 0
	cif.then_commands = [call, taken]
	var never := PS1CmdSetVar.new(); never.variable = "never"; never.value = 9
	cif.else_commands = [never]
	p1.commands = [cif, gold]
	# page 2: only after $taken == 1 (no trigger)
	var p2 := PS1EventPage.new()
	p2.trigger = PS1EventPage.Trigger.NONE
	p2.graphic = NodePath("Open")
	p2.condition = PS1Condition.new(); p2.condition.variable = "$taken"; p2.condition.value = 1
	ev.pages = [p1, p2]
	add_child(ev)
	var actor := Node3D.new()
	add_child(actor)
	await get_tree().process_frame
	await get_tree().process_frame
	check(ev.page == p1 and closed.visible and not open.visible, "page 1 active, its graphic shown")
	check(ev.can_interact(actor), "can interact in range")
	actor.position = Vector3(10, 0, 0)
	check(not ev.can_interact(actor), "not out of range")
	actor.position = Vector3.ZERO
	var started := [0]
	var on_start := func(): started[0] += 1
	PS1Events.signals().event_started.connect(on_start)
	await ev.run(actor)
	check(probe.calls == ["hi"], "call method ran (%s)" % [probe.calls])
	check(PS1Events.get_var("gold") == 5 and PS1Events.get_var("never") == 0, "if/then + add var")
	check(ev.page == p2 and open.visible and not closed.visible, "local var switched to page 2")
	check(not ev.can_interact(actor) and started[0] == 1, "page 2 has no trigger; started signal once")
	PS1Events.signals().event_started.disconnect(on_start)
	# choices through the default dialog box
	var ch := PS1CmdChoice.new()
	ch.question = "Pray?"
	var a := PS1CmdSetVar.new(); a.variable = "prayed"; a.value = 1
	var b := PS1CmdSetVar.new(); b.variable = "prayed"; b.value = 2
	ch.branches[0].commands = [a]
	ch.branches[1].commands = [b]
	var txt := PS1CmdText.new(); txt.speaker = "Stone"; txt.text = "Here lies..."
	var p3 := PS1EventPage.new(); p3.commands = [txt, ch]
	var done := [false]
	var runner := func(): await ev.run(actor, p3); done[0] = true
	runner.call()
	for i in 3: await get_tree().process_frame
	var box := PS1Events.dialog()
	check(box.is_open(), "dialog box opened for Show Text")
	box.debug_confirm()
	for i in 3: await get_tree().process_frame
	box.debug_confirm(1)
	for i in 3: await get_tree().process_frame
	check(done[0] and PS1Events.get_var("prayed") == 2, "choice picked branch 2")
	check(ch.describe().contains("[Yes]") and cif.describe() == "If gold >= 0", "describe(): %s | %s" % [ch.describe(), cif.describe()])
	ev.queue_free()
	actor.queue_free()

func _test_particles() -> void:
	print("PS1Particles")
	var p := PS1Particles.preset("embers")
	p.update_fps = 1000.0
	add_child(p)
	await get_tree().create_timer(0.5).timeout   # tempo real: quadros headless podem durar ~1 ms
	check(p.alive_count() > 0, "continuous emitter spawns (%d alive)" % p.alive_count())
	var b := PS1Particles.spawn(self, "sparks", Vector3(3, 1, 0))
	b.update_fps = 1000.0
	await get_tree().process_frame
	check(b.alive_count() == b.burst_count, "one-shot burst at spawn (%d)" % b.alive_count())
	check(b._pos[0].distance_to(Vector3(3, 1, 0)) < 0.5, "burst happens where it was placed (deferred)")
	b.amount = 4
	check(b.alive_count() <= 4 and b._pos.size() == 4, "amount can shrink at runtime")
	var t0 := Time.get_ticks_msec()
	while is_instance_valid(b) and Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
	check(not is_instance_valid(b), "one-shot frees itself")
	for n in ["embers", "sparks", "smoke", "mist", "dust", "ash", "motes", "soul", "burst", "blood", "fog_puff"]:
		var q := PS1Particles.preset(n)
		check(q.texture_name != "" and PS1Particles.sheet(q.texture_name) != null, "preset " + n)
		q.free()
	p.queue_free()

func _test_audio() -> void:
	print("PS1Audio")
	PS1Audio.setup()
	check(AudioServer.get_bus_index("SFX") != -1 and AudioServer.get_bus_index("Music") != -1, "buses created")
	var old := PS1Audio.sound_dir
	PS1Audio.sound_dir = "res://tests/_no_such_dir"
	check(PS1Audio.streams("nothing").is_empty(), "missing sound -> empty list, no crash")
	PS1Audio.sound_dir = old
	var gen := AudioStreamGenerator.new()
	check(PS1Audio.play(gen, Vector3.ZERO) != null, "play 3D stream")
	PS1Audio.set_reverb(0.9, 0.4)
	var rv := AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0) as AudioEffectReverb
	check(is_equal_approx(rv.room_size, 0.9), "set_reverb")

func _test_crt() -> void:
	print("CRT")
	var w := get_window()
	var before := w.content_scale_mode
	PS1.set_crt(1.0)
	await get_tree().process_frame
	check(w.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and is_equal_approx(float(PS1.get_global("ps1_crt")), 1.0), "crt on: native resolution")
	PS1.set_crt(0.0)
	await get_tree().process_frame
	check(w.content_scale_mode == before, "crt off: back to the base stretch mode")

func _test_vertex_paint() -> void:
	print("PS1VertexPaint")
	var root := Node3D.new()
	add_child(root)
	# a floor with a wall on it: AO must darken the floor next to the wall, not far away
	var floor_ := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(6, 6); pm.subdivide_width = 11; pm.subdivide_depth = 11
	floor_.mesh = pm
	floor_.material_override = PS1.make(null, {})
	root.add_child(floor_)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6, 3, 0.4); cs.shape = bs
	wall.add_child(cs); wall.position = Vector3(0, 1.5, -2.0)
	root.add_child(wall)
	var copy := MeshInstance3D.new(); copy.mesh = pm; root.add_child(copy)
	var n: int = await PS1VertexPaint.ambient_occlusion(floor_, 1.5, 0.8)
	check(n > 100, "AO painted %d vertices" % n)
	check(copy.mesh == pm and floor_.mesh != pm, "painting made the mesh unique (copy untouched)")
	var arr := floor_.mesh.surface_get_arrays(0)
	var near := 1.0
	var far := 0.0
	for i in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		var v: Vector3 = arr[Mesh.ARRAY_VERTEX][i]
		var l: float = (arr[Mesh.ARRAY_COLOR][i] as Color).get_luminance()
		if v.z < -1.6 and absf(v.x) < 2.0: near = minf(near, l)
		if v.z > 2.0: far = maxf(far, l)
	check(near < far - 0.15, "AO darker by the wall (%.2f) than in the open (%.2f)" % [near, far])
	check(floor_.material_override.get_shader_parameter("use_vertex_color") == true, "material shows vertex colors")
	PS1VertexPaint.clear(floor_)
	PS1VertexPaint.gradient(floor_, Color(0.2, 0.2, 0.2), Color.WHITE, 0.0, 1.0)
	check(is_equal_approx((floor_.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0] as Color).r, 0.2), "gradient at floor height")
	# bake multiplies by paint
	var light := OmniLight3D.new(); light.position = Vector3(0, 2, 2); light.omni_range = 10; root.add_child(light)
	PS1Bake.bake_mesh(floor_, Color(1, 1, 1), [])
	var baked: Color = floor_.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR][0]
	check(absf(baked.r - 0.1) < 0.01, "bake multiplies light by paint (%.3f, expected 0.1)" % baked.r)
	root.queue_free()

func _test_level_gen() -> void:
	print("PS1LevelGen")
	var bad := 0
	var total := 0
	for st in PS1LevelGen.STYLE_NAMES.size():
		for sd in 12:
			for sz in [Vector2i(12, 12), Vector2i(24, 40), Vector2i(48, 48)]:
				var m := PS1LevelGen.generate({style = st, seed = sd, width = sz.x, depth = sz.y, enemies = 5})
				var ck := m.check()
				total += 1
				var ok: bool = ck.floors > 0 and ck.unreachable.is_empty() and m.is_floor(m.start) and m.is_floor(m.end) \
					and m.start != m.end and not m.solid(m.start) and not m.solid(m.end)
				for sp in m.spawns:
					if not m.is_floor(sp) or m.solid(sp) or sp == m.start:
						ok = false
				if not ok:
					bad += 1
					if bad < 4:
						print("    bad: %s seed %d %s: %s" % [PS1LevelGen.STYLE_NAMES[st], sd, sz, ck])
	check(bad == 0, "%d maps (5 styles x 12 seeds x 3 sizes) connected, start/end/spawns valid (%d bad)" % [total, bad])
	var a := PS1LevelGen.generate({style = 0, seed = 42})
	var b := PS1LevelGen.generate({style = 0, seed = 42})
	var c := PS1LevelGen.generate({style = 0, seed = 43})
	check(a.ascii() == b.ascii() and a.ascii() != c.ascii(), "same seed = same map, other seed = other map")
	var lvl := PS1GridLevel.new()
	lvl.cache_path = "user://test_gen_bake.res"
	var m := PS1LevelGen.generate({style = PS1LevelGen.Style.CATACOMBS, seed = 1, width = 16, depth = 16})
	var r: Array = m.build(lvl)
	var starts: Array = r[0].filter(func(n): return n.is_in_group("ps1_gen_start"))
	check(r[0].size() > 100 and r[1].is_empty() and starts.size() == 1, "build: %d pieces, one start marker" % r[0].size())
	var r2: Array = m.build(lvl, null, 0, Vector2i.ZERO, false)
	check(lvl.pieces().size() == r[0].size(), "building again without clear replaces cell by cell (%d pieces)" % lvl.pieces().size())
	for n in r2[1]:
		n.free()
	lvl.free()

func _test_on_signal() -> void:
	print("PS1Event on signal (drops)")
	var mon := Node3D.new()
	var gd := GDScript.new()
	gd.source_code = "extends Node3D\nsignal died(who)\nfunc kill():\n\tdied.emit(self)\n"
	gd.reload()
	mon.set_script(gd)
	mon.position = Vector3(5, 0, -3)
	add_child(mon)
	check(PS1Event.death_signal_of(mon) == "died", "death signal detected on the monster")
	var loot := Node3D.new()
	loot.name = "Loot"
	var ps := PackedScene.new()
	ps.pack(loot)
	loot.free()
	var ev := PS1Event.new()
	var page := PS1EventPage.new()
	page.trigger = PS1EventPage.Trigger.ON_SIGNAL
	page.signal_name = &"died"
	var kills := PS1CmdSetVar.new(); kills.variable = "test_kills"; kills.op = PS1CmdSetVar.Op.ADD
	var spawn := PS1CmdSpawn.new(); spawn.scene = ps; spawn.bounce = false
	var always := PS1CmdChance.new(); always.percent = 100.0; always.then_commands = [spawn]
	var never := PS1CmdChance.new(); never.percent = 0.0; never.has_else = true
	var flag := PS1CmdSetVar.new(); flag.variable = "test_else"; flag.value = 1
	never.else_commands = [flag]
	page.commands = [kills, always, never]
	ev.pages = [page]
	ev.position = Vector3(-1, 0, 0)   # the event is NOT where the monster dies
	mon.add_child(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	mon.global_position = Vector3(7, 0, -4)   # it walked before dying
	mon.kill()
	await get_tree().process_frame
	var drops := get_tree().current_scene.find_children("Loot*", "", false, false)
	check(PS1Events.get_var("test_kills") == 1 and PS1Events.get_var("test_else") == 1, "on-defeated page ran (var + chance else)")
	check(drops.size() == 1 and drops[0].global_position.distance_to(Vector3(7, 0, -4)) < 0.01, "drop spawned where the monster fell")
	mon.kill()
	await get_tree().process_frame
	check(PS1Events.get_var("test_kills") == 2, "runs again on the next death (conditions decide 'once')")
	var t := PS1CmdText.new()
	PS1Events.set_var("runes", 2)
	check(PS1CmdText.format("Runes: {runes}/3", null) == "Runes: 2/3", "{variables} in text")
	for d in get_tree().current_scene.find_children("Loot*", "", false, false):
		d.queue_free()
	mon.queue_free()

func _test_settings() -> void:
	print("PS1Settings")
	var jb := PS1Settings.string_to_event("joy:0")
	var ja := PS1Settings.string_to_event("axis:1:-1")
	check(jb.device == -1 and ja.device == -1, "saved pad bindings answer every controller, not only pad 0")
	PS1Settings.setup()
	PS1Settings.set_value("video/jitter", false)
	check(float(PS1.get_global("ps1_jitter_enabled")) == 0.0, "jitter off applied to the shader global")
	PS1Settings.set_value("video/jitter", true)
	PS1Audio.setup()
	PS1Settings.set_value("audio/music", 50.0)
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	check(absf(db - linear_to_db(0.5)) < 0.1, "music 50%% -> %.1f dB" % db)
	PS1Settings.set_value("audio/sfx", 400.0)
	check(PS1Settings.get_value("audio/sfx") == 100.0, "ranges are clamped")
	PS1Settings.set_value("video/brightness", 120.0)
	var cf := ConfigFile.new()
	cf.load(PS1Settings.PATH)
	check(cf.get_value("video", "brightness") == 120.0, "saved to %s" % PS1Settings.PATH)
	PS1Settings.reset_section("video")
	check(PS1Settings.get_value("video/brightness") == 100.0, "reset section")
	# custom option + rebinding with swap
	var hits := [0]
	PS1Settings.add_option({key = "game/shake", section = "video", label = "Screen shake", type = "bool", default = true,
		apply = func(_v): hits[0] += 1})
	PS1Settings.set_value("game/shake", false)
	check(hits[0] >= 1 and PS1Settings.get_value("game/shake") == false, "custom option applied")
	for a in ["t_jump", "t_attack"]:
		if not InputMap.has_action(a): InputMap.add_action(a)
		InputMap.action_erase_events(a)
	var k1 := InputEventKey.new(); k1.physical_keycode = KEY_SPACE
	var k2 := InputEventKey.new(); k2.physical_keycode = KEY_F
	InputMap.action_add_event("t_jump", k1)
	InputMap.action_add_event("t_attack", k2)
	PS1Settings.add_binding("t_jump", "Jump")
	PS1Settings.add_binding("t_attack", "Attack")
	var nk := InputEventKey.new(); nk.physical_keycode = KEY_F
	PS1Settings.rebind("t_jump", "kb", nk)
	check(PS1Settings.event_label(PS1Settings.binding("t_jump").kb) != "" and InputMap.action_has_event("t_jump", nk)
		and PS1Settings.event_to_string(PS1Settings.binding("t_attack").kb) == "key:%d" % KEY_SPACE, "rebind F to jump swaps attack to Space")
	var j := PS1Settings.string_to_event("axis:5:1")
	check(j is InputEventJoypadMotion and PS1Settings.event_label(j) == "RT", "gamepad trigger serialized (%s)" % PS1Settings.event_label(j))
	PS1Settings.reset_section("controls")
	check(PS1Settings.event_to_string(PS1Settings.binding("t_jump").kb) == "key:%d" % KEY_SPACE, "reset restores bindings")
	PS1Settings.reset_section("audio")
	for k in ["game/shake", "bindings/t_jump", "bindings/t_attack"]:
		PS1Settings.remove_option(k)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PS1Settings.PATH))

func _test_locale() -> void:
	print("PS1Locale")
	var tr_es := Translation.new()
	tr_es.locale = "es"
	tr_es.add_message("Open the chest", "Abrir el cofre")
	tr_es.add_message("Runes: {runes}/3", "Runas: {runes}/3")
	TranslationServer.add_translation(tr_es)
	PS1Locale.set_language("es")
	check(PS1Locale.t("Open the chest") == "Abrir el cofre" and PS1Locale.t("Untranslated") == "Untranslated", "translate + fallback to the original")
	PS1Events.set_var("runes", 2)
	check(PS1CmdText.format(PS1Locale.t("Runes: {runes}/3"), null) == "Runas: 2/3", "translated text keeps {variables}")
	var ev := PS1Event.new()
	var pg := PS1EventPage.new(); pg.prompt = "Open the chest"
	ev.pages = [pg]
	ev.page = pg
	check(ev.prompt_text() == "Abrir el cofre", "event prompts are translated")
	ev.free()
	PS1Locale.set_language("en")
	TranslationServer.remove_translation(tr_es)
	var csv := "user://test_strings.csv"
	if FileAccess.file_exists(csv): DirAccess.remove_absolute(ProjectSettings.globalize_path(csv))
	var r := PS1Locale.update_csv(csv, ["pt", "es"], "en", ["res://tests"])
	var r2 := PS1Locale.update_csv(csv, ["pt", "es"], "en", ["res://tests"])
	var txt := FileAccess.get_file_as_string(csv)
	check(r.added > 0 and r2.added == 0 and txt.begins_with("keys,en,pt,es") and txt.contains("Collected by the CSV test"),
		"CSV: %d texts collected, second run adds none" % r.added)
	print("    (%s)" % tr("Collected by the CSV test"))

func _test_anim() -> void:
	print("PS1Anim")
	var src := Animation.new(); src.length = 2.0
	var dst := Animation.new(); dst.length = 1.0
	var ts := src.add_track(Animation.TYPE_ROTATION_3D); src.track_set_path(ts, "Skel:LeftLeg")
	src.rotation_track_insert_key(ts, 0.0, Quaternion.IDENTITY)
	src.rotation_track_insert_key(ts, 2.0, Quaternion(Vector3.RIGHT, PI * 0.5))
	var hp := src.add_track(Animation.TYPE_POSITION_3D); src.track_set_path(hp, "Skel:Hips")
	src.position_track_insert_key(hp, 0.0, Vector3(5, 1.0, 5)); src.position_track_insert_key(hp, 2.0, Vector3(5, 0.5, 5))
	var td := dst.add_track(Animation.TYPE_ROTATION_3D); dst.track_set_path(td, "Skel:LeftLeg")
	dst.rotation_track_insert_key(td, 0.0, Quaternion.IDENTITY)
	var hd := dst.add_track(Animation.TYPE_POSITION_3D); dst.track_set_path(hd, "Skel:Hips")
	dst.position_track_insert_key(hd, 0.0, Vector3(0, 1.0, 0))
	# dst 0..1 plays src 1..2
	var n := PS1Anim.graft(dst, src, PackedStringArray(["Hips", "LeftLeg"]), [Vector2(0, 1), Vector2(1, 2)])
	var q := dst.rotation_track_interpolate(td, 0.0)
	var hip := dst.position_track_interpolate(hd, 1.0)
	check(n == 2 and absf(q.get_angle() - PI * 0.25) < 0.05, "graft time-warps the leg (%.2f rad at t=0)" % q.get_angle())
	check(absf(hip.y - 0.5) < 0.01 and hip.x == 0.0, "root height follows the source, X/Z stay (%s)" % hip)
	var sk := Skeleton3D.new()
	for b in ["Hips", "Spine", "Spine1", "LeftUpLeg", "LeftLeg", "RightUpLeg"]:
		sk.add_bone(b)
	sk.set_bone_parent(1, 0); sk.set_bone_parent(2, 1); sk.set_bone_parent(3, 0); sk.set_bone_parent(4, 3); sk.set_bone_parent(5, 0)
	var lb := PS1Anim.lower_body(sk)
	check(lb.size() == 4 and not "Spine" in lb and "LeftLeg" in lb, "lower_body = hips + legs (%s)" % ",".join(lb))
	sk.free()

func _test_mist() -> void:
	print("PS1Mist")
	var m := PS1Mist.new()
	m.layers = 3
	add_child(m)
	var quads := m.find_children("*", "MeshInstance3D", true, false)
	check(quads.size() == 3 and m.find_children("*", "PS1Particles", true, false).size() == 1, "3 layers + motes")
	m.layers = 2
	await get_tree().process_frame
	check(m.find_children("*", "MeshInstance3D", true, false).size() == 2, "rebuilds when changed")
	m.queue_free()

func _test_shockwave() -> void:
	print("PS1Shockwave")
	var floor_ := StaticBody3D.new()
	add_child(floor_)
	var near := Node3D.new(); near.add_to_group("t_wave"); add_child(near); near.position = Vector3(0.5, 0, 0)
	var far_ := Node3D.new(); far_.add_to_group("t_wave"); add_child(far_); far_.position = Vector3(4, 0, 0)
	var high := Node3D.new(); high.add_to_group("t_wave"); add_child(high); high.position = Vector3(0, 2.0, 3)
	var out_ := Node3D.new(); out_.add_to_group("t_wave"); add_child(out_); out_.position = Vector3(9, 0, 0)
	var w := PS1Shockwave.spawn(self, Vector3.ZERO, 6.0, 0.5, "t_wave")
	w.min_radius = 1.5
	var hits := []
	w.reached.connect(func(b): hits.append(b))
	for i in 45: await get_tree().physics_frame
	check(far_ in hits and not near in hits and not high in hits and not out_ in hits,
		"reaches 4 m, not inside min_radius, not above it, not beyond 6 m (%d hits)" % hits.size())
	for i in 90: await get_tree().physics_frame
	check(not is_instance_valid(w), "frees itself")
	for n in [floor_, near, far_, high, out_]: n.queue_free()

func _test_gothic() -> void:
	var g := PS1Gothic.new()
	g.wall(Vector3.ZERO, 10.0, 6.0, 1.0)
	g.tower(Vector3(5, 0, 0), 2.0, 10.0)
	g.portal(Vector3(0, 0, 3), 5.0, 8.0, 3.0, 2.0, 1.0)
	g.steps(Vector3(0, 0, 8), 3.0, 5)
	g.surface("glow")
	g.lancet(Vector3(0, 2, 0.51), 1.0, 2.0)
	g.rose(Vector3(0, 5, 0.51), 0.8)
	var m := g.mesh()
	check(m.get_surface_count() == 2, "gothic: one surface per name")
	check(g.surface_names == PackedStringArray(["glow", "stone"]), "gothic: surface names sorted")
	check(m.surface_get_name(0) == "glow", "gothic: surface named in the mesh")
	var aabb := m.get_aabb()
	check(aabb.size.x >= 10.0 and aabb.end.y >= 10.0, "gothic: mesh covers the shapes")
	# every face of a closed box points outward
	var b := PS1Gothic.new()
	b.box(Vector3.ZERO, Vector3(2, 2, 2), 0.0, true)
	var arr := b.mesh().surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var outward := true
	var wind_ok := true
	for i in range(0, v.size(), 3):
		var c := (v[i] + v[i + 1] + v[i + 2]) / 3.0
		if n[i].dot(c) <= 0.0: outward = false
		# Godot front faces are clockwise: (b - a) x (c - a) points AGAINST the normal
		if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i]) >= 0.0: wind_ok = false
	check(outward, "gothic: box normals point outward")
	check(wind_ok, "gothic: front faces wound clockwise")
	var body := g.build({stone = PS1.material(PS1Textures.ashlar()), glow = PS1.material(PS1Textures.flat(Color.ORANGE))})
	var shapes := body.find_children("*", "CollisionShape3D", false, false)
	check(body is StaticBody3D and shapes.size() >= 6, "gothic: build() adds collision shapes")
	var mi := body.get_child(0) as MeshInstance3D
	check(mi.get_surface_override_material(0) != mi.get_surface_override_material(1), "gothic: materials per surface")
	body.free()
	# vertex paint keeps per-surface materials of built pieces
	var painted := g.build({stone = PS1.material(PS1Textures.ashlar()), glow = PS1.material(PS1Textures.flat(Color.ORANGE))}, false) as MeshInstance3D
	add_child(painted)
	PS1VertexPaint.fill(painted, Color(0.5, 0.5, 0.5))
	check(painted.get_active_material(0) != null and painted.get_active_material(1) != null, "gothic: vertex paint keeps surface materials")
	painted.free()
	var tree := PS1Gothic.new()
	tree.dead_tree(Vector3.ZERO, 5.0, 3)
	check(tree.mesh().get_aabb().end.y > 3.0, "gothic: dead tree has height")
	for tex in [PS1Textures.ashlar(), PS1Textures.flagstones(), PS1Textures.slate_roof(), PS1Textures.banner()]:
		check(tex.get_width() == 64, "gothic: texture generated")

func _test_backdrop() -> void:
	var bd := PS1Backdrop.new()
	add_child(bd)
	var r := PS1Backdrop.ridge(2, 200.0, 40.0)
	check(r.get_aabb().size.x >= 190.0, "backdrop: ridge spans its length")
	var g := PS1Gothic.new()
	g.box(Vector3.ZERO, Vector3(4, 4, 4))
	g.surface("glow")
	g.lancet(Vector3(0, 0, 2.05), 1.0, 1.0)
	var mi := bd.add_mesh(g.mesh(), Transform3D(Basis(), Vector3(0, 0, -100)), 0.3)
	var m0 := mi.get_surface_override_material(0) as ShaderMaterial
	var m1 := mi.get_surface_override_material(1) as ShaderMaterial
	check(m0 != null and m0.get_shader_parameter("emission") == 1.0, "backdrop: glow surface emits")
	check(m1.get_shader_parameter("emission") == 0.0, "backdrop: stone surface is a silhouette")
	check(mi.extra_cull_margin > 1000.0, "backdrop: never culled by far plane")
	var sea := bd.add_mist_sea()
	check(sea.get_surface_override_material(0) != null, "backdrop: mist sea")
	bd.free()

func _test_creature() -> void:
	for c in [PS1Creature.rat(), PS1Creature.crawler(), PS1Creature.rat_king(5), PS1Creature.gargoyle()]:
		add_child(c)
		var ap: AnimationPlayer = c.animation_player()
		check(ap != null, "creature: has an AnimationPlayer")
		for a in ["idle", "walk", "run", "attack", "slam", "spin", "hit", "die", "pounce", "perch", "wake"]:
			check(ap.has_animation(a), "creature: animation %s" % a)
		check((c.find_child("WingL", true, false) != null) == (c.wing_span > 0.0), "creature: wings only when wing_span > 0")
		check(c.heads().size() == c.cluster, "creature: one head per body")
		ap.play("attack")
		ap.seek(0.45, true)
		var head: Node3D = c.heads()[0]
		check(head.global_position.z < -0.2, "creature: head is in front (faces -Z)")
		c.free()
	var g := PS1Gothic.new()
	g.sewer(Vector3.ZERO, 20.0, 8.0, 4.5, 1.8, 1.0, PackedFloat32Array([10.0]))
	g.room(Vector3(0, 0, -26), Vector3(10, 6, 12), [Vector3(2, 0, 8), Vector3(0, 0, 4)])
	var body := g.build({stone = PS1.material(PS1Textures.ashlar())})
	check(body.find_children("*", "CollisionShape3D", false, false).size() > 10, "gothic: sewer/room colliders")
	body.free()

func _test_collapse() -> void:
	var c := PS1Collapse.new()
	c.duration = 0.4
	c.rocks = 6
	c.ceiling = 1.0
	var shakes := [0]
	c.rumble.connect(func(_s): shakes[0] += 1)
	add_child(c)
	await get_tree().create_timer(2.5).timeout
	check(shakes[0] > 0, "collapse: shakes")
	check(c.get_child_count() == 6, "collapse: rubble stays")
	c.free()
	var tr := PS1Collapse.tremor(self, Vector3(300, 0, 0), 3.0, 0.5, 0.5, 2.0)
	var dust := [0]
	await get_tree().create_timer(0.3).timeout
	for n in get_children():
		if n is PS1Particles and n.global_position.y > 1.5 and n.global_position.x > 290.0:
			dust[0] += 1
	await tr.finished
	await get_tree().create_timer(0.2).timeout
	check(dust[0] > 0 and tr.get_child_count() == 0, "collapse: tremor sifts dust, leaves no rubble (%d streams)" % dust[0])
	tr.free()

## An event freed mid-run (scene change) must release PS1Events.running.
func _test_event_freed() -> void:
	var ev := PS1Event.new()
	var pg := PS1EventPage.new()
	pg.trigger = PS1EventPage.Trigger.NONE
	var w := PS1CmdWait.new(); w.seconds = 5.0
	pg.commands = [w]
	ev.pages = [pg]
	add_child(ev)
	var before := PS1Events.running
	ev.run(null, pg)
	check(PS1Events.running == before + 1, "events: running while the page runs")
	ev.free()
	check(PS1Events.running == before, "events: freed event releases the running count")
	var g := PS1Gothic.new()
	g.tombstone(Vector3.ZERO)
	g.cross(Vector3(2, 0, 0))
	g.grave_sword(Vector3(4, 0, 0))
	var b := g.build({stone = PS1.material(PS1Textures.ashlar())})
	check(b.find_children("*", "CollisionShape3D", false, false).size() == 3, "gothic: graveyard props collide")
	b.free()

func _test_sequence() -> void:
	var seq := PS1Sequence.new()
	seq.name = "TestBells"
	seq.order = PackedStringArray(["moon", "valley", "dead"])
	add_child(seq)
	var fails := [0]
	var solved := [0]
	seq.failed.connect(func(_id): fails[0] += 1)
	seq.solved.connect(func(): solved[0] += 1)
	check(seq.expected() == "moon", "sequence: starts at the first id")
	check(seq.step("valley") == PS1Sequence.Result.WRONG, "sequence: wrong first step")
	check(seq.step("moon") == PS1Sequence.Result.CORRECT and seq.progress() == 1, "sequence: right step advances")
	check(seq.step("dead") == PS1Sequence.Result.WRONG and seq.progress() == 0, "sequence: wrong step resets")
	check(seq.step("moon") == PS1Sequence.Result.CORRECT and seq.step("moon") == PS1Sequence.Result.CORRECT and seq.progress() == 1,
		"sequence: repeating the first step restarts at 1")
	seq.step("valley")
	check(seq.step("dead") == PS1Sequence.Result.SOLVED and seq.is_solved(), "sequence: solved")
	check(PS1Events.get_var("test_bells_solved") == 1, "sequence: solved variable set")
	check(seq.step("moon") == PS1Sequence.Result.DONE, "sequence: done after solved")
	check(fails[0] == 3 and solved[0] == 1, "sequence: signals (%d fails, %d solved)" % [fails[0], solved[0]])
	seq.free()

func _test_projectile() -> void:
	var v := PS1Projectile.aim(Vector3.ZERO, Vector3(0, 0, -20), 25.0, 6.0)
	check(absf(v.length() - 25.0) < 0.01 and v.y > 0.0 and v.z < 0.0, "projectile: aims up a bit to reach")
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4, 4, 0.5)
	cs.shape = bs; wall.add_child(cs)
	wall.position = Vector3(0, 1, -8)
	add_child(wall)
	var a := PS1Projectile.arrow()
	a.stick_time = 0.3
	add_child(a)
	var hits := [0]
	a.hit_world.connect(func(_p, _n, c):
		if c == wall:
			hits[0] += 1)
	a.launch(Vector3(0, 1, 0), Vector3(0, 1, -8), 30.0)
	await get_tree().create_timer(0.6).timeout
	check(hits[0] == 1, "projectile: hits the wall")
	await get_tree().create_timer(0.4).timeout
	check(not is_instance_valid(a), "projectile: gone after stick_time")
	wall.free()

func _test_biped() -> void:
	var b := PS1Biped.archer()
	add_child(b)
	var ap := b.animation_player()
	for n in ["idle", "walk", "walk_back", "run", "shoot", "bash", "hit", "die"]:
		check(ap.has_animation(n), "biped: animation %s" % n)
	var released := [0]
	b.released.connect(func(): released[0] += 1)
	ap.play("shoot")
	ap.seek(1.1, true)
	check(b.string_pull > 0.9, "biped: string drawn at full draw (%.2f)" % b.string_pull)
	var hl := b.part("HandL")
	check(hl.global_position.z < -0.35 and hl.global_position.y > 1.2, "biped: bow arm points forward at full draw")
	ap.seek(1.3, true)
	check(released[0] == 1 and b.string_pull < 0.1, "biped: released once")
	ap.play("idle")
	ap.seek(0.5, true)
	var head := b.part("Head")
	check(head.global_position.y > 1.35, "biped: head up high (%.2f)" % head.global_position.y)
	b.free()
	# 1.6 grotesques: new animations; custom animation keeps the defaults
	var d := PS1Biped.drowned()
	d.add_animation("wave", [[0.0, {}], [0.5, {"ArmR": {dir = Vector3(0.3, 1, 0)}}]])
	add_child(d)
	ap = d.animation_player()
	for n in ["idle", "spew", "claw", "hang", "drop", "wave"]:
		check(ap.has_animation(n), "biped: drowned has %s" % n)
	check(d.find_child("Belly", true, false) != null, "biped: drowned has a belly")
	d.free()
	var hg := PS1Biped.hanged()
	add_child(hg)
	ap = hg.animation_player()
	ap.play("idle"); ap.seek(0.5, true)
	var hand_idle := hg.part("HandR").global_position.y
	ap.play("hang"); ap.seek(0.5, true)
	check(hg.part("HandR").global_position.y > hg.part("Head").global_position.y + 0.3, "biped: hang = hands above the head")
	check(hand_idle < 0.95, "biped: hanged arms reach low (%.2f)" % hand_idle)
	hg.free()
	var lc := PS1Creature.leech()
	add_child(lc)
	check(lc.find_child("Mouth", true, false) != null and lc.animation_player().has_animation("attack"), "creature: leech maw + lunge")
	lc.free()
	var gd := PS1Gothic.new().dais(Vector3.ZERO, Vector2(4, 3), 1.0)
	check(gd._shapes.size() == 1 and gd._shapes[0][1] is ConvexPolygonShape3D, "gothic: dais collides as one ramp-sided frustum")
	check(gd.mesh().get_aabb().size.x > 6.0, "gothic: dais = tiers of steps (%.1f m wide)" % gd.mesh().get_aabb().size.x)
	var gw := PS1Gothic.new().valve_wheel(Vector3.ZERO)
	check(gw.mesh().get_surface_count() > 0 and gw._shapes.is_empty(), "gothic: valve wheel mesh, no collider")
	var nb := Node3D.new()
	check(PS1Navigation.body_radius(nb) == 0.35, "navigation: default body radius")
	nb.free()
	for pn in ["bile", "splash"]:
		var pp := PS1Particles.preset(pn)
		check(pp.one_shot, "particles: %s preset" % pn)
		pp.free()
	var g := PS1Gothic.new()
	g.bell(Vector3(0, 3, 0))
	g.rampart(Vector3.ZERO, 20.0, 4.0, 6.0, 1.1, true, [Vector3(1, 5, 8)])
	var hang := g.belfry(Vector3(10, 0, 0))
	check(hang.y > 3.0, "gothic: belfry gives the hanging point")
	var body := g.build({stone = PS1.material(PS1Textures.ashlar())})
	check(body.find_children("*", "CollisionShape3D", false, false).size() >= 8, "gothic: rampart/belfry colliders")
	body.free()

func _test_audit() -> void:
	print("PS1Audit")
	var root := Node3D.new()
	root.position = Vector3(400, 0, 0)
	add_child(root)
	var g := PS1Gothic.new()
	g.box(Vector3(0, -0.5, 0), Vector3(12, 1, 12))          # floor (collides)
	g.box(Vector3(3, 1.5, 0), Vector3(0.6, 3, 6))            # wall (collides)
	root.add_child(g.build({}))
	var ghost := PS1Gothic.new()
	ghost.box(Vector3(-3, 1.5, 0), Vector3(0.6, 3, 6), 0.0, false, false)   # wall you can see but walk through
	root.add_child(ghost.build({}, false))
	await get_tree().physics_frame
	var holes: Array[Vector3] = await PS1Audit.missing_collision(root, AABB(Vector3(394, -5, -5), Vector3(12, 10, 10)), 0.5, [3.0])
	var left := holes.filter(func(p): return p.x < 400.0)
	var right := holes.filter(func(p): return p.x > 400.0)
	check(left.size() > 0, "audit: finds the wall without collider (%d)" % left.size())
	check(right.is_empty(), "audit: solid wall is fine (%d)" % right.size())
	root.free()

func _test_vista() -> void:
	print("PS1Backdrop reveal kit")
	for m: ArrayMesh in [PS1Backdrop.citadel(3), PS1Backdrop.colossus(), PS1Backdrop.broken_bridge(), PS1Backdrop.foothills(2)]:
		check(m.get_surface_count() > 0 and m.get_aabb().size.y > 30.0, "backdrop: reveal mesh %s" % m.get_aabb().size)
	var cit := PS1Backdrop.citadel(3)
	var has_glow := false
	for i in cit.get_surface_count():
		has_glow = has_glow or cit.surface_get_name(i) == "glow"
	check(has_glow, "backdrop: citadel has lit windows")
	var bd := PS1Backdrop.new()
	add_child(bd)
	var got := [0]
	bd.lightning.connect(func(_s, _d): got[0] += 1)
	bd.add_lightning(null, Vector2(100, 100))
	bd.strike(1.0)
	check(got[0] == 1, "backdrop: strike() emits lightning")
	var birds := bd.add_birds(5, Vector3.ZERO, 10.0)
	check((birds.get_child(0) as MultiMeshInstance3D).multimesh.instance_count == 5, "backdrop: birds")
	var src := Image.create(64, 32, false, Image.FORMAT_RGB8)
	src.fill(Color(0, 1, 0))
	src.fill_rect(Rect2i(0, 20, 64, 12), Color(0.3, 0.25, 0.2))
	var ptex := PS1Backdrop.panorama_texture(src, 32, 8, Color(0, 1, 0))
	var pim := ptex.get_image()
	check(pim.get_width() == 32 and pim.get_pixel(5, 2).a == 0.0 and pim.get_pixel(5, 14).a == 1.0, "backdrop: panorama texture keys the sky out")
	var pano := bd.add_panorama(ptex, Vector3(1, 0, 0), 90.0)
	var right := Image.create(40, 16, false, Image.FORMAT_RGB8)
	right.fill(Color(1, 0, 0))
	var wide := PS1Backdrop.stitch([src, right], 8)
	check(wide.get_width() == 64 + 80 - 8 and wide.get_height() == 32 and wide.get_pixel(130, 20).r > 0.9, "backdrop: stitch joins pictures (%dx%d)" % [wide.get_width(), wide.get_height()])
	check(pano.mesh.get_aabb().size.y > 200.0, "backdrop: panorama band")
	bd.fog_panorama(pano, Color(0.3, 0.3, 0.35), 0.8, 0.5)
	var pm := pano.material_override as ShaderMaterial
	check(is_equal_approx(float(pm.get_shader_parameter("fog_amount")), 0.8) and is_equal_approx(float(pm.get_shader_parameter("fog_aspect")), 2.0), "backdrop: panorama fog set")
	var gs := PS1Gothic.new()
	var flame := gs.sconce(Vector3(0, 2, 0), Vector3.RIGHT, 1.0)
	check(flame.y < 2.0 and gs.mesh().get_surface_count() > 0, "gothic: sconce on a post")
	bd.free()

func _test_step() -> void:
	print("PS1Step")
	var g := PS1Gothic.new()
	g.box(Vector3(0, -0.5, 0), Vector3(10, 1, 10))
	g.box(Vector3(0, 0.15, -2.5), Vector3(10, 0.3, 3))   # a 0.3 m ledge ahead (-Z)
	var lvl := g.build({})
	lvl.position = Vector3(200, 0, 0)
	add_child(lvl)
	var b := CharacterBody3D.new()
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.3; cap.height = 1.8
	cs.shape = cap; cs.position.y = 0.9
	b.add_child(cs)
	var vis := Node3D.new(); vis.position.y = 0.9
	b.add_child(vis)
	b.position = Vector3(200, 0.05, 0.5)
	add_child(b)
	var climbed := 0.0
	var min_lag := 0.0
	for i in 60:
		await get_tree().physics_frame
		b.velocity = Vector3(0, b.velocity.y - 9.8 / 60.0, -3.0)
		climbed = maxf(climbed, PS1Step.climb(b, vis))
		b.move_and_slide()
		PS1Step.smooth(b, vis, 1.0 / 60.0)
		min_lag = minf(min_lag, vis.position.y - 0.9)
	check(climbed > 0.25 and b.global_position.y > 0.25, "step: climbed the ledge (%.2f, y=%.2f)" % [climbed, b.global_position.y])
	check(min_lag < -0.1, "step: model glides behind the body (%.2f)" % min_lag)
	check(absf(vis.position.y - 0.9) < 0.01 and PS1Step.offset(b) == Vector3.ZERO, "step: model back on the body")
	b.free()
	lvl.free()

func _test_animate() -> void:
	var n := Node3D.new()
	add_child(n)
	PS1CmdAnimate.animate(n, PS1CmdAnimate.Mode.SWING, Vector3(20, 0, 0), 0.6, 2.0)
	await get_tree().create_timer(0.12).timeout
	check(absf(n.rotation.x) > 0.05, "animate: swings")
	await get_tree().create_timer(0.7).timeout
	check(n.rotation.is_zero_approx(), "animate: back to rest")
	var tw := PS1CmdAnimate.animate(n, PS1CmdAnimate.Mode.MOVE_BY, Vector3(0, 2, 0), 0.2)
	await tw.finished
	check(absf(n.position.y - 2.0) < 0.01, "animate: move_by")
	n.free()

func _test_inventory() -> void:
	var inv := PS1Inventory.new()
	var changes := [0]
	inv.changed.connect(func(): changes[0] += 1)
	inv.register(PS1Item.make("sword", "Sword", PS1Item.Kind.WEAPON, {stats = {damage = 1.2}}))
	inv.register(PS1Item.make("axe", "Axe", PS1Item.Kind.WEAPON, {stats = {damage = 1.5}}))
	inv.register(PS1Item.make("buckler", "Buckler", PS1Item.Kind.SHIELD))
	inv.register(PS1Item.make("herb", "Herb", PS1Item.Kind.CONSUMABLE, {max_stack = 5}))
	check(inv.item("sword").slot == "weapon" and inv.item("buckler").slot == "shield" and inv.item("herb").stackable,
		"inventory: make() fills slot/stackable from the kind")
	check(not inv.equip("sword"), "inventory: can't equip what you don't carry")
	inv.add("sword"); inv.add("sword")
	check(inv.count("sword") == 1, "inventory: equipment doesn't stack")
	check(inv.add("herb", 9) == 5 and inv.count("herb") == 5, "inventory: stack capped at max_stack")
	check(inv.equip("sword") and float(inv.stat("weapon", "damage")) == 1.2, "inventory: equip + stat")
	inv.add("axe")
	inv.equip("axe")
	check(inv.equipped_item("weapon").id == "axe" and not inv.is_equipped("sword"), "inventory: equip swaps the slot")
	check(inv.carried(PS1Item.Kind.WEAPON).size() == 2, "inventory: carried() by kind")
	inv.remove("axe")
	check(inv.equipped_item("weapon") == null, "inventory: removing the last one unequips it")
	var d := inv.to_dict()
	var inv2 := PS1Inventory.new()
	for id in inv.items: inv2.register(inv.items[id])
	inv2.from_dict(d)
	check(inv2.count("herb") == 5 and inv2.count("sword") == 1 and inv2.count("axe") == 0, "inventory: to_dict/from_dict")
	check(changes[0] > 0, "inventory: changed signal")
	var menu := PS1InventoryMenu.create(inv2)
	add_child(menu)
	check(menu.current_list().size() == 1 and menu.current_list()[0].id == "sword", "inventory menu: first tab lists weapons")
	menu.activate()
	check(inv2.equipped_item("weapon").id == "sword", "inventory menu: accept equips")
	menu.required_slots = ["weapon"]
	menu.activate()
	check(inv2.equipped_item("weapon") != null, "inventory menu: required slot can't be emptied")
	menu.free()

func _test_fx() -> void:
	var root := Node3D.new()
	add_child(root)
	var sw := PS1FX.sweep(root, Vector3(1, 0, 2), 3.0, 0.3, Color.WHITE, TAU, 0.0, true, 0.2)
	check(sw.is_inside_tree() and (sw.mesh as QuadMesh).size == Vector2(6, 6), "fx: sweep quad sized to the radius")
	check(is_equal_approx(sw.global_position.x, 1.0) and is_equal_approx(sw.global_position.z, 2.0), "fx: sweep centered")
	var blade := MeshInstance3D.new()
	blade.mesh = BoxMesh.new()
	root.add_child(blade)
	var aura := PS1FX.aura(blade, Color(0.5, 0.8, 1.0), 0.05, 1.5)
	check(aura.get_parent() == blade and not aura.visible, "fx: aura starts hidden")
	aura.level = 1.0
	check(aura.visible and aura._light != null and is_equal_approx(aura._light.light_energy, 1.5), "fx: aura level shows it and drives the light")
	aura.level = 0.0
	check(not aura.visible, "fx: aura level 0 hides it")
	root.free()

func _test_shield() -> void:
	var g := PS1Gothic.new().heater_shield(Vector3.ZERO, 0.5, 0.6, 0.05)
	var m := g.mesh()
	check(Array(g.surface_names) == ["boss", "rim", "wood"], "gothic: heater_shield surfaces (%s)" % [g.surface_names])
	var ab := m.get_aabb()
	check(absf(ab.size.x - 0.5) < 0.06 and absf(ab.size.y - 0.6) < 0.06, "gothic: heater_shield size (%s)" % ab.size)

func _test_navigation() -> void:
	# a floor with a wall in the middle: the path must go around it
	var root := Node3D.new()
	add_child(root)
	var g := PS1Gothic.new()
	g.box(Vector3(0, -0.25, 0), Vector3(20, 0.5, 20), 0.0, true)
	g.box(Vector3(0, 1.5, -1.0), Vector3(0.5, 3.0, 14.0), 0.0, true)
	root.add_child(g.build({}, true))
	var region := PS1Navigation.bake(root)
	var n := PS1Navigation.polygon_count(region)
	check(n > 0, "navigation: baked (%d polygons)" % n)
	# the baked mesh has to leave a gap at the wall (no polygon crossing x = 0 inside it)
	var nm := region.navigation_mesh
	var crosses := false
	for i in nm.get_polygon_count():
		var xs := []
		var inside := true
		for vi in nm.get_polygon(i):
			var v: Vector3 = nm.vertices[vi]
			xs.append(v.x)
			if v.z < -7.5 or v.z > 5.5: inside = false
		if inside and xs.min() < -0.3 and xs.max() > 0.3:
			crosses = true
	check(not crosses, "navigation: no walkable polygon goes through the wall")
	var body := CharacterBody3D.new()
	root.add_child(body)
	body.global_position = Vector3(-4, 0.1, 0)
	check(not PS1Navigation.can_see(body, Vector3(-4, 1, 0), Vector3(4, 1, 0), 1), "navigation: wall blocks line of sight")
	check(PS1Navigation.can_see(body, Vector3(-4, 1, 0), Vector3(-4, 1, 8), 1), "navigation: open line of sight")
	root.free()

func _tris(g: PS1Gothic, surface := "") -> int:
	var m := g.mesh()
	var n := 0
	for i in m.get_surface_count():
		if surface == "" or m.surface_get_name(i) == surface:
			n += (m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n

func _test_crypt() -> void:
	print("PS1Crypt")
	var g := PS1Crypt.new()
	g.ribbed_vault(Vector3.ZERO, Vector2(8, 6), 5.0, 2.5)
	var ab := g.mesh().get_aabb()
	check(g._shapes.is_empty() and absf(ab.end.y - 7.5) < 0.05 and ab.position.y > 4.6, "crypt: ribbed vault spans spring to crown (%s)" % ab)
	check("rib" in g.surface_names, "crypt: ribs on their own surface")
	var down := true
	var a := g.mesh().surface_get_arrays(g.surface_names.find("stone"))
	for n: Vector3 in a[Mesh.ARRAY_NORMAL]:
		if n.y > 0.01:
			down = false
	check(down, "crypt: vault webs face down")
	var full := _tris(g, "stone")
	var holed := PS1Crypt.new().ribbed_vault(Vector3.ZERO, Vector2(8, 6), 5.0, 2.5, Vector2(2, 2))
	var through := false
	var hm := holed.mesh()
	var hv: PackedVector3Array = hm.surface_get_arrays(holed.surface_names.find("stone"))[Mesh.ARRAY_VERTEX]
	for i in range(0, hv.size(), 3):
		var c := (hv[i] + hv[i + 1] + hv[i + 2]) / 3.0
		if absf(c.x) < 0.9 and absf(c.z) < 0.9:
			through = true
	check(not through and full > 0, "crypt: vault opening left at the crown")
	var col := PS1Crypt.new().worn_column(Vector3.ZERO, 0.35, 5.0)
	check(col._shapes.size() == 1 and col._shapes[0][1] is CylinderShape3D and absf(col.mesh().get_aabb().end.y - 5.0) < 0.01, "crypt: worn column, one collider, asked height")
	for v in PS1Crypt.EFFIGY_VARIANTS:
		var f := PS1Crypt.new().faceless_figure(Vector3.ZERO, 2.4, v)
		var n := _tris(f)
		var bb := f.mesh().get_aabb()
		check(n >= 100 and n <= 260, "crypt: effigy %d within budget (%d tris)" % [v, n])
		check(bb.position.z > -0.01 and absf(bb.end.y - 2.4) < 0.25, "crypt: effigy %d flat-backed, height %.2f" % [v, bb.end.y])
		for st in PS1Crypt.EFFIGY_STATES:
			var s := PS1Crypt.new().effigy_slab(Vector3.ZERO, 0.0, v, st)
			var sb := s.mesh().get_aabb()
			var want := 2 if st == "fallen" else 1
			check(s._shapes.size() == want and sb.position.y > -0.05, "crypt: effigy slab %d %s, %d collider(s), on the floor" % [v, st, s._shapes.size()])
	var whole := _tris(PS1Crypt.new().effigy_slab(Vector3.ZERO, 0.0, 0, "whole"), "shade")
	var cracked := _tris(PS1Crypt.new().effigy_slab(Vector3.ZERO, 0.0, 0, "cracked"), "shade")
	check(cracked > whole, "crypt: cracked slab has fissures")
	var fallen := PS1Crypt.new().effigy_slab(Vector3.ZERO, 0.0, 0, "fallen")
	check(fallen.mesh().get_aabb().end.y < 1.6, "crypt: fallen slab lies down")
	var body := PS1Crypt.new().shrouded_body(Vector3.ZERO, 1.7)
	check(body._shapes.is_empty() and absf(body.mesh().get_aabb().size.x - 1.7) < 0.05, "crypt: shrouded body")
	var niche := PS1Crypt.new().burial_niche(Vector3.ZERO, 2.2, 3.0, 0.8)
	var nb := niche.mesh().get_aabb()
	check(niche._shapes.size() == 1 and nb.end.z < 0.08 and nb.position.z > -0.81, "crypt: niche behind its front face (lips stand proud), one box")
	check(_tris(niche, "shroud") > _tris(PS1Crypt.new().burial_niche(Vector3.ZERO, 2.2, 3.0, 0.8, 0.0, 3, 1, 1), "shroud"), "crypt: niche occupancy mask")
	var sar := PS1Crypt.new().sarcophagus(Vector3.ZERO)
	check(sar._shapes.size() == 2 and sar.mesh().get_aabb().end.z > 0.7, "crypt: sarcophagus with the lid slid off, 2 boxes")
	var roots := PS1Crypt.new().roots(Vector3(0, 4, 0), Vector3(0, 0, 1), 2.0)
	check(roots._shapes.is_empty() and roots.mesh().get_aabb().end.y > 4.0, "crypt: roots break through the ceiling; none solid up high")
	check(not PS1Crypt.new().roots(Vector3(0, 4, 0), Vector3(0, 0, 1), 3.8, 1.4, 1, 4, 0.17, 0.0)._shapes.is_empty(), "crypt: roots that reach the floor collide")
	var drift := PS1Crypt.new().ash_drift(Vector3.ZERO, 3.0, 0.9, 0.3)
	var db := drift.mesh().get_aabb()
	check(drift._shapes.is_empty() and db.end.y < 0.4 and db.position.z > -0.01, "crypt: ash drift low, in front of its wall")
	var ring := PS1Crypt.new().ash_ring(Vector3.ZERO)
	check(ring._shapes.is_empty() and ring.mesh().get_aabb().size.x > 1.4, "crypt: ash ring")
	var door := PS1Crypt.new().pointed_door(Vector3.ZERO, 3.0, 2.6)
	var dr := door.mesh().get_aabb()
	check(door._shapes.size() == 1 and absf(dr.size.x - 3.0) < 0.1 and absf(dr.end.y - (2.6 + 3.0 * 0.866)) < 0.1, "crypt: pointed double door fits its arch")
	check(_tris(door, "groove") > 40, "crypt: door grooves")
	var sky := PS1Crypt.new().skylight(Vector3(0, 7, 0))
	var skm := sky.mesh()
	check(sky._shapes.is_empty() and skm.get_surface_count() > 0 and "glow" in sky.surface_names, "crypt: skylight with sky glow")
	var cg := PS1Crypt.new()
	check(cg.candle_cluster(Vector3.ZERO, 4).size() == 4 and cg.candle_bracket(Vector3(0, 2, 0), Vector3(1, 0, 0)).size() == 2, "crypt: candles give their flame points")

## The pieces stand up in a physics world: the floor and the grate carry a body, walls stop it.
func _test_crypt_solids() -> void:
	var root := Node3D.new()
	add_child(root)
	var g := PS1Crypt.new()
	var hole := Rect2(1.0, -0.8, 1.6, 1.6)
	g.floor_slab(Vector3.ZERO, Vector2(8, 8), [hole])
	root.add_child(g.build({}))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var down := func(x: float, z: float) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 2, z), Vector3(x, -3, z)))
	check(down.call(1.8, 0.0).is_empty() and not down.call(0.5, 0.0).is_empty() and not down.call(3.0, 0.0).is_empty(), "crypt: floor slab leaves the hole")
	var gr := PS1Crypt.new().floor_grate(Vector3(1.8, 0, 0), Vector2(1.6, 1.6))
	check(gr.mesh().get_aabb().end.y < 0.01 and gr.mesh().get_aabb().position.y < -0.4, "crypt: grate flush with the floor, pit below")
	root.add_child(gr.build({}))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var hit: Dictionary = down.call(1.8, 0.0)
	check(not hit.is_empty() and absf(hit.position.y) < 0.01, "crypt: grate collides at floor level")
	var w := PS1Crypt.new()
	w.effigy_slab(Vector3(-2, 0, -2), 0.0, 1)
	w.burial_niche(Vector3(2, 0, -2), 2.2, 3.0, 0.8)
	w.pointed_door(Vector3(0, 0, 3), 2.0, 1.8)
	root.add_child(w.build({}))
	await get_tree().physics_frame
	await get_tree().physics_frame
	for p in [[Vector3(-2, 1, 0), Vector3(-2, 1, -3)], [Vector3(2, 1, 0), Vector3(2, 1, -3)], [Vector3(0, 1, 0), Vector3(0, 1, 4)]]:
		check(not space.intersect_ray(PhysicsRayQueryParameters3D.create(p[0], p[1])).is_empty(), "crypt: solid toward %s" % p[1])
	root.free()

func _test_crypt_textures() -> void:
	var all := {stone = PS1Textures.crypt_stone(), floor_ = PS1Textures.crypt_floor(), carved = PS1Textures.carved_stone(),
		shroud = PS1Textures.shroud(), bark = PS1Textures.root_bark(), ash = PS1Textures.grave_ash(), bone = PS1Textures.bone(),
		door = PS1Textures.door_wood(), robe = PS1Textures.robe_stone(), iron = PS1Textures.rusty_iron(), wax = PS1Textures.wax()}
	for k in all:
		var img: Image = all[k].get_image()
		var seen := {}
		for y in img.get_height():
			for x in img.get_width():
				seen[img.get_pixel(x, y).to_rgba32()] = true
		check(img.get_width() in [64, 128] and seen.size() >= 3 and seen.size() <= 5, "crypt texture %s: %d px, %d painted values" % [k, img.get_width(), seen.size()])

func _test_light_shaft() -> void:
	print("PS1LightShaft")
	var s := PS1LightShaft.new()
	s.to = Vector3(0, -6, -3)
	s.motes = 12
	add_child(s)
	await get_tree().process_frame
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", false, false)[0]
	var ab := mi.mesh.get_aabb()
	check(absf(ab.position.y + 6.0) < 0.01 and ab.position.z < -3.0, "shaft: reaches its foot")
	check(mi.has_meta("ps1_no_bake") and mi.has_meta("ps1_no_audit"), "shaft: never baked nor audited as a wall")
	var alive := 0
	for p in s.find_children("*", "Node3D", false, false):
		if p is PS1Particles:
			alive += p.alive_count()
	check(alive >= 12, "shaft: motes already in the beam (%d)" % alive)
	s.free()

func _test_rim() -> void:
	print("PS1.rim")
	var root := Node3D.new()
	add_child(root)
	var mk := func(parent: Node, mode: String) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.material = PS1.make(null, {mode = mode})
		mi.mesh = bm
		parent.add_child(mi)
		return mi
	var body: MeshInstance3D = mk.call(root, "cutout")
	var limb: MeshInstance3D = mk.call(body, "opaque")
	check(body.get_instance_shader_parameter("ps1_rim") == null, "rim: off until asked for")
	var mat := body.get_active_material(0)
	PS1.rim(root, Color(0.2, 0.4, 0.8), 0.5, 0.7, 4)
	var v: Vector4 = body.get_instance_shader_parameter("ps1_rim")
	check(v.is_equal_approx(Vector4(0.2, 0.4, 0.8, 0.5)) and limb.get_instance_shader_parameter("ps1_rim") == v, "rim: every mesh, cutout included")
	check(body.get_instance_shader_parameter("ps1_rim_shape") == Vector2(0.7, 4.0), "rim: width and bands")
	check(body.get_active_material(0) == mat, "rim: materials are not duplicated")
	body.set_surface_override_material(0, PS1.make(null))
	check(body.get_instance_shader_parameter("ps1_rim") == v, "rim: survives a material swap")
	var sword: MeshInstance3D = mk.call(limb, "opaque")
	await get_tree().process_frame
	check(sword.get_instance_shader_parameter("ps1_rim") == v, "rim: meshes attached later are lit too")
	var other: MeshInstance3D = mk.call(self, "opaque")
	await get_tree().process_frame
	check(other.get_instance_shader_parameter("ps1_rim") == null, "rim: nothing outside the node")
	PS1.rim(root, Color.WHITE, 0.3)
	check(root.find_children("*", "PS1Rim", false, false).size() == 1, "rim: calling again replaces it")
	PS1.rim(root, Color.WHITE, 0.0)
	check(body.get_instance_shader_parameter("ps1_rim") == Vector4.ZERO and not root.has_node("PS1Rim"), "rim: strength 0 turns it off")
	other.free()
	root.free()
	for mode in PS1Convert.SHADERS:
		var names: Array = (PS1Convert.SHADERS[mode] as Shader).get_shader_uniform_list().map(func(u): return u.name)
		check("albedo_tex" in names, "rim: %s shader still compiles" % mode)

func _test_crypt_paint() -> void:
	print("crypt: smoothing, torch and painted weathering")
	var flat := PS1Crypt.new()
	flat.smooth_angles = {}
	flat.faceless_figure(Vector3.ZERO, 2.4, 0)
	var soft := PS1Crypt.new()
	soft.faceless_figure(Vector3.ZERO, 2.4, 0)
	var soft_mesh := soft.mesh()
	var flat_mesh := flat.mesh()
	var i := soft.surface_names.find("effigy")
	var count := func(m: ArrayMesh) -> int:
		var seen := {}
		for n in m.surface_get_arrays(i)[Mesh.ARRAY_NORMAL]:
			seen[Vector3i((n * 100.0).round())] = true
		return seen.size()
	check(count.call(soft_mesh) != count.call(flat_mesh) and soft_mesh.get_surface_count() == flat_mesh.get_surface_count(), "crypt: figures are smooth shaded")
	var inside := true
	for uv in soft_mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]:
		inside = inside and uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0
	check(inside, "crypt: the robe picture maps once over the figure")
	var torch := PS1Crypt.new()
	var tip := torch.wall_torch(Vector3(0, 2, 0), Vector3(0, 0, 1))
	torch.mesh()
	check(tip.y > 2.2 and tip.z > 0.0 and torch.surface_names.size() == 3, "crypt: wall torch gives its flame point")
	var root := Node3D.new()
	add_child(root)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(6, 6)
	q.subdivide_width = 11
	q.subdivide_depth = 11
	q.material = PS1.make(null)
	mi.mesh = q
	mi.position.y = 3.0
	root.add_child(mi)
	var at := func(x: float, y: float) -> float:
		var arr := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var best := 0
		for k in verts.size():
			if (mi.global_transform * verts[k]).distance_to(Vector3(x, y, 0)) < (mi.global_transform * verts[best]).distance_to(Vector3(x, y, 0)):
				best = k
		return (arr[Mesh.ARRAY_COLOR][best] as Color).get_luminance()
	PS1VertexPaint.damp(root, 0.0, 1.5)
	check(at.call(0.0, 0.0) < 0.75 and at.call(0.0, 5.0) > 0.98, "paint: damp stays at the foot of the wall")
	PS1VertexPaint.clear(root)
	PS1VertexPaint.soot(root, PackedVector3Array([Vector3(0, 2, 0)]), 1.0)
	check(at.call(0.0, 2.6) < 0.7 and at.call(0.0, 0.5) > 0.98 and at.call(2.8, 2.6) > 0.98, "paint: soot only above the flame")
	PS1VertexPaint.clear(root)
	PS1VertexPaint.mottle(root, 0.3, 1.5)
	var lo := 9.0
	var hi := 0.0
	for x in range(-3, 4):
		for y in 7:
			lo = minf(lo, at.call(float(x), float(y)))
			hi = maxf(hi, at.call(float(x), float(y)))
	check(hi - lo > 0.1, "paint: mottle makes broad patches (%.2f..%.2f)" % [lo, hi])
	root.free()


func _test_crypt_map() -> void:
	print("PS1CryptMap / PS1CryptKit")
	var m := PS1CryptMap.new()
	var cells := []
	for x in 3:
		for z in 3:
			cells.append(Vector2i(x, z))
	cells.append(Vector2i(3, 1))
	cells.append(Vector2i(4, 1))
	m.add_cells(cells)
	m.add_edge(Vector2i(2, 1), 1, "arch")
	m.add_edge(Vector2i(0, 1), 3, "niche")
	m.add_edge(Vector2i(4, 1), 1, "gap")
	m.close_open_edges()
	m.add_room(Rect2i(0, 0, 3, 3), 3.6, 1.8)
	check(m.edge_kind(Vector2i(3, 1), 3) == "arch", "map: an edge is the same from both sides")
	check(m.edge_kind(Vector2i(4, 1), 1) == "gap" and m.edge_kind(Vector2i(0, 0), 0) == "wall", "map: open edges get walls, gaps stay open")
	check(m.room_of(Vector2i(2, 2)) == 0 and m.room_of(Vector2i(3, 1)) == -1 and m.top_at(Vector2i(1, 1)) > m.top_at(Vector2i(3, 1)) + 1.0, "map: rooms are taller than corridors")
	var niches := m.wall_list().filter(func(w): return w.kind == "niche")
	check(niches.size() == 1 and niches[0].out == Vector3(1, 0, 0) and niches[0].void_behind, "map: wall faces look into the room")
	var kit := PS1CryptKit.new()
	add_child(kit)
	var floor_g := kit.piece("floor")
	m.build_floor(floor_g)
	kit.add(floor_g, "Floor")
	var walls := kit.piece("stone")
	m.build_walls(walls)
	kit.add(walls, "Walls")
	var vaults := kit.piece("vault")
	m.build_vaults(vaults)
	var vb := vaults.mesh().get_aabb()
	check(vaults._shapes.is_empty() and absf(vb.end.y - 5.4) < 0.1, "map: vaults have no collision, room crown at spring + rise (%.2f)" % vb.end.y)
	kit.add(vaults, "Vaults", false)
	kit.add_child(m.ceiling_body())
	for f in 3:
		await get_tree().physics_frame
	var space := kit.get_world_3d().direct_space_state
	var ray := func(a: Vector3, b: Vector3) -> Dictionary:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	var holes := 0
	for c: Vector2i in cells:
		if ray.call(m.world(c) + Vector3(0.1, 1, 0.1), m.world(c) + Vector3(0.1, -1, 0.1)).is_empty():
			holes += 1
	check(holes == 0, "map: floor under every cell")
	check(ray.call(Vector3(4, 1, 2), Vector3(6, 1, 2)).is_empty(), "map: the doorway is walkable")
	check(not ray.call(Vector3(4, 1, 0), Vector3(6, 1, 0)).is_empty(), "map: the wall beside it is solid")
	check(not ray.call(Vector3(1, 1, 2), Vector3(-2, 1, 2)).is_empty(), "map: a niche still stops you")
	check(not ray.call(Vector3(2, 1, 2), Vector3(2, 9, 2)).is_empty(), "map: ceiling collider for the camera")
	check(kit.materials.has_all(["stone", "floor", "vault", "rib", "trim", "arch", "door", "groove", "wax"]), "kit: ready materials")
	kit.torch(Vector3(0, 2.2, 0), Vector3(1, 0, 0))
	kit.candles(Vector3(2, 0, 2))
	kit.bracket(Vector3(2, 2.2, 0), Vector3(0, 0, 1))
	kit.candelabrum(Vector3(3, 0, 3))
	check(kit.lights.size() == 4 and kit.soot.size() == 2, "kit: each flame brings its light, wall flames leave soot")
	var g := PS1Crypt.new()
	g.barrel_vault(Vector3.ZERO, Vector2(2, 2), 2.6, 1.0)
	var bb := g.mesh().get_aabb()
	check(g._shapes.is_empty() and absf(bb.end.y - 3.6) < 0.05 and "rib" in g.surface_names, "crypt: barrel vault spring to crown, with its rib")
	var s := PS1Crypt.new()
	s.rune_stele(Vector3.ZERO)
	check(s._shapes.size() == 1 and absf(s.mesh().get_aabb().end.y - 2.4) < 0.05 and "groove" in s.surface_names, "crypt: rune stele, carved, one collider")
	kit.queue_free()

func _test_silhouette() -> void:
	var s := PS1Silhouette.new()
	s.rect(-2, 0, 2, 4)
	check(s.triangle_count() == 2 and absf(s.mesh().get_aabb().size.x - 4.0) < 0.01 and absf(s.mesh().get_aabb().size.y - 4.0) < 0.01, "silhouette: rect")
	var a := PS1Silhouette.new()
	a.arches(0, 100, 30, 16, 4, -10)
	var box := a.mesh().get_aabb()
	check(box.position.y <= -10.0 + 0.01 and box.end.y > 30.0 and box.size.x >= 90.0, "silhouette: bridge spans its length, piers reach the bottom")
	var broken := PS1Silhouette.new()
	broken.arches(0, 100, 30, 16, 4, -10, PackedInt32Array([2]))
	check(broken.triangle_count() < a.triangle_count(), "silhouette: a fallen bay removes stone")
	var r1 := PS1Silhouette.new()
	r1.ridge(-50, 50, 10, 4, -20, 12, 5).ruin_tower(0, 0, 8, 30, 3).crag(20, 5, 6, 20, -30, 2).spire(0, 0, 4, 12)
	var r2 := PS1Silhouette.new()
	r2.ridge(-50, 50, 10, 4, -20, 12, 5).ruin_tower(0, 0, 8, 30, 3).crag(20, 5, 6, 20, -30, 2).spire(0, 0, 4, 12)
	check(r1.mesh().get_aabb() == r2.mesh().get_aabb() and not r1.is_empty(), "silhouette: deterministic per seed")

func _test_far_vista() -> void:
	var v := PS1Vista.new()
	add_child(v)
	var f := v.facing(90.0, 100.0)
	check(f.origin.distance_to(Vector3(100, 0, 0)) < 0.01 and f.basis.z.dot(Vector3(-1, 0, 0)) > 0.99, "vista: bearing 90 is +X, facing back")
	check(absf(v.height_at(45.0, 10.0) - (v.eye + 10.0)) < 0.01, "vista: height from elevation")
	var church := v.cathedral(0.0, 400.0, 12.0)
	var glows := 0
	var ashes := 0
	var all_far := true
	for n in church.get_children():
		all_far = all_far and n.has_meta("ps1_no_bake") and n.has_meta("ps1_no_audit")
		if n is MultiMeshInstance3D:
			ashes += 1
		elif (n.material_override as ShaderMaterial).get_shader_parameter("emission") == 1.0:
			glows += 1
	check(church.name == "Cathedral" and church.get_child_count() > 12 and glows >= 2 and ashes == 3 and all_far, "vista: cathedral in layers, lit rose, ash, not baked or audited")
	var dry := v.cathedral(180.0, 400.0, 12.0, 1.0, 1, {ash = 0})
	check(dry.find_children("*", "MultiMeshInstance3D", false, false).is_empty(), "vista: ash can be turned off")
	var low := v.valley(180.0, 400.0, 2)
	var high := v.valley(0.0, 400.0, 2, {ember = 0.0, mountains = false})
	check(low.get_child_count() > high.get_child_count() + 2 and high.get_child_count() > 8, "vista: valley layers, horizon line and mountains optional")
	var before := v.get_child_count()
	v.mountains(500.0, 4.0, 0.4, 1, [135, 225])
	check(v.get_child_count() - before == 7, "vista: mountains skip the valley's arc")
	check(v.mist_sea(-12.0).position.y == -12.0, "vista: mist sea")
	var pool := PS1LightPool.new()
	pool.radius = 3.0
	pool.strength = 0.5
	add_child(pool)
	check(absf(pool.mesh.get_aabb().size.x - 6.0) < 0.01 and pool.has_meta("ps1_no_bake") and (pool.material_override as ShaderMaterial).get_shader_parameter("strength") == 0.5, "light pool: size, strength, not baked")
	await get_tree().process_frame
	v.queue_free()
	pool.queue_free()

func _test_ruins() -> void:
	var g := PS1Gothic.new()
	g.broken_wall(Vector3.ZERO, 4.5, 3.0, 0.8, 0.0, 4)
	check(g._shapes.size() >= 5 and g.mesh().get_aabb().end.y <= 3.5 and g.mesh().get_aabb().size.x >= 4.4, "ruins: broken wall collides and stays under its height")
	var whole := PS1Gothic.new()
	whole.ruin_arch(Vector3.ZERO, 3.0, 2.5, 0.8)
	var half := PS1Gothic.new()
	half.ruin_arch(Vector3.ZERO, 3.0, 2.5, 0.8, 0.0, 0.5)
	check(whole.mesh().surface_get_array_len(0) > half.mesh().surface_get_array_len(0), "ruins: a broken arch has less stone")
	check(whole._shapes.size() == 4 and whole.mesh().get_aabb().end.y > 2.5 + 2.5, "ruins: arch over two piers, only piers collide")
	var t := PS1Gothic.new()
	t.gnarled_tree(Vector3.ZERO, 6.0, 2)
	check(t._shapes.size() == 1 and t.mesh().get_aabb().size.y > 4.0, "ruins: gnarled tree with a solid trunk")
	check(PS1Textures.great_flags().get_width() == 128, "ruins: courtyard flagstones")

func _test_crypt_decor() -> void:
	print("PS1CryptDecor")
	var rub := PS1CryptDecor.new()
	rub.rubble(Vector3.ZERO, 0.0, 1.6, 0.5, 0.5, 3)
	var rb := rub.mesh().get_aabb()
	check(rub._shapes.is_empty() and rb.position.z > -0.3 and rb.end.y < 0.9 and absf(rb.size.x - 1.6) < 0.6, "decor: rubble heap against its wall, no collision (%s)" % rb)
	var br := PS1CryptDecor.new()
	br.ceiling_breach(Vector3(0, 3, 0), 0.6)
	br.mesh()
	check("glow" in br.surface_names and "stone" in br.surface_names, "decor: breach with sky and broken lip")
	var ra := PS1CryptDecor.new()
	ra.root_arch(Vector3(-1, 2.5, 0), Vector3(1, 2.5, 0))
	var ab := ra.mesh().get_aabb()
	check(ab.size.x > 1.9 and ab.position.y > 1.2 and ra._shapes.is_empty(), "decor: root arch overhead")
	var fu := PS1CryptDecor.new()
	fu.fungi(Vector3.ZERO, 7)
	fu.mesh()
	check("fungus" in fu.surface_names and _tris(fu, "fungus") == 35, "decor: fungi caps")
	var sk := PS1CryptDecor.new()
	sk.skull(Vector3.ZERO)
	check(_tris(sk, "bone") == 16 and _tris(sk, "dark") > 0, "decor: skull with eye sockets (%d tris)" % _tris(sk))
	var wall := PS1CryptDecor.new()
	wall.skull_wall(Vector3.ZERO, 0.0, 1.6, 1.8)
	var wb := wall.mesh().get_aabb()
	check(wb.position.z > -0.01 and wb.end.z < 0.25 and wb.end.y < 1.95 and wall._shapes.is_empty(), "decor: skull wall stands just proud of the wall (%s)" % wb)
	check(_tris(wall) < 2200, "decor: skull wall within budget (%d)" % _tris(wall))
	var heap := PS1CryptDecor.new()
	heap.skull_heap(Vector3.ZERO, 0.0, 4)
	check(heap.mesh().get_aabb().end.y > 0.6, "decor: skull heap")
	var em := PS1CryptDecor.new()
	em.embers(Vector3.ZERO)
	em.mesh()
	check("ember" in em.surface_names and em.mesh().get_aabb().end.y < 0.1, "decor: embers lie low")
	var st := PS1CryptDecor.new()
	st.surface("soot")
	st.stain(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector2(1, 2))
	var arr := st.mesh().surface_get_arrays(0)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv_ok := true
	for i in vs.size():
		if absf(uv[i].x - (vs[i].x + 0.5)) > 0.01 or absf(uv[i].y - (2.0 - vs[i].y) / 2.0) > 0.01:
			uv_ok = false
	check(uv_ok and absf(st.mesh().get_aabb().position.z - 0.012) < 0.001, "decor: stain maps the whole texture, lifted off the wall")
	var lit := PS1CryptDecor.new()
	lit.litter(Rect2(-2, -2, 4, 4), 0.0, 60, 5)
	check(lit.mesh().get_aabb().end.y < 0.065 and lit._shapes.is_empty(), "decor: litter stays under 6 cm")
	var closed := PS1CryptDecor.new()
	closed.reliquary(Vector3.ZERO)
	var cb := closed.mesh().get_aabb()
	check(cb.size.x < 1.1 and cb.size.z < 0.7 and cb.end.y < 0.52, "decor: reliquary fits a chest collider (%s)" % cb)
	var opened := PS1CryptDecor.new()
	opened.reliquary(Vector3.ZERO, 0.0, true)
	opened.mesh()
	check("glow" in opened.surface_names and not "glow" in closed.surface_names, "decor: open reliquary glows inside")
	var lid := PS1CryptDecor.new()
	lid.reliquary_lid()
	var lb := lid.mesh().get_aabb()
	check(lb.position.z > -0.02 and lb.end.z < 0.66 and lb.position.y > -0.05, "decor: lid hinged at its back edge (%s)" % lb)
	var me := PS1CryptDecor.new()
	me.memorial(Vector3.ZERO)
	var mb := me.mesh().get_aabb()
	check(mb.size.x < 1.25 and mb.end.y > 1.4 and mb.end.y < 1.6 and me._shapes.is_empty(), "decor: memorial (%s)" % mb)
	var drift := PS1Crypt.new().ash_drift(Vector3.ZERO, 2.0, 0.6, 0.3, 0.0, 1, "earth")
	drift.mesh()
	check("earth" in drift.surface_names, "decor: drift of another soil")
	for k in ["blot", "streak", "crack"]:
		var img: Image = PS1Textures.stain(k).get_image()
		var solid := 0
		var soft := 0
		for y in 64:
			for x in 64:
				var a := img.get_pixel(x, y).a
				solid += int(a > 0.99)
				soft += int(a > 0.01 and a < 0.99)
		check(solid > 60 and solid < 3000 and soft == 0, "decor: %s stain is a cutout (%d px)" % [k, solid])
	var kit := PS1CryptKit.new()
	add_child(kit)
	var g := kit.piece("stone")
	g.box(Vector3.ZERO, Vector3.ONE)
	var other: Material = kit.materials.slab
	var n := kit.add(g, "Tinted", false, {stone = other})
	check(n.get_surface_override_material(0) == other and kit.materials.stone != other, "decor: per piece material override")
	kit.torch(Vector3(0, 2, 0), Vector3(1, 0, 0), 2.0, 4.0, false, Color.RED)
	check(kit.lights[-1].light_color == Color.RED, "decor: torch of another colour")
	var k2 := PS1CryptKit.new()
	add_child(k2)
	for i in 3:
		var b := k2.piece("stone")
		b.box(Vector3(i * 2.0, 1, 1), Vector3.ONE)
		b.surface("iron")
		b.box(Vector3(i * 2.0, 3, 1), Vector3.ONE * 0.2)
		k2.add(b, "B")
	var door := k2.piece("stone")
	door.box(Vector3(1, 1, 3), Vector3.ONE)
	var keep := k2.add(door, "Door")
	var tris_before := 0
	for mi: MeshInstance3D in k2.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			tris_before += mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size() / 3
	var blocks := k2.merge(14.0, [keep])
	var meshes := k2.find_children("*", "MeshInstance3D", true, false)
	var tris_after := 0
	for mi: MeshInstance3D in meshes:
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			tris_after += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
	check(blocks == 1 and meshes.size() == 2 and tris_after == tris_before, "decor: merge joins still pieces, keeps the moving one (%d meshes, %d/%d tris)" % [meshes.size(), tris_after, tris_before])
	var one: MeshInstance3D = k2.get_node("Block")
	check(one.mesh.get_surface_count() == 2 and one.get_surface_override_material(0) != null, "decor: one surface per material")
	check(k2.find_children("*", "CollisionShape3D", true, false).size() == 7, "decor: merge keeps the colliders")
	k2.omni(Vector3.ZERO, Color.WHITE, 1.0, 2.0)
	k2.omni(Vector3.ZERO, Color.WHITE, 1.0, 6.0)
	check(k2.drop_accent_lights() == 1 and not k2.lights[0].visible and k2.lights[1].visible, "decor: accent lights off after the bake, the rest stay")
	k2.free()
	k2 = null
	await get_tree().process_frame
	kit.free()

func _test_pool() -> void:
	print("PS1Pool")
	var w := PS1Pool.new()
	w.areas = [Rect2(0, 0, 2, 4), Rect2(2, 0, 2, 2)] as Array[Rect2]
	var pts := PackedVector3Array()
	for i in 30:
		pts.append(Vector3(i, 0.5, 0))
	w.points = pts
	w.colors = PackedColorArray([Color.RED])
	add_child(w)
	await get_tree().process_frame
	var ab := w.mesh.get_aabb()
	check(absf(ab.size.x - 4.0) < 0.01 and absf(ab.size.z - 4.0) < 0.01 and absf(ab.position.y - w.level) < 0.001, "pool: covers its areas just above the floor")
	var m: ShaderMaterial = w.material_override
	check(int(m.get_shader_parameter("count")) == PS1Pool.MAX_POINTS, "pool: reflections capped at %d" % PS1Pool.MAX_POINTS)
	check(w.has_meta("ps1_no_bake") and w.has_meta("ps1_no_audit") and w.find_children("*", "CollisionShape3D", true, false).is_empty(), "pool: visual only")
	w.free()

func _verts(g: PS1Gothic) -> int:
	var m := g.mesh()
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return n

func _test_stonework() -> void:
	print("Stonework, chain, headstone, sentinel")
	var whole := PS1Gothic.new()
	whole.crenels(Vector3.ZERO, 20.0)
	var broken := PS1Gothic.new()
	broken.crenels(Vector3.ZERO, 20.0, 0.8, 0.6, 0.7, 0.55, 0.0, 0.6, 3)
	var again := PS1Gothic.new()
	again.crenels(Vector3.ZERO, 20.0, 0.8, 0.6, 0.7, 0.55, 0.0, 0.6, 3)
	check(broken.mesh().get_aabb() == again.mesh().get_aabb() and _verts(broken) != _verts(whole), "crenels: broken merlons, deterministic")
	var walk := PS1Gothic.new()
	walk.rampart(Vector3.ZERO, 12.0, 4.0, 5.0, 1.1, true, [], 0.5, 2)
	var sound := PS1Gothic.new()
	sound.rampart(Vector3.ZERO, 12.0, 4.0, 5.0)
	check(walk._shapes.size() == sound._shapes.size(), "rampart: breaking merlons keeps the colliders")
	var c := PS1Gothic.new()
	c.chain(Vector3(0, 3, 0), Vector3(2, 0, 0), 0.4)
	var box := c.mesh().get_aabb()
	check(box.position.y < 0.2 and box.end.y > 2.8 and box.end.x > 1.8 and c._shapes.is_empty(), "chain: spans its ends, no collision")
	var h := PS1Gothic.new()
	for k in 3:
		h.headstone(Vector3(k, 0, 0), 0.6, 1.0, 0.0, 0.1, k)
	h.mesh()
	check(h.surface_names.has("epitaph") and h._shapes.size() == 3, "headstone: scraped front plate, one collider each")
	var loose := PS1Gothic.new()
	loose.props_collide = false
	loose.headstone(Vector3.ZERO)
	check(loose._shapes.is_empty(), "headstone: props_collide off")
	var s := PS1Crypt.new()
	s.surface("stone")
	s.sentinel(Vector3.ZERO, 2.4)
	var sb := s.mesh().get_aabb()
	check(sb.end.y > 2.25 and sb.end.y < 2.5 and sb.position.y > -0.05 and s._shapes.size() == 1, "sentinel: stands %.2f m from %.2f, %d collider" % [sb.end.y, sb.position.y, s._shapes.size()])
	var e := PS1Textures.epitaph().get_image()
	var cloth := PS1Textures.tatters().get_image()
	check(e.get_width() == 64 and cloth.get_pixel(1, 32).a > 0.9 and _holes(cloth) > 40, "textures: epitaph and tattered cloth")

func _holes(img: Image) -> int:
	var n := 0
	for y in 64:
		for x in 64:
			if img.get_pixel(x, y).a < 0.5:
				n += 1
	return n

func _test_banner_mist() -> void:
	print("PS1Banner, PS1GroundMist, far scenery options")
	var b := PS1Banner.new()
	b.length = 3.0
	add_child(b)
	await get_tree().process_frame
	var ab := b.cloth.mesh.get_aabb()
	check(ab.end.x > 1.6 and ab.end.x <= 3.01 and b.cloth.has_meta("ps1_no_bake") and b.find_children("*", "CollisionShape3D", true, false).is_empty(), "banner: torn cloth along +X, visual only")
	check(b.get_node_or_null("Pole") != null and (b.cloth.material_override as ShaderMaterial).get_shader_parameter("wind_strength") == b.wind, "banner: pole and wind")
	b.hanging = true
	b.pole = 0.0
	b.build()
	check(b.cloth.mesh.get_aabb().position.y < -1.5, "banner: hanging goes down")
	b.free()
	var m := PS1GroundMist.new()
	m.size = Vector2(8, 4)
	m.layers = 2
	add_child(m)
	check(m.get_child_count() == 2 and is_equal_approx(m.get_child(1).position.y, m.height) and m.get_child(0).has_meta("ps1_no_audit"), "ground mist: flat layers, not audited")
	m.free()
	var v := PS1Vista.new()
	add_child(v)
	var bare := v.cathedral(0.0, 400.0, 10.0, 1.0, 1, {ash = 0})
	var full := v.cathedral(0.0, 400.0, 10.0, 1.0, 1, {ash = 0, body = true})
	var thin := v.cathedral(0.0, 400.0, 10.0, 1.0, 1, {ash = 0, banks = 0.0})
	check(full.get_child_count() == bare.get_child_count() + 1 and thin.get_child_count() == bare.get_child_count() - 3, "vista: cathedral body and fog banks are options")
	v.set_flash(0.7)
	check(((bare.get_child(0) as GeometryInstance3D).material_override as ShaderMaterial).get_shader_parameter("flash") == 0.7, "vista: lightning flash")
	var bd := PS1Backdrop.new()
	add_child(bd)
	var seen := [0.0]
	bd.flashed.connect(func(x): seen[0] = maxf(seen[0], x))
	bd._set_flash(0.5)
	check(seen[0] == 0.5 and bd.bolt_order == 9.5, "backdrop: flashed signal, bolt order")
	bd.free()
	v.free()
	var sky := PS1Sky.new()
	sky.glow_bands = 32.0
	sky.moon_color = Color(0.5, 0.6, 0.7)
	add_child(sky)
	var sm := sky.material_override as ShaderMaterial
	check(sm.get_shader_parameter("glow_bands") == 32.0 and sm.get_shader_parameter("moon_color") == Color(0.5, 0.6, 0.7), "sky: glow bands and moon color")
	sky.torn = 1.0
	sky.moon_halo_soft = true
	sky.band_color = Color(1, 0, 0, 1)
	sky.lift_size = 0.6
	check(sm.get_shader_parameter("torn") == 1.0 and sm.get_shader_parameter("moon_halo_soft") == true
		and sm.get_shader_parameter("band_color") == Color(1, 0, 0, 1) and sm.get_shader_parameter("lift_size") == 0.6, "sky: torn clouds, band, lift, soft halo")
	sky.free()

func _test_grave_markers() -> void:
	print("PS1Gothic grave_marker, PS1Crypt keeper")
	var mats := {"default": null, "edge": null}
	for kind: StringName in [&"arch", &"cross", &"slab", &"obelisk"]:
		var g := PS1Gothic.new()
		g.surface("default")
		g.grave_marker(Vector3.ZERO, kind, 0.7, 1.4, 0.0, 0.0, "edge")
		var n := g.build(mats, true)
		var parts := n.find_children("*", "MeshInstance3D", true, false)
		var box := (parts[0] as MeshInstance3D).mesh.get_aabb()
		for p: MeshInstance3D in parts:
			box = box.merge(p.mesh.get_aabb())
		check(parts.size() >= 1 and box.size.y > 1.3 and box.size.y < 1.6 and n.find_children("*", "CollisionShape3D", true, false).size() == 1,
			"grave marker %s: size, lit edges, one collider" % kind)
		n.free()
	var walk := PS1Gothic.new()
	walk.props_collide = false
	walk.grave_marker(Vector3.ZERO)
	var flat := walk.build({}, true)
	check(flat.find_children("*", "CollisionShape3D", true, false).is_empty(), "grave marker: props_collide = false")
	flat.free()
	var c := PS1Crypt.new()
	c.keeper(Vector3.ZERO, 3.0, "hands")
	var k := c.build({"default": null, "hands": null}, true)
	check(k.find_children("*", "CollisionShape3D", true, false).size() == 1, "keeper: one collider")
	var gi := PS1Crypt.new()
	gi.surface("a").enthroned_giant(Vector3.ZERO, 12.0, "gold")
	var gn := gi.build({a = PS1.material(null, Color.WHITE), gold = PS1.material(null, Color.YELLOW)})
	var ga := AABB()
	for mi: MeshInstance3D in gn.find_children("*", "MeshInstance3D", true, false):
		ga = ga.merge(mi.mesh.get_aabb())
	check(ga.position.y > -0.01 and ga.end.y > 12.0 and ga.end.y < 13.2 and ga.size.x < 6.6 and ga.end.z < 4.4,
		"enthroned_giant: height plus crown, stays in its footprint (%s)" % ga.size)
	check(gn.find_children("*", "CollisionShape3D", true, false).size() == 1, "enthroned_giant: one collider")
	gn.free()
	k.free()

func _test_vista_depth() -> void:
	print("PS1Vista carved cathedral, mist layers")
	var v := PS1Vista.new()
	add_child(v)
	var plain := v.cathedral(0.0, 400.0, 10.0, 1.0, 3, {ash = 0}).get_child_count()
	var carved := v.cathedral(0.0, 400.0, 10.0, 1.0, 3, {ash = 0, carved = true, body = true, smoke = 0.5}).get_child_count()
	var bare := v.cathedral(0.0, 400.0, 10.0, 1.0, 3, {ash = 0, embers = false}).get_child_count()
	check(carved > plain and bare == plain - 1, "vista: carved adds depth, embers = false drops the little windows")
	var sea := v.mist_sea(-30.0)
	var rings := v.mist_layers(-30.0, sea)
	var m := sea.material_override as ShaderMaterial
	check(rings.size() == 3 and m.get_shader_parameter("mottle") == 1.0 and m.get_shader_parameter("near_shade") > 0.0, "vista: mist layers")
	var n := v.get_child_count()
	v.mountains(520.0, 4.0, 0.4, 3, [], 1.6)
	var ridge := v.get_child(n) as MeshInstance3D
	check((ridge.material_override as ShaderMaterial).get_shader_parameter("sink_fade") > 0.0, "vista: ridge foot melts when seen from above")
	v.free()

func _test_door_sockets() -> void:
	print("PS1DoubleDoor, PS1SequenceSockets")
	PS1Events.reset()
	var d := PS1DoubleDoor.new()
	d.variable = "test_gate"
	d.duration = 0.05
	add_child(d)
	check(not d.is_open and d.left.position.x < 0.0 and absf(d.top_at(0.0) - (d.spring + d.rise)) < 0.001, "door: two leaves, arched head")
	PS1Events.set_var("test_gate", 1)
	await get_tree().create_timer(0.3).timeout
	check(d.is_open and absf(d.left.rotation.y - deg_to_rad(d.swing_degrees)) < 0.01, "door: opens with the variable")
	var again := PS1DoubleDoor.new()
	again.variable = "test_gate"
	add_child(again)
	check(again.is_open and again.right.rotation.y < -1.0, "door: already open when loaded")
	d.free()
	again.free()
	var seq := PS1Sequence.new()
	seq.name = "TestSeal"
	seq.order = PackedStringArray(["a", "b", "c"])
	add_child(seq)
	var s := PS1SequenceSockets.new()
	add_child(s)
	for k in 3:
		s.add_socket(Vector3(k, 0, 0))
	s.follow(seq)
	check(s.lit_count() == 0 and not s.sockets[0].get_node("Fire").visible, "sockets: all dark")
	seq.step("a")
	seq.step("b")
	check(s.lit_count() == 2 and s.sockets[1].get_node("Fire").visible and not s.sockets[2].get_node("Fire").visible, "sockets: one per right step")
	seq.step("b")
	check(s.lit_count() == 0 and not s.sockets[0].get_node("Fire").visible, "sockets: a wrong step puts them out")
	for id in ["a", "b", "c"]:
		seq.step(id)
	check(s.lit_count() == 3, "sockets: all lit when solved")
	var loaded := PS1SequenceSockets.new()
	add_child(loaded)
	for k in 3:
		loaded.add_socket(Vector3(k, 2, 0))
	loaded.follow(seq)
	check(loaded.lit_count() == 3 and loaded.find_children("*", "CollisionShape3D", true, false).is_empty(), "sockets: lit after loading a solved save")
	s.free()
	loaded.free()
	seq.free()
	PS1Events.reset()

func _test_hoard() -> void:
	print("PS1Hoard")
	var a := PS1Hoard.new()
	var wicks := a.hoard(Vector3.ZERO, 10.0, 6.0, 3.0, 5, 3.6, 4.6)
	var b := PS1Hoard.new()
	var again := b.hoard(Vector3.ZERO, 10.0, 6.0, 3.0, 5, 3.6, 4.6)
	check(wicks.size() > 8 and wicks == again and _verts(a) == _verts(b), "hoard: deterministic per seed, with candles")
	var box := a.mesh().get_aabb()
	check(box.size.x > 8.0 and box.end.y > 5.0 and box.end.y < 8.0 and box.position.z > -1.0 and box.end.z < 5.0, "hoard: keeps to its width, height and depth (%s)" % box)
	var body := a.build({}, true)
	var shapes := body.find_children("*", "CollisionShape3D", true, false)
	var blocked := false
	for c: CollisionShape3D in shapes:
		var bs := c.shape as BoxShape3D
		if bs and absf(c.position.x) - bs.size.x * 0.5 < 1.75:
			blocked = true
	check(shapes.size() > 2 and not blocked, "hoard: the slope collides, the arched gap stays free")
	body.free()
	check(PS1Hoard.gap_half(1.0, 3.6, 4.6) == 1.8 and PS1Hoard.gap_half(4.0, 3.6, 4.6) < 1.8 and PS1Hoard.gap_half(5.0, 3.6, 4.6) == 0.0,
		"hoard: pointed gap")
	var solid := PS1Hoard.new()
	solid.hoard(Vector3.ZERO, 6.0, 3.0, 2.0, 2, 0.0, 0.0, 1.0, false)
	var none := solid.build({}, true)
	check(none.find_children("*", "CollisionShape3D", true, false).is_empty(), "hoard: collide = false adds no body shapes")
	none.free()
	var d := PS1Hoard.new()
	d.surface("stone")
	d.broken_shaft(Vector3(0, 8, 0), 2.0, 3.0, 4)
	d.rat_hole(Vector3(3, 0, 0), Vector3.LEFT, 1.1, 2)
	d.hanging(Vector3(0, 7, 0), 3.0, 0.09, 6)
	var m := d.mesh()
	var names := PackedStringArray()
	for i in m.get_surface_count():
		names.append(m.surface_get_name(i))
	var whole := m.get_aabb()
	check(whole.end.y > 10.9 and whole.position.y > -0.3 and _tris(d, "tail") > 30 and _tris(d, "glow") > 8 and _tris(d, "dark") > 6,
		"den: shaft, hole and tail")
	var big := PS1Hoard.new()
	big.item_scale = 1.6
	big.candle_rate = 0.0
	var dark_wicks := big.hoard(Vector3.ZERO, 10.0, 6.0, 3.0, 5)
	var small := PS1Hoard.new()
	small.candle_rate = 0.0
	small.hoard(Vector3.ZERO, 10.0, 6.0, 3.0, 5)
	check(dark_wicks.is_empty() and _tris(big) < _tris(small), "hoard: item_scale means fewer, bigger things; candle_rate 0 = no candles")

func _test_parry() -> void:
	print("PS1Parry")
	var me := Node3D.new()
	var foe := Node3D.new()
	add_child(me)
	add_child(foe)
	foe.add_to_group("parry_foes")
	foe.global_position = Vector3(0, 0, -1.5)   # in front: characters face -Z
	foe.rotation.y = PI                         # looking at me
	var p := PS1Parry.new()
	check(not p.is_busy() and not p.catches(me, foe), "parry: idle catches nothing")
	p.begin()
	check(not p.catches(me, foe), "parry: startup is not active yet")
	p.tick(0.1)
	check(p.catches(me, foe), "parry: the window catches a frontal hit")
	foe.global_position = Vector3(0, 0, 1.5)
	check(not p.catches(me, foe), "parry: a hit from behind is not caught")
	foe.global_position = Vector3(0, 0, -1.5)
	p.tick(0.2)
	check(p.is_busy() and not p.catches(me, foe), "parry: a late parry is only recovery")
	check(p.tick(0.5) and not p.is_busy(), "parry: tick tells when the move ends")
	var hits := [0]
	p.parried.connect(func(): hits[0] += 1)
	p.begin()
	p.tick(0.1)
	p.succeed()
	check(hits[0] == 1 and not p.is_busy(), "parry: succeed emits and frees the defender")
	check(PS1Parry.find_open(me, "parry_foes") == null, "riposte: nobody is open")
	PS1Parry.open(foe, 0.1)
	check(PS1Parry.find_open(me, "parry_foes") == foe, "riposte: finds the open enemy in front")
	check(PS1Parry.find_open(me, "parry_foes", 1.0) == null, "riposte: out of reach")
	me.rotation.y = PI
	check(PS1Parry.find_open(me, "parry_foes") == null, "riposte: has to face it")
	me.rotation.y = 0.0
	check(PS1Parry.consume(foe) and not PS1Parry.consume(foe), "riposte: an opening is used once")
	PS1Parry.open(foe, 0.05)
	for i in 8:
		await get_tree().physics_frame
	check(not PS1Parry.is_open(foe), "riposte: the opening expires")
	check(not PS1Parry.is_behind(me, foe), "backstab: not from the front")
	foe.rotation.y = 0.0
	check(PS1Parry.is_behind(me, foe), "backstab: from behind")
	foe.global_position = Vector3(0, 0, -3.0)
	check(not PS1Parry.is_behind(me, foe), "backstab: too far")
	me.free()
	foe.free()

func _test_stance() -> void:
	print("PS1Stance")
	var st := PS1Stance.new(100.0, 1.0, 50.0)
	var breaks := [0]
	st.broken.connect(func(): breaks[0] += 1)
	check(not st.hit(60.0) and is_equal_approx(st.ratio(), 0.6), "stance: hits add up")
	st.tick(0.9)
	check(is_equal_approx(st.value, 60.0), "stance: holds during the delay")
	st.tick(0.2)
	check(st.value < 60.0, "stance: empties after the delay")
	st.hit(1.0)
	var before := st.value
	st.tick(0.5)
	check(is_equal_approx(st.value, before), "stance: a new hit restarts the delay")
	check(st.hit(80.0) and breaks[0] == 1 and st.value == 0.0, "stance: breaks once and restarts empty")
	st.locked = true
	check(not st.hit(500.0) and st.value == 0.0 and breaks[0] == 1, "stance: locked ignores hits")
	st.reset()
	check(not st.locked and not st.hit(0.0), "stance: reset unlocks, zero does nothing")

func _test_arms() -> void:
	print("PS1Arms")
	var great := PS1Arms.new()
	great.greatsword()
	var knife := PS1Arms.new()
	knife.dagger()
	check(_tris(great) <= 260 and _tris(knife) <= 160, "arms: PS1 budget (%d and %d triangles)" % [_tris(great), _tris(knife)])
	var big := great.mesh().get_aabb()
	var small := knife.mesh().get_aabb()
	check(big.size.y > small.size.y * 3.0 and absf(big.end.y - great.edge_tip.y) < 0.01 and absf(small.end.y - knife.edge_tip.y) < 0.01,
		"arms: edge_tip is the real tip")
	check(big.position.y < 0.0 and great.edge_base.y > 0.0, "arms: the grip is at the origin")
	var holder := Node3D.new()
	add_child(holder)
	holder.scale = Vector3.ONE * 0.01
	var w := PS1Arms.hold(holder, knife.build(PS1Arms.materials(), false), Vector3(5, 0, 0), Basis(Vector3.RIGHT, 0.5))
	check(w.global_basis.get_scale().is_equal_approx(Vector3.ONE), "arms: held at real size on a scaled skeleton")
	check(w.global_position.is_equal_approx(Vector3(0.05, 0, 0)), "arms: grip position in the holder's units")
	holder.free()

func _test_blade_lift() -> void:
	print("PS1BladeLift")
	var sk := Skeleton3D.new()
	sk.add_bone("arm")
	sk.add_bone("hand")
	sk.set_bone_parent(1, 0)
	sk.set_bone_rest(0, Transform3D(Basis(Vector3.UP, 0.7), Vector3(0, 1, 0)))
	sk.set_bone_rest(1, Transform3D(Basis.IDENTITY, Vector3(0.2, 0, 0)))
	sk.reset_bone_poses()
	add_child(sk)
	sk.rotation.y = 0.9
	var tip := Vector3(0.4, -1.4, 0.3)
	var at := func() -> Vector3: return sk.global_transform * (sk.get_bone_global_pose(1) * tip)
	var before: Vector3 = at.call()
	var turned := PS1BladeLift.apply(sk, 1, tip, 0.0, 0.05)
	var after: Vector3 = at.call()
	check(before.y < 0.0 and turned > 0.0 and absf(after.y - 0.05) < 0.002, "blade lift: the tip rests just above the floor")
	var hand: Vector3 = sk.global_transform * sk.get_bone_global_pose(1).origin
	var a := Vector2(before.x - hand.x, before.z - hand.z)
	var b := Vector2(after.x - hand.x, after.z - hand.z)
	check(absf(a.angle_to(b)) < 0.01, "blade lift: keeps the direction of the blade seen from above")
	check(PS1BladeLift.apply(sk, 1, tip, -5.0) == 0.0, "blade lift: does nothing when the tip is clear")
	sk.free()

func _test_cmd_item() -> void:
	print("PS1CmdItem")
	var old := PS1Inventory.main
	var inv := PS1Inventory.new()
	inv.register(PS1Item.make("t_blade", "Blade", PS1Item.Kind.WEAPON))
	inv.register(PS1Item.make("t_herb", "Herb", PS1Item.Kind.CONSUMABLE))
	PS1Inventory.main = inv
	var give := PS1CmdItem.new()
	give.item_id = "t_blade"
	give.equip = true
	await give.run(null)
	check(inv.has("t_blade") and inv.is_equipped("t_blade"), "item command: gives and equips")
	var herbs := PS1CmdItem.new()
	herbs.item_id = "t_herb"
	herbs.amount = 3
	await herbs.run(null)
	herbs.amount = -2
	await herbs.run(null)
	check(inv.count("t_herb") == 1, "item command: negative amounts take away")
	PS1Inventory.main = old

func _test_spellbook() -> void:
	print("PS1Spellbook")
	var b := PS1Spellbook.new()
	b.register(PS1Spell.make("a", "A", {cost = 40.0, release = 0.3, duration = 0.6}))
	b.register(PS1Spell.make("b", "B", {cost = 10.0, release = 0.1, duration = 0.2, cooldown = 1.0}))
	check(not b.begin() and b.selected() == null, "spells: nothing known, nothing cast")
	check(b.learn("a") and not b.learn("a") and not b.learn("zzz"), "spells: learned once, unknown refused")
	check(b.begin() and not b.begin() and b.focus == 100.0, "spells: casting costs nothing before the release")
	b.tick(0.2)
	b.cancel()
	check(b.focus == 100.0 and not b.is_casting(), "spells: an interrupted cast is free")
	b.begin()
	var early := b.tick(0.2)
	var now := b.tick(0.2)
	check(not early and now and b.focus == 60.0, "spells: goes off once, at its time, and is paid")
	check(not b.tick(0.1) and b.is_casting(), "spells: still recovering after the release")
	b.tick(0.2)
	check(not b.is_casting(), "spells: free at the end")
	b.focus = 30.0
	check(not b.begin(), "spells: too little focus")
	b.gain(500.0)
	check(b.focus == 100.0, "spells: focus stops at the maximum")
	b.learn("b")
	check(b.cycle().id == "b" and b.cycle().id == "a" and b.cycle(-1).id == "b", "spells: cycling wraps around")
	b.begin()
	b.tick(0.15)
	b.tick(0.15)
	check(not b.can_cast(), "spells: cooldown blocks it")
	b.tick(1.0)
	check(b.can_cast(), "spells: and then lets go")
	var c := PS1Spellbook.new()
	c.register(b.spells["a"])
	c.register(b.spells["b"])
	c.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	check(c.known == b.known and c.selected().id == "b" and c.focus == b.focus, "spells: survives a JSON save")

func _test_homing() -> void:
	print("PS1Projectile homing")
	var foe := Node3D.new()
	add_child(foe)
	foe.global_position = Vector3(503, 0, -9)
	var closest := [99.0, 99.0]
	for i in 2:
		var p := PS1Projectile.bolt()
		add_child(p)
		p.lifetime = 1.5
		p.target = foe
		p.turn_rate = 4.0 * i
		p.launch(Vector3(500, 1.1, 0), Vector3(500, 1.1, -9))
		for k in 60:
			await get_tree().physics_frame
			if not is_instance_valid(p) or p.is_queued_for_deletion():
				break
			closest[i] = minf(closest[i], p.global_position.distance_to(foe.global_position + Vector3(0, 1.1, 0)))
		if is_instance_valid(p):
			p.free()
	check(closest[0] > 1.5 and closest[1] < 0.4, "homing: bends to the target (%.2f m, %.2f m without)" % [closest[1], closest[0]])
	foe.free()

func _test_equipment_mods() -> void:
	print("PS1Inventory modifiers")
	var inv := PS1Inventory.new()
	inv.slot_counts = {"ring": 2}
	for i in 3:
		inv.register(PS1Item.make("r%d" % i, "R", PS1Item.Kind.RING, {stats = {regen = 1.5, hp = 10.0}}))
		inv.add("r%d" % i)
	inv.register(PS1Item.make("mail", "Mail", PS1Item.Kind.ARMOR, {stats = {regen = 0.5}}))
	inv.add("mail")
	check(inv.multiplier("regen") == 1.0 and inv.bonus("hp") == 0.0, "mods: neutral with nothing equipped")
	inv.equip("r0")
	inv.equip("r1")
	check(inv.is_equipped("r0") and inv.is_equipped("r1") and inv.slot_of("r1") == "ring2", "mods: two rings at once")
	inv.equip("mail")
	check(is_equal_approx(inv.multiplier("regen"), 1.125) and inv.bonus("hp") == 20.0, "mods: multiply and add over all slots")
	inv.equip("r2")
	check(not inv.is_equipped("r0") and inv.is_equipped("r1") and inv.is_equipped("r2"), "mods: a third ring replaces the first")
	inv.equip("r1")
	check(inv.slot_of("r1") == "ring2" and inv.equipment.size() == 3, "mods: equipping twice changes nothing")
	var copy := PS1Inventory.new()
	copy.items = inv.items
	copy.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	check(copy.slot_of("r1") == "ring2", "mods: extra slots survive a save")

func _test_loot() -> void:
	print("PS1Loot")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	check(PS1Loot.roll({"a": 1.0, "b": 0.0}, 1.0, rng) == {"a": 1}, "loot: always and never")
	var hits := 0
	var amounts := {}
	for i in 2000:
		var r := PS1Loot.roll({"x": {chance = 0.25, min = 2, max = 3}}, 1.0, rng)
		if r.has("x"):
			hits += 1
			amounts[r.x] = true
	check(absf(hits / 2000.0 - 0.25) < 0.04 and amounts.keys().size() == 2, "loot: chance and amounts (%.3f)" % (hits / 2000.0))
	check(PS1Loot.roll({"x": 0.5}, 2.0, rng).has("x"), "loot: luck multiplies the chance")

func _test_npc() -> void:
	print("PS1NPC")
	var who := Node3D.new()
	who.add_to_group("player")
	add_child(who)
	who.global_position = Vector3(800, 0, -1.5)
	var n := PS1NPC.new()
	n.name = "Npc"
	n.body = Node3D.new()
	n.position = Vector3(800, 0, 0)
	var flag := PS1CmdSetVar.new()
	flag.variable = "npc_gift"
	n.stages = [{lines = ["a", "b"], again = ["c"], commands = [flag]}, {when = ["npc_story", 2], lines = ["d"]}]
	add_child(n)
	await get_tree().process_frame
	await get_tree().process_frame
	check(n.current_stage() == 0 and n.event.can_interact(who), "npc: first stage, within reach")
	var branch: PS1CmdIf = n.event.pages[0].commands[0]
	check(branch.else_commands.size() == 4 and branch.then_commands.size() == 1, "npc: lines + gift once, then the short line")
	PS1Events.set_var("npc_story", 1)
	check(n.current_stage() == 0, "npc: the story hasn't got there yet")
	PS1Events.set_var("npc_story", 3)
	check(n.current_stage() == 1, "npc: later stage speaks once its variable is reached")
	check((n.event.pages[1].commands[0] as PS1CmdIf).then_commands.size() == 1, "npc: without `again`, repeats the last line")
	who.global_position = Vector3(802, 0, 0)
	for i in 90:
		n._process(1.0 / 60.0)
	check(absf(angle_difference(n.body.rotation.y, -PI / 2.0)) < 0.05, "npc: turns to the player")
	who.global_position = Vector3(830, 0, 0)
	for i in 90:
		n._process(1.0 / 60.0)
	check(absf(n.body.rotation.y) < 0.05, "npc: and back when the player leaves")
	PS1Events.vars.erase("npc_story")
	n.free()
	who.free()

func _test_credits() -> void:
	print("PS1Credits")
	var c := PS1Credits.roll(["# TITLE", "", "## Role", "Someone"], self)
	c.fade = 0.05
	c.speed = 4000.0
	var done := [false]
	c.finished.connect(func(): done[0] = true)
	check(c._root.get_child_count() == 3 and c._height > 0.0, "credits: one label per line, gaps apart")
	for i in 400:
		await get_tree().create_timer(0.01).timeout
		if done[0]:
			break
	check(done[0], "credits: ends on its own")

func _test_choice_guard() -> void:
	print("PS1DialogBox choice guard")
	var d := PS1DialogBox.new()
	add_child(d)
	var got := [-2]
	var ask := func(): got[0] = await d.choose("?", ["a", "b"])
	ask.call()
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_press("ui_accept")
	for i in 3:
		await get_tree().process_frame
	Input.action_release("ui_accept")
	check(got[0] == -2 and d.is_open(), "choice: a press right after it opens is ignored")
	await get_tree().create_timer(PS1DialogBox.choice_guard + 0.1).timeout
	await get_tree().process_frame
	Input.action_press("ui_accept")
	for i in 3:
		await get_tree().process_frame
	Input.action_release("ui_accept")
	check(got[0] == 0 and not d.is_open(), "choice: and accepted a moment later")
	d.free()

func _test_biped_freeze() -> void:
	print("PS1Biped freeze")
	var b := PS1Biped.ghoul()
	add_child(b)
	b.animation_player().play(&"idle")
	b.animation_player().seek(0.5, true)
	var hand := b.part("HandR").global_position
	var tris := 0
	for mi: MeshInstance3D in b.get_node("Rig").find_children("*", "MeshInstance3D", true, false):
		if mi.visible and mi.mesh:
			for s in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(s)
				tris += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] else ar[Mesh.ARRAY_VERTEX].size()) / 3
	var st := b.freeze()
	var got := 0
	var near := 99.0
	for s in st.mesh.get_surface_count():
		var ar := st.mesh.surface_get_arrays(s)
		got += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] else ar[Mesh.ARRAY_VERTEX].size()) / 3
		for v: Vector3 in ar[Mesh.ARRAY_VERTEX]:
			near = minf(near, (st.global_transform * v).distance_to(hand))
	check(got == tris and near < 0.12, "freeze: every triangle, in the pose it had (%d, %.2f m)" % [got, near])
	check(st.mesh.get_surface_count() <= 7 and not b.has_node("AnimationPlayer") and b.freeze() == st, "freeze: %d surfaces, nothing left to animate" % st.mesh.get_surface_count())
	b.free()
