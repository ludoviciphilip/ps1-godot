## A region: many areas (scenes, or parts of one) joined by passages that open with keys, puzzle
## variables, beaten bosses and shortcuts — the "whole castle is one big Dark Souls area" layout.
## PS1Region is the map of it, as data, plus a checker that walks every way the player can play
## it and proves there is no softlock: from every situation the player can reach, the goal is
## still reachable. It also lists areas nobody can reach, variables nothing needs and shortcuts
## that open nothing new.
##
##   var r := PS1Region.new()
##   r.area("yard", true)                                   # true = has a bonfire
##   r.area("crypt"); r.area("boss"); r.area("sewer")
##   r.link("yard", "crypt")                                # both ways, always open
##   r.link("crypt", "boss", "runes")                       # needs variable "runes"
##   r.link("boss", "sewer", "boss_dead", true)             # one way: the floor caves in
##   r.give("crypt", "runes")                               # found in the crypt
##   r.give("boss", "boss_dead")
##   r.goal = "throne_dead"
##   var report := r.check("yard")                          # {ok, softlocks, unreachable, ...}
##   print(r.describe(report))
##
## Requirements: "a+b" = all of them; "" = none. Variables are flags (obtained once, never lost),
## like PS1Events variables set to 1.
class_name PS1Region
extends RefCounted

## Variable that means "finished" (the last boss). check() asks if it can always be obtained.
var goal := ""
var areas := {}          # id -> {bonfire}
var links: Array = []    # {from, to, requires, one_way, label}
var gives: Array = []    # {area, variable, requires}

func area(id: String, bonfire := false) -> PS1Region:
	areas[id] = {bonfire = bonfire}
	return self

## A passage. Two-way unless one_way. `label` names it in reports (e.g. "lift", "cave-in").
func link(from: String, to: String, requires := "", one_way := false, label := "") -> PS1Region:
	for a in [from, to]:
		if not areas.has(a):
			area(a)
	links.append({from = from, to = to, requires = requires, one_way = one_way, label = label})
	return self

## The player can obtain `variable` while in `area_id` (an item, a lever, a puzzle, a boss),
## if `requires` holds.
func give(area_id: String, variable: String, requires := "") -> PS1Region:
	if not areas.has(area_id):
		area(area_id)
	gives.append({area = area_id, variable = variable, requires = requires})
	return self

static func _ok(req: String, have: Dictionary) -> bool:
	if req == "":
		return true
	for v in req.split("+"):
		if not have.has(v.strip_edges()):
			return false
	return true

func _key(a: String, have: Dictionary) -> String:
	var ks := have.keys()
	ks.sort()
	return a + "|" + ",".join(ks)

## Every (area, variables) situation the player can be in, starting at `start` with `have`.
## Returns {key: [area, have]}.
func states(start: String, have := {}) -> Dictionary:
	var seen := {}
	var queue: Array = [[start, have.duplicate()]]
	while not queue.is_empty():
		var s: Array = queue.pop_back()
		var k := _key(s[0], s[1])
		if seen.has(k):
			continue
		seen[k] = s
		for nxt in _moves(s[0], s[1]):
			if not seen.has(_key(nxt[0], nxt[1])):
				queue.append(nxt)
	return seen

func _moves(a: String, have: Dictionary) -> Array:
	var out: Array = []
	for g in gives:
		if g.area == a and not have.has(g.variable) and _ok(g.requires, have):
			var h := have.duplicate()
			h[g.variable] = true
			out.append([a, h])
	for l in links:
		if not _ok(l.requires, have):
			continue
		if l.from == a:
			out.append([l.to, have])
		elif l.to == a and not l.one_way:
			out.append([l.from, have])
	return out

## Can the goal still be obtained from this situation (a save file: where the player is and which
## variables are set)?
func can_finish(a: String, have: Dictionary) -> bool:
	for s in states(a, have).values():
		if (s[1] as Dictionary).has(goal):
			return true
	return false

