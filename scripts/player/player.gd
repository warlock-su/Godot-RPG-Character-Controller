extends CharacterBody3D

enum State { IDLE, WALK, FALL, ROLL, ATTACK }

signal strike_landed(point: Vector3)

const SPEED := 3.0
const ROLL_SPEED := 7.0
const STRIKE_SPEED := 5.4
const LUNGE_FRACTION := 0.30
const IDLE_CLIP := &"combat/armed_idle"
const MOVE_CLIP := &"combat/armed_move"
const ATTACK_CLIPS: Array[StringName] = [&"combat/slash_1", &"combat/slash_2", &"combat/slash_3"]

@onready var animation_player: AnimationPlayer = $visuals/player/AnimationPlayer
@onready var visuals: Node3D = $visuals
@onready var strike: ShapeCast3D = $visuals/Strike
@onready var effects := $visuals/BladeEffects

var state := State.IDLE
var attack_index := 0
# Discrete animation tracks open and close both windows on the physics clock.
var hit_window := false
var combo_window := false
var swing_offset := -3.0
var action_finished := false
var action_direction := Vector3.ZERO
var hit_targets: Dictionary[int, bool] = {}
var spawn_transform: Transform3D


func _ready() -> void:
	GameManager.set_player(self)
	spawn_transform = global_transform
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animation_player.animation_finished.connect(_on_animation_finished)
	strike_landed.connect(effects.play_impact)
	animation_player.play(IDLE_CLIP)
	animation_player.advance(0.0)


func _physics_process(delta: float) -> void:
	if global_position.y < spawn_transform.origin.y - 8.0:
		global_transform = spawn_transform
		reset_physics_interpolation()
		visuals.rotation = Vector3.ZERO
		velocity = Vector3.ZERO
		_enter_state(State.FALL)

	var input_dir := Input.get_vector(&"left", &"right", &"forward", &"backward")
	var direction := (global_basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if not is_on_floor():
		velocity += get_gravity() * delta

	var attack_pressed := Input.is_action_just_pressed(&"attack")
	if state in [State.ROLL, State.ATTACK]:
		if state == State.ATTACK and not action_finished and combo_window and attack_pressed:
			_enter_state(State.ATTACK, attack_index + 1)
		elif action_finished:
			_enter_state(_movement_state(direction))
	else:
		if is_on_floor() and Input.is_action_just_pressed(&"roll"):
			_enter_state(State.ROLL)
		elif is_on_floor() and attack_pressed:
			_enter_state(State.ATTACK)
		else:
			_enter_state(_movement_state(direction))

	animation_player.advance(delta)
	match state:
		State.ROLL:
			_set_horizontal_velocity(action_direction * ROLL_SPEED)
		State.ATTACK:
			var lunging := animation_player.is_playing() and hit_targets.is_empty() and animation_player.current_animation_position < animation_player.current_animation_length * LUNGE_FRACTION
			_set_horizontal_velocity(action_direction * STRIKE_SPEED if lunging else Vector3.ZERO)
			effects.set_offset(swing_offset)
		_:
			if direction != Vector3.ZERO:
				visuals.look_at(visuals.global_position + direction)
			_set_horizontal_velocity(direction * SPEED)

	move_and_slide()
	if not is_on_floor():
		_enter_state(State.FALL)
	elif state == State.ATTACK and hit_window:
		_check_hits()


func _movement_state(direction: Vector3) -> State:
	if not is_on_floor():
		return State.FALL
	return State.IDLE if direction == Vector3.ZERO else State.WALK


func _enter_state(next: State, stage: int = 0) -> void:
	if next == state and (next != State.ATTACK or stage == attack_index):
		return
	effects.end_swing()
	state = next
	action_finished = false
	hit_window = false
	combo_window = false
	swing_offset = -3.0
	hit_targets.clear()
	match state:
		State.IDLE:
			animation_player.play(IDLE_CLIP, 0.12)
		State.WALK:
			animation_player.play(MOVE_CLIP, 0.12)
		State.FALL:
			animation_player.play(&"combat/fall", 0.06)
		State.ROLL, State.ATTACK:
			action_direction = -visuals.global_basis.z.normalized()
			attack_index = stage
			var clip := ATTACK_CLIPS[stage] if state == State.ATTACK else &"combat/roll"
			if state == State.ATTACK:
				effects.select_swing(stage)
			animation_player.play(clip, 0.035)


func _set_horizontal_velocity(horizontal: Vector3) -> void:
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _check_hits() -> void:
	strike.force_shapecast_update()
	for index in strike.get_collision_count():
		var target := strike.get_collider(index)
		if target == null or not target.has_method(&"take_hit"):
			continue
		var id := target.get_instance_id()
		if not hit_targets.has(id):
			hit_targets[id] = true
			target.call(&"take_hit", attack_index + 1, action_direction)
			var point := strike.get_collision_point(index)
			if point.is_zero_approx() or point.distance_squared_to(strike.global_position) > 4.0:
				point = (target as Node3D).global_position - action_direction * 0.2
				point.y = strike.global_position.y
			strike_landed.emit(point)


func _on_animation_finished(_clip: StringName) -> void:
	action_finished = true
