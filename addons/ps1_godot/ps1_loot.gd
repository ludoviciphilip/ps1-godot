## Drop tables: what an enemy or a chest gives, by chance.
##
##   const LOOT := {"herb": 0.25, "ember": {chance = 0.1, min = 1, max = 2}}
##   for id in drops: inventory.add(id, drops[id])        # drops = PS1Loot.roll(LOOT)
class_name PS1Loot
extends RefCounted


## Rolls every entry on its own. Values: a chance (0..1), or {chance, min, max}. `luck`
## multiplies the chances. Returns {id: amount} with only what dropped.
static func roll(table: Dictionary, luck := 1.0, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {}
	for id in table:
		var e = table[id]
		var chance: float = e.get("chance", 1.0) if e is Dictionary else float(e)
		var r := rng.randf() if rng else randf()
		if r >= chance * luck:
			continue
		var n := 1
		if e is Dictionary:
			var a := int(e.get("min", 1))
			var b := maxi(int(e.get("max", a)), a)
			n = rng.randi_range(a, b) if rng else randi_range(a, b)
		if n > 0:
			out[id] = n
	return out
