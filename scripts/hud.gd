extends CanvasLayer
## Touch-first HUD: analog stick on the left, action buttons on the right,
## drag on the right half to look around. Keyboard works too on desktop.

signal interact_pressed
signal enter_pressed
signal grid_toggled

var move_vec := Vector2.ZERO
var run_held := false

var _stick_base: Control
var _knob: Control
var _look_area: Control
var _stick_touch := -1
var _stick_origin := Vector2.ZERO
var _look_touch := -1
var _look_last := Vector2.ZERO

var status: Label
var hint: Label
var _stick_radius := 120.0

func _ready() -> void:
	layer = 10
	status = Label.new()
	status.position = Vector2(24, 18)
	status.add_theme_font_size_override("font_size", 30)
	status.add_theme_color_override("font_color", Color(1, 1, 1))
	status.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	status.add_theme_constant_override("shadow_offset_x", 2)
	status.add_theme_constant_override("shadow_offset_y", 2)
	add_child(status)

	hint = Label.new()
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -420
	hint.offset_right = 420
	hint.offset_top = -150
	hint.offset_bottom = -100
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 26)
	hint.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	add_child(hint)

	_look_area = Control.new()
	_look_area.anchor_left = 0.45
	_look_area.anchor_right = 1.0
	_look_area.anchor_top = 0.0
	_look_area.anchor_bottom = 1.0
	_look_area.mouse_filter = Control.MOUSE_FILTER_PASS
	_look_area.gui_input.connect(_on_look_input)
	add_child(_look_area)

	_stick_base = Control.new()
	_stick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stick_base.position = Vector2(60, 0)
	_stick_base.anchor_top = 1.0
	_stick_base.anchor_bottom = 1.0
	_stick_base.offset_top = -320
	_stick_base.offset_bottom = -60
	_stick_base.offset_left = 60
	_stick_base.offset_right = 340
	_stick_base.draw.connect(_draw_stick)
	add_child(_stick_base)

	_knob = Control.new()
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_knob)

	# 2x2 grid, bottom-right, with margins so nothing touches a screen edge
	_add_button("RUN", Vector2(-190, -340), func(): pass)
	_add_button("TAKE", Vector2(-190, -190), func(): interact_pressed.emit())
	_add_button("CAR", Vector2(-340, -340), func(): enter_pressed.emit())
	_add_button("GRID", Vector2(-340, -190), func(): grid_toggled.emit())

func _add_button(text: String, offset: Vector2, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(130, 130)
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = offset.x
	b.offset_right = offset.x + 130
	b.offset_top = offset.y
	b.offset_bottom = offset.y + 130
	b.add_theme_font_size_override("font_size", 28)
	b.focus_mode = Control.FOCUS_NONE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.16, 0.55)
	sb.set_corner_radius_all(65)
	sb.border_color = Color(1, 1, 1, 0.35)
	sb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", sb)
	var sb2 := sb.duplicate()
	sb2.bg_color = Color(0.85, 0.65, 0.15, 0.8)
	b.add_theme_stylebox_override("pressed", sb2)
	b.pressed.connect(cb)
	if text == "RUN":
		b.button_down.connect(func(): run_held = true)
		b.button_up.connect(func(): run_held = false)
	add_child(b)

func _draw_stick() -> void:
	var c := Vector2(_stick_radius + 20, _stick_radius + 20)
	_stick_base.draw_circle(c, _stick_radius, Color(0.1, 0.12, 0.16, 0.35))
	_stick_base.draw_arc(c, _stick_radius, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
	var k := c + move_vec * (_stick_radius * 0.62)
	_stick_base.draw_circle(k, _stick_radius * 0.34, Color(1, 1, 1, 0.55))

func _on_look_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_look_touch = event.index
			_look_last = event.position
		elif event.index == _look_touch:
			_look_touch = -1
	elif event is InputEventScreenDrag and event.index == _look_touch:
		var d: Vector2 = event.position - _look_last
		_look_last = event.position
		_look.emit(d)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_look_last = event.position
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		_look.emit(event.relative)

signal _look(delta: Vector2)

func _input(event: InputEvent) -> void:
	# the stick owns touches that start in its corner of the screen
	if event is InputEventScreenTouch:
		var origin := _stick_base.get_global_rect()
		if event.pressed and origin.has_point(event.position) and _stick_touch == -1:
			_stick_touch = event.index
			_stick_origin = event.position
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			move_vec = Vector2.ZERO
			_stick_base.queue_redraw()
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		var d: Vector2 = event.position - _stick_origin
		var v: Vector2 = d / (_stick_radius * 0.75)
		if v.length() > 1.0:
			v = v.normalized()
		move_vec = Vector2(v.x, -v.y)
		_stick_base.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := _stick_base.get_global_rect()
		if event.pressed and origin.has_point(event.position):
			_stick_touch = 0
			_stick_origin = event.position
		elif not event.pressed and _stick_touch == 0:
			_stick_touch = -1
			move_vec = Vector2.ZERO
			_stick_base.queue_redraw()
	elif event is InputEventMouseMotion and _stick_touch == 0 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		var d: Vector2 = event.position - _stick_origin
		var v: Vector2 = d / (_stick_radius * 0.75)
		if v.length() > 1.0:
			v = v.normalized()
		move_vec = Vector2(v.x, -v.y)
		_stick_base.queue_redraw()

func set_status(text: String) -> void:
	status.text = text

func set_hint(text: String) -> void:
	hint.text = text
