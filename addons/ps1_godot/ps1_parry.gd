## Parry, riposte and backstab rules, independent of your character and hitbox code.
##
##   var parry := PS1Parry.new()              # one per defender
##   parry.begin()                            # the parry button was pressed
##   parry.tick(delta)                        # every physics frame
##   if parry.catches(self, enemy):           # a melee hit is landing on me
##       parry.succeed()
##       PS1Parry.open(enemy, 1.8)            # the enemy is exposed for a while
##   var victim := PS1Parry.find_open(self, "enemies", 2.2)
##   if victim and PS1Parry.consume(victim):  # attack pressed: critical hit
##       ...
##
## Characters face -Z. "Open" is stored on the victim as metadata counted in physics frames, so it
## follows pauses, hitstop and slow motion.
class_name PS1Parry
extends RefCounted

signal parried

enum Phase { IDLE, STARTUP, ACTIVE, RECOVERY }

const OPEN_META := &"ps1_open_until"

## Seconds before the window opens / window / vulnerable time after a miss.
var startup := 0.07
var active := 0.18
var recovery := 0.35
## Attacks coming from outside this frontal arc (degrees, total) are not caught.
var arc := 140.0

var phase := Phase.IDLE
var time := 0.0


func begin() -> void:
	time = 0.0
	phase = Phase.STARTUP if startup > 0.0 else Phase.ACTIVE


func cancel() -> void:
	time = 0.0
	phase = Phase.IDLE


func duration() -> float:
	return startup + active + recovery


func is_busy() -> bool:
	return phase != Phase.IDLE


## Advances the timer. Returns true on the tick the whole move ends.
func tick(delta: float) -> bool:
	if phase == Phase.IDLE:
		return false
	time += delta
	if time >= duration():
		cancel()
		return true
	if time >= startup + active:
		phase = Phase.RECOVERY
	elif time >= startup:
		phase = Phase.ACTIVE
	return false


## Would a hit from `attacker` landing now be parried?
func catches(defender: Node3D, attacker: Node3D) -> bool:
	return phase == Phase.ACTIVE and in_front(defender, attacker.global_position, arc)


## Call when a hit was caught: emits `parried` and frees the defender at once.
func succeed() -> void:
	cancel()
	parried.emit()


## Is `point` inside the frontal arc (degrees, total) of `body`? Height is ignored.
static func in_front(body: Node3D, point: Vector3, arc_deg := 180.0) -> bool:
	var to := point - body.global_position
	to.y = 0.0
	var fwd := -body.global_basis.z
	fwd.y = 0.0
	if to.length_squared() < 0.0001 or fwd.length_squared() < 0.0001:
		return true
	return fwd.angle_to(to) <= deg_to_rad(arc_deg) * 0.5


## Is `attacker` behind `victim`, close enough and facing it? (backstab)
static func is_behind(attacker: Node3D, victim: Node3D, reach := 1.6, arc_deg := 100.0) -> bool:
	var d := victim.global_position - attacker.global_position
	if absf(d.y) > 1.0 or Vector2(d.x, d.z).length() > reach:
		return false
	return (not in_front(victim, attacker.global_position, 360.0 - arc_deg)
		and in_front(attacker, victim.global_position, 100.0))


## Exposes `victim` to a critical hit for `seconds`.
static func open(victim: Node, seconds: float) -> void:
	victim.set_meta(OPEN_META, Engine.get_physics_frames() + int(ceil(seconds * Engine.physics_ticks_per_second)))


static func is_open(victim: Node) -> bool:
	return int(victim.get_meta(OPEN_META, -1)) > Engine.get_physics_frames()


static func close(victim: Node) -> void:
	if victim.has_meta(OPEN_META):
		victim.remove_meta(OPEN_META)


## Uses up the opening. False if it was already gone, so two hits can't both be critical.
static func consume(victim: Node) -> bool:
	var ok := is_open(victim)
	close(victim)
	return ok


## Nearest exposed node of `group` in front of `attacker`, or null.
static func find_open(attacker: Node3D, group: StringName, reach := 2.2, arc_deg := 140.0) -> Node3D:
	var best: Node3D = null
	var best_d := reach
	for n in attacker.get_tree().get_nodes_in_group(group):
		var v := n as Node3D
		if v == null or v == attacker or not is_open(v):
			continue
		var d := v.global_position - attacker.global_position
		if absf(d.y) > 1.2:
			continue
		var dist := Vector2(d.x, d.z).length()
		if dist <= best_d and in_front(attacker, v.global_position, arc_deg):
			best = v
			best_d = dist
	return best
