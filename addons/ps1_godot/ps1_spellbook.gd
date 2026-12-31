## Known spells, focus (mana) and casting time, independent of your character code.
##
##   var book := PS1Spellbook.new()
##   book.register(PS1Spell.make("shard", "Shard", {cost = 20.0, release = 0.4, stats = {damage = 26.0}}))
##   book.learn("shard")
##   if cast_pressed and book.begin():         # pays nothing yet
##       play_animation("cast")
##   if book.tick(delta):                      # true on the tick the spell goes off (now it is paid)
##       throw(book.casting)
##   if not book.is_casting(): state = FREE
##   book.gain(6.0)                            # e.g. for every sword hit
##
## An interrupted cast (`cancel()`) before the release costs nothing.
class_name PS1Spellbook
extends RefCounted

signal focus_changed(value: float, maximum: float)
signal selected_changed(spell: PS1Spell)
signal learned(spell: PS1Spell)
signal released(spell: PS1Spell)

## The player's book, for events that have no reference to it (PS1CmdSpell).
static var main: PS1Spellbook

var spells := {}                     # id -> PS1Spell (the database)
var known: PackedStringArray = []
var maximum := 100.0:
	set(v):
		maximum = maxf(v, 0.0)
		focus = focus
## Focus recovered per second on its own (0 = only through gain() and refill()).
var regen := 0.0
var focus := 100.0:
	set(v):
		var new_value := clampf(v, 0.0, maximum)
		if new_value != focus:
			focus = new_value
			focus_changed.emit(focus, maximum)
var casting: PS1Spell
var time := 0.0

var _selected := 0
var _done := false
var _cooldowns := {}


func register(spell: PS1Spell) -> PS1Spell:
	spells[spell.id] = spell
	return spell


## Returns false if it was already known (or doesn't exist).
func learn(id: String) -> bool:
	if known.has(id) or not spells.has(id):
		return false
	known.append(id)
	learned.emit(spells[id])
	if known.size() == 1:
		selected_changed.emit(selected())
	return true


func selected() -> PS1Spell:
	return spells[known[_selected]] if _selected < known.size() else null


## Selects the next known spell (step -1 = the previous one).
func cycle(step := 1) -> PS1Spell:
	if known.size() > 1 and casting == null:
		_selected = posmod(_selected + step, known.size())
		selected_changed.emit(selected())
	return selected()


func can_cast(spell: PS1Spell = null) -> bool:
	var s := spell if spell else selected()
	return s != null and casting == null and focus >= s.cost and float(_cooldowns.get(s.id, 0.0)) <= 0.0


func begin() -> bool:
	if not can_cast():
		return false
	casting = selected()
	time = 0.0
	_done = false
	return true


func is_casting() -> bool:
	return casting != null


func cancel() -> void:
	casting = null
	time = 0.0


## Call every physics frame. True on the tick the spell goes off; read `casting` then.
func tick(delta: float) -> bool:
	for id in _cooldowns.keys():
		_cooldowns[id] = _cooldowns[id] - delta
		if _cooldowns[id] <= 0.0:
			_cooldowns.erase(id)
	if regen > 0.0 and casting == null:
		focus += regen * delta
	if casting == null:
		return false
	time += delta
	if not _done and time >= casting.release:
		_done = true
		focus -= casting.cost
		if casting.cooldown > 0.0:
			_cooldowns[casting.id] = casting.cooldown
		released.emit(casting)
		return true
	if time >= casting.duration:
		cancel()
	return false


func gain(amount: float) -> void:
	focus += amount


func refill() -> void:
	focus = maximum


func to_dict() -> Dictionary:
	return {known = Array(known), selected = _selected, focus = focus}


func from_dict(d: Dictionary) -> void:
	cancel()
	_cooldowns = {}
	known = PackedStringArray()
	for id in d.get("known", []):
		if spells.has(id):
			known.append(id)
	_selected = clampi(int(d.get("selected", 0)), 0, maxi(known.size() - 1, 0))
	focus = float(d.get("focus", maximum))
	selected_changed.emit(selected())
