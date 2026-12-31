## Keeps the tip of a long weapon above the floor by turning the wrist just enough. Call it after
## the animation of the tick has been applied (long swords, spears and staffs over clips that were
## made for a shorter weapon).
##
##   PS1BladeLift.apply(skeleton, hand_bone, tip_in_hand_space, global_position.y)
class_name PS1BladeLift
extends RefCounted


## `tip` is in the hand bone's space. Returns the correction in radians (0 = nothing to do).
static func apply(sk: Skeleton3D, bone: int, tip: Vector3, floor_y: float, margin := 0.04) -> float:
	if bone < 0:
		return 0.0
	var pose := sk.get_bone_global_pose(bone)
	var hand := sk.global_transform * pose.origin
	var point := sk.global_transform * (pose * tip)
	var wanted := floor_y + margin
	if point.y >= wanted:
		return 0.0
	var d := point - hand
	var length := d.length()
	if length < 0.001:
		return 0.0
	d /= length
	var flat := Vector3(d.x, 0.0, d.z)
	if flat.length() < 0.001:
		flat = sk.global_basis.z
		flat.y = 0.0
	flat = flat.normalized()
	var up := clampf((wanted - hand.y) / length, -1.0, 1.0)
	var target := flat * sqrt(maxf(1.0 - up * up, 0.0)) + Vector3.UP * up
	var turn := Quaternion(d, target)
	var world := sk.global_basis.orthonormalized().get_rotation_quaternion()
	var local := world.inverse() * turn * world
	var parent := sk.get_bone_parent(bone)
	var parent_q := Quaternion.IDENTITY
	if parent >= 0:
		parent_q = sk.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(bone, (parent_q.inverse() * local * pose.basis.orthonormalized().get_rotation_quaternion()).normalized())
	return d.angle_to(target)
