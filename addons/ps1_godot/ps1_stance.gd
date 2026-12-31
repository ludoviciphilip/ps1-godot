## Stance: a hidden meter that fills as a character is struck and breaks when it is full. Unlike
## poise (which decides whether ONE hit makes someone flinch), stance adds up over a whole
## exchange, so slow heavy weapons and steady pressure are both rewarded.
##
##   var stance := PS1Stance.new(100.0)       # one per enemy
##   stance.tick(delta)                        # every physics frame
##   if stance.hit(weapon_stance_damage):      # true on the hit that breaks it
##       PS1Parry.open(enemy, 2.0)             # e.g. expose the enemy to a critical hit
##
## While `locked` (already broken, scripted moments, an armoured attack) hits add nothing.
class_name PS1Stance
extends RefCounted

signal changed(value: float, maximum: float)
signal broken

var maximum := 100.0
## Damage taken so far. 0 = steady, `maximum` = broken.
var value := 0.0
## Seconds without being hit before the meter starts to empty, and how fast it does (per second).
var recover_delay := 4.0
var recover_rate := 14.0
var locked := false

var _quiet := 0.0


func _init(maximum_ := 100.0, recover_delay_ := 4.0, recover_rate_ := 14.0) -> void:
	maximum = maxf(maximum_, 0.001)
	recover_delay = recover_delay_
	recover_rate = recover_rate_


## Adds stance damage. Returns true only on the hit that breaks it; the meter restarts empty.
func hit(amount: float) -> bool:
	if locked or amount <= 0.0:
		return false
	_quiet = 0.0
	value += amount
	if value >= maximum:
		value = 0.0
		changed.emit(value, maximum)
		broken.emit()
		return true
	changed.emit(value, maximum)
	return false


func tick(delta: float) -> void:
	if value <= 0.0:
		return
	_quiet += delta
	if _quiet > recover_delay:
		value = maxf(value - recover_rate * delta, 0.0)
		changed.emit(value, maximum)


func reset() -> void:
	value = 0.0
	_quiet = 0.0
	locked = false
	changed.emit(value, maximum)


## 0 = steady, 1 = about to break.
func ratio() -> float:
	return clampf(value / maximum, 0.0, 1.0)
