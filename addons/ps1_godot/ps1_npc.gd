## A character to talk to: a body that turns to the player, and lines that change with the story.
##
##   var n := PS1NPC.new()
##   n.speaker = "The Scribe"
##   n.body = PS1Biped.ghoul()
##   n.stages = [
##       {lines = ["Write your name here.", "While I can still read."], again = ["Go on."]},
##       {when = ["boss_dead", 1], lines = ["Who were you again?"]},
##   ]
##   add_child(n)
##
## The LAST stage whose `when` is met speaks ([variable, value] = "at least value"; none = always).
## Its `lines` are said once, `again` from then on (missing = the last line). `commands` (event
## commands: give an item, set a variable...) run after the lines, once.
class_name PS1NPC
extends Node3D

signal talked(stage: int)

@export var speaker := ""
@export var prompt := "Talk"
@export var radius := 1.9
## Turns to face the player closer than this (0 = never) and how fast (rad/s).
@export var look_range := 4.5
@export var look_speed := 3.0
## Animation played on the body, if it has an AnimationPlayer with that name.
@export var animation := &"idle"
@export var solid := true
var stages: Array = []
var body: Node3D
var event: PS1Event

var _home := 0.0


func _ready() -> void:
	if body:
		add_child(body)
		body.set_meta("ps1_no_bake", true)
		_home = body.rotation.y
		_play.call_deferred()
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = 0.3
		cap.height = 1.7
		cs.shape = cap
		cs.position.y = 0.85
		sb.add_child(cs)
		add_child(sb)
	event = PS1Event.new()
	event.name = "Talk"
	event.interact_radius = radius
	var pages: Array[PS1EventPage] = []
	for i in stages.size():
		pages.append(_page(i))
	event.pages = pages
	add_child(event)


func _play() -> void:
	for ap: AnimationPlayer in body.find_children("*", "AnimationPlayer", true, false):
		if ap.has_animation(animation):
			ap.play(animation)
			return


func _page(i: int) -> PS1EventPage:
	var st: Dictionary = stages[i]
	var p := PS1EventPage.new()
	p.prompt = prompt
	if st.has("when"):
		p.condition = PS1Condition.new()
		p.condition.variable = st.when[0]
		p.condition.op = PS1Condition.Op.GREATER_OR_EQUAL
		p.condition.value = st.when[1]
	var seen := "$said_%d" % i
	var lines: Array = st.get("lines", [])
	var first: Array[PS1Command] = _texts(lines)
	for c in st.get("commands", []):
		first.append(c)
	var mark := PS1CmdSetVar.new()
	mark.variable = seen
	mark.value = 1
	first.append(mark)
	var branch := PS1CmdIf.new()
	branch.condition = PS1Condition.new()
	branch.condition.variable = seen
	branch.condition.value = 1
	branch.then_commands = _texts(st.get("again", lines.slice(-1)))
	branch.else_commands = first
	var cmds: Array[PS1Command] = [branch]
	p.commands = cmds
	return p


func _texts(lines: Array) -> Array[PS1Command]:
	var out: Array[PS1Command] = []
	for l in lines:
		var t := PS1CmdText.new()
		t.speaker = speaker
		t.text = l
		out.append(t)
	return out


## Index of the stage that would speak now (-1 = none).
func current_stage() -> int:
	return event.pages.find(event.active_page()) if event else -1


func _process(dt: float) -> void:
	if body == null or look_range <= 0.0:
		return
	var want := _home
	var who := get_tree().get_first_node_in_group("player") as Node3D
	if who:
		var d := who.global_position - global_position
		if Vector2(d.x, d.z).length() < look_range and absf(d.y) < 2.0:
			want = atan2(-d.x, -d.z) - global_rotation.y
	body.rotation.y = rotate_toward(body.rotation.y, want, look_speed * dt)
