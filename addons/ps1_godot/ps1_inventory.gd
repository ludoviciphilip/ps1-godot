## Inventory + equipment, as data: what the player carries (id -> count), what is equipped
## (slot -> id), with signals for the HUD and to_dict()/from_dict() for saves. Items are
## described by PS1Item resources registered in `items`.
##
##   var inv := PS1Inventory.new()
##   inv.register(PS1Item.make("short_sword", "Short Sword", PS1Item.Kind.WEAPON, {stats = {damage = 1.0}}))
##   inv.add("short_sword")
##   inv.equip("short_sword")
##   inv.equipped_item("weapon").stats.damage
##
## Open PS1InventoryMenu to browse it in game (or push it into the pause menu).
class_name PS1Inventory
extends RefCounted

signal changed
signal equipped(slot: String, item: PS1Item)
signal unequipped(slot: String, item: PS1Item)

## The player's inventory, for code and events that have no reference to it (PS1CmdItem).
static var main: PS1Inventory

var items := {}       # id -> PS1Item (the database)
var counts := {}      # id -> int
var equipment := {}   # slot -> id
## Slots that hold more than one item, e.g. {"ring": 2}: the extra ones are "ring2", "ring3"...
var slot_counts := {}

func register(item: PS1Item) -> PS1Item:
	items[item.id] = item
	return item

func item(id: String) -> PS1Item:
	return items.get(id)

func count(id: String) -> int:
	return int(counts.get(id, 0))

func has(id: String) -> bool:
	return count(id) > 0

func add(id: String, n := 1) -> int:
	var it := item(id)
	if it == null:
		push_warning("PS1Inventory: unknown item '%s'" % id)
		return 0
	var cap := it.max_stack if it.stackable else 1
	var before := count(id)
	counts[id] = mini(before + n, cap)
	changed.emit()
	return counts[id] - before

## Removes n (returns how many were removed). Removing the last one unequips it.
func remove(id: String, n := 1) -> int:
	var before := count(id)
	var after := maxi(before - n, 0)
	if after == 0:
		counts.erase(id)
		for s in equipment.keys():
			if equipment[s] == id:
				unequip(s)
	else:
		counts[id] = after
	changed.emit()
	return before - after

func equip(id: String) -> bool:
	var it := item(id)
	if it == null or it.slot == "" or not has(id):
		return false
	if is_equipped(id):
		return true
	var slot := it.slot
	var total := int(slot_counts.get(it.slot, 1))
	for i in total:   # the first free one; all taken = replaces the first
		var s := it.slot if i == 0 else it.slot + str(i + 1)
		if not equipment.has(s):
			slot = s
			break
	if equipment.has(slot):
		unequip(slot)
	equipment[slot] = id
	equipped.emit(slot, it)
	changed.emit()
	return true

func unequip(slot: String) -> void:
	if not equipment.has(slot):
		return
	var it := item(equipment[slot])
	equipment.erase(slot)
	unequipped.emit(slot, it)
	changed.emit()

func equipped_item(slot: String) -> PS1Item:
	return item(equipment.get(slot, ""))

## Slot where `id` is equipped, or "".
func slot_of(id: String) -> String:
	for s in equipment:
		if equipment[s] == id:
			return s
	return ""

## Product of `key` over everything equipped (1.0 when nobody has it): multipliers.
func multiplier(key: String) -> float:
	var v := 1.0
	for s in equipment:
		var it := item(equipment[s])
		if it:
			v *= float(it.stats.get(key, 1.0))
	return v

## Sum of `key` over everything equipped: flat bonuses.
func bonus(key: String) -> float:
	var v := 0.0
	for s in equipment:
		var it := item(equipment[s])
		if it:
			v += float(it.stats.get(key, 0.0))
	return v

func is_equipped(id: String) -> bool:
	return equipment.values().has(id)

## Items carried, optionally only of one kind, in registration order.
func carried(kind := -1) -> Array[PS1Item]:
	var out: Array[PS1Item] = []
	for id in items:
		var it: PS1Item = items[id]
		if has(id) and (kind < 0 or it.kind == kind):
			out.append(it)
	return out

## A stat of whatever is in `slot` (or `default`).
func stat(slot: String, key: String, default = 0.0):
	var it := equipped_item(slot)
	return it.stats.get(key, default) if it else default

func to_dict() -> Dictionary:
	return {counts = counts.duplicate(), equipment = equipment.duplicate()}

func from_dict(d: Dictionary) -> void:
	counts = {}
	for k in d.get("counts", {}):
		if items.has(k):
			counts[k] = int(d.counts[k])
	equipment = {}
	for s in d.get("equipment", {}):
		var id: String = d.equipment[s]
		if has(id):
			equipment[s] = id
	changed.emit()
	for s in equipment:
		equipped.emit(s, item(equipment[s]))
