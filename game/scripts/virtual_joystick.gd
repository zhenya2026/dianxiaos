extends Control
class_name RebuildJoystick

signal vector_changed(value: Vector2)
@export var radius: float = 78.0
var _active := false
var _finger := -1
var _knob := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not _active:
			_active = true
			_finger = event.index
			_update_from(event.position)
		elif not event.pressed and event.index == _finger:
			_reset()
	elif event is InputEventScreenDrag and _active and event.index == _finger:
		_update_from(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_active = event.pressed
		if _active:
			_update_from(event.position)
		else:
			_reset()
	elif event is InputEventMouseMotion and _active:
		_update_from(event.position)

func _update_from(point: Vector2) -> void:
	var center := size * 0.5
	_knob = (point - center).limit_length(radius)
	vector_changed.emit(_knob / radius)
	queue_redraw()

func _reset() -> void:
	_active = false
	_finger = -1
	_knob = Vector2.ZERO
	vector_changed.emit(Vector2.ZERO)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, radius + 7.0, Color(0.16, 0.13, 0.10, 0.72))
	draw_arc(center, radius, 0.0, TAU, 64, Color(0.88, 0.76, 0.57, 0.95), 3.0, true)
	draw_circle(center + _knob, 34.0, Color(0.27, 0.23, 0.19, 0.9))
	draw_arc(center + _knob, 34.0, 0.0, TAU, 48, Color(0.95, 0.84, 0.66, 1.0), 3.0, true)
