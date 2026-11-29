class_name RPGPlayer
extends CharacterBody3D

enum State { IDLE, WALK, FALL, ROLL, ATTACK }

signal strike_landed(point: Vector3)
signal utility_pressed(slot: int)
signal skill_aim_changed(slot: int, aim: Vector3, over_cancel: bool)
signal skill_aim_ended(slot: int)
signal skill_requested(slot: int, aim: Vector3)

const SPEED := 3.0
const ROLL_SPEED := 7.0
const STRIKE_SPEED := 5.4
const LUNGE_FRACTION := 0.30

@onready var animation_player: AnimationPlayer = $visuals/player/AnimationPlayer
@onready var visuals: Node3D = $visuals
@onready var strike: ShapeCast3D = $visuals/Strike
@onready var effects := $visuals/BladeEffects
@onready var _states: Dictionary[State, RPGPlayerState] = {
	State.IDLE: $States/Idle,
	State.WALK: $States/Walk,
	State.FALL: $States/Fall,
	State.ROLL: $States/Roll,
	State.ATTACK: $States/Attack,
}

var state := State.IDLE
var _active_state: RPGPlayerState
var attack_index := 0
# The combat clips key these three properties on the player node.
var hit_window := false
var combo_window := false
var swing_offset := -3.0
var action_finished := false
var action_direction := Vector3.ZERO
var hit_targets: Dictionary[int, bool] = {}
var spawn_transform: Transform3D
var stick_direction := Vector2.ZERO
var _screen_presses: Array[StringName] = []


func _ready() -> void:
	GameManager.set_player(self)
	spawn_transform = global_transform
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation_player.animation_finished.connect(_on_animation_finished)
	strike_landed.connect(effects.play_impact)
	for handler: RPGPlayerState in _states.values():
		handler.player = self
	change_state(State.IDLE)
	animation_player.advance(0.0)


func _physics_process(delta: float) -> void:
	if global_position.y < spawn_transform.origin.y - 8.0:
		global_transform = spawn_transform
		reset_physics_interpolation()
		visuals.rotation = Vector3.ZERO
		velocity = Vector3.ZERO
		change_state(State.FALL)

	var input_dir := Input.get_vector(&"left", &"right", &"forward", &"backward")
	input_dir = (input_dir + stick_direction).limit_length()
	var direction := (global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Read the previous tick's combo window, then sample this tick's hit window.
	_active_state.update_transitions(direction)
	_screen_presses.clear()
	animation_player.advance(delta)
	_active_state.physics_update(delta, direction)
	if not is_on_floor():
		change_state(State.FALL)


func press_combat(action: StringName) -> void:
	if not _screen_presses.has(action):
		_screen_presses.append(action)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			press_combat(&"attack")


func combat_pressed(action: StringName) -> bool:
	return _screen_presses.has(action) or Input.is_action_just_pressed(action)


func request_skill(slot: int, screen_aim: Vector2) -> void:
	skill_requested.emit(slot, world_aim(screen_aim))


func world_aim(screen_aim: Vector2) -> Vector3:
	return global_basis * Vector3(screen_aim.x, 0, screen_aim.y)


func movement_state(direction: Vector3) -> State:
	if not is_on_floor():
		return State.FALL
	return State.IDLE if direction == Vector3.ZERO else State.WALK


func change_state(next: State) -> void:
	if _active_state != null:
		if state == next:
			return
		_active_state.exit()
	state = next
	_active_state = _states[next]
	action_finished = false
	_active_state.enter()


func move_horizontally(horizontal: Vector3) -> void:
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	move_and_slide()


func _on_animation_finished(_clip: StringName) -> void:
	action_finished = true
