@tool
extends Control

enum Slot { STICK, UTILITY_1, UTILITY_2, UTILITY_3, SKILL_1, SKILL_2, SKILL_3, ATTACK, ROLL, CANCEL }

const ATLAS := preload("res://assets/ui/controls.svg")
const TILE := 96
const TILES := [0, 2, 2, 2, 2, 2, 2, 3, 4, 5]

@export var slot := Slot.STICK:
	set(value):
		slot = value
		queue_redraw()

var _pressed := false
var _direction := Vector2.ZERO
var _highlight := false


func set_gesture(pressed: bool, direction: Vector2, highlight: bool) -> void:
	if pressed != _pressed or direction != _direction or highlight != _highlight:
		_pressed = pressed
		_direction = direction
		_highlight = highlight
		queue_redraw()


# Godot and remote clients can have different viewport sizes at the same time.
func rect_in(extent: Vector2) -> Rect2:
	var start := extent * Vector2(anchor_left, anchor_top) + Vector2(offset_left, offset_top)
	var end := extent * Vector2(anchor_right, anchor_bottom) + Vector2(offset_right, offset_bottom)
	return Rect2(start, end - start)


func contains_point(point: Vector2, extent: Vector2) -> bool:
	var rect := rect_in(extent)
	return rect.get_center().distance_to(point) <= minf(rect.size.x, rect.size.y) * 0.5


func web_layout() -> Array:
	return [Slot.keys()[slot].to_lower(), [anchor_left, anchor_top, anchor_right, anchor_bottom],
		[offset_left, offset_top, offset_right, offset_bottom], _layers() if visible else []]


# Tile offsets and radii are relative to this control's radius in both renderers.
func _layers() -> Array:
	var layers := []
	var aiming := slot >= Slot.SKILL_1 and slot <= Slot.SKILL_3 and _pressed
	if aiming:
		layers.append([0, 0, 1.75, 6, 0.95])
	layers.append([0, 0, 0.92 if _pressed and slot != Slot.STICK else 1.0, TILES[slot],
		1.0 if _pressed or _highlight else 0.78])
	if slot == Slot.STICK or aiming:
		var shift := _direction * (0.65 if slot == Slot.STICK else 1.4)
		layers.append([shift.x, shift.y, 0.34, 1, 0.95])
	return layers


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5
	for sprite: Array in _layers():
		var center := size * 0.5 + Vector2(sprite[0], sprite[1]) * radius
		var half := Vector2.ONE * radius * float(sprite[2])
		var region := Rect2(int(sprite[3]) * TILE, 0, TILE, TILE)
		draw_texture_rect_region(ATLAS, Rect2(center - half, half * 2), region, Color(1, 1, 1, sprite[4]))
