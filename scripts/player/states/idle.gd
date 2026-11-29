extends RPGMovementState


func enter() -> void:
	player.animation_player.play(&"combat/armed_idle", 0.12)
