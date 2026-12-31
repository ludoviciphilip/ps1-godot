## Scrolling credits over black, in the PS1 menu style.
##
##   var c := PS1Credits.roll(["# MY GAME", "", "## Music", "Somebody", "", "Thanks for playing"])
##   await c.finished
##
## "# " = title, "## " = heading, "" = gap. Holding any accept action speeds it up; the pause/cancel
## action skips to the end. Lines are translated with PS1Locale.
class_name PS1Credits
extends CanvasLayer

signal finished

## Pixels per second (of the game's low resolution) and how much faster while a button is held.
var speed := 16.0
var fast := 5.0
var fade := 1.5
var background := Color.BLACK
var lines: Array = []

var _root: Control
var _bg: ColorRect
var _height := 0.0
var _y := 0.0
var _t := 0.0
var _ending := -1.0


static func roll(lines_: Array, parent: Node = null) -> PS1Credits:
	var c := PS1Credits.new()
	c.lines = lines_
	var tree := Engine.get_main_loop() as SceneTree
	(parent if parent else tree.root).add_child(c)
	return c


func _ready() -> void:
	layer = 118
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vs := get_viewport().get_visible_rect().size
	_bg = ColorRect.new()
	_bg.color = background
	_bg.size = vs
	_bg.modulate.a = 0.0
	add_child(_bg)
	_root = Control.new()
	add_child(_root)
	var size := PS1SettingsMenu.font_size
	var y := 0.0
	for l: String in lines:
		var s := size
		var col := PS1SettingsMenu.color
		var t := l
		if l.begins_with("## "):
			t = l.substr(3)
			col = PS1SettingsMenu.color_dim
		elif l.begins_with("# "):
			t = l.substr(2)
			s = size * 3
			col = PS1SettingsMenu.color_sel
		if t != "":
			var lb := Label.new()
			lb.text = PS1Locale.t(t)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.autowrap_mode = TextServer.AUTOWRAP_WORD
			if PS1SettingsMenu.font:
				lb.add_theme_font_override("font", PS1SettingsMenu.font)
			lb.add_theme_font_size_override("font_size", s)
			lb.add_theme_color_override("font_color", col)
			lb.position = Vector2(vs.x * 0.1, y)
			lb.size.x = vs.x * 0.8
			_root.add_child(lb)
			y += lb.get_minimum_size().y + 2.0
		else:
			y += size * 1.6
	_height = y
	_y = vs.y
	_root.position.y = _y


func _process(dt: float) -> void:
	_t += dt
	_bg.modulate.a = clampf(_t / maxf(fade, 0.001), 0.0, 1.0)
	if _ending >= 0.0:
		_ending -= dt
		_root.modulate.a = clampf(_ending / maxf(fade, 0.001), 0.0, 1.0)
		if _ending <= 0.0:
			set_process(false)
			finished.emit()
			queue_free()
		return
	if _t < fade:
		return
	var k := 1.0
	for a in PS1DialogBox.accept_actions:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			k = fast
	_y -= speed * k * dt
	_root.position.y = roundf(_y)
	# stops with the last lines in the middle of the screen, then fades
	if _y + _height < get_viewport().get_visible_rect().size.y * 0.55:
		skip()


func skip() -> void:
	if _ending < 0.0:
		_ending = fade


func _input(e: InputEvent) -> void:
	if e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton:
		if InputMap.has_action(PS1PauseMenu.open_action) and e.is_action_pressed(PS1PauseMenu.open_action):
			skip()
		get_viewport().set_input_as_handled()
