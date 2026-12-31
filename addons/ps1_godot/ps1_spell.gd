## One spell, as data. PS1Spellbook handles cost and timing; what the spell DOES is up to your game
## (read `id` and `stats` when the book tells you to release it).
@tool
class_name PS1Spell
extends Resource

@export var id := ""
@export var name := ""
@export_multiline var description := ""
@export var icon: Texture2D
@export var cost := 20.0
## Seconds from the button to the moment the spell goes off / until the caster is free again.
@export var release := 0.4
@export var duration := 0.9
## Seconds before the same spell can be cast again (0 = none).
@export var cooldown := 0.0
## Your numbers: damage, radius, speed...
@export var stats: Dictionary = {}


static func make(id_: String, name_: String, d := {}) -> PS1Spell:
	var s := PS1Spell.new()
	s.id = id_
	s.name = name_
	for k in d:
		s.set(k, d[k])
	return s
