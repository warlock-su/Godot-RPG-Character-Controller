extends RPGPlayerState


func enter() -> void:
	player.action_direction = -player.visuals.global_basis.z.normalized()
	player.attack_index = 0
	player.animation_player.play(&"combat/roll", 0.035)


func update_transitions(direction: Vector3) -> void:
	if player.action_finished:
		player.change_state(player.movement_state(direction))


func physics_update(_delta: float, _direction: Vector3) -> void:
	player.move_horizontally(player.action_direction * RPGPlayer.ROLL_SPEED)
