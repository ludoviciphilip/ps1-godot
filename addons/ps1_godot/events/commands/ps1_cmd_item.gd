## Change Items: gives items to (or takes them from) the player's inventory. Works on
## PS1Inventory.main, which your game sets once: `PS1Inventory.main = my_inventory`.
@tool
class_name PS1CmdItem
extends PS1Command

@export var item_id := "":
	set(v): item_id = v; emit_changed()
## Negative = take away.
@export var amount := 1:
	set(v): amount = v; emit_changed()
## Equip it right away (weapons, shields, armour, rings).
@export var equip := false:
	set(v): equip = v; emit_changed()
@export var sound := "":
	set(v): sound = v; emit_changed()

func menu_name() -> String: return "Items/Change Items"
func color() -> Color: return Color(1.0, 0.85, 0.5)
func describe() -> String:
	return "Item %s %+d%s" % [item_id, amount, " (equip)" if equip else ""]
func run(_ctx: PS1EventContext) -> void:
	var inv := PS1Inventory.main
	if inv == null:
		push_warning("PS1CmdItem: PS1Inventory.main is not set")
		return
	if amount < 0:
		inv.remove(item_id, -amount)
		return
	inv.add(item_id, amount)
	if equip:
		inv.equip(item_id)
	if sound != "":
		PS1Audio.play(sound, null, {pitch_random = 0.0})
