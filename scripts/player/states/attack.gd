extends RPGPlayerState

const CLIPS: Array[StringName] = [&"combat/slash_1", &"combat/slash_2", &"combat/slash_3"]


func enter() -> void:
	_start_strike(0)


func update_transitions(direction: Vector3) -> void:
	if player.action_finished:
		player.change_state(player.movement_state(direction))
	elif player.combo_window and player.attack_index + 1 < CLIPS.size() and player.combat_pressed(&"attack"):
		_start_strike(player.attack_index + 1)


func physics_update(_delta: float, _direction: Vector3) -> void:
	var anim := player.animation_player
	var lunging := (
		anim.is_playing() and player.hit_targets.is_empty()
		and anim.current_animation_position < anim.current_animation_length * RPGPlayer.LUNGE_FRACTION
	)
	player.effects.set_offset(player.swing_offset)
	player.move_horizontally(player.action_direction * RPGPlayer.STRIKE_SPEED if lunging else Vector3.ZERO)
	if player.is_on_floor() and player.hit_window:
		_check_hits()


func exit() -> void:
	player.effects.end_swing()
	_reset_windows()


func _start_strike(stage: int) -> void:
	_reset_windows()
	player.attack_index = stage
	player.action_direction = -player.visuals.global_basis.z.normalized()
	player.effects.select_swing(stage)
	player.animation_player.play(CLIPS[stage], 0.035)


func _reset_windows() -> void:
	player.hit_window = false
	player.combo_window = false
	player.swing_offset = -3.0
	player.hit_targets.clear()


func _check_hits() -> void:
	var strike := player.strike
	strike.force_shapecast_update()
	for index in strike.get_collision_count():
		var target := strike.get_collider(index)
		if target == null or not target.has_method(&"take_hit"):
			continue
		var id := target.get_instance_id()
		if player.hit_targets.has(id):
			continue
		player.hit_targets[id] = true
		target.call(&"take_hit", player.attack_index + 1, player.action_direction)
		var point := strike.get_collision_point(index)
		if point.is_zero_approx() or point.distance_squared_to(strike.global_position) > 4.0:
			point = (target as Node3D).global_position - player.action_direction * 0.2
			point.y = strike.global_position.y
		player.strike_landed.emit(point)
