## Low-poly weapons built by code, in metres. The grip is at the origin, the blade points to +Y and
## its edges face ±X, so every weapon fits the same hand transform.
##
##   var arms := PS1Arms.new()
##   arms.greatsword()
##   var sword := arms.build(PS1Arms.materials(), false)
##   PS1Arms.hold(bone_attachment, sword, grip_position, grip_basis)
##   PS1BladeTrail.attach(sword, arms.edge_base, arms.edge_tip)
##
## Surfaces: "steel" (blade), "edge" (ground edges), "iron" (guard, pommel), "grip" (leather).
class_name PS1Arms
extends PS1Gothic

## Where the cutting part starts and ends, in the weapon's own space. Set by each weapon.
var edge_base := Vector3.ZERO
var edge_tip := Vector3.UP


## A double-edged blade: hexagonal section, flat fuller in the middle, ground edges.
## `taper` = width at the shoulder of the tip divided by the width at the base.
func blade(base: Vector3, length: float, width: float, thick: float, tip_length := 0.12, taper := 0.75,
		segments := 3) -> PS1Arms:
	var old := _cur
	var shoulder := length - tip_length
	var rows: Array = []
	for i in segments + 1:
		var u := float(i) / segments
		var hw := width * 0.5 * lerpf(1.0, taper, u)
		rows.append([base.y + shoulder * u, hw, thick * 0.5 * lerpf(1.0, 0.75, u)])
	for i in segments:
		_blade_strip(base, rows[i], rows[i + 1])
	var last: Array = rows[segments]
	var point := Vector3(base.x, base.y + length, base.z)
	var core := Vector3(base.x, last[0], base.z)
	for side: float in [-1.0, 1.0]:
		var ridge_l := Vector3(base.x - last[1] * 0.45, last[0], base.z + last[2] * side)
		var ridge_r := Vector3(base.x + last[1] * 0.45, last[0], base.z + last[2] * side)
		surface("steel")
		tri_away(core, ridge_l, ridge_r, point)
		surface("edge")
		tri_away(core, Vector3(base.x - last[1], last[0], base.z), ridge_l, point)
		tri_away(core, Vector3(base.x + last[1], last[0], base.z), ridge_r, point)
	_cur = old
	return self


func _blade_strip(base: Vector3, a: Array, b: Array) -> void:
	var core := Vector3(base.x, (a[0] + b[0]) * 0.5, base.z)
	for side: float in [-1.0, 1.0]:
		surface("steel")
		quad_away(core, Vector3(base.x - a[1] * 0.45, a[0], base.z + a[2] * side),
			Vector3(base.x + a[1] * 0.45, a[0], base.z + a[2] * side),
			Vector3(base.x + b[1] * 0.45, b[0], base.z + b[2] * side),
			Vector3(base.x - b[1] * 0.45, b[0], base.z + b[2] * side))
		surface("edge")
		for lr: float in [-1.0, 1.0]:
			quad_away(core, Vector3(base.x + a[1] * lr, a[0], base.z),
				Vector3(base.x + a[1] * 0.45 * lr, a[0], base.z + a[2] * side),
				Vector3(base.x + b[1] * 0.45 * lr, b[0], base.z + b[2] * side),
				Vector3(base.x + b[1] * lr, b[0], base.z))


## Two-handed sword: long tapering blade, bare ricasso with two lugs, drooping guard, long grip.
func greatsword(length := 1.32, width := 0.115) -> PS1Arms:
	var guard_y := 0.12
	surface("grip")
	limb(Vector3(0, -0.26, 0), Vector3(0, guard_y, 0), 0.019, 0.022, 6)
	surface("iron")
	spindle(Vector3(0, -0.30, 0), 0.09, 0.03, 0.042, 0.03, 6)
	box(Vector3(0, guard_y, 0), Vector3(0.09, 0.05, 0.055), 0.0, true, false)
	for s: float in [-1.0, 1.0]:
		limb(Vector3(0.03 * s, guard_y, 0), Vector3(0.19 * s, guard_y + 0.045, 0), 0.021, 0.014, 5)
		limb(Vector3(0.19 * s, guard_y + 0.045, 0), Vector3(0.215 * s, guard_y + 0.02, 0), 0.02, 0.012, 5)
	surface("steel")
	box(Vector3(0, guard_y + 0.10, 0), Vector3(width * 0.62, 0.16, 0.024), 0.0, true, false)
	for s: float in [-1.0, 1.0]:   # parrying lugs
		tri_away(Vector3(0, guard_y + 0.17, 0), Vector3(width * 0.3 * s, guard_y + 0.13, 0.008),
			Vector3(width * 0.3 * s, guard_y + 0.20, 0.008), Vector3(width * 0.85 * s, guard_y + 0.20, 0.0))
		tri_away(Vector3(0, guard_y + 0.17, 0), Vector3(width * 0.3 * s, guard_y + 0.13, -0.008),
			Vector3(width * 0.3 * s, guard_y + 0.20, -0.008), Vector3(width * 0.85 * s, guard_y + 0.20, 0.0))
	blade(Vector3(0, guard_y + 0.18, 0), length - 0.18, width, 0.03, 0.17, 0.72, 3)
	edge_base = Vector3(0, guard_y + 0.20, 0)
	edge_tip = Vector3(0, guard_y + length, 0)
	return self


## Dagger: short stiff blade, small straight guard, disc pommel.
func dagger(length := 0.34, width := 0.046) -> PS1Arms:
	var guard_y := 0.06
	surface("grip")
	limb(Vector3(0, -0.055, 0), Vector3(0, guard_y, 0), 0.015, 0.017, 5)
	surface("iron")
	box(Vector3(0, -0.068, 0), Vector3(0.05, 0.022, 0.034), 0.0, true, false)
	box(Vector3(0, guard_y, 0), Vector3(0.115, 0.02, 0.03), 0.0, true, false)
	blade(Vector3(0, guard_y + 0.01, 0), length, width, 0.016, 0.15, 0.8, 2)
	edge_base = Vector3(0, guard_y + 0.02, 0)
	edge_tip = Vector3(0, guard_y + 0.01 + length, 0)
	return self


## Plain materials for the four surfaces; replace any of them with your own.
static func materials(steel := Color(0.5, 0.52, 0.57), grip := Color(0.2, 0.13, 0.09)) -> Dictionary:
	return {
		steel = PS1.material(null, steel, Vector2.ONE, Color.BLACK, 0.0, true),
		edge = PS1.material(null, steel.lightened(0.4), Vector2.ONE, Color.BLACK, 0.0, true),
		iron = PS1.material(null, steel.darkened(0.45), Vector2.ONE, Color.BLACK, 0.0, true),
		grip = PS1.material(null, grip, Vector2.ONE, Color.BLACK, 0.0, true),
	}


## Puts `weapon` under `parent` (a BoneAttachment3D, usually) at real size whatever the scale of the
## skeleton. `at` is in the parent's units; `turn` orients the grip. Call it inside the tree.
static func hold(parent: Node3D, weapon: Node3D, at := Vector3.ZERO, turn := Basis.IDENTITY) -> Node3D:
	if weapon.get_parent():
		weapon.get_parent().remove_child(weapon)
	parent.add_child(weapon)
	var s := maxf(parent.global_basis.get_scale().x, 0.0001)
	weapon.transform = Transform3D(turn.orthonormalized().scaled(Vector3.ONE / s), at)
	return weapon