## Full check from the start. Returns:
##  ok (goal reachable and no softlock), finishable, softlocks [{area, have, missing}],
##  unreachable_areas, unused_variables (given but never required), never_given (required but
##  nothing gives them), useless_shortcuts (links whose requirement, once met, never takes the
##  player anywhere new), states (count).
func check(start: String) -> Dictionary:
	var all := states(start)
	var finish_cache := {}
	var soft: Array = []
	var visited_areas := {}
	for k in all:
		var s: Array = all[k]
		visited_areas[s[0]] = true
		if (s[1] as Dictionary).has(goal):
			continue
		# memo by situation; most situations share their future
		if not finish_cache.has(k):
			finish_cache[k] = can_finish(s[0], s[1])
		if not finish_cache[k]:
			soft.append({area = s[0], have = (s[1] as Dictionary).keys()})
	var required := {}
	for l in links:
		for v in String(l.requires).split("+", false):
			required[v.strip_edges()] = true
	for g in gives:
		for v in String(g.requires).split("+", false):
			required[v.strip_edges()] = true
	var given := {}
	for g in gives:
		given[g.variable] = true
	var unused: Array = []
	for v in given:
		if not required.has(v) and v != goal:
			unused.append(v)
	var never: Array = []
	for v in required:
		if not given.has(v):
			never.append(v)
	var unreachable: Array = []
	for a in areas:
		if not visited_areas.has(a):
			unreachable.append(a)
	# a shortcut is useless if every situation where it is open could already reach its far end
	var useless: Array = []
	for l in links:
		if l.requires == "":
			continue
		var helps := false
		for k in all:
			var s: Array = all[k]
			if s[0] != l.from or not _ok(l.requires, s[1]):
				continue
			var without := _reach_areas_without(s[0], s[1], l)
			if not without.has(l.to) or int(without[l.to]) > 1:   # opens a new place, or cuts a detour of 2+ areas
				helps = true
				break
		if not helps:
			useless.append("%s -> %s (%s)" % [l.from, l.to, l.label if l.label != "" else l.requires])
	var finishable := false
	for s in all.values():
		if (s[1] as Dictionary).has(goal):
			finishable = true
			break
	return {ok = finishable and soft.is_empty(), finishable = finishable, softlocks = soft,
		unreachable_areas = unreachable, unused_variables = unused, never_given = never,
		useless_shortcuts = useless, states = all.size()}

## Areas reachable from `a` with `have` (no new variables) without passage `skip`: area -> hops.
func _reach_areas_without(a: String, have: Dictionary, skip: Dictionary) -> Dictionary:
	var dist := {a: 0}
	var queue: Array = [a]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for l in links:
			if l == skip or not _ok(l.requires, have):
				continue
			var nxt := ""
			if l.from == cur:
				nxt = l.to
			elif l.to == cur and not l.one_way:
				nxt = l.from
			if nxt != "" and not dist.has(nxt):
				dist[nxt] = int(dist[cur]) + 1
				queue.append(nxt)
	return dist

## Report as readable text.
func describe(r: Dictionary) -> String:
	var t := PackedStringArray()
	t.append("REGION %s: %d situations, goal %s" % ["OK" if r.ok else "PROBLEMS", r.states, "reachable" if r.finishable else "UNREACHABLE"])
	for s in r.softlocks.slice(0, 8):
		t.append("  softlock: in %s with %s" % [s.area, s.have])
	if r.softlocks.size() > 8:
		t.append("  ... %d softlock situations" % r.softlocks.size())
	for k in ["unreachable_areas", "never_given", "unused_variables", "useless_shortcuts"]:
		if not (r[k] as Array).is_empty():
			t.append("  %s: %s" % [k, r[k]])
	return "\n".join(t)

## Graphviz text (paste into any DOT viewer): areas, passages with their requirements.
func to_dot() -> String:
	var t := PackedStringArray(["digraph region {", "  rankdir=LR;"])
	for a in areas:
		t.append('  "%s"%s;' % [a, " [shape=doublecircle]" if areas[a].bonfire else ""])
	for l in links:
		var lab: String = l.label if l.label != "" else l.requires
		t.append('  "%s" -> "%s" [label="%s"%s];' % [l.from, l.to, lab, "" if l.one_way else ", dir=both"])
	t.append("}")
	return "\n".join(t)
