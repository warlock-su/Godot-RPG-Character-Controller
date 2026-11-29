extends Control

const TouchControl := preload("res://scripts/ui/touch_control.gd")
const Slot := TouchControl.Slot
enum Gesture { DOWN, MOVE, UP, CANCEL }

const LOCAL_CLIENT := -1

@export var player: RPGPlayer
var _owners: Dictionary[Vector2i, int] = {}
var _offsets: Dictionary[int, Vector2] = {}
var _aim_origins: Dictionary[int, Vector2] = {}
var _over_cancel: Dictionary[int, bool] = {}
var _frame_dirty := true
@onready var _boards: Array[Control] = [$Landscape, $Portrait]
var _design_sizes: Array[Vector2] = []
var _layouts: Array[Dictionary] = []


func _ready() -> void:
	for board in _boards:
		_design_sizes.append(board.size)
		var controls: Dictionary[int, TouchControl] = {}
		for child in board.get_children():
			if child is TouchControl:
				controls[child.slot] = child
				child.item_rect_changed.connect(_invalidate_frame)
		_layouts.append(controls)
	resized.connect(_fit_layout)
	get_window().focus_exited.connect(_release_client.bind(LOCAL_CLIENT))
	_fit_layout()
	_changed()


func _fit_layout() -> void:
	var area := _safe_rect()
	if not area.has_area():
		return
	var active := int(area.size.x < area.size.y)
	for i in _boards.size():
		_boards[i].visible = i == active
	var board := _boards[active]
	var factor := _scale_for(area.size, active)
	board.position = area.position
	board.scale = Vector2.ONE * factor
	board.size = area.size / factor


func _safe_rect() -> Rect2:
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		var screen := Vector2(DisplayServer.screen_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if screen.x > 0 and screen.y > 0 and safe.has_area():
			return Rect2(safe.position / screen * size, safe.size / screen * size)
	return Rect2(Vector2.ZERO, size)


func _skill(button: int) -> bool:
	return button >= Slot.SKILL_1 and button <= Slot.SKILL_3


func _scale_for(area: Vector2, layout: int) -> float:
	var design := _design_sizes[layout]
	return minf(area.x / design.x, area.y / design.y)


func _input(event: InputEvent) -> void:
	if player == null or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var phase: Gesture
	var point: Vector2
	var finger := -1
	if event is InputEventScreenTouch:
		finger = event.index
		point = event.position
		phase = Gesture.CANCEL if event.canceled else (Gesture.DOWN if event.pressed else Gesture.UP)
	elif event is InputEventScreenDrag:
		finger = event.index
		point = event.position
		phase = Gesture.MOVE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
		phase = Gesture.DOWN if event.pressed else Gesture.UP
	elif event is InputEventMouseMotion:
		point = event.position
		phase = Gesture.MOVE
	else:
		return
	var area := _safe_rect()
	if _pointer(Vector2i(LOCAL_CLIENT, finger), phase, point - area.position, area.size):
		get_viewport().set_input_as_handled()


# Called by the Three.js bridge. Coordinates are relative to the browser's safe area.
func remote_pointer(client: int, finger: int, phase: int, width: int, height: int, x: int, y: int, mouse: int) -> void:
	if phase == -1:
		_release_client(client)
		return
	if player == null or phase < Gesture.DOWN or phase > Gesture.CANCEL or width <= 0 or height <= 0:
		return
	var caught := _pointer(Vector2i(client, finger), phase, Vector2(x, y), Vector2(width, height))
	if not caught and mouse == 1 and phase == Gesture.DOWN:
		player.press_combat(&"attack")


func _pointer(pointer: Vector2i, phase: Gesture, point: Vector2, area: Vector2) -> bool:
	var layout := int(area.x < area.y)
	var controls := _layouts[layout]
	var scale_factor := _scale_for(area, layout)
	if scale_factor <= 0.0:
		return false
	var extent := area / scale_factor
	point /= scale_factor
	var button: int = _owners.get(pointer, -1)
	if phase == Gesture.DOWN:
		for candidate: int in controls:
			var item: TouchControl = controls[candidate]
			if not item.visible:
				continue
			if item.contains_point(point, extent):
				if candidate == Slot.CANCEL or _owners.values().has(candidate):
					return true
				button = candidate
				_owners[pointer] = button
				if _skill(button):
					_aim_origins[button] = point - item.rect_in(extent).get_center()
				if button == Slot.ATTACK or button == Slot.ROLL:
					player.press_combat(&"attack" if button == Slot.ATTACK else &"roll")
				elif button >= Slot.UTILITY_1 and button <= Slot.UTILITY_3:
					player.utility_pressed.emit(button - Slot.UTILITY_1 + 1)
				break
	if button < 0:
		return false
	var rect: Rect2 = controls[button].rect_in(extent)
	var radius := maxf(0.001, minf(rect.size.x, rect.size.y) * 0.5)
	var offset := (point - rect.get_center()) / radius
	if button == Slot.STICK:
		_offsets[button] = offset.limit_length()
		if offset.length() <= 0.24:
			player.stick_direction = Vector2.ZERO
		else:
			var angle := roundf(offset.angle() / (PI / 4)) * PI / 4
			player.stick_direction = Vector2.RIGHT.rotated(angle).round().normalized()
	elif _skill(button):
		_offsets[button] = ((offset - _aim_origins[button] / radius) / 1.6).limit_length()
		_over_cancel[button] = controls[Slot.CANCEL].contains_point(point, extent)
		if phase == Gesture.DOWN or phase == Gesture.MOVE:
			player.skill_aim_changed.emit(button - Slot.SKILL_1 + 1, player.world_aim(_offsets[button]), _over_cancel[button])
	if phase == Gesture.UP or phase == Gesture.CANCEL:
		if phase == Gesture.UP and _skill(button) and not _over_cancel[button]:
			player.request_skill(button - Slot.SKILL_1 + 1, _offsets[button])
		_release(pointer, button)
	_changed()
	return true


func _release(pointer: Vector2i, button: int) -> void:
	if button == Slot.STICK:
		player.stick_direction = Vector2.ZERO
	elif _skill(button):
		player.skill_aim_ended.emit(button - Slot.SKILL_1 + 1)
	_owners.erase(pointer)
	_offsets.erase(button)
	_aim_origins.erase(button)
	_over_cancel.erase(button)


func _release_client(client: int) -> void:
	for pointer in _owners.keys():
		if pointer.x == client:
			_release(pointer, _owners[pointer])
	_changed()


func _invalidate_frame() -> void:
	_frame_dirty = true


func _changed() -> void:
	_invalidate_frame()
	var pressed := _owners.values()
	for controls in _layouts:
		for item: TouchControl in controls.values():
			var cancel := item.slot == Slot.CANCEL
			if cancel:
				item.visible = not _over_cancel.is_empty()
			item.set_gesture(pressed.has(item.slot), _offsets.get(item.slot, Vector2.ZERO),
				cancel and _over_cancel.values().has(true))


func take_hud_frame(force: bool = false) -> String:
	if not (_frame_dirty or force):
		return ""
	_frame_dirty = false
	var layouts := []
	for i in _layouts.size():
		var items := []
		for item: TouchControl in _layouts[i].values():
			items.append(item.web_layout())
		layouts.append([_design_sizes[i].x, _design_sizes[i].y, items])
	return JSON.stringify(layouts)
