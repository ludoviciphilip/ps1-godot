## Learn Spell: teaches a spell of PS1Spellbook.main (set once by your game).
@tool
class_name PS1CmdSpell
extends PS1Command

@export var spell_id := "":
	set(v): spell_id = v; emit_changed()
@export var sound := "":
	set(v): sound = v; emit_changed()

func menu_name() -> String: return "Items/Learn Spell"
func color() -> Color: return Color(0.6, 0.8, 1.0)
func describe() -> String: return "Learn spell %s" % spell_id
func run(_ctx: PS1EventContext) -> void:
	if PS1Spellbook.main == null:
		push_warning("PS1CmdSpell: PS1Spellbook.main is not set")
		return
	PS1Spellbook.main.learn(spell_id)
	if sound != "":
		PS1Audio.play(sound, null, {pitch_random = 0.0})
