extends RPGMovementState


func enter() -> void:
	player.animation_player.play(&"combat/armed_move", 0.12)
